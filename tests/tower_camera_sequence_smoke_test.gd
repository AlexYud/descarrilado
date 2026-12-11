extends Node

## Part C2 of the fig clearing rework: Sophia's camera in the signal tower, played like a player would (`TowerCameraSequence`, "The Last Photographs"): the gate (only after Sophia has gone), the mysterious house far off (`DistantHouse`),
## the camera raised and aimed (the shutter only counts with the lit window framed; the house puts its lights on when it is looked at, once; the input-aware sway), the four prints turned in the hands with the 3D inspection (the print flies back
## into her hand and is shown once), the house at each stage, the one apparition and the camera's own shutter, the words, and everything given back (or kept for the throw with `hand_off_to_throw`). Run it as a scene; it quits by itself with a non-zero exit code on failure.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_tower_camera_sequence_smoke"
## The cabin's east window's glass (tower-local z).
const GLASS_Z: float = -2.12
const TEST_SCENE_PATH: String = "res://scenes/levels/signal_tower_playtest.tscn"
const TIME_SCALE: float = 6.0
## The fastest her view may turn while she takes the camera off the sill (degrees a second of the game's time): a calm glance, not a snap.
const GLANCE_DEGREES_PER_SECOND: float = 140.0

var test_failed: bool = false
var tower: SignalTowerBuilder = null
var player: CharacterBody3D = null
var level: Node3D = null


