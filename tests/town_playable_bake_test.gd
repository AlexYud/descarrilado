extends Node

## The town's static bake (`scenes/environment/town_playable.scn`, made by `TownPlayableBaker` through `build_town_playable.tscn`) against the
## generator's own town, built here the way the level had it:
##   - the bake is up to date: its sources are those it was baked from (else: re-bake, see `build_town_playable.gd`), and baking the town the
##     generator builds now gives the same content (`TownPlayableBaker.content_hash`);
##   - nothing is left to build: no CSG, the town built as it loads;
##   - every house (`House##`) and lot building where it was, within 1 cm (and where the overlook's vista has it), every landmark and marker
##     the same, the lanes, `is_playable` and `ground_height` the same;
##   - the same triangles, materials, normals, UVs and colours (`TownPlayableBaker.visual_sums`; the flat colours as their family's material
##     with the colour in the vertices, as the bake draws them);
##   - the same collision: a ray grid (`town_bake_checks.gd`), and a flood fill of where the player can stand from the start, on both towns:
##     the same cells, all inside the playable area, every point of interest reached;
##   - the stairs still in their group, Juliana's footprint still cut out of the ground with the ground all round it;
##   - the trees' parts (`TownPlayableBaker.tree_parts`) as the generator plants them less the far band's trunks but the araucarias', as the
##     manifest describes them, each drawn by its primitive less what is never seen (`TownBlockout.lean_tree_mesh`) with the triangles
##     `TREE_TRIANGLES` pins, none of them of no area;
##   - the forest in cells (`TownPlayableBaker.FOREST_PATH`, `town_bake_checks.gd` `compare_forest`): each of the generator's instances the
##     bake keeps (every crown, every araucaria trunk, every other trunk short of the far band) in exactly one cell, the one its rule gives
##     (also at the near band's 150 m edge and at the cells' edges, and the rules themselves checked on points by those edges), in its part's
##     order; none of the far band's other trunks (each judged by where it stands, `TownPlayableBaker.keeps_instance`); each MultiMesh's box
##     its trees'; the layout and what was left out as the manifest describes them;
##   - the outer town cut into cells (`TownPlayableBaker.OUTER_PATH`, `town_bake_checks.gd` `compare_outer`): each of the generator's outer
##     meshes in its group, each triangle of theirs exactly once, byte for byte, in its order, in the cell its middle stands in (the rule
##     also checked on points by the cells' edges), with its group's settings; the same sums of triangles, normals, UVs and colours per
##     material and shadow setting; each mesh's box its vertices'; the groups and cells as the manifest describes them; the core's ground
##     (`Terrain/Ground`) kept whole;
##   - a guided walk of the story's route on the bake, from Juliana's door to the forest, with no snag.
## Run it as a scene, windowed (the forest's MultiMeshes are read back from the renderer); it quits by itself, non-zero on failure. English is
## pinned and nothing is saved.

const Baker = preload("res://scripts/tools/town_playable_baker.gd")
const Checks = preload("res://scripts/tools/town_bake_checks.gd")
const VISTA_PATH: String = "res://scenes/environment/town_vista.scn"
const PLAYER_SCENE: String = "res://scenes/player/player.tscn"
const TIME_SCALE: float = 3.0
const FILL_CELL: float = 0.5
const FILL_LIMIT: int = 70000
## Each tree part's triangles per instance: [drawn, its generator primitive's]. `TownBlockout.lean_tree_mesh` takes out the spheres' triangles
## of no area at their poles, the cylinders' middle ring and the trunks' top caps; the trunks keep the caps at their feet, which show from
## below a slope (1,459,528 triangles in all -> 961,372).
const TREE_TRIANGLES: Dictionary = {
	"ForestCrowns": [42, 56], "ForestTrunks": [15, 30], "AraucariaTrunks": [15, 30], "AraucariaCrowns": [32, 48],
	"EucalyptusTrunks": [15, 30], "EucalyptusCrowns": [36, 48], "HillTrunks": [18, 36], "HillCanopies": [42, 56],
}
const POINTS_OF_INTEREST: Array[String] = ["JulianasDoor", "ChurchDoor", "CemeteryGate", "StoneStaircaseTop", "StoneStaircaseBottom", "FootbridgeMiddle", "SignalTowerDoor", "MaintenanceShed", "BotequimDoor", "OrelhaoSpot", "SophiasDoor", "TrailheadGate", "ForestEdge"]

var test_failed: bool = false
var player: CharacterBody3D = null


func _ready() -> void:
	TranslationServer.set_locale("en")
	GameSettings.set_text_locale("en", false)
	_run.call_deferred()


