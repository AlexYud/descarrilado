extends Node

## The North Trail's ground, vegetation walls and camp wood after the milestone 2 polish pass, in the real dream intro:
##   - the trail leaving Clearing A falls in one smooth line (no hollow and no rise: monotone, no step steeper than 0.2 m per metre);
##   - every trail the player is meant to walk is clear for the player's own capsule from end to end: the gate to the tower (the walk in `clearing_sites.json`), the tower to the overlook (both ways: it is one line)
##     and Clearing A to the waiting shed (`tests/data/north_trail_lines.json`): nothing of the forest's invisible wall stands on them, and a capsule can be put at every metre;
##   - the walls hold the dense foliage where it is (not out beyond it): sideways from the middle of the trail, the wall is never more than 1.6 m behind the first dense leaf met at chest height;
##   - the camp's wood: the board that is picked up is never turned end for end (no frame of the lift turns it more than 20 degrees) and the one that is thrown lies where the existing burnt boards leave room, in the fire's own space.
## Run it as a scene; it quits by itself with a non-zero exit code on failure.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_north_trail_polish_smoke"
const LINES_PATH: String = "res://tests/data/north_trail_lines.json"
const SITES_PATH: String = "res://scenes/environment/clearing_sites.json"
const DENSE_BOXES: Array[int] = [0, 4, 9]

var test_failed: bool = false
var level: Node = null
var terrain: Terrain3D = null
var space: PhysicsDirectSpaceState3D = null


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "north_trail_polish_start", "SAVE_LOCATION_DREAM_INTRO")
	level = (load(DREAM_INTRO) as PackedScene).instantiate()
	add_child(level)
	for i: int in 90:
		await get_tree().process_frame
	await _run()
	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	print("NORTH_TRAIL_POLISH_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _run() -> void:
	terrain = level.get_node("Terrain3D") as Terrain3D
	space = level.get_world_3d().direct_space_state
	var sites_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SITES_PATH))
	var extra: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LINES_PATH))
	var route: PackedVector2Array = _line(sites_data["route"]["walk"])
	var tower_overlook: PackedVector2Array = _line(extra["tower_overlook"])
	var a_shed: PackedVector2Array = _line(extra["a_shed"])
	_expect(route.size() > 100 and tower_overlook.size() > 50 and a_shed.size() > 50, "the three trails are read (%d, %d, %d points)" % [route.size(), tower_overlook.size(), a_shed.size()])

	_check_exit_profile(route)
	await get_tree().physics_frame
	_check_clear(route, "the gate to the tower")
	_check_clear(tower_overlook, "the tower to the overlook")
	_check_clear(a_shed, "Clearing A to the waiting shed")
	_check_wall_hugs_foliage(route, "the route", 40)
	_check_wall_hugs_foliage(tower_overlook, "the tower to the overlook", 20)
	await _check_plank()


func _line(flat: Array) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in range(0, flat.size() - 1, 2):
		out.append(Vector2(float(flat[i]), float(flat[i + 1])))
	return out


func _at(line: PackedVector2Array, s: float) -> Vector2:
	var run: float = 0.0
	for i: int in range(1, line.size()):
		var seg: float = line[i].distance_to(line[i - 1])
		if run + seg >= s:
			return line[i - 1].lerp(line[i], (s - run) / maxf(seg, 0.0001))
		run += seg
	return line[line.size() - 1]


func _length(line: PackedVector2Array) -> float:
	var run: float = 0.0
	for i: int in range(1, line.size()):
		run += line[i].distance_to(line[i - 1])
	return run


func _h(p: Vector2) -> float:
	return terrain.data.get_height(Vector3(p.x, 0.0, p.y))


## The way out of Clearing A (from where its floor ends to the upland): one fall, no hollow and no rise.
func _check_exit_profile(route: PackedVector2Array) -> void:
	var a: Vector2 = Vector2(14.0, -42.0)
	var start: float = -1.0
	var length: float = _length(route)
	var s: float = 0.0
	var passed_a: bool = false
	while s < length:
		var d: float = _at(route, s).distance_to(a)
		if d < 1.0:
			passed_a = true
		if passed_a and start < 0.0 and d >= 8.5:
			start = s
		s += 0.5
	_expect(start > 0.0, "the way out of A is found (arc %.1f)" % start)
	if start < 0.0:
		return

	var worst_rise: float = 0.0
	var steepest: float = 0.0
	var previous: float = _h(_at(route, start))
	var arc: float = start + 1.0
	var end: float = start
	while arc < length and _at(route, arc).distance_to(a) <= 23.0:
		var now: float = _h(_at(route, arc))
		worst_rise = maxf(worst_rise, now - previous)
		steepest = maxf(steepest, absf(now - previous))
		previous = now
		end = arc
		arc += 1.0
	_expect(end - start > 12.0, "the stretch out of A is %.0f m long" % (end - start))
	_expect(worst_rise < 0.06, "the ground never rises on the way out of A (largest rise in a metre %.3f m)" % worst_rise)
	_expect(steepest < 0.2, "and no step is steeper than 0.2 m a metre (steepest %.3f m)" % steepest)


