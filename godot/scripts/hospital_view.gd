extends Node3D
## Builds the 3D hospital from the map stored in the event log: one slab per floor, a coloured
## block per room, corridors, and a glass shaft for every elevator link.
## A room at map position (x, y) on a floor is placed at world (x, floor height, y), so the
## layout looks like the floor plan in data/hospital_map.txt.

const RoomProps = preload("res://scripts/room_props.gd")

const FLOOR_HEIGHT := 30.0   # vertical distance between two floors
const ROOM_SIZE := Vector3(8.4, 3.2, 8.4)
const WALL_THICKNESS := 0.28
const BACK_WALL_HEIGHT := 3.0
const FRONT_WALL_HEIGHT := 0.7
const TILE_HEIGHT := 0.3
const CORRIDOR_WIDTH := 1.5
const SLAB_MARGIN := 5.0
const SLAB_CORNER := 7.0
const SLAB_STRIP := 7.0
const SLAB_THICKNESS := 1.2
const CORRIDOR_COLOR := Color(0.47, 0.52, 0.62)
const FLOOR_COLORS := [
	Color(0.94, 0.95, 0.97),
	Color(0.94, 0.95, 0.97),
	Color(0.94, 0.96, 0.96),
]
const BED_SLOTS := [
	Vector2(-2.0, -1.8),
	Vector2(2.0, -1.8),
	Vector2(-2.0, 1.8),
	Vector2(2.0, 1.8),
]
const ALL_FLOORS := 9999

var node_data := {}              # node id -> {"name", "x", "y", "floor"}
var floor_numbers: Array = []    # every floor in the map, lowest first
var floor_roots := {}            # floor number -> Node3D that holds everything drawn on that floor

var _lowest_floor := 0
var _selected_floor := ALL_FLOORS
var elevator_cabin: MeshInstance3D = null
var _shafts: Array = []
var _edges: Array = []


func build(nodes: Array, edges: Array) -> void:
	node_data.clear()
	elevator_cabin = null
	_edges = edges
	_shafts.clear()
	for n in nodes:
		var id := int(n["id"])
		node_data[id] = {
			"name": str(n["name"]),
			"x": float(n["x"]),
			"y": float(n["y"]),
			"floor": int(n["floor"]),
		}
	_collect_floors()
	for f in floor_numbers:
		var root := Node3D.new()
		root.name = "Floor%d" % f
		add_child(root)
		floor_roots[f] = root
		_build_slab(f, root)
	for id in node_data:
		_build_room(id)
	for e in edges:
		_build_link(int(e["from"]), int(e["to"]))


func floor_y(floor_no: int) -> float:
	return float(floor_no - _lowest_floor) * FLOOR_HEIGHT


func node_position(id: int, lift: float = 0.0) -> Vector3:
	var d: Dictionary = node_data[id]
	return Vector3(float(d["x"]), floor_y(int(d["floor"])) + lift, float(d["y"]))


func node_floor(id: int) -> int:
	var d: Dictionary = node_data[id]
	return int(d["floor"])


func node_name(id: int) -> String:
	var d: Dictionary = node_data[id]
	return str(d["name"]).replace("_", " ")


## First room whose name contains the keyword (case does not matter), or -1.
func find_node_by_keyword(keyword: String) -> int:
	var ids: Array = node_data.keys()
	ids.sort()
	for id in ids:
		var d: Dictionary = node_data[id]
		if str(d["name"]).to_lower().contains(keyword.to_lower()):
			return int(id)
	return -1


## Middle of the whole building, used to aim the camera.
func center() -> Vector3:
	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	for id in node_data:
		var d: Dictionary = node_data[id]
		min_p.x = minf(min_p.x, float(d["x"]))
		min_p.y = minf(min_p.y, float(d["y"]))
		max_p.x = maxf(max_p.x, float(d["x"]))
		max_p.y = maxf(max_p.y, float(d["y"]))
	var top := 0.0
	if floor_numbers.size() > 0:
		top = floor_y(int(floor_numbers[floor_numbers.size() - 1]))
	return Vector3((min_p.x + max_p.x) / 2.0, top / 2.0 + 2.0, (min_p.y + max_p.y) / 2.0)


