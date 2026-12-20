extends Node

## Juliana's house (`chapter_01_juliana_house.tscn`, built by `JulianaHouseBuilder`; phase 2 of the demo ending: her bedroom). On the saved
## scene, placed at the origin (so house-local is the world): the materials and their textures load; the shell's sizes and the walls'
## thicknesses (rays against its collision); the bedroom door's opening and its door; the window's opening through the wall and its
## casement in it; the bed (1.20 wide, along the right wall, its head at the back partition) and the room's clearances (the walk between
## the wardrobe and the bed, the door's swing, nothing overlapping); the camera markers against the pillow, the mattress and the
## furniture; the nightstand drawer opening and closing through its interaction; what it costs to draw (surfaces, lights, no GI); that
## a fresh build matches the saved one and logs no error. Then the real town (TownBlockout, seed 1990): the house stands where the
## scene says, with the door and the windows where the town draws them.
## Run it as a scene with a renderer (the meshes' data); it quits by itself, non-zero on failure. Nothing is saved: no save session is
## opened and the door and the drawer have no persistent id.

const TOLERANCE: float = 0.002
## A draw-call budget for the whole house (every visible mesh surface is one; the bedroom is most of it).
const SURFACE_BUDGET: int = 150

## Counts the errors logged while it is on (warnings are left out).
class ErrorCounter extends Logger:
	var _mutex: Mutex = Mutex.new()
	var _messages: PackedStringArray = PackedStringArray()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		_messages.append("%s (%s:%d, %s)" % [rationale if not rationale.is_empty() else code, file, line, function])
		_mutex.unlock()

	func take() -> PackedStringArray:
		_mutex.lock()
		var messages: PackedStringArray = _messages.duplicate()
		_messages.clear()
		_mutex.unlock()
		return messages


var test_failed: bool = false
var house: JulianaHouseBuilder = null
var errors: ErrorCounter = ErrorCounter.new()


func _ready() -> void:
	OS.add_logger(errors)
	await get_tree().process_frame

	_check_materials()
	var packed: PackedScene = load(JulianaHouseBuilder.SCENE_PATH) as PackedScene
	_expect(packed != null, "the house scene loads (%s)" % JulianaHouseBuilder.SCENE_PATH)
	if packed == null:
		_finish()
		return

	house = packed.instantiate() as JulianaHouseBuilder
	_expect(house != null, "its root is a JulianaHouseBuilder")
	if house == null:
		_finish()
		return

	add_child(house)
	for i: int in 4:
		await get_tree().physics_frame
	_report_errors("loading the house")

	_check_shell()
	_check_walls_by_rays()
	_check_door()
	_check_window()
	_check_furniture()
	_check_markers()
	await _check_drawer()
	_check_budget()
	_check_rebuild()
	await _check_town()
	_finish()


