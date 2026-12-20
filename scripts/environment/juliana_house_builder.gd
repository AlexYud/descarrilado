@tool
extends Node3D
class_name JulianaHouseBuilder

## Juliana's house in the town, from the inside: the shell of the red one-storey house of Rua Alta (8 x 7 m, the same front as the town's
## blockout: its door, its two windows, the green shutters on the middle one) and, inside it, her bedroom in the front-right corner,
## furnished and lived in, with the doorway to the future living room (the sala). The other rooms are not built yet: past the bedroom the
## house is an empty shell (floor, ceiling, the plastered outer walls).
##
## The geometry is made here in the editor and SAVED in `chapter_01_juliana_house.tscn` (nothing is built when the game runs): open the
## scene and press "Rebuild the house" in the inspector, or bake it headless with `res://scripts/tools/build_juliana_house.tscn`. Like
## `UnfinishedHouseBuilder` the plan lives in constants and is drawn from boxes; unlike it, the boxes are merged into a few meshes (one
## surface per material) so the room is cheap to draw, and the materials are files in `assets/materials/juliana_house/`.
##
## House-local frame: the origin is the middle of the exterior's base (the sidewalk, where the town's blockout stands the house), +X is
## to the right seen from the street, +Z points to the street (the front face is at z +3.5), +Y up. The town puts the house at
## `TOWN_POSITION`, turned `TOWN_YAW_DEGREES` (see `town_transform`). The floor is `FLOOR_Y` above the sidewalk.
##
## The town's own blockout of this house (TownBlockout's `JulianasHouse`: a solid red box with a merged mesh of door, frames, dark panes
## and shutters) is what the overlook shows. In the playable town (`chapter_01_town.tscn`) this scene stands in its place: the town leaves its
## blockout out and cuts the house's footprint out of its ground (`TownBlockout.omitted_landmarks`).

const SCENE_PATH: String = "res://scenes/levels/chapter_01_juliana_house.tscn"

# --- Where the town has the house (TownBlockout, seed 1990: its `JulianasHouse` landmark).
const TOWN_POSITION: Vector3 = Vector3(-18.274, 7.249, -38.806)
const TOWN_YAW_DEGREES: float = -13.93

# --- The exterior, as the town's blockout builds it (`_spawn_house` for a one-storey key house: 3.2 m to the eaves, the body sunk
# `FOUNDATION_DROP` below the base, the roof kind 0 with the measured rise).
const HOUSE_WIDTH: float = 8.0
const HOUSE_DEPTH: float = 7.0
const EAVES_Y: float = 3.2
const FOUNDATION_DROP: float = 0.631
const ROOF_RIDGE_Y: float = 4.707
const FRONT_DOOR_X: float = -1.76
const CENTRE_WINDOW_X: float = 0.0
const BEDROOM_WINDOW_X: float = 8.0 / 3.0
const WINDOW_CENTRE_Y: float = 1.7
## The window's dark pane in the town (the glass opening here) and its frame.
const WINDOW_OPENING: Vector2 = Vector2(0.85, 1.15)
const WINDOW_FRAME: Vector2 = Vector2(1.05, 1.35)
const WALL_COLOUR: Color = Color(0.62, 0.14, 0.12)
const DOOR_COLOUR: Color = Color(0.298, 0.2, 0.1176)
const DOOR_HEADER_COLOUR: Color = Color(0.7529, 0.4392, 0.4275)
const FRAME_COLOUR: Color = Color(0.7686, 0.4824, 0.4706)
const PANE_COLOUR: Color = Color(0.0471, 0.0588, 0.0667)
const SHUTTER_COLOUR: Color = Color(0.1176, 0.298, 0.1765)

# --- The interior.
const FLOOR_Y: float = 0.17
const OUTER_WALL: float = 0.2
const PARTITION: float = 0.12
const CEILING_HEIGHT: float = 2.85
const CEILING_Y: float = FLOOR_Y + CEILING_HEIGHT
## The inside faces of the outer walls.
const INSIDE_MIN: Vector2 = Vector2(-HOUSE_WIDTH * 0.5 + OUTER_WALL, -HOUSE_DEPTH * 0.5 + OUTER_WALL)
const INSIDE_MAX: Vector2 = Vector2(HOUSE_WIDTH * 0.5 - OUTER_WALL, HOUSE_DEPTH * 0.5 - OUTER_WALL)
## The bedroom's floor (x, z, width, depth), between the partitions and the outer walls.
const BEDROOM: Rect2 = Rect2(0.96, 0.1, 2.84, 3.2)
## The bedroom door: in the partition to the sala (its middle at x `BEDROOM.position.x - PARTITION / 2`), from z `BEDROOM_DOOR_FROM`.
const BEDROOM_DOOR_FROM: float = 0.22
const BEDROOM_DOOR_WIDTH: float = 0.8
const BEDROOM_DOOR_HEIGHT: float = 2.1
## The door lining (the jambs and the head inside the opening) and the casing round it on both faces.
const LINING: float = 0.02
const CASING_WIDTH: float = 0.06
const CASING_THICKNESS: float = 0.012
const SKIRTING_HEIGHT: float = 0.1
const SKIRTING_THICKNESS: float = 0.015
const MOULDING: float = 0.045

# --- The furniture (house-local; y 0 is the floor's top for the props, FLOOR_Y is added).
## Her bed: 1.20 wide (a "cama de viúva"), not the unfinished house's 1.40 double; its head against the back partition.
const BED_CENTRE: Vector3 = Vector3(3.08, FLOOR_Y, 1.09)
const BED_WIDTH: float = 1.2
const BED_LENGTH: float = 1.95
const MATTRESS_TOP: float = 0.5
const MATTRESS_SIZE: Vector3 = Vector3(1.12, 0.2, 1.86)
## The blanket: how far it hangs over the sides (its hem stays above the side rails' tops, 0.32), turned and pushed off true a little.
const BLANKET_HANG: float = 0.2
const BLANKET_TWIST_DEGREES: float = 2.5
const BLANKET_SHIFT: Vector2 = Vector2(0.02, 0.0)
const BED_RAIL_TOP: float = 0.32
## The bedroom's daylight ambient (its reflection probe's), how far the probes' boxes reach past the rooms' surfaces (less than the outer
## walls' thickness: the exterior faces must stay outside them), and their blend.
const BEDROOM_AMBIENT: Color = Color(0.33, 0.355, 0.37)
const PROBE_MARGIN: float = 0.1
const PROBE_BLEND: float = 0.04
## The wardrobe on the sala-side wall, between the bedroom door and the front wall: width (along z), height, depth (along x).
const WARDROBE_SIZE: Vector3 = Vector3(1.2, 2.0, 0.55)
const WARDROBE_CENTRE_Z: float = 1.82
const WARDROBE_BACK_X: float = 0.975
const NIGHTSTAND_POSITION: Vector3 = Vector3(2.17, FLOOR_Y, 0.28)
const NIGHTSTAND_TOP: float = 0.575
## `wood_cabinet_small.glb` (its front is the file's +X), left of the window against the front wall.
const CABINET_PATH: String = "res://assets/models/furniture/wood_cabinet_small/wood_cabinet_small.glb"
const CABINET_POSITION: Vector3 = Vector3(1.69, FLOOR_Y, 2.99)
const CABINET_SIZE: Vector3 = Vector3(0.59, 0.652, 0.78)
const CHAIR_POSITION: Vector3 = Vector3(3.37, FLOOR_Y, 2.86)
const CHAIR_YAW_DEGREES: float = -135.0
const CEILING_LAMP_POSITION: Vector3 = Vector3(2.38, CEILING_Y, 1.7)

# --- Where the camera goes in the waking scene to come (eye positions, house-local; their marker's -Z is the view).
const BED_WAKE_EYE: Vector3 = Vector3(3.0, FLOOR_Y + 0.68, 0.42)
## Up, drifting towards the foot of the bed and a little towards the room (straight up, the wall behind the headboard, 0.32 m away, fills
## half the picture).
const BED_WAKE_LOOK: Vector3 = Vector3(-0.16, 1.0, 0.36)
const BED_EDGE_EYE: Vector3 = Vector3(2.5, FLOOR_Y + 1.2, 0.95)
const STAND_UP_EYE: Vector3 = Vector3(2.1, FLOOR_Y + 1.54, 1.15)
## Standing just inside the bedroom door, past the wardrobe's front (the review's first view; from the opening itself the wardrobe's side
## fills a third of the picture).
const DOORWAY_EYE: Vector3 = Vector3(1.7, FLOOR_Y + 1.54, 0.62)
## The player's eyes are this far over their feet (the 1.65 m capsule).
const STANDING_EYE_HEIGHT: float = 1.54

const MATERIAL_DIR: String = "res://assets/materials/juliana_house/"
## Every material the house uses (`MATERIAL_DIR` + key + ".tres"); a mesh surface is named after its key.
const MATERIAL_KEYS: Array[String] = [
	"lime_plaster_painted", "forro_ceiling", "waxed_floorboards", "painted_trim", "skirting_dark", "exterior_red", "roof_dark",
	"vertex_color_matte", "vertex_color_satin", "vertex_color_foliage", "wood051_furniture", "bed_pine", "sheet_cotton",
	"blanket_wool", "curtain_voile", "dark_cloth", "glass_clear", "mirror", "metal_dark",
]
const DRAWER_SCENE_PATH: String = "res://scenes/objects/unfinished_house/nightstand_drawer.tscn"
const DOOR_SCENE_PATH: String = "res://scenes/objects/unfinished_house/house_door.tscn"

## Rebuilds everything under this node (the saved geometry is replaced).
@export_tool_button("Rebuild the house", "Reload") var rebuild_action: Callable = _rebuild_from_inspector

var _materials: Dictionary = {}


## The house's place in the town (world).
static func town_transform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(TOWN_YAW_DEGREES)), TOWN_POSITION)


## The bedroom's floor rectangle in house-local x and z.
static func bedroom_rect() -> Rect2:
	return BEDROOM


## The bedroom window's opening (house-local): x from-to, y from-to, the outer face's z.
static func bedroom_window_opening() -> Dictionary:
	return {
		"x_min": BEDROOM_WINDOW_X - WINDOW_OPENING.x * 0.5, "x_max": BEDROOM_WINDOW_X + WINDOW_OPENING.x * 0.5,
		"y_min": WINDOW_CENTRE_Y - WINDOW_OPENING.y * 0.5, "y_max": WINDOW_CENTRE_Y + WINDOW_OPENING.y * 0.5,
		"z_outer": HOUSE_DEPTH * 0.5, "z_inner": HOUSE_DEPTH * 0.5 - OUTER_WALL,
	}


func _rebuild_from_inspector() -> void:
	var scene_owner: Node = self
	if Engine.is_editor_hint() and is_inside_tree() and get_tree().edited_scene_root != null:
		scene_owner = get_tree().edited_scene_root
	rebuild(scene_owner)