## Shows only the chosen floor (so you can look inside it), or the whole building when
## ALL_FLOORS is passed.
func show_floor_only(floor_no: int) -> void:
	_selected_floor = floor_no
	for f in floor_roots:
		var root: Node3D = floor_roots[f]
		root.visible = floor_no == ALL_FLOORS or int(f) == floor_no
	for shaft in _shafts:
		var shaft_node: MeshInstance3D = shaft
		shaft_node.visible = floor_no == ALL_FLOORS


func is_floor_visible(floor_no: int) -> bool:
	return _selected_floor == ALL_FLOORS or floor_no == _selected_floor


## Height the camera should look at: the middle of the building, or the chosen floor.
func focus_height(floor_no: int) -> float:
	if floor_no == ALL_FLOORS:
		return center().y
	return floor_y(floor_no) + 2.0


func _collect_floors() -> void:
	floor_numbers.clear()
	for id in node_data:
		var d: Dictionary = node_data[id]
		var f := int(d["floor"])
		if not floor_numbers.has(f):
			floor_numbers.append(f)
	floor_numbers.sort()
	_lowest_floor = int(floor_numbers[0]) if floor_numbers.size() > 0 else 0


func _build_slab(floor_no: int, root: Node3D) -> void:
	var index := floor_numbers.find(floor_no)
	var color: Color = FLOOR_COLORS[index % FLOOR_COLORS.size()]
	var mat := _material(color, 1.0)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var top := floor_y(floor_no)
	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	for id in node_data:
		var d: Dictionary = node_data[id]
		if int(d["floor"]) != floor_no:
			continue
		min_p.x = minf(min_p.x, float(d["x"]))
		min_p.y = minf(min_p.y, float(d["y"]))
		max_p.x = maxf(max_p.x, float(d["x"]))
		max_p.y = maxf(max_p.y, float(d["y"]))
		if str(d["name"]).to_lower().contains("ambulance"):
			# room for the road and the parked ambulance outside the building
			min_p.x = minf(min_p.x, float(d["x"]) - 8.0)
	var margin := ROOM_SIZE.x / 2.0 + SLAB_MARGIN
	var size := Vector2(max_p.x - min_p.x + 2.0 * margin, max_p.y - min_p.y + 2.0 * margin)
	var center := Vector3((min_p.x + max_p.x) / 2.0, top, (min_p.y + max_p.y) / 2.0)
	root.add_child(_rounded_pad(center, size, mat))


