extends Node

## The fig tree clearing after the impossible walk (`AlteredClearing`, flag `puzzles/fig_loop_done`), in the real dream intro: on the first visit nothing is changed; it changes in one call while the player is out on the loop trail (before the camp is in view), taking
## Sophia's tent (and its boots and collision), her bedroll (and its interaction), the jacket on the clothesline and her cup, leaving Juliana's tent, pack, bedroll, the fire, Tables A and B, the thermos and lockbox and the finale's furniture; the album's fixed photographs switch
## to their altered versions (three of four; the house and the collectible photographs never); a game loaded after the loop starts in the altered state; nothing is taken or added twice; a game whose tower came first never changes.
## Run it as a scene; it quits by itself with a non-zero exit code on failure.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_altered_clearing_smoke"

var test_failed: bool = false
var level: Node = null
var player: CharacterBody3D = null
var clearing: FigClearingSequence = null
var altered: AlteredClearing = null
var props: FigClearingProps = null


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	await _run()
	SaveManager.delete_slot(1)
	print("ALTERED_CLEARING_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _load(flags: Dictionary) -> void:
	if level != null:
		level.queue_free()
		await get_tree().process_frame
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "altered_clearing_start", "SAVE_LOCATION_DREAM_INTRO")
	for key: StringName in flags:
		SaveManager.set_state_value(&"puzzles", key, flags[key])
	level = (load(DREAM_INTRO) as PackedScene).instantiate()
	add_child(level)
	for i: int in 6:
		await get_tree().physics_frame
	player = level.get_node("Player")
	var intro: Node = level.get_node_or_null("DreamIntroController")
	if intro != null:
		intro.call("skip_opening")
	player.movement_controller.end_cutscene_camera_control()
	player.set("cutscene_frozen", false)
	clearing = level.find_child("FigClearing", true, false) as FigClearingSequence
	props = clearing.dressing
	altered = props.get_node("AlteredClearing") as AlteredClearing
	await get_tree().create_timer(1.0).timeout


func _far() -> void:
	player.global_position = Vector3(40.0, 5.0, -40.0)
	player.velocity = Vector3.ZERO
	await get_tree().physics_frame


func _scenery(node_name: String) -> Node3D:
	return clearing.get_node_or_null("Scenery/" + node_name) as Node3D


func _tent_collision_disabled(tent: Node3D) -> bool:
	for shape: Node in tent.find_children("*", "CollisionShape3D", true, false):
		if not (shape as CollisionShape3D).disabled:
			return false
	return true


## True when the clearing is as the first visit has it (every one of Sophia's things in place).
func _is_first_visit() -> bool:
	var tent2: Node3D = _scenery("Tent2")
	var sophia: Node3D = props.sleeping_area.get_node("Sophia") as Node3D
	return tent2.visible and not _tent_collision_disabled(tent2) and sophia.visible and props.jacket != null and props.jacket.visible and props.cup != null and props.cup.visible and not clearing.album.altered


## True when everything of Sophia's is gone and everything else is where it was.
func _is_altered_state() -> bool:
	var tent2: Node3D = _scenery("Tent2")
	var tent1: Node3D = _scenery("Tent")
	var sophia: Node3D = props.sleeping_area.get_node("Sophia") as Node3D
	var juliana: Node3D = props.sleeping_area.get_node("Juliana") as Node3D
	return (
		not tent2.visible and _tent_collision_disabled(tent2) and tent1.visible and not _tent_collision_disabled(tent1)
		and not sophia.visible and juliana.visible
		and props.jacket == null and props.cup == null
		and clearing.album.altered
	)