## Throws away what is under this node and builds the house again; every new node is given `scene_owner` (so it is saved with that
## scene). Works outside the tree too (the bake runner builds it there, so no runtime script of an instanced part runs).
func rebuild(scene_owner: Node) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.free()

	_load_materials()
	_build_shell()
	_build_exterior()
	_build_window()
	_build_bed()
	_build_nightstand()
	_build_wardrobe()
	_build_cabinet()
	_build_chair()
	_build_lamps()
	_build_dressing()
	_build_door()
	_build_lighting()
	_build_markers()
	_build_collision()

	for child: Node in get_children():
		_own(child, scene_owner)


func _own(node: Node, scene_owner: Node) -> void:
	if node != scene_owner:
		node.owner = scene_owner
	# An instanced scene (a .tscn or a .glb) is saved as the instance: its own nodes stay its own.
	if not node.scene_file_path.is_empty():
		return

	for child: Node in node.get_children():
		_own(child, scene_owner)


func _load_materials() -> void:
	_materials.clear()
	for key: String in MATERIAL_KEYS:
		var path: String = MATERIAL_DIR + key + ".tres"
		var material: Material = load(path) as Material
		if material == null:
			push_error("JulianaHouseBuilder: missing material %s" % path)
		_materials[key] = material


func _mat(key: String) -> Material:
	return _materials.get(key) as Material


# ============================================================
# SHELL: outer walls, partitions, floor, ceiling, trim, roof
# ============================================================

func _build_shell() -> void:
	var shell: Node3D = _group(self, "Shell")
	var walls: MeshBatch = MeshBatch.new()
	var half_w: float = HOUSE_WIDTH * 0.5
	var half_d: float = HOUSE_DEPTH * 0.5
	var bottom: float = -FOUNDATION_DROP
	var window: Dictionary = bedroom_window_opening()
	var inner_flag: Color = Color(1.0, 0.0, 0.0)

	# The front wall, round the bedroom window (the sala's window and the front door are still the town's stand-ins on its face).
	var front_faces: Dictionary = {"+z": "exterior_red", "-z": "lime_plaster_painted", "+y": "", "-y": ""}
	var front_colours: Dictionary = {"-z": inner_flag}
	walls.box_between(Vector3(-half_w, bottom, half_d - OUTER_WALL), Vector3(window["x_min"], EAVES_Y, half_d),
		_faces(front_faces, {"-x": "exterior_red", "+x": "lime_plaster_painted"}), front_colours)
	walls.box_between(Vector3(window["x_max"], bottom, half_d - OUTER_WALL), Vector3(half_w, EAVES_Y, half_d),
		_faces(front_faces, {"+x": "exterior_red", "-x": "lime_plaster_painted"}), front_colours)
	walls.box_between(Vector3(window["x_min"], bottom, half_d - OUTER_WALL), Vector3(window["x_max"], window["y_min"], half_d),
		_faces(front_faces, {"+y": "lime_plaster_painted", "-x": "", "+x": ""}), front_colours)
	walls.box_between(Vector3(window["x_min"], window["y_max"], half_d - OUTER_WALL), Vector3(window["x_max"], EAVES_Y, half_d),
		_faces(front_faces, {"-y": "lime_plaster_painted", "-x": "", "+x": ""}), front_colours)
	# The back wall and the two sides.
	walls.box_between(Vector3(-half_w, bottom, -half_d), Vector3(half_w, EAVES_Y, -half_d + OUTER_WALL),
		{"-z": "exterior_red", "+z": "lime_plaster_painted", "-x": "exterior_red", "+x": "exterior_red", "+y": "", "-y": ""}, {"+z": inner_flag})
	walls.box_between(Vector3(half_w - OUTER_WALL, bottom, -half_d + OUTER_WALL), Vector3(half_w, EAVES_Y, half_d - OUTER_WALL),
		{"+x": "exterior_red", "-x": "lime_plaster_painted", "+z": "", "-z": "", "+y": "", "-y": ""}, {"-x": inner_flag})
	walls.box_between(Vector3(-half_w, bottom, -half_d + OUTER_WALL), Vector3(-half_w + OUTER_WALL, EAVES_Y, half_d - OUTER_WALL),
		{"-x": "exterior_red", "+x": "lime_plaster_painted", "+z": "", "-z": "", "+y": "", "-y": ""}, {"+x": inner_flag})

	# The partitions: the bedroom's back wall, and its wall to the sala with the door.
	var plain: Color = Color(0.0, 0.0, 0.0)
	var room_x: float = BEDROOM.position.x
	var room_z: float = BEDROOM.position.y
	var door_to: float = BEDROOM_DOOR_FROM + BEDROOM_DOOR_WIDTH
	var door_top: float = FLOOR_Y + BEDROOM_DOOR_HEIGHT
	walls.box_between(Vector3(room_x - PARTITION, FLOOR_Y, room_z - PARTITION), Vector3(INSIDE_MAX.x, CEILING_Y, room_z),
		{"+z": "lime_plaster_painted", "-z": "lime_plaster_painted", "-x": "lime_plaster_painted", "+x": "", "+y": "", "-y": ""}, {}, plain)
	var side: Dictionary = {"+x": "lime_plaster_painted", "-x": "lime_plaster_painted", "+y": "", "-y": "", "+z": "", "-z": ""}
	walls.box_between(Vector3(room_x - PARTITION, FLOOR_Y, room_z), Vector3(room_x, CEILING_Y, BEDROOM_DOOR_FROM),
		_faces(side, {"+z": "lime_plaster_painted"}), {}, plain)
	walls.box_between(Vector3(room_x - PARTITION, FLOOR_Y, door_to), Vector3(room_x, CEILING_Y, INSIDE_MAX.y),
		_faces(side, {"-z": "lime_plaster_painted"}), {}, plain)
	walls.box_between(Vector3(room_x - PARTITION, door_top, BEDROOM_DOOR_FROM), Vector3(room_x, CEILING_Y, door_to),
		_faces(side, {"-y": "lime_plaster_painted"}), {}, plain)
	_mesh_node(shell, "Walls", walls)

	var floor_batch: MeshBatch = MeshBatch.new()
	floor_batch.quad("waxed_floorboards",
		[Vector3(INSIDE_MIN.x, FLOOR_Y, INSIDE_MIN.y), Vector3(INSIDE_MAX.x, FLOOR_Y, INSIDE_MIN.y), Vector3(INSIDE_MAX.x, FLOOR_Y, INSIDE_MAX.y), Vector3(INSIDE_MIN.x, FLOOR_Y, INSIDE_MAX.y)],
		Vector3.UP, MeshBatch.UV_TOP)
	_mesh_node(shell, "Floor", floor_batch)

	var ceiling_batch: MeshBatch = MeshBatch.new()
	ceiling_batch.quad("forro_ceiling",
		[Vector3(INSIDE_MIN.x, CEILING_Y, INSIDE_MIN.y), Vector3(INSIDE_MAX.x, CEILING_Y, INSIDE_MIN.y), Vector3(INSIDE_MAX.x, CEILING_Y, INSIDE_MAX.y), Vector3(INSIDE_MIN.x, CEILING_Y, INSIDE_MAX.y)],
		Vector3.DOWN, MeshBatch.UV_TOP)
	_mesh_node(shell, "Ceiling", ceiling_batch)

	_build_trim(shell)
	_build_roof(shell)


func _faces(base: Dictionary, changes: Dictionary) -> Dictionary:
	var result: Dictionary = base.duplicate()
	result.merge(changes, true)
	return result


