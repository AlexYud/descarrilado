@tool
extends Node3D
class_name FigClearingProps

## The dressing of the fig tree clearing, built in code from boxes and cylinders (the clearing scene adds this node as `CampDressing`; its frame is
## the clearing's: the trail runs in from the west and out to the east along z about 0.2, the fig tree stands at (3.3, -2) and the fire at (1, 2.8)):
##
##   The clothesline  near the western trail entrance (Trail Entrance A): a rope strung between two of the forest's own trees
##       (the project's medium tree model) with a damp jacket hung over it. A dressing only: nothing on it is searched or read.
##   The memory table  (`Scenery/CampTable` in the scene, with the cassette recorder, the photo album and Bus Stop Departure on it) stands in the open
##       beside the fig tree, clear of its trunk and roots, its front toward the trail; a lit hurricane lantern on it (`CampLantern`) lights it as the
##       fire lights the other side of the trail, so that the two lights show the way into the camp from the entrance.
##   The fire ring  three logs to sit on and a kettle on a stone, round the fire (the side toward the trail is left open). One of them is
##       the empty seat the last line of the memory comes from (`FigClearingSequence`; `seat_top()` says where a log's top is).
##   The campsite log table  next to the campfire, with a log bench on the fire's side. On it stand a weathered thermos with Sophia's note
##       around its middle (`READABLE_THERMOS`: the photo of the two of them as children is still on the desk at HQ), the J & S lockbox
##       (`JSLockbox`), shut by its four wheel combination (0412, `LOCKBOX_CODE`) with the signal tower's brass key inside, and beside it Sophia's
##       photograph "Asleep", which shows the train ticket the number is printed on (and asks on its back whether she still keeps it). The lockbox stands at the table's southern end, near the edge, with its front facing outward (along the table), so that
##       a player at the end of the table is in front of it.
##   The wood yard  a chopping block with an axe in it, split wood and kindling, where the camp's first tent used to stand. The two tents (in
##       the scene) are pitched with their doors toward the middle of the camp, each with an open door and some gear in front of it.
##
## The inspectable pieces are scenes in `scenes/objects/fig_clearing/` (the thermos, the lockbox);
## what they look like is built here too, for the kinds below, so that ProceduralProp can fill their `Visual` node.


## The ready-made models the camp's wood is made of, and each one's box in its own file frame (position, size; metres), which `_place_model` fits to the
## size a prop has here.
const TABLE_SCENE: PackedScene = preload("res://assets/models/wooden_structures/wood_table/wood_table.glb")
## The memory table (`Scenery/CampTable` in the scene, a box top on four box legs) is shown as this dark table instead; the boxes stay (hidden), and so does its collision, which is
## fitted to the new top. The top is at the height the boxes' was (what lies on it stays on it).
const MEMORY_TABLE_SCENE: PackedScene = preload("res://assets/models/wooden_structures/wood_table_dark/wood_table_dark.glb")
const MEMORY_TABLE_BOX: AABB = AABB(Vector3(-0.673, -0.002, -1.399), Vector3(1.345, 0.914, 2.791))
const MEMORY_TABLE_SIZE: Vector3 = Vector3(1.95, 0.78, 1.0)
const BENCH_SCENE: PackedScene = preload("res://assets/models/wooden_structures/wood_bench/wood_bench.glb")
const LOG_SCENE: PackedScene = preload("res://assets/models/wooden_structures/log/log.glb")
const STUMP_SCENE: PackedScene = preload("res://assets/models/wooden_structures/log_small/log_small.glb")
const AXE_SCENE: PackedScene = preload("res://assets/models/weapons/axe/axe.glb")
const STICK_SCENE: PackedScene = preload("res://assets/models/wooden_structures/wood_piece_medium/wood_piece_medium.glb")
const TABLE_BOX: AABB = AABB(Vector3(-0.622, -0.008, -1.404), Vector3(1.215, 0.997, 2.761))
const BENCH_BOX: AABB = AABB(Vector3(-0.197, -0.034, -1.187), Vector3(0.392, 0.519, 2.407))
const LOG_BOX: AABB = AABB(Vector3(-0.308, -0.296, -1.579), Vector3(0.615, 0.583, 3.112))
const STUMP_BOX: AABB = AABB(Vector3(-0.255, -0.053, -0.243), Vector3(0.510, 0.647, 0.479))
const STICK_BOX: AABB = AABB(Vector3(-0.307, -0.016, -0.015), Vector3(0.614, 0.031, 0.030))
const THERMOS_SCENE_PATH: String = "res://scenes/objects/fig_clearing/camp_thermos.tscn"
const LOCKBOX_SCENE_PATH: String = "res://scenes/objects/fig_clearing/js_lockbox.tscn"
const TREE_SCENE_PATH: String = "res://assets/models/trees/medium_generic_tree/mediun_generic_tree.glb"

const KIND_THERMOS: StringName = &"camp_thermos"
const KIND_LOCKBOX: StringName = &"js_lockbox"
## A piece of Sophia's Polaroid (the altered camp's lockbox holds it): `PolaroidCameraModel.build_fragment`, the cracked lens ring in a shard of the faceplate, the piece the signal tower's throw breaks off.
const KIND_BROKEN_POLAROID: StringName = &"broken_polaroid"

# The clothesline (the clearing's frame: the path enters from the west, the camp lies east of the middle).
const TREE_POSITIONS: Array[Vector3] = [Vector3(-6.3, 0.0, -0.8), Vector3(-5.6, 0.0, -4.2)]
const TREE_YAWS: Array[float] = [35.0, 200.0]
const TREE_SCALES: Array[float] = [1.0, 1.12]
const TRUNK_RADIUS: float = 0.2
const ROPE_WRAP_RADIUS: float = 0.14
const ROPE_HEIGHT_A: float = 2.2
const ROPE_HEIGHT_B: float = 2.05
const ROPE_SAG: float = 0.34
const ROPE_SEGMENTS: int = 18
const JACKET_AT: float = 0.4

# The camp round the fire (the clearing's frame; the tents, the memory table and the firewood are in the scene). The three seats are logs lying along the
# ring (a position and the yaw of the log's length), the kettle stands on a stone on the fire's north east side, and the wood yard is where the first tent
# stood. The lantern stands on the memory table (in the table's frame, the top 0.78 m up).
const SEAT_POSITIONS: Array[Vector3] = [Vector3(-0.59, 0.0, 2.2), Vector3(-0.1, 0.0, 4.03), Vector3(1.45, 0.0, 4.35)]
const SEAT_YAWS: Array[float] = [70.0, -40.0, 25.0]
## How far each log is sunk in the ground.
const SEAT_SINK: float = 0.025
const KETTLE_AT: Vector3 = Vector3(1.78, 0.0, 2.15)
const BLOCK_AT: Vector3 = Vector3(-3.7, 0.0, 1.75)
const LANTERN_ON_MEMORY_TABLE: Vector3 = Vector3(0.63, 0.78, -0.17)
const LANTERN_LIGHT_ENERGY: float = 1.1
const LANTERN_LIGHT_RANGE: float = 5.0
const LANTERN_GLASS_GLOW: float = 2.4

# The log table and its bench.
## Table B stands 3.4 m east of the fire, turned so that its bench is on the memory table's side and the table beyond it: someone sitting there faces
## away from a player at the memory table (the line from the memory table, at (0.45, -2.2), to here runs about 39 degrees east of south).
const TABLE_POSITION: Vector3 = Vector3(4.4, 0.0, 2.6)
const TABLE_YAW: float = -141.0
const TABLE_TOP_Y: float = 0.8
const TABLE_LENGTH: float = 1.5
const TABLE_DEPTH: float = 0.72
const BENCH_OFFSET: Vector3 = Vector3(0.0, 0.0, 0.85)
## The top of the bench seat above the ground (its plank is 0.05 thick, centred at 0.425).
const BENCH_SEAT_Y: float = 0.45
## The thermos stands at the table's northern end, the lockbox at the southern one (the table's own frame: its length runs along x).
const THERMOS_ON_TABLE: Vector3 = Vector3(-0.55, 0.0, 0.04)
const LOCKBOX_ON_TABLE: Vector3 = Vector3(0.62, 0.0, 0.03)
## The lockbox's front faces the table's southern end (+X in the table's frame), a little off true as a hand leaves it.
const LOCKBOX_YAW: float = 88.0

# The thermos, the centre of its body at the origin.
const THERMOS_BOTTOM: float = -0.15

# The J & S lockbox (origin at the middle of the base's underside, front toward +Z): the body's width, height and depth, the lid's height, and
# the four thumb wheels of the dial in the front (their axis height, radius and spacing). The inside is padded up to 2.5 cm under the rim,
# so that what lies on it can be seen from a standing player's eyes over the front wall: the photograph and the key lie on the padding.
const LOCKBOX_SIZE: Vector3 = Vector3(0.30, 0.10, 0.19)
const LOCKBOX_LID_HEIGHT: float = 0.03
const LOCKBOX_WHEEL_Y: float = 0.043
const LOCKBOX_WHEEL_RADIUS: float = 0.0185
const LOCKBOX_WHEEL_SPACING: float = 0.052
const LOCKBOX_PADDING_TOP: float = 0.075
## The lockbox's close-up camera: this far above the rim of the box and this far in front of the dial (the box's frame).
const LOCKBOX_CLOSE_UP_RISE: float = 0.06
const LOCKBOX_CLOSE_UP_DISTANCE: float = 0.28
const LOCKBOX_PHOTO_AT: Vector3 = Vector3(0.0, 0.0773, -0.004)
const LOCKBOX_KEY_AT: Vector3 = Vector3(-0.05, 0.0793, 0.035)
## The key alone in the box (the camp's: no photograph beside it), in the middle of the padding.
const LOCKBOX_KEY_ALONE_AT: Vector3 = Vector3(0.0, 0.0773, 0.01)
## The J & S lockbox's combination: 0412, the train of a memory the two of them share. Sophia's photograph "Asleep" beside the box shows it, printed on the ticket that lies by
## Juliana's bedroll in the picture, and asks on its back whether she still keeps that ticket (`PHOTO_NOTE_SOPHIA`). Inside: the signal tower's brass key.
const LOCKBOX_CODE: Array[int] = [0, 4, 1, 2]
## The altered camp's lockbox (`build_altered_table_things`): the same box, in the same place, with a state of its own (`ALTERED_LOCKBOX_ID`), the code the altered photograph's back gives
## (03:17), and a piece of Sophia's camera in it (the cracked lens ring in a shard of its faceplate); no key.
const ALTERED_LOCKBOX_ID: StringName = &"js_lockbox_altered"
const ALTERED_LOCKBOX_CODE: Array[int] = [0, 3, 1, 7]
const BROKEN_POLAROID_SCENE_PATH: String = "res://scenes/objects/fig_clearing/broken_polaroid.tscn"
## Where the piece of the camera lies in the box (the box's frame: on the padding, a little left of the middle) and how it is turned.
const BROKEN_POLAROID_IN_BOX: Vector3 = Vector3(-0.035, 0.0755, 0.0)
const BROKEN_POLAROID_YAW: float = -8.0
## The photograph beside it: the same "Asleep", as the altered camp remembers it (`photo_sophia_altered.tscn`: not a collectible; its back gives 03:17).
const ALTERED_PHOTO_SCENE_PATH: String = "res://scenes/objects/photo_sophia_altered.tscn"
## Sophia's photograph "Asleep" (`photo_sophia.tscn`) lies face up on Table B, between the cup and the lockbox (the table's frame), a little turned.
const SOPHIA_PHOTO_SCENE_PATH: String = "res://scenes/objects/photo_sophia.tscn"
const SOPHIA_PHOTO_ON_TABLE: Vector3 = Vector3(0.24, 0.0, -0.13)
const SOPHIA_PHOTO_YAW: float = -14.0
## The altered camp's scenes (`build_altered_table_things`), read on a worker thread as soon as the camp is built and kept (`_scene`): the camp is altered in a single frame on the North Trail
## (`ClearingSites.switch_to_b`), and reading them in that frame (the photograph's picture above all: about 36 ms on an RX 580) was most of the frame drop there.
const ALTERED_TABLE_SCENES: Array[String] = [LOCKBOX_SCENE_PATH, BROKEN_POLAROID_SCENE_PATH, ALTERED_PHOTO_SCENE_PATH]

