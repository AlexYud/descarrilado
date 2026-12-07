extends Node

## "The Barricade" (`TowerGroundEncounter`) on the signal tower's ground floor: it does nothing before the forest loop or after the tower has been played; after the loop it barricades the door (a barrel and a stool against it, the door's own knobs
## offering nothing, the hand offered instead), the presses (the key and the try, two shoves) force it with the furniture moving as the door does, and the room is disturbed. Then the wardrobe: its right door ajar from
## the start (the hand's mark on its knob from the first), shutting by itself (briskly, landing with one quiet bump; her view left alone) as she first comes in and looks at it or comes near it, once (saved, never replayed); Sophia's jacket (the worn one) hung in it from the start
## (hidden by the wardrobe itself). E on its right door takes her to her place, her eyes at chest height, diagonally before it, her hand on the knob, and the door is the mouse's (real mouse movement, through the game's input): to the right
## it opens, slowly or fast, to the left it closes (silently: the wardrobe's doors make no sound), it stays where it is left, a jerk does not fling it; Esc lets go (the door stays, saved; the view, the lens and the flashlight are hers), E takes
## it again. Her flashlight (when it is on) is on the seam at upper-chest height while the door is shut, goes into the opening with it and comes back out as it closes, never snapping, and is hers again when she lets go.
## Open far enough for what hangs in there to be a figure (the threshold, about half of it in view), the scene takes over with no other press, the door swinging on from the speed her hand gave it: her line, the
## climax's sounds from above in order, once, and the view and the flashlight come back exactly as they were, with the flashlight on or off, on interruption, and on a reload at any stage.
## Run it as a scene; it quits by itself with a non-zero exit code on failure. Game time runs fast.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_tower_ground_smoke"
const TEST_SCENE_PATH: String = "res://scenes/levels/signal_tower_playtest.tscn"
const TIME_SCALE: float = 4.0
## The fastest her view may turn while the wardrobe's presses hold it (degrees a second of game time, over a tenth of a second): a restrained head, no snap.
const TURN_LIMIT: float = 90.0
## The fastest her flashlight's beam may turn while the wardrobe has it or gives it back (degrees a second of game time, over a tenth of a second): a hand, never a snap.
const BEAM_TURN_LIMIT: float = 120.0

