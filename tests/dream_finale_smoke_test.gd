extends Node

## The end of the dream intro (`DreamFinale`): the town's lights going out one by one (each stuttering and then
## gone for good), the black and silent cut, the slow fade-in with heavy lids and the wake-up in the wagon (no sound
## but the footsteps; flickering dim lights, a weak flashlight, the girl crying (silently) at the far end of the aisle with her back to it,
## both in the middle of the aisle), the cutscene near her (the player loses control, walks on a second, the
## whisper behind the head, the crying stops, Juliana turns round scared, the girl is gone when she turns
## back, she searches with the flashlight and turns to the exit), the walk to the black corridor door (the player's own), the head that swings in, the fall, the crawl, the drag
## (three hauls back to the door: a cinematic, no prompt and no key), the hands, the black held through the riser's cut and its tail, and the hand-over
## to the bedroom half a second after the tail (no title and no save in the dream: both are the bedroom's now, `Chapter01Town`). Run it as a scene;
## it quits by itself with a non-zero exit code on failure.
## Then the door scene alone, three times (no presses, then the interact key 6 and 12 times a second): the same beats, body and view each time, and the riser's tail heard out.
## Then it checks the finale is wired into the real dream intro scene (the wagon has Sophia's letter and the 0412 ticket at the start of the dream and
## not in the finale), and (there) where the cutscene begins when the player looks at the girl and when not; and, there too, that a game left
## during the ending (the call saved, the demo not finished) gets the payphone back, and that calling again starts the finale.
## The door's end keeps to the riser's clock (`FinaleDoorScene.scare_clock`): the drag and its hauls, the black and the hand-over come on it whatever keys are pressed.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_dream_finale_smoke"
const TEST_SCENE_PATH: String = "res://tests/dream_finale_smoke_test.tscn"
const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"

## Stands in for the night environment: all the finale needs of it is a `blackout` it can set.
class FakeNight extends Node:
	var blackout: float = 0.0


## Watches one play of the door scene after everything else in its frame (a late process priority), from the hit on: the beats on the riser's
## clock, where the body is and the riser's level; through the drag, frame by frame on the drag's own time (`FinaleDoorScene._drag_clock`: the
## riser's clock as each picture is seen), the body, what the scene sets on the view and the clawing; and after each physics step of the drag (once
## the player has turned the camera) the camera itself. It presses the interact key `presses_per_second` times a second (each press held for a
## frame) from the hit until it is done (`until_clock`, and the riser gone if that is past its tail).
class DoorWatch extends Node:
	const BEATS: Array[String] = ["locked", "drag", "final_haul", "grab", "captured", "cut", "riser_gone"]

	var door: FinaleDoorScene = null
	var wagon: Node3D = null
	var player: Node3D = null
	var movement: PlayerMovementController = null
	var camera: Camera3D = null
	var presses_per_second: float = 0.0
	var until_clock: float = 6.0
	## Called every frame: what of the old button-mash prompt is on the screen ("" for nothing).
	var prompt_check: Callable = Callable()
	var presses: int = 0
	var prompt_seen: String = ""
	var done: bool = false
	## The riser's clock on the first frame of each beat (-1 if it never came).
	var beats: Dictionary = {}
	## Every frame from the hit: the clock and how far the body has gone along the aisle since the hit; where the yank left her (the same); and
	## the riser's level (dB) against the clock from its cut on.
	var clocks: PackedFloat32Array = PackedFloat32Array()
	var travel: PackedFloat32Array = PackedFloat32Array()
	var fall_travel: float = 0.0
	var tail: PackedVector2Array = PackedVector2Array()
	## Where she is (in the wagon) when the head comes, and the lowest and the highest the body is through the drag.
	var start_at: Vector3 = Vector3.ZERO
	var drag_lowest: float = INF
	var drag_highest: float = -INF
	## Every frame of the drag: its time, the riser's clock then, the game's own time since the hit, the body's travel from where the yank left her, the view the scene
	## sets (yaw, pitch and roll in degrees; the head's offset) and the clawing (strokes a second, their size, the lean, the strokes so far).
	var drag_times: PackedFloat32Array = PackedFloat32Array()
	var drag_clocks: PackedFloat32Array = PackedFloat32Array()
	var drag_ticks: PackedFloat32Array = PackedFloat32Array()
	var drag_travel: PackedFloat32Array = PackedFloat32Array()
	var drag_angles: PackedVector3Array = PackedVector3Array()
	var drag_offsets: PackedVector3Array = PackedVector3Array()
	var drag_rates: PackedFloat32Array = PackedFloat32Array()
	var drag_gains: PackedFloat32Array = PackedFloat32Array()
	var drag_strains: PackedFloat32Array = PackedFloat32Array()
	var drag_phases: PackedFloat32Array = PackedFloat32Array()
	## After every physics step of the drag: the drag's time then, and the camera's eye and the way it looks (in the wagon).
	var camera_times: PackedFloat32Array = PackedFloat32Array()
	var camera_eyes: PackedVector3Array = PackedVector3Array()
	var camera_looks: PackedVector3Array = PackedVector3Array()
	var _start_z: float = 0.0
	var _started: bool = false
	var _game_time: float = 0.0
	var _until_press: float = 0.0
	var _release: bool = false


	func _ready() -> void:
		process_priority = 1000
		process_physics_priority = 1000
		for beat: String in BEATS:
			beats[beat] = -1.0

		door.captured.connect(_on_captured)


	func _on_captured() -> void:
		beats["captured"] = door.scare_clock()


	func _process(delta: float) -> void:
		var clock: float = door.scare_clock()
		if done or clock < 0.0:
			return

		var at: Vector3 = wagon.to_local(player.global_position)
		if not _started:
			_started = true
			_start_z = at.z
			start_at = at
		else:
			_game_time += delta

		_press(delta)
		if prompt_seen.is_empty() and prompt_check.is_valid():
			prompt_seen = String(prompt_check.call())

		var z: float = at.z - _start_z
		clocks.append(clock)
		travel.append(z)
		_mark("locked", bool(player.get("view_locked")))
		if door._dragging:
			if float(beats["drag"]) < 0.0:
				fall_travel = door._fall_z - _start_z

			drag_lowest = minf(drag_lowest, at.y)
			drag_highest = maxf(drag_highest, at.y)
			drag_times.append(door._drag_clock)
			drag_clocks.append(clock)
			drag_ticks.append(_game_time)
			drag_travel.append(z - fall_travel)
			drag_angles.append(Vector3(movement.look_yaw, movement.gesture_pitch_degrees, movement.gesture_roll_degrees))
			drag_offsets.append(movement.gesture_offset)
			drag_rates.append(door._crawl_rate)
			drag_gains.append(door._stroke_gain)
			drag_strains.append(door._strain)
			drag_phases.append(door._crawl_phase)

		_mark("drag", door._dragging)
		_mark("final_haul", float(beats["drag"]) >= 0.0 and not door._dragging)
		_mark("grab", door._grabbing)
		var riser: AudioStreamPlayer = door.get_node_or_null("EndingRiser") as AudioStreamPlayer
		_mark("cut", clock >= EndingRiserSound.CUT_AT and riser != null and riser.playing)
		if riser != null and clock >= EndingRiserSound.CUT_AT:
			tail.append(Vector2(clock, riser.volume_db))

		_mark("riser_gone", riser == null)
		var tail_end: float = EndingRiserSound.CUT_AT + EndingRiserSound.TAIL_HOLD + EndingRiserSound.TAIL_FADE
		done = clock >= until_clock and (until_clock < tail_end or float(beats["riser_gone"]) >= 0.0)


	func _physics_process(_delta: float) -> void:
		# (After the player's own step, which has turned the camera to what the scene set on the last frame, at that frame's drag time.)
		if done or not _started or not door._dragging or float(beats["drag"]) < 0.0:
			return

		camera_times.append(door._drag_clock)
		camera_eyes.append(wagon.to_local(camera.global_position))
		camera_looks.append(wagon.global_basis.inverse() * -camera.global_basis.z)


	func _mark(beat: String, now: bool) -> void:
		if now and float(beats[beat]) < 0.0:
			beats[beat] = clocks[clocks.size() - 1]


	func _press(delta: float) -> void:
		if _release:
			_send(false)
			_release = false

		if presses_per_second <= 0.0:
			return

		_until_press -= delta
		if _until_press <= 0.0:
			_until_press += 1.0 / presses_per_second
			_send(true)
			_release = true
			presses += 1


	func _send(pressed: bool) -> void:
		var event: InputEventAction = InputEventAction.new()
		event.action = &"interact"
		event.pressed = pressed
		Input.parse_input_event(event)


var test_failed: bool = false
var _finale_under_test: DreamFinale = null