## The pieces the tests look for.
var trees: Array[Node3D] = []
var rope_points: PackedVector3Array = PackedVector3Array()
## The damp jacket on the rope: a dressing, nothing to search.
var jacket: Node3D = null
var log_table: Node3D = null
var log_bench: Node3D = null
var thermos: Inspectable = null
var lockbox: JSLockbox = null
## Sophia's photograph on Table B (null once it has been taken: a collectible frees itself).
var sophia_photo: Node3D = null
## The three logs round the fire and the two tents (the scene's), which get their doors and gear here.
var seats: Array[Node3D] = []
var tents: Array[Node3D] = []
## The two bedrolls in front of the first tent.
var sleeping_area: Node3D = null
## The lit lantern on the memory table, its light, its glass's material and its flame.
var lantern: Node3D = null
var lantern_light: OmniLight3D = null
var lantern_glass_material: StandardMaterial3D = null
var lantern_flame: MeshInstance3D = null
## True once `put_out_lights` has been called: the camp's lights stay out.
var lights_out: bool = false
## The ordinary cup that stands on Table B by the thermos (`CampWaiting` carries it to Sophia's empty seat once, unseen), and whether it already was.
var cup: Node3D = null
var cup_moved: bool = false
## How much of its light the lantern gives (0 to 1): the sequence dims it in dips before the camp goes dark.
var lantern_level: float = 1.0
## True once Table B has been cleared (`clear_log_table`).
var log_table_cleared: bool = false

var _rope: StandardMaterial3D
var _wood: StandardMaterial3D
var _wood_pale: StandardMaterial3D
var _bark: StandardMaterial3D
## The scenes of `ALTERED_TABLE_SCENES` that have been read (path: PackedScene), and those still being read on a worker thread.
var _scenes: Dictionary = {}
var _scenes_loading: Array[String] = []


func _ready() -> void:
	if get_child_count() > 0:
		return

	_make_materials()
	_build_clothesline()
	_swap_memory_table()
	_build_log_table()
	_build_bench()
	_build_fire_ring()
	_build_wood_yard()
	_dress_tents()
	_build_bedrolls()
	_build_camp_lantern()
	_build_cup()
	if lights_out:
		put_out_lights()
	_add_camp_life()
	if not Engine.is_editor_hint():
		_read_altered_scenes_ahead()


func _exit_tree() -> void:
	# A read still under way is finished and let go (the loader keeps what it read until it is taken).
	for path: String in _scenes_loading.duplicate():
		_take_scene(path)


# ============================================================
# KINDS (for ProceduralProp)
# ============================================================

static func has_kind(kind: StringName) -> bool:
	return kind in [KIND_THERMOS, KIND_LOCKBOX, KIND_BROKEN_POLAROID]


static func build(kind: StringName, root: Node3D) -> void:
	match kind:
		KIND_THERMOS:
			_build_thermos(root)
		KIND_LOCKBOX:
			_build_js_lockbox(root)
		KIND_BROKEN_POLAROID:
			_build_broken_polaroid(root)
		_:
			push_warning("FigClearingProps: unknown prop kind '%s'." % kind)


## A weathered steel thermos standing upright, centred on the origin, 31 cm tall with its cup on. A strip of paper
## is wrapped round its middle, tied with twine and held with a brass pin: Sophia's note (`READABLE_THERMOS`) is a
## readable spot on its front, offered from the start.
static func _build_thermos(root: Node3D) -> void:
	var steel: StandardMaterial3D = HouseProps.material(Color(0.27, 0.36, 0.31), 0.62, 0.55)
	var dark_steel: StandardMaterial3D = HouseProps.material(Color(0.14, 0.17, 0.15), 0.7, 0.4)
	var rust: StandardMaterial3D = HouseProps.material(Color(0.42, 0.22, 0.1), 0.95, 0.2)
	var cup_color: StandardMaterial3D = HouseProps.material(Color(0.2, 0.08, 0.06), 0.7, 0.2)
	var brass: StandardMaterial3D = HouseProps.material(Color(0.62, 0.46, 0.16), 0.3, 0.85)

	HouseProps.add_cylinder(root, "Body", 0.04, 0.22, Vector3(0.0, -0.04, 0.0), steel)
	HouseProps.add_cylinder(root, "Foot", 0.0425, 0.016, Vector3(0.0, THERMOS_BOTTOM + 0.008, 0.0), dark_steel)
	var shoulder: MeshInstance3D = HouseProps.add_cylinder(root, "Shoulder", 0.04, 0.03, Vector3(0.0, 0.085, 0.0), steel)
	(shoulder.mesh as CylinderMesh).top_radius = 0.03
	HouseProps.add_cylinder(root, "Neck", 0.03, 0.012, Vector3(0.0, 0.106, 0.0), dark_steel)
	# The cup, screwed on over the neck.
	HouseProps.add_cylinder(root, "Cup", 0.0355, 0.075, Vector3(0.0, 0.1465, 0.0), cup_color)
	HouseProps.add_cylinder(root, "CupRim", 0.0375, 0.008, Vector3(0.0, 0.1125, 0.0), dark_steel)
	# The handle, a loop on the left of the body.
	HouseProps.add_ring(root, "Handle", 0.026, 0.0315, Vector3(-0.0585, -0.01, 0.0), dark_steel)
	# Weathering: rust blooms where the paint has gone.
	HouseProps.add_cylinder(root, "RustLow", 0.0407, 0.03, Vector3(0.0, -0.118, 0.0), rust)
	HouseProps.add_box(root, "RustRim", Vector3(0.02, 0.012, 0.004), Vector3(0.026, 0.07, 0.025), rust, Vector3(0.0, 40.0, 0.0))
	HouseProps.add_box(root, "Dent", Vector3(0.02, 0.026, 0.004), Vector3(-0.018, -0.1, 0.0345), dark_steel, Vector3(0.0, -25.0, 10.0))

	# The note: a strip of paper wrapped round the middle of the body, with twine at both edges and a brass pin.
	var paper: StandardMaterial3D = HouseProps.material(Color(0.82, 0.77, 0.62), 0.96)
	var strip: MeshInstance3D = HouseProps.add_cylinder(root, "Note", 0.0415, 0.085, Vector3(0.0, -0.03, 0.0), paper)
	(strip.mesh as CylinderMesh).cap_top = false
	(strip.mesh as CylinderMesh).cap_bottom = false
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var twine: StandardMaterial3D = HouseProps.material(Color(0.6, 0.5, 0.32), 1.0)
	for twine_y: float in [0.0075, -0.0675]:
		var cord: MeshInstance3D = MeshInstance3D.new()
		cord.name = "Twine"
		var ring: TorusMesh = TorusMesh.new()
		ring.inner_radius = 0.0418
		ring.outer_radius = 0.0438
		cord.mesh = ring
		cord.material_override = twine
		cord.position = Vector3(0.0, twine_y, 0.0)
		root.add_child(cord)

	var spot: ReadableSpot = ReadableSpot.new()
	spot.name = "NoteSpot"
	spot.spot_id = &"thermos_note"
	spot.text_key = "READABLE_THERMOS"
	spot.title_key = ""
	spot.obvious = true
	spot.facing_angle_degrees = 55.0
	spot.position = Vector3(0.0, -0.03, 0.0422)
	root.add_child(spot)
	var pencil: StandardMaterial3D = HouseProps.material(Color(0.22, 0.22, 0.24), 1.0)
	var line_widths: Array[float] = [0.024, 0.026, 0.02, 0.025, 0.012]
	for i: int in line_widths.size():
		HouseProps.add_box(spot, "Line%d" % i, Vector3(line_widths[i], 0.0017, 0.0004), Vector3(0.0, 0.025 - 0.0125 * float(i), 0.0), pencil)

	HouseProps.add_cylinder(root, "Pin", 0.0055, 0.004, Vector3(0.0, 0.0075, 0.0428), brass, Vector3(90.0, 0.0, 0.0))


## Folds the plain meshes under `root` (the boxes, cylinders and rings a model is built from, a draw call each) into one mesh with a surface for
## each material, so that a detailed model costs a handful of draws instead of a hundred and fifty. A part named in `keep`, and everything under
## one, stays as it is (what is looked up by name, or moves); a group that is left empty goes (unless `prune_empty` is false). Text and lights are not meshes
## and stay.
static func _merge_by_material(root: Node3D, keep: Array[StringName], prune_empty: bool = true) -> void:
	var groups: Dictionary = {}
	var folded: Array[MeshInstance3D] = []
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		if not part.mesh is PrimitiveMesh or part.material_override == null:
			continue

		var to_root: Transform3D = Transform3D.IDENTITY
		var up: Node = part
		var kept: bool = false
		while up != root and up is Node3D:
			kept = kept or keep.has(up.name) or up is ReadableSpot
			to_root = (up as Node3D).transform * to_root
			up = up.get_parent()

		if kept or up != root:
			continue

		if not groups.has(part.material_override):
			groups[part.material_override] = []

		(groups[part.material_override] as Array).append([part.mesh, to_root])
		folded.append(part)

	if folded.size() < 2:
		return

	var combined: ArrayMesh = ArrayMesh.new()
	for material: Material in groups:
		var surface: SurfaceTool = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(material)
		for entry: Array in groups[material]:
			surface.append_from(entry[0] as Mesh, 0, entry[1] as Transform3D)

		surface.commit(combined)

	var merged: MeshInstance3D = MeshInstance3D.new()
	merged.name = "Merged"
	merged.mesh = combined
	root.add_child(merged)
	for part: MeshInstance3D in folded:
		var group: Node = part.get_parent()
		group.remove_child(part)
		part.free()
		while prune_empty and group != root and group.get_child_count() == 0:
			var above: Node = group.get_parent()
			above.remove_child(group)
			group.free()
			group = above