func _ready() -> void:
	DoorController.approach_enabled = false
	# The cabin's camera on its own: on the sill whatever the ground floor's encounter (the North Trail's gate is `north_trail_progression_smoke_test`'s).
	TowerGroundEncounter.gates_the_camera = false
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, TEST_SCENE_PATH, "tower_camera_start", "SAVE_LOCATION_DREAM_INTRO")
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

	# (In the real world the house stands on a rise of the ground and its window is at the height of the tower's cabin; on this flat floor it would be 45 m up: put it where the real one is.)
	tower.house.global_position.y = tower.global_position.y + 4.7
	Engine.time_scale = TIME_SCALE
	await _run()
	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	print("TOWER_CAMERA_SEQUENCE_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)



func _run() -> void:
	tower.throw_sequence.enabled = false
	tower.camera_sequence.hand_off_to_throw = false
	var sequence: TowerCameraSequence = tower.camera_sequence
	var camera: TowerPolaroid = tower.props.polaroid
	var light: Node = player.flashlight_controller
	# The forest's ambience is asked for a hush; a stand-in in its group records what is asked.
	var ambience: AmbienceStub = AmbienceStub.new()
	ambience.add_to_group(OutdoorAmbience.GROUP)
	level.add_child(ambience)
	var dread: CampDread = CampDread.new()
	level.add_child(dread)
	_expect(sequence != null and sequence.tower == tower, "the tower has its camera sequence")
	_expect(TowerCameraSequence.LAST_PHOTOS.size() == 2, "two photographs, and no third")

	# The house far off to the east: built, DARK (found by its shape), with a silhouette to stand in a window, and drawn from the cabin (its render distance is lengthened there and only there).
	var house: DistantHouse = tower.house
	_expect(house != null and house.glows.size() == 2 and not house.is_lit() and house.figure != null and not house.figure.visible, "the mysterious house stands far off, dark, with nobody in its window")
	_expect(house != null and absf(house.position.z) > 60.0, "a long way off (%.0f m)" % absf(house.position.z))
	# Drawn from the cabin only (`DistantHouse._show_from_cabin`): she starts on the ground outside the tower, where it is hidden; from here on every frame drawn while the sequence plays (the walk, the photographs,
	# the drop at the window) is checked for it.
	_expect(house != null and not house.visible, "from the ground outside the tower the house is not shown (it is drawn from the cabin only)")
	var house_watch: Dictionary = {"frames": 0, "hidden": 0}
	var watch_house: Callable = func() -> void:
		if sequence.running:
			house_watch["frames"] += 1
			if not house.visible:
				house_watch["hidden"] += 1
	RenderingServer.frame_post_draw.connect(watch_house)
	player.global_position = tower.to_global(Vector3(-0.72, 3.1, -1.15))
	for i: int in 4:
		await get_tree().physics_frame
	await get_tree().create_timer(0.8).timeout
	_expect(player.movement_controller.camera.far >= 200.0, "in the cabin the camera sees far enough for the house (%.0f m)" % player.movement_controller.camera.far)
	_expect(house.visible, "and the house is shown there")

	# The camera answers at once, whether or not the fig clearing's departure memory has been played (nothing here sets it): the whole of it, played like a player.
	_expect(not bool(SaveManager.get_state_value(&"puzzles", &"fig_departure_done", false)), "(the departure memory has not been played)")
	# (The walk is measured at the real speed of the physics: the other checks run sped up.)
	Engine.time_scale = 1.0
	await _check_approach(sequence, camera)
	Engine.time_scale = TIME_SCALE
	ambience.calls.clear()
	dread.start()
	var was_on: bool = light.flashlight_on
	var peak: Array[bool] = [false]
	var over: Array[bool] = [false]
	var beats: Array[StringName] = []
	var hold_error: Array[float] = [-1.0]
	sequence.jumpscare_peak.connect(func() -> void:
		peak[0] = true
		hold_error[0] = sequence.held_camera.position.distance_to(TowerCameraSequence.HOLD_AT) if sequence.held_camera != null else -1.0)
	sequence.finished.connect(func() -> void: over[0] = true)
	var slides_at: Array[float] = []
	var shutter_at: Array[float] = []
	var inspected_after: Array[float] = []
	# The horror hit: every player of it that appears, and whether it is there on the very frame the vision is made visible.
	var hits: Array = []
	var hit_with_vision: Array = []
	# The frame the hit began on, and the first frame that starts with the rope's catch already drawn (the drop sets `caught` in its own `_process`, on the frame the catch is drawn): the
	# hit must begin on exactly that frame, one after the catch, never with it or before it.
	var hit_frame: Array[int] = [-1]
	var catch_seen_frame: Array[int] = [-1]
	var watch_catch: Callable = func() -> void:
		var drop: WindowDrop = sequence._apparition
		if catch_seen_frame[0] < 0 and drop != null and is_instance_valid(drop) and drop.dropping and drop.caught:
			catch_seen_frame[0] = Engine.get_process_frames()
	get_tree().process_frame.connect(watch_catch)
	sequence.child_entered_tree.connect(func(node: Node) -> void:
		if node.name.begins_with("HorrorHit"):
			hits.append(node)
			hit_frame[0] = Engine.get_process_frames())
	sequence.audio_event.connect(func(event: StringName) -> void:
		beats.append(event)
		if event == &"vision_appears":
			hit_with_vision.append(sequence.vision != null and not hits.is_empty())
		if event == &"print_slides":
			slides_at.append(sequence._press_clock)
		if event == &"camera_shutter":
			shutter_at.append(sequence._press_clock)
		if event == &"print_inspected":
			inspected_after.append(sequence._press_clock)
		# The drop at the game's own speed, from the last shutter to the throw (at the test's, its 0.17 s fall would be a frame or two).
		if event == &"camera_shutter" and shutter_at.size() == 3:
			Engine.time_scale = 1.0
		if event == &"camera_panic":
			Engine.time_scale = TIME_SCALE
	)
	var seen: Array[String] = []
	var seen_in_stage: Array[int] = []
	var order: Array[int] = []
	var textures: Array[Texture2D] = []
	var tilt_best: float = 0.0
	var overlay_aiming: float = 0.0
	var overlay_inspecting: float = 1.0
	var held_all: bool = true
	var inspected: Array[int] = []
	var peak_at: float = -1.0
	var house_at_raise: Dictionary = {}
	var max_visible_prints: int = 0
	var vision_before_shutter: bool = false
	var vision_seconds: float = 0.0
	var vision_clear_seconds: float = 0.0
	var vision_white_seconds: float = 0.0
	var vision_distance: float = 0.0
	var vision_in_frame: bool = false
	var vision_at: Vector2 = Vector2.ZERO
	# The drop: where its chest is on the first frame it is shown (above the picture), how long it falls (to the rope's catch), how high it is at the catch, where it settles (its last frame) and how far
	# it moves after (it does not land); and how dark the viewfinder is on the frame it is first gone (it never visibly vanishes).
	var drop: Dictionary = {"first_y": INF, "fall": 0.0, "catch_y": NAN, "settled_y": NAN, "lowest": INF, "highest": -INF, "outside": true, "blink_when_gone": -1.0}
	var vision_gone: bool = false
	var vision_seen: bool = false
	var eye_inside: int = 0
	var eye_nearest: float = 9.0
	var eye_final_error: float = -1.0
	var was_inspecting: bool = false
	var open_after_close: int = 0
	var closes_seen: int = 0
	var checks_done: bool = false
	var ctx: Dictionary = {"tilt": true}
	camera.interact(player)
	await get_tree().process_frame
	while sequence.stage == TowerCameraSequence.Stage.WALKING:
		await get_tree().process_frame
	_expect(sequence.running and player.view_locked, "using it holds the view (once she has walked to the window)")
	# The pickup: the camera comes off the sill and to her hand as one object (the sill's camera and the held one never both seen, never neither), starting where it stood and moving in steps, not a jump.
	var sill_at: Vector3 = camera.intact.global_position
	var both_seen: int = 0
	var none_seen: int = 0
	var first_held_off: float = -1.0
	var biggest_step: float = 0.0
	var last_at: Vector3 = Vector3.INF
	var pickup_frames: int = 0
	# (At the game's own speed: at the test's, the first frame in the hand would already be a step of the lift.)
	Engine.time_scale = 1.0
	var pickup_started: int = Time.get_ticks_msec()
	while sequence.stage == TowerCameraSequence.Stage.RAISING and sequence.photo_index < 0 and Time.get_ticks_msec() - pickup_started < 20000:
		pickup_frames += 1
		var sill_seen: bool = camera.intact.is_visible_in_tree()
		var held_seen: bool = sequence.held_camera != null and is_instance_valid(sequence.held_camera) and sequence.held_camera.is_visible_in_tree()
		if sill_seen and held_seen:
			both_seen += 1
		if not sill_seen and not held_seen:
			none_seen += 1
		if held_seen:
			var now: Vector3 = sequence.held_camera.global_position
			if first_held_off < 0.0:
				first_held_off = now.distance_to(sill_at)
			elif last_at != Vector3.INF:
				biggest_step = maxf(biggest_step, now.distance_to(last_at))
			last_at = now
		await get_tree().process_frame
	Engine.time_scale = TIME_SCALE
	_expect(both_seen == 0 and none_seen == 0, "taking it, the camera is one object: never two, never none (%d frames with both, %d with neither)" % [both_seen, none_seen])
	_expect(first_held_off >= 0.0 and first_held_off < 0.01, "it leaves the sill from exactly where it stood (%.3f m)" % first_held_off)
	_expect(biggest_step < 0.25 and sequence.held_camera.position.distance_to(TowerCameraSequence.HOLD_AT) < 0.01, "and comes to her hand along a path, not in a jump (largest step in a frame %.3f m), ending in the holding pose" % biggest_step)
	_expect(dread.state == CampDread.State.STOPPED, "the camp's dread is stopped")
	var waited: float = 0.0
	while not over[0] and waited < 300.0:
		await get_tree().process_frame
		var dt: float = get_process_delta_time()
		waited += dt
		held_all = held_all and (player.view_locked or not sequence.running or sequence.stage == TowerCameraSequence.Stage.WALKING)
		if CaptionManager.panel.visible and not seen.has(CaptionManager.label.text):
			seen.append(CaptionManager.label.text)
			if CaptionManager.label.text.ends_with("The lights...") or CaptionManager.label.text.ends_with("Sophia...?"):
				seen_in_stage.append(int(sequence.stage))
		var index: int = sequence.photo_index
		if index >= 0 and (order.is_empty() or order[-1] != index):
			order.append(index)
		var card: DevelopingPrint = sequence.print_card
		if card != null and is_instance_valid(card) and index >= 0 and index < 2:
			if not textures.has(TowerCameraSequence.LAST_PHOTOS[index]):
				textures.append(TowerCameraSequence.LAST_PHOTOS[index])
		tilt_best = maxf(tilt_best, sequence.tilt_credit)
		if sequence.stage == TowerCameraSequence.Stage.AIMING and sequence.overlay != null:
			overlay_aiming = maxf(overlay_aiming, sequence.overlay.amount)
			if not house_at_raise.has(index):
				house_at_raise[index] = [house.is_lit(), house.figure.visible]
				if sequence.held_camera != null and sequence.eyes != null:
					eye_final_error = maxf(eye_final_error, sequence.held_camera.to_local(sequence.eyes.global_position).distance_to(PolaroidCameraModel.EYEPIECE_AT + Vector3(0.0, 0.0, -PolaroidCameraModel.EYE_RELIEF)))
		if sequence.stage == TowerCameraSequence.Stage.INSPECTING and sequence.overlay != null:
			overlay_inspecting = minf(overlay_inspecting, sequence.overlay.amount)
			if not inspected.has(index):
				inspected.append(index)
		# The eye is never inside the camera, whatever the camera is doing: the model's body (its box) and the eyepiece's relief.
		if sequence.held_camera != null and is_instance_valid(sequence.held_camera) and sequence.held_camera.visible and sequence.eyes != null:
			var local: Vector3 = sequence.held_camera.to_local(sequence.eyes.global_position)
			if absf(local.x) < PolaroidCameraModel.WIDTH * 0.5 and local.y > 0.0 and local.y < PolaroidCameraModel.BASE_HEIGHT + PolaroidCameraModel.HEIGHT and absf(local.z) < PolaroidCameraModel.DEPTH * 0.5:
				eye_inside += 1
			eye_nearest = minf(eye_nearest, local.distance_to(PolaroidCameraModel.EYEPIECE_AT))
		# The inspection must never show two prints: the one in the hand and the one being turned (or flying back); and when it is closed it is gone at once.
		var controller: PlayerInspectController = player.inspect_controller as PlayerInspectController
		var visible_prints: int = 0
		if card != null and is_instance_valid(card) and card.visible:
			visible_prints += 1
		if controller.is_open() and controller.current_visual_copy != null and is_instance_valid(controller.current_visual_copy) and controller.current_visual_copy.visible:
			visible_prints += 1
		max_visible_prints = maxi(max_visible_prints, visible_prints)
		if was_inspecting and sequence.stage != TowerCameraSequence.Stage.INSPECTING:
			closes_seen += 1
			if controller.is_open():
				open_after_close += 1
		was_inspecting = sequence.stage == TowerCameraSequence.Stage.INSPECTING
		# The vision: nothing of it before the shutter; with the flash it drops into the picture, close outside the glass, and is caught; seen (not behind a white screen) for a fraction of a second; gone.
		if sequence.vision != null and is_instance_valid(sequence.vision):
			vision_seen = true
			var drop_node: WindowDrop = sequence.vision as WindowDrop
			if sequence.vision.visible and sequence.stage != TowerCameraSequence.Stage.VISION:
				vision_before_shutter = true
			if sequence.vision.visible:
				vision_seconds += dt
				var white: float = sequence._flash_rect.modulate.a
				if white > 0.5:
					vision_white_seconds += dt
				if white < 0.25:
					vision_clear_seconds += dt
				var chest: Vector3 = drop_node.chest()
				var at: Vector2 = sequence.eyes.unproject_position(chest)
				var size: Vector2 = get_viewport().get_visible_rect().size
				if is_inf(float(drop["first_y"])):
					drop["first_y"] = at.y / size.y
				# Never inside the cabin: everything of it is past the glass (tower-local z beyond the window's).
				# (The body by its posed bones, the skinned mesh's own box being its rest pose, and its fingertips (the hands are the last bones: a hand's length on from the wrist along the forearm); the
				# rope and the noose by their boxes.)
				var skeleton: Skeleton3D = drop_node.figure.skeleton
				for bone: int in skeleton.get_bone_count():
					var nearest: float = drop["nearest"] if drop.has("nearest") else -INF
					drop["nearest"] = maxf(nearest, tower.to_local(skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin).z)
				for side: String in ["Left", "Right"]:
					var wrist: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(SilhouetteFigure.PREFIX + side + "Hand")).origin
					var elbow: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(SilhouetteFigure.PREFIX + side + "ForeArm")).origin
					drop["nearest"] = maxf(float(drop["nearest"]), tower.to_local(wrist + (wrist - elbow).normalized() * 0.2).z)
				for part: Node in drop_node.rig.get_children():
					if part is MeshInstance3D:
						var box: AABB = (part as MeshInstance3D).global_transform * (part as MeshInstance3D).get_aabb()
						for corner: int in 8:
							drop["nearest"] = maxf(float(drop["nearest"]), tower.to_local(box.get_endpoint(corner)).z)
				if float(drop["nearest"]) > GLASS_Z - 0.1:
					drop["outside"] = false
				if not drop_node.caught:
					drop["fall"] = float(drop["fall"]) + dt
				else:
					if is_nan(float(drop["catch_y"])):
						drop["catch_y"] = chest.y
						vision_distance = chest.distance_to(sequence.eyes.global_position)
						vision_in_frame = not sequence.eyes.is_position_behind(chest) and at.x > size.x * 0.2 and at.x < size.x * 0.8 and at.y > size.y * 0.15 and at.y < size.y * 0.85
						vision_at = Vector2(at.x / size.x, at.y / size.y)
					drop["settled_y"] = chest.y
					drop["lowest"] = minf(float(drop["lowest"]), chest.y)
					drop["highest"] = maxf(float(drop["highest"]), chest.y)
		elif vision_seen:
			if not vision_gone and sequence.overlay != null:
				drop["blink_when_gone"] = sequence.overlay.blink
			vision_gone = true
		# The first time the camera is up: a press away from the window does nothing, a press at the dark house does nothing,
		# the house puts its lights on when looked at (once) and the aim is the player's (the sway never moves it, the mouse suppresses it).
		if sequence.stage == TowerCameraSequence.Stage.AIMING and not checks_done and index == 0:
			checks_done = true
			await get_tree().create_timer(0.4).timeout
			sequence.aim_offset = Vector2(30.0, 0.0)
			sequence.press_shutter()
			await get_tree().create_timer(0.2).timeout
			_expect(sequence.stage == TowerCameraSequence.Stage.AIMING and beats.count(&"camera_shutter") == 0 and beats.has(&"shutter_missed"), "a press with the window out of the picture takes nothing")
			sequence.aim_offset = Vector2(3.0, 0.0)
			var missed: int = beats.count(&"shutter_missed")
			sequence.press_shutter()
			await get_tree().process_frame
			_expect(beats.count(&"camera_shutter") == 0 and beats.count(&"shutter_missed") == missed + 1 and not house.is_lit(), "framed on the dark house, a press takes nothing: it has not noticed yet")
			# The sway gives way to the mouse and comes back, and never moves the aim.
			var weights: Array[float] = []
			var before: Vector2 = sequence.aim_offset
			for frame: int in 40:
				sequence._last_motion_time = sequence._time
				await get_tree().process_frame
				weights.append(sequence.sway_weight)
			_expect(float(weights[-1]) < 0.1, "while the mouse moves the sway is taken away (%.2f)" % float(weights[-1]))
			var rested: float = 0.0
			var restored_at: float = -1.0
			for frame: int in 400:
				await get_tree().process_frame
				rested += get_process_delta_time()
				if sequence.sway_weight > 0.9 and restored_at < 0.0:
					restored_at = rested
					break
			_expect(restored_at > 0.2 and restored_at < 2.5, "and it comes back, slower, when the hand rests (%.2f s)" % restored_at)
			_expect(sequence.aim_offset.is_equal_approx(before), "the sway never changed where the player aims (%s -> %s)" % [str(before), str(sequence.aim_offset)])
			var target: Vector2 = sequence._angles_to_window()
			var drift: float = absf(float(player.movement_controller.get("look_yaw")) - target.x - sequence.aim_offset.x)
			_expect(drift <= sequence.view_sway_degrees * 3.0, "the view of the world follows the aim to a hair (%.3f degrees off)" % drift)
			# Held on the window, the house notices, once.
			sequence.aim_offset = Vector2.ZERO
			var noticed: float = 0.0
			while not house.is_lit() and noticed < 8.0:
				await get_tree().process_frame
				noticed += get_process_delta_time()
			_expect(house.is_lit() and beats.count(&"house_lights_on") == 1, "held in the viewfinder the house puts its windows on (after %.1f s)" % noticed)
			sequence.aim_offset = Vector2(30.0, 0.0)
			await get_tree().create_timer(0.5).timeout
			sequence.aim_offset = Vector2.ZERO
			await get_tree().create_timer(2.5).timeout
			_expect(beats.count(&"house_lights_on") == 1, "looking away and back does not do it again")
			sequence.press_shutter()
			sequence.press_shutter()
			sequence.press_shutter()
			await get_tree().process_frame
			_expect(beats.count(&"camera_shutter") == 1, "a burst of presses takes one photograph (%d)" % beats.count(&"camera_shutter"))
		if peak[0] and peak_at < 0.0:
			peak_at = waited
		if checks_done:
			TowerPhotoDriver.step(sequence, player, ctx, dt)
	_expect(peak[0] and over[0], "the sequence reaches the vision and the throw and ends (%.0f s)" % waited)
	_expect(held_all, "the view was held all through")
	_expect(order == [0, 1, 2], "two photographs and the third shutter, in order (%s)" % str(order))
	_expect(slides_at.size() == 2 and shutter_at.size() >= 2 and slides_at[0] >= PolaroidShutterSound.MECHANISM_START - 0.02 and slides_at[0] < PolaroidShutterSound.MECHANISM_START + 0.2 and slides_at[1] >= PolaroidShutterSound.MECHANISM_START - 0.02 and slides_at[1] < PolaroidShutterSound.MECHANISM_START + 0.2, "the print starts out when the recording's motor starts, not at the click (%s s after the press)" % str(slides_at))
	_expect(inspected_after.size() == 2 and inspected_after[0] >= PolaroidShutterSound.MECHANISM_END - 0.05 and inspected_after[1] >= PolaroidShutterSound.MECHANISM_END - 0.05, "and it is in her hands to look at only when the motor has stopped, %.1f s after the press (the print was coming out all of that time)" % (inspected_after[0] if not inspected_after.is_empty() else -1.0))
	_expect(inspected == [0, 1], "two prints are turned in the hands with the inspection, and there is no third (%s)" % str(inspected))
	_expect(textures.size() == 2 and textures[0] != textures[1], "each is its own picture")
	_expect(max_visible_prints <= 1, "closing a print never shows a second one (at most %d on the screen)" % max_visible_prints)
	_expect(closes_seen == 2 and open_after_close == 0, "and the inspection is gone in the same frame it is closed, with nothing flown back (%d closes, %d with a copy still open)" % [closes_seen, open_after_close])
	_expect(tilt_best > 0.02, "turning the print brings the picture up sooner (%.2f of it)" % tilt_best)
	_expect(overlay_aiming > 0.95 and overlay_inspecting < 0.05, "the viewfinder is there while she aims (%.2f) and gone while the print is looked at (%.2f)" % [overlay_aiming, overlay_inspecting])
	_expect(eye_inside == 0 and eye_nearest > PolaroidCameraModel.EYE_RELIEF * 0.9, "the eye is never inside the camera, nor nearer to its eyepiece than the relief (%d frames inside, %.3f m nearest)" % [eye_inside, eye_nearest])
	_expect(eye_final_error >= 0.0 and eye_final_error < 0.004, "raised, the eyepiece is exactly on the view's axis (%.4f m off)" % eye_final_error)
	# The house at each raising: dark / lit with someone in the window / dark and empty.
	_expect(house_at_raise.get(1) == [true, true], "photograph 2: the house is lit and someone stands in the window (%s)" % str(house_at_raise.get(1)))
	_expect(house_at_raise.get(2) == [false, false], "the third shutter: every light is out and the window is empty (%s)" % str(house_at_raise.get(2)))
	_expect(vision_seen and not vision_before_shutter, "the vision exists only from the third shutter")
	_expect(vision_seconds > 0.35 and vision_seconds < 0.7, "it is there for a fraction of a second (falling, caught, held), then the throw (%.2f s)" % vision_seconds)
	_expect(float(drop["first_y"]) < 0.0 and float(drop["fall"]) > 0.14 and float(drop["fall"]) < 0.22, "it drops in from above the picture (its chest %.2f of the screen's height above the top when first shown) and the rope catches it %.2f s later" % [-float(drop["first_y"]), float(drop["fall"])])
	_expect(float(drop["lowest"]) > float(drop["settled_y"]) - 0.12 and float(drop["highest"]) < float(drop["settled_y"]) + 0.05 and float(drop["highest"]) - float(drop["lowest"]) > 0.02, "caught, it stops dead: a short jolt down and back, no landing (%.3f m down, %.3f m up from where it hangs)" % [float(drop["settled_y"]) - float(drop["lowest"]), float(drop["highest"]) - float(drop["settled_y"])])
	_expect(bool(drop["outside"]), "and nothing of it ever comes through the window (at nearest %.2f m past the glass, the fingertips counted)" % (GLASS_Z - float(drop.get("nearest", 0.0))))
	_expect(float(drop["blink_when_gone"]) > 0.9, "it never visibly vanishes: the viewfinder is black when it goes (%.2f)" % float(drop["blink_when_gone"]))
	_expect(tower.find_children("ForestApparition*", "", true, false).is_empty(), "there is no body out in the forest")
	_expect(vision_clear_seconds > 0.3 and vision_white_seconds < 0.15, "and it is seen: the screen is white only for a moment (%.2f s white, %.2f s clear)" % [vision_white_seconds, vision_clear_seconds])
	_expect(vision_distance > 1.4 and vision_distance < 1.9 and vision_in_frame and absf(vision_at.x - 0.5) < 0.12, "caught close outside the glass, nearly in the middle of the viewfinder (its chest %.2f m from her eye, at %s of the screen)" % [vision_distance, str(vision_at)])
	_expect(vision_gone and sequence.vision == null, "and it is gone before the camera is thrown")
	_expect(beats.count(&"camera_shutter") == 3 and beats.count(&"vision_appears") == 1 and not beats.has(&"auto_shutter"), "three shutters, all the player's, and the vision once (%d)" % beats.count(&"camera_shutter"))
	_expect(hits.size() == 1 and hit_with_vision == [true] and (hits[0] as AudioStreamPlayer).stream == HorrorHitSound.stream(), "the horror hit sounds once, on the rope's catch (not on the shutters): %d played" % hits.size())
	_expect(HorrorHitSound.impact_delay() > 0.0 and HorrorHitSound.impact_delay() < 0.1 and HorrorHitSound.VOLUME_DB < -3.0, "loud from its first sample, its strongest stretch %.2f s in, under the recording's own level (%.1f dB)" % [HorrorHitSound.impact_delay(), HorrorHitSound.VOLUME_DB])
	get_tree().process_frame.disconnect(watch_catch)
	_expect(hit_frame[0] > 0 and hit_frame[0] == catch_seen_frame[0], "the hit begins on the first frame after the catch is drawn, never with it or before it (hit on frame %d, first frame after the catch %d)" % [hit_frame[0], catch_seen_frame[0]])
	_expect(peak_at > 10.0 and hold_error[0] >= 0.0 and hold_error[0] < 0.02, "the camera is lowered into her hand when she throws it (%.3f m from the hold; %.0f s in all)" % [hold_error[0], peak_at])
	var said: String = " | ".join(seen)
	_expect(said.contains("The lights...") and said.contains("Sophia...?"), "Juliana reacts to the two photographs (%s)" % said)
	var during: bool = true
	for stage_seen: int in seen_in_stage:
		during = during and stage_seen == int(TowerCameraSequence.Stage.INSPECTING)
	_expect(during and seen_in_stage.size() >= 2, "and she says it while the photograph is being looked at (%s)" % str(seen_in_stage))
	_expect(not said.contains("Stop...") and not said.contains("Please, no"), "(no lines for a third photograph)")
	for marker: StringName in [&"camera_lifted", &"camera_raised", &"camera_shutter", &"print_slides", &"print_inspected", &"house_lights_on", &"window_silhouette", &"house_lights_out", &"vision_appears", &"camera_panic"]:
		_expect(beats.has(marker), "the sound marker %s fired, silently" % str(marker))
	var asked: Array = []
	for call: Array in ambience.calls:
		asked.append(snappedf(float(call[1]), 0.01))
	_expect(asked == [0.25, 0.55, 1.0, 0.0], "the forest is hushed a little after the first photograph, more after the second, completely for the third, and asked back only when it is all over (%s)" % str(asked))

	# Everything is given back.
	_expect(not player.view_locked and sequence.held_camera == null and sequence.print_card == null and sequence.vision == null and sequence._flash_layer == null and sequence.overlay == null, "the player has the view back and nothing is left in the hands")
	_expect(not player.inspect_controller.is_open() and not house.is_lit() and not house.figure.visible, "no inspection is left open and the house is dark again")
	_expect(camera.intact.visible and camera.can_interact(player), "the camera is back on its sill")
	_expect(light.flashlight_on == was_on and float(player.movement_controller.get("scripted_fov")) == 0.0, "the flashlight and the lens are as they were")
	ambience.calls.clear()

	# For the throw to come: held at the peak, kept until released; nothing of the vision is left, and no print.
	sequence.hand_off_to_throw = true
	peak[0] = false
	over[0] = false
	ctx = {"tilt": false}
	camera.interact(player)
	waited = 0.0
	while not peak[0] and waited < 300.0:
		await get_tree().process_frame
		var dt2: float = get_process_delta_time()
		waited += dt2
		TowerPhotoDriver.step(sequence, player, ctx, dt2)
	await get_tree().create_timer(1.0).timeout
	_expect(peak[0] and sequence.running and not over[0] and player.view_locked and sequence.held_camera != null and sequence.held_camera.visible, "handed on to the throw, it keeps the view and the camera in her hand")
	_expect(sequence.print_card == null and sequence.vision == null, "and there is no print and no vision")
	sequence.release()
	await get_tree().process_frame
	_expect(over[0] and not player.view_locked and camera.intact.visible, "and releasing gives everything back")

	# The inspection closed at once, before the line was said: it is still said, and nothing waits for it; nothing advances without the shutter; stopping half way leaves nothing behind.
	sequence.hand_off_to_throw = false
	over[0] = false
	seen.clear()
	camera.interact(player)
	waited = 0.0
	var closed_early: bool = false
	var aimed_second: bool = false
	ctx = {"tilt": false}
	while not over[0] and waited < 200.0:
		await get_tree().process_frame
		var dt3: float = get_process_delta_time()
		waited += dt3
		var c: PlayerInspectController = player.inspect_controller as PlayerInspectController
		if CaptionManager.panel.visible and not seen.has(CaptionManager.label.text):
			seen.append(CaptionManager.label.text)
		if sequence.photo_index == 0 and sequence.stage == TowerCameraSequence.Stage.INSPECTING and not closed_early and c.state == PlayerInspectController.InspectState.VIEWING:
			await get_tree().create_timer(0.5).timeout
			var before_shown: float = sequence.get_shown()
			c.close(false)
			closed_early = true
			await get_tree().create_timer(0.15).timeout
			_expect(before_shown < 0.45 and not c.is_open() and sequence.print_card == null and sequence.stage == TowerCameraSequence.Stage.RAISING, "closed early the print is simply gone and the camera is raised again (%.2f of it was up)" % before_shown)
			await get_tree().create_timer(0.2).timeout
			var said_early: String = CaptionManager.label.text
			_expect(CaptionManager.panel.visible and said_early.contains("The lights..."), "and what she had to say about it is still said (%s)" % said_early)
		if closed_early and sequence.photo_index == 1 and sequence.stage == TowerCameraSequence.Stage.AIMING and not aimed_second:
			aimed_second = true
			var shown_before: int = sequence.photos_shown
			# Left alone, the camera waits for the shutter: nothing moves on by itself.
			await get_tree().create_timer(4.0).timeout
			_expect(sequence.stage == TowerCameraSequence.Stage.AIMING and sequence.photo_index == 1 and sequence.photos_shown == shown_before, "without the shutter nothing advances")
			sequence.release()
			await get_tree().process_frame
			break
		TowerPhotoDriver.step(sequence, player, ctx, dt3)
	_expect(closed_early and aimed_second, "the early-close run reached the second photograph")
	_expect(over[0] and not player.view_locked and sequence.print_card == null and sequence._flash_layer == null and sequence.overlay == null and not player.inspect_controller.is_open() and not house.is_lit(), "stopped half way it gives everything back and leaves nothing behind")
	RenderingServer.frame_post_draw.disconnect(watch_house)
	_expect(int(house_watch["frames"]) > 0 and int(house_watch["hidden"]) == 0, "the house is shown on every frame drawn while the sequence plays, from the cabin (%d frames, %d without it)" % [int(house_watch["frames"]), int(house_watch["hidden"])])



