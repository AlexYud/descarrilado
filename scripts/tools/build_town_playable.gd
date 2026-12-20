extends Node

## Bakes the playable town (`TownPlayableBaker`) and checks the bake against the generator's own town. Run it windowed (the forest's
## MultiMeshes keep their instances only with a renderer):
##   godot --path . res://scripts/tools/build_town_playable.tscn                bake, check, save (the scene and its manifest), if it changed
##   godot --path . res://scripts/tools/build_town_playable.tscn -- check       a fresh bake compared with the saved one; nothing is written
## Options: `force` (save even when the content did not change), `cell=<metres>` (the cells' size), `fine=<metres>` and `margin=<metres>`
## (the cells round the real house), `colours=0` (each flat colour keeps its own material), `out=<path>.scn` (save elsewhere: the manifest
## goes beside it as .json; for trying settings), `fast` (skip the before/after geometry sums and rays).
## Every bake comes from a fresh build of the generator (seed 1990, the level's settings): the saved scene is never edited by hand.
## Exit code 0: the bake (or the check) passed; 1: it did not (nothing is saved then).

const Baker = preload("res://scripts/tools/town_playable_baker.gd")
const Checks = preload("res://scripts/tools/town_bake_checks.gd")

var _report: Dictionary = {}
var _ok: bool = true


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	TranslationServer.set_locale("en")
	var check_only: bool = false
	var force: bool = false
	var fast: bool = false
	var cell: float = Baker.DEFAULT_CELL_SIZE
	var fine: float = Baker.DEFAULT_FINE_CELL_SIZE
	var margin: float = Baker.DEFAULT_PROTECT_MARGIN
	var colours: bool = true
	var out: String = Baker.SCENE_PATH
	for arg: String in OS.get_cmdline_user_args():
		if arg == "check":
			check_only = true
		elif arg == "force":
			force = true
		elif arg == "fast":
			fast = true
		elif arg.begins_with("cell="):
			cell = arg.substr(5).to_float()
		elif arg.begins_with("fine="):
			fine = arg.substr(5).to_float()
		elif arg.begins_with("margin="):
			margin = arg.substr(7).to_float()
		elif arg == "colours=0":
			colours = false
		elif arg.begins_with("out="):
			out = arg.substr(4)
	var manifest_path: String = out.get_basename() + ".json"
	_report["mode"] = "check" if check_only else "bake"
	_report["out"] = out

	# 1. The generator's town, as the level has it, built at once.
	var started: int = Time.get_ticks_usec()
	var town: TownBlockout = Baker.make_town()
	add_child(town)
	_report["build_ms"] = _since(started)
	for i: int in 3:
		await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	# 2. What it is, before the bake.
	started = Time.get_ticks_usec()
	var places_before: Dictionary = Checks.anchor_places(town)
	var api_before: Dictionary = Checks.api_snapshot(town)
	var sums_before: Dictionary = {} if fast else Baker.visual_sums(town, ["MapRoot/OuterTown", "MapRoot/HillForest"], colours)
	var grid_before: PackedFloat32Array = PackedFloat32Array() if fast else Checks.cast_grid(town.get_world_3d().direct_space_state, town)
	var trees_before: Dictionary = Baker.tree_parts(town, true)
	var tree_records_before: Dictionary = Baker.tree_records(town)
	var widest_before: float = Checks.widest_tree_box(town)
	var outer_before: Array[Dictionary] = Baker.outer_records(town)
	var outer_sums_before: Dictionary = {} if fast else Baker.visual_sums(town.get_node(Baker.OUTER_PATH) as Node3D, [], colours)
	_report["snapshot_before_ms"] = _since(started)

	# 3. The bake, in place.
	var baker: Baker = Baker.new()
	baker.cell_size = cell
	baker.fine_cell_size = fine
	baker.protect_margin = margin
	baker.consolidate_colours = colours
	var stats: Dictionary = baker.bake(town)
	_report["bake"] = stats
	started = Time.get_ticks_usec()
	var content: String = Baker.content_hash(town)
	_report["content_hash_ms"] = _since(started)
	_report["content_hash"] = content
	for warning: String in stats.get("warnings", []):
		print("  warning: ", warning)

	var saved: Dictionary = _read_json(manifest_path)
	var unchanged: bool = FileAccess.file_exists(out) and str(saved.get("content_hash", "")) == content
	_report["unchanged"] = unchanged
	if check_only:
		_report["saved_content_hash"] = saved.get("content_hash", "")
		_expect(unchanged, "the saved bake is the generator's town as it builds now (content %s)" % content.left(12))
		_report["sources_changed"] = _changed_sources(saved)
		_expect((_report["sources_changed"] as Array).is_empty(), "  its sources are those it was baked from")
	elif unchanged and not force:
		print("BAKE: the town has not changed since the saved bake (content %s): nothing written" % content.left(12))
	else:
		started = Time.get_ticks_usec()
		var result: Error = baker.save(town, out)
		_report["save_ms"] = _since(started)
		_expect(result == OK, "saved %s (%s)" % [out, error_string(result)])
		var manifest: Dictionary = baker.make_manifest(town, out)
		manifest["content_hash"] = content
		_write_json(manifest_path, manifest)
	_report["scene_bytes"] = FileAccess.get_file_as_bytes(out).size() if FileAccess.file_exists(out) else -1
	remove_child(town)
	town.free()
	for i: int in 2:
		await get_tree().process_frame

	# 4. The saved scene, loaded fresh (no cache) and put in the tree: the same town?
	if not FileAccess.file_exists(out):
		_finish()
		return
	started = Time.get_ticks_usec()
	var packed: PackedScene = ResourceLoader.load(out, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	_report["load_ms"] = _since(started)
	started = Time.get_ticks_usec()
	var loaded: TownBlockout = packed.instantiate() as TownBlockout
	_report["instantiate_ms"] = _since(started)
	started = Time.get_ticks_usec()
	add_child(loaded)
	_report["enter_tree_ms"] = _since(started)
	for i: int in 3:
		await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	_expect(loaded.is_built and loaded.get_node_or_null(^"MapRoot/Core") != null, "the bake loads as a built town")
	_expect(Baker.content_hash(loaded) == content, "  and is what was baked (content %s)" % content.left(12))
	_expect(loaded.find_children("*", "CSGShape3D", true, false).is_empty(), "  with no CSG left")
	var places: Dictionary = Checks.compare_places(places_before, Checks.anchor_places(loaded))
	_report["places"] = places
	_expect((places["missing"] as Array).is_empty() and (places["unexpected"] as Array).is_empty() and float(places["worst_m"]) < 0.01 and float(places["worst_degrees"]) < 0.01, "every house, lot building and landmark where it was (%d, %.5f m and %.4f degrees off at most)" % [places["compared"], places["worst_m"], places["worst_degrees"]])
	var api_problems: PackedStringArray = Checks.compare_api(api_before, Checks.api_snapshot(loaded))
	_expect(api_problems.is_empty(), "the town's API answers the same (landmarks, markers, lanes, bounds, is_playable, ground_height)%s" % ("" if api_problems.is_empty() else ": not " + ", ".join(api_problems)))
	if not fast:
		var sums_after: Dictionary = Baker.visual_sums(loaded, ["MapRoot/OuterTown", "MapRoot/HillForest"], colours)
		var problems: PackedStringArray = Baker.compare_sums(sums_before, sums_after)
		_report["geometry_problems"] = problems
		_report["geometry_largest_differences"] = Baker.largest_differences(sums_before, sums_after)
		var triangles: int = 0
		for key: String in sums_before:
			triangles += int(sums_before[key]["triangles"])
		_report["geometry_triangles"] = triangles
		_report["geometry_materials"] = sums_before.size()
		_expect(problems.is_empty(), "the same triangles, materials, normals, UVs and colours (%d triangles in %d material groups)%s" % [triangles, sums_before.size(), "" if problems.is_empty() else ": " + "; ".join(problems.slice(0, 6))])
		var grid: Dictionary = Checks.compare_grids(grid_before, Checks.cast_grid(loaded.get_world_3d().direct_space_state, loaded))
		_report["collision_grid"] = grid
		_expect(int(grid["hit_mismatches"]) == 0 and int(grid["over_1cm"]) == 0, "the same collision (%d points, 5 rays each: %d hit where the other missed, %d over 1 cm, %.5f m at most)%s" % [grid["points"], grid["hit_mismatches"], grid["over_1cm"], grid["worst_m"], "" if String(grid["first_problem"]).is_empty() else ": " + String(grid["first_problem"])])
	var trees: Dictionary = Checks.compare_trees(trees_before, Baker.tree_parts(loaded))
	_report["trees"] = trees
	_expect((trees["problems"] as Array).is_empty() and int(trees["parts"]) > 0, "the trees where they were, as the bake keeps them (%d parts in %d MultiMeshes, %d instances, their settings the same): %d triangles drawn (%d by the primitives), none of no area, each mesh its primitive less what is never seen%s" % [trees["parts"], trees["nodes"], trees["instances"], trees["triangles"], trees["source_triangles"], "" if (trees["problems"] as Array).is_empty() else ": " + "; ".join((trees["problems"] as PackedStringArray).slice(0, 6))])
	var forest: Dictionary = Checks.compare_forest(tree_records_before, loaded, loaded.playable_bounds)
	_report["forest"] = forest
	var forest_problems: PackedStringArray = forest["problems"]
	_expect(forest_problems.is_empty() and int(forest["multimeshes"]) > 0, "the forest in %d cells (%d near, %d far), %d MultiMeshes: each of the %d instances it keeps once, in the cell of its mesh's middle, in its part's order, and the %d it leaves out (the far band's trunks but the araucarias': %s) in none (%d within 1 m of the near band's edge, %d within 1 m of a cell's edge)%s" % [forest["cells"], forest["near_cells"], forest["far_cells"], forest["multimeshes"], forest["instances"], forest["left_out_instances"], JSON.stringify(forest["left_out"]), forest["at_band_edge"], forest["at_cell_edge"], "" if forest_problems.is_empty() else ": " + "; ".join(forest_problems.slice(0, 6))])
	_expect(float(forest["farthest_kept_m"]) < Baker.FOREST_NEAR_DISTANCE and float(forest["nearest_left_out_m"]) >= Baker.FOREST_NEAR_DISTANCE, "  the trunks the far band goes without (%s) kept up to %.4f m from the playable bounds, left out from %.4f m on (the band's edge: %.0f m)" % [", ".join(Baker.FAR_BAND_OMITTED_PARTS), forest["farthest_kept_m"], forest["nearest_left_out_m"], Baker.FOREST_NEAR_DISTANCE])
	var kept_whole: PackedStringArray = PackedStringArray()
	var all_whole: bool = true
	for part: String in tree_records_before:
		if Baker.FAR_BAND_OMITTED_PARTS.has(part):
			continue
		var kept_count: int = int((forest["kept"] as Dictionary).get(part, 0))
		var generated: int = (tree_records_before[part]["records"] as PackedStringArray).size()
		all_whole = all_whole and kept_count == generated
		kept_whole.append("%s %d/%d" % [part, kept_count, generated])
	_expect(all_whole, "  kept whole at every distance: %s" % ", ".join(kept_whole))
	_expect(float(forest["box_slack_m"]) <= 0.001 and float(forest["largest_box_m"]) < widest_before, "  each MultiMesh's box its trees' (%.5f m off at most), %.0f m across at the widest (a whole part's: %.0f m)" % [forest["box_slack_m"], forest["largest_box_m"], widest_before])
	started = Time.get_ticks_usec()
	var outer: Dictionary = Checks.compare_outer(outer_before, loaded)
	_report["outer_check_ms"] = _since(started)
	_report["outer"] = outer
	var outer_problems: PackedStringArray = outer["problems"]
	_expect(outer_problems.is_empty() and int(outer["chunks"]) > 0, "the outer town in %d groups, %d meshes: each of its %d triangles once, byte for byte, in the cell of its middle (%d within 1 m of a cell's edge), in its order, with its group's settings; %d vertices (the generator's meshes: %d), none unused%s" % [outer["groups"], outer["chunks"], outer["triangles"], outer["at_cell_edge"], outer["vertices"], outer["source_vertices"], "" if outer_problems.is_empty() else ": " + "; ".join(outer_problems.slice(0, 6))])
	_expect(float(outer["box_slack_m"]) <= 0.0001, "  each mesh's box its vertices' (%.5f m off at most), %.0f m across at the widest" % [outer["box_slack_m"], outer["largest_box_m"]])
	if not fast:
		var outer_sum_problems: PackedStringArray = Baker.compare_sums(outer_sums_before, Baker.visual_sums(loaded.get_node(Baker.OUTER_PATH) as Node3D, [], colours))
		_expect(outer_sum_problems.is_empty(), "  the same triangles, materials, shadows, normals, UVs and colours as the generator's outer town (%d material groups)%s" % [outer_sums_before.size(), "" if outer_sum_problems.is_empty() else ": " + "; ".join(outer_sum_problems.slice(0, 6))])
	_report["stairs_bodies"] = loaded.find_children("SlopeCollision", "StaticBody3D", true, false).filter(func(body: Node) -> bool: return body.is_in_group(&"stairs")).size()
	_expect(int(_report["stairs_bodies"]) > 0, "the stairs keep their group (%d slope bodies in `stairs`)" % _report["stairs_bodies"])
	remove_child(loaded)
	loaded.free()
	_finish()


func _changed_sources(saved: Dictionary) -> Array:
	var changed: Array = []
	var sources: Dictionary = saved.get("sources", {})
	for source: String in Baker.SOURCES:
		if str(sources.get(source, "")) != FileAccess.get_sha256(source):
			changed.append(source)
	return changed


func _expect(condition: bool, message: String) -> void:
	print("%s %s" % ["  ok  " if condition else "  FAIL", message])
	if not condition:
		_ok = false


func _since(started: int) -> float:
	return snappedf((Time.get_ticks_usec() - started) / 1000.0, 0.1)


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _write_json(path: String, data: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t", false) + "\n")
	file.close()


func _finish() -> void:
	var summary: Dictionary = _report.duplicate()
	if summary.has("bake"):
		var stats: Dictionary = (summary["bake"] as Dictionary).duplicate()
		stats.erase("warnings")
		summary["bake"] = stats
	print("BAKE REPORT ", JSON.stringify(summary))
	print("BAKE %s" % ("PASSED" if _ok else "FAILED"))
	get_tree().quit(0 if _ok else 1)