## The J & S lockbox, a steel strongbox 30 by 19 cm and 13 cm tall with its lid, its paint chipped to bare steel and rusting, "J & S"
## painted on the lid in white by a hand, and four brass and black thumb wheels in the front, a digit each (the code). Facing +Z, its
## origin the middle of the base's underside. The nodes `JSLockbox` looks up: `Wheels/Wheel0..3` (turned about X: a digit is 36 degrees,
## the one facing front is the value), `LidPivot` (hinged at the back), `Latch` (the hasp, hanging over the front, swings out when the
## lock lets go) and `CloseUp` (a marker: where the close-up view's camera goes, looking at the dial).
static func _build_js_lockbox(root: Node3D) -> void:
	var size: Vector3 = LOCKBOX_SIZE
	var width: float = size.x
	var height: float = size.y
	var depth: float = size.z
	var paint: StandardMaterial3D = HouseProps.material(Color(0.17, 0.22, 0.16), 0.62, 0.45)
	var dark_paint: StandardMaterial3D = HouseProps.material(Color(0.1, 0.13, 0.1), 0.7, 0.4)
	var bare: StandardMaterial3D = HouseProps.material(Color(0.42, 0.4, 0.37), 0.5, 0.8)
	var rust: StandardMaterial3D = HouseProps.material(Color(0.4, 0.2, 0.1), 0.95, 0.2)
	var brass: StandardMaterial3D = HouseProps.material(HouseProps.BRASS, 0.3, 0.85)
	var black: StandardMaterial3D = HouseProps.material(Color(0.05, 0.05, 0.055), 0.45, 0.6)
	var cloth: StandardMaterial3D = HouseProps.material(Color(0.2, 0.08, 0.07), 1.0)
	var white_paint: StandardMaterial3D = HouseProps.material(Color(0.88, 0.86, 0.78), 0.85)

	# The shell: a floor and four walls, open at the top.
	var wall: float = 0.008
	HouseProps.add_box(root, "Floor", Vector3(width, wall, depth), Vector3(0.0, wall * 0.5, 0.0), paint)
	for side: float in [-1.0, 1.0]:
		HouseProps.add_box(root, "Side", Vector3(wall, height - wall, depth), Vector3(side * (width * 0.5 - wall * 0.5), wall + (height - wall) * 0.5, 0.0), paint)

	HouseProps.add_box(root, "Back", Vector3(width, height - wall, wall), Vector3(0.0, wall + (height - wall) * 0.5, -(depth * 0.5 - wall * 0.5)), paint)
	HouseProps.add_box(root, "Front", Vector3(width, height - wall, wall), Vector3(0.0, wall + (height - wall) * 0.5, depth * 0.5 - wall * 0.5), paint)
	# What is inside: a padding of dark red cloth that the contents lie on, nearly up to the rim.
	HouseProps.add_box(root, "Padding", Vector3(width - 0.022, LOCKBOX_PADDING_TOP - wall, depth - 0.022), Vector3(0.0, wall + (LOCKBOX_PADDING_TOP - wall) * 0.5, 0.0), cloth)
	# Corner strips, a rim and the wear: bare steel where the paint has gone, rust where it has been wet.
	for corner_x: float in [-1.0, 1.0]:
		for corner_z: float in [-1.0, 1.0]:
			HouseProps.add_box(root, "Corner", Vector3(0.012, height, 0.012), Vector3(corner_x * (width * 0.5 - 0.0015), height * 0.5, corner_z * (depth * 0.5 - 0.0015)), dark_paint)

	HouseProps.add_box(root, "RimFront", Vector3(width + 0.004, 0.006, 0.01), Vector3(0.0, height - 0.003, depth * 0.5 - 0.003), dark_paint)
	HouseProps.add_box(root, "RimBack", Vector3(width + 0.004, 0.006, 0.01), Vector3(0.0, height - 0.003, -depth * 0.5 + 0.003), dark_paint)
	HouseProps.add_box(root, "ChipA", Vector3(0.03, 0.02, 0.0004), Vector3(0.1, 0.05, depth * 0.5 + 0.0002), bare, Vector3(0.0, 0.0, 14.0))
	HouseProps.add_box(root, "ChipB", Vector3(0.018, 0.012, 0.0004), Vector3(-0.115, 0.022, depth * 0.5 + 0.0002), bare)
	HouseProps.add_box(root, "RustA", Vector3(0.05, 0.03, 0.0005), Vector3(-0.12, 0.07, depth * 0.5 + 0.0003), rust, Vector3(0.0, 0.0, -9.0))
	HouseProps.add_box(root, "RustSide", Vector3(0.0005, 0.04, 0.07), Vector3(width * 0.5 + 0.0003, 0.035, 0.02), rust)
	HouseProps.add_box(root, "ChipSide", Vector3(0.0005, 0.02, 0.04), Vector3(-width * 0.5 - 0.0003, 0.06, -0.03), bare)

	# The dial: a black plate in the front with a brass bezel above and below it and four thumb wheels, half out of it.
	var front_z: float = depth * 0.5
	HouseProps.add_box(root, "DialPlate", Vector3(0.246, 0.058, 0.004), Vector3(0.0, LOCKBOX_WHEEL_Y, front_z + 0.002), black)
	HouseProps.add_box(root, "BezelTop", Vector3(0.246, 0.004, 0.012), Vector3(0.0, LOCKBOX_WHEEL_Y + 0.031, front_z + 0.006), brass)
	HouseProps.add_box(root, "BezelBottom", Vector3(0.246, 0.004, 0.012), Vector3(0.0, LOCKBOX_WHEEL_Y - 0.031, front_z + 0.006), brass)
	var wheels: Node3D = Node3D.new()
	wheels.name = "Wheels"
	root.add_child(wheels)
	var digit_color: Color = Color(0.95, 0.9, 0.72)
	for i: int in 4:
		var wheel: Node3D = Node3D.new()
		wheel.name = "Wheel%d" % i
		wheel.position = Vector3((float(i) - 1.5) * LOCKBOX_WHEEL_SPACING, LOCKBOX_WHEEL_Y, front_z + 0.004)
		wheels.add_child(wheel)
		HouseProps.add_cylinder(wheel, "Drum", LOCKBOX_WHEEL_RADIUS, 0.04, Vector3.ZERO, black, Vector3(0.0, 0.0, 90.0))
		for ring_x: float in [-0.0205, 0.0205]:
			HouseProps.add_cylinder(wheel, "Ring", LOCKBOX_WHEEL_RADIUS + 0.0015, 0.004, Vector3(ring_x, 0.0, 0.0), brass, Vector3(0.0, 0.0, 90.0))

		# Ten digits round the rim: digit k faces front when the wheel is turned k * 36 degrees about X.
		for digit: int in 10:
			var around: float = deg_to_rad(36.0 * float(digit))
			var label: Label3D = Label3D.new()
			label.name = "Digit%d" % digit
			label.text = str(digit)
			label.font_size = 40
			label.pixel_size = 0.0003
			label.modulate = digit_color
			label.outline_size = 0
			label.double_sided = false
			label.shaded = true
			label.position = Vector3(0.0, sin(around), cos(around)) * (LOCKBOX_WHEEL_RADIUS + 0.0006)
			label.rotation_degrees = Vector3(-36.0 * float(digit), 0.0, 0.0)
			wheel.add_child(label)

	# "J & S" in white paint, a letter at a time so that it is crooked: across the front under the dial, and big on the lid.
	_add_initials(root, Vector3(0.0, 0.0115, front_z + 0.0006), 0.0105, Vector3(0.0, 0.0, 0.0), white_paint, 0.011)

	# The lid, hinged at the back of the rim.
	var pivot: Node3D = Node3D.new()
	pivot.name = "LidPivot"
	pivot.position = Vector3(0.0, height, -depth * 0.5)
	root.add_child(pivot)
	HouseProps.add_box(pivot, "Lid", Vector3(width + 0.004, LOCKBOX_LID_HEIGHT, depth + 0.004), Vector3(0.0, LOCKBOX_LID_HEIGHT * 0.5, depth * 0.5), paint)
	HouseProps.add_box(pivot, "LidRibA", Vector3(width - 0.03, 0.002, 0.008), Vector3(0.0, LOCKBOX_LID_HEIGHT + 0.001, depth * 0.5 - 0.06), dark_paint)
	HouseProps.add_box(pivot, "LidRibB", Vector3(width - 0.03, 0.002, 0.008), Vector3(0.0, LOCKBOX_LID_HEIGHT + 0.001, depth * 0.5 + 0.06), dark_paint)
	HouseProps.add_box(pivot, "LidFront", Vector3(width + 0.004, 0.012, 0.006), Vector3(0.0, 0.006, depth + 0.002), dark_paint)
	HouseProps.add_box(pivot, "LidChip", Vector3(0.04, 0.0004, 0.025), Vector3(0.09, LOCKBOX_LID_HEIGHT + 0.0002, depth * 0.5 - 0.04), bare, Vector3(0.0, 22.0, 0.0))
	HouseProps.add_box(pivot, "LidRust", Vector3(0.05, 0.0005, 0.03), Vector3(-0.1, LOCKBOX_LID_HEIGHT + 0.0003, depth * 0.5 + 0.055), rust, Vector3(0.0, -15.0, 0.0))
	for hinge_x: float in [-0.09, 0.09]:
		HouseProps.add_cylinder(pivot, "Hinge", 0.006, 0.04, Vector3(hinge_x, 0.0, -0.004), black, Vector3(0.0, 0.0, 90.0))

	_add_initials(pivot, Vector3(0.0, LOCKBOX_LID_HEIGHT + 0.0008, depth * 0.5), 0.05, Vector3(-90.0, 0.0, 4.0), white_paint, 0.05)

	# The latch: a plate on a hinge at the lid's front edge, hanging down over a keeper in the body. It swings out when the lock lets go.
	HouseProps.add_box(root, "Keeper", Vector3(0.05, 0.034, 0.004), Vector3(0.0, height - 0.025, front_z + 0.002), black)
	HouseProps.add_cylinder(root, "KeeperEye", 0.006, 0.02, Vector3(0.0, height - 0.04, front_z + 0.008), brass, Vector3(0.0, 0.0, 90.0))
	var latch: Node3D = Node3D.new()
	latch.name = "Latch"
	latch.position = Vector3(0.0, height + 0.004, front_z + 0.006)
	root.add_child(latch)
	HouseProps.add_box(latch, "Strap", Vector3(0.036, 0.05, 0.004), Vector3(0.0, -0.025, 0.0), brass)
	HouseProps.add_box(latch, "Tab", Vector3(0.022, 0.01, 0.006), Vector3(0.0, -0.052, 0.002), brass)

	var close_up: Marker3D = Marker3D.new()
	close_up.name = "CloseUp"
	var eye: Vector3 = Vector3(0.0, height + LOCKBOX_CLOSE_UP_RISE, front_z + LOCKBOX_CLOSE_UP_DISTANCE)
	var target: Vector3 = Vector3(0.0, LOCKBOX_WHEEL_Y + 0.004, front_z + 0.012)
	close_up.transform = Transform3D(Basis.looking_at(target - eye, Vector3.UP), eye)
	root.add_child(close_up)


## How many degrees above straight ahead the digit that counts is read. The close-up camera looks down on the dial from above, so the digit that faces
## straight out of the box is seen below the middle of its wheel, between two others, and the player could not tell which of them was the one. The wheels are
## turned this much further, so that the digit that counts faces the camera and is seen in the middle of its wheel (see `JSLockbox`).
static func lockbox_reading_degrees() -> float:
	var rise: float = LOCKBOX_SIZE.y + LOCKBOX_CLOSE_UP_RISE - LOCKBOX_WHEEL_Y
	return rad_to_deg(atan2(rise, LOCKBOX_CLOSE_UP_DISTANCE - 0.004))


