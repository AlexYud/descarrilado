extends Node

## The North Trail's two camp sites (`ClearingSites`, milestone 1 of the two-clearing trail), in the real dream intro: that the one camp stands at site A when a game starts and site B is forest
## (its plants shown, its forest walls on, its floor painted as forest floor), that there is still exactly one camp scene and one album and recorder (nothing is duplicated), that the camp at A is level
## and stands on its floor, that the developer preview puts the camp at B, altered, or nowhere, and back, without writing anything to the save, and that a player can stand and walk on the new
## trails' ground. Run it as a scene; it quits by itself with a non-zero exit code on failure.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_clearing_sites_smoke"

var test_failed: bool = false
var level: Node = null
var sites: ClearingSites = null
var camp: FigClearingSequence = null
var terrain: Terrain3D = null


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "clearing_sites_start", "SAVE_LOCATION_DREAM_INTRO")
	level = (load(DREAM_INTRO) as PackedScene).instantiate()
	add_child(level)
	for i: int in 90:
		await get_tree().process_frame
	await _run()
	SaveManager.delete_slot(1)
	print("CLEARING_SITES_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _run() -> void:
	sites = level.find_child("ClearingSites", true, false) as ClearingSites
	camp = level.get_node_or_null("Scenery/FigClearing") as FigClearingSequence
	terrain = level.get_node("Terrain3D") as Terrain3D
	_expect(sites != null and camp != null, "the camp sites and the one camp are in the scene")
	if sites == null or camp == null:
		return

	# One camp, one album, one recorder.
	_expect(level.find_children("*", "FigClearingSequence", true, false).size() == 1, "there is exactly one camp scene")
	_expect(level.find_children("*", "PhotoAlbum", true, false).size() == 1, "exactly one album")
	_expect(level.find_children("*", "CassetteRecorder", true, false).size() == 1, "exactly one cassette recorder")

	# The story's start: the camp at A, B is forest.
	var a: Transform3D = sites.site_frame(&"a")
	var b: Transform3D = sites.site_frame(&"b")
	_expect(sites.camp_site == &"a" and camp.global_transform.origin.distance_to(a.origin) < 0.01, "the camp stands at site A (%s)" % str(camp.global_position))
	_expect(absf(camp.global_rotation.y - a.basis.get_euler().y) < 0.01, "turned to A's yaw")
	_expect(a.origin.distance_to(b.origin) > 45.0, "the two sites are %.1f m apart" % a.origin.distance_to(b.origin))
	_expect(sites.is_forest(&"b") and not sites.is_forest(&"a"), "site B is forest, site A is the camp")
	var fill_b: Node3D = sites.get_node_or_null("Forest_B") as Node3D
	var fill_a: Node3D = sites.get_node_or_null("Forest_A") as Node3D
	_expect(fill_b != null and fill_b.visible and fill_a != null and not fill_a.visible, "B's forest plants are shown, A's are not")
	var walls_b: Node = sites.get_node_or_null("Walls_B")
	_expect(walls_b != null and not (walls_b.get_node("Forest") as CollisionShape3D).disabled and (walls_b.get_node("Camp") as CollisionShape3D).disabled, "B has its forest walls, not its camp walls")
	# The floors: A level at the camp's height; B's middle painted as forest floor (no dirt) away from its trail.
	var level_errors: float = 0.0
	for p: Vector3 in [Vector3(0, 0, 0), Vector3(5, 0, 0), Vector3(0, 0, -5), Vector3(-5, 0, 3)]:
		var w: Vector3 = a * p
		level_errors = maxf(level_errors, absf(terrain.data.get_height(w) - a.origin.y))
	_expect(level_errors < 0.02, "A's floor is level at the camp's height (worst %.3f m)" % level_errors)
	var b_side: Vector3 = b * Vector3(0.0, 0.0, -5.0)
	_expect(int(terrain.data.get_texture_id(b_side).x) != 1, "B's floor away from its trail is forest floor, not the camp's dirt")

	# The preview: the camp at B, altered, then nowhere, then back; nothing saved.
	var before: Dictionary = SaveManager.get_state_section(&"puzzles").duplicate(true)
	sites.preview(&"b", true)
	for i: int in 30:
		await get_tree().process_frame
	var change: AlteredClearing = camp.dressing.get_node_or_null("AlteredClearing") as AlteredClearing
	_expect(camp.global_transform.origin.distance_to(b.origin) < 0.01 and sites.is_forest(&"a"), "preview: the camp at B, A as forest")
	_expect(change != null and change.is_applied, "preview: the camp is altered")
	sites.preview(&"")
	for i: int in 10:
		await get_tree().process_frame
	_expect(not camp.visible and sites.is_forest(&"a") and sites.is_forest(&"b"), "preview: both sites forest, the camp out of the world")
	sites.preview_reset()
	for i: int in 30:
		await get_tree().process_frame
	_expect(camp.visible and sites.camp_site == &"a" and camp.global_transform.origin.distance_to(a.origin) < 0.01, "reset: the camp is back at A")
	_expect(change == null or not change.is_applied, "reset: not altered")
	_expect(SaveManager.get_state_section(&"puzzles") == before, "the preview wrote nothing to the save")

	# Both clearings at once (the playtest preview): the camp at A as it is, a look-only copy at B, altered; nothing of the story duplicated, nothing saved.
	await _check_both_preview(a, b, before)

	# The new trails: a player stands on them (the ground is there and is not walled across).
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ClearingSites.DATA_PATH))["route"]
	var space: PhysicsDirectSpaceState3D = level.get_viewport().world_3d.direct_space_state
	_check_walk(route, space, a, b)
	for key: String in ["t1", "t2"]:
		var flat: Array = route[key]
		var blocked: int = 0
		var samples: int = 0
		for i: int in range(2, flat.size() / 2 - 2, 3):
			var p0: Vector2 = Vector2(flat[i * 2], flat[i * 2 + 1])
			var p1: Vector2 = Vector2(flat[i * 2 + 6], flat[i * 2 + 7]) if (i + 3) * 2 + 1 < flat.size() else p0
			var g0: float = terrain.data.get_height(Vector3(p0.x, 0, p0.y))
			var g1: float = terrain.data.get_height(Vector3(p1.x, 0, p1.y))
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(p0.x, g0 + 1.0, p0.y), Vector3(p1.x, g1 + 1.0, p1.y))
			samples += 1
			if not space.intersect_ray(query).is_empty():
				blocked += 1
		_expect(blocked == 0, "%s: no wall across the trail at waist height (%d of %d steps checked)" % [key, samples - blocked, samples])


