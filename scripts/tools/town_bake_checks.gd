extends RefCounted

## What the town's bake is checked by, the same way in its tool (`build_town_playable.tscn`) and its test (`town_playable_bake_test.tscn`):
## snapshots of one town that are taken before the bake (the generator's town) and after it (the saved scene, loaded), then compared.
##   - `anchor_places`: where every house, every lot's building and every landmark stands.
##   - `api_snapshot`: what the town's API answers (`TownBlockout`: landmarks, markers, lanes, bounds, `is_playable`, `ground_height`).
##   - `cast_grid`: the collision, by rays: one down at every metre of the core's plan, and four across from a metre over what it hit.
##   - `TownPlayableBaker.tree_parts` (`compare_trees`): the trees' parts, their instances and their meshes.
##   - `TownPlayableBaker.tree_records` (`compare_forest`): the forest's cells, each instance the bake keeps in its own, once, and none of
##     those it leaves out (the far band's trunks but the araucarias').
##   - `TownPlayableBaker.outer_records` (`compare_outer`): the outer town's meshes cut into cells, every triangle once, byte for byte.

const STEP: float = 1.0
## Where the grid starts past the core's corner: off the round half metres the generator puts axis-aligned walls on (a ray along a wall's
## plane, or grazing a roof's edge, hits or misses on rounding: Sophia's house stands on x.5 lines).
const GRID_OFFSET: Vector2 = Vector2(0.5137, 0.5271)
const RAY_TOP: float = 140.0
const RAY_BOTTOM: float = -120.0
## The rays across: from this high over the ground the ray down hit, this long.
const ACROSS_HEIGHT: float = 1.0
const ACROSS_LENGTH: float = 2.5
const NO_HIT: float = -99999.0
## Values per point of `cast_grid`: the height hit, the normal's y there, and the distances to a hit across (+x, -x, +z, -z).
const PER_POINT: int = 6


## Every house (`Houses/<side>/House##`), every lot's building (`*Lot/*`) and every landmark's node: its path from `town` -> its transform
## in the town's frame.
static func anchor_places(town: Node3D) -> Dictionary:
	var to_town: Transform3D = town.global_transform.affine_inverse()
	var places: Dictionary = {}
	var nodes: Array[Node] = []
	for node: Node in town.find_children("*", "Node3D", true, false):
		if String(node.name).ends_with("Lot"):
			nodes.append_array(node.get_children())
		elif node.name == &"Houses":
			for side: Node in node.get_children():
				if not String(side.name).ends_with("Lot"):
					nodes.append_array(side.get_children())
	var landmarks: Dictionary = town.get("landmarks")
	for landmark: String in landmarks:
		var node: Node = landmarks[landmark].get("node") as Node
		if node != null:
			nodes.append(node)
	for node: Node in nodes:
		if node is Node3D:
			places[str(town.get_path_to(node))] = to_town * (node as Node3D).global_transform
	return places


## Compares two `anchor_places`: returns {compared, missing, unexpected, worst_m, worst_degrees, worst_path}.
static func compare_places(expected: Dictionary, actual: Dictionary) -> Dictionary:
	var missing: PackedStringArray = PackedStringArray()
	var worst: float = 0.0
	var worst_degrees: float = 0.0
	var worst_path: String = ""
	for path: String in expected:
		if not actual.has(path):
			missing.append(path)
			continue
		var a: Transform3D = expected[path]
		var b: Transform3D = actual[path]
		var off: float = a.origin.distance_to(b.origin)
		# The turn between the two, from the quaternion's vector part (an arc cosine near 1 is float noise of a twentieth of a degree).
		var between: Quaternion = (a.basis.orthonormalized().inverse() * b.basis.orthonormalized()).get_rotation_quaternion()
		var turn: float = rad_to_deg(2.0 * asin(minf(Vector3(between.x, between.y, between.z).length(), 1.0)))
		if off > worst:
			worst = off
			worst_path = path
		worst_degrees = maxf(worst_degrees, turn)
	var unexpected: PackedStringArray = PackedStringArray()
	for path: String in actual:
		if not expected.has(path):
			unexpected.append(path)
	return {"compared": expected.size() - missing.size(), "missing": missing, "unexpected": unexpected, "worst_m": worst, "worst_degrees": worst_degrees, "worst_path": worst_path}


