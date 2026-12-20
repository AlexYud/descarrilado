extends Node

## The demo's end, from the wagon's nightmare to Juliana's bedroom in her real house in the real town (`chapter_01_town.tscn`, `Chapter01Town`).
## One process, in order (the town's scene is first loaded by the finale itself, so its load is measured cold):
##   1. The real dream intro from the dark wagon (`DreamFinale.start_in_wagon`) to the corridor door, the scare and the black. The town's scene
##      is loaded on the loader's threads from the wagon on and is ready long before the black. Every frame from the black on is read back as it
##      is drawn: nothing but black through the riser's cut (no title), its tail (heard to the end of its fade) and the silence, the hand-over at
##      8.1 s on the riser's clock (never before the tail is over, no menu), the town's first frame (black: the town is its static bake, built
##      as the scene comes in, so the awakening's own black comes at once; a town built over frames, `Chapter01Town.build_town_at_runtime`,
##      shows the scene's own cover while it is built) and the awakening's black seconds. Load time, memory (the dream and the town's scene
##      together) and the hitches are printed as measured.
##   2. The awakening there: once, on its own timeline (the eyes open 6 s in, the hand-over 16.5 s in); the title card 1 s after the hand-over,
##      over her seated view, there at once, held 3.2 s and faded out in 1 s, the input held all through it (mouse, movement, inventory, map,
##      torch, interaction); then the demo's last save: the town's scene, the bedroom's checkpoint, "Juliana's House" / "Casa da Juliana", her
##      seated pose; the demo marked complete, the call still made, the forest's story over. (The scene change to the main menu is left off
##      here: it also writes the player's settings file.)
##   3. Continue, as the menu does it: the town again, seated on the edge of the bed at once (no dream, no waking, no title), the look hers, no
##      saving while seated; there the world is checked (the static bake of the generator and its seed, nothing of it CSG, the same houses as the
##      overlook's vista within 1 cm, one house at the generator's spot and yaw, its footprint cut out of the ground and nothing missing round it,
##      the window clear, the door not usable); the house's shell is the occluder (exactly its walls, floor and ceiling, the window and the
##      doorway open in it), and each of the bedroom's 16 views (the seat and the standing spot, every 45 degrees) is drawn with and without the
##      occlusion culling: the same picture (the window too, and the town is what it shows), fewer draw calls (printed, with the render times and
##      the street's); a movement key stands her up, the door gives no prompt, saving comes back; a manual save there comes back to that spot (no
##      waking).
##   4. An old save in the dream (an overlook snapshot, as the finale used to leave it) still loads in the dream, at its own spot, its payphone
##      still to be used.
## Occlusion culling is the town's alone: off in the dream before it, on from the town's first frame, off again whenever the town has gone.
## Run it as a scene, with a renderer; it quits by itself with a non-zero exit code on failure. English is pinned; its saves are its own and
## are deleted at the end.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_dream_to_bedroom_smoke"
const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TOWN: String = "res://scenes/levels/chapter_01_town.tscn"
const HOUSE: String = "res://scenes/levels/chapter_01_juliana_house.tscn"
const TOWN_VISTA: String = "res://scenes/environment/town_vista.scn"
const TOWN_BAKE: String = "res://scenes/environment/town_playable.scn"
## A frame counts as black when no sampled pixel is brighter than this (0 to 1, the brightest channel).
const BLACK_MAX: float = 0.02
## Two pictures of one view are the same when no channel of any pixel differs by more than the screen filter's grain between two frames of
## it (measured each time, up to 5 here) plus this (0 to 255).
const SAME_PICTURE_SLACK: int = 6
## The window is well in view when its glass is at least this much of the picture's width.
const WINDOW_IN_VIEW: float = 0.08
## The bedroom's draw-call target.
const BEDROOM_DRAW_CALLS: int = 150
const SAMPLE_COLUMNS: int = 32
const SAMPLE_ROWS: int = 18

var test_failed: bool = false

# Frame by frame as drawn (`RenderingServer.frame_post_draw`).
var _recording: bool = false
var _drawn: Array[Dictionary] = []
var _last_drawn_usec: int = 0

# The memory, sampled every frame by phase: phase -> Vector2(static MiB, video MiB) at its peak.
var _memory_phase: String = ""
var _memory_peaks: Dictionary = {}

# The town's scene as it comes in (`SceneTree.node_added`).
var _level: Chapter01Town = null
var _level_added_usec: int = 0
var _level_added_frame: int = -1
# Its `town_built` (connected as it comes in: with the bake it comes within the scene's `_ready`).
var _town_built_usec: int = 0
var _town_built_frame: int = -1
var _title_cards_added: int = 0
var _title_card_added_usec: int = 0


