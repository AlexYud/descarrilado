extends Node

## The camp's three tapes and the two camps' tables (the North Trail's Clearing A, altered B and the restored camp), in the real dream intro:
##   - A: the recorder offers "Play tape"; E plays FIG_TAPE_A from the recorder (its reels turn, its 3-D voice slot is the recorder's own), the player is not held, its lines are the captions'
##     background line on the tape's clock; a line said in the present takes the panel and the tape's comes back after it, in its place; out of range the tape is heard and not followed; E again
##     stops it (its line cleared, the reels still); left alone it stops by itself at its end. The lockbox is 0412 (a wrong code does nothing), the key is in it and is not given by the opening;
##     Photo 2 shows the ticket (its texture) and asks about it on its back.
##   - B (altered): the recorder is still there (FIG_TAPE_B), the album is not, the note is; the first camp's lockbox and photograph are put away, the altered camp's own are in their places: a
##     lockbox of its own state (0317, a piece of Sophia's camera in it as an inspectable (its lens ring in a shard of the faceplate, not the whole camera), no key: the tower's key is not touched) and the altered photograph (an inspectable, not a collectible; its back says
##     03:17). A saved and reloaded B keeps the altered box open. Moving the story on under a playing tape (the wake-up) stops it, unheard, and clears its line.
##   - The restored camp: the recorder offers nothing by hand; the album's finale plays FIG_RECORDING (the new tape; no line after it).
##   - The wagon's train ticket: front and back as written (the back's English in every language).
## Run it as a scene; it quits by itself with a non-zero exit code on failure.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_camp_tapes_smoke"

