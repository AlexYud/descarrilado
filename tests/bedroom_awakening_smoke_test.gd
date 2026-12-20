extends Node

## Juliana wakes in her bedroom (`BedroomAwakening`, phase 3 of the demo ending), on the saved house scene placed where the town has it, with
## the real player.
##   The shot, sampled at 120 a second (no real time): the markers; the lids (black to 2 s, then the finale's lids over 4 s); each stage's
##   camera (the ceiling held with only the breath, the head turned with about 20 degrees of roll, the window and the foot of the bed, the
##   pause halfway up, the seated view exactly at the end); the roll never past 25 degrees; how fast it turns and moves; the near plane
##   never reaching the room's meshes or its collision (the pillow, the blanket, the frame); the eye over the pillow; no body to be seen.
##   Then in real time: black from the first frame drawn; the lids timed; while she lies there the inventory, the map, the torch, the
##   interaction, the look and the feet do nothing; the hand-over to the player's own camera with no jump; seated, the look's limits with
##   the eye kept on the bed's edge, the interaction off (the door is in reach), the first second's keys and a key held through the
##   hand-over ignored; a movement key stands her up (the body held, the eye from the edge of the bed to the StandUp marker), then the usual
##   controls and no sudden start; after a tap, no step. Stopped at each phase (abort, or freed), everything it changed is given back.
## Run it as a scene with a renderer; it quits by itself, non-zero on failure. Nothing is saved: no save session is opened (the test checks
## that the settings file and the saves folder are untouched) and the locale is pinned to English without saving it.

const PLAYER_SCENE: String = "res://scenes/player/player.tscn"
const HOUSE_NAME: String = "JulianaHouse"
const SAMPLE_STEP: float = 1.0 / 120.0
## How far the camera's near plane reaches from the eye, at its corners (0.05 m at 75 degrees, 16:9): nothing may come closer.
const NEAR_REACH: float = 0.07
## A layer of its own for the test's copy of the room's meshes as colliders (nothing else collides with it).
const PROBE_LAYER: int = 1 << 19
const MOVE_ACTIONS: Array[StringName] = [&"up", &"down", &"left", &"right"]
## The awakening's hand-over, on its clock (its default).
const HANDOFF_AT: float = 16.5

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
var errors: ErrorCounter = ErrorCounter.new()
var house: JulianaHouseBuilder = null
var player: CharacterBody3D = null
var movement: PlayerMovementController = null
var door: Node3D = null
var awakening: BedroomAwakening = null
## What was drawn, frame by frame (recorded just before each frame is drawn).
var frames: Array[Dictionary] = []
var recording: bool = false
## When each of the awakening's signals came (usec).
var events: Dictionary = {}
var _settings_stamp: int = -1
var _saves: Dictionary = {}


func _ready() -> void:
	OS.add_logger(errors)
	GameSettings.set_text_locale("en", false)
	_remember_user_files()
	_expect(not SaveManager.has_active_game(), "no save session is open (nothing can be saved)")
	await get_tree().process_frame

	house = (load(JulianaHouseBuilder.SCENE_PATH) as PackedScene).instantiate() as JulianaHouseBuilder
	house.name = HOUSE_NAME
	house.transform = JulianaHouseBuilder.town_transform()
	add_child(house)
	door = house.get_node("Doors/BedroomDoor") as Node3D
	player = (load(PLAYER_SCENE) as PackedScene).instantiate() as CharacterBody3D
	add_child(player)
	movement = player.get("movement_controller") as PlayerMovementController
	player.global_position = marker("StandUp").global_position - movement.head.position
	for i: int in 8:
		await get_tree().physics_frame
	_report_errors("loading the house and the player")

	await _check_shot()
	_report_errors("the shot's checks")
	await _check_real_time()
	_report_errors("the real-time run")
	await _check_interruptions()
	_report_errors("the interruptions")
	_check_user_files()
	_finish()