func _check_both_preview(a: Transform3D, b: Transform3D, saved_before: Dictionary) -> void:
	var counts_before: Array[int] = _story_counts()
	var props: FigClearingProps = camp.dressing
	var tent: Node3D = camp.get_node("Scenery").get_node_or_null(AlteredClearing.SOPHIA_TENT) as Node3D
	var tent_spot: Vector3 = (b * a.affine_inverse() * tent.global_transform).origin if tent != null else Vector3.ZERO
	var ground_before: int = terrain.data.get_control(tent_spot)
	sites.preview_both(true)
	for i: int in 30:
		await get_tree().process_frame
	var replica: Node3D = sites.replica
	var move: Transform3D = b * a.affine_inverse()
	var scenery: Node = camp.get_node("Scenery")
	_expect(replica != null and _copied(scenery.get_node("FigTree"), move) and _copied(scenery.get_node("Tent"), move) and _copied(camp.get_node("Scenery/CampTable"), move), "both: a copy of the camp stands at B (the fig tree, Juliana's tent and Table A among its %d meshes)" % (replica.find_children("*", "MeshInstance3D", true, false).size() if replica != null else 0))
	_expect(camp.visible and sites.camp_site == &"a" and camp.global_transform.origin.distance_to(a.origin) < 0.01, "both: the camp itself stays at A")
	_expect(not sites.is_forest(&"a") and not sites.is_forest(&"b"), "both: neither site is forest")
	var change: AlteredClearing = camp.dressing.get_node_or_null("AlteredClearing") as AlteredClearing
	_expect(change == null or not change.is_applied, "both: the camp at A is not altered")
	_expect(_story_counts() == counts_before, "both: no second camp, album, recorder, interactable or inspectable (counts %s)" % str(_story_counts()))
	var scripted: int = 0
	var fires: int = 0
	var labels: int = 0
	var tent_meshes: Array[Mesh] = []
	if tent != null:
		for m: Node in tent.find_children("*", "MeshInstance3D", true, false):
			tent_meshes.append((m as MeshInstance3D).mesh)
	var tent_copies: int = 0
	var near_b: int = 0
	for node: Node in replica.find_children("*", "", true, false):
		if node is CampfireFire:
			fires += 1
		elif node.get_script() != null and not node.get_parent() is CampfireFire:
			scripted += 1
		if node is Label3D:
			labels += 1
		if node is MeshInstance3D and (node as MeshInstance3D).mesh in tent_meshes and (node as Node3D).global_position.distance_to(tent_spot) < 2.5:
			tent_copies += 1
		if node is Node3D and (node as Node3D).global_position.distance_to(b.origin) < 12.0:
			near_b += 1
	_expect(scripted == 0 and fires == 1, "both: the copy runs nothing but its own fire (%d scripted nodes, %d fires)" % [scripted, fires])
	_expect(near_b > 100, "both: the copy is at B (%d of its nodes within 12 m of B)" % near_b)
	_expect(tent_copies == 0, "both: Sophia's tent is not in the copy")
	_expect(labels > 5, "both: the page's writing lies on the copy's Table A (%d lines)" % labels)
	_expect(terrain.data.get_control(tent_spot) != ground_before, "both: the ground where her tent stood is pressed")
	_expect(SaveManager.get_state_section(&"puzzles") == saved_before, "both: nothing written to the save")
	sites.preview_reset()
	for i: int in 10:
		await get_tree().process_frame
	_expect(sites.replica == null and not is_instance_valid(replica), "reset: the copy is gone")
	_expect(terrain.data.get_control(tent_spot) == ground_before and sites.is_forest(&"b"), "reset: B's ground given back and B is forest again")


