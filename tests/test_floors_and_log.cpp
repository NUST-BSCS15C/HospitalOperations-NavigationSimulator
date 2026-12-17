// test_floors_and_log.cpp
// Tests for the floor column in map files, bot deliveries with a destination, the event log
// and its JSON export (Member 2: Ayla).
//
// Build (from the repo root):
//   g++ -std=c++17 -Wall -Wextra -Iinclude src/Directory.cpp src/EventQueue.cpp src/HospitalGraph.cpp src/ResourceManager.cpp src/TriageEngine.cpp src/SimulationEngine.cpp tests/test_floors_and_log.cpp -o test_floors_and_log

#include "DataLoader.hpp"
#include "SimulationEngine.hpp"

#include <cmath>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>

using namespace std;

static int failures = 0;

static void check(bool condition, const string& what) {
    cout << (condition ? "[PASS] " : "[FAIL] ") << what << "\n";
    if (!condition) failures++;
}

static bool near(double a, double b) { return fabs(a - b) < 1e-6; }

static string writeTempFile(const string& name, const string& text) {
    string path = (filesystem::temp_directory_path() / name).string();
    ofstream out(path);
    out << text;
    return path;
}

static int countOf(const string& haystack, const string& needle) {
    int count = 0;
    for (size_t pos = haystack.find(needle); pos != string::npos; pos = haystack.find(needle, pos + 1)) count++;
    return count;
}

// A two-floor hospital: a corridor on floor 1, the elevator, and a corridor on floor 2.
//   0 Lobby(0,0,F1) - 1 Lift_F1(20,0,F1) = 2 Lift_F2(20,0,F2) - 3 Ward(40,0,F2)    4 Island (no corridors)
static const char* TWO_FLOOR_MAP =
    "# test map\n"
    "# NODES\n"
    "0, Lobby, 0, 0, 1\n"
    "1, Lift_F1, 20, 0, 1\n"
    "2, Lift_F2, 20, 0, 2\n"
    "3, Ward, 40, 0, 2\n"
    "4, Island, 500, 500, 2\n"
    "# EDGES\n"
    "0, 1\n"
    "1, 2\n"
    "2, 3\n";

static void testFloorColumn() {
    cout << "--- floor column in map files ---\n";
    string path = writeTempFile("hons_two_floor_map.txt", TWO_FLOOR_MAP);
    SimulationEngine engine(10);
    check(data_loader::loadHospitalMap(path, engine), "map with a floor column loads");
    const HospitalGraph& g = engine.getGraph();
    check(g.nodeCount() == 5, "all 5 nodes loaded");
    check(g.getNode(0).floor == 1 && g.getNode(1).floor == 1, "floor 1 nodes read from the file");
    check(g.getNode(2).floor == 2 && g.getNode(3).floor == 2, "floor 2 nodes read from the file");

    PathResult cross = g.aStar(0, 3);
    check(cross.found && cross.path.size() == 4, "route Lobby -> Ward uses the elevator");
    check(near(cross.totalCost, 20 + HospitalGraph::ELEVATOR_PENALTY + 20), "cost = 20 m + elevator penalty + 20 m");
    check(near(g.dijkstra(0, 3).totalCost, cross.totalCost), "Dijkstra agrees with A*");
    check(near(HospitalGraph::travelTimeSeconds(cross), (40 + HospitalGraph::ELEVATOR_PENALTY) / HospitalGraph::DEFAULT_SPEED),
          "traversal time follows from the cost");
    check(!g.aStar(0, 4).found, "node with no corridors is unreachable");
    remove(path.c_str());

    // a map written before floors existed still loads, every node on floor 0
    string oldPath = writeTempFile("hons_old_map.txt",
        "# NODES\n0, A, 0, 0\n1, B, 30, 40\n# EDGES\n0, 1\n");
    SimulationEngine oldEngine(10);
    check(data_loader::loadHospitalMap(oldPath, oldEngine), "map without a floor column still loads");
    check(oldEngine.getGraph().getNode(0).floor == 0 && oldEngine.getGraph().getNode(1).floor == 0, "missing floor means floor 0");
    check(near(oldEngine.getGraph().aStar(0, 1).totalCost, 50.0), "single-floor cost is unchanged (3-4-5 triangle, 50 m)");
    remove(oldPath.c_str());

    // a bad floor value is reported and treated as floor 0, the rest of the map still loads
    string badPath = writeTempFile("hons_bad_floor_map.txt",
        "# NODES\n0, A, 0, 0, upstairs\n1, B, 30, 40, 1\n# EDGES\n0, 1\n");
    SimulationEngine badEngine(10);
    check(data_loader::loadHospitalMap(badPath, badEngine) && badEngine.getGraph().nodeCount() == 2, "map with a bad floor value still loads");
    check(badEngine.getGraph().getNode(0).floor == 0 && badEngine.getGraph().getNode(1).floor == 1, "bad floor becomes 0, good one is kept");
    remove(badPath.c_str());

    // the project's real map
    if (filesystem::exists("data/hospital_map.txt")) {
        SimulationEngine real(20);
        data_loader::loadHospitalMap("data/hospital_map.txt", real);
        const HospitalGraph& rg = real.getGraph();
        bool twoFloors = rg.nodeCount() > 11 && rg.getNode(9).floor != rg.getNode(11).floor;
        check(twoFloors, "data/hospital_map.txt: the two elevator nodes (9 and 11) are on different floors");
        if (twoFloors) {
            double elevatorCost = -1;
            for (const Edge& e : rg.neighbors(9)) if (e.to == 11) elevatorCost = e.cost();
            check(near(elevatorCost, HospitalGraph::ELEVATOR_PENALTY), "data/hospital_map.txt: the elevator ride costs the elevator penalty, not 0");
        }
    }
}