## The bedroom's skirting and ceiling moulding, and the linings and casings of its door and window.
func _build_trim(shell: Node3D) -> void:
	var trim: MeshBatch = MeshBatch.new()
	var room_x: float = BEDROOM.position.x
	var room_z: float = BEDROOM.position.y
	var room_end: Vector2 = BEDROOM.end
	var door_to: float = BEDROOM_DOOR_FROM + BEDROOM_DOOR_WIDTH
	var sk: float = SKIRTING_THICKNESS
	var sk_y: Vector2 = Vector2(FLOOR_Y, FLOOR_Y + SKIRTING_HEIGHT)

	# Skirting: dark painted, round the bedroom (behind the furniture too) and on the sala side of its wall.
	trim.box_between(Vector3(room_x, sk_y.x, room_z), Vector3(room_end.x, sk_y.y, room_z + sk), {}, {}, Color.WHITE, "skirting_dark")
	trim.box_between(Vector3(room_end.x - sk, sk_y.x, room_z + sk), Vector3(room_end.x, sk_y.y, room_end.y - sk), {}, {}, Color.WHITE, "skirting_dark")
	trim.box_between(Vector3(room_x, sk_y.x, room_end.y - sk), Vector3(room_end.x, sk_y.y, room_end.y), {}, {}, Color.WHITE, "skirting_dark")
	trim.box_between(Vector3(room_x, sk_y.x, room_z + sk), Vector3(room_x + sk, sk_y.y, BEDROOM_DOOR_FROM - CASING_WIDTH), {}, {}, Color.WHITE, "skirting_dark")
	trim.box_between(Vector3(room_x, sk_y.x, door_to + CASING_WIDTH), Vector3(room_x + sk, sk_y.y, room_end.y - sk), {}, {}, Color.WHITE, "skirting_dark")
	var sala_x: float = room_x - PARTITION
	trim.box_between(Vector3(sala_x - sk, sk_y.x, room_z - PARTITION), Vector3(sala_x, sk_y.y, BEDROOM_DOOR_FROM - CASING_WIDTH), {}, {}, Color.WHITE, "skirting_dark")
	trim.box_between(Vector3(sala_x - sk, sk_y.x, door_to + CASING_WIDTH), Vector3(sala_x, sk_y.y, INSIDE_MAX.y), {}, {}, Color.WHITE, "skirting_dark")

	# Ceiling moulding: a plain cove round the bedroom.
	var corners: Array[Vector2] = [Vector2(room_x, room_z), Vector2(room_end.x, room_z), Vector2(room_end.x, room_end.y), Vector2(room_x, room_end.y)]
	for i: int in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var along: Vector2 = (b - a).normalized()
		var inward: Vector2 = Vector2(-along.y, along.x)
		var wall_low_a: Vector3 = Vector3(a.x, CEILING_Y - MOULDING, a.y)
		var wall_low_b: Vector3 = Vector3(b.x, CEILING_Y - MOULDING, b.y)
		var ceil_a: Vector3 = Vector3(a.x + (inward.x + along.x) * MOULDING, CEILING_Y, a.y + (inward.y + along.y) * MOULDING)
		var ceil_b: Vector3 = Vector3(b.x + (inward.x - along.x) * MOULDING, CEILING_Y, b.y + (inward.y - along.y) * MOULDING)
		var facing: Vector3 = Vector3(inward.x, -1.0, inward.y).normalized()
		trim.quad("painted_trim", [wall_low_a, wall_low_b, ceil_b, ceil_a], facing, MeshBatch.UV_PROJECT)

	# The bedroom door: the lining inside the opening and the casing on both faces.
	var lining_x: Vector2 = Vector2(room_x - PARTITION - 0.006, room_x + 0.006)
	trim.box_between(Vector3(lining_x.x, FLOOR_Y, BEDROOM_DOOR_FROM), Vector3(lining_x.y, FLOOR_Y + BEDROOM_DOOR_HEIGHT, BEDROOM_DOOR_FROM + LINING), {}, {}, Color.WHITE, "painted_trim")
	trim.box_between(Vector3(lining_x.x, FLOOR_Y, door_to - LINING), Vector3(lining_x.y, FLOOR_Y + BEDROOM_DOOR_HEIGHT, door_to), {}, {}, Color.WHITE, "painted_trim")
	trim.box_between(Vector3(lining_x.x, FLOOR_Y + BEDROOM_DOOR_HEIGHT - LINING, BEDROOM_DOOR_FROM), Vector3(lining_x.y, FLOOR_Y + BEDROOM_DOOR_HEIGHT, door_to), {}, {}, Color.WHITE, "painted_trim")
	for face_x: float in [room_x, room_x - PARTITION - CASING_THICKNESS]:
		var x0: float = face_x
		var x1: float = face_x + CASING_THICKNESS
		trim.box_between(Vector3(x0, FLOOR_Y, BEDROOM_DOOR_FROM - CASING_WIDTH), Vector3(x1, FLOOR_Y + BEDROOM_DOOR_HEIGHT + CASING_WIDTH, BEDROOM_DOOR_FROM), {}, {}, Color.WHITE, "painted_trim")
		trim.box_between(Vector3(x0, FLOOR_Y, door_to), Vector3(x1, FLOOR_Y + BEDROOM_DOOR_HEIGHT + CASING_WIDTH, door_to + CASING_WIDTH), {}, {}, Color.WHITE, "painted_trim")
		trim.box_between(Vector3(x0, FLOOR_Y + BEDROOM_DOOR_HEIGHT, BEDROOM_DOOR_FROM), Vector3(x1, FLOOR_Y + BEDROOM_DOOR_HEIGHT + CASING_WIDTH, door_to), {}, {}, Color.WHITE, "painted_trim")

	# The window: lining, sill board (peitoril), apron and casing on the inside.
	var window: Dictionary = bedroom_window_opening()
	var x_min: float = window["x_min"]
	var x_max: float = window["x_max"]
	var y_min: float = window["y_min"]
	var y_max: float = window["y_max"]
	var z_in: float = window["z_inner"]
	var z_lining_out: float = window["z_outer"] - 0.035
	trim.box_between(Vector3(x_min, y_min, z_in), Vector3(x_min + LINING, y_max, z_lining_out), {}, {}, Color.WHITE, "painted_trim")
	trim.box_between(Vector3(x_max - LINING, y_min, z_in), Vector3(x_max, y_max, z_lining_out), {}, {}, Color.WHITE, "painted_trim")
	trim.box_between(Vector3(x_min, y_max - LINING, z_in), Vector3(x_max, y_max, z_lining_out), {}, {}, Color.WHITE, "painted_trim")
	trim.box_between(Vector3(x_min - 0.06, y_min, z_in - 0.05), Vector3(x_max + 0.06, y_min + 0.03, z_lining_out), {}, {}, Color.WHITE, "painted_trim")
	trim.box_between(Vector3(x_min - 0.02, y_min - 0.06, z_in - CASING_THICKNESS), Vector3(x_max + 0.02, y_min, z_in), {}, {}, Color.WHITE, "painted_trim")
	trim.box_between(Vector3(x_min - CASING_WIDTH, y_min + 0.03, z_in - CASING_THICKNESS), Vector3(x_min, y_max + CASING_WIDTH, z_in), {}, {}, Color.WHITE, "painted_trim")
	trim.box_between(Vector3(x_max, y_min + 0.03, z_in - CASING_THICKNESS), Vector3(x_max + CASING_WIDTH, y_max + CASING_WIDTH, z_in), {}, {}, Color.WHITE, "painted_trim")
	trim.box_between(Vector3(x_min, y_max, z_in - CASING_THICKNESS), Vector3(x_max, y_max + CASING_WIDTH, z_in), {}, {}, Color.WHITE, "painted_trim")
	_mesh_node(shell, "Trim", trim)


## The roof as the town has it (kind 0: the ridge along the front, the eaves over the street).
func _build_roof(shell: Node3D) -> void:
	var roof: MeshBatch = MeshBatch.new()
	var x0: float = -HOUSE_WIDTH * 0.5 - 0.2
	var x1: float = HOUSE_WIDTH * 0.5 + 0.2
	var front: Vector2 = Vector2(HOUSE_DEPTH * 0.5 + 0.7, EAVES_Y - 0.3)
	var ridge: Vector2 = Vector2(0.0, ROOF_RIDGE_Y)
	var back: Vector2 = Vector2(-HOUSE_DEPTH * 0.5 - 0.25, EAVES_Y - 0.15)
	var front_slope: Vector3 = Vector3(0.0, front.x - ridge.x, ridge.y - front.y).normalized()
	var back_slope: Vector3 = Vector3(0.0, ridge.x - back.x, ridge.y - back.y).normalized()
	roof.quad("roof_dark", [Vector3(x0, front.y, front.x), Vector3(x1, front.y, front.x), Vector3(x1, ridge.y, ridge.x), Vector3(x0, ridge.y, ridge.x)],
		Vector3(0.0, front_slope.y, front_slope.z), MeshBatch.UV_PROJECT)
	roof.quad("roof_dark", [Vector3(x0, back.y, back.x), Vector3(x1, back.y, back.x), Vector3(x1, ridge.y, ridge.x), Vector3(x0, ridge.y, ridge.x)],
		Vector3(0.0, back_slope.y, -back_slope.z), MeshBatch.UV_PROJECT)
	# The soffit under the overhangs only, outside the walls (a whole flat underside, eave to eave, would cut through the rooms below the
	# ceiling: it runs 2.90 to 3.05 m).
	var soffit_y: Callable = func(z: float) -> float: return lerpf(front.y, back.y, (front.x - z) / (front.x - back.x))
	var half_w: float = HOUSE_WIDTH * 0.5
	var half_d: float = HOUSE_DEPTH * 0.5
	var strips: Array[Rect2] = [
		Rect2(x0, half_d, x1 - x0, front.x - half_d),
		Rect2(x0, back.x, x1 - x0, -half_d - back.x),
		Rect2(x0, -half_d, -half_w - x0, HOUSE_DEPTH),
		Rect2(half_w, -half_d, x1 - half_w, HOUSE_DEPTH),
	]
	for strip: Rect2 in strips:
		var za: float = strip.position.y
		var zb: float = strip.end.y
		roof.quad("roof_dark", [Vector3(strip.position.x, soffit_y.call(za), za), Vector3(strip.end.x, soffit_y.call(za), za),
			Vector3(strip.end.x, soffit_y.call(zb), zb), Vector3(strip.position.x, soffit_y.call(zb), zb)], Vector3.DOWN, MeshBatch.UV_PROJECT)
	for x: float in [x0, x1]:
		roof.triangle("roof_dark", Vector3(x, front.y, front.x), Vector3(x, ridge.y, ridge.x), Vector3(x, back.y, back.x),
			Vector3(signf(x), 0.0, 0.0), MeshBatch.UV_PROJECT)
	_mesh_node(shell, "Roof", roof)


# ============================================================
# EXTERIOR: the town's details on the front face
# ============================================================

func _build_exterior() -> void:
	var details: MeshBatch = MeshBatch.new()
	var key: String = "vertex_color_matte"
	var face: float = HOUSE_DEPTH * 0.5
	details.box(key, Transform3D(Basis(), Vector3(FRONT_DOOR_X, 1.05, face + 0.03)), Vector3(1.0, 2.1, 0.08), DOOR_COLOUR)
	details.box(key, Transform3D(Basis(), Vector3(FRONT_DOOR_X, 2.2, face + 0.02)), Vector3(1.3, 0.12, 0.1), DOOR_HEADER_COLOUR)
	# The sala's window, still the town's: frame, dark pane and the green shutters.
	details.box(key, Transform3D(Basis(), Vector3(CENTRE_WINDOW_X, WINDOW_CENTRE_Y, face + 0.015)), Vector3(WINDOW_FRAME.x, WINDOW_FRAME.y, 0.04), FRAME_COLOUR)
	details.box(key, Transform3D(Basis(), Vector3(CENTRE_WINDOW_X, WINDOW_CENTRE_Y, face + 0.04)), Vector3(WINDOW_OPENING.x, WINDOW_OPENING.y, 0.04), PANE_COLOUR)
	for side: float in [-1.0, 1.0]:
		details.box(key, Transform3D(Basis(), Vector3(CENTRE_WINDOW_X + side * 0.7, WINDOW_CENTRE_Y, face + 0.06)), Vector3(0.42, 1.2, 0.05), SHUTTER_COLOUR)
	# The bedroom's window: the same frame round a real opening (no shutters, as in the town).
	var rim_x: float = (WINDOW_FRAME.x - WINDOW_OPENING.x) * 0.5
	var rim_y: float = (WINDOW_FRAME.y - WINDOW_OPENING.y) * 0.5
	var z: float = face + 0.015
	var cx: float = BEDROOM_WINDOW_X
	details.box(key, Transform3D(Basis(), Vector3(cx - (WINDOW_OPENING.x + rim_x) * 0.5, WINDOW_CENTRE_Y, z)), Vector3(rim_x, WINDOW_FRAME.y, 0.04), FRAME_COLOUR)
	details.box(key, Transform3D(Basis(), Vector3(cx + (WINDOW_OPENING.x + rim_x) * 0.5, WINDOW_CENTRE_Y, z)), Vector3(rim_x, WINDOW_FRAME.y, 0.04), FRAME_COLOUR)
	details.box(key, Transform3D(Basis(), Vector3(cx, WINDOW_CENTRE_Y + (WINDOW_OPENING.y + rim_y) * 0.5, z)), Vector3(WINDOW_OPENING.x, rim_y, 0.04), FRAME_COLOUR)
	details.box(key, Transform3D(Basis(), Vector3(cx, WINDOW_CENTRE_Y - (WINDOW_OPENING.y + rim_y) * 0.5, z)), Vector3(WINDOW_OPENING.x, rim_y, 0.04), FRAME_COLOUR)
	_mesh_node(_group(self, "Exterior"), "FrontDetails", details)


# ============================================================
# THE BEDROOM WINDOW: casement, glass, curtains
# ============================================================

