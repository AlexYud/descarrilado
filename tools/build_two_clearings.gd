extends Node

## One-shot terrain build for the two-clearing North Trail (run as a scene in a real window):
##   Godot --path . res://tools/build_two_clearings.tscn                 analyses and prints what it would do (writes a map to .godot/)
##   Godot --path . res://tools/build_two_clearings.tscn -- apply        writes the terrain, the forest's walls and scenes/environment/clearing_sites.json
## After `apply` (and after any of the partial stages below that moves ground or plants), run `scripts/tools/align_ground_leaves.tscn -- --apply` and then `scripts/tools/snap_vegetation.tscn -- --apply` (the leaf litter baked here, and the plants on the eased trail ground, are laid onto
## the ground by them; `tests/vegetation_grounded_smoke_test` checks it; the A exit's grading needed both: 154 sheets of leaf litter tipped, one plant put back).
## It refuses to run on terrain it has already built (restore terrain_data/dream_intro and the walls from git or the checkpoint to build again).
##
## The fig tree camp is ONE scene (`Scenery/FigClearing`) that stands at one of two sites; this builds the ground for both:
##   - Site B is the clearing that was always there (64, -3.835, -68). The fire's worn way out and the ground clutter round it, which the camp used to make in the running game (`EastExitPath`, `GroundClutter`),
##     are baked into the terrain here, so that nothing of the terrain is edited while the game is played, wherever the camp stands.
##   - Site A, nearer the gate, is site B's ground copied: B's surroundings (its paint, its plants and trees, the last 21 m of its way in and the first 21 m of its way out) are stamped onto the upland at
##     `A_CENTRE`, turned by `A_YAW_DEGREES`, and its floor levelled with B's shoulders out to 10 m (blended into the natural ground by 16 m). Further out the upland stays as it is.
##   - The North Trail is re-routed through A: the old west leg from the shed fork to 24 m short of B is retired (its paint is forest floor again and the forest beside it grows over it), and two new
##     stretches are cut: T1 from the fork to A's way in, T2 from A's way out to the old leg 24 m short of B. Their ground is the old leg's own (its cross-sections are carried over), their plants are
##     cleared the way the old trail's were.
##   - Each site also gets a FOREST state that the game can show instead of the camp (`ClearingSites`): the camp floor painted back to forest floor except a trail through the middle, a forest of plants
##     (made from the forest ring just outside the floor), and its own walls. Those are data (`clearing_sites.json`), never terrain edits in play.
##   - The walk is FRAMED like the original trails (milestone 1.5, `_frame_pass`): a continuous dirt core with a soft edge, nothing tall in a 2.2 m lane, and wherever a side is open at eye height
##     a stretch of the edge of an original trail (its own plants, at their own distances from the middle) and a second row behind it, so that the way reads as one trail from standing eye height.
##     It runs round B's ways before A copies them, and along the rest of the walk (shed fork to tower) after the trails are cut. The walk line itself goes to the json (`route.walk`) for tests and probes.
##   - The forest's invisible walls (`forest_boundaries.tscn`) are rebuilt with `ForestBoundaryBuilder` inside `EDIT_ZONES` (the authored walls outside them are kept as they are); the walls within
##     `SITE_WALL_RADIUS` of each site go to the json in two versions (camp and forest). They follow what is SEEN (milestone 2 polish): the dense foliage (`WALL_FOLIAGE`: its mesh box, the share of it that is
##     leaves at eye height, how far inside it the wall stands) holds the wall where it is, small and thin plants have no collision at all, dirt under dense leaves is not trail (`yield_path_to_foliage`),
##     and a trail two metres wide between two masses of leaves stays open.
##   - `_grade_a_exit`: the stamp left a hollow 13 m out of A and a rise just past it; the trail's long profile there is replaced by one smooth fall (the cross-section kept).
##   - `_polish_vegetation`: dense foliage over the core of any painted trail is taken off (the junction under the signal tower was grown over), and open ground beside a trail that no leaf covers gets dense
##     foliage of the project's own kinds, so that no gap reads as another way ending at an invisible wall.
##     It also keeps plants out of authored structures (`STRUCTURES`: the train's wagons, the signal tower's shell, stairs, doors, props and rubble, read from the level as it is built in play, each piece an
##     oriented box), keeps the gap fill out of the railway yard (`GAP_SKIP_RECTS`), and clears the lane of the trail from the tower to the overlook (`OVERLOOK_TRAIL`) the way the walk's lane is cleared.
## Stages can be run alone on terrain that is already built (they read the route from `clearing_sites.json`): `-- grade`, `-- vegetation`, `-- pockets`, `-- walls`, in any combination, with `apply` to write
## (`-- vegetation walls apply`); `pockets` (`_fill_pockets`) closes the notches at the walk's own edge listed in `POCKETS` and is never part of the full build. The full build runs them in this order after the trails are cut (`grade`) and framed (`vegetation`), and builds the walls last.

const DATA_DIRECTORY: String = "res://terrain_data/dream_intro"
const LEVEL_SCENE: String = "res://scenes/cinematics/dream_intro.tscn"
const BOUNDARY_SCENE: String = "res://scenes/environment/forest_boundaries.tscn"
const SITES_JSON: String = "res://scenes/environment/clearing_sites.json"
const REPORT_PATH: String = "res://.godot/two_clearings_build_report.txt"
const MAP_PATH: String = "res://.godot/two_clearings_build_map.png"

const GATE: Vector2 = Vector2(10.3, 4.9)
const SHED: Vector2 = Vector2(65.0, -16.0)
const TOWER: Vector2 = Vector2(101.0, -37.0)
const B_CENTRE: Vector2 = Vector2(64.0, -68.0)
const B_FLOOR: float = -3.835
const A_CENTRE: Vector2 = Vector2(14.0, -42.0)
## The camp node's yaw at A: a point at local (x, z) of the camp is at A + Basis(UP, yaw) * (x, 0, z) (B's yaw is 0).
const A_YAW_DEGREES: float = 60.0
const FLOOR_RADIUS: float = 7.5
const HEIGHT_FULL: float = 10.0
const HEIGHT_BLEND: float = 16.0
const COPY_FULL: float = 14.0
const COPY_EDGE: float = 19.0
## The way in and out are copied out to this distance from the middle; the new trails meet them there.
const WAY_COPY_RADIUS: float = 21.0
## The old west leg: retired from this arc (metres from the gate, just past the shed fork) to where it is JOIN_RADIUS from B's middle (it is kept from there on).
const RETIRE_FROM_ARC: float = 23.0
const JOIN_RADIUS: float = 24.0
## T2 meets the old leg here (metres from B's middle): where the old leg, going on to B, is leaving T2's own heading by only a gentle bend (further out the old leg comes from the other side of T2 and the two make a V).
const MERGE_RADIUS: float = 13.5
const EDIT_RECT: Rect2 = Rect2(-10.0, -95.0, 95.0, 97.0)
## The walls are rebuilt in these zones: the first is `EDIT_RECT`; the second takes in the signal tower and the trail junction below it (the ring that was spliced round the tower by hand is rebuilt with the rest, to follow the plants). Faces outside both are the authored ones.
const EDIT_ZONES: Array[Rect2] = [Rect2(-10.0, -95.0, 98.0, 97.0), Rect2(88.0, -95.0, 29.0, 95.0)]
## What each builder is run on: wider than the zone whose faces it gives, so that its open border (a wall is never put on the edge of what it builds, so that a trail can leave it) lies in the other zone's ground.
const BUILD_ZONES: Array[Rect2] = [Rect2(-10.0, -95.0, 101.0, 97.0), Rect2(80.0, -95.0, 37.0, 95.0)]
## How the dense foliage is held by the wall: its measured reach at eye height (`EYE_REACH`) as the share of the mesh box, and how far inside the leaves the wall stands (the player's capsule is 0.25 m in radius: 0.4 lets the leaves be touched and the eye is never more than a hand inside them).
const WALL_FOLIAGE: Dictionary = {0: [0.85, 0.25], 4: [0.85, 0.25], 9: [0.85, 0.25]}
## The ground this near the painted dirt is always walkable (the builder's default is 0.9 m, which with the leaves hanging over the dirt put the wall a metre and more inside them). The dirt under dense leaves is not the trail (`yield_path_to_foliage`), so the wall stands at the leaves: `WALL_FOLIAGE` says how far inside.
const WALL_PATH_CLEAR: float = 0.05
const WALL_TREES: Dictionary = {1: 0.6, 2: 0.6, 3: 0.8, 14: 0.8}
const SITE_WALL_RADIUS: float = 11.5
## Mesh ids: the terrain's scenery (tent, campfire, bench) and the far stands are never copied or moved.
## The ground where the trail leaves A: the stamp (B's shoulders turned, then blended into the upland) leaves a hollow about 13 m from A's middle and a rise just beyond it. `_grade_a_exit` replaces the long profile of that stretch by one smooth
## fall (from where the floor ends to where the trail is on the upland's own slope), carried sideways with the ground's own relief, so the cross-section is kept and only the profile along the way is corrected.
const GRADE_START_R: float = 8.0
const GRADE_END_R: float = 24.0
const GRADE_SHOULDER_FULL: float = 3.5
const GRADE_SHOULDER_END: float = 9.0
const NOT_PLANTS: Array[int] = [15, 16, 19]
const MAX_PLANT_ID: int = 21
const TREE_IDS: Array[int] = [1, 2, 3, 14]
const SMALL_IDS: Array[int] = [5, 8, 11, 12, 20]
const DIRT_ID: int = 1

var apply: bool = false
## `grade`: only the A exit's ground is corrected, in terrain that is already built (the route is read from the sites file); everything else is left as it is.
var grade_only: bool = false
## The stages to run alone on the built terrain: any of `grade`, `vegetation`, `walls` (in that order).
var partial: PackedStringArray = []
## Where the terrain is read from and saved to (`data=res://...` on the command line: to try the build on a copy).
var data_directory: String = DATA_DIRECTORY
var report: PackedStringArray = []
var terrain: Terrain3D = null
var data: Terrain3DData = null
var touched: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var noise: FastNoiseLite = FastNoiseLite.new()
var a_frame: Transform3D
var b_frame: Transform3D
var a_floor: float = 0.0
var old_leg: PackedVector2Array = []
var old_arcs: PackedFloat32Array = []
var shed_line: PackedVector2Array = []
var east_line: PackedVector2Array = []
var join_arc: float = 0.0
var merge_arc: float = 0.0
var t1: PackedVector2Array = []
var t2: PackedVector2Array = []
var cross_sections: Array = []
var site_trail_local: PackedVector2Array = []
var entrance_local: Dictionary = {}
## The ways in and out of a camp, in its own space (B's, carried to A): near them A always takes B's ground, so the ways are whole.
var way_local: Array[PackedVector2Array] = []
var _shed_cost: Dictionary = {}
var _tree_cells: Dictionary = {}


func _ready() -> void:
	apply = OS.get_cmdline_user_args().has("apply")
	for stage_name: String in ["grade", "vegetation", "pockets", "walls"]:
		if OS.get_cmdline_user_args().has(stage_name):
			partial.append(stage_name)
	grade_only = not partial.is_empty()
	rng.seed = 20261126
	noise.seed = 20261126
	noise.frequency = 0.35
	noise.noise_type = FastNoiseLite.TYPE_VALUE
	report.append("build_two_clearings: %s" % ("APPLY" if apply else "analyse only"))
	terrain = Terrain3D.new()
	var state: SceneState = (load(LEVEL_SCENE) as PackedScene).get_state()
	for n: int in state.get_node_count():
		if state.get_node_type(n) != &"Terrain3D":
			continue
		for k: int in state.get_node_property_count(n):
			var property: StringName = state.get_node_property_name(n, k)
			if property == &"assets" or property == &"material":
				terrain.set(property, state.get_node_property_value(n, k))
	if terrain.assets == null or terrain.assets.get_mesh_count() < 20:
		_finish("REFUSED: the level's Terrain3D assets were not found", 1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("data="):
			data_directory = arg.trim_prefix("data=")
	terrain.data_directory = data_directory
	add_child(terrain)
	for i: int in 3:
		await get_tree().process_frame
	data = terrain.data
	if terrain.region_size != 64 or not is_equal_approx(terrain.vertex_spacing, 1.0):
		_finish("REFUSED: unexpected terrain layout", 1)
		return
	if grade_only:
		await _grade_only_run()
		return
	# Already built? (A's floor is level and painted as path.)
	if _is_path(A_CENTRE) and absf(h(A_CENTRE) - h(A_CENTRE + Vector2(4, 0))) < 0.01:
		_finish("REFUSED: site A is already built (restore the terrain and the walls to build again)", 1)
		return
	if _is_path(Vector2(64, -46)):
		_finish("REFUSED: the old forest loop trail is still painted (restore its regions from git first)", 1)
		return

	b_frame = Transform3D(Basis.IDENTITY, Vector3(B_CENTRE.x, B_FLOOR, B_CENTRE.y))
	a_floor = _disc_mean(A_CENTRE, FLOOR_RADIUS)
	a_frame = Transform3D(Basis(Vector3.UP, deg_to_rad(A_YAW_DEGREES)), Vector3(A_CENTRE.x, a_floor, A_CENTRE.y))
	report.append("B floor %.3f (disc relief %.3f); A natural disc mean %.3f relief %.3f" % [B_FLOOR, _disc_relief(B_CENTRE, FLOOR_RADIUS), a_floor, _disc_relief(A_CENTRE, FLOOR_RADIUS)])

	_stage("routes")
	_routes()
	_stage("plan trails")
	_plan_trails()
	if t1.is_empty() or t2.is_empty():
		_finish("REFUSED: no way found for the new trail", 1)
		return

	# ---- edits (made in the loaded data; only saved with `apply`)
	_stage("route and library")
	_assemble_route()
	_build_library()
	_stage("ease T1")
	_ease_trail(t1, 0.3)
	_stage("bake B")
	_bake_site_b()
	_stage("frame B's ways")
	_frame_pass("B", func(p: Vector2) -> bool: return p.distance_to(B_CENTRE) <= WAY_COPY_RADIUS + 2.5)
	var b_sample: Dictionary = _sample_b()
	_record_cross_sections()
	_stage("stamp A")
	_stamp_a(b_sample)
	_stage("cut trails")
	_cut_trails()
	_stage("grade A's exit")
	_grade_a_exit()
	_stage("retire")
	_retire_old_leg()
	_stage("frame T2's end")
	# T2's last stretch is inside the ways' radius but is cut after B's pass (the cut writes the old lane's ground over it): dirt and edges again, the same way
	_frame_pass("T2 end", func(p: Vector2) -> bool: return p.distance_to(B_CENTRE) > MERGE_RADIUS - 1.0 and p.distance_to(B_CENTRE) <= WAY_COPY_RADIUS + 2.5)
	_stage("frame the rest")
	_frame_pass("rest", func(p: Vector2) -> bool: return p.distance_to(B_CENTRE) > WAY_COPY_RADIUS + 2.5 and (p.distance_to(A_CENTRE) > COPY_EDGE or not takes_b(p) or p.distance_to(A_CENTRE) > MERGE_RADIUS))
	_stage("polish vegetation")
	await _polish_vegetation()
	_stage("forest states")
	var forest: Dictionary = _forest_states()
	_stage("walls")
	var walls: Dictionary = _build_walls(forest)
	_stage("map")
	_draw_map(forest)
	report.append("corridor at eye height along the walk (before and after framing):")
	report.append_array(frame_stats)
	if walls.is_empty():
		_finish("REFUSED: walls could not be built", 1)
		return

	if not apply:
		_finish("analysis done; nothing written", 0)
		return

	data.update_maps(Terrain3DRegion.TYPE_MAX, true, false)
	for location: Vector2i in touched:
		var region: Terrain3DRegion = data.get_region(location)
		if region == null:
			continue
		region.set_modified(true)
		region.set_edited(true)
		data.save_region(location, data_directory, false)
		report.append("saved region %s" % location)
	var file: FileAccess = FileAccess.open(BOUNDARY_SCENE, FileAccess.WRITE)
	file.store_string(walls["scene_text"])
	file.close()
	report.append("saved %s" % BOUNDARY_SCENE)
	var out: Dictionary = {
		"version": 1,
		"sites": {
			"a": {"origin": [A_CENTRE.x, a_floor, A_CENTRE.y], "yaw_degrees": A_YAW_DEGREES},
			"b": {"origin": [B_CENTRE.x, B_FLOOR, B_CENTRE.y], "yaw_degrees": 0.0},
		},
		"trail_local": _flat2(site_trail_local),
		"entrance_local": entrance_local,
		"fill_local": forest["fill_local"],
		"paint": forest["paint"],
		"walls": walls["sites"],
		"route": {"t1": _flat2(t1), "t2": _flat2(t2), "retired": _flat2(_retired_line()), "walk": _flat2(route_line), "walk_t1_arc": snappedf(route_from_arc, 0.01)},
	}
	var json: FileAccess = FileAccess.open(SITES_JSON, FileAccess.WRITE)
	json.store_string(JSON.stringify(out))
	json.close()
	report.append("saved %s" % SITES_JSON)
	_finish("applied", 0)


var _t0: int = Time.get_ticks_msec()


func _stage(name: String) -> void:
	print("[%.1f s] %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, name])


func _finish(message: String, code: int) -> void:
	report.append(message)
	var file: FileAccess = FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	file.store_string("\n".join(report))
	file.close()
	print("\n".join(report))
	get_tree().quit(code)


# ============================================================ helpers

func h(p: Vector2) -> float:
	return data.get_height(Vector3(p.x, 0.0, p.y))


func _touch(p: Vector2) -> void:
	touched[data.get_region_location(Vector3(p.x, 0.0, p.y))] = true


## Any cell where the path's dirt shows (base dirt, or dirt over it at all visibly): what must be painted back when a trail is retired, and what a map shows.
func _has_dirt(p: Vector2) -> bool:
	var ids: Vector3 = data.get_texture_id(Vector3(p.x, 0.0, p.y))
	return int(ids.x) == DIRT_ID or (int(ids.y) == DIRT_ID and ids.z > 0.25)


func _is_path(p: Vector2) -> bool:
	var ids: Vector3 = data.get_texture_id(Vector3(p.x, 0.0, p.y))
	if ids.z < 0.5:
		return int(ids.x) == DIRT_ID
	return int(ids.y) == DIRT_ID and ids.z > 0.85


func _disc_mean(c: Vector2, r: float) -> float:
	var t: float = 0.0
	var n: int = 0
	for dz: int in range(-int(r), int(r) + 1):
		for dx: int in range(-int(r), int(r) + 1):
			var p: Vector2 = Vector2(roundf(c.x) + dx, roundf(c.y) + dz)
			if p.distance_to(c) <= r:
				t += h(p)
				n += 1
	return t / n


func _disc_relief(c: Vector2, r: float) -> float:
	var lo: float = INF
	var hi: float = -INF
	for dz: int in range(-int(r), int(r) + 1):
		for dx: int in range(-int(r), int(r) + 1):
			var p: Vector2 = Vector2(roundf(c.x) + dx, roundf(c.y) + dz)
			if p.distance_to(c) <= r:
				lo = minf(lo, h(p))
				hi = maxf(hi, h(p))
	return hi - lo


## A point of the camp's own space (x, z) at a site.
func to_site(frame: Transform3D, local: Vector2) -> Vector2:
	var w: Vector3 = frame * Vector3(local.x, 0.0, local.y)
	return Vector2(w.x, w.z)


func from_site(frame: Transform3D, world: Vector2) -> Vector2:
	var l: Vector3 = frame.affine_inverse() * Vector3(world.x, frame.origin.y, world.y)
	return Vector2(l.x, l.z)


## Where a point near A takes its ground from near B.
func a_to_b(p: Vector2) -> Vector2:
	return to_site(b_frame, from_site(a_frame, p))


func b_to_a(p: Vector2) -> Vector2:
	return to_site(a_frame, from_site(b_frame, p))


## 0..1: how much of B is copied at a point near A (patchy between COPY_FULL and COPY_EDGE, so the edge of the copy is not a circle).
func copy_weight(p: Vector2) -> float:
	var r: float = p.distance_to(A_CENTRE)
	return 1.0 - smoothstep(COPY_FULL, COPY_EDGE, r)


func takes_b(p: Vector2) -> bool:
	if p.distance_to(A_CENTRE) <= WAY_COPY_RADIUS + 2.5:
		var local: Vector2 = from_site(a_frame, p)
		for way: PackedVector2Array in way_local:
			if dist_to_line(local, way) < 3.5:
				return true
	var w: float = copy_weight(p)
	if w >= 0.999:
		return true
	if w <= 0.001:
		return false
	return (noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5) < w


func dist_to_line(p: Vector2, line: PackedVector2Array) -> float:
	var best: float = INF
	for i: int in range(1, line.size()):
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, line[i - 1], line[i]).distance_to(p))
	return best


