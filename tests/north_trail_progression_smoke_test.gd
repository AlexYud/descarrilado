extends Node

## The North Trail's two-clearing story (milestone 2), in the real dream intro, through the game's own objects and their interactions:
##   - state A: the camp at A, B forest; Photo 2 on Table B outside the J & S lockbox, the box shut (0412) with the tower's key in it; the tower's front door locked (the brass key) and the cabin with no camera;
##   - the tower first: the door rattles and stays locked, the cabin has no camera, nothing of the ground floor's encounter is set up;
##   - the lockbox: a wrong code does nothing, 0412 opens it and the key lies in it, in reach;
##   - the switch: never before Photo 2 and the key; never from B's side; once, in the window, from A's side; A forest afterwards (no camp mesh, light, interactable or solid near it), B the altered camp
##     (Sophia's things, the thermos and the lockbox gone, the page, the weak fire, Photo 1 put away if it was not taken); nothing duplicated;
##   - the tower: the barricade is armed while the player is away; the key only unlocks the door (it stays shut, the barricade still holds it), the four pushes force it, the jacket, the climax;
##     the Polaroid only appears after it; the whole cinematic, the wake-up at B (the camp as it was, A still forest), Photo 1 taken at B, the album, the recorder, the shadow and the Ficha;
##   - a game loaded at each stage is put back the same way (the layout, the camp's state, the lockbox, the door, the encounter, the camera).
## `-- bypass`: the player goes from A to the tower by another way, never through the window: B is never altered, the tower and the finale work, and the camp is at B after the wake-up.
## Run it as a scene; it quits by itself with a non-zero exit code on failure. Game time runs fast through the tower's cinematic and the finale.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_north_trail_progression"
const FAST: float = 6.0

var test_failed: bool = false
var bypass: bool = false
var level: Node = null
var sites: ClearingSites = null
var camp: FigClearingSequence = null
var props: FigClearingProps = null
var tower: SignalTowerBuilder = null
var player: CharacterBody3D = null
var terrain: Terrain3D = null
var switches: int = 0