func _finish() -> void:
	_report_errors("the rest of the test")
	OS.remove_logger(errors)
	print("JULIANA_HOUSE_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _report_errors(when: String) -> void:
	var messages: PackedStringArray = errors.take()
	_expect(messages.is_empty(), "no error logged by %s%s" % [when, "" if messages.is_empty() else ": " + " | ".join(messages)])


# ============================================================
# MATERIALS
# ============================================================

func _check_materials() -> void:
	var textures: int = 0
	var missing: PackedStringArray = PackedStringArray()
	for key: String in JulianaHouseBuilder.MATERIAL_KEYS:
		var path: String = JulianaHouseBuilder.MATERIAL_DIR + key + ".tres"
		var material: Material = load(path) as Material if ResourceLoader.exists(path) else null
		if material == null:
			missing.append(key)
			continue
		if material is ShaderMaterial:
			var shader: Shader = (material as ShaderMaterial).shader
			if shader == null or shader.code.is_empty():
				missing.append(key + " (shader)")
				continue
			for uniform: Dictionary in shader.get_shader_uniform_list():
				if int(uniform["type"]) != TYPE_OBJECT:
					continue
				var texture: Texture2D = (material as ShaderMaterial).get_shader_parameter(uniform["name"]) as Texture2D
				if texture == null:
					missing.append("%s.%s" % [key, uniform["name"]])
				else:
					textures += 1
		elif material is BaseMaterial3D:
			for slot: int in BaseMaterial3D.TEXTURE_MAX:
				if (material as BaseMaterial3D).get_texture(slot) != null:
					textures += 1
	_expect(missing.is_empty(), "all %d materials load, every shader sampler has its texture (%d textures)%s" % [
		JulianaHouseBuilder.MATERIAL_KEYS.size(), textures, "" if missing.is_empty() else "; missing: " + ", ".join(missing)])


# ============================================================
# SHELL
# ============================================================

func _check_shell() -> void:
	var floor_box: AABB = _local_aabb(house.get_node("Shell/Floor"))
	_expect(_near3(floor_box.position, Vector3(JulianaHouseBuilder.INSIDE_MIN.x, JulianaHouseBuilder.FLOOR_Y, JulianaHouseBuilder.INSIDE_MIN.y)) and _near3(floor_box.end, Vector3(JulianaHouseBuilder.INSIDE_MAX.x, JulianaHouseBuilder.FLOOR_Y, JulianaHouseBuilder.INSIDE_MAX.y)),
		"the floor covers the inside of the outer walls at %.2f over the sidewalk (%s)" % [JulianaHouseBuilder.FLOOR_Y, floor_box])
	var ceiling_box: AABB = _local_aabb(house.get_node("Shell/Ceiling"))
	_expect(absf(ceiling_box.position.y - JulianaHouseBuilder.CEILING_Y) < TOLERANCE and absf(ceiling_box.size.y) < TOLERANCE, "the forro is flat at %.2f (%s)" % [JulianaHouseBuilder.CEILING_Y, ceiling_box])
	var walls_box: AABB = _local_aabb(house.get_node("Shell/Walls"))
	_expect(_near3(walls_box.position, Vector3(-4.0, -JulianaHouseBuilder.FOUNDATION_DROP, -3.5)) and _near3(walls_box.size, Vector3(8.0, JulianaHouseBuilder.EAVES_Y + JulianaHouseBuilder.FOUNDATION_DROP, 7.0)),
		"the walls are the town's 8 x 7 m body, from %.3f under the sidewalk to the eaves at %.1f (%s)" % [JulianaHouseBuilder.FOUNDATION_DROP, JulianaHouseBuilder.EAVES_Y, walls_box])
	var room: Rect2 = JulianaHouseBuilder.BEDROOM
	_expect(_near(room.size.x, 2.84) and _near(room.size.y, 3.2) and _near(JulianaHouseBuilder.CEILING_HEIGHT, 2.85), "the bedroom is 2.84 x 3.20 x 2.85 m")
	_expect(_near(room.end.x, JulianaHouseBuilder.INSIDE_MAX.x) and _near(room.end.y, JulianaHouseBuilder.INSIDE_MAX.y), "the bedroom is in the front-right corner (its far sides are the outer walls)")
	var window: Dictionary = JulianaHouseBuilder.bedroom_window_opening()
	_expect(window["x_min"] > room.position.x and window["x_max"] < room.end.x, "the right-hand window (x %.3f) opens into the bedroom" % JulianaHouseBuilder.BEDROOM_WINDOW_X)

	# The roof stays over the ceiling (a flat underside from eave to eave once cut through the rooms below it).
	var low_inside: int = 0
	var roof: MeshInstance3D = house.get_node("Shell/Roof")
	var faces: PackedVector3Array = roof.mesh.get_faces()
	for i: int in range(0, faces.size(), 3):
		var centre: Vector3 = roof.transform * ((faces[i] + faces[i + 1] + faces[i + 2]) / 3.0)
		if absf(centre.x) < 3.95 and absf(centre.z) < 3.45 and centre.y < JulianaHouseBuilder.EAVES_Y - 0.01:
			low_inside += 1
	_expect(low_inside == 0, "no part of the roof hangs under the eaves inside the walls (%d)" % low_inside)


## The shell's thicknesses and heights, by rays against the house's collision (the door's own bodies left out).
func _check_walls_by_rays() -> void:
	var c: Vector3 = Vector3(2.2, 2.6, 1.7)
	var inner_right: float = _ray_hit(c, c + Vector3(3.0, 0.0, 0.0)).x
	var outer_right: float = _ray_hit(Vector3(6.0, c.y, c.z), Vector3(c.x, c.y, c.z)).x
	var inner_front: float = _ray_hit(c, c + Vector3(0.0, 0.0, 3.0)).z
	var outer_front: float = _ray_hit(Vector3(c.x, c.y, 6.0), c).z
	var room_side: float = _ray_hit(c, c - Vector3(3.0, 0.0, 0.0)).x
	var sala_side: float = _ray_hit(Vector3(0.4, c.y, c.z), c).x
	var back_room: float = _ray_hit(c, c - Vector3(0.0, 0.0, 3.0)).z
	var back_other: float = _ray_hit(Vector3(c.x, c.y, -1.0), c).z
	var ceiling: float = _ray_hit(Vector3(c.x, 1.0, c.z), Vector3(c.x, 5.0, c.z)).y
	var floor_y: float = _ray_hit(Vector3(c.x, 1.0, c.z), Vector3(c.x, -1.0, c.z)).y
	_expect(_near(inner_right, 3.8) and _near(outer_right - inner_right, JulianaHouseBuilder.OUTER_WALL), "the right outer wall: inside face 3.80, %.3f thick" % (outer_right - inner_right))
	_expect(_near(inner_front, 3.3) and _near(outer_front - inner_front, JulianaHouseBuilder.OUTER_WALL), "the front wall: inside face 3.30, %.3f thick" % (outer_front - inner_front))
	_expect(_near(room_side, JulianaHouseBuilder.BEDROOM.position.x) and _near(room_side - sala_side, JulianaHouseBuilder.PARTITION), "the partition to the sala: bedroom face %.3f, %.3f thick" % [room_side, room_side - sala_side])
	_expect(_near(back_room, JulianaHouseBuilder.BEDROOM.position.y) and _near(back_room - back_other, JulianaHouseBuilder.PARTITION), "the back partition: bedroom face %.3f, %.3f thick" % [back_room, back_room - back_other])
	_expect(_near(floor_y, JulianaHouseBuilder.FLOOR_Y) and _near(ceiling - floor_y, JulianaHouseBuilder.CEILING_HEIGHT), "floor %.3f, ceiling %.3f over it" % [floor_y, ceiling - floor_y])


# ============================================================
# DOOR AND WINDOW
# ============================================================

func _check_door() -> void:
	var from_z: float = JulianaHouseBuilder.BEDROOM_DOOR_FROM
	var to_z: float = from_z + JulianaHouseBuilder.BEDROOM_DOOR_WIDTH
	var top: float = JulianaHouseBuilder.FLOOR_Y + JulianaHouseBuilder.BEDROOM_DOOR_HEIGHT
	var middle: float = (from_z + to_z) * 0.5
	var through: Vector3 = _ray_hit(Vector3(0.3, 1.2, middle), Vector3(1.6, 1.2, middle))
	_expect(through == Vector3.INF, "the doorway is open through the partition (no wall in it)")
	var above: Vector3 = _ray_hit(Vector3(0.3, top + 0.08, middle), Vector3(1.6, top + 0.08, middle))
	var beside_a: Vector3 = _ray_hit(Vector3(0.3, 1.2, from_z - 0.02), Vector3(1.6, 1.2, from_z - 0.02))
	var beside_b: Vector3 = _ray_hit(Vector3(0.3, 1.2, to_z + 0.02), Vector3(1.6, 1.2, to_z + 0.02))
	var inside_a: Vector3 = _ray_hit(Vector3(0.3, 1.2, from_z + 0.02), Vector3(1.6, 1.2, from_z + 0.02))
	var inside_b: Vector3 = _ray_hit(Vector3(0.3, 1.2, to_z - 0.02), Vector3(1.6, 1.2, to_z - 0.02))
	_expect(above != Vector3.INF and beside_a != Vector3.INF and beside_b != Vector3.INF and inside_a == Vector3.INF and inside_b == Vector3.INF,
		"the opening is z %.2f-%.2f, %.2f high (wall above it and on both sides)" % [from_z, to_z, JulianaHouseBuilder.BEDROOM_DOOR_HEIGHT])
	var walls: MeshInstance3D = house.get_node("Shell/Walls")
	_expect(_mesh_crossings(walls, Vector3(0.3, 1.2, middle), Vector3(1.6, 1.2, middle)) == 0, "the plastered walls' mesh is open there too")

	var door: DoorController = house.get_node_or_null("Doors/BedroomDoor") as DoorController
	_expect(door != null, "the bedroom door is the game's DoorController (house_door.tscn)")
	if door == null:
		return
	_expect(_near3(door.position, Vector3(JulianaHouseBuilder.BEDROOM.position.x - JulianaHouseBuilder.PARTITION * 0.5, JulianaHouseBuilder.FLOOR_Y, from_z + JulianaHouseBuilder.LINING)) and _near(door.rotation.y, -PI * 0.5),
		"it hangs on the back jamb in the middle of the partition, at the floor (%s)" % door.position)
	_expect(door.position.z + door.leaf_width <= to_z - JulianaHouseBuilder.LINING + TOLERANCE and door.leaf_height <= JulianaHouseBuilder.BEDROOM_DOOR_HEIGHT - JulianaHouseBuilder.LINING + TOLERANCE,
		"its %.2f x %.2f leaf fits inside the lining" % [door.leaf_width, door.leaf_height])
	_expect(not door.starts_open and door.persistent_id == &"", "it starts closed and is not saved (no persistent id)")
	var leaf_hit: Vector3 = _ray_hit(Vector3(0.3, 1.2, middle), Vector3(1.6, 1.2, middle), true)
	_expect(leaf_hit != Vector3.INF and absf(leaf_hit.x - door.position.x) < 0.06, "closed, its leaf fills the opening (hit at x %.3f)" % leaf_hit.x)

	# Its swing (into the bedroom, against the back partition) clears the furniture.
	var hinge: Vector2 = Vector2(door.position.x, door.position.z)
	var reach: float = door.leaf_width + 0.05
	for path: String in ["Bedroom/Nightstand/Body", "Bedroom/Wardrobe/Body", "Bedroom/Bed/Frame"]:
		var footprint: Rect2 = _footprint(house.get_node(path))
		_expect(_rect_distance(footprint, hinge) > reach, "the door's swing (%.2f m round the hinge) clears %s (%.2f m)" % [reach, path.get_slice("/", 1), _rect_distance(footprint, hinge)])


func _check_window() -> void:
	var window: Dictionary = JulianaHouseBuilder.bedroom_window_opening()
	var x0: float = window["x_min"]
	var x1: float = window["x_max"]
	var y0: float = window["y_min"]
	var y1: float = window["y_max"]
	var wall_z: float = window["z_outer"]
	_expect(_near(JulianaHouseBuilder.BEDROOM_WINDOW_X, 8.0 / 3.0) and _near(JulianaHouseBuilder.WINDOW_CENTRE_Y, 1.7) and _near(x1 - x0, 0.85) and _near(y1 - y0, 1.15),
		"the opening is the town's pane: 0.85 x 1.15 round (%.3f, %.2f)" % [JulianaHouseBuilder.BEDROOM_WINDOW_X, JulianaHouseBuilder.WINDOW_CENTRE_Y])
	var inside_points: Array[Vector2] = [Vector2((x0 + x1) * 0.5, (y0 + y1) * 0.5), Vector2(x0 + 0.03, y0 + 0.03), Vector2(x1 - 0.03, y1 - 0.03)]
	var outside_points: Array[Vector2] = [Vector2(x0 - 0.03, (y0 + y1) * 0.5), Vector2(x1 + 0.03, (y0 + y1) * 0.5), Vector2((x0 + x1) * 0.5, y0 - 0.03), Vector2((x0 + x1) * 0.5, y1 + 0.03)]
	var walls: MeshInstance3D = house.get_node("Shell/Walls")
	var open_ok: bool = true
	for p: Vector2 in inside_points:
		open_ok = open_ok and _mesh_crossings(walls, Vector3(p.x, p.y, 2.5), Vector3(p.x, p.y, 4.5)) == 0
	var closed_ok: bool = true
	for p: Vector2 in outside_points:
		closed_ok = closed_ok and _mesh_crossings(walls, Vector3(p.x, p.y, 2.5), Vector3(p.x, p.y, 4.5)) >= 2
	_expect(open_ok and closed_ok, "the walls' mesh is open through the wall in the opening and closed round it (both faces)")
	var glass_hit: Vector3 = _ray_hit(Vector3(JulianaHouseBuilder.BEDROOM_WINDOW_X, JulianaHouseBuilder.WINDOW_CENTRE_Y, 6.0), Vector3(JulianaHouseBuilder.BEDROOM_WINDOW_X, JulianaHouseBuilder.WINDOW_CENTRE_Y, 2.0))
	_expect(glass_hit != Vector3.INF and glass_hit.z < wall_z - 0.05, "from the street a ray goes into the opening as far as the glass's collision (z %.3f)" % glass_hit.z)

	var casement: AABB = _local_aabb(house.get_node("Bedroom/Window/Casement"))
	var glass: AABB = _local_aabb(house.get_node("Bedroom/Window/Glass"))
	_expect(casement.position.x >= x0 - TOLERANCE and casement.end.x <= x1 + TOLERANCE and casement.position.y >= y0 - TOLERANCE and casement.end.y <= y1 + TOLERANCE
		and casement.position.z >= float(window["z_inner"]) - TOLERANCE and casement.end.z <= wall_z + TOLERANCE, "the casement sits in the opening, in the wall's depth (%s)" % casement)
	_expect(glass.position.x >= x0 and glass.end.x <= x1 and glass.position.y >= y0 and glass.end.y <= y1, "and its glass too")
	var curtains: AABB = _local_aabb(house.get_node("Bedroom/Window/Curtains"))
	_expect(curtains.end.z < float(window["z_inner"]) and curtains.position.x < x0 and curtains.end.x > x1, "the curtains hang in the room, wider than the opening")


# ============================================================
# FURNITURE
# ============================================================

func _check_furniture() -> void:
	var room: Rect2 = JulianaHouseBuilder.BEDROOM
	var frame: AABB = _local_aabb(house.get_node("Bedroom/Bed/Frame"))
	var mattress: AABB = _local_aabb(house.get_node("Bedroom/Bed/Bedding"))
	_expect(frame.size.x >= JulianaHouseBuilder.BED_WIDTH - TOLERANCE and frame.size.x <= JulianaHouseBuilder.BED_WIDTH + 0.05 and frame.size.z > 1.93 and frame.size.z < 2.02,
		"the bed is 1.20 wide over its rails (%.2f over the corner posts), %.2f long" % [frame.size.x, frame.size.z])
	_expect(mattress.size.x < JulianaHouseBuilder.BED_WIDTH and mattress.size.x > JulianaHouseBuilder.BED_WIDTH - 0.12, "its mattress (%.2f wide) fits between the rails" % mattress.size.x)
	var centre: Vector3 = frame.get_center()
	_expect(absf(centre.x - JulianaHouseBuilder.BED_CENTRE.x) < 0.03 and absf(centre.z - JulianaHouseBuilder.BED_CENTRE.z) < 0.04, "centred about (%.2f, %.2f)" % [centre.x, centre.z])
	_expect(room.end.x - frame.end.x < 0.15 and frame.end.x <= room.end.x + TOLERANCE, "along the right outer wall (%.2f m from it)" % (room.end.x - frame.end.x))
	_expect(frame.position.z >= room.position.y - TOLERANCE and frame.position.z - room.position.y < 0.03, "its head against the back partition, its foot towards the window")

	var wardrobe: AABB = _local_aabb(house.get_node("Bedroom/Wardrobe/Body"))
	# 1.20 x 2.00 x 0.55, its cornice standing a little proud of it.
	_expect(absf(wardrobe.size.z - JulianaHouseBuilder.WARDROBE_SIZE.x) < 0.07 and absf(wardrobe.size.y - JulianaHouseBuilder.WARDROBE_SIZE.y) < 0.03 and absf(wardrobe.size.x - JulianaHouseBuilder.WARDROBE_SIZE.z) < 0.06,
		"the wardrobe is 1.20 x 2.00 x 0.55 (%.2f wide, %.2f tall, %.2f deep over its cornice)" % [wardrobe.size.z, wardrobe.size.y, wardrobe.size.x])
	_expect(wardrobe.position.z > JulianaHouseBuilder.BEDROOM_DOOR_FROM + JulianaHouseBuilder.BEDROOM_DOOR_WIDTH and wardrobe.end.z < room.end.y and wardrobe.position.x - room.position.x < 0.03,
		"against the sala-side wall between the door and the front wall")
	var walk: float = frame.position.x - wardrobe.end.x
	_expect(walk > 0.8, "%.2f m to walk between the wardrobe and the bed" % walk)

	var pieces: Dictionary = {
		"bed": frame,
		"nightstand": _local_aabb(house.get_node("Bedroom/Nightstand/Body")),
		"wardrobe": wardrobe,
		"low cabinet": _local_aabb(house.get_node("Bedroom/LowCabinet")),
		"chair": _local_aabb(house.get_node("Bedroom/ClothesChair")),
	}
	var room_box: AABB = AABB(Vector3(room.position.x, JulianaHouseBuilder.FLOOR_Y, room.position.y), Vector3(room.size.x, JulianaHouseBuilder.CEILING_HEIGHT, room.size.y)).grow(0.005)
	var names: Array = pieces.keys()
	for i: int in names.size():
		var piece: AABB = pieces[names[i]]
		_expect(room_box.encloses(piece), "the %s is inside the bedroom (%s)" % [names[i], piece])
		for j: int in range(i + 1, names.size()):
			_expect(not piece.grow(-0.003).intersects((pieces[names[j]] as AABB).grow(-0.003)), "the %s and the %s do not overlap" % [names[i], names[j]])
	var window: Dictionary = JulianaHouseBuilder.bedroom_window_opening()
	var cabinet: AABB = pieces["low cabinet"]
	_expect(cabinet.end.y < float(window["y_min"]) and room.end.y - cabinet.end.z < 0.05, "the low cabinet stands against the front wall, under the window's sill height")


# ============================================================
# MARKERS
# ============================================================

func _check_markers() -> void:
	var expected: Dictionary = {"BedWake": JulianaHouseBuilder.BED_WAKE_EYE, "BedEdgeSit": JulianaHouseBuilder.BED_EDGE_EYE, "StandUp": JulianaHouseBuilder.STAND_UP_EYE, "DoorwayEye": JulianaHouseBuilder.DOORWAY_EYE}
	var room: Rect2 = JulianaHouseBuilder.BEDROOM
	for marker_name: String in expected:
		var marker: Marker3D = house.get_node_or_null("Markers/" + marker_name) as Marker3D
		_expect(marker != null and _near3(marker.position, expected[marker_name]), "the %s marker is at %s" % [marker_name, expected[marker_name]])
		if marker == null:
			continue
		_expect(room.grow(-0.1).has_point(Vector2(marker.position.x, marker.position.z)) and marker.position.y < JulianaHouseBuilder.CEILING_Y - 0.3, "  in the bedroom, under the ceiling")
		_expect(_clear_of_collision(marker.position, 0.08), "  nothing solid within 8 cm of the eye (the camera's near plane)")

	var bedding: MeshInstance3D = house.get_node("Bedroom/Bed/Bedding")
	var blanket: MeshInstance3D = house.get_node("Bedroom/Bed/Blanket")
	var mattress_top: float = JulianaHouseBuilder.FLOOR_Y + JulianaHouseBuilder.MATTRESS_TOP
	var wake: Node3D = house.get_node("Markers/BedWake")
	var pillow_y: float = _surface_under([bedding, blanket], wake.position)
	_expect(pillow_y > mattress_top + 0.03 and wake.position.y - pillow_y > 0.05 and wake.position.y - pillow_y < 0.15,
		"BedWake: the eye is %.3f m over the pillow (in its hollow, %.3f over the mattress)" % [wake.position.y - pillow_y, pillow_y - mattress_top])
	var wake_view: Vector3 = -wake.basis.z
	_expect(wake_view.dot(Vector3.UP) > 0.85 and wake.basis.y.dot(Vector3.FORWARD) > 0.3, "  looking up at the ceiling (%.2f), the top of the picture towards the headboard" % wake_view.dot(Vector3.UP))

	var sit: Node3D = house.get_node("Markers/BedEdgeSit")
	var seat_y: float = _surface_under([bedding, blanket], sit.position + Vector3(0.1, 0.0, 0.0))
	var bed: AABB = _local_aabb(house.get_node("Bedroom/Bed/Frame"))
	_expect(sit.position.y - seat_y > 0.6 and sit.position.y - seat_y < 0.82 and absf(sit.position.x - bed.position.x) < 0.12,
		"BedEdgeSit: on the room-side edge of the bed, the eye %.2f m over the mattress" % (sit.position.y - seat_y))

	var furniture: Array[Rect2] = [_footprint(house.get_node("Bedroom/Bed/Frame")), _footprint(house.get_node("Bedroom/Nightstand/Body")),
		_footprint(house.get_node("Bedroom/Wardrobe/Body")), _footprint(house.get_node("Bedroom/LowCabinet")), _footprint(house.get_node("Bedroom/ClothesChair"))]
	for marker_name: String in ["StandUp", "DoorwayEye"]:
		var eye: Vector3 = (house.get_node("Markers/" + marker_name) as Node3D).position
		var nearest: float = INF
		for footprint: Rect2 in furniture:
			nearest = minf(nearest, _rect_distance(footprint, Vector2(eye.x, eye.z)))
		_expect(_near(eye.y - JulianaHouseBuilder.FLOOR_Y, JulianaHouseBuilder.STANDING_EYE_HEIGHT) and nearest > 0.22, "%s: a standing eye (%.2f over the floor), %.2f m from the nearest furniture" % [marker_name, eye.y - JulianaHouseBuilder.FLOOR_Y, nearest])


# ============================================================
# DRAWER
# ============================================================

func _check_drawer() -> void:
	var drawer: DrawerInteractable = house.get_node_or_null("Bedroom/NightstandDrawer") as DrawerInteractable
	_expect(drawer != null and drawer.drawer_root != null, "the nightstand's drawer is the game's DrawerInteractable")
	if drawer == null or drawer.drawer_root == null:
		return
	_expect(drawer.persistent_id == &"" and not SaveManager.has_active_game(), "it is not saved (no persistent id, no save session)")
	var closed: Vector3 = drawer.drawer_root.global_position
	_expect(drawer.can_interact(null) and drawer.get_prompt_text() == drawer.closed_prompt_text, "it can be used, closed (prompt %s)" % drawer.get_prompt_text())
	drawer.interact(null)
	await get_tree().create_timer(1.5).timeout
	var opened: Vector3 = drawer.drawer_root.global_position
	_expect(_near3(opened - closed, Vector3(0.0, 0.0, 0.27)) and drawer.is_open and drawer.get_prompt_text() == drawer.opened_prompt_text,
		"interacting slides it 0.27 m out of the nightstand's front (moved %s)" % (opened - closed))
	var bed: AABB = _local_aabb(house.get_node("Bedroom/Bed/Frame"))
	_expect(_local_aabb(drawer).end.x < bed.position.x, "open, it clears the bed")
	drawer.interact(null)
	await get_tree().create_timer(1.5).timeout
	_expect(_near3(drawer.drawer_root.global_position, closed) and not drawer.is_open, "interacting again slides it shut")


# ============================================================
# COST
# ============================================================

func _check_budget() -> void:
	var surfaces: int = 0
	var meshes: int = 0
	for node: Node in house.find_children("*", "MeshInstance3D", true, false):
		var mesh_node: MeshInstance3D = node as MeshInstance3D
		if mesh_node.mesh == null or not mesh_node.is_visible_in_tree():
			continue
		meshes += 1
		surfaces += mesh_node.mesh.get_surface_count()
	_expect(surfaces <= SURFACE_BUDGET, "%d mesh surfaces in %d meshes: at most that many draw calls (the budget is %d)" % [surfaces, meshes, SURFACE_BUDGET])

	var shadowed: PackedStringArray = PackedStringArray()
	var shown: int = 0
	for node: Node in house.find_children("*", "Light3D", true, false):
		var light: Light3D = node as Light3D
		if not light.is_visible_in_tree():
			continue
		shown += 1
		if light.shadow_enabled:
			shadowed.append(light.name)
	_expect(shadowed.size() == 1 and shadowed[0] == "WindowDaylight", "one shadowed light, the window's daylight (%s; %d lights shown, the lamps' off)" % [", ".join(shadowed), shown])
	_expect(house.find_children("*", "VoxelGI", true, false).is_empty() and house.find_children("*", "LightmapGI", true, false).is_empty()
		and house.find_children("*", "GPUParticles3D", true, false).is_empty(), "no realtime GI, no lightmap, no particles")

	for node: Node in house.find_children("*", "ReflectionProbe", true, false):
		var probe: ReflectionProbe = node as ReflectionProbe
		var box: AABB = AABB(probe.position - probe.size * 0.5, probe.size)
		var outside_ok: bool = box.end.x < JulianaHouseBuilder.HOUSE_WIDTH * 0.5 and box.position.x > -JulianaHouseBuilder.HOUSE_WIDTH * 0.5 and box.end.z < JulianaHouseBuilder.HOUSE_DEPTH * 0.5 and box.position.z > -JulianaHouseBuilder.HOUSE_DEPTH * 0.5
		_expect(probe.update_mode == ReflectionProbe.UPDATE_ONCE and probe.interior and outside_ok, "%s updates once, is interior, and leaves the exterior faces outside it (%s)" % [probe.name, box])
	var bedroom_probe: ReflectionProbe = house.get_node("Lighting/BedroomProbe")
	var bedroom_box: AABB = AABB(bedroom_probe.position - bedroom_probe.size * 0.5, bedroom_probe.size)
	var room_box: AABB = AABB(Vector3(JulianaHouseBuilder.BEDROOM.position.x, JulianaHouseBuilder.FLOOR_Y, JulianaHouseBuilder.BEDROOM.position.y), Vector3(JulianaHouseBuilder.BEDROOM.size.x, JulianaHouseBuilder.CEILING_HEIGHT, JulianaHouseBuilder.BEDROOM.size.y))
	_expect(bedroom_box.encloses(room_box.grow(bedroom_probe.blend_distance + 0.01)), "the bedroom's probe reaches past every wall, the floor and the ceiling (so its ambient lights them)")

	var untextured: PackedStringArray = PackedStringArray()
	for node: Node in house.find_children("*", "MeshInstance3D", true, false):
		var mesh_node: MeshInstance3D = node as MeshInstance3D
		if mesh_node.owner != house or mesh_node.mesh == null:
			continue
		for surface: int in mesh_node.mesh.get_surface_count():
			if mesh_node.get_active_material(surface) == null:
				untextured.append("%s #%d" % [house.get_path_to(mesh_node), surface])
	_expect(untextured.is_empty(), "every surface the builder made has a material%s" % ("" if untextured.is_empty() else ": " + ", ".join(untextured)))


# ============================================================
# A FRESH BUILD
# ============================================================

func _check_rebuild() -> void:
	errors.take()
	var fresh: JulianaHouseBuilder = JulianaHouseBuilder.new()
	fresh.name = "Fresh"
	fresh.rebuild(fresh)
	var messages: PackedStringArray = errors.take()
	_expect(messages.is_empty(), "a fresh build logs no error%s" % ("" if messages.is_empty() else ": " + " | ".join(messages)))

	var saved_nodes: Dictionary = _owned_nodes(house)
	var fresh_nodes: Dictionary = _owned_nodes(fresh)
	var only_saved: Array = saved_nodes.keys().filter(func(path: String) -> bool: return not fresh_nodes.has(path))
	var only_fresh: Array = fresh_nodes.keys().filter(func(path: String) -> bool: return not saved_nodes.has(path))
	_expect(only_saved.is_empty() and only_fresh.is_empty(), "it makes the saved scene's %d nodes%s" % [saved_nodes.size(),
		"" if only_saved.is_empty() and only_fresh.is_empty() else " (only saved: %s; only fresh: %s)" % [only_saved, only_fresh]])
	var different: PackedStringArray = PackedStringArray()
	for path: String in saved_nodes:
		if not fresh_nodes.has(path) or not saved_nodes[path] is MeshInstance3D:
			continue
		var a: Mesh = (saved_nodes[path] as MeshInstance3D).mesh
		var c: Mesh = (fresh_nodes[path] as MeshInstance3D).mesh
		if a == null or c == null or a.get_surface_count() != c.get_surface_count():
			different.append(path)
			continue
		for surface: int in a.get_surface_count():
			var a_material: Material = a.surface_get_material(surface)
			var c_material: Material = c.surface_get_material(surface)
			if a.surface_get_array_len(surface) != c.surface_get_array_len(surface) or not _same_material(a_material, c_material):
				different.append("%s #%d" % [path, surface])
		if not a.get_aabb().is_equal_approx(c.get_aabb()):
			different.append(path + " (bounds)")
	_expect(different.is_empty(), "with the same meshes (surfaces, vertices, materials, bounds): the saved scene is up to date%s" % ("" if different.is_empty() else ": " + ", ".join(different)))
	fresh.free()


## The same material file, or (a material made in code, `HouseProps`'s, saved inside the scene) the same kind and look.
func _same_material(a: Material, c: Material) -> bool:
	if a == null or c == null:
		return a == c
	if not c.resource_path.is_empty():
		return a.resource_path == c.resource_path
	if a.get_class() != c.get_class():
		return false
	if a is BaseMaterial3D:
		var x: BaseMaterial3D = a as BaseMaterial3D
		var y: BaseMaterial3D = c as BaseMaterial3D
		return x.albedo_color.is_equal_approx(y.albedo_color) and is_equal_approx(x.roughness, y.roughness) and x.emission_enabled == y.emission_enabled
	return true


func _owned_nodes(root: Node) -> Dictionary:
	var nodes: Dictionary = {}
	for node: Node in root.find_children("*", "", true, false):
		if node.owner == root:
			nodes[str(root.get_path_to(node))] = node
	return nodes


# ============================================================
# THE TOWN
# ============================================================

func _check_town() -> void:
	var town: TownBlockout = TownBlockout.new()
	town.build_environment = false
	town.build_street_lamps = false
	town.build_scenery = false
	add_child(town)
	await get_tree().process_frame
	var info: Dictionary = town.landmarks.get("JulianasHouse", {})
	_expect(not info.is_empty(), "the town has Juliana's house (its JulianasHouse landmark)")
	if info.is_empty():
		town.queue_free()
		return

	var base: Vector3 = info["base"]
	_expect(base.distance_to(JulianaHouseBuilder.TOWN_POSITION) < TOLERANCE and absf(rad_to_deg(float(info["theta"])) - JulianaHouseBuilder.TOWN_YAW_DEGREES) < 0.01 and info["size"] == Vector2(JulianaHouseBuilder.HOUSE_WIDTH, JulianaHouseBuilder.HOUSE_DEPTH),
		"it stands where this scene is placed: %s, turned %.3f degrees, 8 x 7 m" % [base, rad_to_deg(float(info["theta"]))])
	var town_house: Node3D = info["node"]
	_expect(_near(float(town_house.get_meta("door_x", INF)), JulianaHouseBuilder.FRONT_DOOR_X), "its front door is at x %.2f, as here" % JulianaHouseBuilder.FRONT_DOOR_X)
	var body: CSGBox3D = town_house.get_node_or_null("Body") as CSGBox3D
	if body != null:
		_expect(_near(body.position.y + body.size.y * 0.5, JulianaHouseBuilder.EAVES_Y) and _near(body.position.y - body.size.y * 0.5, -JulianaHouseBuilder.FOUNDATION_DROP),
			"its body runs from %.3f to the eaves at %.1f, as here" % [-JulianaHouseBuilder.FOUNDATION_DROP, JulianaHouseBuilder.EAVES_Y])

	# The window frames the town draws on the front (1.05 x 1.35, their face 0.035 out of the wall), against the ones here.
	var town_details: MeshInstance3D = town_house.get_node("Details")
	var town_vertices: PackedVector3Array = town_details.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var here_details: MeshInstance3D = house.get_node("Exterior/FrontDetails")
	var here_vertices: PackedVector3Array = PackedVector3Array()
	for surface: int in here_details.mesh.get_surface_count():
		here_vertices.append_array(here_details.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
	for window_x: float in [JulianaHouseBuilder.CENTRE_WINDOW_X, JulianaHouseBuilder.BEDROOM_WINDOW_X]:
		var corners: Array[Vector3] = []
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				corners.append(Vector3(window_x + sx * JulianaHouseBuilder.WINDOW_FRAME.x * 0.5, JulianaHouseBuilder.WINDOW_CENTRE_Y + sy * JulianaHouseBuilder.WINDOW_FRAME.y * 0.5, JulianaHouseBuilder.HOUSE_DEPTH * 0.5 + 0.035))
		_expect(_has_all(town_vertices, corners, town_details.transform) and _has_all(here_vertices, corners, here_details.transform),
			"the window frame at x %.3f is where the town draws it, here and there" % window_x)
	var shutter: Vector3 = Vector3(JulianaHouseBuilder.BEDROOM_WINDOW_X + 0.7 + 0.21, JulianaHouseBuilder.WINDOW_CENTRE_Y + 0.6, JulianaHouseBuilder.HOUSE_DEPTH * 0.5 + 0.085)
	var centre_shutter: Vector3 = Vector3(JulianaHouseBuilder.CENTRE_WINDOW_X + 0.7 + 0.21, JulianaHouseBuilder.WINDOW_CENTRE_Y + 0.6, JulianaHouseBuilder.HOUSE_DEPTH * 0.5 + 0.085)
	_expect(_has_all(town_vertices, [centre_shutter], town_details.transform) and not _has_all(town_vertices, [shutter], town_details.transform)
		and _has_all(here_vertices, [centre_shutter], here_details.transform) and not _has_all(here_vertices, [shutter], here_details.transform),
		"green shutters on the middle window only, in the town and here")
	town.queue_free()
	await get_tree().process_frame


func _has_all(vertices: PackedVector3Array, points: Array, xform: Transform3D) -> bool:
	for point: Vector3 in points:
		var found: bool = false
		for vertex: Vector3 in vertices:
			if (xform * vertex).distance_to(point) < 0.003:
				found = true
				break
		if not found:
			return false
	return true


# ============================================================
# HELPERS
# ============================================================

## The house-local bounds of a node's meshes (the node and everything under it), from their vertices.
func _local_aabb(node: Node) -> AABB:
	var to_house: Transform3D = house.global_transform.affine_inverse()
	var result: AABB = AABB()
	var first: bool = true
	var nodes: Array[Node] = [node]
	nodes.append_array(node.find_children("*", "MeshInstance3D", true, false))
	for item: Node in nodes:
		var mesh_node: MeshInstance3D = item as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			continue
		var xform: Transform3D = to_house * mesh_node.global_transform
		var faces: PackedVector3Array = mesh_node.mesh.get_faces()
		for vertex: Vector3 in faces:
			var point: Vector3 = xform * vertex
			if first:
				result = AABB(point, Vector3.ZERO)
				first = false
			else:
				result = result.expand(point)
	return result


func _footprint(node: Node) -> Rect2:
	var box: AABB = _local_aabb(node)
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


func _rect_distance(rect: Rect2, point: Vector2) -> float:
	var dx: float = maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), 0.0)
	var dz: float = maxf(maxf(rect.position.y - point.y, point.y - rect.end.y), 0.0)
	return Vector2(dx, dz).length()