func _run() -> void:
	# 1. The bake and its manifest: up to date with its sources.
	var manifest: Dictionary = _read_json(Baker.MANIFEST_PATH)
	_expect(not manifest.is_empty() and FileAccess.file_exists(Baker.SCENE_PATH), "the bake and its manifest are there (%s)" % Baker.SCENE_PATH)
	if manifest.is_empty():
		_finish()
		return
	_expect(str(manifest.get("scene_sha256", "")) == FileAccess.get_sha256(Baker.SCENE_PATH), "  the scene is the one the manifest describes")
	var stale: PackedStringArray = PackedStringArray()
	for source: String in Baker.SOURCES:
		if str((manifest.get("sources", {}) as Dictionary).get(source, "")) != FileAccess.get_sha256(source):
			stale.append(source.get_file())
	_expect(stale.is_empty(), "  baked from the sources as they are (changed since: %s; re-bake with build_town_playable.tscn)" % (", ".join(stale) if not stale.is_empty() else "none"))

	# 2. The generator's town, as the level had it: what it is, where the player can go.
	var live: TownBlockout = Baker.make_town()
	add_child(live)
	await _settle()
	var consolidate: bool = bool(manifest.get("consolidate_colours", true))
	var places_before: Dictionary = Checks.anchor_places(live)
	var api_before: Dictionary = Checks.api_snapshot(live)
	var sums_before: Dictionary = Baker.visual_sums(live, ["MapRoot/OuterTown", "MapRoot/HillForest"], consolidate)
	var grid_before: PackedFloat32Array = Checks.cast_grid(live.get_world_3d().direct_space_state, live)
	var reach_before: Dictionary = _flood_fill(live)
	var stairs_before: int = _stairs(live)
	var trees_before: Dictionary = Baker.tree_parts(live, true)
	var records_before: Dictionary = Baker.tree_records(live)
	var widest_before: float = Checks.widest_tree_box(live)
	var outer_before: Array[Dictionary] = Baker.outer_records(live)
	var outer_sums_before: Dictionary = Baker.visual_sums(live.get_node(Baker.OUTER_PATH) as Node3D, [], consolidate)
	var core_ground_before: int = (live.get_node("MapRoot/Terrain/Ground") as MeshInstance3D).mesh.surface_get_array_index_len(0)

	# Baking it now gives what was saved.
	var baker: Baker = Baker.new()
	baker.cell_size = float(manifest.get("cell_size", Baker.DEFAULT_CELL_SIZE))
	baker.fine_cell_size = float(manifest.get("fine_cell_size", Baker.DEFAULT_FINE_CELL_SIZE))
	baker.protect_margin = float(manifest.get("protect_margin", Baker.DEFAULT_PROTECT_MARGIN))
	baker.consolidate_colours = consolidate
	baker.bake(live)
	var content: String = Baker.content_hash(live)
	_expect(content == str(manifest.get("content_hash", "")), "the generator's town baked now is the saved bake (content %s)" % content.left(12))
	remove_child(live)
	live.free()
	await get_tree().process_frame

	# 3. The saved bake, loaded fresh.
	var town: TownBlockout = (ResourceLoader.load(Baker.SCENE_PATH, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate() as TownBlockout
	add_child(town)
	_expect(town.is_built and town.get_node_or_null(^"MapRoot/Core") != null, "the bake is built as it loads")
	_expect(town.find_children("*", "CSGShape3D", true, false).is_empty(), "  nothing of it is CSG (nothing to build at run time)")
	await _settle()
	_expect(Baker.content_hash(town) == content, "  and it loads as it was saved")

	var places: Dictionary = Checks.compare_places(places_before, Checks.anchor_places(town))
	_expect((places["missing"] as Array).is_empty() and (places["unexpected"] as Array).is_empty() and float(places["worst_m"]) < 0.01 and float(places["worst_degrees"]) < 0.01, "every house, lot building and landmark where it was: %d, %.5f m and %.4f degrees off at most" % [places["compared"], places["worst_m"], places["worst_degrees"]])
	_check_houses(town)
	var api_problems: PackedStringArray = Checks.compare_api(api_before, Checks.api_snapshot(town))
	_expect(api_problems.is_empty(), "the same landmarks, markers, lanes, bounds, playable area and ground heights%s" % ("" if api_problems.is_empty() else ": not " + ", ".join(api_problems)))
	var sums_after: Dictionary = Baker.visual_sums(town, ["MapRoot/OuterTown", "MapRoot/HillForest"], consolidate)
	var geometry: PackedStringArray = Baker.compare_sums(sums_before, sums_after)
	var triangles: int = 0
	for key: String in sums_before:
		triangles += int(sums_before[key]["triangles"])
	_expect(geometry.is_empty(), "the same triangles, materials, normals, UVs and colours (%d triangles, %d materials)%s" % [triangles, sums_before.size(), "" if geometry.is_empty() else ": " + "; ".join(geometry.slice(0, 5))])
	var grid: Dictionary = Checks.compare_grids(grid_before, Checks.cast_grid(town.get_world_3d().direct_space_state, town))
	_expect(int(grid["hit_mismatches"]) == 0 and int(grid["over_1cm"]) == 0, "the same collision: %d points, 5 rays each, %d hit where the other missed, %.5f m apart at most%s" % [grid["points"], grid["hit_mismatches"], grid["worst_m"], "" if String(grid["first_problem"]).is_empty() else " (" + String(grid["first_problem"]) + ")"])
	var reach: Dictionary = _flood_fill(town)
	_check_reach(town, reach_before, reach)
	var stairs: int = _stairs(town)
	_expect(stairs == stairs_before and stairs > 0, "the stairs keep their group (%d slope bodies in `stairs`, %d before)" % [stairs, stairs_before])
	_check_ground_cut(town)
	_check_trees(trees_before, Baker.tree_parts(town), manifest.get("trees", {}))
	_check_forest(records_before, widest_before, town, manifest.get("forest", {}), manifest.get("forest_left_out", {}))
	_check_outer(outer_before, outer_sums_before, core_ground_before, town, consolidate, manifest.get("outer", {}), manifest.get("outer_groups", {}))

	# 4. The story's route walked on the bake.
	player = (load(PLAYER_SCENE) as PackedScene).instantiate() as CharacterBody3D
	add_child(player)
	await get_tree().physics_frame
	Engine.time_scale = TIME_SCALE
	await _walk_route(town)
	Engine.time_scale = 1.0
	_finish()


func _settle() -> void:
	for i: int in 3:
		await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame


func _stairs(town: Node) -> int:
	return town.find_children("SlopeCollision", "StaticBody3D", true, false).filter(func(body: Node) -> bool: return body.is_in_group(&"stairs")).size()


## The buildings one by one, against the overlook's vista (baked from the same generator, with Juliana's house in it): every house
## (`House##`) and lot building (`*Lot/*`) the vista has is in the bake at its path, within 1 cm and 0.01 degrees, but for Juliana's (the level
## puts the real one there), and the bake has no other.
func _check_houses(town: TownBlockout) -> void:
	var vista: Node3D = (load(VISTA_PATH) as PackedScene).instantiate() as Node3D
	var in_vista: Dictionary = _buildings(vista)
	var in_bake: Dictionary = _buildings(town)
	var houses: int = in_bake.keys().filter(func(path: String) -> bool: return not path.contains("Lot/")).size()
	var worst: float = 0.0
	var worst_degrees: float = 0.0
	var missing: PackedStringArray = PackedStringArray()
	for path: String in in_vista:
		if path.ends_with("/JulianasHouse"):
			continue
		if not in_bake.has(path):
			missing.append(path)
			continue
		var here: Transform3D = in_bake[path]
		var there: Transform3D = in_vista[path]
		worst = maxf(worst, here.origin.distance_to(there.origin))
		worst_degrees = maxf(worst_degrees, absf(rad_to_deg(angle_difference(here.basis.get_euler().y, there.basis.get_euler().y))))
	var extra: int = in_bake.keys().filter(func(path: String) -> bool: return not in_vista.has(path)).size()
	vista.free()
	_expect(missing.is_empty() and extra == 0 and in_bake.size() == in_vista.size() - 1 and worst < 0.01 and worst_degrees < 0.01, "the vista's %d buildings but Juliana's are in the bake where the vista has them: %d houses and %d lot buildings, %.5f m and %.4f degrees off at most (missing: %s; others: %d)" % [in_vista.size(), houses, in_bake.size() - houses, worst, worst_degrees, ", ".join(missing) if not missing.is_empty() else "none", extra])


## The bake's tree parts against the generator's (`before`) and the manifest's (`saved`), and each part's triangles against `TREE_TRIANGLES`.
func _check_trees(before: Dictionary, after: Dictionary, saved: Dictionary) -> void:
	var trees: Dictionary = Checks.compare_trees(before, after)
	var problems: PackedStringArray = trees["problems"]
	_expect(problems.is_empty() and int(trees["parts"]) > 0, "the trees as the generator plants them, less the far band's trunks but the araucarias': %d parts, %d instances where they were, none with a triangle of no area, each mesh its primitive less what is never seen%s" % [trees["parts"], trees["instances"], "" if problems.is_empty() else ": " + "; ".join(problems.slice(0, 5))])
	var pinned: PackedStringArray = PackedStringArray()
	for part: String in TREE_TRIANGLES:
		var expected: Array = TREE_TRIANGLES[part]
		var found: Dictionary = after.get(part, {})
		if found.is_empty() and not before.has(part):
			continue
		if found.is_empty() or int(found["triangles_each"]) != int(expected[0]) or int(found["source_triangles_each"]) != int(expected[1]):
			pinned.append("%s %s/%s, not %d/%d" % [part, found.get("triangles_each", "-"), found.get("source_triangles_each", "-"), expected[0], expected[1]])
	for part: String in after:
		if not TREE_TRIANGLES.has(part):
			pinned.append("%s (not pinned)" % part)
	_expect(pinned.is_empty(), "  each part's triangles as pinned: %d drawn in all, %d by the primitives%s" % [trees["triangles"], trees["source_triangles"], "" if pinned.is_empty() else ": " + "; ".join(pinned)])
	var manifest_problems: PackedStringArray = Checks.compare_trees(saved, after)["problems"]
	_expect(not saved.is_empty() and manifest_problems.is_empty(), "  as the manifest describes them%s" % ("" if manifest_problems.is_empty() else ": " + "; ".join(manifest_problems.slice(0, 5))))


## The forest's cells against the generator's parts (`Checks.compare_forest`), the cell rule and the far band's trunk rule on points by their
## edges (1 cm either side of the near band's 150 m; on a near and on a far cell's edge, which is the cell beyond's), and the layout and what
## was left out as the manifest describes them.
func _check_forest(records: Dictionary, widest_before: float, town: TownBlockout, saved: Dictionary, saved_left_out: Dictionary) -> void:
	var forest: Dictionary = Checks.compare_forest(records, town, town.playable_bounds)
	var problems: PackedStringArray = forest["problems"]
	_expect(problems.is_empty() and int(forest["multimeshes"]) > 0, "the forest in %d cells (%d near, %d far), %d MultiMeshes: each of the %d instances it keeps once, in the cell of its mesh's middle, in its part's order, and the %d it leaves out (the far band's trunks but the araucarias': %s) in none (%d within 1 m of the near band's edge, %d within 1 m of a cell's edge)%s" % [forest["cells"], forest["near_cells"], forest["far_cells"], forest["multimeshes"], forest["instances"], forest["left_out_instances"], JSON.stringify(forest["left_out"]), forest["at_band_edge"], forest["at_cell_edge"], "" if problems.is_empty() else ": " + "; ".join(problems.slice(0, 5))])
	var kept_whole: bool = true
	for part: String in records:
		if not Baker.FAR_BAND_OMITTED_PARTS.has(part) and int((forest["kept"] as Dictionary).get(part, 0)) != (records[part]["records"] as PackedStringArray).size():
			kept_whole = false
	_expect(kept_whole and float(forest["farthest_kept_m"]) < Baker.FOREST_NEAR_DISTANCE and float(forest["nearest_left_out_m"]) >= Baker.FOREST_NEAR_DISTANCE, "  every crown and every araucaria trunk kept (%d araucaria trunks); the other trunks kept up to %.4f m from the playable bounds, left out from %.4f m on" % [int((forest["kept"] as Dictionary).get("AraucariaTrunks", 0)), forest["farthest_kept_m"], forest["nearest_left_out_m"]])
	_expect(float(forest["box_slack_m"]) <= 0.001 and float(forest["largest_box_m"]) < widest_before, "  each MultiMesh's box its trees' (%.5f m off at most), %.0f m across at the widest (a whole part's: %.0f m)" % [forest["box_slack_m"], forest["largest_box_m"], widest_before])
	var bounds: Rect2 = town.playable_bounds
	var z: float = bounds.get_center().y
	var band_edge: float = bounds.end.x + Baker.FOREST_NEAR_DISTANCE
	var near_line: float = Baker.CELL_ORIGIN.x + Baker.FOREST_NEAR_CELL
	var far_line: float = Baker.CELL_ORIGIN.x + 2.0 * Baker.FOREST_FAR_CELL
	var row: int = floori((z - Baker.CELL_ORIGIN.y) / Baker.FOREST_NEAR_CELL)
	var far_row: int = floori((z - Baker.CELL_ORIGIN.y) / Baker.FOREST_FAR_CELL)
	var rule: Array = [
		[Vector3(band_edge - 0.01, 0.0, z), Vector3i(floori((band_edge - 0.01 - Baker.CELL_ORIGIN.x) / Baker.FOREST_NEAR_CELL), row, 256)],
		[Vector3(band_edge + 0.01, 0.0, z), Vector3i(floori((band_edge + 0.01 - Baker.CELL_ORIGIN.x) / Baker.FOREST_FAR_CELL), far_row, 512)],
		[Vector3(near_line - 0.01, 0.0, z), Vector3i(0, row, 256)],
		[Vector3(near_line, 0.0, z), Vector3i(1, row, 256)],
		[Vector3(far_line - 0.01, 0.0, z), Vector3i(1, far_row, 512)],
		[Vector3(far_line, 0.0, z), Vector3i(2, far_row, 512)],
	]
	var wrong: PackedStringArray = PackedStringArray()
	for case: Array in rule:
		var cell: Vector3i = Baker.forest_cell_of(case[0] as Vector3, bounds)
		if cell != case[1]:
			wrong.append("%s -> %s, expected %s" % [case[0], cell, case[1]])
	for case: Array in [["ForestTrunks", band_edge - 0.01, true], ["ForestTrunks", band_edge + 0.01, false], ["EucalyptusTrunks", band_edge + 0.01, false], ["HillTrunks", band_edge - 0.01, true], ["AraucariaTrunks", band_edge + 0.01, true], ["AraucariaTrunks", band_edge + 500.0, true], ["ForestCrowns", band_edge + 0.01, true], ["AraucariaCrowns", band_edge + 500.0, true]]:
		var keeps: bool = Baker.keeps_instance(String(case[0]), Vector3(float(case[1]), 0.0, z), bounds)
		if keeps != bool(case[2]):
			wrong.append("%s at %.2f m: %s, expected %s" % [case[0], float(case[1]) - bounds.end.x, "kept" if keeps else "left out", "kept" if case[2] else "left out"])
	_expect(wrong.is_empty(), "  the rules on their edges: %.2f m out a near cell, %.2f m out a far one; on a cell's edge, the cell beyond; a forest, eucalyptus or hill trunk kept %.2f m out and left out %.2f m out; a crown or an araucaria trunk kept anywhere%s" % [Baker.FOREST_NEAR_DISTANCE - 0.01, Baker.FOREST_NEAR_DISTANCE + 0.01, Baker.FOREST_NEAR_DISTANCE - 0.01, Baker.FOREST_NEAR_DISTANCE + 0.01, "" if wrong.is_empty() else ": " + "; ".join(wrong)])
	var layout: Variant = JSON.parse_string(JSON.stringify(Baker.forest_layout(town)))
	_expect(not saved.is_empty() and layout == saved, "  the cells as the manifest describes them (%d near and far instances)" % [int(saved.get("near_instances", 0)) + int(saved.get("far_instances", 0))])
	var left_out: Variant = JSON.parse_string(JSON.stringify(forest["left_out"]))
	_expect(not saved_left_out.is_empty() and left_out == JSON.parse_string(JSON.stringify(saved_left_out)), "  and what the far band left out, as the manifest has it (%s)" % JSON.stringify(saved_left_out))


func _check_outer(records: Array[Dictionary], sums_before: Dictionary, core_ground_before: int, town: TownBlockout, consolidate: bool, saved: Dictionary, saved_groups: Dictionary) -> void:
	var outer: Dictionary = Checks.compare_outer(records, town)
	var problems: PackedStringArray = outer["problems"]
	_expect(problems.is_empty() and int(outer["chunks"]) > 0 and int(outer["triangles"]) == int(outer["source_triangles"]), "the outer town in %d groups, %d meshes: each of the generator's %d triangles once, byte for byte, in its order, in the cell of its middle (%d within 1 m of a cell's edge), with its group's settings; every vertex used (%d, the generator's meshes %d)%s" % [outer["groups"], outer["chunks"], outer["source_triangles"], outer["at_cell_edge"], outer["vertices"], outer["source_vertices"], "" if problems.is_empty() else ": " + "; ".join(problems.slice(0, 5))])
	_expect(float(outer["box_slack_m"]) <= 0.0001, "  each mesh's box its vertices' (%.5f m off at most), %.0f m across at the widest" % [outer["box_slack_m"], outer["largest_box_m"]])
	var sums: PackedStringArray = Baker.compare_sums(sums_before, Baker.visual_sums(town.get_node(Baker.OUTER_PATH) as Node3D, [], consolidate))
	_expect(sums.is_empty(), "  the same triangles, materials, shadows, normals, UVs and colours as the generator's outer town (%d material groups)%s" % [sums_before.size(), "" if sums.is_empty() else ": " + "; ".join(sums.slice(0, 5))])
	var o: Vector2 = Baker.CELL_ORIGIN
	var s: Vector2 = Baker.SERRA_CELL_ORIGIN
	var rule: Array = [
		[Vector3(o.x + Baker.OUTER_CELL - 0.01, 0.0, o.y + 0.01), false, Vector3i(0, 0, 256)],
		[Vector3(o.x + Baker.OUTER_CELL, 0.0, o.y), false, Vector3i(1, 0, 256)],
		[Vector3(o.x - 0.01, 0.0, o.y - 0.01), false, Vector3i(-1, -1, 256)],
		[Vector3(s.x + Baker.SERRA_CELL - 0.01, 0.0, s.y + 0.01), true, Vector3i(0, 0, 825)],
		[Vector3(s.x + Baker.SERRA_CELL, 0.0, s.y + 2.0 * Baker.SERRA_CELL), true, Vector3i(1, 2, 825)],
		[Vector3(0.0, 0.0, 0.0), true, Vector3i(2, 2, 825)],
	]
	var wrong: PackedStringArray = PackedStringArray()
	for case: Array in rule:
		var cell: Vector3i = Baker.outer_cell_of(case[0] as Vector3, bool(case[1]))
		if cell != case[2]:
			wrong.append("%s -> %s, expected %s" % [case[0], cell, case[2]])
	_expect(wrong.is_empty(), "  the rule on its edges: a middle on a cell's edge in the cell beyond, the Serra in its own 825 m squares from its corner%s" % ("" if wrong.is_empty() else ": " + "; ".join(wrong)))
	var layout: Variant = JSON.parse_string(JSON.stringify(Baker.outer_layout(town)))
	_expect(not saved.is_empty() and layout == JSON.parse_string(JSON.stringify(saved)), "  the groups and cells as the manifest describes them (%d meshes, %d triangles)" % [int(saved.get("chunks", 0)), int(saved.get("triangles", 0))])
	var groups: Dictionary = {}
	for record: Dictionary in records:
		groups[record["name"]] = record["members"]
	_expect(not saved_groups.is_empty() and JSON.parse_string(JSON.stringify(groups)) == JSON.parse_string(JSON.stringify(saved_groups)), "  each group the generator's meshes the manifest lists (%s)" % ", ".join(groups.keys()))
	var core_ground: MeshInstance3D = town.get_node_or_null("MapRoot/Terrain/Ground") as MeshInstance3D
	_expect(core_ground != null and core_ground.mesh.get_surface_count() == 1 and core_ground.mesh.surface_get_array_index_len(0) == core_ground_before and core_ground.get_node_or_null("Body") != null, "  the core's ground kept whole (Terrain/Ground: one mesh, %d triangles, its own collision)" % int(core_ground_before / 3.0))


## Every house (`House##`) and lot building (`*Lot/*`) under `root`: its path -> its transform in `root`'s frame.
func _buildings(root: Node3D) -> Dictionary:
	var house_name: RegEx = RegEx.create_from_string("^House\\d+$")
	var found: Dictionary = {}
	for node: Node in root.find_children("*", "Node3D", true, false):
		var is_house: bool = house_name.search(String(node.name)) != null
		var in_lot: bool = node.get_parent() != null and String(node.get_parent().name).ends_with("Lot")
		if is_house or in_lot:
			found[str(root.get_path_to(node))] = root.transform.affine_inverse() * _in_root(root, node as Node3D)
	return found


func _in_root(root: Node3D, node: Node3D) -> Transform3D:
	var frame: Transform3D = Transform3D.IDENTITY
	var current: Node = node
	while current != null and current != root:
		if current is Node3D:
			frame = (current as Node3D).transform * frame
		current = current.get_parent()
	return root.transform * frame


## Where the player can stand, from the start: a flood fill over half-metre cells with real physics queries (as the town's smoke test has it).
## Returns cell -> spot.
func _flood_fill(town: TownBlockout) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = town.get_world_3d().direct_space_state
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.25
	capsule.height = 0.9
	var start: Vector3 = town.get_marker_position("PlayerStart")
	var down: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(start + Vector3.UP, start + Vector3.DOWN * 60.0))
	var ground_start: float = (down["position"] as Vector3).y if not down.is_empty() else start.y
	var visited: Dictionary = {}
	var queue: Array[Vector3] = [Vector3(start.x, ground_start, start.z)]
	visited[Vector3i(roundi(start.x / FILL_CELL), roundi(start.z / FILL_CELL), roundi(ground_start))] = queue[0]
	var cursor: int = 0
	while cursor < queue.size() and queue.size() <= FILL_LIMIT:
		var here: Vector3 = queue[cursor]
		cursor += 1
		for step: Vector2 in [Vector2(FILL_CELL, 0.0), Vector2(-FILL_CELL, 0.0), Vector2(0.0, FILL_CELL), Vector2(0.0, -FILL_CELL)]:
			var nx: float = here.x + step.x
			var nz: float = here.z + step.y
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(nx, here.y + 0.6, nz), Vector3(nx, here.y - 0.8, nz)))
			if hit.is_empty():
				continue
			var ny: float = float(hit["position"].y)
			if absf(ny - here.y) > 0.45 or float(hit["normal"].y) < 0.55:
				continue
			var key: Vector3i = Vector3i(roundi(nx / FILL_CELL), roundi(nz / FILL_CELL), roundi(ny))
			if visited.has(key):
				continue
			var blocked: bool = false
			for height: float in [0.3, 0.9]:
				var base: float = maxf(here.y, ny) + height
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(here.x, base, here.z), Vector3(nx + signf(step.x) * 0.2, base, nz + signf(step.y) * 0.2))).is_empty():
					blocked = true
					break
			if blocked:
				continue
			var shape_query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
			shape_query.shape = capsule
			shape_query.transform = Transform3D(Basis.IDENTITY, Vector3(nx, ny + 0.16 + 0.45, nz))
			if not space.intersect_shape(shape_query, 1).is_empty():
				continue
			visited[key] = Vector3(nx, ny, nz)
			queue.append(visited[key])
	return visited