func _ready() -> void:
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	GameSettings.set_captions_enabled(true, false)
	GameSettings.set_text_locale("en", false)

	_check_no_struggle()
	_check_end_unchanged()
	await _scenario()
	await _check_drag_ignores_input()
	await _check_real_scene()
	await _check_early_jump()
	await _check_sight_trigger()
	await _check_retry_call()

	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	print("DREAM_FINALE_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


## One play of the finale in a small fixture (the wagon, the player, a few lights standing for the city).
func _scenario() -> void:
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, TEST_SCENE_PATH, "finale_test_start", "SAVE_LOCATION_DREAM_INTRO")
	SaveManager.set_state_value(&"puzzles", &"orelhao_call_done", true)
	SaveManager.set_state_value(&"puzzles", &"orelhao_fichas", ["juliana_ficha", "lucas_ficha", "sophia_ficha"])

	var root: Node3D = Node3D.new()
	add_child(root)
	var wagon: Node3D = (load("res://scenes/objects/train_wagon.tscn") as PackedScene).instantiate()
	wagon.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(13.86)), Vector3(0.0, 0.3, 0.0))
	root.add_child(wagon)

	var player: CharacterBody3D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	# The overlook, far from the wagon.
	player.global_position = Vector3(170.0, 1.05, 30.0)

	# A few lights standing for the town: halo billboards in a multimesh, and an emissive window.
	var town: Node3D = Node3D.new()
	root.add_child(town)
	var glow: MultiMeshInstance3D = MultiMeshInstance3D.new()
	glow.name = "NightGlow"
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = 40
	for i: int in 40:
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(300.0 + float(i) * 10.0, -40.0, -300.0)))
		multimesh.set_instance_color(i, Color(1.0, 0.7, 0.4, 0.2))
	glow.multimesh = multimesh
	town.add_child(glow)
	var window_mesh: MeshInstance3D = MeshInstance3D.new()
	var window_material: StandardMaterial3D = StandardMaterial3D.new()
	window_material.emission_enabled = true
	window_material.emission = Color(1.0, 0.8, 0.5)
	window_material.emission_energy_multiplier = 3.0
	window_mesh.mesh = BoxMesh.new()
	window_mesh.material_override = null
	(window_mesh.mesh as BoxMesh).material = window_material
	window_mesh.position = Vector3(320.0, -40.0, -300.0)
	town.add_child(window_mesh)

	var night: FakeNight = FakeNight.new()
	root.add_child(night)

	var finale: DreamFinale = DreamFinale.new()
	_finale_under_test = finale
	finale.night = night
	finale.town = town
	finale.wagon = wagon
	finale.dark_hold_seconds = 1.0
	finale.wagon_fade_in_seconds = 0.8
	# (It stays here at its end: the hand-over is checked by its moment; the bedroom itself by dream_to_bedroom_smoke_test.)
	finale.change_scene_at_end = false
	root.add_child(finale)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _wait(0.5)

	var flashlight: Node = player.get("flashlight_controller") as Node
	flashlight.call("restore_save_state", {"is_on": true})
	var torch_energy_before: float = (flashlight as SpotLight3D).light_energy
	var volume_before: float = AudioServer.get_bus_volume_db(0)
	# The multimesh buffer only exists with a renderer (the headless one keeps none): the halo checks
	# run when it does, and are skipped (said so) when it does not.
	var has_buffer: bool = not multimesh.buffer.is_empty()
	if not has_buffer:
		print("note - no multimesh buffer without a renderer: the halo checks are skipped")
	var glow_alpha_before: float = multimesh.buffer[15] if has_buffer else 0.0
	var finished_count: Array[int] = [0]
	finale.finished.connect(func() -> void: finished_count[0] += 1)

	# ---- The lights go out, one by one, while the call ends.
	finale.begin_lights_out(1.6)
	_expect(finale.stage == DreamFinale.Stage.BLACKOUT, "the finale starts when the call is nearing its end")
	_expect(not bool(flashlight.get("flashlight_on")), "the flashlight goes out")
	_expect(player.manual_save_blocked, "saving is blocked from here to the end")
	var partial: bool = false
	var samples: int = 0
	var lit_seen: Dictionary = {}
	for step: int in 16:
		await _wait(0.1)
		if not has_buffer:
			continue

		var buffer: PackedFloat32Array = (glow.multimesh as MultiMesh).buffer
		var lit_count: int = 0
		for i: int in 40:
			var alpha: float = buffer[i * 16 + 15]
			if alpha > 0.001 and not is_equal_approx(alpha, 0.2):
				partial = true

			if alpha > 0.001:
				lit_count += 1

		lit_seen[lit_count] = true
		samples += 1
	_expect(not has_buffer or not partial, "every light is either on or out, never half way (it goes suddenly, not fading)")
	_expect(not has_buffer or lit_seen.size() >= 4, "and they go one by one over the time (%d different counts of lit lights)" % lit_seen.size())
	_expect(night.blackout > 0.99, "the world's light has drained by the end")
	var all_dark: bool = true
	for i: int in (40 if has_buffer else 0):
		if (glow.multimesh as MultiMesh).buffer[i * 16 + 15] > 0.001:
			all_dark = false
	_expect(all_dark, "every halo of the city is out")
	_expect(is_equal_approx(window_material.emission_energy_multiplier, 3.0), "the shared window material was not touched (it is copied before it is dimmed)")
	var own_window: StandardMaterial3D = window_mesh.get_surface_override_material(0) as StandardMaterial3D
	_expect(own_window != null and own_window != window_material and own_window.emission_energy_multiplier < 0.01, "the window's own copy is out")
	_expect(not has_buffer or multimesh.buffer[15] == glow_alpha_before, "nor the shared halo data (it is copied before it is dimmed)")
	_expect(finale._black_rect == null, "the picture is still the town while the call ends")

	# ---- The call ends: black and silent at once.
	finale._on_line_cut()
	_expect(finale._black_rect != null and finale._black_rect.modulate.a > 0.99, "the call ends and the picture is black at once")
	await _wait(0.5)
	_expect(AudioServer.get_bus_volume_db(0) < -40.0, "in complete silence (the master volume is down to %.0f dB)" % AudioServer.get_bus_volume_db(0))
	_expect(finale.stage == DreamFinale.Stage.BLACKOUT or finale.stage == DreamFinale.Stage.APPROACH, "dark and silent, before the move")

	# ---- The wagon.
	await _until(func() -> bool: return finale.stage == DreamFinale.Stage.APPROACH, "the player being moved to the wagon", 5.0)
	var peak_alpha: float = finale._black_rect.modulate.a
	var drooped: bool = false
	var last_alpha: float = peak_alpha
	for i: int in 70:
		await get_tree().physics_frame
		var alpha_now: float = finale._black_rect.modulate.a
		if alpha_now > last_alpha + 0.01:
			drooped = true

		last_alpha = alpha_now
	_expect(peak_alpha > 0.3, "the wagon begins in black (%.2f)" % peak_alpha)
	_expect(drooped, "and opens like heavy lids: it droops back a little before it clears")
	_expect(finale._black_rect.modulate.a < 0.05, "until the picture is clear (%.2f)" % finale._black_rect.modulate.a)

	# Waking up: the head-raise animation plays and the player has no control until it ends.
	var head_animation: AnimationPlayer = player.get_node("Head/HeadRaiseAnimationPlayer")
	_expect(player.cutscene_frozen and head_animation.is_playing() and head_animation.current_animation == "HeadRaise", "the player wakes up (the head-raise animation plays, no control)")
	var low_pitch: float = player.get_node("Head/Camera3D").rotation.x
	_expect(low_pitch < -0.5 or head_animation.current_animation_position > 3.0, "lying down, looking up at the ceiling (pitch %.2f)" % low_pitch)
	Input.action_press("up")
	await _wait(0.5)
	Input.action_release("up")
	_expect(player.global_position.distance_to(wagon.to_global(finale.wagon_start_local)) < 0.4, "and walking does nothing meanwhile")
	var lowest_y: float = 99.0
	var fastest_fall: float = 0.0
	var guard: float = 0.0
	# (Watched frame by frame as it is drawn: when the animation hands the view to the player's own, the picture must not jump.)
	var wake_camera: Camera3D = player.get_node("Head/Camera3D") as Camera3D
	var previous_forward: Vector3 = -wake_camera.global_basis.z
	var previous_eye: Vector3 = wake_camera.global_position
	var frames_after: int = -1
	var handover_turn: float = 0.0
	var handover_move: float = 0.0
	while (player.cutscene_frozen or frames_after < 6) and guard < 20.0:
		await get_tree().process_frame
		guard += get_process_delta_time()
		if not player.cutscene_frozen:
			frames_after += 1

		var forward_now: Vector3 = -wake_camera.global_basis.z
		if frames_after >= 0:
			handover_turn = maxf(handover_turn, rad_to_deg(forward_now.angle_to(previous_forward)))
			handover_move = maxf(handover_move, wake_camera.global_position.distance_to(previous_eye))

		previous_forward = forward_now
		previous_eye = wake_camera.global_position
		lowest_y = minf(lowest_y, wagon.to_local(player.global_position).y)
		fastest_fall = minf(fastest_fall, player.velocity.y)

	_expect(handover_turn < 1.0 and handover_move < 0.02, "the view does not jump when the player takes over from the wake-up (%.2f degrees, %.3f m)" % [handover_turn, handover_move])
	_expect(not player.cutscene_frozen, "getting up (the animation ending)")
	_expect(lowest_y > 0.0 and fastest_fall > -3.0, "standing on the floor the whole wake-up, never falling (lowest %.2f, fastest fall %.1f m/s)" % [lowest_y, fastest_fall])
	_expect(not head_animation.is_playing() and absf(player.rotation.y) < 0.001, "on their feet, the controls are theirs")
	await _wait(0.3)

	_expect(AudioServer.get_bus_volume_db(0) > -10.0 or is_equal_approx(AudioServer.get_bus_volume_db(0), volume_before), "the sound is back (%.0f dB)" % AudioServer.get_bus_volume_db(0))
	_expect(not _any_sound(finale) and not _any_sound(wagon), "the wagon makes no sound of its own: no rain")
	_expect(absf(wagon.to_local(player.global_position).x - finale.aisle_x) < 0.05, "the player is in the middle of the aisle (x %.2f)" % wagon.to_local(player.global_position).x)
	var lights: Node = wagon.get_node("Lights")
	var not_red: bool = true
	for light: Node in lights.get_children():
		var omni: OmniLight3D = light as OmniLight3D
		if omni != null and omni.light_color.r > 0.9 and omni.light_color.g < 0.3:
			not_red = false
	_expect(not_red, "the wagon is not red any more")
	var seen_levels: Dictionary = {}
	var flicker_peak: float = 0.0
	var darkest_stretch: float = 0.0
	var dark_run: float = 0.0
	for i: int in 150:
		await get_tree().physics_frame
		for light: Node in lights.get_children():
			if light is OmniLight3D:
				seen_levels[snappedf((light as OmniLight3D).light_energy, 0.005)] = true
				flicker_peak = maxf(flicker_peak, (light as OmniLight3D).light_energy)

		var total_energy: float = 0.0
		for light: Node in lights.get_children():
			if light is OmniLight3D:
				total_energy += (light as OmniLight3D).light_energy

		dark_run = dark_run + get_physics_process_delta_time() if total_energy < 0.03 else 0.0
		darkest_stretch = maxf(darkest_stretch, dark_run)
	_expect(seen_levels.size() >= 4 and flicker_peak <= 0.4, "the lights only flicker, dim (%d different levels, peak %.2f)" % [seen_levels.size(), flicker_peak])
	_expect(wagon.get_node_or_null("SophiaLight") == null, "nothing lights the girl but the wagon's own dim lights")
	_expect(darkest_stretch < 1.0, "the lights never leave the wagon in the dark for long (longest dark stretch %.2f s)" % darkest_stretch)
	var torch: SpotLight3D = flashlight as SpotLight3D
	_expect(not bool(flashlight.get("flashlight_on")), "the flashlight is not switched on for the player")
	_expect(torch.light_energy < torch_energy_before * 0.45 and torch.light_energy > torch_energy_before * 0.15, "and it is weaker than usual (%.1f of %.1f)" % [torch.light_energy, torch_energy_before])
	var sophia: Node3D = wagon.get_node_or_null("Sophia") as Node3D
	_expect(sophia != null and sophia.visible, "a girl sits in the aisle")
	var girl: CryingGirl = sophia as CryingGirl
	_expect(girl != null and girl.skeleton != null and girl.skeleton.get_bone_count() == 25, "she is the rigged human body, squatting (a Mixamo skeleton of %d bones)" % (girl.skeleton.get_bone_count() if girl != null and girl.skeleton != null else -1))
	if girl != null and girl.skeleton != null:
		var sole: float = girl.skeleton.to_global(girl.skeleton.get_bone_global_pose(girl.skeleton.find_bone("mixamorig_LeftFoot")).origin).y - CryingGirl.ANKLE_HEIGHT * CryingGirl.SCALE
		var head_top: float = girl.skeleton.to_global(girl.skeleton.get_bone_global_pose(girl.skeleton.find_bone("mixamorig_Head")).origin).y
		_expect(absf(sole - sophia.global_position.y) < 0.03 and head_top - sophia.global_position.y < 0.9, "her feet on the floor (%.3f m off) and her head low, squatting (%.2f m)" % [sole - sophia.global_position.y, head_top - sophia.global_position.y])
	var sophia_at: Vector3 = wagon.to_local(sophia.global_position)
	_expect(sophia_at.x < -0.6 and sophia_at.x > -1.3, "in the left corner of the aisle's far end, behind the first bench, not in the middle of it (x %.2f)" % sophia_at.x)
	_expect(sophia_at.z < -5.2 and sophia_at.z > finale.girl_end_wall_z, "against the far (north) wall, so the whole wagon has to be walked (z %.2f)" % sophia_at.z)
	var towards_wall: Vector3 = wagon.global_basis * Vector3.FORWARD
	var her_front: Vector3 = sophia.global_basis.z
	_expect(her_front.dot(towards_wall) > 0.99, "her face to the end wall and her back to the player (%.2f)" % her_front.dot(towards_wall))
	# Almost hidden: the bench backs (0.95 m) cover her from the player's eyes at the fourth row; her crying comes from the left, panned hard.
	var eye: Vector3 = wagon.to_global(Vector3(finale.aisle_x, 1.3, -1.4))
	var head: Vector3 = (sophia as CryingGirl).skeleton.to_global((sophia as CryingGirl).skeleton.get_bone_global_pose((sophia as CryingGirl).skeleton.find_bone("mixamorig_Head")).origin)
	var seen: Dictionary = wagon.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, head))
	_expect(not seen.is_empty() and (seen["position"] as Vector3).distance_to(head) > 0.15, "hidden behind the benches from there (almost: it is her crying that gives her away)")
	var crying: AudioStreamPlayer3D = sophia.get_node_or_null("Crying") as AudioStreamPlayer3D
	_expect(crying != null and crying.panning_strength >= 2.0 and wagon.to_local(crying.global_position).x < -0.5, "her crying is 3D and panned hard, coming from the left")
	var cry: AudioStreamPlayer3D = sophia.get_node_or_null("Crying") as AudioStreamPlayer3D
	_expect(cry != null and cry.playing and cry.stream != null and cry.max_distance > 20.0 and cry.unit_size < 6.0, "and her crying is heard, in 3D, from her (looped, louder as the player nears)")
	var movement: PlayerMovementController = player.movement_controller
	_expect(movement.is_corridor_locked(), "the player can only walk along the aisle")
	_expect(bool(flashlight.get("flashlight_input_enabled")), "the flashlight can be used again")
	var facing_vector: Vector3 = -player.get_node("Head").global_basis.z
	var to_her: Vector3 = sophia.global_position - player.global_position
	facing_vector.y = 0.0
	to_her.y = 0.0
	_expect(rad_to_deg(facing_vector.angle_to(to_her)) < 15.0, "looking down the aisle at her")

	# Sideways keys do nothing; back is limited (the locked door).
	var before_sideways: Vector3 = player.global_position
	Input.action_press("right")
	await _wait(0.6)
	Input.action_release("right")
	_expect(Vector2(player.global_position.x - before_sideways.x, player.global_position.z - before_sideways.z).length() < 0.05, "the sideways keys do nothing")
	Input.action_press("down")
	await _wait(1.6)
	Input.action_release("down")
	var back_distance: float = movement.get_corridor_distance()
	_expect(back_distance < -0.2 and back_distance >= -finale.back_limit - 0.1, "back stops at the locked door behind (%.2f m)" % back_distance)

	# ---- Forward, the whole wagon, until the cutscene takes over.
	Input.action_press("up")
	await _wait(1.2)
	var walk_speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	_expect(walk_speed > 0.3 and walk_speed < 0.9, "the walk is slow (%.2f m/s)" % walk_speed)
	await _until(func() -> bool: return finale.stage == DreamFinale.Stage.CUTSCENE, "the cutscene once she is near", 40.0)
	Input.action_release("up")
	var distance_at_start: float = _distance(player, sophia)
	var back_at_start: float = finale._distance_to_girl()
	_expect(back_at_start > finale.whisper_distance and back_at_start < finale.whisper_distance + 0.9, "it begins about two metres from her back, one short walk before the whisper (%.2f m)" % back_at_start)
	_expect(back_at_start <= finale.cutscene_distance + 0.02 and back_at_start > finale.cutscene_distance - 0.1, "not looking at her, at the latest %.1f m from her back (%.2f m)" % [finale.cutscene_distance, back_at_start])
	_expect(distance_at_start < 2.6, "not before the player is at the second row of benches from her (%.2f m from the end of the aisle)" % distance_at_start)
	_expect(player.view_locked, "the player has no control")
	var facing_yaw: float = _yaw_of(movement)
	Engine.time_scale = 2.0

	# Juliana walks on by herself, even against the keys.
	await _until(func() -> bool: return finale._auto_walking, "Juliana starting to walk by herself", 12.0)
	# (Seen at most a frame or two into the walk on.)
	var shot_at: float = finale._distance_to_girl()
	var camera_now: Camera3D = player.get_node("Head/Camera3D")
	var head_off: float = rad_to_deg((-camera_now.global_basis.z).angle_to(finale._girl_head() - camera_now.global_position))
	_expect(shot_at <= finale._reveal_spot + 0.01 and shot_at > finale._reveal_spot - 0.06 and finale._reveal_spot > 1.9 and finale._reveal_spot < 2.0, "the shot of her back was taken about %.2f m from her (%.2f m as the walk on starts)" % [finale._reveal_spot, shot_at])
	_expect(head_off < 6.0, "with her head and shoulders in the middle of the view (%.1f degrees off)" % head_off)
	_expect(bool(flashlight.get("flashlight_on")), "the flashlight is on as she walks up to the girl")
	_expect((-torch.global_basis.z).y < -0.1, "and it points down at the girl on the floor, not straight ahead (%.2f)" % (-torch.global_basis.z).y)
	var before_walk: float = _distance(player, sophia)
	Input.action_press("down")
	await _wait(0.5)
	Input.action_release("down")
	_expect(_distance(player, sophia) < before_walk - 0.2, "Juliana walks on towards her by herself, whatever keys are pressed (%.2f m closer)" % (before_walk - _distance(player, sophia)))
	var camera: Camera3D = player.get_node("Head/Camera3D")
	await _until(func() -> bool: return CaptionManager.label.text.contains("You're not supposed to be here."), "the whisper (as a caption)", 4.0)
	_expect(camera.get_node_or_null("Whisper") == null and not _any_sound(finale), "which is words only: nothing is heard")
	_expect(finale._cry != null and not finale._cry.playing, "and the girl's crying stopped the moment it came (while she is still there)")
	_expect(finale._sophia.visible, "she is still sitting there when the whisper comes")
	_expect(_distance(player, sophia) > 0.3 and _distance(player, sophia) < distance_at_start, "close to the end of the aisle, her back to the player (%.1f m)" % _distance(player, sophia))
	_expect(absf(finale._distance_to_girl() - finale.whisper_distance) < 0.08, "and %.1f m from her back when the whisper comes, level with the second bench, no nearer (%.2f m)" % [finale.whisper_distance, finale._distance_to_girl()])
	await _wait(0.9)
	_expect(finale.get("_tension") == null and finale.find_children("Tension", "AudioStreamPlayer", true, false).is_empty(), "the string tension is not in the wagon any more (it belongs to the house's 'shh')")
	_expect(bool(flashlight.get("flashlight_on")), "her flashlight is on for the search")
	await _wait(0.3)
	_expect(CaptionManager.label.text.contains("You're not supposed to be here."), "'You're not supposed to be here.' (%s)" % CaptionManager.label.text)
	var cutscene_distance_walked: float = distance_at_start - _distance(player, sophia)
	_expect(cutscene_distance_walked > 0.2 and cutscene_distance_walked < 1.4, "after under a second of walking (%.2f m)" % cutscene_distance_walked)

	# She turns round, scared: far round, and the girl is gone when she turns back.
	var max_turn: float = 0.0
	var gone_while_looking_back: bool = false
	var back_facing_after: bool = false
	var sophia_visible_when_facing_again: bool = true
	var turned_round: bool = false
	var waited: float = 0.0
	var max_beam_lead: float = 0.0
	# (Watched frame by frame as it is drawn, through to a few frames after the controls come back: the view must not jump when the
	# cutscene hands it to the player.)
	var cut_prev_forward: Vector3 = -camera.global_basis.z
	var cut_frames_after: int = -1
	var cut_handover_turn: float = 0.0
	while (finale.stage == DreamFinale.Stage.CUTSCENE or cut_frames_after < 6) and waited < 80.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if finale.stage != DreamFinale.Stage.CUTSCENE:
			cut_frames_after += 1
			cut_handover_turn = maxf(cut_handover_turn, rad_to_deg((-camera.global_basis.z).angle_to(cut_prev_forward)))

		cut_prev_forward = -camera.global_basis.z
		max_beam_lead = maxf(max_beam_lead, rad_to_deg((-torch.global_basis.z).angle_to(-camera.global_basis.z)))
		var turn: float = _yaw_of(movement) - facing_yaw
		max_turn = maxf(max_turn, turn)
		if turn > 170.0:
			turned_round = true
			if not sophia.visible:
				gone_while_looking_back = true

		if turned_round and absf(turn) < 8.0 and not back_facing_after:
			back_facing_after = true
			sophia_visible_when_facing_again = sophia.visible

	_expect(cut_handover_turn < 1.0, "the view does not jump when the cutscene gives the controls back (%.2f degrees)" % cut_handover_turn)
	_expect(max_beam_lead > 30.0, "the flashlight is pointed first and the head follows (the beam got %.0f degrees ahead of the view)" % max_beam_lead)
	_expect(max_turn > 175.0, "Juliana turns all the way round to look behind her (%.0f degrees)" % max_turn)
	_expect(gone_while_looking_back, "the girl is gone while she looks at the empty wagon")
	_expect(back_facing_after and not sophia_visible_when_facing_again, "and when she turns back to the crying girl there is nobody there")
	_expect(wagon.get_node_or_null("Ticket") == null, "nothing is left in her place")
	Engine.time_scale = 1.0
	_expect(finale.stage == DreamFinale.Stage.LEAVING, "then the controls come back")
	_expect(finale._exit_light_dead and not finale._wagon_lights[0].visible, "the lamp over the exit door is dead, the door is black")
	_expect(not player.view_locked, "the player can move and look again")
	var exit_look: Vector3 = -camera.global_basis.z
	exit_look.y = 0.0
	_expect(exit_look.normalized().dot(finale._corridor_axis) < -0.9, "facing the wagon exit")

	# ---- The walk to the corridor door is the player's own; the scene at the door starts when they are near it and looking at it.
	var door_scene: FinaleDoorScene = finale._door_scene
	_expect(door_scene != null and wagon.get_node_or_null("Creature") != null, "the wagon has the head and the hands of the corridor door")
	_expect(movement.is_corridor_locked() and is_equal_approx(float(movement.get("corridor_speed_scale")), FinaleDoorScene.WALK_SCALE), "she is held to the aisle and walks slowly (%.2f of the usual pace)" % float(movement.get("corridor_speed_scale")))
	var doorway: Node3D = wagon.get_node("Creature").get_node("Doorway") as Node3D
	_expect(doorway.visible, "the corridor door is a black opening")
	_expect(finale.stage != DreamFinale.Stage.GRABBED and finale.stage != DreamFinale.Stage.DOOR, "nothing happens as she stands there")
	await _wait(1.8)
	var start_z: float = wagon.to_local(player.global_position).z
	Input.action_press("up")
	await _wait(1.5)
	_expect((finale.stage == DreamFinale.Stage.LEAVING or finale.stage == DreamFinale.Stage.DOOR) and wagon.to_local(player.global_position).z > start_z + 0.3, "the forward key walks her towards the door (stage %d, moved %.2f m)" % [finale.stage, wagon.to_local(player.global_position).z - start_z])
	await _until(func() -> bool: return finale.stage == DreamFinale.Stage.DOOR, "the scene at the door when she is near it", 25.0)
	var stopped_at: float = FinaleDoorScene.DOOR_Z - wagon.to_local(player.global_position).z
	_expect(stopped_at > FinaleDoorScene.TRIGGER_DISTANCE - 1.3 and stopped_at < FinaleDoorScene.TRIGGER_DISTANCE + 0.4, "about three and a half metres from the door (%.2f m)" % stopped_at)
	Input.action_release("up")
	var creature: FinaleCreature = door_scene.creature
	Engine.time_scale = 3.0
	var hit_seen: bool = false
	var riser_seen: bool = false
	var hit_face_clear: bool = false
	var view_locked_at: float = -1.0
	var waited_door: float = 0.0
	# The drag, frame by frame (three times the speed, so on the game's own clock, where a frame is 0.05 s of the riser): when it begins and ends,
	# how far the body and the clawing are from their curves, and whether anything of the old button-mash prompt ever comes on the screen.
	var drag_clock: float = -1.0
	var final_haul_clock: float = -1.0
	var grab_clock: float = -1.0
	var fall_z: float = 0.0
	var drag_times: PackedFloat32Array = PackedFloat32Array()
	var drag_travel: PackedFloat32Array = PackedFloat32Array()
	var off_hauls: float = 0.0
	var off_rig: float = 0.0
	var prompt_seen: String = ""
	while finale.stage == DreamFinale.Stage.DOOR and waited_door < 60.0:
		await get_tree().process_frame
		waited_door += get_process_delta_time()
		var hit: AudioStreamPlayer = door_scene.get_node_or_null("HorrorHit") as AudioStreamPlayer
		if hit != null and hit.playing and not hit_seen:
			hit_seen = true
			hit_face_clear = creature.face_clear

		var riser: AudioStreamPlayer = door_scene.get_node_or_null("EndingRiser") as AudioStreamPlayer
		riser_seen = riser_seen or (riser != null and riser.playing)
		if player.view_locked and view_locked_at < 0.0:
			view_locked_at = waited_door
			_expect(creature.face_angle > -1.7 and creature._face.visible, "the head is there when she jumps (%.2f)" % creature.face_angle)

		if prompt_seen.is_empty():
			prompt_seen = _qte_on_screen()

		# (Read before the scene's own frame: the body is where the last frame put it, on the clock it read then, which is this one. The drag
		# keeps to the clock as its picture is seen, a frame on.)
		var clock: float = door_scene.scare_clock()
		var shown_at: float = clock + FinaleDoorScene.DISPLAY_LEAD_SECONDS
		if door_scene._dragging:
			if drag_clock < 0.0:
				drag_clock = clock
				fall_z = door_scene._fall_z

			var travel: float = wagon.to_local(player.global_position).z - fall_z
			drag_times.append(shown_at)
			drag_travel.append(travel)
			off_hauls = maxf(off_hauls, absf(travel - FinaleDoorScene.drag_offset(shown_at)))
			off_rig = maxf(off_rig, maxf(absf(door_scene._stroke_gain - FinaleDoorScene.drag_grip(shown_at)), absf(door_scene._strain - FinaleDoorScene.drag_strain(shown_at))))
		elif drag_clock >= 0.0 and final_haul_clock < 0.0:
			final_haul_clock = clock

		if door_scene._grabbing and grab_clock < 0.0:
			grab_clock = clock

	var black_clock: float = door_scene.scare_clock()
	var hauled: float = wagon.to_local(player.global_position).z - fall_z
	Engine.time_scale = 1.0
	_expect(hit_seen and riser_seen, "the head has the horror hit and the ending riser")
	_expect(hit_face_clear, "the hit comes once its face is clear in the doorway")
	_expect(view_locked_at > 0.0, "she falls and the view is the scene's own")
	_expect(prompt_seen.is_empty(), "no prompt, key or bar comes on the screen (%s)" % ("none" if prompt_seen.is_empty() else prompt_seen))
	_expect(not "struggle" in door_scene and door_scene.find_children("*", "CanvasLayer", true, false).is_empty(), "the door scene has no struggle, nor anything of its own on the screen")
	_expect(absf(drag_clock - FinaleDoorScene.DRAG_AT) < 0.08, "the drag begins %.2f s into the riser" % drag_clock)
	_expect(off_hauls < 0.002, "the body keeps to the three hauls, frame by frame (%.4f m off at most over %d frames)" % [off_hauls, drag_times.size()])
	_expect(off_rig < 0.001, "and the clawing and the lean to theirs (%.4f off at most)" % off_rig)
	_check_hauls(drag_times, drag_travel, 0.07)
	_expect(absf(final_haul_clock - FinaleDoorScene.FINAL_HAUL_AT) < 0.08, "the drag ends and the final haul begins %.2f s into the riser" % final_haul_clock)
	_expect(absf(grab_clock - FinaleDoorScene.GRAB_AT) < 0.08, "the hands come %.2f s into it" % grab_clock)
	_expect(absf(hauled - 1.9 - 1.4) < 0.02, "hauled 1.9 m by the drag and 1.4 m more by the final haul (%.2f m from where the yank left her)" % hauled)
	_expect(finale.stage == DreamFinale.Stage.GRABBED, "then the hands get her")
	# (Read a frame or two after it, three times the speed: a frame is 0.05 s of it.)
	_expect(black_clock > FinaleDoorScene.CAUGHT_AT - FinaleDoorScene.DISPLAY_LEAD_SECONDS - 0.01 and black_clock < FinaleDoorScene.CAUGHT_AT + 0.12, "and the picture is black %.2f s into the riser" % black_clock)
	_expect(not movement.is_corridor_locked(), "(the corridor lock is let go)")
	var black: ColorRect = finale._black_rect
	_expect(black != null and black.modulate.a > 0.99, "the picture snaps to black")
	_expect(finale.is_next_scene_ready() and finale.next_scene_ready_msec > 0, "the bedroom's scene was loaded before the black (in %.2f s from the wagon)" % ((finale.next_scene_ready_msec - finale.next_scene_requested_msec) / 1000.0))
	# Frame by frame through the black to the hand-over: nothing of the world is shown, the player is still held, no title comes (not on the
	# riser's cut, nor at all: it is the bedroom's now), and only the riser is heard: its climax, its cut and its tail, playing to the end of its
	# fade, after which it is gone by itself. The finale lets go half a second after that, on the riser's clock.
	var black_frames: int = 0
	var opened: int = 0
	var let_go: int = 0
	var other_sounds: PackedStringArray = PackedStringArray()
	var prompt_in_black: String = ""
	var title_seen_at: float = -1.0
	var riser_gone_at: float = -1.0
	var riser_last_db: float = 0.0
	var tail_stopped_early: bool = false
	var tail_top_db: float = -80.0
	var last_clock: float = black_clock
	while finished_count[0] == 0 and black_frames < 1500:
		var tail_riser: AudioStreamPlayer = door_scene.get_node_or_null("EndingRiser") as AudioStreamPlayer
		if tail_riser != null:
			riser_last_db = tail_riser.volume_db
			tail_stopped_early = tail_stopped_early or not tail_riser.playing
			if last_clock > EndingRiserSound.CUT_AT + 0.05 and last_clock < EndingRiserSound.CUT_AT + EndingRiserSound.TAIL_HOLD:
				tail_top_db = maxf(tail_top_db, tail_riser.volume_db)
		elif riser_gone_at < 0.0:
			riser_gone_at = last_clock

		await get_tree().process_frame
		if finished_count[0] > 0:
			break

		black_frames += 1
		last_clock = door_scene.scare_clock()
		if black.modulate.a < 0.99:
			opened += 1
		if not player.view_locked:
			let_go += 1
		if prompt_in_black.is_empty():
			prompt_in_black = _qte_on_screen()
		if title_seen_at < 0.0:
			for layer: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
				if layer is TitleCard:
					title_seen_at = last_clock
		for node: Node in finale.find_children("*", "AudioStreamPlayer", true, false) + wagon.find_children("*", "AudioStreamPlayer3D", true, false):
			# (The whisper, 1.9 s, is heard in real time while the scene runs three times as fast: at its own speed it is over long before the black, see below.)
			if bool(node.get("playing")) and node.name != &"EndingRiser" and node.name != &"Crying" and node.name != &"Whisper" and not other_sounds.has(String(node.name)):
				other_sounds.append(String(node.name))

	_expect(finished_count[0] == 1, "the finale lets go (%d frames of black)" % black_frames)
	_expect(opened == 0 and let_go == 0, "the black holds every frame to the hand-over, the player still held")
	_expect(title_seen_at < 0.0, "no title card comes, on the riser's cut or after it (%s)" % ("none" if title_seen_at < 0.0 else "one %.2f s into the riser" % title_seen_at))
	_expect(prompt_in_black.is_empty(), "with no prompt over the black (%s)" % ("none" if prompt_in_black.is_empty() else prompt_in_black))
	_expect(other_sounds.is_empty(), "nothing but the riser is heard in the black (%s)" % ", ".join(other_sounds))
	_expect(PlaceholderAudio.make_whisper().get_length() < FinaleDoorScene.CAUGHT_AT - 3.0, "(the whisper with the hit is over seconds before the black: %.1f s)" % PlaceholderAudio.make_whisper().get_length())
	_expect(not tail_stopped_early and absf(tail_top_db - EndingRiserSound.VOLUME_DB) < 0.5, "the riser's tail is heard after the cut, at its level (%.1f dB), playing to the end of its fade" % tail_top_db)
	_expect(absf(riser_gone_at - FinaleDoorScene.TAIL_END_AT) < 0.06 and riser_last_db < -50.0, "it faded out (%.0f dB) and was gone by itself %.2f s into the riser" % [riser_last_db, riser_gone_at])
	_expect(last_clock < FinaleDoorScene.HANDOVER_AT and last_clock > FinaleDoorScene.HANDOVER_AT - 0.06, "the finale lets go %.2f s into the riser, half a second after the tail: never before it" % last_clock)
	_expect(finale.stage == DreamFinale.Stage.DONE, "it is over")
	# Nothing is saved in the dream: the demo's last save (its end, the bedroom's checkpoint) is the bedroom's, and the call stays made.
	_expect(not bool(SaveManager.get_state_value(&"puzzles", &"demo_complete", false)), "the finale does not mark the demo finished (the bedroom does, once she has woken)")
	_expect(bool(SaveManager.get_state_value(&"puzzles", &"orelhao_call_done", false)), "and the call stays made")
	_expect(SaveManager.get_manual_player_state(TEST_SCENE_PATH).is_empty() and SaveManager.get_active_checkpoint_id() == "finale_test_start", "and nothing is saved: no place to come back to in the dream (%s)" % SaveManager.get_active_checkpoint_id())
	_expect(is_equal_approx(AudioServer.get_bus_volume_db(0), volume_before), "the master volume is back")

	Input.action_release("up")
	root.queue_free()
	await get_tree().process_frame