## Where a ray first meets the house's collision (Vector3.INF for nothing); the door's own bodies only when `with_door`.
func _ray_hit(from: Vector3, to: Vector3, with_door: bool = false) -> Vector3:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(house.to_global(from), house.to_global(to))
	if not with_door:
		var excluded: Array[RID] = []
		for node: Node in house.get_node("Doors").find_children("*", "CollisionObject3D", true, false):
			excluded.append((node as CollisionObject3D).get_rid())
		query.exclude = excluded
	var hit: Dictionary = house.get_world_3d().direct_space_state.intersect_ray(query)
	return house.to_local(hit["position"]) if not hit.is_empty() else Vector3.INF


func _clear_of_collision(point: Vector3, radius: float) -> bool:
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = radius
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis(), house.to_global(point))
	return house.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## How many of a mesh's triangles a segment crosses.
func _mesh_crossings(mesh_node: MeshInstance3D, from: Vector3, to: Vector3) -> int:
	var to_mesh: Transform3D = (house.global_transform.affine_inverse() * mesh_node.global_transform).affine_inverse()
	var a: Vector3 = to_mesh * from
	var c: Vector3 = to_mesh * to
	var faces: PackedVector3Array = mesh_node.mesh.get_faces()
	var count: int = 0
	for i: int in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(a, c, faces[i], faces[i + 1], faces[i + 2]) != null:
			count += 1
	return count


## The highest point of the meshes straight under (and over) a house-local point's x and z (-INF if none).
func _surface_under(mesh_nodes: Array, point: Vector3) -> float:
	var best: float = -INF
	for mesh_node: MeshInstance3D in mesh_nodes:
		var to_house: Transform3D = house.global_transform.affine_inverse() * mesh_node.global_transform
		var to_mesh: Transform3D = to_house.affine_inverse()
		var a: Vector3 = to_mesh * Vector3(point.x, 3.0, point.z)
		var c: Vector3 = to_mesh * Vector3(point.x, -1.0, point.z)
		var faces: PackedVector3Array = mesh_node.mesh.get_faces()
		for i: int in range(0, faces.size(), 3):
			var hit: Variant = Geometry3D.segment_intersects_triangle(a, c, faces[i], faces[i + 1], faces[i + 2])
			if hit != null:
				best = maxf(best, (to_house * (hit as Vector3)).y)
	return best


func _near(a: float, c: float) -> bool:
	return absf(a - c) < TOLERANCE


func _near3(a: Vector3, c: Vector3) -> bool:
	return a.distance_to(c) < TOLERANCE


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
		return

	test_failed = true
	print("FAIL - ", message)