func _ready() -> void:
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	for slot: int in [1, 2]:
		SaveManager.delete_slot(slot)
	GameSettings.set_text_locale("en", false)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	RenderingServer.frame_post_draw.connect(_on_frame_drawn)
	get_tree().node_added.connect(_on_node_added)
	# (The root is still setting up its children on this frame.)
	await get_tree().process_frame

	await _check_handover()
	await _check_ending()
	await _check_continue()
	await _check_old_save()

	_memory_phase = ""
	Engine.time_scale = 1.0
	for action: StringName in [&"up", &"down", &"left", &"right", &"interact", &"flashlight"]:
		Input.action_release(action)
	SceneTransition.cancel_transition()
	SaveManager.suspend_session(false)
	for slot: int in [1, 2]:
		SaveManager.delete_slot(slot)
	_remove_save_directory()
	print("DREAM_TO_BEDROOM_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


# ============================================================
# 1. THE WAGON'S END, INTO THE TOWN
# ============================================================

func _check_handover() -> void:
	print("-- the wagon's end, into the town")
	SaveManager.create_new_game(1, DREAM_INTRO, "handover_start", "SAVE_LOCATION_DREAM_INTRO")
	# (As in the game: the call at the payphone is made before the finale.)
	SaveManager.set_state_value(&"puzzles", &"orelhao_call_done", true)
	_expect(not ResourceLoader.has_cached(TOWN) and not ResourceLoader.has_cached(HOUSE), "nothing of the town's scene is loaded before the wagon (its load is measured cold)")
	var dream: Node = (load(DREAM_INTRO) as PackedScene).instantiate()
	get_tree().root.add_child(dream)
	get_tree().current_scene = dream
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _seconds(0.5)
	var finale: DreamFinale = dream.get_node("Finale") as DreamFinale
	_expect(finale.next_scene_path == TOWN and finale.change_scene_at_end, "the finale goes on in the town's scene")
	_expect(not get_viewport().use_occlusion_culling and not bool(ProjectSettings.get_setting("rendering/occlusion_culling/use_occlusion_culling")), "the dream (the overlook, the tower, the forest) draws without occlusion culling; the project setting is off")

	_memory_phase = "dream"
	finale.start_in_wagon()
	_expect(finale.next_scene_requested_msec > 0, "the wagon asks for the town's scene at once, on the loader's threads")
	var asked_usec: int = Time.get_ticks_usec()
	Engine.time_scale = 3.0
	await _until(func() -> bool: return finale.stage == DreamFinale.Stage.APPROACH, "the wagon", 10.0)
	Input.action_press(&"up")
	await _until(func() -> bool: return finale.stage == DreamFinale.Stage.CUTSCENE, "the cutscene near the girl", 60.0)
	Input.action_release(&"up")
	await _until(func() -> bool: return finale.stage == DreamFinale.Stage.LEAVING, "the controls back after the cutscene", 60.0)
	_expect(finale.is_next_scene_ready(), "the town's scene is loaded by the time the walk to the door begins")
	var load_seconds: float = (finale.next_scene_ready_msec - finale.next_scene_requested_msec) / 1000.0
	print("measured - the town's scene (and the house's) loaded on the loader's threads in %.2f s, from the wagon on" % load_seconds)
	_memory_phase = "dream + town's scene"
	# The rest in real time.
	Engine.time_scale = 1.0
	Input.action_press(&"up")
	await _until(func() -> bool: return finale.stage == DreamFinale.Stage.DOOR, "the scene at the corridor door", 40.0)
	Input.action_release(&"up")
	var door_scene: FinaleDoorScene = finale._door_scene
	await _until(func() -> bool: return finale.stage == DreamFinale.Stage.GRABBED, "the hands", 20.0)
	var black_clock: float = door_scene.scare_clock()
	_expect(finale._black_rect != null and finale._black_rect.modulate.a > 0.99, "black at %.2f s into the riser" % black_clock)

	# From here every frame is read back as it is drawn, through to the awakening's eyes opening.
	_drawn.clear()
	_recording = true
	var tail_clock: Array[float] = [-1.0]
	var finished_usec: Array[int] = [0]
	finale.finished.connect(func() -> void: finished_usec[0] = Time.get_ticks_usec())
	var last_clock: float = black_clock
	var last_clock_usec: int = Time.get_ticks_usec()
	var riser: AudioStreamPlayer = door_scene.get_node_or_null("EndingRiser") as AudioStreamPlayer
	var cut_clock: float = -1.0
	var menu_seen: bool = false
	while _level == null:
		if is_instance_valid(door_scene) and finished_usec[0] == 0:
			var clock: float = door_scene.scare_clock()
			last_clock = clock
			last_clock_usec = Time.get_ticks_usec()
			if cut_clock < 0.0 and clock >= EndingRiserSound.CUT_AT:
				cut_clock = clock
			if tail_clock[0] < 0.0 and (riser == null or not is_instance_valid(riser)):
				tail_clock[0] = clock
		await get_tree().process_frame
		if Time.get_ticks_usec() - asked_usec > 240000000:
			break

	_expect(_level != null, "the town's scene comes in")
	if _level == null:
		_recording = false
		return

	_memory_phase = "hand-over + town's build"
	var finished_clock: Array[float] = [last_clock + (finished_usec[0] - last_clock_usec) / 1000000.0 if finished_usec[0] > 0 else -1.0]
	print("measured - the finale let go %.3f s into the riser (the riser was gone by itself %.3f s into it)" % [finished_clock[0], tail_clock[0]])
	_expect(cut_clock >= EndingRiserSound.CUT_AT and _title_cards_added == 0, "no title card on the riser's cut, nor after it in the dream")
	_expect(tail_clock[0] > FinaleDoorScene.TAIL_END_AT - 0.06 and finished_clock[0] >= FinaleDoorScene.HANDOVER_AT - 0.02, "the hand-over comes %.2f s into the riser, after the tail is over (%.2f s): never before" % [finished_clock[0], tail_clock[0]])
	_expect(finished_clock[0] < FinaleDoorScene.HANDOVER_AT + 0.05, "  and on time (%.2f s)" % FinaleDoorScene.HANDOVER_AT)
	# Built as it came in (the bake), the scene has already handed its cover over to the awakening's own black within its `_ready`.
	var lids: ColorRect = _level.awakening.black_rect()
	var under_lids: bool = _town_built_frame == _level_added_frame and lids != null and lids.visible and lids.color.a > 0.999
	_expect(_level.cover != null and _level.cover.layer > 1000 and (_level.cover.visible or under_lids), "the town's scene is under black before its first frame: its own cover, or the awakening's lids if the town was built as it came in (%s)" % ("cover" if _level.cover.visible else "lids" if under_lids else "neither"))
	_expect(get_tree().current_scene == _level, "the town is the scene now")
	_expect(get_viewport().use_occlusion_culling and not bool(ProjectSettings.get_setting("rendering/occlusion_culling/use_occlusion_culling")), "and its viewport's own occlusion culling is on from its first frame (the project setting still off)")

	# The town is built behind the black (the bake: as the scene comes in; the generator's: over its first frames); the menu never comes.
	var level: Chapter01Town = _level
	var waited_menu: float = 0.0
	while _town_built_usec == 0 and waited_menu < 60.0:
		await get_tree().process_frame
		waited_menu += get_process_delta_time()
		menu_seen = menu_seen or get_tree().current_scene != level
	_expect(_town_built_usec > 0, "the town is built")
	_expect(level.town.scene_file_path == TOWN_BAKE and _town_built_frame == _level_added_frame, "  as the scene came in: it is the static bake (%s), built in the frame it came in" % level.town.scene_file_path)
	_memory_phase = "town"
	# Past the moment the old end went back to the menu (10.2 s into the riser): still the town, nothing of a title or the menu.
	_expect(not menu_seen and get_tree().current_scene == level and _title_cards_added == 0, "no menu (the old end's, 10.2 s into the riser) and no title: the town")
	var build_seconds: float = (_town_built_usec - _level_added_usec) / 1000000.0
	await _until(func() -> bool: return level.awakening.clock > level.awakening.black_seconds + 0.15, "the awakening's eyes beginning to open", 10.0)
	_recording = false
	_check_handover_frames(build_seconds)
	var dream_gone: bool = not is_instance_valid(dream)
	_expect(dream_gone and not is_instance_valid(finale), "the dream is gone (freed by the change)")
	_print_memory()


## The frames read back from the black on: all black, the change on one of them, the town's under its cover, the awakening's under its lids.
func _check_handover_frames(build_seconds: float) -> void:
	var brightest: float = 0.0
	var bright_frames: PackedStringArray = PackedStringArray()
	var first_town: int = -1
	var longest_after: float = 0.0
	var states: Dictionary = {}
	var opened_at: int = _drawn.size()
	for i: int in _drawn.size():
		if str(_drawn[i]["state"]) == "open":
			opened_at = i
			break
	for i: int in opened_at:
		var frame: Dictionary = _drawn[i]
		brightest = maxf(brightest, float(frame["max"]))
		if float(frame["max"]) > BLACK_MAX and bright_frames.size() < 6:
			bright_frames.append("%d (%s, %.3f)" % [i, frame["state"], frame["max"]])
		if first_town < 0 and str(frame["state"]) != "dream":
			first_town = i
		if first_town >= 0:
			longest_after = maxf(longest_after, float(frame["gap"]))
		states[frame["state"]] = int(states.get(frame["state"], 0)) + 1

	_expect(opened_at > 60 and opened_at < _drawn.size() and bright_frames.is_empty(), "every frame drawn from the black until the eyes begin to open is black (%d frames, the brightest pixel %.4f; bright: %s)" % [opened_at, brightest, ", ".join(bright_frames) if not bright_frames.is_empty() else "none"])
	# Built as it came in (the bake), the scene's cover is gone within its `_ready`: its first frame is already the awakening's black.
	var built_as_it_came: bool = _town_built_frame == _level_added_frame
	var first_state: String = str(_drawn[first_town]["state"]) if first_town >= 0 else "none"
	_expect(first_town > 0 and (first_state == "cover" or (built_as_it_came and first_state == "lids")), "the first frame of the town is black under its own cover, or under the awakening's lids if the town was built as it came in (%s)" % first_state)
	_expect(int(states.get("dream", 0)) > 0 and (int(states.get("cover", 0)) > 0 or built_as_it_came) and int(states.get("lids", 0)) > 60 and not states.has("open") and not states.has("transition"), "the dream's black, then the town's cover while it is built (none if built as it came in), then the awakening's own black (frames by state: %s)" % str(states))
	var change_gap: float = float(_drawn[first_town]["gap"]) if first_town >= 0 else 0.0
	print("measured - the hand-over frame took %.0f ms (the scene put in, the town's first stage); the town was built %.2f s after it came in, the longest frame %.0f ms, behind the black" % [change_gap, build_seconds, longest_after])
	_expect(longest_after < 3000.0, "no frame of the build is anywhere near the system's 5 s not-responding limit (longest %.0f ms)" % longest_after)


# ============================================================
# 2. THE AWAKENING, THE TITLE AND THE LAST SAVE
# ============================================================

func _check_ending() -> void:
	print("-- the awakening, the title and the demo's last save")
	var level: Chapter01Town = _level
	if level == null or not is_instance_valid(level):
		_expect(false, "(no town to wake in)")
		return

	var awakening: BedroomAwakening = level.awakening
	var player: CharacterBody3D = level.player
	var movement: PlayerMovementController = player.get("movement_controller") as PlayerMovementController
	var events: Dictionary = {}
	for signal_name: String in ["eyes_opened", "handed_over", "standing_up", "finished", "interrupted"]:
		awakening.connect(signal_name, func() -> void:
			events[signal_name] = int(events.get(signal_name, 0)) + 1
			events[signal_name + "_usec"] = Time.get_ticks_usec())
	var title_usec: Array[int] = [0]
	var saved: Array = []
	var ended: Array[int] = [0]
	level.title_shown.connect(func() -> void: title_usec[0] = Time.get_ticks_usec())
	level.checkpoint_saved.connect(func(result: Error) -> void: saved.append([result, Time.get_ticks_usec()]))
	level.ending_finished.connect(func() -> void: ended[0] += 1)
	_expect(level.arrival == Chapter01Town.Arrival.FROM_DREAM, "from the dream: she wakes")
	_expect(awakening.phase == BedroomAwakening.Phase.LYING and awakening.input_held, "the awakening is under way, the player's controls held for the title to come")
	var begun_usec: int = Time.get_ticks_usec() - int(awakening.clock * 1000000.0)

	await _until(func() -> bool: return events.has("eyes_opened"), "the eyes open", 10.0)
	var opened_after: float = (int(events.get("eyes_opened_usec", 0)) - begun_usec) / 1000000.0
	_expect(absf(opened_after - (awakening.black_seconds + awakening.eyes_open_seconds)) < 0.3, "the eyes open %.2f s in, as in its own scene (6 s)" % opened_after)
	# (The middle of the shot three times as fast: it is the awakening's own, checked by its own test; the hand-over in real time.)
	awakening.time_scale = 3.0
	await _until(func() -> bool: return awakening.clock >= awakening.handoff_at - 0.9, "the shot's end", 10.0)
	awakening.time_scale = 1.0
	await _until(func() -> bool: return events.has("handed_over"), "the hand-over", 5.0)
	var handed_usec: int = int(events.get("handed_over_usec", 0))
	_expect(awakening.phase == BedroomAwakening.Phase.SEATED and get_viewport().get_camera_3d() == movement.camera, "she is seated, in her own view (the hand-over at %.1f s on its clock)" % awakening.handoff_at)
	_expect(player.modal_ui_open and not player.can_manual_save(), "  her controls still held, no saving")

	# The quiet second, then the title over her view.
	var look_before: Vector2 = Vector2(movement.look_yaw, movement.look_pitch)
	var view_before: Transform3D = movement.camera.global_transform
	await _until(func() -> bool: return title_usec[0] > 0, "the title card", 3.0)
	var title_after: float = (title_usec[0] - handed_usec) / 1000000.0
	_expect(absf(title_after - level.title_delay_seconds) < 0.1, "the title comes %.2f s after the hand-over (1 s of quiet)" % title_after)
	var card: TitleCard = level.title_card
	_expect(card != null and card.card.modulate.a > 0.99, "there at once, no fade in")
	_expect(not awakening.black_rect().visible or awakening.black_rect().color.a < 0.01, "over her seated view of the bedroom (no black under it)")
	var title: Label = card.find_child("Title", true, false) as Label
	_expect(title != null and title.text == "UNRAILED", "UNRAILED")
	_expect(title.theme_type_variation == &"TitleLabel" and title.label_settings == null, "set in the menu's title style (its variation)")
	_expect(title.get_theme_color(&"font_color").is_equal_approx(UIConfig.color_accent), "in the palette's accent colour")
	_expect(title.get_theme_constant(&"outline_size") == 0 and title.get_theme_color(&"font_shadow_color").a < 0.01, "with no outline, glow or shadow")
	_expect(card.find_children("*", "ColorRect", true, false).is_empty(), "and no lines or plate behind it")
	_expect(_title_cards_added == 1 and absf((_title_card_added_usec - title_usec[0]) / 1000000.0) < 0.05, "one title card")

	# The input stays held all through it: the mouse, the movement keys, the inventory, the map, the torch, the interaction.
	var torch: Node = player.get("flashlight_controller") as Node
	var body_before: Vector3 = player.global_position
	var torch_before: bool = bool(torch.get("flashlight_on"))
	for push: Vector2 in [Vector2(400.0, 0.0), Vector2(0.0, -300.0), Vector2(-500.0, 200.0)]:
		Input.parse_input_event(_mouse(push))
		await get_tree().process_frame
	for action: StringName in [&"inventory", &"map", &"flashlight", &"interact"]:
		_press_event(action)
		await _frames(3)
	Input.action_press(&"up")
	await _seconds(0.6)
	Input.action_release(&"up")
	await _frames(3)
	var turned: float = rad_to_deg((-movement.camera.global_basis.z).angle_to(-view_before.basis.z))
	_expect(Vector2(movement.look_yaw, movement.look_pitch) == look_before and turned < 0.5 and movement.camera.global_position.distance_to(view_before.origin) < 0.01, "the mouse does not move the view under the title (her look unchanged, %s; the camera within %.2f degrees of where it was)" % [look_before, turned])
	_expect(awakening.phase == BedroomAwakening.Phase.SEATED and player.global_position.distance_to(body_before) < 0.001, "a movement key does not stand her up")
	_expect(not player.is_inventory_open() and not player.is_map_holding_player() and bool(torch.get("flashlight_on")) == torch_before, "the inventory, the map and the torch keys do nothing")
	_expect((player.get("interaction_controller") as PlayerInteractionController).current_interactable == null, "  nor the interaction key")
	await _until(func() -> bool: return title_usec[0] > 0 and Time.get_ticks_usec() - title_usec[0] > int((level.title_hold_seconds - 0.15) * 1000000.0), "the end of the hold", 6.0)
	_expect(card.card.modulate.a > 0.99, "held at full for %.1f s" % level.title_hold_seconds)
	await _until(func() -> bool: return not saved.is_empty(), "the last save", 6.0)
	var lasted: float = (int(saved[0][1]) - title_usec[0]) / 1000000.0 if not saved.is_empty() else 0.0
	_expect(absf(lasted - level.title_hold_seconds - level.title_fade_out_seconds) < 0.12, "held 3.2 s and faded out in 1 s, then the save (%.2f s)" % lasted)
	_expect(not is_instance_valid(card) or card.card.modulate.a < 0.01, "  the card faded out")
	_expect(int(events.get("eyes_opened", 0)) == 1 and int(events.get("handed_over", 0)) == 1 and not events.has("standing_up") and not events.has("interrupted"), "the awakening ran once (%s)" % str(events.keys().filter(func(key: String) -> bool: return not key.ends_with("_usec"))))

	# The demo's last save.
	await get_tree().process_frame
	_expect(not saved.is_empty() and int(saved[0][0]) == OK, "the save is made (%s)" % (error_string(int(saved[0][0])) if not saved.is_empty() else "none"))
	_expect(ended[0] == 1 and level.change_scene_at_end == false, "and the ending is over (back to the main menu in the game: %s)" % Chapter01Town.MAIN_MENU_PATH)
	_expect(ResourceLoader.exists(Chapter01Town.MAIN_MENU_PATH, "PackedScene"), "  (the main menu's scene)")
	var data: Dictionary = SaveManager.get_active_save_data()
	_expect(str(data.get("scene_path", "")) == TOWN and SaveManager.get_active_checkpoint_id() == Chapter01Town.CHECKPOINT_ID and str(data.get("location_key", "")) == Chapter01Town.LOCATION_KEY,
		"the save points at the town's scene, the bedroom's checkpoint, Juliana's house (%s, %s, %s)" % [data.get("scene_path", ""), SaveManager.get_active_checkpoint_id(), data.get("location_key", "")])
	var summary: Dictionary = SaveManager.get_slot_summary(1)
	_expect(str(summary.get("scene_path", "")) == TOWN and str(summary.get("checkpoint_id", "")) == Chapter01Town.CHECKPOINT_ID and str(summary.get("location_key", "")) == Chapter01Town.LOCATION_KEY, "  on disk too (the slot's summary)")
	_expect(tr(Chapter01Town.LOCATION_KEY) == "Juliana's House", "its place in the save slots: \"%s\" in English" % tr(Chapter01Town.LOCATION_KEY))
	var portuguese: Translation = TranslationServer.get_translation_object("pt_BR")
	var in_portuguese: String = String(portuguese.get_message(Chapter01Town.LOCATION_KEY)) if portuguese != null else ""
	_expect(in_portuguese == "Casa da Juliana", "  and \"%s\" in Portuguese" % in_portuguese)
	var snapshot: Dictionary = SaveManager.get_manual_player_state(TOWN)
	_expect(str(snapshot.get(Chapter01Town.POSE_KEY, "")) == Chapter01Town.POSE_SEATED, "the snapshot is her seated pose")
	_expect(_array_vector(snapshot.get("position", [])).distance_to(player.global_position) < 0.01, "  with the player's own data (%s)" % str(snapshot.get("position", [])))
	_expect(bool(SaveManager.get_state_value(&"puzzles", &"demo_complete", false)), "the demo is marked complete")
	_expect(bool(SaveManager.get_state_value(&"puzzles", &"orelhao_call_done", false)), "the call stays made (it is not reset)")
	_expect(ForestDirector.story_over(), "the forest's story stays over (ForestDirector.story_over)")
	_expect(OverlookPhoneSequence.is_call_spent(), "and the payphone is used up for good (the call made, the demo finished)")
	level.queue_free()
	await _frames(2)
	_expect(not get_viewport().use_occlusion_culling, "the town gone, its viewport is as it was: no occlusion culling")


# ============================================================
# 3. CONTINUE: THE TOWN, SEATED; THE WORLD; STANDING; A MANUAL SAVE
# ============================================================

func _check_continue() -> void:
	print("-- continue: seated on the edge of the bed")
	SaveManager.suspend_session(false)
	var data: Dictionary = SaveManager.load_slot(1)
	_expect(str(data.get("scene_path", "")) == TOWN, "the saved game continues in the town's scene")
	var level: Chapter01Town = await _continue_into_town()
	if level == null:
		return

	var awakening: BedroomAwakening = level.awakening
	var player: CharacterBody3D = level.player
	var movement: PlayerMovementController = player.get("movement_controller") as PlayerMovementController
	var events: Dictionary = {}
	for signal_name: String in ["eyes_opened", "handed_over", "standing_up", "finished"]:
		awakening.connect(signal_name, func() -> void: events[signal_name] = int(events.get(signal_name, 0)) + 1)
	_expect(level.arrival == Chapter01Town.Arrival.SEATED_CHECKPOINT, "from the bedroom's checkpoint")
	var seated_wait: int = 0
	while awakening.phase != BedroomAwakening.Phase.SEATED and seated_wait < 10:
		await get_tree().physics_frame
		seated_wait += 1
	_expect(awakening.phase == BedroomAwakening.Phase.SEATED and not awakening.input_held and get_viewport().get_camera_3d() == movement.camera, "seated at once, in her own view: no waking (%d physics steps)" % seated_wait)
	var seat: Node3D = level.house.get_node("Markers/BedEdgeSit") as Node3D
	_expect(movement.camera.global_position.distance_to(seat.global_position) < 0.03, "  at the edge of the bed (%.3f m from the seat's eye)" % movement.camera.global_position.distance_to(seat.global_position))
	_expect(not awakening.black_rect().visible or awakening.black_rect().color.a < 0.01, "  no black: the lids are open")
	var titles_before: int = _title_cards_added
	await _seconds(1.2)
	var no_dream: bool = true
	for child: Node in get_tree().root.get_children():
		no_dream = no_dream and child.scene_file_path != DREAM_INTRO and not child is DreamFinale
	_expect(_title_cards_added == titles_before and no_dream and get_tree().current_scene == level, "no dream, no title: the town")
	_expect(not level.cover.visible, "the cover has lifted")
	_expect(not player.can_manual_save(), "no saving while she is seated")
	var yaw_before: float = movement.look_yaw
	Input.parse_input_event(_mouse(Vector2(-300.0, 0.0)))
	await _frames(3)
	_expect(absf(movement.look_yaw - yaw_before) > 1.0 and movement.has_look_limits(), "the look is hers, within the seat's limits (%.1f degrees turned)" % (movement.look_yaw - yaw_before))

	_check_world(level)
	_check_occluder(level)
	await _measure_views(level)

	# She stands up with a movement key, then the controls are the usual ones; the door gives no prompt.
	await _until(func() -> bool: return awakening.seated_seconds > awakening.input_grace_seconds + 0.1, "the first second seated", 4.0)
	Input.action_press(&"up")
	await _until(func() -> bool: return awakening.phase == BedroomAwakening.Phase.STANDING, "standing up", 2.0)
	Input.action_release(&"up")
	var stand_from: int = Time.get_ticks_usec()
	await _until(func() -> bool: return awakening.phase == BedroomAwakening.Phase.DONE, "up", 6.0)
	var stood: float = (Time.get_ticks_usec() - stand_from) / 1000000.0
	_expect(absf(stood - BedroomAwakening.STAND_SECONDS) < 0.25, "a movement key stands her up, with the camp seat's curve (%.2f s)" % stood)
	await _frames(4)
	_expect(not player.cutscene_frozen and not player.modal_ui_open and not player.movement_held and player.can_manual_save(), "then the usual controls, and saving is back")
	_expect(int(events.get("eyes_opened", 0)) == 0 and int(events.get("handed_over", 0)) == 1, "(no waking: only the seated hand-over)")
	var door: Node = level.house.get_node("Doors/BedroomDoor")
	var knobs: Array[Node] = door.find_children("*KnobInteractable", "", true, false)
	_expect(not bool(door.call("is_usable")) and knobs.size() == 2 and knobs.all(func(knob: Node) -> bool: return not bool(knob.call("can_interact", player))), "the bedroom door cannot be used (either knob)")
	var knob_inside: Node3D = null
	for knob: Node in knobs:
		var spot: Vector3 = (knob as Node3D).global_position
		if knob_inside == null or spot.distance_to(player.global_position) < knob_inside.global_position.distance_to(player.global_position):
			knob_inside = knob as Node3D
	await _aim_at(player, knob_inside.global_position)
	var interaction: PlayerInteractionController = player.get("interaction_controller") as PlayerInteractionController
	var ray_hits_knob: bool = _ray_reaches(movement.camera.global_position, knob_inside.global_position, knob_inside)
	_expect(interaction.current_interactable == null, "looking at its knob from the room: no prompt (the ray reaches it: %s)" % ray_hits_knob)
	_press_event(&"interact")
	await _frames(6)
	_expect(not bool(door.get("is_open")), "  and the interaction key leaves it shut")

	# A manual save once she is up comes back to that spot, with no waking.
	var state: Dictionary = player.call("get_manual_save_state")
	var saved_at: Vector3 = player.global_position
	_expect(SaveManager.save_manual_game(str(player.call("get_current_save_scene_path")), state) == OK, "a manual save once she is up")
	level.queue_free()
	await _frames(2)
	SaveManager.suspend_session(false)
	SaveManager.load_slot(1)
	var titles_before_again: int = _title_cards_added
	var again: Chapter01Town = await _continue_into_town()
	if again == null:
		return

	await _frames(4)
	_expect(again.arrival == Chapter01Town.Arrival.MANUAL_SAVE and again.awakening.phase == BedroomAwakening.Phase.IDLE, "loading it: the manual save, nothing of the awakening")
	var off_saved: Vector3 = again.player.global_position - saved_at
	_expect(Vector2(off_saved.x, off_saved.z).length() < 0.02 and absf(off_saved.y) < 0.1, "  she is where she was saved (%.3f m across, %.3f m down: settled on the floor)" % [Vector2(off_saved.x, off_saved.z).length(), -off_saved.y])
	await _seconds(1.0)
	_expect(not again.cover.visible and _title_cards_added == titles_before_again and not again.player.modal_ui_open and again.player.can_process(), "  the cover lifts, no title, her controls (and her body back in the physics)")
	_expect(get_viewport().use_occlusion_culling, "  (culling with the house's shell again)")
	again.queue_free()
	await _frames(2)
	_expect(not get_viewport().use_occlusion_culling, "  and with the town gone, no occlusion culling")


## Loads the active save's scene as the main menu does (its black cover first, then the change), and waits for the town to be built.
func _continue_into_town() -> Chapter01Town:
	_level = null
	SceneTransition.cover_next_scene()
	var packed: PackedScene = load(str(SaveManager.get_active_save_data().get("scene_path", ""))) as PackedScene
	_drawn.clear()
	_recording = true
	get_tree().change_scene_to_packed(packed)
	await _until(func() -> bool: return _level != null, "the town's scene", 10.0)
	var level: Chapter01Town = _level
	if level == null:
		_recording = false
		return null

	if not level.town.is_built:
		await level.town_built
	await get_tree().process_frame
	_recording = false
	var bright: int = _drawn.filter(func(frame: Dictionary) -> bool: return float(frame["max"]) > BLACK_MAX).size()
	_expect(bright == 0, "  black while the town is built (%d frames)" % _drawn.size())
	return level


## The world: the generator and its seed reused (the overlook's vista has the same houses), one house where the generator has it, its
## footprint cut out of the ground and nothing missing round it, the window clear.
func _check_world(level: Chapter01Town) -> void:
	print("-- the world")
	var town: TownBlockout = level.town
	_expect(town.get_script() == TownBlockout and town.seed_value == 1990 and town.build_scenery and not town.build_environment and not town.build_street_lamps, "the town is the generator's (seed %d, its scenery, the morning's own sky and no night lamps)" % town.seed_value)
	_expect(Array(town.omitted_landmarks) == ["JulianasHouse"] and town.build_over_frames, "  with Juliana's house left out of it (the real one stands there), built over frames")
	_expect(town.scene_file_path == TOWN_BAKE and town.is_built and town.get_node_or_null(^"MapRoot/Core") != null and town.find_children("*", "CSGShape3D", true, false).is_empty(), "  its static bake: built as it loaded, nothing of it CSG (nothing built at run time)")
	var record: Dictionary = town.landmarks.get("JulianasHouse", {})
	var house: Node3D = level.house
	var houses: Array[Node] = get_tree().root.find_children("JulianasHouse", "", true, false) + get_tree().root.find_children("JulianaHouse", "", true, false)
	_expect(houses.size() == 1 and houses[0] == house and record.get("node") == null, "one house: the real one (the generator's blockout of it is gone)")
	var expected: Transform3D = JulianaHouseBuilder.town_transform()
	var placed: Transform3D = town.global_transform.affine_inverse() * house.global_transform
	_expect(placed.origin.distance_to(expected.origin) < 0.001 and absf(rad_to_deg(angle_difference(placed.basis.get_euler().y, expected.basis.get_euler().y))) < 0.01, "at the town's spot for it, %s, yaw %.2f degrees" % [placed.origin, rad_to_deg(placed.basis.get_euler().y)])
	_expect(placed.origin.distance_to(record.get("base", Vector3.INF)) < 0.001 and absf(angle_difference(placed.basis.get_euler().y, float(record.get("theta", INF)))) < deg_to_rad(0.01), "  which is the generator's own (%s, %.3f degrees)" % [record.get("base", "?"), rad_to_deg(float(record.get("theta", 0.0)))])

	# The overlook's vista was baked from the same generator: its houses are where the town's are.
	var vista: Node3D = (load(TOWN_VISTA) as PackedScene).instantiate() as Node3D
	var house_name: RegEx = RegEx.create_from_string("^House\\d+$")
	var compared: int = 0
	var worst: float = 0.0
	var missing: PackedStringArray = PackedStringArray()
	for node: Node in town.find_children("House*", "Node3D", true, false):
		if house_name.search(String(node.name)) == null:
			continue
		var path: NodePath = town.get_path_to(node)
		var twin: Node3D = vista.get_node_or_null(path) as Node3D
		if twin == null:
			missing.append(String(path))
			continue
		compared += 1
		worst = maxf(worst, _relative(town, node as Node3D).origin.distance_to(_relative(vista, twin).origin))
	for lot: Node in town.find_children("*Lot", "Node3D", true, false):
		for building: Node in lot.get_children():
			var twin: Node3D = vista.get_node_or_null(town.get_path_to(building)) as Node3D
			if building is Node3D and twin != null:
				compared += 1
				worst = maxf(worst, _relative(town, building as Node3D).origin.distance_to(_relative(vista, twin).origin))
	var vista_house: Node3D = vista.get_node_or_null("MapRoot/UpperTown/Houses/JulianasHouseLot/JulianasHouse") as Node3D
	var vista_off: float = _relative(vista, vista_house).origin.distance_to(placed.origin) if vista_house != null else INF
	var vista_turn: float = absf(rad_to_deg(angle_difference(_relative(vista, vista_house).basis.get_euler().y, placed.basis.get_euler().y))) if vista_house != null else INF
	vista.free()
	_expect(compared > 80 and missing.is_empty() and worst < 0.01, "the overlook's vista has the same houses (%d compared, %.4f m off at most; missing: %s)" % [compared, worst, ", ".join(missing) if not missing.is_empty() else "none"])
	_expect(vista_off < 0.01 and vista_turn < 0.05, "  and Juliana's house is where the vista shows it (%.4f m, %.3f degrees)" % [vista_off, vista_turn])

	# The ground: none inside the house, none missing round it.
	var ground: MeshInstance3D = town.get_node("MapRoot/Terrain/Ground") as MeshInstance3D
	var body: CollisionObject3D = ground.get_node("Body") as CollisionObject3D
	var size: Vector2 = record.get("size", Vector2.ZERO)
	var half: Vector2 = size * 0.5 - Vector2.ONE * town.omitted_ground_inset
	var to_house: Transform3D = house.global_transform.affine_inverse() * ground.global_transform
	var arrays: Array = ground.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var inside: int = 0
	for t: int in range(0, indices.size(), 3):
		var centre: Vector3 = to_house * ((vertices[indices[t]] + vertices[indices[t + 1]] + vertices[indices[t + 2]]) / 3.0)
		if absf(centre.x) < half.x - 0.01 and absf(centre.z) < half.y - 0.01:
			inside += 1
	_expect(size.x > 4.0 and inside == 0, "no triangle of the ground inside the house's footprint (%.1f x %.1f m, %.1f m in from its walls)" % [size.x, size.y, town.omitted_ground_inset])
	var space: PhysicsDirectSpaceState3D = house.get_world_3d().direct_space_state
	var ground_inside: int = 0
	var probes: int = 0
	var town_inside: PackedStringArray = PackedStringArray()
	for gx: int in 7:
		for gz: int in 7:
			var local: Vector3 = Vector3(lerpf(-half.x + 0.2, half.x - 0.2, gx / 6.0), 0.0, lerpf(-half.y + 0.2, half.y - 0.2, gz / 6.0))
			var top: Vector3 = house.global_transform * (local + Vector3.UP * 6.0)
			probes += 1
			if _hits_body(space, top, top + Vector3.DOWN * 12.0, body):
				ground_inside += 1
			for stranger: String in _foreign_hits(space, top, top + Vector3.DOWN * 12.0, house):
				if not town_inside.has(stranger):
					town_inside.append(stranger)
	_expect(ground_inside == 0, "nothing of the ground's collision inside the house either (%d rays down through it)" % probes)
	_expect(town_inside.is_empty(), "  nor anything else of the town (%s)" % (", ".join(town_inside) if not town_inside.is_empty() else "only the house's own floor, ceiling and furniture"))
	var ring_missing: PackedStringArray = PackedStringArray()
	var rings: int = 0
	for side: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		for along: float in [-0.35, 0.0, 0.35]:
			var across: Vector3 = Vector3(side.z, 0.0, side.x)
			var local: Vector3 = Vector3(side.x * (size.x * 0.5 + 0.25), 0.0, side.z * (size.y * 0.5 + 0.25)) + across * Vector3(size.x, 0.0, size.y) * along
			var top: Vector3 = house.global_transform * (local + Vector3.UP * 4.0)
			rings += 1
			if not _hits_body(space, top, top + Vector3.DOWN * 10.0, body):
				ring_missing.append("%s" % local)
	_expect(ring_missing.is_empty(), "and the ground is there all round it, 25 cm out from its walls (%d rays down: %s)" % [rings, "all reach it" if ring_missing.is_empty() else "none at " + ", ".join(ring_missing)])
	var door_point: Vector3 = record.get("door", Vector3.ZERO)
	var step: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(door_point + Vector3.UP * 2.0, door_point + Vector3.DOWN * 2.0))
	_expect(not step.is_empty() and absf((step["position"] as Vector3).y - door_point.y) < 0.3, "the sidewalk in front of the door is there (%s)" % (step.get("collider") if not step.is_empty() else "nothing"))
	# The front door is the town's stand-in on a solid wall: straight in through it from the sidewalk, the house's own wall (no way in).
	var door_in: Vector3 = door_point + Vector3.UP * 1.05
	var front: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(door_in, door_in - house.global_basis.z * 3.0))
	var front_body: CollisionObject3D = front.get("collider") as CollisionObject3D if not front.is_empty() else null
	var front_shape: String = "nothing"
	if front_body != null:
		front_shape = String((front_body.shape_owner_get_owner(front_body.shape_find_owner(int(front["shape"]))) as Node).name)
	_expect(front_body != null and house.is_ancestor_of(front_body) and door_in.distance_to(front["position"] as Vector3) < 1.5, "its front door does not open on the unbuilt rooms: straight through it, the house's own wall (%s)" % front_shape)

	# The bedroom's window looks out: nothing of the town stands in front of it.
	var glass: Node3D = house.get_node("Bedroom/Window/Glass") as Node3D
	var outward: Vector3 = house.global_basis * Vector3.BACK
	var from: Vector3 = glass.global_transform * (glass as MeshInstance3D).get_aabb().get_center() + outward * 0.3
	var blocked: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + outward * 3.0))
	_expect(blocked.is_empty(), "the bedroom window looks out on the street (nothing within 3 m in front of it: %s)" % (blocked.get("collider") if not blocked.is_empty() else "none"))