## The button-mash struggle is gone: its script, its prompt (in English, in Portuguese and in the template), and anything of it in the door scene.
func _check_no_struggle() -> void:
	print("-- no struggle left")
	_expect(not FileAccess.file_exists("res://scripts/ui/finale_struggle.gd") and not FileAccess.file_exists("res://scripts/ui/finale_struggle.gd.uid"), "the struggle's script is gone")
	for path: String in ["res://localization/en.po", "res://localization/pt_BR.po", "res://localization/messages.pot"]:
		var catalogue: String = FileAccess.get_file_as_string(path)
		_expect(not catalogue.is_empty() and not catalogue.contains("STRUGGLE_PROMPT"), "its prompt is not in %s" % path.get_file())

	var door: FinaleDoorScene = FinaleDoorScene.new()
	var leftovers: PackedStringArray = PackedStringArray()
	for member: String in ["struggle", "_struggling", "_strain_time"]:
		if member in door:
			leftovers.append(member)

	for method: String in ["end_struggle", "_run_struggle", "_on_struggle_pressed"]:
		if door.has_method(method):
			leftovers.append(method)

	_expect(leftovers.is_empty(), "and the door scene keeps nothing of it (%s)" % ("nothing" if leftovers.is_empty() else ", ".join(leftovers)))
	door.free()