var test_failed: bool = false
var level: Node = null
var player: CharacterBody3D = null
var clearing: FigClearingSequence = null
var props: FigClearingProps = null
var altered: AlteredClearing = null
var sites: ClearingSites = null


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	GameSettings.set_captions_enabled(true, false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	await _run()
	SaveManager.delete_slot(1)
	print("CAMP_TAPES_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _load(flags: Dictionary, collectibles: Dictionary = {}) -> void:
	if level != null:
		level.queue_free()
		await get_tree().process_frame
	CaptionManager.clear()
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "camp_tapes_start", "SAVE_LOCATION_DREAM_INTRO")
	for key: StringName in flags:
		SaveManager.set_state_value(&"puzzles", key, flags[key])
	for key: StringName in collectibles:
		SaveManager.set_state_value(&"collectibles", key, collectibles[key])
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
	sites = level.find_child("ClearingSites", true, false) as ClearingSites
	await get_tree().create_timer(1.0).timeout


## The player beside Table A, looking at the recorder.
func _at_recorder() -> void:
	var recorder: Node3D = clearing.recorder
	var stand: Vector3 = recorder.global_position + (recorder.global_basis.z * 0.9) + Vector3(0.0, 0.2, 0.0)
	for i: int in 20:
		player.global_position = stand
		player.velocity = Vector3.ZERO
		await get_tree().physics_frame


## The bounds of every mesh under `root`, in `root`'s own frame.
func _visual_bounds(root: Node3D) -> AABB:
	var box: AABB = AABB()
	var first: bool = true
	if root == null:
		return box
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var local: AABB = (root.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _run() -> void:
	var tapes: CampTapePlayer = null

	# ---- A: the first camp.
	await _load({})
	tapes = clearing.tape_player
	_expect(sites.camp_site == &"a" and tapes != null and tapes.current_tape() == CampTapePlayer.TAPE_A, "at A the recorder holds the first tape")
	_expect(not clearing.recorder.is_turning(), "and its reels are still until it is played")
	await _at_recorder()
	_expect(tapes.interactable.can_interact(player) and tapes.interactable.prompt_text == "PROMPT_PLAY_TAPE" and tapes.interactable.get_parent() == clearing.recorder, "the recorder offers 'Play tape' (the usual interaction, on the recorder)")
	tapes.interactable.interact(player)
	await get_tree().process_frame
	_expect(tapes.playing == CampTapePlayer.TAPE_A and clearing.recorder.is_turning() and not player.view_locked and not player.cutscene_frozen, "E plays it: the reels turn and the player is free to move")
	var hiss: AudioStreamPlayer3D = clearing.recorder.get_node_or_null("TapeHiss") as AudioStreamPlayer3D
	_expect(hiss != null and hiss.playing and is_equal_approx(hiss.volume_db, FigClearingSequence.TAPE_HISS_DB), "the tape's hiss runs from the recorder from the moment it plays, at the finale's own level (%.0f dB)" % FigClearingSequence.TAPE_HISS_DB)
	_expect(hiss != null and hiss.stream is AudioStreamWAV and (hiss.stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED, "it is the finale's noise bed (a looping stream), under the voice or its silence")
	_expect(tapes.voice == clearing.recording_voice_player and tapes.voice.get_parent() == clearing.recorder, "its voice comes from the recorder's own 3-D voice slot (%s)" % tapes.voice.get_path())
	_expect(tapes.interactable.prompt_text == "PROMPT_STOP_TAPE" or (tapes.interactable.can_interact(player) and tapes.interactable.prompt_text == "PROMPT_STOP_TAPE"), "and offers 'Stop tape'")
	await _seconds(1.2)
	_expect(CaptionManager.get_background_caption() == "CAPTION_TAPE_A_01" and CaptionManager.panel.visible and CaptionManager.label.text.contains(tr("CAPTION_TAPE_A_01")), "its first line is captioned, as the recording speaker's (%s)" % CaptionManager.label.text)
	# A line said in the present takes the panel; the tape keeps its place and comes back.
	CaptionManager.say("CAPTION_JULIANA_ELA_NOTE", 1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(CaptionManager.label.text.contains(tr("CAPTION_JULIANA_ELA_NOTE")), "a line said now takes the panel while it lasts")
	await _seconds(1.6)
	_expect(tapes.position() > 2.5 and CaptionManager.get_background_caption() != "" and CaptionManager.label.text.contains(tr(CaptionManager.get_background_caption())), "and the tape's line comes back after it, where the tape is (%.1f s, %s)" % [tapes.position(), CaptionManager.label.text])
	# Out of range: heard (it plays on) but not followed.
	var near: Vector3 = player.global_position
	player.global_position = clearing.recorder.global_position + Vector3(14.0, 1.0, 0.0)
	await _seconds(0.4)
	_expect(tapes.is_playing() and CaptionManager.get_background_caption() == "", "walked away beyond %.0f m it plays on but its lines are not shown" % CampTapePlayer.CAPTION_RANGE)
	player.global_position = near
	await _seconds(0.4)
	# E again: stopped, its line gone.
	var stops: Array = []
	tapes.tape_stopped.connect(func(tape: StringName, finished: bool) -> void: stops.append([tape, finished]))
	tapes.interactable.interact(player)
	await get_tree().process_frame
	_expect(not tapes.is_playing() and not clearing.recorder.is_turning() and CaptionManager.get_background_caption() == "" and not tapes.voice.playing, "E again stops it: reels still, nothing captioned")
	_expect(stops.size() == 1 and not bool(stops[0][1]), "(stopped early, not finished)")
	await _seconds(0.4)
	_expect(not (clearing.recorder.get_node("TapeHiss") as AudioStreamPlayer3D).playing, "and its hiss is gone with it (faded out in a moment, not running on)")
	# Juliana says nothing of her own over a tape: held while it plays and a moment after (her unease, the wait, the page, what she says on looking at things).
	_expect(CampTapePlayer.tape_holds_lines(get_tree()), "her own lines are still held just after it stops")
	await _seconds(CampTapePlayer.QUIET_AFTER + 0.3)
	_expect(not CampTapePlayer.tape_holds_lines(get_tree()), "and free again %.0f s later" % CampTapePlayer.QUIET_AFTER)
	# Played through: it stops by itself at its end.
	tapes.interactable.interact(player)
	await _seconds(0.5)
	var dread: CampDread = level.find_children("*", "CampDread", true, false)[0] as CampDread if not level.find_children("*", "CampDread", true, false).is_empty() else null
	_expect(CampTapePlayer.tape_holds_lines(get_tree()), "while a tape plays, her own lines are held")
	if dread != null:
		dread.dread = 1.0
		dread._speak()
		await get_tree().process_frame
		_expect(not CaptionManager.label.text.contains(tr(CampDread.LINE_UNEASE)) and not dread._unease_said, "her unease is not said over the tape (it waits)")
	await _seconds(CaptionTracks.get_length(CaptionTracks.FIG_TAPE_A) + 0.1)
	_expect(not tapes.is_playing() and stops.size() == 2 and bool(stops[1][1]) and CaptionManager.get_background_caption() == "", "left to play, it stops by itself at its end (%.1f s)" % CaptionTracks.get_length(CaptionTracks.FIG_TAPE_A))

	# The first camp's lockbox: 0412, the key in it, not given by the opening.
	var box: JSLockbox = props.lockbox
	_expect(box != null and str(box.code) == "[0, 4, 1, 2]" and box.persistent_id == &"js_lockbox" and not box.is_unlocked, "Clearing A's lockbox is shut, its code 0412")
	for i: int in 4:
		box.turn_wheel(i, 3)
	await _seconds(0.8)
	_expect(not box.is_unlocked, "a wrong code does nothing")
	for i: int in 4:
		box.turn_wheel(i, -3)
	for step: Array in [[1, 4], [2, 1], [3, 2]]:
		for i: int in int(step[1]):
			box.turn_wheel(int(step[0]), 1)
	await _seconds(1.0)
	var key: Collectible = box.find_child("Key", true, false) as Collectible
	_expect(box.is_unlocked and key != null and key.item_id == "brass_signal_key" and not player.has_inventory_item("brass_signal_key"), "0412 opens it; the tower's key lies in it, not yet taken")
	var photo: Node3D = props.sophia_photo
	var face: MeshInstance3D = photo.get_node("Visual/Face") as MeshInstance3D if photo != null else null
	var tex: Texture2D = (face.get_surface_override_material(0) as StandardMaterial3D).albedo_texture if face != null else null
	_expect(tex != null and tex.resource_path.ends_with("photo_sophia_0412.png"), "Photo 2 is the picture with the 0412 ticket in it (%s)" % (tex.resource_path if tex != null else "none"))
	_expect(tr("PHOTO_NOTE_SOPHIA").begins_with("You fell asleep holding your 0412 ticket") and not tr("PHOTO_NOTE_SOPHIA").contains("03:17"), "and its back speaks of the ticket in her hand (no 03:17 on it)")
	GameSettings.set_text_locale("pt_BR", false)
	_expect(tr("PHOTO_NOTE_SOPHIA").begins_with("Você dormiu segurando a passagem do 0412"), "(in Portuguese: 'Você dormiu segurando a passagem')")
	GameSettings.set_text_locale("en", false)

	# ---- B: the altered camp (Photo 2 read, the key taken, the switch made).
	await _load({&"fig_departure_done": true, &"fig_camp_altered": true, &"js_lockbox_open": true}, {&"brass_signal_key": true, &"photo_sophia": true})
	tapes = clearing.tape_player
	_expect(sites.camp_site == &"b" and altered.is_applied, "the altered camp stands at B")
	_expect(clearing.recorder.visible and clearing.recorder.process_mode != Node.PROCESS_MODE_DISABLED and not clearing.album.visible and altered.note != null, "the recorder is where it was; the album is not, the page is")
	_expect(tapes.current_tape() == CampTapePlayer.TAPE_B, "and it holds the second tape")
	var box_b: JSLockbox = props.log_table.get_node_or_null("JSLockboxAltered") as JSLockbox
	var photo_b: Node3D = props.log_table.get_node_or_null("PhotoSophiaAltered") as Node3D
	_expect(box_b != null and box_b.persistent_id == FigClearingProps.ALTERED_LOCKBOX_ID and str(box_b.code) == "[0, 3, 1, 7]" and box_b.key_scene == null and not box_b.is_unlocked, "a lockbox of its own on Table B: shut, 0317, no key in it")
	_expect(box_b != null and box_b.position.is_equal_approx(FigClearingProps.LOCKBOX_ON_TABLE + Vector3(0.0, FigClearingProps.TABLE_TOP_Y + 0.0005, 0.0)), "in the first box's very place")
	_expect(photo_b != null and photo_b is Inspectable and not (photo_b is Collectible) and (photo_b.get_node("Visual/BackNote") as Node).get("text_key") == "PHOTO_NOTE_SOPHIA_ALTERED" and tr("PHOTO_NOTE_SOPHIA_ALTERED") == "03:17", "and the photograph again, beside it, though Photo 2 was taken: an inspectable, not a collectible; its back says 03:17")
	var face_b: MeshInstance3D = photo_b.get_node("Visual/Face") as MeshInstance3D
	_expect(((face_b.get_surface_override_material(0) as StandardMaterial3D).albedo_texture as Texture2D).resource_path.ends_with("photo_sophia_altered.png"), "the altered picture")
	var first_box: Node3D = null
	for child: Node in props.log_table.get_children():
		if child is JSLockbox and child != box_b:
			first_box = child as Node3D
	_expect(first_box == null or not first_box.visible, "the first camp's box is put away")
	for step: Array in [[1, 3], [2, 1], [3, 7]]:
		for i: int in int(step[1]):
			box_b.turn_wheel(int(step[0]), 1)
	await _seconds(1.0)
	var camera_b: Node3D = box_b.find_child("Content", true, false) as Node3D
	_expect(box_b.is_unlocked and camera_b != null and camera_b is Inspectable and not (camera_b is Collectible) and box_b.find_child("Key", true, false) == null, "0317 opens it: a piece of Sophia's camera lies in it, to be looked at, not taken; no key")
	var fragment_visual: Node3D = camera_b.get_node_or_null("Visual") as Node3D if camera_b != null else null
	var fragment_box: AABB = _visual_bounds(fragment_visual)
	_expect(fragment_visual != null and fragment_visual.find_child("Fragment", true, false) != null and fragment_visual.find_child("Camera", true, false) == null and fragment_box.size.x < 0.11 and fragment_box.size.z < 0.11, "it is one piece (the cracked lens ring in a shard of the faceplate), not the whole camera (%s)" % str(fragment_box.size))
	var reaction: Node = camera_b.get_node_or_null("Reaction") if camera_b != null else null
	_expect(reaction != null and reaction.get("open_line") == "CAPTION_JULIANA_CAMERA_PIECE" and tr("CAPTION_JULIANA_CAMERA_PIECE") == "Looks like... a piece of Sophia's camera.", "looked at, Juliana says only: 'Looks like... a piece of Sophia's camera.'")
	_expect(bool(SaveManager.get_state_value(&"puzzles", &"js_lockbox_altered_open", false)) and bool(SaveManager.get_state_value(&"puzzles", &"js_lockbox_open", false)), "its opening is saved on its own (the first box's state untouched)")
	_expect(not player.has_inventory_item("brass_signal_key") and bool(SaveManager.get_state_value(&"collectibles", &"brass_signal_key", false)), "the tower's key is neither given again nor taken")
	# The tape, and the story moving on under it.
	await _at_recorder()
	tapes.interactable.interact(player)
	await _seconds(1.2)
	_expect(tapes.playing == CampTapePlayer.TAPE_B and CaptionManager.get_background_caption() == "CAPTION_TAPE_B_01", "E plays the second tape, from Sophia's 'Okay! One more.'")
	SaveManager.set_state_value(&"puzzles", &"fig_tower_cinematic_done", true)
	SaveManager.set_state_value(&"puzzles", &"fig_tower_wake_done", true)
	altered.revert()
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(not tapes.is_playing() and CaptionManager.get_background_caption() == "" and not tapes.voice.playing and not clearing.recorder.is_turning(), "the wake-up under a playing tape stops it unheard, its line gone")
	_expect(not (clearing.recorder.get_node("TapeHiss") as AudioStreamPlayer3D).playing, "and its hiss goes at once (it never runs into the finale's own)")
	_expect(props.log_table.get_node_or_null("JSLockboxAltered") == null or props.log_table.get_node("JSLockboxAltered").is_queued_for_deletion(), "and the altered box goes with the altered camp")

	# A saved game with B's box open: still open, the camera in it.
	await _load({&"fig_departure_done": true, &"fig_camp_altered": true, &"js_lockbox_open": true, &"js_lockbox_altered_open": true}, {&"brass_signal_key": true, &"photo_sophia": true})
	var box_b2: JSLockbox = props.log_table.get_node_or_null("JSLockboxAltered") as JSLockbox
	_expect(box_b2 != null and box_b2.is_unlocked and box_b2.find_child("Content", true, false) != null, "loaded: B's box is open with the camera in it")

	# ---- The restored camp (after the tower): nothing by hand; the finale's tape is the new one, and nothing is said after it.
	await _load({&"fig_departure_done": true, &"fig_camp_altered": true, &"fig_tower_cinematic_done": true, &"fig_tower_wake_done": true})
	tapes = clearing.tape_player
	await _at_recorder()
	_expect(sites.camp_site == &"b" and not altered.is_applied and clearing.recorder.visible and tapes.current_tape() == &"" and not tapes.interactable.can_interact(player), "in the restored camp the recorder offers nothing by hand")
	var keys: Array[String] = []
	for cue: Dictionary in CaptionTracks.get_cues(CaptionTracks.FIG_RECORDING):
		if not str(cue["key"]).is_empty():
			keys.append(str(cue["key"]))
	_expect(keys.size() == 10 and keys[0] == "CAPTION_TAPE_C_01" and keys[9] == "CAPTION_TAPE_C_10" and keys[8] == "CAPTION_TAPE_C_09", "the finale's tape is the new one, ten lines, 'Porque...' and '...você tá feliz.' on cues of their own")
	_expect(not CaptionTracks.TRACKS.has(&"fig_empty_seat"), "and Sophia's old last line is gone")
	GameSettings.set_text_locale("pt_BR", false)
	_expect(tr("CAPTION_TAPE_C_09") == "Porque..." and tr("CAPTION_TAPE_C_10") == "...você tá feliz." and tr("CAPTION_TAPE_A_05") == "Porque você tá feliz." and tr("CAPTION_TAPE_B_10") == "Juli... posso levantar?", "the Portuguese lines are the approved ones")
	GameSettings.set_text_locale("en", false)

	# ---- The wagon's train ticket.
	var ticket: Node3D = level.find_child("WagonTicket", true, false) as Node3D
	_expect(ticket != null and ticket is Inspectable and ticket.get_parent().name == "TrainWagon", "a train ticket lies in the first wagon")
	_expect(tr("TICKET_FRONT_TEXT").contains("JULIANA COSTA") and tr("TICKET_FRONT_TEXT").contains("0412") and tr("TICKET_FRONT_TEXT").contains("03:17") and tr("TICKET_BACK_TEXT") == "I SAVED A SEAT FOR YOU.", "its front: Juliana Costa, 0412, 03:17; its back: 'I SAVED A SEAT FOR YOU.'")
	GameSettings.set_text_locale("pt_BR", false)
	_expect(tr("TICKET_BACK_TEXT") == "I SAVED A SEAT FOR YOU." and tr("TICKET_FRONT_TEXT").contains("TREM: 0412"), "in Portuguese the back stays in English")
	GameSettings.set_text_locale("en", false)


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		test_failed = true
		print("FAIL: ", message)