## The occluder is the house's own shell and nothing else: the faces of its walls, floor and ceiling where they stand (no box or wall of its
## own), the window and the doorway open in it, the walls solid.
func _check_occluder(level: Chapter01Town) -> void:
	print("-- the house's shell as the occluder")
	var house: Node3D = level.house
	var holder: HouseShellOccluder = house.get_node_or_null("ShellOccluder") as HouseShellOccluder
	var shape: ArrayOccluder3D = holder.occluder as ArrayOccluder3D if holder != null else null
	_expect(shape != null and level.occlusion_culling and get_viewport().use_occlusion_culling, "the town's viewport culls with occluders, and the house's shell is one (JulianaHouse/ShellOccluder)")
	if shape == null:
		return

	var into: Transform3D = holder.global_transform.affine_inverse()
	var faces: PackedVector3Array = PackedVector3Array()
	for part: String in ["Shell/Walls", "Shell/Floor", "Shell/Ceiling"]:
		var surface: MeshInstance3D = house.get_node(part) as MeshInstance3D
		for corner: Vector3 in surface.mesh.get_faces():
			faces.append(into * surface.global_transform * corner)
	var same: bool = not faces.is_empty() and shape.indices.size() == faces.size()
	for i: int in (faces.size() if same else 0):
		same = same and shape.vertices[shape.indices[i]].distance_to(faces[i]) < 0.0001
	_expect(same, "  made of exactly the faces of the house's walls, floor and ceiling where they stand (%d triangles; the occluder's %d): nothing of its own" % [int(faces.size() / 3.0), int(shape.indices.size() / 3.0)])

	var eye: Vector3 = into * (house.get_node("Markers/BedEdgeSit") as Node3D).global_position
	var glass: MeshInstance3D = house.get_node("Bedroom/Window/Glass") as MeshInstance3D
	var window_middle: Vector3 = into * (glass.global_transform * glass.get_aabb().get_center())
	var door_middle: Vector3 = into * _mesh_bounds(house.get_node("Doors/BedroomDoor")).get_center()
	_expect(not _meets(shape, eye, window_middle + (window_middle - eye).normalized() * 0.5), "  the window is an opening in it (from the seat out through the glass: no triangle)")
	_expect(not _meets(shape, eye, door_middle + (door_middle - eye).normalized() * 0.3), "  so is the doorway (the door itself is not part of it)")
	_expect(_meets(shape, eye, eye + Vector3.FORWARD * 10.0), "  and the back wall is solid")