func _check_reach(town: TownBlockout, before: Dictionary, after: Dictionary) -> void:
	var only_before: int = before.keys().filter(func(key: Vector3i) -> bool: return not after.has(key)).size()
	var only_after: int = after.keys().filter(func(key: Vector3i) -> bool: return not before.has(key)).size()
	_expect(after.size() <= FILL_LIMIT and only_before == 0 and only_after == 0, "the player can stand on the same %d cells as on the generator's town (%d only there, %d only on the bake)" % [after.size(), only_before, only_after])
	var outside: int = 0
	for spot: Vector3 in after.values():
		var inside: bool = false
		for dx: float in [-0.6, 0.0, 0.6]:
			for dz: float in [-0.6, 0.0, 0.6]:
				inside = inside or town.is_playable(Vector3(spot.x + dx, spot.y, spot.z + dz))
		outside += 0 if inside else 1
	_expect(outside == 0, "  all of them inside the playable area (%d outside)" % outside)
	var unreachable: PackedStringArray = PackedStringArray()
	for landmark: String in POINTS_OF_INTEREST:
		var point: Vector3 = town.get_marker_position(landmark)
		if not after.values().any(func(spot: Vector3) -> bool: return Vector2(spot.x - point.x, spot.z - point.z).length() < 1.0 and absf(spot.y - point.y) < 1.2):
			unreachable.append(landmark)
	_expect(unreachable.is_empty(), "  every point of interest reached (missing: %s)" % (", ".join(unreachable) if not unreachable.is_empty() else "none"))


