extends Node

## The restored camp's last part, after Tape 3 (the North Trail's finale), in the real dream intro, as a player plays it:
##   - loaded in the middle of it (`fig_clearing_tape_done`, the token not yet down): the camp is dark (the fire and the lantern out), the recorder still, nothing plays again (no tape, no caption), the album
##     cannot be opened; the shadow sits on its bench at Table B, the token in its hand; the player has the view and the controls, the flashlight's key works (the light weak, flickering) and the game can be saved;
##   - nothing turns her to it: it waits, however long, wherever she goes (walked far away and back, it is still there and the phase unchanged);
##   - the light switched off and aimed at it: nothing; switched on and aimed at it through a wall (a box put between): nothing; the view on it with the light pointing away (the beam's own direction counts): nothing;
##   - aimed at it with the light on: after a moment she is held (REVEAL), saving is blocked, her view goes to it; it flickers away, the token falls, she has everything back; the token is the one collectible
##     (`juliana_ficha`), once; the scene is saved as over and the tape is not played again; loaded again, the token lies on the table, once, and nothing plays.
## Run it as a scene; it quits by itself with a non-zero exit code on failure.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_finale_shadow_smoke"
const RESTORED: Dictionary = {
	&"fig_departure_done": true, &"js_lockbox_open": true, &"fig_camp_altered": true, &"tower_ground_state": 4, &"tower_ground_push": 4,
	&"fig_tower_cinematic_done": true, &"fig_tower_wake_done": true, &"fig_tower_photo_granted": true, &"fig_clearing_why_said": true,
}