## [arc, signed lateral (left of the way positive), segment index] of the nearest point of a line.
func project(p: Vector2, line: PackedVector2Array, arcs: PackedFloat32Array) -> Array:
	var best: float = INF
	var out: Array = [0.0, 0.0, 0]
	for i: int in range(1, line.size()):
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, line[i - 1], line[i])
		var d: float = q.distance_to(p)
		if d < best:
			best = d
			var dir: Vector2 = (line[i] - line[i - 1]).normalized()
			var side: float = signf(dir.cross(p - q))
			out = [arcs[i - 1] + q.distance_to(line[i - 1]), d * side, i]
	return out


func arc_table(line: PackedVector2Array) -> PackedFloat32Array:
	var a: PackedFloat32Array = []
	a.resize(line.size())
	var s: float = 0.0
	for i: int in line.size():
		if i > 0:
			s += line[i].distance_to(line[i - 1])
		a[i] = s
	return a


func point_at(line: PackedVector2Array, arcs: PackedFloat32Array, s: float) -> Vector2:
	for i: int in range(1, line.size()):
		if arcs[i] >= s:
			return line[i - 1].lerp(line[i], (s - arcs[i - 1]) / maxf(arcs[i] - arcs[i - 1], 0.0001))
	return line[line.size() - 1]


func tangent_at(line: PackedVector2Array, arcs: PackedFloat32Array, s: float) -> Vector2:
	return (point_at(line, arcs, s + 1.5) - point_at(line, arcs, s - 1.5)).normalized()


func _flat2(line: PackedVector2Array) -> Array:
	var out: Array = []
	for p: Vector2 in line:
		out.append(snappedf(p.x, 0.01))
		out.append(snappedf(p.y, 0.01))
	return out


func smooth(line: PackedVector2Array, passes: int) -> PackedVector2Array:
	var cur: PackedVector2Array = line
	for k: int in passes:
		var nxt: PackedVector2Array = [cur[0]]
		for i: int in range(1, cur.size() - 1):
			nxt.append((cur[i - 1] + cur[i] * 2.0 + cur[i + 1]) * 0.25)
		nxt.append(cur[cur.size() - 1])
		cur = nxt
	return cur


func resample(line: PackedVector2Array, step: float) -> PackedVector2Array:
	var arcs: PackedFloat32Array = arc_table(line)
	var out: PackedVector2Array = []
	var s: float = 0.0
	while s < arcs[arcs.size() - 1]:
		out.append(point_at(line, arcs, s))
		s += step
	out.append(line[line.size() - 1])
	return out


# ============================================================ routes over the painted paths (as they are now)

const GRID_MIN: Vector2i = Vector2i(-14, -100)
const GRID_SIZE: Vector2i = Vector2i(210, 175)


func _gi(x: int, z: int) -> int:
	return (z - GRID_MIN.y) * GRID_SIZE.x + (x - GRID_MIN.x)


func _inside(x: int, z: int) -> bool:
	return x >= GRID_MIN.x and z >= GRID_MIN.y and x < GRID_MIN.x + GRID_SIZE.x and z < GRID_MIN.y + GRID_SIZE.y


## Shortest way between two points, over path cells (or over any ground with a cost, when `cost` is given).
func _dijkstra(a: Vector2, b: Vector2, cost: Callable) -> PackedVector2Array:
	var start: Vector2i = Vector2i(roundi(a.x), roundi(a.y))
	var goal: Vector2i = Vector2i(roundi(b.x), roundi(b.y))
	var n: int = GRID_SIZE.x * GRID_SIZE.y
	var dist: PackedFloat32Array = []
	dist.resize(n)
	dist.fill(INF)
	var prev: PackedInt32Array = []
	prev.resize(n)
	prev.fill(-1)
	var heap: Array = [[0.0, _gi(start.x, start.y)]]
	dist[_gi(start.x, start.y)] = 0.0
	var gidx: int = _gi(goal.x, goal.y)
	var nb: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
	while not heap.is_empty():
		var top: Array = _pop(heap)
		var i: int = top[1]
		if i == gidx:
			break
		if float(top[0]) > dist[i] + 0.001:
			continue
		var x: int = i % GRID_SIZE.x + GRID_MIN.x
		var z: int = i / GRID_SIZE.x + GRID_MIN.y
		for d: Vector2i in nb:
			var nx: int = x + d.x
			var nz: int = z + d.y
			if not _inside(nx, nz):
				continue
			var step: float = cost.call(Vector2(x, z), Vector2(nx, nz))
			if is_inf(step):
				continue
			var nd: float = float(top[0]) + step
			var j: int = _gi(nx, nz)
			if nd < dist[j] - 0.001:
				dist[j] = nd
				prev[j] = i
				_push(heap, [nd, j])
	if is_inf(dist[gidx]):
		return PackedVector2Array()
	var out: PackedVector2Array = []
	var k: int = gidx
	while k != -1:
		out.append(Vector2(k % GRID_SIZE.x + GRID_MIN.x, k / GRID_SIZE.x + GRID_MIN.y))
		k = prev[k]
	out.reverse()
	return out


func _push(heap: Array, item: Array) -> void:
	heap.append(item)
	var c: int = heap.size() - 1
	while c > 0:
		var p: int = (c - 1) / 2
		if heap[p][0] <= heap[c][0]:
			break
		var t: Array = heap[p]
		heap[p] = heap[c]
		heap[c] = t
		c = p


func _pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return top
	heap[0] = last
	var c: int = 0
	while true:
		var l: int = c * 2 + 1
		var r: int = l + 1
		var m: int = c
		if l < heap.size() and heap[l][0] < heap[m][0]:
			m = l
		if r < heap.size() and heap[r][0] < heap[m][0]:
			m = r
		if m == c:
			break
		var t: Array = heap[m]
		heap[m] = heap[c]
		heap[c] = t
		c = m
	return top


var _path_cache: Dictionary = {}


func _path_cell(p: Vector2) -> bool:
	if not _path_cache.has(p):
		var ids: Vector3 = data.get_texture_id(Vector3(p.x, 0.0, p.y))
		_path_cache[p] = int(ids.x) == DIRT_ID or (int(ids.y) == DIRT_ID and ids.z > 0.5)
	return _path_cache[p]


func _on_paths(a: Vector2, b: Vector2) -> float:
	return a.distance_to(b) if _path_cell(b) else INF


func _routes() -> void:
	old_leg = smooth(_dijkstra(GATE, B_CENTRE, _on_paths), 6)
	shed_line = smooth(_dijkstra(GATE, SHED, _on_paths), 6)
	east_line = smooth(_dijkstra(B_CENTRE, TOWER, _on_paths), 6)
	old_arcs = arc_table(old_leg)
	for i: int in old_leg.size():
		if old_leg[i].distance_to(B_CENTRE) <= JOIN_RADIUS:
			join_arc = old_arcs[i]
			break
	for i: int in old_leg.size():
		if old_arcs[i] > join_arc and old_leg[i].distance_to(B_CENTRE) <= MERGE_RADIUS:
			merge_arc = old_arcs[i]
			break
	report.append("old west leg %.1f m (gate to B's middle); kept from arc %.1f (%.1f m from B), retired from %.1f; shed path %.1f m; east leg %.1f m" % [old_arcs[old_arcs.size() - 1], join_arc, JOIN_RADIUS, RETIRE_FROM_ARC, arc_table(shed_line)[shed_line.size() - 1], arc_table(east_line)[east_line.size() - 1]])


# ============================================================ the new trails

var _trail_avoid: Array = []


func _terrain_cost(a: Vector2, b: Vector2) -> float:
	for av: Array in _trail_avoid:
		if b.distance_to(av[0]) < float(av[1]):
			return INF
	var len: float = a.distance_to(b)
	var g: float = absf(h(b) - h(a)) / len
	var c: float = 1.0 + 4.0 * g + 20.0 * maxf(0.0, g - 0.22) + 400.0 * maxf(0.0, g - 0.36)
	# away from the shed path (it must not be seen from it) and from the old leg (it goes)
	if not _shed_cost.has(b):
		var ds: float = dist_to_line(b, shed_line)
		_shed_cost[b] = (12.0 - ds) * 0.5 if ds < 12.0 and b.distance_to(old_leg[0]) > 26.0 else 0.0
	c += float(_shed_cost[b])
	if _tree_cells.has(Vector2i(b)):
		c += 4.0
	return len * c


var _tree_points: Array[Vector2] = []


func _tree_near(p: Vector2, r: float) -> bool:
	for t: Vector2 in _tree_points:
		if t.distance_to(p) < r:
			return true
	return false


func _plan_trails() -> void:
	for region: Terrain3DRegion in data.get_regions_active():
		var off: Vector3 = Vector3(region.location.x * 64.0, 0.0, region.location.y * 64.0)
		for id: int in TREE_IDS:
			if not region.instances.has(id):
				continue
			for cell: Vector2i in region.instances[id]:
				for xf: Transform3D in region.instances[id][cell][0]:
					var g: Vector3 = xf.origin + off
					if EDIT_RECT.has_point(Vector2(g.x, g.z)):
						for dz: int in range(-2, 3):
							for dx: int in range(-2, 3):
								var tc: Vector2i = Vector2i(roundi(g.x) + dx, roundi(g.z) + dz)
								if Vector2(tc).distance_to(Vector2(g.x, g.z)) < 1.6:
									_tree_cells[tc] = true
	# The way into B (the old leg's last stretch) and out of it (the east leg's first), in the camp's own space: what A's copy has at the same places.
	var b_in: PackedVector2Array = []
	for i: int in old_leg.size():
		if old_arcs[i] >= join_arc - 6.0:
			b_in.append(old_leg[i] - B_CENTRE)
	var b_out: PackedVector2Array = []
	for p: Vector2 in east_line:
		b_out.append(p - B_CENTRE)
		if p.distance_to(B_CENTRE) > WAY_COPY_RADIUS + 6.0:
			break
	way_local = [b_in, b_out]
	var in_at: Vector2 = _cross(b_in, WAY_COPY_RADIUS)
	var in_pre: Vector2 = _cross(b_in, WAY_COPY_RADIUS + 3.0)
	var out_at: Vector2 = _cross(b_out, WAY_COPY_RADIUS)
	var out_post: Vector2 = _cross(b_out, WAY_COPY_RADIUS + 3.0)
	var qa: Vector2 = to_site(a_frame, in_at)
	var qa_pre: Vector2 = to_site(a_frame, in_pre)
	var ea: Vector2 = to_site(a_frame, out_at)
	var ea_post: Vector2 = to_site(a_frame, out_post)
	var join: Vector2 = point_at(old_leg, old_arcs, merge_arc)
	var join_pre: Vector2 = point_at(old_leg, old_arcs, merge_arc - 4.0)
	var start: Vector2 = point_at(old_leg, old_arcs, RETIRE_FROM_ARC - 2.0)
	_trail_avoid = [[A_CENTRE, COPY_EDGE - 1.0], [B_CENTRE, MERGE_RADIUS - 1.0]]
	var r1: PackedVector2Array = _dijkstra(start, qa_pre, _terrain_cost)
	var r2: PackedVector2Array = _dijkstra(ea_post, join_pre, _terrain_cost)
	if r1.is_empty() or r2.is_empty():
		return
	var l1: PackedVector2Array = PackedVector2Array([start]) + r1 + PackedVector2Array([qa])
	var l2: PackedVector2Array = PackedVector2Array([ea]) + r2 + PackedVector2Array([join])
	t1 = resample(smooth(resample(l1, 1.0), 10), 1.0)
	t2 = resample(smooth(resample(l2, 1.0), 10), 1.0)
	# The trail through each site in its forest state, in the camp's space: B's mouth to B's exit (through the middle), continuing the ways in and out.
	var mouth: Vector2 = _cross(b_in, FLOOR_RADIUS)
	var exit: Vector2 = _cross(b_out, FLOOR_RADIUS)
	var mouth_dir: Vector2 = (mouth - _cross(b_in, FLOOR_RADIUS + 3.0)).normalized()
	var exit_dir: Vector2 = (_cross(b_out, FLOOR_RADIUS + 3.0) - exit).normalized()
	site_trail_local = []
	for k: int in 25:
		var t: float = float(k) / 24.0
		site_trail_local.append(_bezier(mouth, mouth + mouth_dir * 4.0, exit - exit_dir * 4.0, exit, t))
	# Where the player stands to look into a camp the way they come to it (13 m out on the way in) and from its exit.
	var view_at: Vector2 = _cross(b_in, 13.0)
	entrance_local = {"in": [view_at.x, view_at.y], "in_look": [0.6, -0.8], "out": [_cross(b_out, 11.0).x, _cross(b_out, 11.0).y]}
	var tl1: float = arc_table(t1)[t1.size() - 1]
	var tl2: float = arc_table(t2)[t2.size() - 1]
	report.append("A way in meets T1 at %s (local %s); A way out meets T2 at %s; T2 joins the old leg at %s (arc %.1f)" % [qa, in_at, ea, join, join_arc])
	report.append("T1 %.1f m (max grade %.0f%%), T2 %.1f m (max grade %.0f%%)" % [tl1, _max_grade(t1) * 100.0, tl2, _max_grade(t2) * 100.0])
	var gate_to_a: float = RETIRE_FROM_ARC - 2.0 + tl1 + (WAY_COPY_RADIUS - 0.0)
	var a_rim_to_b_rim: float = (WAY_COPY_RADIUS - FLOOR_RADIUS) + tl2 + (old_arcs[old_arcs.size() - 1] - FLOOR_RADIUS - join_arc)
	report.append("ROUTE gate -> A middle %.1f m (%.0f s walk, %.0f s sprint); A rim -> B rim %.1f m (%.0f s / %.0f s); B middle -> tower %.1f m" % [gate_to_a, gate_to_a / 1.3, gate_to_a / 2.3, a_rim_to_b_rim, a_rim_to_b_rim / 1.3, a_rim_to_b_rim / 2.3, arc_table(east_line)[east_line.size() - 1]])