var test_failed: bool = false
var level: Node3D = null
var tower: SignalTowerBuilder = null
var player: CharacterBody3D = null
var encounter: TowerGroundEncounter = null
var events: Array[StringName] = []
## The upstairs clock (seconds) at which each beat fired.
var clocks: Dictionary = {}
## The door angles at which the test measures how much of the jacket her eye sees.
const MARKS: Array[int] = [10, 20, 30, 36]
## The jacket's triangles in the world: [middle, outward normal, area (cm2)].
var jacket_tris: Array = []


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
	_expect(encounter.wardrobe_interactable == null and absf(encounter.wardrobe_door_angle()) < 0.01, "the wardrobe is shut and offers nothing")
	_expect(tower.upper_door.is_locked and not tower.upper_door.is_open, "the cabin's balcony door is locked already (nothing upstairs before the disturbance)")

	# 2. After Sophia's photograph has been read, with nobody near: it arms (and so no one sees it happen).
	SaveManager.set_state_value(&"puzzles", &"fig_departure_done", true)
	await _until(func() -> bool: return encounter.state == TowerGroundEncounter.State.BARRICADED, 200)
	_expect(encounter.state == TowerGroundEncounter.State.BARRICADED and _state() == 1, "after Photo 2, with the player away, it barricades the door (saved)")
	_expect(tower.upper_door.is_locked and not tower.upper_door.is_open, "and the cabin's balcony door is locked while the encounter waits (nobody reaches the cabin before the disturbance)")
	_expect(not tower.lower_door.is_open and knob.door_controller == null and not knob.can_interact(player), "the door's own knobs offer nothing now")
	_expect(encounter.door_interactable != null and encounter.door_interactable.icon_kind == &"hand" and encounter.door_interactable.prompt_text == "PROMPT_LOCKED", "the hand is offered at the door: it is locked")
	var wedge: Vector3 = _stool().position
	_expect(is_equal_approx(wedge.x, TowerGroundEncounter.STOOL_WEDGE.x) and is_equal_approx(wedge.z, TowerGroundEncounter.STOOL_WEDGE.y), "a stool is wedged behind the barrel")
	_expect(_barrel().position.z > 1.6 and _barrel().position.x > -0.9, "the barrel stands against the door (%.2f, %.2f)" % [_barrel().position.x, _barrel().position.z])
	_expect(not _lane_free(), "so that nobody can walk in")
	var cabinet: WoodCabinet = tower.props.get_node("RelayRoom/RelayCabinet") as WoodCabinet
	_expect(cabinet.left_door.is_open and cabinet.right_door.is_open, "the cabinet's lower doors stand wide open")
	_expect(cabinet.find_children("Coil*", "", false, false).is_empty() and cabinet.global_position.z > tower.props.wardrobe.global_position.z + 1.0, "on nothing (empty), and nearer the door than the wardrobe")
	_expect(tower.props.get_node("HeadQuarters/StoolB").rotation_degrees.z > 45.0 and tower.props.get_node("RelayRoom").get_node_or_null("DragMarks") != null, "a stool lies over and the floor is scuffed")
	# The wardrobe: a tall two-door staff wardrobe against the right wall, its doors facing the room, the right one ajar (as she will find it), the left shut; the jacket hung in it; the operator's logbook open on the desk.
	var props: SignalTowerProps = tower.props
	var wardrobe: Node3D = props.wardrobe
	_expect(encounter.jacket != null and encounter.jacket.get_parent() == wardrobe and get_tree().get_nodes_in_group(SophiaJacket.GROUP).size() == 1, "the jacket is in the wardrobe from now on (nothing puts it there later)")
	_expect(tower.props.desk_drawer != null and tower.props.desk_drawer.find_children("*", "Interactable", true, false).is_empty(), "the desk's drawer is plain furniture (nothing to open)")
	var logbook: Inspectable = props.ground_items.get(&"signal_logbook") as Inspectable
	_expect(logbook != null and logbook.is_visible_in_tree() and logbook.process_mode != Node.PROCESS_MODE_DISABLED and props.get_node("HeadQuarters/CrateTable").is_ancestor_of(logbook) and logbook.can_interact(player), "the signal operator's logbook still lies open on the desk, there to be read (nothing of the encounter depends on it)")
	_expect(not props.ground_items.has(&"sophia_note") and props.find_child("SophiaNote", true, false) == null, "and Sophia's old letter is gone from the shelf beside the wardrobe")
	_expect(SignalTowerProps.WARDROBE_HEIGHT >= 1.9 and SignalTowerProps.WARDROBE_HEIGHT <= 2.1 and SignalTowerProps.WARDROBE_WIDTH >= 1.1 and SignalTowerProps.WARDROBE_WIDTH <= 1.3 and SignalTowerProps.WARDROBE_DEPTH >= 0.65 and SignalTowerProps.WARDROBE_DEPTH <= 0.8, "the wardrobe is %.2f m high, %.2f m wide and %.2f m deep" % [SignalTowerProps.WARDROBE_HEIGHT, SignalTowerProps.WARDROBE_WIDTH, SignalTowerProps.WARDROBE_DEPTH])
	var back_at: Vector3 = tower.to_local(wardrobe.to_global(Vector3(0.0, 0.0, SignalTowerProps.WARDROBE_BACK)))
	var front_dir: Vector3 = tower.global_basis.inverse() * (wardrobe.global_basis * Vector3(0.0, 0.0, 1.0))
	_expect(absf(back_at.x - SignalTowerBuilder.ROOM_HALF) < 0.03 and front_dir.dot(Vector3(-1.0, 0.0, 0.0)) > 0.99, "against the right wall (its back at x %.2f), its doors facing the room" % back_at.x)
	_expect(is_equal_approx(props.wardrobe_right_door.rotation_degrees.y, TowerGroundEncounter.ENTRY_AJAR) and is_zero_approx(props.wardrobe_left_door.rotation_degrees.y) and encounter.is_wardrobe_entry_pending(), "its right door stands ajar (%.1f degrees), the left is shut" % props.wardrobe_right_door.rotation_degrees.y)
	var hung: Node3D = encounter.jacket
	var hook_at: Vector3 = hung.position
	var hem_y: float = hung.to_global(Vector3(0.0, SophiaJacket.HUNG_HEM, 0.0)).y - wardrobe.global_position.y
	_expect(absf(hook_at.y - SignalTowerProps.WARDROBE_RAIL_Y) < 0.01 and absf(hook_at.z - SignalTowerProps.WARDROBE_RAIL_Z) < 0.01 and hook_at.x > 0.0 and hem_y > SignalTowerProps.WARDROBE_FLOOR + 0.3, "the jacket hangs from the rail on its hanger, in the right-hand side (x %.2f), its hem clear of the floor (%.2f m up)" % [hook_at.x, hem_y])
	var body: MeshInstance3D = hung.get_node_or_null("Body") as MeshInstance3D
	var worn: Color = (body.material_override as StandardMaterial3D).albedo_color if body != null else Color.WHITE
	_expect(worn.is_equal_approx(SophiaJacket.WORN_CLOTH) and worn.get_luminance() < SophiaJacket.CLOTH.get_luminance() * 0.4 and SophiaJacket.CLOTH == Color(0.56, 0.45, 0.14), "in the worn colours (a dark, dirty ochre), its own: the other jackets keep theirs")
	_expect(encounter.wardrobe_interactable != null and not encounter.wardrobe_interactable.can_interact(player), "and nothing is offered at it while the door is barricaded")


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
	_expect(events.count(&"push_harder_line") == 1 and events.find(&"push_harder_line") > events.find(&"handle_back") and CaptionManager.panel.visible and CaptionManager.label.text.contains(tr("CAPTION_JULIANA_PUSH_HARDER")), "once the door has stopped (after the handle's last sound) she says, once: '%s'" % tr("CAPTION_JULIANA_PUSH_HARDER"))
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
	_expect(events.count(&"push_harder_line") == 1, "and her line is not said again")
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

	# 4. A reload after the door was forced: it is open and stays so, nothing resets, nothing replays. The wardrobe's right door stands ajar until she comes in; as she looks at it, it shuts by itself, once.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 2, &"tower_ground_push": 4}, Vector3(30.0, 1.1, 30.0), true)
	await _frames(10)
	_expect(encounter.state == TowerGroundEncounter.State.OPENED and _lane_free() and _stool().rotation_degrees.x < -80.0, "a reload after the door was forced has the furniture where it fell")
	_expect(encounter.door_interactable != null and not encounter.door_interactable.can_interact(player), "and no barricade is offered again")
	var offered: CampInteractable = encounter.wardrobe_interactable
	_expect(encounter.wardrobe_stage == TowerGroundEncounter.Wardrobe.CLOSED and absf(encounter.wardrobe_door_angle() - TowerGroundEncounter.ENTRY_AJAR) < 0.01 and encounter.is_wardrobe_entry_pending(), "the wardrobe's right door stands ajar (%.1f degrees)" % encounter.wardrobe_door_angle())
	var knob_mark: Vector3 = (offered.find_children("*", "CollisionShape3D", true, false)[0] as Node3D).global_transform * offered.mark_offset
	var knob_at: Vector3 = (tower.props.wardrobe_right_door.get_node("Knob") as Node3D).global_position
	_expect(offered != null and offered.can_interact(player) and knob_mark.distance_to(knob_at) < 0.03 and offered.mark_notice_distance > 2.0 and offered.mark_notice_distance <= 3.5, "the hand's mark is on its knob from the first (%.3f m off it), seen from a few steps" % knob_mark.distance_to(knob_at))
	# In the doorway, looking in at it: not yet.
	events.clear()
	await _stand_facing(_ward_of(Vector3(-0.95, 0.0, 2.45)), TowerGroundEncounter.ENTRY_LOOK)
	await get_tree().create_timer(1.5).timeout
	_expect(encounter.is_wardrobe_entry_pending() and absf(encounter.wardrobe_door_angle() - TowerGroundEncounter.ENTRY_AJAR) < 0.01 and events.is_empty(), "looked at from the doorway it stays as it is (1.5 s)")
	# A step in, looking away from it (at the left wall), far from it: still nothing.
	var step_in: Vector3 = _ward_of(Vector3(-0.85, 0.0, 1.5))
	await _stand_facing(step_in, _ward_of(Vector3(-1.95, 1.4, 1.5)))
	await get_tree().create_timer(1.5).timeout
	_expect(encounter.is_wardrobe_entry_pending() and absf(encounter.wardrobe_door_angle() - TowerGroundEncounter.ENTRY_AJAR) < 0.01 and events.is_empty(), "a step in, looking away from it, it stays as it is (1.5 s)")
	# She turns to it: a moment later it swings shut by itself, brisk but not slammed, without a sound; her view is left as it is.
	var eye_to: Vector3 = tower.props.wardrobe.to_global(TowerGroundEncounter.ENTRY_LOOK) - player.movement_controller.camera.global_position
	player.movement_controller.set("look_yaw", rad_to_deg(atan2(eye_to.x, -eye_to.z)))
	player.movement_controller.set("look_pitch", rad_to_deg(atan2(-eye_to.y, Vector2(eye_to.x, eye_to.z).length())))
	var entry_yaw: float = float(player.movement_controller.look_yaw)
	var entry_pitch: float = float(player.movement_controller.look_pitch)
	var entry: Dictionary = {"before": 0.0, "closing": 0.0, "reopened": false, "last": TowerGroundEncounter.ENTRY_AJAR, "turned": 0.0}
	var watch_entry: Callable = func() -> bool:
		var dt: float = get_physics_process_delta_time()
		var now: float = encounter.wardrobe_door_angle()
		if not events.has(&"wardrobe_entry_close"):
			entry["before"] = float(entry["before"]) + dt
		elif not events.has(&"wardrobe_entry_shut"):
			entry["closing"] = float(entry["closing"]) + dt
		if now > float(entry["last"]) + 0.001:
			entry["reopened"] = true
		entry["last"] = now
		entry["turned"] = maxf(float(entry["turned"]), maxf(absf(float(player.movement_controller.look_yaw) - entry_yaw), absf(float(player.movement_controller.look_pitch) - entry_pitch)))
		return events.has(&"wardrobe_entry_shut")
	await _until_physics(watch_entry, 300)
	_expect(events == [&"wardrobe_entry_close", &"wardrobe_entry_shut"] and float(entry["before"]) >= TowerGroundEncounter.ENTRY_DWELL - 0.1 and float(entry["before"]) < 1.2, "looking at it, it starts to shut %.2f s later (not the instant she looks), and nothing else is heard or said (%s)" % [float(entry["before"]), str(events)])
	_expect(float(entry["closing"]) > 0.3 and float(entry["closing"]) < 0.6 and not bool(entry["reopened"]) and encounter.wardrobe_door_angle() == 0.0, "it swings to in %.2f s, steadily, and is shut" % float(entry["closing"]))
	_expect(float(entry["turned"]) < 0.2 and not player.view_locked and not bool(player.get("movement_held")), "her view is not turned (%.2f degrees at most) and she is free all the while" % float(entry["turned"]))
	var bumps: Array[AudioStreamPlayer3D] = []
	var others_near: int = 0
	for sound: Node in tower.find_children("*", "AudioStreamPlayer3D", true, false):
		if (sound as AudioStreamPlayer3D).playing and (sound as Node3D).global_position.distance_to(tower.props.wardrobe.to_global(TowerGroundEncounter.ENTRY_LOOK)) < 0.8:
			if (sound as AudioStreamPlayer3D).stream == TowerGroundAudio.stream(&"wardrobe_bump"):
				bumps.append(sound as AudioStreamPlayer3D)
			else:
				others_near += 1
	_expect(bumps.size() == 1 and others_near == 0, "as it lands, one quiet wooden bump at its door and nothing else (%d bump, %d other)" % [bumps.size(), others_near])
	if bumps.size() == 1:
		_expect(is_equal_approx(bumps[0].volume_db, TowerGroundEncounter.ENTRY_BUMP_DB) and bumps[0].volume_db <= -16.0 and bumps[0].stream.get_length() < 0.4, "low (%.0f dB) and short (%.2f s), in 3D at the door" % [bumps[0].volume_db, bumps[0].stream.get_length()])
	# From here on (the mouse opening and closing it), nothing is heard at the wardrobe's doors.
	var door_sounds: Array[String] = []
	var listen_door: Callable = func(node: Node) -> void:
		if node is AudioStreamPlayer3D:
			await get_tree().process_frame
			if is_instance_valid(node) and (node as Node3D).global_position.distance_to(tower.props.wardrobe.to_global(TowerGroundEncounter.ENTRY_LOOK)) < 1.0:
				door_sounds.append(str((node as AudioStreamPlayer3D).stream.resource_path if (node as AudioStreamPlayer3D).stream != null else node.name))
	await get_tree().create_timer(0.5).timeout
	get_tree().node_added.connect(listen_door)
	var mark_after: Vector3 = (offered.find_children("*", "CollisionShape3D", true, false)[0] as Node3D).global_transform * offered.mark_offset
	_expect(offered.can_interact(player) and mark_after.distance_to((tower.props.wardrobe_right_door.get_node("Knob") as Node3D).global_position) < 0.03, "shut, the mark is still on its knob (it went with the door) and the hand is offered")
	_expect(bool(SaveManager.get_state_value(&"puzzles", TowerGroundEncounter.KEY_WARDROBE_ENTRY, false)) and not encounter.is_wardrobe_entry_pending() and encounter.wardrobe_stage == TowerGroundEncounter.Wardrobe.CLOSED and _wardrobe_saved() <= 0, "that it has shut is saved (the wardrobe itself is still untouched)")
	await get_tree().create_timer(1.5).timeout
	_expect(events.size() == 2 and encounter.wardrobe_door_angle() == 0.0, "and it happens once")
	_expect(offered != null and offered.icon_kind == &"hand" and offered.prompt_text == "PROMPT_OPEN" and offered.can_interact(player) and offered.get_parent() == tower.props.wardrobe_right_door, "its right door offers the usual hand: 'Open' (no objective, no tutorial)")
	# Looked at from the room (a step back from it, the view on the right door's middle), the hand is under the crosshair.
	await _stand_facing(Vector3(0.15, 0.0, 1.75), Vector3(0.3, 1.1, 0.35))
	_expect(_ray_on(offered), "looking at the right door from the room, the interaction ray meets it at once (no knob to find)")
	await _stand_facing(Vector3(-0.3, 0.0, 1.75), Vector3(-0.3, 1.1, 0.35))
	_expect(not _ray_on(offered), "the left door offers nothing")

	# 5. The wardrobe under the mouse, flashlight ON (as it is in this dark room). The mouse is the real one: motion events through the game's input (`screen_relative`, as the hardware gives it).
	var light: SpotLight3D = _light()
	light.set("flashlight_on", true)
	light.visible = true
	GameSettings.set_tutorial_hints(true, false)
	var listener: UnhandledListener = UnhandledListener.new()
	add_child(listener)
	await _stand_facing(Vector3(0.15, 0.0, 1.75), Vector3(0.3, 1.1, 0.35))
	var prev_scripted: bool = bool(player.get("scripted_flashlight"))
	var polaroid: TowerPolaroid = tower.props.polaroid
	var camera: Camera3D = player.movement_controller.camera
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var wardrobe_frame: Node3D = tower.props.wardrobe
	_collect_jacket()
	# The visible surface of the jacket from her eye as the door first passes each of these angles.
	var marks: Dictionary = {}
	events.clear()
	encounter.press_wardrobe(player)
	await _frames(2)
	_expect(encounter.busy and encounter.phase == TowerGroundEncounter.Phase.WARDROBE_WALK, "E on the right door: she is taken to her place")
	var settle: Dictionary = {}
	# Her flashlight's middle as it goes: how fast it turns, and (while the door has it) how far it lags behind where it is aimed.
	var beam: Dictionary = {}
	var watch_settle: Callable = func() -> bool:
		_track_turn(settle, -camera.global_basis.z)
		_watch_beam(beam, light)
		return encounter.is_gripping_wardrobe()
	await _until_physics(watch_settle, 900)
	_expect(encounter.is_gripping_wardrobe() and player.view_locked, "she takes hold of the door: it is the mouse's now, her view held on it")
	_expect(float(settle.get("rate", 0.0)) < TURN_LIMIT, "her eyes settle on it without a snap (at most %.0f degrees a second)" % float(settle.get("rate", 0.0)))
	var spot: Vector3 = wardrobe_frame.to_global(TowerGroundEncounter.view_eye_flat())
	_expect(Vector2(spot.x - player.global_position.x, spot.z - player.global_position.z).length() < 0.03, "she is at her place")
	var eye_local: Vector3 = wardrobe_frame.to_local(camera.global_position)
	var door_middle: Vector3 = Vector3(SignalTowerProps.WARDROBE_WIDTH * 0.5 - SignalTowerProps.WARDROBE_DOOR_WIDTH * 0.5, 0.0, SignalTowerProps.WARDROBE_DEPTH * 0.5)
	var off_front: float = absf(rad_to_deg(Vector2(eye_local.x - door_middle.x, eye_local.z - door_middle.z).angle_to(Vector2(0.0, 1.0))))
	var view_local: Vector3 = wardrobe_frame.global_basis.inverse() * (-camera.global_basis.z)
	var view_off: float = absf(rad_to_deg(Vector2(view_local.x, view_local.z).angle_to(Vector2(0.0, -1.0))))
	_expect(off_front >= 25.0 and off_front <= 35.0 and eye_local.x < 0.0, "she stands diagonally, left of the middle: %.1f degrees off the right door's front, %.2f m from it" % [off_front, Vector2(eye_local.x - door_middle.x, eye_local.z - door_middle.z).length()])
	_expect(view_off >= 10.0 and view_off <= 35.0, "her view on the door, %.1f degrees off its front" % view_off)
	var view_on: Vector3 = _view_on_front(camera)
	_expect(view_on.y >= 1.3 and view_on.y <= 1.65 and absf(view_on.x) < 0.2, "her eyes are on the seam at chest and head height, where a face would be, not on the knob (the view meets its front %.2f m up, %.2f m across)" % [view_on.y, view_on.x])
	var hand_knob_on_screen: Vector2 = camera.unproject_position(wardrobe_frame.to_global(TowerGroundEncounter.KNOB_AT))
	_expect(Rect2(Vector2.ZERO, screen).has_point(hand_knob_on_screen) and hand_knob_on_screen.y > screen.y * 0.6 and not camera.is_position_behind(wardrobe_frame.to_global(TowerGroundEncounter.KNOB_AT)), "the knob under her hand is low in the view (%s of %s px)" % [str(hand_knob_on_screen.round()), str(screen)])
	var seam_hit: Vector3 = _beam_on_plane(light, SignalTowerProps.WARDROBE_DEPTH * 0.5, light.get("scripted_aim_direction") as Vector3)
	_expect(bool(light.get("scripted_aim_on")) and absf(seam_hit.x - 0.03) < 0.07 and seam_hit.y > 1.2 and seam_hit.y < 1.45 and seam_hit.y > TowerGroundEncounter.KNOB_AT.y + 0.15, "her flashlight is on the seam between the doors at upper-chest height, not on the knob (it meets the front %.2f m up, %.2f m across)" % [seam_hit.y, seam_hit.x])
	var grip_eye: Vector3 = wardrobe_frame.to_local(camera.global_position)
	var grip_fov: float = camera.fov
	var grip_yaw: float = float(player.movement_controller.look_yaw)
	var grip_pitch: float = float(player.movement_controller.look_pitch)
	await get_tree().create_timer(1.0).timeout
	_expect(encounter.wardrobe_door_angle() < 0.01 and not events.has(&"wardrobe_latch"), "the door stays shut until the mouse moves it (1 s)")
	var bounce: OmniLight3D = encounter.bounce_light
	var layer_bit: int = 1 << (TowerGroundEncounter.WARDROBE_LIGHT_LAYER - 1)
	var unmarked: int = 0
	for mesh: Node in tower.props.wardrobe.find_children("*", "GeometryInstance3D", true, false):
		if ((mesh as GeometryInstance3D).layers & layer_bit) == 0:
			unmarked += 1
	var marked_elsewhere: int = 0
	for mesh: Node in tower.find_children("*", "GeometryInstance3D", true, false):
		if ((mesh as GeometryInstance3D).layers & layer_bit) != 0 and not tower.props.wardrobe.is_ancestor_of(mesh):
			marked_elsewhere += 1
	_expect(bounce != null and bounce.visible and bounce.light_energy > 0.0 and bounce.light_cull_mask == layer_bit and unmarked == 0 and marked_elsewhere == 0, "the light thrown back off the wood lights the wardrobe and nothing else: only its layer, which all its meshes carry and nothing else in the tower does (%d unmarked, %d elsewhere)" % [unmarked, marked_elsewhere])
	var seam_now: Vector3 = _beam_on_plane(light, SignalTowerProps.WARDROBE_DEPTH * 0.5)
	_expect(seam_now.distance_to(seam_hit) < 0.04, "and the beam is there, not on her view's middle or by her hand (its middle %.3f m from the seam's point)" % seam_now.distance_to(seam_hit))
	# The mouse does not turn her view, and up and down does nothing to the door.
	for i: int in 10:
		_mouse(0.0, 40.0)
		await get_tree().physics_frame
	await _frames(3)
	# (Her breath moves her eye by a few millimetres: the pitch by a fraction of a degree.)
	_expect(encounter.wardrobe_door_angle() < 0.01 and absf(float(player.movement_controller.look_yaw) - grip_yaw) < 0.2 and absf(float(player.movement_controller.look_pitch) - grip_pitch) < 0.5, "the mouse does not look about while she holds it, and moving it up and down does nothing to the door (yaw %.2f, pitch %.2f degrees off)" % [absf(float(player.movement_controller.look_yaw) - grip_yaw), absf(float(player.movement_controller.look_pitch) - grip_pitch)])
	# The one hint, after a moment with the mouse still.
	await _until(func() -> bool: return encounter.wardrobe_hint_text() != "", 600)
	_expect(encounter.wardrobe_hint_text() == tr("PROMPT_WARDROBE_DRAG") and tr("PROMPT_WARDROBE_DRAG") == "Move the mouse to open", "with the mouse still, one quiet hint: '%s'" % encounter.wardrobe_hint_text())

	# Slowly open: the mouse to the right, a little at a time.
	var slow: Dictionary = {"step": 0.0, "clear": 9.0, "eye_out": 9.0, "camera_hit": 0}
	var last_angle: float = encounter.wardrobe_door_angle()
	for i: int in 70:
		_mouse(8.0)
		await get_tree().physics_frame
		var now: float = encounter.wardrobe_door_angle()
		slow["step"] = maxf(float(slow["step"]), (now - last_angle) / get_physics_process_delta_time())
		last_angle = now
		_watch_body(slow, camera)
		_watch_beam(beam, light)
		_mark(marks, camera)
	await _frames(8)
	var slow_angle: float = encounter.wardrobe_door_angle()
	_expect(slow_angle > 12.0 and slow_angle < 35.0, "moved slowly to the right, it opens slowly: %.1f degrees for 560 pixels" % slow_angle)
	_expect(float(slow["step"]) <= TowerGroundEncounter.DRAG_MAX_SPEED * 1.02, "never faster than the door goes (%.0f degrees a second at most)" % float(slow["step"]))
	_expect(encounter.wardrobe_hint_text() == "", "the hint is gone the moment the mouse moves it")
	_expect(events.count(&"wardrobe_latch") == 1, "it leaves its frame (a beat, no sound)")
	# Stopped half way (short of the threshold): it stays.
	var aim: float = TowerGroundEncounter.REVEAL_AT - 10.0
	for i: int in 200:
		if encounter.wardrobe_door_angle() >= aim:
			break
		_mouse(16.0)
		await get_tree().physics_frame
		_watch_beam(beam, light)
		_mark(marks, camera)
	await _frames(10)
	var held_at: float = encounter.wardrobe_door_angle()
	await get_tree().create_timer(1.5).timeout
	_expect(held_at >= aim - 1.0 and absf(encounter.wardrobe_door_angle() - held_at) < 0.05 and encounter.is_gripping_wardrobe(), "stopped half way, it stays where it is (%.1f degrees after 1.5 s)" % encounter.wardrobe_door_angle())
	var half_area: float = _jacket_area(camera.global_position)
	var half_eye: Vector3 = wardrobe_frame.to_local(camera.global_position)
	_expect(camera.fov < grip_fov - 1.5 and camera.fov > grip_fov - TowerGroundEncounter.FOV_PUSH - 0.5, "the lens narrows a little as it opens (%.1f from %.1f)" % [camera.fov, grip_fov])
	_expect(half_eye.x > grip_eye.x + 0.01 and half_eye.z < grip_eye.z - 0.005, "and she leans into the gap (%.2f m right, %.2f m nearer)" % [half_eye.x - grip_eye.x, grip_eye.z - half_eye.z])
	var beam_in: Vector3 = _beam_on_plane(light, SignalTowerProps.WARDROBE_RAIL_Z)
	var beam_seen: bool = _clear_from(camera.global_position, wardrobe_frame.to_global(beam_in))
	_expect(bool(light.get("scripted_aim_on")) and beam_in.y > 1.1 and beam_in.y < 1.35 and absf(beam_in.x) < SignalTowerProps.WARDROBE_WIDTH * 0.5 - 0.05 and beam_seen, "half open, her flashlight searches the opening: its middle goes in at upper-chest height on what she sees through the gap (%.2f m up where things hang, %.2f m across)" % [beam_in.y, beam_in.x])
	var beam_front: Vector3 = _beam_on_plane(light, SignalTowerProps.WARDROBE_DEPTH * 0.5)
	_expect(beam_front.y > TowerGroundEncounter.KNOB_AT.y + 0.15, "(where it passes the doors' front it is %.2f m up: nowhere near the knob, %.2f m)" % [beam_front.y, TowerGroundEncounter.KNOB_AT.y])
	# Back to the left: it closes (silently), and the view comes back.
	for i: int in 300:
		if encounter.wardrobe_door_angle() <= 0.0:
			break
		_mouse(-14.0)
		await get_tree().physics_frame
		_watch_body(slow, camera)
		_watch_beam(beam, light)
	await _frames(12)
	_expect(encounter.wardrobe_door_angle() == 0.0 and events.count(&"wardrobe_shut") == 1, "moved back to the left it closes")
	_expect(door_sounds.is_empty(), "opened and closed under the mouse, the doors make no sound (%s)" % str(door_sounds))
	get_tree().node_added.disconnect(listen_door)
	var seam_back: Vector3 = _beam_on_plane(light, SignalTowerProps.WARDROBE_DEPTH * 0.5, light.get("scripted_aim_direction") as Vector3)
	_expect(seam_back.distance_to(seam_hit) < 0.04, "and her flashlight comes back out of the gap with it, onto the seam (%.3f m from where it was)" % seam_back.distance_to(seam_hit))
	print("info - her flashlight while she held the door: at most %.0f degrees a second, at most %.1f degrees behind its aim" % [float(beam.get("rate", 0.0)), float(beam.get("lag", 0.0))])
	_expect(float(beam.get("rate", 0.0)) < BEAM_TURN_LIMIT and float(beam.get("lag", 0.0)) < 10.0, "her flashlight goes with the door, opening and closing, without a snap (at most %.0f degrees a second; at most %.1f degrees behind)" % [float(beam.get("rate", 0.0)), float(beam.get("lag", 0.0))])
	_expect(absf(camera.fov - grip_fov) < 0.6 and wardrobe_frame.to_local(camera.global_position).distance_to(grip_eye) < 0.012, "and her view is back where it was (lens %.1f, eye %.3f m off)" % [camera.fov, wardrobe_frame.to_local(camera.global_position).distance_to(grip_eye)])
	# A jerk of the mouse: it is not flung open.
	_mouse(5000.0)
	await _frames(20)
	var jerk: float = encounter.wardrobe_door_angle()
	_expect(jerk > 0.5 and jerk <= TowerGroundEncounter.DRAG_MAX_SPEED * TowerGroundEncounter.DRAG_BURST + 0.05, "a sudden jerk of the mouse moves it only a little and the rest is dropped (%.1f degrees)" % jerk)
	# The same movement in many small steps or a few big ones opens it the same (the frame rate does not matter), and it is the mouse's own movement that counts, not the picture's scale.
	var before_a: float = encounter.wardrobe_door_angle()
	for i: int in 4:
		_mouse(50.0)
		await get_tree().physics_frame
	await _frames(12)
	var big_steps: float = encounter.wardrobe_door_angle() - before_a
	var before_b: float = encounter.wardrobe_door_angle()
	for i: int in 40:
		_mouse(5.0)
		await get_tree().physics_frame
	await _frames(12)
	var small_steps: float = encounter.wardrobe_door_angle() - before_b
	_expect(absf(big_steps - small_steps) < 0.1 and absf(big_steps - 200.0 * encounter.door_drag_sensitivity / 100.0) < 0.15, "200 pixels open it %.2f degrees in 4 steps and %.2f in 40" % [big_steps, small_steps])
	var before_c: float = encounter.wardrobe_door_angle()
	_mouse(40.0, 0.0, 3.0)
	await _frames(12)
	_expect(absf(encounter.wardrobe_door_angle() - before_c - 40.0 * encounter.door_drag_sensitivity / 100.0) < 0.1, "40 pixels of the mouse open it the same with the picture scaled 3 times (%.2f degrees)" % (encounter.wardrobe_door_angle() - before_c))
	_expect(float(slow["clear"]) > 0.4 and int(slow["camera_hit"]) == 0 and float(slow["eye_out"]) > 0.3, "all the while the door is clear of her and her eye is out of the wardrobe and every door")

	# Esc: she lets go. The pause menu is not opened, the door stays where it is (saved), the view, the lens and the flashlight are hers.
	var let_angle: float = encounter.wardrobe_door_angle()
	var beam_back: Dictionary = {}
	var watch_back: Callable = func() -> bool:
		_watch_beam(beam_back, light)
		return not encounter.busy
	await _cancel()
	await _until_physics(watch_back, 600)
	for i: int in 20:
		await get_tree().physics_frame
		_watch_beam(beam_back, light)
	_expect(float(beam_back.get("rate", 0.0)) < BEAM_TURN_LIMIT and rad_to_deg((-light.global_basis.z).angle_to(-camera.global_basis.z)) < 25.0, "let go, her flashlight eases back to her view (at most %.0f degrees a second; %.1f degrees off it now)" % [float(beam_back.get("rate", 0.0)), rad_to_deg((-light.global_basis.z).angle_to(-camera.global_basis.z))])
	_expect(listener.cancels == 0, "Esc lets go of the door (the pause menu does not see it)")
	_expect(not player.view_locked and player.movement_controller.gesture_offset == Vector3.ZERO and is_zero_approx(float(player.movement_controller.get("scripted_fov"))) and absf(camera.fov - PlayerMovementController.BASE_FOV) < 0.5, "her view, her eye and the lens are her own again")
	_expect(bool(player.get("scripted_flashlight")) == prev_scripted and light.visible and bool(light.get("flashlight_on")) and not bool(light.get("scripted_aim_on")), "the flashlight as it was (on, following her view)")
	_expect(absf(encounter.wardrobe_door_angle() - let_angle) < 0.05 and encounter.wardrobe_stage == TowerGroundEncounter.Wardrobe.PARTIALLY_OPEN and _wardrobe_saved() == 1 and absf(float(SaveManager.get_state_value(&"puzzles", &"tower_wardrobe_angle", -1.0)) - let_angle) < 0.1, "the door stays where she let it go (%.1f degrees, saved)" % let_angle)
	_expect(offered.can_interact(player) and not encounter.reveal_fired, "and she can take it again")
	# Again: she takes it where it was, and the hint is not shown again.
	encounter.press_wardrobe(player)
	await _until(func() -> bool: return encounter.is_gripping_wardrobe(), 900)
	_expect(encounter.is_gripping_wardrobe() and absf(encounter.wardrobe_door_angle() - let_angle) < 0.05, "E again: she takes the door where it was")
	await get_tree().create_timer(3.0).timeout
	_expect(encounter.wardrobe_hint_text() == "", "no hint this time (the mouse has moved it before)")

	# On to the jacket, at a steady pace: the sight lines to it as it goes, then the threshold, and the scene.
	var swing: Dictionary = {"clear": 9.0, "eye_out": 9.0, "camera_hit": 0, "available": false, "at": 0.0, "t": 0.0, "samples": []}
	var beam_open: Dictionary = {}
	var watch_open: Callable = func() -> bool:
		if not encounter.reveal_fired:
			_mouse(10.0)
		var now: float = encounter.wardrobe_door_angle()
		swing["t"] = float(swing["t"]) + get_physics_process_delta_time()
		(swing["samples"] as Array).append([float(swing["t"]), now, encounter.reveal_fired])
		_watch_beam(beam_open, light)
		_mark(marks, camera)
		_track_turn(swing, -camera.global_basis.z)
		_watch_body(swing, camera)
		if polaroid.available:
			swing["available"] = true
		if encounter.reveal_fired and not swing.has("fired_at"):
			swing["fired_at"] = now
			swing["fired_area"] = _jacket_area(camera.global_position)
		return encounter.reveal_fired and encounter.phase != TowerGroundEncounter.Phase.GRIP
	await _until_physics(watch_open, 2400)
	_expect(encounter.reveal_fired and encounter.state == TowerGroundEncounter.State.SEEN and _state() == 3 and _wardrobe_saved() == 2, "opened far enough, the jacket is seen (saved), with no other press")
	_expect(float(swing.get("fired_at", 0.0)) >= TowerGroundEncounter.REVEAL_AT and float(swing.get("fired_at", 0.0)) < TowerGroundEncounter.REVEAL_AT + 6.0, "at %.1f degrees (the threshold: %.0f)" % [float(swing.get("fired_at", 0.0)), TowerGroundEncounter.REVEAL_AT])
	# The mouse is let go of: it no longer moves the door, which swings on wide by itself.
	for i: int in 10:
		_mouse(-60.0)
		await get_tree().physics_frame
		swing["t"] = float(swing["t"]) + get_physics_process_delta_time()
		(swing["samples"] as Array).append([float(swing["t"]), encounter.wardrobe_door_angle(), true])
		_watch_beam(beam_open, light)
	# The door's speed as the scene took it (the hand's, over the last half second the mouse had it) and the speed its swing starts at: no jump, no stop.
	var hand_speed: float = _speed_before_reveal(swing["samples"] as Array, 0.5)
	var taken_at: float = float(encounter.get("_swing_speed"))
	var k0: float = 0.002
	var swing_starts: float = (encounter._swing_at(k0) - encounter._swing_at(0.0)) / (k0 * TowerGroundEncounter.REVEAL_SWING)
	_expect(hand_speed > 3.0 and absf(taken_at - hand_speed) < maxf(4.0, hand_speed * 0.6) and absf(swing_starts - taken_at) < maxf(1.5, taken_at * 0.1), "the door goes on at the speed her hand gave it (%.0f degrees a second as the mouse had it, %.0f as the scene took it, its swing starting at %.0f)" % [hand_speed, taken_at, swing_starts])
	await _until(func() -> bool: return encounter._clock > TowerGroundEncounter.REVEAL_SWING + 0.1, 600)
	var open_angle: float = encounter.wardrobe_door_angle()
	_expect(absf(open_angle - TowerGroundEncounter.WARDROBE_OPEN) < 0.2 and open_angle <= TowerGroundEncounter.DOOR_MAX, "the mouse lets it go: it swings on by itself to %.1f degrees, and the mouse no longer moves it" % open_angle)
	# What her eye has of the jacket as she says it.
	await _until(func() -> bool: return events.has(&"jacket_line"), 600)
	var line_area: float = _jacket_area(camera.global_position)
	await _until(func() -> bool: return encounter.phase == TowerGroundEncounter.Phase.LEAN, 1200)
	_expect(float(swing.get("rate", 0.0)) < TURN_LIMIT, "the view follows the door without a snap, and into the recognition (at most %.0f degrees a second)" % float(swing.get("rate", 0.0)))
	_expect(float(swing["clear"]) > 0.4 and float(swing["eye_out"]) > 0.3 and int(swing["camera_hit"]) == 0, "the door never comes near her (%.2f m from her body at the closest) and her eye stays outside the wardrobe and out of every door (%.2f m)" % [float(swing["clear"]), float(swing["eye_out"])])
	_expect(not bool(swing["available"]), "the camera is still not on the sill upstairs")
	_expect(absf(camera.fov - PlayerMovementController.BASE_FOV) < 0.5, "the lens is back to its own for the recognition (%.1f)" % camera.fov)
	var jacket_chest: Vector3 = encounter.jacket.to_global(Vector3(0.0, -0.35, 0.0))
	var jacket_on_screen: Vector2 = camera.unproject_position(jacket_chest)
	_expect(not camera.is_position_behind(jacket_chest) and Rect2(Vector2.ZERO, screen).grow(-screen.x * 0.1).has_point(jacket_on_screen), "the jacket is in the frame (its chest at %s)" % str(jacket_on_screen.round()))
	_expect(light.visible and bool(light.get("flashlight_on")) and bool(_light().get("toggle_locked")) and not bool(light.get("scripted_aim_on")), "her flashlight as it was (on, on what she looks at), its key still for the scene")
	_expect(float(beam_open.get("rate", 0.0)) < BEAM_TURN_LIMIT, "her flashlight goes into the gap with the door and on to the jacket with her eyes without a snap (at most %.0f degrees a second)" % float(beam_open.get("rate", 0.0)))
	_expect(events.has(&"jacket_line") or CaptionManager.label.text.contains(tr("CAPTION_JULIANA_TOWER_JACKET")), "she says it: '%s'" % tr("CAPTION_JULIANA_TOWER_JACKET"))
	var upper: DoorController = tower.upper_door
	_expect(upper.is_locked and not upper.is_open, "until the disturbance the cabin's balcony door is locked and shut")
	var upper_angles: Array[float] = []
	var upper_events_at: Array[int] = []
	var upper_deltas: Array[float] = []
	var record_upper: Callable = func() -> void:
		upper_angles.append(absf(upper.hinge.rotation_degrees.y - upper.closed_rotation_degrees.y))
		upper_deltas.append(get_process_delta_time())
		if events.has(&"steps") and upper_events_at.is_empty():
			upper_events_at.append(upper_angles.size() - 1)
	get_tree().process_frame.connect(record_upper)
	var lean_start: Vector3 = camera.global_position
	await _until(func() -> bool: return encounter.climax_started, 1200)
	var lean_end: Vector3 = camera.global_position
	var toward: Vector3 = encounter.jacket.global_position - lean_start
	toward.y = 0.0
	_expect(lean_end.distance_to(lean_start) > 0.15 and lean_end.y < lean_start.y - 0.03 and lean_end.y > lean_start.y - 0.2 and (lean_end - lean_start).dot(toward.normalized()) > 0.05, "after her line she leans in toward the jacket where it hangs (%.2f m, %.2f m lower), without taking it" % [lean_end.distance_to(lean_start), lean_start.y - lean_end.y])
	_expect(wardrobe_frame.to_local(lean_end).z > SignalTowerProps.WARDROBE_DEPTH * 0.5 + 0.2 and not _camera_in_solid(lean_end), "her eye stays out of the wardrobe")
	# Against what she sees of it at the last (bent toward it), what the door showed her on the way.
	var full_area: float = _jacket_area(lean_end)
	var share: Callable = func(area: float) -> float: return 100.0 * area / maxf(full_area, 1.0)
	print("info - visible jacket surface (cm2) from her eye at the door's angles: ", marks, "  at the threshold: ", int(float(swing.get("fired_area", 0.0))), "  as she says it: ", int(line_area), "  bent toward it: ", int(full_area))
	var at_20: float = share.call(float(marks.get(20, 1e9)))
	var at_30: float = share.call(float(marks.get(30, 1e9)))
	var at_36: float = share.call(float(marks.get(36, 1e9)))
	var at_fired: float = share.call(float(swing.get("fired_area", 1e9)))
	_expect(float(marks.get(10, 1e9)) < 1.0 and at_20 < 30.0 and at_30 > at_20 + 10.0 and at_36 >= at_30, "opening, the gap shows it gradually: nothing at 10 degrees, %.1f%% of it at 20, %.1f%% at 30, %.1f%% at 36" % [at_20, at_30, at_36])
	_expect(at_fired > 35.0 and at_fired < 85.0, "the scene takes over as soon as enough of it shows to be a figure, never all of it: %.1f%% at the threshold" % at_fired)
	_expect(float(share.call(line_area)) > 60.0, "the reveal leans her round the post: as she says it, %.0f%% of it is in plain view" % share.call(line_area))
	_expect(encounter.phase == TowerGroundEncounter.Phase.RETREAT and not events.has(&"scream"), "the running begins as she bends, and she stops at once (the scream is a second later)")
	_expect(polaroid.available and encounter.wardrobe_stage == TowerGroundEncounter.Wardrobe.DISTURBANCE_COMPLETE and _wardrobe_saved() == 3, "from the first footfall the encounter is over: the camera is on the sill upstairs, the wardrobe's stage saved")
	await _until(func() -> bool: return not encounter.busy, 1200)
	var up_pitch: float = player.movement_controller.look_pitch
	_expect(not player.view_locked and bool(player.get("scripted_flashlight")) == prev_scripted and light.visible and bool(light.get("flashlight_on")) and not bool(_light().get("toggle_locked")), "the view is hers again before the sounds are over, the flashlight and its key as they were")
	_expect(up_pitch < -15.0, "she ends looking up toward the ceiling (pitch %.0f degrees)" % up_pitch)
	await _until(func() -> bool: return events.has(&"shutter"), 4000)
	var order: Array[StringName] = []
	for event: StringName in events:
		if event in [&"jacket_line", &"steps", &"scream", &"sophia_line", &"shutter"]:
			order.append(event)
	_expect(order == [&"jacket_line", &"steps", &"scream", &"sophia_line", &"shutter"], "her words, the running, the scream, 'Sophia?!', and the shutter, in that order, once each (%s)" % str(order))
	_expect(absf(float(clocks[&"steps"])) < 0.1 and absf(float(clocks[&"scream"]) - 1.0) < 0.1 and absf(float(clocks[&"sophia_line"]) - 3.2) < 0.1 and absf(float(clocks[&"shutter"]) - 4.3) < 0.1, "on the one clock: running at 0, the scream at 1.0, her voice at 3.2, the shutter at 4.3 (%s)" % str(clocks))
	_expect(TowerGroundEncounter.STEPS_FROM.distance_to(TowerGroundEncounter.STEPS_TO) < 2.5 and TowerGroundAudio.region_length(&"steps") < 2.5 and TowerGroundAudio.region_length(&"scream") < 2.5 and PolaroidShutterSound.length() < 2.5, "the running covers about two metres inside the cabin and the clips are short")
	await _until(func() -> bool: return not encounter._cl_running and not encounter.climax_started, 3000)
	_expect(not encounter._cl_running and tower.get_node_or_null("UpstairsSound") == null, "and nothing is left running")
	get_tree().process_frame.disconnect(record_upper)
	var first_moved: int = -1
	for i: int in upper_angles.size():
		if upper_angles[i] > 0.5:
			first_moved = i
			break
	var steps_frame: int = upper_events_at[0] if not upper_events_at.is_empty() else -1
	# Its fastest turn, in degrees a second of game time (the frame's change over the delta it was made with): the door's own swing eases out from at most its angle times its `rotate_speed`; a snap would be far over that.
	var fastest: float = 0.0
	for i: int in range(1, upper_angles.size()):
		fastest = maxf(fastest, (upper_angles[i] - upper_angles[i - 1]) / maxf(upper_deltas[i - 1], 0.001))
	var swing_limit: float = absf(upper.open_angle_degrees) * upper.rotate_speed * 1.2
	var leaf_x: float = tower.to_local(upper.door_root.global_position).x
	_expect(not upper.is_locked and upper.is_open and first_moved >= 0 and steps_frame >= 0 and absf(first_moved - steps_frame) <= 2, "with the running (frame %d) the cabin's door is unlocked and begins to open (frame %d)" % [steps_frame, first_moved])
	_expect(upper_angles[upper_angles.size() - 1] > 60.0 and fastest < swing_limit, "it swings open with the door's own swing, no jump (%.0f degrees by the end of the scene, at most %.0f degrees a second, its swing's own top %.0f)" % [upper_angles[upper_angles.size() - 1], fastest, swing_limit / 1.2])
	_expect(leaf_x < SignalTowerBuilder.UPPER_DOOR_X - 0.2, "into the cabin, away from the balcony she will come by (its leaf at x %.2f)" % leaf_x)
	_expect(_state() == 4 and encounter.state == TowerGroundEncounter.State.DONE and absf(encounter.wardrobe_door_angle() - open_angle) < 0.01, "it is over (saved), and the wardrobe stays open")
	var count: int = events.size()
	encounter.press_wardrobe(player)
	for i: int in 20:
		_mouse(-40.0)
		await get_tree().physics_frame
	_expect(not encounter.busy and events.size() == count and not offered.can_interact(player) and absf(encounter.wardrobe_door_angle() - open_angle) < 0.01, "it never plays again: nothing is offered, and neither E nor the mouse does anything")
	listener.queue_free()

	# 6. The same with the flashlight OFF: nothing is lit for her (no light is added, the inside stays dark); her key still works while she holds the door, and is still once the scene has it.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 2, &"tower_ground_push": 4}, Vector3(30.0, 1.1, 30.0), true)
	light = _light()
	light.set("flashlight_on", false)
	light.visible = false
	camera = player.movement_controller.camera
	await _stand_facing(Vector3(0.6, 0.0, 1.6), Vector3(0.3, 1.1, 0.35))
	encounter.press_wardrobe(player)
	await _until(func() -> bool: return encounter.is_gripping_wardrobe(), 900)
	_expect(tower.props.wardrobe.find_children("*", "Light3D", true, false).is_empty() and encounter.find_children("*", "Light3D", true, false).is_empty(), "no light is put in the wardrobe")
	await get_tree().create_timer(0.5).timeout
	await _press_key(&"flashlight")
	var switched_on: bool = bool(light.get("flashlight_on"))
	var lit_on: Vector3 = _beam_on_plane(light, SignalTowerProps.WARDROBE_DEPTH * 0.5)
	_expect(switched_on and absf(lit_on.x - 0.03) < 0.07 and lit_on.y > 1.2 and lit_on.y < 1.45, "switched on while she holds the door, its beam is already on the seam (%.2f m up, %.2f m across): aimed all along, nothing swings in" % [lit_on.y, lit_on.x])
	await _press_key(&"flashlight")
	_expect(switched_on and not bool(light.get("flashlight_on")), "holding the door, her flashlight's key still works (on, and off again)")
	# This time opened fast: a quick, steady sweep of the mouse to the right.
	var dark: Dictionary = {"lit": false, "t": 0.0}
	var dark_until_reveal: Callable = func() -> bool:
		if light.visible or bool(light.get("flashlight_on")):
			dark["lit"] = true
		if not encounter.reveal_fired:
			_mouse(80.0)
			dark["t"] = float(dark["t"]) + get_physics_process_delta_time()
		elif not dark.has("fired_at"):
			dark["fired_at"] = encounter.wardrobe_door_angle()
		return encounter.reveal_fired
	await _until_physics(dark_until_reveal, 2400)
	_expect(encounter.reveal_fired and float(dark["t"]) < 1.6 and float(dark.get("fired_at", 0.0)) < TowerGroundEncounter.REVEAL_AT + 6.0, "opened fast, the door keeps up with the hand: the jacket is reached in %.2f s, at %.1f degrees" % [float(dark["t"]), float(dark.get("fired_at", 0.0))])
	_expect(not bool(dark["lit"]), "with her light off it stays off all through")
	await _until(func() -> bool: return not encounter.busy and encounter.climax_started, 3000)
	_expect(not bool(light.get("flashlight_on")) and not light.visible and not player.view_locked, "afterwards her light is still off and the view is hers")
	await _until(func() -> bool: return not encounter.climax_started, 3000)

	# 7. Reloads: an older game saved at the old crack (no angle of its own) finds the door at the crack; a game saved where it was let go finds it there; E brings her back to her place from wherever she is.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 2, &"tower_ground_push": 4, &"tower_wardrobe_stage": 1}, Vector3(30.0, 1.1, 30.0), true)
	await _frames(10)
	_expect(encounter.wardrobe_stage == TowerGroundEncounter.Wardrobe.PARTIALLY_OPEN and absf(encounter.wardrobe_door_angle() - TowerGroundEncounter.OLD_CRACK) < 0.01 and encounter.state == TowerGroundEncounter.State.OPENED and not encounter.is_wardrobe_entry_pending(), "an older save at the crack has the door at its crack (%.1f degrees), and no shutting by itself" % encounter.wardrobe_door_angle())
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 2, &"tower_ground_push": 4, &"tower_wardrobe_stage": 1, &"tower_wardrobe_angle": 38.5}, Vector3(30.0, 1.1, 30.0), true)
	await _frames(10)
	_expect(absf(encounter.wardrobe_door_angle() - 38.5) < 0.01 and encounter.wardrobe_interactable.can_interact(player) and encounter.jacket != null, "a save where it was let go has it there (%.1f degrees), the hand offered again" % encounter.wardrobe_door_angle())
	camera = player.movement_controller.camera
	await _stand_facing(Vector3(0.75, 0.0, 1.95), Vector3(0.3, 1.1, 0.35))
	encounter.press_wardrobe(player)
	await _until(func() -> bool: return encounter.is_gripping_wardrobe(), 900)
	var back_at_spot: Vector3 = tower.props.wardrobe.to_global(TowerGroundEncounter.view_eye_flat())
	_expect(Vector2(back_at_spot.x - player.global_position.x, back_at_spot.z - player.global_position.z).length() < 0.03 and absf(encounter.wardrobe_door_angle() - 38.5) < 0.05, "she walks back to her place and takes the door where it was")
	var reopen: Callable = func() -> bool:
		if not encounter.reveal_fired:
			_mouse(18.0)
		return encounter.reveal_fired
	await _until_physics(reopen, 900)
	_expect(encounter.reveal_fired, "and opens it on to the jacket")
	await _until(func() -> bool: return not encounter.climax_started and not encounter.busy, 3000)
	# Interrupted while she holds it (the scene leaves the tree): nothing is left held, nothing is saved past where it was.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 2, &"tower_ground_push": 4}, Vector3(30.0, 1.1, 30.0), true)
	light = _light()
	light.set("flashlight_on", true)
	light.visible = true
	await _stand_facing(Vector3(-0.2, 0.0, 1.3), Vector3(0.3, 1.1, 0.35))
	prev_scripted = bool(player.get("scripted_flashlight"))
	encounter.press_wardrobe(player)
	await _until(func() -> bool: return encounter.is_gripping_wardrobe(), 900)
	for i: int in 30:
		_mouse(20.0)
		await get_tree().physics_frame
	_expect(encounter.wardrobe_door_angle() > 5.0, "(holding it, %.1f degrees open)" % encounter.wardrobe_door_angle())
	encounter.get_parent().remove_child(encounter)
	await _frames(3)
	_expect(not player.view_locked and bool(player.get("scripted_flashlight")) == prev_scripted and bool(light.get("flashlight_on")) and not bool(light.get("scripted_aim_on")) and player.movement_controller.gesture_offset == Vector3.ZERO and is_zero_approx(float(player.movement_controller.get("scripted_fov"))), "an interruption while she holds it gives back the view, the lens and the flashlight (on, as it was)")
	_expect(_wardrobe_saved() <= 0 and _state() == 2, "and saves nothing past where it was (the wardrobe is shut on a reload)")
	encounter.queue_free()
	# The door shutting on her way in, once only: a game saved after it finds the door shut, plays nothing and offers the hand at once.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 2, &"tower_ground_push": 4, &"tower_wardrobe_entry_shut": true}, Vector3(30.0, 1.1, 30.0), true)
	await _frames(10)
	await _stand_facing(Vector3(0.15, 0.0, 1.75), TowerGroundEncounter.ENTRY_LOOK)
	await get_tree().create_timer(1.5).timeout
	_expect(encounter.wardrobe_door_angle() == 0.0 and not encounter.is_wardrobe_entry_pending() and events.is_empty() and encounter.wardrobe_interactable.can_interact(player), "a game saved after the door shut finds it shut, nothing replays, and the hand is offered")
	# Coming in without looking at it: it waits until she is near it (and then shuts all the same, her view left alone).
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 2, &"tower_ground_push": 4}, Vector3(30.0, 1.1, 30.0), true)
	await _frames(10)
	var away: Vector3 = _ward_of(Vector3(-1.95, 1.4, 1.0))
	await _stand_facing(_ward_of(Vector3(-0.6, 0.0, 1.0)), away)
	await get_tree().create_timer(1.5).timeout
	_expect(encounter.is_wardrobe_entry_pending() and events.is_empty(), "in the room, looking away and %.1f m from it, it stays ajar" % _flat_to_entry())
	await _stand_facing(Vector3(0.6, 0.0, 1.45), Vector3(0.6, 1.4, 4.0))
	var near_yaw: float = float(player.movement_controller.look_yaw)
	await _until(func() -> bool: return events.has(&"wardrobe_entry_shut"), 600)
	_expect(events == [&"wardrobe_entry_close", &"wardrobe_entry_shut"] and encounter.wardrobe_door_angle() == 0.0 and absf(float(player.movement_controller.look_yaw) - near_yaw) < 0.2, "near it (%.1f m), back to it, it shuts all the same, and her view is not turned" % _flat_to_entry())

	# 8. A reload after the jacket has been seen: no scream, nothing again; the wardrobe stands open. An older game saved after the jacket (before there was a wardrobe) finds it the same.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 3, &"tower_ground_push": 4, &"tower_wardrobe_stage": 2})
	await get_tree().create_timer(1.0).timeout
	_expect(encounter.state == TowerGroundEncounter.State.DONE and _state() == 4 and not encounter.climax_started and events.is_empty(), "a game saved while the jacket was being seen does not replay the scream")
	_expect(not tower.upper_door.is_locked and tower.upper_door.is_open, "and the cabin's door is unlocked and open, as the disturbance leaves it")
	_expect(encounter.jacket != null and encounter.wardrobe_door_angle() > 85.0 and not encounter.wardrobe_interactable.can_interact(player) and _wardrobe_saved() == 3 and tower.props.polaroid.available, "the wardrobe stands open with the jacket in it, nothing is offered, and the camera is upstairs")
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 4, &"tower_ground_push": 4})
	await _frames(10)
	_expect(encounter.wardrobe_door_angle() > 85.0 and encounter.wardrobe_stage == TowerGroundEncounter.Wardrobe.DISTURBANCE_COMPLETE and not encounter.wardrobe_interactable.can_interact(player), "an older save from after the jacket finds the wardrobe open")

	# 9. The tower came first (its cinematic is done): never armed; if it was armed and unfinished, it resolves by itself and plays nothing.
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"fig_tower_cinematic_done": true})
	await get_tree().create_timer(1.5).timeout
	_expect(encounter.state == TowerGroundEncounter.State.DORMANT and encounter.door_interactable == null and encounter.wardrobe_interactable == null and get_tree().get_nodes_in_group(SophiaJacket.GROUP).is_empty(), "once the tower has been played the ground floor is never barricaded and the wardrobe offers nothing")
	await _load({&"fig_departure_done": true, &"fig_loop_done": true, &"tower_ground_state": 1, &"tower_ground_push": 1})
	_expect(encounter.state == TowerGroundEncounter.State.BARRICADED, "(an armed game)")
	SaveManager.set_state_value(&"puzzles", &"fig_tower_cinematic_done", true)
	await _until(func() -> bool: return encounter.state == TowerGroundEncounter.State.DONE, 200)
	_expect(encounter.state == TowerGroundEncounter.State.DONE and tower.lower_door.is_open and _lane_free() and events.is_empty(), "the tower played with the door still barricaded: the door is freed and nothing is played")
	_expect(not encounter.wardrobe_interactable.can_interact(player), "and nothing is offered at the wardrobe afterwards")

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
	return _ray_on(encounter.door_interactable)