static void testDeliveries() {
    cout << "\n--- bot deliveries and the event log ---\n";
    string path = writeTempFile("hons_two_floor_map2.txt", TWO_FLOOR_MAP);
    SimulationEngine engine(10);
    data_loader::loadHospitalMap(path, engine);
    remove(path.c_str());

    engine.getResourceManager().registerEquipment(701, 0);   // starts in the Lobby
    engine.getResourceManager().registerEquipment(702, 0);

    engine.scheduleDispatch(30, 701, 3);       // Lobby -> Ward, changes floor
    engine.scheduleDispatch(60, 701, 0);       // and back again, starting from the Ward
    engine.scheduleDispatch(90, 702, 4);       // unreachable destination
    engine.scheduleEvent(Event{100, 5000, EventType::EQUIPMENT_DISPATCH, 702});   // plain dispatch, default destination
    engine.runUntil(1440);

    const vector<EventLogEntry>& log = engine.getEventLog();
    int dispatches = 0, arrivals = 0;
    bool ordered = true;
    for (size_t i = 0; i < log.size(); i++) {
        if (log[i].type == "bot_dispatch") dispatches++;
        if (log[i].type == "bot_arrived") arrivals++;
        if (i > 0 && log[i].time < log[i - 1].time) ordered = false;
    }
    check(dispatches == 4 && arrivals == 4, "4 dispatches and 4 arrivals are logged");
    check(ordered, "log entries are in time order");

    const EventLogEntry& first = log[0];
    check(first.type == "bot_dispatch" && first.time == 30 && first.equipment_id == 701, "first entry: the t=30 dispatch of equipment 701");
    check(first.from_node == 0 && first.to_node == 3 && first.route_found, "it goes Lobby -> Ward and a route was found");
    check(first.path == vector<int>({0, 1, 2, 3}), "the logged path goes through both elevator nodes");
    check(near(first.cost, 20 + HospitalGraph::ELEVATOR_PENALTY + 20), "the logged cost includes the elevator penalty");
    check(near(first.seconds, first.cost / HospitalGraph::DEFAULT_SPEED), "the logged time is cost / walking speed");
    check(first.arrive_time == 30 + 1, "70 m-eq at 1.5 m/s is 47 s, so it arrives 1 minute later");

    const EventLogEntry* secondDispatch = nullptr;
    for (const auto& e : log) if (e.type == "bot_dispatch" && e.time == 60) secondDispatch = &e;
    check(secondDispatch && secondDispatch->from_node == 3 && secondDispatch->to_node == 0,
          "the return trip starts from the Ward, where the equipment was delivered");

    const EventLogEntry* unreachable = nullptr;
    for (const auto& e : log) if (e.type == "bot_dispatch" && e.time == 90) unreachable = &e;
    check(unreachable && !unreachable->route_found && unreachable->path.empty(), "an unreachable destination is logged as no route");
    check(unreachable && unreachable->arrive_time == 95, "with no route the bot falls back to the 5 minute estimate");

    const EventLogEntry* plain = nullptr;
    for (const auto& e : log) if (e.type == "bot_dispatch" && e.time == 100) plain = &e;
    check(plain && plain->to_node == 1, "a plain EQUIPMENT_DISPATCH event still delivers to node 1, as before");

    const auto* rec701 = engine.getResourceManager().getEquipment(701);
    check(rec701 && rec701->room_node_id == 0, "equipment 701 ends in the Lobby after its two trips");
    const auto* rec702 = engine.getResourceManager().getEquipment(702);
    check(rec702 && rec702->room_node_id == 1, "equipment 702 ends in node 1 after the plain dispatch");
}

