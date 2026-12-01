extends Node

## The hum at Sophia's camera and the tension that joins it when she takes the camera (`PolaroidPresence`), in the real dream intro (the ground floor's disturbance over, the cabin not yet played):
##   - before the camera: the hum alone (one player), no tension;
##   - taking the camera: the hum goes on (the same player, its playback not restarted), the tension comes in (one player) from silence, never a jump (its level rises over its fade); the hum settles a little under it;
##   - pausing the game holds both (their playback does not move);
##   - the photography stopped some other way (released): both fade and the node ends, the forest's drop released; nothing left playing;
##   - the scene unloaded in the middle: nothing of either is left in the tree, and the forest is not left hushed.
## Run it as a scene; it quits by itself with a non-zero exit code on failure.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_polaroid_tension_smoke"

var test_failed: bool = false
var level: Node = null
var player: CharacterBody3D = null
var tower: SignalTowerBuilder = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	await _run()
	get_tree().paused = false
	SaveManager.delete_slot(1)
	print("POLAROID_TENSION_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _load() -> void:
	if level != null:
		level.queue_free()
		await get_tree().process_frame
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "polaroid_tension", "SAVE_LOCATION_DREAM_INTRO")
	for key: StringName in [&"fig_departure_done", &"fig_loop_done"]:
		SaveManager.set_state_value(&"puzzles", key, true)
	SaveManager.set_state_value(&"puzzles", &"tower_ground_state", 4)
	SaveManager.set_state_value(&"puzzles", &"tower_ground_push", 4)
	level = (load(DREAM_INTRO) as PackedScene).instantiate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	for i: int in 6:
		await get_tree().physics_frame
	player = level.get_node("Player")
	var intro: Node = level.get_node_or_null("DreamIntroController")
	if intro != null:
		intro.call("skip_opening")
	player.movement_controller.end_cutscene_camera_control()
	player.set("cutscene_frozen", false)
	tower = level.find_children("*", "SignalTowerBuilder", true, false)[0] as SignalTowerBuilder
	var spot: Vector3 = tower.to_global(Vector3(0.2, SignalTowerBuilder.BASE_HEIGHT + 0.95, 0.9))
	for i: int in 20:
		player.global_position = spot
		player.velocity = Vector3.ZERO
		await get_tree().physics_frame


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _presence() -> PolaroidPresence:
	return tower.find_child("PolaroidPresence", true, false) as PolaroidPresence


func _hum_player(presence: PolaroidPresence) -> AudioStreamPlayer3D:
	for child: Node in presence.get_children():
		if child is AudioStreamPlayer3D and (child as AudioStreamPlayer3D).playing:
			return child as AudioStreamPlayer3D
	return null


func _tension_players() -> Array[Node]:
	return level.find_children("Tension_*", "AudioStreamPlayer", true, false).filter(func(n: Node) -> bool: return (n as AudioStreamPlayer).playing)


func _run() -> void:
	await _load()
	await _seconds(7.0)
	var presence: PolaroidPresence = _presence()
	_expect(presence != null and presence.playing_count() == 1 and presence.tension_playing_count() == 0, "before the camera: the hum alone")
	var hum: AudioStreamPlayer3D = _hum_player(presence)
	var hum_at: float = hum.get_playback_position() if hum != null else -1.0
	var hum_level_before: float = presence.level_db()

	# ---- She takes the camera.
	var seq: TowerCameraSequence = tower.camera_sequence
	tower.props.polaroid.interact(player)
	await _seconds(0.3)
	_expect(seq.running, "the photography begins")
	_expect(_presence() == presence and _hum_player(presence) == hum and hum.get_playback_position() > hum_at, "the hum goes on: the same player, not restarted (%.2f s -> %.2f s in its file)" % [hum_at, hum.get_playback_position() if hum != null else -1.0])
	_expect(presence.tension_playing_count() == 1 and _tension_players().size() == 1, "the tension comes in: one player")
	var levels: Array[float] = []
	for i: int in 12:
		levels.append(presence.tension_level_db())
		await _seconds(0.25)
	var rising: bool = true
	for i: int in range(1, levels.size()):
		rising = rising and levels[i] >= levels[i - 1] - 0.05
	_expect(levels[0] < presence.tension_db - 6.0 and rising and levels[levels.size() - 1] > presence.tension_db - 1.5, "it rises from quiet to its level without a jump (%.1f to %.1f dB)" % [levels[0], levels[levels.size() - 1]])
	await _seconds(6.0)
	_expect(presence.level_db() < hum_level_before + 0.5 and presence.level_db() > hum_level_before + presence.hum_under_tension_db - 1.0, "the hum settles a little under it (%.1f dB, was %.1f)" % [presence.level_db(), hum_level_before])

	# ---- Pause.
	var tension: AudioStreamPlayer = _tension_players()[0] as AudioStreamPlayer
	hum = _hum_player(presence)
	get_tree().paused = true
	await get_tree().process_frame
	var t_before: float = tension.get_playback_position()
	var h_before: float = hum.get_playback_position()
	await get_tree().create_timer(1.0, true).timeout
	_expect(absf(tension.get_playback_position() - t_before) < 0.05 and absf(hum.get_playback_position() - h_before) < 0.05, "pausing holds both (tension %.2f -> %.2f, hum %.2f -> %.2f)" % [t_before, tension.get_playback_position(), h_before, hum.get_playback_position()])
	get_tree().paused = false
	await _seconds(0.5)
	_expect(presence.tension_playing_count() == 1 and presence.playing_count() >= 1, "and both go on after it")

	# ---- The photography released some other way: both fade, the node ends, nothing left.
	seq.release()
	await _seconds(PolaroidPresence.FADE_OUT + 0.4)
	_expect(not is_instance_valid(presence) or (presence.playing_count() == 0 and presence.tension_playing_count() == 0), "the photography ended without the cut to black: both fade out")
	await _seconds(PolaroidPresence.DUCK_RELEASE + 0.5)
	_expect(not is_instance_valid(presence) and _tension_players().is_empty(), "and the presence is over, nothing left playing")

	# ---- Unloaded in the middle.
	await _load()
	await _seconds(3.0)
	tower.props.polaroid.interact(player)
	await _seconds(2.0)
	_expect(_presence() != null and _presence().tension_playing_count() == 1, "(again: the camera taken, the tension in)")
	level.queue_free()
	level = null
	await get_tree().process_frame
	await get_tree().process_frame
	var left: Array[Node] = get_tree().root.find_children("Tension_*", "AudioStreamPlayer", true, false)
	_expect(left.is_empty() and get_tree().root.find_children("PolaroidPresence", "", true, false).is_empty(), "unloaded in the middle: nothing of the hum or the tension is left")


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
	else:
		test_failed = true
		push_error("FAIL - " + message)
		print("FAIL - ", message)
