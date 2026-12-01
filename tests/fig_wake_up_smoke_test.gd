extends Node

## Part D's wake-up and photograph reward, and what a loaded game does with them (`FigTowerWakeUp`, `CampDread`): the tower's flag saved with the rest not done (the player still at the tower is brought home and given the
## photograph, once), a game saved after it (nothing is given again, no dread comes back, the camera lies broken and is not used), the photograph already in the hands or in the album, repeated rewards, an old save's
## retired photograph in the hands, and the dread resuming only when the tower's story is not over. It is run once for each of the four quality presets (the environment variable QUALITY, 0 to 3).
## Run it as a scene; it quits by itself with a non-zero exit code on failure.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_fig_wake_up_smoke"
const TEST_SCENE_PATH: String = "res://tests/fig_clearing_test.tscn"
const P: StringName = &"puzzles"

var test_failed: bool = false
var level: Node = null
var clearing: FigClearingSequence = null
var tower: SignalTowerBuilder = null
var player: CharacterBody3D = null


func _ready() -> void:
	# The wake-up, from the cabin's camera on: on its sill whatever the ground floor (the North Trail's gate is `north_trail_progression_smoke_test`'s).
	TowerGroundEncounter.gates_the_camera = false
	DoorController.approach_enabled = false
	GameSettings.set_text_locale("en", false)
	var quality: int = int(OS.get_environment("QUALITY")) if OS.get_environment("QUALITY") != "" else 2
	GameSettings.set_quality_preset(quality, false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	GameSettings.set_captions_enabled(true, false)
	await _run()
	SaveManager.delete_slot(1)
	print("FIG_WAKE_UP_SMOKE_TEST (quality %d): " % quality, "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


## A fresh game with `flags` saved, the clearing and the tower loaded (the player put at the tower's cabin before the wake-up looks, when `at_tower`).
func _load(flags: Dictionary, at_tower: bool, arrangement: Array = []) -> void:
	if level != null:
		level.queue_free()
		await get_tree().process_frame
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, TEST_SCENE_PATH, "wake_start", "SAVE_LOCATION_DREAM_INTRO")
	for key: StringName in flags:
		SaveManager.set_state_value(P, key, flags[key])
	# `-- altered`: the clearing after the forest loop (Sophia's things gone, the album altered).
	if OS.get_cmdline_user_args().has("altered"):
		SaveManager.set_state_value(P, &"fig_loop_done", true)
	if not arrangement.is_empty():
		SaveManager.set_state_value(PhotoAlbum.STATE_SECTION, PhotoAlbum.KEY_ARRANGEMENT, arrangement)
	level = (load(TEST_SCENE_PATH) as PackedScene).instantiate()
	add_child(level)
	clearing = level.get_node("FigClearing")
	tower = level.get_node("SignalTower")
	player = level.get_node("Player")
	if at_tower:
		player.global_position = tower.to_global(Vector3(-0.72, 3.1, -1.15))
	for i: int in 14:
		await get_tree().physics_frame


func _run() -> void:
	# 1. The tower's flag alone, the player still at the tower: brought home, the photograph given once, nothing frozen.
	await _load({&"fig_departure_done": true, &"fig_tower_cinematic_done": true}, true)
	var wake: FigTowerWakeUp = clearing.get_node("WakeUp") as FigTowerWakeUp
	var dread: CampDread = clearing.get_node("CampDread") as CampDread
	var spot: Vector3 = clearing.to_global(FigClearingProps.wake_spot())
	_expect(Vector2(player.global_position.x - spot.x, player.global_position.z - spot.z).length() < 0.05, "a game saved at the black, loaded with the player at the tower, puts them on the bedroll in the camp")
	_expect(not player.view_locked and not tower.throw_sequence.running and not tower.camera_sequence.running, "nothing is frozen or running")
	_expect(_count("photo_tower") == 1 and bool(SaveManager.get_state_value(P, &"fig_tower_photo_granted", false)) and bool(SaveManager.get_state_value(P, &"fig_tower_wake_done", false)), "the photograph is given once and the flags are saved")
	_expect(dread.state != CampDread.State.RISING, "the camp's dread does not come back")
	var camera: TowerPolaroid = tower.props.polaroid
	_expect(tower.throw_sequence.done and camera.broken.visible and not camera.intact.visible and not camera.can_interact(player), "the tower's camera lies broken, not to be used again")
	camera.interact(player)
	tower.camera_sequence._on_examined(player)
	await get_tree().create_timer(0.3).timeout
	_expect(not tower.camera_sequence.running and not tower.throw_sequence.running, "repeated use of the camera starts nothing")
	_expect(not CaptionManager.label.text.contains("developing"), "and Sophia's return is not played again")
	wake._give_photograph(player)
	wake._give_photograph(player)
	wake._recover()
	_expect(_count("photo_tower") == 1, "repeated rewards and recoveries add no second photograph")
	_expect(await _caption_seen("Signal Tower Photograph added to inventory."), "the caption announces it")
	_expect(tr("CAPTION_PHOTO_ADDED_TOWER") == "Signal Tower Photograph added to inventory.", "in English")
	GameSettings.set_text_locale("pt_BR", false)
	_expect(tr("CAPTION_PHOTO_ADDED_TOWER") != "CAPTION_PHOTO_ADDED_TOWER" and tr("CAPTION_PHOTO_ADDED_TOWER") != "Signal Tower Photograph added to inventory.", "and in Brazilian Portuguese (%s)" % tr("CAPTION_PHOTO_ADDED_TOWER"))
	GameSettings.set_text_locale("en", false)
	# An old save's retired photograph in the hands is left alone.
	_give_item("photo_workshop", "res://scenes/objects/photo_workshop.tscn")
	wake._give_photograph(player)
	_expect(_count("photo_workshop") == 1 and _count("photo_tower") == 1, "an old save's retired photograph stays and no duplicate comes")

	# 2. A game saved after it all: nothing is given again, nobody is moved, the dread stays away.
	await _load({&"fig_departure_done": true, &"fig_tower_cinematic_done": true, &"fig_tower_wake_done": true, &"fig_tower_photo_granted": true}, false)
	_expect(_count("photo_tower") == 0, "with the photograph already given (and in the saved inventory) none is given again")
	_expect(clearing.get_node("CampDread").state != CampDread.State.RISING, "the dread does not return in a game saved after the tower")

	# 3. The tower and the wake-up done, the photograph not: given in the camp, quietly, nobody moved.
	await _load({&"fig_departure_done": true, &"fig_tower_cinematic_done": true, &"fig_tower_wake_done": true}, false)
	var home: Vector3 = player.global_position
	_expect(_count("photo_tower") == 1 and player.global_position.is_equal_approx(home), "a missing photograph is given where the player is")

	# 4. The photograph already in the album: not given again.
	await _load({&"fig_departure_done": true, &"fig_tower_cinematic_done": true}, false, ["photo_evening", "photo_sophia", "photo_tower"])
	_expect(_count("photo_tower") == 0 and bool(SaveManager.get_state_value(P, &"fig_tower_photo_granted", false)), "with the photograph already in the album none is given")

	# 5. Before the tower: nothing of this happens, and the dread resumes.
	await _load({&"fig_departure_done": true}, false)
	_expect(_count("photo_tower") == 0 and not bool(SaveManager.get_state_value(P, &"fig_tower_wake_done", false)), "before the tower nothing is given")
	_expect(clearing.get_node("CampDread").state == CampDread.State.RISING, "and the dread resumes after Sophia has gone")
	_expect(clearing.album.arrangement == ["", "", ""] and clearing.stage == FigClearingSequence.Stage.EXPLORING, "the album and the scene are as they were")


func _count(item_id: String) -> int:
	var count: int = 0
	for slot_data: Dictionary in player.inventory_controller.get_slots():
		if str(slot_data.get("id", "")) == item_id:
			count += 1

	return count


func _give_item(item_id: String, scene_path: String) -> void:
	var root: Node = (load(scene_path) as PackedScene).instantiate()
	var visual: Node3D = (root.get_node("Visual") as Node3D).duplicate() as Node3D
	player.call("add_item_to_inventory", item_id, str(root.get("item_name")), str(root.get("item_description")), visual, scene_path)
	root.free()


func _caption_seen(text: String) -> bool:
	var waited: float = 0.0
	while waited < 6.0:
		if CaptionManager.panel.visible and CaptionManager.label.text == text:
			return true
		await get_tree().process_frame
		waited += get_process_delta_time()

	return false


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
		return
	test_failed = true
	push_error("FAIL - " + message)
	print("FAIL - ", message)