## "J & S" in paint, three marks (a J, an ampersand and an S) each a little off its line and tilted, as if by hand. `letter_height` is how
## tall a letter is in metres; `spacing` the distance between the middles of the marks. Lying where `euler_degrees` says (the front: none; the
## lid: flat, -90 about X).
static func _add_initials(parent: Node3D, at: Vector3, letter_height: float, euler_degrees: Vector3, mat: StandardMaterial3D, spacing: float) -> void:
	var group: Node3D = Node3D.new()
	group.name = "Initials"
	group.position = at
	group.rotation_degrees = euler_degrees
	parent.add_child(group)
	var marks: Array[String] = ["J", "&", "S"]
	var tilts: Array[float] = [-6.0, 4.0, 7.0]
	var lifts: Array[float] = [0.0006, -0.0008, 0.0004]
	for i: int in marks.size():
		var label: Label3D = Label3D.new()
		label.name = "Mark%d" % i
		label.text = marks[i]
		label.font_size = 64
		label.pixel_size = letter_height / 64.0 / 0.72
		label.modulate = mat.albedo_color
		label.outline_size = 0
		label.shaded = true
		label.double_sided = false
		label.position = Vector3((float(i) - 1.0) * spacing * 1.6, lifts[i] * (letter_height / 0.01), 0.0)
		label.rotation_degrees = Vector3(0.0, 0.0, tilts[i])
		group.add_child(label)


# ============================================================
# MATERIALS
# ============================================================

func _make_materials() -> void:
	_rope = HouseProps.material(Color(0.55, 0.45, 0.3), 1.0)
	_wood = HouseProps.material(Color(0.36, 0.25, 0.14), 0.92)
	_wood_pale = HouseProps.material(Color(0.5, 0.38, 0.22), 0.92)
	_bark = HouseProps.material(Color(0.24, 0.17, 0.11), 1.0)


# ============================================================
# THE CLOTHESLINE
# ============================================================

func _build_clothesline() -> void:
	var line: Node3D = Node3D.new()
	line.name = "Clothesline"
	add_child(line)

	var tree_scene: PackedScene = load(TREE_SCENE_PATH) as PackedScene
	for i: int in TREE_POSITIONS.size():
		var tree: Node3D = tree_scene.instantiate() as Node3D
		tree.name = "Tree%d" % (i + 1)
		tree.position = TREE_POSITIONS[i]
		tree.rotation_degrees = Vector3(0.0, TREE_YAWS[i], 0.0)
		tree.scale = Vector3.ONE * TREE_SCALES[i]
		line.add_child(tree)
		trees.append(tree)
		_add_trunk_solid(line, "Trunk%d" % (i + 1), TREE_POSITIONS[i])

	# The rope, a sagging chain of short cylinders, wrapped twice round each trunk.
	for i: int in ROPE_SEGMENTS + 1:
		rope_points.append(rope_at(float(i) / float(ROPE_SEGMENTS)))

	for i: int in ROPE_SEGMENTS:
		_add_beam(line, "Rope%d" % i, rope_points[i], rope_points[i + 1], 0.0075, _rope)

	for end: int in 2:
		var trunk: Vector3 = TREE_POSITIONS[end]
		var height: float = ROPE_HEIGHT_A if end == 0 else ROPE_HEIGHT_B
		for turn: int in 2:
			var turn_ring: MeshInstance3D = MeshInstance3D.new()
			turn_ring.name = "Wrap%d_%d" % [end, turn]
			var ring: TorusMesh = TorusMesh.new()
			ring.inner_radius = ROPE_WRAP_RADIUS - 0.006
			ring.outer_radius = ROPE_WRAP_RADIUS + 0.009
			turn_ring.mesh = ring
			turn_ring.material_override = _rope
			turn_ring.position = Vector3(trunk.x, height - 0.03 * float(turn), trunk.z)
			turn_ring.rotation_degrees = Vector3(4.0 * (1.0 - 2.0 * float(turn)), 0.0, 0.0)
			line.add_child(turn_ring)

	_build_jacket(line)


## The rope's point at `t` along it (0 at the first tree, 1 at the second): a parabola sagging below the
## straight line between the two knots.
static func rope_at(t: float) -> Vector3:
	var along: Vector3 = _line_direction()
	var start: Vector3 = TREE_POSITIONS[0] + along * ROPE_WRAP_RADIUS
	var end: Vector3 = TREE_POSITIONS[1] - along * ROPE_WRAP_RADIUS
	start.y = ROPE_HEIGHT_A
	end.y = ROPE_HEIGHT_B
	var point: Vector3 = start.lerp(end, t)
	point.y -= ROPE_SAG * 4.0 * t * (1.0 - t)
	return point


## The horizontal direction from the first tree to the second.
static func _line_direction() -> Vector3:
	var flat: Vector3 = TREE_POSITIONS[1] - TREE_POSITIONS[0]
	flat.y = 0.0
	return flat.normalized()


## The frame of something hanging from the rope at `t`: x along the rope, y up, z across it toward the clearing's middle.
static func hanging_basis() -> Basis:
	var along: Vector3 = _line_direction()
	var across: Vector3 = along.cross(Vector3.UP)
	return Basis(along, Vector3.UP, across)


func _add_trunk_solid(parent: Node3D, node_name: String, at: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = at + Vector3(0.0, 1.5, 0.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var cylinder: CylinderShape3D = CylinderShape3D.new()
	cylinder.radius = TRUNK_RADIUS
	cylinder.height = 3.0
	shape.shape = cylinder
	body.add_child(shape)
	parent.add_child(body)


## Sophia's damp jacket hung over the rope by its shoulders (see `SophiaJacket`, which builds it: the same jacket is meant to be recognised elsewhere). It faces across the rope toward
## the middle of the clearing. Only a dressing: nothing on it is searched or read.
func _build_jacket(parent: Node3D) -> void:
	jacket = SophiaJacket.build(parent, "Jacket")
	jacket.transform = Transform3D(hanging_basis(), rope_at(JACKET_AT))


# ============================================================
# FITTING A MODEL
# ============================================================

## A ready-made model at ONE uniform scale (its own proportions: nothing is stretched), turned `yaw_degrees` about Y, the middle of its base put at `base`. Returns the model's root.
static func _place_scaled(parent: Node3D, scene: PackedScene, node_name: String, file_box: AABB, uniform_scale: float, base: Vector3, yaw_degrees: float) -> Node3D:
	var model: Node3D = scene.instantiate() as Node3D
	model.name = node_name
	var fitted: Basis = Basis(Vector3.UP, deg_to_rad(yaw_degrees)) * Basis.from_scale(Vector3.ONE * uniform_scale)
	var centre: Vector3 = file_box.get_center()
	model.transform = Transform3D(fitted, base - fitted * Vector3(centre.x, file_box.position.y, centre.z))
	parent.add_child(model)
	return model


## The same, lying on its side (turned a quarter about its horizontal axis, so that its round end faces along the ground): its middle at the height of its radius over `ground`.
static func _place_lying(parent: Node3D, scene: PackedScene, node_name: String, file_box: AABB, uniform_scale: float, ground: Vector3, yaw_degrees: float) -> Node3D:
	var model: Node3D = scene.instantiate() as Node3D
	model.name = node_name
	var fitted: Basis = Basis(Vector3.UP, deg_to_rad(yaw_degrees)) * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3.ONE * uniform_scale)
	var centre: Vector3 = file_box.get_center()
	var radius: float = minf(file_box.size.x, file_box.size.z) * 0.5 * uniform_scale
	model.transform = Transform3D(fitted, Vector3(ground.x, radius - 0.008, ground.z) - fitted * centre)
	parent.add_child(model)
	return model


## A ready-made model stretched to a box: the model's own box (`file_box`, in its file frame) is turned `yaw_degrees` about Y, then stretched to `size`
## (in the frame of `parent`), and the middle of its base is put at `base`. Returns the model's root.
static func _place_model(parent: Node3D, scene: PackedScene, node_name: String, file_box: AABB, size: Vector3, base: Vector3, yaw_degrees: float) -> Node3D:
	var model: Node3D = scene.instantiate() as Node3D
	model.name = node_name
	var turn: Basis = Basis(Vector3.UP, deg_to_rad(yaw_degrees))
	var in_file: Vector3 = (turn.inverse() * size).abs()
	var fitted: Basis = turn * Basis.from_scale(Vector3(in_file.x / file_box.size.x, in_file.y / file_box.size.y, in_file.z / file_box.size.z))
	var centre: Vector3 = file_box.get_center()
	model.transform = Transform3D(fitted, base - fitted * Vector3(centre.x, file_box.position.y, centre.z))
	parent.add_child(model)
	return model


# ============================================================
# THE LOG TABLE AND ITS BENCH
# ============================================================

func _build_log_table() -> void:
	log_table = Node3D.new()
	log_table.name = "LogTable"
	log_table.position = TABLE_POSITION
	log_table.rotation_degrees = Vector3(0.0, TABLE_YAW, 0.0)
	add_child(log_table)

	# The table of the models: four hewn planks on log rails, on four log legs.
	_place_model(log_table, TABLE_SCENE, "Table", TABLE_BOX, Vector3(TABLE_LENGTH, TABLE_TOP_Y, TABLE_DEPTH), Vector3.ZERO, 90.0)
	HouseProps.add_solid(log_table, "Solid", Vector3(TABLE_LENGTH, TABLE_TOP_Y, TABLE_DEPTH), Vector3(0.0, TABLE_TOP_Y * 0.5, 0.0))

	_place_on_table()


func _place_on_table() -> void:
	var flask: Node3D = (load(THERMOS_SCENE_PATH) as PackedScene).instantiate() as Node3D
	flask.name = "Thermos"
	flask.position = THERMOS_ON_TABLE + Vector3(0.0, TABLE_TOP_Y - THERMOS_BOTTOM + 0.0005, 0.0)
	flask.rotation_degrees = Vector3(0.0, 24.0, 0.0)
	log_table.add_child(flask)
	thermos = flask as Inspectable

	# The lockbox stands at the table's southern end, near its edge, its front facing outward along the table: a player at the end of the table is in
	# front of it, close, with nothing between (the table's own collision keeps them from reaching across it). It is shut, with the signal tower's key in it
	# and nothing else (`LOCKBOX_CODE`; set before it enters the tree, as it reads them in `_ready`).
	lockbox = (load(LOCKBOX_SCENE_PATH) as PackedScene).instantiate() as JSLockbox
	lockbox.name = "JSLockbox"
	lockbox.starts_open = false
	lockbox.code = LOCKBOX_CODE.duplicate()
	lockbox.photo_scene = null
	lockbox.position = LOCKBOX_ON_TABLE + Vector3(0.0, TABLE_TOP_Y + 0.0005, 0.0)
	lockbox.rotation_degrees = Vector3(0.0, LOCKBOX_YAW, 0.0)
	# Its dial is worked by hand.
	lockbox.icon_kind = &"hand"
	log_table.add_child(lockbox)

	# Sophia's photograph lies beside the box, face up (taken once: a collectible that was taken frees itself as it enters the tree).
	sophia_photo = (load(SOPHIA_PHOTO_SCENE_PATH) as PackedScene).instantiate() as Node3D
	sophia_photo.name = "PhotoSophia"
	sophia_photo.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(SOPHIA_PHOTO_YAW)) * Basis(Vector3.RIGHT, -PI * 0.5), SOPHIA_PHOTO_ON_TABLE + Vector3(0.0, TABLE_TOP_Y + 0.0025, 0.0))
	log_table.add_child(sophia_photo)