## A rounded square platform, built as a mesh: a flat rounded top and straight sides.
func _rounded_pad(top_center: Vector3, size: Vector2, mat: Material) -> MeshInstance3D:
	var hx := size.x / 2.0
	var hy := size.y / 2.0
	var r := minf(SLAB_CORNER, minf(hx, hy))
	var ring: Array = []
	var corners := [
		[Vector2(hx - r, hy - r), 0.0],
		[Vector2(-hx + r, hy - r), 90.0],
		[Vector2(-hx + r, -hy + r), 180.0],
		[Vector2(hx - r, -hy + r), 270.0],
	]
	for corner in corners:
		var center: Vector2 = corner[0]
		var start: float = corner[1]
		for i in 7:
			var angle := deg_to_rad(start + 90.0 * float(i) / 6.0)
			ring.append(center + Vector2(cos(angle), sin(angle)) * r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := ring.size()
	var thick := SLAB_THICKNESS
	for i in n:
		var p: Vector2 = ring[i]
		var q: Vector2 = ring[(i + 1) % n]
		var top_p := Vector3(p.x, 0.0, p.y)
		var top_q := Vector3(q.x, 0.0, q.y)
		var bot_p := Vector3(p.x, -thick, p.y)
		var bot_q := Vector3(q.x, -thick, q.y)
		_tri(st, Vector3.ZERO, top_q, top_p, Vector3.UP)
		var mid := (p + q) / 2.0
		var side := Vector3(mid.x, 0.0, mid.y).normalized()
		_tri(st, top_p, top_q, bot_q, side)
		_tri(st, top_p, bot_q, bot_p, side)
	st.set_material(mat)
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.position = top_center
	return instance


## Adds one triangle whose front face looks along `normal` (Godot front faces are clockwise).
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	var facing := (b - a).cross(c - a)
	var first := b
	var second := c
	if facing.dot(normal) > 0.0:
		first = c
		second = b
	st.set_normal(normal)
	st.add_vertex(a)
	st.set_normal(normal)
	st.add_vertex(first)
	st.set_normal(normal)
	st.add_vertex(second)


func _build_room(id: int) -> void:
	var d: Dictionary = node_data[id]
	var floor_no := int(d["floor"])
	var root: Node3D = floor_roots[floor_no]
	var base := floor_y(floor_no)
	var x := float(d["x"])
	var z := float(d["y"])
	var color := _room_color(str(d["name"]))
	var key := str(d["name"]).to_lower()
	var w := ROOM_SIZE.x
	var t := WALL_THICKNESS

	# floor tile, then walls: tall at the back (away from the default camera), low at the front
	root.add_child(
		_box(Vector3(w, TILE_HEIGHT, w), Vector3(x, base + TILE_HEIGHT / 2.0, z), color.lightened(0.22))
	)
	var wall_y := base + TILE_HEIGHT
	root.add_child(
		_box(
			Vector3(w, BACK_WALL_HEIGHT, t),
			Vector3(x, wall_y + BACK_WALL_HEIGHT / 2.0, z - w / 2.0 + t / 2.0),
			color
		)
	)
	root.add_child(
		_box(
			Vector3(t, BACK_WALL_HEIGHT, w),
			Vector3(x - w / 2.0 + t / 2.0, wall_y + BACK_WALL_HEIGHT / 2.0, z),
			color.darkened(0.08)
		)
	)
	root.add_child(
		_box(
			Vector3(w, FRONT_WALL_HEIGHT, t),
			Vector3(x, wall_y + FRONT_WALL_HEIGHT / 2.0, z + w / 2.0 - t / 2.0),
			color.darkened(0.12)
		)
	)
	root.add_child(
		_box(
			Vector3(t, FRONT_WALL_HEIGHT, w),
			Vector3(x + w / 2.0 - t / 2.0, wall_y + FRONT_WALL_HEIGHT / 2.0, z),
			color.darkened(0.16)
		)
	)
	if not key.contains("elevator"):
		var glass := Color(0.80, 0.92, 1.0)
		for i in 3:
			var off := -2.3 + 2.3 * float(i)
			root.add_child(
				_box(Vector3(1.4, 1.0, t + 0.1), Vector3(x + off, wall_y + 1.9, z - w / 2.0 + t / 2.0), glass)
			)
			root.add_child(
				_box(Vector3(t + 0.1, 1.0, 1.4), Vector3(x - w / 2.0 + t / 2.0, wall_y + 1.9, z + off), glass)
			)
		var door := Color(0.88, 0.91, 0.95)
		for sz in [-0.5, 0.5]:
			root.add_child(
				_box(Vector3(t + 0.12, 2.3, 0.95), Vector3(x + w / 2.0 - t / 2.0, wall_y + 1.15, z + sz), door)
			)
	RoomProps.decorate(root, key, Vector3(x, base + TILE_HEIGHT, z))

	var label := Label3D.new()
	label.text = str(d["name"]).replace("_", " ")
	label.font_size = 40
	label.pixel_size = 0.026
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.double_sided = true
	label.no_depth_test = true
	label.outline_size = 14
	label.modulate = Color(0.16, 0.22, 0.32)
	label.outline_modulate = Color(1.0, 1.0, 1.0, 0.95)
	label.position = Vector3(x, base + BACK_WALL_HEIGHT + 1.5, z - w / 2.0)
	label.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	root.add_child(label)


## True for rooms that have beds patients can be admitted to.
func has_beds(id: int) -> bool:
	return RoomProps.has_beds_key(str(node_data[id]["name"]).to_lower())


## Ids of all rooms with beds, in id order.
func bed_room_ids() -> Array:
	var ids: Array = node_data.keys()
	ids.sort()
	var result: Array = []
	for id in ids:
		if has_beds(int(id)):
			result.append(int(id))
	return result


## Where a lying patient goes: on bed number `slot` (0 to 3) of the room.
func bed_position(id: int, slot: int) -> Vector3:
	var offset: Vector2 = BED_SLOTS[slot % BED_SLOTS.size()]
	return node_position(id, TILE_HEIGHT + 0.62 + 0.52) + Vector3(offset.x, 0.0, offset.y)


func _build_link(a: int, b: int) -> void:
	if not node_data.has(a) or not node_data.has(b):
		return
	var da: Dictionary = node_data[a]
	var db: Dictionary = node_data[b]
	var fa := int(da["floor"])
	var fb := int(db["floor"])
	if fa == fb:
		var root: Node3D = floor_roots[fa]
		var p1 := Vector3(float(da["x"]), 0.0, float(da["y"]))
		var p2 := Vector3(float(db["x"]), 0.0, float(db["y"]))
		var length := p1.distance_to(p2)
		if length < 0.01:
			return
		var mid := (p1 + p2) / 2.0
		mid.y = floor_y(fa) + 0.06
		var corridor := _box(Vector3(length, 0.12, CORRIDOR_WIDTH), mid, CORRIDOR_COLOR)
		# a box is long along X, so turn it to point from p1 to p2
		corridor.rotation.y = -atan2(p2.z - p1.z, p2.x - p1.x)
		root.add_child(corridor)
	else:
		# elevator: a glass tower between the floors with a cabin that moves inside it
		var low: Dictionary = da if fa < fb else db
		var high: Dictionary = db if fa < fb else da
		var y_low := floor_y(int(low["floor"]))
		var y_high := floor_y(int(high["floor"]))
		var height := y_high - y_low + 3.6
		var cx := float(low["x"])
		var cz := float(low["y"])
		var high_root: Node3D = floor_roots[int(high["floor"])]
		var glass := _box(Vector3(4.6, height, 4.6), Vector3(cx, y_low + height / 2.0, cz), Color(1.0, 0.85, 0.3), 0.22)
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		high_root.add_child(glass)
		_shafts.append(glass)
		for corner in [Vector2(-2.3, -2.3), Vector2(2.3, -2.3), Vector2(-2.3, 2.3), Vector2(2.3, 2.3)]:
			var c: Vector2 = corner
			var post := _box(Vector3(0.22, height, 0.22), Vector3(cx + c.x, y_low + height / 2.0, cz + c.y), Color(0.95, 0.75, 0.2))
			high_root.add_child(post)
			_shafts.append(post)
		if elevator_cabin == null:
			elevator_cabin = _box(Vector3(3.4, 2.9, 3.4), Vector3(cx, y_low + TILE_HEIGHT + 1.45, cz), Color(0.95, 0.97, 1.0), 0.55)
			high_root.add_child(elevator_cabin)
			_shafts.append(elevator_cabin)


## Resting height of the elevator cabin when it stands at the given floor.
func cabin_height(floor_no: int) -> float:
	return floor_y(floor_no) + TILE_HEIGHT + 1.45


func _box(box_size: Vector3, pos: Vector3, color: Color, alpha: float = 1.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material(color, alpha)
	instance.position = pos
	return instance


func _material(color: Color, alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, alpha)
	material.roughness = 0.85
	if alpha < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _room_color(room_name: String) -> Color:
	var n := room_name.to_lower()
	if n.contains("elevator"):
		return Color(0.98, 0.80, 0.25)
	if n.contains("icu") or n.contains("resus"):
		return Color(0.90, 0.35, 0.40)
	if n.contains("operating") or n.contains("theater") or n.contains("trauma"):
		return Color(0.25, 0.70, 0.70)
	if n.contains("ward") or n.contains("stepdown") or n.contains("recovery"):
		return Color(0.35, 0.55, 0.90)
	if n.contains("pharmacy") or n.contains("supply") or n.contains("depot"):
		return Color(0.95, 0.60, 0.25)
	if n.contains("radiology") or n.contains("station"):
		return Color(0.60, 0.45, 0.85)
	if (
		n.contains("triage")
		or n.contains("waiting")
		or n.contains("ambulance")
		or n.contains("clinic")
		or n.contains("exit")
	):
		return Color(0.40, 0.78, 0.50)
	return Color(0.70, 0.72, 0.78)