## The walk to the window, from several places in the cabin: she WALKS (a speed that rises from nothing and falls to nearly nothing, never a jump, never faster than her walk; the view bobs a little at a steady eye height),
## her head turns smoothly to the house, she arrives at the window's spot and the view is held there, within a few seconds; from the spot itself there is no walk; and the approach can be stopped or paused without leaving her stuck.
func _check_approach(sequence: TowerCameraSequence, camera: TowerPolaroid) -> void:
	# The places she starts from: free spots (no overlap, a clear straight way to the window's spot) at several distances from it, on the cabin floor; and the spot itself.
	player.global_position = tower.to_global(Vector3(-0.72, 3.1, -1.15))
	player.velocity = Vector3.ZERO
	for i: int in 40:
		await get_tree().physics_frame
	var target: Vector3 = tower.to_global(Vector3(TowerCameraSequence.VIEW_SPOT.x, 0.0, TowerCameraSequence.VIEW_SPOT.y))
	target.y = player.global_position.y
	var movement: Object = player.movement_controller
	var starts: Array[Vector3] = []
	for distance: float in [2.3, 1.7, 1.0, 0.0]:
		starts.append(_free_start(target, distance))
	_expect(not starts.has(Vector3.INF), "free places to start from were found in the cabin (%s)" % str(starts))
	for index: int in starts.size():
		if starts[index] == Vector3.INF:
			continue
		player.global_position = starts[index]
		player.velocity = Vector3.ZERO
		for i: int in 20:
			await get_tree().physics_frame
		var start_distance: float = Vector2(player.global_position.x - target.x, player.global_position.z - target.z).length()
		camera.interact(player)
		var positions: Array[Vector2] = [Vector2(player.global_position.x, player.global_position.z)]
		var heights: Array[float] = []
		var turns: Array[float] = []
		var pitch_trace: Array[float] = []
		var roll_peak: float = 0.0
		var offset_peak: float = 0.0
		var last_yaw: float = float(movement.get("look_yaw"))
		var seconds: float = 0.0
		var locked_while_walking: bool = false
		var ticks: float = float(Engine.physics_ticks_per_second)
		while sequence.running and sequence.stage == TowerCameraSequence.Stage.WALKING and seconds < 12.0:
			await get_tree().physics_frame
			if sequence.stage != TowerCameraSequence.Stage.WALKING:
				break
			seconds += 1.0 / ticks
			positions.append(Vector2(player.global_position.x, player.global_position.z))
			heights.append(sequence.eyes.global_position.y - player.global_position.y)
			var yaw: float = float(movement.get("look_yaw"))
			turns.append(absf(wrapf(yaw - last_yaw, -180.0, 180.0)))
			pitch_trace.append(float(movement.get("look_pitch")))
			roll_peak = maxf(roll_peak, absf(float(movement.get("_gesture_roll_applied"))))
			offset_peak = maxf(offset_peak, absf((movement.get("_gesture_offset_applied") as Vector3).x))
			last_yaw = yaw
			locked_while_walking = locked_while_walking or player.view_locked
		var tag: String = "[from %.1f m] " % start_distance
		_expect(sequence.running and sequence.stage == TowerCameraSequence.Stage.RAISING and player.view_locked, tag + "the walk ends with the view held and the camera coming up (stage %d)" % int(sequence.stage))
		_expect(not locked_while_walking, tag + "she is not frozen while she walks (the walk is hers, with her own bob)")
		var arrival: float = Vector2(player.global_position.x - target.x, player.global_position.z - target.z).length()
		_expect(arrival < 0.1, tag + "she arrives at the window's spot (%.3f m off)" % arrival)
		var top: float = 0.0
		var biggest_step: float = 0.0
		var speeds: Array[float] = []
		for i: int in range(1, positions.size()):
			var step: float = positions[i].distance_to(positions[i - 1])
			biggest_step = maxf(biggest_step, step)
			speeds.append(step * ticks)
			top = maxf(top, step * ticks)
		_expect(top <= PlayerMovementController.WALK_SPEED * 1.02 and biggest_step < 0.03, tag + "she never goes faster than her walk, and never jumps (top %.2f m/s, biggest step %.3f m)" % [top, biggest_step])
		if start_distance > 0.8:
			var first: float = float(speeds[mini(4, speeds.size() - 1)])
			var tail: float = 0.0
			for i: int in range(maxi(speeds.size() - 6, 0), speeds.size()):
				tail = maxf(tail, float(speeds[i]))
			_expect(first < top * 0.8 and tail < top * 0.7, tag + "she accelerates from a standstill (%.2f m/s after 5 frames) and slows as she arrives (%.2f m/s at the end, top %.2f)" % [first, tail, top])
			_expect(seconds > 2.0 and seconds < 7.0, tag + "the approach is slow and deliberate, not long: 2 to 7 s (%.1f s)" % seconds)
		else:
			_expect(seconds < 1.6, tag + "from the window's spot there is hardly any walk (%.1f s)" % seconds)
		var lowest: float = 9.0
		var highest: float = -9.0
		for height: float in heights:
			lowest = minf(lowest, height)
			highest = maxf(highest, height)
		_expect(highest - lowest < 0.07 and lowest > 0.5, tag + "the eye keeps its height, with only the walk's bob (%.3f to %.3f m over her feet)" % [lowest, highest])
		var fastest_turn: float = 0.0
		for turn: float in turns:
			fastest_turn = maxf(fastest_turn, turn)
		_expect(fastest_turn < 3.0, tag + "her head never snaps (the fastest turn is %.1f degrees in a frame)" % fastest_turn)
		var goal: Vector2 = sequence._angles_to_window() + sequence.arrival_aim
		var error: float = absf(wrapf(float(movement.get("look_yaw")) - goal.x, -180.0, 180.0)) + absf(float(movement.get("look_pitch")) - goal.y)
		_expect(error < 1.0, tag + "she ends looking at the house (%.2f degrees off the window)" % error)
		_expect(not camera.can_interact(player) and camera.busy, tag + "the camera cannot be used a second time while she is at it")
		# From the end of the approach to the first aiming frame the view must not jump: her eyes go down to the camera on the sill and back to the house (`_take_camera`) at the pace of a calm glance, never faster than
		# `GLANCE_DEGREES_PER_SECOND` (in the game's own time), the aim starts from where the head ended, and the first viewfinder frame has the house on its window.
		var yaw_before: float = float(movement.get("look_yaw"))
		var pitch_before: float = float(movement.get("look_pitch"))
		var biggest_yaw: float = 0.0
		var biggest_pitch: float = 0.0
		var waited_aim: float = 0.0
		# The rate over each tenth of a second of game time (at the test's speed several of the sequence's steps can fall between two of the test's frames), and no single frame's step a snap.
		var window_time: float = 0.0
		var window_yaw: float = yaw_before
		var window_pitch: float = pitch_before
		var biggest_frame: float = 0.0
		while sequence.running and sequence.stage != TowerCameraSequence.Stage.AIMING and waited_aim < 4.0:
			await get_tree().process_frame
			var frame_dt: float = get_process_delta_time()
			waited_aim += frame_dt / Engine.time_scale
			window_time += frame_dt
			var yaw_now: float = float(movement.get("look_yaw"))
			var pitch_now: float = float(movement.get("look_pitch"))
			biggest_frame = maxf(biggest_frame, maxf(absf(wrapf(yaw_now - yaw_before, -180.0, 180.0)), absf(pitch_now - pitch_before)))
			yaw_before = yaw_now
			pitch_before = pitch_now
			if window_time >= 0.1:
				biggest_yaw = maxf(biggest_yaw, absf(wrapf(yaw_now - window_yaw, -180.0, 180.0)) / window_time)
				biggest_pitch = maxf(biggest_pitch, absf(pitch_now - window_pitch) / window_time)
				window_time = 0.0
				window_yaw = yaw_now
				window_pitch = pitch_now
		_expect(sequence.stage == TowerCameraSequence.Stage.AIMING and biggest_yaw < GLANCE_DEGREES_PER_SECOND and biggest_pitch < GLANCE_DEGREES_PER_SECOND and biggest_frame < 10.0, tag + "the view does not jump between the end of the approach and the first aiming frame: only the glance to the camera and back (fastest %.0f / %.0f degrees a second, biggest step %.1f degrees)" % [biggest_yaw, biggest_pitch, biggest_frame])
		var gesture_left: float = absf(float(movement.get("_gesture_roll_applied"))) + absf(float(movement.get("_gesture_pitch_applied"))) + (movement.get("_gesture_offset_applied") as Vector3).length()
		_expect(gesture_left < 0.02, tag + "the walk's gestures are gone before the camera comes up (%.4f left)" % gesture_left)
		if start_distance > 0.8:
			var first_pitch: float = float(pitch_trace[0]) if not pitch_trace.is_empty() else 0.0
			var glance_peak: float = -99.0
			for value: float in pitch_trace:
				glance_peak = maxf(glance_peak, value)
			_expect(glance_peak - float(pitch_trace[-1]) > 2.0 and glance_peak < 12.0, tag + "a small glance down at her footing, then the eyes come back up (peak %.1f degrees, ends at %.1f)" % [glance_peak, float(pitch_trace[-1])])
			_expect(roll_peak < 1.0 and offset_peak < 0.02, tag + "the weight shift is restrained (roll %.2f degrees, sideways %.4f)" % [roll_peak, offset_peak])
		_expect(sequence.aim_offset.distance_to(sequence.arrival_aim) < 0.5, tag + "the aim starts from the arrival aim (%s against %s)" % [str(sequence.aim_offset), str(sequence.arrival_aim)])
		var first: Vector2 = sequence.eyes.unproject_position(tower.house.get_window_world(1)) / get_viewport().get_visible_rect().size
		_expect(first.x > 0.25 and first.x < 0.75 and first.y > 0.25 and first.y < 0.75, tag + "the house's window is inside the middle of the first viewfinder frame (%s)" % str(first))
		sequence.release()
		await get_tree().process_frame
		_expect(not sequence.running and not player.view_locked and camera.can_interact(player) and not camera.busy, tag + "and stopping it gives everything back")

	# Stopped in the middle of the walk (a restart, a scene change): the walk is cancelled and she is free.
	player.global_position = starts[0]
	for i: int in 20:
		await get_tree().physics_frame
	camera.interact(player)
	await get_tree().create_timer(0.5).timeout
	_expect(sequence.running and sequence.stage == TowerCameraSequence.Stage.WALKING and bool(movement.call("is_guided_walking")), "mid-walk: she is walking")
	sequence.release()
	await get_tree().process_frame
	_expect(not bool(movement.call("is_guided_walking")) and not player.view_locked and camera.can_interact(player), "stopped mid-walk she is free, not walking, and the camera is there to use again")

	# Paused in the middle of the walk: it holds still and carries on.
	player.global_position = starts[0]
	for i: int in 20:
		await get_tree().physics_frame
	camera.interact(player)
	await get_tree().create_timer(0.4).timeout
	var before: Vector3 = player.global_position
	get_tree().paused = true
	await get_tree().create_timer(0.5, true, false, true).timeout
	var held_still: float = before.distance_to(player.global_position)
	get_tree().paused = false
	var waited: float = 0.0
	while sequence.running and sequence.stage == TowerCameraSequence.Stage.WALKING and waited < 12.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_expect(held_still < 0.02 and sequence.stage == TowerCameraSequence.Stage.RAISING and player.view_locked, "paused mid-walk she waits where she is (%.3f m) and the approach finishes afterwards" % held_still)
	sequence.release()
	await get_tree().process_frame
	player.global_position = tower.to_global(Vector3(-0.72, 3.1, -1.15))
	for i: int in 10:
		await get_tree().physics_frame



## A free place on the floor `distance` metres (flat) from `spot` with a clear way straight to it: where the player's body fits and can walk to the spot without touching anything; Vector3.INF when there is none.
func _free_start(spot: Vector3, distance: float) -> Vector3:
	if distance <= 0.0:
		return spot

	for step: int in 36:
		var angle: float = TAU * float(step) / 36.0
		var candidate: Vector3 = spot + Vector3(cos(angle), 0.0, sin(angle)) * distance
		var at: Transform3D = Transform3D(player.global_transform.basis, candidate)
		if player.test_move(at, Vector3.ZERO):
			continue

		if player.test_move(at, spot - candidate):
			continue

		return candidate
	return Vector3.INF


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