## Whether the player's own interaction ray (at its usual 2 m) meets `thing`'s interaction area.
func _ray_on(thing: Node) -> bool:
	var ray: RayCast3D = player.get_node("Head/Camera3D/InteractRay") as RayCast3D
	ray.force_raycast_update()
	var hit: Object = ray.get_collider()
	return hit is Node and (hit as Node).get_parent() == thing and ray.target_position.length() <= 2.01


func _wardrobe_saved() -> int:
	return int(SaveManager.get_state_value(&"puzzles", &"tower_wardrobe_stage", -1))


## A point of the tower's frame (its room) in the wardrobe's frame (for `_stand_facing`).
func _ward_of(tower_point: Vector3) -> Vector3:
	return tower.props.wardrobe.to_local(tower.to_global(tower_point))


## Where the middle of the view meets the plane of the wardrobe's front (the wardrobe's frame).
func _view_on_front(camera: Camera3D) -> Vector3:
	var wardrobe: Node3D = tower.props.wardrobe
	var o: Vector3 = wardrobe.to_local(camera.global_position)
	var d: Vector3 = wardrobe.global_basis.inverse() * (-camera.global_basis.z)
	return o + d * ((SignalTowerProps.WARDROBE_DEPTH * 0.5 - o.z) / d.z)