func _finish() -> void:
	for action: StringName in MOVE_ACTIONS:
		Input.action_release(action)
	_report_errors("the rest of the test")
	OS.remove_logger(errors)
	print("BEDROOM_AWAKENING_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _report_errors(when: String) -> void:
	var messages: PackedStringArray = errors.take()
	_expect(messages.is_empty(), "no error logged by %s%s" % [when, "" if messages.is_empty() else ": " + " | ".join(messages)])


func marker(marker_name: String) -> Node3D:
	return house.get_node("Markers/" + marker_name) as Node3D


# ============================================================
# THE SHOT (sampled)
# ============================================================

func _check_shot() -> void:
	var wake: Node3D = marker("BedWake")
	var sit: Node3D = marker("BedEdgeSit")
	var stand: Node3D = marker("StandUp")
	_expect(wake.position.distance_to(Vector3(3.0, 0.85, 0.42)) < 0.001 and sit.position.distance_to(Vector3(2.5, 1.37, 0.95)) < 0.001
		and stand.position.distance_to(Vector3(2.1, 1.71, 1.15)) < 0.001,
		"the markers: BedWake %s, BedEdgeSit %s, StandUp %s (house)" % [wake.position, sit.position, stand.position])

	var shot: BedroomAwakening = BedroomAwakening.new()
	shot.autostart = false
	add_child(shot)
	_expect(shot.begin(), "it begins (the house's markers, the player)")
	_expect(_visible_geometry(player).is_empty(), "no body to be seen: nothing under the player is drawn (%s)" % ", ".join(_visible_geometry(player)))
	var breath: ColdBreath = player.get("cold_breath") as ColdBreath
	_expect(breath == null or not breath.cold, "  and no breath vapour in the bedroom (the player's cold breath is off here)")

	# The lids: black, then the finale's open-droop-open-droop-clear, over 4 s from 2 s.
	var lid_keys: Array = [[0.0, 1.0], [1.0, 1.0], [2.0, 1.0], [3.12, 0.5], [3.6, 0.68], [4.48, 0.25], [4.8, 0.38], [6.0, 0.0], [9.0, 0.0]]
	var lid_text: PackedStringArray = PackedStringArray()
	var lids_right: bool = true
	for key: Array in lid_keys:
		var alpha: float = shot.lid_alpha_at(float(key[0]))
		lid_text.append("%.2f s %.2f" % [float(key[0]), alpha])
		lids_right = lids_right and absf(alpha - float(key[1])) < 0.002
	var lid_step: float = 0.0
	var opening: float = INF
	for i: int in int(9.0 / SAMPLE_STEP):
		var t: float = i * SAMPLE_STEP
		lid_step = maxf(lid_step, absf(shot.lid_alpha_at(t + SAMPLE_STEP) - shot.lid_alpha_at(t)))
		if opening == INF and shot.lid_alpha_at(t) < 1.0:
			opening = t
	_expect(lids_right and absf(opening - 2.0) <= SAMPLE_STEP and lid_step < 0.02,
		"the lids: black until 2 s, open over 4 s with the finale's droops (%s), no step over %.3f" % [", ".join(lid_text), lid_step])

	# 0-9 s: the ceiling, from the BedWake marker, moved only by her breath.
	var off_max: float = 0.0
	var turn_max: float = 0.0
	var up_toward_headboard: float = 1.0
	for i: int in int(shot.ceiling_until / SAMPLE_STEP) + 1:
		var pose: Transform3D = shot.pose_at(i * SAMPLE_STEP)
		off_max = maxf(off_max, pose.origin.distance_to(wake.global_position))
		turn_max = maxf(turn_max, _angle(pose.basis, wake.global_basis))
		up_toward_headboard = minf(up_toward_headboard, pose.basis.y.dot(house.global_basis * Vector3.FORWARD))
	_expect(off_max <= shot.breath_amplitude + 0.0002 and off_max > shot.breath_amplitude * 0.8 and turn_max < 0.01 and up_toward_headboard > 0.9,
		"0-9 s: the ceiling from the BedWake marker (its turn to %.3f degrees), only the breath moves it (%.1f mm at most); the picture's top toward the headboard (%.2f)" % [turn_max, off_max * 1000.0, up_toward_headboard])
	var ceiling_pose: Transform3D = shot.pose_at(7.5)
	var ceiling_hit: Vector3 = _ray_hit(ceiling_pose.origin, ceiling_pose.origin - ceiling_pose.basis.z * 4.0)
	_expect(ceiling_hit != Vector3.INF and absf(house.to_local(ceiling_hit).y - JulianaHouseBuilder.CEILING_Y) < 0.01 and _pitch(ceiling_pose.basis) > 60.0,
		"  looking %.0f degrees up, at the forro %.2f m away" % [_pitch(ceiling_pose.basis), ceiling_pose.origin.distance_to(ceiling_hit) if ceiling_hit != Vector3.INF else -1.0])

	# 11.5 s: the head turned on the pillow toward the room.
	var turned: Transform3D = shot.pose_at(shot.turn_until)
	var room_look: Vector3 = (house.global_basis * BedroomAwakening.ROOM_LOOK).normalized()
	_expect(rad_to_deg((-turned.basis.z).angle_to(room_look)) < 1.0 and _roll(turned.basis) > 15.0 and _roll(turned.basis) <= 25.0,
		"%.1f s: turned to the room (the wardrobe, the door, the nightstand), %.1f degrees of roll" % [shot.turn_until, _roll(turned.basis)])
	var seen: PackedStringArray = PackedStringArray()
	for target_name: String in ["Bedroom/Wardrobe/Body", "Doors/BedroomDoor", "Bedroom/Nightstand/Body"]:
		if _in_view(turned, _top_centre(house.get_node(target_name))):
			seen.append(target_name.get_slice("/", 1))
	_expect(seen.size() == 3, "  the wardrobe, the closed door and the nightstand's top are in the picture (%s)" % ", ".join(seen))

	# 13.5 s: down the bed to the curtained window, the chair at its side.
	var window_view: Transform3D = shot.pose_at(shot.window_until)
	var window_point: Vector3 = house.to_global(Vector3(JulianaHouseBuilder.BEDROOM_WINDOW_X, JulianaHouseBuilder.WINDOW_CENTRE_Y - 0.15, JulianaHouseBuilder.HOUSE_DEPTH * 0.5))
	var chair_seen: bool = _in_view(window_view, _centre(house.get_node("Bedroom/ClothesChair")))
	_expect(rad_to_deg((-window_view.basis.z).angle_to(window_point - window_view.origin)) < 1.0 and _roll(window_view.basis) < 0.5 and chair_seen,
		"%.1f s: looking down the bed to the window (no roll left: %.2f), the chair with the jacket in the picture" % [shot.window_until, _roll(window_view.basis)])

	# The pause halfway up, and the seated view exactly at the hand-over.
	var pause_speed: float = 0.0
	var rise_speed: float = 0.0
	for i: int in int((shot.handoff_at - shot.window_until) / SAMPLE_STEP):
		var t: float = shot.window_until + i * SAMPLE_STEP
		var speed: float = shot.pose_at(t + SAMPLE_STEP).origin.distance_to(shot.pose_at(t).origin) / SAMPLE_STEP
		if t >= shot.pause_at - 0.12 and t <= shot.pause_at + 0.18:
			pause_speed = maxf(pause_speed, speed)
		else:
			rise_speed = maxf(rise_speed, speed)
	_expect(pause_speed < 0.07 and rise_speed > 0.25, "%.2f s: a pause halfway up (the eye at %.3f m/s at most, against %.2f m/s rising and turning)" % [shot.pause_at, pause_speed, rise_speed])
	var end_pose: Transform3D = shot.pose_at(shot.handoff_at)
	_expect(end_pose.origin.distance_to(sit.global_position) < 0.0005 and _angle(end_pose.basis, sit.global_basis) < 0.05 and _roll(end_pose.basis) < 0.05,
		"%.1f s: exactly the BedEdgeSit marker (%.2f mm, %.3f degrees), level" % [shot.handoff_at, end_pose.origin.distance_to(sit.global_position) * 1000.0, _angle(end_pose.basis, sit.global_basis)])

	# Throughout: the roll, the speeds, the near plane against the room.
	var roll_max: float = 0.0
	var roll_at: float = 0.0
	var spin_max: float = 0.0
	var spin_at: float = 0.0
	var move_max: float = 0.0
	var spin_step_max: float = 0.0
	var previous: Transform3D = shot.pose_at(0.0)
	var previous_spin: float = 0.0
	var clipped: PackedStringArray = PackedStringArray()
	var probe_body: StaticBody3D = _room_mesh_colliders()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var samples: int = int(shot.handoff_at / SAMPLE_STEP) + 1
	for i: int in range(1, samples):
		var t: float = minf(i * SAMPLE_STEP, shot.handoff_at)
		var pose: Transform3D = shot.pose_at(t)
		if _pitch(pose.basis) < 60.0 and _roll(pose.basis) > roll_max:
			roll_max = _roll(pose.basis)
			roll_at = t
		var spin: float = _angle(previous.basis, pose.basis) / SAMPLE_STEP
		if spin > spin_max:
			spin_max = spin
			spin_at = t
		spin_step_max = maxf(spin_step_max, absf(spin - previous_spin))
		previous_spin = spin
		move_max = maxf(move_max, previous.origin.distance_to(pose.origin) / SAMPLE_STEP)
		previous = pose
		if not _clear(pose.origin, NEAR_REACH, PROBE_LAYER | 1) and clipped.size() < 6:
			clipped.append("%.2f s" % t)
	_expect(roll_max <= 25.0, "the roll never passes 25 degrees (%.1f at most, at %.2f s; where the view is steeper than 60 degrees there is no roll to speak of)" % [roll_max, roll_at])
	_expect(spin_max < 50.0 and move_max < 0.6 and spin_step_max < 2.0,
		"it turns at %.0f degrees a second at most (at %.2f s) and moves at %.2f m/s at most, smoothly (the turn rate changes %.2f degrees a second from one 1/120 s to the next at most)" % [spin_max, spin_at, move_max, spin_step_max])
	_expect(clipped.is_empty(), "nothing within %.0f cm of the eye at any moment (the room's meshes: the pillow, the blanket, the frame, the furniture; and its collision)%s" % [NEAR_REACH * 100.0, "" if clipped.is_empty() else ": " + ", ".join(clipped)])
	var nearest: PackedStringArray = PackedStringArray()
	for t: float in [0.0, shot.ceiling_until, shot.turn_until, shot.window_until, shot.pause_at, shot.handoff_at]:
		nearest.append("%.2f s %.1f cm" % [t, _clearance(shot.pose_at(t).origin, PROBE_LAYER | 1) * 100.0])
	print("     nearest solid to the eye: ", ", ".join(nearest))
	probe_body.queue_free()

	# Over the pillow while she lies there.
	var bedding: Array[MeshInstance3D] = [house.get_node("Bedroom/Bed/Bedding") as MeshInstance3D, house.get_node("Bedroom/Bed/Blanket") as MeshInstance3D]
	var faces: PackedVector3Array = _faces_near(bedding, Rect2(2.9, 0.33, 0.2, 0.2))
	var gap_min: float = INF
	var gap_at: float = 0.0
	for i: int in int(shot.window_until / (SAMPLE_STEP * 4.0)) + 1:
		var t: float = i * SAMPLE_STEP * 4.0
		var eye: Vector3 = house.to_local(shot.pose_at(t).origin)
		var gap: float = eye.y - _surface_under(faces, eye)
		if gap < gap_min:
			gap_min = gap
			gap_at = t
	_expect(gap_min >= 0.08 and gap_min < 0.15, "lying, the eye stays %.1f cm over the pillow at least (at %.2f s)" % [gap_min * 100.0, gap_at])

	shot.abort()
	shot.queue_free()
	await get_tree().process_frame


# ============================================================
# REAL TIME
# ============================================================

func _check_real_time() -> void:
	_torch_switch(true)
	var before: Dictionary = _player_state()
	awakening = BedroomAwakening.new()
	awakening.name = "BedroomAwakening"
	for signal_name: String in ["eyes_opened", "handed_over", "standing_up", "finished", "interrupted"]:
		awakening.connect(signal_name, _on_event.bind(signal_name))
	frames.clear()
	events.clear()
	recording = true
	RenderingServer.frame_pre_draw.connect(_record_frame)
	add_child(awakening)
	await RenderingServer.frame_post_draw
	var first: Dictionary = frames[0] if not frames.is_empty() else {}
	_expect(not first.is_empty() and first["camera"] == awakening.wake_camera and is_equal_approx(float(first["black"]), 1.0) and bool(first["black_visible"]),
		"the first frame drawn is the WakeCamera's, under the lids at full black")
	var brightness: float = _brightness(get_viewport().get_texture().get_image())
	_expect(brightness < 0.01, "  and it is black on the screen (mean %.4f)" % brightness)
	_expect(not bool(_torch().get("flashlight_on")), "  the torch (on from the dream) is off")
	var clock_zero: float = awakening.clock
	var wall_zero: int = Time.get_ticks_usec()

	# Lying: nothing the player presses does anything.
	await _until(func() -> bool: return awakening.clock >= 1.0, 3.0)
	var look_before: Vector2 = Vector2(movement.look_yaw, movement.look_pitch)
	Input.parse_input_event(_mouse(Vector2(900.0, -700.0)))
	await _frames(3)
	_expect(Vector2(movement.look_yaw, movement.look_pitch) == look_before and get_viewport().get_camera_3d() == awakening.wake_camera,
		"lying: the mouse does not move the view")
	await _until(func() -> bool: return awakening.clock >= 3.0, 4.0)
	for action: StringName in [&"inventory", &"map"]:
		_press_event(action)
		await _frames(4)
	await get_tree().process_frame
	Input.action_press(&"flashlight")
	await _frames(3)
	Input.action_release(&"flashlight")
	Input.action_press(&"interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(&"interact")
	var root_before: Vector3 = player.global_position
	for action: StringName in [&"up", &"left"]:
		Input.action_press(action)
	await _seconds(0.5)
	for action: StringName in [&"up", &"left"]:
		Input.action_release(action)
	var moved: float = Vector2(player.global_position.x - root_before.x, player.global_position.z - root_before.z).length()
	_expect(not player.is_inventory_open() and not player.is_map_holding_player() and not bool(_torch().get("flashlight_on")) and not bool(door.get("is_open"))
		and _interactable() == null and moved < 0.001 and Vector2(player.velocity.x, player.velocity.z).length() < 0.001,
		"lying: the inventory, the map, the torch and the interaction keys do nothing, the door stays shut, the feet do not move (%.1f mm)" % (moved * 1000.0))
	_expect(player.cutscene_frozen and player.manual_save_blocked and not player.can_manual_save() and movement.view_motion_still,
		"  the player is frozen, no manual save, the head bob and the idle sway stilled")

	# The eyes open at 6 s.
	await _until(func() -> bool: return events.has("eyes_opened"), 6.0)
	var opened_after: float = (int(events.get("eyes_opened", 0)) - wall_zero) / 1000000.0
	var expected_after: float = awakening.black_seconds + awakening.eyes_open_seconds - clock_zero
	_expect(events.has("eyes_opened") and absf(opened_after - expected_after) < 0.3, "the eyes are open %.2f s after the first frame (%.2f expected)" % [opened_after, expected_after])

	# The rest of the shot three times as fast (the poses are checked against the clock); a key held down through the hand-over.
	awakening.time_scale = 3.0
	await _until(func() -> bool: return awakening.clock >= awakening.handoff_at - 0.9, 8.0)
	# The last stretch in real time, as it is played: the frames before the hand-over are measured too.
	awakening.time_scale = 1.0
	Input.action_press(&"left")
	var handed: bool = await _until(func() -> bool: return awakening.phase == BedroomAwakening.Phase.SEATED, 6.0)
	_expect(handed and events.has("handed_over"), "the hand-over comes at %.1f s on the clock" % awakening.handoff_at)
	await _frames(6)
	recording = false
	_check_lying_frames()
	_check_switch()
	_expect(get_viewport().get_camera_3d() == movement.camera and not player.cutscene_frozen and not player.modal_ui_open and not player.view_locked
		and player.movement_held and player.manual_save_blocked and movement.has_look_limits() and not awakening.black_rect().visible,
		"seated: the player's own camera, unfrozen, the feet held, no manual save, the look limited, no black")

	# The first second: a movement key does nothing (one held through the hand-over, one pressed now and let go).
	Input.action_press(&"up")
	await _seconds(0.3)
	Input.action_release(&"up")
	await _until(func() -> bool: return awakening.seated_seconds >= awakening.input_grace_seconds + 0.4, 3.0)
	_expect(awakening.phase == BedroomAwakening.Phase.SEATED, "the first second seated: a key pressed then, and one held down through the hand-over, do not stand her up")
	Input.action_release(&"left")
	await _frames(3)
	_expect(awakening.phase == BedroomAwakening.Phase.SEATED, "  letting go of the held one does not either")

	await _check_seated_look()
	await _check_seated_interaction()
	await _check_seated_controls()
	await _check_standing(before)
	RenderingServer.frame_pre_draw.disconnect(_record_frame)


func _check_lying_frames() -> void:
	var lying: int = 0
	var off_pose: float = 0.0
	var off_black: float = 0.0
	var door_opened: bool = false
	var root_moved: float = 0.0
	var root_start: Vector3 = Vector3.INF
	for frame: Dictionary in frames:
		door_opened = door_opened or bool(frame["door_open"])
		if int(frame["phase"]) != BedroomAwakening.Phase.LYING:
			continue
		lying += 1
		if root_start == Vector3.INF:
			root_start = frame["root"]
		var root: Vector3 = frame["root"]
		root_moved = maxf(root_moved, Vector2(root.x - root_start.x, root.z - root_start.z).length())
		var pose: Transform3D = awakening.pose_at(float(frame["clock"]))
		var xform: Transform3D = frame["xform"]
		if frame["camera"] != awakening.wake_camera:
			off_pose = INF
		else:
			off_pose = maxf(off_pose, xform.origin.distance_to(pose.origin) + _angle(xform.basis, pose.basis) * 0.01)
		off_black = maxf(off_black, absf(float(frame["black"]) - awakening.lid_alpha_at(float(frame["clock"]))))
		if bool(frame["black_visible"]) != (awakening.lid_alpha_at(float(frame["clock"])) > 0.0):
			off_black = INF
	_expect(lying > 100 and off_pose < 0.0001, "every frame lying (%d) was the WakeCamera at its pose for the clock" % lying)
	_expect(off_black < 0.0005, "  the lids' black in every frame as timed (off by %.5f at most)" % off_black)
	_expect(not door_opened and root_moved < 0.001, "  the door never opened, the body never moved (%.2f mm)" % (root_moved * 1000.0))


## The frame the player's camera took the picture: the same place, turn and field of view as the WakeCamera's last frame, and no step in
## the frames around it.
func _check_switch() -> void:
	var switch_at: int = -1
	for i: int in range(1, frames.size()):
		if frames[i - 1]["camera"] == awakening.wake_camera and frames[i]["camera"] == movement.camera:
			switch_at = i
			break
	_expect(switch_at > 0, "the picture passes from the WakeCamera to the player's camera between two frames")
	if switch_at <= 0:
		return

	var last: Dictionary = frames[switch_at - 1]
	var now: Dictionary = frames[switch_at]
	var last_xform: Transform3D = last["xform"]
	var xform: Transform3D = now["xform"]
	_expect(last_xform.origin.distance_to(xform.origin) < 0.001 and _angle(last_xform.basis, xform.basis) < 0.05 and absf(float(last["fov"]) - float(now["fov"])) < 0.001,
		"  no jump: %.3f mm, %.4f degrees, field of view %.2f and %.2f" % [last_xform.origin.distance_to(xform.origin) * 1000.0, _angle(last_xform.basis, xform.basis), float(last["fov"]), float(now["fov"])])
	var steps: PackedStringArray = PackedStringArray()
	var worst: float = 0.0
	for i: int in range(maxi(switch_at - 3, 1), mini(switch_at + 4, frames.size())):
		var a: Transform3D = frames[i - 1]["xform"]
		var c: Transform3D = frames[i]["xform"]
		var step: float = a.origin.distance_to(c.origin) * 1000.0
		var turn: float = _angle(a.basis, c.basis)
		worst = maxf(worst, maxf(step, turn * 10.0))
		steps.append("%.2f mm %.3f deg" % [step, turn])
	_expect(worst < 2.0, "  the frames around it (three before, three after) move by %s" % ", ".join(steps))
	var eye: Vector3 = xform.origin
	_expect(eye.distance_to(marker("BedEdgeSit").global_position) < 0.001 and _angle(xform.basis, marker("BedEdgeSit").global_basis) < 0.05,
		"  the player's view starts at the BedEdgeSit marker")


func _check_seated_look() -> void:
	var seat: Vector3 = marker("BedEdgeSit").global_position
	# One mouse movement a frame worth 40 degrees (bigger ones would wrap round the full turn before the limit is applied).
	var degrees_per_pixel: float = movement.camera_sensitivity * GameSettings.get_mouse_sensitivity_multiplier()
	var pixels: float = 40.0 / maxf(degrees_per_pixel, 0.0001)
	var yaws: Array[float] = []
	var pitches: Array[float] = []
	var drift: float = 0.0
	for push: Array in [[Vector2(pixels, 0.0), 5], [Vector2(-pixels, 0.0), 10], [Vector2(0.0, pixels), 5], [Vector2(0.0, -pixels), 10]]:
		for i: int in int(push[1]):
			Input.parse_input_event(_mouse(push[0]))
			await get_tree().physics_frame
			await get_tree().physics_frame
			yaws.append(wrapf(movement.look_yaw - awakening.seat_yaw, -180.0, 180.0))
			pitches.append(movement.look_pitch)
			drift = maxf(drift, movement.camera.global_position.distance_to(seat))
	var yaw_range: Vector2 = Vector2(yaws.min(), yaws.max())
	var pitch_range: Vector2 = Vector2(pitches.min(), pitches.max())
	_expect(absf(yaw_range.x + 70.0) < 0.01 and absf(yaw_range.y - 70.0) < 0.01 and absf(pitch_range.x + 30.0) < 0.01 and absf(pitch_range.y - 50.0) < 0.01,
		"seated, the mouse looks %.1f to %.1f degrees either side of the seat, %.1f up to %.1f down" % [yaw_range.x, yaw_range.y, -pitch_range.x, pitch_range.y])
	_expect(drift < 0.025, "  the eye stays on the edge of the bed however the head turns (%.1f cm at most, the body's own small sway)" % (drift * 100.0))
	movement.look_yaw = awakening.seat_yaw
	movement.look_pitch = awakening.seat_pitch
	await get_tree().physics_frame


## The door is within the interaction's reach from the bed: seated, it cannot be used.
func _check_seated_interaction() -> void:
	var seat: Vector3 = marker("BedEdgeSit").global_position
	var knob: Node3D = null
	for knob_name: String in ["FrontKnobInteractable", "BackKnobInteractable"]:
		var candidate: Node3D = door.find_child(knob_name, true, false) as Node3D
		if candidate != null and (knob == null or candidate.global_position.distance_to(seat) < knob.global_position.distance_to(seat)):
			knob = candidate
	_expect(knob != null, "the bedroom door has its knob")
	if knob == null:
		return

	var reach: float = (player.get("interaction_controller") as PlayerInteractionController).interact_ray.target_position.length()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(seat, seat + (knob.global_position - seat).normalized() * reach)
	query.collide_with_areas = true
	query.exclude = _player_rids()
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(query)
	var hit_node: Node = hit.get("collider") as Node
	var reaches: bool = hit_node != null and door.is_ancestor_of(hit_node)
	var local: Vector3 = player.global_basis.inverse() * (knob.global_position - seat)
	movement.look_yaw = rad_to_deg(atan2(local.x, -local.z))
	movement.look_pitch = rad_to_deg(atan2(-local.y, Vector2(local.x, local.z).length()))
	for i: int in 3:
		await get_tree().physics_frame
	Input.action_press(&"interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(&"interact")
	await _frames(3)
	_expect(reaches and _interactable() == null and not bool(door.get("is_open")),
		"seated, looking at the door's knob %.2f m away (within the %.1f m reach): no prompt, and the interact key leaves the door shut" % [knob.global_position.distance_to(seat), reach])
	movement.look_yaw = awakening.seat_yaw
	movement.look_pitch = awakening.seat_pitch
	await get_tree().physics_frame


## Seated she has her own hands back: the torch and the inventory (the map too once she has it: it is not given here).
func _check_seated_controls() -> void:
	_expect(not player.is_flashlight_blocked(), "seated: the torch can be used")
	_press_event(&"inventory")
	await _frames(4)
	var opened: bool = player.is_inventory_open()
	_press_event(&"inventory")
	await _frames(4)
	_expect(opened and not player.is_inventory_open() and awakening.phase == BedroomAwakening.Phase.SEATED, "  the inventory opens and closes, and she stays seated")
	await get_tree().process_frame
	Input.action_press(&"flashlight")
	await _frames(2)
	Input.action_release(&"flashlight")
	var switched: bool = bool(_torch().get("flashlight_on"))
	await get_tree().process_frame
	Input.action_press(&"flashlight")
	await _frames(2)
	Input.action_release(&"flashlight")
	_expect(switched and not bool(_torch().get("flashlight_on")) and awakening.phase == BedroomAwakening.Phase.SEATED, "  the torch key switches the torch on and off again, and she stays seated")


func _check_standing(before: Dictionary) -> void:
	var root_start: Vector3 = player.global_position
	var seat: Vector3 = marker("BedEdgeSit").global_position
	Input.action_press(&"up")
	await _frames(3)
	_expect(awakening.phase == BedroomAwakening.Phase.STANDING and events.has("standing_up"), "the first movement key after that stands her up")
	var started: int = Time.get_ticks_usec()
	var path: Array[Vector3] = [movement.camera.global_position]
	var root_moved: float = 0.0
	var speed_max: float = 0.0
	while Time.get_ticks_usec() - started < 5000000:
		await get_tree().physics_frame
		# Read before this step: the last one ran with her still standing up (the body held), or it gave her back the controls.
		if awakening.phase != BedroomAwakening.Phase.STANDING:
			break
		path.append(movement.camera.global_position)
		root_moved = maxf(root_moved, Vector2(player.global_position.x - root_start.x, player.global_position.z - root_start.z).length())
		speed_max = maxf(speed_max, Vector2(player.velocity.x, player.velocity.z).length())
	var took: float = (Time.get_ticks_usec() - started) / 1000000.0
	path.append(movement.camera.global_position)
	var step_max: float = 0.0
	for i: int in range(1, path.size()):
		step_max = maxf(step_max, path[i].distance_to(path[i - 1]))
	var head: Vector3 = player.global_transform * movement.head.position
	var stand_eye: Vector3 = marker("StandUp").global_position
	_expect(awakening.phase == BedroomAwakening.Phase.DONE and events.has("finished") and absf(took - BedroomAwakening.STAND_SECONDS) < 0.2,
		"she is up in %.2f s (the camp seat's standing curve, %.2f s)" % [took, BedroomAwakening.STAND_SECONDS])
	_expect(path[0].distance_to(seat) < 0.025 and head.distance_to(stand_eye) < 0.015 and movement.camera.global_position.distance_to(head) < 0.02 and step_max < 0.03,
		"  from the edge of the bed (%.1f cm) to the StandUp marker (%.1f cm), in steps of %.1f cm at most" % [path[0].distance_to(seat) * 100.0, head.distance_to(stand_eye) * 100.0, step_max * 100.0])
	_expect(root_moved < 0.001 and speed_max < 0.001, "  the body held still while she stands, with the key held down (%.2f mm)" % (root_moved * 1000.0))

	# Her own controls back, and the key still held: she starts walking from rest.
	var speeds: Array[float] = []
	for i: int in 8:
		await get_tree().physics_frame
		speeds.append(Vector2(player.velocity.x, player.velocity.z).length())
	Input.action_release(&"up")
	# The body's own acceleration from rest: about 0.09 m/s more each step at first.
	var ramp: bool = speeds[0] < 0.2
	for i: int in range(1, speeds.size()):
		ramp = ramp and speeds[i] >= speeds[i - 1] - 0.0001 and speeds[i] - speeds[i - 1] < 0.1
	_expect(ramp and speeds[speeds.size() - 1] > 0.2, "  then the key walks her on from rest, no sudden start (%s m/s)" % ", ".join(PackedStringArray(speeds.map(func(v: float) -> String: return "%.2f" % v))))
	var after: Dictionary = _player_state()
	after.erase("flashlight_on")
	var expected: Dictionary = before.duplicate()
	expected.erase("flashlight_on")
	_expect(_same_state(after, expected) and get_viewport().get_camera_3d() == movement.camera and not bool(door.get("is_open")),
		"  the usual controls: nothing frozen or held, the look free, the gestures off, the body's motion as it was, the door still shut%s" % _state_difference(after, expected))
	_expect(not bool(_torch().get("flashlight_on")), "  the torch stays off (a morning)")
	await _seconds(0.6)


# ============================================================
# INTERRUPTED
# ============================================================

func _check_interruptions() -> void:
	awakening.queue_free()
	await get_tree().process_frame
	await _seconds(0.3)
	var before: Dictionary = _player_state()

	# Lying, aborted (with the torch on before: it is given back).
	_torch_switch(true)
	var torch_before: Dictionary = _player_state()
	var shot: BedroomAwakening = await _fresh(10.0)
	shot.abort()
	await _frames(2)
	_expect_restored("stopped while she lies there (abort)", torch_before, shot)
	shot.queue_free()
	_torch_switch(false)

	# Lying, freed.
	shot = await _fresh(5.0)
	shot.queue_free()
	await _frames(2)
	_expect_restored("freed while she lies there", before, null)

	# Seated, aborted.
	shot = await _fresh(HANDOFF_AT)
	await _until(func() -> bool: return shot.phase == BedroomAwakening.Phase.SEATED, 3.0)
	_expect(shot.phase == BedroomAwakening.Phase.SEATED, "(seated again)")
	shot.abort()
	await _frames(2)
	_expect_restored("stopped while she sits (abort)", before, shot)
	shot.queue_free()

	# Standing, freed half way up.
	shot = await _fresh(HANDOFF_AT)
	await _until(func() -> bool: return shot.phase == BedroomAwakening.Phase.SEATED, 3.0)
	await _seconds(shot.input_grace_seconds + 0.1)
	Input.action_press(&"up")
	await _until(func() -> bool: return shot.phase == BedroomAwakening.Phase.STANDING, 1.0)
	await _seconds(1.2)
	_expect(shot.phase == BedroomAwakening.Phase.STANDING, "(standing up again)")
	shot.queue_free()
	await _frames(2)
	Input.action_release(&"up")
	_expect_restored("freed while she stands up", before, null)
	await _seconds(0.6)
	_expect(movement.camera.position.length() < 0.03, "  her eyes settle back on the body's head (%.1f cm)" % (movement.camera.position.length() * 100.0))

	# A tap: she stands up, then nothing more.
	shot = await _fresh(HANDOFF_AT)
	await _until(func() -> bool: return shot.phase == BedroomAwakening.Phase.SEATED, 3.0)
	await _seconds(shot.input_grace_seconds + 0.1)
	await get_tree().process_frame
	Input.action_press(&"up")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(&"up")
	await _until(func() -> bool: return shot.phase == BedroomAwakening.Phase.DONE, BedroomAwakening.STAND_SECONDS + 1.0)
	var root: Vector3 = player.global_position
	await _seconds(0.5)
	_expect(shot.phase == BedroomAwakening.Phase.DONE and player.global_position.distance_to(root) < 0.001, "a tap of a movement key stands her up and nothing more: no step after it")
	_expect_restored("after standing up from a tap", before, null)
	shot.queue_free()
	await get_tree().process_frame


## A new awakening, begun and put at `at` seconds on its clock.
func _fresh(at: float) -> BedroomAwakening:
	var shot: BedroomAwakening = BedroomAwakening.new()
	shot.autostart = false
	shot.connect("interrupted", _on_event.bind("interrupted"))
	events.erase("interrupted")
	add_child(shot)
	shot.begin()
	shot.seek(at)
	await _frames(3)
	return shot


func _expect_restored(when: String, before: Dictionary, shot: BedroomAwakening) -> void:
	var now: Dictionary = _player_state()
	var black_gone: bool = shot == null or not is_instance_valid(shot) or not shot.black_rect().visible
	_expect(_same_state(now, before) and get_viewport().get_camera_3d() == movement.camera and black_gone and (shot == null or events.has("interrupted")),
		"%s: the player is given back as before (their camera, unfrozen, nothing held or blocked, no look limits, no gesture, the torch as it was)%s" % [when, _state_difference(now, before)])


# ============================================================
# HELPERS
# ============================================================

func _record_frame() -> void:
	if not recording or awakening == null or not is_instance_valid(awakening):
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	frames.append({
		"camera": camera,
		"xform": camera.global_transform if camera != null else Transform3D(),
		"fov": camera.fov if camera != null else 0.0,
		"black": awakening.black_rect().color.a,
		"black_visible": awakening.black_rect().visible,
		"clock": awakening.clock,
		"phase": awakening.phase,
		"root": player.global_position,
		"door_open": bool(door.get("is_open")),
	})


func _on_event(signal_name: String) -> void:
	events[signal_name] = Time.get_ticks_usec()


func _player_state() -> Dictionary:
	return {
		"cutscene_frozen": player.cutscene_frozen,
		"view_locked": player.view_locked,
		"modal_ui_open": player.modal_ui_open,
		"movement_held": player.movement_held,
		"manual_save_blocked": player.manual_save_blocked,
		"gesture_direct": movement.gesture_direct,
		"gesture_offset": movement.gesture_offset.snappedf(0.0001),
		"gesture_pitch": snappedf(movement.gesture_pitch_degrees, 0.001),
		"gesture_roll": snappedf(movement.gesture_roll_degrees, 0.001),
		"look_limits": movement.has_look_limits(),
		"view_motion_still": movement.view_motion_still,
		"flashlight_on": bool(_torch().get("flashlight_on")),
	}


func _same_state(a: Dictionary, c: Dictionary) -> bool:
	return _state_difference(a, c).is_empty()


func _state_difference(a: Dictionary, c: Dictionary) -> String:
	var differences: PackedStringArray = PackedStringArray()
	for key: String in c:
		if a.get(key) != c[key]:
			differences.append("%s %s (was %s)" % [key, a.get(key), c[key]])
	return "" if differences.is_empty() else "; differs: " + ", ".join(differences)


func _torch() -> Node:
	return player.get("flashlight_controller") as Node


func _torch_switch(on: bool) -> void:
	_torch().call("restore_save_state", {"is_on": on})


func _player_rids() -> Array[RID]:
	var rids: Array[RID] = [player.get_rid()]
	return rids


func _interactable() -> Object:
	return (player.get("interaction_controller") as PlayerInteractionController).current_interactable


func _press_event(action: StringName) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)


func _mouse(relative: Vector2) -> InputEventMouseMotion:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.relative = relative
	return motion


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Waits until `condition` holds (checked every frame), at most `timeout` seconds; whether it did.
func _until(condition: Callable, timeout: float) -> bool:
	var started: int = Time.get_ticks_msec()
	while not bool(condition.call()):
		if Time.get_ticks_msec() - started > int(timeout * 1000.0):
			return false
		await get_tree().process_frame
	return true


## What is drawn under a node (the breath's vapour emitter left out: it is not part of a body, and it is checked on its own).
func _visible_geometry(root: Node) -> PackedStringArray:
	var shown: PackedStringArray = PackedStringArray()
	for node: Node in root.find_children("*", "GeometryInstance3D", true, false):
		if node.get_parent() is ColdBreath:
			continue
		if (node as GeometryInstance3D).is_visible_in_tree():
			shown.append(str(root.get_path_to(node)))
	return shown


func _brightness(image: Image) -> float:
	var total: float = 0.0
	var count: int = 0
	for gx: int in 32:
		for gy: int in 18:
			total += image.get_pixel(int((gx + 0.5) * image.get_width() / 32.0), int((gy + 0.5) * image.get_height() / 18.0)).get_luminance()
			count += 1
	return total / count


## The angle between two turns, in degrees (exact for small ones too: `Quaternion.get_angle` loses them to rounding).
func _angle(a: Basis, c: Basis) -> float:
	var q: Quaternion = (a.orthonormalized().inverse() * c.orthonormalized()).get_rotation_quaternion()
	return rad_to_deg(2.0 * atan2(Vector3(q.x, q.y, q.z).length(), absf(q.w)))


func _pitch(basis: Basis) -> float:
	return rad_to_deg(asin(clampf(-basis.z.normalized().y, -1.0, 1.0)))


## How far the picture is turned about its view against the room's verticals (as the review reports it).
func _roll(basis: Basis) -> float:
	return BedroomAwakening.roll_degrees(basis)


func _centre(node: Node) -> Vector3:
	var box: AABB = AABB()
	var first: bool = true
	var nodes: Array[Node] = [node]
	nodes.append_array(node.find_children("*", "MeshInstance3D", true, false))
	for item: Node in nodes:
		var mesh_node: MeshInstance3D = item as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			continue
		var world: AABB = mesh_node.global_transform * mesh_node.mesh.get_aabb()
		box = world if first else box.merge(world)
		first = false
	return box.get_center()



## The middle of the top of a node's meshes.
func _top_centre(node: Node) -> Vector3:
	var box: AABB = AABB()
	var first: bool = true
	var nodes: Array[Node] = [node]
	nodes.append_array(node.find_children("*", "MeshInstance3D", true, false))
	for item: Node in nodes:
		var mesh_node: MeshInstance3D = item as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			continue
		var world: AABB = mesh_node.global_transform * mesh_node.mesh.get_aabb()
		box = world if first else box.merge(world)
		first = false
	return box.get_center() + Vector3.UP * box.size.y * 0.45

## Whether a point is inside the picture of a camera at `pose` (75 degrees across, 16:9), in front of it.
func _in_view(pose: Transform3D, point: Vector3) -> bool:
	var local: Vector3 = pose.affine_inverse() * point
	if local.z >= -0.05:
		return false
	var half_x: float = tan(deg_to_rad(PlayerMovementController.BASE_FOV * 0.5))
	var half_y: float = half_x * 9.0 / 16.0
	return absf(local.x / -local.z) < half_x and absf(local.y / -local.z) < half_y


func _ray_hit(from: Vector3, to: Vector3) -> Vector3:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = _player_rids()
	var hit: Dictionary = house.get_world_3d().direct_space_state.intersect_ray(query)
	return hit["position"] if not hit.is_empty() else Vector3.INF


## The room's meshes as colliders on a layer of their own (what the eye must keep clear of, the soft ones too: the house's own collision has
## only boxes for the bed and none for the pillow or the blanket).
func _room_mesh_colliders() -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "ClearanceProbe"
	body.collision_layer = PROBE_LAYER
	body.collision_mask = 0
	add_child(body)
	for root_name: String in ["Bedroom", "Shell", "Doors"]:
		for node: Node in house.get_node(root_name).find_children("*", "MeshInstance3D", true, false):
			var mesh_node: MeshInstance3D = node as MeshInstance3D
			if mesh_node.mesh == null or not mesh_node.is_visible_in_tree():
				continue
			var shape: ConcavePolygonShape3D = mesh_node.mesh.create_trimesh_shape()
			if shape == null:
				continue
			shape.backface_collision = true
			var collider: CollisionShape3D = CollisionShape3D.new()
			collider.shape = shape
			body.add_child(collider)
			collider.global_transform = mesh_node.global_transform
	return body


func _clear(point: Vector3, radius: float, mask: int) -> bool:
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = radius
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis(), point)
	query.collision_mask = mask
	query.exclude = _player_rids()
	return house.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## The distance from a point to the nearest solid (to a millimetre, up to 30 cm).
func _clearance(point: Vector3, mask: int) -> float:
	var low: float = 0.0
	var high: float = 0.3
	if _clear(point, high, mask):
		return high
	for i: int in 9:
		var middle: float = (low + high) * 0.5
		if _clear(point, middle, mask):
			low = middle
		else:
			high = middle
	return low


## The triangles (house-local) of some meshes whose footprint meets a rect of the house's floor plan (x, z).
func _faces_near(mesh_nodes: Array[MeshInstance3D], rect: Rect2) -> PackedVector3Array:
	var kept: PackedVector3Array = PackedVector3Array()
	for mesh_node: MeshInstance3D in mesh_nodes:
		var to_house: Transform3D = house.global_transform.affine_inverse() * mesh_node.global_transform
		var faces: PackedVector3Array = mesh_node.mesh.get_faces()
		for i: int in range(0, faces.size(), 3):
			var a: Vector3 = to_house * faces[i]
			var b: Vector3 = to_house * faces[i + 1]
			var c: Vector3 = to_house * faces[i + 2]
			var footprint: Rect2 = Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z)).expand(Vector2(c.x, c.z))
			if footprint.intersects(rect, true):
				kept.append_array(PackedVector3Array([a, b, c]))
	return kept