## A walking corridor: at every metre of the line, the player's capsule fits at the line or within 1.2 m of it (the lines are shortest ways over the dirt and cut the inner edge of bends, where the dirt is
## under leaves and the player walks a little way in), and the forest's wall is never across the whole width.
func _check_clear(line: PackedVector2Array, label: String) -> void:
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = 0.25
	shape.height = 1.65
	var length: float = _length(line)
	var blocked: Array[String] = []
	var s: float = 0.0
	while s <= length:
		var p: Vector2 = _at(line, s)
		var t: Vector2 = (_at(line, s + 1.5) - _at(line, maxf(s - 1.5, 0.0))).normalized()
		var n: Vector2 = Vector2(-t.y, t.x)
		var free: bool = false
		var who: String = ""
		for offset: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
			var q: Vector2 = p + n * offset
			var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
			query.shape = shape
			query.transform = Transform3D(Basis.IDENTITY, Vector3(q.x, _h(q) + 0.95, q.y))
			var clear: bool = true
			for hit: Dictionary in space.intersect_shape(query, 8):
				var body: Node = hit["collider"] as Node
				if body != null and (str(body.get_path()).find("ForestBoundaries") >= 0 or str(body.name).begins_with("Walls_")):
					clear = false
					who = str(body.name)
					break
			if clear:
				free = true
				break
		if not free:
			blocked.append("%.0f m (%.1f, %.1f) %s" % [s, p.x, p.y, who])
		s += 1.0
	_expect(blocked.is_empty(), "%s (%.0f m) has a clear corridor for the capsule at every metre%s" % [label, length, "" if blocked.is_empty() else ": blocked at " + ", ".join(blocked.slice(0, 4))])


## Sideways from the middle of the route, the wall stands near the first dense leaf: not more than 1.6 m behind it at chest height (the walls follow what is seen).
func _check_wall_hugs_foliage(route: PackedVector2Array, label: String, minimum_samples: int) -> void:
	var boxes: Dictionary = {}
	for id: int in DENSE_BOXES:
		boxes[id] = terrain.assets.get_mesh_asset(id).get_mesh(0).get_aabb()
	if _buckets.is_empty():
		_index_plants(boxes)
	var length: float = _length(route)
	var deep: int = 0
	var samples: int = 0
	var worst: float = 0.0
	var s: float = 12.0
	while s < length - 6.0:
		var p: Vector2 = _at(route, s)
		var t: Vector2 = (_at(route, s + 1.5) - _at(route, s - 1.5)).normalized()
		var n: Vector2 = Vector2(-t.y, t.x)
		for side: float in [-1.0, 1.0]:
			var g: float = _h(p)
			var origin: Vector3 = Vector3(p.x, g + 1.0, p.y)
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + Vector3(n.x, 0.0, n.y) * side * 8.0)
			var hit: Dictionary = space.intersect_ray(query)
			if hit.is_empty() or str((hit["collider"] as Node).get_path()).find("ForestBoundaries") < 0:
				continue
			var wall: float = origin.distance_to(hit["position"])
			var front: float = _first_leaf(p, n * side, wall + 2.0, g)
			if front < 0.0:
				continue
			samples += 1
			worst = maxf(worst, wall - front)
			if wall - front > 1.6:
				deep += 1
		s += 2.0
	_expect(samples > minimum_samples, "%d wall samples along %s (leaves met in front of them)" % [samples, label])
	_expect(deep <= maxi(samples / 25, 1), "along %s the wall is within 1.6 m of the first dense leaf almost everywhere (%d of %d deeper, worst %.2f m)" % [label, deep, samples, worst])


## The dense plants kept in 2 m buckets of the world, each [the world-to-plant transform, its box]: the leaves are looked for in them.
var _buckets: Dictionary = {}


func _index_plants(boxes: Dictionary) -> void:
	for region: Terrain3DRegion in terrain.data.get_regions_active():
		var off: Vector2 = Vector2(region.location) * 64.0
		for id: int in DENSE_BOXES:
			if not region.instances.has(id):
				continue
			var box: AABB = boxes[id]
			for cell: Vector2i in region.instances[id]:
				for xf: Transform3D in region.instances[id][cell][0]:
					var g: Transform3D = Transform3D(xf.basis, xf.origin + Vector3(off.x, 0.0, off.y))
					var scale: float = g.basis.get_scale().y
					if scale * box.end.y < 1.0:
						continue
					var reach: float = maxf(box.size.x, box.size.z) * scale
					for kx: int in range(floori((g.origin.x - reach) / 2.0), floori((g.origin.x + reach) / 2.0) + 1):
						for kz: int in range(floori((g.origin.z - reach) / 2.0), floori((g.origin.z + reach) / 2.0) + 1):
							var key: Vector2i = Vector2i(kx, kz)
							if not _buckets.has(key):
								_buckets[key] = []
							(_buckets[key] as Array).append([g.affine_inverse(), box])