func _bezier(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return p0 * u * u * u + p1 * 3.0 * u * u * t + p2 * 3.0 * u * t * t + p3 * t * t * t


## Where a line (in the camp's space, from the middle outwards or inwards) crosses a circle round the middle.
func _cross(line: PackedVector2Array, r: float) -> Vector2:
	for i: int in range(1, line.size()):
		var a: float = line[i - 1].length()
		var b: float = line[i].length()
		if (a - r) * (b - r) <= 0.0 and absf(a - b) > 0.0001:
			return line[i - 1].lerp(line[i], (r - a) / (b - a))
	return line[line.size() - 1]


func _max_grade(line: PackedVector2Array) -> float:
	var m: float = 0.0
	for i: int in range(3, line.size(), 3):
		m = maxf(m, absf(h(line[i]) - h(line[i - 3])) / maxf(line[i].distance_to(line[i - 3]), 0.01))
	report.append("  grade profile (every 3 m): %s" % str(_grades(line)))
	return m


# ============================================================ site B: what the camp used to do to the ground in play

func _bake_site_b() -> void:
	var holder: Node3D = Node3D.new()
	add_child(holder)
	holder.global_transform = b_frame
	# The ground clutter round the clearing (`GroundClutter`, the same seed and numbers).
	var clutter: GroundClutter = GroundClutter.new()
	var crng: RandomNumberGenerator = RandomNumberGenerator.new()
	crng.seed = clutter.seed_value
	var centre: Vector3 = b_frame.origin
	var area: float = PI * (clutter.outer_radius * clutter.outer_radius - clutter.inner_radius * clutter.inner_radius)
	var batches: Dictionary = {}
	clutter._fill(terrain, crng, centre, int(area * clutter.tuft_density), GroundClutter.TUFT_IDS, Vector2(0.35, 0.95), batches)
	clutter._fill(terrain, crng, centre, int(area * clutter.leaf_density), [GroundClutter.LEAVES_ID], Vector2(0.2, 0.42), batches)
	clutter._fill(terrain, crng, centre, int(area * clutter.flower_density), GroundClutter.FLOWER_IDS, Vector2(0.6, 1.0), batches)
	clutter._fill(terrain, crng, centre, int(area * clutter.stone_density), GroundClutter.STONE_IDS, Vector2(0.1, 0.28), batches)
	clutter.free()
	var added: int = 0
	for id: int in batches:
		var list: Array[Transform3D] = []
		list.assign(batches[id]["transforms"])
		terrain.get_instancer().add_transforms(id, list, batches[id]["colors"], false)
		added += list.size()
		for xf: Transform3D in list:
			_touch(Vector2(xf.origin.x, xf.origin.z))
	# The worn way out (`EastExitPath`: its paint, and its small plants taken off it; the taller ones on its first stretch).
	var way: EastExitPath = EastExitPath.new()
	way.wear_ground = false
	way.clear_plants = false
	holder.add_child(way)
	way.set_process(false)
	way._wear_one(holder, data, EastExitPath.WAY)
	for p: Vector2 in EastExitPath.WAY:
		_touch(to_site(b_frame, p))
	var strokes: Array = []
	var travelled: float = 0.0
	for i: int in EastExitPath.WAY.size() - 1:
		var from: Vector2 = EastExitPath.WAY[i]
		var to: Vector2 = EastExitPath.WAY[i + 1]
		var length: float = from.distance_to(to)
		var steps: int = maxi(int(ceil(length / 1.2)), 1)
		for step: int in steps + 1:
			var ids: Array[int] = EastExitPath.SMALL_PLANT_IDS.duplicate()
			if travelled <= way.open_length:
				ids.append_array(EastExitPath.TALL_PLANT_IDS)
			strokes.append([to_site(b_frame, from.lerp(to, float(step) / float(steps))), ids])
			travelled += length / float(steps)
	var cleared: int = _remove_where(func(id: int, p: Vector2, _xf: Transform3D) -> bool:
		for s: Array in strokes:
			if id in (s[1] as Array) and p.distance_to(s[0]) < way.brush_size * 0.4:
				return true
		return false, Rect2(B_CENTRE - Vector2(8, 32), Vector2(40, 40)))
	way.queue_free()
	holder.queue_free()
	report.append("site B baked: %d clutter plants added (as GroundClutter made them), exit way painted (%d cells), %d plants cleared off it (as EastExitPath did)" % [added, way.painted, cleared])


## Takes off every instance (plants only) whose origin is in `rect` and for which `test(id, xz, transform)` is true. Returns how many.
func _remove_where(test: Callable, rect: Rect2) -> int:
	var removed: int = 0
	for region: Terrain3DRegion in data.get_regions_active():
		var off: Vector3 = Vector3(region.location.x * 64.0, 0.0, region.location.y * 64.0)
		if not Rect2(Vector2(off.x, off.z), Vector2(64, 64)).intersects(rect):
			continue
		var instances: Dictionary = region.instances
		var changed: bool = false
		for id: int in instances:
			if id in NOT_PLANTS or id >= MAX_PLANT_ID:
				continue
			var cells: Dictionary = instances[id]
			for cell: Vector2i in cells:
				var entry: Array = cells[cell]
				var keep_t: Array[Transform3D] = []
				var keep_c: PackedColorArray = []
				var cell_changed: bool = false
				var colors: PackedColorArray = entry[1]
				var list: Array = entry[0]
				for j: int in list.size():
					var xf: Transform3D = list[j]
					var g: Vector3 = xf.origin + off
					var p: Vector2 = Vector2(g.x, g.z)
					if rect.has_point(p) and test.call(id, p, xf):
						removed += 1
						cell_changed = true
						continue
					keep_t.append(xf)
					keep_c.append(colors[j] if j < colors.size() else Color.WHITE)
				if cell_changed:
					cells[cell] = [keep_t, keep_c, true]
					changed = true
		if changed:
			region.instances = instances
			touched[region.location] = true
	return removed


## Every plant instance in a rect: [id, world transform, colour].
func _instances_in(rect: Rect2) -> Array:
	var out: Array = []
	for region: Terrain3DRegion in data.get_regions_active():
		var off: Vector3 = Vector3(region.location.x * 64.0, 0.0, region.location.y * 64.0)
		if not Rect2(Vector2(off.x, off.z), Vector2(64, 64)).intersects(rect):
			continue
		for id: int in region.instances:
			if id in NOT_PLANTS or id >= MAX_PLANT_ID:
				continue
			for cell: Vector2i in region.instances[id]:
				var entry: Array = region.instances[id][cell]
				var colors: PackedColorArray = entry[1]
				var list: Array = entry[0]
				for j: int in list.size():
					var xf: Transform3D = list[j]
					var g: Transform3D = Transform3D(xf.basis, xf.origin + off)
					if rect.has_point(Vector2(g.origin.x, g.origin.z)):
						out.append([id, g, colors[j] if j < colors.size() else Color.WHITE])
	return out


func _add_instances(list: Array) -> int:
	var by_id: Dictionary = {}
	for e: Array in list:
		var id: int = e[0]
		if not by_id.has(id):
			by_id[id] = [[] as Array[Transform3D], PackedColorArray()]
		(by_id[id][0] as Array[Transform3D]).append(e[1])
		(by_id[id][1] as PackedColorArray).append(e[2])
		_touch(Vector2((e[1] as Transform3D).origin.x, (e[1] as Transform3D).origin.z))
	for id: int in by_id:
		terrain.get_instancer().add_transforms(id, by_id[id][0], by_id[id][1], false)
	return list.size()


# ============================================================ site A: B's ground, turned

func _sample_b() -> Dictionary:
	var rect: Rect2 = Rect2(B_CENTRE - Vector2(25, 25), Vector2(50, 50))
	var plants: Array = []
	for e: Array in _instances_in(rect):
		var xf: Transform3D = e[1]
		var p: Vector2 = Vector2(xf.origin.x, xf.origin.z)
		if p.distance_to(B_CENTRE) <= WAY_COPY_RADIUS + 2.5:
			plants.append([e[0], xf, e[2], xf.origin.y - h(p)])
	return {"plants": plants}


func _stamp_a(b_sample: Dictionary) -> void:
	# Heights: level floor, B's shoulders, blended into the upland.
	var heights: Dictionary = {}
	var max_change: float = 0.0
	var reach: int = int(HEIGHT_BLEND) + 1
	for dz: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			var p: Vector2 = Vector2(roundf(A_CENTRE.x) + dx, roundf(A_CENTRE.y) + dz)
			var r: float = p.distance_to(A_CENTRE)
			if r > HEIGHT_BLEND:
				continue
			var natural: float = h(p)
			var stamped: float = a_floor + (h(a_to_b(p)) - B_FLOOR)
			if r <= FLOOR_RADIUS:
				stamped = a_floor
			var w: float = smoothstep(HEIGHT_FULL, HEIGHT_BLEND, r)
			heights[p] = lerpf(stamped, natural, w)
			max_change = maxf(max_change, absf(heights[p] - natural))
	for p: Vector2 in heights:
		data.set_height(Vector3(p.x, 0.0, p.y), heights[p])
		_touch(p)
	# Paint: B's cells, turned (nearest cell).
	var painted: int = 0
	var paint_reach: int = int(WAY_COPY_RADIUS + 2.5) + 1
	for dz: int in range(-paint_reach, paint_reach + 1):
		for dx: int in range(-paint_reach, paint_reach + 1):
			var p: Vector2 = Vector2(roundf(A_CENTRE.x) + dx, roundf(A_CENTRE.y) + dz)
			if not takes_b(p):
				continue
			var q: Vector2 = a_to_b(p)
			data.set_control(Vector3(p.x, 0.0, p.y), data.get_control(Vector3(roundf(q.x), 0.0, roundf(q.y))))
			_touch(p)
			painted += 1
	# Plants: A's own taken off where B's come.
	var removed: int = _remove_where(func(_id: int, p: Vector2, _xf: Transform3D) -> bool: return takes_b(p), Rect2(A_CENTRE - Vector2(25, 25), Vector2(50, 50)))
	var turn: Basis = Basis(Vector3.UP, deg_to_rad(A_YAW_DEGREES))
	var adds: Array = []
	var trees: int = 0
	for e: Array in b_sample["plants"]:
		var xf: Transform3D = e[1]
		var p: Vector2 = b_to_a(Vector2(xf.origin.x, xf.origin.z))
		if not takes_b(p):
			continue
		var ground: float = h(p)
		if is_nan(ground):
			continue
		adds.append([e[0], Transform3D(turn * xf.basis, Vector3(p.x, ground + float(e[3]), p.y)), e[2]])
		if int(e[0]) in TREE_IDS:
			trees += 1
	var added: int = _add_instances(adds)
	report.append("site A at (%.1f, %.3f, %.1f), yaw %.0f: heights set at %d points (largest change %.2f m), %d cells painted from B, %d of its own plants taken off, %d of B's set down (%d trees)" % [A_CENTRE.x, a_floor, A_CENTRE.y, A_YAW_DEGREES, heights.size(), max_change, painted, removed, added, trees])


# ============================================================ the trails

func _grade_only_run() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SITES_JSON))
	if not parsed is Dictionary:
		_finish("REFUSED: no sites file to read the route from", 1)
		return

	var walk: Array = (parsed as Dictionary)["route"]["walk"]
	route_line = PackedVector2Array()
	for i: int in range(0, walk.size() - 1, 2):
		route_line.append(Vector2(float(walk[i]), float(walk[i + 1])))
	route_arcs = arc_table(route_line)
	a_floor = h(A_CENTRE)
	b_frame = Transform3D(Basis.IDENTITY, Vector3(B_CENTRE.x, B_FLOOR, B_CENTRE.y))
	a_frame = Transform3D(Basis(Vector3.UP, deg_to_rad(A_YAW_DEGREES)), Vector3(A_CENTRE.x, a_floor, A_CENTRE.y))
	if "grade" in partial:
		_grade_a_exit()
	if "vegetation" in partial:
		await _polish_vegetation()
	if "pockets" in partial:
		_fill_pockets()
	var written: Dictionary = {}
	if "walls" in partial:
		var sites_file: Dictionary = parsed as Dictionary
		written = _build_walls({"fill_local": sites_file["fill_local"], "paint": sites_file["paint"]})
		if written.is_empty():
			_finish("REFUSED: walls could not be built", 1)
			return
	if apply and not written.is_empty():
		var boundary_file: FileAccess = FileAccess.open(BOUNDARY_SCENE, FileAccess.WRITE)
		boundary_file.store_string(written["scene_text"])
		boundary_file.close()
		report.append("saved %s" % BOUNDARY_SCENE)
		(parsed as Dictionary)["walls"] = written["sites"]
		var sites_json: FileAccess = FileAccess.open(SITES_JSON, FileAccess.WRITE)
		sites_json.store_string(JSON.stringify(parsed))
		sites_json.close()
		report.append("saved %s (walls)" % SITES_JSON)
	if apply:
		data.update_maps(Terrain3DRegion.TYPE_MAX, true, false)
		for location: Vector2i in touched:
			var region: Terrain3DRegion = data.get_region(location)
			if region == null:
				continue
			region.set_modified(true)
			region.set_edited(true)
			data.save_region(location, data_directory, false)
			report.append("saved region %s" % location)
	_finish("graded" if apply else "analysis done; nothing written", 0)


## Corridors cleared and gaps filled (milestone 2 polish). The ground the trails are painted on must read as the way and nothing else must read as a way:
##   1. no dense foliage over the core of any painted trail (the framing pass cleared the route's own lane, but not the trails that leave it: the junction below the signal tower was grown over);
##   2. open ground beside a trail, where the leaves are not, gets dense foliage of the project's own kinds (a wall of the walls' own model: `WALL_FOLIAGE`), so that no gap looks like another way that ends at an invisible wall.
## It reads the same model of what a plant covers that the walls use (`ForestBoundaryBuilder.stamp_visual`), with no inset.
const CORE_ERODE: float = 0.75
const GAP_NEAR: float = 1.9
const GAP_FAR: float = 4.6
const GAP_CELL: float = 0.5
const VEG_ZONE: Rect2 = Rect2(-10.0, -95.0, 127.0, 97.0)
const GAP_SKIP_DISCS: Array = [[Vector2(14.0, -42.0), 12.0], [Vector2(64.0, -68.0), 12.0], [Vector2(65.0, -16.0), 14.0], [Vector2(101.5, -36.0), 7.0]]
## The railway yard round the parked train keeps the plants it was made with: the gap fill never plants there (it once set bushes inside the first wagon, and beside it under the windows).
const GAP_SKIP_RECTS: Array[Rect2] = [Rect2(-12.0, -40.0, 24.0, 80.0)]
const CLEAR_SKIP_DISCS: Array = [[Vector2(14.0, -42.0), 9.0], [Vector2(64.0, -68.0), 9.0]]
const FILL_KINDS: Array = [[4, 0.4], [0, 0.4], [9, 0.2]]
## Authored structures no plant may stand in or grow through: [node path in the level, margin (metres)]. Their own meshes and box colliders, as they stand (oriented), are the footprint;
## a plant is taken off when its footprint (and, where a third number is given, only a plant at least that tall: the grass and litter under the wagons' floor are hidden by it and stay) (85% of its mesh box at its scale; trunks only for trees) comes within the margin of one and its height overlaps it. The gap fill never plants
## near them. The first wagon is where the game begins (the gap fill once planted bushes in it: the ground under the wagons read as open ground beside the yard's dirt road).
const STRUCTURES: Array = [
	["Train/Wagons", 0.3, 0.9],
	["Scenery/SignalTower/Shell", 0.4],
	["Scenery/SignalTower/StairRamp", 0.6],
	["Scenery/SignalTower/FrontDoor", 1.6],
	["Scenery/SignalTower/BalconyDoor", 0.8],
	["Scenery/SignalTower/Props", 0.2],
	["Scenery/SignalTower/Rubble", 0.1],
]
## The line of sight of the signal tower's camera (`TowerCameraSequence`): from the eye of the player at the east window (`VIEW_SPOT`, this high over the tower's foot) to the focal window of the distant house. Nothing that the camera's rays through
## that window meet (a grid across the window, `SIGHT_MARGIN` times its size) may stand in the way: the plants the rays meet are taken off. Trees beside the line, which frame the house, stay.
const SIGHT_EYE_ABOVE_FOOT: float = 3.79
const SIGHT_MARGIN: float = 1.8
var sight_eye: Vector3 = Vector3.INF
var sight_window: Vector3 = Vector3.INF
var sight_size: Vector2 = Vector2.ZERO