static void testPatientEventsAndJson() {
    cout << "\n--- patient events and JSON export ---\n";
    SimulationEngine engine(10);
    engine.registerLocation("Lobby \"Main\"", 0, 0, 0, 1);    // a quote in a name has to be escaped
    engine.registerLocation("Ward", 1, 30, 40, 2);
    engine.addCorridor(0, 1);
    Patient p{201, "Test Patient", 10, 90, TriageLevel::RESUSCITATION, resource::NO_BED};
    engine.registerPatient(p);
    engine.scheduleEvent(Event{p.arrival_time, 9001, EventType::PATIENT_ARRIVAL, p.id});
    engine.runUntil(1440);

    const auto& log = engine.getEventLog();
    check(log.size() == 3, "arrival, bed assignment and discharge are logged (3 entries)");
    check(log.size() == 3 && log[0].type == "patient_arrival" && log[0].time == 10 && log[0].patient_id == 201 && log[0].triage_level == 1,
          "arrival entry has the time, patient and triage level");
    check(log.size() == 3 && log[1].type == "bed_assigned" && log[1].time == 15 && log[1].bed_id >= 0, "bed assigned 5 minutes after arrival");
    check(log.size() == 3 && log[2].type == "patient_discharged" && log[2].time == 195 && log[2].bed_id == log[1].bed_id, "discharged 180 minutes later from the same bed");

    ostringstream json;
    engine.writeEventLogJson(json);
    string text = json.str();
    check(!text.empty() && text.front() == '{', "JSON export starts with an object");
    check(text.find("\"nodes\"") != string::npos && text.find("\"edges\"") != string::npos && text.find("\"events\"") != string::npos,
          "JSON has nodes, edges and events");
    check(countOf(text, "\"floor\": 2") == 1 && countOf(text, "\"floor\": 1") == 1, "each node's floor is exported");
    check(text.find("\"elevator\": true") != string::npos, "the corridor between floors is marked as an elevator");
    check(text.find("Lobby \\\"Main\\\"") != string::npos, "quotes in names are escaped");
    check(countOf(text, "\"type\": \"patient_arrival\"") == 1 && countOf(text, "\"type\": \"bed_assigned\"") == 1, "events are exported");
    int open = countOf(text, "{"), close = countOf(text, "}");
    check(open == close && countOf(text, "[") == countOf(text, "]"), "braces and brackets are balanced");
}

static void testDispatchLoader() {
    cout << "\n--- delivery scenario file ---\n";
    string path = writeTempFile("hons_dispatches.csv",
        "# comment line\n"
        "time_minutes,equipment_id,destination_node\n"
        "10,801,2\n"
        "oops,not,numbers\n"
        "\n"
        "20, 802, 3\n");
    SimulationEngine engine(10);
    string mapPath = writeTempFile("hons_two_floor_map3.txt", TWO_FLOOR_MAP);
    data_loader::loadHospitalMap(mapPath, engine);
    remove(mapPath.c_str());
    engine.getResourceManager().registerEquipment(801, 0);
    engine.getResourceManager().registerEquipment(802, 0);
    check(data_loader::loadDispatches(path, engine), "scenario file loads");
    engine.runUntil(1440);
    int dispatches = 0;
    for (const auto& e : engine.getEventLog()) if (e.type == "bot_dispatch") dispatches++;
    check(dispatches == 2, "2 valid lines scheduled, the comment, header, blank and bad lines are skipped");
    remove(path.c_str());
    check(!data_loader::loadDispatches("this_file_does_not_exist.csv", engine), "a missing scenario file is not an error, it just returns false");
}

int main() {
    testFloorColumn();
    testDeliveries();
    testPatientEventsAndJson();
    testDispatchLoader();

    cout << "\n" << (failures == 0 ? "All floor, delivery and event log tests passed." : "Some tests FAILED.") << "\n";
    cout << "Failures: " << failures << "\n";
    return failures;
}