## The end goes on in the bedroom (`chapter_01_town.tscn`): the dream has no title card any more (it is the bedroom's, once she has woken), and
## the finale does not leave the scene (which frees the door scene, and the riser with it) before the riser's tail has faded out by itself:
## half a second after it, in the silence.
func _check_end_unchanged() -> void:
	print("-- the end goes on in the bedroom")
	var fresh: DreamFinale = DreamFinale.new()
	_expect(fresh.change_scene_at_end and fresh.next_scene_path == "res://scenes/levels/chapter_01_town.tscn", "the finale goes on in Juliana's town (her bedroom) at its end")
	var leftovers: PackedStringArray = PackedStringArray()
	for member: String in ["main_menu_path", "save_scene_path", "black_hold_seconds", "title_fade_in_seconds", "title_hold_seconds", "title_fade_out_seconds"]:
		if member in fresh:
			leftovers.append(member)
	if fresh.has_signal(&"title_shown") or fresh.has_method(&"_show_title"):
		leftovers.append("its title")
	_expect(leftovers.is_empty(), "with no title card or save of its own (%s)" % ("nothing left" if leftovers.is_empty() else ", ".join(leftovers)))
	var tail_gone_at: float = EndingRiserSound.CUT_AT + EndingRiserSound.TAIL_HOLD + EndingRiserSound.TAIL_FADE
	_expect(is_equal_approx(FinaleDoorScene.TAIL_END_AT, tail_gone_at) and is_equal_approx(FinaleDoorScene.HANDOVER_AT, tail_gone_at + 0.5), "it leaves the scene %.2f s into the riser, half a second after the riser's tail has faded out by itself (%.2f s)" % [FinaleDoorScene.HANDOVER_AT, tail_gone_at])
	_expect(is_equal_approx(fresh.handover_hold_seconds, FinaleDoorScene.HANDOVER_AT - FinaleDoorScene.CAUGHT_AT), "(and without the door scene's clock, the same %.1f s after the black)" % fresh.handover_hold_seconds)
	fresh.free()