## The altered camp's own things on Table B, in the places of the first camp's (which `AlteredClearing` puts away): the lockbox, a box of its own (`ALTERED_LOCKBOX_ID`,
## 0317, a piece of Sophia's camera in it, no key), and the photograph "Asleep" as it is now (not a collectible). Returns them, so that the caller can take them away again; nothing
## if the table is gone.
func build_altered_table_things() -> Array[Node3D]:
	var made: Array[Node3D] = []
	if log_table == null or not is_instance_valid(log_table):
		return made

	var box: JSLockbox = _scene(LOCKBOX_SCENE_PATH).instantiate() as JSLockbox
	box.name = "JSLockboxAltered"
	box.persistent_id = ALTERED_LOCKBOX_ID
	box.starts_open = false
	box.code = ALTERED_LOCKBOX_CODE.duplicate()
	box.key_scene = null
	box.photo_scene = null
	box.content_scene = _scene(BROKEN_POLAROID_SCENE_PATH)
	box.content_at = BROKEN_POLAROID_IN_BOX
	box.content_yaw = BROKEN_POLAROID_YAW
	box.position = LOCKBOX_ON_TABLE + Vector3(0.0, TABLE_TOP_Y + 0.0005, 0.0)
	box.rotation_degrees = Vector3(0.0, LOCKBOX_YAW, 0.0)
	box.icon_kind = &"hand"
	log_table.add_child(box)
	made.append(box)

	var photo: Node3D = _scene(ALTERED_PHOTO_SCENE_PATH).instantiate() as Node3D
	photo.name = "PhotoSophiaAltered"
	photo.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(SOPHIA_PHOTO_YAW)) * Basis(Vector3.RIGHT, -PI * 0.5), SOPHIA_PHOTO_ON_TABLE + Vector3(0.0, TABLE_TOP_Y + 0.0025, 0.0))
	log_table.add_child(photo)
	made.append(photo)
	return made


## Starts reading `ALTERED_TABLE_SCENES` on a worker thread (nothing waits for them) and keeps each one as it is ready.
func _read_altered_scenes_ahead() -> void:
	for path: String in ALTERED_TABLE_SCENES:
		if not _scenes.has(path) and not _scenes_loading.has(path) and ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
			_scenes_loading.append(path)
	while not _scenes_loading.is_empty() and is_inside_tree():
		await get_tree().process_frame
		for path: String in _scenes_loading.duplicate():
			if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				_take_scene(path)


## A scene of `ALTERED_TABLE_SCENES`: as it was read ahead, waited for if it is still being read, or read now.
func _scene(path: String) -> PackedScene:
	if _scenes_loading.has(path):
		_take_scene(path)
	var scene: PackedScene = _scenes.get(path) as PackedScene
	if scene == null:
		scene = load(path) as PackedScene
		_scenes[path] = scene
	return scene


func _take_scene(path: String) -> void:
	_scenes_loading.erase(path)
	_scenes[path] = ResourceLoader.load_threaded_get(path) as PackedScene


## One piece of Sophia's Polaroid, as it lies in the altered camp's lockbox (its own frame: on y 0, about 8 by 5 cm): the cracked lens ring in its shard of the faceplate, the stripe's colours on it, and a chip of
## the housing (`PolaroidCameraModel.build_fragment`). Not the camera: the camera is still whole on the tower's sill.
static func _build_broken_polaroid(root: Node3D) -> void:
	var piece: Node3D = Node3D.new()
	piece.name = "Fragment"
	root.add_child(piece)
	PolaroidCameraModel.build_fragment(piece)


## A bench of a plank on two log stumps, on the fire's side of the table.
func _build_bench() -> void:
	log_bench = Node3D.new()
	log_bench.name = "LogBench"
	log_bench.position = TABLE_POSITION + Basis(Vector3.UP, deg_to_rad(TABLE_YAW)) * BENCH_OFFSET
	log_bench.rotation_degrees = Vector3(0.0, TABLE_YAW + 3.0, 0.0)
	add_child(log_bench)
	_place_model(log_bench, BENCH_SCENE, "Bench", BENCH_BOX, Vector3(1.5, 0.45, 0.3), Vector3.ZERO, 90.0)
	HouseProps.add_solid(log_bench, "Solid", Vector3(1.5, 0.45, 0.3), Vector3(0.0, 0.225, 0.0))


# ============================================================
# THE CAMP: SEATS, WOOD, TENTS AND THE LANTERN
# ============================================================

## Three logs round the fire to sit on, each lying along the ring (the side toward the trail is left open, and the east side has the bench of the log
## table), a little sunk in the ground, with pale cut ends, and a kettle on a flat stone beside the fire.
func _build_fire_ring() -> void:
	var ring: Node3D = Node3D.new()
	ring.name = "FireRing"
	add_child(ring)
	for i: int in SEAT_POSITIONS.size():
		var seat: Node3D = Node3D.new()
		seat.name = "Seat%d" % (i + 1)
		seat.position = SEAT_POSITIONS[i]
		seat.rotation_degrees = Vector3(0.0, SEAT_YAWS[i], 0.0)
		ring.add_child(seat)
		seats.append(seat)
		var length: float = seat_length(i)
		var radius: float = seat_radius(i)
		_place_model(seat, LOG_SCENE, "Log", LOG_BOX, Vector3(length, radius * 2.0, radius * 2.0), Vector3(0.0, -SEAT_SINK, 0.0), 90.0)
		HouseProps.add_cylinder(seat, "Stub", 0.022, 0.1, Vector3(seat_stub_x(i), radius + 0.035, 0.02), _bark, Vector3(8.0, 0.0, 24.0))
		HouseProps.add_solid(seat, "Solid", Vector3(length, radius * 1.9, radius * 2.0), Vector3(0.0, radius * 0.95 - 0.02, 0.0))

	# The kettle: dented dark enamel on a flat stone, its handle up and its spout toward the fire.
	var kettle: Node3D = Node3D.new()
	kettle.name = "Kettle"
	kettle.position = KETTLE_AT
	kettle.rotation_degrees = Vector3(0.0, 205.0, 0.0)
	ring.add_child(kettle)
	var stone: StandardMaterial3D = HouseProps.material(Color(0.3, 0.3, 0.29), 0.95)
	var enamel: StandardMaterial3D = HouseProps.material(Color(0.12, 0.14, 0.17), 0.4, 0.35)
	HouseProps.add_box(kettle, "Stone", Vector3(0.34, 0.06, 0.28), Vector3(0.0, 0.03, 0.0), stone, Vector3(0.0, 12.0, 0.0))
	HouseProps.add_cylinder(kettle, "Body", 0.1, 0.15, Vector3(0.0, 0.135, 0.0), enamel)
	HouseProps.add_cylinder(kettle, "Lid", 0.07, 0.016, Vector3(0.0, 0.218, 0.0), enamel)
	HouseProps.add_cylinder(kettle, "Knob", 0.013, 0.02, Vector3(0.0, 0.235, 0.0), HouseProps.material(Color(0.05, 0.05, 0.05), 0.6))
	HouseProps.add_cylinder(kettle, "Spout", 0.015, 0.13, Vector3(0.1, 0.19, 0.0), enamel, Vector3(0.0, 0.0, -48.0))
	HouseProps.add_ring(kettle, "Handle", 0.082, 0.09, Vector3(0.0, 0.2, 0.0), HouseProps.material(Color(0.08, 0.08, 0.09), 0.5, 0.5))
	HouseProps.add_solid(kettle, "Solid", Vector3(0.34, 0.1, 0.3), Vector3(0.0, 0.05, 0.0))
	# Each log keeps its own branch stub (not folded into the ring's merged mesh): the altered camp hides two of the logs (`AlteredClearing._take_the_logs`), and a stub
	# merged into the ring stayed behind, floating where its log had been.
	var logs: Array[StringName] = []
	for seat: Node3D in seats:
		logs.append(seat.name)
	_merge_by_material(ring, logs)


## The length and radius of log `index` of the fire ring, and where along it (its own x) the branch stub sticks up.
static func seat_length(index: int) -> float:
	return 1.3 - 0.07 * float(index)


static func seat_radius(index: int) -> float:
	return 0.15 + 0.012 * float(index % 2)


static func seat_stub_x(index: int) -> float:
	return 0.18 - 0.1 * float(index)


## The top of log `index`, `along` metres from its middle along its length, in the clearing's frame: the highest line of the bark, where
## something laid on the log rests (along that line a log is straight, so a small flat thing lies on it without rocking).
static func seat_top(index: int, along: float) -> Vector3:
	var top: Vector3 = Vector3(along, 2.0 * seat_radius(index) - SEAT_SINK, 0.0)
	return SEAT_POSITIONS[index] + Basis(Vector3.UP, deg_to_rad(SEAT_YAWS[index])) * top


## A chopping block with an axe sunk in it, split wood and kindling round it and a few chips on the ground, where the first tent used to stand
## (the ground there is bare, with no plants: the camp's tents were moved).
func _build_wood_yard() -> void:
	var yard: Node3D = Node3D.new()
	yard.name = "WoodYard"
	yard.position = BLOCK_AT
	add_child(yard)
	# The chopping block is the models' stump at its own proportions (one uniform scale: its cut top, with its rings, is part of it).
	var block_scale: float = 0.8
	_place_scaled(yard, STUMP_SCENE, "Block", STUMP_BOX, block_scale, Vector3.ZERO, 0.0)
	var block_top: float = STUMP_BOX.size.y * block_scale

	# The axe is stuck in it, blade down, the model turned over (head up in the file) with its blade sunk a little into the block.
	var axe: Node3D = Node3D.new()
	axe.name = "Axe"
	axe.position = Vector3(0.03, block_top, -0.02)
	axe.rotation_degrees = Vector3(0.0, 24.0, -13.0)
	yard.add_child(axe)
	var axe_model: Node3D = AXE_SCENE.instantiate() as Node3D
	axe_model.name = "Model"
	var flip: Basis = Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3.ONE * 0.78)
	axe_model.transform = Transform3D(flip, Vector3(0.0, 0.459 * 0.78 - 0.06, 0.0))
	axe.add_child(axe_model)
	HouseProps.add_solid(yard, "Solid", Vector3(STUMP_BOX.size.x * block_scale * 0.9, block_top, STUMP_BOX.size.z * block_scale * 0.9), Vector3(0.0, block_top * 0.5, 0.0))

	# The wood waiting to be chopped: three whole logs of the project's log model (3.1 m long as it comes; one uniform scale of 0.34 gives 1.06 m long and 0.2 m through, a log), two lying side by side and one apart, and the short pieces the axe has made: the block's own model as rounds
	# (0.2 m, standing, and one on its side). Nothing is stretched: only the one scale, and each piece's base is on the ground.
	var log_scale: float = 0.34
	var logs: Array = [[Vector3(0.72, -0.012, 0.3), 112.0], [Vector3(0.68, -0.012, 0.52), 104.0], [Vector3(-0.62, -0.012, 0.56), 52.0]]
	for i: int in logs.size():
		var entry: Array = logs[i]
		_place_scaled(yard, LOG_SCENE, "Log%d" % i, LOG_BOX, log_scale, entry[0] as Vector3, float(entry[1]))
	var round_scale: float = 0.4
	var rounds: Array = [[Vector3(0.5, -0.008, -0.58), 18.0], [Vector3(-0.46, -0.008, -0.5), -25.0]]
	for i: int in rounds.size():
		var entry: Array = rounds[i]
		_place_scaled(yard, STUMP_SCENE, "Round%d" % i, STUMP_BOX, round_scale, entry[0] as Vector3, float(entry[1]))
	_place_lying(yard, STUMP_SCENE, "RoundLying", STUMP_BOX, round_scale, Vector3(-0.05, 0.0, -0.72), 70.0)

	var stick_spots: Array[Vector3] = [Vector3(0.7, 0.009, -0.12), Vector3(0.62, 0.009, 0.02), Vector3(-0.2, 0.009, 0.62), Vector3(-0.62, 0.009, 0.05), Vector3(0.12, 0.009, 0.7)]
	for i: int in stick_spots.size():
		var stick: Node3D = _place_scaled(yard, STICK_SCENE, "Kindling%d" % i, STICK_BOX, 0.55, Vector3.ZERO, 33.0 * float(i) - 20.0)
		stick.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(4.0 * float(i % 2))) * stick.transform.basis, stick_spots[i])

	var chip: StandardMaterial3D = HouseProps.material(Color(0.72, 0.6, 0.4), 1.0)
	for i: int in 7:
		var around: float = 0.9 * float(i) + 0.4
		HouseProps.add_box(yard, "Chip%d" % i, Vector3(0.05, 0.008, 0.03), Vector3(cos(around) * (0.33 + 0.08 * float(i % 3)), 0.006, sin(around) * (0.3 + 0.08 * float(i % 2))), chip, Vector3(0.0, 40.0 * float(i), 0.0))

	_merge_by_material(yard, [&"Axe"])