## The bedroom from the seat and the standing spot, every 45 degrees, through a camera of the test's, each view drawn three ways: as the town
## has it (its occlusion culling on, the house's shell the occluder), with the culling off (as before the occluder) and with the town hidden
## (the house alone). The occluder must take nothing away that can be seen: with and without the culling the pictures differ by no more than
## the screen filter's grain between two frames, the window's part too, and where the window is well in view the town is what it shows
## (hidden, the window shows only the fog). Draw calls and render times are printed both ways; then the street's in front of the house.
func _measure_views(level: Chapter01Town) -> void:
	print("-- the bedroom with and without occlusion culling (draw calls measured)")
	var house: Node3D = level.house
	var viewport: Viewport = get_viewport()
	var player_camera: Camera3D = viewport.get_camera_3d()
	var camera: Camera3D = Camera3D.new()
	camera.fov = player_camera.fov
	add_child(camera)
	camera.make_current()
	var glass: MeshInstance3D = house.get_node("Bedroom/Window/Glass") as MeshInstance3D
	var yaw0: float = house.global_rotation.y
	var worst_before: int = 0
	var worst_after: int = 0
	var grain_seen: int = 0
	var change_seen: int = 0
	var changed: PackedStringArray = PackedStringArray()
	var window_views: int = 0
	var window_change_seen: int = 0
	var window_changed: PackedStringArray = PackedStringArray()
	var town_in_window: int = 255
	var drew_more: PackedStringArray = PackedStringArray()
	var over_target: PackedStringArray = PackedStringArray()
	var over_target_off_window: PackedStringArray = PackedStringArray()
	for spot: Array in [["seated", (house.get_node("Markers/BedEdgeSit") as Node3D).global_position], ["standing", (house.get_node("Markers/StandUp") as Node3D).global_position]]:
		var line: PackedStringArray = PackedStringArray()
		for k: int in 8:
			var view_name: String = "%s %d" % [spot[0], k * 45]
			camera.global_transform = Transform3D(Basis(Vector3.UP, yaw0 + TAU * k / 8.0), spot[1])
			var after: Dictionary = await _view_shot(12)
			var again: Dictionary = await _view_shot(2)
			viewport.use_occlusion_culling = false
			var before: Dictionary = await _view_shot(12)
			viewport.use_occlusion_culling = true
			level.town.visible = false
			var alone: Dictionary = await _view_shot(12)
			level.town.visible = true
			var picture_after: Image = after["image"] as Image
			var picture_before: Image = before["image"] as Image
			var grain: int = _difference(picture_after, again["image"] as Image)
			var change: int = _difference(picture_before, picture_after)
			grain_seen = maxi(grain_seen, grain)
			change_seen = maxi(change_seen, change)
			if change > grain + SAME_PICTURE_SLACK:
				changed.append("%s: %d" % [view_name, change])
			var window: Rect2i = _window_on_screen(camera, glass, picture_after.get_size())
			var window_text: String = ""
			if window.size.x >= int(WINDOW_IN_VIEW * picture_after.get_width()):
				window_views += 1
				var window_change: int = _difference(picture_before.get_region(window), picture_after.get_region(window))
				var town_shown: int = _difference(picture_after.get_region(window), (alone["image"] as Image).get_region(window))
				window_change_seen = maxi(window_change_seen, window_change)
				town_in_window = mini(town_in_window, town_shown)
				if window_change > grain + SAME_PICTURE_SLACK:
					window_changed.append("%s: %d" % [view_name, window_change])
				window_text = ", the window %d/255 off the fog alone" % town_shown
			var draws_before: int = int(before["draws"])
			var draws_after: int = int(after["draws"])
			worst_before = maxi(worst_before, draws_before)
			worst_after = maxi(worst_after, draws_after)
			if draws_after > draws_before:
				drew_more.append("%s: %d -> %d" % [view_name, draws_before, draws_after])
			if draws_after > BEDROOM_DRAW_CALLS:
				over_target.append("%s (%d)" % [view_name, draws_after])
				if not window.has_area():
					over_target_off_window.append("%s (%d)" % [view_name, draws_after])
			line.append("%d: %d -> %d (house alone %d), CPU %.2f -> %.2f ms, GPU %.2f -> %.2f ms%s" % [k * 45, draws_before, draws_after, int(alone["draws"]), float(before["cpu"]), float(after["cpu"]), float(before["gpu"]), float(after["gpu"]), window_text])
		print("measured - bedroom, %s eye, turning from the back wall (0) round to the window (180), draw calls without -> with occlusion culling: %s" % [spot[0], "; ".join(line)])
	_expect(changed.is_empty(), "the occluder takes nothing away that can be seen: in all 16 views the picture with occlusion culling is the one without it (largest difference %d/255; the grain between two frames %d/255)%s" % [change_seen, grain_seen, " " + ", ".join(changed) if not changed.is_empty() else ""])
	_expect(window_views >= 4 and window_changed.is_empty(), "  the window shows the same street with it as without it (%d views with the window well in sight, largest difference %d/255)%s" % [window_views, window_change_seen, " " + ", ".join(window_changed) if not window_changed.is_empty() else ""])
	_expect(window_views >= 4 and town_in_window >= 30, "  and what it shows is the town: hidden, the window shows only the fog (each of those views %d/255 or more off it)" % town_in_window)
	# The town is its static bake: behind the walls it is a few merged cells (the worst view about 150 draw calls without the culling, where the
	# generator's own town drew about 500), so the culling is measured against the bedroom's target, the window views too.
	_expect(drew_more.is_empty() and worst_after < worst_before, "no view draws more, and the worst comes down from %d to %d draw calls%s" % [worst_before, worst_after, " (more: " + ", ".join(drew_more) + ")" if not drew_more.is_empty() else ""])
	_expect(over_target_off_window.is_empty(), "every view without the window in sight keeps to the bedroom's %d draw calls%s" % [BEDROOM_DRAW_CALLS, " (over: " + ", ".join(over_target_off_window) + ")" if not over_target_off_window.is_empty() else ""])
	_expect(over_target.is_empty(), "  and so does every view with the window in sight (%d at most)%s" % [worst_after, " (over: " + ", ".join(over_target) + ")" if not over_target.is_empty() else ""])
	var door: Vector3 = level.town.landmarks["JulianasHouse"]["door"]
	var along: Vector3 = Basis(Vector3.UP, yaw0) * Vector3.RIGHT
	var out: Vector3 = Basis(Vector3.UP, yaw0) * Vector3.BACK
	var eye: Vector3 = Vector3.UP * 1.6
	var worst_street: int = 0
	var street: PackedStringArray = PackedStringArray()
	for view: Array in [["at the house", door + out * 4.0 + eye, door + Vector3.UP * 1.2], ["up the street", door + out * 1.5 + eye, door + out * 1.5 + along * 20.0 + eye],
			["down the street", door + out * 1.5 + eye, door + out * 1.5 - along * 20.0 + eye], ["away from it", door + out + eye, door + out * 20.0 + eye]]:
		camera.global_transform = Transform3D(Basis.looking_at((view[2] as Vector3) - (view[1] as Vector3), Vector3.UP), view[1])
		var measured: Vector3 = await _measure()
		worst_street = maxi(worst_street, int(measured.x))
		street.append("%s %d (%.1f ms)" % [view[0], int(measured.x), measured.y])
	print("measured - the street in front of the house: %s" % "; ".join(street))
	var size: Vector2i = get_viewport().get_texture().get_size()
	print("measured - at %dx%d on %s; the bedroom's worst view %d draw calls without occlusion culling, %d with it (target about %d), the street's %d (target 700)" % [size.x, size.y, RenderingServer.get_video_adapter_name(), worst_before, worst_after, BEDROOM_DRAW_CALLS, worst_street])
	_expect(worst_street <= 700, "the street in front of the house keeps to the 700 draw calls of the town's target (%d)" % worst_street)
	player_camera.make_current()
	camera.queue_free()
	await _frames(2)