func _build_window() -> void:
	var holder: Node3D = _group(_bedroom(), "Window")
	var window: Dictionary = bedroom_window_opening()
	var x_min: float = float(window["x_min"]) + LINING
	var x_max: float = float(window["x_max"]) - LINING
	var y_min: float = float(window["y_min"]) + 0.03
	var y_max: float = float(window["y_max"]) - LINING
	var z0: float = float(window["z_inner"]) + 0.06
	var depth: float = 0.035
	var casement: MeshBatch = MeshBatch.new()
	var glass: MeshBatch = MeshBatch.new()
	var leaf_width: float = (x_max - x_min) * 0.5
	var stile: float = 0.045
	for leaf: int in 2:
		var lx0: float = x_min + leaf * leaf_width
		var lx1: float = lx0 + leaf_width
		var zc: float = z0 + depth * 0.5
		casement.box_between(Vector3(lx0, y_min, z0), Vector3(lx0 + stile, y_max, z0 + depth), {}, {}, Color.WHITE, "painted_trim")
		casement.box_between(Vector3(lx1 - stile, y_min, z0), Vector3(lx1, y_max, z0 + depth), {}, {}, Color.WHITE, "painted_trim")
		casement.box_between(Vector3(lx0 + stile, y_max - 0.05, z0), Vector3(lx1 - stile, y_max, z0 + depth), {}, {}, Color.WHITE, "painted_trim")
		casement.box_between(Vector3(lx0 + stile, y_min, z0), Vector3(lx1 - stile, y_min + 0.07, z0 + depth), {}, {}, Color.WHITE, "painted_trim")
		var pane_bottom: float = y_min + 0.07
		var pane_top: float = y_max - 0.05
		var pane: float = (pane_top - pane_bottom) / 3.0
		for k: int in 2:
			var my: float = pane_bottom + pane * float(k + 1)
			casement.box_between(Vector3(lx0 + stile, my - 0.011, z0 + 0.008), Vector3(lx1 - stile, my + 0.011, z0 + depth - 0.008), {}, {}, Color.WHITE, "painted_trim")
		glass.quad("glass_clear", [Vector3(lx0 + stile, pane_bottom, zc), Vector3(lx1 - stile, pane_bottom, zc), Vector3(lx1 - stile, pane_top, zc), Vector3(lx0 + stile, pane_top, zc)],
			Vector3.BACK, MeshBatch.UV_PROJECT)
		# The hinges on the outer stiles.
		var hinge_x: float = lx0 if leaf == 0 else lx1
		for hy: float in [y_min + 0.18, y_max - 0.18]:
			casement.box("metal_dark",Transform3D(Basis(), Vector3(hinge_x, hy, z0 - 0.004)), Vector3(0.012, 0.07, 0.01))
	# The latch bar on the meeting stiles.
	casement.box("metal_dark", Transform3D(Basis(), Vector3(BEDROOM_WINDOW_X, (y_min + y_max) * 0.5, z0 - 0.012)), Vector3(0.016, 0.62, 0.012))
	casement.box("metal_dark", Transform3D(Basis(), Vector3(BEDROOM_WINDOW_X, (y_min + y_max) * 0.5, z0 - 0.03)), Vector3(0.012, 0.1, 0.03))
	_mesh_node(holder, "Casement", casement)
	var glass_node: MeshInstance3D = _mesh_node(holder, "Glass", glass)
	glass_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Rod, brackets, the two voile panels and the dark cloth thrown over the right of the rod.
	var rod_y: float = float(window["y_max"]) + 0.145
	var rod_z: float = float(window["z_inner"]) - 0.09
	var rod_from: float = float(window["x_min"]) - 0.29
	var rod_to: float = float(window["x_max"]) + 0.29
	var rod: MeshBatch = MeshBatch.new()
	rod.cylinder("metal_dark", Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3((rod_from + rod_to) * 0.5, rod_y, rod_z)), 0.011, 0.011, rod_to - rod_from, 10)
	for end: float in [rod_from, rod_to]:
		rod.cylinder("metal_dark", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(end + signf(end - BEDROOM_WINDOW_X) * -0.05, rod_y, rod_z + 0.045)), 0.007, 0.007, 0.09, 8)
		rod.sphere("metal_dark", Transform3D(Basis(), Vector3(end, rod_y, rod_z)), 0.02, 8, 6)
	rod.drape("dark_cloth", Vector2(float(window["x_max"]) - 0.36, float(window["x_max"]) + 0.2), rod_y, rod_z, 0.5, 0.62, 0.016, 7)
	_mesh_node(holder, "RodAndCloth", rod)

	var curtains: MeshBatch = MeshBatch.new()
	var curtain_z: float = rod_z + 0.002
	var hem: float = float(window["y_min"]) - 0.1
	curtains.curtain("curtain_voile", Vector2(rod_from + 0.04, BEDROOM_WINDOW_X - 0.2), rod_y - 0.02, hem, curtain_z, 0.085, 0.022, 3)
	curtains.curtain("curtain_voile", Vector2(BEDROOM_WINDOW_X + 0.16, rod_to - 0.04), rod_y - 0.02, hem, curtain_z, 0.085, 0.022, 11)
	var curtain_node: MeshInstance3D = _mesh_node(holder, "Curtains", curtains)
	curtain_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ============================================================
# FURNITURE
# ============================================================

func _bedroom() -> Node3D:
	var found: Node3D = get_node_or_null("Bedroom") as Node3D
	return found if found != null else _group(self, "Bedroom")


## The unfinished house's bed (`HouseProps` "bed": a pine frame and headboard, a mattress on slats) made 1.20 wide: the rails, slats and
## headboard narrowed, the heights and the length kept, so it keeps its look without being squashed. Made up: a fitted sheet, one soft
## pillow with the hollow of her head in it, and the blanket thrown back a little and twisted.
func _build_bed() -> void:
	var bed: Node3D = _group(_bedroom(), "Bed")
	bed.position = BED_CENTRE
	var half: float = BED_WIDTH * 0.5
	var rail_x: float = half - 0.025
	var foot_z: float = BED_LENGTH * 0.5 - 0.025
	var head_z: float = -BED_LENGTH * 0.5 + 0.025
	var frame: MeshBatch = MeshBatch.new()
	var pine: String = "bed_pine"
	frame.box_between(Vector3(-rail_x - 0.025, 0.16, -BED_LENGTH * 0.5), Vector3(-rail_x + 0.025, BED_RAIL_TOP, BED_LENGTH * 0.5), {}, {}, Color.WHITE, pine)
	frame.box_between(Vector3(rail_x - 0.025, 0.16, -BED_LENGTH * 0.5), Vector3(rail_x + 0.025, BED_RAIL_TOP, BED_LENGTH * 0.5), {}, {}, Color.WHITE, pine)
	frame.box_between(Vector3(-half, 0.16, foot_z - 0.025), Vector3(half, 0.32, foot_z + 0.025), {}, {}, Color.WHITE, pine)
	for x: float in [-rail_x, rail_x]:
		frame.box_between(Vector3(x - 0.03, 0.0, foot_z - 0.03), Vector3(x + 0.03, 0.34, foot_z + 0.03), {}, {}, Color.WHITE, pine)
		frame.box_between(Vector3(x - 0.035, 0.0, head_z - 0.035), Vector3(x + 0.035, 0.9, head_z + 0.035), {}, {}, Color.WHITE, pine)
	frame.box_between(Vector3(-half, 0.0, head_z - 0.025), Vector3(half, 0.8, head_z + 0.025), {}, {}, Color.WHITE, pine)
	frame.box_between(Vector3(-half - 0.02, 0.8, head_z - 0.035), Vector3(half + 0.02, 0.84, head_z + 0.035), {}, {}, Color.WHITE, pine)
	frame.box_between(Vector3(-half + 0.05, 0.28, -BED_LENGTH * 0.5 + 0.05), Vector3(half - 0.05, 0.3, BED_LENGTH * 0.5 - 0.05), {}, {}, Color(0.6, 0.55, 0.5), pine)
	_mesh_node(bed, "Frame", frame)

	var soft: MeshBatch = MeshBatch.new()
	var mattress_centre: Vector3 = Vector3(0.0, MATTRESS_TOP - MATTRESS_SIZE.y * 0.5, 0.02)
	soft.soft_box("sheet_cotton", mattress_centre, MATTRESS_SIZE, 0.12, 0.1, 12, 24, Callable())
	# The pillow: 0.62 x 0.13 x 0.40, a hollow where her head lies (under the waking camera, `BED_WAKE_EYE`).
	var head: Vector3 = BED_WAKE_EYE - BED_CENTRE
	var pillow_centre: Vector3 = Vector3(-0.03, MATTRESS_TOP + 0.062, head.z + 0.03)
	var dent_at: Vector2 = Vector2(head.x - pillow_centre.x, head.z - 0.05 - pillow_centre.z)
	var dent: Callable = func(p: Vector3) -> Vector3:
		if p.y <= 0.0:
			return p
		var d: float = Vector2(p.x, p.z).distance_to(dent_at)
		return p - Vector3(0.0, 0.05 * exp(-pow(d / 0.13, 2.0)) * clampf(p.y / 0.06, 0.0, 1.0), 0.0)
	soft.soft_box("sheet_cotton", pillow_centre, Vector3(0.62, 0.13, 0.4), 0.55, 0.4, 14, 20, dent)
	# The sheet turned down over the blanket's top edge.
	_mesh_node(bed, "Bedding", soft)

	var blanket: MeshBatch = MeshBatch.new()
	blanket.blanket("blanket_wool", MATTRESS_SIZE, MATTRESS_TOP, -0.32, BED_LENGTH * 0.5 + 0.02, BLANKET_HANG, deg_to_rad(BLANKET_TWIST_DEGREES), BLANKET_SHIFT, 41)
	blanket.blanket_fold("sheet_cotton", MATTRESS_SIZE, MATTRESS_TOP, -0.32, deg_to_rad(BLANKET_TWIST_DEGREES), BLANKET_SHIFT)
	_mesh_node(bed, "Blanket", blanket)


## The unfinished house's nightstand (`HouseProps` "nightstand", unchanged) with its working drawer (`nightstand_drawer.tscn`, the
## `DrawerInteractable`), beside the headboard, the room side.
func _build_nightstand() -> void:
	var stand: Node3D = _group(_bedroom(), "Nightstand")
	stand.position = NIGHTSTAND_POSITION
	HouseProps.build(&"nightstand", stand)
	_merge_meshes(stand, "Body")

	var drawer_scene: PackedScene = load(DRAWER_SCENE_PATH) as PackedScene
	var drawer: Node3D = drawer_scene.instantiate() as Node3D
	drawer.name = "NightstandDrawer"
	drawer.position = NIGHTSTAND_POSITION + Vector3(0.0, 0.43, 0.0)
	_bedroom().add_child(drawer)