## The trail from the signal tower down to the overlook (its ends; the way between is found over the painted dirt): its lane is kept clear at eye height the way the walk's is
## (`_lane_clearance`), so that the way on reads from where the player stands, in both directions.
const OVERLOOK_TRAIL: Array[Vector2] = [Vector2(99.0, -37.0), Vector2(172.0, 24.0)]


## The footprints of `STRUCTURES` in the level as it is built in play (the tower builds its pieces in `_ready`): [centre, half axis a, half axis b, low y, high y, margin, label], each a
## parallelogram on the ground (the two most nearly level axes of the piece) with its height.
func _structure_boxes() -> Array:
	ClearingSites.paint_terrain = false
	var level: Node = (load(LEVEL_SCENE) as PackedScene).instantiate()
	add_child(level)
	for i: int in 4:
		await get_tree().process_frame
	var out: Array = []
	for entry: Array in STRUCTURES:
		var root: Node = level.get_node_or_null(String(entry[0]))
		if root == null:
			report.append("structure %s not found in the level (no exclusion for it)" % entry[0])
			continue
		var nodes: Array = root.find_children("*", "MeshInstance3D", true, false)
		if root is MeshInstance3D:
			nodes.append(root)
		nodes.append_array(root.find_children("*", "CollisionShape3D", true, false))
		var count: int = 0
		for n: Node in nodes:
			var local: AABB
			var xf: Transform3D
			if n is MeshInstance3D:
				var mesh_node: MeshInstance3D = n as MeshInstance3D
				if mesh_node.mesh == null or not mesh_node.is_visible_in_tree():
					continue
				local = mesh_node.get_aabb()
				xf = mesh_node.global_transform
			else:
				var shape_node: CollisionShape3D = n as CollisionShape3D
				if not (shape_node.shape is BoxShape3D):
					continue
				var size: Vector3 = (shape_node.shape as BoxShape3D).size
				local = AABB(-size * 0.5, size)
				xf = shape_node.global_transform
			var centre: Vector3 = xf * local.get_center()
			var axes: Array = [xf.basis.x * local.size.x * 0.5, xf.basis.y * local.size.y * 0.5, xf.basis.z * local.size.z * 0.5]
			axes.sort_custom(func(a: Vector3, b: Vector3) -> bool: return Vector2(a.x, a.z).length() > Vector2(b.x, b.z).length())
			var low: float = centre.y
			var high: float = centre.y
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					for sz: float in [-1.0, 1.0]:
						var corner: Vector3 = xf * (local.get_center() + Vector3(sx * local.size.x, sy * local.size.y, sz * local.size.z) * 0.5)
						low = minf(low, corner.y)
						high = maxf(high, corner.y)
			out.append([Vector2(centre.x, centre.z), Vector2((axes[0] as Vector3).x, (axes[0] as Vector3).z), Vector2((axes[1] as Vector3).x, (axes[1] as Vector3).z), low, high, float(entry[1]), String(entry[0]), float(entry[2]) if entry.size() > 2 else 0.0])
			count += 1
		report.append("structure %s: %d pieces" % [entry[0], count])
	var towers: Array = level.find_children("*", "SignalTowerBuilder", true, false)
	if not towers.is_empty() and (towers[0] as SignalTowerBuilder).house != null:
		var tower_node: SignalTowerBuilder = towers[0] as SignalTowerBuilder
		sight_eye = tower_node.to_global(Vector3(TowerCameraSequence.VIEW_SPOT.x, SIGHT_EYE_ABOVE_FOOT, TowerCameraSequence.VIEW_SPOT.y))
		sight_window = tower_node.house.get_window_world(1)
		sight_size = Vector2(1.0, 1.4) * tower_node.house.scale.x
	level.queue_free()
	await get_tree().process_frame
	ClearingSites.paint_terrain = true
	return out


## How far a ground point is from a structure piece's footprint (0 inside it).
func _structure_distance(p: Vector2, box: Array) -> float:
	var c: Vector2 = box[0]
	var a: Vector2 = box[1]
	var b: Vector2 = box[2]
	var det: float = a.x * b.y - a.y * b.x
	if absf(det) < 0.0001:
		var axis: Vector2 = a if a.length() >= b.length() else b
		return Geometry2D.get_closest_point_to_segment(p, c - axis, c + axis).distance_to(p)
	var d: Vector2 = p - c
	var u: float = clampf((d.x * b.y - d.y * b.x) / det, -1.0, 1.0)
	var v: float = clampf((a.x * d.y - a.y * d.x) / det, -1.0, 1.0)
	return (c + a * u + b * v).distance_to(p)


## Whether a plant (its id, its place on the ground, its transform with the ground height in the origin) stands in or grows through a structure piece.
func _plant_in_structure(id: int, p: Vector2, xf: Transform3D, boxes: Array, reach: Dictionary) -> String:
	var s: float = xf.basis.get_scale().y
	var box_of: AABB = reach.get(id, AABB())
	var radius: float = 0.4 * s if id in TREE_IDS else maxf(box_of.size.x, box_of.size.z) * 0.5 * 0.85 * s
	var bottom: float = xf.origin.y
	var top: float = xf.origin.y + maxf(box_of.end.y, 0.2) * s
	for box: Array in boxes:
		if top < float(box[3]) - 0.05 or bottom > float(box[4]):
			continue
		if top - bottom < float(box[7]):
			continue
		if _structure_distance(p, box) < radius + float(box[5]):
			return String(box[6])
	return ""


## A cell of a painted trail as the forest's walls read it (`ForestBoundaryBuilder._is_path`): dirt as the base not under grass, or dirt laid over something else almost fully.
func _trail_cell(p: Vector2) -> bool:
	var at: Vector3 = Vector3(p.x, 0.0, p.y)
	if is_nan(data.get_height(at)) or data.get_control_auto(at):
		return false
	var ids: Vector3 = data.get_texture_id(at)
	if int(ids.x) == DIRT_ID:
		return not (int(ids.y) == 2 and ids.z > 0.5)
	return int(ids.y) == DIRT_ID and ids.z > 0.85


## The shortest way over painted dirt between two points (a 1 m grid, eight neighbours), smoothed: the line a trail's lane is cleared along.
func _dirt_line(from: Vector2, to: Vector2) -> PackedVector2Array:
	var snap: Callable = func(c: Vector2i) -> Vector2i:
		for r: int in range(0, 12):
			for dz: int in range(-r, r + 1):
				for dx: int in range(-r, r + 1):
					if _trail_cell(Vector2(c.x + dx, c.y + dz)):
						return Vector2i(c.x + dx, c.y + dz)
		return c
	var a: Vector2i = snap.call(Vector2i(roundi(from.x), roundi(from.y)))
	var b: Vector2i = snap.call(Vector2i(roundi(to.x), roundi(to.y)))
	var heap: Array = []
	_push(heap, [0.0, a])
	var best: Dictionary = {a: 0.0}
	var came: Dictionary = {}
	var found: bool = false
	while not heap.is_empty():
		var cur: Array = _pop(heap)
		var c: Vector2i = cur[1]
		if c == b:
			found = true
			break
		if float(cur[0]) > float(best.get(c, INF)):
			continue
		for dz: int in [-1, 0, 1]:
			for dx: int in [-1, 0, 1]:
				if dx == 0 and dz == 0:
					continue
				var n: Vector2i = c + Vector2i(dx, dz)
				if not _trail_cell(Vector2(n)):
					continue
				var cost: float = float(cur[0]) + (1.414 if dx != 0 and dz != 0 else 1.0)
				if cost < float(best.get(n, INF)):
					best[n] = cost
					came[n] = c
					_push(heap, [cost, n])
	if not found:
		report.append("no painted way between %s and %s" % [str(from), str(to)])
		return PackedVector2Array()
	var cells: PackedVector2Array = PackedVector2Array()
	var c2: Vector2i = b
	while c2 != a:
		cells.append(Vector2(c2))
		c2 = came[c2]
	cells.append(Vector2(a))
	cells.reverse()
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in cells.size():
		var sum: Vector2 = Vector2.ZERO
		var k: int = 0
		for j: int in range(maxi(i - 3, 0), mini(i + 4, cells.size())):
			sum += cells[j]
			k += 1
		out.append(sum / float(k))
	out[0] = cells[0]
	out[out.size() - 1] = cells[cells.size() - 1]
	return out


func _polish_vegetation() -> void:
	var structures: Array = await _structure_boxes()
	var plant_boxes: Dictionary = {}
	for id: int in MAX_PLANT_ID:
		var asset: Terrain3DMeshAsset = terrain.assets.get_mesh_asset(id)
		if asset != null and asset.get_mesh(0) != null:
			plant_boxes[id] = asset.get_mesh(0).get_aabb()
	var cover_config: Dictionary = {}
	for id: int in WALL_FOLIAGE:
		var box: AABB = terrain.assets.get_mesh_asset(id).get_mesh(0).get_aabb()
		cover_config[id] = {"box": box, "low": 0.0, "high": box.end.y, "fill": float(WALL_FOLIAGE[id][0]), "inset": 0.0}
	var cover: FillAwareBuilder = FillAwareBuilder.new()
	cover.zone = VEG_ZONE
	cover.wall_plants = {}
	cover.visual_plants = cover_config
	cover.block_from_height = 1.0
	cover.close_gap = 0.0
	cover.prepare_plants(terrain)
	var cols: int = int(ceilf(VEG_ZONE.size.x / cover.CELL))

	# 1. The core of every painted trail: dirt cells at least CORE_ERODE from any non-dirt cell.
	var core: Dictionary = {}
	var step: float = 0.5
	var reach: int = int(CORE_ERODE / step)
	for row: int in int(VEG_ZONE.size.y / step):
		for col: int in int(VEG_ZONE.size.x / step):
			var p: Vector2 = VEG_ZONE.position + Vector2((float(col) + 0.5) * step, (float(row) + 0.5) * step)
			if _in_discs(p, CLEAR_SKIP_DISCS) or not cover._is_path(p.x, p.y):
				continue
			var inside: bool = true
			for dz: int in range(-reach, reach + 1):
				for dx: int in range(-reach, reach + 1):
					if not cover._is_path(p.x + dx * step, p.y + dz * step):
						inside = false
						break
				if not inside:
					break
			if inside:
				core[Vector2i(col, row)] = true
	var test_config: Dictionary = {}
	for id: int in WALL_FOLIAGE:
		test_config[id] = (cover_config[id] as Dictionary).duplicate()
		test_config[id]["inset"] = float(WALL_FOLIAGE[id][1])
	var removed: int = _remove_where(func(id: int, p: Vector2, xf: Transform3D) -> bool:
		if not test_config.has(id):
			return false
		return _plant_covers(test_config[id], Transform3D(xf.basis, Vector3(p.x, 0.0, p.y)), core, step), VEG_ZONE)
	report.append("corridors: %d core cells of painted trail, %d dense plants taken off them" % [core.size(), removed])

	# 1b. The trail from the tower to the overlook: its lane kept clear at eye height, as the walk's is (nothing that reaches the hips or the eyes within `LANE_CLEAR` of the middle plus its
	# own reach; trees keep their trunks off the dirt). It was framed as forest by the walk's framing, which saw only the walk's own line.
	var overlook: PackedVector2Array = _dirt_line(OVERLOOK_TRAIL[0], OVERLOOK_TRAIL[1])
	if overlook.size() > 10:
		var lane_removed: int = _remove_where(func(id: int, p: Vector2, xf: Transform3D) -> bool:
			var d: float = dist_to_line(p, overlook)
			if d > 4.5:
				return false
			if id in TREE_IDS:
				return d < 1.2
			return d < _lane_clearance(id, xf), _bounds(overlook).grow(5.0))
		report.append("the tower to the overlook: %d m of trail over the dirt, %d plants taken out of its lane" % [roundi(arc_table(overlook)[overlook.size() - 1]), lane_removed])

	# 2. The gaps. Ground that is open (no plant covers it), 1.9 to 4.6 m from the dirt (the wall would stand out there, in the open), gets a plant, nearest the trail first.
	cover.prepare_plants(terrain)
	cover._compute_path_distance()
	var covered: PackedByteArray = cover._blocked.duplicate()
	var distance: PackedFloat32Array = cover._path_distance
	var candidates: Array = []
	for i: int in covered.size():
		if covered[i] == 1 or distance[i] < GAP_NEAR or distance[i] > GAP_FAR:
			continue
		var p: Vector2 = cover._cell_center(i % cols, i / cols)
		if _in_discs(p, GAP_SKIP_DISCS) or is_nan(h(p)):
			continue
		var in_skip_rect: bool = false
		for rect: Rect2 in GAP_SKIP_RECTS:
			if rect.has_point(p):
				in_skip_rect = true
		if in_skip_rect:
			continue
		var near_structure: bool = false
		for box: Array in structures:
			if _structure_distance(p, box) < 2.5:
				near_structure = true
				break
		if near_structure:
			continue
		candidates.append([distance[i], i])
	candidates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var colours: Dictionary = {}
	for e: Array in _instances_in(VEG_ZONE):
		if WALL_FOLIAGE.has(e[0]):
			if not colours.has(e[0]):
				colours[e[0]] = []
			(colours[e[0]] as Array).append(e[2])
	var gap_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	gap_rng.seed = 20261127
	var adds: Array = []
	for c: Array in candidates:
		var i: int = c[1]
		if cover._blocked[i] == 1:
			continue
		var p: Vector2 = cover._cell_center(i % cols, i / cols) + Vector2(gap_rng.randf_range(-0.2, 0.2), gap_rng.randf_range(-0.2, 0.2))
		var pick: float = gap_rng.randf()
		var id: int = 4
		var acc: float = 0.0
		for kind: Array in FILL_KINDS:
			acc += float(kind[1])
			if pick <= acc:
				id = int(kind[0])
				break
		var s: float = gap_rng.randf_range(1.05, 1.35) if id == 9 else gap_rng.randf_range(0.85, 1.15)
		var basis: Basis = Basis(Vector3.UP, gap_rng.randf() * TAU).scaled(Vector3(s, s, s))
		var ground: float = h(p)
		if is_nan(ground):
			continue
		var tints: Array = colours.get(id, [Color.WHITE])
		var placed: Transform3D = Transform3D(basis, Vector3(p.x, ground, p.y))
		if (overlook.size() > 10 and dist_to_line(p, overlook) < _lane_clearance(id, placed)) or dist_to_line(p, route_line) < _lane_clearance(id, placed):
			continue
		adds.append([id, placed, tints[gap_rng.randi() % tints.size()]])
		cover.stamp_visual(cover_config[id], placed)
	var added: int = _add_instances(adds)
	report.append("gaps: %d candidate cells of open ground beside the trails, %d dense plants set down" % [candidates.size(), added])
	# 3. Nothing in or through the authored structures (`STRUCTURES`): taken off whatever put it there.
	var hits: Dictionary = {}
	var groups: Dictionary = {}
	for box: Array in structures:
		if not groups.has(box[6]):
			groups[box[6]] = []
		(groups[box[6]] as Array).append(box)
	for label: String in groups:
		var pieces: Array = groups[label]
		var span: Rect2 = Rect2()
		var first_box: bool = true
		for box: Array in pieces:
			var c: Vector2 = box[0]
			var r: float = (box[1] as Vector2).length() + (box[2] as Vector2).length() + 3.0
			var piece: Rect2 = Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
			span = piece if first_box else span.merge(piece)
			first_box = false
		_remove_where(func(id: int, p: Vector2, xf: Transform3D) -> bool:
			var where: String = _plant_in_structure(id, p, xf, pieces, plant_boxes)
			if where == "":
				return false
			hits[where] = int(hits.get(where, 0)) + 1
			return true, span)
	report.append("structures: plants taken out of them %s" % str(hits))
	# 4. The camera's line of sight to the house's focal window: whatever its rays meet (by the plants' own triangles) is taken off.
	if sight_eye != Vector3.INF:
		var rays: Array[Vector3] = []
		var right: Vector3 = (sight_window - sight_eye).cross(Vector3.UP).normalized()
		for iy: int in 9:
			for ix: int in 9:
				rays.append(sight_window + right * lerpf(-0.5, 0.5, float(ix) / 8.0) * sight_size.x * SIGHT_MARGIN + Vector3.UP * lerpf(-0.5, 0.5, float(iy) / 8.0) * sight_size.y * SIGHT_MARGIN)
		var mesh_cache: Dictionary = {}
		var line2: PackedVector2Array = PackedVector2Array([Vector2(sight_eye.x, sight_eye.z), Vector2(sight_window.x, sight_window.z)])
		var cut: Array = []
		var blocking: int = _remove_where(func(id: int, p: Vector2, xf: Transform3D) -> bool:
			if not plant_boxes.has(id):
				return false
			var horizontal: float = dist_to_line(p, line2)
			if horizontal > maxf((plant_boxes[id] as AABB).size.x, (plant_boxes[id] as AABB).size.z) * xf.basis.get_scale().y * 0.75 + 1.0:
				return false
			if not mesh_cache.has(id):
				mesh_cache[id] = terrain.assets.get_mesh_asset(id).get_mesh(0).generate_triangle_mesh()
			var placed: Transform3D = Transform3D(xf.basis, Vector3(p.x, xf.origin.y, p.y))
			var inverse: Transform3D = placed.affine_inverse()
			for target: Vector3 in rays:
				var from_local: Vector3 = inverse * sight_eye
				var to_local: Vector3 = inverse * target
				var hit: Dictionary = (mesh_cache[id] as TriangleMesh).intersect_ray(from_local, (to_local - from_local).normalized())
				if not hit.is_empty() and (placed * (hit["position"] as Vector3)).distance_to(sight_eye) < target.distance_to(sight_eye) - 0.1:
					cut.append("id %d at (%.1f, %.1f) scale %.2f" % [id, p.x, p.y, xf.basis.get_scale().y])
					return true
			return false, Rect2(Vector2(minf(sight_eye.x, sight_window.x), minf(sight_eye.z, sight_window.z)) - Vector2(10, 10), (Vector2(absf(sight_window.x - sight_eye.x), absf(sight_window.z - sight_eye.z)) + Vector2(20, 20))))
		report.append("the tower camera's line of sight to the house's window: %d plants taken out of it %s" % [blocking, str(cut)])