func _ready() -> void:
	bypass = OS.get_cmdline_user_args().has("bypass")
	DoorController.approach_enabled = false
	GameSettings.set_text_locale("en", false)
	GameSettings.set_captions_enabled(true, false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "north_trail_start", "SAVE_LOCATION_DREAM_INTRO")
	await _load_level()
	await _run_story()
	if not OS.get_cmdline_user_args().has("no_loads"):
		await _check_loads()
	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	print("NORTH_TRAIL_PROGRESSION_SMOKE_TEST%s: " % (" (bypass)" if bypass else ""), "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


# ============================================================
# THE STORY, PLAYED
# ============================================================

func _run_story() -> void:
	_expect(sites != null and camp != null and tower != null and player != null, "the dream intro has the camp sites, the one camp, the tower and the player")
	if sites == null or camp == null or tower == null or player == null:
		return

	var a: Vector3 = sites.site_frame(&"a").origin
	var b: Vector3 = sites.site_frame(&"b").origin
	var encounter: TowerGroundEncounter = tower.ground_encounter
	var polaroid: TowerPolaroid = tower.props.polaroid
	var door: DoorController = tower.lower_door
	sites.camp_switched.connect(func() -> void: switches += 1)

	# ---- State A
	_expect_single_story()
	_expect(sites.camp_site == &"a" and camp.global_position.distance_to(a) < 0.01 and sites.is_forest(&"b"), "state A: the camp at A, B is forest")
	var lockbox: JSLockbox = props.lockbox
	var photo_two: Collectible = props.sophia_photo as Collectible
	_expect(lockbox != null and not lockbox.is_unlocked and str(lockbox.code) == "[0, 4, 1, 2]", "the J & S lockbox is shut, its combination 0412")
	_expect(lockbox != null and lockbox.find_child("Key", true, false) == null, "its key is not in reach while it is shut")
	_expect(photo_two != null and photo_two.is_inside_tree() and photo_two.item_id == "photo_sophia" and not lockbox.is_ancestor_of(photo_two) and photo_two.get_parent() == props.log_table, "Photo 2 lies on Table B, outside the lockbox")
	_expect(door.is_locked and door.required_key_id == "brass_signal_key" and door.unlock_only, "the tower's front door is locked, for the brass key, and the key only unlocks it")
	_expect(encounter.state == TowerGroundEncounter.State.DORMANT, "the ground floor's encounter is not set up")
	_expect(polaroid != null and not polaroid.available and not polaroid.intact.visible and not polaroid.can_interact(player), "the cabin has no camera on its sill")

	# ---- The tower first: locked, nothing upstairs.
	await _stand(tower.to_global(Vector3(-0.955, 0.0, 3.0)), 20)
	door.interact(player)
	await _wait(3.0)
	_expect(door.is_locked and not door.is_open and encounter.state == TowerGroundEncounter.State.DORMANT, "the tower first: the door rattles and stays locked, nothing is set up")
	await _stand(tower.to_global(Vector3(-0.72, SignalTowerBuilder.BASE_HEIGHT, -1.15)), 20, false)
	_expect(not polaroid.can_interact(player) and not tower.camera_sequence.running, "the cabin (by the outside stairs) has no camera to use")

	# ---- Not before the photograph and the key: the window does nothing.
	var window: Vector3 = _window_point()
	_expect(window != Vector3.INF, "the trail has a switch window (%s)" % str(window))
	await _stand(sites.entrance_view(&"a").origin, 10)
	await _stand(window, 20)
	_expect(switches == 0 and sites.camp_site == &"a", "before Photo 2 and the key, walking the window changes nothing")

	# ---- The lockbox: a wrong code, then 0412.
	await _stand(camp.to_global(Vector3(3.0, 0.0, 4.5)), 10)
	for step: Array in [[1, 4], [2, 1], [3, 1]]:
		for i: int in int(step[1]):
			lockbox.turn_wheel(int(step[0]), 1)
	await _wait(1.0)
	_expect(not lockbox.is_unlocked and lockbox.find_child("Key", true, false) == null, "a wrong code (0411) does nothing")
	lockbox.turn_wheel(3, 1)
	await _wait(1.6)
	var key: Collectible = lockbox.find_child("Key", true, false) as Collectible
	_expect(lockbox.is_unlocked and bool(SaveManager.get_state_value(&"puzzles", &"js_lockbox_open", false)), "0412 opens the box (saved)")
	_expect(key != null and key.is_inside_tree() and key.item_id == "brass_signal_key" and key.is_visible_in_tree(), "the tower's key lies in it")
	if key != null:
		var eye: Vector3 = lockbox.global_position + lockbox.global_basis.z * 0.55 + Vector3.UP * 0.75
		_expect(_nothing_between(eye, key.global_position, [lockbox]), "nothing lies over the key: a standing player sees it")
		key.interact(player)
		_close_views()
	_expect(player.has_inventory_item("brass_signal_key") and bool(SaveManager.get_state_value(&"collectibles", &"brass_signal_key", false)), "the key is taken")
	await _stand(window, 10)
	_expect(switches == 0, "the key alone does not let A go")

	# ---- Photo 2, read.
	var memory: FigDepartureMemory = camp.get_node("DepartureMemory") as FigDepartureMemory
	photo_two.interact(player)
	_close_views()
	player.inspect_controller.inspect_closed.emit("photo_sophia")
	await _until(func() -> bool: return memory.done, 10.0)
	_expect(player.has_inventory_item("photo_sophia") and memory.done, "Photo 2 is taken and read (Sophia went up the tower)")
	_expect(tr("PHOTO_NOTE_SOPHIA").begins_with("You fell asleep holding your 0412 ticket") and tr("PHOTO_NOTE_SOPHIA").contains("tower") and tr("PHOTO_NOTE_SOPHIA").contains("Five minutes"), "its back speaks of the ticket, and still says she went up the tower for five minutes")
	# (Photo 1 is left on Table A on purpose: it must come back at B after the tower.)

	if not bypass:
		# ---- The switch: not from B's side; once from A's side.
		await _stand(sites.entrance_view(&"b").origin, 10)
		await _stand(window, 20)
		_expect(switches == 0 and sites.camp_site == &"a", "coming from B's side, the window changes nothing")
		await _stand(sites.entrance_view(&"a").origin, 10)
		var inspect_links: int = player.inspect_controller.inspect_closed.get_connections().size()
		await _stand(window, 10)
		_expect(switches == 1 and sites.camp_site == &"b", "coming from A, the camp switches in the window")
		_check_state_b(a, b)
		_expect(player.inspect_controller.inspect_closed.get_connections().size() <= inspect_links + 1, "no listener is added twice (%d -> %d)" % [inspect_links, player.inspect_controller.inspect_closed.get_connections().size()])
		# Back again: nothing switches a second time; A is forest.
		await _stand(sites.entrance_view(&"a").origin, 10)
		await _stand(window, 10)
		_expect(switches == 1, "walking the window again switches nothing")
		await _check_a_is_forest(a)

	# ---- The tower: armed while away, the key only unlocks, the barricade, the jacket, then the camera. (Bypass: straight from A to the tower, never through the window.)
	await _stand(sites.entrance_view(&"a").origin, 5)
	await _until(func() -> bool: return encounter.state == TowerGroundEncounter.State.BARRICADED, 5.0)
	_expect(encounter.state == TowerGroundEncounter.State.BARRICADED and door.is_locked, "the barricade is set up while she is away; the door is still locked")
	await _stand(tower.to_global(Vector3(-0.955, 0.0, 3.0)), 20)
	_expect(encounter._can_push() and encounter.door_interactable.prompt_text == door.unlock_prompt_text, "at the door, with the key: \"Unlock\"")
	encounter.press_door(player)
	await _wait(0.5)
	await _until(func() -> bool: return not door.is_busy(), 10.0)
	_expect(not door.is_locked and not door.is_open and door.ajar_degrees < 0.01 and encounter.state == TowerGroundEncounter.State.BARRICADED and encounter.push_stage == 0, "the key unlocks the door and it stays shut: the barricade still holds it")
	_expect(not player.has_inventory_item("brass_signal_key"), "the key stays in the lock")
	# The same press goes on into the try of the handle (stage 1 is one press).
	await _until(func() -> bool: return encounter.push_stage == 1 and not encounter.busy, 20.0)
	_expect(encounter.push_stage == 1 and encounter._can_push() and encounter.door_interactable.prompt_text == TowerGroundEncounter.PROMPT_PUSH, "and in the same press she tries it: the barricade holds; the door now asks to be pushed")
	for press: int in 2:
		await _stand(tower.to_global(Vector3(-0.2, 0.0, 5.0)), 6)
		encounter.press_door(player)
		await get_tree().physics_frame
		await _until(func() -> bool: return not encounter.busy, 20.0)
	_expect(encounter.state == TowerGroundEncounter.State.OPENED and door.is_open, "two more presses (the gap, the last shove) force the door")
	_expect(not polaroid.available and not polaroid.can_interact(player), "the cabin still has no camera")
	await _stand(tower.to_global(Vector3(-0.5, SignalTowerBuilder.FLOOR_TOP, 0.5)), 6, false)
	encounter.press_wardrobe(player)
	await _until(func() -> bool: return encounter.is_gripping_wardrobe(), 30.0)
	# The mouse on the door (pixels of `screen_relative`, to the right): half way, then on until the jacket is seen.
	var half_open: Callable = func() -> bool:
		encounter.drag_wardrobe(12.0)
		return encounter.wardrobe_door_angle() >= TowerGroundEncounter.REVEAL_AT - 15.0
	await _until(half_open, 30.0)
	_expect(not polaroid.available and not encounter.reveal_fired, "nor while she holds the wardrobe's door half open")
	var open_wardrobe: Callable = func() -> bool:
		encounter.drag_wardrobe(12.0)
		return encounter.reveal_fired
	await _until(open_wardrobe, 30.0)
	await _until(func() -> bool: return encounter.state == TowerGroundEncounter.State.DONE, 40.0)
	_expect(polaroid.available and polaroid.intact.visible, "the shutter overhead: now the camera is on the sill")
	await _until(func() -> bool: return not encounter.climax_started and not encounter.busy, 15.0)

	# ---- The cabin's cinematic, to the black and the wake-up.
	await _stand(tower.to_global(Vector3(-0.72, SignalTowerBuilder.BASE_HEIGHT, -1.15)), 10, false)
	_expect(polaroid.can_interact(player), "the camera can be used")
	var wake: FigTowerWakeUp = camp.get_node("WakeUp") as FigTowerWakeUp
	var woke: Array[bool] = [false]
	wake.woke.connect(func() -> void: woke[0] = true)
	var throw: TowerThrowSequence = tower.throw_sequence
	var seq: TowerCameraSequence = tower.camera_sequence
	Engine.time_scale = FAST
	polaroid.interact(player)
	var ctx: Dictionary = {"tilt": true}
	var asked: float = 0.0
	var waited: float = 0.0
	while not woke[0] and waited < 600.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		TowerPhotoDriver.step(seq, player, ctx, get_process_delta_time())
		if throw._wanted != "":
			asked += get_process_delta_time()
			if asked > 0.5:
				asked = 0.0
				throw.press_interact()
	Engine.time_scale = 1.0
	_expect(woke[0], "the tower's cinematic plays to the black and the wake-up (%.0f s)" % waited)

	# ---- State C: the camp at B as it was; A forest.
	var change: AlteredClearing = props.get_node("AlteredClearing") as AlteredClearing
	_expect(sites.camp_site == &"b" and camp.global_position.distance_to(b) < 0.01 and sites.is_forest(&"a"), "state C: Juliana wakes at B, the camp is there, A is forest")
	_expect(not change.is_applied and camp.get_node("Scenery/Tent2").visible and camp.album.visible and camp.recorder.visible and change.note == null, "the camp is as it was: Sophia's tent, the album and the recorder, no page")
	_expect(camp.fire.baseline > AlteredClearing.FIRE_BASELINE + 0.2, "its fire burns as strongly as at A (%.2f)" % camp.fire.baseline)
	var spot: Vector3 = camp.to_global(FigClearingProps.wake_spot())
	_expect(Vector2(player.global_position.x - spot.x, player.global_position.z - spot.z).length() < 0.1, "she wakes on her bedroll, at B")
	_expect(bypass == not bool(SaveManager.get_state_value(&"puzzles", &"fig_camp_altered", false)), "the altered camp was %s" % ("never seen (bypass)" if bypass else "seen on the way"))
	await _check_a_is_forest(a)
	_expect_single_story()

	# ---- Photo 1, missed at A, taken at B; the album, the recorder, the shadow and the Ficha.
	var photo_one: Collectible = camp.get_node_or_null("Props/PhotoEvening") as Collectible
	_expect(photo_one != null and photo_one.is_visible_in_tree() and photo_one.can_interact(player), "Photo 1, missed at A, lies on Table A at B")
	if photo_one != null:
		photo_one.interact(player)
		_close_views()
	_expect(player.has_inventory_item("photo_evening") and _count("photo_evening") == 1, "it is taken, once")
	await _stand(camp.to_global(Vector3(0.5, 0.0, -1.35)), 6)
	camp.album.interact(player)
	var view: AlbumView = camp.album.view
	_expect(view.is_open() and view.drop_on_slot(0, {"item_id": "photo_evening", "from_slot": -1}) and view.drop_on_slot(1, {"item_id": "photo_sophia", "from_slot": -1}) and view.drop_on_slot(2, {"item_id": "photo_tower", "from_slot": -1}), "the three photographs go in the album")
	Engine.time_scale = FAST
	waited = 0.0
	while camp.stage != FigClearingSequence.Stage.DONE and waited < 300.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if camp.stage == FigClearingSequence.Stage.SHADOW:
			camp.point_view_at_shadow(player)
	Engine.time_scale = 1.0
	_expect(camp.stage == FigClearingSequence.Stage.DONE, "the recorder, the shadow and the Ficha play to their end (%.0f s)" % waited)
	var ficha: Collectible = camp._ficha as Collectible
	_expect(ficha != null and ficha.global_position.distance_to(b) < 8.0, "the Ficha lies on Table B, at B")
	if ficha != null:
		ficha.interact(player)
		_close_views()
	_expect(player.has_inventory_item("juliana_ficha"), "and it is taken")
	_expect(sites.camp_site == &"b" and sites.is_forest(&"a"), "after the Ficha only B is a camp")


## State B, just after the switch.
func _check_state_b(a: Vector3, b: Vector3) -> void:
	var change: AlteredClearing = props.get_node("AlteredClearing") as AlteredClearing
	_expect(camp.global_position.distance_to(b) < 0.01 and sites.is_forest(&"a") and not sites.is_forest(&"b"), "state B: the camp is at B, A is forest")
	_expect(change.is_applied and bool(SaveManager.get_state_value(&"puzzles", &"fig_camp_altered", false)), "the camp is altered (saved)")
	_expect(not camp.get_node("Scenery/Tent2").visible and props.thermos == null and props.lockbox == null and props.jacket == null, "Sophia's tent and jacket, the thermos and the lockbox are gone")
	_expect(not camp.album.visible and camp.recorder.visible and camp.tape_player.current_tape() == CampTapePlayer.TAPE_B and change.note != null and change.note.is_inside_tree(), "the album is gone, the page lies where it stood; the recorder stays, on its second tape")
	_expect(camp.fire.baseline <= AlteredClearing.FIRE_BASELINE + 0.001, "the fire is weaker (%.2f)" % camp.fire.baseline)
	var photo_one: Node3D = camp.get_node_or_null("Props/PhotoEvening") as Node3D
	var photo_area: Area3D = photo_one.get_node_or_null("InteractArea") as Area3D if photo_one != null else null
	_expect(photo_one != null and not photo_one.visible and photo_area != null and photo_area.collision_layer == 0, "Photo 1 (not taken) is put away with the album")
	var fill_a: Node3D = sites.get_node("Forest_A") as Node3D
	var walls_a: Node = sites.get_node("Walls_A")
	_expect(fill_a.visible and not (walls_a.get_node("Forest") as CollisionShape3D).disabled and (walls_a.get_node("Camp") as CollisionShape3D).disabled, "A has its forest plants and its forest walls")
	_expect_single_story()


## Nothing of the camp is at A: no visible mesh or light of it, no interactable, nothing solid of it.
func _check_a_is_forest(a: Vector3) -> void:
	await _stand(sites.site_frame(&"a") * Vector3(0.0, 0.0, 0.0), 30)
	var meshes: int = 0
	var lights: int = 0
	var things: int = 0
	for node: Node in level.find_children("*", "VisualInstance3D", true, false):
		var v: VisualInstance3D = node as VisualInstance3D
		if not v.is_visible_in_tree() or v.global_position.distance_to(a) > 14.0 or player.is_ancestor_of(v) or sites.is_ancestor_of(v):
			continue
		if v is Light3D:
			lights += 1
		elif camp.is_ancestor_of(v):
			meshes += 1
	for node: Node in level.find_children("*", "Interactable", true, false):
		var i: Node3D = node as Node3D
		if i.is_visible_in_tree() and i.global_position.distance_to(a) < 14.0:
			things += 1
	var solid: int = 0
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var frame: Transform3D = sites.site_frame(&"a")
	for z: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		var from: Vector3 = frame * Vector3(-7.0, 0.0, z)
		var to: Vector3 = frame * Vector3(7.0, 0.0, z)
		from.y = terrain.data.get_height(from) + 0.8
		to.y = terrain.data.get_height(to) + 0.8
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
		query.exclude = [player.get_rid()]
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty() and camp.is_ancestor_of(hit["collider"] as Node):
			solid += 1
	_expect(meshes == 0 and lights == 0 and things == 0 and solid == 0, "at A: nothing of the camp (meshes %d, lights %d, interactables %d, solid hits %d)" % [meshes, lights, things, solid])


func _expect_single_story() -> void:
	var counts: Array[int] = []
	for type: String in ["FigClearingSequence", "PhotoAlbum", "CassetteRecorder", "JSLockbox", "TowerGroundEncounter", "TowerPolaroid", "FigTowerWakeUp", "FigDepartureMemory", "ClearingSites"]:
		var found: Array[Node] = level.find_children("*", type, true, false)
		# The altered camp keeps A's lockbox put away (hidden, for the way back) and sets its own beside it: one box in view.
		if type == "JSLockbox":
			found = found.filter(func(n: Node) -> bool: return (n as Node3D).is_visible_in_tree())
			for box: Node in level.find_children("*", type, true, false):
				if not (box as Node3D).is_visible_in_tree():
					_expect(String((box as JSLockbox).persistent_id) == "js_lockbox", "the hidden lockbox is A's, put away (%s)" % String((box as JSLockbox).persistent_id))
		counts.append(found.size())
	_expect(counts.max() <= 1 and counts[0] == 1 and counts[8] == 1, "nothing of the story is duplicated (%s)" % str(counts))


# ============================================================
# A GAME LOADED AT EACH STAGE
# ============================================================

func _check_loads() -> void:
	# [name, puzzles flags, collectibles, expect: site, altered, lockbox open, encounter state, door locked, camera available]
	var cases: Array = [
		["before Photo 2", {}, [], &"a", false, false, TowerGroundEncounter.State.DORMANT, true, false],
		["Photo 2 read, no key", {"fig_departure_done": true}, ["photo_sophia"], &"a", false, false, TowerGroundEncounter.State.BARRICADED, true, false],
		["key taken, still at A", {"fig_departure_done": true, "js_lockbox_open": true}, ["photo_sophia", "brass_signal_key"], &"a", false, true, TowerGroundEncounter.State.BARRICADED, true, false],
		["in altered B", {"fig_departure_done": true, "js_lockbox_open": true, "fig_camp_altered": true}, ["photo_sophia", "brass_signal_key"], &"b", true, true, TowerGroundEncounter.State.BARRICADED, true, false],
		["after the jacket", {"fig_departure_done": true, "js_lockbox_open": true, "fig_camp_altered": true, "tower_ground_state": 4, "tower_ground_push": 4}, ["photo_sophia", "brass_signal_key"], &"b", true, true, TowerGroundEncounter.State.DONE, false, true],
		["bypassed B, after the jacket", {"fig_departure_done": true, "js_lockbox_open": true, "tower_ground_state": 4, "tower_ground_push": 4}, ["photo_sophia", "brass_signal_key"], &"a", false, true, TowerGroundEncounter.State.DONE, false, true],
		["after the blackout", {"fig_departure_done": true, "js_lockbox_open": true, "fig_camp_altered": true, "tower_ground_state": 4, "tower_ground_push": 4, "fig_tower_cinematic_done": true, "fig_tower_wake_done": true, "fig_tower_photo_granted": true}, ["photo_sophia", "brass_signal_key"], &"b", false, true, TowerGroundEncounter.State.DONE, false, true],
		["bypassed B, after the blackout", {"fig_departure_done": true, "js_lockbox_open": true, "tower_ground_state": 4, "tower_ground_push": 4, "fig_tower_cinematic_done": true, "fig_tower_wake_done": true, "fig_tower_photo_granted": true}, ["photo_sophia", "brass_signal_key"], &"b", false, true, TowerGroundEncounter.State.DONE, false, true],
		["after the Ficha", {"fig_departure_done": true, "js_lockbox_open": true, "fig_camp_altered": true, "tower_ground_state": 4, "tower_ground_push": 4, "fig_tower_cinematic_done": true, "fig_tower_wake_done": true, "fig_tower_photo_granted": true, "fig_clearing_recording_done": true}, ["photo_sophia", "brass_signal_key", "photo_evening", "juliana_ficha"], &"b", false, true, TowerGroundEncounter.State.DONE, false, true],
	]
	for entry: Array in cases:
		SaveManager.delete_slot(1)
		SaveManager.create_new_game(1, DREAM_INTRO, "north_trail_load", "SAVE_LOCATION_DREAM_INTRO")
		var flags: Dictionary = entry[1]
		for key: String in flags:
			SaveManager.set_state_value(&"puzzles", StringName(key), flags[key])
		for item: String in entry[2]:
			SaveManager.set_state_value(&"collectibles", StringName(item), true)
		# The tower's door was used with the key in the later states (the door's own saved state).
		if not bool(entry[7]):
			SaveManager.set_state_value(&"doors", &"signal_tower_front_door", {"is_open": true, "is_locked": false, "key_side": 1, "signed_open_angle_degrees": 78.0})
		await _load_level()
		# Away from the tower, so that an eligible encounter is armed.
		await _stand(sites.entrance_view(&"a").origin, 60)
		var name: String = entry[0]
		var change: AlteredClearing = props.get_node("AlteredClearing") as AlteredClearing
		_expect(sites.camp_site == entry[3] and camp.global_position.distance_to(sites.site_frame(entry[3]).origin) < 0.01 and sites.is_forest(&"a") == (entry[3] == &"b"), "load (%s): the camp at %s" % [name, String(entry[3]).to_upper()])
		_expect(change.is_applied == bool(entry[4]), "load (%s): the camp is %saltered" % [name, "" if entry[4] else "not "])
		var box: JSLockbox = props.lockbox
		if box != null:
			_expect(box.is_unlocked == bool(entry[5]), "load (%s): the lockbox is %s" % [name, "open" if entry[5] else "shut"])
		_expect(tower.ground_encounter.state == entry[6], "load (%s): the ground floor's encounter is %s (%d)" % [name, TowerGroundEncounter.State.keys()[entry[6]], tower.ground_encounter.state])
		_expect(tower.lower_door.is_locked == bool(entry[7]), "load (%s): the tower's door is %s" % [name, "locked" if entry[7] else "unlocked"])
		_expect(tower.props.polaroid.available == bool(entry[8]), "load (%s): the camera is %son the sill" % [name, "" if entry[8] else "not "])
		_expect_single_story()
		if name == "in altered B":
			_expect(change.note != null and not camp.album.visible, "load (%s): the page, no album" % name)
		if name.begins_with("after the blackout") or name.begins_with("bypassed B, after the blackout"):
			_expect(camp.album.visible and camp.recorder.visible and camp.get_node("Scenery/Tent2").visible, "load (%s): the camp as it was" % name)


# ============================================================
# HELPERS
# ============================================================

func _load_level() -> void:
	if level != null:
		level.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	level = (load(DREAM_INTRO) as PackedScene).instantiate()
	add_child(level)
	for i: int in 60:
		await get_tree().process_frame
	for n: Node in level.find_children("*", "", true, false):
		if n.has_method("skip_opening"):
			n.call("skip_opening")
	for i: int in 10:
		await get_tree().process_frame
	sites = level.find_child("ClearingSites", true, false) as ClearingSites
	camp = level.get_node_or_null("Scenery/FigClearing") as FigClearingSequence
	props = camp.dressing if camp != null else null
	tower = level.find_children("*", "SignalTowerBuilder", true, false)[0] as SignalTowerBuilder
	terrain = level.get_node("Terrain3D") as Terrain3D
	player = get_tree().get_first_node_in_group(&"player") as CharacterBody3D
	if player != null:
		player.movement_controller.end_cutscene_camera_control()
		player.cutscene_frozen = false
	switches = 0


## Holds the player standing at `at` for a number of physics frames: on the terrain (`on_ground`), or on a floor at `at.y`.
func _stand(at: Vector3, frames: int, on_ground: bool = true) -> void:
	for i: int in frames:
		var ground: float = terrain.data.get_height(at)
		var y: float = (ground if on_ground and not is_nan(ground) else at.y) + 0.9
		player.global_position = Vector3(at.x, y, at.z)
		player.velocity = Vector3.ZERO
		await get_tree().physics_frame


## A point on the A to B trail inside the switch window (with half a metre to spare).
func _window_point() -> Vector3:
	var a: Vector3 = sites.site_frame(&"a").origin
	var b: Vector3 = sites.site_frame(&"b").origin
	for p: Vector2 in sites._leg:
		var da: float = p.distance_to(Vector2(a.x, a.z))
		var db: float = p.distance_to(Vector2(b.x, b.z))
		if da >= ClearingSites.SWITCH_MIN_FROM_A + 0.5 and db >= ClearingSites.SWITCH_MIN_FROM_B + 0.5:
			return Vector3(p.x, 0.0, p.y)
	return Vector3.INF


func _nothing_between(from: Vector3, to: Vector3, ignore: Array) -> bool:
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = false
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return true
	for node: Node in ignore:
		if node == hit["collider"] or node.is_ancestor_of(hit["collider"] as Node):
			return true
	return (hit["position"] as Vector3).distance_to(to) < 0.03


func _count(item_id: String) -> int:
	var n: int = 0
	for slot: Dictionary in player.inventory_controller.get_slots():
		if str(slot.get("id", "")) == item_id:
			n += 1
	return n


func _close_views() -> void:
	player.inspect_controller.close(false)
	player.inventory_ui_controller.close()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(condition: Callable, timeout_seconds: float = 10.0) -> void:
	var waited: float = 0.0
	while not bool(condition.call()) and waited < timeout_seconds:
		await get_tree().process_frame
		waited += get_process_delta_time()


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("  ok: ", message)
	else:
		test_failed = true
		print("  FAILED: ", message)

