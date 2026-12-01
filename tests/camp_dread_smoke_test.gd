extends Node

## The camp's evening (`CampDread`, rewritten as a gentle, capped atmosphere): it begins when Sophia's photograph has been put away, takes a little of the forest's sound, the fire's light and the night's light the longer the player
## stays (more while Juliana sits), gives them back when the player walks down the trail or the story moves on, and **never** blacks out, drags, teleports, freezes or hurts anyone. The flashlight is never touched.
## Run it as a scene; it quits by itself with a non-zero exit code on failure.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_camp_dread_smoke"
const TEST_SCENE_PATH: String = "res://tests/fig_clearing_test.tscn"
const TIME_SCALE: float = 6.0

var test_failed: bool = false
var level: Node = null
var clearing: FigClearingSequence = null
var player: CharacterBody3D = null
var dread: CampDread = null
var night: Node = null
var hush_stub: Node = null


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, TEST_SCENE_PATH, "camp_dread_start", "SAVE_LOCATION_DREAM_INTRO")
	GameSettings.set_captions_enabled(true, false)
	level = (load(TEST_SCENE_PATH) as PackedScene).instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	clearing = level.get_node("FigClearing")
	player = level.get_node("Player")
	player.global_position = Vector3(-3.0, 1.1, 1.5) + clearing.global_position
	dread = clearing.get_node("CampDread") as CampDread
	# The test scene has no night environment or forest: stand-ins with the same members take their place.
	var night_script: GDScript = GDScript.new()
	night_script.source_code = "extends Node\nvar blackout: float = 0.0\n"
	night_script.reload()
	night = Node.new()
	night.set_script(night_script)
	add_child(night)
	dread.night = night
	var hush_script: GDScript = GDScript.new()
	hush_script.source_code = "extends Node\nvar amounts: Dictionary = {}\nfunc set_hush(source: StringName, amount: float) -> void:\n\tamounts[source] = amount\n"
	hush_script.reload()
	hush_stub = Node.new()
	hush_stub.set_script(hush_script)
	hush_stub.add_to_group(OutdoorAmbience.GROUP)
	add_child(hush_stub)
	dread.ramp_seconds = 6.0
	dread.proximity_ease_seconds = 0.0
	Engine.time_scale = TIME_SCALE
	await _run()
	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	print("CAMP_DREAD_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _hush() -> float:
	return float((hush_stub.get("amounts") as Dictionary).get(CampDread.HUSH_SOURCE, 0.0))


func _run() -> void:
	var light: Node = player.flashlight_controller
	var memory: FigDepartureMemory = clearing.get_node("DepartureMemory") as FigDepartureMemory
	var fire: CampfireFire = clearing.fire
	var flicker_before: Array = [light.flicker_enabled, light.flicker_chance_percent, light.flicker_interval_min, light.flicker_interval_max]
	var spot: Vector3 = player.global_position
	var events: Array[StringName] = []
	dread.audio_event.connect(func(event: StringName) -> void: events.append(event))
	_expect(dread != null and dread.state == CampDread.State.IDLE, "the evening is not running before Sophia has gone")
	await get_tree().create_timer(1.0).timeout
	_expect(night.get("blackout") == 0.0 and fire.dim == 0.0 and _hush() == 0.0, "nothing changes before it begins")

	# It begins when the departure memory ends.
	SaveManager.set_state_value(&"puzzles", &"fig_departure_done", true)
	memory.finished.emit()
	_expect(dread.state == CampDread.State.RISING, "the evening begins with Sophia's photograph put away")
	await _until(func() -> bool: return dread.dread >= 0.99, 30.0)
	await get_tree().create_timer(0.5).timeout
	_expect(dread.dread >= 0.99, "the evening reaches its fullest after the time spent in the camp")
	var darkness: float = float(night.get("blackout"))
	_expect(darkness > 0.0 and darkness <= dread.max_darkness + 0.001, "the night loses only a little light (%.3f of at most %.2f)" % [darkness, dread.max_darkness])
	_expect(fire.is_lit and fire.dim > 0.0 and fire.dim <= dread.max_fire_dim + 0.001, "the fire weakens a little and is never put out (dim %.3f)" % fire.dim)
	_expect(_hush() > 0.0 and _hush() <= dread.max_hush + 0.001, "the forest is pushed back a little (hush %.3f)" % _hush())
	_expect(events.has(&"dread_unease") and events.has(&"dread_fear"), "Juliana says her two short lines")
	_expect(light.flicker_enabled == flicker_before[0] and light.flicker_chance_percent == flicker_before[1] and light.flicker_interval_min == flicker_before[2] and light.flicker_interval_max == flicker_before[3], "the flashlight is never touched")
	_expect(not player.view_locked and not player.cutscene_frozen and not player.movement_held and player.global_position.distance_to(spot) < 0.5, "the player keeps control and is never moved")
	_expect(dread.state == CampDread.State.RISING and dread.blackouts == 0, "nothing ends: no blackout, no game over, however long she stays")
	await get_tree().create_timer(6.0).timeout
	_expect(dread.state == CampDread.State.RISING and player.global_position.distance_to(spot) < 0.5 and fire.is_lit, "minutes later it is the same: staying is not punished")

	# Down the trail the world is given back.
	player.global_position = spot + Vector3(24.0, 0.0, 0.0)
	await get_tree().create_timer(0.6).timeout
	_expect(fire.dim < 0.001 and float(night.get("blackout")) < 0.001 and _hush() < 0.001, "away from the camp the fire, the night and the forest are as they were")
	var time_before: float = dread.camp_time
	await get_tree().create_timer(1.0).timeout
	_expect(is_equal_approx(dread.camp_time, time_before), "no time passes in the camp while she is away")

	# Back: sitting makes the evening pass faster.
	player.global_position = spot
	dread.camp_time = 0.0
	dread.dread = 0.0
	dread.set_waiting(false)
	await get_tree().create_timer(1.0).timeout
	var slow: float = dread.camp_time
	dread.camp_time = 0.0
	dread.set_waiting(true)
	await get_tree().create_timer(1.0).timeout
	_expect(dread.camp_time > slow * 3.0, "the evening passes faster while she sits (%.2f s against %.2f s)" % [dread.camp_time, slow])
	dread.set_waiting(false)

	# A panel or a held view stops the time and never interrupts anything.
	player.set("view_locked", true)
	var held: float = dread.camp_time
	await get_tree().create_timer(0.8).timeout
	_expect(is_equal_approx(dread.camp_time, held), "the evening waits while a view is held")
	player.set("view_locked", false)

	# It saves its time, and a loaded game resumes in the same evening.
	dread.camp_time = 3.0
	dread.stop()
	_expect(is_equal_approx(float(SaveManager.get_state_value(&"puzzles", &"fig_camp_time", 0.0)), 3.0), "the time spent is saved")

	# Stopping gives everything back for good.
	_expect(dread.state == CampDread.State.STOPPED and dread.dread == 0.0, "the story moving on stops it")
	_expect(fire.dim == 0.0 and float(night.get("blackout")) == 0.0 and _hush() == 0.0 and fire.is_lit, "the fire, the night and the forest are given back and the fire still burns")
	dread.start()
	_expect(dread.state == CampDread.State.STOPPED, "it does not start again once stopped")


func _until(condition: Callable, timeout_seconds: float) -> void:
	var waited: float = 0.0
	while not bool(condition.call()) and waited < timeout_seconds:
		await get_tree().process_frame
		waited += get_process_delta_time() / maxf(Engine.time_scale, 0.001)


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
		return
	test_failed = true
	push_error("FAIL - " + message)
	print("FAIL - ", message)