func _in_discs(p: Vector2, discs: Array) -> bool:
	for d: Array in discs:
		if p.distance_to(d[0] as Vector2) < float(d[1]):
			return true
	return false


## Whether the plant (the wall's model of it, see `ForestBoundaryBuilder.stamp_visual`) covers any of the `core` cells (on a grid of `step` from VEG_ZONE's corner).
func _plant_covers(config: Dictionary, world: Transform3D, core: Dictionary, step: float) -> bool:
	var scale: float = world.basis.get_scale().y
	if float(config["high"]) * scale < 1.0:
		return false

	var box: AABB = config["box"]
	var local_centre: Vector3 = box.get_center()
	var centre: Vector3 = world.origin + world.basis * Vector3(local_centre.x, 0.0, local_centre.z)
	var axis_x: Vector3 = world.basis.x.normalized()
	var axis_z: Vector3 = world.basis.z.normalized()
	var fill: float = float(config["fill"])
	var sx: float = box.size.x * 0.5 * fill * scale - float(config["inset"])
	var sz: float = box.size.z * 0.5 * fill * scale - float(config["inset"])
	if sx < 0.2 or sz < 0.2:
		return false

	var a: Vector2 = Vector2(axis_x.x, axis_x.z) * sx
	var b: Vector2 = Vector2(axis_z.x, axis_z.z) * sz
	var det: float = a.x * b.y - a.y * b.x
	if absf(det) < 0.0001:
		return false

	var reach: float = maxf(a.length(), b.length())
	var c0: int = int(floorf((centre.x - reach - VEG_ZONE.position.x) / step))
	var c1: int = int(floorf((centre.x + reach - VEG_ZONE.position.x) / step))
	var r0: int = int(floorf((centre.z - reach - VEG_ZONE.position.y) / step))
	var r1: int = int(floorf((centre.z + reach - VEG_ZONE.position.y) / step))
	for row: int in range(r0, r1 + 1):
		for col: int in range(c0, c1 + 1):
			if not core.has(Vector2i(col, row)):
				continue
			var d: Vector2 = VEG_ZONE.position + Vector2((float(col) + 0.5) * step, (float(row) + 0.5) * step) - Vector2(centre.x, centre.z)
			var u: float = (d.x * b.y - d.y * b.x) / det
			var v: float = (a.x * d.y - a.y * d.x) / det
			if u * u + v * v <= 1.0:
				return true

	return false



## The long profile of the trail from A's floor to the upland, made one smooth fall. See GRADE_*.
func _grade_a_exit() -> void:
	var a_arc: float = float(project(A_CENTRE, route_line, route_arcs)[0])
	var end_arc: float = route_arcs[route_arcs.size() - 1]
	var s0: float = -1.0
	var s1: float = -1.0
	var s: float = a_arc
	while s < end_arc:
		var d: float = point_at(route_line, route_arcs, s).distance_to(A_CENTRE)
		if s0 < 0.0 and d >= GRADE_START_R:
			s0 = s
		if d >= GRADE_END_R:
			s1 = s
			break
		s += 0.25
	if s0 < 0.0 or s1 < 0.0:
		report.append("grade A exit: no stretch found (no change)")
		return

	var length: float = s1 - s0
	var h0: float = h(point_at(route_line, route_arcs, s0))
	var h1: float = h(point_at(route_line, route_arcs, s1))
	# the slope leaving the floor is level; the slope arriving is the ground's own (taken over 4 m so that no bump counts)
	var m0: float = 0.0
	var m1: float = (h(point_at(route_line, route_arcs, s1 + 2.0)) - h(point_at(route_line, route_arcs, s1 - 2.0))) / 4.0
	var table: PackedFloat32Array = []
	var steps: int = int(ceil(length / 0.5))
	var largest: float = 0.0
	var worst_before: float = 0.0
	var worst_after: float = 0.0
	var profile_before: PackedFloat32Array = []
	var profile_after: PackedFloat32Array = []
	for i: int in steps + 1:
		var u: float = float(i) / float(steps)
		var arc: float = s0 + length * u
		var hermite: float = (2.0 * u * u * u - 3.0 * u * u + 1.0) * h0 + (u * u * u - 2.0 * u * u + u) * m0 * length + (-2.0 * u * u * u + 3.0 * u * u) * h1 + (u * u * u - u * u) * m1 * length
		var old: float = h(point_at(route_line, route_arcs, arc))
		table.append(hermite - old)
		largest = maxf(largest, absf(hermite - old))
		profile_before.append(old)
		profile_after.append(hermite)
	for i: int in range(1, steps + 1):
		worst_before = maxf(worst_before, absf(profile_before[i] - profile_before[i - 1]) / 0.5)
		worst_after = maxf(worst_after, absf(profile_after[i] - profile_after[i - 1]) / 0.5)
	# every ground point near the stretch moves by the profile's correction at its place along the way, fading out sideways and toward the floor
	var reach: float = GRADE_END_R + 10.0
	var rect: Rect2 = Rect2(A_CENTRE - Vector2(reach, reach), Vector2(reach * 2.0, reach * 2.0))
	var moved: Dictionary = {}
	for z: int in range(int(rect.position.y), int(rect.end.y) + 1):
		for x: int in range(int(rect.position.x), int(rect.end.x) + 1):
			var p: Vector2 = Vector2(x, z)
			var r_a: float = p.distance_to(A_CENTRE)
			if r_a < FLOOR_RADIUS + 0.5:
				continue
			var pr: Array = project(p, route_line, route_arcs)
			var arc: float = float(pr[0])
			var lateral: float = absf(float(pr[1]))
			if arc < s0 or arc > s1 or lateral > GRADE_SHOULDER_END:
				continue
			var k: float = (arc - s0) / 0.5
			var i0: int = clampi(int(floor(k)), 0, steps)
			var i1: int = mini(i0 + 1, steps)
			var delta: float = lerpf(table[i0], table[i1], k - floorf(k))
			delta *= 1.0 - smoothstep(GRADE_SHOULDER_FULL, GRADE_SHOULDER_END, lateral)
			delta *= smoothstep(FLOOR_RADIUS + 0.5, FLOOR_RADIUS + 2.5, r_a)
			if absf(delta) < 0.002:
				continue
			moved[p] = delta
	for p: Vector2 in moved:
		data.set_height(Vector3(p.x, 0.0, p.y), h(p) + float(moved[p]))
		_touch(p)
	# the plants and ground clutter follow the ground they stand on (the change at their own place, between the four ground points around)
	var shifted: int = 0
	for region: Terrain3DRegion in data.get_regions_active():
		var off: Vector3 = Vector3(region.location.x * 64.0, 0.0, region.location.y * 64.0)
		if not Rect2(Vector2(off.x, off.z), Vector2(64, 64)).intersects(rect):
			continue
		var instances: Dictionary = region.instances
		var changed: bool = false
		for id: int in instances:
			for cell: Vector2i in instances[id]:
				var entry: Array = instances[id][cell]
				var list: Array = entry[0]
				var cell_changed: bool = false
				for j: int in list.size():
					var xf: Transform3D = list[j]
					var gx: float = xf.origin.x + off.x
					var gz: float = xf.origin.z + off.z
					var fx: float = floorf(gx)
					var fz: float = floorf(gz)
					var tx: float = gx - fx
					var tz: float = gz - fz
					var d00: float = float(moved.get(Vector2(fx, fz), 0.0))
					var d10: float = float(moved.get(Vector2(fx + 1.0, fz), 0.0))
					var d01: float = float(moved.get(Vector2(fx, fz + 1.0), 0.0))
					var d11: float = float(moved.get(Vector2(fx + 1.0, fz + 1.0), 0.0))
					var change: float = lerpf(lerpf(d00, d10, tx), lerpf(d01, d11, tx), tz)
					if absf(change) < 0.001:
						continue
					xf.origin.y += change
					list[j] = xf
					cell_changed = true
					shifted += 1
				if cell_changed:
					instances[id][cell] = [list, entry[1], true]
					changed = true
		if changed:
			region.instances = instances
			touched[region.location] = true
	report.append("A exit graded from arc %.1f to %.1f (%.1f m): %d ground points moved (largest centre change %.2f m), %d plants moved with them; steepest step per metre along the way %.3f before, %.3f after" % [s0, s1, length, moved.size(), largest, shifted, worst_before, worst_after])


func _record_cross_sections() -> void:
	# The old leg's ground across it (every metre along, every half metre across), to be carried onto the new trails.
	cross_sections = []
	var s: float = RETIRE_FROM_ARC + 2.0
	while s < join_arc - 2.0:
		var p: Vector2 = point_at(old_leg, old_arcs, s)
		var t: Vector2 = tangent_at(old_leg, old_arcs, s)
		var n: Vector2 = Vector2(-t.y, t.x)
		var row: Array = []
		for k: int in range(-7, 8):
			var q: Vector2 = p + n * (k * 0.5)
			row.append(data.get_control(Vector3(roundf(q.x), 0.0, roundf(q.y))))
		cross_sections.append(row)
		s += 1.0


func _cut_trails() -> void:
	var painted: int = 0
	var removed: int = 0
	for line: PackedVector2Array in [t1, t2]:
		var arcs: PackedFloat32Array = arc_table(line)
		var length: float = arcs[arcs.size() - 1]
		var written: Dictionary = {}
		var s: float = 0.0
		var row_index: int = 0
		while s <= length:
			var p: Vector2 = point_at(line, arcs, s)
			var t: Vector2 = tangent_at(line, arcs, s)
			var n: Vector2 = Vector2(-t.y, t.x)
			var row: Array = cross_sections[row_index % cross_sections.size()]
			for k: int in range(-7, 8):
				var q: Vector2 = p + n * (k * 0.5)
				var cell: Vector2 = Vector2(roundf(q.x), roundf(q.y))
				# where A took B's ground (its ways in and out) it is kept
				if takes_b(cell):
					continue
				var key: Vector2i = Vector2i(cell)
				var weight: float = 1.0 / (1.0 + absf(k) * 0.3)
				if written.has(key) and float(written[key]) >= weight:
					continue
				written[key] = weight
				data.set_control(Vector3(cell.x, 0.0, cell.y), int(row[k + 7]))
				_touch(cell)
				painted += 1
			s += 0.5
			row_index = int(s)
		var r_here: int = _remove_where(func(id: int, p: Vector2, xf: Transform3D) -> bool:
			if takes_b(p):
				return false
			var d: float = dist_to_line(p, line)
			return d < _clearance(id, xf), Rect2(_bounds(line).grow(5.0)))
		report.append("  plants cleared off a new trail: %d" % r_here)
		removed += r_here
	report.append("new trails painted (%d cell writes, the old leg's ground carried over) and %d plants cleared off them" % [painted, removed])


## How far a plant must stand from a trail's middle (the old trail's own rule: small things off the dirt, big leaves out of the way at eye height, trunks clear).
func _clearance(id: int, xf: Transform3D) -> float:
	var s: float = xf.basis.get_scale().y
	if id in TREE_IDS:
		return 2.6
	if id in SMALL_IDS or id == 17 or id == 18:
		return 1.05
	if id == 0 or id == 4:
		return 1.6 + 0.9 * s
	if id == 6 or id == 9 or id == 10:
		return 1.5 + 0.6 * s
	return 1.3 + 0.3 * s


func _bounds(line: PackedVector2Array) -> Rect2:
	var r: Rect2 = Rect2(line[0], Vector2.ZERO)
	for p: Vector2 in line:
		r = r.expand(p)
	return r


func _retired_line() -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i: int in old_leg.size():
		if old_arcs[i] >= RETIRE_FROM_ARC and old_arcs[i] <= merge_arc:
			out.append(old_leg[i])
	return out


func _retire_old_leg() -> void:
	var line: PackedVector2Array = _retired_line()
	var arcs: PackedFloat32Array = arc_table(line)
	var keep_away: Array = [t1, t2, shed_line]
	# Paint: the old dirt becomes the forest floor beside it (a cell 4.5 to 8 m out, to one side or the other, not on a path).
	var repainted: int = 0
	var rect: Rect2 = _bounds(line).grow(6.0)
	for z: int in range(int(rect.position.y), int(rect.end.y) + 1):
		for x: int in range(int(rect.position.x), int(rect.end.x) + 1):
			var p: Vector2 = Vector2(x, z)
			if dist_to_line(p, line) > 4.0 or not _has_dirt(p):
				continue
			var near_kept: bool = false
			for other: PackedVector2Array in keep_away:
				if dist_to_line(p, other) < 4.5:
					near_kept = true
			if near_kept or p.distance_to(B_CENTRE) < MERGE_RADIUS + 2.0:
				continue
			var pr: Array = project(p, line, arcs)
			var t: Vector2 = tangent_at(line, arcs, float(pr[0]))
			var n: Vector2 = Vector2(-t.y, t.x)
			var source: Vector2 = Vector2.INF
			for attempt: int in 12:
				var side: float = 1.0 if rng.randf() < 0.5 else -1.0
				var q: Vector2 = p + n * side * rng.randf_range(4.5, 8.0) + t * rng.randf_range(-2.0, 2.0)
				var cq: Vector2 = Vector2(roundf(q.x), roundf(q.y))
				if not _has_dirt(cq) and dist_to_line(cq, line) > 3.5:
					source = cq
					break
			if source == Vector2.INF:
				continue
			data.set_control(Vector3(p.x, 0.0, p.y), data.get_control(Vector3(source.x, 0.0, source.y)))
			_touch(p)
			repainted += 1
	# Plants: the forest beside it is carried across it (a band 2.6 to 7.8 m to one side, moved 5.2 m in), the side changing every 9 m.
	var adds: Array = []
	for e: Array in _instances_in(rect):
		var xf: Transform3D = e[1]
		var p: Vector2 = Vector2(xf.origin.x, xf.origin.z)
		var pr: Array = project(p, line, arcs)
		var s: float = pr[0]
		var lateral: float = pr[1]
		if s < 1.0 or s > arcs[arcs.size() - 1] - 1.0:
			continue
		var side: float = 1.0 if int(s / 9.0) % 2 == 0 else -1.0
		if lateral * side < 2.6 or lateral * side > 7.8:
			continue
		var t: Vector2 = tangent_at(line, arcs, s)
		var n: Vector2 = Vector2(-t.y, t.x)
		var q: Vector2 = p - n * side * 5.2
		var blocked: bool = false
		for other: PackedVector2Array in keep_away:
			if dist_to_line(q, other) < _clearance(e[0], xf) + 0.4:
				blocked = true
		if blocked or q.distance_to(B_CENTRE) < MERGE_RADIUS + 1.0 or q.distance_to(A_CENTRE) < COPY_EDGE:
			continue
		var ground: float = h(q)
		adds.append([e[0], Transform3D(xf.basis, Vector3(q.x, ground + (xf.origin.y - h(p)), q.y)), e[2]])
	var added: int = _add_instances(adds)
	report.append("old west leg retired over %.1f m: %d cells painted back to forest floor, %d plants of the forest beside it grown over it" % [arcs[arcs.size() - 1], repainted, added])


