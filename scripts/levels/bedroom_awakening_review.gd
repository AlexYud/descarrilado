extends Node3D

## Review scene for Juliana's awakening in her bedroom (phase 3 of the demo ending): the real house scene (`chapter_01_juliana_house.tscn`),
## the real player and the real `BedroomAwakening`, on the grey, foggy morning of the house's own review. Open
## `chapter_01_bedroom_awakening_review.tscn` and run it (F6). No save is opened, read or written and no setting is changed (the picture
## filter key only hides it here).
##
## As in the house's review (`juliana_house_review.gd`), the real town (`TownBlockout`, seed 1990, built at start, about 7 s) is outside the
## window with its own blockout of the house hidden and its ground cut out under the house (here its collider as well: the player stands in
## the bedroom); the awakening starts once it is built.
##
## Keys: Backspace plays it again from the black; 1-5 go to the five stages and hold there (the ceiling, turned to the room, the window and
## the foot of the bed, halfway up, seated: 5 hands over to her own view); P holds / lets the clock run; , and . step it back and on 0.1 s;
## Y slow motion (a quarter); G the game's picture filter on/off; O the town shown/hidden; L the lamps; K prints the camera and the draw
## calls; H hides this help. The game's own keys are hers (seated: the mouse looks, a movement key stands her up).
## `-- shots=<folder>` renders the five stages (with and without the picture filter), the lids half open and her standing, prints the
## camera of each, and quits.

const STAGE_NAMES: Array[String] = [
	"1 The ceiling",
	"2 Turned to the room",
	"3 The window and the foot of the bed",
	"4 Halfway up",
	"5 Seated on the edge of the bed",
]
const STEP_SECONDS: float = 0.1

@export var show_town: bool = true

@onready var house: Node3D = $JulianaHouse
@onready var player: CharacterBody3D = $Player
@onready var awakening: BedroomAwakening = $BedroomAwakening
@onready var help: Label = $Overlay/Help
@onready var cover: ColorRect = $Overlay/Cover

var town: TownBlockout = null
var stage: int = 0
var _lamps_on: bool = false
var _ready_to_play: bool = false


func _ready() -> void:
	house.transform = JulianaHouseBuilder.town_transform()
	# Until it begins, the player stands where she will stand up, behind the black.
	player.global_position = (house.get_node("Markers/StandUp") as Node3D).global_position - Vector3(0.0, 0.7167, -0.014)
	cover.visible = true
	help.text = "Building the town..."
	await get_tree().process_frame
	await get_tree().process_frame
	if show_town:
		_build_town()
	cover.visible = false
	_ready_to_play = true
	replay()

	var shots: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			shots = arg.trim_prefix("shots=")
	if not shots.is_empty():
		await _take_shots(shots)
		get_tree().quit(0)


func replay() -> void:
	awakening.abort()
	awakening.paused = false
	awakening.time_scale = 1.0
	stage = 0
	awakening.begin()


## Goes to a stage of the shot and holds there (5: lets it run into the hand-over).
func go_to_stage(index: int) -> void:
	if awakening.phase != BedroomAwakening.Phase.LYING:
		replay()
	stage = index
	awakening.seek(stage_time(index))
	awakening.paused = index < STAGE_NAMES.size()