## The drag is a cinematic: the door scene alone (the wagon and the player, nothing of the finale around it) is played three times from the same
## spot, at the game's own speed and on the riser's own clock: with no presses, then with the interact key pressed 6 and 12 times a second from
## the hit on. Each play must keep to the script (the drag's curves, at the drag's time) frame by frame, and so be the same as the others: every
## beat, the body, the clawing, the view the scene sets and the camera itself. The first play is also heard out to the end of the riser's tail,
## and its drag is measured haul by haul.
func _check_drag_ignores_input() -> void:
	print("-- the door scene alone: no presses, then 6 and 12 a second")
	# (No save session: the scenario's would put every new player back where it was saved, at the overlook, to fall from there.)
	SaveManager.suspend_session(false)
	# (The player's own breathing and sway, on their own clock and not the riser's, would differ from one play to the next: off, not saved.)
	var bob_before: bool = GameSettings.get_head_bob_enabled()
	GameSettings.set_head_bob_enabled(false, false)
	var tail_end: float = EndingRiserSound.CUT_AT + EndingRiserSound.TAIL_HOLD + EndingRiserSound.TAIL_FADE
	var runs: Array[DoorWatch] = []
	for rate: float in [0.0, 6.0, 12.0]:
		runs.append(await _play_door(rate, tail_end + 0.3 if rate == 0.0 else FinaleDoorScene.CAUGHT_AT + 0.25))

	GameSettings.set_head_bob_enabled(bob_before, false)
	var strokes_table: PackedFloat32Array = _strokes_table()
	for run: DoorWatch in runs:
		var label: String = "no presses" if run.presses_per_second <= 0.0 else "%d presses a second (%d made)" % [int(run.presses_per_second), run.presses]
		_expect(run.prompt_seen.is_empty(), label + ": no prompt, key or bar comes on the screen (%s)" % ("none" if run.prompt_seen.is_empty() else run.prompt_seen))
		if run.presses_per_second > 0.0:
			_expect(run.presses >= int(run.presses_per_second * FinaleDoorScene.CAUGHT_AT), "  pressed from the hit to past the black")

		var spawn_off: float = Vector2(run.start_at.x, run.start_at.z - FinaleDoorScene.TRIGGER_Z - 0.5).length()
		_expect(spawn_off < 0.01 and run.drag_highest - run.drag_lowest < 0.01, "  (she is where she was put when the head comes, %.3f m off, and on the floor all through the drag: %.3f m up or down)" % [spawn_off, run.drag_highest - run.drag_lowest])
		# The script, frame by frame: the body, the size of her strokes and her lean are the drag's curves at the drag's time, and her strokes are
		# the claw rate's, added up from `DRAG_AT`.
		var off_body: float = 0.0
		var off_rig: float = 0.0
		var off_strokes: float = 0.0
		for k: int in run.drag_times.size():
			var t: float = run.drag_times[k]
			off_body = maxf(off_body, absf(run.drag_travel[k] - FinaleDoorScene.drag_offset(t)))
			off_rig = maxf(off_rig, maxf(absf(run.drag_gains[k] - FinaleDoorScene.drag_grip(t)), absf(run.drag_strains[k] - FinaleDoorScene.drag_strain(t))))
			off_strokes = maxf(off_strokes, absf(run.drag_phases[k] - _strokes_at(strokes_table, t)))

		_expect(run.drag_times.size() > 100 and off_body < 0.001 and off_rig < 0.0005 and off_strokes < 0.002, "  keeps to the script all through the drag (%d frames): the body to %.4f m, the size of her strokes and her lean to %.4f, her strokes to %.4f of one" % [run.drag_times.size(), off_body, off_rig, off_strokes])
		# The drag's time: the riser's clock as it is seen (a frame on), within the clock's own unevenness (it is read off the sound, a mix at a
		# time), moving on smoothly with the frames and never back.
		var behind: float = 0.0
		var uneven: float = 0.0
		for k: int in run.drag_times.size():
			behind = maxf(behind, absf(run.drag_times[k] - run.drag_clocks[k] - FinaleDoorScene.DISPLAY_LEAD_SECONDS))
			if k >= 2:
				var frame: float = run.drag_ticks[k] - run.drag_ticks[k - 1]
				uneven = maxf(uneven, absf(run.drag_times[k] - run.drag_times[k - 1] - frame) / maxf(frame, 0.001))

		_expect(behind < 0.02 and uneven < 0.1, "  on the riser's clock (%.4f s off it at most) and smooth: each frame moves the drag on by the frame's own time, %.1f%% off it at most" % [behind, uneven * 100.0])

	# The play without presses, haul by haul (from where the yank left her), how she claws through it, its beats and the riser to the end.
	var quiet: DoorWatch = runs[0]
	_expect(absf(float(quiet.beats["drag"]) - FinaleDoorScene.DRAG_AT) < 0.03, "the drag begins %.3f s into the riser" % float(quiet.beats["drag"]))
	_check_hauls(quiet.drag_times, quiet.drag_travel, 0.035, quiet.drag_ticks)
	var rate_before: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var grip_low: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0])
	var lean_high: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
	var grip_in_pauses: float = 1.0
	var lean_in_pauses: float = 0.0
	var hauls: int = FinaleDoorScene.HAUL_METRES.size()
	for k: int in quiet.drag_times.size():
		var t: float = quiet.drag_times[k]
		for haul: int in hauls + 1:
			# The pace of her clawing as each pause (and the drag) ends.
			var pause_end: float = FinaleDoorScene.HAUL_FROM[haul] if haul < hauls else FinaleDoorScene.FINAL_HAUL_AT
			if t <= pause_end:
				rate_before[haul] = quiet.drag_rates[k]
				break

		for haul: int in hauls:
			if t > FinaleDoorScene.HAUL_FROM[haul] and t < FinaleDoorScene.HAUL_TO[haul]:
				grip_low[haul] = minf(grip_low[haul], quiet.drag_gains[k])
			if t > FinaleDoorScene.HAUL_FROM[haul] and t < FinaleDoorScene.HAUL_TO[haul] + FinaleDoorScene.LEAN_LINGER:
				lean_high[haul] = maxf(lean_high[haul], quiet.drag_strains[k])
			# The pause after it, once its lean is over (not the last pause: it is short, and the last haul's lean is still going out in it).
			if haul + 1 < hauls and t > FinaleDoorScene.HAUL_TO[haul] + FinaleDoorScene.LEAN_LINGER + 0.02 and t < FinaleDoorScene.HAUL_FROM[haul + 1] - 0.02:
				grip_in_pauses = minf(grip_in_pauses, quiet.drag_gains[k])
				lean_in_pauses = maxf(lean_in_pauses, quiet.drag_strains[k])

	var strokes: float = quiet.drag_phases[quiet.drag_phases.size() - 1] if quiet.drag_phases.size() > 0 else 0.0
	_expect(strokes > 3.0, "she claws all through it by herself, hand after hand (%.2f strokes)" % strokes)
	_expect(rate_before[0] < rate_before[1] and rate_before[1] < rate_before[2] and rate_before[2] < rate_before[3], "faster through every pause (%.2f, %.2f, %.2f and %.2f strokes a second as each ends)" % [rate_before[0], rate_before[1], rate_before[2], rate_before[3]])
	_expect(grip_low[0] < 0.7 and grip_low[1] < 0.7 and grip_low[2] < 0.6 and grip_in_pauses > 0.99, "her strokes falter in every haul (down to %.2f, %.2f and %.2f of a stroke) and are whole between them" % [grip_low[0], grip_low[1], grip_low[2]])
	_expect(lean_high[0] > 0.6 and lean_high[1] > 0.6 and lean_high[2] > 0.9 and lean_in_pauses < 0.02, "and she is thrown back with every haul (lean %.2f, %.2f and %.2f), not between them (%.2f)" % [lean_high[0], lean_high[1], lean_high[2], lean_in_pauses])
	var final_from: float = _travel_near(quiet, FinaleDoorScene.FINAL_HAUL_AT - 0.03)
	var final_to: float = _travel_near(quiet, FinaleDoorScene.CAUGHT_AT - 0.02)
	_expect(absf(float(quiet.beats["final_haul"]) - FinaleDoorScene.FINAL_HAUL_AT) < 0.03 and absf(final_to - final_from - 1.4) < 0.01, "the final haul begins %.3f s into the riser and takes her %.3f m" % [float(quiet.beats["final_haul"]), final_to - final_from])
	_expect(absf(float(quiet.beats["grab"]) - FinaleDoorScene.GRAB_AT) < 0.03, "the hands come %.3f s into it" % float(quiet.beats["grab"]))
	_expect(float(quiet.beats["captured"]) > FinaleDoorScene.CAUGHT_AT - FinaleDoorScene.DISPLAY_LEAD_SECONDS - 0.01 and float(quiet.beats["captured"]) < FinaleDoorScene.CAUGHT_AT + 0.03, "and the black %.3f s into it" % float(quiet.beats["captured"]))
	# The riser: playing through its cut, at its own level for its tail's hold, then fading (never cut), and gone by itself at the end of its fade.
	var held: bool = true
	var fading: bool = false
	var last_db: float = 0.0
	for point: Vector2 in quiet.tail:
		last_db = point.y
		if point.x < EndingRiserSound.CUT_AT + EndingRiserSound.TAIL_HOLD - 0.03:
			held = held and is_equal_approx(point.y, EndingRiserSound.VOLUME_DB)
		elif point.x > EndingRiserSound.CUT_AT + EndingRiserSound.TAIL_HOLD + 0.2 and point.x < tail_end - 0.2:
			fading = fading or (point.y < EndingRiserSound.VOLUME_DB - 3.0 and point.y > -59.0)

	var gone: float = float(quiet.beats["riser_gone"])
	_expect(float(quiet.beats["cut"]) >= 0.0 and held and fading, "the riser plays through its cut (%.3f s), its tail held and then fading out" % float(quiet.beats["cut"]))
	_expect(gone > tail_end - 0.03 and gone < tail_end + 0.06 and last_db < -50.0, "and it is gone by itself %.2f s into it, at the end of its fade (%.2f s, last heard at %.0f dB): not cut off" % [gone, tail_end, last_db])

	# The plays with presses against the one without, at the same moments of the drag (the one without read between its frames).
	for run: DoorWatch in runs.slice(1):
		var label: String = "%d presses a second" % int(run.presses_per_second)
		var beat_off: float = 0.0
		for beat: String in ["locked", "drag", "final_haul", "grab", "captured"]:
			beat_off = maxf(beat_off, absf(float(run.beats[beat]) - float(quiet.beats[beat])))

		_expect(beat_off < 0.025, label + ": the fall, the drag, the final haul, the hands and the black on the same frames of the riser (%.3f s apart at most)" % beat_off)
		var body_off: float = 0.0
		var strokes_off: float = 0.0
		var angles: Vector2 = Vector2(0.0, -INF)
		var offsets: Vector2 = Vector2(0.0, -INF)
		var compared: int = 0
		for k: int in run.drag_times.size():
			var t: float = run.drag_times[k]
			var at: Vector2 = _between(quiet.drag_times, t)
			if at.x < 0.0:
				continue

			var j: int = int(at.x)
			body_off = maxf(body_off, absf(run.drag_travel[k] - lerpf(quiet.drag_travel[j], quiet.drag_travel[j + 1], at.y)))
			strokes_off = maxf(strokes_off, absf(run.drag_phases[k] - lerpf(quiet.drag_phases[j], quiet.drag_phases[j + 1], at.y)))
			angles = angles.max(_off_between(quiet.drag_times, quiet.drag_angles, t, run.drag_angles[k], 0.5))
			offsets = offsets.max(_off_between(quiet.drag_times, quiet.drag_offsets, t, run.drag_offsets[k], 0.5))
			compared += 1

		# (The size of her strokes and her lean are the script's at every frame of every play, see above: the same.)
		_expect(compared > 100 and body_off < 0.001 and strokes_off < 0.002, "  through the drag (%d frames) the body (%.4f m off at most) and her strokes (%.4f of one) are those of the play without presses" % [compared, body_off, strokes_off])
		var eyes: Vector2 = Vector2(0.0, -INF)
		var looks: Vector2 = Vector2(0.0, -INF)
		var steps: int = 0
		for k: int in run.camera_times.size():
			var eye: Vector2 = _off_between(quiet.camera_times, quiet.camera_eyes, run.camera_times[k], run.camera_eyes[k], 1.0)
			if eye.x < 0.0:
				continue

			eyes = eyes.max(eye)
			looks = looks.max(_off_between(quiet.camera_times, quiet.camera_looks, run.camera_times[k], run.camera_looks[k], 1.0))
			steps += 1

		# (Read at different moments, the view can only be compared to within what it moves about there between two frames, where a hand lands it
		# turns sharply: half a frame's movement for what the scene sets, a whole one for the camera, which turns a physics step after it and so a
		# frame later now and then.)
		_expect(angles.y < 0.1 and offsets.y < 0.001, "  and so is the view it sets, within half a frame's movement of it: its angles %.3f degrees off at most, its offset %.4f m (%.3f degrees and %.4f m past that)" % [angles.x, offsets.x, maxf(angles.y, 0.0), maxf(offsets.y, 0.0)])
		_expect(steps > 100 and eyes.y < 0.001 and looks.y < 0.002, "  and the camera itself (%d physics steps), within a frame's movement of it: its eye %.4f m off at most, its look %.3f degrees (%.4f m and %.3f degrees past that)" % [steps, eyes.x, rad_to_deg(looks.x), maxf(eyes.y, 0.0), rad_to_deg(maxf(looks.y, 0.0))])
		var ends_off: float = maxf(absf(run.fall_travel - quiet.fall_travel), absf(_travel_near(run, FinaleDoorScene.CAUGHT_AT - 0.02) - _travel_near(quiet, FinaleDoorScene.CAUGHT_AT - 0.02)))
		_expect(ends_off < 0.003, "  and she is where the yank left her, and where the final haul leaves her, to %.4f m" % ends_off)

	for run: DoorWatch in runs:
		run.queue_free()


