extends Node3D
## HONS hospital replay: loads the event log written by the C++ simulation (logs/sim_events.json),
## builds the multi-floor hospital and plays the events back, so every bot trip you see is a
## route that HospitalGraph (Dijkstra) really computed.
##
## Controls: W A S D pan, mouse wheel zoom, Q / E rotate, Space pause, floor buttons on the left.

const HospitalView = preload("res://scripts/hospital_view.gd")
const Replay = preload("res://scripts/replay.gd")
const RoomProps = preload("res://scripts/room_props.gd")

const LOG_PATHS := ["res://sim_events.json", "res://../logs/sim_events.json"]
const BOT_SPEED := 16.0       # world units per second at the default replay speed
const ELEVATOR_SECONDS := 1.6
const BOT_LIFT := 1.3
const LEVEL_COLORS := {
	1: Color(0.90, 0.15, 0.15),
	2: Color(0.96, 0.52, 0.12),
	3: Color(0.97, 0.85, 0.15),
	4: Color(0.30, 0.75, 0.35),
	5: Color(0.35, 0.60, 0.90),
}
const MAX_LOG_LINES := 5
const DEFAULT_YAW := 25.0
const DEFAULT_ZOOM := 72.0

var view: HospitalView
var replay: Replay
var camera_pivot: Node3D
var camera: Camera3D

var data := {}
var triage_node := 0
var ward_nodes: Array = []

var bot: Node3D = null
var bot_floor := 0
var patients := {}        # patient id -> Node3D
var patient_floor := {}   # patient id -> floor number
var waiting: Array = []   # patient ids in arrival order, still in the triage queue
var admitted := 0
var beds_in_use := 0
var log_lines: Array = []
var current_task := "No delivery in progress"
var clock_label: Label
var stats_label: Label
var task_label: Label
var log_label: RichTextLabel
var floor_buttons := {}
var speed_label: Label
var pause_button: Button
var error_label: Label
var floor_box: VBoxContainer

var _log_dirty := false
var _run_token := 0
var _yaw := DEFAULT_YAW


func _ready() -> void:
	_build_environment()
	_build_ui()
	if not _load_log():
		return
	_build_world()


func _process(delta: float) -> void:
	if replay == null:
		return
	_update_camera(delta)
	_update_visibility()
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.size = clampf(camera.size * 0.9, 18.0, 140.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.size = clampf(camera.size * 1.1, 18.0, 140.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			_toggle_pause()


# ---------------------------------------------------------------- loading

func _load_log() -> bool:
	var text := ""
	for path in LOG_PATHS:
		if FileAccess.file_exists(path):
			text = FileAccess.get_file_as_string(path)
			break
	if text == "":
		_show_error(
			"Could not find sim_events.json.\n"
			+ "Run the C++ simulation (it writes logs/sim_events.json)\n"
			+ "and copy that file next to project.godot."
		)
		return false
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_show_error("sim_events.json is not valid JSON.")
		return false
	data = parsed
	for key in ["nodes", "edges", "events"]:
		if not data.has(key):
			_show_error("sim_events.json has no '%s' list." % key)
			return false
	return true


func _show_error(message: String) -> void:
	error_label.text = message
	error_label.visible = true


# ---------------------------------------------------------------- world

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.66, 0.82, 0.92)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.84, 0.90)
	env.ambient_light_energy = 0.6
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.light_energy = 0.75
	sun.shadow_opacity = 0.35
	sun.shadow_enabled = true
	add_child(sun)

	camera_pivot = Node3D.new()
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = DEFAULT_ZOOM
	camera.v_offset = 9.0
	camera.near = 0.1
	camera.far = 600.0
	camera.position = Vector3(0.0, 0.0, 200.0)
	camera_pivot.add_child(camera)
	camera_pivot.rotation_degrees = Vector3(-35.0, _yaw, 0.0)


func _build_world() -> void:
	view = HospitalView.new()
	add_child(view)
	view.build(data["nodes"], data["edges"])
	camera_pivot.position = view.center()
	_build_floor_buttons()

	var tri := view.find_node_by_keyword("triage")
	triage_node = tri if tri != -1 else int(view.node_data.keys()[0])
	ward_nodes = view.bed_room_ids()
	if ward_nodes.is_empty():
		ward_nodes.append(triage_node)

	replay = Replay.new()
	add_child(replay)
	replay.setup(data["events"], float(data.get("simulation_time", 1440)))
	replay.event_fired.connect(_on_event)
	replay.finished.connect(_on_finished)
	_add_log("Replay started: %d events" % data["events"].size())