## A plain wooden wardrobe in the Wood051 of the other furniture: 1.20 wide, 2.00 tall, 0.55 deep, three doors (the middle one with a
## long mirror; three reminder notes tucked into its frame), a plinth and a small cornice. Its front faces the room (+X).
func _build_wardrobe() -> void:
	var holder: Node3D = _group(_bedroom(), "Wardrobe")
	holder.position = Vector3(WARDROBE_BACK_X + WARDROBE_SIZE.z * 0.5, FLOOR_Y, WARDROBE_CENTRE_Z)
	holder.rotation.y = PI * 0.5
	var w: float = WARDROBE_SIZE.x * 0.5
	var h: float = WARDROBE_SIZE.y
	var d: float = WARDROBE_SIZE.z * 0.5
	var wood: String = "wood051_furniture"
	var body: MeshBatch = MeshBatch.new()
	var side: float = 0.02
	body.box_between(Vector3(-w, 0.0, -d), Vector3(-w + side, h - 0.05, d), {}, {}, Color.WHITE, wood)
	body.box_between(Vector3(w - side, 0.0, -d), Vector3(w, h - 0.05, d), {}, {}, Color.WHITE, wood)
	body.box_between(Vector3(-w + side, 0.0, -d + 0.02), Vector3(w - side, 0.09, d - 0.03), {}, {}, Color(0.75, 0.72, 0.7), wood)
	body.box_between(Vector3(-w + side, 0.09, -d), Vector3(w - side, h - 0.05, -d + 0.012), {}, {}, Color.WHITE, wood)
	body.box_between(Vector3(-w - 0.015, h - 0.05, -d - 0.005), Vector3(w + 0.015, h - 0.02, d + 0.02), {}, {}, Color.WHITE, wood)
	body.box_between(Vector3(-w - 0.03, h - 0.02, -d - 0.005), Vector3(w + 0.03, h, d + 0.035), {}, {}, Color.WHITE, wood)
	# Three doors with a raised frame; the middle one holds the mirror.
	var door_w: float = (WARDROBE_SIZE.x - side * 2.0) / 3.0
	var gap: float = 0.003
	var door_bottom: float = 0.1
	var door_top: float = h - 0.06
	var front: float = d
	for k: int in 3:
		var x0: float = -w + side + door_w * k + gap
		var x1: float = x0 + door_w - gap * 2.0
		body.box_between(Vector3(x0, door_bottom, front), Vector3(x1, door_top, front + 0.02), {}, {}, Color.WHITE, wood)
		var rail: float = 0.055
		body.box_between(Vector3(x0, door_bottom, front + 0.02), Vector3(x0 + rail, door_top, front + 0.028), {}, {}, Color.WHITE, wood)
		body.box_between(Vector3(x1 - rail, door_bottom, front + 0.02), Vector3(x1, door_top, front + 0.028), {}, {}, Color.WHITE, wood)
		body.box_between(Vector3(x0 + rail, door_top - rail, front + 0.02), Vector3(x1 - rail, door_top, front + 0.028), {}, {}, Color.WHITE, wood)
		body.box_between(Vector3(x0 + rail, door_bottom, front + 0.02), Vector3(x1 - rail, door_bottom + rail * 1.4, front + 0.028), {}, {}, Color.WHITE, wood)
		if k == 1:
			body.box_between(Vector3(x0 + rail, 0.36, front + 0.02), Vector3(x1 - rail, 0.36 + 0.03, front + 0.028), {}, {}, Color.WHITE, wood)
			body.box_between(Vector3(x0 + rail, 1.69, front + 0.02), Vector3(x1 - rail, 1.69 + 0.03, front + 0.028), {}, {}, Color.WHITE, wood)
			body.quad("mirror", [Vector3(x0 + rail, 0.39, front + 0.021), Vector3(x1 - rail, 0.39, front + 0.021), Vector3(x1 - rail, 1.69, front + 0.021), Vector3(x0 + rail, 1.69, front + 0.021)],
				Vector3.BACK, MeshBatch.UV_PROJECT)
		else:
			body.box_between(Vector3(x0 + rail, 0.98, front + 0.02), Vector3(x1 - rail, 1.01, front + 0.028), {}, {}, Color.WHITE, wood)
		# The knob, on the side away from the hinge (the outer doors hinge at the wardrobe's ends, the middle one on the door-side end).
		var knob_x: float = x1 - 0.035 if k == 0 else x0 + 0.035
		body.sphere("metal_dark", Transform3D(Basis(), Vector3(knob_x, 1.02, front + 0.036)), 0.013, 8, 6)

	# Reminder notes tucked into the mirror's frame: a shift, a bill, a call (scribbled lines, not words).
	var notes: Array[Dictionary] = [
		{"at": Vector3(-door_w * 0.5 + 0.075, 1.63, front + 0.03), "size": Vector2(0.075, 0.075), "tilt": 7.0, "tint": Color(0.93, 0.86, 0.45)},
		{"at": Vector3(door_w * 0.5 - 0.085, 1.6, front + 0.03), "size": Vector2(0.08, 0.1), "tilt": -5.0, "tint": Color(0.9, 0.89, 0.85)},
		{"at": Vector3(door_w * 0.5 - 0.075, 0.48, front + 0.03), "size": Vector2(0.07, 0.07), "tilt": 4.0, "tint": Color(0.86, 0.9, 0.95)},
	]
	for note: Dictionary in notes:
		var at: Vector3 = note["at"]
		var size: Vector2 = note["size"]
		var note_basis: Basis = Basis(Vector3.BACK, deg_to_rad(float(note["tilt"]))) * Basis(Vector3.RIGHT, deg_to_rad(-6.0))
		body.box("vertex_color_satin", Transform3D(note_basis, at), Vector3(size.x, size.y, 0.0015), note["tint"])
		for line: int in 3:
			var length: float = size.x * (0.75 - 0.15 * float(line % 2))
			body.box("vertex_color_satin", Transform3D(basis, at + basis * Vector3(-size.x * 0.06, size.y * 0.25 - line * size.y * 0.2, 0.001)), Vector3(length, 0.003, 0.0006), Color(0.12, 0.16, 0.35))
	_mesh_node(holder, "Body", body)


## `wood_cabinet_small.glb` (an open low cabinet, two cubbies), as it is: her books and CDs in it, the radio, the plant and the photograph on it.
func _build_cabinet() -> void:
	var holder: Node3D = _group(_bedroom(), "LowCabinet")
	holder.position = CABINET_POSITION
	holder.rotation.y = PI * 0.5
	var model: Node3D = (load(CABINET_PATH) as PackedScene).instantiate() as Node3D
	model.name = "Model"
	holder.add_child(model)


## The unfinished house's chair with clothes over it (`HouseProps` "memory_chair": a shirt over the back, jeans on the seat), in the
## corner by the window, and her railway night-shift jacket thrown over it with the station badge clipped to it.
func _build_chair() -> void:
	var chair: Node3D = _group(_bedroom(), "ClothesChair")
	chair.position = CHAIR_POSITION
	chair.rotation.y = deg_to_rad(CHAIR_YAW_DEGREES)
	HouseProps.build(&"memory_chair", chair)
	var jacket: MeshBatch = MeshBatch.new()
	var navy: Color = Color(0.13, 0.15, 0.2)
	var band: Color = Color(0.72, 0.72, 0.62)
	# Over the back rail: the back of the jacket hangs behind, the fronts fall in front over the seat's back edge; a sleeve hangs down.
	jacket.box("vertex_color_matte", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-6.0)), Vector3(0.0, 0.66, -0.225)), Vector3(0.5, 0.46, 0.018), navy)
	jacket.box("vertex_color_matte", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(9.0)), Vector3(-0.11, 0.73, -0.15)), Vector3(0.22, 0.3, 0.018), navy)
	jacket.box("vertex_color_matte", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(9.0)), Vector3(0.12, 0.74, -0.15)), Vector3(0.2, 0.28, 0.018), navy)
	jacket.box("vertex_color_matte", Transform3D(Basis(), Vector3(0.0, 0.885, -0.185)), Vector3(0.48, 0.05, 0.09), navy)
	jacket.box("vertex_color_matte", Transform3D(Basis(Vector3.BACK, deg_to_rad(-10.0)), Vector3(-0.27, 0.5, -0.2)), Vector3(0.1, 0.48, 0.05), navy)
	# The reflective band of a railway night shift, across the back and the fronts.
	jacket.box("vertex_color_satin", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-6.0)), Vector3(0.0, 0.58, -0.235)), Vector3(0.5, 0.045, 0.004), band)
	jacket.box("vertex_color_satin", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(9.0)), Vector3(-0.11, 0.66, -0.14)), Vector3(0.22, 0.04, 0.004), band)
	jacket.box("vertex_color_satin", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(9.0)), Vector3(0.12, 0.665, -0.14)), Vector3(0.2, 0.04, 0.004), band)
	# The station badge (the `identification_badge` item's card, 5 x 10 cm) clipped to the left front, on its lanyard.
	var badge_basis: Basis = Basis(Vector3.RIGHT, deg_to_rad(9.0)) * Basis(Vector3.BACK, deg_to_rad(4.0))
	jacket.box("vertex_color_satin", Transform3D(badge_basis, Vector3(-0.1, 0.71, -0.13)), Vector3(0.05, 0.1, 0.004), Color(0.86, 0.85, 0.8))
	jacket.box("vertex_color_satin", Transform3D(badge_basis, Vector3(-0.1, 0.735, -0.127)), Vector3(0.04, 0.03, 0.002), Color(0.25, 0.32, 0.45))
	jacket.box("vertex_color_satin", Transform3D(badge_basis, Vector3(-0.1, 0.69, -0.127)), Vector3(0.036, 0.004, 0.001), Color(0.2, 0.2, 0.22))
	jacket.box("vertex_color_matte", Transform3D(Basis(Vector3.BACK, deg_to_rad(20.0)), Vector3(-0.065, 0.8, -0.135)), Vector3(0.012, 0.17, 0.003), Color(0.15, 0.27, 0.45))
	jacket.box("vertex_color_matte", Transform3D(Basis(Vector3.BACK, deg_to_rad(-20.0)), Vector3(-0.135, 0.8, -0.135)), Vector3(0.012, 0.17, 0.003), Color(0.15, 0.27, 0.45))
	var jacket_node: MeshInstance3D = _mesh_node(chair, "Jacket", jacket)
	jacket_node.name = "Jacket"
	_merge_meshes(chair, "Chair", [jacket_node])


