extends Node

## The small animal that crosses the trail in her torch's beam (`TrailAnimalCrossing`, played by the `ForestDirector`), in the real dream intro at night, walked into with the real
## controls (the `up` and `sprint` actions, her view kept on the trail ahead). The plan is forced onto the descent below the tower (`animal_tower_descent`).
## Walking: armed as she walks into the stretch; a rustle in the cover 5 to 7 m ahead of her with the crossing in her beam (`began`), the animal made hidden there and shown
## `emerge_delay` later, out of the cover at the trail's side; it bounds across, never backwards and never faster than its dash, on its line across the trail; in a game whose draw
## says so it stops in the middle, in her light, and goes on; it runs on into the far cover, where it is hidden and gone, with a rustle there; its paws patter as it runs; it has no
## body (nothing to bump into) and she walks on at her own pace; only its own rustles and patters play; nothing of it is left after; the spot is played. A save and a load keep that,
## and walking the stretch again plays nothing. Sprinting: it starts further ahead and never stops. The torch off all the way: nothing, and the spot is let go. Held (a scene has her):
## nothing starts, and once she is free it does. A teleport while it waits ends it and leaves the spot open; a teleport while it runs hides it at once. Run it as a scene (it needs a
## renderer: not `--headless`); it quits by itself with a non-zero exit code on failure.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_trail_animal_smoke"
const SPOT: String = "animal_tower_descent"
## Her look along the trail (degrees down): the trail a few metres ahead in the beam.
const PITCH: float = 11.0
const FRAME_SLACK: float = 0.02

var test_failed: bool = false
var level: Node = null
var terrain: Terrain3D = null
var player: CharacterBody3D = null
var movement: PlayerMovementController = null
var director: ForestDirector = null
var crossing: TrailAnimalCrossing = null
var light: Node = null
var spot: ForestDirector.Spot = null