## What the town's API answers: landmarks (their places, sizes, doors and the paths of their nodes), markers (name -> position), lanes (id ->
## points), the playable bounds, `is_playable` at the middle of every half metre of the core and `ground_height` at every metre.
static func api_snapshot(town: Node3D) -> Dictionary:
	var landmarks: Dictionary = {}
	var source: Dictionary = town.get("landmarks")
	for landmark: String in source:
		var record: Dictionary = (source[landmark] as Dictionary).duplicate()
		var node: Node = record.get("node") as Node
		record["node"] = str(town.get_path_to(node)) if node != null else ""
		landmarks[landmark] = record
	var markers: Dictionary = {}
	var marker_nodes: Dictionary = town.get("markers")
	for marker: String in marker_nodes:
		var node: Node3D = marker_nodes[marker] as Node3D
		markers[marker] = [str(town.get_path_to(node)), node.position] if node != null else []
	var lanes: Dictionary = {}
	var ids: Array = town.call("get_lane_ids")
	ids.sort()
	for id: String in ids:
		lanes[id] = town.call("get_lane_points", id)
	var playable: PackedByteArray = PackedByteArray()
	var heights: PackedFloat32Array = PackedFloat32Array()
	var x: float = TownBlockout.TERRAIN_X0 + 0.25
	while x < TownBlockout.TERRAIN_X1:
		var z: float = TownBlockout.TERRAIN_Z0 + 0.25
		while z < TownBlockout.TERRAIN_Z1:
			playable.append(1 if bool(town.call("is_playable", Vector3(x, 0.0, z))) else 0)
			z += 0.5
		x += 0.5
	x = TownBlockout.TERRAIN_X0
	while x <= TownBlockout.TERRAIN_X1:
		var z: float = TownBlockout.TERRAIN_Z0
		while z <= TownBlockout.TERRAIN_Z1:
			heights.append(float(town.call("ground_height", x, z)))
			z += 1.0
		x += 1.0
	return {
		"landmarks": landmarks, "markers": markers, "lanes": lanes, "playable_bounds": town.get("playable_bounds"),
		"playable": playable, "playable_count": playable.count(1), "heights": heights,
	}


## The keys where two `api_snapshot`s differ (empty: the same answers).
static func compare_api(expected: Dictionary, actual: Dictionary) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	for key: String in expected:
		if not actual.has(key) or actual[key] != expected[key]:
			problems.append(key)
	return problems


## The collision of the town's core, by rays (in `space`, the town's frame `town`): at every `STEP` of the core's plan a ray down from high
## over it, and from `ACROSS_HEIGHT` over what it hit four rays across (`ACROSS_LENGTH`). `PER_POINT` values per point (`NO_HIT`: nothing).
static func cast_grid(space: PhysicsDirectSpaceState3D, town: Node3D) -> PackedFloat32Array:
	var frame: Transform3D = town.global_transform
	var values: PackedFloat32Array = PackedFloat32Array()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
	var across: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
	var x: float = TownBlockout.TERRAIN_X0 + GRID_OFFSET.x
	while x < TownBlockout.TERRAIN_X1:
		var z: float = TownBlockout.TERRAIN_Z0 + GRID_OFFSET.y
		while z < TownBlockout.TERRAIN_Z1:
			query.from = frame * Vector3(x, RAY_TOP, z)
			query.to = frame * Vector3(x, RAY_BOTTOM, z)
			var hit: Dictionary = space.intersect_ray(query)
			if hit.is_empty():
				values.append_array([NO_HIT, NO_HIT, NO_HIT, NO_HIT, NO_HIT, NO_HIT])
			else:
				var at: Vector3 = frame.affine_inverse() * (hit["position"] as Vector3)
				values.append(at.y)
				values.append((frame.basis.inverse() * (hit["normal"] as Vector3)).y)
				var start: Vector3 = at + Vector3.UP * ACROSS_HEIGHT
				for direction: Vector3 in across:
					query.from = frame * start
					query.to = frame * (start + direction * ACROSS_LENGTH)
					var side: Dictionary = space.intersect_ray(query)
					values.append(NO_HIT if side.is_empty() else (frame * start).distance_to(side["position"] as Vector3))
			z += STEP
		x += STEP
	return values