# ============================================================
# 4. AN OLD SAVE
# ============================================================

func _check_old_save() -> void:
	print("-- an old save in the dream")
	SaveManager.suspend_session(false)
	SaveManager.create_new_game(2, DREAM_INTRO, "old_overlook", "SAVE_LOCATION_DREAM_INTRO")
	# As the finale left a finished game before this phase: complete, the call to be made again, a snapshot at the overlook.
	SaveManager.set_state_value(&"puzzles", &"demo_complete", true)
	SaveManager.set_state_value(&"puzzles", &"orelhao_call_done", false)
	var spot: Vector3 = Vector3(170.0, -17.3, 30.0)
	var snapshot: Dictionary = {"position": [spot.x, spot.y, spot.z], "rotation": [0.0, 1.2, 0.0], "movement": {"look_yaw": 0.0, "look_pitch": 0.0}, "inventory": [], "flashlight": {}}
	_expect(SaveManager.save_manual_game(DREAM_INTRO, snapshot) == OK, "an old save at the overlook")
	SaveManager.suspend_session(false)
	var data: Dictionary = SaveManager.load_slot(2)
	_expect(str(data.get("scene_path", "")) == DREAM_INTRO and tr(str(data.get("location_key", ""))) == "The Dream", "it loads in the dream, where it was (\"%s\")" % tr(str(data.get("location_key", ""))))
	_level = null
	get_tree().change_scene_to_packed(load(DREAM_INTRO) as PackedScene)
	await get_tree().process_frame
	await get_tree().physics_frame
	await _frames(4)
	var dream: Node = get_tree().current_scene
	var player: Node3D = dream.get_node_or_null("Player") as Node3D if dream != null else null
	_expect(dream != null and dream.scene_file_path == DREAM_INTRO and _level == null, "the dream's scene, not the town's")
	_expect(player != null and Vector2(player.global_position.x - spot.x, player.global_position.z - spot.z).length() < 0.05, "the player at the old save's spot (%s, settled on the ground)" % (str(player.global_position) if player != null else "none"))
	_expect(ForestDirector.story_over(), "its finished game keeps the forest's story over")
	_expect(not get_viewport().use_occlusion_culling, "the dream draws without occlusion culling (the town left nothing on)")
	var phone: OverlookPhoneSequence = (dream.get_node("Finale") as DreamFinale).phone if dream != null else null
	_expect(phone != null and phone.stage == OverlookPhoneSequence.Stage.IDLE and phone.interactable.enabled and not OverlookPhoneSequence.is_call_spent(), "its payphone can be used, as that ending left it (the call unmade, so that Continue made it again)")
	dream.queue_free()
	await _frames(3)


