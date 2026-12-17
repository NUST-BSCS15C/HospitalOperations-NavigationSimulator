extends RefCounted
## Furniture, equipment and people for each kind of room, all built from simple boxes,
## cylinders and spheres so the scene stays light and needs no imported art.
## `c` is always the centre of the room floor (top of the floor tile).

const WHITE := Color(0.96, 0.97, 0.98)
const STEEL := Color(0.72, 0.75, 0.80)
const DARK := Color(0.16, 0.19, 0.25)
const SCREEN := Color(0.35, 0.95, 0.70)
const BLUE := Color(0.35, 0.60, 0.92)
const WOOD := Color(0.86, 0.80, 0.70)
const SKIN := Color(0.96, 0.78, 0.62)
const BED_SLOTS := [
	Vector2(-2.0, -1.8),
	Vector2(2.0, -1.8),
	Vector2(-2.0, 1.8),
	Vector2(2.0, 1.8),
]


static func has_beds_key(key: String) -> bool:
	return (
		key.contains("ward")
		or key.contains("stepdown")
		or key.contains("recovery")
		or key.contains("icu")
	)


## A simple person: body and head. The origin is the middle of the figure, so a standing
## figure's feet are 1.15 below the origin; rotate it 90 degrees about X to lie down.
static func make_person(shirt: Color, skin: Color = SKIN) -> Node3D:
	var person := Node3D.new()
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.5
	capsule.height = 1.7
	body.mesh = capsule
	body.material_override = material(shirt, 1.0)
	body.position = Vector3(0.0, -0.3, 0.0)
	person.add_child(body)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.42
	sphere.height = 0.84
	head.mesh = sphere
	head.material_override = material(skin, 1.0)
	head.position = Vector3(0.0, 0.95, 0.0)
	person.add_child(head)
	return person


static func material(color: Color, alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.roughness = 0.85
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func box(root: Node3D, size: Vector3, pos: Vector3, color: Color, alpha: float = 1.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color, alpha)
	node.position = pos
	root.add_child(node)
	return node


static func cyl(
	root: Node3D, radius: float, height: float, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color, 1.0)
	node.position = pos
	node.rotation_degrees = rot
	root.add_child(node)
	return node


static func person(root: Node3D, pos: Vector3, shirt: Color, yaw: float = 0.0) -> void:
	var p := make_person(shirt)
	p.position = pos + Vector3(0.0, 1.15, 0.0)
	p.rotation_degrees = Vector3(0.0, yaw, 0.0)
	root.add_child(p)


static func monitor(root: Node3D, pos: Vector3, yaw: float = 0.0) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw, 0.0)
	root.add_child(holder)
	box(holder, Vector3(0.9, 0.62, 0.12), Vector3(0.0, 0.0, 0.0), DARK)
	box(holder, Vector3(0.74, 0.46, 0.04), Vector3(0.0, 0.0, 0.07), SCREEN)


static func chair(root: Node3D, pos: Vector3, color: Color, yaw: float = 0.0) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw, 0.0)
	root.add_child(holder)
	box(holder, Vector3(0.8, 0.14, 0.8), Vector3(0.0, 0.5, 0.0), color)
	box(holder, Vector3(0.8, 0.8, 0.14), Vector3(0.0, 0.95, -0.37), color)
	box(holder, Vector3(0.12, 0.5, 0.12), Vector3(0.0, 0.25, 0.0), STEEL)


static func bed(root: Node3D, pos: Vector3, blanket: Color) -> void:
	box(root, Vector3(1.5, 0.12, 2.8), pos + Vector3(0.0, 0.5, 0.0), WHITE)
	box(root, Vector3(1.5, 0.3, 2.8), pos + Vector3(0.0, 0.25, 0.0), STEEL)
	box(root, Vector3(1.5, 0.14, 1.8), pos + Vector3(0.0, 0.62, 0.45), blanket)
	box(root, Vector3(1.0, 0.18, 0.6), pos + Vector3(0.0, 0.62, -1.0), WHITE)
	box(root, Vector3(1.5, 0.6, 0.1), pos + Vector3(0.0, 0.8, -1.4), STEEL)


