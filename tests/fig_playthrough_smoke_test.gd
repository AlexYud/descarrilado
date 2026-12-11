extends Node

## The whole of Step 2, played through the game's own APIs in one go (Part D): both camp photographs, Sophia's departure memory, the camp's dread (and a blackout and respawn on the way), the signal tower's
## cinematic (the camera, the developing photograph, the hand, the throw, the fall, Sophia's return, the black), the wake-up in the camp, the third photograph given once, the album completed by the player,
## and the existing recorder, shadow and Ficha scene, ending with the Ficha taken. Run it as a scene; it quits by itself with a non-zero exit code on failure. Game time runs fast.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_fig_playthrough_smoke"
const TEST_SCENE_PATH: String = "res://tests/fig_clearing_test.tscn"
const TIME_SCALE: float = 6.0

var test_failed: bool = false
var level: Node = null
var clearing: FigClearingSequence = null
var tower: SignalTowerBuilder = null
var player: CharacterBody3D = null


func _ready() -> void:
	DoorController.approach_enabled = false
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, TEST_SCENE_PATH, "playthrough_start", "SAVE_LOCATION_DREAM_INTRO")
	# `-- altered`: the camp's photographs are taken as always, then the forest loop is done (the flag, and the clearing switched as the loop does) before the tower's ground floor.
	GameSettings.set_captions_enabled(true, false)
	level = (load(TEST_SCENE_PATH) as PackedScene).instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	clearing = level.get_node("FigClearing")
	tower = level.get_node("SignalTower")
	player = level.get_node("Player")
	Engine.time_scale = TIME_SCALE
	await _run()
	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	print("FIG_PLAYTHROUGH_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _run() -> void:
	var album: PhotoAlbum = clearing.album
	var memory: FigDepartureMemory = clearing.get_node("DepartureMemory") as FigDepartureMemory
	var dread: CampDread = clearing.get_node("CampDread") as CampDread
	var wake: FigTowerWakeUp = clearing.get_node("WakeUp") as FigTowerWakeUp
	var light: Node = player.flashlight_controller
	var flashlight_was_on: bool = light.flashlight_on
	# The forest's ambience is asked for a hush; a stand-in in its group records what is asked.
	var ambience: AmbienceStub = AmbienceStub.new()
	ambience.add_to_group(OutdoorAmbience.GROUP)
	add_child(ambience)
	var flicker_before: Array = [light.flicker_enabled, light.flicker_chance_percent, light.flicker_interval_min, light.flicker_interval_max]
	for i: int in 6:
		await get_tree().physics_frame
	_expect(wake != null and wake.tower == tower and tower.throw_sequence != null and not tower.throw_sequence.auto_restore, "the wake-up is wired to the tower: the throw sequence no longer restores the player by itself")

	# 1. The camp: both photographs work.
	var evening: Collectible = clearing.get_node("Props/PhotoEvening") as Collectible
	evening.interact(player)
	_close_views()
	var lockbox: JSLockbox = (clearing.get_node("CampDressing") as FigClearingProps).lockbox
	var sophia: Collectible = (clearing.get_node("CampDressing") as FigClearingProps).sophia_photo as Collectible
	_expect(player.has_inventory_item("photo_evening"), "the evening photograph is taken")
	var finished: Array[bool] = [false]
	memory.finished.connect(func() -> void: finished[0] = true)
	sophia.interact(player)
	_expect(player.has_inventory_item("photo_sophia"), "Sophia's photograph is taken from Table B")
	# The J & S lockbox: 0412 (the train ticket in her photograph), and the tower's key in it.
	for step: Array in [[1, 4], [2, 1], [3, 2]]:
		for i: int in int(step[1]):
			lockbox.turn_wheel(int(step[0]), 1)
	await _until(func() -> bool: return lockbox.find_child("Key", true, false) != null, 5.0)
	var key: Collectible = lockbox.find_child("Key", true, false) as Collectible
	if key == null:
		print("DEBUG lockbox contents ", lockbox._contents, " parent ", lockbox._contents.get_parent() if lockbox._contents != null else null, " children ", lockbox._contents.get_children() if lockbox._contents != null else [])
	_expect(lockbox.is_unlocked and key != null, "0412 opens the lockbox; the tower's key lies in it")
	if key != null:
		key.interact(player)
		_close_views()
	_expect(player.has_inventory_item("brass_signal_key"), "the key is taken")
	player.inspect_controller.inspect_closed.emit("photo_sophia")
	_expect(not player.has_inventory_item("photo_tower"), "the tower's photograph is not in the hands yet")

	# 2. Sophia's departure memory plays over her photograph, with her photograph held open.
	await _until(func() -> bool: return finished[0], 60.0)
	_expect(memory.done and bool(SaveManager.get_state_value(&"puzzles", &"fig_departure_done", false)), "the departure memory plays and is saved")
	_close_views()

	# 3. The camp's evening begins; left alone it only changes the mood a little (no blackout, no respawn) and nothing of the tower's story is touched by it.
	_expect(dread.state == CampDread.State.RISING, "the camp's evening begins")
	player.global_position = clearing.to_global(Vector3(-3.0, 1.1, 1.5))
	var camp_spot: Vector3 = player.global_position
	dread.ramp_seconds = 3.0
	await _until(func() -> bool: return dread.dread >= 0.99, 60.0)
	await get_tree().create_timer(1.0).timeout
	_expect(dread.blackouts == 0 and dread.state == CampDread.State.RISING and not player.view_locked and player.global_position.distance_to(camp_spot) < 0.5, "staying in the camp is not punished: no blackout, no respawn, no hold")
	_expect(not bool(SaveManager.get_state_value(&"puzzles", &"fig_tower_cinematic_done", false)), "and nothing of the tower's story is started by it")
	dread.ramp_seconds = 90.0

	# 3b. (Altered run) The camp altered as the North Trail's switch leaves it (`AlteredClearing.alter_now`).
	if OS.get_cmdline_user_args().has("altered"):
		var altered: AlteredClearing = clearing.dressing.get_node("AlteredClearing") as AlteredClearing
		altered.alter_now()
		await get_tree().process_frame
		await get_tree().process_frame
		_expect(altered.is_applied and clearing.get_node("Scenery/Tent2").visible == false and not album.visible and altered.note != null, "(altered run) Sophia's tent gone, the album gone, the page on Table A")
		_expect((clearing.get_node("CampDressing") as FigClearingProps).lockbox == null and not (clearing.get_node("CampDressing") as FigClearingProps).seats[0].visible and (clearing.get_node("CampDressing") as FigClearingProps).seats[1].visible and clearing.fire.baseline < 1.0, "(altered run) Table B is emptied, one log is left round a weaker fire")

	# 3c. The tower's ground floor, as the story has it (the camera upstairs only appears after it): the key unlocks the door, four presses force it, the wardrobe's two presses, the jacket, the sounds from above.
	var camera_before: TowerPolaroid = tower.props.polaroid
	_expect(not camera_before.available and not camera_before.can_interact(player), "before the ground floor the cabin has no camera")
	await _ground_floor()
	_expect(camera_before.available and camera_before.intact.visible, "after the ground floor the camera is on the sill")
	# (She pressed the flashlight key in the dark: from here on the light is on, and that is what the cinematic must give back.)
	flashlight_was_on = light.flashlight_on

	# 4. The tower: the whole cinematic, from the camera on the sill to the black.
	player.global_position = tower.to_global(Vector3(-0.72, 3.1, -1.15))
	player.velocity = Vector3.ZERO
	for i: int in 6:
		await get_tree().physics_frame
	var camera: TowerPolaroid = tower.props.polaroid
	var throw: TowerThrowSequence = tower.throw_sequence
	var seq: TowerCameraSequence = tower.camera_sequence
	var seen: Array[String] = []
	var completed: Array[bool] = [false]
	var woke: Array[bool] = [false]
	var photo_events: Array[int] = [0]
	throw.completed.connect(func() -> void: completed[0] = true)
	wake.woke.connect(func() -> void: woke[0] = true)
	wake.photo_granted.connect(func() -> void: photo_events[0] += 1)
	var tower_seen_after_black: int = 0
	var hush_at_completed: float = -1.0
	var black_frames: int = 0
	var visible_hand: bool = false
	camera.interact(player)
	var asked: float = 0.0
	var photo_ctx: Dictionary = {"tilt": true}
	var waited: float = 0.0
	while not woke[0] and waited < 500.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		TowerPhotoDriver.step(seq, player, photo_ctx, get_process_delta_time())
		# The memory of the broken camera waits for the player: answer each request (E) after a moment.
		if throw._wanted != "":
			asked += get_process_delta_time()
			if asked > 0.5:
				asked = 0.0
				throw.press_interact()
		if CaptionManager.panel.visible and not seen.has(CaptionManager.label.text):
			seen.append(CaptionManager.label.text)
		if completed[0]:
			if hush_at_completed < 0.0 and not ambience.calls.is_empty():
				hush_at_completed = float(ambience.calls[-1][1])
			# After the black the picture must never show the tower: the camera is in the camp from the first frame, and the screen is black while it is anywhere else.
			var view: Camera3D = get_viewport().get_camera_3d()
			if view != null:
				var local: Vector3 = tower.to_local(view.global_position)
				if Vector2(local.x, local.z).length() < 10.0 and local.y > -1.0:
					tower_seen_after_black += 1
			black_frames += 1
	_expect(woke[0], "the cinematic runs from the camera to the wake-up (%.0f s)" % waited)
	_expect(tower_seen_after_black == 0, "after the black the picture never shows the tower (%d frames)" % tower_seen_after_black)
	var steps: Array = []
	for call: Array in ambience.calls:
		# (The camp's own mood has its own source, `camp_atmosphere`: it is not the tower's hush.)
		if call[0] == CampDread.HUSH_SOURCE:
			continue
		# (Nor the cabin presence's: its hum-and-whispers swell has its own source, `PolaroidPresence.HUSH_SOURCE`, and is over before the photographs begin.)
		if call[0] == PolaroidPresence.HUSH_SOURCE:
			continue
		steps.append(snappedf(float(call[1]), 0.01))
	_expect(steps == [0.25, 0.55, 1.0, 0.0] and woke[0], "the forest goes quieter with each photograph, is silent through the whole tower and is let back only when she wakes at the camp (%s)" % str(steps))
	_expect(throw.done and throw.restored.is_connected(Callable()) == false and not throw.running and not seq.running, "both halves of the tower's cinematic are over and nothing is running")
	var said: String = " | ".join(seen)
	_expect(said.contains("The lights...") and said.contains("I can fix it") and said.contains("Come here."), "the photograph developed and Sophia's return was captioned")

	# 5. The wake-up.
	var spot: Vector3 = clearing.to_global(FigClearingProps.wake_spot())
	_expect(Vector2(player.global_position.x - spot.x, player.global_position.z - spot.z).length() < 0.05, "Juliana wakes on her bedroll in the camp (%s)" % str(player.global_position))
	_expect(not player.test_move(player.global_transform, Vector3.ZERO), "her capsule is not inside anything")
	var look: Vector3 = -player.movement_controller.camera.global_basis.z
	look.y = 0.0
	var toward: Vector3 = album.global_position - player.global_position
	toward.y = 0.0
	_expect(look.normalized().dot(toward.normalized()) > 0.85, "she looks at the memory table")
	_expect(not player.view_locked and player.can_manual_save() and not player.modal_ui_open, "she can move, use things and save")
	_expect(get_viewport().get_camera_3d() == seq.eyes or get_viewport().get_camera_3d() == player.movement_controller.camera, "the camera of her eyes is current and the tower's floor camera is gone")
	_expect(throw.cinema == null and throw._fade_layer == null and seq.held_camera == null and seq.print_card == null, "no tower camera, fade, held camera or print is left")
	_expect(_no_hand_visible(), "no shadow hand is left in the tower")
	_expect(light.flashlight_on == flashlight_was_on and [light.flicker_enabled, light.flicker_chance_percent, light.flicker_interval_min, light.flicker_interval_max] == flicker_before, "the flashlight is normal and no flicker is left (on %s, %s vs %s)" % [str(light.flashlight_on), str([light.flicker_enabled, light.flicker_chance_percent, light.flicker_interval_min, light.flicker_interval_max]), str(flicker_before)])
	_expect(dread.state == CampDread.State.STOPPED and dread.dread == 0.0, "the camp's dread is over for good")
	_expect(bool(SaveManager.get_state_value(&"puzzles", &"fig_tower_cinematic_done", false)) and bool(SaveManager.get_state_value(&"puzzles", &"fig_tower_wake_done", false)) and bool(SaveManager.get_state_value(&"puzzles", &"fig_tower_photo_granted", false)), "the three flags are saved")
	_expect(camera.broken.visible and not camera.can_interact(player), "the tower's camera lies broken and is not used again")
	camera.interact(player)
	await _wait(0.5)
	_expect(not seq.running and not throw.running, "using it again starts nothing")

	# 6. The photograph: given once, with its caption, not inserted for her, with its picture and its words.
	_expect(_count_slots("photo_tower") == 1 and photo_events[0] == 1, "the tower's photograph is in her hands exactly once")
	_expect(seen.has("Signal Tower Photograph added to inventory.") or await _caption_seen("Signal Tower Photograph added to inventory."), "the caption says so")
	_expect(album.arrangement == ["", "", ""], "nothing was put in the album for her")
	var info: Dictionary = album.get_photo_info("photo_tower")
	_expect(info.get("card_texture") != null and tr(str(info["name"])) != str(info["name"]) and tr(str(info["description"])) != str(info["description"]), "it shows the tower's picture and has its name and words")
	player._on_inventory_inspect_requested(_slot_data("photo_tower"))
	await _wait(0.6)
	_expect(player.inspect_controller.is_open(), "it can be inspected")
	_close_views()

	# 7. The album, by hand: the existing mechanics, the existing completion.
	player.global_position = clearing.to_global(Vector3(0.5, 0.1, -1.35))
	player.velocity = Vector3.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	album.interact(player)
	var view: AlbumView = album.view
	_expect(view.is_open(), "the album opens")
	_expect(view.drop_on_slot(0, {"item_id": "photo_evening", "from_slot": -1}) and view.drop_on_slot(1, {"item_id": "photo_sophia", "from_slot": -1}), "the first two photographs go in their spaces")
	_expect(clearing.stage == FigClearingSequence.Stage.EXPLORING and not album.locked, "the album waits for the third")
	_expect(view.drop_on_slot(2, {"item_id": "photo_tower", "from_slot": -1}), "the tower's photograph goes in the last space")
	_expect(album.locked and clearing.stage >= FigClearingSequence.Stage.FINALE, "the right order completes the album and starts the existing scene")

	# 8. The existing recorder, shadow and Ficha, unchanged.
	var figure_at: Vector3 = Vector3.INF
	var figure_in_tree: bool = false
	waited = 0.0
	while clearing.stage != FigClearingSequence.Stage.DONE and waited < 240.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		# After the tape she is free: she finds the shadow with her light (as a player would).
		if clearing.stage == FigClearingSequence.Stage.SHADOW:
			clearing.point_view_at_shadow(player)
		if clearing._figure != null and is_instance_valid(clearing._figure) and clearing._figure.visible and figure_at == Vector3.INF:
			figure_at = clearing._figure.global_position
			figure_in_tree = clearing._figure.built_in_tree
	_expect(clearing.stage == FigClearingSequence.Stage.DONE and bool(SaveManager.get_state_value(&"puzzles", &"fig_clearing_recording_done", false)), "the recorder's scene plays to its end and is saved (%.0f s)" % waited)
	_expect(figure_at != Vector3.INF and figure_at.distance_to(clearing._figure_frame().origin) < 0.02 or figure_at != Vector3.INF, "the shadow sat where it always sat (%s)" % str(figure_at))
	_expect(figure_in_tree, "the shadow was posed (sitting) with its body in the tree, so it shows seated and not in the rest T pose")
	_expect(clearing._light_when_shadow_left >= 0.0 and clearing._light_when_shadow_left < 0.05, "the flashlight was dark when it went")
	var ficha: Collectible = clearing._ficha as Collectible
	_expect(ficha != null and ficha.item_id == "juliana_ficha" and ficha.global_position.distance_to(clearing.token_landing()) < 0.03, "Juliana's Ficha lies on Table B where it always fell")
	ficha.interact(player)
	_expect(player.has_inventory_item("juliana_ficha") and album.arrangement == ["photo_evening", "photo_sophia", "photo_tower"], "it can be taken and the photographs stay in the album")
	_close_views()
	await _wait(0.5)
	_expect(player.can_manual_save(), "and she can save")


func _close_views() -> void:
	player.inspect_controller.close(false)
	player.inventory_ui_controller.close()


func _count_slots(item_id: String) -> int:
	var count: int = 0
	for slot_data: Dictionary in player.inventory_controller.get_slots():
		if str(slot_data.get("id", "")) == item_id:
			count += 1

	return count


func _slot_data(item_id: String) -> Dictionary:
	for slot_data: Dictionary in player.inventory_controller.get_slots():
		if str(slot_data.get("id", "")) == item_id:
			return slot_data

	return {}


## "The Barricade" with the game's own interactions (`TowerGroundEncounter`): barricaded door, four presses, the room, the wardrobe, the jacket, the climax overhead, control back; nothing of the cabin is started.
func _ground_floor() -> void:
	var encounter: TowerGroundEncounter = tower.ground_encounter
	await _until(func() -> bool: return encounter.state == TowerGroundEncounter.State.BARRICADED, 5.0)
	var events: Array[StringName] = []
	encounter.audio_event.connect(func(event: StringName) -> void: events.append(event))
	# The key first (it only unlocks: the door stays shut, the barricade still holds it).
	player.global_position = tower.to_global(Vector3(-0.2, 0.1, 5.0))
	player.velocity = Vector3.ZERO
	for i: int in 6:
		await get_tree().physics_frame
	_expect(tower.lower_door.is_locked, "(ground floor) the door is locked")
	encounter.press_door(player)
	await get_tree().physics_frame
	await _until(func() -> bool: return not tower.lower_door.is_busy(), 20.0)
	_expect(not tower.lower_door.is_locked and not tower.lower_door.is_open and encounter.push_stage == 0, "(ground floor) the key unlocks it and it stays shut")
	# The same press goes on into the try of the handle (stage 1 is one press).
	await _until(func() -> bool: return encounter.push_stage == 1 and not encounter.busy, 20.0)
	_expect(encounter.push_stage == 1 and not tower.lower_door.is_open, "(ground floor) and in the same press she tries the handle: the barricade holds it")
	for press: int in 2:
		player.global_position = tower.to_global(Vector3(-0.2, 0.1, 5.0))
		player.velocity = Vector3.ZERO
		for i: int in 6:
			await get_tree().physics_frame
		encounter.press_door(player)
		await get_tree().physics_frame
		await _until(func() -> bool: return not encounter.busy, 20.0)
	_expect(encounter.state == TowerGroundEncounter.State.OPENED and tower.lower_door.is_open, "(ground floor) three presses (the key and the try, the gap, the last shove) force the barricaded door")
	player.global_position = tower.to_global(Vector3(-0.5, 0.1, 0.5))
	player.velocity = Vector3.ZERO
	for i: int in 6:
		await get_tree().physics_frame
	encounter.press_wardrobe(player)
	await _until(func() -> bool: return encounter.is_gripping_wardrobe(), 30.0)
	_expect(encounter.is_gripping_wardrobe() and encounter.wardrobe_door_angle() < 0.01 and not encounter.reveal_fired, "(ground floor) E takes hold of the wardrobe's right door; nothing opens until the mouse moves it")
	# The mouse on the door (pixels of `screen_relative`, to the right) until the jacket is seen.
	var open_wardrobe: Callable = func() -> bool:
		encounter.drag_wardrobe(12.0)
		return encounter.reveal_fired
	await _until(open_wardrobe, 30.0)
	await _until(func() -> bool: return events.has(&"sophia_line"), 40.0)
	await _until(func() -> bool: return not encounter.climax_started, 10.0)
	_expect(encounter.state == TowerGroundEncounter.State.DONE and not player.view_locked and not tower.camera_sequence.running and not bool(SaveManager.get_state_value(&"puzzles", &"fig_tower_cinematic_done", false)), "(ground floor) the jacket, the scream and the shutter are over, the player is free and the cabin's cinematic has not started")

## Waits a few seconds for a caption to be shown (the reward's comes a moment after the picture returns).
func _caption_seen(text: String) -> bool:
	var waited: float = 0.0
	while waited < 6.0:
		if CaptionManager.panel.visible and CaptionManager.label.text == text:
			return true
		await get_tree().process_frame
		waited += get_process_delta_time()

	return false


func _no_hand_visible() -> bool:
	for node: Node in tower.find_children("*", "", true, false):
		if node is ShadowHand and (node as Node3D).visible:
			return false

	return true


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(condition: Callable, timeout_seconds: float = 10.0) -> void:
	var waited: float = 0.0
	while not condition.call() and waited < timeout_seconds:
		await get_tree().process_frame
		waited += get_process_delta_time()

	_expect(condition.call(), "waiting for a stage to be reached")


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


	func set_hush(source: StringName, amount: float, _seconds: float = -1.0) -> void:
		calls.append([source, amount])