## Where the middle of her flashlight's beam (along `direction`: its own forward unless given) meets the plane z = `plane_z` of the wardrobe's frame (in that frame).
func _beam_on_plane(light: Node3D, plane_z: float, direction: Vector3 = Vector3.ZERO) -> Vector3:
	var wardrobe: Node3D = tower.props.wardrobe
	var o: Vector3 = wardrobe.to_local(light.global_position)
	var d: Vector3 = wardrobe.global_basis.inverse() * (direction if direction != Vector3.ZERO else -light.global_basis.z)
	return o + d * ((plane_z - o.z) / d.z)


## Nothing solid between `from` and `to` (the player aside; the jacket has no collider).
func _clear_from(from: Vector3, to: Vector3) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player.get_rid()]
	return tower.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Her flashlight's middle as it is drawn: how fast it turns (`rate`, degrees a second of game time over a tenth of a second at least) and, while the encounter aims it as she holds the door, how far it lags
## behind its aim (`lag`, degrees).
func _watch_beam(track: Dictionary, light: Node3D) -> void:
	var forward: Vector3 = -light.global_basis.z
	# Sampled once per drawn frame (as the light was aimed for it), timed by the drawn frames' game time: between drawn frames the view's own lag pulls the light about, and the flashlight puts it back before it is
	# drawn (at the test's time scale there are several physics steps to a drawn frame).
	var frame: int = Engine.get_process_frames()
	var last: int = int(track.get("frame", -1))
	if last == frame:
		return
	track["frame"] = frame
	if track.has("dir") and last >= 0:
		track["acc"] = float(track.get("acc", 0.0)) + rad_to_deg((track["dir"] as Vector3).angle_to(forward))
		track["win"] = float(track.get("win", 0.0)) + get_process_delta_time() * float(frame - last)
		if float(track["win"]) >= 0.1:
			track["rate"] = maxf(float(track.get("rate", 0.0)), float(track["acc"]) / float(track["win"]))
			track["acc"] = 0.0
			track["win"] = 0.0
	track["dir"] = forward
	if bool(light.get("scripted_aim_on")) and encounter.is_gripping_wardrobe():
		track["lag"] = maxf(float(track.get("lag", 0.0)), rad_to_deg(forward.angle_to(light.get("scripted_aim_direction") as Vector3)))


