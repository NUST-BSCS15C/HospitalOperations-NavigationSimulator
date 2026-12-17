#ifndef SIMULATION_ENGINE_HPP
#define SIMULATION_ENGINE_HPP

#include "Types.hpp"
#include "Directory.hpp"
#include "EventQueue.hpp"
#include "TriageEngine.hpp"
#include "HospitalGraph.hpp"
#include "ResourceManager.hpp"

#include <string>
#include <vector>
#include <unordered_map>
#include <iostream>
#include <ostream>

// One thing that happened during the simulation, recorded in the order it was handled.
// The log is what an animation or dashboard replays; it holds facts the engine already
// computed (times, ids, the routed path), nothing is invented afterwards.
//   type is one of: "patient_arrival", "bed_assigned", "bot_dispatch", "bot_arrived",
//   "patient_discharged"
struct EventLogEntry {
    int time = 0;                 // simulation minute the event was handled
    std::string type;
    int patient_id = -1;
    std::string patient_name;
    int triage_level = 0;         // 1 (resuscitation) to 5 (non urgent)
    int acuity = 0;
    int bed_id = -1;
    int equipment_id = -1;
    int from_node = -1;           // bot_dispatch: where the equipment was picked up
    int to_node = -1;             // bot_dispatch / bot_arrived: where it is delivered
    bool route_found = false;
    std::vector<int> path;        // bot_dispatch: node ids from pickup to delivery
    double cost = 0.0;            // bot_dispatch: path cost in metre-equivalents
    double seconds = 0.0;         // bot_dispatch: traversal time in seconds
    int arrive_time = -1;         // bot_dispatch: minute the bot is scheduled to arrive
};

class SimulationEngine {
public:
    explicit SimulationEngine(int bedCapacity = 50);

    // Clock and loop drivers
    int getCurrentTime() const;
    void scheduleEvent(const Event& event);
    bool step();
    void runUntil(int max_time);

    // Entity registration helpers
    void registerPatient(const Patient& patient);
    // floor is optional (0 = single-floor map), see HospitalGraph::addNode
    void registerLocation(const std::string& name, int roomId, double x, double y, int floor = 0);
    void addCorridor(int u, int v);

    // Sends a delivery bot to carry equipment to destinationNode at the given minute. Without
    // this, an EQUIPMENT_DISPATCH event delivers to node 1, as it always did.
    void scheduleDispatch(int time, int equipmentId, int destinationNode);

    // Subsystem accessors
    EventQueue& getEventQueue();
    Directory& getDirectory();
    TriageEngine& getTriageEngine();
    HospitalGraph& getGraph();
    resource::ResourceManager& getResourceManager();

    // Event log for animation and analytics
    const std::vector<EventLogEntry>& getEventLog() const;
    // Writes the map (nodes with floors, corridors) and the whole event log as one JSON document
    void writeEventLogJson(std::ostream& out) const;

private:
    int current_time_;
    int next_event_id_;

    EventQueue event_queue_;
    Directory directory_;
    TriageEngine triage_;
    HospitalGraph graph_;
    resource::ResourceManager resources_;

    // Registry for entity lookups during event processing
    std::unordered_map<int, Patient> patient_registry_;

    // event id -> destination node, for dispatch and bot-arrived events made by scheduleDispatch
    std::unordered_map<int, int> dispatch_destination_;

    std::vector<EventLogEntry> event_log_;

    // Internal event dispatchers
    void handlePatientArrival(const Event& event);
    void handleBedAssigned(const Event& event);
    void handleEquipmentDispatch(const Event& event);
    void handleBotArrived(const Event& event);
    void handlePatientDischarged(const Event& event);
};

#endif // SIMULATION_ENGINE_HPP