## How far along `dir` from `p` the first dense leaf is met at chest height (the plant's own ellipse, 85% of its box), or -1.
func _first_leaf(p: Vector2, dir: Vector2, reach: float, ground: float) -> float:
	var d: float = 0.0
	while d <= reach:
		var q: Vector2 = p + dir * d
		var point: Vector3 = Vector3(q.x, ground + 1.1, q.y)
		var key: Vector2i = Vector2i(floori(q.x / 2.0), floori(q.y / 2.0))
		for e: Array in _buckets.get(key, []):
			var local: Vector3 = (e[0] as Transform3D) * point
			var box: AABB = e[1]
			if local.y < box.position.y or local.y > box.end.y:
				continue
			var c: Vector3 = box.get_center()
			var hx: float = box.size.x * 0.5 * 0.85
			var hz: float = box.size.z * 0.5 * 0.85
			if pow((local.x - c.x) / hx, 2.0) + pow((local.z - c.z) / hz, 2.0) <= 1.0:
				return d
		d += 0.2
	return -1.0


## The camp's wood: the lift never turns the board end for end, and the throw ends in the fire's own space.
func _check_plank() -> void:
	var sites: ClearingSites = level.find_child("ClearingSites", true, false) as ClearingSites
	var camp: FigClearingSequence = level.get_node("Scenery/FigClearing") as FigClearingSequence
	var life: CampLife = camp.dressing.get_node("CampLife") as CampLife
	var player: CharacterBody3D = get_tree().get_first_node_in_group(&"player") as CharacterBody3D
	for n: Node in level.find_children("*", "", true, false):
		if n.has_method("skip_opening"):
			n.call("skip_opening")
	player.movement_controller.end_cutscene_camera_control()
	player.cutscene_frozen = false
	_expect(sites != null and life != null and player != null, "the camp, its wood and the player are there")
	if life == null or player == null:
		return

	var pile_at: Vector3 = life.pile.global_position
	var fire_at: Vector3 = camp.fire.global_position
	var away: Vector3 = Vector3(fire_at.x - pile_at.x, 0.0, fire_at.z - pile_at.z).normalized()
	player.global_position = Vector3(pile_at.x + away.x * 1.4, terrain.data.get_height(pile_at) + 1.0, pile_at.z + away.z * 1.4)
	player.velocity = Vector3.ZERO
	player.flashlight_controller.set("flicker_enabled", false)
	for i: int in 30:
		await get_tree().physics_frame
	life.boost_hold_seconds = 0.5
	life.boost_settle_seconds = 1.0
	# The wood is offered once Sophia's photograph has been put away (as the log, `CampWaiting`).
	SaveManager.set_state_value(&"puzzles", &"fig_departure_done", true)
	life.pile_interactable.interact(player)
	var previous: Basis = Basis.IDENTITY
	var have_previous: bool = false
	var worst_step: float = 0.0
	var landed: Transform3D = Transform3D.IDENTITY
	var landing_seen: bool = false
	var boost_before_landing: bool = false
	var waited: float = 0.0
	while (life.busy or life._flying != null) and waited < 30.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		var board: Node3D = life._log if life._log != null and is_instance_valid(life._log) else (life._flying if life._flying != null and is_instance_valid(life._flying) else null)
		if board != null:
			var basis: Basis = board.global_basis.orthonormalized()
			if have_previous:
				worst_step = maxf(worst_step, rad_to_deg((previous.inverse() * basis).get_rotation_quaternion().get_angle()))
			previous = basis
			have_previous = true
			if life._flying == board and life._arc != null and not life._arc.is_running() and not landing_seen:
				landing_seen = true
				landed = Transform3D(board.global_basis.orthonormalized(), board.global_position)
		if camp.fire.boost > 0.01 and not landing_seen and life._flying != null and life._arc != null and life._arc.is_running():
			boost_before_landing = true
	_expect(waited < 30.0 and have_previous, "the whole action runs and the board is seen")
	_expect(worst_step < 20.0, "no frame of the pick-up, the carry or the throw turns the board by more than 20 degrees (worst %.1f)" % worst_step)
	_expect(landing_seen, "the board lands")
	_expect(not boost_before_landing, "the fire does not rise before the board has landed")
	if landing_seen:
		var ring: Node3D = camp.fire.get_parent() as Node3D
		var local: Vector3 = ring.global_transform.affine_inverse() * landed.origin
		_expect(local.distance_to(CampLife.LANDING_AT) < 0.01, "it lands at the one target in the campfire's space (%s)" % str(local))
		var long_axis: Vector3 = ring.global_basis.orthonormalized().inverse() * landed.basis.x
		_expect(absf(long_axis.normalized().dot(CampLife.LANDING_LONG.normalized())) > 0.99, "lying along the burnt board it rests on")
		_expect(landed.basis.y.y > 0.95, "and flat (its up is %.2f)" % landed.basis.y.y)


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		test_failed = true
		print("FAIL: ", message)