## The tents are pitched with their doors toward the middle of the camp (the clearing scene turns them): each gets a little gear in front of its
## door: a rolled mat and a backpack at the first tent, a pair of boots at the second. (The door itself is the model's: a dark doorway drawn on
## it was tried and removed.)
func _dress_tents() -> void:
	var scenery: Node = get_parent().get_node_or_null("Scenery") if get_parent() != null else null
	if scenery == null:
		return

	for tent_name: String in ["Tent", "Tent2"]:
		var tent: Node3D = scenery.get_node_or_null(tent_name) as Node3D
		if tent == null:
			continue

		tents.append(tent)

	if tents.size() > 0:
		_add_tent_gear(tents[0], true)

	if tents.size() > 1:
		_add_tent_gear(tents[1], false)

	# (A tent's own mesh is not a plain one and stays; its gear is folded, the empty groups kept for whoever looks for them.)
	for tent: Node3D in tents:
		_merge_by_material(tent, [], false)


## What lies in front of a tent's door (in the tent's frame, +Z out of the door).
func _add_tent_gear(tent: Node3D, with_pack: bool) -> void:
	var gear: Node3D = Node3D.new()
	gear.name = "Gear"
	tent.add_child(gear)
	if with_pack:
		var canvas: StandardMaterial3D = HouseProps.material(Color(0.2, 0.25, 0.15), 1.0)
		var dark_canvas: StandardMaterial3D = HouseProps.material(Color(0.12, 0.15, 0.1), 1.0)
		var strap: StandardMaterial3D = HouseProps.material(Color(0.07, 0.07, 0.06), 0.9)
		var pack: Node3D = Node3D.new()
		pack.name = "Backpack"
		pack.position = Vector3(-1.05, 0.0, 2.0)
		pack.rotation_degrees = Vector3(-7.0, -22.0, 0.0)
		gear.add_child(pack)
		HouseProps.add_box(pack, "Body", Vector3(0.36, 0.52, 0.22), Vector3(0.0, 0.26, 0.0), canvas)
		HouseProps.add_box(pack, "Lid", Vector3(0.34, 0.1, 0.24), Vector3(0.0, 0.52, 0.0), dark_canvas)
		HouseProps.add_box(pack, "Pocket", Vector3(0.28, 0.22, 0.09), Vector3(0.0, 0.17, 0.15), dark_canvas)
		for side: float in [-1.0, 1.0]:
			HouseProps.add_box(pack, "Strap", Vector3(0.04, 0.46, 0.012), Vector3(side * 0.1, 0.27, -0.115), strap)

		HouseProps.add_solid(pack, "Solid", Vector3(0.38, 0.6, 0.3), Vector3(0.0, 0.3, 0.03))
		var roll: StandardMaterial3D = HouseProps.material(Color(0.5, 0.27, 0.1), 0.95)
		HouseProps.add_cylinder(gear, "Mat", 0.1, 0.8, Vector3(0.5, 0.1, 1.95), roll, Vector3(0.0, 0.0, 90.0)).rotation_degrees = Vector3(0.0, 12.0, 90.0)
	else:
		var leather: StandardMaterial3D = HouseProps.material(Color(0.16, 0.1, 0.07), 0.8)
		var sole: StandardMaterial3D = HouseProps.material(Color(0.04, 0.04, 0.04), 0.9)
		for i: int in 2:
			var boot: Node3D = Node3D.new()
			boot.name = "Boot%d" % i
			boot.position = Vector3(0.4 + 0.3 * float(i), 0.0, 1.95 + 0.08 * float(i))
			boot.rotation_degrees = Vector3(0.0, 10.0 - 24.0 * float(i), 0.0)
			gear.add_child(boot)
			HouseProps.add_box(boot, "Sole", Vector3(0.11, 0.03, 0.3), Vector3(0.0, 0.015, 0.0), sole)
			HouseProps.add_box(boot, "Foot", Vector3(0.1, 0.09, 0.24), Vector3(0.0, 0.075, -0.02), leather)
			HouseProps.add_box(boot, "Shaft", Vector3(0.1, 0.17, 0.11), Vector3(0.0, 0.18, -0.09), leather)


## Where the two of them slept: two bedrolls side by side in front of the first tent, their feet toward the fire (in the clearing's frame; +Z of the area
## runs from the heads to the feet). Juliana's is the one nearer the memory table, its bag thrown back as someone who got up in a hurry leaves it; Sophia's
## lies beside it, flat and empty. Nothing on them is used or solid: the player walks over them. `wake_spot()` is where Juliana wakes after the tower.
const BEDROLLS_AT: Vector3 = Vector3(-1.25, 0.0, -1.1)
const BEDROLLS_YAW: float = 32.0
const BEDROLL_SIZE: Vector2 = Vector2(0.6, 1.85)
const BEDROLL_APART: float = 0.37


func _build_bedrolls() -> void:
	sleeping_area = Node3D.new()
	sleeping_area.name = "Bedrolls"
	sleeping_area.position = BEDROLLS_AT
	sleeping_area.rotation_degrees = Vector3(0.0, BEDROLLS_YAW, 0.0)
	add_child(sleeping_area)
	var foam: StandardMaterial3D = HouseProps.material(Color(0.42, 0.24, 0.1), 0.95)
	var pillow: StandardMaterial3D = HouseProps.material(Color(0.5, 0.47, 0.4), 1.0)
	var bags: Array[StandardMaterial3D] = [HouseProps.material(Color(0.36, 0.09, 0.08), 0.9), HouseProps.material(Color(0.1, 0.2, 0.14), 0.9)]
	var linings: Array[StandardMaterial3D] = [HouseProps.material(Color(0.5, 0.4, 0.28), 1.0), HouseProps.material(Color(0.42, 0.4, 0.3), 1.0)]
	for i: int in 2:
		var roll: Node3D = Node3D.new()
		roll.name = "Sophia" if i == 0 else "Juliana"
		roll.position = Vector3((-1.0 if i == 0 else 1.0) * BEDROLL_APART, 0.0, 0.0)
		roll.rotation_degrees = Vector3(0.0, -3.0 if i == 0 else 4.0, 0.0)
		sleeping_area.add_child(roll)
		HouseProps.add_box(roll, "Mat", Vector3(BEDROLL_SIZE.x, 0.025, BEDROLL_SIZE.y), Vector3(0.0, 0.0125, 0.0), foam)
		HouseProps.add_box(roll, "Pillow", Vector3(0.36, 0.07, 0.2), Vector3(0.0, 0.06, -BEDROLL_SIZE.y * 0.5 + 0.16), pillow, Vector3(0.0, 6.0 - 14.0 * float(i), 0.0))
		if i == 0:
			# Sophia's: the bag lies flat and closed, as it was left.
			HouseProps.add_box(roll, "Bag", Vector3(0.56, 0.06, 1.35), Vector3(0.0, 0.055, 0.2), bags[i])
			HouseProps.add_box(roll, "BagHem", Vector3(0.56, 0.02, 0.12), Vector3(0.0, 0.09, -0.42), linings[i])
			_add_camera_bag(roll)
		else:
			# Juliana's: the lower half still lies on the mat, the upper half is thrown back over it, the lining up.
			HouseProps.add_box(roll, "Bag", Vector3(0.56, 0.05, 0.8), Vector3(0.0, 0.05, 0.48), bags[i])
			HouseProps.add_box(roll, "BagThrown", Vector3(0.56, 0.035, 0.62), Vector3(0.1, 0.095, 0.36), linings[i], Vector3(6.0, 19.0, -4.0))
			HouseProps.add_box(roll, "BagFold", Vector3(0.5, 0.06, 0.1), Vector3(0.03, 0.07, 0.08), bags[i], Vector3(0.0, 9.0, 0.0))
			_add_untidy(roll, pillow)
	# Each bedroll is folded on its own (not the two together), so that Sophia's can be taken away by itself (see `AlteredClearing`).
	for roll: Node in sleeping_area.get_children():
		_merge_by_material(roll as Node3D, [], false)


## Which of its three evenings the camp is in: `VISIT_A` the first clearing (the camp at A, before the forest loop), `VISIT_B` the altered camp (Sophia taken out of it, at B; until the tower's wake-up),
## `VISIT_RESTORED` the camp as it was, after the tower. The fire's wood (`CampLife`) and the log (`CampWaiting`) are each done ONCE in A and once in B, each saved under its own key (`done_key`): nothing
## done in A is done in B. The restored camp has no such keys: its fire and log are as they always were.
const VISIT_A: StringName = &"a"
const VISIT_B: StringName = &"b"
const VISIT_RESTORED: StringName = &"restored"


## The camp's evening now (see `VISIT_A`): the altered camp while it is applied (also a developer's preview of it), the restored one once the tower has been played, the first one otherwise.
func camp_visit() -> StringName:
	var altered: AlteredClearing = get_node_or_null("AlteredClearing") as AlteredClearing
	if altered != null and altered.is_applied:
		return VISIT_B

	for key: StringName in [&"fig_tower_cinematic_done", &"fig_tower_wake_done"]:
		if bool(SaveManager.get_state_value(&"puzzles", key, false)):
			return VISIT_RESTORED

	return VISIT_A