# ---------------------------------------------------------------- events

func _on_event(e: Dictionary) -> void:
	match str(e["type"]):
		"patient_arrival":
			_on_patient_arrival(e)
		"bed_assigned":
			_on_bed_assigned(e)
		"patient_discharged":
			_on_discharged(e)
		"bot_dispatch":
			_on_bot_dispatch(e)
		"bot_arrived":
			var where: String = view.node_name(int(e["node"]))
			current_task = "Equipment %d delivered to %s" % [int(e["equipment"]), where]
			_add_log("t=%d  Equipment %d arrived at %s" % [int(e["t"]), int(e["equipment"]), where])


func _on_patient_arrival(e: Dictionary) -> void:
	var id := int(e["patient"])
	var level := int(e["level"])
	var body: Node3D = RoomProps.make_person(LEVEL_COLORS.get(level, Color.WHITE))
	add_child(body)
	patients[id] = body
	patient_floor[id] = view.node_floor(triage_node)
	waiting.append(id)
	body.position = _waiting_position(waiting.size() - 1)
	_layout_waiting()
	_add_log("t=%d  %s arrives (triage level %d)" % [int(e["t"]), str(e["name"]), level])


func _on_bed_assigned(e: Dictionary) -> void:
	var id := int(e["patient"])
	if not patients.has(id):
		return
	waiting.erase(id)
	admitted += 1
	beds_in_use += 1
	var bed := int(e["bed"])
	var ward: int = ward_nodes[bed % ward_nodes.size()]
	var slot := (bed / ward_nodes.size()) % 4
	var target := view.bed_position(ward, slot)
	patient_floor[id] = view.node_floor(ward)
	var body: Node3D = patients[id]
	var tween := create_tween()
	tween.tween_property(body, "position", target, 0.8)
	tween.parallel().tween_property(body, "rotation_degrees", Vector3(90.0, 0.0, 0.0), 0.8)
	_layout_waiting()
	_add_log("t=%d  Patient %d gets bed %d in %s" % [int(e["t"]), id, bed, view.node_name(ward)])


func _on_discharged(e: Dictionary) -> void:
	var id := int(e["patient"])
	beds_in_use = maxi(0, beds_in_use - 1)
	if patients.has(id):
		var body: Node3D = patients[id]
		body.queue_free()
		patients.erase(id)
		patient_floor.erase(id)
	waiting.erase(id)
	_add_log("t=%d  Patient %d discharged" % [int(e["t"]), id])


func _waiting_position(index: int) -> Vector3:
	var base := view.node_position(triage_node, 1.3)
	var column := index / 8
	var row := index % 8
	return base + Vector3(-7.4 - 1.7 * float(column), 0.0, -4.2 + 1.7 * float(row))


func _layout_waiting() -> void:
	for i in waiting.size():
		var body: Node3D = patients[waiting[i]]
		var target := _waiting_position(i)
		if body.position.distance_to(target) > 0.05:
			var tween := create_tween()
			tween.tween_property(body, "position", target, 0.4)


func _on_bot_dispatch(e: Dictionary) -> void:
	var equipment := int(e["equipment"])
	if not bool(e["found"]):
		current_task = "Equipment %d: no route found" % equipment
		_add_log("t=%d  Equipment %d: NO ROUTE" % [int(e["t"]), equipment])
		return
	var path: Array = e["path"]
	var destination := int(path[path.size() - 1])
	current_task = "Bot carrying equipment %d to %s" % [equipment, view.node_name(destination)]
	_add_log(
		"t=%d  Bot route (%d stops, cost %.0f): %s"
		% [int(e["t"]), path.size(), float(e["cost"]), _path_names(path)]
	)
	_run_bot(path)


func _path_names(path: Array) -> String:
	var names: Array = []
	for id in path:
		names.append(view.node_name(int(id)))
	return " > ".join(names)


