extends Node

## The six seconds of the signal tower's atmosphere (`PolaroidPresence`): the hum swells while the forest's own night and wind are taken away. Measured frame by frame on the levels the code sets (the sound's
## own decibels and the hush asked of `OutdoorAmbience`, the one bus the outdoors goes through), because a timer value says nothing of whether it is smooth: the swell takes six seconds, it is even (no jump from one frame to the
## next), it ends where it is meant to (the hum strong and alone, the forest almost gone: -34 dB) and stays there, nothing but the outdoors' bus is asked for, and the end gives the forest back slowly.
## Run it as a scene; it quits by itself with a non-zero exit code on failure.

var test_failed: bool = false


## A stand-in for `OutdoorAmbience`: the hush asked of it, by source, and every change of it with the time it was made.
class AmbienceStub extends Node:
	var asked: Dictionary = {}
	var log: Array = []

	func set_hush(source: StringName, amount: float) -> void:
		if amount <= 0.0:
			asked.erase(source)
		else:
			asked[source] = amount
		log.append([Time.get_ticks_msec(), source, amount])

	func asked_hush() -> float:
		var best: float = 0.0
		for amount: Variant in asked.values():
			best = maxf(best, float(amount))
		return best

	func current_db() -> float:
		var best: float = 0.0
		for amount: Variant in asked.values():
			best = maxf(best, float(amount))
		return -80.0 * pow(best, 1.5)