var _began: int = 0
var _ended: Array[StringName] = []
var _pitch: float = PITCH


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	# Heard by nobody (the sounds still play and finish).
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), true)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "trail_animal_start", "SAVE_LOCATION_DREAM_INTRO")
	level = (load(DREAM_INTRO) as PackedScene).instantiate()
	add_child(level)
	for i: int in 30:
		await get_tree().process_frame
	level.get_node("DreamIntroController").call("skip_opening")
	for i: int in 30:
		await get_tree().process_frame
	await _run()
	Input.action_release(&"up")
	Input.action_release(&"sprint")
	player.set("dialogue_frozen", false)
	SaveManager.delete_slot(1)
	print("TRAIL_ANIMAL_CROSSING_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _run() -> void:
	terrain = level.get_node("Terrain3D") as Terrain3D
	player = get_tree().get_first_node_in_group(&"player") as CharacterBody3D
	movement = player.get("movement_controller") as PlayerMovementController
	movement.end_cutscene_camera_control()
	player.set("cutscene_frozen", false)
	light = player.get("flashlight_controller")
	director = level.get_node_or_null("Scenery/TrailEncounters/ForestDirector") as ForestDirector
	crossing = level.get_node_or_null("Scenery/TrailEncounters/AnimalCrossing") as TrailAnimalCrossing
	_expect(director != null and crossing != null and director.animal_crossing == crossing, "the animal and its director are in the dream intro")
	if director == null or crossing == null:
		return
	spot = director.spot(SPOT)
	_expect(spot != null and spot.crossings.size() >= 3, "its spot, with its crossings")
	if spot == null:
		return
	_expect(crossing.directed and not crossing.is_processing() and crossing.state == TrailAnimalCrossing.State.IDLE and crossing.animal == null, "directed, idle, nothing of it there")
	_expect(TrailAnimalCrossing._fur != null and TrailAnimalCrossing.placeholders_ready(), "its look and its sounds were made as the scene loaded")
	crossing.began.connect(func() -> void: _began += 1)
	crossing.ended.connect(func(reason: StringName) -> void: _ended.append(reason))
	_torch(true)

	var stops: int = _seed_where(true)
	_expect(stops > 0, "a seed whose draw has it stop (%d)" % stops)
	await _walking(stops)
	await _no_repeat()
	await _sprinting(stops)
	await _torch_off()
	await _held()
	await _teleports()


## The first seed from 1 whose draw for this spot has it stop (`pauses`) or not (-1 if none): the same draws as `TrailAnimalCrossing.run_on`.
func _seed_where(pauses: bool) -> int:
	for seed_value: int in range(1, 400):
		director.restart(seed_value)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = director._variant(SPOT)
		rng.randi_range(0, spot.crossings.size() - 1)
		rng.randf()
		if (rng.randf() < crossing.pause_chance) == pauses:
			return seed_value
	return -1


func _restart_with(seed_value: int) -> void:
	director.restart(seed_value)
	_expect(director.force(SPOT, ForestDirector.ANIMAL), "forced: the animal at %s (seed %d)" % [SPOT, seed_value])


# ============================================================
# WALKING INTO IT
# ============================================================

func _walking(seed_value: int) -> void:
	_restart_with(seed_value)
	await _place(spot.start - 7.0)
	var began: int = _began
	_ended.clear()
	Input.action_press(&"up")
	await _steer_until(func() -> bool: return crossing.state == TrailAnimalCrossing.State.ARMED, 12.0)
	_expect(crossing.state == TrailAnimalCrossing.State.ARMED and spot.project(_here()).x >= spot.start - 0.5, "armed as she walks into the stretch (%.1f m along)" % spot.project(_here()).x)
	await _steer_until(func() -> bool: return _began > began, 16.0)
	if _began == began:
		Input.action_release(&"up")
		_expect(false, "it begins as she walks on")
		return
	# (What it was as it began is noted now and said after the run: nothing of the test's own (its printing) in the frames it is timed on.)
	var middle_arc: float = crossing.crossing.x + spot.arcs[0]
	var lead: float = middle_arc - spot.project(_here()).x
	var lit: bool = crossing.in_beam(player, crossing._middle)
	var made_hidden: bool = crossing.animal != null and not crossing.animal.visible
	var reach_from: float = crossing.crossing.y if crossing.from_right else crossing.crossing.z
	var reach_to: float = crossing.crossing.z if crossing.from_right else crossing.crossing.y
	var waits_at: float = spot.project(crossing._flat(crossing._s_start)).y
	var will_pause: bool = crossing.will_pause

	# (Its own clock: the rustle began at `_state_clock`. The longest frame from the one it began in, on.)
	var rustle_clock: float = crossing._state_clock
	var longest: float = get_process_delta_time()
	var longest_at: String = "the frame after the rustle"
	var began_at: float = _now()
	var shown_at: float = -1.0
	var emerge: float = -1.0
	var last_s: float = -INF
	var worst_step: float = 0.0
	var off_line: float = 0.0
	var backwards: bool = false
	var first_lateral: float = -1.0
	var last_lateral: float = -1.0
	var paused_for: float = 0.0
	var pause_s: float = INF
	var paused_in_light: bool = false
	var slowest: float = INF
	var bodies: int = 0
	var sounds: Dictionary = {}
	var gone_null: bool = true
	while crossing.playing and _now() - began_at < 10.0:
		await get_tree().process_frame
		var delta: float = get_process_delta_time()
		if delta > longest:
			longest = delta
			longest_at = "%.2f s in (%s)" % [_now() - began_at, TrailAnimalCrossing.State.keys()[int(crossing.state)]]
		_steer()
		_note_sounds(sounds)
		if crossing.animal != null and crossing.animal.visible:
			if shown_at < 0.0:
				shown_at = _now()
				emerge = crossing._state_clock - rustle_clock
				bodies = crossing.animal.find_children("*", "CollisionObject3D", true, false).size()
			var at: Vector2 = Vector2(crossing.animal.global_position.x, crossing.animal.global_position.z)
			var on_trail: Vector2 = spot.project(at)
			off_line = maxf(off_line, absf((at - crossing._middle).cross(crossing._direction)))
			if first_lateral < 0.0:
				first_lateral = on_trail.y
			last_lateral = on_trail.y
			if last_s > -INF:
				backwards = backwards or crossing._s < last_s - 0.0001
				worst_step = maxf(worst_step, (crossing._s - last_s) - crossing.run_speed * delta)
			last_s = crossing._s
			slowest = minf(slowest, Vector2(player.velocity.x, player.velocity.z).length())
		if crossing.state == TrailAnimalCrossing.State.PAUSED:
			if paused_for == 0.0:
				pause_s = crossing._s
				paused_in_light = crossing.in_beam(player, crossing._flat(crossing._s))
			paused_for += delta
		if crossing.state == TrailAnimalCrossing.State.GONE:
			gone_null = gone_null and crossing.animal == null
	Input.action_release(&"up")

	_expect(_began == began + 1, "it begins as she walks on")
	_expect(lead >= crossing.lead_walk.x - 0.3 and lead <= crossing.lead_walk.y + 0.3, "the crossing %.1f m ahead of her as it begins (walking: %.1f to %.1f)" % [lead, crossing.lead_walk.x, crossing.lead_walk.y])
	_expect(lit, "the crossing in her beam's bright middle")
	_expect(made_hidden, "the animal made, hidden")
	_expect(waits_at >= reach_from - 0.3, "where it waits is in the cover, %.1f m from the trail's middle" % waits_at)
	_expect(will_pause, "this game's draw has it stop")
	_expect(shown_at > 0.0 and emerge >= crossing.emerge_delay and emerge < crossing.emerge_delay + 0.06, "it comes out %.2f s after the rustle (%.2f)" % [emerge, crossing.emerge_delay])
	_expect(longest < 0.1, "no hitch while it runs: the longest frame %.0f ms (%s)" % [longest * 1000.0, longest_at])
	_expect(first_lateral >= reach_from - 0.3, "out of the cover at the trail's side (%.1f m from its middle)" % first_lateral)
	_expect(not backwards and worst_step < FRAME_SLACK, "across, never backwards, never faster than its dash (worst step over it: %.3f)" % worst_step)
	var tangent: Vector2 = (spot.point_at(middle_arc + 0.5) - spot.point_at(middle_arc - 0.5)).normalized()
	_expect(off_line < 0.02 and spot.project(crossing._middle).y < 0.3 and absf(crossing._direction.dot(tangent)) < 0.05,
		"on its line straight across the trail, through its middle (at most %.3f m off the line)" % off_line)
	_expect(last_lateral >= reach_to + crossing.exit_depth - 0.4, "on into the far cover before it is gone (%.1f m from the trail's middle; its cover from %.1f)" % [last_lateral, reach_to])
	_expect(paused_for >= crossing.pause_seconds.x - 0.1 and absf(pause_s - crossing._pause_s) < 0.01 and paused_in_light, "it stopped in the middle, in her light, for %.2f s" % paused_for)
	_expect(bodies == 0, "it has no body (nothing to bump into)")
	_expect(slowest >= 1.15, "she walks on at her own pace while it runs (slowest %.2f)" % slowest)
	_expect(gone_null, "gone: hidden and freed at once")
	var counts: Dictionary = _sound_counts(sounds)
	_expect(int(counts["rustle"]) == 2 and int(counts["patter"]) >= 3 and int(counts["other"]) == 0, "its sounds: a rustle where it waits and one where it goes, %d patters, nothing else (%s)" % [int(counts["patter"]), str(counts)])
	_expect(int(counts["near_start"]) >= 1 and int(counts["near_end"]) >= 1, "the rustles in the cover either side")
	_expect(_ended == [&"done"] and director.outcome(SPOT) == "played:animal", "ended (%s), the spot played (%s)" % [str(_ended), director.outcome(SPOT)])
	await _wait(1.2)
	_expect(crossing.get_child_count() == 0 and crossing.animal == null and not crossing.is_processing() and not director.is_busy(), "nothing of it left (%d), idle" % crossing.get_child_count())


func _no_repeat() -> void:
	_expect(SaveManager.save_active_game() == OK, "the game saves")
	SaveManager.load_slot(1)
	await _wait(0.3)
	_expect(director.outcome(SPOT) == "played:animal", "after a load the spot is still played")
	var began: int = _began
	await _place(spot.start - 7.0)
	Input.action_press(&"up")
	await _steer_until(func() -> bool: return spot.project(_here()).x > spot.finish + 6.0, 24.0)
	Input.action_release(&"up")
	_expect(_began == began and crossing.state == TrailAnimalCrossing.State.IDLE, "walked through the stretch again: nothing")


# ============================================================
# RUNNING INTO IT, THE TORCH OFF, HELD
# ============================================================

func _sprinting(seed_value: int) -> void:
	_restart_with(seed_value)
	await _place(spot.start - 9.0)
	var began: int = _began
	_ended.clear()
	Input.action_press(&"up")
	Input.action_press(&"sprint")
	await _steer_until(func() -> bool: return _began > began, 16.0)
	var her_speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	var lead: float = crossing.crossing.x + spot.arcs[0] - spot.project(_here()).x
	_expect(_began == began + 1 and her_speed > crossing.running_speed, "running (%.1f m/s), it begins" % her_speed)
	_expect(lead >= crossing.lead_run.x - 0.5 and lead <= crossing.lead_run.y + 0.5, "further ahead: %.1f m (running: %.1f to %.1f)" % [lead, crossing.lead_run.x, crossing.lead_run.y])
	var stopped: bool = false
	var seen: bool = false
	var t: float = 0.0
	while crossing.playing and t < 10.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		_steer()
		stopped = stopped or crossing.state == TrailAnimalCrossing.State.PAUSED
		seen = seen or (crossing.animal != null and crossing.animal.visible)
	Input.action_release(&"up")
	Input.action_release(&"sprint")
	_expect(crossing.will_pause and not stopped and seen, "the same draw, and with her running it never stops")
	_expect(_ended == [&"done"] and director.outcome(SPOT) == "played:animal", "across and gone (%s, %s)" % [str(_ended), director.outcome(SPOT)])
	await _wait(1.2)
	_expect(crossing.get_child_count() == 0, "nothing left")


func _torch_off() -> void:
	_restart_with(1)
	_torch(false)
	await _place(spot.start - 7.0)
	var began: int = _began
	_ended.clear()
	Input.action_press(&"up")
	await _steer_until(func() -> bool: return spot.project(_here()).x > spot.finish + 4.0 and not crossing.playing, 30.0)
	Input.action_release(&"up")
	_expect(_began == began and _ended == [&"passed"] and director.outcome(SPOT) == "passed", "her torch off all the way: nothing, and the spot is let go (%s, %s)" % [str(_ended), director.outcome(SPOT)])
	_torch(true)


func _held() -> void:
	_restart_with(1)
	await _place(spot.start - 7.0)
	var began: int = _began
	# Walked in with her light up in the branches (nothing in it), to a stop with a crossing a few metres ahead.
	_pitch = -35.0
	Input.action_press(&"up")
	await _steer_until(func() -> bool:
		return crossing.state == TrailAnimalCrossing.State.ARMED and crossing._prefer < crossing._crossings.size() \
			and crossing._crossings[crossing._prefer].x + spot.arcs[0] - spot.project(_here()).x <= 6.2, 20.0)
	Input.action_release(&"up")
	await _wait(0.6)
	var ahead: float = crossing._crossings[mini(crossing._prefer, crossing._crossings.size() - 1)].x + spot.arcs[0] - spot.project(_here()).x
	_expect(crossing.state == TrailAnimalCrossing.State.ARMED and _began == began, "stopped %.1f m short of a crossing, her light in the branches: nothing yet" % ahead)
	# A scene has her; her light comes down onto the crossing: nothing while she is held.
	player.set("dialogue_frozen", true)
	_pitch = PITCH
	_steer()
	await _hold_steer(1.5)
	_expect(not TrailEncounter.player_is_free(player) and _began == began and crossing.state == TrailAnimalCrossing.State.ARMED, "held by a scene, the crossing in her light: nothing starts")
	player.set("dialogue_frozen", false)
	var t: float = 0.0
	while t < 2.0 and _began == began:
		await get_tree().process_frame
		t += get_process_delta_time()
		_steer()
	_expect(_began == began + 1, "free again: it begins (%.2f s later)" % t)
	await _until(func() -> bool: return not crossing.playing, 8.0)
	await _wait(0.5)


func _teleports() -> void:
	# Waiting (armed, her light in the branches): taken somewhere else in an instant: it ends, the spot stays open.
	_restart_with(1)
	await _place(spot.start - 7.0)
	_ended.clear()
	_pitch = -35.0
	Input.action_press(&"up")
	await _steer_until(func() -> bool: return crossing.state == TrailAnimalCrossing.State.ARMED, 12.0)
	Input.action_release(&"up")
	var far: ForestDirector.Spot = director.spot("north_first_bend")
	var there: Vector2 = far.point_at(30.0)
	player.global_position = Vector3(there.x, terrain.data.get_height(Vector3(there.x, 0.0, there.y)) + 0.9, there.y)
	player.velocity = Vector3.ZERO
	await _wait(0.4)
	_expect(_ended == [&"interrupted"] and director.outcome(SPOT) == "" and crossing.state == TrailAnimalCrossing.State.IDLE, "armed, then taken away in an instant: it ends and the spot stays open (%s, '%s')" % [str(_ended), director.outcome(SPOT)])

	# Running: taken away in an instant: hidden at once.
	_restart_with(1)
	_pitch = PITCH
	await _place(spot.start - 7.0)
	_ended.clear()
	Input.action_press(&"up")
	await _steer_until(func() -> bool: return crossing.animal != null and crossing.animal.visible, 20.0)
	Input.action_release(&"up")
	var was_seen: bool = crossing.animal != null and crossing.animal.visible
	player.global_position = Vector3(there.x, terrain.data.get_height(Vector3(there.x, 0.0, there.y)) + 0.9, there.y)
	player.velocity = Vector3.ZERO
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(was_seen and crossing.animal == null and not crossing.playing and _ended == [&"interrupted"], "running, then she is taken away in an instant: it is gone at once (%s)" % str(_ended))
	_expect(director.outcome(SPOT) == "played:animal", "it had begun: the spot is played")
	await _wait(0.3)
	_expect(crossing.get_child_count() == 0, "nothing of it left (%d)" % crossing.get_child_count())


# ============================================================
# HELPERS
# ============================================================

## Notes each new sound of the animal's (by instance id): its kind (by stream) and where it is from (near the run's start or end).
func _note_sounds(sounds: Dictionary) -> void:
	for child: Node in crossing.get_children():
		var sound: AudioStreamPlayer3D = child as AudioStreamPlayer3D
		if sound == null or sounds.has(sound.get_instance_id()):
			continue
		var kind: String = "other"
		if crossing._rustles.has(sound.stream):
			kind = "rustle"
		elif crossing._patters.has(sound.stream):
			kind = "patter"
		var at: Vector2 = Vector2(sound.global_position.x, sound.global_position.z)
		sounds[sound.get_instance_id()] = {"kind": kind, "start": at.distance_to(crossing._flat(crossing._s_start)) < 0.8, "end": at.distance_to(crossing._flat(crossing._s_cover_far + 0.4)) < 0.8}


func _sound_counts(sounds: Dictionary) -> Dictionary:
	var counts: Dictionary = {"rustle": 0, "patter": 0, "other": 0, "near_start": 0, "near_end": 0}
	for entry: Dictionary in sounds.values():
		counts[entry["kind"]] = int(counts[entry["kind"]]) + 1
		if String(entry["kind"]) == "rustle":
			counts["near_start"] = int(counts["near_start"]) + (1 if bool(entry["start"]) else 0)
			counts["near_end"] = int(counts["near_end"]) + (1 if bool(entry["end"]) else 0)
	return counts


func _torch(on: bool) -> void:
	if light != null and bool(light.get("flashlight_on")) != on:
		light.call("turn_on" if on else "turn_off")


## Puts her on the spot's route `arc` metres along it, facing on along it, and waits out the director's settling after a move.
func _place(arc: float) -> void:
	Input.action_release(&"up")
	Input.action_release(&"sprint")
	var p: Vector2 = spot.point_at(arc)
	player.global_position = Vector3(p.x, terrain.data.get_height(Vector3(p.x, 0.0, p.y)) + 0.9, p.y)
	player.velocity = Vector3.ZERO
	_steer()
	await _wait(director.settle_seconds + 0.5)


## Her view on the trail 4 m ahead of her, `_pitch` down.
func _steer() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var here: Vector2 = _here()
	var ahead: Vector2 = spot.point_at(spot.project(here).x + 4.0)
	var d: Vector2 = ahead - Vector2(camera.global_position.x, camera.global_position.z)
	movement.look_yaw = -rad_to_deg(atan2(-d.x, -d.y) - player.global_rotation.y)
	movement.look_pitch = _pitch


func _steer_until(condition: Callable, seconds: float) -> void:
	var t: float = 0.0
	while t < seconds and not bool(condition.call()):
		await get_tree().process_frame
		t += get_process_delta_time()
		_steer()


func _hold_steer(seconds: float) -> void:
	var t: float = 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
		_steer()


func _until(condition: Callable, seconds: float) -> void:
	var t: float = 0.0
	while t < seconds and not bool(condition.call()):
		await get_tree().process_frame
		t += get_process_delta_time()


func _here() -> Vector2:
	return Vector2(player.global_position.x, player.global_position.z)


func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0


func _wait(seconds: float) -> void:
	var t: float = 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("  ok: ", message)
	else:
		test_failed = true
		push_error("TRAIL_ANIMAL_CROSSING_SMOKE_TEST: " + message)
		print("  FAILED: ", message)