# ============================================================
# HELPERS
# ============================================================

func _on_node_added(node: Node) -> void:
	if node is TitleCard:
		_title_cards_added += 1
		_title_card_added_usec = Time.get_ticks_usec()
		return

	if node is Chapter01Town and _level == null:
		_level = node as Chapter01Town
		# (The ending stays in the scene: going back to the menu would also write the player's settings file.)
		_level.change_scene_at_end = false
		_level_added_usec = Time.get_ticks_usec()
		_level_added_frame = Engine.get_frames_drawn()
		_town_built_usec = 0
		_town_built_frame = -1
		_level.town_built.connect(func() -> void:
			_town_built_usec = Time.get_ticks_usec()
			_town_built_frame = Engine.get_frames_drawn(), CONNECT_ONE_SHOT)


func _on_frame_drawn() -> void:
	var now: int = Time.get_ticks_usec()
	var gap: float = (now - _last_drawn_usec) / 1000.0 if _last_drawn_usec > 0 else 0.0
	_last_drawn_usec = now
	if not _recording:
		return

	var image: Image = get_viewport().get_texture().get_image()
	var brightest: float = 0.0
	for row: int in SAMPLE_ROWS:
		for column: int in SAMPLE_COLUMNS:
			var colour: Color = image.get_pixel(int((column + 0.5) * image.get_width() / SAMPLE_COLUMNS), int((row + 0.5) * image.get_height() / SAMPLE_ROWS))
			brightest = maxf(brightest, maxf(colour.r, maxf(colour.g, colour.b)))
	_drawn.append({"gap": gap, "max": brightest, "state": _picture_state()})


