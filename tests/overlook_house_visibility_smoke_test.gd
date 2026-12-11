extends Node

## The signal tower's mysterious house (`DistantHouse`, with its hill, ridge, forest belts and haze) is drawn from the tower's upper cabin only, in the real dream intro: hidden on the ground and at the Overlook (where
## the far plane opens to 1500 m for the town, and the house, 104 m from the payphone, used to stand over it), shown in the cabin. Every frame drawn while the test runs is checked: never shown with her eyes outside
## the cabin, never hidden with them in it, whichever way she got there (a teleport at the start of a frame like the console's, one from a timer and one from a deferred call, both after every script's frame; the walk
## into the Overlook; the payphone's call; a save and a load at the Overlook and in the cabin), on Low and then on Ultra. The town's far plane at the Overlook is not changed. Run it as a scene; it quits by itself
## with a non-zero exit code on failure.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_overlook_house_smoke"
## Where she stands in the cabin (the tower's own space: the camera sequence's view spot, on the cabin's floor).
const CABIN_SPOT: Vector3 = Vector3(-0.72, 3.1, -1.15)
## How far the camera must see at the Overlook, once there (the town's far plane, `HorrorNightEnvironment`: unchanged by the house).
const VISTA_FAR: float = 1400.0
## The story so far for the Overlook's payphone to be used: after the tower, with the three fichas.
const AFTER_TOWER: Array[StringName] = [&"fig_departure_done", &"fig_camp_altered", &"js_lockbox_open", &"fig_tower_cinematic_done", &"fig_tower_wake_done", &"fig_tower_photo_granted", &"fig_loop_done"]
const FICHAS: Array[String] = ["juliana_ficha", "lucas_ficha", "sophia_ficha"]

var test_failed: bool = false
var level: Node = null
var player: CharacterBody3D = null
var movement: PlayerMovementController = null
var tower: SignalTowerBuilder = null
var house: DistantHouse = null
var phone: OverlookPhoneSequence = null
var focus: Node3D = null
var terrain: Terrain3D = null

