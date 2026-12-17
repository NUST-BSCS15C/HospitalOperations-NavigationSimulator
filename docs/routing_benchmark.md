### Dijkstra vs A* on the two-floor hospital map (Member 2: Ayla Eman)

**Setup.** `data/hospital_map.txt` holds 24 locations on two floors (ids 0 to 10 on floor 1, ids 11 to 23 on floor 2) joined by 30 two-way corridors. The elevator link between nodes 9 and 11 is the only way to change floor. Costs are in metre-equivalents: a corridor costs its straight-line length and an elevator ride costs 30 (`ELEVATOR_PENALTY`) per floor climbed. The A* heuristic is the straight-line distance plus 30 per floor still to climb, which never overestimates, so both algorithms return the same cost. Both use the same hand-written min-heap. Measured with `tests/test_routing_benchmark.cpp`, g++ 13.3 at `-O2`, on a 2-vCPU Intel Xeon @ 2.30 GHz. "Nodes" is the number of nodes settled before the search stopped. Times are wall-clock microseconds per query, averaged over repeated queries. The timed routes are picked by position in the node list (first to last, first to middle, and so on), so the test works on any map.

**Selected routes** (20,000 queries each)

| Route | Path cost (m) | Dijkstra nodes | A* nodes | Dijkstra (us/query) | A* (us/query) |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Ambulance_Bay -> Doctors_Station | 95.00 | 15 | 6 | 0.400 | 0.363 |
| Ambulance_Bay -> Surgical_ICU | 98.03 | 17 | 10 | 0.418 | 0.376 |
| Radiology_CT_MRI -> Ward_North_A | 70.00 | 18 | 7 | 0.440 | 0.371 |
| Doctors_Station -> Triage_Station | 80.00 | 21 | 5 | 0.478 | 0.304 |
| Triage_Station -> Ward_South_B | 105.00 | 21 | 12 | 0.477 | 0.519 |
| Ambulance_Bay -> AGV_Robotics_Depot | 60.00 | 9 | 7 | 0.258 | 0.303 |

**All 552 ordered pairs** (200 sweeps for timing)

| Metric | Dijkstra | A* |
| :--- | ---: | ---: |
| Avg nodes explored | 13.00 | 6.31 |
| Avg time (us/query) | 0.372 | 0.391 |

A* explored 51.5% fewer nodes on average, and fewer than Dijkstra on 521 of 552 routes.

**Observations**
* Dijkstra and A* returned the same path cost on every one of the 552 routes, as expected for an admissible heuristic. The test fails if they ever differ.
* A* explored about half as many nodes (13.00 vs 6.31 on average) and never more than Dijkstra. The node counts are deterministic and identical on every run.
* **Wall-clock time shows no gain at this size.** Over 7 runs the all-pairs average was 0.366 to 0.382 us per query for Dijkstra and 0.381 to 0.394 us for A*, so A* was about the same to roughly 4% slower. On the six selected routes A* was faster on four (biggest win: Doctors_Station to Triage_Station, 5 nodes against 21) and slower on two (Triage_Station to Ward_South_B, 12 nodes against 21, and Ambulance_Bay to AGV_Robotics_Depot, 7 against 9), so pruning alone does not decide the winner. A likely reason is that the heuristic adds a square root for every corridor examined, which costs about as much as the node expansions it saves on a graph this small; we did not profile that separately.
* At 24 nodes both algorithms finish in well under a microsecond, so the choice does not affect simulation speed. The node-count reduction is the figure that should translate into a time saving on a much larger map.
* This replaces the earlier numbers measured on the 20-node single-floor map, where A* was about 9% faster. The map and the elevator cost both changed.

**Reproduce** (from the repo root; the program exits non-zero if any map or routing check fails):

```
g++ -std=c++17 -O2 -Wall -Wextra -Iinclude src/Directory.cpp src/EventQueue.cpp src/HospitalGraph.cpp src/ResourceManager.cpp src/TriageEngine.cpp src/SimulationEngine.cpp tests/test_routing_benchmark.cpp -o bench_routing
./bench_routing
```
