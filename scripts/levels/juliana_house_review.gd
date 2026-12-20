extends Node3D

## Review scene for Juliana's house (phase 2 of the demo ending): her bedroom on a grey, foggy morning, seen from where the waking scene
## will put the camera. Open `chapter_01_juliana_house_review.tscn` and run it (F6); no save is read or written, no player is spawned.
##
## The house (`chapter_01_juliana_house.tscn`) stands where the town has it, and the real town (`TownBlockout`, seed 1990, built here at
## start: about 7 s, 12 s with `town_scenery`) is outside the window. Only here, for the review, the town's own blockout of the house (a
## solid red box) is hidden and its ground is cut out under the house: the hill behind it rises 1-2.7 m over the sidewalk and would
## otherwise come up through the back half of the bedroom (the town itself is not changed; joining the house to the town is a later phase).
##
## Keys: 1-5 the five views (the doorway, the waking camera at the ceiling, turned to the room, down the bed to the window, sitting on the
## edge of the bed); F a free camera (hold the right mouse button to look, WASD, Q/E down/up, Shift faster); L the lamps on/off (they
## start off); G the game's picture filter on/off (not saved); T the town shown/hidden; P prints the draw calls; H hides this help.
## `-- shots=<folder>` renders the five views (with and without the picture filter) and their draw calls, then quits.

const VIEW_NAMES: Array[String] = [
	"1 Doorway, standing",
	"2 Waking: the ceiling",
	"3 Waking: head turned to the room",
	"4 Waking: down the bed to the window",
	"5 Sitting on the edge of the bed",
]
const FREE_SPEED: float = 1.2
const LOOK_SENSITIVITY: float = 0.0025

@export var show_town: bool = true
@export var town_scenery: bool = false
@export var start_view: int = 1

@onready var house: Node3D = $JulianaHouse
@onready var camera: Camera3D = $ReviewCamera
@onready var help: Label = $Overlay/Help

var town: TownBlockout = null
var view: int = 1
var free_camera: bool = false
var _yaw: float = 0.0
var _pitch: float = 0.0
var _lamps_on: bool = false


func _ready() -> void:
	house.transform = JulianaHouseBuilder.town_transform()
	camera.current = true
	_apply_view(clampi(start_view, 1, VIEW_NAMES.size()))
	_update_help("Building the town...")
	await get_tree().process_frame
	await get_tree().process_frame
	if show_town:
		_build_town()
	_update_help()

	var shots: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			shots = arg.trim_prefix("shots=")
	if not shots.is_empty():
		await _take_shots(shots)
		get_tree().quit(0)


func _build_town() -> void:
	var started: int = Time.get_ticks_msec()
	town = TownBlockout.new()
	town.name = "Town"
	town.build_environment = false
	town.build_street_lamps = false
	town.build_scenery = town_scenery
	add_child(town)
	var info: Dictionary = town.landmarks.get("JulianasHouse", {})
	if info.is_empty():
		push_warning("JulianaHouseReview: the town has no JulianasHouse landmark")
		return

	var town_house: Node3D = info["node"]
	var off: float = (info["base"] as Vector3).distance_to(JulianaHouseBuilder.TOWN_POSITION)
	var turn: float = absf(rad_to_deg(float(info["theta"])) - JulianaHouseBuilder.TOWN_YAW_DEGREES)
	print("JulianaHouseReview: town built in %d ms; the town's house is %.4f m and %.3f degrees from this scene's" % [Time.get_ticks_msec() - started, off, turn])
	town_house.visible = false
	var body: CSGShape3D = town_house.get_node_or_null("Body") as CSGShape3D
	if body != null:
		body.use_collision = false
	_cut_ground_under_house()


## Takes out of the town's ground mesh every triangle that touches the house's footprint (review only; see the class's notes).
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
	var removed: int = 0
	for t: int in range(0, indices.size(), 3):
		var a: Vector3 = to_house * vertices[indices[t]]
		var b: Vector3 = to_house * vertices[indices[t + 1]]
		var c: Vector3 = to_house * vertices[indices[t + 2]]
		var touches: bool = false
		for p: Vector3 in [a, b, c, (a + b + c) / 3.0, (a + b) * 0.5, (b + c) * 0.5, (c + a) * 0.5]:
			if absf(p.x) < half.x and absf(p.z) < half.y:
				touches = true
				break
		if touches:
			removed += 1
			continue
		kept.append(indices[t])
		kept.append(indices[t + 1])
		kept.append(indices[t + 2])
	arrays[Mesh.ARRAY_INDEX] = kept
	var cut: ArrayMesh = ArrayMesh.new()
	cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ground.mesh = cut
	print("JulianaHouseReview: %d ground triangles taken out under the house" % removed)


func _apply_view(index: int) -> void:
	view = index
	free_camera = false
	var local: Transform3D = view_transform(index)
	camera.global_transform = house.global_transform * local
	var forward: Vector3 = -camera.global_transform.basis.z
	_yaw = atan2(-forward.x, -forward.z)
	_pitch = asin(clampf(forward.y, -1.0, 1.0))
	_update_help()