# ============================================================ forest states of the two sites

func _forest_states() -> Dictionary:
	# Plants: the forest ring just outside B's floor (9 to 14 m), folded into the floor (area kept), half of it, turned a little; never on the trail through.
	var fill: Array = []
	var frng: RandomNumberGenerator = RandomNumberGenerator.new()
	frng.seed = 31711
	var ring: Array = _instances_in(Rect2(B_CENTRE - Vector2(15, 15), Vector2(30, 30)))
	for e: Array in ring:
		var xf: Transform3D = e[1]
		var local: Vector2 = Vector2(xf.origin.x, xf.origin.z) - B_CENTRE
		var r: float = local.length()
		if r < 9.0 or r > 14.0 or frng.randf() > 0.5:
			continue
		var r2: float = 7.4 * sqrt((r * r - 81.0) / (196.0 - 81.0))
		var turn: float = 0.65
		var q: Vector2 = Vector2.from_angle(local.angle() + turn) * r2
		if dist_to_line(q, site_trail_local) < _clearance(e[0], xf) + 0.5:
			continue
		var lift: float = xf.origin.y - h(Vector2(xf.origin.x, xf.origin.z))
		var basis: Basis = Basis(Vector3.UP, -turn) * xf.basis
		var c: Color = e[2]
		fill.append([e[0], basis.x.x, basis.x.y, basis.x.z, basis.y.x, basis.y.y, basis.y.z, basis.z.x, basis.z.y, basis.z.z, snappedf(q.x, 0.001), snappedf(lift, 0.001), snappedf(q.y, 0.001), c.r, c.g, c.b, c.a])
	# Paint: the floor (8 m) to forest floor taken from the ring round it, except along the trail through.
	var paint: Dictionary = {}
	for site: String in ["a", "b"]:
		var frame: Transform3D = a_frame if site == "a" else b_frame
		var centre: Vector2 = Vector2(frame.origin.x, frame.origin.z)
		var prng: RandomNumberGenerator = RandomNumberGenerator.new()
		prng.seed = 4242
		var ring_cells: Array[Vector2] = []
		for dz: int in range(-13, 14):
			for dx: int in range(-13, 14):
				var p: Vector2 = Vector2(roundf(centre.x) + dx, roundf(centre.y) + dz)
				var r: float = p.distance_to(centre)
				if r >= 9.5 and r <= 13.0 and not _is_path(p):
					ring_cells.append(p)
		var cells: Array = []
		for dz: int in range(-9, 10):
			for dx: int in range(-9, 10):
				var p: Vector2 = Vector2(roundf(centre.x) + dx, roundf(centre.y) + dz)
				if p.distance_to(centre) > 8.3:
					continue
				var local: Vector2 = from_site(frame, p)
				if dist_to_line(local, site_trail_local) < 1.3:
					continue
				var source: Vector2 = ring_cells[prng.randi() % ring_cells.size()]
				var camp_value: int = data.get_control(Vector3(p.x, 0.0, p.y))
				var forest_value: int = data.get_control(Vector3(source.x, 0.0, source.y))
				if camp_value != forest_value:
					cells.append_array([p.x, p.y, camp_value, forest_value])
		paint[site] = cells
	report.append("forest states: %d plants fill each floor; %d / %d cells repainted at A / B" % [fill.size(), (paint["a"] as Array).size() / 4, (paint["b"] as Array).size() / 4])
	return {"fill_local": fill, "paint": paint}


# ============================================================ the trail framed (milestone 1.5)
# The North Trail must read as a trail to someone standing on it and looking ahead: a dirt way with leaves close on both sides, nothing in the way, no opening
# to the side that looks like another way. The original trails are made like that (their edges are the forest's own plants, a metre or two out); the new
# stretches crossed the open upland and were not. This frames the whole walk from the shed fork to the tower the same way:
#   - the dirt: a continuous core (`DIRT_CORE` from the middle) with a soft edge (`DIRT_EDGE`), only ever adding dirt to what is there;
#   - the lane: nothing that reaches the hips or the eyes within `LANE_CLEAR` of the middle (plus its own reach), no leaf litter on the core;
#   - the sides: wherever a side is open at eye height (rays straight out and 30 degrees ahead and behind find no leaves within `FRAME_FAR`), a metre of the
#     edge of an original trail (its plants as they stand, at the same distances from the middle, turned to the new way) is set there.
# It runs twice: round B's ways before A copies B (so that A's copy of them is framed too), and along the rest after the trails are cut.

## Footprint radius at eye height and height of the plants that hide what is behind them (scale 1).
const EYE_REACH: Dictionary = {0: [1.3, 3.2], 4: [1.1, 2.9], 9: [1.05, 1.67], 6: [0.45, 1.41], 7: [0.35, 3.2], 13: [0.35, 2.67], 10: [0.45, 2.12]}
const TRUNK_REACH: float = 0.35
const LANE_CLEAR: float = 1.1
const FRAME_FAR: float = 3.6
const DIRT_CORE: float = 0.95
const DIRT_EDGE: float = 1.8
const LITTER_ID: int = 5
## Up to this many metres of edge are laid at one spot while its side is still open.
const FILL_TRIES: int = 3
## How far behind the edge the second row of an open side stands (m).
const SECOND_ROW: float = 2.8
const ROCK_IDS: Array[int] = [17, 18]

var route_line: PackedVector2Array = []
var route_arcs: PackedFloat32Array = []
## Arc on `route_line` where T1 starts (before it is the gate trail, left as it is).
var route_from_arc: float = 0.0
var _library: Array = []
var _library_next: int = 0
var _blockers: Dictionary = {}
var _near_walk: Dictionary = {}
var frame_added: Array = []
var frame_stats: PackedStringArray = []


## The walk from the gate to the tower as it will be: the gate trail to the shed fork, T1, A's way in, across A, A's way out, T2, the kept end of the old leg into B, across B, the east leg.
func _assemble_route() -> void:
	_index_blockers()
	var gate: PackedVector2Array = _centre_between_walls(resample(_slice(old_leg, 0.0, RETIRE_FROM_ARC - 2.0, 0.0), 1.0))
	# A's ways are a copy of B's old ones, to the copy radius (the old leg's last stretch from where T2 used to join it)
	var b_in_a: PackedVector2Array = _centre_between_walls(resample(_slice(old_leg, join_arc + 0.5, 1.0e9, 0.0), 1.0))
	var b_in: PackedVector2Array = _centre_between_walls(resample(_slice(old_leg, merge_arc + 0.5, 1.0e9, 0.0), 1.0))
	var east: PackedVector2Array = _centre_between_walls(resample(east_line, 1.0))
	var line: PackedVector2Array = gate + t1
	# A's ways are B's, turned (the same lines as B's, so that both are framed alike)
	for p: Vector2 in b_in_a:
		if p.distance_to(B_CENTRE) <= WAY_COPY_RADIUS - 0.5:
			line.append(b_to_a(p))
	for p: Vector2 in east:
		if p.distance_to(B_CENTRE) <= WAY_COPY_RADIUS - 0.5:
			line.append(b_to_a(p))
	line.append_array(t2)
	line.append_array(b_in)
	line.append_array(east)
	route_line = resample(smooth(resample(line, 0.5), 2), 1.0)
	route_arcs = arc_table(route_line)
	route_from_arc = float(project(t1[0], route_line, route_arcs)[0])
	report.append("route assembled: %.1f m gate -> tower (T1 starts at arc %.1f)" % [route_arcs[route_arcs.size() - 1], route_from_arc])


## Where both sides have leaves close (an original lane between two thickets), the line is put in the middle of them (the painted paths were found as the shortest way over the paint, which cuts the corners).
func _centre_between_walls(line: PackedVector2Array) -> PackedVector2Array:
	var arcs: PackedFloat32Array = arc_table(line)
	var out: PackedVector2Array = []
	for i: int in line.size():
		var p: Vector2 = line[i]
		if p.distance_to(A_CENTRE) < FLOOR_RADIUS + 2.0 or p.distance_to(B_CENTRE) < FLOOR_RADIUS + 2.0 or arcs[i] < 2.0:
			out.append(p)
			continue
		var t: Vector2 = tangent_at(line, arcs, arcs[i])
		var n: Vector2 = Vector2(-t.y, t.x)
		var g: float = h(p)
		var left: float = 0.0
		while left < 4.0 and not _blocked_at(p + n * left, g):
			left += 0.2
		var right: float = 0.0
		while right < 4.0 and not _blocked_at(p - n * right, g):
			right += 0.2
		if left < 4.0 and right < 4.0:
			out.append(p + n * clampf((left - right) * 0.5, -1.0, 1.0))
		else:
			out.append(p)
	return smooth(out, 3)


# ---- what hides what is behind it, at eye height

func _index_blockers() -> void:
	_blockers.clear()
	for e: Array in _instances_in(EDIT_RECT.grow(30.0)):
		_add_blocker(int(e[0]), e[1])


func _add_blocker(id: int, xf: Transform3D) -> void:
	var r: float = 0.0
	var top: float = 0.0
	var s: float = xf.basis.get_scale().y
	if EYE_REACH.has(id):
		r = float(EYE_REACH[id][0]) * xf.basis.get_scale().x
		top = float(EYE_REACH[id][1]) * s
	elif id in TREE_IDS:
		r = TRUNK_REACH * minf(s, 1.5)
		top = 10.0
	else:
		return
	var key: Vector2i = Vector2i(floori(xf.origin.x / 2.0), floori(xf.origin.z / 2.0))
	if not _blockers.has(key):
		_blockers[key] = []
	(_blockers[key] as Array).append([Vector2(xf.origin.x, xf.origin.z), r, xf.origin.y + top, xf.origin.y])


## Is the eye's line (standing on ground at height `eye_ground`) stopped at `q` by leaves, a trunk, or the bank?
func _blocked_at(q: Vector2, eye_ground: float) -> bool:
	var key: Vector2i = Vector2i(floori(q.x / 2.0), floori(q.y / 2.0))
	for dz: int in range(-1, 2):
		for dx: int in range(-1, 2):
			for e: Array in _blockers.get(key + Vector2i(dx, dz), []):
				if float(e[2]) < eye_ground + 1.0 or float(e[3]) > eye_ground + 2.2:
					continue
				if (e[0] as Vector2).distance_to(q) < float(e[1]):
					return true
	return h(q) > eye_ground + 1.6


## How far the eye sees to one side (`side` +1 left, -1 right) at `p` going along `t`: the rays 30 degrees behind, straight out and 30 degrees ahead.
func _side_sight(p: Vector2, t: Vector2, side: float) -> PackedFloat32Array:
	var g: float = h(p)
	var n: Vector2 = Vector2(-t.y, t.x) * side
	var out: PackedFloat32Array = []
	for ang: float in [-30.0, 0.0, 30.0]:
		var d: Vector2 = n.rotated(deg_to_rad(ang))
		var r: float = 0.5
		while r < 15.0 and not _blocked_at(p + d * r, g):
			r += 0.25
		out.append(r)
	return out


# ---- the edges of the original trails, a metre at a time

func _build_library() -> void:
	_index_blockers()
	var sources: Array = []
	sources.append(_slice(shed_line, 25.0, 1.0e9, 8.0))
	sources.append(_slice(east_line, 12.0, 1.0e9, 8.0))
	sources.append(_slice(old_leg, merge_arc, 1.0e9, 9.0))
	sources.append(_slice(old_leg, 4.0, RETIRE_FROM_ARC - 3.0, 0.0))
	for raw: PackedVector2Array in sources:
		if raw.size() < 6:
			continue
		var line: PackedVector2Array = _centre_between_walls(resample(raw, 1.0))
		var arcs: PackedFloat32Array = arc_table(line)
		var length: float = arcs[arcs.size() - 1]
		var windows: Dictionary = {}
		for e: Array in _instances_in(_bounds(line).grow(6.0)):
			var id: int = e[0]
			if not (EYE_REACH.has(id) or id in SMALL_IDS or id == LITTER_ID or id in ROCK_IDS):
				continue
			var xf: Transform3D = e[1]
			var p: Vector2 = Vector2(xf.origin.x, xf.origin.z)
			if p.distance_to(B_CENTRE) < COPY_EDGE:
				continue
			var pr: Array = project(p, line, arcs)
			var s: float = pr[0]
			var lat: float = pr[1]
			if s < 1.0 or s > length - 1.0 or absf(lat) > 5.0 or absf(lat) < 0.6:
				continue
			var key: Vector2i = Vector2i(int(s), 1 if lat > 0.0 else -1)
			if not windows.has(key):
				windows[key] = []
			var t: Vector2 = tangent_at(line, arcs, s)
			(windows[key] as Array).append([id, s - floorf(s), absf(lat), xf.basis, xf.origin.y - h(p), e[2], t.angle()])
		for key: Vector2i in windows:
			var plants: Array = windows[key]
			var screens: int = 0
			for pl: Array in plants:
				if EYE_REACH.has(int(pl[0])) and float(pl[2]) <= 4.5:
					screens += 1
			if screens == 0:
				continue
			var s0: float = float(key.x) + 0.5
			var sight: PackedFloat32Array = _side_sight(point_at(line, arcs, s0), tangent_at(line, arcs, s0), float(key.y))
			if sight[0] <= FRAME_FAR and sight[1] <= FRAME_FAR and sight[2] <= FRAME_FAR:
				_library.append(plants)
	# shuffled once (seeded): the edges are not laid down in the order they were walked
	for i: int in range(_library.size() - 1, 0, -1):
		var j: int = rng.randi() % (i + 1)
		var tmp: Array = _library[i]
		_library[i] = _library[j]
		_library[j] = tmp
	report.append("trail edges library: %d metres of original trail edge (enclosed at eye height) from the gate trail, the shed path, the old leg's end and the east leg" % _library.size())


func _slice(line: PackedVector2Array, from_arc: float, to_arc: float, end_trim: float) -> PackedVector2Array:
	var arcs: PackedFloat32Array = arc_table(line)
	var out: PackedVector2Array = []
	for i: int in line.size():
		if arcs[i] >= from_arc and arcs[i] <= minf(to_arc, arcs[arcs.size() - 1] - end_trim):
			out.append(line[i])
	return out


# ---- one pass

func _on_floor(p: Vector2) -> bool:
	return p.distance_to(A_CENTRE) < FLOOR_RADIUS + 1.0 or p.distance_to(B_CENTRE) < FLOOR_RADIUS + 1.0