## The rooms' lamps, off: the pendant (`HouseProps` "ceiling_lamp") in the middle of the ceiling and the bedside lamp on the nightstand
## (`HouseProps` "bedside_lamp", its shade not glowing). Their lights are there for later, hidden.
func _build_lamps() -> void:
	var pendant: Node3D = _group(_bedroom(), "CeilingLamp")
	pendant.position = CEILING_LAMP_POSITION
	HouseProps.build(&"ceiling_lamp", pendant)
	_merge_meshes(pendant, "Lamp")

	var bedside: Node3D = _group(_bedroom(), "BedsideLamp")
	bedside.position = NIGHTSTAND_POSITION + Vector3(-0.18, NIGHTSTAND_TOP, -0.07)
	HouseProps.build(&"bedside_lamp", bedside)
	var shade: MeshInstance3D = bedside.get_node_or_null("Shade") as MeshInstance3D
	if shade != null and shade.material_override is StandardMaterial3D:
		var cloth: StandardMaterial3D = (shade.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		cloth.emission_energy_multiplier = 0.0
		shade.material_override = cloth
	_merge_meshes(bedside, "Lamp")


# ============================================================
# DRESSING: her things
# ============================================================

## Everything small, merged into one mesh of vertex-coloured surfaces (plus the glasses): on the nightstand her phone charging, the
## alarm clock face down, two glasses of water, earplugs, hair ties; on the bed her sleep mask; on the cabinet the radio, CDs and
## cassettes, the plant by the window, the framed photograph, a mug, a hairbrush, two paperbacks, more paperbacks and CDs in its cubbies;
## the calendar on the wall; the socket and the light switch.
func _build_dressing() -> void:
	var things: MeshBatch = MeshBatch.new()
	var glasses: MeshBatch = MeshBatch.new()
	var satin: String = "vertex_color_satin"
	var matte: String = "vertex_color_matte"
	var top: float = FLOOR_Y + NIGHTSTAND_TOP
	var stand: Vector3 = NIGHTSTAND_POSITION

	# The phone, face up, its cable running over the back edge to the socket on the partition.
	var phone_at: Vector3 = Vector3(stand.x + 0.08, top + 0.0045, stand.z + 0.03)
	var phone_basis: Basis = Basis(Vector3.UP, deg_to_rad(14.0))
	things.box(satin, Transform3D(phone_basis, phone_at), Vector3(0.078, 0.009, 0.165), Color(0.16, 0.16, 0.17))
	things.box(satin, Transform3D(phone_basis, phone_at + Vector3(0.0, 0.0046, 0.0)), Vector3(0.068, 0.0004, 0.146), Color(0.03, 0.035, 0.04))
	var socket: Vector3 = Vector3(stand.x + 0.13, FLOOR_Y + 0.32, BEDROOM.position.y + 0.004)
	things.box(satin, Transform3D(Basis(), socket), Vector3(0.08, 0.08, 0.008), Color(0.86, 0.85, 0.8))
	for hole: float in [-0.012, 0.012]:
		things.box(satin, Transform3D(Basis(), socket + Vector3(hole, 0.0, 0.0042)), Vector3(0.007, 0.007, 0.0006), Color(0.1, 0.1, 0.1))
	things.box(satin, Transform3D(Basis(), socket + Vector3(0.0, 0.0, 0.016)), Vector3(0.03, 0.04, 0.022), Color(0.9, 0.9, 0.88))
	var phone_end: Vector3 = phone_at + phone_basis * Vector3(0.0, 0.0, -0.088)
	var cable: Array[Vector3] = [
		phone_end, phone_end + Vector3(0.012, 0.0, -0.05), Vector3(phone_end.x + 0.03, top + 0.003, stand.z - 0.16),
		Vector3(socket.x, top - 0.04, BEDROOM.position.y + 0.03), Vector3(socket.x, socket.y + 0.03, BEDROOM.position.y + 0.03),
	]
	things.polyline(satin, cable, 0.0035, Color(0.88, 0.88, 0.86))

	# The alarm clock, lying on its face; its back and two winding keys up.
	var clock_at: Vector3 = Vector3(stand.x + 0.17, top, stand.z - 0.09)
	things.cylinder(satin, Transform3D(Basis(), clock_at + Vector3(0.0, 0.022, 0.0)), 0.048, 0.048, 0.044, 16, Color(0.62, 0.6, 0.55))
	things.cylinder(satin, Transform3D(Basis(), clock_at + Vector3(0.0, 0.0445, 0.0)), 0.04, 0.04, 0.002, 16, Color(0.4, 0.38, 0.34))
	for key_x: float in [-0.015, 0.015]:
		things.box(satin, Transform3D(Basis(), clock_at + Vector3(key_x, 0.052, 0.0)), Vector3(0.012, 0.012, 0.003), Color(0.5, 0.45, 0.32))

	# Two glasses of water (one nearly empty), earplugs, two hair ties.
	for glass: Dictionary in [{"at": Vector3(stand.x - 0.11, top, stand.z + 0.1), "water": 0.055}, {"at": Vector3(stand.x - 0.03, top, stand.z + 0.12), "water": 0.012}]:
		var at: Vector3 = glass["at"]
		glasses.cylinder("glass_clear", Transform3D(Basis(), at + Vector3(0.0, 0.05, 0.0)), 0.031, 0.034, 0.1, 18, Color.WHITE, false, true)
		var water: float = glass["water"]
		glasses.cylinder("glass_clear", Transform3D(Basis(), at + Vector3(0.0, water * 0.5 + 0.004, 0.0)), 0.029, 0.03, water, 18)
	for plug: float in [0.0, 0.024]:
		things.cylinder(matte, Transform3D(Basis(Vector3.FORWARD, PI * 0.5) * Basis(Vector3.UP, plug * 20.0), Vector3(stand.x + 0.16, top + 0.0065, stand.z + 0.1 + plug)), 0.0065, 0.0065, 0.02, 8, Color(0.92, 0.66, 0.28))
	things.torus(matte, Transform3D(Basis(), Vector3(stand.x + 0.06, top + 0.004, stand.z + 0.13)), 0.017, 0.004, Color(0.06, 0.05, 0.05))
	things.torus(matte, Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(stand.x + 0.09, top + 0.005, stand.z + 0.115)), 0.016, 0.004, Color(0.35, 0.12, 0.16))

	# The sleep mask, slipped off onto the sheet beside the pillow.
	var mask_at: Vector3 = Vector3(BED_CENTRE.x - 0.46, FLOOR_Y + MATTRESS_TOP + 0.012, BED_WAKE_EYE.z + 0.18)
	var mask_basis: Basis = Basis(Vector3.UP, deg_to_rad(-25.0))
	things.box(matte, Transform3D(mask_basis, mask_at), Vector3(0.19, 0.012, 0.075), Color(0.14, 0.15, 0.24))
	things.torus(matte, Transform3D(mask_basis * Basis.from_scale(Vector3(1.0, 0.25, 0.55)), mask_at + Vector3(0.0, -0.002, 0.0)), 0.1, 0.003, Color(0.08, 0.08, 0.1))

	# On the low cabinet (its top at 0.652; its front, the file's +X, faces the room).
	var shelf: float = FLOOR_Y + CABINET_SIZE.y
	var cab: Vector3 = CABINET_POSITION
	var back_z: float = cab.z + 0.16
	var front_z: float = cab.z - 0.13
	# The radio: cream plastic, a dark grille, a dial and its aerial.
	var radio_at: Vector3 = Vector3(cab.x - 0.23, shelf, back_z)
	things.box(satin, Transform3D(Basis(), radio_at + Vector3(0.0, 0.075, 0.0)), Vector3(0.26, 0.15, 0.085), Color(0.72, 0.68, 0.58))
	things.box(matte, Transform3D(Basis(), radio_at + Vector3(-0.045, 0.07, -0.043)), Vector3(0.14, 0.1, 0.002), Color(0.16, 0.15, 0.14))
	things.box(satin, Transform3D(Basis(), radio_at + Vector3(0.08, 0.09, -0.043)), Vector3(0.07, 0.03, 0.002), Color(0.85, 0.8, 0.62))
	things.cylinder(satin, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), radio_at + Vector3(0.08, 0.045, -0.046)), 0.013, 0.013, 0.008, 12, Color(0.25, 0.23, 0.2))
	things.cylinder("metal_dark", Transform3D(Basis(Vector3.BACK, deg_to_rad(-28.0)), radio_at + Vector3(0.12 + 0.08, 0.15 + 0.15, 0.02)), 0.0025, 0.0025, 0.34, 6)
	# CDs and cassettes in a careless stack.
	var cd_at: Vector3 = Vector3(cab.x + 0.04, shelf, back_z)
	var cd_colours: Array[Color] = [Color(0.2, 0.22, 0.3), Color(0.55, 0.5, 0.42), Color(0.75, 0.73, 0.7), Color(0.3, 0.17, 0.15), Color(0.18, 0.3, 0.26)]
	for i: int in cd_colours.size():
		things.box(satin, Transform3D(Basis(Vector3.UP, deg_to_rad(float((i * 37) % 13) - 6.0)), cd_at + Vector3(0.0, 0.005 + i * 0.0102, 0.0)), Vector3(0.142, 0.0098, 0.125), cd_colours[i])
	for i: int in 2:
		things.box(satin, Transform3D(Basis(Vector3.UP, deg_to_rad(12.0 - i * 20.0)), cd_at + Vector3(0.01, 0.06 + i * 0.017, 0.005)), Vector3(0.1, 0.016, 0.064), Color(0.12, 0.12, 0.13) if i == 0 else Color(0.86, 0.84, 0.78))
	# The plant by the window: a clay pot and a small pothos.
	var pot_at: Vector3 = Vector3(cab.x + 0.29, shelf, back_z - 0.01)
	things.cylinder(matte, Transform3D(Basis(), pot_at + Vector3(0.0, 0.055, 0.0)), 0.05, 0.064, 0.11, 14, Color(0.55, 0.31, 0.21))
	things.cylinder(matte, Transform3D(Basis(), pot_at + Vector3(0.0, 0.1, 0.0)), 0.058, 0.058, 0.004, 14, Color(0.18, 0.13, 0.09))
	things.leaves("vertex_color_foliage", pot_at + Vector3(0.0, 0.1, 0.0), 16, 0.21, 2024)
	# The framed photograph (the childhood photo's card and print colours: a placeholder print), standing, turned to the bed.
	var photo_at: Vector3 = Vector3(cab.x - 0.14, shelf, front_z + 0.04)
	var to_bed: Vector3 = BED_CENTRE - photo_at
	var photo_basis: Basis = Basis(Vector3.UP, atan2(to_bed.x, to_bed.z)) * Basis(Vector3.RIGHT, deg_to_rad(-12.0))
	var frame_centre: Vector3 = photo_at + Vector3(0.0, 0.07, 0.0)
	things.box(satin, Transform3D(photo_basis, frame_centre), Vector3(0.19, 0.145, 0.014), Color(0.22, 0.15, 0.1))
	things.box(satin, Transform3D(photo_basis, frame_centre + photo_basis * Vector3(0.0, 0.0, 0.0072)), Vector3(0.165, 0.118, 0.001), Color(0.86, 0.82, 0.7))
	things.box(satin, Transform3D(photo_basis, frame_centre + photo_basis * Vector3(0.0, 0.0, 0.0078)), Vector3(0.134, 0.084, 0.001), Color(0.36, 0.43, 0.3))
	things.box(satin, Transform3D(photo_basis, frame_centre + photo_basis * Vector3(0.0, -0.018, 0.0082)), Vector3(0.134, 0.03, 0.0005), Color(0.48, 0.45, 0.38))
	things.box(satin, Transform3D(photo_basis * Basis(Vector3.RIGHT, deg_to_rad(30.0)), frame_centre + photo_basis * Vector3(0.0, -0.01, -0.04)), Vector3(0.03, 0.12, 0.006), Color(0.22, 0.15, 0.1))
	# A mug, a hairbrush, two paperbacks.
	var mug_at: Vector3 = Vector3(cab.x - 0.31, shelf, front_z + 0.02)
	things.cylinder(satin, Transform3D(Basis(), mug_at + Vector3(0.0, 0.0475, 0.0)), 0.04, 0.04, 0.095, 16, Color(0.86, 0.84, 0.78), true, true)
	things.cylinder(satin, Transform3D(Basis(), mug_at + Vector3(0.0, 0.088, 0.0)), 0.0405, 0.0405, 0.012, 16, Color(0.16, 0.24, 0.42), false, true)
	things.torus(satin, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, 0.0), mug_at + Vector3(0.045, 0.05, 0.0)), 0.022, 0.006, Color(0.86, 0.84, 0.78))
	var brush_at: Vector3 = Vector3(cab.x + 0.08, shelf + 0.012, front_z)
	var brush_basis: Basis = Basis(Vector3.UP, deg_to_rad(-30.0))
	things.box(satin, Transform3D(brush_basis, brush_at + brush_basis * Vector3(0.07, 0.0, 0.0)), Vector3(0.13, 0.018, 0.028), Color(0.3, 0.2, 0.14))
	things.cylinder(satin, Transform3D(brush_basis * Basis.from_scale(Vector3(1.0, 1.0, 0.75)), brush_at + brush_basis * Vector3(-0.04, 0.0, 0.0)), 0.045, 0.045, 0.022, 16, Color(0.3, 0.2, 0.14))
	things.cylinder(matte, Transform3D(brush_basis * Basis.from_scale(Vector3(1.0, 1.0, 0.75)), brush_at + brush_basis * Vector3(-0.04, 0.016, 0.0)), 0.038, 0.038, 0.012, 16, Color(0.07, 0.06, 0.06))
	var book_at: Vector3 = Vector3(cab.x + 0.27, shelf, front_z + 0.02)
	things.box(satin, Transform3D(Basis(Vector3.UP, deg_to_rad(8.0)), book_at + Vector3(0.0, 0.012, 0.0)), Vector3(0.11, 0.024, 0.178), Color(0.55, 0.36, 0.2))
	things.box(satin, Transform3D(Basis(Vector3.UP, deg_to_rad(-6.0)), book_at + Vector3(0.0, 0.036, 0.0)), Vector3(0.108, 0.022, 0.175), Color(0.25, 0.33, 0.38))
	# In the cubbies (the cabinet's frame: its +X is the front, z along its width; the floor of the cubbies is about 6 cm up).
	var cabinet_basis: Basis = Basis(Vector3.UP, PI * 0.5)
	var spine_colours: Array[Color] = [Color(0.6, 0.2, 0.16), Color(0.82, 0.78, 0.66), Color(0.2, 0.28, 0.4), Color(0.45, 0.42, 0.3), Color(0.12, 0.12, 0.12), Color(0.66, 0.52, 0.3), Color(0.3, 0.4, 0.3)]
	var spine_z: float = -0.33
	for i: int in spine_colours.size():
		var thick: float = 0.02 + 0.012 * float((i * 5) % 3)
		var tall: float = 0.17 + 0.02 * float((i * 3) % 4)
		var lean: float = deg_to_rad(9.0) if i == spine_colours.size() - 1 else 0.0
		var local: Vector3 = Vector3(0.02, 0.06 + tall * 0.5, spine_z + thick * 0.5)
		things.box(satin, Transform3D(cabinet_basis * Basis(Vector3.RIGHT, lean), cab + cabinet_basis * local), Vector3(0.12, tall, thick), spine_colours[i])
		spine_z += thick + 0.002
	for i: int in 9:
		var local_cd: Vector3 = Vector3(0.03, 0.06 + 0.0625, 0.06 + i * 0.0105)
		things.box(satin, Transform3D(cabinet_basis, cab + cabinet_basis * local_cd), Vector3(0.125, 0.125, 0.0098), cd_colours[i % cd_colours.size()].lightened(0.05 * float(i % 3)))

	# The calendar on the wall over the cabinet: a picture, the month, its grid.
	var wall_z: float = INSIDE_MAX.y - 0.002
	var calendar: Vector3 = Vector3(cab.x - 0.06, FLOOR_Y + 1.42, wall_z)
	things.box(matte, Transform3D(Basis(), calendar), Vector3(0.24, 0.34, 0.002), Color(0.9, 0.89, 0.85))
	things.box(matte, Transform3D(Basis(), calendar + Vector3(0.0, 0.08, -0.0012)), Vector3(0.21, 0.14, 0.0004), Color(0.42, 0.5, 0.52))
	things.box(matte, Transform3D(Basis(), calendar + Vector3(0.0, -0.015, -0.0012)), Vector3(0.21, 0.02, 0.0004), Color(0.5, 0.2, 0.16))
	for row: int in 5:
		things.box(matte, Transform3D(Basis(), calendar + Vector3(0.0, -0.04 - row * 0.024, -0.0012)), Vector3(0.21, 0.0015, 0.0003), Color(0.55, 0.55, 0.52))
	for column: int in 8:
		things.box(matte, Transform3D(Basis(), calendar + Vector3(-0.105 + column * 0.03, -0.088, -0.0012)), Vector3(0.0015, 0.096, 0.0003), Color(0.55, 0.55, 0.52))
	things.box("metal_dark", Transform3D(Basis(), calendar + Vector3(0.0, 0.175, -0.004)), Vector3(0.006, 0.006, 0.01))

	# The light switch by the door.
	var switch_at: Vector3 = Vector3(BEDROOM.position.x + 0.004, FLOOR_Y + 1.1, BEDROOM_DOOR_FROM + BEDROOM_DOOR_WIDTH + 0.13)
	things.box(satin, Transform3D(Basis(), switch_at), Vector3(0.008, 0.11, 0.07), Color(0.86, 0.85, 0.8))
	things.box(satin, Transform3D(Basis(), switch_at + Vector3(0.006, 0.0, 0.0)), Vector3(0.006, 0.03, 0.016), Color(0.8, 0.79, 0.74))

	var holder: Node3D = _group(_bedroom(), "Dressing")
	_mesh_node(holder, "Things", things)
	var glass_node: MeshInstance3D = _mesh_node(holder, "Glasses", glasses)
	glass_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ============================================================