## The highest of some (house-local) triangles straight under a house-local point (-INF if none).
func _surface_under(faces: PackedVector3Array, point: Vector3) -> float:
	var best: float = -INF
	var a: Vector3 = Vector3(point.x, 3.0, point.z)
	var c: Vector3 = Vector3(point.x, -1.0, point.z)
	for i: int in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.segment_intersects_triangle(a, c, faces[i], faces[i + 1], faces[i + 2])
		if hit != null:
			best = maxf(best, (hit as Vector3).y)
	return best


func _remember_user_files() -> void:
	_settings_stamp = FileAccess.get_modified_time(GameSettings.SETTINGS_PATH) if FileAccess.file_exists(GameSettings.SETTINGS_PATH) else -1
	_saves = _listing(SaveManager.save_directory)


func _check_user_files() -> void:
	var stamp: int = FileAccess.get_modified_time(GameSettings.SETTINGS_PATH) if FileAccess.file_exists(GameSettings.SETTINGS_PATH) else -1
	_expect(stamp == _settings_stamp and _listing(SaveManager.save_directory) == _saves, "the settings file and the saves folder are untouched")


func _listing(directory: String) -> Dictionary:
	var listing: Dictionary = {}
	if not DirAccess.dir_exists_absolute(directory):
		return listing
	for file_name: String in DirAccess.get_files_at(directory):
		listing[file_name] = FileAccess.get_modified_time(directory.path_join(file_name))
	return listing


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
		return

	test_failed = true
	print("FAIL - ", message)