## The saved key (section `puzzles`) that says the camp's `what` (`&"wood"`: the plank thrown on the fire; `&"sat"`: the wait on the log) has been done in that evening: `fig_camp_a_wood_done`,
## `fig_camp_b_sat_done`... Empty for the restored camp (nothing there is done once).
static func done_key(visit: StringName, what: StringName) -> StringName:
	if visit != VISIT_A and visit != VISIT_B:
		return &""

	return StringName("fig_camp_%s_%s_done" % [visit, what])


## Whether the camp's `what` has been done in the evening it is in now (see `done_key`).
func is_done_now(what: StringName) -> bool:
	var key: StringName = done_key(camp_visit(), what)
	return key != &"" and bool(SaveManager.get_state_value(&"puzzles", key, false))


# ============================================================
# THE WAYS SHE IS WALKED IN THE CAMP (`CampWaiting`'s to the log, `CampLife`'s to the woodpile and the fire)
# ============================================================

## Her body for those walks: a sphere a little wider than she is (her capsule is 0.25 m across the middle) at knee height over the ground, so that the logs, the kettle on its stone, the gear and the
## fire's stones all stop it; the grid the way round them is looked for on, and how far round the straight line it may go.
const WAY_RADIUS: float = 0.27
const WAY_HEIGHT: float = 0.36
const WAY_CELL: float = 0.15
const WAY_MARGIN: float = 1.6

var _way_terrain: Terrain3D = null


## Whether the straight way from `from` to `to` (world; only x and z count) is clear for her body: `WAY_RADIUS` at `WAY_HEIGHT` over the ground (the terrain's own height under each point) every
## `WAY_CELL`, `exclude` (her own body) left out, and outside the `avoid` circles (Vector3(x, z, radius), world: things with no collision she should not walk through, such as the woodpile). The first
## `skip_start` metres are not looked at (she may stand close to something already).
func way_free(from: Vector3, to: Vector3, exclude: Array[RID] = [], avoid: Array = [], skip_start: float = 0.2) -> bool:
	var length: float = Vector2(to.x - from.x, to.z - from.z).length()
	var steps: int = maxi(int(ceil(length / WAY_CELL)), 1)
	var query: PhysicsShapeQueryParameters3D = _way_query(exclude)
	for i: int in steps + 1:
		var u: float = float(i) / float(steps)
		if length * u < skip_start:
			continue
		if not _way_open(from.lerp(to, u), query, avoid):
			return false

	return true


## A way for her body from `from` to `to` round whatever stands between (see `way_free`): the points to walk to in turn, the last one `to` itself; the straight way when it is clear. Looked for on a
## grid of `WAY_CELL` within `WAY_MARGIN` of the straight line (A*), then pulled straight (each point the farthest one the last can see). Empty when there is none.
func find_way(from: Vector3, to: Vector3, exclude: Array[RID] = [], avoid: Array = []) -> Array[Vector3]:
	var way: Array[Vector3] = []
	if way_free(from, to, exclude, avoid):
		way.append(to)
		return way

	var low: Vector2 = Vector2(minf(from.x, to.x), minf(from.z, to.z)) - Vector2.ONE * WAY_MARGIN
	var columns: int = int(ceil((maxf(from.x, to.x) + WAY_MARGIN - low.x) / WAY_CELL)) + 1
	var rows: int = int(ceil((maxf(from.z, to.z) + WAY_MARGIN - low.y) / WAY_CELL)) + 1
	var cell_of: Callable = func(p: Vector3) -> Vector2i: return Vector2i(clampi(roundi((p.x - low.x) / WAY_CELL), 0, columns - 1), clampi(roundi((p.z - low.y) / WAY_CELL), 0, rows - 1))
	var at_cell: Callable = func(c: Vector2i) -> Vector3: return Vector3(low.x + float(c.x) * WAY_CELL, from.y, low.y + float(c.y) * WAY_CELL)
	var start: Vector2i = cell_of.call(from)
	var goal: Vector2i = cell_of.call(to)
	var query: PhysicsShapeQueryParameters3D = _way_query(exclude)
	var open_cells: Dictionary = {}
	var came: Dictionary = {}
	var cost: Dictionary = {start: 0.0}
	# A small binary heap of [estimate, cell].
	var closed: Dictionary = {}
	var heap: Array = [[start.distance_to(goal) * WAY_CELL, start]]
	var found: bool = false
	while not heap.is_empty():
		var top: Array = _heap_pop(heap)
		var cell: Vector2i = top[1]
		if closed.has(cell):
			continue
		closed[cell] = true
		if cell == goal:
			found = true
			break
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var next: Vector2i = cell + step
			if next.x < 0 or next.y < 0 or next.x >= columns or next.y >= rows:
				continue
			if not open_cells.has(next):
				open_cells[next] = next == goal or _way_open(at_cell.call(next), query, avoid)
			if not bool(open_cells[next]):
				continue
			var through: float = float(cost[cell]) + Vector2(step).length() * WAY_CELL
			if through < float(cost.get(next, INF)):
				cost[next] = through
				came[next] = cell
				_heap_push(heap, [through + Vector2(next).distance_to(Vector2(goal)) * WAY_CELL, next])
	if not found:
		return way

	var cells: Array[Vector3] = []
	var walk_back: Vector2i = goal
	while walk_back != start:
		cells.push_front(at_cell.call(walk_back))
		walk_back = came[walk_back]
	if cells.is_empty():
		way.append(to)
		return way

	cells[cells.size() - 1] = Vector3(to.x, from.y, to.z)
	# Pulled straight: from where she is, on to the farthest point of the path that can be walked to in a straight line, and so on.
	var anchor: Vector3 = from
	var i: int = 0
	while i < cells.size():
		var farthest: int = i
		for j: int in range(i + 1, cells.size()):
			if not way_free(anchor, cells[j], exclude, avoid, 0.0):
				break
			farthest = j
		way.append(cells[farthest])
		anchor = cells[farthest]
		i = farthest + 1
	way[way.size() - 1] = to
	return way


## The length of a way walked from `from` through `points` (flat).
static func way_length(from: Vector3, points: Array[Vector3]) -> float:
	var length: float = 0.0
	var at: Vector3 = from
	for point: Vector3 in points:
		length += Vector2(point.x - at.x, point.z - at.z).length()
		at = point
	return length


## The ground's height at `point` (the terrain's; where there is none, the camp's own).
func ground_height(point: Vector3) -> float:
	if _way_terrain == null or not is_instance_valid(_way_terrain):
		_way_terrain = null
		var node: Node = get_parent()
		while node != null and _way_terrain == null:
			for child: Node in node.get_children():
				if child is Terrain3D:
					_way_terrain = child as Terrain3D
					break
			node = node.get_parent()
	if _way_terrain != null and _way_terrain.data != null:
		var h: float = _way_terrain.data.get_height(point)
		if not is_nan(h):
			return h

	return global_position.y


func _way_query(exclude: Array[RID]) -> PhysicsShapeQueryParameters3D:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = WAY_RADIUS
	query.shape = sphere
	query.exclude = exclude
	return query


func _way_open(point: Vector3, query: PhysicsShapeQueryParameters3D, avoid: Array) -> bool:
	for circle: Variant in avoid:
		var c: Vector3 = circle as Vector3
		if Vector2(point.x - c.x, point.z - c.y).length() < c.z:
			return false
	query.transform = Transform3D(Basis.IDENTITY, Vector3(point.x, ground_height(point) + WAY_HEIGHT, point.z))
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


static func _heap_push(heap: Array, item: Array) -> void:
	heap.append(item)
	var i: int = heap.size() - 1
	while i > 0:
		@warning_ignore("integer_division")
		var parent: int = (i - 1) / 2
		if float(heap[parent][0]) <= float(item[0]):
			break
		heap[i] = heap[parent]
		i = parent
	heap[i] = item


static func _heap_pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return top
	var i: int = 0
	var size: int = heap.size()
	while true:
		var child: int = i * 2 + 1
		if child >= size:
			break
		if child + 1 < size and float(heap[child + 1][0]) < float(heap[child][0]):
			child += 1
		if float(heap[child][0]) >= float(last[0]):
			break
		heap[i] = heap[child]
		i = child
	heap[i] = last
	return top


## The optional things to do in the camp and the one change in it (see `CampLife`, `CampWaiting`); built here, after the dressing, so that the clearing's scene needs nothing for them.
func _add_camp_life() -> void:
	if Engine.is_editor_hint():
		return

	var life: CampLife = CampLife.new()
	life.name = "CampLife"
	add_child(life)
	var waiting: CampWaiting = CampWaiting.new()
	waiting.name = "CampWaiting"
	add_child(waiting)
	var way: EastExitPath = EastExitPath.new()
	way.name = "EastExit"
	# The worn way out and its cleared plants are in the terrain at both camp sites (`tools/build_two_clearings.gd`): only the fire's glows are made here.
	way.wear_ground = false
	way.clear_plants = false
	add_child(way)
	# The clearing after the forest loop: Sophia taken out of the camp (see `AlteredClearing`; on load from the saved flags).
	var altered: AlteredClearing = AlteredClearing.new()
	altered.name = "AlteredClearing"
	add_child(altered)
	# Someone behind the tent while she sits there (only the altered camp at B, once each time she sits until she finds it in the beam; see `ClearingWatcher`).
	var watcher: ClearingWatcher = ClearingWatcher.new()
	watcher.name = "ClearingWatcher"
	add_child(watcher)


## What Sophia left on her bag: her camera bag, flap open and empty (a dark inside, no camera), its strap fallen over the edge of the mat.
func _add_camera_bag(roll: Node3D) -> void:
	var leather: StandardMaterial3D = HouseProps.material(Color(0.2, 0.13, 0.08), 0.8)
	var inside: StandardMaterial3D = HouseProps.material(Color(0.03, 0.03, 0.03), 1.0)
	var bag: Node3D = Node3D.new()
	bag.name = "CameraBag"
	bag.position = Vector3(0.02, 0.085, 0.02)
	bag.rotation_degrees = Vector3(0.0, 24.0, 0.0)
	roll.add_child(bag)
	HouseProps.add_box(bag, "Body", Vector3(0.22, 0.1, 0.13), Vector3.ZERO, leather)
	HouseProps.add_box(bag, "Hollow", Vector3(0.18, 0.004, 0.09), Vector3(0.0, 0.051, 0.0), inside)
	HouseProps.add_box(bag, "Flap", Vector3(0.22, 0.012, 0.12), Vector3(0.0, 0.085, -0.11), leather, Vector3(-62.0, 0.0, 0.0))
	HouseProps.add_box(bag, "Strap", Vector3(0.025, 0.008, 0.5), Vector3(0.14, -0.045, 0.31), leather, Vector3(0.0, 14.0, 0.0))
	HouseProps.add_box(bag, "StrapDrop", Vector3(0.025, 0.008, 0.3), Vector3(0.2, -0.1, 0.57), leather, Vector3(70.0, 14.0, 0.0))