## Drives the bot along the routed path. The replay clock is held while the bot is on the way,
## because the real trips only take a minute or two of simulated time.
func _run_bot(path: Array) -> void:
	_run_token += 1
	var token := _run_token
	replay.frozen = true
	_ensure_bot()
	bot.position = view.node_position(int(path[0]), BOT_LIFT)
	bot_floor = view.node_floor(int(path[0]))
	var speed_factor := maxf(replay.rate / 20.0, 0.25)
	for i in range(1, path.size()):
		var from_id := int(path[i - 1])
		var to_id := int(path[i])
		var target := view.node_position(to_id, BOT_LIFT)
		var seconds: float
		if view.node_floor(from_id) != view.node_floor(to_id):
			seconds = ELEVATOR_SECONDS / speed_factor
		else:
			seconds = bot.position.distance_to(target) / (BOT_SPEED * speed_factor)
		var tween := create_tween()
		tween.tween_property(bot, "position", target, maxf(seconds, 0.05))
		if view.elevator_cabin != null and view.node_floor(from_id) != view.node_floor(to_id):
			var cabin_tween := create_tween()
			cabin_tween.tween_property(
				view.elevator_cabin, "position:y", view.cabin_height(view.node_floor(to_id)), maxf(seconds, 0.05)
			)
		await tween.finished
		if token != _run_token:
			return
		bot_floor = view.node_floor(to_id)
	replay.frozen = false


func _ensure_bot() -> void:
	if bot != null:
		return
	bot = Node3D.new()
	RoomProps.box(bot, Vector3(2.4, 0.9, 2.4), Vector3(0.0, -0.1, 0.0), Color(0.15, 0.45, 0.95))
	RoomProps.box(bot, Vector3(1.5, 0.8, 1.5), Vector3(0.0, 0.7, 0.0), Color(0.97, 0.97, 0.99))
	RoomProps.box(bot, Vector3(1.2, 0.35, 0.08), Vector3(0.0, 0.1, 1.24), Color(0.35, 0.95, 0.70))
	RoomProps.cyl(bot, 0.12, 0.25, Vector3(0.0, 1.25, 0.0), Color(1.0, 0.75, 0.2))
	var label := Label3D.new()
	label.text = "BOT"
	label.font_size = 40
	label.pixel_size = 0.02
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(0.0, 2.2, 0.0)
	bot.add_child(label)
	add_child(bot)


func _on_finished() -> void:
	current_task = "Replay finished"
	_add_log("Replay finished")


# ---------------------------------------------------------------- camera and visibility

func _update_camera(delta: float) -> void:
	var move := Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		move.z -= 1.0
	if Input.is_key_pressed(KEY_S):
		move.z += 1.0
	if Input.is_key_pressed(KEY_A):
		move.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		move.x += 1.0
	if move != Vector3.ZERO:
		var flat := Basis(Vector3.UP, deg_to_rad(_yaw))
		camera_pivot.position += flat * move.normalized() * camera.size * 0.9 * delta
	if Input.is_key_pressed(KEY_Q):
		_yaw += 70.0 * delta
	if Input.is_key_pressed(KEY_E):
		_yaw -= 70.0 * delta
	camera_pivot.rotation_degrees = Vector3(-35.0, _yaw, 0.0)


func _update_visibility() -> void:
	if bot != null:
		bot.visible = view.is_floor_visible(bot_floor)
	for id in patients:
		var body: Node3D = patients[id]
		body.visible = view.is_floor_visible(int(patient_floor.get(id, 0)))


# ---------------------------------------------------------------- HUD

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.17, 0.27, 0.36, 0.94)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(14.0)
	return style


func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(8)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style