## Where `t` falls in `times` (sorted), within the drag and away from its ends (`DRAG_AT` + 0.02 to `FINAL_HAUL_AT` - 0.04): the index of the sample
## before it and how far it is towards the next (0 to 1); (-1, 0) if it is outside.
func _between(times: PackedFloat32Array, t: float) -> Vector2:
	if t < FinaleDoorScene.DRAG_AT + 0.02 or t > FinaleDoorScene.FINAL_HAUL_AT - 0.04:
		return Vector2(-1.0, 0.0)

	var j: int = times.bsearch(t)
	if j <= 0 or j >= times.size():
		return Vector2(-1.0, 0.0)

	var span: float = times[j] - times[j - 1]
	return Vector2(float(j - 1), clampf((t - times[j - 1]) / span, 0.0, 1.0) if span > 0.0 else 0.0)


## How far `value` (read at `t`) is from another play's `values` (read at `times`) read between their frames there (x), and by how much, on its
## worst axis, that is more than `frames` of what those move on that axis in a frame about there (y): the plays are read at different moments,
## and where a hand lands the view turns sharply, so between two frames it is not known any closer. (-1, -1) outside the drag's middle (see `_between`).
func _off_between(times: PackedFloat32Array, values: PackedVector3Array, t: float, value: Vector3, frames: float) -> Vector2:
	var at: Vector2 = _between(times, t)
	if at.x < 0.0:
		return Vector2(-1.0, -1.0)

	var j: int = int(at.x)
	var expected: Vector3 = values[j].lerp(values[j + 1], at.y)
	var beyond: float = -INF
	for axis: int in 3:
		var step: float = 0.0
		for i: int in range(maxi(j - 1, 0), mini(j + 2, values.size() - 1)):
			step = maxf(step, absf(values[i + 1][axis] - values[i][axis]))

		beyond = maxf(beyond, absf(value[axis] - expected[axis]) - step * frames)

	return Vector2(value.distance_to(expected), beyond)


## Her strokes through the drag by the script: the claw rate (`drag_effort`, from `CLAW_SLOW_RATE` to `CLAW_FAST_RATE`) added up from `DRAG_AT`,
## a value every millisecond to past `FINAL_HAUL_AT` (read with `_strokes_at`).
func _strokes_table() -> PackedFloat32Array:
	var table: PackedFloat32Array = PackedFloat32Array([0.0])
	var strokes: float = 0.0
	var t: float = FinaleDoorScene.DRAG_AT
	while t < FinaleDoorScene.FINAL_HAUL_AT + 0.05:
		for part: int in 4:
			var middle: float = t + (float(part) + 0.5) * 0.00025
			strokes += 0.00025 * lerpf(FinaleDoorScene.CLAW_SLOW_RATE, FinaleDoorScene.CLAW_FAST_RATE, FinaleDoorScene.drag_effort(middle))

		t += 0.001
		table.append(strokes)

	return table


## Her strokes by the script `t` seconds into the riser (see `_strokes_table`).
func _strokes_at(table: PackedFloat32Array, t: float) -> float:
	var at: float = (t - FinaleDoorScene.DRAG_AT) / 0.001
	var i: int = clampi(int(floorf(at)), 0, table.size() - 2)
	return lerpf(table[i], table[i + 1], clampf(at - float(i), 0.0, 1.0))


## One play of the door scene alone (see `_check_drag_ignores_input`): the player half a metre past where the scene begins, in the middle of the aisle,
## looking at the door, as thin as in the wagon; the interact key pressed `presses_per_second` times a second; watched until `until_clock` on the riser.
func _play_door(presses_per_second: float, until_clock: float) -> DoorWatch:
	Engine.time_scale = 1.0
	var root: Node3D = Node3D.new()
	add_child(root)
	var wagon: Node3D = (load("res://scenes/objects/train_wagon.tscn") as PackedScene).instantiate()
	wagon.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(13.86)), Vector3(0.0, 0.3, 0.0))
	root.add_child(wagon)
	var player: CharacterBody3D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	# (Its own copy of the capsule: the scene's is shared with every player made after it.)
	var body: CollisionShape3D = player.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D
	body.shape = body.shape.duplicate() as Shape3D
	(body.shape as CapsuleShape3D).radius = 0.12
	var door: FinaleDoorScene = FinaleDoorScene.new()
	door.name = "DoorScene"
	root.add_child(door)
	door.setup(wagon, player)
	door.show_doorway(true)
	player.global_position = wagon.to_global(Vector3(0.0, door.creature.floor_y + 0.9, FinaleDoorScene.TRIGGER_Z + 0.5))
	var movement: PlayerMovementController = player.movement_controller
	var to_door: Vector3 = wagon.global_basis * Vector3.BACK
	movement.look_yaw = -rad_to_deg(atan2(-to_door.x, -to_door.z) - player.global_rotation.y)
	movement.look_pitch = 0.0
	for i: int in 20:
		await get_tree().physics_frame

	var watch: DoorWatch = DoorWatch.new()
	watch.door = door
	watch.wagon = wagon
	watch.player = player
	watch.movement = movement
	watch.camera = player.get_node("Head/Camera3D") as Camera3D
	watch.presses_per_second = presses_per_second
	watch.until_clock = until_clock
	watch.prompt_check = _qte_on_screen
	add_child(watch)
	var yaw: float = movement.look_yaw
	door.begin()
	var waited: float = 0.0
	while not watch.done and waited < 25.0:
		# (Held on the door until the hit, when the scene takes the view.)
		if door.scare_clock() < 0.0:
			movement.look_yaw = yaw
			movement.look_pitch = 0.0

		await get_tree().process_frame
		waited += get_process_delta_time()

	watch.set_process(false)
	watch.set_physics_process(false)
	_expect(watch.done, "played through, %d presses a second: %d made" % [int(presses_per_second), watch.presses])
	door.cleanup()
	root.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	return watch


