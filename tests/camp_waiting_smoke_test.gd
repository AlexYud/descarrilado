extends Node

## Sitting down to wait for Sophia and the cup that is not where it was (`CampWaiting`): the seat is offered only after Sophia's photograph has been put away and before the tower, until the wait has been had in the first
## clearing (her line said, saved `fig_camp_a_sat_done`; a shorter sit leaves it offered); Juliana walks to it and sits facing the fire
## with her view free within limits and her feet held; E or a movement key (or the story moving on) stands her up at once; waiting is never needed; the cup on Table B is on the ground by Sophia's empty seat only after the
## evening has gone on and only when neither place is in front of her eyes, once, saved, and gone with the table at the finale.
## Run it as a scene; it quits by itself with a non-zero exit code on failure.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_camp_waiting_smoke"
const TEST_SCENE_PATH: String = "res://tests/fig_clearing_test.tscn"

var test_failed: bool = false
var level: Node = null
var clearing: FigClearingSequence = null
var player: CharacterBody3D = null
var waiting: CampWaiting = null
var props: FigClearingProps = null
var dread: CampDread = null


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, TEST_SCENE_PATH, "camp_waiting_start", "SAVE_LOCATION_DREAM_INTRO")
	GameSettings.set_captions_enabled(true, false)
	await _load()
	await _run()
	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	print("CAMP_WAITING_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _load() -> void:
	if level != null:
		level.queue_free()
		await get_tree().process_frame
	level = (load(TEST_SCENE_PATH) as PackedScene).instantiate()
	add_child(level)
	for i: int in 4:
		await get_tree().physics_frame
	clearing = level.get_node("FigClearing")
	player = level.get_node("Player")
	props = clearing.dressing
	waiting = props.get_node("CampWaiting") as CampWaiting
	dread = clearing.get_node("CampDread") as CampDread
	waiting.line_seconds = 2.0
	waiting.done_seconds = 3.0
	waiting.linger_seconds = 9999.0
	waiting.input_grace_seconds = 0.2
	await get_tree().create_timer(0.3).timeout


func _seat() -> Vector3:
	return props.seats[1].global_position


func _place_by_seat(away: float) -> void:
	var seat: Vector3 = FigClearingProps.seat_top(1, 0.0) + clearing.global_position
	var fire: Vector3 = clearing.fire.global_position
	var out: Vector3 = Vector3(seat.x - fire.x, 0.0, seat.z - fire.z).normalized()
	player.global_position = Vector3(seat.x, 0.9, seat.z) + out * away
	player.velocity = Vector3.ZERO


func _look_away_from(point: Vector3) -> void:
	var movement: PlayerMovementController = player.movement_controller
	var cam: Vector3 = movement.camera.global_position
	var flat: Vector2 = Vector2(point.x - cam.x, point.z - cam.z)
	movement.look_yaw = rad_to_deg(atan2(flat.x, -flat.y)) + 180.0
	movement.look_pitch = 0.0


func _look_at(point: Vector3) -> void:
	var movement: PlayerMovementController = player.movement_controller
	var cam: Vector3 = movement.camera.global_position
	var flat: Vector2 = Vector2(point.x - cam.x, point.z - cam.z)
	movement.look_yaw = rad_to_deg(atan2(flat.x, -flat.y))
	movement.look_pitch = rad_to_deg(atan2(cam.y - point.y, flat.length()))


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame
	var release: InputEventAction = InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	await get_tree().process_frame


func _run() -> void:
	var fire: CampfireFire = clearing.fire
	# 1. From her arrival the log is offered, Sophia's photograph read or not.
	_place_by_seat(-1.3)
	await get_tree().physics_frame
	_expect(waiting.sit_interactable != null and tr(waiting.sit_interactable.prompt_text) == "Sit", "the log south of the fire offers 'Sit' (%s)" % tr(waiting.sit_interactable.prompt_text))
	_expect(waiting.sit_interactable.can_interact(player), "offered from her arrival, before Sophia's photograph has been put away")
	_expect(props.cup != null and not props.cup_moved and props.cup.position.distance_to(props.to_local(props.cup_table_position())) < 0.01, "the cup stands on Table B by the thermos")
	var thermos_gap: float = props.cup.global_position.distance_to(props.thermos.global_position)
	_expect(thermos_gap > 0.2 and thermos_gap < 0.7, "near the thermos but not on it (%.2f m)" % thermos_gap)
	SaveManager.set_state_value(&"puzzles", &"fig_departure_done", true)
	_expect(waiting.sit_interactable.can_interact(player), "and after it, still offered")
	# The route is read from where she stands: the fire's side, behind the log within its length, beyond its end.
	var here: Dictionary = waiting.plan_route(player.global_position)
	var behind: Dictionary = waiting.plan_route(waiting._point(-1.0, 0.1))
	var beyond: Dictionary = waiting.plan_route(waiting._point(-0.6, 1.4))
	var beside: Dictionary = waiting.plan_route(waiting._point(0.7, 1.4))
	_expect(here["route"] == CampWaiting.Route.FRONT and behind["route"] == CampWaiting.Route.STEP_OVER and beyond["route"] == CampWaiting.Route.AROUND and beside["route"] == CampWaiting.Route.FRONT, "the route follows the geometry: front, step over from behind, round the end, front from the side")

	# 2. Sitting: she walks to the log, lowers herself, faces the fire; the feet are held and the mouse is free.
	var standing_eye: float = player.movement_controller.camera.global_position.y
	waiting.sit_interactable.interact(player)
	var waited: float = 0.0
	var highest_look: float = 90.0
	while not waiting.seated and waited < 25.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		highest_look = minf(highest_look, float(player.movement_controller.look_pitch))
	_expect(highest_look > -3.0, "she never looks up at the sky on the way (the highest the view went: %.0f degrees down)" % highest_look)
	_expect(waiting.seated and player.movement_held and waiting.route == CampWaiting.Route.FRONT, "she sits from the fire's side (%.1f s in all)" % waited)
	_expect(not player.view_locked and not player.cutscene_frozen, "the view is not locked (the mouse is hers)")
	await get_tree().create_timer(0.5).timeout
	var camera: Camera3D = player.movement_controller.camera
	var seat: Vector3 = FigClearingProps.seat_top(1, 0.0) + clearing.global_position
	var seated_eye: float = camera.global_position.y
	_expect(seated_eye < standing_eye - 0.3 and seated_eye > seat.y + 0.4, "the eyes are lowered over the log (%.2f from %.2f; the log top is %.2f)" % [seated_eye, standing_eye, seat.y])
	var over: float = Vector2(camera.global_position.x - seat.x, camera.global_position.z - seat.z).length()
	_expect(over < 0.5, "over the log, not behind or inside it (%.2f m from its middle)" % over)
	var to_fire: Vector3 = clearing.fire.global_position - camera.global_position
	var flat_forward: Vector3 = Vector3(-camera.global_basis.z.x, 0.0, -camera.global_basis.z.z).normalized()
	var facing: float = flat_forward.angle_to(Vector3(to_fire.x, 0.0, to_fire.z).normalized())
	_expect(rad_to_deg(facing) < 4.0, "she faces the fire itself, not beside it (%.1f degrees off)" % rad_to_deg(facing))
	var flames: Vector3 = clearing.fire.global_position + Vector3.UP * 0.45
	var pitch_error: float = rad_to_deg((-camera.global_basis.z).angle_to((flames - camera.global_position).normalized()))
	_expect(pitch_error < 6.0, "and her eyes are on the flames (%.1f degrees off)" % pitch_error)
	var empty_seat: Vector3 = props.seats[2].global_position
	var angle_to_empty: float = rad_to_deg((-camera.global_basis.z).angle_to((empty_seat - camera.global_position).normalized()))
	_expect(angle_to_empty < camera.fov * 0.9, "Sophia's empty log is in the picture (%.0f degrees from the middle, fov %.0f)" % [angle_to_empty, camera.fov])
	var spot: Vector3 = player.global_position
	await get_tree().create_timer(0.6).timeout
	await _press(&"up")
	await _press(&"interact")
	_expect(waiting.phase == CampWaiting.Phase.STANDING, "a movement key begins the standing (and a second press does not overlap it)")
	var low_eye: float = camera.global_position.y
	await get_tree().create_timer(1.0).timeout
	_expect(camera.global_position.y > low_eye + 0.02 and camera.global_position.y < standing_eye - 0.05, "the eyes rise gradually (%.2f -> %.2f)" % [low_eye, camera.global_position.y])
	await _until(func() -> bool: return waiting.phase == CampWaiting.Phase.NONE, 6.0)
	_expect(not waiting.seated and not player.movement_held, "and then her feet are hers again")
	_expect(player.global_position.distance_to(spot) < 0.8, "she did not slide anywhere")
	await get_tree().create_timer(0.8).timeout
	_expect(camera.global_position.y > standing_eye - 0.15, "the view is back at standing height (%.2f)" % camera.global_position.y)
	_expect(player.movement_controller.gesture_offset.length() < 0.001 and not player.movement_controller.gesture_direct, "no gesture is left held")
	_expect(not dread.waiting, "the evening no longer passes faster")

	# 3. Free look within limits, E stands her up, the wait is counted for the one line and the saved fact.
	_place_by_seat(1.1)
	await get_tree().physics_frame
	waiting.sit_interactable.interact(player)
	await get_tree().physics_frame
	var crossed: Array[bool] = [false]
	waited = 0.0
	while not waiting.seated and waited < 25.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if not player.get_node("CollisionShape3D").disabled == false:
			crossed[0] = true
	_expect(waiting.seated and waiting.route == CampWaiting.Route.STEP_OVER and waited > 5.0, "from behind the log she steps over it and sits (%.1f s in all)" % waited)
	_expect(crossed[0], "her body's collision was off while she crossed")
	_expect(not player.get_node("CollisionShape3D").disabled, "and is back on once she is seated")
	var fire_side: Vector3 = Vector3(player.global_position.x - waiting._seat_flat.x, 0.0, player.global_position.z - waiting._seat_flat.z)
	_expect(fire_side.dot(waiting._forward) > 0.3, "she ends on the fire's side of the log (%.2f m)" % fire_side.dot(waiting._forward))
	await get_tree().create_timer(0.3).timeout
	var movement: PlayerMovementController = player.movement_controller
	var face: float = waiting._face_yaw
	movement.look_yaw = face + 170.0
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(absf(wrapf(movement.look_yaw - face, -180.0, 180.0)) <= waiting.look_range_degrees + 0.5, "she cannot turn right round (%.0f degrees at most)" % waiting.look_range_degrees)
	movement.look_yaw = face + 40.0
	movement.look_pitch = -20.0
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(absf(movement.look_yaw - (face + 40.0)) < 0.5 and absf(movement.look_pitch + 20.0) < 0.5, "she can look about freely inside the limits")
	_expect(dread.waiting, "the evening passes faster while she sits")
	var events: Array[StringName] = []
	waiting.audio_event.connect(func(event: StringName) -> void: events.append(event))
	await get_tree().create_timer(waiting.done_seconds + 0.5).timeout
	_expect(events.has(&"waiting_line") and bool(SaveManager.get_state_value(&"puzzles", &"fig_camp_waited", false)), "after a while she says her line and the wait is saved")
	_expect(tr(CampWaiting.LINE_WAITING) == "Five minutes...", "the line is 'Five minutes...' (%s)" % tr(CampWaiting.LINE_WAITING))
	await _press(&"interact")
	await _until(func() -> bool: return waiting.phase == CampWaiting.Phase.NONE, 6.0)
	_expect(not waiting.seated and not player.movement_held, "E stands her up")
	_expect(not player.view_locked and not player.cutscene_frozen, "and she is as she was")
	_expect(bool(SaveManager.get_state_value(&"puzzles", &"fig_camp_a_sat_done", false)) and not bool(SaveManager.get_state_value(&"puzzles", &"fig_camp_b_sat_done", false)), "the wait (her line said) is saved for the first clearing only (fig_camp_a_sat_done)")
	_expect(not waiting.sit_interactable.can_interact(player), "and the log offers nothing more in this evening")
	# (The earlier sits, stood up before her line, left it offered. As a new playthrough would have it, for what follows:)
	SaveManager.set_state_value(&"puzzles", &"fig_camp_a_sat_done", false)
	_expect(waiting.sit_interactable.can_interact(player), "(not done: offered)")

	# 4. The story moving on stands her up at once.
	_place_by_seat(-1.0)
	await get_tree().physics_frame
	waiting.sit_interactable.interact(player)
	waited = 0.0
	while not waiting.seated and waited < 25.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	await get_tree().create_timer(0.6).timeout
	SaveManager.set_state_value(&"puzzles", &"fig_tower_cinematic_done", true)
	await get_tree().create_timer(0.3).timeout
	_expect(waiting.phase == CampWaiting.Phase.STANDING, "the story moving on stands her up the proper way, not with a snap")
	await _until(func() -> bool: return waiting.phase == CampWaiting.Phase.NONE, 6.0)
	_expect(not waiting.seated and not player.movement_held and not waiting.sit_interactable.can_interact(player), "once the tower has been played she is stood up and the seat offers nothing")
	SaveManager.set_state_value(&"puzzles", &"fig_tower_cinematic_done", false)

	# 5. The cup: never while it is looked at, once the evening has gone on, upright by Sophia's empty log, saved.
	var table_at: Vector3 = props.cup_table_position()
	var seat_at: Vector3 = props.cup_seat_position()
	_expect(seat_at.distance_to(props.seats[2].global_position) < 0.7 and seat_at.y < 0.2, "the place is on the ground by Sophia's empty log (%.2f m from it)" % seat_at.distance_to(props.seats[2].global_position))
	waiting.linger_seconds = 0.5
	dread.camp_time = 1.0
	_place_by_seat(3.0)
	_look_at(table_at)
	await get_tree().create_timer(1.2).timeout
	_expect(not props.cup_moved, "while the cup is in front of her eyes it does not move")
	_look_at(seat_at)
	await get_tree().create_timer(1.2).timeout
	_expect(not props.cup_moved, "nor while she looks at the place it would be found")
	_look_away_from((table_at + seat_at) * 0.5)
	await get_tree().create_timer(1.2).timeout
	_expect(props.cup_moved and bool(SaveManager.get_state_value(&"puzzles", &"fig_camp_cup_moved", false)), "with both places out of sight it changes, and it is saved")
	_expect(props.cup.global_position.distance_to(seat_at) < 0.05 and absf(props.cup.global_basis.y.dot(Vector3.UP)) > 0.99, "the cup stands upright on the ground by Sophia's empty log")
	_expect(props.cup.global_position.distance_to(props.seats[2].global_position) < 0.7 and props.cup.global_position.distance_to(clearing.fire.global_position) > 0.8, "not in the fire, not under anything")
	var placed: Vector3 = props.cup.global_position
	await get_tree().create_timer(1.0).timeout
	_expect(props.cup.global_position.is_equal_approx(placed) and props.find_children("Cup", "", false, false).size() == 1, "it never moves again and is never doubled")
	var emitted: Array[bool] = [false]
	waiting.cup_moved.connect(func() -> void: emitted[0] = true)
	await get_tree().create_timer(0.8).timeout
	_expect(not emitted[0], "the change is not signalled twice")

	# 6. A loaded game keeps it, and the finale clears the log table (cup included) as it always did.
	await _load()
	_expect(props.cup_moved and props.cup.global_position.distance_to(props.cup_seat_position()) < 0.05, "a loaded game shows the cup where it was left")
	props.clear_log_table()
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(props.cup == null and props.find_children("Cup", "", false, false).is_empty() and props.thermos == null and props.lockbox == null, "the finale's clearing of the log table takes the cup too")
	_expect(props.seats[2].global_position.is_equal_approx(Vector3(1.45, 0.0, 4.35)), "Sophia's empty log is exactly where it always was")

	# 7. A cup still on the table at the finale goes with the table; the changed save is not applied once the table is cleared.
	SaveManager.set_state_value(&"puzzles", &"fig_camp_cup_moved", false)
	SaveManager.set_state_value(&"puzzles", &"fig_camp_waited", false)
	await _load()
	_expect(not props.cup_moved and props.cup != null, "a game saved before the change has the cup on the table")
	props.clear_log_table()
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(props.cup == null, "and clearing the table takes it")


func _until(condition: Callable, timeout_seconds: float) -> void:
	var waited: float = 0.0
	while not bool(condition.call()) and waited < timeout_seconds:
		await get_tree().process_frame
		waited += get_process_delta_time()


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
		return
	test_failed = true
	push_error("FAIL - " + message)
	print("FAIL - ", message)