## The door's speed (degrees a second) over at least `window` seconds up to the last sample before the scene took it (`samples`: [time, angle, taken]); 0 if there is too little.
func _speed_before_reveal(samples: Array, window: float) -> float:
	var at: int = -1
	for i: int in samples.size():
		if bool(samples[i][2]):
			at = i
			break
	if at < 1:
		return 0.0
	var t0: float = float(samples[at - 1][0])
	var a0: float = float(samples[at - 1][1])
	for i: int in range(at - 1, -1, -1):
		if t0 - float(samples[i][0]) >= window:
			return (a0 - float(samples[i][1])) / (t0 - float(samples[i][0]))
	return 0.0


## How far the player is (flat) from the right door's middle, where the door's shutting on her way in measures its nearness.
func _flat_to_entry() -> float:
	var at: Vector3 = tower.props.wardrobe.to_global(TowerGroundEncounter.ENTRY_LOOK)
	return Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length()


## Puts the player at `at` (the wardrobe's frame, on the floor) looking at `target` (the wardrobe's frame), still.
func _stand_facing(at: Vector3, target: Vector3) -> void:
	var wardrobe: Node3D = tower.props.wardrobe
	var spot: Vector3 = wardrobe.to_global(Vector3(at.x, 0.0, at.z))
	player.global_position = Vector3(spot.x, tower.global_position.y + 0.1, spot.z)
	player.velocity = Vector3.ZERO
	await _frames(6)
	var camera: Camera3D = player.movement_controller.camera
	var to: Vector3 = wardrobe.to_global(target) - camera.global_position
	player.movement_controller.set("look_yaw", rad_to_deg(atan2(to.x, -to.z)))
	player.movement_controller.set("look_pitch", rad_to_deg(atan2(-to.y, Vector2(to.x, to.z).length())))
	await _frames(6)