## Juliana's house is left out: none of the ground inside its footprint (its ground and collision), the ground all round it 25 cm out.
func _check_ground_cut(town: TownBlockout) -> void:
	var record: Dictionary = town.landmarks.get("JulianasHouse", {})
	_expect(not record.is_empty() and record.get("node") == null, "Juliana's house is left out of the town (its record kept, no node)")
	if record.is_empty():
		return
	var ground: MeshInstance3D = town.get_node("MapRoot/Terrain/Ground") as MeshInstance3D
	var body: CollisionObject3D = ground.get_node("Body") as CollisionObject3D
	var size: Vector2 = record["size"]
	var half: Vector2 = size * 0.5 - Vector2.ONE * town.omitted_ground_inset
	var frame: Transform3D = town.global_transform * Transform3D(Basis(Vector3.UP, float(record["theta"])), record["base"] as Vector3)
	var to_house: Transform3D = frame.affine_inverse() * ground.global_transform
	var arrays: Array = ground.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var inside: int = 0
	for t: int in range(0, indices.size(), 3):
		var centre: Vector3 = to_house * ((vertices[indices[t]] + vertices[indices[t + 1]] + vertices[indices[t + 2]]) / 3.0)
		if absf(centre.x) < half.x - 0.01 and absf(centre.z) < half.y - 0.01:
			inside += 1
	_expect(inside == 0, "  no triangle of the ground inside its footprint")
	var space: PhysicsDirectSpaceState3D = town.get_world_3d().direct_space_state
	var through: int = 0
	var missing: int = 0
	for gx: int in 5:
		for gz: int in 5:
			var top: Vector3 = frame * Vector3(lerpf(-half.x + 0.2, half.x - 0.2, gx / 4.0), 6.0, lerpf(-half.y + 0.2, half.y - 0.2, gz / 4.0))
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 12.0))
			through += 1 if not hit.is_empty() and hit["collider"] == body else 0
	for side: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		for along: float in [-0.35, 0.0, 0.35]:
			var across: Vector3 = Vector3(side.z, 0.0, side.x) * Vector3(size.x, 0.0, size.y) * along
			var top: Vector3 = frame * (Vector3(side.x * (size.x * 0.5 + 0.25), 4.0, side.z * (size.y * 0.5 + 0.25)) + across)
			missing += 0 if _hits_body(space, top, top + Vector3.DOWN * 10.0, body) else 1
	_expect(through == 0 and missing == 0, "  nor of its collision (%d of 25 rays down through it hit the ground), and the ground is there all round it, 25 cm out (%d of 12 rays down miss it)" % [through, missing])


