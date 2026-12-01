extends Node

## Part C1 of the Fig Tree Clearing rework: the signal tower's cabin props for the cinematic. Sophia's instant camera (intact and broken, `TowerPolaroid`) on the east
## window's sill: where it stands, that an interaction ray reaches it, what it says, how the cinematic will take it and put its broken twin on the floor, the light it
## carries (off).
## Run it as a scene; it quits by itself with a non-zero exit code on failure.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_tower_polaroid_smoke"
const TEST_SCENE_PATH: String = "res://scenes/levels/signal_tower_playtest.tscn"

var test_failed: bool = false
var tower: SignalTowerBuilder = null
var player: CharacterBody3D = null
var space: PhysicsDirectSpaceState3D = null


func _ready() -> void:
	DoorController.approach_enabled = false
	# The cabin's camera on its own: on the sill whatever the ground floor's encounter (the North Trail's gate is `north_trail_progression_smoke_test`'s).
	TowerGroundEncounter.gates_the_camera = false
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, TEST_SCENE_PATH, "tower_polaroid_start", "SAVE_LOCATION_DREAM_INTRO")
	GameSettings.set_captions_enabled(true, false)
	var level: Node3D = Node3D.new()
	add_child(level)
	var ground: StaticBody3D = StaticBody3D.new()
	var ground_shape: CollisionShape3D = CollisionShape3D.new()
	var ground_box: BoxShape3D = BoxShape3D.new()
	ground_box.size = Vector3(60.0, 1.0, 60.0)
	ground_shape.shape = ground_box
	ground_shape.position = Vector3(0.0, -0.5, 0.0)
	ground.add_child(ground_shape)
	level.add_child(ground)
	tower = (load("res://scenes/levels/signal_tower.tscn") as PackedScene).instantiate() as SignalTowerBuilder
	level.add_child(tower)
	player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as CharacterBody3D
	level.add_child(player)
	player.global_position = Vector3(3.0, 1.1, 5.6)
	var setup: PlayTestSetup = PlayTestSetup.new()
	setup.player = player
	level.add_child(setup)
	for i: int in 12:
		await get_tree().physics_frame

	space = level.get_world_3d().direct_space_state
	await _run()
	SaveManager.delete_slot(1)
	print("TOWER_POLAROID_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _run() -> void:
	var camera: TowerPolaroid = tower.props.polaroid
	_expect(camera != null and camera.is_inside_tree(), "Sophia's camera is in the cabin")
	_expect(camera.intact.visible and not camera.broken.visible, "it stands whole; its broken twin is out of sight")
	_expect(camera.cinema_light != null and not camera.cinema_light.visible and camera.cinema_light.light_energy == 0.0, "the shot's light is out")
	_expect(camera.pieces.size() == 5, "the broken camera has its five loose pieces (%d)" % camera.pieces.size())
	var eyepiece: Marker3D = camera.intact.find_child("Eyepiece", true, false) as Marker3D
	_expect(eyepiece != null and eyepiece.position.is_equal_approx(PolaroidCameraModel.EYEPIECE_AT), "the camera model has its eyepiece marker (the viewfinder is brought to the eye by it)")
	var probe: Node3D = Node3D.new()
	PolaroidCameraModel.build_intact(probe)
	_expect(probe.find_child("Eyepiece", true, false) != null, "and a copy built for the hands has it too")
	probe.free()

	# It stands on the east window's sill: a ray down meets the sill at its base, and it is inside the opening beside the central post.
	var local: Vector3 = tower.to_local(camera.global_position)
	var down: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(camera.global_position + Vector3.UP * 0.4, camera.global_position + Vector3.DOWN * 0.2)
	down.exclude = [player.get_rid()]
	var sill: Dictionary = space.intersect_ray(down)
	_expect(not sill.is_empty() and absf(float((sill["position"] as Vector3).y) - camera.global_position.y) < 0.03, "its base rests on the sill (%s)" % str(sill.get("position", "nothing")))
	_expect(local.z < -1.9 and local.x < -0.3 and local.x > -1.7, "in the left opening of the east window (%s)" % str(local))
	var lens: Vector3 = (camera.global_basis * Vector3.FORWARD) * -1.0
	_expect(lens.dot(tower.global_basis * Vector3.FORWARD) > 0.9, "its lens is to the glass, towards the house")

	# An interaction ray from where the player stands at that window finds it, and using it says a line, once, and tells whoever is listening.
	player.global_position = tower.to_global(Vector3(-0.72, 3.1, -1.15))
	for i: int in 4:
		await get_tree().physics_frame
	var eye: Vector3 = tower.to_global(Vector3(-0.72, 3.006 + 1.54, -1.15))
	var aim: Vector3 = camera.global_position + Vector3.UP * 0.05
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, aim + (aim - eye).normalized() * 0.1)
	query.collide_with_areas = true
	query.exclude = [player.get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	var found: Node = hit.get("collider") as Node
	while found != null and not found is Interactable:
		found = found.get_parent()
	_expect(found == camera and camera.can_interact(player), "an interaction ray from the window reaches it (hit %s)" % str(hit.get("collider")))
	_expect(tr(camera.get_prompt_text()) == "Examine camera", "its prompt reads \"%s\"" % tr(camera.get_prompt_text()))
	var heard: Array[int] = [0]
	camera.examined.connect(func(_who: Node) -> void: heard[0] += 1)
	camera.interact(player)
	await get_tree().create_timer(0.4).timeout
	_expect(heard[0] == 1 and CaptionManager.panel.visible and CaptionManager.label.text == "Sophia's camera. She would never leave it behind.", "using it raises `examined` and Juliana says what she thinks (%s)" % CaptionManager.label.text)
	# (Using it now starts the player's photography sequence at once; this test is about the camera object alone, so that is stopped.)
	tower.camera_sequence.release()
	await get_tree().process_frame

	# The cinematic's interface: the print slot, the throw's aim, taking the intact one, and the broken one on the floor.
	var slot: Transform3D = camera.print_slot()
	_expect(slot.origin.distance_to(camera.global_position) < 0.12 and slot.origin.y > camera.global_position.y, "the print slot is at the camera's front")
	var post: Vector3 = camera.throw_target()
	_expect(is_equal_approx(tower.to_local(post).x, 0.0) and tower.to_local(post).z < -2.0, "the throw's aim is the window's central post (%s)" % str(tower.to_local(post)))
	camera.pick_up()
	_expect(not camera.intact.visible and not camera.can_interact(player), "taken, the intact camera is gone and cannot be used again")
	camera.place_broken(tower.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(16.0)), TowerPolaroid.LANDING_AT))
	camera.set_cinema_light(true)
	_expect(camera.broken.visible and not camera.intact.visible and camera.cinema_light.visible and camera.cinema_light.light_energy > 1.0, "the broken camera lies at the landing spot, lit")
	var landing: Vector3 = tower.to_local(camera.broken.global_position)
	_expect(landing.distance_to(TowerPolaroid.LANDING_AT) < 0.01, "exactly where it was told to (%s)" % str(landing))
	var spread: float = 0.0
	for piece: Node3D in camera.pieces:
		spread = maxf(spread, piece.position.length())
		_expect(piece.position.y < 0.02, "loose piece %s lies on the floor" % piece.name)
	_expect(spread > 0.15 and spread < 0.35, "the pieces are scattered round the camera (%.2f m)" % spread)
	camera.set_cinema_light(false)
	camera.put_back()
	_expect(camera.intact.visible and not camera.broken.visible and camera.can_interact(player), "it can be put back on its sill")


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
		return
	test_failed = true
	push_error("FAIL - " + message)
	print("FAIL - ", message)
