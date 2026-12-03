extends Node

## The hum round Sophia's Polaroid (`PolaroidPresence`, begun by `TowerGroundEncounter`): nothing before the ground floor's encounter; after it, they begin only once the disturbance is over (the
## running, the scream and the shutter have all been heard and the shutter's sound has ended), at the camera upstairs, muffled through the floor while she is downstairs and clear in the cabin (one bus, its muffle gliding with her, nothing switched), the whispers not used
## under the hum; there is one presence, never two; it goes on through the cabin's photography (the tension joining it) and ends at the cut to black after it; a game loaded with the encounter over and the cabin not yet played has it at once, one loaded
## after the cabin never has it. Run it as a scene; it quits by itself with a non-zero exit code on failure.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_polaroid_presence_smoke"
const TEST_SCENE_PATH: String = "res://scenes/levels/signal_tower_playtest.tscn"
const TIME_SCALE: float = 2.0

var test_failed: bool = false
var level: Node3D = null
var tower: SignalTowerBuilder = null
var player: CharacterBody3D = null
var encounter: TowerGroundEncounter = null
var events: Array[StringName] = []
var clocks: Dictionary = {}


func _ready() -> void:
	DoorController.approach_enabled = false
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	Engine.time_scale = TIME_SCALE
	await _run()
	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	print("POLAROID_PRESENCE_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _load(flags: Dictionary, player_at: Vector3 = Vector3(30.0, 1.1, 30.0), door_open: bool = false) -> void:
	if level != null:
		level.queue_free()
		await get_tree().process_frame
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, TEST_SCENE_PATH, "presence_start", "SAVE_LOCATION_DREAM_INTRO")
	for key: StringName in flags:
		SaveManager.set_state_value(&"puzzles", key, flags[key])
	if door_open:
		SaveManager.set_state_value(&"doors", &"signal_tower_front_door", {"is_open": true, "is_locked": false, "key_side": 0, "signed_open_angle_degrees": 78.0})
	level = Node3D.new()
	add_child(level)
	var ground: StaticBody3D = StaticBody3D.new()
	var ground_shape: CollisionShape3D = CollisionShape3D.new()
	var ground_box: BoxShape3D = BoxShape3D.new()
	ground_box.size = Vector3(120.0, 1.0, 120.0)
	ground_shape.shape = ground_box
	ground_shape.position = Vector3(0.0, -0.5, 0.0)
	ground.add_child(ground_shape)
	level.add_child(ground)
	tower = (load("res://scenes/levels/signal_tower.tscn") as PackedScene).instantiate() as SignalTowerBuilder
	level.add_child(tower)
	player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as CharacterBody3D
	level.add_child(player)
	player.global_position = player_at
	var setup: PlayTestSetup = PlayTestSetup.new()
	setup.player = player
	level.add_child(setup)
	for i: int in 12:
		await get_tree().physics_frame
	encounter = tower.ground_encounter
	events.clear()
	clocks.clear()
	encounter.audio_event.connect(func(event: StringName) -> void:
		events.append(event)
		clocks[event] = encounter._cl_t
	)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _until(condition: Callable, frames: int = 2400) -> bool:
	for i: int in frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return bool(condition.call())


func _presences() -> int:
	return tower.find_children("PolaroidPresence*", "", true, false).size()