# DOOR, LIGHTS, MARKERS, COLLISION
# ============================================================

## The bedroom door: the game's door (`house_door.tscn`, a `DoorController` that dresses its leaf with the `door_001` model when the game
## runs), hung on the back jamb of the doorway, opening into the bedroom against the back partition. It starts closed (she sleeps with it shut)
## and cannot be used (`interaction_enabled` off: no prompt, not even a locked one) until the sala behind it is built. Not saved (no
## `persistent_id`) yet.
func _build_door() -> void:
	var doors: Node3D = _group(self, "Doors")
	var door: Node3D = (load(DOOR_SCENE_PATH) as PackedScene).instantiate() as Node3D
	door.name = "BedroomDoor"
	door.position = Vector3(BEDROOM.position.x - PARTITION * 0.5, FLOOR_Y, BEDROOM_DOOR_FROM + LINING)
	door.rotation.y = -PI * 0.5
	door.set("leaf_width", BEDROOM_DOOR_WIDTH - LINING * 2.0)
	door.set("leaf_height", BEDROOM_DOOR_HEIGHT - LINING)
	door.set("swing_sign", 1)
	door.set("starts_open", false)
	door.set("interaction_enabled", false)
	doors.add_child(door)


## A grey, foggy morning through the thin curtain: a soft cool spot from outside the window (the one shadow), a faint bounce by the
## window, and reflection probes whose interior ambient keeps the sky's light out of the closed rooms. The lamps are off (their lights
## are here, hidden).
func _build_lighting() -> void:
	var lighting: Node3D = _group(self, "Lighting")
	var window: Dictionary = bedroom_window_opening()
	var daylight: SpotLight3D = SpotLight3D.new()
	daylight.name = "WindowDaylight"
	lighting.add_child(daylight)
	# In the opening, just inside the facade (a light outside would paint a disc on the red wall for the street to see), outside the
	# casement, whose frame still throws its shadow into the room.
	var from: Vector3 = Vector3(BEDROOM_WINDOW_X, WINDOW_CENTRE_Y + 0.3, float(window["z_outer"]) - 0.03)
	daylight.transform = Transform3D(Basis.looking_at(Vector3(2.85, FLOOR_Y + 0.55, 1.45) - from, Vector3.UP), from)
	daylight.light_color = Color(0.8, 0.86, 0.95)
	daylight.light_energy = 4.8
	daylight.light_specular = 0.25
	daylight.spot_range = 5.5
	daylight.spot_angle = 50.0
	daylight.spot_angle_attenuation = 0.6
	daylight.spot_attenuation = 0.7
	daylight.shadow_enabled = true
	daylight.shadow_blur = 3.0
	daylight.shadow_bias = 0.04
	daylight.shadow_normal_bias = 1.2
	daylight.light_volumetric_fog_energy = 0.0

	var bounce: OmniLight3D = OmniLight3D.new()
	bounce.name = "WindowBounce"
	bounce.position = Vector3(BEDROOM_WINDOW_X - 0.1, FLOOR_Y + 1.25, float(window["z_inner"]) - 0.7)
	bounce.light_color = Color(0.78, 0.83, 0.9)
	bounce.light_energy = 0.45
	bounce.light_specular = 0.0
	bounce.omni_range = 3.4
	bounce.omni_attenuation = 1.4
	bounce.shadow_enabled = false
	lighting.add_child(bounce)

	# A surface on a probe box's edge gets none of its ambient (the sky's then lights it), so each box reaches PROBE_MARGIN past its room's
	# outer walls, floor and ceiling, and the two meet in the middle of the partition between them (half of it, 0.06, inside each).
	var split_x: float = BEDROOM.position.x - PARTITION * 0.5
	var split_z: float = BEDROOM.position.y - PARTITION * 0.5
	var low_y: float = FLOOR_Y - PROBE_MARGIN
	var high_y: float = CEILING_Y + PROBE_MARGIN
	lighting.add_child(_probe("BedroomProbe", Vector3(split_x, low_y, split_z), Vector3(INSIDE_MAX.x + PROBE_MARGIN, high_y, INSIDE_MAX.y + PROBE_MARGIN), BEDROOM_AMBIENT, 1.0))
	lighting.add_child(_probe("RestOfHouseProbe", Vector3(INSIDE_MIN.x - PROBE_MARGIN, low_y, INSIDE_MIN.y - PROBE_MARGIN), Vector3(split_x, high_y, INSIDE_MAX.y + PROBE_MARGIN),
		Color(0.13, 0.14, 0.15), 0.6))

	var ceiling_light: OmniLight3D = OmniLight3D.new()
	ceiling_light.name = "CeilingLampLight"
	ceiling_light.position = CEILING_LAMP_POSITION + Vector3(0.0, -0.33, 0.0)
	ceiling_light.light_color = Color(1.0, 0.78, 0.55)
	ceiling_light.light_energy = 1.4
	ceiling_light.omni_range = 4.5
	ceiling_light.visible = false
	lighting.add_child(ceiling_light)
	var bedside_light: OmniLight3D = OmniLight3D.new()
	bedside_light.name = "BedsideLampLight"
	bedside_light.position = NIGHTSTAND_POSITION + Vector3(-0.18, NIGHTSTAND_TOP + 0.27, -0.07)
	bedside_light.light_color = Color(1.0, 0.72, 0.45)
	bedside_light.light_energy = 0.8
	bedside_light.omni_range = 2.6
	bedside_light.visible = false
	lighting.add_child(bedside_light)