## What covers the picture now: the dream's black, the town's cover, the awakening's lids, or nothing ("open").
func _picture_state() -> String:
	var scene: Node = get_tree().current_scene
	if scene is Chapter01Town:
		var level: Chapter01Town = scene as Chapter01Town
		if level.cover.visible and (level.cover.get_child(0) as CanvasItem).modulate.a > 0.999:
			return "cover"
		if SceneTransition.get_cover_alpha() > 0.999:
			return "transition"
		var lids: ColorRect = level.awakening.black_rect()
		if lids != null and lids.visible and lids.color.a > 0.999:
			return "lids"
		return "open"

	return "dream"


func _measure() -> Vector3:
	await _frames(6)
	return Vector3(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), 0.0)


## The view as drawn `frames` frames from now (with the occlusion culling on, what it has just seen stays drawn for 9 frames: 12 to settle),
## with its draw calls and render times.
func _view_shot(frames: int) -> Dictionary:
	await _frames(frames)
	await RenderingServer.frame_post_draw
	var rid: RID = get_viewport().get_viewport_rid()
	return {
		"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"cpu": RenderingServer.viewport_get_measured_render_time_cpu(rid),
		"gpu": RenderingServer.viewport_get_measured_render_time_gpu(rid),
		"image": get_viewport().get_texture().get_image(),
	}


