extends Node

## The end of the dream intro (`DreamFinale`): the town's lights going out one by one (each stuttering and then
## gone for good), the black and silent cut, the slow fade-in with heavy lids and the wake-up in the wagon (no sound
## but the footsteps; flickering dim lights, a weak flashlight, the girl crying (silently) at the far end of the aisle with her back to it,
## both in the middle of the aisle), the cutscene near her (the player loses control, walks on a second, the
## whisper behind the head, the crying stops, Juliana turns round scared, the girl is gone when she turns
## back, she searches with the flashlight and turns to the exit), the walk to the black corridor door (the player's own), the head that swings in, the fall, the crawl, the struggle that cannot
## be won, the hands and the title card and the save. Run it as a scene; it quits by itself with a non-zero exit code on failure.
## Then it checks the finale is wired into the real dream intro scene (the wagon has Sophia's letter and the 0412 ticket at the start of the dream and
## not in the finale), and (there) where the cutscene begins when the player looks at the girl and when not.
## The door's end keeps to the riser's clock (`FinaleDoorScene.scare_clock`): the struggle, the black and the title come on it whatever keys are pressed.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_dream_finale_smoke"
const TEST_SCENE_PATH: String = "res://tests/dream_finale_smoke_test.tscn"
const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"

## Stands in for the night environment: all the finale needs of it is a `blackout` it can set.
class FakeNight extends Node:
	var blackout: float = 0.0

var test_failed: bool = false
var _finale_under_test: DreamFinale = null