## The frames drawn while watched, and those drawn wrong: the house shown with her eyes outside the cabin (with its margin), or hidden with them in it.
var _drawn: int = 0
var _shown_outside: Array[String] = []
var _hidden_inside: Array[String] = []
var _drawn_shown: int = 0
var _stage: String = "setup"


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	GameSettings.set_tutorial_hints(false, false)
	GameSettings.set_quality_preset(GameSettings.GraphicsQuality.LOW, false)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), true)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "overlook_house_start", "SAVE_LOCATION_DREAM_INTRO")
	for key: StringName in AFTER_TOWER:
		SaveManager.set_state_value(&"puzzles", key, true)
	SaveManager.set_state_value(&"puzzles", OverlookPhoneSequence.KEY_FICHAS, FICHAS)
	RenderingServer.frame_post_draw.connect(_watch_frame)
	await _load_level(true)
	await _run()
	RenderingServer.frame_post_draw.disconnect(_watch_frame)
	Input.action_release(&"up")
	Input.action_release(&"sprint")
	SaveManager.delete_slot(1)
	print("OVERLOOK_HOUSE_VISIBILITY_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _run() -> void:
	# --- Low: the start, the cabin and the Overlook, by teleport, the walk in.
	_stage = "low"
	_expect(house != null and house.get_parent() == tower, "the house is the tower's (%s)" % (str(house.get_path()) if house != null else "none"))
	_expect(not house.visible and not _eyes_in_cabin(0.0), "where the dream intro starts the house is not shown")
	await _teleport(_cabin(), &"now")
	_expect(house.visible, "teleported into the cabin, it is shown at once")
	await _wait(0.6)
	_expect(movement.camera.far >= house.cabin_far_wide - 0.5, "and the cabin's far plane reaches it as before (%.0f m)" % movement.camera.far)
	await _teleport(_booth_spot(1.2), &"now")
	_expect(not house.visible, "teleported to the Overlook's payphone, it is hidden at once")
	await _wait(3.0)
	_expect(not house.visible and movement.camera.far >= VISTA_FAR, "and stays hidden there with the town's far plane open (%.0f m)" % movement.camera.far)
	await _teleport(_cabin(), &"timer")
	_expect(house.visible, "into the cabin from a timer (after every script's frame): shown")
	await _wait(0.6)
	await _teleport(focus.global_position + Vector3(0.0, 1.0, 0.0), &"deferred")
	_expect(not house.visible, "to the vista's focus from a deferred call: hidden")
	await _wait(2.0)
	await _walk_in()
	# The payphone's spot, saved there (as the pause menu does).
	await _teleport(_booth_spot(1.2), &"now")
	await _wait(1.0)
	_expect(SaveManager.save_manual_game(player.call("get_current_save_scene_path"), player.call("get_manual_save_state")) == OK, "saved at the payphone")

	# --- Ultra: loaded at the Overlook.
	GameSettings.set_quality_preset(GameSettings.GraphicsQuality.ULTRA, false)
	_stage = "ultra load at the overlook"
	await _load_level(false)
	_expect(movement.camera.global_position.distance_to(_booth_spot(1.2)) < 2.5, "loaded (Ultra), she is at the payphone again (%.1f m from where she was saved)" % movement.camera.global_position.distance_to(_booth_spot(1.2)))
	_expect(not house.visible, "and the house is hidden")
	await _wait(3.0)
	_expect(not house.visible and movement.camera.far >= VISTA_FAR, "the town's far plane opens as before, the house still hidden (%.0f m)" % movement.camera.far)
	_stage = "ultra"
	await _teleport(_cabin(), &"now")
	_expect(house.visible, "(Ultra) into the cabin: shown")
	await _wait(0.6)
	_expect(movement.camera.far >= house.cabin_far_wide - 0.5, "(Ultra) and the cabin's far plane reaches it (%.0f m)" % movement.camera.far)
	_expect(SaveManager.save_manual_game(player.call("get_current_save_scene_path"), player.call("get_manual_save_state")) == OK, "saved in the cabin")
	await _teleport(_booth_spot(1.2), &"timer")
	_expect(not house.visible, "(Ultra) to the payphone from a timer: hidden")

	# --- Ultra: loaded in the cabin.
	_stage = "ultra load in the cabin"
	await _load_level(false)
	_expect(_eyes_in_cabin(0.0), "loaded, she is in the cabin again")
	_expect(house.visible, "and the house is shown")
	await _wait(0.6)
	_expect(movement.camera.far >= house.cabin_far_wide - 0.5, "with the cabin's far plane (%.0f m)" % movement.camera.far)

	# --- Ultra: the payphone's call (the cinematic's own camera, at the town).
	_stage = "ultra call"
	await _teleport(_booth_spot(2.5), &"now")
	await _wait(2.0)
	var started: Array[bool] = [false]
	phone.call_view_started.connect(func() -> void: started[0] = true)
	phone.use_booth(player)
	var waited: float = 0.0
	while not started[0] and waited < 40.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_expect(started[0], "the payphone's call shows the town (%.1f s)" % waited)
	await _wait(2.0)
	_expect(get_viewport().get_camera_3d() != movement.camera and not house.visible, "in the call's shot the house is hidden")

	_expect(_drawn > 300 and _drawn_shown > 0, "every frame drawn was watched (%d, the house shown on %d of them)" % [_drawn, _drawn_shown])
	_expect(_shown_outside.is_empty(), "no frame was drawn with the house shown outside the cabin (%d: %s)" % [_shown_outside.size(), ", ".join(_shown_outside.slice(0, 4))])
	_expect(_hidden_inside.is_empty(), "no frame was drawn with it hidden in the cabin (%d: %s)" % [_hidden_inside.size(), ", ".join(_hidden_inside.slice(0, 4))])


## The real way in: from 45 m out on the path from the west-south-west, sprinting with the real controls toward the vista's focus, looking ahead (the far plane opens on the way; the house must not appear).
func _walk_in() -> void:
	_stage = "low walk in"
	var dir: Vector3 = Vector3(sin(deg_to_rad(250.0)), 0.0, -cos(deg_to_rad(250.0)))
	var start: Vector3 = focus.global_position + dir * 45.0
	start.y = terrain.data.get_height(start) + 1.0
	await _teleport(start, &"now")
	await _wait(2.0)
	var far_before: float = movement.camera.far
	Input.action_press(&"up")
	Input.action_press(&"sprint")
	var t: float = 0.0
	var nearest: float = INF
	while t < 30.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		var to_focus: Vector3 = focus.global_position - player.global_position
		to_focus.y = 0.0
		nearest = minf(nearest, to_focus.length())
		if to_focus.length() < 6.0:
			break
		_aim(player.global_position + to_focus.normalized() * 10.0 + Vector3(0.0, 1.4, 0.0))
	Input.action_release(&"up")
	Input.action_release(&"sprint")
	await _wait(1.0)
	_expect(nearest < 9.0 and far_before < 60.0, "walked in from the forest (far plane %.0f m there) to %.1f m from the focus" % [far_before, nearest])
	_expect(not house.visible, "and on the way in the house never appeared (checked on every drawn frame, below)")


# ============================================================
# HELPERS
# ============================================================

## Loads the dream intro: the first time a new game (its opening skipped), after that the saved game (as the menu's Continue does: the scene again, her place restored from the save).
func _load_level(first: bool) -> void:
	house = null
	movement = null
	if level != null:
		level.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		SaveManager.load_slot(1)
	level = (load(DREAM_INTRO) as PackedScene).instantiate()
	add_child(level)
	_find_level()
	for i: int in 30:
		await get_tree().process_frame
	if first:
		level.get_node("DreamIntroController").call("skip_opening")
	for i: int in 40:
		await get_tree().process_frame
	_find_level()
	movement.end_cutscene_camera_control()
	player.set("cutscene_frozen", false)
	player.get("flashlight_controller").set("startup_flicker_enabled", false)
	await _wait(0.5)


func _find_level() -> void:
	player = get_tree().get_first_node_in_group(&"player") as CharacterBody3D
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		if level.is_ancestor_of(node):
			player = node as CharacterBody3D
	movement = player.get("movement_controller") as PlayerMovementController
	tower = level.get_node("Scenery/SignalTower") as SignalTowerBuilder
	house = tower.house
	phone = level.get_node("Scenery/OverlookPhone") as OverlookPhoneSequence
	focus = level.get_node("OverlookVistaFocus") as Node3D
	terrain = level.find_children("*", "Terrain3D", true, false)[0] as Terrain3D


## Moves her (standing still): `now` at the start of a frame, before any script's `_process` (as the console's teleport, made on input), `timer` from a timer's call and `deferred` from a deferred call (both
## after every script's `_process` in their frame, so only a check as the frame is about to be drawn can see them in time). Waits until she has been moved and two frames have been drawn.
func _teleport(spot: Vector3, how: StringName) -> void:
	var move: Callable = func() -> void:
		player.global_position = spot
		player.velocity = Vector3.ZERO
	match how:
		&"now":
			await get_tree().process_frame
			move.call()
		&"timer":
			get_tree().create_timer(0.0).timeout.connect(move)
		&"deferred":
			move.call_deferred()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw


func _cabin() -> Vector3:
	return tower.to_global(CABIN_SPOT)


## A spot by the payphone toward the vista's focus, `out` metres from it, a metre up (where she stands to use it, or to look at the town).
func _booth_spot(out: float) -> Vector3:
	var booth: Vector3 = phone.global_position
	return booth + (focus.global_position - booth).normalized() * out + Vector3(0.0, 1.0, 0.0)


func _aim(point: Vector3) -> void:
	var d: Vector3 = point - movement.camera.global_position
	movement.look_yaw = -rad_to_deg(atan2(-d.x, -d.z) - player.global_rotation.y)
	movement.look_pitch = rad_to_deg(atan2(-d.y, Vector2(d.x, d.z).length()))


## Whether her eyes are in the cabin's box (the tower's own space), grown by `margin`.
func _eyes_in_cabin(margin: float) -> bool:
	var local: Vector3 = tower.to_local(movement.camera.global_position)
	var low: Vector3 = DistantHouse.CABIN_MIN - Vector3.ONE * margin
	var high: Vector3 = DistantHouse.CABIN_MAX + Vector3.ONE * margin
	return local.x > low.x and local.x < high.x and local.y > low.y and local.y < high.y and local.z > low.z and local.z < high.z


## Every frame drawn: what was drawn is checked against where her eyes were (both as they were for the drawing).
func _watch_frame() -> void:
	if house == null or not is_instance_valid(house) or movement == null or not is_instance_valid(movement) or movement.camera == null or not movement.camera.is_inside_tree():
		return
	_drawn += 1
	if house.visible:
		_drawn_shown += 1
	var where: String = "%s, frame %d, eyes at %s (tower space)" % [_stage, Engine.get_frames_drawn(), tower.to_local(movement.camera.global_position).snapped(Vector3.ONE * 0.01)]
	if house.visible and not _eyes_in_cabin(DistantHouse.CABIN_LEAVE_MARGIN):
		_shown_outside.append(where)
	if not house.visible and _eyes_in_cabin(0.0):
		_hidden_inside.append(where)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("  ok: ", message)
	else:
		test_failed = true
		push_error("OVERLOOK_HOUSE_VISIBILITY_SMOKE_TEST: " + message)
		print("  FAILED: ", message)