func _run() -> void:
	# 1. A new game, the tower untouched: no presence.
	await _load({})
	await _frames(60)
	_expect(_presences() == 0 and encounter.presence == null, "before the encounter there is no hum")

	# 2. The encounter played through: the running, the scream, the shutter, and only then the presence.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 2, &"tower_ground_push": 4}, Vector3(30.0, 1.1, 30.0), true)
	_expect(_presences() == 0, "the jacket not yet found: still nothing upstairs")
	var light: Node = player.flashlight_controller
	light.set("startup_flicker_enabled", false)
	light.set("flashlight_on", true)
	player.global_position = tower.to_global(Vector3(-0.6, 0.1, 1.0))
	await _frames(8)
	# The wardrobe: E takes hold of its right door, and the mouse opens it (pixels of `screen_relative`, to the right) until the jacket is seen; the sounds upstairs follow.
	encounter.press_wardrobe(player)
	await _until(func() -> bool: return encounter.is_gripping_wardrobe(), 3000)
	var open_wardrobe: Callable = func() -> bool:
		encounter.drag_wardrobe(12.0)
		return encounter.reveal_fired
	await _until(open_wardrobe, 3000)
	# The game's own clock (scaled), from the first footfall: when the shutter is heard and when the presence first sounds.
	var st: Dictionary = {"t": -1.0, "shutter": -1.0, "start": -1.0, "before_end": false}
	var ok: bool = await _until(func() -> bool:
		if events.has(&"steps") and float(st["t"]) < 0.0:
			st["t"] = 0.0
		elif float(st["t"]) >= 0.0:
			st["t"] = float(st["t"]) + get_physics_process_delta_time()
		if events.has(&"shutter") and float(st["shutter"]) < 0.0:
			st["shutter"] = float(st["t"])
		if encounter._cl_running and _presences() > 0:
			st["before_end"] = true
		if float(st["start"]) < 0.0 and encounter.presence != null and is_instance_valid(encounter.presence) and encounter.presence.playing_count() > 0:
			st["start"] = float(st["t"])
		return float(st["start"]) >= 0.0, 6000)
	_expect(ok and events.has(&"steps") and events.has(&"scream") and events.has(&"shutter"), "the presence begins after the running, the scream and the shutter (%s)" % str(events))
	var shutter_heard_until: float = float(st["shutter"]) + PolaroidShutterSound.length()
	_expect(not bool(st["before_end"]) and float(st["start"]) >= TowerGroundEncounter.CLIMAX_END_AT + TowerGroundEncounter.PRESENCE_AFTER_END - 0.1 and float(st["start"]) > shutter_heard_until + 0.5, "and only once they are over: the shutter at %.2f s, its sound over at %.2f s, the hum begins at %.2f s" % [float(st["shutter"]), shutter_heard_until, float(st["start"])])
	var presence: PolaroidPresence = encounter.presence
	var camera_at: Vector3 = encounter._polaroid_at()
	_expect(presence.global_position.distance_to(camera_at) < 0.01, "it is at Sophia's camera upstairs (%s)" % str(presence.global_position))
	_expect(presence.current_bus() == PolaroidPresence.BUS and presence.muffle() > 0.9, "heard from downstairs through the floor: its own bus, all but fully muffled (%.2f)" % presence.muffle())
	await get_tree().create_timer(7.0).timeout
	var hum: float = presence.level_db(&"hum")
	_expect(presence.playing_count() == 1 and hum > PolaroidPresence.VOLUME_DB - 1.0, "the hum alone is playing once swelled (%.1f dB as set; %d player)" % [hum, presence.playing_count()])
	_expect(presence.level_db(&"whispers") <= PolaroidPresence.SILENT_DB and presence.find_children("*", "AudioStreamPlayer3D", true, false).size() == 2, "and no whispers: the presence has only the hum's two loop players")
	# Only one, whatever asks for it again.
	encounter._begin_presence(0.0)
	await _frames(4)
	_expect(_presences() == 1, "asked again, there is still one presence (%d)" % _presences())
	# Up in the cabin: as it is.
	player.global_position = tower.to_global(Vector3(0.0, SignalTowerBuilder.BASE_HEIGHT + 1.0, 0.4))
	await get_tree().create_timer(1.0).timeout
	_expect(presence.current_bus() == PolaroidPresence.BUS and presence.muffle() < 0.1, "in the cabin it is heard clear, on the same bus (muffle %.2f)" % presence.muffle())
	# The hum's loop: one cross-fade (16.6 s of body) without a gap.
	var quiet_frames: int = 0
	var elapsed: float = 0.0
	while elapsed < 17.0 / TIME_SCALE + 6.0:
		await get_tree().process_frame
		elapsed += get_process_delta_time() / TIME_SCALE
		if presence.level_db(&"hum") < -20.0:
			quiet_frames += 1
	_expect(quiet_frames == 0, "it keeps on across its loop with no drop (%d quiet frames)" % quiet_frames)

	# 3. The photography begins: the presence goes on (the same one, the hum not restarted) and the tension joins it; it is not begun a second time.
	var sequence: TowerCameraSequence = tower.get_node("CameraSequence") as TowerCameraSequence
	# The player uses the camera on the sill (the real interaction: it starts the photography).
	var polaroid: TowerPolaroid = tower.props.polaroid
	player.global_position = polaroid.global_position + Vector3(0.0, -0.4, 0.9)
	player.velocity = Vector3.ZERO
	await _frames(6)
	_expect(polaroid.can_interact(player), "the camera is offered on the sill")
	polaroid.interact(player)
	await _until(func() -> bool: return sequence.running, 120)
	_expect(sequence.running, "using it begins the photography")
	await _frames(30)
	_expect(is_instance_valid(presence) and _presences() == 1 and not presence.stopping and presence.playing_count() >= 1 and presence.tension_on, "when the photography begins the hum goes on and the tension joins it")
	encounter._begin_presence(0.0)
	await _frames(10)
	_expect(_presences() == 1, "and it is not begun a second time during it")

	# 4. A game saved after the encounter, the cabin not yet played: it is there from the start; after the cabin, never.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 4, &"tower_ground_push": 4})
	await _frames(30)
	_expect(_presences() == 1 and not encounter.climax_started, "loaded after the encounter, the presence is there (and nothing of the disturbance replays)")
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 4, &"tower_ground_push": 4, &"fig_tower_cinematic_done": true})
	await _frames(30)
	_expect(_presences() == 0, "loaded after the cabin has been played, there is none")
	# Leaving the scene takes it with it.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 4, &"tower_ground_push": 4})
	await _frames(20)
	var gone: PolaroidPresence = encounter.presence
	level.queue_free()
	level = null
	await _frames(3)
	_expect(not is_instance_valid(gone), "leaving the scene stops it")


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		test_failed = true
		print("FAIL: ", message)