func _ready() -> void:
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	GameSettings.set_captions_enabled(true, false)
	GameSettings.set_text_locale("en", false)

	await _scenario()
	await _check_real_scene()
	await _check_early_jump()
	await _check_sight_trigger()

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
	finale.title_hold_seconds = 0.4
	finale.title_fade_out_seconds = 0.3
	finale.wagon_fade_in_seconds = 0.8
	finale.change_scene_at_end = false
	finale.save_scene_path = TEST_SCENE_PATH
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
	var titled: Array[bool] = [false]
	finale.title_shown.connect(func() -> void: titled[0] = true)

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
	var peak_press_progress: float = 0.0
	var struggle_clock: float = -1.0
	var presses: int = 0
	var press_wait: float = 0.0
	var prompt_seen_after_fail: bool = false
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

		if door_scene.struggle.active and struggle_clock < 0.0:
			struggle_clock = door_scene.scare_clock()

		if door_scene.struggle.active and door_scene._struggling:
			peak_press_progress = maxf(peak_press_progress, door_scene.struggle.progress)
			# Pressing as fast as anyone could (eight a second) from the second half of the struggle: it does not hold the end back.
			press_wait += get_process_delta_time()
			if door_scene.scare_clock() > FinaleDoorScene.STRUGGLE_AT + 1.2 and press_wait >= 0.125:
				press_wait = 0.0
				presses += 1
				var press: InputEventAction = InputEventAction.new()
				press.action = &"interact"
				press.pressed = true
				Input.parse_input_event(press)
				var release: InputEventAction = InputEventAction.new()
				release.action = &"interact"
				Input.parse_input_event(release)

		if door_scene.struggle.active and not door_scene._struggling and struggle_clock >= 0.0 and door_scene.struggle._root.visible:
			prompt_seen_after_fail = true

	var black_clock: float = door_scene.scare_clock()
	Engine.time_scale = 1.0
	_expect(hit_seen and riser_seen, "the head has the horror hit and the ending riser")
	_expect(hit_face_clear, "the hit comes once its face is clear in the doorway")
	_expect(view_locked_at > 0.0, "she falls and the view is the scene's own")
	_expect(absf(struggle_clock - FinaleDoorScene.STRUGGLE_AT) < 0.08, "the struggle begins %.2f s into the riser" % struggle_clock)
	_expect(peak_press_progress > 0.3 and presses > 5, "the struggle bar was up (%.2f), and pressed %d times it still drained: she is taken" % [peak_press_progress, presses])
	_expect(prompt_seen_after_fail, "the key's prompt stays up, empty, while the hands come")
	_expect(finale.stage == DreamFinale.Stage.GRABBED, "then the hands get her")
	# (Read a frame or two after it, three times the speed: a frame is 0.05 s of it.)
	_expect(black_clock > FinaleDoorScene.CAUGHT_AT - FinaleDoorScene.DISPLAY_LEAD_SECONDS - 0.01 and black_clock < FinaleDoorScene.CAUGHT_AT + 0.12, "and the picture is black %.2f s into the riser, whatever was pressed" % black_clock)
	_expect(not door_scene.struggle._root.visible, "the key's prompt is off the screen with the picture")
	_expect(door_scene.struggle.active, "(the key is the struggle's until the title)")
	_expect(not movement.is_corridor_locked(), "(the corridor lock is let go)")
	var black: ColorRect = finale._black_rect
	_expect(black != null and black.modulate.a > 0.99, "the picture snaps to black")
	# Frame by frame through the black: nothing of the world is shown, the player is still held, and only the riser is heard (its climax).
	var black_frames: int = 0
	var opened: int = 0
	var let_go: int = 0
	var other_sounds: PackedStringArray = PackedStringArray()
	while not titled[0] and black_frames < 400:
		await get_tree().process_frame
		black_frames += 1
		if black.modulate.a < 0.99:
			opened += 1
		if not player.view_locked:
			let_go += 1
		for node: Node in finale.find_children("*", "AudioStreamPlayer", true, false) + wagon.find_children("*", "AudioStreamPlayer3D", true, false):
			# (The whisper, 1.9 s, is heard in real time while the scene runs three times as fast: at its own speed it is over long before the black, see below.)
			if bool(node.get("playing")) and node.name != &"EndingRiser" and node.name != &"Crying" and node.name != &"Whisper" and not other_sounds.has(String(node.name)):
				other_sounds.append(String(node.name))

	var title_clock: float = door_scene.scare_clock()
	_expect(titled[0], "the title card")
	_expect(opened == 0 and let_go == 0, "the black holds every frame to the title, the player still held (%d frames)" % black_frames)
	_expect(other_sounds.is_empty(), "nothing but the riser is heard in the black (%s)" % ", ".join(other_sounds))
	_expect(PlaceholderAudio.make_whisper().get_length() < FinaleDoorScene.CAUGHT_AT - 3.0, "(the whisper with the hit is over seconds before the black: %.1f s)" % PlaceholderAudio.make_whisper().get_length())
	_expect(absf(title_clock - FinaleDoorScene.TITLE_AT) < 0.05 and absf(title_clock - black_clock - (FinaleDoorScene.TITLE_AT - FinaleDoorScene.CAUGHT_AT)) < 0.1, "on the riser's cut, %.2f s into it, half a second after the black (%.2f s)" % [title_clock, title_clock - black_clock])
	var card: Control = finale.get_node("TitleCard").get_child(0) as Control
	_expect(card.modulate.a > 0.99 and black.modulate.a > 0.99, "there at once (no fade in), over the black")
	_expect(not door_scene.struggle.active, "and the key is let go with it")
	var title: Label = finale.get_node("TitleCard").find_child("Title", true, false) as Label
	_expect(title != null and title.text == "UNRAILED", "UNRAILED")
	_expect(title.theme_type_variation == &"TitleLabel" and title.label_settings == null, "set in the menu's title style (its variation)")
	_expect(title.get_theme_color(&"font_color").is_equal_approx(UIConfig.color_accent), "in the palette's accent colour")
	_expect(title.get_theme_constant(&"outline_size") == 0 and title.get_theme_color(&"font_shadow_color").a < 0.01, "with no outline, glow or shadow")
	_expect(finale.get_node("TitleCard").find_children("*", "ColorRect", true, false).is_empty(), "and no lines")
	await _until(func() -> bool: return finished_count[0] == 1, "the finale ending", 6.0)
	_expect(finale.stage == DreamFinale.Stage.DONE, "it is over")
	_expect(bool(SaveManager.get_state_value(&"puzzles", &"demo_complete", false)), "the game is marked finished")
	_expect(not bool(SaveManager.get_state_value(&"puzzles", &"orelhao_call_done", true)), "and the call is still to be made when they continue")
	var snapshot: Dictionary = SaveManager.get_manual_player_state(TEST_SCENE_PATH)
	_expect(not snapshot.is_empty(), "the save keeps where they were")
	var saved_position: Variant = snapshot.get("position", null)
	_expect(saved_position != null, "(a position is in it)")
	if saved_position is Array and (saved_position as Array).size() == 3:
		var at: Vector3 = Vector3(float((saved_position as Array)[0]), float((saved_position as Array)[1]), float((saved_position as Array)[2]))
		_expect(at.distance_to(Vector3(170.0, 1.05, 30.0)) < 3.0, "at the overlook, not in the wagon (%s)" % str(at))
	_expect(is_equal_approx(AudioServer.get_bus_volume_db(0), volume_before), "the master volume is back")

	Input.action_release("up")
	root.queue_free()
	await get_tree().process_frame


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
