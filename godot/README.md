# HONS hospital replay (Godot 4)

A 3D, isometric replay of the C++ simulation. Godot does not simulate anything: it reads
`sim_events.json` and plays back the patients, beds and bot deliveries the simulation produced,
so every bot route you see was computed by `HospitalGraph` (Dijkstra).

## Run it
1. Build and run the simulation from the repo root. It writes `logs/sim_events.json`:
   `g++ -std=c++17 -Iinclude src/*.cpp -o hons_sim && ./hons_sim`
2. Copy `logs/sim_events.json` into this `godot/` folder (a sample is already here).
3. Install Godot 4.2 or newer (the standard version, not .NET), choose **Import**, and pick
   `godot/project.godot`. Press **F5**.

## Controls
W A S D move, mouse wheel zoom, Q / E rotate, Space pause. The floor buttons on the left show
one floor (and the floors below it) or the whole building. The 1x, 3x and 8x buttons change replay speed, and Reset view puts the camera back.

## Check a log file
`python3 tools/check_log.py sim_events.json` verifies the file has every field the replay reads.

## Recording
Project menu > Tools, or the Movie Maker button (top right of the editor), writes an AVI. OBS also works.