## `allowed(p)`: may the ground (paint, plants) at `p` be changed in this pass.
func _frame_pass(label: String, allowed: Callable) -> void:
	_index_blockers()
	var stats_before: Dictionary = _corridor_stats(allowed)
	var length: float = route_arcs[route_arcs.size() - 1]
	var span: Rect2 = Rect2()
	var first: bool = true
	var walk: PackedVector2Array = []
	var walk_arcs: PackedFloat32Array = []
	var s: float = route_from_arc
	while s <= length:
		var p: Vector2 = point_at(route_line, route_arcs, s)
		if allowed.call(p) and not _on_floor(p):
			walk.append(p)
			walk_arcs.append(s)
			span = Rect2(p, Vector2.ZERO) if first else span.expand(p)
			first = false
		s += 0.5
	if walk.is_empty():
		return
	# the nearest walk arc of every ground cell within 6 m of the walk
	_near_walk.clear()
	var best_d: Dictionary = {}
	for i: int in walk.size():
		var p: Vector2 = walk[i]
		for dz: int in range(-6, 7):
			for dx: int in range(-6, 7):
				var c: Vector2i = Vector2i(roundi(p.x) + dx, roundi(p.y) + dz)
				var d: float = Vector2(c).distance_squared_to(p)
				if d <= 36.0 and d < float(best_d.get(c, INF)):
					best_d[c] = d
					_near_walk[c] = walk_arcs[i]

	# 1. the dirt
	var painted: int = 0
	for c: Vector2i in _near_walk:
		var cell: Vector2 = Vector2(c)
		if not allowed.call(cell) or _on_floor(cell):
			continue
		var d: float = _route_distance(cell, float(_near_walk[c]))
		if d <= DIRT_EDGE and _paint_dirt(cell, d):
			painted += 1

	# 2. the lane
	var cleared: int = _remove_where(func(id: int, p: Vector2, xf: Transform3D) -> bool:
		var c: Vector2i = Vector2i(roundi(p.x), roundi(p.y))
		if not _near_walk.has(c) or not allowed.call(p) or _on_floor(p):
			return false
		var d: float = _route_distance(p, float(_near_walk[c]))
		if id == LITTER_ID:
			return d < 0.9
		if id in ROCK_IDS:
			return d < 0.6
		return d < _lane_clearance(id, xf), span.grow(6.0))
	_index_blockers()

	# 3. the sides
	var adds: Array = []
	var filled: int = 0
	var shed_keep: PackedVector2Array = _slice(shed_line, RETIRE_FROM_ARC - 4.0, 1.0e9, 0.0)
	# where a side is open, the whole stretch round it (2 m either way) gets an edge and a second row behind it (the forest has depth: one row shows the empty ground through its gaps)
	var walk_metres: Dictionary = {}
	for i: int in range(0, walk.size(), 2):
		walk_metres[int(walk_arcs[i])] = true
	var open_spots: Dictionary = {}
	for i: int in range(0, walk.size(), 2):
		var t0: Vector2 = tangent_at(route_line, route_arcs, walk_arcs[i])
		for side: float in [1.0, -1.0]:
			var sight0: PackedFloat32Array = _side_sight(walk[i], t0, side)
			if sight0[0] > FRAME_FAR or sight0[1] > FRAME_FAR or sight0[2] > FRAME_FAR:
				for k: int in range(int(walk_arcs[i]) - 2, int(walk_arcs[i]) + 3):
					if walk_metres.has(k):
						open_spots[Vector2i(k, int(side))] = true
	for spot: Vector2i in open_spots:
		for depth: float in [0.0, SECOND_ROW]:
			var window: Array = _library[_library_next % _library.size()]
			_library_next += 1
			_lay_window(window, float(spot.x) + 0.5, float(spot.y), allowed, shed_keep, adds, depth)
		filled += 1
	for i: int in range(0, walk.size(), 2):
		var sa: float = walk_arcs[i]
		var p: Vector2 = walk[i]
		var t: Vector2 = tangent_at(route_line, route_arcs, sa)
		for side: float in [1.0, -1.0]:
			for attempt: int in FILL_TRIES:
				var sight: PackedFloat32Array = _side_sight(p, t, side)
				if sight[0] <= FRAME_FAR and sight[1] <= FRAME_FAR and sight[2] <= FRAME_FAR:
					break
				if _library.is_empty():
					break
				var window: Array = _library[_library_next % _library.size()]
				_library_next += 1
				filled += 1
				_lay_window(window, sa, side, allowed, shed_keep, adds)
	var added: int = _add_instances(adds)
	frame_added.append_array(adds)
	var stats_after: Dictionary = _corridor_stats(allowed)
	report.append("trail framed (%s): %d cells given dirt, %d plants taken out of the lane, %d open side-metres filled with %d plants of the original edges" % [label, painted, cleared, filled, added])
	for key: String in stats_before:
		frame_stats.append("  %-6s %-9s before: %s\n                   after:  %s" % [label, key, stats_before[key], stats_after.get(key, "-")])



## Lays one metre of an original edge (a library window) at arc `sa` of the walk, on `side`: each plant at its own distance from the middle, turned to the way, unless it would stand in the lane, on another path or on the same kind of plant.
func _lay_window(window: Array, sa: float, side: float, allowed: Callable, shed_keep: PackedVector2Array, adds: Array, depth: float = 0.0) -> void:
	for pl: Array in window:
		if depth > 0.0 and (int(pl[0]) == LITTER_ID or int(pl[0]) in ROCK_IDS):
			continue
		var id: int = pl[0]
		var along: float = sa + float(pl[1]) - 0.5
		var tq: Vector2 = tangent_at(route_line, route_arcs, along)
		var q: Vector2 = point_at(route_line, route_arcs, along) + Vector2(-tq.y, tq.x) * side * (float(pl[2]) + depth)
		if not allowed.call(q) or _on_floor(q):
			continue
		var basis: Basis = Basis(Vector3.UP, -(tq.angle() - float(pl[6])) + (PI if side < 0.0 else 0.0)) * (pl[3] as Basis)
		var xf: Transform3D = Transform3D(basis, Vector3(q.x, h(q) + clampf(float(pl[4]), -0.15, 0.05), q.y))
		var need: float = 0.9 if id == LITTER_ID else (0.6 if id in ROCK_IDS else _lane_clearance(id, xf))
		if _route_distance(q, along) < need:
			continue
		if shed_keep.size() > 1 and dist_to_line(q, shed_keep) < need:
			continue
		if _same_kind_near(id, q, 0.45, adds):
			continue
		adds.append([id, xf, pl[5]])
		_add_blocker(id, xf)


## The distance from `p` to the walk line near arc `s` (and to every other part of the walk that comes near: A's ways in and out meet in A's middle).
func _route_distance(p: Vector2, s: float) -> float:
	var best: float = INF
	for i: int in range(1, route_line.size()):
		if absf(route_arcs[i] - s) > 8.0 and route_line[i].distance_squared_to(p) > 64.0:
			continue
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, route_line[i - 1], route_line[i]).distance_to(p))
	return best


func _lane_clearance(id: int, xf: Transform3D) -> float:
	var own: float = _clearance(id, xf)
	if EYE_REACH.has(id):
		return maxf(own, LANE_CLEAR + float(EYE_REACH[id][0]) * xf.basis.get_scale().x)
	if id in TREE_IDS:
		return maxf(own, LANE_CLEAR + 0.5)
	if id in SMALL_IDS:
		return 0.95
	return own


func _same_kind_near(id: int, q: Vector2, r: float, adds: Array) -> bool:
	for k: int in range(adds.size() - 1, maxi(adds.size() - 60, 0) - 1, -1):
		var e: Array = adds[k]
		if int(e[0]) == id and Vector2((e[1] as Transform3D).origin.x, (e[1] as Transform3D).origin.z).distance_to(q) < r:
			return true
	return false


## Dirt at a cell `d` metres from the middle of the walk: the core all dirt (the forest floor under it, a little, for its grain), the edge dirt over the forest floor, fading out. Never less dirt than there was.
func _paint_dirt(c: Vector2, d: float) -> bool:
	var at: Vector3 = Vector3(c.x, 0.0, c.y)
	var ids: Vector3 = data.get_texture_id(at)
	var base: int = int(ids.x)
	var over: int = int(ids.y)
	var blend: float = ids.z
	var dirt_now: float = (1.0 - blend if base == DIRT_ID else 0.0) + (blend if over == DIRT_ID else 0.0)
	var grain: float = noise.get_noise_2d(c.x * 2.3, c.y * 2.3) * 0.5 + 0.5
	var want: float = 1.0 - smoothstep(DIRT_CORE, DIRT_EDGE, d)
	want = clampf(want * lerpf(0.75, 1.1, grain), 0.0, 1.0)
	if want <= dirt_now + 0.05 or want < 0.2:
		return false
	data.set_control_auto(at, false)
	if want >= 0.85:
		if base != DIRT_ID:
			data.set_control_overlay_id(at, base)
			data.set_control_base_id(at, DIRT_ID)
		data.set_control_blend(at, clampf((1.0 - want) + grain * 0.12, 0.0, 0.2))
	elif base == DIRT_ID:
		data.set_control_blend(at, 1.0 - want)
	else:
		data.set_control_overlay_id(at, DIRT_ID)
		data.set_control_blend(at, want)
	_touch(c)
	return true


## Along the part of the walk a pass may change: how far the eye sees to the sides (median of the middle rays), how often a side is open past 7 m, and how often something stands in the lane.
func _corridor_stats(allowed: Callable) -> Dictionary:
	var groups: Dictionary = {}
	var length: float = route_arcs[route_arcs.size() - 1]
	var s: float = route_from_arc
	while s <= length:
		var p: Vector2 = point_at(route_line, route_arcs, s)
		var t: Vector2 = tangent_at(route_line, route_arcs, s)
		s += 1.0
		if not allowed.call(p) or _on_floor(p):
			continue
		var key: String = _segment_name(p)
		if not groups.has(key):
			groups[key] = [[], 0, 0, 0]
		var g: Array = groups[key]
		for side: float in [1.0, -1.0]:
			var sight: PackedFloat32Array = _side_sight(p, t, side)
			var sorted: PackedFloat32Array = sight.duplicate()
			sorted.sort()
			(g[0] as Array).append(sorted[1])
			if sorted[2] > 7.0:
				g[1] = int(g[1]) + 1
				if OS.get_cmdline_user_args().has("verbose"):
					print("OPEN %s %s side %d sight %s" % [key, p, int(side), sight])
		var lane: bool = false
		for k: int in 8:
			if _blocked_at(p + Vector2.from_angle(k * TAU / 8.0) * 0.6, h(p)):
				lane = true
		if lane:
			g[2] = int(g[2]) + 1
		g[3] = int(g[3]) + 1
	var out: Dictionary = {}
	for key: String in groups:
		var g: Array = groups[key]
		var list: Array = g[0]
		list.sort()
		out[key] = "side sight median %.1f m, a side open past 7 m at %d%% of side-metres, lane blocked at %d of %d m" % [list[list.size() / 2], 100 * int(g[1]) / maxi(1, list.size()), int(g[2]), int(g[3])]
	return out


func _segment_name(p: Vector2) -> String:
	if p.distance_to(B_CENTRE) <= WAY_COPY_RADIUS + 2.5:
		return "B_ways"
	if p.distance_to(A_CENTRE) <= WAY_COPY_RADIUS + 2.5:
		return "A_ways"
	if dist_to_line(p, t1) < 2.0:
		return "T1"
	if dist_to_line(p, t2) < 2.0:
		return "T2"
	if dist_to_line(p, east_line) < 2.0:
		return "east_leg"
	return "joins"


# ============================================================ walls

class FillAwareBuilder extends ForestBoundaryBuilder:
	## [mesh id, world transform] of the plants that stand only in a forest state (the multimesh fill of a site that is forest): held by the wall as the terrain's own plants are.
	var extra: Array = []

	func _compute_blocked(t: Terrain3D) -> void:
		super(t)
		for e: Array in extra:
			var id: int = e[0]
			var placed: Transform3D = e[1]
			if visual_plants.has(id):
				stamp_visual(visual_plants[id], placed)
			elif wall_plants.has(id):
				_stamp(Vector2(placed.origin.x, placed.origin.z), float(wall_plants[id]) * minf(placed.basis.get_scale().y, 1.6))