## How far the body had gone since the hit at `clock` (the frame nearest it).
func _travel_near(watch: DoorWatch, clock: float) -> float:
	var nearest: int = clampi(watch.clocks.bsearch(clock), 0, watch.clocks.size() - 1)
	return watch.travel[nearest]


## The drag's travel (metres from where the yank left her, at `times`: the riser's clock as each picture is seen) against the hauls: still before
## the first, between them and after the last; each haul's distance, the body seen to start and stop within `slack` of its times (a frame's worth,
## and the first and last millimetre of an eased haul); 1.9 m in all; never faster than `DRAG_SPEED_CAP` from one frame to the next (in the game's own
## time, `game_times`, if given: the cap's).
func _check_hauls(times: PackedFloat32Array, travel: PackedFloat32Array, slack: float, game_times: PackedFloat32Array = PackedFloat32Array()) -> void:
	var hauls: int = FinaleDoorScene.HAUL_METRES.size()
	var done: float = 0.0
	var still_off: float = 0.0
	for haul: int in hauls + 1:
		var rest_from: float = FinaleDoorScene.HAUL_TO[haul - 1] if haul > 0 else FinaleDoorScene.DRAG_AT
		var rest_to: float = FinaleDoorScene.HAUL_FROM[haul] if haul < hauls else FinaleDoorScene.FINAL_HAUL_AT
		for k: int in times.size():
			if times[k] > rest_from + 0.005 and times[k] < rest_to - 0.005:
				still_off = maxf(still_off, absf(travel[k] - done))

		if haul == hauls:
			break

		var began: float = -1.0
		var ended: float = -1.0
		var before: float = 0.0
		var after: float = 0.0
		for k: int in times.size():
			if began < 0.0 and travel[k] > done + 0.001:
				began = times[k]
			if ended < 0.0 and travel[k] >= done + FinaleDoorScene.HAUL_METRES[haul] - 0.001:
				ended = times[k]
			if times[k] < FinaleDoorScene.HAUL_FROM[haul]:
				before = travel[k]
			if after == 0.0 and times[k] > FinaleDoorScene.HAUL_TO[haul]:
				after = travel[k]

		var on_time: bool = began >= FinaleDoorScene.HAUL_FROM[haul] and began < FinaleDoorScene.HAUL_FROM[haul] + slack and ended > FinaleDoorScene.HAUL_TO[haul] - slack and ended < FinaleDoorScene.HAUL_TO[haul] + slack
		_expect(on_time and absf(after - before - FinaleDoorScene.HAUL_METRES[haul]) < 0.002, "haul %d (%.2f to %.2f s, %.2f m): the body moves from %.3f to %.3f s, %.3f m" % [haul + 1, FinaleDoorScene.HAUL_FROM[haul], FinaleDoorScene.HAUL_TO[haul], FinaleDoorScene.HAUL_METRES[haul], began, ended, after - before])
		done += FinaleDoorScene.HAUL_METRES[haul]

	var steps: PackedFloat32Array = game_times if game_times.size() == times.size() else times
	var fastest: float = 0.0
	for k: int in range(1, times.size()):
		if steps[k] > steps[k - 1] + 0.001:
			fastest = maxf(fastest, (travel[k] - travel[k - 1]) / (steps[k] - steps[k - 1]))

	_expect(still_off < 0.001, "she holds her ground before, between and after the hauls (moved %.4f m at most)" % still_off)
	_expect(times.size() > 0 and absf(travel[travel.size() - 1] - 1.9) < 0.002, "1.9 m in all (%.3f m)" % (travel[travel.size() - 1] if times.size() > 0 else 0.0))
	_expect(fastest <= FinaleDoorScene.DRAG_SPEED_CAP + 0.01, "never faster than %.1f m/s (%.2f at most, frame to frame)" % [FinaleDoorScene.DRAG_SPEED_CAP, fastest])


## Anything of the old button-mash prompt on the screen: its canvas layer or node, a key cap of the interact key, or its words in either language.
## "" if there is none.
func _qte_on_screen() -> String:
	var key: String = InputBindings.get_binding_label(&"interact", -1, true)
	for layer_node: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var layer: CanvasLayer = layer_node as CanvasLayer
		if not layer.visible:
			continue

		if layer.layer == 105:
			return "a canvas layer where the prompt was (%s)" % layer.name

		for node: Node in layer.find_children("*", "Control", true, false):
			var control: Control = node as Control
			if not control.is_visible_in_tree():
				continue

			if control.name == &"Struggle":
				return "the struggle's prompt"

			var text: String = ""
			if control is Label:
				text = (control as Label).text
			elif control is RichTextLabel:
				text = (control as RichTextLabel).get_parsed_text()

			for words: String in ["again and again", "break free", "várias vezes", "se soltar"]:
				if text.contains(words):
					return "'%s'" % text

			if not key.is_empty() and text.strip_edges() == key:
				return "a key cap '%s' (%s)" % [text, control.get_path()]

	return ""


## Whether any sound is playing under `node` (the girl's crying, which has its own check, is not counted).
func _any_sound(node: Node) -> bool:
	for kind: String in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for child: Node in node.find_children("*", kind, true, false):
			if child.name != &"Crying" and child.name != &"Tension" and bool(child.get("playing")):
				return true

	return false


## How far the player is from the end of the aisle, along it (what the cutscene measures; the girl sits in the corner beside it).
func _distance(player: Node3D, _sophia: Node3D) -> float:
	return absf((player.global_position - _finale_under_test._aisle_end).dot(_finale_under_test._corridor_axis))


func _yaw_of(movement: PlayerMovementController) -> float:
	return movement.look_yaw


## She sits facing the wall: her back is to the aisle, so the player sees the back of her head.
func _facing_check(her_facing: Vector3, player: Node3D, sophia: Node3D) -> void:
	var to_player: Vector3 = player.global_position - sophia.global_position
	to_player.y = 0.0
	_expect(her_facing.dot(to_player.normalized()) < -0.9, "facing the wall, her back to the player (%.2f)" % her_facing.dot(to_player.normalized()))


## The finale is wired into the real dream intro: its nodes are set, the call does not hold the player,
## and run on the real town it dims the real halos.
func _check_real_scene() -> void:
	print("-- the real dream intro")
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "finale_real_start", "SAVE_LOCATION_DREAM_INTRO")
	var level: Node = (load(DREAM_INTRO) as PackedScene).instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _wait(0.5)

	var finale: DreamFinale = level.get_node_or_null("Finale") as DreamFinale
	_expect(finale != null, "the dream intro has its Finale")
	if finale == null:
		level.queue_free()
		return

	_expect(finale.phone != null and finale.night != null and finale.town != null and finale.wagon != null, "wired to the payphone, the night, the town and the wagon")
	_expect(finale.phone.finale_takes_over, "the payphone leaves the view to the finale (it stays on the city, zooming)")
	_expect(finale.phone.call_ending.is_connected(finale.begin_lights_out) and finale.phone.line_cut.is_connected(finale._on_line_cut), "the call tells the finale when it is ending and when it is over")
	_expect(finale.phone.release_player_after_call_seconds == 0.0, "the call does not release the player: the finale takes over")
	_expect(finale.wagon.get_node_or_null("Lights") != null, "the wagon has its lights")
	_expect(finale.night.get("blackout") != null, "and the night environment can lose its light")

	# The wagon at the start of the dream (the finale's wagon is the same one): Sophia's letter and the 0412 ticket lie in it, each a working
	# thing to read, its interaction area answering the ray as the player's would.
	var opening_props: Dictionary = {}
	for prop_name: String in ["SophiaLetter", "WagonTicket"]:
		var prop: Inspectable = finale.wagon.get_node_or_null(prop_name) as Inspectable
		var shape: Node3D = prop.get_node_or_null("InteractArea/CollisionShape3D") as Node3D if prop != null else null
		_expect(prop != null and shape != null and prop.is_visible_in_tree() and prop.is_in_group(Interactable.GROUP) and prop.can_interact(null), "the opening's wagon has the %s, to be read" % prop_name)
		if prop == null or shape == null:
			continue
		_expect(_interactable_at(shape.global_position) == prop, "  and the interaction ray finds it where it lies")
		opening_props[prop_name] = [prop, finale.wagon.to_local(shape.global_position)]
	var ticket_reaction: Node = finale.wagon.get_node_or_null("WagonTicket/Reaction")
	_expect(ticket_reaction is InspectReaction, "the ticket has its caption reaction")

	var glow: MultiMeshInstance3D = finale.town.find_child("NightGlow", true, false) as MultiMeshInstance3D
	_expect(glow != null and glow.multimesh != null and glow.multimesh.instance_count > 100, "the town has its halos (%d)" % (glow.multimesh.instance_count if glow != null and glow.multimesh != null else 0))
	var cached: MultiMesh = glow.multimesh
	var before: PackedFloat32Array = cached.buffer
	var has_buffer: bool = not before.is_empty()
	finale.blackout_seconds = 0.8
	finale.dark_hold_seconds = 0.1
	finale.change_scene_at_end = false
	var player: Node3D = level.get_node("Player")
	player.global_position = Vector3(168.0, -18.0, 27.0)
	finale.start()
	await _wait(1.2)
	_expect(is_equal_approx(float(finale.night.get("blackout")), 1.0), "the real night loses all its light")
	_expect(finale._has_last_light, "and one window of the town is kept for the last light")
	var after: PackedFloat32Array = glow.multimesh.buffer
	var lit: int = 0
	for i: int in (glow.multimesh.instance_count if has_buffer else 0):
		if after[i * 16 + 15] > 0.001:
			lit += 1
	_expect(lit == 0, "every real halo is out (%d still lit)" % lit)
	_expect(glow.multimesh != cached and cached.buffer == before, "the town's own data is untouched")
	await _until(func() -> bool: return finale.stage == DreamFinale.Stage.APPROACH, "the player moved into the real wagon", 6.0)
	var wagon_spot: Vector3 = finale.wagon.to_global(finale.wagon_start_local)
	_expect(player.global_position.distance_to(wagon_spot) < 0.6, "at the wagon start (%.2f m off)" % player.global_position.distance_to(wagon_spot))

	# The wagon she wakes in at the end: the letter and the ticket are gone (out of the tree and freed, their areas and the ticket's reaction
	# with them), and nothing to read answers the ray, or stands, where they lay.
	await get_tree().physics_frame
	for prop_name: String in opening_props:
		var entry: Array = opening_props[prop_name]
		var lay: Vector3 = finale.wagon.to_global(entry[1])
		var near: Array[String] = []
		for node: Node in get_tree().get_nodes_in_group(Interactable.GROUP):
			if node is Node3D and (node as Node3D).global_position.distance_to(lay) < 0.3:
				near.append(String(node.name))
		_expect(finale.wagon.get_node_or_null(prop_name) == null and not is_instance_valid(entry[0]), "in the finale's wagon the %s is gone" % prop_name)
		_expect(_interactable_at(lay) == null and near.is_empty(), "  and nothing to read is left where it lay (%s)" % str(near))
	_expect(not is_instance_valid(ticket_reaction), "the ticket's reaction went with it")

	# The developer console's shortcuts work in the real scene.
	DevConsole.scene_override = level
	var spots: Dictionary = {}
	for place: String in ["house", "shed", "clearing", "tower", "overlook", "train"]:
		_expect(DevConsole.execute("tp " + place).contains("Teleported"), "tp " + place + " works")
		spots[place] = player.global_position
		_expect(is_finite(player.global_position.y) and player.global_position.y > -60.0, "  on the ground (y %.1f)" % player.global_position.y)

	_expect((spots["house"] as Vector3).distance_to(spots["shed"] as Vector3) > 20.0, "the places are different spots")
	_expect(absf((spots["overlook"] as Vector3).y - (-17.5)) < 3.0, "the overlook spot is on the overlook plateau, not at the height of the last place (y %.1f)" % (spots["overlook"] as Vector3).y)
	DevConsole.scene_override = null
	level.queue_free()
	await get_tree().process_frame


