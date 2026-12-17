// test_routing_benchmark.cpp
// Member 2 (Ayla): checks the floor plan in data/hospital_map.txt and benchmarks Dijkstra
// against A* on it. The map is read by the same loader the simulation uses. Nothing here is
// tied to one particular map: the routes that get timed are picked from whatever map is loaded,
// so the team can change the hospital layout without breaking this test.
//
// Build (from the repo root), all on one line:
//   g++ -std=c++17 -O2 -Wall -Wextra -Iinclude src/Directory.cpp src/EventQueue.cpp src/HospitalGraph.cpp src/ResourceManager.cpp src/TriageEngine.cpp src/SimulationEngine.cpp tests/test_routing_benchmark.cpp -o bench_routing
// Run:    ./bench_routing            (or ./bench_routing path/to/map.txt)
//
// Exit code is 0 only when every check passes. The timing numbers are printed as
// markdown tables so they can be pasted straight into the report.

#include "DataLoader.hpp"
#include "HospitalGraph.hpp"
#include "SimulationEngine.hpp"

#include <chrono>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <string>
#include <utility>
#include <vector>

static int failures = 0;

static void check(bool condition, const std::string& what) {
    if (!condition) {
        std::cout << "[FAIL] " << what << "\n";
        failures++;
    }
}

using Clock = std::chrono::steady_clock;

// microseconds per query, averaged over `reps` repeated queries
template <typename Fn>
static double microsPerQuery(Fn query, int reps, double& sink) {
    auto t0 = Clock::now();
    for (int i = 0; i < reps; i++) {
        sink += query().totalCost;   // keeps the optimiser from removing the call
    }
    auto t1 = Clock::now();
    double us = std::chrono::duration<double, std::micro>(t1 - t0).count();
    return us / reps;
}

int main(int argc, char** argv) {
    const std::string mapFile = (argc > 1) ? argv[1] : "data/hospital_map.txt";

    SimulationEngine engine(20);
    if (!data_loader::loadHospitalMap(mapFile, engine)) {
        std::cout << "[FAIL] could not load " << mapFile << " (run from the repo root)\n";
        return 1;
    }
    const HospitalGraph& g = engine.getGraph();
    const int n = g.nodeCount();

    // ---------------- structural checks ----------------
    check(n >= 15, "map has at least 15 nodes (found " + std::to_string(n) + ")");

    int corridors = 0;
    for (int u = 0; u < n; u++) corridors += (int)g.neighbors(u).size();
    corridors /= 2;   // every corridor is stored in both directions

    int floors = 0;
    {
        std::vector<int> seen;
        for (int i = 0; i < n; i++) {
            int f = g.getNode(i).floor;
            bool known = false;
            for (int k : seen) if (k == f) known = true;
            if (!known) seen.push_back(f);
        }
        floors = (int)seen.size();
    }

    // ---------------- all pairs: correctness + totals ----------------
    long long pairs = 0, dijExploredSum = 0, astExploredSum = 0, astStrictlyFewer = 0;
    double sink = 0;
    for (int s = 0; s < n; s++) {
        for (int t = 0; t < n; t++) {
            if (s == t) continue;
            PathResult d = g.dijkstra(s, t);
            PathResult a = g.aStar(s, t);
            std::string pair = g.getNode(s).name + " -> " + g.getNode(t).name;
            check(d.found && a.found, "route exists: " + pair);
            if (!d.found || !a.found) continue;
            check(std::fabs(d.totalCost - a.totalCost) < 1e-9, "Dijkstra and A* agree on cost: " + pair);
            check(d.path.front() == s && d.path.back() == t, "Dijkstra path ends are right: " + pair);
            check(a.path.front() == s && a.path.back() == t, "A* path ends are right: " + pair);
            check(a.nodesExplored <= d.nodesExplored + 0, "A* explores no more nodes than Dijkstra: " + pair);
            pairs++;
            dijExploredSum += d.nodesExplored;
            astExploredSum += a.nodesExplored;
            if (a.nodesExplored < d.nodesExplored) astStrictlyFewer++;
        }
    }

    // timing for the all-pairs sweep: run the whole sweep several times and average
    const int sweeps = 200;
    auto sweepTime = [&](bool useAStar) {
        auto t0 = Clock::now();
        for (int k = 0; k < sweeps; k++) {
            for (int s = 0; s < n; s++)
                for (int t = 0; t < n; t++)
                    if (s != t) sink += (useAStar ? g.aStar(s, t) : g.dijkstra(s, t)).totalCost;
        }
        auto t1 = Clock::now();
        return std::chrono::duration<double, std::micro>(t1 - t0).count() / ((double)sweeps * pairs);
    };
    double dijAllUs = sweepTime(false);
    double astAllUs = sweepTime(true);

    // ---------------- report ----------------
    std::cout << "Map: " << mapFile << " | " << n << " nodes, " << corridors << " corridors, " << floors
              << (floors == 1 ? " floor" : " floors") << "\n\n";

    // a few routes across the whole building, picked by position in the node list so they exist
    // in any map: first to last, first to middle, quarter to three quarters, and so on
    std::vector<std::pair<int, int>> routes = {
        {0, n - 1}, {0, n / 2}, {n / 4, (3 * n) / 4}, {n - 1, 1}, {1, n - 2}, {0, n / 3}};
    const int reps = 20000;

    std::cout << "### Selected routes (" << reps << " queries each)\n\n";
    std::cout << "| Route | Path cost (m) | Dijkstra nodes | A* nodes | Dijkstra (us/query) | A* (us/query) |\n";
    std::cout << "| :--- | ---: | ---: | ---: | ---: | ---: |\n";
    for (const auto& r : routes) {
        int s = r.first, t = r.second;
        if (s == t) continue;
        PathResult d = g.dijkstra(s, t), a = g.aStar(s, t);
        double dUs = microsPerQuery([&] { return g.dijkstra(s, t); }, reps, sink);
        double aUs = microsPerQuery([&] { return g.aStar(s, t); }, reps, sink);
        std::cout << "| " << g.getNode(s).name << " -> " << g.getNode(t).name << " | " << std::fixed << std::setprecision(2)
                  << d.totalCost << " | " << d.nodesExplored << " | " << a.nodesExplored << " | "
                  << std::setprecision(3) << dUs << " | " << aUs << " |\n";
    }

    double dijAvgNodes = (double)dijExploredSum / pairs;
    double astAvgNodes = (double)astExploredSum / pairs;
    std::cout << "\n### All " << pairs << " ordered pairs (" << sweeps << " sweeps for timing)\n\n";
    std::cout << "| Metric | Dijkstra | A* |\n| :--- | ---: | ---: |\n";
    std::cout << std::fixed << std::setprecision(2);
    std::cout << "| Avg nodes explored | " << dijAvgNodes << " | " << astAvgNodes << " |\n";
    std::cout << std::setprecision(3);
    std::cout << "| Avg time (us/query) | " << dijAllUs << " | " << astAllUs << " |\n";
    std::cout << std::setprecision(1);
    std::cout << "\nA* explored " << (100.0 * (1.0 - astAvgNodes / dijAvgNodes)) << "% fewer nodes on average, and fewer "
              << "than Dijkstra on " << astStrictlyFewer << " of " << pairs << " routes.\n";
    std::cout << "(sink=" << sink << ")\n";

    if (failures == 0) std::cout << "\nAll routing map checks passed.\n";
    else std::cout << "\n" << failures << " check(s) FAILED.\n";
    return failures == 0 ? 0 : 1;
}