## Compares two `cast_grid`s: {points, hit_mismatches, worst_m (heights and distances), worst_normal, over_1cm, first_problem}.
static func compare_grids(expected: PackedFloat32Array, actual: PackedFloat32Array) -> Dictionary:
	var result: Dictionary = {"points": expected.size() / PER_POINT, "hit_mismatches": 0, "worst_m": 0.0, "worst_normal": 0.0, "over_1cm": 0, "first_problem": ""}
	if expected.size() != actual.size():
		result["first_problem"] = "different grids (%d and %d values)" % [expected.size(), actual.size()]
		result["hit_mismatches"] = -1
		return result
	for i: int in expected.size():
		var a: float = expected[i]
		var b: float = actual[i]
		if (a == NO_HIT) != (b == NO_HIT):
			result["hit_mismatches"] = int(result["hit_mismatches"]) + 1
			if String(result["first_problem"]).is_empty():
				result["first_problem"] = _describe(i, a, b)
			continue
		if a == NO_HIT:
			continue
		var difference: float = absf(a - b)
		if i % PER_POINT == 1:
			result["worst_normal"] = maxf(float(result["worst_normal"]), difference)
			continue
		result["worst_m"] = maxf(float(result["worst_m"]), difference)
		if difference > 0.01:
			result["over_1cm"] = int(result["over_1cm"]) + 1
			if String(result["first_problem"]).is_empty():
				result["first_problem"] = _describe(i, a, b)
	return result


## Compares two `TownPlayableBaker.tree_parts` (the generator's town as its bake keeps it, `as_baked`, and the bake; or the bake and its
## manifest): the same parts, each with the same instances (how many, and the same set of them however they are split), the same triangles
## and the same settings (`part_settings`: node, MultiMesh, frame), and in `actual` no part with a triangle of no area, with a mesh that is
## not its primitive less what is never seen, or with MultiMeshes that disagree. Returns {parts, nodes (`actual`'s MultiMeshes), instances,
## triangles, source_triangles (what the primitives would draw), problems}.
static func compare_trees(expected: Dictionary, actual: Dictionary) -> Dictionary:
	var problems: PackedStringArray = PackedStringArray()
	for part: String in expected:
		if not actual.has(part):
			problems.append("%s: missing" % part)
			continue
		var a: Dictionary = expected[part]
		var b: Dictionary = actual[part]
		for field: String in ["instances", "triangles_each", "source_triangles_each", "triangles"]:
			if int(a[field]) != int(b[field]):
				problems.append("%s: %s %d, expected %d" % [part, field, int(b[field]), int(a[field])])
		if str(a["instances_sha256"]) != str(b["instances_sha256"]):
			problems.append("%s: not the same instances" % part)
		var settings_a: Dictionary = a["settings"]
		var settings_b: Dictionary = b["settings"]
		for key: String in settings_a:
			if str(settings_b.get(key, "(none)")) != str(settings_a[key]):
				problems.append("%s: %s is %s, expected %s" % [part, key, str(settings_b.get(key, "(none)")).left(80), str(settings_a[key]).left(80)])
		for key: String in settings_b:
			if not settings_a.has(key):
				problems.append("%s: %s, unexpected" % [part, key])
	var nodes: int = 0
	var instances: int = 0
	var triangles: int = 0
	var source_triangles: int = 0
	for part: String in actual:
		var b: Dictionary = actual[part]
		if not expected.has(part):
			problems.append("%s: unexpected" % part)
		if int(b["zero_area"]) != 0:
			problems.append("%s: %d triangles of no area" % [part, int(b["zero_area"])])
		for problem: Variant in b["problems"]:
			problems.append("%s: %s" % [part, problem])
		nodes += int(b["nodes"])
		instances += int(b["instances"])
		triangles += int(b["triangles"])
		source_triangles += int(b["source_triangles_each"]) * int(b["instances"])
	return {"parts": actual.size(), "nodes": nodes, "instances": instances, "triangles": triangles, "source_triangles": source_triangles, "problems": problems}