## Waits (in physics frames) until `condition` holds; false on timeout.
func _until_physics(condition: Callable, frames: int = 2400) -> bool:
	for i: int in frames:
		if bool(condition.call()):
			return true
		await get_tree().physics_frame
	return bool(condition.call())


## How fast the view turns: `track` keeps the last direction and, over windows of a tenth of a second of game time, the fastest rate seen (`rate`, degrees a second).
func _track_turn(track: Dictionary, forward: Vector3) -> void:
	if track.has("dir"):
		track["acc"] = float(track.get("acc", 0.0)) + rad_to_deg((track["dir"] as Vector3).angle_to(forward))
		track["win"] = float(track.get("win", 0.0)) + get_physics_process_delta_time()
		if float(track["win"]) >= 0.1:
			track["rate"] = maxf(float(track.get("rate", 0.0)), float(track["acc"]) / float(track["win"]))
			track["acc"] = 0.0
			track["win"] = 0.0
	track["dir"] = forward


## The flat distance from `point` to the segment from `a` to `b`.
func _flat_segment_distance(point: Vector3, a: Vector3, b: Vector3) -> float:
	var p: Vector2 = Vector2(point.x, point.z)
	var u: Vector2 = Vector2(a.x, a.z)
	var v: Vector2 = Vector2(b.x, b.z)
	var along: float = clampf((p - u).dot(v - u) / maxf((v - u).length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(u.lerp(v, along))


## Whether a small ball at `at` (the near plane's size) overlaps anything solid but the player.
func _camera_in_solid(at: Vector3) -> bool:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = 0.06
	query.shape = ball
	query.transform = Transform3D(Basis.IDENTITY, at)
	query.exclude = [player.get_rid()]
	return not tower.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## A real mouse movement through the game's input: `dx`, `dy` pixels of the mouse's own movement (`screen_relative`), and the picture's `scale` times that (`relative`: what a scaled picture reports).
func _mouse(dx: float, dy: float = 0.0, scale: float = 1.0) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.screen_relative = Vector2(dx, dy)
	motion.relative = Vector2(dx, dy) * scale
	motion.position = get_viewport().get_visible_rect().size * 0.5
	motion.global_position = motion.position
	Input.parse_input_event(motion)


## Esc, through the game's input.
func _cancel() -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = &"ui_cancel"
	press.pressed = true
	Input.parse_input_event(press)
	await get_tree().process_frame
	await get_tree().process_frame
	var release: InputEventAction = InputEventAction.new()
	release.action = &"ui_cancel"
	release.pressed = false
	Input.parse_input_event(release)
	await get_tree().process_frame


## A key pressed for a frame (read as "just pressed" by whatever polls it).
func _press_key(action: StringName) -> void:
	await get_tree().process_frame
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(action)
	await get_tree().process_frame


## The right door's leaf against her: her body's distance from it (`clear`), her eye in front of the wardrobe (`eye_out`), and frames with her eye inside anything (`camera_hit`).
func _watch_body(track: Dictionary, camera: Camera3D) -> void:
	var leaf: Node3D = tower.props.wardrobe_right_door
	var free_edge: Vector3 = leaf.to_global(Vector3(-SignalTowerProps.WARDROBE_DOOR_WIDTH, 0.0, 0.0))
	track["clear"] = minf(float(track.get("clear", 9.0)), _flat_segment_distance(player.global_position, leaf.global_position, free_edge))
	track["eye_out"] = minf(float(track.get("eye_out", 9.0)), tower.props.wardrobe.to_local(camera.global_position).z - SignalTowerProps.WARDROBE_DEPTH * 0.5)
	if _camera_in_solid(camera.global_position):
		track["camera_hit"] = int(track.get("camera_hit", 0)) + 1


## Records the jacket's visible surface from her eye the first time the door passes each angle of `MARKS` while she holds it.
func _mark(marks: Dictionary, camera: Camera3D) -> void:
	if not encounter.is_gripping_wardrobe():
		return
	var now: float = encounter.wardrobe_door_angle()
	for mark: int in MARKS:
		if now >= float(mark) and not marks.has(mark):
			marks[mark] = _jacket_area(camera.global_position)


## The jacket's triangles (in the world: it does not move), for `_jacket_area`.
func _collect_jacket() -> void:
	jacket_tris.clear()
	for node: Node in encounter.jacket.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var faces: PackedVector3Array = mesh.mesh.get_faces()
		var xf: Transform3D = mesh.global_transform
		for i: int in range(0, faces.size(), 3):
			var a: Vector3 = xf * faces[i]
			var b: Vector3 = xf * faces[i + 1]
			var c: Vector3 = xf * faces[i + 2]
			var n: Vector3 = (b - a).cross(c - a)
			var area: float = n.length() * 0.5 * 10000.0
			if area < 0.01:
				continue
			# Godot's front faces wind clockwise: the outward normal is (c - a) x (b - a).
			jacket_tris.append([(a + b + c) / 3.0, -n.normalized(), area])


## How much of the jacket's surface (cm2) `eye` sees: its triangles that face the eye and whose middle a ray from the eye reaches with nothing in between (the jacket has no collider: a door, the post, the
## wardrobe's side hide it). The dark is not counted: this is what the wardrobe's own shape hides.
func _jacket_area(eye: Vector3) -> float:
	var space: PhysicsDirectSpaceState3D = tower.get_world_3d().direct_space_state
	var seen: float = 0.0
	for t: Array in jacket_tris:
		var p: Vector3 = t[0]
		if (t[1] as Vector3).dot(eye - p) <= 0.0:
			continue
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, p)
		query.exclude = [player.get_rid()]
		if space.intersect_ray(query).is_empty():
			seen += float(t[2])
	return seen


## Counts the Esc presses that reach past the game's own `_input` (where the pause menu would take them).
class UnhandledListener extends Node:
	var cancels: int = 0

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_cancel"):
			cancels += 1