## When a stage is, on the awakening's clock: the middle of the ceiling's hold, then the ends of the turn, of the drift to the window, the
## pause halfway up and the hand-over.
func stage_time(index: int) -> float:
	match index:
		1:
			return (awakening.black_seconds + awakening.eyes_open_seconds + awakening.ceiling_until) * 0.5
		2:
			return awakening.turn_until
		3:
			return awakening.window_until
		4:
			return awakening.pause_at
		_:
			return awakening.handoff_at


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_to_play or not (event is InputEventKey) or not event.pressed or event.echo:
		return

	var key: Key = (event as InputEventKey).physical_keycode
	if key >= KEY_1 and key <= KEY_5:
		go_to_stage(int(key - KEY_1) + 1)
	elif key == KEY_BACKSPACE:
		replay()
	elif key == KEY_P:
		awakening.paused = not awakening.paused
	elif key == KEY_COMMA or key == KEY_PERIOD:
		awakening.paused = true
		awakening.seek(awakening.clock + (STEP_SECONDS if key == KEY_PERIOD else -STEP_SECONDS))
	elif key == KEY_Y:
		awakening.time_scale = 0.25 if awakening.time_scale > 0.5 else 1.0
	elif key == KEY_G:
		var filter: CanvasLayer = get_node_or_null("/root/DreamFilter") as CanvasLayer
		if filter != null:
			filter.visible = not filter.visible
	elif key == KEY_O and town != null:
		town.visible = not town.visible
	elif key == KEY_L:
		set_lamps(not _lamps_on)
	elif key == KEY_K:
		print(camera_report())
		print(draw_report())
	elif key == KEY_H:
		help.visible = not help.visible


func _process(_delta: float) -> void:
	if not _ready_to_play or not help.visible:
		return

	help.text = "\n".join(PackedStringArray([
		"Juliana wakes (review)   %s   %.2f s%s%s   %s" % [
			BedroomAwakening.Phase.keys()[awakening.phase], awakening.clock,
			"   held" if awakening.paused else "", "   slow" if awakening.time_scale < 0.5 else "",
			STAGE_NAMES[stage - 1] if stage > 0 else ""],
		camera_report(),
		"Backspace again   1-5 stages   P hold   , . step   Y slow   G filter   O town   L lamps   K print   H help",
	]))


## The shown camera: where its eye is in the house, its turn (heading, pitch, roll against the room's verticals) and its field of view.
func camera_report() -> String:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return "no camera"

	var local: Transform3D = house.global_transform.affine_inverse() * camera.global_transform
	var forward: Vector3 = -local.basis.z
	var heading: float = rad_to_deg(atan2(forward.x, forward.z))
	var pitch: float = rad_to_deg(asin(clampf(forward.y, -1.0, 1.0)))
	return "%s   eye %s (house)   heading %.1f   pitch %.1f   roll %.1f   fov %.1f" % [
		camera.name, _vector_text(local.origin), heading, pitch, BedroomAwakening.roll_degrees(local.basis), camera.fov]


func draw_report() -> String:
	var viewport: Viewport = get_viewport()
	return "%d draw calls (%d in the shadows), %d objects, %d primitives, %.2f ms GPU" % [
		viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			+ viewport.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		viewport.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME),
		viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		RenderingServer.viewport_get_measured_render_time_gpu(viewport.get_viewport_rid()),
	]


## For judging the room lit at night only: the pendant and the bedside lamp.
func set_lamps(on: bool) -> void:
	_lamps_on = on
	for light_name: String in ["CeilingLampLight", "BedsideLampLight"]:
		(house.get_node("Lighting/" + light_name) as Light3D).visible = on


func _vector_text(v: Vector3) -> String:
	return "(%.3f, %.3f, %.3f)" % [v.x, v.y, v.z]


# ============================================================
# THE TOWN (as in the house's review)
# ============================================================

func _build_town() -> void:
	town = TownBlockout.new()
	town.name = "Town"
	town.build_environment = false
	town.build_street_lamps = false
	town.build_scenery = false
	add_child(town)
	var info: Dictionary = town.landmarks.get("JulianasHouse", {})
	if info.is_empty():
		push_warning("BedroomAwakeningReview: the town has no JulianasHouse landmark")
		return

	var town_house: Node3D = info["node"]
	town_house.visible = false
	var body: CSGShape3D = town_house.get_node_or_null("Body") as CSGShape3D
	if body != null:
		body.use_collision = false
	_cut_ground_under_house()