class SequenceStub extends Node:
	var running: bool = false
	var cinematic_done: bool = false


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = "res://.godot/codex_polaroid_ambience_smoke"
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, "res://scenes/levels/signal_tower_playtest.tscn", "ambience_start", "SAVE_LOCATION_DREAM_INTRO")
	await _run()
	SaveManager.delete_slot(1)
	print("POLAROID_AMBIENCE_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _run() -> void:
	var world: Node3D = Node3D.new()
	add_child(world)
	var ambience: AmbienceStub = AmbienceStub.new()
	ambience.add_to_group(OutdoorAmbience.GROUP)
	world.add_child(ambience)
	var sequence: SequenceStub = SequenceStub.new()
	world.add_child(sequence)
	var camera: Camera3D = Camera3D.new()
	world.add_child(camera)
	camera.global_position = Vector3(0.0, 10.0, 0.0)
	camera.current = true
	var presence: PolaroidPresence = PolaroidPresence.new()
	world.add_child(presence)
	presence.begin(Vector3(0.0, 3.0, -4.0), 3.0, 0.0, sequence)

	await get_tree().process_frame
	_expect(ambience.asked.is_empty(), "before the hum the forest is untouched")

	# The six seconds and a little after, frame by frame.
	var clock: float = 0.0
	var last_hum: float = -99.0
	var last_duck: float = 0.0
	var worst_hum_step: float = 0.0
	var worst_duck_step: float = 0.0
	var hum_monotonic: bool = true
	var followed: float = 0.0
	var worst_follow_error: float = 0.0
	var duck_monotonic: bool = true
	var hum_at: Dictionary = {}
	var duck_at: Dictionary = {}
	while clock < 9.0:
		await get_tree().process_frame
		clock += get_process_delta_time()
		var hum: float = presence.level_db(&"hum")
		var duck: float = ambience.current_db()
		# What the real `OutdoorAmbience` would be doing: its hush follows the asked one at a third of the way a second at most.
		followed = move_toward(followed, ambience.asked_hush(), get_process_delta_time() / 3.0)
		worst_follow_error = maxf(worst_follow_error, absf(-80.0 * pow(followed, 1.5) - duck))
		if hum > -30.0 and last_hum > -30.0:
			worst_hum_step = maxf(worst_hum_step, absf(hum - last_hum))
			if hum < last_hum - 0.01 and clock < 5.5:
				hum_monotonic = false
		if duck != 0.0 or last_duck != 0.0:
			worst_duck_step = maxf(worst_duck_step, absf(duck - last_duck))
			if duck > last_duck + 0.01:
				duck_monotonic = false
		last_hum = hum
		last_duck = duck
		for mark: float in [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0]:
			if clock >= mark and not hum_at.has(mark):
				hum_at[mark] = hum
				duck_at[mark] = duck
	print("hum (dB as set) by second:      ", _fmt(hum_at))
	print("forest drop (dB) by second:     ", _fmt(duck_at))
	_expect(float(hum_at[1.0]) < PolaroidPresence.VOLUME_DB - 12.0 and float(hum_at[3.0]) > float(hum_at[1.0]) + 3.0 and float(hum_at[6.0]) > PolaroidPresence.VOLUME_DB - 0.8, "the hum swells from quiet (%.1f dB at 1 s) to its level over the six seconds (%.1f dB at 6 s)" % [float(hum_at[1.0]), float(hum_at[6.0])])
	_expect(absf(float(hum_at[8.0]) - float(hum_at[6.0])) < 0.6 and absf(float(duck_at[8.0]) - float(duck_at[6.0])) < 0.6, "and it stays where it is after them (hum %.1f then %.1f dB, forest %.1f then %.1f dB)" % [float(hum_at[6.0]), float(hum_at[8.0]), float(duck_at[6.0]), float(duck_at[8.0])])
	_expect(presence.level_db(&"whispers") <= PolaroidPresence.SILENT_DB and presence.find_children("*", "AudioStreamPlayer3D", true, false).size() == 2, "no whispers: only the hum's two loop players")
	_expect(float(duck_at[1.0]) > -4.0 and float(duck_at[3.0]) < float(duck_at[1.0]) - 3.0 and float(duck_at[6.0]) < -32.0 and float(duck_at[6.0]) > -36.0, "the forest goes down with it, to almost nothing (%.1f dB at 1 s, %.1f at 3 s, %.1f at 6 s)" % [float(duck_at[1.0]), float(duck_at[3.0]), float(duck_at[6.0])])
	_expect(hum_monotonic and duck_monotonic, "both only ever move one way during the swell")
	_expect(worst_hum_step < 0.7 and worst_duck_step < 0.9, "and smoothly: the most either changes from one frame to the next is %.2f dB (hum) and %.2f dB (forest)" % [worst_hum_step, worst_duck_step])
	_expect(ambience.asked.keys() == [PolaroidPresence.HUSH_SOURCE], "only the outdoors' hush is asked for, under the presence's own name (%s)" % str(ambience.asked.keys()))
	_expect(worst_follow_error < 1.5, "the real ambience (its hush follows a third a second at most) keeps up with it: it is never more than %.2f dB off the curve asked for" % worst_follow_error)

	# The photography begins: the hum goes on through it (it no longer ends there).
	sequence.running = true
	await get_tree().create_timer(1.0).timeout
	_expect(is_instance_valid(presence) and presence.playing_count() >= 1 and not presence.stopping, "when the photography begins the hum goes on")
	# The photography over without the cut to black (this stand-in has no throw): the hum goes, the forest comes back slowly.
	sequence.running = false
	var out_clock: float = 0.0
	var gone_at: float = -1.0
	var back_at: Dictionary = {}
	var worst_back_step: float = 0.0
	var prev: float = ambience.current_db()
	var back_monotonic: bool = true
	while out_clock < 11.0 and is_instance_valid(presence):
		await get_tree().process_frame
		out_clock += get_process_delta_time()
		var now: float = ambience.current_db()
		worst_back_step = maxf(worst_back_step, absf(now - prev))
		if now < prev - 0.01:
			back_monotonic = false
		prev = now
		if gone_at < 0.0 and presence.playing_count() == 0:
			gone_at = out_clock
		for mark: float in [1.0, 2.0, 4.0, 6.0, 8.0]:
			if out_clock >= mark and not back_at.has(mark):
				back_at[mark] = now
	print("forest drop (dB) after the photography begins, by second: ", _fmt(back_at))
	_expect(gone_at > 0.5 and gone_at < 2.2, "the hum is gone within about a second and a half (%.2f s)" % gone_at)
	_expect(float(back_at[1.0]) < -30.0 and float(back_at[4.0]) > float(back_at[2.0]) and float(back_at[8.0]) > -3.0, "the forest comes back slowly, not at once (%.1f dB after 1 s, %.1f after 4 s, %.1f after 8 s)" % [float(back_at[1.0]), float(back_at[4.0]), float(back_at[8.0])])
	_expect(back_monotonic and worst_back_step < 0.9, "and smoothly (the most it changes in a frame is %.2f dB)" % worst_back_step)
	await get_tree().create_timer(1.5).timeout
	_expect(not is_instance_valid(presence) and ambience.asked.is_empty(), "then the presence is gone and takes its request back: the outdoors is as it was")

	# Leaving the scene in the middle of it gives the forest back at once.
	var second: PolaroidPresence = PolaroidPresence.new()
	var again: SequenceStub = SequenceStub.new()
	world.add_child(again)
	world.add_child(second)
	second.begin(Vector3(0.0, 3.0, -4.0), 3.0, 0.0, again)
	await get_tree().create_timer(3.0).timeout
	_expect(not ambience.asked.is_empty(), "(a second presence, three seconds in: the forest is down)")
	second.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(ambience.asked.is_empty(), "leaving the scene in the middle of it gives the forest back")


func _fmt(values: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: Variant in values:
		parts.append("%ds %.1f" % [int(key), float(values[key])])
	return "  ".join(parts)


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		test_failed = true
		print("FAIL: ", message)