## The house-local camera of a view (its -Z the view), from the house's markers.
func view_transform(index: int) -> Transform3D:
	var markers: Node3D = house.get_node("Markers")
	var wake: Vector3 = (markers.get_node("BedWake") as Node3D).position
	match index:
		1:
			return (markers.get_node("DoorwayEye") as Node3D).transform
		2:
			return (markers.get_node("BedWake") as Node3D).transform
		3:
			# Lying on her back, the head turned on the pillow towards the room: the view rolls about 20 degrees with the head.
			return Transform3D(Basis.looking_at(Vector3(-1.0, 0.16, 0.22).normalized(), Vector3(0.0, 0.94, -0.34).normalized()), wake)
		4:
			# The head lifted a little off the pillow, looking down the bed to the window.
			var eye: Vector3 = wake + Vector3(0.0, 0.05, 0.03)
			var target: Vector3 = Vector3(JulianaHouseBuilder.BEDROOM_WINDOW_X, JulianaHouseBuilder.WINDOW_CENTRE_Y - 0.15, JulianaHouseBuilder.HOUSE_DEPTH * 0.5)
			return Transform3D(Basis.looking_at((target - eye).normalized(), Vector3.UP), eye)
		_:
			return (markers.get_node("BedEdgeSit") as Node3D).transform


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = (event as InputEventKey).keycode
		if key >= KEY_1 and key <= KEY_5:
			_apply_view(int(key - KEY_1) + 1)
		elif key == KEY_F:
			free_camera = not free_camera
			_update_help()
		elif key == KEY_L:
			set_lamps(not _lamps_on)
		elif key == KEY_G:
			var filter: CanvasLayer = get_node_or_null("/root/DreamFilter") as CanvasLayer
			if filter != null:
				filter.visible = not filter.visible
		elif key == KEY_T and town != null:
			town.visible = not town.visible
		elif key == KEY_P:
			print(draw_report())
		elif key == KEY_H:
			help.visible = not help.visible
	elif event is InputEventMouseMotion and free_camera and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var motion: Vector2 = (event as InputEventMouseMotion).relative
		_yaw -= motion.x * LOOK_SENSITIVITY
		_pitch = clampf(_pitch - motion.y * LOOK_SENSITIVITY, -1.5, 1.5)
		camera.global_basis = Basis.from_euler(Vector3(_pitch, _yaw, 0.0))


func _process(delta: float) -> void:
	if not free_camera:
		return

	var move: Vector3 = Vector3(
		float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_E)) - float(Input.is_key_pressed(KEY_Q)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	var speed: float = FREE_SPEED * (3.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
	camera.global_position += camera.global_basis * move * speed * delta


## For judging the room lit at night only: the pendant and the bedside lamp (their glass and shade glow with them).
func set_lamps(on: bool) -> void:
	_lamps_on = on
	for light_name: String in ["CeilingLampLight", "BedsideLampLight"]:
		(house.get_node("Lighting/" + light_name) as Light3D).visible = on


func draw_report() -> String:
	var rid: RID = get_viewport().get_viewport_rid()
	return "%s: %d draw calls (%d in the shadows), %d objects, %d primitives, %.2f ms GPU" % [
		VIEW_NAMES[view - 1] if not free_camera else "free camera",
		get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			+ get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME),
		get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		RenderingServer.viewport_get_measured_render_time_gpu(rid),
	]


func _update_help(status: String = "") -> void:
	var lines: PackedStringArray = PackedStringArray([
		"Juliana's bedroom (review)   %s%s" % [VIEW_NAMES[view - 1] if not free_camera else "free camera", ("   " + status) if not status.is_empty() else ""],
		"1-5 views   F free camera (RMB look, WASD, Q/E, Shift)   L lamps   G picture filter   T town   P draw calls   H help",
	])
	help.text = "\n".join(lines)


func _take_shots(folder: String) -> void:
	help.visible = false
	var rid: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var filter: CanvasLayer = get_node_or_null("/root/DreamFilter") as CanvasLayer
	var filter_was: bool = filter.visible if filter != null else false
	for index: int in range(1, VIEW_NAMES.size() + 1):
		_apply_view(index)
		for pass_index: int in 2:
			if town != null:
				town.visible = pass_index == 0
			for frame: int in 45:
				await get_tree().process_frame
			print("REVIEW_VIEW %s%s" % [draw_report(), "" if pass_index == 0 else "   [interior only: the town hidden]"])
		if town != null:
			town.visible = true
		for frame: int in 20:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/juliana_view_%d.png" % [folder, index])
		if filter != null:
			filter.visible = false
			for frame: int in 6:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/juliana_view_%d_plain.png" % [folder, index])
			filter.visible = filter_was
	help.visible = true
