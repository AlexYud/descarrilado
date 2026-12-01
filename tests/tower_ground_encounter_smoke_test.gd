extends Node

## "The Barricade" (`TowerGroundEncounter`) on the signal tower's ground floor: it does nothing before the forest loop or after the tower has been played; after the loop it barricades the door (a barrel and a stool against it, the door's own knobs
## offering nothing, the hand offered instead), four presses (the try and three shoves) force it with the furniture moving as the door does, the room is disturbed, the eye is offered at the gap under the desk, the look is held until the
## flashlight key is pressed, the reveal needs real light on the jacket and happens once, the climax's sounds come in order from above, and the flashlight and the view come back exactly as they were, in every flashlight state, on interruption, on
## backing away and on a reload at any stage.
## Run it as a scene; it quits by itself with a non-zero exit code on failure. Game time runs fast.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_tower_ground_smoke"
const TEST_SCENE_PATH: String = "res://scenes/levels/signal_tower_playtest.tscn"
const TIME_SCALE: float = 4.0

var test_failed: bool = false
var level: Node3D = null
var tower: SignalTowerBuilder = null
var player: CharacterBody3D = null
var encounter: TowerGroundEncounter = null
var events: Array[StringName] = []
## The upstairs clock (seconds) at which each beat fired.
var clocks: Dictionary = {}


func _ready() -> void:
	DoorController.approach_enabled = false
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	Engine.time_scale = TIME_SCALE
	await _run()
	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	print("TOWER_GROUND_ENCOUNTER_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


## A fresh game with the given saved facts, the tower and the player (outside, far: the encounter arms only when nobody is near).
func _load(flags: Dictionary, player_at: Vector3 = Vector3(30.0, 1.1, 30.0), door_open: bool = false) -> void:
	if level != null:
		level.queue_free()
		await get_tree().process_frame
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, TEST_SCENE_PATH, "tower_ground_start", "SAVE_LOCATION_DREAM_INTRO")
	GameSettings.set_captions_enabled(true, false)
	for key: StringName in flags:
		SaveManager.set_state_value(&"puzzles", key, flags[key])
	# A real save also holds the door's own state (it persists by itself).
	if door_open:
		SaveManager.set_state_value(&"doors", &"signal_tower_front_door", {"is_open": true, "is_locked": false, "key_side": 0, "signed_open_angle_degrees": 78.0})
	# A door pushed at least once was unlocked first (the brass key; it stays in the lock): saved shut and unlocked.
	elif int(flags.get(&"tower_ground_push", 0)) > 0:
		SaveManager.set_state_value(&"doors", &"signal_tower_front_door", {"is_open": false, "is_locked": false, "key_side": 1, "signed_open_angle_degrees": 78.0})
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


## Waits (in frames) until `condition` holds; false on timeout.
func _until(condition: Callable, frames: int = 2400) -> bool:
	for i: int in frames:
		if bool(condition.call()):
			return true
		await get_tree().process_frame
	return bool(condition.call())


func _near_door() -> void:
	player.global_position = tower.to_global(Vector3(-0.2, 0.1, 5.0))
	player.velocity = Vector3.ZERO
	await _frames(8)


func _light() -> SpotLight3D:
	return player.flashlight_controller as SpotLight3D


func _state() -> int:
	return int(SaveManager.get_state_value(&"puzzles", &"tower_ground_state", 0))


func _barrel() -> Node3D:
	return tower.props.get_node("RelayRoom/Barrel") as Node3D


func _stool() -> Node3D:
	return tower.props.get_node("HeadQuarters/StoolA") as Node3D


func _door_angle() -> float:
	return absf(tower.lower_door.hinge.rotation_degrees.y - tower.lower_door.closed_rotation_degrees.y)


func _lane_free() -> bool:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.6
	query.shape = capsule
	query.exclude = [player.get_rid()]
	# Through the door and into the room, the way a player walks (round the stool that lies there).
	for point: Vector2 in [Vector2(-0.95, 2.45), Vector2(-0.95, 2.1), Vector2(-0.85, 1.75), Vector2(-0.65, 1.4), Vector2(-0.4, 1.1), Vector2(-0.4, 0.8)]:
		query.transform = Transform3D(Basis.IDENTITY, tower.to_global(Vector3(point.x, 0.9, point.y)))
		var hits: Array[Dictionary] = tower.get_world_3d().direct_space_state.intersect_shape(query, 1)
		if not hits.is_empty():
			return false
	return true