func _make_theme() -> Theme:
	var t := Theme.new()
	t.set_stylebox("normal", "Button", _button_style(Color(0.29, 0.40, 0.50)))
	t.set_stylebox("hover", "Button", _button_style(Color(0.37, 0.49, 0.60)))
	t.set_stylebox("pressed", "Button", _button_style(Color(0.55, 0.68, 0.78)))
	t.set_stylebox("hover_pressed", "Button", _button_style(Color(0.58, 0.71, 0.81)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color(0.94, 0.97, 1.0))
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_stylebox("panel", "PanelContainer", _panel_style())
	t.set_color("font_color", "Label", Color(0.94, 0.97, 1.0))
	t.set_color("default_color", "RichTextLabel", Color(0.94, 0.97, 1.0))
	return t


func _corner_box(root: Control, left: bool, top: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.0 if left else 1.0
	panel.anchor_right = panel.anchor_left
	panel.anchor_top = 0.0 if top else 1.0
	panel.anchor_bottom = panel.anchor_top
	panel.grow_horizontal = Control.GROW_DIRECTION_END if left else Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 14.0 if left else -14.0
	panel.offset_right = panel.offset_left
	panel.offset_top = 14.0 if top else -14.0
	panel.offset_bottom = panel.offset_top
	root.add_child(panel)
	return panel


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = _make_theme()
	layer.add_child(ui)

	# clock, stats and playback controls (top left)
	var top := _corner_box(ui, true, true)
	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 6)
	top.add_child(top_box)
	clock_label = Label.new()
	clock_label.add_theme_font_size_override("font_size", 30)
	top_box.add_child(clock_label)
	stats_label = Label.new()
	top_box.add_child(stats_label)
	task_label = Label.new()
	task_label.add_theme_color_override("font_color", Color(0.78, 0.87, 0.94))
	top_box.add_child(task_label)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	top_box.add_child(controls)
	pause_button = Button.new()
	pause_button.text = "Pause"
	pause_button.pressed.connect(_toggle_pause)
	controls.add_child(pause_button)
	var restart := Button.new()
	restart.text = "Restart"
	restart.pressed.connect(_restart)
	controls.add_child(restart)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(14.0, 0.0)
	controls.add_child(gap)
	speed_label = Label.new()
	controls.add_child(speed_label)
	for pair in [["1x", 20.0], ["3x", 60.0], ["8x", 160.0]]:
		var speed_button := Button.new()
		speed_button.icon = _speed_icon(1 if pair[0] == "1x" else (2 if pair[0] == "3x" else 3))
		speed_button.tooltip_text = "Speed " + str(pair[0])
		speed_button.pressed.connect(_on_speed_changed.bind(float(pair[1])))
		controls.add_child(speed_button)

	# floor selector (left, middle)
	var floors := PanelContainer.new()
	floors.anchor_top = 0.5
	floors.anchor_bottom = 0.5
	floors.offset_left = 14.0
	floors.offset_top = -70.0
	ui.add_child(floors)
	floor_box = VBoxContainer.new()
	floor_box.add_theme_constant_override("separation", 8)
	floors.add_child(floor_box)

	# event log (top right)
	var log_panel := _corner_box(ui, false, true)
	var log_box := VBoxContainer.new()
	log_box.add_theme_constant_override("separation", 6)
	log_panel.add_child(log_box)
	var log_title := Label.new()
	log_title.text = "EVENT LOG"
	log_title.add_theme_font_size_override("font_size", 16)
	log_box.add_child(log_title)
	log_label = RichTextLabel.new()
	log_label.bbcode_enabled = true
	log_label.fit_content = true
	log_label.scroll_active = false
	log_label.custom_minimum_size = Vector2(350.0, 0.0)
	log_label.add_theme_font_size_override("normal_font_size", 14)
	log_box.add_child(log_label)

	# key help (bottom left) and view reset (bottom right)
	var help_panel := _corner_box(ui, true, false)
	var help := RichTextLabel.new()
	help.bbcode_enabled = true
	help.fit_content = true
	help.scroll_active = false
	help.autowrap_mode = TextServer.AUTOWRAP_OFF
	help.custom_minimum_size = Vector2(420.0, 0.0)
	help.text = "[b]W A S D[/b] move   |   [b]wheel[/b] zoom   |   [b]Q / E[/b] rotate   |   [b]Space[/b] pause"
	help_panel.add_child(help)
	var reset_panel := _corner_box(ui, false, false)
	var reset := Button.new()
	reset.text = "Reset view"
	reset.pressed.connect(_reset_view)
	reset_panel.add_child(reset)

	error_label = Label.new()
	error_label.visible = false
	error_label.position = Vector2(300.0, 260.0)
	error_label.add_theme_font_size_override("font_size", 20)
	error_label.add_theme_color_override("font_color", Color(0.8, 0.1, 0.1))
	ui.add_child(error_label)


## A row of 1, 2 or 3 small play triangles, drawn in code so no image files are needed.
func _speed_icon(count: int) -> ImageTexture:
	var img := Image.create(count * 13 + 3, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(1.0, 1.0, 1.0, 0.0))
	for k in count:
		var x0 := 2 + k * 13
		for y in 16:
			var dy := absf(float(y) - 7.5) / 7.5
			var width := int((1.0 - dy) * 11.0)
			for x in width:
				img.set_pixel(x0 + x, y, Color(0.96, 0.98, 1.0, 1.0))
	return ImageTexture.create_from_image(img)


func _build_floor_buttons() -> void:
	var group := ButtonGroup.new()
	var all_button := Button.new()
	all_button.text = "All floors"
	all_button.toggle_mode = true
	all_button.button_group = group
	all_button.button_pressed = true
	all_button.pressed.connect(_on_floor_pressed.bind(HospitalView.ALL_FLOORS))
	floor_box.add_child(all_button)
	floor_buttons[HospitalView.ALL_FLOORS] = all_button
	var numbers: Array = view.floor_numbers.duplicate()
	numbers.reverse()
	for f in numbers:
		var button := Button.new()
		button.text = "Floor %d" % int(f)
		button.toggle_mode = true
		button.button_group = group
		button.pressed.connect(_on_floor_pressed.bind(int(f)))
		floor_box.add_child(button)
		floor_buttons[int(f)] = button


func _on_floor_pressed(floor_no: int) -> void:
	view.show_floor_only(floor_no)
	var tween := create_tween()
	tween.tween_property(camera_pivot, "position:y", view.focus_height(floor_no), 0.5)


func _reset_view() -> void:
	_yaw = DEFAULT_YAW
	camera.size = DEFAULT_ZOOM
	view.show_floor_only(HospitalView.ALL_FLOORS)
	camera_pivot.position = view.center()
	if floor_buttons.has(HospitalView.ALL_FLOORS):
		var all_button: Button = floor_buttons[HospitalView.ALL_FLOORS]
		all_button.button_pressed = true


func _toggle_pause() -> void:
	if replay == null:
		return
	replay.playing = not replay.playing
	pause_button.text = "Resume" if not replay.playing else "Pause"


func _on_speed_changed(value: float) -> void:
	if replay != null:
		replay.rate = value


func _restart() -> void:
	if replay == null:
		return
	_run_token += 1
	for id in patients:
		var body: Node3D = patients[id]
		body.queue_free()
	patients.clear()
	patient_floor.clear()
	waiting.clear()
	admitted = 0
	beds_in_use = 0
	log_lines.clear()
	current_task = "No delivery in progress"
	if bot != null:
		bot.queue_free()
		bot = null
	replay.restart()
	pause_button.text = "Pause"
	_add_log("Replay restarted")


func _add_log(line: String) -> void:
	var stamp := ""
	var text := line
	if line.begins_with("t="):
		var cut := line.find("  ")
		if cut > 0:
			stamp = line.substr(0, cut)
			text = line.substr(cut + 2)
	log_lines.append([stamp, text])
	while log_lines.size() > MAX_LOG_LINES:
		log_lines.pop_front()
	_log_dirty = true


func _update_hud() -> void:
	var minutes := int(replay.clock)
	clock_label.text = "Day %d  %02d:%02d" % [minutes / 1440 + 1, (minutes / 60) % 24, minutes % 60]
	var capacity := int(data.get("bed_capacity", 0))
	stats_label.text = (
		"Waiting: %d     Admitted so far: %d     Beds: %d / %d"
		% [waiting.size(), admitted, beds_in_use, capacity]
	)
	task_label.text = current_task
	speed_label.text = "Speed x%.1f" % (replay.rate / 20.0)
	if _log_dirty:
		_log_dirty = false
		var rows: Array = []
		for entry in log_lines:
			var pair: Array = entry
			if str(pair[0]) == "":
				rows.append(str(pair[1]))
			else:
				rows.append("[color=#8fa8bd]%s[/color]   %s" % [pair[0], pair[1]])
		log_label.text = "\n".join(rows)