var test_failed: bool = false
var level: Node = null
var player: CharacterBody3D = null
var clearing: FigClearingSequence = null
var torch: Node = null


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	GameSettings.set_captions_enabled(true, false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	await _run()
	SaveManager.delete_slot(1)
	print("FINALE_SHADOW_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _load(flags: Dictionary) -> void:
	if level != null:
		level.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	CaptionManager.clear()
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "finale_shadow", "SAVE_LOCATION_DREAM_INTRO")
	for key: StringName in flags:
		SaveManager.set_state_value(&"puzzles", key, flags[key])
	for item: StringName in [&"photo_sophia", &"brass_signal_key", &"flashlight"]:
		SaveManager.set_state_value(&"collectibles", item, true)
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
	torch = player.flashlight_controller
	if not player.has_inventory_item("flashlight"):
		player.call("add_inventory_item", "flashlight") if player.has_method("add_inventory_item") else null
	torch.call("set_flashlight_input_enabled", true)
	await _seconds(1.2)


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Stands the player at `at` (on the ground) for a few frames.
func _stand(at: Vector3) -> void:
	for i: int in 12:
		player.global_position = at
		player.velocity = Vector3.ZERO
		await get_tree().physics_frame


## Turns the view to `point` (and the light follows it, as the player's own beam does).
func _look_at(point: Vector3) -> void:
	var aim: Vector2 = clearing._look_angles(player, player.movement_controller, point)
	var yaw_now: float = float(player.movement_controller.get("look_yaw"))
	player.movement_controller.set("look_yaw", yaw_now + wrapf(aim.x - yaw_now, -180.0, 180.0))
	player.movement_controller.set("look_pitch", aim.y)


## Keeps the view on `point` for `seconds`, returning whether the sequence left SHADOW meanwhile.
func _hold_on(point: Vector3, seconds: float) -> bool:
	var left: float = seconds
	while left > 0.0:
		_look_at(point)
		await get_tree().process_frame
		left -= get_process_delta_time()
		if clearing.stage != FigClearingSequence.Stage.SHADOW:
			return true
	return false


## A place on the ground `metres` from the shadow, toward the camp's fire side (on Table B's line), at the player's height.
func _spot_near(metres: float) -> Vector3:
	var figure: Vector3 = clearing._figure.global_position
	var away: Vector3 = (clearing.album.global_position - figure)
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	var at: Vector3 = figure + away * metres
	at.y = player.global_position.y
	return at


func _run() -> void:
	# ---- Loaded after the tape, the shadow not found yet.
	await _load(RESTORED.merged({FigClearingSequence.KEY_TAPE_DONE: true}))
	await _seconds(0.5)
	var figure: SeatedFigure = clearing._figure
	_expect(clearing.stage == FigClearingSequence.Stage.SHADOW and figure != null and figure.visible, "loaded after the tape: the shadow sits on its bench, waiting (stage %s)" % FigClearingSequence.Stage.keys()[clearing.stage])
	_expect(not clearing.fire.is_lit and clearing.dressing.lights_out and not clearing.recorder.is_turning() and CaptionManager._shown_key.is_empty(), "the camp is dark, the recorder still, nothing plays again")
	_expect(not clearing.album.interaction_enabled and clearing.tape_player.current_tape() == &"", "the album cannot be opened again and the recorder offers nothing")
	var ficha: Collectible = clearing._ficha
	_expect(ficha != null and ficha.visible and not ficha.pickup_enabled and level.find_children("*", "Collectible", true, false).filter(func(n: Node) -> bool: return (n as Collectible).item_id == "juliana_ficha").size() == 1, "the token is in its hand, one of it, not to be taken yet")
	_expect(not player.view_locked and not player.scripted_flashlight and player.can_manual_save(), "the player is free and can save")
	_expect(bool(torch.get("scripted_keeps_key")) and not bool(torch.get("toggle_locked")), "the flashlight's key works; the light is the weak one")

	# ---- Nothing turns her, however long; walked away and back, it waits.
	var start: Vector3 = _spot_near(4.0)
	await _stand(start)
	_look_at(clearing.album.global_position)
	var yaw0: float = float(player.movement_controller.get("look_yaw"))
	await _seconds(3.0)
	_expect(clearing.stage == FigClearingSequence.Stage.SHADOW and absf(float(player.movement_controller.get("look_yaw")) - yaw0) < 0.5, "nothing turns her to it (3 s, her view unchanged)")
	await _stand(_spot_near(35.0))
	await _seconds(2.0)
	await _stand(start)
	_expect(clearing.stage == FigClearingSequence.Stage.SHADOW and clearing._figure == figure and figure.visible, "walked far away and back: it is still there")

	# ---- The light off: nothing.
	torch.set("flashlight_on", false)
	await get_tree().process_frame
	var found: bool = await _hold_on(clearing.shadow_point(), 1.5)
	_expect(not found and not torch.visible, "with the light switched off, looking at it finds nothing")

	# ---- On, but pointing away (the view on it, the beam elsewhere): nothing.
	torch.set("flashlight_on", true)
	torch.set("scripted_aim_on", true)
	torch.set("scripted_aim_speed", 20.0)
	torch.set("scripted_aim_direction", (clearing.album.global_position - player.global_position).normalized())
	found = await _hold_on(clearing.shadow_point(), 1.2)
	_expect(not found and torch.visible, "with the light on but its beam pointing away, nothing (the beam's own direction counts, not the view)")
	torch.set("scripted_aim_on", false)

	# ---- Through a wall: nothing.
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(3.0, 3.0, 0.2)
	shape.shape = box
	wall.add_child(shape)
	level.add_child(wall)
	var eye: Vector3 = player.movement_controller.camera.global_position
	var mid: Vector3 = eye.lerp(clearing.shadow_point(), 0.5)
	wall.global_transform = Transform3D(Basis.looking_at((clearing.shadow_point() - eye).normalized(), Vector3.UP), mid)
	await get_tree().physics_frame
	found = await _hold_on(clearing.shadow_point(), 1.5)
	_expect(not found, "with something solid between the light and it, nothing")
	wall.queue_free()
	await get_tree().physics_frame

	# ---- Found.
	var aimed_at: int = Time.get_ticks_msec()
	found = await _hold_on(clearing.shadow_point(), 3.0)
	var took: float = (Time.get_ticks_msec() - aimed_at) / 1000.0
	_expect(found and clearing.stage == FigClearingSequence.Stage.REVEAL, "the light on and its beam on it: she finds it (%.2f s)" % took)
	_expect(took >= clearing.discover_hold_seconds - 0.05 and took < 1.6, "after a moment of recognition, not at once (%.2f s)" % took)
	_expect(player.view_locked and not player.can_manual_save() and bool(torch.get("toggle_locked")), "she is held, the key and saving taken")
	# The tension string starts with the finding, once.
	var tension: AudioStreamPlayer = clearing.get_node_or_null("ShadowTension") as AudioStreamPlayer
	_expect(tension != null and tension.playing and tension.stream != null and tension.stream.resource_path.ends_with("placeholder_tension_string.mp3"), "the tension string starts with the finding")
	_expect(clearing.find_children("ShadowTension*", "AudioStreamPlayer", false, false).size() == 1, "and only once")
	var waited: float = 0.0
	while clearing.stage != FigClearingSequence.Stage.DONE and waited < 20.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_expect(clearing.stage == FigClearingSequence.Stage.DONE and clearing._figure == null, "it flickers away and the scene ends (%.1f s)" % waited)
	_expect(waited > 2.8 and waited < 4.4, "the whole moment, from the finding to her control back, takes about 3.5 s (%.2f s)" % waited)
	await _seconds(0.8)
	_expect(clearing.get_node_or_null("ShadowTension") == null, "and the tension string is over (or faded out) by then: it does not run on")
	ficha = clearing._ficha
	_expect(ficha != null and ficha.pickup_enabled and ficha.global_position.distance_to(clearing.token_landing()) < 0.01, "the token lies on the table, to be taken")
	_expect(not player.view_locked and player.can_manual_save() and not bool(torch.get("toggle_locked")) and not bool(torch.get("scripted_keeps_key")), "and she has everything back")
	_expect(bool(SaveManager.get_state_value(&"puzzles", FigClearingSequence.KEY_RECORDING_DONE, false)), "the scene is saved as over")
	var tokens: int = level.find_children("*", "Collectible", true, false).filter(func(n: Node) -> bool: return (n as Collectible).item_id == "juliana_ficha").size()
	_expect(tokens == 1, "exactly one token (%d)" % tokens)

	# ---- Loaded after it: the token on the table, once; nothing plays; no shadow.
	await _load(RESTORED.merged({FigClearingSequence.KEY_TAPE_DONE: true, FigClearingSequence.KEY_RECORDING_DONE: true}))
	await _seconds(0.5)
	tokens = level.find_children("*", "Collectible", true, false).filter(func(n: Node) -> bool: return (n as Collectible).item_id == "juliana_ficha").size()
	_expect(clearing.stage == FigClearingSequence.Stage.DONE and clearing._figure == null and tokens == 1 and CaptionManager._shown_key.is_empty() and not player.view_locked, "loaded after it: the token on the table, once, nothing plays (%d tokens)" % tokens)

	# ---- Saved in SHADOW with the light off: loaded, the light is still off and the key turns it on (weak).
	await _load(RESTORED.merged({FigClearingSequence.KEY_TAPE_DONE: true}))
	torch.set("flashlight_on", false)
	await _seconds(0.3)
	_expect(not torch.visible, "loaded in SHADOW with the light off: it stays off")
	torch.call("player_toggle")
	await _seconds(0.3)
	_expect(bool(torch.get("flashlight_on")) and torch.visible and float(torch.get("light_energy")) < float(torch.get("_base_energy")) * 0.4, "the key turns it on, weak")


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
	else:
		test_failed = true
		push_error("FAIL - " + message)
		print("FAIL - ", message)