## The most any channel of any pixel differs between two pictures of the same size (0 to 255).
func _difference(a: Image, b: Image) -> int:
	return int(float(a.compute_image_metrics(b, false)["max"]))


## Where the window's glass is in the picture (empty when any of it is behind the camera).
func _window_on_screen(camera: Camera3D, glass: MeshInstance3D, size: Vector2i) -> Rect2i:
	var box: AABB = glass.get_aabb()
	var low: Vector2 = Vector2(INF, INF)
	var high: Vector2 = Vector2(-INF, -INF)
	for i: int in 8:
		var corner: Vector3 = glass.global_transform * box.get_endpoint(i)
		if camera.is_position_behind(corner):
			return Rect2i()
		var at: Vector2 = camera.unproject_position(corner)
		low = low.min(at)
		high = high.max(at)
	return Rect2i(Vector2i(low.floor()), Vector2i((high - low).ceil())).intersection(Rect2i(Vector2i.ZERO, size))


## Whether the segment from `from` to `to` (in the occluder's own space) crosses any of its triangles.
func _meets(shape: ArrayOccluder3D, from: Vector3, to: Vector3) -> bool:
	var vertices: PackedVector3Array = shape.vertices
	var indices: PackedInt32Array = shape.indices
	for i: int in range(0, indices.size() - 2, 3):
		if Geometry3D.segment_intersects_triangle(from, to, vertices[indices[i]], vertices[indices[i + 1]], vertices[indices[i + 2]]) != null:
			return true
	return false


## The box round every mesh under `root` (world).
func _mesh_bounds(root: Node) -> AABB:
	var box: AABB = AABB()
	var found: bool = false
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var part: AABB = mesh.global_transform * mesh.get_aabb()
		box = box.merge(part) if found else part
		found = true
	return box


func _print_memory() -> void:
	var parts: PackedStringArray = PackedStringArray()
	for phase: String in ["dream", "dream + town's scene", "hand-over + town's build", "town"]:
		var peak: Vector2 = _memory_peaks.get(phase, Vector2.ZERO)
		parts.append("%s %.0f MiB (video %.0f MiB)" % [phase, peak.x, peak.y])
	print("measured - peak memory by phase: %s" % "; ".join(parts))


func _process(_delta: float) -> void:
	if _memory_phase.is_empty():
		return
	var peak: Vector2 = _memory_peaks.get(_memory_phase, Vector2.ZERO)
	_memory_peaks[_memory_phase] = Vector2(maxf(peak.x, OS.get_static_memory_usage() / 1048576.0), maxf(peak.y, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0))


## Turns the player's view to `point` (her own look: the head's yaw and the camera's pitch).
func _aim_at(player: CharacterBody3D, point: Vector3) -> void:
	var movement: PlayerMovementController = player.get("movement_controller") as PlayerMovementController
	for i: int in 4:
		var direction: Vector3 = (point - movement.camera.global_position).normalized()
		var wanted_yaw: float = atan2(-direction.x, -direction.z)
		movement.look_yaw = rad_to_deg(wrapf(player.global_rotation.y - wanted_yaw, -PI, PI))
		movement.look_pitch = -rad_to_deg(asin(clampf(direction.y, -1.0, 1.0)))
		await get_tree().physics_frame
		await get_tree().process_frame


func _ray_reaches(from: Vector3, to: Vector3, target: Node) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + (to - from) * 1.2)
	query.collide_with_areas = true
	var hit: Dictionary = get_viewport().world_3d.direct_space_state.intersect_ray(query)
	var node: Node = hit.get("collider") as Node if not hit.is_empty() else null
	while node != null and node != target:
		node = node.get_parent()
	return node == target


func _hits_body(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, body: CollisionObject3D) -> bool:
	var excluded: Array[RID] = []
	for i: int in 12:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
		query.exclude = excluded
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			return false
		if hit.get("collider") == body:
			return true
		excluded.append(hit["rid"] as RID)
	return false


## What the ray meets that is not part of `house` (by name), all along it.
func _foreign_hits(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, house: Node) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	var excluded: Array[RID] = []
	for i: int in 16:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
		query.exclude = excluded
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			break
		var collider: Node = hit.get("collider") as Node
		if collider != null and not house.is_ancestor_of(collider):
			found.append(String(collider.get_parent().name) + "/" + String(collider.name))
		excluded.append(hit["rid"] as RID)
	return found


func _relative(root: Node3D, node: Node3D) -> Transform3D:
	var frame: Transform3D = Transform3D.IDENTITY
	var walker: Node = node
	while walker != null and walker != root:
		if walker is Node3D:
			frame = (walker as Node3D).transform * frame
		walker = walker.get_parent()
	return frame


func _array_vector(value: Variant) -> Vector3:
	if value is Array and (value as Array).size() == 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return Vector3.INF


func _press_event(action: StringName) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)


func _mouse(relative: Vector2) -> InputEventMouseMotion:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.relative = relative
	motion.screen_relative = relative
	return motion


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


## Waits (real time) until `condition` holds, at most `timeout` seconds; a failure if it never does.
func _until(condition: Callable, what: String, timeout: float) -> void:
	var started: int = Time.get_ticks_msec()
	while not condition.call():
		if Time.get_ticks_msec() - started > int(timeout * 1000.0):
			_expect(false, "(timed out waiting for %s)" % what)
			return
		await get_tree().process_frame


func _remove_save_directory() -> void:
	var path: String = ProjectSettings.globalize_path(TEST_SAVE_DIRECTORY)
	var directory: DirAccess = DirAccess.open(path)
	if directory == null:
		return
	for file: String in directory.get_files():
		directory.remove(file)
	DirAccess.remove_absolute(path)


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok - ", message)
	else:
		test_failed = true
		push_error("FAILED - " + message)
		print("FAILED - ", message)