## Every mesh under `node` has a copy in the replica (the same mesh, where `move` puts it).
func _copied(node: Node, move: Transform3D) -> bool:
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	if meshes.is_empty():
		return false
	var copies: Array[Node] = sites.replica.find_children("*", "MeshInstance3D", true, false)
	for m: Node in meshes:
		if not (m as Node3D).is_visible_in_tree():
			continue
		var want: Vector3 = move * (m as Node3D).global_position
		var found: bool = false
		for c: Node in copies:
			if (c as MeshInstance3D).mesh == (m as MeshInstance3D).mesh and (c as Node3D).global_position.distance_to(want) < 0.05:
				found = true
				break
		if not found:
			print("    no copy of ", m.get_path())
			return false
	return true


## The story's things that must exist once: the camp, its album and recorder, and every interactable.
func _story_counts() -> Array[int]:
	return [level.find_children("*", "FigClearingSequence", true, false).size(), level.find_children("*", "PhotoAlbum", true, false).size(), level.find_children("*", "CassetteRecorder", true, false).size(), level.find_children("*", "Interactable", true, false).size(), level.find_children("*", "Inspectable", true, false).size()]


## The whole walk (gate to tower, `route.walk`, as the build framed it): no wall across it at waist height, and no big leaves or trunk in its lane, away from the camp floors.
func _check_walk(route: Dictionary, space: PhysicsDirectSpaceState3D, a: Transform3D, b: Transform3D) -> void:
	var flat: Array = route.get("walk", [])
	_expect(flat.size() > 300, "the walk line is in the data (%d points)" % (flat.size() / 2))
	if flat.size() < 300:
		return
	var points: PackedVector2Array = []
	for i: int in range(0, flat.size() - 1, 2):
		points.append(Vector2(flat[i], flat[i + 1]))
	var floors: Callable = func(p: Vector2) -> bool:
		return p.distance_to(Vector2(a.origin.x, a.origin.z)) < 9.0 or p.distance_to(Vector2(b.origin.x, b.origin.z)) < 9.0
	var blocked: int = 0
	var steps: int = 0
	var first: int = int(float(route.get("walk_t1_arc", 20.0)))
	for i: int in range(first, points.size() - 3, 2):
		var p0: Vector2 = points[i]
		var p1: Vector2 = points[i + 2]
		if floors.call(p0) or floors.call(p1):
			continue
		if p1.distance_to(points[points.size() - 1]) < 5.0:
			continue
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(p0.x, terrain.data.get_height(Vector3(p0.x, 0, p0.y)) + 1.0, p0.y), Vector3(p1.x, terrain.data.get_height(Vector3(p1.x, 0, p1.y)) + 1.0, p1.y))
		steps += 1
		var hit: Dictionary = space.intersect_ray(q)
		if not hit.is_empty():
			blocked += 1
			print("    wall across the walk at %s (%s)" % [hit["position"], hit["collider"]])
	_expect(blocked == 0, "the walk from T1 to the tower: no wall across it at waist height (%d of %d steps clear)" % [steps - blocked, steps])
	# Big leaves (ids 0, 4, 9) and trunks out of the lane.
	var in_lane: int = 0
	for region: Terrain3DRegion in terrain.data.get_regions_active():
		var off: Vector3 = Vector3(region.location.x * 64.0, 0.0, region.location.y * 64.0)
		for id: int in [0, 4, 9, 1, 2, 3, 14]:
			if not region.instances.has(id):
				continue
			for cell: Vector2i in region.instances[id]:
				for xf: Transform3D in region.instances[id][cell][0]:
					var g: Vector2 = Vector2(xf.origin.x + off.x, xf.origin.z + off.z)
					if floors.call(g):
						continue
					var need: float = 1.2 if id in [1, 2, 3, 14] else 1.6
					for i: int in range(first, points.size() - 1, 2):
						if points[i].distance_squared_to(g) < need * need:
							in_lane += 1
							print("    id %d in the lane at %s (%.2f m from the walk)" % [id, g, points[i].distance_to(g)])
							break
	_expect(in_lane == 0, "the walk's lane is clear of big leaves and trunks (%d in it)" % in_lane)


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("  ok: ", message)
	else:
		test_failed = true
		print("  FAILED: ", message)