## Jumping into the finale (the developer console) in the first seconds of the scene, while the dream intro's own
## opening (its black cover, head raise and wagon flicker) is still playing: the opening is cut short, so it
## does not black the picture out or take the controls in the middle of the wake-up.
func _check_early_jump() -> void:
	print("-- jumping into the wagon while the opening still plays")
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "finale_early_start", "SAVE_LOCATION_DREAM_INTRO")
	var level: Node = (load(DREAM_INTRO) as PackedScene).instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _wait(0.3)
	var finale: DreamFinale = level.get_node("Finale") as DreamFinale
	var player: Node3D = level.get_node("Player")
	var intro: Node = null
	for child: Node in level.get_children():
		if child.has_method("skip_opening"):
			intro = child

	_expect(intro != null and not bool(intro.get("head_raise_finished")), "the opening is still playing")
	finale.change_scene_at_end = false
	finale.wagon_fade_in_seconds = 1.5
	finale.start_in_wagon()
	_expect(intro != null and bool(intro.get("opening_cancelled")), "the jump cut the opening short")
	var rect: ColorRect = intro.get("blackout_rect") as ColorRect
	await _until(func() -> bool: return not player.get("cutscene_frozen"), "the wake-up ending", 14.0)
	await _wait(1.0)
	_expect(not rect.visible, "the opening's black cover is gone")
	var wagon_node: Node3D = level.get_node("Train/Wagons/TrainWagon")
	_expect(wagon_node.to_local(player.global_position).y > 0.0 and (player as CharacterBody3D).is_on_floor(), "the player stands on the wagon floor (local y %.2f)" % wagon_node.to_local(player.global_position).y)
	_expect(finale._black_rect.modulate.a < 0.05, "the picture is clear")
	_expect(not player.get("cutscene_frozen") and not player.get("view_locked"), "and the player has the controls")
	var lit: bool = false
	for i: int in 90:
		await get_tree().physics_frame
		for light: OmniLight3D in finale._wagon_lights:
			if light.visible and light.light_energy > 0.02:
				lit = true

	_expect(lit, "the wagon's lights are not put out by the opening")
	_expect(not bool(player.get("flashlight_controller").get("flashlight_on")), "and the flashlight is left for the player to switch on")
	_expect(finale.stage == DreamFinale.Stage.APPROACH, "nothing else has taken the scene over")
	level.queue_free()
	await get_tree().process_frame


## A game left for the main menu during the ending, after the call and before the demo's last save (the call saved, the demo not finished),
## continued on the overlook: the payphone is there again, and making the call again starts the finale as the first call does (the lights go
## out with the end of the call, then the black and the wagon).
func _check_retry_call() -> void:
	print("-- the call made again after an ending left half way")
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "finale_retry_start", "SAVE_LOCATION_DREAM_INTRO")
	SaveManager.set_state_value(&"puzzles", &"orelhao_fichas", ["juliana_ficha", "lucas_ficha", "sophia_ficha"])
	SaveManager.set_state_value(&"puzzles", &"orelhao_call_done", true)
	# Its last save: a manual one on the overlook (so the dream's opening does not play).
	var overlook: Vector3 = Vector3(170.0, -17.3, 30.0)
	var snapshot: Dictionary = {"position": [overlook.x, overlook.y, overlook.z], "rotation": [0.0, 1.2, 0.0], "movement": {"look_yaw": 0.0, "look_pitch": 0.0}, "inventory": [], "flashlight": {}}
	_expect(SaveManager.save_manual_game(DREAM_INTRO, snapshot) == OK, "a game saved on the overlook, the call made, the demo not finished")
	var level: Node = (load(DREAM_INTRO) as PackedScene).instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _wait(0.5)
	var finale: DreamFinale = level.get_node("Finale") as DreamFinale
	var phone: OverlookPhoneSequence = finale.phone
	var player: CharacterBody3D = level.get_node("Player") as CharacterBody3D
	finale.change_scene_at_end = false
	_expect(phone.stage == OverlookPhoneSequence.Stage.IDLE and phone.interactable.enabled and phone.model.on_hook and phone.is_payment_complete(), "the payphone is there again: idle, the receiver on its hook, the three fichas still in the slot")
	_expect(ForestDirector.story_over() and finale.stage == DreamFinale.Stage.IDLE, "the forest's encounters stay over, and the finale waits for the call")

	# She stands at the booth and picks the receiver up: the same call, and the finale takes it over.
	DevConsole.scene_override = level
	_expect(DevConsole.execute("tp overlook").contains("Teleported"), "she stands at the booth")
	DevConsole.scene_override = null
	for i: int in 6:
		await get_tree().physics_frame
	var picks: Array[int] = [0]
	phone.receiver_picked_up.connect(func() -> void: picks[0] += 1)
	var lights_out_in_call: Array[bool] = [false]
	var cut: Array[bool] = [false]
	phone.line_cut.connect(func() -> void: cut[0] = true)
	Engine.time_scale = 4.0
	phone.interactable.interact(player)
	var waited: float = 0.0
	while finale.stage != DreamFinale.Stage.APPROACH and waited < 240.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if finale.stage == DreamFinale.Stage.BLACKOUT and phone.stage == OverlookPhoneSequence.Stage.CALL and not cut[0]:
			lights_out_in_call[0] = true
	Engine.time_scale = 1.0
	_expect(picks[0] == 1 and phone.call_track == CaptionTracks.OVERLOOK_CALL, "the receiver is picked up and the call is the same one")
	_expect(lights_out_in_call[0] and cut[0], "the town's lights go out as the call ends, and the line is cut: the finale takes it over")
	_expect(finale.stage == DreamFinale.Stage.APPROACH and player.global_position.distance_to(finale.wagon.to_global(finale.wagon_start_local)) < 0.6, "then the black and the wagon, as after the first call")
	_expect(phone.stage == OverlookPhoneSequence.Stage.DONE and player.manual_save_blocked, "the payphone used up, saving blocked to the end")
	_expect(bool(SaveManager.get_state_value(&"puzzles", &"orelhao_call_done", false)) and not bool(SaveManager.get_state_value(&"puzzles", &"demo_complete", false)), "the call saved, the demo still unfinished (the bedroom's save finishes it)")
	level.queue_free()
	await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## What an interaction ray (areas too, like the player's) finds coming down onto `at` from just above it: the thing to use it belongs to, or null.
func _interactable_at(at: Vector3) -> Interactable:
	var space: PhysicsDirectSpaceState3D = get_viewport().world_3d.direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.DOWN * 0.05)
	query.collide_with_areas = true
	var hit: Dictionary = space.intersect_ray(query)
	var node: Node = hit.get("collider") as Node if not hit.is_empty() else null
	while node != null and not node is Interactable:
		node = node.get_parent()
	return node as Interactable


func _until(condition: Callable, what: String, timeout_seconds: float = 10.0) -> void:
	var waited: float = 0.0
	while not condition.call() and waited < timeout_seconds:
		await get_tree().process_frame
		waited += get_process_delta_time()

	_expect(condition.call(), what)


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
		return

	test_failed = true
	push_error("FAIL - " + message)
	print("FAIL - ", message)


## Where the cutscene begins in the real wagon (2026-12-10: at the second row of benches from her): looking at the girl (her head near the middle of the view) from about
## `cutscene_sight_distance` of her back, and, looking anywhere else, at the latest `cutscene_distance`. Either way the shot of her back is taken one short walk before the whisper, her head in the middle of the view.
func _check_sight_trigger() -> void:
	for looking: bool in [true, false]:
		print("-- walking up to the girl " + ("looking at her" if looking else "looking along the aisle"))
		SaveManager.delete_slot(1)
		SaveManager.create_new_game(1, DREAM_INTRO, "finale_sight_start", "SAVE_LOCATION_DREAM_INTRO")
		var level: Node = (load(DREAM_INTRO) as PackedScene).instantiate()
		add_child(level)
		await get_tree().physics_frame
		await get_tree().physics_frame
		await _wait(0.3)
		var finale: DreamFinale = level.get_node("Finale") as DreamFinale
		var player: CharacterBody3D = level.get_node("Player") as CharacterBody3D
		var movement: PlayerMovementController = player.get("movement_controller") as PlayerMovementController
		finale.change_scene_at_end = false
		finale.wake_up_animation = false
		finale.wagon_fade_in_seconds = 0.3
		finale.start_in_wagon()
		await _until(func() -> bool: return finale.stage == DreamFinale.Stage.APPROACH and not player.get("cutscene_frozen"), "standing in the wagon", 14.0)
		await _wait(0.5)
		# Up the aisle to 2.9 m from her back (short of the cutscene either way); the rest on foot.
		player.global_position += finale._corridor_axis * (finale._distance_to_girl() - 2.9)
		for i: int in 4:
			await get_tree().physics_frame

		var camera: Camera3D = player.get_node("Head/Camera3D")
		Input.action_press("up")
		var waited: float = 0.0
		while finale.stage == DreamFinale.Stage.APPROACH and waited < 12.0:
			var target: Vector3 = finale._girl_head() if looking else camera.global_position + finale._corridor_axis
			var to: Vector3 = target - camera.global_position
			movement.look_yaw = -rad_to_deg(atan2(-to.x, -to.z) - player.global_rotation.y)
			movement.look_pitch = rad_to_deg(atan2(-to.y, Vector2(to.x, to.z).length()))
			await get_tree().process_frame
			waited += get_process_delta_time()

		Input.action_release("up")
		var began: float = finale._distance_to_girl()
		var off: float = rad_to_deg((-camera.global_basis.z).angle_to(finale._girl_head() - camera.global_position))
		if looking:
			_expect(began > finale.cutscene_distance + 0.05 and began <= finale.cutscene_sight_distance + 0.02, "looking at her (%.1f degrees off the middle), it begins %.2f m from her back" % [off, began])
		else:
			_expect(off > finale.cutscene_sight_degrees and began > finale.cutscene_distance - 0.1 and began <= finale.cutscene_distance + 0.02, "looking along the aisle (%.0f degrees off her), at the latest: %.2f m from her back" % [off, began])

		await _until(func() -> bool: return finale._auto_walking, "the walk on, after the shot of her back", 8.0)
		var shot_at: float = finale._distance_to_girl()
		var head_off: float = rad_to_deg((-camera.global_basis.z).angle_to(finale._girl_head() - camera.global_position))
		_expect(shot_at <= finale._reveal_spot + 0.01 and shot_at > finale._reveal_spot - 0.04, "  the shot of her back %.2f m from her (walked %.2f m to it), her head %.1f degrees off the middle" % [shot_at, began - shot_at, head_off])
		_expect(head_off < 6.0, "  her head and shoulders in the middle of the view")
		level.queue_free()
		await get_tree().process_frame
