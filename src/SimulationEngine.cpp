#include "SimulationEngine.hpp"
#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>

SimulationEngine::SimulationEngine(int bedCapacity)
    : current_time_(0),
      next_event_id_(1),
      event_queue_(),
      directory_(),
      triage_(),
      graph_(),
      resources_(bedCapacity) {}

int SimulationEngine::getCurrentTime() const {
    return current_time_;
}

void SimulationEngine::scheduleEvent(const Event& event) {
    event_queue_.push(event);
}

bool SimulationEngine::step() {
    if (event_queue_.empty()) {
        return false;
    }

    Event event = event_queue_.pop();

    if (event.event_time > current_time_) {
        int elapsed_minutes = event.event_time - current_time_;
        triage_.agePatients(elapsed_minutes);
        current_time_ = event.event_time;
    }

    switch (event.type) {
        case EventType::PATIENT_ARRIVAL:
            handlePatientArrival(event);
            break;
        case EventType::BED_ASSIGNED:
            handleBedAssigned(event);
            break;
        case EventType::EQUIPMENT_DISPATCH:
            handleEquipmentDispatch(event);
            break;
        case EventType::BOT_ARRIVED:
            handleBotArrived(event);
            break;
        case EventType::PATIENT_DISCHARGED:
            handlePatientDischarged(event);
            break;
    }

    return true;
}

void SimulationEngine::runUntil(int max_time) {
    while (!event_queue_.empty() && event_queue_.top().event_time <= max_time) {
        step();
    }
}

void SimulationEngine::registerPatient(const Patient& patient) {
    patient_registry_[patient.id] = patient;
}

void SimulationEngine::registerLocation(const std::string& name, int roomId, double x, double y, int floor) {
    graph_.addNode(name, x, y, floor);
    directory_.insert(name, roomId);
}

void SimulationEngine::addCorridor(int u, int v) {
    graph_.addCorridor(u, v);
}

void SimulationEngine::scheduleDispatch(int time, int equipmentId, int destinationNode) {
    Event dispatch{time, next_event_id_++, EventType::EQUIPMENT_DISPATCH, equipmentId};
    dispatch_destination_[dispatch.event_id] = destinationNode;
    scheduleEvent(dispatch);
}

const std::vector<EventLogEntry>& SimulationEngine::getEventLog() const {
    return event_log_;
}

// ---- JSON export ----------------------------------------------------------------------

static std::string jsonEscape(const std::string& text) {
    std::string out;
    for (char c : text) {
        switch (c) {
            case '"':  out += "\\\""; break;
            case '\\': out += "\\\\"; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default:   out += c;
        }
    }
    return out;
}

static void writeIntArray(std::ostream& out, const std::vector<int>& values) {
    out << "[";
    for (size_t i = 0; i < values.size(); ++i) {
        out << values[i] << (i + 1 < values.size() ? ", " : "");
    }
    out << "]";
}

void SimulationEngine::writeEventLogJson(std::ostream& out) const {
    out << std::fixed;
    out << "{\n";
    out << "  \"simulation_time\": " << current_time_ << ",\n";
    out << "  \"bed_capacity\": " << resources_.getBedCapacity() << ",\n";

    // the map: rooms with their floor, and the corridors between them
    out << "  \"nodes\": [\n";
    for (int i = 0; i < graph_.nodeCount(); ++i) {
        const GraphNode& n = graph_.getNode(i);
        out << "    {\"id\": " << n.id << ", \"name\": \"" << jsonEscape(n.name) << "\""
            << ", \"x\": " << std::setprecision(2) << n.x << ", \"y\": " << n.y
            << ", \"floor\": " << n.floor << "}" << (i + 1 < graph_.nodeCount() ? ",\n" : "\n");
    }
    out << "  ],\n";

    std::vector<std::pair<int, int>> corridors;
    for (int u = 0; u < graph_.nodeCount(); ++u) {
        for (const Edge& e : graph_.neighbors(u)) {
            if (u < e.to) corridors.push_back({u, e.to});
        }
    }
    out << "  \"edges\": [\n";
    for (size_t i = 0; i < corridors.size(); ++i) {
        int u = corridors[i].first, v = corridors[i].second;
        bool elevator = graph_.getNode(u).floor != graph_.getNode(v).floor;
        out << "    {\"from\": " << u << ", \"to\": " << v << ", \"elevator\": " << (elevator ? "true" : "false") << "}"
            << (i + 1 < corridors.size() ? ",\n" : "\n");
    }
    out << "  ],\n";

    // what happened, in the order the engine handled it
    out << "  \"events\": [\n";
    for (size_t i = 0; i < event_log_.size(); ++i) {
        const EventLogEntry& e = event_log_[i];
        out << "    {\"t\": " << e.time << ", \"type\": \"" << e.type << "\"";
        if (e.type == "patient_arrival") {
            out << ", \"patient\": " << e.patient_id << ", \"name\": \"" << jsonEscape(e.patient_name) << "\""
                << ", \"level\": " << e.triage_level << ", \"acuity\": " << e.acuity;
        } else if (e.type == "bed_assigned" || e.type == "patient_discharged") {
            out << ", \"patient\": " << e.patient_id << ", \"bed\": " << e.bed_id;
        } else if (e.type == "bot_dispatch") {
            out << ", \"equipment\": " << e.equipment_id << ", \"from\": " << e.from_node << ", \"to\": " << e.to_node
                << ", \"found\": " << (e.route_found ? "true" : "false") << ", \"path\": ";
            writeIntArray(out, e.path);
            out << ", \"cost\": " << std::setprecision(2) << e.cost << ", \"seconds\": " << e.seconds
                << ", \"arrive_t\": " << e.arrive_time;
        } else if (e.type == "bot_arrived") {
            out << ", \"equipment\": " << e.equipment_id << ", \"node\": " << e.to_node;
        }
        out << "}" << (i + 1 < event_log_.size() ? ",\n" : "\n");
    }
    out << "  ]\n";
    out << "}\n";
}

