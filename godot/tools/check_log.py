#!/usr/bin/env python3
"""Checks that a sim_events.json file has everything the Godot replay reads.

Usage: python3 tools/check_log.py [path/to/sim_events.json]
Exit code 0 = fine, 1 = a problem was found (each one is printed).
"""
import json
import sys

REQUIRED = {
    "patient_arrival": ["t", "patient", "name", "level"],
    "bed_assigned": ["t", "patient", "bed"],
    "patient_discharged": ["t", "patient", "bed"],
    "bot_dispatch": ["t", "equipment", "found", "path", "cost"],
    "bot_arrived": ["t", "equipment", "node"],
}


def main(path):
    problems = []
    with open(path, encoding="utf-8") as f:
        data = json.load(f)

    for key in ("simulation_time", "bed_capacity", "nodes", "edges", "events"):
        if key not in data:
            problems.append("missing top-level key: " + key)
    if problems:
        return problems

    ids = set()
    for n in data["nodes"]:
        for key in ("id", "name", "x", "y", "floor"):
            if key not in n:
                problems.append("node %r missing %s" % (n, key))
        ids.add(n.get("id"))
    edge_pairs = set()
    for e in data["edges"]:
        for key in ("from", "to", "elevator"):
            if key not in e:
                problems.append("edge %r missing %s" % (e, key))
        if e.get("from") not in ids or e.get("to") not in ids:
            problems.append("edge %r uses an unknown node" % (e,))
        edge_pairs.add((e.get("from"), e.get("to")))
        edge_pairs.add((e.get("to"), e.get("from")))

    last_t = -1
    for e in data["events"]:
        kind = e.get("type")
        if kind not in REQUIRED:
            problems.append("unknown event type %r" % kind)
            continue
        for key in REQUIRED[kind]:
            if key not in e:
                problems.append("%s event missing %s: %r" % (kind, key, e))
        if e.get("t", 0) < last_t:
            problems.append("events not in time order at %r" % (e,))
        last_t = max(last_t, e.get("t", 0))
        if kind == "bot_dispatch" and e.get("found"):
            path_ids = e["path"]
            if len(path_ids) < 1:
                problems.append("empty path in %r" % (e,))
            for a, b in zip(path_ids, path_ids[1:]):
                if (a, b) not in edge_pairs:
                    problems.append("path step %d->%d is not a corridor" % (a, b))

    # every discharged or bed-assigned patient must have arrived first
    arrived = set()
    for e in data["events"]:
        if e.get("type") == "patient_arrival":
            arrived.add(e["patient"])
        elif e.get("type") in ("bed_assigned", "patient_discharged"):
            if e["patient"] not in arrived:
                problems.append("patient %s used before arriving" % e["patient"])
    return problems


if __name__ == "__main__":
    target = sys.argv[1] if len(sys.argv) > 1 else "sim_events.json"
    found = main(target)
    for line in found:
        print("PROBLEM:", line)
    if not found:
        print("OK:", target)
    sys.exit(1 if found else 0)