## Whether the ray meets `body` anywhere along it (what it meets first, a sidewalk or a step, is looked through).
func _hits_body(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, body: CollisionObject3D) -> bool:
	var excluded: Array[RID] = []
	for i: int in 12:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
		query.exclude = excluded
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			return false
		if hit.get("collider") == body:
			return true
		excluded.append(hit["rid"] as RID)
	return false


## The story's route, as the town's smoke test walks it (on the lanes' own points): Juliana's door, the church and the cemetery, the stone
## staircase, the signal tower, the footbridge, the maintenance yard, the botequim and its Orelhao, Sophia's yard, the forest.
func _walk_route(town: TownBlockout) -> void:
	var movement: Node = player.get("movement_controller") as Node
	var route: Array = []
	var door: Vector3 = town.get_marker_position("JulianasDoor")
	var stair_top: Vector3 = town.get_marker_position("StoneStaircaseTop")
	var start_i: int = _closest(town, "RuaAlta", door)
	var stair_i: int = _closest(town, "RuaAlta", stair_top)
	var church_i: int = _closest(town, "RuaAlta", Vector3(-1.0, 0.0, -32.4))
	var travessa: PackedVector3Array = town.get_lane_points("TravessaDaIgreja")
	route.append(["along Rua Alta to the church lane", _lane(town, "RuaAlta", start_i, church_i)])
	route.append(["up the lane to the church plaza", _lane(town, "TravessaDaIgreja", 0, travessa.size() - 1)])
	route.append(["to the chapel door", [town.get_marker_position("ChurchDoor")]])
	route.append(["to the cemetery gate", [town.get_marker_position("CemeteryGate")]])
	route.append(["and back to the plaza", [town.get_marker_position("ChurchDoor")]])
	route.append(["down the church lane", _lane(town, "TravessaDaIgreja", travessa.size() - 1, 0)])
	route.append(["back along Rua Alta to the staircase", _lane(town, "RuaAlta", church_i, stair_i)])
	var stairs: PackedVector3Array = town.get_lane_points("StoneStaircase")
	@warning_ignore("integer_division")
	route.append(["down the stone staircase", [stairs[0] + Vector3(0.0, 0.0, 1.0), stairs[stairs.size() / 2], stairs[stairs.size() - 1]]])
	var bottom: Vector3 = stairs[stairs.size() - 1]
	var tower_door: Vector3 = town.get_marker_position("SignalTowerDoor")
	var bridge_foot: Vector3 = town.get_marker_position("FootbridgeNorthFoot")
	route.append(["along Rua da Estacao to the signal tower", _lane(town, "RuaDaEstacao", _closest(town, "RuaDaEstacao", bottom), _closest(town, "RuaDaEstacao", tower_door))])
	route.append(["to the tower door", [tower_door]])
	route.append(["back to the footbridge", _lane(town, "RuaDaEstacao", _closest(town, "RuaDaEstacao", tower_door), _closest(town, "RuaDaEstacao", bridge_foot))])
	var south_foot: Vector3 = town.get_marker_position("FootbridgeSouthFoot")
	route.append(["up the footbridge steps", [bridge_foot, town.get_marker_position("FootbridgeMiddle")]])
	route.append(["over the covered footbridge and down", [south_foot]])
	var shed_drive: PackedVector3Array = town.get_lane_points("ShedDrive")
	var shed_i: int = _closest(town, "RuaDaLinha", shed_drive[0])
	route.append(["along Rua da Linha to the maintenance yard", _lane(town, "RuaDaLinha", _closest(town, "RuaDaLinha", south_foot), shed_i)])
	route.append(["into the yard", _lane(town, "ShedDrive", 0, shed_drive.size() - 1)])
	route.append(["to the shed door", [town.get_marker_position("MaintenanceShed")]])
	route.append(["back out to the street", _lane(town, "ShedDrive", shed_drive.size() - 1, 0)])
	var main_street: PackedVector3Array = town.get_lane_points("RuaPrincipal")
	route.append(["back along Rua da Linha to the main street", _lane(town, "RuaDaLinha", shed_i, _closest(town, "RuaDaLinha", main_street[0]))])
	var botequim_i: int = _closest(town, "RuaPrincipal", town.get_marker_position("BotequimDoor"))
	route.append(["down the main street to the botequim", _lane(town, "RuaPrincipal", 0, botequim_i)])
	route.append(["to the Orelhao", [town.get_marker_position("OrelhaoSpot")]])
	var drive: PackedVector3Array = town.get_lane_points("SophiasDrive")
	var drive_i: int = _closest(town, "RuaPrincipal", drive[0])
	route.append(["on to Sophia's drive", _lane(town, "RuaPrincipal", botequim_i, drive_i)])
	route.append(["into Sophia's yard", _lane(town, "SophiasDrive", 0, drive.size() - 1)])
	route.append(["to Sophia's door", [town.get_marker_position("SophiasDoor")]])
	route.append(["back to the drive", [drive[drive.size() - 1]]])
	route.append(["and out to the main street", _lane(town, "SophiasDrive", drive.size() - 1, 0)])
	route.append(["down to the forest trailhead", _lane(town, "RuaPrincipal", drive_i, main_street.size() - 1)])
	var trail: PackedVector3Array = town.get_lane_points("ForestTrail")
	route.append(["into the forest", _lane(town, "ForestTrail", 0, trail.size() - 2)])

	player.global_position = town.get_marker_position("PlayerStart") + Vector3(0.0, 0.3, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var previous: Vector3 = player.global_position
	var walked: float = 0.0
	var all_reached: bool = true
	for leg: Array in route:
		for target: Vector3 in leg[1]:
			var started: bool = bool(movement.call("begin_guided_walk", target, target + Vector3(0.0, 1.5, 0.0), 3.0, 90.0))
			var reached: bool = bool(await movement.guided_walk_finished) if started else false
			var flat: float = Vector2(player.global_position.x - target.x, player.global_position.z - target.z).length()
			if not (started and reached and flat < 0.7):
				_expect(false, "walks %s on the bake (stopped %.1f m from %s, at %s)" % [leg[0], flat, target, player.global_position])
				all_reached = false
				break
			await get_tree().physics_frame
			walked += Vector2(previous.x - target.x, previous.z - target.z).length()
			previous = target
		if not all_reached:
			break
	_expect(all_reached, "the story's route walked on the bake, door to forest, with no snag (%.0f m)" % walked)


func _closest(town: TownBlockout, lane_id: String, point: Vector3) -> int:
	var points: PackedVector3Array = town.get_lane_points(lane_id)
	var best: int = 0
	for i: int in points.size():
		if Vector2(points[i].x - point.x, points[i].z - point.z).length_squared() < Vector2(points[best].x - point.x, points[best].z - point.z).length_squared():
			best = i
	return best


## The lane's points from index `from` to `to`, one every 4 (the last always).
func _lane(town: TownBlockout, lane_id: String, from: int, to: int) -> Array[Vector3]:
	var points: PackedVector3Array = town.get_lane_points(lane_id)
	var result: Array[Vector3] = []
	var direction: int = 1 if to >= from else -1
	var i: int = from
	while i != to:
		i = clampi(i + 4 * direction, mini(from, to), maxi(from, to))
		result.append(points[i])
	return result


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
		return
	test_failed = true
	push_error("FAIL - " + message)
	print("FAIL - ", message)


func _finish() -> void:
	Engine.time_scale = 1.0
	print("TOWN_PLAYABLE_BAKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


var _last_good: Vector3 = Vector3.ZERO


## A watchdog, as the town's smoke test has it: the player's position must never become NaN (a degenerate collision face would do that).
func _physics_process(_delta: float) -> void:
	if player == null:
		return
	var position: Vector3 = player.global_position
	if is_nan(position.x) or is_nan(position.y) or is_nan(position.z) or is_nan(player.velocity.length()):
		print("FAIL - the player's state became NaN at %s (last good %s)" % [position, _last_good])
		test_failed = true
		_finish()
		return
	_last_good = position
