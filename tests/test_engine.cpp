#include "Directory.hpp"
#include "EventQueue.hpp"
<<<<<<< HEAD
#include "SimulationEngine.hpp"
#include "Types.hpp"
#include <iostream>
#include <cassert>

void test_directory() {
    Directory dir;
    dir.insert("ICU_A", 101);
    dir.insert("ICU_B", 102);
    dir.insert("Triage", 201);

    auto exact = dir.searchExact("ICU_A");
    assert(exact.size() == 1 && exact[0] == 101);

    auto prefix = dir.searchPrefix("ICU");
    assert(prefix.size() == 2);

    assert(dir.remove("ICU_A", 101));
    assert(dir.searchExact("ICU_A").empty());
    std::cout << "Directory unit tests passed successfully!\n";
}

void test_event_queue() {
    EventQueue eq;
    eq.push(Event{50, 1, EventType::PATIENT_ARRIVAL, 10});
    eq.push(Event{20, 2, EventType::EQUIPMENT_DISPATCH, 5});
    eq.push(Event{50, 3, EventType::BED_ASSIGNED, 10});

    assert(eq.size() == 3);
    Event e1 = eq.pop();
    assert(e1.event_time == 20 && e1.event_id == 2);

    Event e2 = eq.pop();
    assert(e2.event_time == 50 && e2.event_id == 1);

    Event e3 = eq.pop();
    assert(e3.event_time == 50 && e3.event_id == 3);
    assert(eq.empty());
    std::cout << "EventQueue unit tests passed successfully!\n";
}

void test_simulation_engine() {
    SimulationEngine engine(10);

    engine.registerLocation("Entrance", 0, 0.0, 0.0);
    engine.registerLocation("Ward_A", 1, 30.0, 40.0); // distance = 50.0m
    engine.addCorridor(0, 1);

    Patient p1{1001, "Test Patient", 0, 85, TriageLevel::EMERGENT, resource::NO_BED};
    engine.registerPatient(p1);

    engine.getResourceManager().registerEquipment(501, 0);

    // Schedule arrival and equipment dispatch
    engine.scheduleEvent(Event{0, 100, EventType::PATIENT_ARRIVAL, 1001});
    engine.scheduleEvent(Event{10, 101, EventType::EQUIPMENT_DISPATCH, 501});

    // Step through the timeline
    assert(engine.step()); // Arrival at t=0
    assert(engine.getCurrentTime() == 0);
    assert(engine.getTriageEngine().hasReadyPatient());

    assert(engine.step()); // Bed assigned at t=5 (scheduled by arrival)
    assert(engine.getCurrentTime() == 5);

    assert(engine.step()); // Equipment dispatch at t=10
    assert(engine.getCurrentTime() == 10);
    const auto* eqRec = engine.getResourceManager().getEquipment(501);
    assert(eqRec != nullptr && eqRec->status == resource::EquipmentStatus::IN_TRANSIT);

    // Run remaining cascade (Bot arrival + Discharge)
    engine.runUntil(300);
    assert(engine.getCurrentTime() >= 185);
    assert(eqRec->status == resource::EquipmentStatus::IN_USE);

    std::cout << "SimulationEngine integration tests passed successfully!\n";
}

int main() {
    test_directory();
    test_event_queue();
    test_simulation_engine();
    std::cout << "All Member 4 engine and integration tests passed!\n";
=======
#include "Types.hpp"
#include <iostream>
#include <cassert>
#include <algorithm>
#include <stdexcept>
int main() {
    // -------------------------------------------------------------------------
    // 1. Directory Tests
    // -------------------------------------------------------------------------
    Directory dir;

    dir.insert("Cardiology", 101);
    dir.insert("Cardiology", 102);
    dir.insert("Cardiac Ward", 103);
    dir.insert("Casualty", 104);
    dir.insert("Radiology", 201);

    auto cardio = dir.searchExact("Cardiology");
    assert(cardio.size() == 2);
    assert((cardio[0] == 101 && cardio[1] == 102) || (cardio[0] == 102 && cardio[1] == 101));

    auto cardPrefix = dir.searchPrefix("Card");
    assert(cardPrefix.size() == 3);

    auto casPrefix = dir.searchPrefix("Cas");
    assert(casPrefix.size() == 1 && casPrefix[0] == 104);

    assert(dir.searchExact("Neurology").empty());
    assert(dir.searchPrefix("Z").empty());

    bool removedOne = dir.remove("Cardiology", 101);
    assert(removedOne);
    assert(dir.searchExact("Cardiology").size() == 1);
    assert(dir.searchExact("Cardiology")[0] == 102);
    assert(dir.searchExact("Cardiac Ward").size() == 1);

    dir.remove("Cardiology", 102);
    assert(dir.searchExact("Cardiology").empty());
    assert(dir.searchPrefix("Card").size() == 1);

    std::cout << "All Directory unit tests passed successfully!\n";

    // -------------------------------------------------------------------------
    // 2. EventQueue Tests
    // -------------------------------------------------------------------------
    EventQueue eq;
    assert(eq.empty());
    assert(eq.size() == 0);

    // Push events out of chronological order
    eq.push(Event{105, 10, EventType::PATIENT_DISCHARGED, 101});
    eq.push(Event{45, 2, EventType::PATIENT_ARRIVAL, 102});
    eq.push(Event{12, 5, EventType::EQUIPMENT_DISPATCH, 501});
    eq.push(Event{45, 8, EventType::BED_ASSIGNED, 102}); // Identical timestamp (45), tie-breaker by event_id

    assert(eq.size() == 4);
    assert(!eq.empty());

    // 1st pop: smallest event_time (12)
    Event e1 = eq.pop();
    assert(e1.event_time == 12 && e1.event_id == 5);

    // 2nd pop: event_time 45, lower id (2)
    Event e2 = eq.pop();
    assert(e2.event_time == 45 && e2.event_id == 2);

    // 3rd pop: event_time 45, higher id (8)
    Event e3 = eq.pop();
    assert(e3.event_time == 45 && e3.event_id == 8);

    // 4th pop: latest event_time (105)
    Event e4 = eq.pop();
    assert(e4.event_time == 105 && e4.event_id == 10);

    assert(eq.empty());
    assert(eq.size() == 0);

    // Exception handling check on empty pop
    bool exceptionCaught = false;
    try {
        eq.pop();
    } catch (const std::runtime_error&) {
        exceptionCaught = true;
    }
    assert(exceptionCaught);

    std::cout << "All EventQueue unit tests passed successfully!\n";
>>>>>>> feat-triage
    return 0;
}