## The bake's forest (`TownPlayableBaker.FOREST_PATH`) against the generator's tree parts in their order (`TownPlayableBaker.tree_records`):
##   - every instance the bake keeps (`TownPlayableBaker.keeps_instance`: every crown, every araucaria trunk, every other trunk short of the
##     far band) in exactly one cell (none missing, none twice, none the generator does not have), each cell's instances of a part in the
##     part's order, and none of those it leaves out (the far band's other trunks): those, and only those, in no cell;
##   - each in the cell its mesh's middle stands in (`TownPlayableBaker.forest_cell_of`, from the instance as the bake has it): the band by
##     the distance from `bounds` (near under 150 m), the square by the band's size, the cell named for both; and, judged again from the
##     bake's own instances, no instance of a part the far band goes without (`TownPlayableBaker.FAR_BAND_OMITTED_PARTS`) in it;
##   - each MultiMesh's box (the renderer's, made from its instances) the box of its instances' meshes, and no box of its own (node or
##     MultiMesh) to stand in for it.
## Also counts the instances within 1 m of the near band's edge and within 1 m of their cell's edge: the rule is checked there like
## everywhere else. Returns {cells, near_cells, far_cells, multimeshes, instances, near_instances, far_instances, kept and left_out (by
## part), left_out_instances, nearest_left_out_m (the left-out instance nearest the playable bounds: its distance), farthest_kept_m (of the
## parts the far band goes without: the kept instance farthest out), at_band_edge, at_cell_edge, box_slack_m (the largest difference between
## a box and its instances' meshes), largest_box_m (the widest box across the ground), problems}.
static func compare_forest(records: Dictionary, town: Node, bounds: Rect2) -> Dictionary:
	var result: Dictionary = {"cells": 0, "near_cells": 0, "far_cells": 0, "multimeshes": 0, "instances": 0, "near_instances": 0, "far_instances": 0, "kept": {}, "left_out": {}, "left_out_instances": 0, "nearest_left_out_m": INF, "farthest_kept_m": 0.0, "at_band_edge": 0, "at_cell_edge": 0, "box_slack_m": 0.0, "largest_box_m": 0.0}
	var problems: PackedStringArray = PackedStringArray()
	# Where each of the generator's instances is, by its record: its indices still to be found, in order.
	var waiting: Dictionary = {}
	for part: String in records:
		var by_record: Dictionary = {}
		var part_records: PackedStringArray = records[part]["records"]
		for i: int in part_records.size():
			if not by_record.has(part_records[i]):
				by_record[part_records[i]] = []
			(by_record[part_records[i]] as Array).append(i)
		waiting[part] = by_record
	var forest: Node = town.get_node_or_null(TownPlayableBaker.FOREST_PATH)
	if forest == null:
		problems.append("no %s" % TownPlayableBaker.FOREST_PATH)
		result["problems"] = problems
		return result
	var kept_by_part: Dictionary = result["kept"]
	for cell_node: Node in forest.get_children():
		result["cells"] = int(result["cells"]) + 1
		var near: bool = String(cell_node.name).begins_with("Near")
		result["near_cells" if near else "far_cells"] = int(result["near_cells" if near else "far_cells"]) + 1
		for node: Node in cell_node.get_children():
			var part: String = str(node.name)
			var multimesh: MultiMesh = (node as MultiMeshInstance3D).multimesh if node is MultiMeshInstance3D else null
			if multimesh == null or multimesh.mesh == null or not waiting.has(part):
				problems.append("%s: not a part of the generator's forest" % town.get_path_to(node))
				continue
			result["multimeshes"] = int(result["multimeshes"]) + 1
			if multimesh.custom_aabb.has_volume() or (node as GeometryInstance3D).custom_aabb.has_volume():
				problems.append("%s: a box of its own" % town.get_path_to(node))
			var kept: PackedByteArray = records[part]["kept"]
			var buffer: PackedFloat32Array = multimesh.buffer
			var stride: int = TownPlayableBaker.instance_stride(multimesh)
			var frame: Transform3D = TownPlayableBaker.frame_in(node, town)
			var mesh_box: AABB = multimesh.mesh.get_aabb()
			var middle: Vector3 = mesh_box.get_center()
			var cell_records: PackedStringArray = TownPlayableBaker.instance_records(multimesh)
			var box: AABB = AABB()
			var last: int = -1
			var out_of_order: int = 0
			var unknown: int = 0
			var misplaced: int = 0
			var left_out_baked: int = 0
			var far_omitted: int = 0
			for i: int in multimesh.instance_count:
				var queue: Array = (waiting[part] as Dictionary).get(cell_records[i], [])
				if queue.is_empty():
					unknown += 1
				else:
					var index: int = int(queue.pop_front())
					if index < last:
						out_of_order += 1
					last = index
					if kept[index] == 0:
						left_out_baked += 1
				var xform: Transform3D = TownPlayableBaker.instance_transform(buffer, i, stride)
				box = xform * mesh_box if i == 0 else box.merge(xform * mesh_box)
				var point: Vector3 = frame * (xform * middle)
				if not TownPlayableBaker.keeps_instance(part, point, bounds):
					far_omitted += 1
				var cell: Vector3i = TownPlayableBaker.forest_cell_of(point, bounds)
				if TownPlayableBaker.forest_cell_name(cell) != String(cell_node.name):
					misplaced += 1
				var distance: float = TownPlayableBaker.playable_distance(point, bounds)
				if absf(distance - TownPlayableBaker.FOREST_NEAR_DISTANCE) < 1.0:
					result["at_band_edge"] = int(result["at_band_edge"]) + 1
				var size: float = float(cell.z)
				var across_x: float = (point.x - TownPlayableBaker.CELL_ORIGIN.x) / size
				var across_z: float = (point.z - TownPlayableBaker.CELL_ORIGIN.y) / size
				if minf(absf(across_x - roundf(across_x)), absf(across_z - roundf(across_z))) * size < 1.0:
					result["at_cell_edge"] = int(result["at_cell_edge"]) + 1
			result["instances"] = int(result["instances"]) + multimesh.instance_count
			result["near_instances" if near else "far_instances"] = int(result["near_instances" if near else "far_instances"]) + multimesh.instance_count
			kept_by_part[part] = int(kept_by_part.get(part, 0)) + multimesh.instance_count
			for count: Array in [[unknown, "the generator does not have (or has fewer times)"], [out_of_order, "out of the part's order"], [misplaced, "not in the cell their mesh's middle stands in"], [left_out_baked, "the bake should have left out"], [far_omitted, "of a part the far band goes without, in the far band"]]:
				if int(count[0]) > 0:
					problems.append("%s: %d instances %s" % [town.get_path_to(node), count[0], count[1]])
			var drawn: AABB = multimesh.get_aabb()
			var slack: float = 0.0
			for axis: int in 3:
				slack = maxf(slack, maxf(absf(drawn.position[axis] - box.position[axis]), absf(drawn.end[axis] - box.end[axis])))
			result["box_slack_m"] = maxf(float(result["box_slack_m"]), slack)
			if slack > 0.001:
				problems.append("%s: its box %s is not its trees' %s" % [town.get_path_to(node), drawn, box])
			var world_box: AABB = frame * drawn
			result["largest_box_m"] = maxf(float(result["largest_box_m"]), Vector2(world_box.size.x, world_box.size.z).length())
	# What is left of the generator's instances: those the bake leaves out, and nothing else.
	var left_out: Dictionary = result["left_out"]
	for part: String in waiting:
		var kept: PackedByteArray = records[part]["kept"]
		var distance: PackedFloat64Array = records[part]["distance"]
		var missing: int = 0
		var dropped: int = 0
		for record: String in waiting[part]:
			for index: int in waiting[part][record]:
				if kept[index] == 1:
					missing += 1
				else:
					dropped += 1
					result["nearest_left_out_m"] = minf(float(result["nearest_left_out_m"]), distance[index])
		if missing > 0:
			problems.append("%s: %d of the generator's instances the bake keeps in no cell" % [part, missing])
		if dropped > 0:
			left_out[part] = dropped
			result["left_out_instances"] = int(result["left_out_instances"]) + dropped
		if dropped != kept.count(0):
			problems.append("%s: %d instances left out, the rule leaves out %d" % [part, dropped, kept.count(0)])
		if TownPlayableBaker.FAR_BAND_OMITTED_PARTS.has(part):
			for i: int in kept.size():
				if kept[i] == 1:
					result["farthest_kept_m"] = maxf(float(result["farthest_kept_m"]), distance[i])
	result["problems"] = problems
	return result