func _build_walls(forest: Dictionary) -> Dictionary:
	var camp_faces: PackedVector3Array = _run_builder([])
	# The forest states: the floors painted as forest for the time of the build, and their plants as walls.
	var saved: Array = []
	for site: String in ["a", "b"]:
		var cells: Array = forest["paint"][site]
		for i: int in range(0, cells.size(), 4):
			var at: Vector3 = Vector3(cells[i], 0.0, cells[i + 1])
			saved.append([at, data.get_control(at)])
			data.set_control(at, int(cells[i + 3]))
	var extra: Array = []
	for site_frame: Transform3D in [a_frame, b_frame]:
		for f: Array in forest["fill_local"]:
			var fill_basis: Basis = Basis(Vector3(f[1], f[2], f[3]), Vector3(f[4], f[5], f[6]), Vector3(f[7], f[8], f[9]))
			extra.append([int(f[0]), Transform3D(site_frame.basis * fill_basis, site_frame * Vector3(f[10], f[11], f[12]))])
	var forest_faces: PackedVector3Array = _run_builder(extra)
	for e: Array in saved:
		data.set_control(e[0], int(e[1]))
	if camp_faces.is_empty():
		return {}
	# Split: the authored walls outside the rect; the rebuilt walls inside it, except near the sites; the sites' own walls in two versions.
	var text: String = FileAccess.get_file_as_string(BOUNDARY_SCENE)
	var authored: PackedVector3Array = _parse_faces(text)
	var main: PackedVector3Array = []
	var kept_authored: int = 0
	for i: int in range(0, authored.size(), 3):
		var mid: Vector3 = (authored[i] + authored[i + 1] + authored[i + 2]) / 3.0
		if not _in_edit_zone(Vector2(mid.x, mid.z)):
			main.append_array(authored.slice(i, i + 3))
			kept_authored += 1
	var sites: Dictionary = {"a": {"camp": [], "forest": []}, "b": {"camp": [], "forest": []}}
	var mismatch: int = 0
	var camp_rest: Dictionary = {}
	for pair: Array in [[camp_faces, "camp"], [forest_faces, "forest"]]:
		var faces: PackedVector3Array = pair[0]
		for i: int in range(0, faces.size(), 3):
			var mid: Vector3 = (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
			var m: Vector2 = Vector2(mid.x, mid.z)
			var site: String = ""
			if m.distance_to(A_CENTRE) < SITE_WALL_RADIUS:
				site = "a"
			elif m.distance_to(B_CENTRE) < SITE_WALL_RADIUS:
				site = "b"
			if site != "":
				for k: int in 3:
					(sites[site][pair[1]] as Array).append_array([snappedf(faces[i + k].x, 0.001), snappedf(faces[i + k].y, 0.001), snappedf(faces[i + k].z, 0.001)])
			elif pair[1] == "camp":
				main.append_array(faces.slice(i, i + 3))
				camp_rest[_key(mid)] = true
			elif not camp_rest.has(_key(mid)):
				mismatch += 1
	report.append("walls: %d authored faces kept outside the rect; rebuilt inside it: camp %d faces, forest %d; site walls A camp %d / forest %d, B camp %d / forest %d; %d forest faces outside the sites differ from the camp build" % [kept_authored, camp_faces.size() / 3, forest_faces.size() / 3, (sites["a"]["camp"] as Array).size() / 9, (sites["a"]["forest"] as Array).size() / 9, (sites["b"]["camp"] as Array).size() / 9, (sites["b"]["forest"] as Array).size() / 9, mismatch])
	var out_text: String = _replace_faces(text, main)
	return {"scene_text": out_text, "sites": sites, "main": main}


func _key(v: Vector3) -> Vector3i:
	return Vector3i(roundi(v.x * 20.0), roundi(v.y * 4.0), roundi(v.z * 20.0))


func _run_builder(extra: Array) -> PackedVector3Array:
	var all: PackedVector3Array = []
	for zone_index: int in BUILD_ZONES.size():
		var builder: FillAwareBuilder = FillAwareBuilder.new()
		builder.zone = BUILD_ZONES[zone_index]
		builder.border_anchors = []
		builder.wall_plants = WALL_TREES.duplicate()
		builder.visual_plants = _wall_foliage()
		builder.block_from_height = 1.0
		builder.path_clear = WALL_PATH_CLEAR
		builder.yield_path_to_foliage = true
		builder.close_gap = 1.6
		builder.extra = extra
		var result: Dictionary = builder.build(terrain)
		var scene: Node = (result["scene"] as PackedScene).instantiate()
		var shape: ConcavePolygonShape3D = (scene.get_node("CollisionShape3D") as CollisionShape3D).shape as ConcavePolygonShape3D
		var zone_faces: PackedVector3Array = shape.get_faces()
		for i: int in range(0, zone_faces.size() - 2, 3):
			var mid: Vector3 = (zone_faces[i] + zone_faces[i + 1] + zone_faces[i + 2]) / 3.0
			if EDIT_ZONES[zone_index].has_point(Vector2(mid.x, mid.z)):
				all.append_array(zone_faces.slice(i, i + 3))
		scene.free()
	return all


func _in_edit_zone(p: Vector2) -> bool:
	for zone: Rect2 in EDIT_ZONES:
		if zone.has_point(p):
			return true
	return false


## The dense foliage as the wall holds it (see `WALL_FOLIAGE`): each kind's own mesh box and height, the share of it that is leaves at eye height, the inset.
func _wall_foliage() -> Dictionary:
	var out: Dictionary = {}
	for id: int in WALL_FOLIAGE:
		var box: AABB = terrain.assets.get_mesh_asset(id).get_mesh(0).get_aabb()
		out[id] = {"box": box, "low": 0.0, "high": box.end.y, "fill": float(WALL_FOLIAGE[id][0]), "inset": float(WALL_FOLIAGE[id][1])}
	return out


func _parse_faces(text: String) -> PackedVector3Array:
	var start: int = text.find("data = PackedVector3Array(")
	var body_start: int = start + "data = PackedVector3Array(".length()
	var body_end: int = text.find(")", body_start)
	var parts: PackedStringArray = text.substr(body_start, body_end - body_start).split(",")
	var out: PackedVector3Array = []
	for i: int in range(0, parts.size() - 2, 3):
		out.append(Vector3(parts[i].to_float(), parts[i + 1].to_float(), parts[i + 2].to_float()))
	return out


func _replace_faces(text: String, faces: PackedVector3Array) -> String:
	var start: int = text.find("data = PackedVector3Array(")
	var body_start: int = start + "data = PackedVector3Array(".length()
	var body_end: int = text.find(")", body_start)
	var parts: PackedStringArray = []
	for v: Vector3 in faces:
		parts.append("%s, %s, %s" % [_num(v.x), _num(v.y), _num(v.z)])
	return text.substr(0, body_start) + ", ".join(parts) + text.substr(body_end)


func _num(f: float) -> String:
	var s: String = "%.5f" % f
	s = s.rstrip("0").rstrip(".")
	return "0" if s == "-0" or s == "" else s


# ============================================================ a map to look at

func _draw_map(forest: Dictionary) -> void:
	var lo: Vector2i = Vector2i(-12, -96)
	var size: Vector2i = Vector2i(112, 104)
	var ppm: int = 6
	var img: Image = Image.create(size.x * ppm, size.y * ppm, false, Image.FORMAT_RGB8)
	for z: int in range(lo.y, lo.y + size.y):
		for x: int in range(lo.x, lo.x + size.x):
			var hh: float = h(Vector2(x, z))
			var t: float = clampf((hh + 18.0) / 19.0, 0.0, 1.0)
			var col: Color = Color(0.14, 0.17, 0.24).lerp(Color(0.6, 0.64, 0.56), t)
			if _has_dirt(Vector2(x, z)):
				col = Color(0.72, 0.56, 0.32)
			for py: int in ppm:
				for px: int in ppm:
					img.set_pixel((x - lo.x) * ppm + px, (z - lo.y) * ppm + py, col)
	for e: Array in _instances_in(Rect2(Vector2(lo), Vector2(size))):
		var xf: Transform3D = e[1]
		var col: Color = Color(0.05, 0.4, 0.1) if int(e[0]) in TREE_IDS else (Color(0.2, 0.55, 0.25) if int(e[0]) in [0, 4, 9, 6] else Color(0, 0, 0, 0))
		if col.a == 0.0:
			continue
		_dot(img, Vector2(xf.origin.x, xf.origin.z), lo, ppm, 1 if int(e[0]) in TREE_IDS else 0, col)
	for line_color: Array in [[t1, Color(1, 0.85, 0.2)], [t2, Color(0.4, 0.85, 1.0)], [_retired_line(), Color(0.6, 0.6, 0.6)]]:
		for p: Vector2 in line_color[0]:
			_dot(img, p, lo, ppm, 1, line_color[1])
	for p: Vector2 in route_line:
		_dot(img, p, lo, ppm, 0, Color(1, 0.2, 0.9))
	for e: Array in frame_added:
		_dot(img, Vector2((e[1] as Transform3D).origin.x, (e[1] as Transform3D).origin.z), lo, ppm, 0, Color(0.3, 0.95, 1.0))
	for frame: Transform3D in [a_frame, b_frame]:
		for p: Vector2 in site_trail_local:
			_dot(img, to_site(frame, p), lo, ppm, 0, Color(1, 0.4, 1))
		for k: int in 72:
			_dot(img, Vector2(frame.origin.x, frame.origin.z) + Vector2.from_angle(k * TAU / 72.0) * FLOOR_RADIUS, lo, ppm, 0, Color(1, 0.55, 0.2))
	img.save_png(MAP_PATH)


func _dot(img: Image, p: Vector2, lo: Vector2i, ppm: int, r: int, c: Color) -> void:
	var q: Vector2i = Vector2i(int((p.x - lo.x) * ppm), int((p.y - lo.y) * ppm))
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			if q.x + dx >= 0 and q.y + dy >= 0 and q.x + dx < img.get_width() and q.y + dy < img.get_height():
				img.set_pixel(q.x + dx, q.y + dy, c)


func _grades(line: PackedVector2Array) -> Array:
	var out: Array = []
	for i: int in range(3, line.size(), 3):
		out.append(roundi(100.0 * absf(h(line[i]) - h(line[i - 3])) / maxf(line[i].distance_to(line[i - 3]), 0.01)))
	return out


## Eases a trail into a slope that is too steep for it (a worn trail cuts into the bank): the ground along its middle follows a profile no steeper than `max_grade`, fading back to the
## natural ground 1.6 to 4.5 m to the sides; the plants standing there go up or down with their ground. The ends of the trail keep their height.
func _ease_trail(line: PackedVector2Array, max_grade: float) -> void:
	var arcs: PackedFloat32Array = arc_table(line)
	var length: float = arcs[arcs.size() - 1]
	var n: int = int(length) + 1
	var natural: PackedFloat32Array = []
	for i: int in n:
		natural.append(h(point_at(line, arcs, float(i))))
	var target: PackedFloat32Array = natural.duplicate()
	for pass_index: int in 6:
		var smooth_profile: PackedFloat32Array = target.duplicate()
		for i: int in range(1, n - 1):
			var t: float = 0.0
			var c: int = 0
			for k: int in range(maxi(i - 2, 0), mini(i + 3, n)):
				t += target[k]
				c += 1
			smooth_profile[i] = t / c
		target = smooth_profile
		for i: int in range(1, n):
			target[i] = clampf(target[i], target[i - 1] - max_grade, target[i - 1] + max_grade)
		for i: int in range(n - 2, -1, -1):
			target[i] = clampf(target[i], target[i + 1] - max_grade, target[i + 1] + max_grade)
		target[0] = natural[0]
		target[n - 1] = natural[n - 1]
	var moved: Dictionary = {}
	var largest: float = 0.0
	var rect: Rect2 = _bounds(line).grow(5.0)
	for z: int in range(int(rect.position.y), int(rect.end.y) + 1):
		for x: int in range(int(rect.position.x), int(rect.end.x) + 1):
			var p: Vector2 = Vector2(x, z)
			if p.distance_to(A_CENTRE) < HEIGHT_BLEND + 1.0 or p.distance_to(B_CENTRE) < MERGE_RADIUS:
				continue
			var pr: Array = project(p, line, arcs)
			var lateral: float = absf(float(pr[1]))
			if lateral > 4.5:
				continue
			var i: int = clampi(roundi(float(pr[0])), 0, n - 1)
			var delta: float = (target[i] - natural[i]) * (1.0 - smoothstep(1.6, 4.5, lateral))
			if absf(delta) < 0.005:
				continue
			moved[p] = delta
			largest = maxf(largest, absf(delta))
	for p: Vector2 in moved:
		data.set_height(Vector3(p.x, 0.0, p.y), h(p) + float(moved[p]))
		_touch(p)
	# the plants on the eased ground
	var shifted: int = 0
	for region: Terrain3DRegion in data.get_regions_active():
		var off: Vector3 = Vector3(region.location.x * 64.0, 0.0, region.location.y * 64.0)
		if not Rect2(Vector2(off.x, off.z), Vector2(64, 64)).intersects(rect):
			continue
		var instances: Dictionary = region.instances
		var changed: bool = false
		for id: int in instances:
			for cell: Vector2i in instances[id]:
				var entry: Array = instances[id][cell]
				var list: Array = entry[0]
				var cell_changed: bool = false
				for j: int in list.size():
					var xf: Transform3D = list[j]
					var key: Vector2 = Vector2(roundf(xf.origin.x + off.x), roundf(xf.origin.z + off.z))
					if moved.has(key):
						xf.origin.y += float(moved[key])
						list[j] = xf
						cell_changed = true
						shifted += 1
				if cell_changed:
					instances[id][cell] = [list, entry[1], true]
					changed = true
		if changed:
			region.instances = instances
			touched[region.location] = true
	report.append("T1 eased into the bank: %d ground points moved (largest %.2f m), %d plants moved with them; grades now %s" % [moved.size(), largest, shifted, str(_grades(line))])


## Pockets at the walk's own edge (playtest after the two clearings): where the walk bends, open ground at the very edge of its lane (nearer the dirt than the gap fill's `GAP_NEAR`, which leaves the trail's own
## edge alone) can carry the eye straight on past the bend into a notch that ends at the invisible wall a metre or two in: from the walk it reads as another way. Each of `POCKETS` ([a rect, the side of the walk: 1 is
## its left going from the gate, -1 its right]) is closed with dense foliage of the gap fill's own kinds (`FILL_KINDS`, the tints those kinds already have there, the same scales and random turns): every cell of it that
## no leaf covers (the walls' model of the leaves, as the gap fill reads it) and that is on that side gets a plant if the plant keeps out of the walk's lane (`_lane_clearance`, the rule the whole walk is framed by),
## the cells farthest from the walk first (the notch fills from the back, and the leaves come to the lane's edge without standing in it); each plant covers what it reaches before the next is placed, so they stand
## as a thicket, not a row. The dense kinds reach far, so only the back of a notch keeps them out of the lane; its floor, nearer the lane, is then grown over with the trail edges' own lower plants (`POCKET_UNDER`:
## the medium foliage, the kelp-like fronds, the tall thin stems, whose reach lets them stand nearer: their own `_lane_clearance`), one every `POCKET_UNDER_SPACING` metres at most, so that the pale ground there is forest
## floor under leaves and not a way. None of these kinds casts shadows, and all of them are drawn already in the cells the pockets lie in (no new draw calls). The walls are not rebuilt: the wall at the back of the
## notch is inside the new leaves. Run alone: `-- pockets [apply]`.
const POCKETS: Array = [
	# T1, the bend 37-43 m from the gate: the walk turns right toward A, and the edge of its lane went straight on, west, into a notch with the wall at (14, -17.3).
	[Rect2(12.5, -21.0, 8.0, 6.5), 1],
]
const POCKET_UNDER: Array = [[6, 0.45], [10, 0.35], [13, 0.2]]
const POCKET_UNDER_SPACING: float = 0.75


func _fill_pockets() -> void:
	var cover_config: Dictionary = {}
	for id: int in WALL_FOLIAGE:
		var box: AABB = terrain.assets.get_mesh_asset(id).get_mesh(0).get_aabb()
		cover_config[id] = {"box": box, "low": 0.0, "high": box.end.y, "fill": float(WALL_FOLIAGE[id][0]), "inset": 0.0}
	var cover: FillAwareBuilder = FillAwareBuilder.new()
	cover.zone = VEG_ZONE
	cover.wall_plants = {}
	cover.visual_plants = cover_config
	cover.block_from_height = 1.0
	cover.close_gap = 0.0
	cover.prepare_plants(terrain)
	var cols: int = int(ceilf(VEG_ZONE.size.x / cover.CELL))
	var rows: int = int(ceilf(VEG_ZONE.size.y / cover.CELL))
	var pocket_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	pocket_rng.seed = 20261202
	var adds: Array = []
	for pocket: Array in POCKETS:
		var rect: Rect2 = pocket[0]
		var side: int = pocket[1]
		var colours: Dictionary = {}
		for e: Array in _instances_in(rect.grow(12.0)):
			if WALL_FOLIAGE.has(e[0]) or POCKET_UNDER.any(func(kind: Array) -> bool: return int(kind[0]) == int(e[0])):
				if not colours.has(e[0]):
					colours[e[0]] = []
				(colours[e[0]] as Array).append(e[2])
		var cells: Array = []
		var c0: int = clampi(int(floorf((rect.position.x - VEG_ZONE.position.x) / cover.CELL)), 0, cols - 1)
		var c1: int = clampi(int(ceilf((rect.end.x - VEG_ZONE.position.x) / cover.CELL)), 0, cols - 1)
		var r0: int = clampi(int(floorf((rect.position.y - VEG_ZONE.position.y) / cover.CELL)), 0, rows - 1)
		var r1: int = clampi(int(ceilf((rect.end.y - VEG_ZONE.position.y) / cover.CELL)), 0, rows - 1)
		for row: int in range(r0, r1 + 1):
			for col: int in range(c0, c1 + 1):
				var i: int = row * cols + col
				var p: Vector2 = cover._cell_center(col, row)
				if cover._blocked[i] == 1 or not rect.has_point(p) or _walk_side(p) != side or is_nan(h(p)):
					continue
				cells.append([dist_to_line(p, route_line), i])
		cells.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
		var placed_here: int = 0
		for c: Array in cells:
			var i: int = c[1]
			if cover._blocked[i] == 1:
				continue
			var p: Vector2 = cover._cell_center(i % cols, i / cols) + Vector2(pocket_rng.randf_range(-0.2, 0.2), pocket_rng.randf_range(-0.2, 0.2))
			var pick: float = pocket_rng.randf()
			var id: int = 4
			var acc: float = 0.0
			for kind: Array in FILL_KINDS:
				acc += float(kind[1])
				if pick <= acc:
					id = int(kind[0])
					break
			var s: float = pocket_rng.randf_range(1.05, 1.35) if id == 9 else pocket_rng.randf_range(0.85, 1.15)
			var basis: Basis = Basis(Vector3.UP, pocket_rng.randf() * TAU).scaled(Vector3(s, s, s))
			var ground: float = h(p)
			if is_nan(ground):
				continue
			var placed: Transform3D = Transform3D(basis, Vector3(p.x, ground, p.y))
			if dist_to_line(p, route_line) < _lane_clearance(id, placed):
				continue
			var tints: Array = colours.get(id, [Color.WHITE])
			adds.append([id, placed, tints[pocket_rng.randi() % tints.size()]])
			cover.stamp_visual(cover_config[id], placed)
			placed_here += 1
			report.append("pocket %s: id %d at (%.2f, %.2f) scale %.2f, %.2f m from the walk" % [str(rect), id, p.x, p.y, s, dist_to_line(p, route_line)])
		# The floor of the notch, nearer the lane: the lower plants of the trail edges, far side first.
		var under_here: int = 0
		for c: Array in cells:
			var i: int = c[1]
			if cover._blocked[i] == 1:
				continue
			var p: Vector2 = cover._cell_center(i % cols, i / cols) + Vector2(pocket_rng.randf_range(-0.2, 0.2), pocket_rng.randf_range(-0.2, 0.2))
			var crowded: bool = false
			for e: Array in adds:
				if Vector2((e[1] as Transform3D).origin.x, (e[1] as Transform3D).origin.z).distance_to(p) < POCKET_UNDER_SPACING:
					crowded = true
					break
			if crowded:
				continue
			var pick: float = pocket_rng.randf()
			var id: int = 6
			var acc: float = 0.0
			for kind: Array in POCKET_UNDER:
				acc += float(kind[1])
				if pick <= acc:
					id = int(kind[0])
					break
			var s: float = pocket_rng.randf_range(0.85, 1.15)
			var ground: float = h(p)
			if is_nan(ground):
				continue
			var placed: Transform3D = Transform3D(Basis(Vector3.UP, pocket_rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, ground, p.y))
			if dist_to_line(p, route_line) < _lane_clearance(id, placed):
				continue
			var under_tints: Array = colours.get(id, [Color.WHITE])
			adds.append([id, placed, under_tints[pocket_rng.randi() % under_tints.size()]])
			under_here += 1
			report.append("pocket %s: id %d at (%.2f, %.2f) scale %.2f, %.2f m from the walk" % [str(rect), id, p.x, p.y, s, dist_to_line(p, route_line)])
		report.append("pocket %s: %d open cells on its side, %d dense plants and %d lower ones set down" % [str(rect), cells.size(), placed_here, under_here])
	_add_instances(adds)


## Which side of the walk `p` is on: 1 its left (going from the gate), -1 its right.
func _walk_side(p: Vector2) -> int:
	var best: float = INF
	var side: int = 0
	for i: int in range(1, route_line.size()):
		var a: Vector2 = route_line[i - 1]
		var b: Vector2 = route_line[i]
		var d: float = Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
		if d < best:
			best = d
			var t: Vector2 = b - a
			side = 1 if (p - a).dot(Vector2(t.y, -t.x)) > 0.0 else -1
	return side