func _run() -> void:
	# 1. The first visit (Photo 2 put away, the loop not yet made): nothing is changed.
	await _load({&"fig_departure_done": true})
	_expect(not altered.is_applied and _is_first_visit(), "on the first visit Sophia's tent, bedroll, jacket and cup are all there and the album shows its original photographs")
	var tent2: Node3D = _scenery("Tent2")
	_expect(tent2 != null and tent2.find_children("*", "MeshInstance3D", true, false).size() > 0, "Sophia's tent is the second tent, the one that carries the boots")
	var life: CampLife = props.get_node("CampLife") as CampLife
	_expect(props.sleeping_area.get_node("Sophia").find_children("*", "CampInteractable", true, false).is_empty() and props.sleeping_area.get_node("Juliana").find_children("*", "CampInteractable", true, false).is_empty(), "neither bedroll offers a look (they are scenery)")
	var first_album: PhotoAlbum = clearing.album
	_expect(props.thermos != null and props.lockbox != null and props.seats[0].visible and props.seats[2].visible and is_equal_approx(clearing.fire.baseline, 1.0), "on the first visit the lockbox, the thermos, all three logs and the fire's full strength are there")
	_expect(first_album.note_key(0) == "ALBUM_NOTE_MEMORY_1" and first_album.note_key(3) == "ALBUM_NOTE_MEMORY_4" and first_album.back_key(2) == "ALBUM_BACK_MEMORY_3" and first_album.view._note_keys[2] == "ALBUM_NOTE_MEMORY_3", "on the first visit the captions and the handwriting are the original ones")
	var clothesline: Node = props.get_node("Clothesline")
	var rope_count: int = clothesline.find_children("Rope*", "MeshInstance3D", false, false).size()
	_expect(clothesline.get_node_or_null("Jacket") != null and rope_count == FigClearingProps.ROPE_SEGMENTS, "the clothesline holds the jacket on its rope (%d rope pieces)" % rope_count)
	_expect(clearing.album.altered == false and clearing.album.fixed_texture(0) == clearing.album.memory_textures[0] and clearing.album.fixed_texture(3) == clearing.album.memory_textures[3], "the album's fixed photographs are the originals")

	# 2. The camp is altered while the player is out on the loop trail (the trail's trigger is milestone M2: here it is called directly). It changes in that one call, before anything else can be rendered.
	await _far()
	altered.alter_now()
	_expect(not (clearing.get_node_or_null("Scenery/Tent2") as Node3D).visible and clearing.album.altered, "Sophia's tent and the album's photographs are changed in the same call (nobody can watch them go)")
	_expect(altered.is_applied and bool(SaveManager.get_state_value(&"puzzles", &"fig_camp_altered", false)), "the clearing is in its altered state and that is saved")
	SaveManager.set_state_value(&"puzzles", &"fig_loop_done", true)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(_is_altered_state(), "everything of Sophia's is gone and Juliana's tent and bedroll are where they were")
	_expect(not _shown(clothesline.get_node_or_null("Jacket")) and clothesline.find_children("Rope*", "MeshInstance3D", false, false).size() == rope_count and props.trees.size() == 2, "the clothesline is empty: its rope and its two trees stay")
	_expect(props.find_children("Cup", "", false, false).all(func(cup: Node) -> bool: return not _shown(cup)), "the cup is gone from the clearing")
	_expect(props.sleeping_area.get_node("Sophia").get_child_count() == 0 or props.sleeping_area.get_node("Sophia").find_children("*", "CampInteractable", true, false).is_empty(), "Sophia's bedroll offers nothing")

	# 3. What must stay: the camp, the tables, the fire, the logs, the finale's seat and the album.
	_expect(props.thermos == null and props.lockbox == null and props.log_table.find_children("JSLockbox", "", true, false).all(func(n: Node) -> bool: return not _shown(n)) and props.log_table.find_children("Thermos", "", true, false).all(func(n: Node) -> bool: return not _shown(n)), "the thermos and the J & S lockbox are gone from Table B (put away: hidden, not solid, not processed)")
	_expect(props.seats.size() == 3 and props.seats[1].visible and not props.seats[0].visible and not props.seats[2].visible and props.log_table != null and props.log_table.visible and props.log_bench != null and props.log_bench.visible, "two of the three logs are gone (the one she sits on stays); Table B and its bench stay")
	var gone_solid: int = 0
	for index: int in [0, 2]:
		for shape: Node in props.seats[index].find_children("*", "CollisionShape3D", true, false):
			if not (shape as CollisionShape3D).disabled:
				gone_solid += 1
	_expect(gone_solid == 0 and not (props.seats[1].find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D).disabled, "the removed logs are not solid, the kept one is")
	_expect(is_equal_approx(clearing.fire.baseline, AlteredClearing.FIRE_BASELINE) and clearing.fire.is_lit, "the altered fire burns at %.2f of its strength and is lit" % clearing.fire.baseline)
	_expect(clearing.empty_seat != null and clearing.fire != null and clearing.recorder != null and clearing.album != null, "the finale's empty seat, the fire, the recorder and the album stay")
	_expect(life.pile != null and life.pile_interactable != null and life.pile_interactable.can_interact(player), "the woodpile can still be tended")
	_expect(_scenery("CampTable") != null and _scenery("EnamelCup") != null and _scenery("Campfire") != null, "Table A with its cup and the campfire stay")
	_expect(props.lantern != null and props.lantern_light != null and props.lantern_light.visible, "the lantern on Table A still burns")
	_expect(not props.sleeping_area.get_node("Juliana").find_children("*", "MeshInstance3D", true, false).is_empty(), "Juliana's bedroll still has its mat, bag and her things")
	var wake: Vector3 = FigClearingProps.wake_spot()
	_expect(wake.length() > 0.5, "the wake-up spot (Juliana's bedroll) is still defined")

	# 4. The album: three of the four fixed photographs are altered, the second and the house are not; nothing about the collectibles changes.
	var album: PhotoAlbum = clearing.album
	_expect(album.fixed_texture(0) == album.altered_memory_textures[0] and album.fixed_texture(0) != album.memory_textures[0], "the rainy street is the altered one")
	_expect(album.fixed_texture(1) == album.memory_textures[1], "Lucas and the bicycle are unchanged")
	_expect(album.fixed_texture(2) == album.altered_memory_textures[2] and album.fixed_texture(3) == album.altered_memory_textures[3], "the station and the bakery cat are the altered ones")
	_expect(album.fixed_texture(4) == album.house_texture and album.altered_house_texture == null, "the house photograph is not replaced")
	_expect(album.memory_note_keys.size() == 4 and album.memory_back_keys.size() == 4 and album.house_back_key == "ALBUM_BACK_HOUSE", "the original keys are kept")
	_expect(album.note_key(0) == "ALBUM_NOTE_MEMORY_1_ALT" and album.note_key(1) == "ALBUM_NOTE_MEMORY_2" and album.note_key(2) == "ALBUM_NOTE_MEMORY_3_ALT" and album.note_key(3) == "ALBUM_NOTE_MEMORY_4_ALT", "the three changed photographs have their altered captions (Lucas keeps his)")
	_expect(album.back_key(0) == "ALBUM_BACK_MEMORY_1_ALT" and album.back_key(1) == "ALBUM_BACK_MEMORY_2" and album.back_key(2) == "ALBUM_BACK_MEMORY_3_ALT" and album.back_key(3) == "ALBUM_BACK_MEMORY_4_ALT" and album.back_key(4) == "ALBUM_BACK_HOUSE", "and their altered handwriting (the house keeps its own)")
	for index: int in [0, 2, 3]:
		_expect(tr(album.note_key(index)) != album.note_key(index) and tr(album.back_key(index)) != album.back_key(index) and tr(album.back_key(index)) != tr(album.memory_back_keys[index]), "the altered text %d is translated and differs from the original" % index)
	_expect(album.view._note_keys[0] == "ALBUM_NOTE_MEMORY_1_ALT" and album.view._note_labels[0].text == tr("ALBUM_NOTE_MEMORY_1_ALT"), "the open album's caption label shows it")
	_expect(album.view._title_key(2) == "ALBUM_NOTE_MEMORY_3_ALT" and album.view._back_key(3) == "ALBUM_BACK_MEMORY_4_ALT", "and so do the close-up's title and back")
	_expect(album.get_photo_ids().size() == 3 and album.slots.size() == 3, "the album still has its three spaces and its three story photographs")
	var picture: TextureRect = album.view._fixed_pictures[0] as TextureRect
	_expect(picture != null and picture.texture == album.altered_memory_textures[0], "the open album's picture of it is the altered one")
	var material: StandardMaterial3D = album._print_materials[2] as StandardMaterial3D
	_expect(material.albedo_texture == album.altered_memory_textures[2], "and so is the print on the table")
	for index: int in [0, 2, 3]:
		_expect(album.altered_memory_textures[index].get_size() == album.memory_textures[index].get_size(), "the altered photograph %d is the original's size" % index)

	# 5. Nothing twice: a second apply, a long wait.
	var children_before: int = props.get_child_count()
	var nodes_before: int = clearing.get_child_count()
	altered.apply()
	altered.apply()
	await get_tree().create_timer(0.5).timeout
	_expect(props.get_child_count() == children_before and clearing.get_child_count() == nodes_before and _is_altered_state(), "applying it again changes nothing and adds nothing")
	_expect(altered.painted > 0, "the ground where the tent and the bedroll stood was painted (%d cells)" % altered.painted)
	_expect(bool(SaveManager.get_state_value(&"puzzles", &"fig_loop_done", false)), "the flag is saved")

	# 6. Asking again changes nothing.
	altered.alter_now()
	_expect(_is_altered_state(), "a second request changes nothing")

	# 7. A game loaded after the loop starts in the altered state.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true})
	await get_tree().create_timer(1.5).timeout
	_expect(altered.is_applied and _is_altered_state(), "a game saved after the loop loads with Sophia taken out of the camp and the album altered")
	_expect(props.find_children("Cup", "", false, false).all(func(cup: Node) -> bool: return not _shown(cup)) and not _shown(props.get_node("Clothesline").get_node_or_null("Jacket")), "and no cup and no jacket (none doubled, none restored)")
	_expect(clearing.album.view._fixed_pictures[3].texture == clearing.album.altered_memory_textures[3], "and the album's pictures are the altered ones from the start")
	_expect(clearing.album.note_key(3) == "ALBUM_NOTE_MEMORY_4_ALT" and clearing.album.back_key(0) == "ALBUM_BACK_MEMORY_1_ALT" and clearing.album.view._note_keys[3] == "ALBUM_NOTE_MEMORY_4_ALT", "and so are their texts (a reload keeps them)")
	_expect(altered.painted > 0, "and the bare ground is there")

	# 7b. Table A in its three states. B (this game, after the loop, before the tower): no album, the recorder (its own tape), the page where the album stood.
	var album_node: Node3D = clearing.album
	var recorder_node: Node3D = clearing.recorder
	_expect(not album_node.visible and recorder_node.visible and album_node.process_mode == Node.PROCESS_MODE_DISABLED and altered.note != null and altered.note.is_inside_tree(), "B: after the loop, before the tower, the album is gone from Table A (the recorder stays, with its own tape) and a page lies where the album stood")
	var ela_visual: Node3D = altered.note.get_node("Visual") as Node3D
	_expect(str(ela_visual.get_meta(&"inspect_mode", "")) == "read" and str(ela_visual.get_meta(&"readable_text", "")) == "READABLE_ELA_NOTE" and tr("READABLE_ELA_NOTE").count("SHE'S GONE.") >= 30 and tr("READABLE_ELA_NOTE").replace("SHE'S GONE.", "").replace(" ", "").replace("
", "").is_empty() and altered.note.inspect_name == "ITEM_ELA_NOTE_NAME", "the page is read like every other document: the inspect view's reading (the red title, the centred text) of the same phrase repeated (%d times)" % tr("READABLE_ELA_NOTE").count("SHE'S GONE."))
	# The reading follows the language: the same page in Brazilian Portuguese says ELA SUMIU., in English SHE'S GONE. (the title too).
	var saved_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_expect(tr("READABLE_ELA_NOTE").count("ELA SUMIU.") >= 30 and tr("READABLE_ELA_NOTE").find("GONE") < 0 and tr("ITEM_ELA_NOTE_NAME") != "A page", "pt-BR: the reading says ELA SUMIU. and its title is in Portuguese (%s)" % tr("ITEM_ELA_NOTE_NAME"))
	TranslationServer.set_locale("en")
	_expect(tr("READABLE_ELA_NOTE").count("SHE'S GONE.") >= 30 and tr("READABLE_ELA_NOTE").find("SUMIU") < 0 and tr("ITEM_ELA_NOTE_NAME") == "A page", "en: the reading says SHE'S GONE. and its title is in English")
	TranslationServer.set_locale(saved_locale)
	_expect(altered.note.line_count >= 18 and altered.note.get_node("Visual").find_children("Line*", "Label3D", false, false).size() == altered.note.line_count, "the page is written over, line after line (%d lines)" % altered.note.line_count)
	var phrase_only: bool = true
	for label: Node in altered.note.get_node("Visual").find_children("Line*", "Label3D", false, false):
		var words: String = (label as Label3D).text.replace("ELA SUMIU.", "").strip_edges()
		phrase_only = phrase_only and words.is_empty() and (label as Label3D).text.begins_with("ELA SUMIU.")
	_expect(phrase_only, "and the whole of it is the one phrase, repeated: nothing else is written on it")
	_expect(clearing.get_node("Scenery/CampTable").visible and album_node.get_parent().get_node_or_null("ElaNote") == altered.note and altered.note.can_interact(player), "Table A stays, and the page can be looked at (the eye)")
	_expect(not bool(SaveManager.get_state_value(&"puzzles", &"fig_ela_note_read", false)), "Juliana has not spoken of it yet")
	altered._on_inspect_closed("ela_note")
	_expect(bool(SaveManager.get_state_value(&"puzzles", &"fig_ela_note_read", false)) and tr("CAPTION_JULIANA_ELA_NOTE") != "CAPTION_JULIANA_ELA_NOTE", "closing the page the first time has her say her line (saved once; translated: '%s')" % tr("CAPTION_JULIANA_ELA_NOTE"))
	# C: the tower has been played and she wakes at the camp (the table is put back under the black).
	SaveManager.set_state_value(&"puzzles", &"fig_tower_cinematic_done", true)
	altered.restore_table_a()
	await get_tree().process_frame
	_expect(album_node.visible and recorder_node.visible and album_node.process_mode != Node.PROCESS_MODE_DISABLED and altered.note == null and album_node.get_parent().get_node_or_null("ElaNote") == null, "C: after the tower the album and the recorder are back on Table A and the page is gone")
	_expect(clearing.album.altered and clearing.album.note_key(2) == "ALBUM_NOTE_MEMORY_3_ALT", "with the altered photographs and their writing, when the album is there again")
	SaveManager.set_state_value(&"puzzles", &"fig_tower_cinematic_done", false)

	# 7c. A game saved between the bend and the walk's end (the camp altered, the loop not done) loads the altered camp; a game saved after the tower loads the table as it was.
	await _load({&"fig_departure_done": true, &"fig_camp_altered": true})
	await get_tree().create_timer(1.5).timeout
	_expect(altered.is_applied and not clearing.album.visible and altered.note != null and clearing.fire.baseline < 1.0, "a game saved in the bend loads the altered camp (and the page), the loop not yet done")
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"fig_tower_cinematic_done": true})
	await get_tree().create_timer(1.5).timeout
	_expect(not altered.is_applied and _is_first_visit() and clearing.album.visible and clearing.recorder.visible and altered.note == null and bool(SaveManager.get_state_value(&"puzzles", &"fig_tower_wake_done", false)), "a game saved after the tower (its wake-up finished on load) has the camp as it was: Table A with the album and the recorder")

	# 8. The tower first (the cinematic played before the loop): never altered, even with the loop never made.
	await _load({&"fig_departure_done": true, &"fig_tower_cinematic_done": true})
	await get_tree().create_timer(1.5).timeout
	_expect(not altered.is_applied and _is_first_visit(), "a game whose tower came first keeps Sophia's things")

	# 9. Before Photo 2 nothing happens either.
	await _load({})
	await get_tree().create_timer(1.0).timeout
	_expect(not altered.is_applied and _is_first_visit(), "a new game has the original camp")

	# 10. The album is still solvable in the altered state (completion and the ficha are the album's own, untouched): a full arrangement is judged as before.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true})
	var solved: Array[bool] = [false]
	var judged: PhotoAlbum = clearing.album
	judged.completed.connect(func() -> void: solved[0] = true)
	for i: int in judged.slots.size():
		judged.place_from_hand(i, judged.slots[i].correct_item_id)
	_expect(solved[0] and judged.locked, "the three story photographs placed in order still complete the album in the altered state")

	# 11. The tower's wake-up gives the camp back as it was (under the black): Sophia's things, the logs, the fire, the album's photographs, Table A and the ground.
	await _load({&"fig_departure_done": true})
	var tent_ground: Vector3 = _scenery("Tent2").global_position
	var terrain: Terrain3D = level.find_child("Terrain3D", true, false) as Terrain3D
	var ground_before: int = terrain.data.get_control(tent_ground)
	await _far()
	altered.alter_now()
	await get_tree().create_timer(0.8).timeout
	_expect(terrain.data.get_control(tent_ground) != ground_before and _is_altered_state(), "the camp is altered and the ground under Sophia's tent is bare")
	SaveManager.set_state_value(&"puzzles", &"fig_loop_done", true)
	SaveManager.set_state_value(&"puzzles", &"fig_tower_cinematic_done", true)
	SaveManager.set_state_value(&"puzzles", &"fig_tower_wake_done", true)
	altered.revert()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_expect(not altered.is_applied and _is_first_visit(), "after the wake-up Sophia's tent (solid), bedroll, jacket and cup are back and the album's photographs are the originals")
	_expect(props.thermos != null and _shown(props.thermos) and props.lockbox != null and _shown(props.lockbox) and props.seats[0].visible and props.seats[2].visible, "the thermos, the lockbox and the three logs are back")
	var solid_logs: int = 0
	for index: int in [0, 2]:
		for shape: Node in props.seats[index].find_children("*", "CollisionShape3D", true, false):
			if not (shape as CollisionShape3D).disabled:
				solid_logs += 1
	_expect(solid_logs > 0 and is_equal_approx(clearing.fire.baseline, 1.0) and is_equal_approx(props.lantern_level, 1.0), "the logs are solid again, the fire and the lantern are at full strength")
	_expect(clearing.album.visible and clearing.recorder.visible and altered.note == null, "Table A has the album and the recorder, and no page")
	_expect(terrain.data.get_control(tent_ground) == ground_before, "the ground under the tent is as it was")
	_expect(clearing.album.note_key(0) == "ALBUM_NOTE_MEMORY_1" and clearing.album.back_key(2) == "ALBUM_BACK_MEMORY_3" and clearing.album.fixed_texture(0) == clearing.album.memory_textures[0], "the album's captions, handwriting and prints are the originals")
	altered.revert()
	_expect(not altered.is_applied and _is_first_visit(), "a second revert changes nothing")
	# A game saved after the wake-up loads the original camp, and the finale's album is the original one.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"fig_camp_altered": true, &"fig_tower_cinematic_done": true, &"fig_tower_wake_done": true})
	await get_tree().create_timer(1.5).timeout
	_expect(not altered.is_applied and _is_first_visit() and not clearing.album.altered, "a game saved after the wake-up loads the original camp and album")
	var final_album: PhotoAlbum = clearing.album
	var finished: Array[bool] = [false]
	final_album.completed.connect(func() -> void: finished[0] = true)
	for i: int in final_album.slots.size():
		final_album.place_from_hand(i, final_album.slots[i].correct_item_id)
	_expect(finished[0] and final_album.locked, "and its album still completes (the finale and the Ficha follow as before)")


## Whether a node is there for the player: shown and processed (a thing put away is hidden and its processing disabled).
func _shown(node: Node) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	return (node as Node3D).visible and node.process_mode != Node.PROCESS_MODE_DISABLED


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
		return
	test_failed = true
	push_error("FAIL - " + message)
	print("FAIL - ", message)