## The widest box (across the ground, metres) of the tree parts' MultiMeshes under `TownPlayableBaker.TREE_ROOTS`: for the generator's town,
## a whole part's.
static func widest_tree_box(town: Node) -> float:
	var widest: float = 0.0
	for root_path: String in TownPlayableBaker.TREE_ROOTS:
		var root: Node = town.get_node_or_null(root_path)
		if root == null:
			continue
		for node: Node in root.find_children("*", "MultiMeshInstance3D", true, false):
			var multimesh: MultiMesh = (node as MultiMeshInstance3D).multimesh
			if multimesh != null and multimesh.mesh != null:
				var box: AABB = TownPlayableBaker.frame_in(node, town) * multimesh.get_aabb()
				widest = maxf(widest, Vector2(box.size.x, box.size.z).length())
	return widest


## The bake's outer town (`TownPlayableBaker.OUTER_PATH`) against the generator's (`TownPlayableBaker.outer_records`):
##   - each group a node of its name holding one mesh for each cell it has triangles in, and nothing else: no chunk missing or unexpected,
##     and nothing else under the outer town that draws;
##   - each chunk's surface, as the renderer holds it, the one cut from the generator's meshes (`TownPlayableBaker.cut_outer`): the group's
##     triangles in that cell, in their order, with their vertices' bytes (positions, normals and tangents, colours, UVs) as the generator's
##     renderer has them; its settings its group's (`TownPlayableBaker.outer_settings`: the material, the shadows, the layers, the frame, ...);
##   - judged again from the chunk's own vertices: each triangle's middle in the chunk's cell (`TownPlayableBaker.outer_cell_of`), every
##     vertex used, the renderer's box the box of its vertices, and no box of its own (node or mesh);
##   - each group's triangles in all its meshes'.
## Returns {groups, chunks, triangles, source_triangles, vertices, source_vertices, misplaced, unused_vertices, at_cell_edge (triangles whose
## middle is within 1 m of a cell's edge: the rule is checked there like everywhere else), box_slack_m, largest_box_m (the widest chunk across
## the ground), problems}.
static func compare_outer(records: Array[Dictionary], town: Node) -> Dictionary:
	var result: Dictionary = {"groups": 0, "chunks": 0, "triangles": 0, "source_triangles": 0, "vertices": 0, "source_vertices": 0, "misplaced": 0, "unused_vertices": 0, "at_cell_edge": 0, "box_slack_m": 0.0, "largest_box_m": 0.0}
	var problems: PackedStringArray = PackedStringArray()
	var outer: Node = town.get_node_or_null(TownPlayableBaker.OUTER_PATH)
	if outer == null:
		problems.append("no %s" % TownPlayableBaker.OUTER_PATH)
		result["problems"] = problems
		return result
	var expected_names: Dictionary = {}
	for record: Dictionary in records:
		var group_name: String = record["name"]
		expected_names[group_name] = true
		result["source_triangles"] = int(result["source_triangles"]) + int(record["triangles"])
		result["source_vertices"] = int(result["source_vertices"]) + int(record["vertices"])
		var node: Node = outer.get_node_or_null(NodePath(group_name))
		if node == null:
			problems.append("%s: missing" % group_name)
			continue
		result["groups"] = int(result["groups"]) + 1
		if bool(record["whole"]):
			var whole: MeshInstance3D = node as MeshInstance3D
			if whole == null or whole.mesh == null or _surface_differences(record["surface"], RenderingServer.mesh_get_surface(whole.mesh.get_rid(), 0)).size() > 0:
				problems.append("%s: not the generator's mesh, kept whole" % group_name)
			continue
		var wide: bool = record["wide"]
		var cells: Dictionary = record["cells"]
		var seen: Dictionary = {}
		var group_triangles: int = 0
		for part: Node in node.get_children():
			var path: String = str(town.get_path_to(part))
			var chunk: MeshInstance3D = part as MeshInstance3D
			if chunk == null or chunk.mesh == null or chunk.mesh.get_surface_count() != 1 or not cells.has(str(part.name)) or seen.has(str(part.name)):
				problems.append("%s: not a cell of the group's (one surface)" % path)
				continue
			seen[str(part.name)] = true
			var expected: Dictionary = cells[str(part.name)]
			result["chunks"] = int(result["chunks"]) + 1
			var differences: PackedStringArray = _surface_differences(expected["surface"], RenderingServer.mesh_get_surface(chunk.mesh.get_rid(), 0))
			if not differences.is_empty():
				problems.append("%s: not the generator's triangles (%s)" % [path, ", ".join(differences)])
			var settings: Dictionary = TownPlayableBaker.outer_settings(chunk, town, wide)
			var expected_settings: Dictionary = record["settings"]
			for key: String in expected_settings:
				if str(settings.get(key, "(none)")) != str(expected_settings[key]):
					problems.append("%s: %s is %s, expected %s" % [path, key, str(settings.get(key, "(none)")).left(80), str(expected_settings[key]).left(80)])
			for key: String in settings:
				if not expected_settings.has(key):
					problems.append("%s: %s, unexpected" % [path, key])
			# Judged again from the chunk's own vertices.
			var arrays: Array = chunk.mesh.surface_get_arrays(0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var frame: Transform3D = TownPlayableBaker.frame_in(chunk, town)
			var cell: Vector3i = expected["cell"]
			var size: float = float(cell.z)
			var origin: Vector2 = TownPlayableBaker.SERRA_CELL_ORIGIN if wide else TownPlayableBaker.CELL_ORIGIN
			var used: PackedByteArray = PackedByteArray()
			used.resize(points.size())
			var misplaced: int = 0
			for corner: int in range(0, indices.size(), 3):
				var middle: Vector3 = frame * ((points[indices[corner]] + points[indices[corner + 1]] + points[indices[corner + 2]]) / 3.0)
				if TownPlayableBaker.outer_cell_of(middle, wide) != cell:
					misplaced += 1
				var across_x: float = (middle.x - origin.x) / size
				var across_z: float = (middle.z - origin.y) / size
				if minf(absf(across_x - roundf(across_x)), absf(across_z - roundf(across_z))) * size < 1.0:
					result["at_cell_edge"] = int(result["at_cell_edge"]) + 1
				for k: int in 3:
					used[indices[corner + k]] = 1
			var triangles: int = int(indices.size() / 3.0)
			group_triangles += triangles
			result["triangles"] = int(result["triangles"]) + triangles
			result["vertices"] = int(result["vertices"]) + points.size()
			result["misplaced"] = int(result["misplaced"]) + misplaced
			if misplaced > 0:
				problems.append("%s: %d triangles whose middle is not in its cell" % [path, misplaced])
			var unused: int = used.count(0)
			result["unused_vertices"] = int(result["unused_vertices"]) + unused
			if unused > 0:
				problems.append("%s: %d vertices no triangle uses" % [path, unused])
			if triangles != int(expected["triangles"]):
				problems.append("%s: %d triangles, expected %d" % [path, triangles, int(expected["triangles"])])
			if chunk.custom_aabb.has_volume() or (chunk.mesh is ArrayMesh and (chunk.mesh as ArrayMesh).custom_aabb.has_volume()):
				problems.append("%s: a box of its own" % path)
			if points.is_empty():
				continue
			var box: AABB = AABB(points[0], Vector3.ZERO)
			for point: Vector3 in points:
				box = box.expand(point)
			var drawn: AABB = chunk.get_aabb()
			var slack: float = 0.0
			for axis: int in 3:
				slack = maxf(slack, maxf(absf(drawn.position[axis] - box.position[axis]), absf(drawn.end[axis] - box.end[axis])))
			result["box_slack_m"] = maxf(float(result["box_slack_m"]), slack)
			if slack > 0.0001:
				problems.append("%s: its box %s is not its vertices' %s" % [path, drawn, box])
			var world_box: AABB = frame * drawn
			result["largest_box_m"] = maxf(float(result["largest_box_m"]), Vector2(world_box.size.x, world_box.size.z).length())
		for cell_name: String in cells:
			if not seen.has(cell_name):
				problems.append("%s/%s: missing" % [group_name, cell_name])
		if group_triangles != int(record["triangles"]):
			problems.append("%s: %d triangles, its meshes have %d" % [group_name, group_triangles, int(record["triangles"])])
	# Nothing else under the outer town draws.
	for node: Node in outer.find_children("*", "GeometryInstance3D", true, false):
		var top: Node = node
		while top.get_parent() != outer:
			top = top.get_parent()
		if not expected_names.has(str(top.name)):
			problems.append("%s: unexpected" % town.get_path_to(node))
	if int(result["triangles"]) != int(result["source_triangles"]):
		problems.append("%d triangles, the generator's meshes have %d" % [int(result["triangles"]), int(result["source_triangles"])])
	result["problems"] = problems
	return result


## The keys where a renderer's surface differs from the one expected (format, primitive, the vertices' and corners' bytes, their counts, the
## box, the UV scale).
static func _surface_differences(expected: Dictionary, actual: Dictionary) -> PackedStringArray:
	var differences: PackedStringArray = PackedStringArray()
	for key: String in ["primitive", "format", "vertex_count", "vertex_data", "attribute_data", "skin_data", "index_count", "index_data", "aabb", "uv_scale"]:
		if expected.has(key) != actual.has(key) or (expected.has(key) and expected[key] != actual[key]):
			differences.append(key)
	return differences


static func _describe(index: int, expected: float, actual: float) -> String:
	@warning_ignore("integer_division")
	var point: int = index / PER_POINT
	var rows: int = ceili((TownBlockout.TERRAIN_Z1 - TownBlockout.TERRAIN_Z0 - GRID_OFFSET.y) / STEP)
	@warning_ignore("integer_division")
	var x: float = TownBlockout.TERRAIN_X0 + GRID_OFFSET.x + float(point / rows) * STEP
	var z: float = TownBlockout.TERRAIN_Z0 + GRID_OFFSET.y + float(point % rows) * STEP
	var what: Array[String] = ["height", "normal y", "across +x", "across -x", "across +z", "across -z"]
	return "at (%.1f, %.1f), %s: %s, expected %s" % [x, z, what[index % PER_POINT], "nothing" if actual == NO_HIT else "%.4f" % actual, "nothing" if expected == NO_HIT else "%.4f" % expected]