func _probe(probe_name: String, box_min: Vector3, box_max: Vector3, ambient: Color, intensity: float) -> ReflectionProbe:
	var probe: ReflectionProbe = ReflectionProbe.new()
	probe.name = probe_name
	probe.position = (box_min + box_max) * 0.5
	probe.size = box_max - box_min
	probe.box_projection = true
	probe.interior = true
	probe.intensity = intensity
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	probe.ambient_color = ambient
	probe.ambient_color_energy = 1.0
	probe.blend_distance = PROBE_BLEND
	return probe


## Where the waking scene's camera will go (not used yet): each marker's position is the eye, its -Z the view.
func _build_markers() -> void:
	var markers: Node3D = _group(self, "Markers")
	_marker(markers, "BedWake", BED_WAKE_EYE, BED_WAKE_LOOK, Vector3.FORWARD, "Lying on the pillow, looking up at the ceiling, the gaze drifting towards the foot of the bed (the top of the picture towards the headboard).")
	_marker(markers, "BedEdgeSit", BED_EDGE_EYE, Vector3(-1.0, -0.28, 0.3), Vector3.UP, "Sitting on the room-side edge of the bed, feet on the floor, facing the wardrobe.")
	_marker(markers, "StandUp", STAND_UP_EYE, Vector3(-1.0, -0.08, -0.35), Vector3.UP, "Standing beside the bed (feet %.2f m under the eye), turned to the door." % STANDING_EYE_HEIGHT)
	_marker(markers, "DoorwayEye", DOORWAY_EYE, Vector3(2.9, FLOOR_Y + 0.83, 2.9) - DOORWAY_EYE, Vector3.UP, "Standing just inside the bedroom door, at eye height, facing the window.")


func _marker(parent: Node3D, marker_name: String, eye: Vector3, look: Vector3, up: Vector3, note: String) -> void:
	var marker: Marker3D = Marker3D.new()
	marker.name = marker_name
	marker.transform = Transform3D(Basis.looking_at(look.normalized(), up), eye)
	marker.gizmo_extents = 0.15
	marker.editor_description = note
	parent.add_child(marker)


func _build_collision() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Collision"
	add_child(body)
	var half_w: float = HOUSE_WIDTH * 0.5
	var half_d: float = HOUSE_DEPTH * 0.5
	_shape(body, "Floor", Vector3(INSIDE_MIN.x, FLOOR_Y - 0.2, INSIDE_MIN.y), Vector3(INSIDE_MAX.x, FLOOR_Y, INSIDE_MAX.y))
	_shape(body, "Ceiling", Vector3(INSIDE_MIN.x, CEILING_Y, INSIDE_MIN.y), Vector3(INSIDE_MAX.x, CEILING_Y + 0.1, INSIDE_MAX.y))
	var window: Dictionary = bedroom_window_opening()
	_shape(body, "FrontWallLeft", Vector3(-half_w, -FOUNDATION_DROP, half_d - OUTER_WALL), Vector3(window["x_min"], EAVES_Y, half_d))
	_shape(body, "FrontWallRight", Vector3(window["x_max"], -FOUNDATION_DROP, half_d - OUTER_WALL), Vector3(half_w, EAVES_Y, half_d))
	_shape(body, "UnderWindow", Vector3(window["x_min"], -FOUNDATION_DROP, half_d - OUTER_WALL), Vector3(window["x_max"], window["y_min"], half_d))
	_shape(body, "OverWindow", Vector3(window["x_min"], window["y_max"], half_d - OUTER_WALL), Vector3(window["x_max"], EAVES_Y, half_d))
	# The window itself is closed glass: the player stays in.
	_shape(body, "WindowGlass", Vector3(window["x_min"], window["y_min"], window["z_inner"]), Vector3(window["x_max"], window["y_max"], window["z_inner"] + 0.1))
	_shape(body, "BackWall", Vector3(-half_w, -FOUNDATION_DROP, -half_d), Vector3(half_w, EAVES_Y, -half_d + OUTER_WALL))
	_shape(body, "RightWall", Vector3(half_w - OUTER_WALL, -FOUNDATION_DROP, -half_d), Vector3(half_w, EAVES_Y, half_d))
	_shape(body, "LeftWall", Vector3(-half_w, -FOUNDATION_DROP, -half_d), Vector3(-half_w + OUTER_WALL, EAVES_Y, half_d))
	var room_x: float = BEDROOM.position.x
	var room_z: float = BEDROOM.position.y
	var door_to: float = BEDROOM_DOOR_FROM + BEDROOM_DOOR_WIDTH
	_shape(body, "BackPartition", Vector3(room_x - PARTITION, FLOOR_Y, room_z - PARTITION), Vector3(INSIDE_MAX.x, CEILING_Y, room_z))
	_shape(body, "SalaPartitionBack", Vector3(room_x - PARTITION, FLOOR_Y, room_z), Vector3(room_x, CEILING_Y, BEDROOM_DOOR_FROM))
	_shape(body, "SalaPartitionFront", Vector3(room_x - PARTITION, FLOOR_Y, door_to), Vector3(room_x, CEILING_Y, INSIDE_MAX.y))
	_shape(body, "OverDoor", Vector3(room_x - PARTITION, FLOOR_Y + BEDROOM_DOOR_HEIGHT, BEDROOM_DOOR_FROM), Vector3(room_x, CEILING_Y, door_to))
	var bed_min: Vector3 = BED_CENTRE + Vector3(-BED_WIDTH * 0.5 - 0.02, 0.0, -BED_LENGTH * 0.5)
	_shape(body, "Bed", bed_min, bed_min + Vector3(BED_WIDTH + 0.04, MATTRESS_TOP + 0.02, BED_LENGTH))
	_shape(body, "Headboard", bed_min + Vector3(0.0, 0.0, -0.01), bed_min + Vector3(BED_WIDTH + 0.04, 0.9, 0.06))
	_shape(body, "Wardrobe", Vector3(WARDROBE_BACK_X, FLOOR_Y, WARDROBE_CENTRE_Z - WARDROBE_SIZE.x * 0.5 - 0.03),
		Vector3(WARDROBE_BACK_X + WARDROBE_SIZE.z + 0.04, FLOOR_Y + WARDROBE_SIZE.y, WARDROBE_CENTRE_Z + WARDROBE_SIZE.x * 0.5 + 0.03))
	_shape(body, "LowCabinet", CABINET_POSITION + Vector3(-CABINET_SIZE.z * 0.5, 0.0, -CABINET_SIZE.x * 0.5),
		CABINET_POSITION + Vector3(CABINET_SIZE.z * 0.5, CABINET_SIZE.y, CABINET_SIZE.x * 0.5))
	_shape(body, "Chair", CHAIR_POSITION + Vector3(-0.25, 0.0, -0.25), CHAIR_POSITION + Vector3(0.25, 0.95, 0.25))


func _shape(body: StaticBody3D, shape_name: String, from: Vector3, to: Vector3) -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.name = shape_name
	var box: BoxShape3D = BoxShape3D.new()
	box.size = (to - from).abs()
	shape.shape = box
	shape.position = (from + to) * 0.5
	body.add_child(shape)


# ============================================================
# HELPERS
# ============================================================

func _group(parent: Node, group_name: String) -> Node3D:
	var group: Node3D = Node3D.new()
	group.name = group_name
	parent.add_child(group)
	return group


func _mesh_node(parent: Node, node_name: String, batch: MeshBatch) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = node_name
	node.mesh = batch.commit(_materials)
	parent.add_child(node)
	return node


## Replaces the primitive meshes `HouseProps` built under `node` (and `extra`) by one mesh with a surface per material; anything else
## (a collision body) stays.
func _merge_meshes(node: Node3D, merged_name: String, extra: Array[MeshInstance3D] = []) -> void:
	var by_material: Dictionary = {}
	var order: Array[Material] = []
	var sources: Array[MeshInstance3D] = []
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			sources.append(child as MeshInstance3D)
	for mesh_instance: MeshInstance3D in extra:
		if not sources.has(mesh_instance):
			sources.append(mesh_instance)
	for source: MeshInstance3D in sources:
		var to_node: Transform3D = node.global_transform.affine_inverse() * source.global_transform if node.is_inside_tree() else _relative_transform(node, source)
		for surface: int in source.mesh.get_surface_count():
			var material: Material = source.get_active_material(surface)
			if not by_material.has(material):
				var tool: SurfaceTool = SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				by_material[material] = tool
				order.append(material)
			(by_material[material] as SurfaceTool).append_from(source.mesh, surface, to_node)
	var merged: ArrayMesh = ArrayMesh.new()
	for material: Material in order:
		var tool: SurfaceTool = by_material[material]
		tool.commit(merged)
		merged.surface_set_material(merged.get_surface_count() - 1, material)
	for source: MeshInstance3D in sources:
		source.get_parent().remove_child(source)
		source.free()
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = merged_name
	instance.mesh = merged
	node.add_child(instance)
	node.move_child(instance, 0)


func _relative_transform(ancestor: Node3D, node: Node3D) -> Transform3D:
	var result: Transform3D = Transform3D.IDENTITY
	var current: Node = node
	while current != null and current != ancestor:
		if current is Node3D:
			result = (current as Node3D).transform * result
		current = current.get_parent()
	return result