static func shelf(root: Node3D, pos: Vector3, width: float, yaw: float = 0.0) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw, 0.0)
	root.add_child(holder)
	box(holder, Vector3(width, 2.4, 0.7), Vector3(0.0, 1.2, 0.0), WOOD)
	var colors := [
		Color(0.95, 0.80, 0.35), Color(0.55, 0.75, 0.95), Color(0.90, 0.45, 0.45), Color(0.55, 0.85, 0.60)
	]
	for row in 3:
		for col in 3:
			var x := (float(col) - 1.0) * (width / 3.2)
			box(
				holder,
				Vector3(width / 4.0, 0.42, 0.5),
				Vector3(x, 0.5 + 0.75 * float(row), 0.12),
				colors[(row + col) % colors.size()]
			)


static func desk(root: Node3D, pos: Vector3, width: float, with_screen: bool = true) -> void:
	box(root, Vector3(width, 0.12, 1.1), pos + Vector3(0.0, 1.0, 0.0), WHITE)
	box(root, Vector3(width, 0.95, 0.12), pos + Vector3(0.0, 0.5, 0.45), Color(0.80, 0.84, 0.90))
	if with_screen:
		monitor(root, pos + Vector3(0.0, 1.55, -0.1))


static func ambulance(root: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var van := Node3D.new()
	van.position = pos
	van.rotation_degrees = Vector3(0.0, yaw, 0.0)
	root.add_child(van)
	box(van, Vector3(2.7, 2.1, 3.4), Vector3(0.0, 1.55, -0.6), WHITE)
	box(van, Vector3(2.7, 1.5, 1.4), Vector3(0.0, 1.25, 1.8), WHITE)
	box(van, Vector3(2.5, 0.7, 0.12), Vector3(0.0, 1.65, 2.52), Color(0.45, 0.72, 0.95))
	box(van, Vector3(2.75, 0.4, 4.9), Vector3(0.0, 1.1, 0.35), Color(0.90, 0.20, 0.22))
	box(van, Vector3(0.12, 1.0, 0.34), Vector3(1.38, 1.95, -0.6), Color(0.90, 0.20, 0.22))
	box(van, Vector3(0.12, 0.34, 1.0), Vector3(1.38, 1.95, -0.6), Color(0.90, 0.20, 0.22))
	box(van, Vector3(0.7, 0.28, 0.5), Vector3(-0.55, 2.78, 1.6), Color(0.95, 0.2, 0.2))
	box(van, Vector3(0.7, 0.28, 0.5), Vector3(0.55, 2.78, 1.6), Color(0.25, 0.5, 1.0))
	for wx in [-1.35, 1.35]:
		for wz in [-1.6, 1.8]:
			cyl(van, 0.55, 0.4, Vector3(wx, 0.55, wz), DARK, Vector3(0.0, 0.0, 90.0))
	return van


static func decorate(root: Node3D, key: String, c: Vector3) -> void:
	if has_beds_key(key):
		_ward(root, key, c)
	elif key.contains("triage"):
		_triage(root, c)
	elif key.contains("waiting"):
		_waiting(root, c)
	elif key.contains("clinic"):
		_clinic(root, c)
	elif key.contains("radiology"):
		_radiology(root, c)
	elif key.contains("pharmacy"):
		_pharmacy(root, c)
	elif key.contains("supply"):
		_supply(root, c)
	elif key.contains("depot"):
		_depot(root, c)
	elif key.contains("operating") or key.contains("trauma") or key.contains("theater"):
		_operating(root, c)
	elif key.contains("resus"):
		_resus(root, c)
	elif key.contains("ambulance"):
		_ambulance_bay(root, c)
	elif key.contains("elevator"):
		_elevator_room(root, c)
	elif key.contains("doctor"):
		_doctors(root, c)
	elif key.contains("exit"):
		_exit(root, c)


static func _ward(root: Node3D, key: String, c: Vector3) -> void:
	var icu := key.contains("icu")
	var blanket := Color(0.90, 0.40, 0.42) if icu else Color(0.45, 0.65, 0.95)
	for slot in BED_SLOTS:
		var o: Vector2 = slot
		bed(root, c + Vector3(o.x, 0.0, o.y), blanket)
		var side := 1.0 if o.x > 0.0 else -1.0
		box(root, Vector3(0.6, 0.7, 0.6), c + Vector3(o.x + side * 1.35, 0.35, o.y - 0.7), WHITE)
		monitor(root, c + Vector3(o.x + side * 1.35, 1.0, o.y - 0.7), 0.0)
		if icu:
			cyl(root, 0.06, 1.9, c + Vector3(o.x - side * 1.2, 0.95, o.y - 1.0), STEEL)
			box(root, Vector3(0.3, 0.45, 0.2), c + Vector3(o.x - side * 1.2, 1.7, o.y - 1.0), Color(0.6, 0.85, 1.0))
	if key.contains("stepdown") or key.contains("recovery"):
		# glass partitions between the beds
		box(root, Vector3(0.08, 1.8, 2.6), c + Vector3(0.0, 1.2, -1.8), Color(0.75, 0.90, 1.0), 0.4)
		box(root, Vector3(0.08, 1.8, 2.6), c + Vector3(0.0, 1.2, 1.8), Color(0.75, 0.90, 1.0), 0.4)
	plant(root, c + Vector3(0.0, 0.0, 3.2))
	person(root, c + Vector3(0.0, 0.0, 0.0), Color(0.35, 0.80, 0.55), 0.0)


static func plant(root: Node3D, pos: Vector3) -> void:
	cyl(root, 0.35, 0.5, pos + Vector3(0.0, 0.25, 0.0), Color(0.85, 0.62, 0.42))
	var leaves := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.55
	sphere.height = 1.0
	leaves.mesh = sphere
	leaves.material_override = material(Color(0.35, 0.75, 0.40), 1.0)
	leaves.position = pos + Vector3(0.0, 0.95, 0.0)
	root.add_child(leaves)


static func _triage(root: Node3D, c: Vector3) -> void:
	desk(root, c + Vector3(0.0, 0.0, -1.4), 4.2)
	person(root, c + Vector3(1.4, 0.0, -2.9), Color(0.35, 0.80, 0.55), 180.0)
	for sx in [-1.8, 1.8]:
		box(root, Vector3(2.0, 0.5, 0.7), c + Vector3(sx, 0.25, 2.4), BLUE)
		box(root, Vector3(2.0, 0.7, 0.14), c + Vector3(sx, 0.75, 2.7), BLUE)
	plant(root, c + Vector3(-3.0, 0.0, -2.9))
	plant(root, c + Vector3(3.0, 0.0, 3.0))


static func _waiting(root: Node3D, c: Vector3) -> void:
	for row in 2:
		for col in 3:
			chair(root, c + Vector3(-2.2 + 2.2 * float(col), 0.0, -0.4 + 2.2 * float(row)), BLUE, 180.0)
	desk(root, c + Vector3(0.0, 0.0, -2.9), 3.0)
	plant(root, c + Vector3(3.1, 0.0, 3.0))


static func _clinic(root: Node3D, c: Vector3) -> void:
	bed(root, c + Vector3(2.0, 0.0, -0.2), Color(0.55, 0.85, 0.65))
	desk(root, c + Vector3(-1.8, 0.0, -2.9), 3.0)
	chair(root, c + Vector3(-1.8, 0.0, -1.6), BLUE, 0.0)
	chair(root, c + Vector3(-2.2, 0.0, 1.4), BLUE, 90.0)
	box(root, Vector3(1.4, 0.9, 0.7), c + Vector3(-2.9, 0.45, 2.7), WHITE)
	person(root, c + Vector3(-0.5, 0.0, 1.0), Color(0.95, 0.95, 0.98), 0.0)


static func _radiology(root: Node3D, c: Vector3) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.95
	ring.outer_radius = 1.75
	var ring_node := MeshInstance3D.new()
	ring_node.mesh = ring
	ring_node.material_override = material(Color(0.93, 0.94, 0.97), 1.0)
	ring_node.position = c + Vector3(-0.6, 1.9, -1.4)
	ring_node.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(ring_node)
	box(root, Vector3(1.0, 0.3, 4.2), c + Vector3(-0.6, 0.95, 0.0), STEEL)
	box(root, Vector3(1.1, 0.95, 1.1), c + Vector3(-0.6, 0.48, 1.4), Color(0.80, 0.83, 0.90))
	box(root, Vector3(0.1, 1.9, 3.0), c + Vector3(1.6, 1.25, 1.8), Color(0.6, 0.85, 1.0), 0.35)
	desk(root, c + Vector3(2.7, 0.0, 1.9), 1.6)
	person(root, c + Vector3(2.7, 0.0, 0.6), Color(0.95, 0.95, 0.98), 90.0)


static func _pharmacy(root: Node3D, c: Vector3) -> void:
	for sx in [-2.4, 0.0, 2.4]:
		shelf(root, c + Vector3(sx, 0.0, -3.3), 2.1)
	box(root, Vector3(5.2, 1.0, 0.9), c + Vector3(0.0, 0.5, 1.2), WHITE)
	box(root, Vector3(5.2, 0.12, 1.1), c + Vector3(0.0, 1.05, 1.2), WOOD)
	person(root, c + Vector3(0.6, 0.0, -0.5), Color(0.95, 0.95, 0.98), 0.0)


static func _supply(root: Node3D, c: Vector3) -> void:
	shelf(root, c + Vector3(-1.5, 0.0, -3.3), 2.8)
	shelf(root, c + Vector3(1.8, 0.0, -3.3), 2.2)
	shelf(root, c + Vector3(-3.3, 0.0, 0.5), 3.0, 90.0)
	box(root, Vector3(1.0, 0.9, 1.0), c + Vector3(1.0, 0.45, 1.4), Color(0.80, 0.65, 0.45))
	box(root, Vector3(0.9, 0.7, 0.9), c + Vector3(1.1, 1.25, 1.4), Color(0.85, 0.70, 0.50))
	box(root, Vector3(1.0, 0.9, 1.0), c + Vector3(2.4, 0.45, 2.4), Color(0.55, 0.75, 0.95))


static func _depot(root: Node3D, c: Vector3) -> void:
	for sx in [-2.0, 0.0, 2.0]:
		box(root, Vector3(1.6, 0.06, 1.6), c + Vector3(sx, 0.03, 1.8), Color(0.30, 0.85, 0.55))
	for sx in [-2.0, 2.0]:
		box(root, Vector3(1.3, 0.7, 1.3), c + Vector3(sx, 0.4, 1.8), Color(0.20, 0.50, 0.95))
		box(root, Vector3(0.8, 0.5, 0.8), c + Vector3(sx, 1.0, 1.8), WHITE)
	shelf(root, c + Vector3(-1.2, 0.0, -3.3), 2.6)
	box(root, Vector3(1.2, 1.4, 0.5), c + Vector3(2.4, 0.7, -3.3), DARK)
	box(root, Vector3(0.9, 0.5, 0.06), c + Vector3(2.4, 1.1, -3.02), SCREEN)


static func _operating(root: Node3D, c: Vector3) -> void:
	box(root, Vector3(1.3, 0.2, 2.7), c + Vector3(0.0, 1.0, 0.2), WHITE)
	box(root, Vector3(0.5, 0.8, 0.5), c + Vector3(0.0, 0.5, 0.2), STEEL)
	box(root, Vector3(1.2, 0.12, 1.5), c + Vector3(0.0, 1.14, 0.5), Color(0.35, 0.75, 0.80))
	cyl(root, 0.07, 2.0, c + Vector3(0.0, 2.0, 0.2), STEEL)
	cyl(root, 0.95, 0.15, c + Vector3(0.0, 3.0, 0.2), Color(1.0, 0.97, 0.7))
	box(root, Vector3(1.4, 1.5, 0.9), c + Vector3(2.6, 0.75, -2.7), WHITE)
	monitor(root, c + Vector3(2.6, 1.9, -2.5), 0.0)
	box(root, Vector3(1.2, 0.1, 0.8), c + Vector3(-2.7, 1.0, 1.2), STEEL)
	box(root, Vector3(0.1, 1.0, 0.1), c + Vector3(-2.7, 0.5, 1.2), STEEL)
	person(root, c + Vector3(-1.5, 0.0, 0.2), Color(0.20, 0.65, 0.65), 90.0)
	person(root, c + Vector3(1.5, 0.0, 0.2), Color(0.20, 0.65, 0.65), -90.0)


static func _resus(root: Node3D, c: Vector3) -> void:
	bed(root, c + Vector3(-0.6, 0.0, 0.2), Color(0.90, 0.30, 0.32))
	box(root, Vector3(1.1, 1.0, 0.8), c + Vector3(2.4, 0.5, -1.2), Color(0.90, 0.25, 0.25))
	box(root, Vector3(0.8, 0.5, 0.08), c + Vector3(2.4, 1.15, -0.78), SCREEN)
	cyl(root, 0.06, 2.0, c + Vector3(1.4, 1.0, 1.6), STEEL)
	monitor(root, c + Vector3(1.4, 2.1, 1.6), 0.0)
	person(root, c + Vector3(-2.4, 0.0, 0.2), Color(0.20, 0.65, 0.65), 90.0)


static func _ambulance_bay(root: Node3D, c: Vector3) -> void:
	# stretcher inside, red cross on the back wall, the ambulance itself is parked outside
	box(root, Vector3(1.2, 0.12, 2.6), c + Vector3(0.5, 0.95, 0.3), WHITE)
	box(root, Vector3(1.2, 0.18, 1.5), c + Vector3(0.5, 1.05, 0.7), Color(0.90, 0.30, 0.32))
	box(root, Vector3(0.2, 0.8, 0.2), c + Vector3(0.5, 0.5, -0.5), STEEL)
	box(root, Vector3(0.2, 0.8, 0.2), c + Vector3(0.5, 0.5, 1.1), STEEL)
	box(root, Vector3(0.3, 1.2, 0.1), c + Vector3(0.0, 2.0, -3.7), Color(0.90, 0.20, 0.22))
	box(root, Vector3(1.2, 0.3, 0.1), c + Vector3(0.0, 2.0, -3.7), Color(0.90, 0.20, 0.22))
	person(root, c + Vector3(-1.8, 0.0, -1.0), Color(0.35, 0.80, 0.55), 90.0)
	# road and parked ambulance outside the building wall
	var base := c.y - 0.3
	box(root, Vector3(6.0, 0.1, 15.0), Vector3(c.x - 8.6, base + 0.05, c.z), Color(0.34, 0.36, 0.42))
	for i in 5:
		box(root, Vector3(0.25, 0.12, 1.4), Vector3(c.x - 8.6, base + 0.07, c.z - 5.6 + 2.8 * float(i)), WHITE)
	ambulance(root, Vector3(c.x - 8.6, base + 0.1, c.z), 0.0)


static func _elevator_room(root: Node3D, c: Vector3) -> void:
	box(root, Vector3(1.5, 2.6, 0.2), c + Vector3(-0.8, 1.3, -3.65), STEEL)
	box(root, Vector3(1.5, 2.6, 0.2), c + Vector3(0.8, 1.3, -3.65), Color(0.80, 0.83, 0.88))
	box(root, Vector3(0.25, 0.5, 0.1), c + Vector3(2.4, 1.4, -3.7), DARK)
	box(root, Vector3(4.4, 0.06, 4.4), c + Vector3(0.0, 0.03, 0.0), Color(1.0, 0.88, 0.45))


static func _doctors(root: Node3D, c: Vector3) -> void:
	for sx in [-2.3, 0.0, 2.3]:
		desk(root, c + Vector3(sx, 0.0, -2.6), 1.9)
		chair(root, c + Vector3(sx, 0.0, -1.2), BLUE, 180.0)
	person(root, c + Vector3(0.0, 0.0, 1.4), Color(0.95, 0.95, 0.98), 0.0)
	box(root, Vector3(2.4, 0.7, 0.8), c + Vector3(0.0, 0.35, 3.0), WOOD)
	plant(root, c + Vector3(3.2, 0.0, 2.8))


static func _exit(root: Node3D, c: Vector3) -> void:
	box(root, Vector3(1.6, 2.7, 0.2), c + Vector3(-0.9, 1.35, -3.65), Color(0.55, 0.85, 0.95), 0.6)
	box(root, Vector3(1.6, 2.7, 0.2), c + Vector3(0.9, 1.35, -3.65), Color(0.55, 0.85, 0.95), 0.6)
	box(root, Vector3(2.0, 0.5, 0.1), c + Vector3(0.0, 3.0, -3.7), Color(0.20, 0.75, 0.40))
	chair(root, c + Vector3(-2.2, 0.0, 2.2), BLUE, 180.0)
	chair(root, c + Vector3(0.0, 0.0, 2.2), BLUE, 180.0)