## Takes out of the town's ground mesh every triangle that touches the house's footprint (review only: the hill behind the house would come
## up through the back half of the bedroom; joining the house to the town is a later phase).
func _cut_ground_under_house() -> void:
	var ground: MeshInstance3D = town.find_child("Ground", true, false) as MeshInstance3D
	if ground == null or ground.mesh == null:
		return

	var arrays: Array = ground.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var to_house: Transform3D = house.global_transform.affine_inverse() * ground.global_transform
	var half: Vector2 = Vector2(JulianaHouseBuilder.HOUSE_WIDTH, JulianaHouseBuilder.HOUSE_DEPTH) * 0.5 + Vector2(0.05, 0.05)
	var kept: PackedInt32Array = PackedInt32Array()
	for t: int in range(0, indices.size(), 3):
		var a: Vector3 = to_house * vertices[indices[t]]
		var b: Vector3 = to_house * vertices[indices[t + 1]]
		var c: Vector3 = to_house * vertices[indices[t + 2]]
		var touches: bool = false
		for p: Vector3 in [a, b, c, (a + b + c) / 3.0, (a + b) * 0.5, (b + c) * 0.5, (c + a) * 0.5]:
			if absf(p.x) < half.x and absf(p.z) < half.y:
				touches = true
				break
		if not touches:
			kept.append(indices[t])
			kept.append(indices[t + 1])
			kept.append(indices[t + 2])
	arrays[Mesh.ARRAY_INDEX] = kept
	var cut: ArrayMesh = ArrayMesh.new()
	cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ground.mesh = cut
	# Its collider too (a trimesh of the whole ground, `TownBlockout._solid_mesh`): the player stands in the bedroom here, and the hill's
	# collider would hold her up through the floor.
	var collider: CollisionShape3D = ground.get_node_or_null("Body/CollisionShape3D") as CollisionShape3D
	if collider == null:
		var shapes: Array[Node] = ground.find_children("*", "CollisionShape3D", true, false)
		collider = shapes[0] as CollisionShape3D if not shapes.is_empty() else null
	if collider != null:
		var shape: ConcavePolygonShape3D = cut.create_trimesh_shape()
		shape.backface_collision = true
		collider.shape = shape


# ============================================================
# SHOTS
# ============================================================

func _take_shots(folder: String) -> void:
	help.visible = false
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var filter: CanvasLayer = get_node_or_null("/root/DreamFilter") as CanvasLayer
	var filter_was: bool = filter.visible if filter != null else false

	# The lids half open (the first droop).
	replay()
	awakening.seek(3.6)
	awakening.paused = true
	await _settle(30)
	print("REVIEW_SHOT lids %.2f s: black %.2f   %s" % [awakening.clock, awakening.black_rect().color.a, camera_report()])
	_save(folder + "/awakening_0_lids.png")

	for index: int in range(1, STAGE_NAMES.size() + 1):
		go_to_stage(index)
		await _settle(45 if index < STAGE_NAMES.size() else 75)
		print("REVIEW_SHOT %s (%s, %.2f s): %s   %s" % [STAGE_NAMES[index - 1], BedroomAwakening.Phase.keys()[awakening.phase], awakening.clock, camera_report(), draw_report()])
		_save("%s/awakening_%d.png" % [folder, index])
		if filter != null:
			filter.visible = false
			await _settle(6)
			_save("%s/awakening_%d_plain.png" % [folder, index])
			filter.visible = filter_was

	# A movement key once her own view has settled: she stands up.
	await get_tree().create_timer(awakening.input_grace_seconds + 0.2).timeout
	Input.action_press(&"up")
	await _settle(3)
	Input.action_release(&"up")
	await get_tree().create_timer(BedroomAwakening.STAND_SECONDS + 0.4).timeout
	print("REVIEW_SHOT 6 Standing (%s): %s" % [BedroomAwakening.Phase.keys()[awakening.phase], camera_report()])
	_save(folder + "/awakening_6_standing.png")
	help.visible = true


func _settle(frames: int) -> void:
	for frame: int in frames:
		await get_tree().process_frame


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
