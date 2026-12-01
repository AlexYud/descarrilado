extends Node

## The camp's photographs and album (the scrapbook: four memories on the left page, the house fixed on the right page, three missing spaces), Sophia's "Asleep" photograph and its note, and the
## departure memory (reading the back of that photograph, once, begins the dread). Run it as a scene; it quits by itself with a non-zero exit code on failure.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_fig_departure_smoke"
const TEST_SCENE_PATH: String = "res://tests/fig_clearing_test.tscn"
const TIME_SCALE: float = 6.0

var test_failed: bool = false
var level: Node = null
var clearing: FigClearingSequence = null
var player: CharacterBody3D = null


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, TEST_SCENE_PATH, "fig_dep_start", "SAVE_LOCATION_DREAM_INTRO")
	GameSettings.set_captions_enabled(true, false)
	level = (load(TEST_SCENE_PATH) as PackedScene).instantiate()
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	clearing = level.get_node("FigClearing")
	player = level.get_node("Player")
	Engine.time_scale = TIME_SCALE
	await _run()
	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	print("FIG_DEPARTURE_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _run() -> void:
	# The photographs: real pictures (instant-film frames), each with its words and its name; the creepy house is not a thing to pick up any more.
	var evening: Collectible = clearing.get_node("Props/PhotoEvening") as Collectible
	var sophia: Collectible = (clearing.get_node("CampDressing") as FigClearingProps).sophia_photo as Collectible
	_expect(evening != null and evening.item_id == "photo_evening" and sophia != null and sophia.item_id == "photo_sophia", "the evening photograph and Sophia's are in the camp")
	_expect(clearing.get_node_or_null("Props/PhotoHouse") == null, "there is no separate house photograph to pick up")
	for photo: Collectible in [evening, sophia]:
		var visual: Node3D = photo.get_node("Visual")
		var texture: Texture2D = visual.get_meta("card_texture", null) as Texture2D
		_expect(texture != null and texture.get_width() >= 1000 and texture.get_height() > texture.get_width(), photo.item_id + " is a real photograph, not a coloured card")
		_expect(tr(photo.item_name) != photo.item_name and tr(photo.item_description) != photo.item_description, photo.item_id + " has its name and description")
	var album: PhotoAlbum = clearing.album
	_expect(album.get_photo_ids().has("photo_tower") and not album.get_photo_ids().has("photo_house"), "the album's third photograph is the window's, and the house is not one of the album's")
	_expect(album.slots[0].correct_item_id == "photo_evening" and album.slots[1].correct_item_id == "photo_sophia" and album.slots[2].correct_item_id == "photo_tower", "the three missing spaces hold the evening, Sophia's photograph and the window")

	# The scrapbook: four ordinary memories on the left page, the house fixed on the right page, the three missing spaces beside it; in 3D and in the close-up.
	_expect(album.memory_textures.size() == 4 and album.memory_note_keys.size() == 4 and album.house_texture != null, "the album has four memories and the house photograph")
	var pages: Node3D = album.get_node_or_null("Pages") as Node3D
	_expect(pages != null and pages.get_child_count() == 5, "its open pages show them, stuck in (%d)" % (pages.get_child_count() if pages != null else -1))
	var left_ok: bool = true
	var right_ok: bool = true
	for slot: AlbumSlot in album.slots:
		right_ok = right_ok and slot.position.x > 0.0
	for quad: Node3D in pages.get_children():
		if quad.position.x < 0.0:
			left_ok = left_ok and quad.position.x < -0.1
	_expect(left_ok and right_ok, "the missing spaces are on the right page, the memories on the left")
	for key: String in album.memory_note_keys:
		_expect(tr(key) != key, "the note " + key + " is written")
	var view: AlbumView = album.view
	_expect(view._note_labels.size() == 5 and view._slot_uis.size() == 3, "the close-up shows the same four notes and three spaces")

	# The house photograph is not a thing to take: nothing about the album offers it, and nothing of its own is under it.
	var stray: int = 0
	for node: Node in clearing.find_children("*", "Collectible", true, false):
		if (node as Collectible).item_id == "photo_house":
			stray += 1
	_expect(stray == 0, "no pickup of the house exists in the camp")

	# Sophia's photograph: Juliana asleep, and the writing on its back says where she went; nothing is said about it aloud.
	var sophia_visual: Node3D = sophia.get_node("Visual")
	var back: ReadableSpot = sophia_visual.get_node("BackNote") as ReadableSpot
	var words: String = tr(back.text_key)
	_expect(words.contains("signal tower") and words.contains("house") and words.contains("Five minutes"), "the back says she went to the signal tower to see the house's light (%s)" % words)
	_expect(not words.to_lower().contains("leave") and sophia_visual.get_node_or_null("FrontDetail") == null, "and nothing else is on it: no leaving, no detail to examine on the front")

	# The memory: only reading the back of the photograph begins it, once.
	var memory: FigDepartureMemory = clearing.get_node("DepartureMemory") as FigDepartureMemory
	var beats: Array[StringName] = []
	memory.audio_event.connect(func(event: StringName) -> void: beats.append(event))
	var finished: Array[bool] = [false]
	memory.finished.connect(func() -> void: finished[0] = true)
	_expect(not memory.done, "the memory has not played")
	var seen: Array[String] = []
	player.inspect_controller.inspect_closed.emit("photo_evening")
	await get_tree().create_timer(0.3).timeout
	_expect(not memory.running and not memory.done, "another photograph's back starts nothing")
	sophia.interact(player)
	await get_tree().create_timer(1.5).timeout
	_expect(not memory.running and not memory.done, "while the photograph is still in her hands nothing has begun")
	player.inspect_controller.close(false)
	var waited: float = 0.0
	while not finished[0] and waited < 30.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if CaptionManager.panel.visible and not seen.has(CaptionManager.label.text):
			seen.append(CaptionManager.label.text)
	_expect(finished[0] and memory.done and not memory.running, "putting the photograph away begins and ends the memory at once")
	_expect(beats == [&"departure_begins", &"sophia_leaves"], "with its two audio markers (%s)" % str(beats))
	await get_tree().create_timer(0.7).timeout
	if CaptionManager.panel.visible and not seen.has(CaptionManager.label.text):
		seen.append(CaptionManager.label.text)
	_expect(seen.size() == 1 and seen[0].contains("go after her") and seen[0].contains("tower"), "and Juliana says, whether or not the back was read, that Sophia went to the tower and she must follow (%s)" % str(seen))
	_expect(tr("CAPTION_JULIANA_FOLLOW_SOPHIA") != "CAPTION_JULIANA_FOLLOW_SOPHIA", "in English")
	_expect(bool(SaveManager.get_state_value(&"puzzles", &"fig_departure_done", false)), "and it is saved as played")
	beats.clear()
	player.inspect_controller.inspect_closed.emit("photo_sophia")
	await get_tree().create_timer(1.0).timeout
	_expect(beats.is_empty() and not memory.running, "reading it again plays nothing")
	player.inspect_controller.close(false)
	player.inventory_ui_controller.close()

	# The album's fixed photographs (the four memories and the house) can each be taken up, turned over and read, without leaving the album, and they cannot be removed or put in a slot.
	player.inspect_controller.close(false)
	player.inventory_ui_controller.close()
	evening.interact(player)
	player.inspect_controller.close(false)
	player.inventory_ui_controller.close()
	await get_tree().create_timer(0.3).timeout
	album.interact(player)
	_expect(view.is_open(), "the album opens")
	var back_en: Array[String] = []
	var ctl: Node = player.inspect_controller
	for i: int in 5:
		view.inspect_fixed(i)
		await get_tree().create_timer(1.2).timeout
		_expect(view.is_inspecting() and not view.is_inspected_flipped() and ctl.state == ctl.InspectState.VIEWING and ctl.current_inspect_id == "album_photo_%d" % i, "fixed photograph %d is taken up in 3D, front first" % i)
		_expect(not view._root.visible and view.is_open() and not album.get_fixed_photo(i).visible and album.get_fixed_photo((i + 1) % 5).visible, "the album's screen steps aside, still open, and that photograph is off the album on the table (the others stay)")
		var turned: int = ctl.current_visual_copy.get_child_count()
		view.flip_inspected()
		await get_tree().create_timer(1.2).timeout
		var words_en: String = view.inspected_back_text()
		back_en.append(words_en)
		_expect(view.is_inspected_flipped() and words_en.length() > 20, "and turned over (%s)" % words_en.left(40))
		var spot: Node = ctl.readables.get_offered_spot() if ctl.readables != null else null
		_expect(spot != null and spot.text_key == view._back_key(i), "its handwriting can be read off the back")
		ctl._on_close_button_pressed()
		await get_tree().create_timer(1.2).timeout
		_expect(not view.is_inspecting() and view.is_open() and view._root.visible and album.get_fixed_photo(i).visible and ctl.state == ctl.InspectState.CLOSED, "Esc leaves the album open again")
		_expect(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and player.modal_ui_open, "and the mouse is there, the album still modal")
	_expect(back_en[0].contains("puddles") and back_en[1].contains("Lucas") and back_en[2].contains("coffee") and back_en[3].contains("camera") and back_en[4].contains("light"), "each back is the right one in English")
	GameSettings.set_text_locale("pt_BR", false)
	var all_pt: bool = true
	for i: int in 5:
		all_pt = all_pt and view.inspected_back_text() == "" and tr(view._back_key(i)) != back_en[i] and not tr(view._back_key(i)).begins_with("ALBUM_BACK")
	_expect(all_pt, "and in Brazilian Portuguese")
	GameSettings.set_text_locale("en", false)
	_expect(not view.can_drop_on_tray({"item_id": "photo_memory", "from_slot": -1}) and album.arrangement == ["", "", ""], "the fixed photographs cannot be taken out, and the three spaces are untouched")
	_expect(not CaptionManager.panel.visible, "nothing was said or captioned over any of it")
	# The three missing spaces still work.
	_expect(view.drop_on_slot(0, {"item_id": "photo_evening", "from_slot": -1}) and album.arrangement[0] == "photo_evening", "a story photograph still goes in a space")
	_expect(view.drop_on_tray({"item_id": "photo_evening", "from_slot": 0}) and album.arrangement[0] == "", "and comes back out")
	# Inspecting the story photographs from the hands says nothing either.
	view.close()
	(clearing.get_node("CampDread") as CampDread).stop()
	var evening_slot: Dictionary = {}
	for entry: Dictionary in player.inventory_controller.get_slots():
		if str(entry.get("id", "")) == "photo_evening":
			evening_slot = entry
	player._on_inventory_inspect_requested(evening_slot)
	await get_tree().create_timer(4.0).timeout
	_expect(not CaptionManager.panel.visible, "looking at the evening photograph is silent")
	player.inspect_controller.close(false)
	player.inventory_ui_controller.close()


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
		return
	test_failed = true
	push_error("FAIL - " + message)
	print("FAIL - ", message)