func _run() -> void:
	# 1. Before Sophia's photograph and the key: the tower is as it always was (its door locked).
	await _load({})
	await get_tree().create_timer(1.5).timeout
	_expect(encounter != null and encounter.state == TowerGroundEncounter.State.DORMANT and _state() == 0, "before Photo 2 and the key the encounter is dormant")
	_expect(encounter.door_interactable == null and encounter.jacket == null, "and has made nothing: no barricade interaction, no jacket")
	_expect(not tower.lower_door.is_open and _door_angle() < 0.01, "the door is the plain door")
	var knob: DoorKnobInteractable = tower.lower_door.find_children("*", "DoorKnobInteractable", true, false)[0] as DoorKnobInteractable
	_expect(knob.door_controller == tower.lower_door and knob.can_interact(player), "whose knobs offer the door as always")
	_expect(is_equal_approx(_barrel().position.x, -1.7) and tower.props.get_node("HeadQuarters/StoolB").rotation_degrees.z == 0.0, "the room's furniture is where it was built")
	_expect(get_tree().get_nodes_in_group(SophiaJacket.GROUP).is_empty(), "there is no jacket anywhere in the tower")

	# 2. After Sophia's photograph has been read, with nobody near: it arms (and so no one sees it happen).
	SaveManager.set_state_value(&"puzzles", &"fig_departure_done", true)
	await _until(func() -> bool: return encounter.state == TowerGroundEncounter.State.BARRICADED, 200)
	_expect(encounter.state == TowerGroundEncounter.State.BARRICADED and _state() == 1, "after Photo 2, with the player away, it barricades the door (saved)")
	_expect(not tower.lower_door.is_open and knob.door_controller == null and not knob.can_interact(player), "the door's own knobs offer nothing now")
	_expect(encounter.door_interactable != null and encounter.door_interactable.icon_kind == &"hand" and encounter.door_interactable.prompt_text == "PROMPT_LOCKED", "the hand is offered at the door: it is locked")
	var wedge: Vector3 = _stool().position
	_expect(is_equal_approx(wedge.x, TowerGroundEncounter.STOOL_WEDGE.x) and is_equal_approx(wedge.z, TowerGroundEncounter.STOOL_WEDGE.y), "a stool is wedged behind the barrel")
	_expect(_barrel().position.z > 1.6 and _barrel().position.x > -0.9, "the barrel stands against the door (%.2f, %.2f)" % [_barrel().position.x, _barrel().position.z])
	_expect(not _lane_free(), "so that nobody can walk in")
	var cabinet: WoodCabinet = tower.props.get_node("RelayRoom/RelayCabinet") as WoodCabinet
	_expect(cabinet.left_door.is_open and cabinet.right_door.is_open, "the cabinet's doors stand part open (it is full of coils: no one could hide in it)")
	_expect(tower.props.get_node("HeadQuarters/StoolB").rotation_degrees.z > 45.0 and tower.props.get_node("RelayRoom").get_node_or_null("DragMarks") != null, "a stool lies over and the floor is scuffed")
	var group: Array[Node] = get_tree().get_nodes_in_group(SophiaJacket.GROUP)
	_expect(group.size() == 1 and (group[0] as Node3D).get_meta(&"state", &"") == SophiaJacket.TORN_STATE, "one torn jacket, Sophia's, lies far under the workbench (and no other jacket exists)")
	_expect(tower.props.desk_drawer != null and not tower.props.desk_drawer.is_open, "the drawer above it is shut")
	var letter: Node3D = tower.props.ground_items.get(&"sophia_note") as Node3D
	_expect(letter != null and not letter.visible and letter.process_mode == Node.PROCESS_MODE_DISABLED, "the folded letter that lay on the workbench is gone from it: the room says someone hid there")

	# The jacket is hidden by the workbench itself: from no standing eye in the room is there a sight line to it that enters the space under the bench by an opening (the aisle side is closed by the tarpaulin
	# from `BENCH_TARP_FROM` to the foot, to 0.12 m over the floor, and under the aprons only 0.79 m is open; the wall side and the foot end are boarded up).
	var bench: Node3D = tower.props.get_node("HeadQuarters/Workbench") as Node3D
	var jacket_local: Vector3 = bench.to_local((group[0] as Node3D).global_position)
	_expect(absf(jacket_local.x) < 0.2 and jacket_local.z > 0.0 and jacket_local.z < 0.5 and jacket_local.y < 0.1, "the jacket lies deep under the bench, a metre and a half from the open end (%s)" % str(jacket_local))
	_expect(SignalTowerProps.BENCH_LENGTH > 1.7 and SignalTowerProps.BENCH_LENGTH < 2.01 and SignalTowerProps.BENCH_CLEAR > 0.7, "the bench is %.2f m long and %.2f m deep with %.2f m clear under it" % [SignalTowerProps.BENCH_LENGTH, SignalTowerProps.BENCH_DEPTH, SignalTowerProps.BENCH_CLEAR])
	var seen_standing: int = 0
	var seen_crouching: int = 0
	for height: float in [1.6, 1.0]:
		for ex: float in range(-24, -4):
			for ez: float in range(-16, 19):
				var eye: Vector3 = Vector3(float(ex) * 0.1, height, float(ez) * 0.1)
				for target: Vector3 in [jacket_local + Vector3(0.0, 0.06, 0.0), jacket_local + Vector3(0.0, 0.03, 0.18), jacket_local + Vector3(0.0, 0.03, -0.18)]:
					if _bench_opening_entry(eye, target):
						if height > 1.5:
							seen_standing += 1
						else:
							seen_crouching += 1
	_expect(seen_standing == 0, "from standing height no sight line from the aisle reaches the jacket (%d did)" % seen_standing)
	print("info - crouching (1.0 m) sight lines that pass an opening: ", seen_crouching)

	# 3. The three presses at the door: the key and the try, the push to a gap, the last shove.
	await _near_door()
	# Locked: without the key it rattles and stays locked; the brass key (from the camp's lockbox) unlocks it, and it stays shut, held from inside.
	encounter.press_door(player)
	await _until(func() -> bool: return not tower.lower_door.is_busy(), 600)
	_expect(tower.lower_door.is_locked and encounter.push_stage == 0 and _door_angle() < 0.3, "without the key the door rattles and stays locked")
	var key: Collectible = (load("res://scenes/objects/signal_tower/brass_signal_key.tscn") as PackedScene).instantiate() as Collectible
	level.add_child(key)
	key.interact(player)
	player.inspect_controller.close(false)
	player.inventory_ui_controller.close()
	await _frames(4)
	_expect(encounter.door_interactable.can_interact(player) and encounter.door_interactable.prompt_text == "PROMPT_UNLOCK", "with the key: 'unlock'")
	encounter.press_door(player)
	await _frames(2)
	await _until(func() -> bool: return not tower.lower_door.is_busy(), 1200)
	_expect(not tower.lower_door.is_locked and not tower.lower_door.is_open and _door_angle() < 0.3 and encounter.push_stage == 0 and encounter.state == TowerGroundEncounter.State.BARRICADED, "the key unlocks the door; it stays shut (the barricade is still to be forced)")
	_expect(not player.has_inventory_item("brass_signal_key"), "the key stays in the lock")
	# Stage 1 is one press: the same press goes on from the key to the handle and the cautious push.
	events.clear()
	await _until(func() -> bool: return encounter.busy, 120)
	_expect(encounter.busy, "the same press goes on from the key into the try (no second press for the handle)")
	_expect(not encounter.door_interactable.can_interact(player), "while it goes on the door offers nothing (no second press, no skipped stage)")
	var try_peak: Array[float] = [0.0]
	var watch_try: Callable = func() -> bool:
		try_peak[0] = maxf(try_peak[0], _door_angle())
		return not encounter.busy
	await _until(watch_try, 1800)
	_expect(encounter.push_stage == 1 and absf(_door_angle() - TowerGroundEncounter.ANGLES[1]) < 0.3 and try_peak[0] > TowerGroundEncounter.ANGLES[1] + 1.5, "she tries the handle and leans in: the leaf yields to %.1f degrees, meets the barricade and settles back to %.1f" % [try_peak[0], _door_angle()])
	_expect(events.has(&"handle") and events.has(&"handle_back") and events.find(&"handle") < events.find(&"push_a") and events.has(&"door_stop") and not events.has(&"scrape_short"), "the handle turns (its own sound) before the push, the knock on the barrel is heard (no generated scrape after it), and the handle springs back (%s)" % str(events))
	_expect(events.count(&"push_a") == 1 and events.count(&"push_b") == 0, "with the first push of the recording heard once")
	_expect(encounter.door_interactable.prompt_text == "PROMPT_TOWER_PUSH_DOOR" and not player.view_locked and not tower.lower_door.is_open, "then it asks to push, and the view is hers again")
	_expect(_ray_on_knob(), "and the handle is under the crosshair at once: the interaction ray, at its usual 2 m, meets the handle's area (no aiming needed)")
	var knob_front: Node3D = tower.lower_door.door_root.get_node("FrontKnobInteractable") as Node3D
	_expect(encounter.door_interactable.get_parent() == tower.lower_door.door_root and encounter.door_interactable.global_position.distance_to(knob_front.global_position) < 0.02, "the hand is on the door's outer handle (a child of the leaf, at the knob)")
	_expect((knob_front.get_node("InteractArea") as Area3D).collision_layer == 0, "and the handle's own volume is out of its way")
	# The flashlight stays on the view's axis in front of the door: the interaction volume round the door is not a wall for its probe.
	player.global_position = tower.to_global(Vector3(-0.955, 0.1, 3.0))
	var forward: Vector3 = tower.global_basis * Vector3(0.0, 0.0, -1.0)
	player.movement_controller.set("look_yaw", rad_to_deg(atan2(-forward.x, -forward.z)))
	player.movement_controller.set("look_pitch", 0.0)
	_light().call("turn_on")
	await _frames(30)
	var flash: Node = player.flashlight_controller
	var view_forward: Vector3 = -player.movement_controller.camera.global_basis.z
	var beam_forward: Vector3 = -(flash as Node3D).global_basis.z
	_expect(float(flash.get("probed_distance")) > 0.6, "at the door the probe sees the door, not the interaction volume in front of it (%.2f m)" % float(flash.get("probed_distance")))
	_expect(rad_to_deg(view_forward.angle_to(beam_forward)) < 25.0, "and the beam points along the view (%.1f degrees off)" % rad_to_deg(view_forward.angle_to(beam_forward)))
	var angles: Array[float] = [_door_angle()]
	var barrels: Array[float] = [_barrel().position.z]
	# Stage 2: the harder push, to a narrow gap; her eyes come to rest on the slit by the leaf's edge, the handle still under them.
	await _near_door()
	encounter.press_door(player)
	await _frames(2)
	await _until(func() -> bool: return not encounter.busy, 2400)
	angles.append(_door_angle())
	barrels.append(_barrel().position.z)
	_expect(encounter.push_stage == 3 and absf(angles[1] - TowerGroundEncounter.ANGLES[3]) < 0.5 and angles[1] > angles[0] + 15.0, "the second press pushes it to a narrow gap (%s degrees)" % str(angles))
	_expect(barrels[1] < barrels[0], "and the barrel is shoved along with it (z %s)" % str(barrels))
	_expect(events.has(&"push_b") and events.has(&"door_stop") and not events.has(&"scrape_long"), "the harder push and the knock are heard, and no scrape of the barrel")
	_expect(_ray_on_knob(), "after the shove the handle's area is still under the crosshair (the third press needs no aiming), and nothing opened by itself")
	var door_eye: Camera3D = player.movement_controller.camera
	var hinge_to_knob: Vector3 = encounter.door_interactable.global_position - tower.lower_door.hinge.global_position
	hinge_to_knob.y = 0.0
	var edge: Vector3 = tower.lower_door.hinge.global_position + hinge_to_knob.normalized() * tower.lower_door.leaf_width
	var edge_on_screen: float = door_eye.unproject_position(Vector3(edge.x, encounter.door_interactable.global_position.y, edge.z)).x
	var knob_on_screen: float = door_eye.unproject_position(encounter.door_interactable.global_position).x
	var middle: float = get_viewport().get_visible_rect().size.x * 0.5
	_expect(absf(edge_on_screen - middle) < absf(knob_on_screen - middle) + 1.0, "and her eyes rest by the gap: the leaf's edge is nearer the middle of the view than the handle (edge %.0f px, handle %.0f px, middle %.0f)" % [edge_on_screen, knob_on_screen, middle])
	_expect(_stool().rotation_degrees.x > -10.0 and _state() == 1, "the stool has not yet gone over, and the door is not open")
	# Saved halfway (a save from before the stages were three, at the old second shove): a reload has the door where it was left, and the next press is the gap.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 1, &"tower_ground_push": 2})
	await _frames(10)
	_expect(encounter.state == TowerGroundEncounter.State.BARRICADED and encounter.push_stage == 2 and absf(_door_angle() - TowerGroundEncounter.ANGLES[2]) < 0.5, "a reload mid-way finds the door at its stage (%.1f degrees), not reset" % _door_angle())
	var reload_knob: DoorKnobInteractable = tower.lower_door.find_children("*", "DoorKnobInteractable", true, false)[0] as DoorKnobInteractable
	_expect(reload_knob.door_controller == null and encounter.door_interactable != null, "and still barricaded")
	await _near_door()
	encounter.press_door(player)
	await _frames(2)
	await _until(func() -> bool: return not encounter.busy, 2400)
	_expect(encounter.push_stage == 3, "the next press is the push to the gap")
	await _near_door()
	encounter.press_door(player)
	await _frames(2)
	await _until(func() -> bool: return not encounter.busy, 3000)
	_expect(encounter.state == TowerGroundEncounter.State.OPENED and _state() == 2 and encounter.push_stage == 4, "the last shove forces it: the door is open (state saved)")
	_expect(events.count(&"push_a") >= 1 and events.count(&"push_b") >= 1, "both of the recording's pushes were used across the presses (A %d, B %d since the reload)" % [events.count(&"push_a"), events.count(&"push_b")])
	_expect(get_tree().get_nodes_in_group(TowerGroundAudio.PUSH_GROUP).is_empty(), "and no push sound is left sounding")
	_expect(tower.lower_door.is_open and absf(_door_angle() - TowerGroundEncounter.ANGLES[4]) < 1.0, "wide enough (%.0f degrees), and saved as an open door" % _door_angle())
	_expect(events.has(&"furniture_fall") and events.has(&"door_stop"), "the stool going over and the leaf against the wall were heard")
	_expect(_stool().rotation_degrees.x < -80.0 and _stool().position.z < 1.1, "the stool lies on its side")
	_expect(_lane_free(), "and the way in is free: a body can walk through the door and into the room")
	var open_knob: DoorKnobInteractable = tower.lower_door.find_children("*", "DoorKnobInteractable", true, false)[0] as DoorKnobInteractable
	_expect(open_knob.door_controller == tower.lower_door, "the door's own knobs are the door's again")
	_expect(not player.view_locked and bool(player.get("movement_held")) == false, "the player is free")

	# 4. A reload after the door was forced: it is open and stays so, nothing resets, nothing replays.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 2, &"tower_ground_push": 4}, Vector3(30.0, 1.1, 30.0), true)
	await _frames(10)
	_expect(encounter.state == TowerGroundEncounter.State.OPENED and _lane_free() and _stool().rotation_degrees.x < -80.0, "a reload after the door was forced has the furniture where it fell")
	_expect(encounter.door_interactable != null and not encounter.door_interactable.can_interact(player), "and no barricade is offered again")
	_expect(encounter.look_interactable != null and encounter.look_interactable.icon_kind == &"eye" and encounter.look_interactable.can_interact(player), "the eye is offered at the workbench's dark underside")

	# 5. The look under the desk, flashlight ON at the start.
	var light: SpotLight3D = _light()
	light.set("flashlight_on", true)
	light.visible = true
	player.global_position = tower.to_global(Vector3(-0.6, 0.1, 1.0))
	await _frames(8)
	var prev_scripted: bool = bool(player.get("scripted_flashlight"))
	encounter.press_look(player)
	await _until(func() -> bool: return encounter.phase == TowerGroundEncounter.Phase.WAIT_F, 3000)
	_expect(encounter.phase == TowerGroundEncounter.Phase.WAIT_F and player.view_locked, "she goes to the workbench, lowers herself and waits, her view held")
	_expect(encounter.flash_level == 0.0 and not light.visible, "her light has gone out: the gap is black")
	_expect(encounter.hint_shown, "and the hint to press the flashlight key is shown")
	_expect(encounter._fill != null and encounter._fill.visible and absf(encounter._fill_level - TowerGroundEncounter.FILL_BEFORE_F) < 0.02 and encounter._fill.light_energy < 0.5, "a faint fill lights the space under the workbench (%.2f)" % encounter._fill.light_energy)
	_expect((encounter._fill.light_cull_mask & TowerGroundEncounter.JACKET_LAYER) == 0 and (encounter.jacket.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).layers == TowerGroundEncounter.JACKET_LAYER, "which does not light the jacket (it stays a dark mass until the flashlight finds it)")
	var camera: Camera3D = player.movement_controller.camera
	_expect(camera.global_position.y - tower.global_position.y < 0.7, "her eye is down at the floor's level (%.2f m)" % (camera.global_position.y - tower.global_position.y))
	var desk: Node3D = encounter._desk()
	var gap_dir: Vector3 = (desk.to_global(TowerGroundEncounter.GAP_FOCUS) - camera.global_position).normalized()
	_expect((-camera.global_basis.z).dot(gap_dir) > 0.93, "looking into the gap")
	var sleeve: Node3D = encounter.hooked_sleeve
	var sleeve_y: float = sleeve.position.y
	var jacket_before: Transform3D = encounter.jacket.global_transform
	await get_tree().create_timer(3.0).timeout
	_expect(encounter.phase == TowerGroundEncounter.Phase.WAIT_F and _state() == 2 and absf(sleeve.position.y - sleeve_y) < 0.0001, "nothing happens by waiting: no reveal until she presses the key")
	var held_events: int = events.size()
	_expect(not events.has(&"scream") and held_events == events.size(), "and no sound from above")
	# Pressing the key: the light comes on and the sleeve slips only when the light is really on it.
	encounter.confirm_flashlight()
	await _until(func() -> bool: return encounter.reveal_fired, 600)
	_expect(encounter.reveal_fired and _state() >= 3, "pressing the key lights the gap and shows the jacket (saved as seen)")
	_expect(encounter.flash_level >= 0.8 and light.visible, "the beam is fully on when she sees it")
	await _until(func() -> bool: return events.has(&"jacket_line"), 600)
	_expect(absf(sleeve.position.y - sleeve_y) < 0.0001 and encounter.jacket.global_transform.is_equal_approx(jacket_before) and not events.has(&"sleeve_slips"), "the jacket does not move (and nothing is heard of it)")
	_expect(not events.has(&"steps"), "nothing happens upstairs while she is speaking")
	var eye_before: Vector3 = camera.global_position
	await _until(func() -> bool: return encounter.phase == TowerGroundEncounter.Phase.LEAN, 1200)
	var lean_start: Vector3 = camera.global_position
	await _until(func() -> bool: return encounter.climax_started, 1200)
	var lean_end: Vector3 = camera.global_position
	var toward: Vector3 = (encounter.jacket.global_position - lean_start)
	toward.y = 0.0
	_expect(lean_end.distance_to(lean_start) > 0.15 and lean_end.distance_to(lean_start) < 0.5 and lean_end.y < lean_start.y + 0.001 and (lean_end - lean_start).dot(toward.normalized()) > 0.1, "after the line she leans in toward the jacket, lower (%.2f m), without taking it" % lean_end.distance_to(lean_start))
	_expect(encounter.phase == TowerGroundEncounter.Phase.RETREAT and not events.has(&"scream"), "the running begins as she is leaning in, and she stops at once (the scream is a second later)")
	await _until(func() -> bool: return encounter.climax_started, 3000)
	await _until(func() -> bool: return not encounter.busy, 1200)
	_expect(not player.view_locked and bool(player.get("scripted_flashlight")) == prev_scripted, "the view is hers again before the sounds are over")
	_expect(bool(light.get("flashlight_on")) and not bool(light.get("_scripted")), "the flashlight is a normal flashlight again (on; the script has let go)")
	await _until(func() -> bool: return events.has(&"shutter"), 4000)
	var order: Array[StringName] = []
	for event: StringName in events:
		if event in [&"jacket_line", &"steps", &"scream", &"sophia_line", &"shutter"]:
			order.append(event)
	_expect(order == [&"jacket_line", &"steps", &"scream", &"sophia_line", &"shutter"], "her words, the running, the scream, 'Sophia?!', and the shutter, in that order (%s)" % str(order))
	_expect(absf(float(clocks[&"steps"])) < 0.1 and absf(float(clocks[&"scream"]) - 1.0) < 0.1 and absf(float(clocks[&"sophia_line"]) - 3.2) < 0.1 and absf(float(clocks[&"shutter"]) - 4.3) < 0.1, "on the one clock: running at 0, the scream at 1.0, her voice at 3.2 (the scream is over), the shutter at 4.3 (%s)" % str(clocks))
	_expect(TowerGroundEncounter.STEPS_FROM.distance_to(TowerGroundEncounter.STEPS_TO) < 2.5 and absf(TowerGroundEncounter.STEPS_FROM.x) < 1.9 and absf(TowerGroundEncounter.STEPS_TO.x) < 1.9 and TowerGroundAudio.region_length(&"steps") < 2.5 and TowerGroundAudio.region_length(&"scream") < 2.5 and PolaroidShutterSound.length() < 2.5, "the running covers about two metres inside the cabin and the clips are short (steps %.2f s, scream %.2f s, shutter %.2f s)" % [TowerGroundAudio.region_length(&"steps"), TowerGroundAudio.region_length(&"scream"), PolaroidShutterSound.length()])
	await _until(func() -> bool: return not encounter._cl_running and not encounter.climax_started, 3000)
	_expect(not encounter._cl_running and get_tree().get_nodes_in_group(TowerGroundAudio.PUSH_GROUP).is_empty() and tower.get_node_or_null("UpstairsSound") == null, "and nothing is left running")
	_expect(_state() == 4 and encounter.state == TowerGroundEncounter.State.DONE, "and it is over (saved)")
	await _until(func() -> bool: return not encounter.climax_started, 1200)
	var count: int = events.size()
	encounter.press_look(player)
	await _frames(20)
	_expect(not encounter.busy and events.size() == count and encounter.look_interactable.can_interact(player) == false, "it never plays again: the eye is not offered and a press does nothing")

	# 6. The same with the flashlight OFF at the start: nothing is switched twice, and it ends on because she pressed the key.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 2, &"tower_ground_push": 4}, Vector3(30.0, 1.1, 30.0), true)
	light = _light()
	light.set("flashlight_on", false)
	player.global_position = tower.to_global(Vector3(-0.6, 0.1, 1.0))
	await _frames(8)
	encounter.press_look(player)
	await _until(func() -> bool: return encounter.phase == TowerGroundEncounter.Phase.WAIT_F, 3000)
	_expect(encounter.phase == TowerGroundEncounter.Phase.WAIT_F and not light.visible and not bool(light.get("flashlight_on")), "with the light off to begin with, the gap is just as black")
	encounter.confirm_flashlight()
	await _until(func() -> bool: return encounter.reveal_fired, 600)
	_expect(encounter.reveal_fired and light.visible, "the key lights it")
	await _until(func() -> bool: return not encounter.busy and encounter.climax_started, 3000)
	_expect(bool(light.get("flashlight_on")) and not bool(light.get("_scripted")) and not player.view_locked, "and the flashlight is on and normal afterwards (she turned it on)")
	_expect(encounter._fill_level == 0.0 and not encounter._fill.visible, "the fill is out again (the flashlight alone lights the cot)")
	await _until(func() -> bool: return not encounter.climax_started, 3000)

	# 7. Giving it up: backing away leaves everything as it was, and the look can be tried again.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 2, &"tower_ground_push": 4}, Vector3(30.0, 1.1, 30.0), true)
	light = _light()
	light.set("flashlight_on", false)
	player.global_position = tower.to_global(Vector3(-0.6, 0.1, 1.0))
	await _frames(8)
	encounter.press_look(player)
	await _until(func() -> bool: return encounter.phase == TowerGroundEncounter.Phase.WAIT_F, 3000)
	encounter.request_back_away()
	await _until(func() -> bool: return not encounter.busy, 1800)
	_expect(not encounter.busy and _state() == 2 and not player.view_locked and not bool(light.get("flashlight_on")) and not bool(light.get("_scripted")) and not encounter.hint_shown, "backing away leaves the light off as it was, the view free, the hint gone, and nothing seen")
	_expect(encounter.look_interactable.can_interact(player) and not encounter.reveal_fired, "and the eye is offered again")
	# Interrupted (the scene leaves the tree mid-look): nothing is left held.
	light.set("flashlight_on", true)
	encounter.press_look(player)
	await _until(func() -> bool: return encounter.phase == TowerGroundEncounter.Phase.WAIT_F, 3000)
	encounter.get_parent().remove_child(encounter)
	await _frames(3)
	_expect(not player.view_locked and not bool(light.get("_scripted")) and bool(player.get("scripted_flashlight")) == prev_scripted and bool(light.get("flashlight_on")), "an interruption in the dark gives back the view and the flashlight (on, as it was)")
	encounter.queue_free()

	# 8. A reload after the jacket has been seen: no scream, nothing again.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 3, &"tower_ground_push": 4})
	await get_tree().create_timer(1.0).timeout
	_expect(encounter.state == TowerGroundEncounter.State.DONE and _state() == 4 and not encounter.climax_started and events.is_empty(), "a game saved while the jacket was being seen does not replay the scream")
	_expect(encounter.jacket != null and encounter.look_interactable.can_interact(player) == false, "the jacket lies far under the cot and the eye is not offered")

	# 9. The tower came first (its cinematic is done): never armed; if it was armed and unfinished, it resolves by itself and plays nothing.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"fig_tower_cinematic_done": true})
	await get_tree().create_timer(1.5).timeout
	_expect(encounter.state == TowerGroundEncounter.State.DORMANT and encounter.door_interactable == null and get_tree().get_nodes_in_group(SophiaJacket.GROUP).is_empty(), "once the tower has been played the ground floor is never barricaded")
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 1, &"tower_ground_push": 1})
	_expect(encounter.state == TowerGroundEncounter.State.BARRICADED, "(an armed game)")
	SaveManager.set_state_value(&"puzzles", &"fig_tower_cinematic_done", true)
	await _until(func() -> bool: return encounter.state == TowerGroundEncounter.State.DONE, 200)
	_expect(encounter.state == TowerGroundEncounter.State.DONE and tower.lower_door.is_open and _lane_free() and events.is_empty(), "the tower played with the door still barricaded: the door is freed and nothing is played")
	_expect(not encounter.look_interactable.can_interact(player), "and no eye is offered afterwards")

	# 10. The exterior route stays open: the ramp is never gated.
	var ramp: StaticBody3D = tower.get_node("StairRamp") as StaticBody3D
	_expect(ramp != null and ramp.get_child_count() > 0 and tower.upper_door != null and not tower.upper_door.is_locked, "the ramp to the cabin and the cabin's door are untouched and open")


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
		return
	test_failed = true
	push_error("FAIL - " + message)
	print("FAIL - ", message)