EventQueue& SimulationEngine::getEventQueue() { return event_queue_; }
Directory& SimulationEngine::getDirectory() { return directory_; }
TriageEngine& SimulationEngine::getTriageEngine() { return triage_; }
HospitalGraph& SimulationEngine::getGraph() { return graph_; }
resource::ResourceManager& SimulationEngine::getResourceManager() { return resources_; }

void SimulationEngine::handlePatientArrival(const Event& event) {
    auto it = patient_registry_.find(event.target_id);
    if (it == patient_registry_.end()) {
        return;
    }

    Patient& p = it->second;
    p.arrival_time = current_time_;

    EventLogEntry arrival;
    arrival.time = current_time_;
    arrival.type = "patient_arrival";
    arrival.patient_id = p.id;
    arrival.patient_name = p.name;
    arrival.triage_level = static_cast<int>(p.level);
    arrival.acuity = p.acuity_score;
    event_log_.push_back(arrival);

    if (p.acuity_score >= 70 || p.level == TriageLevel::RESUSCITATION || p.level == TriageLevel::EMERGENT) {
        triage_.enqueueCritical(p);
    } else {
        triage_.enqueueWalkIn(p);
    }

    Event bedEvent{current_time_ + 5, next_event_id_++, EventType::BED_ASSIGNED, p.id};
    scheduleEvent(bedEvent);
}

void SimulationEngine::handleBedAssigned(const Event& event) {
    int startSlot = resource::timeToSlot(current_time_);
    int endSlot = resource::timeToSlot(current_time_ + 180);

    if (startSlot == -1) startSlot = 0;
    if (endSlot == -1 || endSlot >= resource::NUM_SLOTS) endSlot = resource::NUM_SLOTS - 1;

    int bedId = resources_.admit(startSlot, endSlot);
    auto it = patient_registry_.find(event.target_id);
    if (it != patient_registry_.end()) {
        it->second.assigned_bed_id = bedId;
    }

    EventLogEntry assigned;
    assigned.time = current_time_;
    assigned.type = "bed_assigned";
    assigned.patient_id = event.target_id;
    assigned.bed_id = bedId;
    event_log_.push_back(assigned);

    Event dischargeEvent{current_time_ + 180, next_event_id_++, EventType::PATIENT_DISCHARGED, event.target_id};
    scheduleEvent(dischargeEvent);
}

void SimulationEngine::handleEquipmentDispatch(const Event& event) {
    int equipmentId = event.target_id;
    const auto* record = resources_.getEquipment(equipmentId);
    if (!record) return;

    int destinationRoom = 1;   // default when the dispatch was not made with scheduleDispatch
    auto dest = dispatch_destination_.find(event.event_id);
    if (dest != dispatch_destination_.end()) destinationRoom = dest->second;

    int fromRoom = record->room_node_id;
    PathResult pathRes = graph_.aStar(fromRoom, destinationRoom);
    double seconds = HospitalGraph::travelTimeSeconds(pathRes);

    int transit_minutes = pathRes.found ? std::max(1, static_cast<int>(std::ceil(seconds / 60.0))) : 5;

    resources_.assignBot(equipmentId, 1);

    Event botEvent{current_time_ + transit_minutes, next_event_id_++, EventType::BOT_ARRIVED, equipmentId};
    dispatch_destination_[botEvent.event_id] = destinationRoom;
    scheduleEvent(botEvent);

    EventLogEntry dispatched;
    dispatched.time = current_time_;
    dispatched.type = "bot_dispatch";
    dispatched.equipment_id = equipmentId;
    dispatched.from_node = fromRoom;
    dispatched.to_node = destinationRoom;
    dispatched.route_found = pathRes.found;
    dispatched.path = pathRes.path;
    dispatched.cost = pathRes.totalCost;
    dispatched.seconds = seconds;
    dispatched.arrive_time = botEvent.event_time;
    event_log_.push_back(dispatched);
}

void SimulationEngine::handleBotArrived(const Event& event) {
    int equipmentId = event.target_id;

    int destinationRoom = 1;
    auto dest = dispatch_destination_.find(event.event_id);
    if (dest != dispatch_destination_.end()) destinationRoom = dest->second;

    resources_.releaseBot(equipmentId);
    resources_.setEquipmentStatus(equipmentId, resource::EquipmentStatus::IN_USE);
    resources_.setEquipmentRoom(equipmentId, destinationRoom);

    EventLogEntry arrived;
    arrived.time = current_time_;
    arrived.type = "bot_arrived";
    arrived.equipment_id = equipmentId;
    arrived.to_node = destinationRoom;
    event_log_.push_back(arrived);
}

void SimulationEngine::handlePatientDischarged(const Event& event) {
    auto it = patient_registry_.find(event.target_id);
    if (it != patient_registry_.end() && it->second.assigned_bed_id != resource::NO_BED) {
        EventLogEntry discharged;
        discharged.time = current_time_;
        discharged.type = "patient_discharged";
        discharged.patient_id = event.target_id;
        discharged.bed_id = it->second.assigned_bed_id;
        event_log_.push_back(discharged);

        int currentSlot = resource::timeToSlot(current_time_);
        if (currentSlot == -1) currentSlot = 0;
        resources_.discharge(it->second.assigned_bed_id, currentSlot);
        it->second.assigned_bed_id = resource::NO_BED;
    }
}