## What Juliana left: a sweater dropped by the pillow and a boot tipped over at the foot of her mat.
func _add_untidy(roll: Node3D, _pillow: StandardMaterial3D) -> void:
	var wool: StandardMaterial3D = HouseProps.material(Color(0.22, 0.24, 0.3), 1.0)
	var leather: StandardMaterial3D = HouseProps.material(Color(0.14, 0.1, 0.07), 0.8)
	HouseProps.add_box(roll, "Sweater", Vector3(0.3, 0.05, 0.22), Vector3(-0.1, 0.075, -0.52), wool, Vector3(0.0, -18.0, 3.0))
	HouseProps.add_box(roll, "SweaterSleeve", Vector3(0.12, 0.04, 0.26), Vector3(0.12, 0.07, -0.4), wool, Vector3(0.0, 32.0, -4.0))
	HouseProps.add_box(roll, "BootSole", Vector3(0.1, 0.05, 0.27), Vector3(-0.3, 0.045, 1.0), leather, Vector3(0.0, 14.0, 78.0))
	HouseProps.add_box(roll, "BootShaft", Vector3(0.1, 0.16, 0.1), Vector3(-0.3, 0.07, 0.9), leather, Vector3(0.0, 14.0, 78.0))


## Where Juliana wakes (in the clearing's frame): on her own bedroll, and the way she looks as she comes to (toward the memory table).
static func wake_spot() -> Vector3:
	return BEDROLLS_AT + Basis(Vector3.UP, deg_to_rad(BEDROLLS_YAW)) * Vector3(BEDROLL_APART, 0.0, 0.1)


## Where the cup stands on Table B (beside the thermos) and where it is found (on the ground by Sophia's empty log, on the side of the fire; upright, as if set down), in the clearing's frame.
const CUP_ON_TABLE: Vector3 = Vector3(-0.28, 0.0, 0.1)
const CUP_ON_GROUND: Vector3 = Vector3(-0.3, 0.0, -0.42)
const CUP_RADIUS: float = 0.043
const CUP_HEIGHT: float = 0.09
const KEY_CUP_MOVED: StringName = &"fig_camp_cup_moved"


func _cup_table_local() -> Vector3:
	return TABLE_POSITION + Basis(Vector3.UP, deg_to_rad(TABLE_YAW)) * (CUP_ON_TABLE + Vector3(0.0, TABLE_TOP_Y + CUP_HEIGHT * 0.5 + 0.001, 0.0))


func _cup_ground_local() -> Vector3:
	return SEAT_POSITIONS[2] + Basis(Vector3.UP, deg_to_rad(SEAT_YAWS[2])) * CUP_ON_GROUND + Vector3(0.0, CUP_HEIGHT * 0.5, 0.0)


## An ordinary enamel cup like the one on Table A (same colour and size), with a handle, standing on Table B by the thermos; in a game that already saw it moved it is on the ground (unless the log table is cleared).
func _build_cup() -> void:
	cup = Node3D.new()
	cup.name = "Cup"
	var enamel: StandardMaterial3D = HouseProps.material(Color(0.7, 0.75, 0.78), 0.35, 0.2)
	HouseProps.add_cylinder(cup, "Body", CUP_RADIUS, CUP_HEIGHT, Vector3.ZERO, enamel)
	HouseProps.add_ring(cup, "Handle", 0.018, 0.026, Vector3(CUP_RADIUS + 0.012, 0.0, 0.0), enamel)
	HouseProps.add_cylinder(cup, "Rim", CUP_RADIUS * 0.82, 0.004, Vector3(0.0, CUP_HEIGHT * 0.5 - 0.004, 0.0), HouseProps.material(Color(0.07, 0.05, 0.04), 0.9))
	cup.rotation_degrees = Vector3(0.0, 118.0, 0.0)
	add_child(cup)
	cup_moved = not Engine.is_editor_hint() and bool(SaveManager.get_state_value(&"puzzles", KEY_CUP_MOVED, false)) and not log_table_cleared
	cup.position = _cup_ground_local() if cup_moved else _cup_table_local()


func cup_table_position() -> Vector3:
	return to_global(_cup_table_local())


func cup_seat_position() -> Vector3:
	return to_global(_cup_ground_local())


## The cup is on the ground by Sophia's empty log, upright (called once, at a moment nobody looks).
func move_cup_to_seat() -> void:
	if cup == null or not is_instance_valid(cup) or cup_moved:
		return

	cup_moved = true
	cup.position = _cup_ground_local()
	cup.rotation_degrees = Vector3(0.0, 31.0, 0.0)


## A hurricane lantern on the memory table (the table with the recorder and the album), lit: a glass with a flame in it and a warm light of its own, so
## that the table can be seen from the trail like the fire can. It stays lit when the fire goes out at the end of the memory.
func _build_camp_lantern() -> void:
	var table: Node3D = get_parent().get_node_or_null("Scenery/CampTable") as Node3D if get_parent() != null else null
	if table == null:
		return

	var iron: StandardMaterial3D = HouseProps.material(Color(0.08, 0.08, 0.09), 0.5, 0.6)
	lantern = Node3D.new()
	lantern.name = "CampLantern"
	lantern.position = LANTERN_ON_MEMORY_TABLE
	table.add_child(lantern)
	HouseProps.add_cylinder(lantern, "Base", 0.058, 0.02, Vector3(0.0, 0.01, 0.0), iron)
	HouseProps.add_cylinder(lantern, "Fuel", 0.04, 0.03, Vector3(0.0, 0.035, 0.0), HouseProps.material(Color(0.55, 0.5, 0.35), 0.5, 0.6))
	var glass: StandardMaterial3D = HouseProps.material(Color(1.0, 0.8, 0.5), 0.3)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.68, 0.32)
	glass.emission_energy_multiplier = LANTERN_GLASS_GLOW
	lantern_glass_material = glass
	HouseProps.add_cylinder(lantern, "Glass", 0.046, 0.13, Vector3(0.0, 0.115, 0.0), glass)
	for rib: int in 4:
		var around: float = deg_to_rad(45.0 + 90.0 * float(rib))
		HouseProps.add_cylinder(lantern, "Rib", 0.004, 0.14, Vector3(sin(around) * 0.049, 0.115, cos(around) * 0.049), iron)

	HouseProps.add_cylinder(lantern, "Top", 0.062, 0.022, Vector3(0.0, 0.192, 0.0), iron)
	HouseProps.add_cylinder(lantern, "Chimney", 0.02, 0.035, Vector3(0.0, 0.22, 0.0), iron)
	HouseProps.add_ring(lantern, "Bail", 0.052, 0.058, Vector3(0.0, 0.225, 0.0), iron)
	var flame: StandardMaterial3D = HouseProps.material(Color(1.0, 0.95, 0.7), 0.3)
	flame.emission_enabled = true
	flame.emission = Color(1.0, 0.85, 0.5)
	flame.emission_energy_multiplier = 4.0
	lantern_flame = HouseProps.add_cylinder(lantern, "Flame", 0.01, 0.045, Vector3(0.0, 0.09, 0.0), flame)

	lantern_light = OmniLight3D.new()
	lantern_light.name = "Light"
	lantern_light.position = Vector3(0.0, 0.12, 0.0)
	lantern_light.light_color = Color(1.0, 0.7, 0.4)
	lantern_light.light_energy = LANTERN_LIGHT_ENERGY
	lantern_light.light_specular = 0.25
	lantern_light.omni_range = LANTERN_LIGHT_RANGE
	lantern_light.omni_attenuation = 1.3
	lantern_light.shadow_enabled = false
	lantern.add_child(lantern_light)
	_merge_by_material(lantern, [&"Glass", &"Flame"], false)


## Puts every light of the camp that is not the fire out at once (the fire does it itself): the lantern (its light, glass and flame), They stay out. (The camp's own ending no longer calls it: only the fire goes out there.)
func put_out_lights() -> void:
	lights_out = true
	lantern_level = 0.0
	if lantern_light != null:
		lantern_light.visible = false

	if lantern_glass_material != null:
		lantern_glass_material.emission_energy_multiplier = 0.0

	if lantern_flame != null:
		lantern_flame.visible = false



## The lantern gives `level` of its light (its glass and flame with it): 1 as it burns, 0 out (the light itself is not put out: `put_out_lights` does).
func set_lantern_level(level: float) -> void:
	lantern_level = clampf(level, 0.0, 1.0)
	if lights_out:
		return

	if lantern_glass_material != null:
		lantern_glass_material.emission_energy_multiplier = LANTERN_GLASS_GLOW * lantern_level
	if lantern_flame != null and lantern_flame.material_override is StandardMaterial3D:
		(lantern_flame.material_override as StandardMaterial3D).emission_energy_multiplier = 4.0 * lantern_level


## Table B, the log table by the fire, is cleared of what stood on it (the thermos and the J & S lockbox, which only matter until the album is
## solved: the photograph in the box is in the album by then): they are freed with their interaction and collision, their scenes and items stay
## as they are. Called by the sequence while the camera is on Table A, and on a game loaded after it.
func clear_log_table() -> void:
	log_table_cleared = true
	for prop: Node3D in [thermos, lockbox]:
		if prop != null and is_instance_valid(prop):
			prop.visible = false
			prop.process_mode = Node.PROCESS_MODE_DISABLED
			prop.queue_free()
	thermos = null
	lockbox = null
	# The cup goes with them, wherever it stands (the finale is as it always was).
	if cup != null and is_instance_valid(cup):
		cup.queue_free()
	cup = null


## The lantern's light wavers a little (a flame, not a bulb).
func _process(_delta: float) -> void:
	if lantern_light == null or lights_out or Engine.is_editor_hint():
		return

	var t: float = Time.get_ticks_msec() / 1000.0 * 6.5 + 1.3
	var wobble: float = 0.55 * sin(t) + 0.3 * sin(t * 2.4 + 0.8) + 0.15 * sin(t * 5.7)
	lantern_light.light_energy = LANTERN_LIGHT_ENERGY * (1.0 + 0.07 * wobble) * lantern_level


# ============================================================
# HELPERS
# ============================================================

## A cylinder from `from_point` to `to_point`.
static func _add_beam(parent: Node3D, node_name: String, from_point: Vector3, to_point: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var beam: MeshInstance3D = HouseProps.add_cylinder(parent, node_name, radius, from_point.distance_to(to_point), (from_point + to_point) * 0.5, mat)
	beam.basis = Basis(Quaternion(Vector3.UP, (to_point - from_point).normalized()))
	return beam


# ============================================================
# THE MEMORY TABLE
# ============================================================

## Shows `MEMORY_TABLE_SCENE` on the scene's memory table in place of its box top and legs (kept, hidden). The nodes and the table's place are untouched.
func _swap_memory_table() -> void:
	var parent: Node = get_parent()
	var table: Node3D = parent.get_node_or_null("Scenery/CampTable") as Node3D if parent != null else null
	if table == null or table.get_node_or_null("DarkTable") != null:
		return

	for part: String in ["TableTop", "LegA", "LegB", "LegC", "LegD"]:
		var node: Node3D = table.get_node_or_null(part) as Node3D
		if node != null:
			node.visible = false

	var model: Node3D = _place_model(table, MEMORY_TABLE_SCENE, "DarkTable", MEMORY_TABLE_BOX, MEMORY_TABLE_SIZE, Vector3.ZERO, 90.0)
	model.set_meta(&"memory_table_model", true)
	var shape_node: CollisionShape3D = table.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node != null and shape_node.shape is BoxShape3D:
		var box: BoxShape3D = (shape_node.shape as BoxShape3D).duplicate() as BoxShape3D
		box.size = MEMORY_TABLE_SIZE
		shape_node.shape = box
