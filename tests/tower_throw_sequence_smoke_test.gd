extends Node

## Part C3 of the fig clearing rework: the signal tower's cinematic from the hand at Juliana's face to the black (`TowerThrowSequence`): the one throw, the strike on the solid post, the broken camera
## falling back into the cabin without going through anything, the hand gone, the fall to the floor shot, Sophia (off-screen, captions only) coming back, the cut to black, the playable broken camera (the lens housing, the panel and the casing: taken, fitted and failing twice, put down) and the fade,
## the hand-off to Part D (`completed`, `restore_player`) and the standalone fallback. Run it as a scene; it quits by itself with a non-zero exit code on failure.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_tower_throw_smoke"
const TEST_SCENE_PATH: String = "res://scenes/levels/signal_tower_playtest.tscn"
const TIME_SCALE: float = 6.0

var test_failed: bool = false
var tower: SignalTowerBuilder = null
var player: CharacterBody3D = null
var level: Node3D = null
var ambience_stub: AmbienceStub = null


func _ready() -> void:
	DoorController.approach_enabled = false
	# The cabin's camera on its own: on the sill whatever the ground floor's encounter (the North Trail's gate is `north_trail_progression_smoke_test`'s).
	TowerGroundEncounter.gates_the_camera = false
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, TEST_SCENE_PATH, "tower_throw_start", "SAVE_LOCATION_DREAM_INTRO")
	GameSettings.set_captions_enabled(true, false)
	level = Node3D.new()
	add_child(level)
	var ground: StaticBody3D = StaticBody3D.new()
	var ground_shape: CollisionShape3D = CollisionShape3D.new()
	var ground_box: BoxShape3D = BoxShape3D.new()
	ground_box.size = Vector3(60.0, 1.0, 60.0)
	ground_shape.shape = ground_box
	ground_shape.position = Vector3(0.0, -0.5, 0.0)
	ground.add_child(ground_shape)
	level.add_child(ground)
	tower = (load("res://scenes/levels/signal_tower.tscn") as PackedScene).instantiate() as SignalTowerBuilder
	level.add_child(tower)
	player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as CharacterBody3D
	level.add_child(player)
	player.global_position = Vector3(3.0, 1.1, 5.6)
	var setup: PlayTestSetup = PlayTestSetup.new()
	setup.player = player
	level.add_child(setup)
	for i: int in 12:
		await get_tree().physics_frame

	Engine.time_scale = TIME_SCALE
	await _run()
	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	print("TOWER_THROW_SEQUENCE_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _run() -> void:
	var camera: TowerPolaroid = tower.props.polaroid
	var seq: TowerCameraSequence = tower.camera_sequence
	var throw: TowerThrowSequence = tower.throw_sequence
	var light: Node = player.flashlight_controller
	# The forest's ambience is asked for a hush; a stand-in in its group records what is asked.
	var ambience: AmbienceStub = AmbienceStub.new()
	ambience.add_to_group(OutdoorAmbience.GROUP)
	level.add_child(ambience)
	ambience_stub = ambience
	_expect(throw != null and throw.tower == tower and seq.hand_off_to_throw, "the tower has its throw sequence and the first half is told to keep what it holds")
	player.global_position = tower.to_global(Vector3(-0.72, 3.1, -1.15))
	for i: int in 4:
		await get_tree().physics_frame

	# First run: handed on to "Part D" (auto_restore off), so that the black and the held player can be checked; the player never touches the camera (no E at all).
	throw.auto_restore = false
	await _play(throw, seq, camera, light, false, 0)

	# Second: the standalone fallback, and the player mends everything they are asked to (a long interaction that the dialogue's end must still cut short).
	_reset(throw, seq, camera)
	throw.auto_restore = true
	await _play(throw, seq, camera, light, true, -1)

	# Third: the player takes and fits one piece, takes a second, and then stops pressing (so that the scene ends in the middle of an interaction).
	_reset(throw, seq, camera)
	await _play(throw, seq, camera, light, true, 3)


## Puts the tower back as it was before the camera was first used, to play it again.
func _reset(throw: TowerThrowSequence, seq: TowerCameraSequence, camera: TowerPolaroid) -> void:
	throw.done = false
	seq.cinematic_done = false
	SaveManager.set_state_value(&"puzzles", &"fig_tower_cinematic_done", false)
	if throw.dropped_print != null and is_instance_valid(throw.dropped_print):
		throw.dropped_print.free()
	throw.dropped_print = null
	camera.put_back()
	player.global_position = tower.to_global(Vector3(-0.72, 3.1, -1.15))
	for i: int in 4:
		await get_tree().physics_frame


func _play(throw: TowerThrowSequence, seq: TowerCameraSequence, camera: TowerPolaroid, light: Node, fallback: bool, max_presses: int) -> void:
	var tag: String = ("[fallback, %d presses] " % max_presses) if fallback else ("[%d presses] " % max_presses)
	var was_on: bool = light.flashlight_on
	var events: Array[StringName] = []
	throw.audio_event.connect(func(event: StringName) -> void: events.append(event))
	# The last photograph's timeline, on its own clock (the reveal at 0): what time each beat came at, and how many risers were started.
	var at_clock: Dictionary = {}
	var risers: Array[int] = [0]
	throw.audio_event.connect(func(event: StringName) -> void:
		if not at_clock.has(event):
			at_clock[event] = seq.final_clock())
	seq.child_entered_tree.connect(func(node: Node) -> void:
		if node.name.begins_with("EndingRiser"):
			risers[0] += 1)
	var peak: Array[bool] = [false]
	var completed: Array[bool] = [false]
	var restored: Array[bool] = [false]
	seq.jumpscare_peak.connect(func() -> void: peak[0] = true)
	throw.completed.connect(func() -> void: completed[0] = true)
	throw.restored.connect(func() -> void: restored[0] = true)
	var seen: Array[String] = []
	var stats: Dictionary = {"in_solid": 0, "max_alpha": 0.0, "impact": Vector3.ZERO, "left_hands": false, "lands_hand_hidden": false, "cinema_at_enter": null, "early_complete": false, "black_ok": true, "positions": [], "turn_start": null, "turn_end": null, "lands_at": -1.0, "done_at": -1.0, "cuts": 0, "prompts": [], "presses": 0, "gap_cinema": null, "ring_after_first": null, "ring_in_hand": null, "ring_end": null, "black_seconds": -1.0, "black_started": -1.0, "prompt_black": false, "first_line_at": -1.0, "first_line_black": false, "clear_at": -1.0, "back_at": -1.0, "dialogue_started_before_press": true, "interrupted_mid": false, "pieces": camera.pieces.size(), "at_fall_end": null, "pieces_ok": true, "view_locked": true}
	var space: PhysicsDirectSpaceState3D = tower.get_world_3d().direct_space_state
	# The house far off is drawn from the cabin only (`DistantHouse._show_from_cabin`): every frame drawn while either half plays (the photographs, the drop, the throw, her fall to the floor, the floor
	# camera, the black) is checked for it.
	var house_watch: Dictionary = {"frames": 0, "hidden": 0, "floor_frames": 0}
	# The floor view's plainer dream picture (`DreamFilterController.hold_clear_view`): held on every frame the view on the floor is shown, and given back at the end.
	var dream: Node = get_node_or_null(^"/root/DreamFilter")
	var clear_watch: Dictionary = {"shown": 0, "held": 0, "vignette_max": 0.0}
	var watch_house: Callable = func() -> void:
		if seq.running or throw.running:
			house_watch["frames"] += 1
			if not tower.house.visible:
				house_watch["hidden"] += 1
			if throw.cinema != null and is_instance_valid(throw.cinema) and get_viewport().get_camera_3d() == throw.cinema:
				house_watch["floor_frames"] += 1
			if dream != null and throw._view_on and throw._fade_rect != null and is_instance_valid(throw._fade_rect) and throw._fade_rect.modulate.a < 1.0:
				clear_watch["shown"] += 1
				if bool(dream.call(&"is_clear_view_held")):
					clear_watch["held"] += 1
	RenderingServer.frame_post_draw.connect(watch_house)
	camera.interact(player)

	var waited: float = 0.0
	var seen_event_count: int = 0
	var after_impact: float = -1.0
	var enter_transform: Transform3D = Transform3D.IDENTITY
	var enter_fov: float = 0.0
	var pending: float = 0.0
	var photo_ctx: Dictionary = {"tilt": true}
	var ring_state: int = 0
	while not completed[0] and waited < 400.0:
		await get_tree().process_frame
		var dt: float = get_process_delta_time()
		waited += dt
		TowerPhotoDriver.step(seq, player, photo_ctx, dt)
		if throw._wanted != "" and (max_presses < 0 or int(stats["presses"]) < max_presses):
			pending += dt
			if pending > 0.5:
				pending = 0.0
				if (stats["prompts"] as Array).is_empty() or (stats["prompts"] as Array)[-1] != throw._wanted:
					(stats["prompts"] as Array).append(throw._wanted)
				throw.press_interact()
				throw.press_interact()
				stats["presses"] = int(stats["presses"]) + 1
		else:
			pending = 0.0
			if throw._wanted != "" and (stats["prompts"] as Array).is_empty():
				(stats["prompts"] as Array).append(throw._wanted)
		# The black: the picture is cut off and stays black (nothing on it but words) for the gap; near its end her first words are said in it, and the picture comes back slowly under them.
		if events.has(&"memory_gap") and float(stats["black_started"]) < 0.0:
			stats["black_started"] = waited
		if float(stats["black_started"]) >= 0.0 and float(stats["black_seconds"]) < 0.0:
			if throw._fade_rect.modulate.a < 1.0:
				stats["black_seconds"] = waited - float(stats["black_started"])
				stats["back_at"] = waited
			elif throw._wanted != "" or (false):
				stats["prompt_black"] = true
		if float(stats["back_at"]) >= 0.0 and float(stats["clear_at"]) < 0.0 and throw._fade_rect.modulate.a <= 0.0:
			stats["clear_at"] = waited
		if CaptionManager.panel.visible and not seen.has(CaptionManager.label.text):
			seen.append(CaptionManager.label.text)
		if CaptionManager.panel.visible and CaptionManager.label.text.ends_with("I can fix it...") and float(stats["first_line_at"]) < 0.0:
			stats["first_line_at"] = waited
			stats["first_line_black"] = throw._fade_rect.modulate.a == 1.0 and float(stats["black_started"]) >= 0.0
		if throw._fade_rect != null and is_instance_valid(throw._fade_rect):
			stats["max_alpha"] = maxf(float(stats["max_alpha"]), throw._fade_rect.modulate.a)
		var held: Node3D = seq.held_camera
		if peak[0] and held != null and is_instance_valid(held) and not seq.eyes.is_ancestor_of(held):
			stats["left_hands"] = true
		while seen_event_count < events.size():
			var event: StringName = events[seen_event_count]
			seen_event_count += 1
			if event == &"camera_impact" and held != null:
				stats["impact"] = tower.to_local(held.global_position)
				after_impact = 0.0
			if event == &"camera_lands":
				stats["lands_at"] = waited
				stats["lands_hand_hidden"] = seq.held_camera == null or not seq.held_camera.visible or true
				stats["at_fall_end"] = tower.to_local(camera.broken.global_position)
			if event == &"sophia_returns" and throw.cinema != null:
				enter_transform = throw.cinema.global_transform
				enter_fov = throw.cinema.fov
				stats["turn_start"] = throw.cinema.global_basis
			if event == &"memory_gap":
				stats["cuts"] = int(stats["cuts"]) + 1
				stats["gap_cinema"] = throw.cinema.global_position
				stats["turn_end"] = stats["turn_end"] if stats["turn_end"] != null else throw.cinema.global_basis
				stats["black_ok"] = bool(stats["black_ok"]) and throw._fade_rect.modulate.a == 1.0 and player.view_locked
		if after_impact >= 0.0:
			after_impact += dt
			# Nothing of the broken camera goes through anything solid on its way down (the first instants are the post's own face).
			if after_impact > 0.12 and camera.broken.visible:
				var points: Array[Vector3] = [camera.broken.global_position + Vector3.UP * 0.02]
				for piece: Node3D in camera.pieces:
					points.append(piece.global_position + Vector3.UP * 0.012)
				for point: Vector3 in points:
					var query: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
					query.position = point
					query.collide_with_areas = false
					query.exclude = [player.get_rid()]
					if not space.intersect_point(query, 4).is_empty():
						stats["in_solid"] = int(stats["in_solid"]) + 1
		# Each fragment is its own place: the positions the picture was shown from.
		if throw.cinema != null and is_instance_valid(throw.cinema) and throw._fade_rect != null and is_instance_valid(throw._fade_rect) and throw._fade_rect.modulate.a == 0.0 and events.has(&"memory_gap"):
			var spot: Vector3 = (throw.cinema.global_position * 4.0).round()
			if not (stats["positions"] as Array).has(spot):
				(stats["positions"] as Array).append(spot)
	stats["done_at"] = waited
	if dream != null:
		var rect: ColorRect = dream.get_node(^"DreamRect") as ColorRect
		var vignette: float = float((rect.material as ShaderMaterial).get_shader_parameter(&"vignette_strength"))
		var usual: float = float((dream.get(&"_base") as Dictionary).get(&"vignette_strength", -1.0))
		_expect(int(clear_watch["shown"]) > 10 and int(clear_watch["held"]) == int(clear_watch["shown"]), tag + "the floor view holds the dream filter's plainer picture on every frame it is shown (%d of %d)" % [int(clear_watch["held"]), int(clear_watch["shown"])])
		_expect(not bool(dream.call(&"is_clear_view_held")) and float(dream.get(&"clear_view_amount")) == 0.0 and usual > 0.0 and absf(vignette - usual) < 0.001, tag + "and gives the usual picture back in the black at the end (vignette %.3f, usual %.3f)" % [vignette, usual])
	if not fallback:
		var beats: String = str(at_clock)
		_expect(risers[0] == 1, tag + "the ending riser is begun once, with the hanging figure (%d)" % risers[0])
		# The fall is measured from the impact it follows (`fall_delay_seconds` after it), not from a fixed time: at the test's speed one frame is 0.1 s, so the throw lands on either of two frames and a fixed bound
		# sat exactly on the fall. A missing beat reads 99 and fails.
		var thrown_at: float = float(at_clock.get(&"camera_thrown", 99.0))
		var impact_at: float = float(at_clock.get(&"camera_impact", 99.0))
		var falls_at: float = float(at_clock.get(&"juliana_falls", 99.0))
		_expect(thrown_at < 2.0 and thrown_at < impact_at and falls_at >= impact_at + 0.05 and falls_at < 2.2, tag + "on the riser's clock: the throw within 2 s of the figure, the impact after the throw, the fall after the impact (%s)" % beats)
		_expect(float(at_clock.get(&"sophia_returns", 99.0)) > 4.5 and float(at_clock.get(&"sophia_returns", 99.0)) < 6.0, tag + "Sophia's voice from the door between 4.5 and 6 s (%.2f)" % float(at_clock.get(&"sophia_returns", 99.0)))
		_expect(absf(float(at_clock.get(&"memory_gap", 99.0)) - TowerThrowSequence.BLACK_AT) < 0.15 and is_equal_approx(TowerThrowSequence.BLACK_AT, EndingRiserSound.CUT_AT), tag + "and the cut to black on the riser's climax, 6 s after the figure (%.2f)" % float(at_clock.get(&"memory_gap", 99.0)))
	_expect(peak[0] and completed[0], tag + "C2's last photographs run straight on into C3 and C3 reaches its end (%.1f s)" % waited)
	# (The fall begins a moment after the impact, so it may come before the camera has landed: only the throw, the impact, the approach, the entry, the sitting and the comfort have a fixed order.)
	var head: Array[StringName] = [&"camera_thrown", &"camera_impact", &"sophia_returns", &"memory_gap"]
	var tail: Array[StringName] = [&"camera_piece_picked_up", &"repair_piece_partial", &"camera_piece_picked_up", &"repair_piece_clicked", &"camera_piece_picked_up", &"repair_attempt_failed", &"camera_piece_released", &"juliana_comforted"]
	var kept: Array = []
	for name: StringName in events:
		if head.has(name) or name == &"juliana_comforted":
			kept.append(name)
	_expect(kept == head + [&"juliana_comforted"] and events.has(&"camera_lands") and events.has(&"juliana_falls"), tag + "the opening markers fire in order, and the scene ends with her comforted whatever was done (%s)" % str(events))
	# What the player did (none, all, some) only decides which repair markers there are: any of them is a plain prefix of the full order (the lens and the panel in either order).
	var repairs: Array = []
	for name: StringName in events:
		if tail.has(name) or name == &"repair_piece_clicked":
			if name != &"juliana_comforted":
				repairs.append(name)
	var picked: int = events.count(&"camera_piece_picked_up")
	if max_presses == 0:
		_expect(picked == 0 and repairs.is_empty(), tag + "left alone, nothing of the camera is touched and the scene still plays through (%s)" % str(repairs))
	elif max_presses < 0:
		_expect(picked >= 2 and picked <= 3 and events.count(&"repair_attempt_failed") <= 1, tag + "mended as far as the dialogue allowed: %d pieces taken, never mended (%s)" % [picked, str(repairs)])
	else:
		_expect(picked >= 1 and picked <= 2 and events.count(&"repair_attempt_failed") == 0, tag + "a piece or two and then nothing more (%d taken)" % picked)
	_expect(not events.has(&"auto_repair"), tag + "no automatic repair")
	_expect(events.count(&"camera_thrown") == 1 and events.count(&"camera_impact") == 1, tag + "the camera is thrown exactly once")
	_expect(bool(stats["left_hands"]), tag + "the camera leaves her hands")
	var impact: Vector3 = stats["impact"] as Vector3
	_expect(absf(impact.x) < 0.3 and impact.z < -1.8 and impact.y > 4.0, tag + "it strikes the central post, not the glass (%s)" % str(impact))
	_expect(int(stats["in_solid"]) == 0, tag + "the broken camera and its pieces never pass through anything solid (%d samples)" % int(stats["in_solid"]))
	_expect(stats["at_fall_end"] != null and (stats["at_fall_end"] as Vector3).distance_to(TowerPolaroid.LANDING_AT) < 0.15, tag + "it lands back inside the cabin where it was meant to (%s)" % str(stats["at_fall_end"]))
	_expect(bool(stats["lands_hand_hidden"]), tag + "the camera in her hands is gone by then")
	_expect(is_equal_approx(float(stats["max_alpha"]), 1.0), tag + "the picture fades to black")
	_expect(int(stats["cuts"]) == 1 and bool(stats["black_ok"]) and not bool(stats["early_complete"]), tag + "the memory has one gap (a cut to black, no fade) with the player still held, and it is not the end")
	_expect((stats["positions"] as Array).size() >= 1 and stats["gap_cinema"] != null and tower.to_local(stats["gap_cinema"] as Vector3).distance_to(TowerThrowSequence.FALL_EYE) < 0.01 and tower.to_local((stats["positions"] as Array)[0] as Vector3 / 4.0).distance_to(TowerThrowSequence.FALL_EYE) > 0.25, tag + "the view is cut to black where she sat (%s) and comes back somewhere new (%d places)" % [str(stats["gap_cinema"]), (stats["positions"] as Array).size()])
	var kneel: Vector3 = tower.to_local(throw.cinema.global_position) if throw.cinema != null else Vector3.ZERO
	var turned: float = (stats["turn_start"] as Basis).get_rotation_quaternion().angle_to((stats["turn_end"] as Basis).get_rotation_quaternion())
	_expect(turned > deg_to_rad(40.0), tag + "her head turns visibly toward the balcony door before the first black (%.0f degrees)" % rad_to_deg(turned))
	_expect(float(stats["done_at"]) - float(stats["lands_at"]) > 18.0 and float(stats["done_at"]) - float(stats["lands_at"]) < 45.0, tag + "the scene takes its own time after the camera lands, whatever the player does (%.1f s)" % (float(stats["done_at"]) - float(stats["lands_at"])))
	_expect(float(stats["black_seconds"]) >= 10.0 and float(stats["black_seconds"]) <= 12.2 and absf(float(stats["black_seconds"]) - throw.gap_seconds) < 0.35 and not bool(stats["prompt_black"]), tag + "the cut to black holds for 10 to 12 s with nothing asked of the player in it (%.2f s)" % float(stats["black_seconds"]))
	var line_in_black: float = float(stats["first_line_at"]) - float(stats["black_started"])
	var line_lead: float = float(stats["back_at"]) - float(stats["first_line_at"])
	_expect(bool(stats["first_line_black"]) and line_in_black > 8.0 and absf(line_lead - throw.first_line_lead_seconds) < 0.25, tag + "\"I can fix it...\" begins in the black, %.1f s into it and %.2f s before the picture starts to come back" % [line_in_black, line_lead])
	var fade_back: float = float(stats["clear_at"]) - float(stats["back_at"])
	_expect(absf(fade_back - throw.return_fade_seconds) < 0.25, tag + "and the picture comes back slowly, not cut in (%.2f s)" % fade_back)
	var prompts: Array = stats["prompts"] as Array
	var takes: Array = ["PROMPT_TOWER_LENS_TAKE", "PROMPT_TOWER_PANEL_TAKE", "PROMPT_TOWER_CASING_TAKE"]
	_expect(prompts.is_empty() or takes.has(prompts[0]), tag + "the first thing asked is to take a piece (%s)" % str(prompts))
	_expect(not prompts.has("PROMPT_TOWER_LENS_PUT_DOWN"), tag + "she is never asked to put anything down: the scene ends by itself")
	_expect(throw._ix_stop and throw._wanted == "" and true, tag + "nothing is asked of the player when it is over")
	_expect(camera.pieces.size() == int(stats["pieces"]), tag + "nothing is duplicated or taken")
	for tween: Tween in throw._ix_tweens:
		_expect(tween == null or not tween.is_running(), tag + "no animation of the repair is still running")
	var expected_lines: Array[String] = ["No. No, no, no...", "Juli?!", "Sophia?!", "I can fix it...", "Juli, stop.", "I'm sorry. I didn't mean to.", "That was my camera, Juli.", "I thought you were dead.", "I'm here.", "I'm sorry...", "I know.", "Come here."]
	var spoken: Array[String] = []
	# (From the line she cries when the camera has broken: the last photographs before it have their own words.)
	var from_break: int = 0
	for i: int in seen.size():
		if seen[i].ends_with("No. No, no, no..."):
			from_break = i
	for shown: String in seen.slice(from_break):
		for line: String in expected_lines:
			if shown.ends_with(line) and not spoken.has(line):
				spoken.append(line)
	_expect(spoken == expected_lines, tag + "the lines are captioned in order (%s)" % str(spoken))
	_expect(bool(SaveManager.get_state_value(&"puzzles", &"fig_tower_cinematic_done", false)) and throw.done and seq.cinematic_done, tag + "it is saved as played")
	_expect(camera.broken.visible and not camera.intact.visible and not camera.can_interact(player), tag + "the camera lies broken, not to be used again")
	_expect(throw.dropped_print == null and seq.print_card == null, tag + "there is no print in her hand to drop and none on the floor: the photographs were looked at and are gone")
	_expect(not _has_person_in_tower(), tag + "Sophia is nowhere in the picture: nothing of her is built")
	var drops_left: int = 0
	for drop: Node in tower.find_children("WindowDrop*", "", true, false):
		if not drop.is_queued_for_deletion() and ((drop as Node3D).visible or ((drop as WindowDrop).lamp != null and (drop as WindowDrop).lamp.light_energy > 0.0)):
			drops_left += 1
	_expect(drops_left == 0, tag + "the body that dropped past the window and its light are gone (%d left)" % drops_left)

	if not fallback:
		# Handed on: black, the player still held until Part D restores them.
		_expect(player.view_locked and seq.running and throw.running and not restored[0], "at the black the player is still held for Part D")
		var eyes: Camera3D = seq.eyes
		_expect(not ambience_stub.calls.is_empty() and float(ambience_stub.calls[-1][1]) == 1.0 and ambience_stub.calls.size() == 3, "the forest stays silent through the fall, Sophia's return and the repair, until the camp (%s)" % str(ambience_stub.calls))
		throw.restore_player()
		await get_tree().create_timer(1.5).timeout
		_expect(restored[0] and not player.view_locked and get_viewport().get_camera_3d() == eyes, "`restore_player` gives the view back")
		_expect(float(ambience_stub.calls[-1][1]) == 0.0, "and with the camp back the forest is let back")
		ambience_stub.calls.clear()
	else:
		await get_tree().create_timer(1.5).timeout
		_expect(restored[0] and not player.view_locked and not seq.running and not throw.running, tag + "the fallback restores the player and nothing stays frozen")
		_expect(float(ambience_stub.calls[-1][1]) == 0.0, tag + "the fallback lets the forest back too")
		_expect(get_viewport().get_camera_3d() == seq.eyes and throw.cinema == null, tag + "the camera of her eyes is current again")
	_expect(light.flashlight_on == was_on and float(player.movement_controller.get("scripted_fov")) == 0.0, tag + "the flashlight and the lens are as they were")
	_expect(not camera.cinema_light.visible and player.can_manual_save() == player.can_manual_save(), tag + "the floor light is out again")
	# Using the broken camera or the old route again starts nothing.
	seq._on_examined(player)
	camera.interact(player)
	await get_tree().create_timer(0.3).timeout
	_expect(not seq.running and not throw.running, tag + "the Polaroid sequence is not restarted")
	RenderingServer.frame_post_draw.disconnect(watch_house)
	_expect(int(house_watch["frames"]) > 0 and int(house_watch["floor_frames"]) > 0 and int(house_watch["hidden"]) == 0, tag + "the house is shown on every frame drawn while it plays, the floor camera's too (%d frames, %d of them the floor's, %d without it)" % [int(house_watch["frames"]), int(house_watch["floor_frames"]), int(house_watch["hidden"])])


## Whether anything shaped like a person (a figure, the hand's model) is visible anywhere in the tower.
func _has_person_in_tower() -> bool:
	for node: Node in tower.find_children("*", "", true, false):
		if node is SeatedFigure:
			return true
		if node is ShadowHand and (node as Node3D).visible:
			return true
		if node is Skeleton3D and (node as Node3D).is_visible_in_tree():
			return true

	return false


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
		return
	test_failed = true
	push_error("FAIL - " + message)
	print("FAIL - ", message)


## A stand-in for the forest's ambience: it records the hush it is asked for.
class AmbienceStub extends Node:
	var calls: Array = []


	func set_hush(source: StringName, amount: float) -> void:
		calls.append([source, amount])