## Whether the player's own interaction ray (what the prompt reads) meets the door handle's interaction area.
func _ray_on_knob() -> bool:
	var ray: RayCast3D = player.get_node("Head/Camera3D/InteractRay") as RayCast3D
	ray.force_raycast_update()
	var hit: Object = ray.get_collider()
	return hit is Node and (hit as Node).get_parent() == encounter.door_interactable and ray.target_position.length() <= 2.01


## Whether the segment from `eye` to `target` (both in the workbench's frame: X across, the aisle is -X; Z along, the head end is -Z) enters the space under the bench through an opening: over the aisle edge
## (x = -half the depth) where there is no tarpaulin (z before `BENCH_TARP_FROM`: under the valance, y below `BENCH_VALANCE_HEM`; or under the tarpaulin's hem, y below `BENCH_TARP_HEM`), or over the head end (z = -half the length)
## under the aprons within the bench's width.
func _bench_opening_entry(eye: Vector3, target: Vector3) -> bool:
	var half_d: float = SignalTowerProps.BENCH_DEPTH * 0.5
	var half_l: float = SignalTowerProps.BENCH_LENGTH * 0.5
	var best_t: float = INF
	var through: bool = false
	if eye.x < -half_d:
		var t: float = (-half_d - eye.x) / (target.x - eye.x)
		var at: Vector3 = eye.lerp(target, t)
		if t > 0.0 and t < best_t and absf(at.z) <= half_l and at.y >= 0.0:
			best_t = t
			var in_tarp: bool = at.z > SignalTowerProps.BENCH_TARP_FROM and at.z < SignalTowerProps.BENCH_TARP_TO
			var before_tarp: bool = at.z <= SignalTowerProps.BENCH_TARP_FROM
			through = (before_tarp and at.y < SignalTowerProps.BENCH_VALANCE_HEM) or (in_tarp and at.y < SignalTowerProps.BENCH_TARP_HEM) or (not in_tarp and not before_tarp and at.y < SignalTowerProps.BENCH_CLEAR)
	if eye.z < -half_l:
		var t2: float = (-half_l - eye.z) / (target.z - eye.z)
		var at2: Vector3 = eye.lerp(target, t2)
		if t2 > 0.0 and t2 < best_t and absf(at2.x) <= half_d and at2.y >= 0.0:
			best_t = t2
			through = at2.y < SignalTowerProps.BENCH_CLEAR
	return through
