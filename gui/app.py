import json
import os
import math
import random
import tkinter as tk
from tkinter import ttk, messagebox

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, ".."))

MAP_PATH = os.path.join(PROJECT_ROOT, "data", "hospital_map.txt")
PATIENTS_PATH = os.path.join(PROJECT_ROOT, "data", "patients.csv")

<<<<<<< HEAD
class ModernHospitalApp(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("Hospital Operations & Navigation Simulator (HONS)")
        self.geometry("1300x860")
        self.minsize(1050, 750)
        self.configure(bg="#0B132B")
=======
class ModernHONSApp(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("HONS - Hospital Operations & Spatial Intelligence Platform")
        self.geometry("1400x900")
        self.minsize(1150, 780)
        self.configure(bg="#070D18")
>>>>>>> feat-triage

        self.nodes, self.edges, self.adj = self.load_map(MAP_PATH)
        self.bed_capacity = 25
        self.sim_clock = 0
        self.sim_speed = 1
        self.is_running = True
<<<<<<< HEAD

        self.node_occupancy = {nid: 0 for nid in self.nodes}
=======
        self.active_inspected_node = None
        self.code_blue_active = False

        # Node occupancy & inventory tracking
        self.node_occupancy = {nid: 0 for nid in self.nodes}
        self.node_equipment = {
            6: ["CT Scanner", "X-Ray Portable"],
            7: ["Ventilator Unit #4"],
            8: ["Spare Wheelchair #12", "Crash Cart A"],
            12: ["Dialysis Machine", "Multiparam Monitor"],
            15: ["Anesthesia Rig #2"],
            20: ["Sterile Laparotomy Kit", "Infusion Pumps"]
        }

>>>>>>> feat-triage
        self.patients = self.load_initial_patients()
        for p in self.patients:
            if p["status"] == "Admitted":
                self.node_occupancy[p["room"]] = self.node_occupancy.get(p["room"], 0) + 1

        # AGV Autonomous Delivery Fleet
        self.bots = [
<<<<<<< HEAD
            {"id": 1, "name": "AGV-Alpha", "curr_node": 8, "target_node": None, "path": [], "path_idx": 0, "progress": 0.0, "status": "IDLE", "payload": "Defibrillator", "color": "#00F0FF"},
            {"id": 2, "name": "AGV-Beta",  "curr_node": 7, "target_node": None, "path": [], "path_idx": 0, "progress": 0.0, "status": "IDLE", "payload": "Emergency Plasma", "color": "#FFE600"},
            {"id": 3, "name": "AGV-Gamma", "curr_node": 20,"target_node": None, "path": [], "path_idx": 0, "progress": 0.0, "status": "IDLE", "payload": "Surgical Trays",  "color": "#FF0055"}
=======
            {"id": 1, "name": "AGV-01 (Echo)", "curr_node": 8, "target_node": None, "path": [], "path_idx": 0, "progress": 0.0, "status": "IDLE", "payload": "Defibrillator", "color": "#00F5FF"},
            {"id": 2, "name": "AGV-02 (Viper)", "curr_node": 7, "target_node": None, "path": [], "path_idx": 0, "progress": 0.0, "status": "IDLE", "payload": "O-Neg Blood Pack", "color": "#FFD000"},
            {"id": 3, "name": "AGV-03 (Titan)", "curr_node": 20, "target_node": None, "path": [], "path_idx": 0, "progress": 0.0, "status": "IDLE", "payload": "Surgical Trays", "color": "#FF0055"}
>>>>>>> feat-triage
        ]

        self.apply_theme()
        self.build_ui()
        self.after(33, self.simulation_tick)

    def apply_theme(self):
        self.style = ttk.Style()
        self.style.theme_use("clam")
<<<<<<< HEAD
        self.style.configure(".", background="#0B132B", foreground="#F8FAFC", font=("Segoe UI", 10))
        self.style.configure("TNotebook", background="#0B132B", borderwidth=0)
        self.style.configure("TNotebook.Tab", background="#1C2541", foreground="#8D99AE", padding=[14, 7], font=("Segoe UI", 9, "bold"))
        self.style.map("TNotebook.Tab", background=[("selected", "#3A86FF")], foreground=[("selected", "#FFFFFF")])

        self.style.configure("Treeview", background="#1C2541", foreground="#F8FAFC", fieldbackground="#1C2541", rowheight=28, borderwidth=0)
        self.style.configure("Treeview.Heading", background="#283747", foreground="#38BDF8", font=("Segoe UI", 9, "bold"))
        self.style.map("Treeview", background=[("selected", "#3A86FF")])

        self.style.configure("Accent.TButton", background="#3A86FF", foreground="#FFFFFF", font=("Segoe UI", 9, "bold"), borderwidth=0, padding=[8, 5])
        self.style.map("Accent.TButton", background=[("active", "#2563EB")])
        self.style.configure("Danger.TButton", background="#E63946", foreground="#FFFFFF", font=("Segoe UI", 9, "bold"), borderwidth=0, padding=[8, 5])
=======

        self.style.configure(".", background="#070D18", foreground="#E2E8F0", font=("Segoe UI", 10))
        self.style.configure("TNotebook", background="#070D18", borderwidth=0)
        self.style.configure("TNotebook.Tab", background="#0F172A", foreground="#64748B", padding=[16, 9], font=("Segoe UI", 9, "bold"))
        self.style.map("TNotebook.Tab", background=[("selected", "#2563EB")], foreground=[("selected", "#FFFFFF")])

        self.style.configure("Treeview", background="#0B132B", foreground="#F8FAFC", fieldbackground="#0B132B", rowheight=30, borderwidth=0)
        self.style.configure("Treeview.Heading", background="#1E293B", foreground="#38BDF8", font=("Segoe UI", 9, "bold"), relief="flat")
        self.style.map("Treeview", background=[("selected", "#1D4ED8")])

        self.style.configure("Primary.TButton", background="#2563EB", foreground="#FFFFFF", font=("Segoe UI", 9, "bold"), borderwidth=0, padding=[10, 6])
        self.style.map("Primary.TButton", background=[("active", "#1D4ED8")])

        self.style.configure("CodeBlue.TButton", background="#DC2626", foreground="#FFFFFF", font=("Segoe UI", 9, "bold"), borderwidth=0, padding=[10, 6])
        self.style.map("CodeBlue.TButton", background=[("active", "#991B1B")])
>>>>>>> feat-triage

    def load_map(self, path):
        nodes, edges, adj = {}, [], {}
        if os.path.exists(path):
            with open(path, "r", encoding="utf-8") as f:
                raw_lines = [line.strip() for line in f if line.strip() and not line.strip().startswith("#")]

            for line in raw_lines:
                parts = [t.strip(",") for t in line.replace(",", " ").split() if t.strip(",")]
                if not parts: continue
                if len(parts) == 4:
                    try:
                        nid = int(parts[0])
<<<<<<< HEAD
                        # Node IDs <= 10 belong to Level 1, > 10 to Level 2
=======
>>>>>>> feat-triage
                        floor = 1 if nid <= 10 else 2
                        nodes[nid] = {"name": parts[1], "x": float(parts[2]), "y": float(parts[3]), "floor": floor}
                        adj[nid] = []
                    except ValueError: pass
                elif len(parts) in (2, 3):
                    try:
                        u, v = int(parts[0]), int(parts[1])
                        edges.append((u, v))
                    except ValueError: pass

        if not nodes:
            fallback = [
                (0, "Ambulance_Bay", 0.0, 10.0, 1), (1, "Triage_Station", 15.0, 10.0, 1),
                (2, "Resuscitation_Bay", 15.0, 20.0, 1), (6, "Radiology_CT_MRI", 35.0, 10.0, 1),
                (9, "Central_Elevator_L1", 50.0, 10.0, 1), (11, "Central_Elevator_L2", 50.0, 10.0, 2),
                (12, "Surgical_ICU", 35.0, 20.0, 2), (18, "Ward_North_A", 65.0, 20.0, 2)
            ]
            for nid, name, x, y, fl in fallback:
                nodes[nid] = {"name": name, "x": x, "y": y, "floor": fl}
                adj[nid] = []
            edges = [(0, 1), (1, 2), (1, 6), (6, 9), (9, 11), (11, 12), (11, 18)]

        for u, v in edges:
            if u not in adj: adj[u] = []
            if v not in adj: adj[v] = []
            adj[u].append(v)
            adj[v].append(u)

        return nodes, edges, adj

    def load_initial_patients(self):
        patients = []
        if os.path.exists(PATIENTS_PATH):
            with open(PATIENTS_PATH, "r", encoding="utf-8") as f:
                header = True
                for line in f:
                    if header: header = False; continue
                    p = [x.strip() for x in line.split(",")]
                    if len(p) >= 5:
                        pid, name, arr, sev, esi = int(p[0]), p[1], int(p[2]), int(p[3]), int(p[4])
                        target_room = 12 if esi == 1 else (2 if esi == 2 else (18 if esi == 3 else 1))
                        dept = "ICU" if target_room == 12 else ("Trauma" if target_room == 2 else ("Ward" if target_room == 18 else "Triage"))
                        patients.append({
                            "id": pid, "name": name, "esi": esi, "dept": dept,
                            "room": target_room, "status": "Admitted" if esi <= 3 else "Waiting"
                        })
        if not patients:
            cohort = [
                (101, "Amina Khan", 1, 12, "ICU", "Admitted"),
                (102, "Bilal Ahmed", 4, 1, "Triage", "Waiting"),
                (103, "Chaudhary Latif", 2, 2, "Trauma", "Admitted"),
                (104, "Erum Sheikh", 2, 18, "Ward", "Admitted"),
                (105, "Fahad Mustafa", 3, 19, "Ward", "Admitted")
            ]
            for pid, name, esi, room, dept, status in cohort:
                patients.append({"id": pid, "name": name, "esi": esi, "room": room, "dept": dept, "status": status})
        return patients

    def build_ui(self):
<<<<<<< HEAD
        header = tk.Frame(self, bg="#1C2541", padx=14, pady=10)
        header.pack(fill="x")
        tk.Label(header, text="HONS CLINICAL COMMAND CENTER (Real-World Architecture)", font=("Segoe UI", 12, "bold"), fg="#38BDF8", bg="#1C2541").pack(side="left")

        self.lbl_clock = tk.Label(header, text="Sim Clock: 00:00", font=("Consolas", 11, "bold"), fg="#FCD34D", bg="#1C2541")
        self.lbl_clock.pack(side="left", padx=30)

        self.lbl_beds = tk.Label(header, text="", font=("Segoe UI", 11, "bold"), fg="#4ADE80", bg="#1C2541")
        self.lbl_beds.pack(side="right")
        self.update_bed_header()

        self.main_notebook = ttk.Notebook(self)
        self.main_notebook.pack(fill="both", expand=True, padx=8, pady=6)

        self.tab_map = tk.Frame(self.main_notebook, bg="#0B132B")
        self.tab_patients = tk.Frame(self.main_notebook, bg="#0B132B")

        self.main_notebook.add(self.tab_map, text="🗺️  Multi-Floor Map & AGV Logistics")
=======
        # 1. Top HUD Metric Banner
        hud = tk.Frame(self, bg="#0F172A", padx=16, pady=10)
        hud.pack(fill="x")

        tk.Label(hud, text="HONS SPATIAL INTELLIGENCE CONSOLE", font=("Segoe UI", 12, "bold"), fg="#38BDF8", bg="#0F172A").pack(side="left")

        self.hud_clock = tk.Label(hud, text="TIME: 00:00", font=("Consolas", 10, "bold"), fg="#FCD34D", bg="#1E293B", padx=8, pady=3)
        self.hud_clock.pack(side="left", padx=15)

        self.hud_alert = tk.Label(hud, text="STATUS: NORMAL", font=("Segoe UI", 9, "bold"), fg="#10B981", bg="#1E293B", padx=8, pady=3)
        self.hud_alert.pack(side="left", padx=5)

        self.hud_agvs = tk.Label(hud, text="AGVs ACTIVE: 0/3", font=("Segoe UI", 9, "bold"), fg="#38BDF8", bg="#1E293B", padx=8, pady=3)
        self.hud_agvs.pack(side="left", padx=5)

        self.hud_beds = tk.Label(hud, text="", font=("Segoe UI", 9, "bold"), fg="#4ADE80", bg="#1E293B", padx=8, pady=3)
        self.hud_beds.pack(side="right")
        self.update_hud()

        # 2. Main Tabbed Container
        self.main_notebook = ttk.Notebook(self)
        self.main_notebook.pack(fill="both", expand=True, padx=8, pady=6)

        self.tab_map = tk.Frame(self.main_notebook, bg="#070D18")
        self.tab_patients = tk.Frame(self.main_notebook, bg="#070D18")

        self.main_notebook.add(self.tab_map, text="🗺️  Floorplan, AGVs & Telemetry")
>>>>>>> feat-triage
        self.main_notebook.add(self.tab_patients, text="📋  Patient Intake & Priority Triage")

        self.build_map_tab()
        self.build_patients_tab()

<<<<<<< HEAD
    def update_bed_header(self):
        admitted = sum(1 for p in self.patients if p["status"] == "Admitted")
        color = "#F87171" if admitted >= self.bed_capacity else "#4ADE80"
        self.lbl_beds.config(text=f"Total Beds: {admitted} / {self.bed_capacity} Occupied", fg=color)

    # ---------------- FLOOR PLAN TABS ----------------
    def build_map_tab(self):
        ctrl = tk.Frame(self.tab_map, bg="#1C2541", padx=10, pady=6)
        ctrl.pack(fill="x")

        self.btn_pause = ttk.Button(ctrl, text="⏸ Pause", width=9, command=self.toggle_pause)
        self.btn_pause.pack(side="left", padx=4)
        ttk.Button(ctrl, text="⏩ Fast (2x)", width=9, command=lambda: self.set_speed(2)).pack(side="left", padx=2)
        ttk.Button(ctrl, text="▶ Normal (1x)", width=11, command=lambda: self.set_speed(1)).pack(side="left", padx=2)
        ttk.Separator(ctrl, orient="vertical").pack(side="left", fill="y", padx=8)

        ttk.Button(ctrl, text="🤖 Dispatch AGV", style="Accent.TButton", command=self.dispatch_random_bot).pack(side="left", padx=4)
        ttk.Button(ctrl, text="🚨 Simulate Code Blue / Surge", style="Danger.TButton", command=self.spawn_surge_patient).pack(side="left", padx=4)

        # Sub-Notebook for Floors
        self.floor_notebook = ttk.Notebook(self.tab_map)
        self.floor_notebook.pack(fill="both", expand=True, padx=4, pady=4)

        self.canvas_l1 = tk.Canvas(self.floor_notebook, bg="#050C1A", highlightthickness=0)
        self.canvas_l2 = tk.Canvas(self.floor_notebook, bg="#050C1A", highlightthickness=0)
        self.canvas_all = tk.Canvas(self.floor_notebook, bg="#050C1A", highlightthickness=0)

        self.floor_notebook.add(self.canvas_l1, text="🏢 Level 1: Emergency & Diagnostic Wing")
        self.floor_notebook.add(self.canvas_l2, text="🏥 Level 2: Surgical & Inpatient Pavilion")
        self.floor_notebook.add(self.canvas_all, text="🌐 Full Multi-Floor Topology")
=======
    def update_hud(self):
        admitted = sum(1 for p in self.patients if p["status"] == "Admitted")
        pct = int((admitted / self.bed_capacity) * 100)
        color = "#F87171" if admitted >= self.bed_capacity else ("#FBBF24" if pct > 75 else "#4ADE80")
        self.hud_beds.config(text=f"BED OCCUPANCY: {admitted}/{self.bed_capacity} ({pct}%)", fg=color)

        active_bots = sum(1 for b in self.bots if b["status"] == "MOVING")
        self.hud_agvs.config(text=f"AGVs IN-TRANSIT: {active_bots}/{len(self.bots)}")

    # ---------------- MAP TAB ----------------
    def build_map_tab(self):
        # Action Command Strip
        strip = tk.Frame(self.tab_map, bg="#0F172A", padx=10, pady=8)
        strip.pack(fill="x")

        # Playback Controls
        self.btn_pause = ttk.Button(strip, text="⏸ Pause", width=9, command=self.toggle_pause)
        self.btn_pause.pack(side="left", padx=3)
        ttk.Button(strip, text="▶ 1x", width=6, command=lambda: self.set_speed(1)).pack(side="left", padx=2)
        ttk.Button(strip, text="⏩ 2x", width=6, command=lambda: self.set_speed(2)).pack(side="left", padx=2)
        ttk.Button(strip, text="⚡ 4x", width=6, command=lambda: self.set_speed(4)).pack(side="left", padx=2)

        ttk.Separator(strip, orient="vertical").pack(side="left", fill="y", padx=8)

        # Trie Directory Search Bar
        tk.Label(strip, text="🔍 Trie Quick-Search:", font=("Segoe UI", 9, "bold"), fg="#94A3B8", bg="#0F172A").pack(side="left", padx=(0, 4))
        self.search_var = tk.StringVar()
        self.search_var.trace_add("write", lambda *args: self.handle_trie_search())
        self.ent_search = ttk.Entry(strip, textvariable=self.search_var, width=18)
        self.ent_search.pack(side="left", padx=4)

        ttk.Separator(strip, orient="vertical").pack(side="left", fill="y", padx=8)

        # Operational triggers
        ttk.Button(strip, text="🚨 INJECT CODE BLUE", style="CodeBlue.TButton", command=self.trigger_code_blue).pack(side="left", padx=4)
        ttk.Button(strip, text="🤖 Dispatch AGV", style="Primary.TButton", command=self.dispatch_random_bot).pack(side="left", padx=4)

        # Main Split Frame: Canvas (Left) + Node Inspector Card (Right)
        split_body = tk.Frame(self.tab_map, bg="#070D18")
        split_body.pack(fill="both", expand=True, padx=4, pady=4)

        map_container = tk.Frame(split_body, bg="#070D18")
        map_container.pack(side="left", fill="both", expand=True)

        self.floor_notebook = ttk.Notebook(map_container)
        self.floor_notebook.pack(fill="both", expand=True)

        self.canvas_l1 = tk.Canvas(self.floor_notebook, bg="#040812", highlightthickness=0)
        self.canvas_l2 = tk.Canvas(self.floor_notebook, bg="#040812", highlightthickness=0)
        self.canvas_all = tk.Canvas(self.floor_notebook, bg="#040812", highlightthickness=0)

        for c in (self.canvas_l1, self.canvas_l2, self.canvas_all):
            c.bind("<Button-1>", self.on_canvas_click)

        self.floor_notebook.add(self.canvas_l1, text="🏢 Ground Floor (Acute / Emergency)")
        self.floor_notebook.add(self.canvas_l2, text="🏥 Level 2 (Critical / Wards)")
        self.floor_notebook.add(self.canvas_all, text="🌐 Full Topology")

        # Right Inspector Card
        self.inspector = tk.Frame(split_body, bg="#0F172A", width=310, padx=14, pady=14)
        self.inspector.pack(side="right", fill="y", padx=(6, 0))
        self.inspector.pack_propagate(False)

        tk.Label(self.inspector, text="NODE TELEMETRY & ASSETS", font=("Segoe UI", 10, "bold"), fg="#38BDF8", bg="#0F172A").pack(anchor="w", pady=(0, 10))

        self.insp_name = tk.Label(self.inspector, text="Click any node to inspect", font=("Segoe UI", 11, "bold"), fg="#F8FAFC", bg="#0F172A", wraplength=280)
        self.insp_name.pack(anchor="w", pady=(0, 4))

        self.insp_stats = tk.Label(self.inspector, text="Node ID: -- | Floor: --", font=("Consolas", 9), fg="#94A3B8", bg="#0F172A")
        self.insp_stats.pack(anchor="w", pady=(0, 8))

        tk.Label(self.inspector, text="Current Patient Roster:", font=("Segoe UI", 9, "bold"), fg="#CBD5E1", bg="#0F172A").pack(anchor="w", pady=(6, 2))
        self.insp_patients = tk.Listbox(self.inspector, bg="#070D18", fg="#F8FAFC", borderwidth=0, height=5, highlightthickness=0, font=("Segoe UI", 9))
        self.insp_patients.pack(fill="x", pady=(0, 8))

        tk.Label(self.inspector, text="Equipment Registered:", font=("Segoe UI", 9, "bold"), fg="#CBD5E1", bg="#0F172A").pack(anchor="w", pady=(6, 2))
        self.insp_equip = tk.Listbox(self.inspector, bg="#070D18", fg="#38BDF8", borderwidth=0, height=4, highlightthickness=0, font=("Segoe UI", 9))
        self.insp_equip.pack(fill="x", pady=(0, 12))

        self.btn_dispatch_here = ttk.Button(self.inspector, text="🚚 Route AGV to This Node", style="Primary.TButton", command=self.dispatch_bot_to_inspected)
        self.btn_dispatch_here.pack(fill="x")

    def on_canvas_click(self, event):
        canvas = event.widget
        w = canvas.winfo_width()
        h = canvas.winfo_height()

        target_floor = 1 if canvas == self.canvas_l1 else (2 if canvas == self.canvas_l2 else None)
        visible_nodes = {nid: d for nid, d in self.nodes.items() if target_floor is None or d.get("floor") == target_floor}
        if not visible_nodes: return

        xs = [n["x"] for n in visible_nodes.values()]
        ys = [n["y"] for n in visible_nodes.values()]
        min_x, max_x = min(xs), max(xs) if max(xs) > min(xs) else min(xs) + 1
        min_y, max_y = min(ys), max(ys) if max(ys) > min(ys) else min(ys) + 1
        pad = 65

        # Check which node was clicked
        for nid, data in visible_nodes.items():
            sx = pad + ((data["x"] - min_x) / (max_x - min_x)) * (w - 2 * pad)
            sy = h - (pad + ((data["y"] - min_y) / (max_y - min_y)) * (h - 2 * pad))
            if math.hypot(event.x - sx, event.y - sy) <= 16:
                self.active_inspected_node = nid
                self.update_inspector(nid)
                break

    def update_inspector(self, nid):
        node = self.nodes.get(nid)
        if not node: return

        self.insp_name.config(text=f"{node['name']}")
        self.insp_stats.config(text=f"Node ID: {nid}  |  Level {node['floor']}  |  Occupancy: {self.node_occupancy.get(nid, 0)}")

        # Patient roster at node
        self.insp_patients.delete(0, tk.END)
        node_patients = [p for p in self.patients if p["room"] == nid]
        if node_patients:
            for p in node_patients:
                self.insp_patients.insert(tk.END, f"• [ESI {p['esi']}] {p['name']} ({p['status']})")
        else:
            self.insp_patients.insert(tk.END, "No active patients")

        # Equipment list
        self.insp_equip.delete(0, tk.END)
        eqs = self.node_equipment.get(nid, [])
        if eqs:
            for eq in eqs: self.insp_equip.insert(tk.END, f"📦 {eq}")
        else:
            self.insp_equip.insert(tk.END, "Standard Ward Supplies")

    def dispatch_bot_to_inspected(self):
        if self.active_inspected_node is None: return
        idle_bots = [b for b in self.bots if b["status"] == "IDLE"]
        if not idle_bots:
            messagebox.showinfo("Fleet Busy", "All AGVs are currently in-transit.")
            return
        bot = idle_bots[0]
        path = self.shortest_path(bot["curr_node"], self.active_inspected_node)
        if len(path) > 1:
            bot["target_node"] = self.active_inspected_node
            bot["path"] = path
            bot["path_idx"] = 0
            bot["progress"] = 0.0
            bot["status"] = "MOVING"
            self.update_hud()

    def handle_trie_search(self):
        prefix = self.search_var.get().strip().lower()
        if not prefix: return
        for nid, data in self.nodes.items():
            if data["name"].lower().startswith(prefix):
                self.active_inspected_node = nid
                self.update_inspector(nid)
                # Auto switch tab to matching floor
                if data["floor"] == 1: self.floor_notebook.select(self.canvas_l1)
                else: self.floor_notebook.select(self.canvas_l2)
                break

    def trigger_code_blue(self):
        self.code_blue_active = True
        self.hud_alert.config(text="🚨 CODE BLUE: RESUSCITATION ACTIVE", fg="#EF4444", bg="#450A0A")

        # Spawn emergency ESI 1 patient admitted to Resuscitation Bay (Node 2)
        pid = max([p["id"] for p in self.patients], default=100) + 1
        code_patient = {
            "id": pid, "name": "CODE BLUE PATIENT", "esi": 1,
            "dept": "Trauma", "room": 2, "status": "Admitted"
        }
        self.patients.append(code_patient)
        self.node_occupancy[2] = self.node_occupancy.get(2, 0) + 1

        # Automatically route nearest bot to node 2 with defibrillator
        self.dispatch_bot_to_node(2, payload="Emergency Defibrillator")
        self.update_hud()
        self.refresh_table()

    def dispatch_bot_to_node(self, target_node, payload="Defibrillator"):
        idle_bots = [b for b in self.bots if b["status"] == "IDLE"]
        if not idle_bots:
            bot = self.bots[0]
        else:
            bot = idle_bots[0]

        bot["payload"] = payload
        path = self.shortest_path(bot["curr_node"], target_node)
        if len(path) > 1:
            bot["target_node"] = target_node
            bot["path"] = path
            bot["path_idx"] = 0
            bot["progress"] = 0.0
            bot["status"] = "MOVING"
>>>>>>> feat-triage

    def toggle_pause(self):
        self.is_running = not self.is_running
        self.btn_pause.config(text="▶ Resume" if not self.is_running else "⏸ Pause")

    def set_speed(self, factor):
        self.sim_speed = factor

    def shortest_path(self, start, goal):
        if start not in self.nodes or goal not in self.nodes: return []
        visited = {start: None}
        q = [start]
        while q:
            curr = q.pop(0)
            if curr == goal: break
            for nxt in self.adj.get(curr, []):
                if nxt not in visited:
                    visited[nxt] = curr
                    q.append(nxt)
        path, curr = [], goal
        while curr is not None:
            path.append(curr)
            curr = visited.get(curr)
        path.reverse()
        return path if path and path[0] == start else []

    def dispatch_random_bot(self):
        idle_bots = [b for b in self.bots if b["status"] == "IDLE"]
        if not idle_bots: return
        bot = random.choice(idle_bots)
        valid_targets = [nid for nid in self.nodes if nid != bot["curr_node"]]
        target = random.choice(valid_targets)
        path = self.shortest_path(bot["curr_node"], target)
        if len(path) > 1:
            bot["target_node"] = target
            bot["path"] = path
            bot["path_idx"] = 0
            bot["progress"] = 0.0
            bot["status"] = "MOVING"
<<<<<<< HEAD

    def spawn_surge_patient(self):
        names = ["Hamza Rauf", "Zainab Bibi", "Usman Farooq", "Sana Mir", "Ayesha Malik", "Haris Sohail"]
        name = random.choice(names)
        esi = random.choices([1, 2, 3, 4, 5], weights=[20, 30, 25, 15, 10])[0]
        target_room = 12 if esi == 1 else (2 if esi == 2 else 18)
        admitted_count = sum(1 for p in self.patients if p["status"] == "Admitted")
        status = "Admitted" if admitted_count < self.bed_capacity else "Waiting"

        pid = max([p["id"] for p in self.patients], default=100) + 1
        self.patients.append({
            "id": pid, "name": name, "esi": esi,
            "dept": "ICU" if target_room == 12 else ("Trauma" if target_room == 2 else "Ward"),
            "room": target_room, "status": status
        })
        self.node_occupancy[target_room] = self.node_occupancy.get(target_room, 0) + 1
        self.update_bed_header()
        self.refresh_table()

    # ---------------- PATIENT INTAKE TAB ----------------
    def build_patients_tab(self):
        container = tk.Frame(self.tab_patients, bg="#0B132B")
        container.pack(fill="both", expand=True, padx=8, pady=8)

        left = tk.Frame(container, bg="#1C2541", padx=16, pady=16, width=320)
        left.pack(side="left", fill="y", padx=(0, 8))
        left.pack_propagate(False)

        tk.Label(left, text="PATIENT INTAKE & TRIAGE", font=("Segoe UI", 11, "bold"), fg="#38BDF8", bg="#1C2541").pack(anchor="w", pady=(0, 14))

        tk.Label(left, text="Full Name:", font=("Segoe UI", 9, "bold"), fg="#F8FAFC", bg="#1C2541").pack(anchor="w")
=======
            self.update_hud()

    # ---------------- PATIENT INTAKE TAB ----------------
    def build_patients_tab(self):
        container = tk.Frame(self.tab_patients, bg="#070D18")
        container.pack(fill="both", expand=True, padx=8, pady=8)

        left = tk.Frame(container, bg="#0F172A", padx=16, pady=16, width=320)
        left.pack(side="left", fill="y", padx=(0, 8))
        left.pack_propagate(False)

        tk.Label(left, text="PATIENT INTAKE & TRIAGE", font=("Segoe UI", 11, "bold"), fg="#38BDF8", bg="#0F172A").pack(anchor="w", pady=(0, 14))

        tk.Label(left, text="Full Name:", font=("Segoe UI", 9, "bold"), fg="#F8FAFC", bg="#0F172A").pack(anchor="w")
>>>>>>> feat-triage
        self.ent_name = ttk.Entry(left)
        self.ent_name.pack(fill="x", pady=(3, 10))
        self.ent_name.insert(0, "Zaid Khan")

<<<<<<< HEAD
        tk.Label(left, text="Triage Severity (ESI):", font=("Segoe UI", 9, "bold"), fg="#F8FAFC", bg="#1C2541").pack(anchor="w")
=======
        tk.Label(left, text="Triage Severity (ESI):", font=("Segoe UI", 9, "bold"), fg="#F8FAFC", bg="#0F172A").pack(anchor="w")
>>>>>>> feat-triage
        self.cb_esi = ttk.Combobox(left, state="readonly", values=[
            "1 - Resuscitation (Surgical ICU)", "2 - Emergent (Trauma Bay)", "3 - Urgent (Inpatient Ward)", "4 - Semi-Urgent (Clinic)", "5 - Non-Urgent"
        ])
        self.cb_esi.current(1)
        self.cb_esi.pack(fill="x", pady=(3, 10))

<<<<<<< HEAD
        tk.Label(left, text="Destination Unit:", font=("Segoe UI", 9, "bold"), fg="#F8FAFC", bg="#1C2541").pack(anchor="w")
=======
        tk.Label(left, text="Destination Unit:", font=("Segoe UI", 9, "bold"), fg="#F8FAFC", bg="#0F172A").pack(anchor="w")
>>>>>>> feat-triage
        dest_vals = [f"{nid}: L{d['floor']} - {d['name']}" for nid, d in sorted(self.nodes.items())]
        self.cb_room = ttk.Combobox(left, state="readonly", values=dest_vals)
        if dest_vals: self.cb_room.current(min(2, len(dest_vals)-1))
        self.cb_room.pack(fill="x", pady=(3, 16))

<<<<<<< HEAD
        ttk.Button(left, text="➕ Admit Patient", style="Accent.TButton", command=self.handle_admit).pack(fill="x", pady=4)
        ttk.Button(left, text="🚪 Discharge Selected", style="Danger.TButton", command=self.handle_discharge).pack(fill="x", pady=4)

        right = tk.Frame(container, bg="#1C2541", padx=10, pady=10)
        right.pack(side="right", fill="both", expand=True)

        tk.Label(right, text="LIVE CLINICAL QUEUE (Priority Heap Ordering: ESI 1 ➔ 5)", font=("Segoe UI", 10, "bold"), fg="#38BDF8", bg="#1C2541").pack(anchor="w", pady=(0, 8))
=======
        ttk.Button(left, text="➕ Admit Patient", style="Primary.TButton", command=self.handle_admit).pack(fill="x", pady=4)
        ttk.Button(left, text="🚪 Discharge Selected", style="CodeBlue.TButton", command=self.handle_discharge).pack(fill="x", pady=4)

        right = tk.Frame(container, bg="#0F172A", padx=10, pady=10)
        right.pack(side="right", fill="both", expand=True)

        tk.Label(right, text="LIVE CLINICAL QUEUE (Priority Heap Ordering: ESI 1 ➔ 5)", font=("Segoe UI", 10, "bold"), fg="#38BDF8", bg="#0F172A").pack(anchor="w", pady=(0, 8))
>>>>>>> feat-triage

        cols = ("ID", "Name", "ESI Severity", "Department", "Floor & Unit", "Status")
        self.tree = ttk.Treeview(right, columns=cols, show="headings", selectmode="browse")
        for c in cols:
            self.tree.heading(c, text=c)
            self.tree.column(c, width=75 if c in ["ID", "ESI Severity"] else 135, anchor="center")

        sc = ttk.Scrollbar(right, orient="vertical", command=self.tree.yview)
        self.tree.configure(yscrollcommand=sc.set)
        sc.pack(side="right", fill="y")
        self.tree.pack(fill="both", expand=True)
        self.refresh_table()

    def refresh_table(self):
        for item in self.tree.get_children(): self.tree.delete(item)
        self.patients.sort(key=lambda p: (p["esi"], p["id"]))
        for p in self.patients:
            nd = self.nodes.get(p["room"], {})
            loc_str = f"L{nd.get('floor', 1)} - {nd.get('name', 'Unit')}"
            self.tree.insert("", "end", values=(p["id"], p["name"], f"ESI {p['esi']}", p["dept"], loc_str, p["status"]))

    def handle_admit(self):
        name = self.ent_name.get().strip()
        if not name: return
        esi = int(self.cb_esi.get().split()[0])
        sel_room = int(self.cb_room.get().split(":")[0])
        rname = self.nodes.get(sel_room, {}).get("name", "Ward")
        needs_bed = "ICU" in rname or "Ward" in rname or "Trauma" in rname or "Bay" in rname

        admitted_count = sum(1 for p in self.patients if p["status"] == "Admitted")
        if needs_bed and admitted_count >= self.bed_capacity:
            messagebox.showerror("Capacity Full", "Hospital bed capacity reached!")
            return

        next_id = max([p["id"] for p in self.patients], default=100) + 1
        self.patients.append({
            "id": next_id, "name": name, "esi": esi,
            "dept": "ICU" if "ICU" in rname else ("Ward" if "Ward" in rname else "Ambulatory"),
            "room": sel_room, "status": "Admitted" if needs_bed else "Waiting"
        })
        self.node_occupancy[sel_room] = self.node_occupancy.get(sel_room, 0) + 1
<<<<<<< HEAD
        self.update_bed_header()
=======
        self.update_hud()
>>>>>>> feat-triage
        self.refresh_table()
        self.main_notebook.select(self.tab_map)

    def handle_discharge(self):
        sel = self.tree.selection()
        if not sel: return
        pid = int(self.tree.item(sel[0])["values"][0])
        p = next((x for x in self.patients if x["id"] == pid), None)
        if p and p["room"] in self.node_occupancy:
            self.node_occupancy[p["room"]] = max(0, self.node_occupancy[p["room"]] - 1)
        self.patients = [x for x in self.patients if x["id"] != pid]
<<<<<<< HEAD
        self.update_bed_header()
=======
        self.update_hud()
>>>>>>> feat-triage
        self.refresh_table()

    # ---------------- DYNAMIC RENDER & TICK ----------------
    def simulation_tick(self):
        if self.is_running:
            self.sim_clock += (0.05 * self.sim_speed)
            mins = int(self.sim_clock)
<<<<<<< HEAD
            self.lbl_clock.config(text=f"Sim Clock: {(mins//60)%24:02d}:{mins%60:02d}")
=======
            self.hud_clock.config(text=f"TIME: {(mins//60)%24:02d}:{mins%60:02d}")
>>>>>>> feat-triage

            if random.random() < 0.02 * self.sim_speed:
                self.dispatch_random_bot()

            for bot in self.bots:
                if bot["status"] == "MOVING":
                    bot["progress"] += 0.04 * self.sim_speed
                    if bot["progress"] >= 1.0:
                        bot["progress"] = 0.0
                        bot["path_idx"] += 1
                        if bot["path_idx"] >= len(bot["path"]) - 1:
                            bot["curr_node"] = bot["target_node"]
                            bot["status"] = "IDLE"
                            bot["path"] = []
                            bot["target_node"] = None
<<<<<<< HEAD
                        else:
                            bot["curr_node"] = bot["path"][bot["path_idx"]]

        # Draw across all active floor tabs
=======
                            self.update_hud()
                        else:
                            bot["curr_node"] = bot["path"][bot["path_idx"]]

>>>>>>> feat-triage
        self.render_canvas(self.canvas_l1, target_floor=1)
        self.render_canvas(self.canvas_l2, target_floor=2)
        self.render_canvas(self.canvas_all, target_floor=None)

        self.after(33, self.simulation_tick)

    def render_canvas(self, canvas, target_floor=None):
        canvas.delete("all")
        if not self.nodes: return

        w = canvas.winfo_width()
        h = canvas.winfo_height()
        if w < 50 or h < 50: return

<<<<<<< HEAD
        # Filter nodes by floor
=======
>>>>>>> feat-triage
        visible_nodes = {nid: d for nid, d in self.nodes.items() if target_floor is None or d.get("floor") == target_floor}
        if not visible_nodes: return

        xs = [n["x"] for n in visible_nodes.values()]
        ys = [n["y"] for n in visible_nodes.values()]
        min_x, max_x = min(xs), max(xs) if max(xs) > min(xs) else min(xs) + 1
        min_y, max_y = min(ys), max(ys) if max(ys) > min(ys) else min(ys) + 1
        pad = 65

        def to_screen(x, y):
            sx = pad + ((x - min_x) / (max_x - min_x)) * (w - 2 * pad)
            sy = h - (pad + ((y - min_y) / (max_y - min_y)) * (h - 2 * pad))
            return sx, sy

        # Corridors
        for u, v in self.edges:
            if u in visible_nodes and v in visible_nodes:
                x1, y1 = to_screen(visible_nodes[u]["x"], visible_nodes[u]["y"])
                x2, y2 = to_screen(visible_nodes[v]["x"], visible_nodes[v]["y"])
                is_vertical = (u == 9 and v == 11) or (u == 11 and v == 9)
<<<<<<< HEAD
                col = "#F59E0B" if is_vertical else "#1F2A44"
=======
                col = "#F59E0B" if is_vertical else "#1E293B"
>>>>>>> feat-triage
                canvas.create_line(x1, y1, x2, y2, fill=col, width=3 if not is_vertical else 4, dash=(4, 4) if is_vertical else ())

        # Nodes
        for nid, data in visible_nodes.items():
            x, y = to_screen(data["x"], data["y"])
            name = data["name"]
            occ = self.node_occupancy.get(nid, 0)
<<<<<<< HEAD
=======
            is_inspected = (self.active_inspected_node == nid)
>>>>>>> feat-triage

            if "Elevator" in name: fill_col = "#F59E0B"
            elif "ICU" in name or "Trauma" in name: fill_col = "#EF4444"
            elif "Triage" in name or "Bay" in name: fill_col = "#10B981"
            elif "Ward" in name: fill_col = "#6366F1"
            elif "Depot" in name: fill_col = "#06B6D4"
            else: fill_col = "#3B82F6"

<<<<<<< HEAD
            r = 14
            if occ > 0:
                canvas.create_oval(x - r - 4, y - r - 4, x + r + 4, y + r + 4, outline=fill_col, width=1.5)

            canvas.create_oval(x - r, y - r, x + r, y + r, fill=fill_col, outline="#FFFFFF", width=1.5)
            canvas.create_text(x, y, text=str(nid), fill="#FFFFFF", font=("Segoe UI", 9, "bold"))
            canvas.create_text(x, y - 20, text=name, fill="#E2E8F0", font=("Segoe UI", 8, "bold"))
=======
            r = 15
            # Glow ring if inspected
            if is_inspected:
                canvas.create_oval(x - r - 6, y - r - 6, x + r + 6, y + r + 6, outline="#38BDF8", width=2.5)

            if occ > 0:
                canvas.create_oval(x - r - 3, y - r - 3, x + r + 3, y + r + 3, outline=fill_col, width=1.5)

            canvas.create_oval(x - r, y - r, x + r, y + r, fill=fill_col, outline="#FFFFFF", width=1.5)
            canvas.create_text(x, y, text=str(nid), fill="#FFFFFF", font=("Segoe UI", 9, "bold"))
            canvas.create_text(x, y - 20, text=name, fill="#CBD5E1", font=("Segoe UI", 8, "bold"))
>>>>>>> feat-triage

            if occ > 0:
                canvas.create_rectangle(x + 8, y - 18, x + 24, y - 6, fill="#DC2626", outline="#FFFFFF")
                canvas.create_text(x + 16, y - 12, text=f"+{occ}", fill="#FFFFFF", font=("Segoe UI", 7, "bold"))

        # AGV Fleet Sprites
        for bot in self.bots:
            curr = bot["curr_node"]
            if target_floor is not None and self.nodes.get(curr, {}).get("floor") != target_floor:
                continue

            bx, by = 0, 0
            if bot["status"] == "IDLE":
                curr_data = visible_nodes.get(bot["curr_node"])
                if curr_data:
                    bx, by = to_screen(curr_data["x"], curr_data["y"])
                    bx += (bot["id"] * 8) - 16
                    by += 16
            elif bot["status"] == "MOVING":
                u_id = bot["path"][bot["path_idx"]]
                v_id = bot["path"][bot["path_idx"] + 1]
                if u_id in visible_nodes and v_id in visible_nodes:
                    u_data, v_data = visible_nodes[u_id], visible_nodes[v_id]
                    x1, y1 = to_screen(u_data["x"], u_data["y"])
                    x2, y2 = to_screen(v_data["x"], v_data["y"])
                    t = bot["progress"]
                    bx = x1 + t * (x2 - x1)
                    by = y1 + t * (y2 - y1)
                else: continue

            br = 9
            canvas.create_polygon(bx, by - br, bx + br, by, bx, by + br, bx - br, by, fill=bot["color"], outline="#FFFFFF", width=1.5)
            canvas.create_text(bx, by + 14, text=f"{bot['name']} [{bot['payload']}]", fill=bot["color"], font=("Consolas", 7, "bold"))

if __name__ == "__main__":
<<<<<<< HEAD
    app = ModernHospitalApp()
=======
    app = ModernHONSApp()
>>>>>>> feat-triage
    app.mainloop()