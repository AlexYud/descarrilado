extends RefCounted
class_name TownPlayableBaker

## The static bake of the playable town (`SCENE_PATH`): the town of `chapter_01_town.tscn` exactly as its generator builds it (`make_town`:
## `TownBlockout`, seed 1990, its scenery, no night environment or lamps, Juliana's house left out and its footprint cut out of the ground),
## with the work the level used to do at run time already done. The generator stays the only source: every bake is made from a fresh build
## (`build_town_playable.tscn`) and is never edited by hand.
##
## What `bake` does to the built town (in place; it is then packed as it stands):
##   - Every CSG solid becomes plain triangles (its own mesh: the same normals and UVs) and its collision the same faces (a trimesh, one-sided,
##     as the engine made it). No CSG is left, so nothing is computed when the scene loads.
##   - The core's meshes and those triangles are merged by cell (`cell_size`: squares of the town's plan) and by material: one mesh per cell
##     with one surface per material, and a second mesh for what casts no shadow. A house, a tree, the booth, a railway car, the bell tower is
##     never split: its whole lot goes to the cell it stands in. The long pieces (the lanes' cobbles, sidewalks and weeds, the walls, the
##     ballast, the rails, the steps) are cut into street segments by cell, triangle by triangle. Positions, normals, UVs, colours and the
##     material resources are the source's own; only how they are grouped into draw calls changes.
##   - The collision: every piece keeps its own shape (the same faces, the same side setting), moved into one static body per cell.
##   - Kept as they are, by their own nodes: the overhead wires, the sleepers, the core's ground (`Terrain/Ground`: its cut and its trimesh,
##     whole), the invisible border (`MapBoundary`), the outer town's landmark markers, the stairs' slope bodies (their `stairs` group made
##     persistent, or the packed scene would drop it) and the markers.
##   - The outer town's meshes (`OUTER_PATH`: its ground, serra, skirt, river, railway, roads, poles, landmarks, houses, fences, farm trees and
##     lit windows; seen only, no collision) are cut into cells (`_partition_outer`): grouped by what draws them (`outer_groups`: the
##     material, every setting, the frame), each group's triangles go to the cell their middle stands in (`outer_cell_of`: 256 m squares, the
##     Serra's 825 m), one mesh per group and cell. Every triangle is kept once, in its order, its vertices copied byte for byte from the
##     renderer's surface (`cut_outer`): only how they are grouped into draw calls changes.
##   - The forest (the outer town's trees, the eucalyptus and the hill trees: one MultiMesh per part) is split into cells (`FOREST_PATH`,
##     `_partition_forest`), so that each MultiMesh's box is a cell's and culling leaves out the cells out of view. Each cell keeps its parts'
##     meshes, materials and settings and its instances as they were, in their order. The far band keeps its crowns and the araucarias'
##     trunks; its other trunks are left out (`FAR_BAND_OMITTED_PARTS`, `keeps_instance`), each instance judged by where its own mesh's
##     middle stands, never by its cell. The parts are as the generator makes them: its primitives less the triangles that are never seen
##     (`TownBlockout.lean_tree_mesh`, each mesh with its primitive as its `source_primitive`; `tree_parts`).
##   - Anchors: every house and each lot's building keep an empty node at their old path, with their transform and metadata.
##   - `TownBlockout.baked_data`: what the town's API reads (`TownBlockout.make_baked_data`).
## `save` packs it with resource ids given in a fixed order (an unchanged town saves the same file byte for byte) and `make_manifest`
## describes it (`MANIFEST_PATH`: the sources' hashes, the counts, the houses, the landmarks, the geometry's sums, the tree parts, the
## forest's cells and what the far band left out, the outer town's groups and cells).

const SCENE_PATH: String = "res://scenes/environment/town_playable.scn"
const MANIFEST_PATH: String = "res://scenes/environment/town_playable.json"
const FORMAT_VERSION: int = 1
## The cells' size (metres) and where they start: the corner of the core's terrain.
const DEFAULT_CELL_SIZE: float = 32.0
## Around a protected box (the real house the level puts where the town leaves its own out): cells this size wherever a cell comes within
## the margin of it, and how far below and above the house's base the box reaches.
const DEFAULT_FINE_CELL_SIZE: float = 8.0
const DEFAULT_PROTECT_MARGIN: float = 6.0
const PROTECTED_HEIGHT: Vector2 = Vector2(-2.0, 14.0)
const CELL_ORIGIN: Vector2 = Vector2(TownBlockout.TERRAIN_X0, TownBlockout.TERRAIN_Z0)
## Children of `MapRoot` kept whole, as their own nodes.
const KEPT_ROOTS: PackedStringArray = ["OuterTown", "HillForest", "Wires", "Markers", "MapBoundary", "Terrain"]
## Where the generator puts the tree parts (paths from the town): the outer town's forest and eucalyptus, the hill trees.
const TREE_SOURCE_ROOTS: PackedStringArray = ["MapRoot/OuterTown", "MapRoot/HillForest"]
## The bake's forest (`_partition_forest`): one node per cell, named for it (`forest_cell_name`), holding one MultiMesh per tree part with
## instances there, named for the part.
const FOREST_PATH: String = "MapRoot/Forest"
## Where `tree_parts` looks for the tree parts: where the generator puts them, and the bake's cells of them.
const TREE_ROOTS: PackedStringArray = ["MapRoot/OuterTown", "MapRoot/HillForest", "MapRoot/Forest"]
## The forest's cells (`forest_cell_of`), counted from `CELL_ORIGIN`: squares this size (metres) for what stands under `FOREST_NEAR_DISTANCE`
## from the playable bounds (`playable_distance`; the level's camera never leaves them), and this size further out.
const FOREST_NEAR_CELL: float = 256.0
const FOREST_FAR_CELL: float = 512.0
const FOREST_NEAR_DISTANCE: float = 150.0
## The tree parts the far band goes without (`keeps_instance`): the trunks, but for the araucarias'. From `FOREST_NEAR_DISTANCE` on, the
## crowns are baked and, of the trunks, only the araucarias': their tall bare trunks hold their crowns up on the skyline, where they show.
const FAR_BAND_OMITTED_PARTS: PackedStringArray = ["ForestTrunks", "EucalyptusTrunks", "HillTrunks"]
## The outer town (`_partition_outer`): its meshes (the root's own children) are cut into cells, one node per group of them (`outer_groups`)
## holding one mesh per cell (`outer_cell_name`). Its cells (`outer_cell_of`): squares this size counted from `CELL_ORIGIN`, as the forest's.
const OUTER_PATH: String = "MapRoot/OuterTown"
const OUTER_CELL: float = 256.0
## The Serra (`TownScenery._build_horizon`: the hills round the map, 3300 m across, `REACH` 1650 m from the middle) is cut into squares of
## its own size, counted from its own corner so that every one is whole: counted from `CELL_ORIGIN` its outer row and column would be
## 70-90 m strips, nine more draws for 3% of its triangles.
const SERRA_NAME: String = "Serra"
const SERRA_CELL: float = 825.0
const SERRA_CELL_ORIGIN: Vector2 = Vector2(-1650.0, -1650.0)
## A group's node's name when it gathers several of the outer town's meshes (a mesh drawn by a group of its own gives it its name).
const OUTER_MERGED_NAME: String = "Scenery"
## A mesh node's stored properties its chunks do not share with it (`outer_settings`): its name, its mesh, its place (`frame` stands in).
const OUTER_OWN_PROPERTIES: PackedStringArray = ["name", "mesh", "transform", "unique_name_in_owner"]
## A mesh's stored properties that are not settings (`outer_settings`): its surfaces, its name and path.
const MESH_OWN_PROPERTIES: PackedStringArray = ["_surfaces", "resource_name", "resource_path", "resource_local_to_scene", "resource_scene_unique_id", "script"]
## A tree part's stored settings that its cells do not share with it (`part_settings`): the node's name and place, its MultiMesh's instances.
const PART_OWN_PROPERTIES: PackedStringArray = ["name", "transform", "multimesh", "unique_name_in_owner", "buffer", "instance_count", "resource_local_to_scene", "resource_name", "resource_scene_unique_id"]
## The scripts the town is made by. Their hashes go into the manifest: a test tells from them when the bake is older than its source.
const SOURCES: PackedStringArray = [
	"res://scripts/environment/town_blockout.gd",
	"res://scripts/environment/town_scenery.gd",
	"res://scripts/environment/town_lane.gd",
	"res://scripts/environment/town_mesh_builder.gd",
	"res://scripts/environment/junction_props.gd",
	"res://scripts/environment/house_props.gd",
	"res://scripts/tools/town_playable_baker.gd",
]
## The level's own town (what the bake replaces in `chapter_01_town.tscn`).
const SEED: int = 1990
const OMITTED_LANDMARKS: PackedStringArray = ["JulianasHouse"]

## The triangles of one cell that share a material and a set of render settings: one surface.
class Batch:
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()
	var has_uv: bool = false
	var has_color: bool = false
	var material: Material = null


## The triangles of one group of the outer town's meshes in one cell (`cut_outer`): the renderer's bytes of their vertices, in the order they
## are first used, and the triangles' corners in their order.
class OuterChunk:
	## The first member's surface as the renderer has it (format, primitive): what the chunk's surface is made from.
	var template: Dictionary = {}
	var positions: PackedByteArray = PackedByteArray()
	var normals: PackedByteArray = PackedByteArray()
	var attributes: PackedByteArray = PackedByteArray()
	var indices: PackedInt32Array = PackedInt32Array()
	var vertex_count: int = 0
	var triangles: int = 0
	var box: AABB = AABB()
	# A member's vertex -> the chunk's (-1: not yet), for the member being cut.
	var remap: PackedInt32Array = PackedInt32Array()
	var member: int = -1


var cell_size: float = DEFAULT_CELL_SIZE
## Cells this size where a cell comes within `protect_margin` of a protected box. The level's camera stands inside the real house, and a
## merged mesh whose bounding box holds the camera is never occluded: no merged mesh may reach round the house.
var fine_cell_size: float = DEFAULT_FINE_CELL_SIZE
var protect_margin: float = DEFAULT_PROTECT_MARGIN
## Flat-coloured materials that differ in nothing but their colour are drawn by one material with the colour in the vertices (`colour_family`).
var consolidate_colours: bool = true
## What the last `bake` did (counts, triangles, timings).
var stats: Dictionary = {}

# cell (Vector3i: x, z, size) -> settings key (String) -> material id (int) -> Batch.
var _visual: Dictionary = {}
# settings key -> the render settings (a Dictionary of GeometryInstance3D properties).
var _settings: Dictionary = {}
# cell (Vector3i) -> Array of {name, shape, xform, layer, mask, priority}.
var _shapes: Dictionary = {}
# The protected boxes (town frame), and which coarse cells (Vector2i) are cut into fine ones.
var _protected: Array[AABB] = []
var _split: Dictionary = {}
# material id -> the material that draws it (itself, or its colour family's); family -> that family's material.
var _drawn_by: Dictionary = {}
var _families: Dictionary = {}
var _leaves: Array[Node] = []
var _anchors: Dictionary = {}
var _warnings: PackedStringArray = PackedStringArray()


## The town as the level had it (its `Town` node before the bake took its place). It builds when it enters the tree; `bake` wants it built.
static func make_town() -> TownBlockout:
	var town: TownBlockout = TownBlockout.new()
	town.name = "Town"
	town.seed_value = SEED
	town.build_environment = false
	town.build_street_lamps = false
	town.build_scenery = true
	town.omitted_landmarks = OMITTED_LANDMARKS
	return town


## The cell of a point of the town's plan: (x, z, size in metres), counted from `CELL_ORIGIN` in cells of that size.
func cell_of(point: Vector3) -> Vector3i:
	var coarse: Vector2i = Vector2i(floori((point.x - CELL_ORIGIN.x) / cell_size), floori((point.z - CELL_ORIGIN.y) / cell_size))
	if not _is_split(coarse):
		return Vector3i(coarse.x, coarse.y, roundi(cell_size))
	return Vector3i(floori((point.x - CELL_ORIGIN.x) / fine_cell_size), floori((point.z - CELL_ORIGIN.y) / fine_cell_size), roundi(fine_cell_size))


func _is_split(coarse: Vector2i) -> bool:
	if not _split.has(coarse):
		var rect: Rect2 = Rect2(CELL_ORIGIN + Vector2(coarse) * cell_size, Vector2.ONE * cell_size).grow(protect_margin)
		_split[coarse] = _protected.any(func(box: AABB) -> bool: return rect.intersects(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)))
	return _split[coarse]


## The box a landmark's house stands in (town frame): its footprint turned by its yaw, from `PROTECTED_HEIGHT.x` below its base to `.y` above.
static func footprint_box(record: Dictionary) -> AABB:
	var base: Vector3 = record["base"]
	var half: Vector2 = (record["size"] as Vector2) * 0.5
	var turn: Basis = Basis(Vector3.UP, float(record["theta"]))
	var box: AABB = AABB(base + Vector3(0.0, PROTECTED_HEIGHT.x, 0.0), Vector3.ZERO)
	for corner: Vector3 in [Vector3(-half.x, 0.0, -half.y), Vector3(half.x, 0.0, -half.y), Vector3(half.x, 0.0, half.y), Vector3(-half.x, 0.0, half.y)]:
		box = box.expand(base + turn * corner + Vector3(0.0, PROTECTED_HEIGHT.x, 0.0))
		box = box.expand(base + turn * corner + Vector3(0.0, PROTECTED_HEIGHT.y, 0.0))
	return box


func _cell_name(cell: Vector3i) -> String:
	var corner: Vector2 = CELL_ORIGIN + Vector2(cell.x, cell.y) * float(cell.z)
	return "Cell_%d_%d_%d" % [roundi(corner.x), roundi(corner.y), cell.z]


## Turns the built `town` (in the tree, its CSG shapes up to date: a frame or two after `built`) into its static bake, in place. Returns `stats`.
func bake(town: TownBlockout) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	stats = {"cell_size": cell_size, "fine_cell_size": fine_cell_size, "protect_margin": protect_margin, "consolidate_colours": consolidate_colours}
	_visual.clear()
	_settings.clear()
	_shapes.clear()
	_leaves.clear()
	_anchors.clear()
	_warnings.clear()
	_split.clear()
	_drawn_by.clear()
	_families.clear()
	_protected.clear()
	for landmark: String in town.omitted_landmarks:
		var record: Dictionary = town.landmarks.get(landmark, {})
		if not record.is_empty():
			_protected.append(footprint_box(record))
	stats["protected"] = _protected.map(func(box: AABB) -> Array: return [_round3(box.position), _round3(box.end)])
	var map_root: Node3D = town.get_node("MapRoot") as Node3D
	var to_town: Transform3D = town.global_transform.affine_inverse()
	stats["nodes_before"] = town.find_children("*", "", true, false).size() + 1

	_find_anchors(map_root, town)
	_collect(map_root, map_root)
	var source_triangles: int = 0
	var csg_count: int = 0
	for leaf: Node in _leaves:
		source_triangles += _take_leaf(leaf as GeometryInstance3D, to_town)
		csg_count += 1 if leaf is CSGShape3D else 0
	stats["leaves"] = _leaves.size()
	stats["csg_converted"] = csg_count
	stats["source_triangles"] = source_triangles

	# The sources go; the groups they leave empty go with them (anchors and kept nodes stay).
	for leaf: Node in _leaves:
		leaf.get_parent().remove_child(leaf)
		leaf.free()
	_leaves.clear()
	_prune(map_root, map_root)

	var core: Node3D = Node3D.new()
	core.name = "Core"
	map_root.add_child(core)
	var cells: Array = _visual.keys()
	for cell: Vector3i in _shapes:
		if not cells.has(cell):
			cells.append(cell)
	cells.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.z > b.z or (a.z == b.z and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	var surfaces: int = 0
	var merged_triangles: int = 0
	var shape_count: int = 0
	for cell: Vector3i in cells:
		var holder: Node3D = Node3D.new()
		holder.name = _cell_name(cell)
		core.add_child(holder)
		var groups: Dictionary = _visual.get(cell, {})
		for settings_key: String in groups:
			var instance: MeshInstance3D = _make_instance(groups[settings_key], _settings[settings_key])
			instance.name = "Mesh" if bool(_settings[settings_key]["shadow"]) else "MeshNoShadow"
			holder.add_child(instance, true)
			surfaces += instance.mesh.get_surface_count()
			for s: int in instance.mesh.get_surface_count():
				merged_triangles += int((instance.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3.0)
		shape_count += _make_body(holder, _shapes.get(cell, []))

	# The forest, from its parts' MultiMeshes into its cells.
	stats["forest"] = _partition_forest(town, map_root)
	# The outer town's meshes, cut into cells.
	stats["outer"] = _partition_outer(town)

	stats["cells"] = cells.size()
	stats["fine_cells"] = cells.filter(func(cell: Vector3i) -> bool: return cell.z != roundi(cell_size)).size()
	stats["colour_families"] = _families.size()
	stats["colour_materials_merged"] = _drawn_by.keys().filter(func(id: int) -> bool: return _drawn_by[id] != instance_from_id(id)).size()
	stats["surfaces"] = surfaces
	stats["merged_triangles"] = merged_triangles
	stats["collision_shapes"] = shape_count

	# What the level set on its town, and what the town's API reads.
	town.build_over_frames = true
	town.baked_data = town.make_baked_data()
	town.baked_data["format"] = FORMAT_VERSION
	town.baked_data["cell_size"] = cell_size
	town.baked_data["fine_cell_size"] = fine_cell_size
	town.baked_data["consolidate_colours"] = consolidate_colours
	_make_groups_persistent(town)
	_own(town, town)
	stats["nodes_after"] = town.find_children("*", "", true, false).size() + 1
	stats["anchors"] = _anchors.size()
	stats["bake_ms"] = (Time.get_ticks_usec() - started) / 1000.0
	if source_triangles != merged_triangles:
		_warnings.append("triangles: %d in, %d out" % [source_triangles, merged_triangles])
	stats["warnings"] = _warnings.duplicate()
	return stats


## Packs `town` (baked) and saves it at `path`. Every built-in resource gets its id in a fixed order first, so an unchanged town is the same
## file byte for byte (only a change to the town makes a new version of it). `compress`: the binary file compressed (zstd).
func save(town: TownBlockout, path: String, compress: bool = true) -> Error:
	assign_stable_ids(town)
	var packed: PackedScene = PackedScene.new()
	var result: Error = packed.pack(town)
	if result != OK:
		return result

	return ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS if compress else 0)


## What describes a bake (saved as `MANIFEST_PATH`): the format, the generator's settings, the sources' hashes, the counts, every anchor's
## place (houses and lot buildings: x, y, z, yaw in degrees), the landmarks, the visual geometry's sums (`visual_sums`) per material and the
## tree parts (`tree_parts`: their instances and triangles), the forest's cells (`forest_layout`), by part, the instances the far band
## left out (`forest_left_out`: `_partition_forest`), the outer town's cells (`outer_layout`) and which of its meshes each group gathers
## (`outer_groups`: `_partition_outer`).
func make_manifest(town: TownBlockout, scene_path: String) -> Dictionary:
	var sources: Dictionary = {}
	for source: String in SOURCES:
		sources[source] = FileAccess.get_sha256(source)

	var anchors: Dictionary = {}
	for node: Node in town.find_children("*", "Node3D", true, false):
		if node.has_meta(&"baked_anchor"):
			var xform: Transform3D = town.global_transform.affine_inverse() * (node as Node3D).global_transform
			anchors[str(town.get_path_to(node))] = [snappedf(xform.origin.x, 0.0001), snappedf(xform.origin.y, 0.0001), snappedf(xform.origin.z, 0.0001), snappedf(rad_to_deg(xform.basis.get_euler().y), 0.0001)]

	var kept_landmarks: Dictionary = {}
	for landmark: String in town.landmarks:
		var record: Dictionary = town.landmarks[landmark]
		kept_landmarks[landmark] = {"base": _round3(record["base"]), "door": _round3(record["door"]), "theta_degrees": snappedf(rad_to_deg(float(record["theta"])), 0.0001), "size": [(record["size"] as Vector2).x, (record["size"] as Vector2).y]}

	return {
		"format": FORMAT_VERSION,
		"scene": scene_path,
		"scene_bytes": FileAccess.get_file_as_bytes(scene_path).size() if FileAccess.file_exists(scene_path) else -1,
		"scene_sha256": FileAccess.get_sha256(scene_path) if FileAccess.file_exists(scene_path) else "",
		"godot": str(Engine.get_version_info()["string"]),
		"generator": {"seed": town.seed_value, "build_scenery": town.build_scenery, "build_environment": town.build_environment, "build_street_lamps": town.build_street_lamps, "omitted_landmarks": Array(town.omitted_landmarks), "omitted_ground_inset": town.omitted_ground_inset},
		"cell_size": cell_size,
		"fine_cell_size": fine_cell_size,
		"protect_margin": protect_margin,
		"protected": stats.get("protected", []),
		"consolidate_colours": consolidate_colours,
		"colour_families": stats.get("colour_families", 0),
		"sources": sources,
		"counts": {"nodes": stats.get("nodes_after", 0), "nodes_before": stats.get("nodes_before", 0), "cells": stats.get("cells", 0), "surfaces": stats.get("surfaces", 0), "collision_shapes": stats.get("collision_shapes", 0), "csg_converted": stats.get("csg_converted", 0), "merged_triangles": stats.get("merged_triangles", 0), "anchors": anchors.size()},
		"anchors": anchors,
		"landmarks": kept_landmarks,
		"visual_sums": visual_sums(town, ["MapRoot/OuterTown", "MapRoot/HillForest"], consolidate_colours),
		"trees": tree_parts(town),
		"forest": forest_layout(town),
		"forest_left_out": (stats.get("forest", {}) as Dictionary).get("left_out", {}),
		"outer": outer_layout(town),
		"outer_groups": (stats.get("outer", {}) as Dictionary).get("groups", {}),
	}


# ============================================================
# WHAT IS KEPT, WHAT IS MERGED
# ============================================================

## The houses (`<zone>/Houses/<lane side>/House##`), every lot's buildings (`*Lot/*`) and the landmarks' nodes keep an empty node at their path.
func _find_anchors(map_root: Node3D, town: TownBlockout) -> void:
	for node: Node in map_root.find_children("*", "Node3D", true, false):
		if String(node.name).ends_with("Lot"):
			for child: Node in node.get_children():
				_anchors[child] = true
		elif node.name == &"Houses":
			for side: Node in node.get_children():
				if String(side.name).ends_with("Lot"):
					continue
				for house: Node in side.get_children():
					_anchors[house] = true

	for landmark: String in town.landmarks:
		var node: Node = town.landmarks[landmark].get("node") as Node
		if node != null and is_instance_valid(node) and map_root.is_ancestor_of(node):
			_anchors[node] = true

	for anchor: Node in _anchors:
		anchor.set_meta(&"baked_anchor", true)


## Every CSG solid and mesh of the core is a leaf to merge; MultiMeshes, the stairs' slope bodies and the kept roots stay as they are.
func _collect(node: Node, map_root: Node3D) -> void:
	for child: Node in node.get_children():
		if node == map_root and KEPT_ROOTS.has(String(child.name)):
			continue

		if child is CSGShape3D:
			if (child as CSGShape3D).is_root_shape():
				_leaves.append(child)
			continue

		if child is MeshInstance3D:
			_leaves.append(child)
			for part: Node in child.get_children():
				if not (part is StaticBody3D and part.name == &"Body"):
					_warnings.append("%s: a child that is not its body (%s), dropped with it" % [map_root.get_path_to(child), part.name])
			continue

		if child is MultiMeshInstance3D:
			continue

		if child is StaticBody3D:
			if not child.is_in_group(&"stairs"):
				_warnings.append("%s: a body of its own, kept as it is" % map_root.get_path_to(child))
			continue

		if child.get_class() == "Node3D":
			_collect(child, map_root)
			continue

		_warnings.append("%s: a %s, kept as it is" % [map_root.get_path_to(child), child.get_class()])


## One leaf (a mesh or a CSG solid): its triangles into the cells' batches, its collision into the cells' bodies. Returns its triangles.
func _take_leaf(leaf: GeometryInstance3D, to_town: Transform3D) -> int:
	var xform: Transform3D = to_town * leaf.global_transform
	var mesh: Mesh = null
	var materials: Array[Material] = []
	if leaf is CSGShape3D:
		var csg: CSGShape3D = leaf as CSGShape3D
		mesh = csg.bake_static_mesh()
		if mesh == null:
			_warnings.append("%s: a CSG shape with no mesh" % leaf.name)
			return 0
		for s: int in mesh.get_surface_count():
			var material: Material = csg.material_override
			if material == null:
				material = mesh.surface_get_material(s)
			if material == null:
				material = csg.get("material") as Material
			materials.append(material)
	else:
		var instance: MeshInstance3D = leaf as MeshInstance3D
		mesh = instance.mesh
		if mesh == null:
			return 0
		for s: int in mesh.get_surface_count():
			materials.append(instance.get_active_material(s))

	# A whole object (a house, a tree, the booth, a car) goes to the cell it stands in; a short piece to its own; a long one is cut by cell.
	var compound: Node3D = _compound_of(leaf)
	var whole: Variant = null
	if compound != null:
		whole = cell_of(to_town * compound.global_position)
	else:
		var box: AABB = xform * mesh.get_aabb()
		if maxf(box.size.x, box.size.z) <= cell_size * 0.5:
			whole = cell_of(box.get_center())

	var triangles: int = 0
	if leaf.material_overlay != null:
		_warnings.append("%s: a material overlay, not kept" % leaf.name)
	if leaf.is_visible_in_tree():
		triangles = _take_mesh(mesh, materials, xform, _settings_key(leaf), whole)
	else:
		# Hidden: drawn by neither town; its collision (a CSG solid's) stays.
		stats["hidden_leaves"] = int(stats.get("hidden_leaves", 0)) + 1

	# The collision: the same shapes, into the body of the cell the piece's middle is in.
	var body_cell: Vector3i = whole if whole != null else cell_of((xform * mesh.get_aabb()).get_center())
	if leaf is CSGShape3D:
		var csg: CSGShape3D = leaf as CSGShape3D
		if csg.use_collision:
			var baked: ConcavePolygonShape3D = csg.bake_collision_shape()
			var faces: PackedVector3Array = baked.get_faces() if baked != null else PackedVector3Array()
			if faces.is_empty():
				_warnings.append("%s: a solid CSG shape with no collision faces" % leaf.name)
			else:
				var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
				shape.backface_collision = baked.backface_collision
				shape.set_faces(_transform_faces(faces, xform))
				_add_shape(body_cell, _shape_name(leaf), shape, Transform3D.IDENTITY, csg.collision_layer, csg.collision_mask, csg.collision_priority)
	else:
		var body: StaticBody3D = leaf.get_node_or_null(^"Body") as StaticBody3D
		if body != null:
			_check_body(body)
			for part: Node in body.get_children():
				var holder: CollisionShape3D = part as CollisionShape3D
				if holder == null or holder.shape == null or holder.disabled:
					continue
				var shape_xform: Transform3D = to_town * holder.global_transform
				var shape: Shape3D = holder.shape
				if shape is ConcavePolygonShape3D and not shape_xform.is_equal_approx(Transform3D.IDENTITY):
					var moved: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
					moved.backface_collision = (shape as ConcavePolygonShape3D).backface_collision
					moved.set_faces(_transform_faces((shape as ConcavePolygonShape3D).get_faces(), shape_xform))
					shape = moved
					shape_xform = Transform3D.IDENTITY
				_add_shape(body_cell, _shape_name(leaf), shape, shape_xform, body.collision_layer, body.collision_mask, body.collision_priority)

	return triangles


## The outermost node above `leaf` (below `MapRoot`) placed by a transform of its own: a house, a tree, the booth, a car, the bell tower.
func _compound_of(leaf: Node) -> Node3D:
	var found: Node3D = null
	var current: Node = leaf.get_parent()
	while current != null and current.name != &"MapRoot":
		if current is Node3D and not (current as Node3D).transform.is_equal_approx(Transform3D.IDENTITY):
			found = current as Node3D
		current = current.get_parent()
	return found


## The triangles of `mesh` (placed by `xform`, in the town's frame) into the batches: all into `whole`'s cell, or each into the cell of its
## middle when `whole` is null. Vertices are shared again within each batch, as they were in the source.
func _take_mesh(mesh: Mesh, materials: Array[Material], xform: Transform3D, settings_key: String, whole: Variant) -> int:
	var normal_basis: Basis = xform.basis.inverse().transposed()
	var flip: bool = xform.basis.determinant() < 0.0
	var triangles: int = 0
	for s: int in mesh.get_surface_count():
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			_warnings.append("a surface that is not triangles, left out")
			continue

		var arrays: Array = mesh.surface_get_arrays(s)
		var source_vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var source_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var source_uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var source_colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var source_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if source_indices.is_empty():
			source_indices.resize(source_vertices.size())
			for i: int in source_vertices.size():
				source_indices[i] = i
		if source_normals.size() != source_vertices.size():
			_warnings.append("a surface without normals (they are made flat)")

		var placed: PackedVector3Array = PackedVector3Array()
		placed.resize(source_vertices.size())
		for i: int in source_vertices.size():
			placed[i] = xform * source_vertices[i]
		var turned: PackedVector3Array = PackedVector3Array()
		turned.resize(source_vertices.size())
		for i: int in source_normals.size():
			turned[i] = (normal_basis * source_normals[i]).normalized()

		var source_material: Material = materials[s] if s < materials.size() else null
		var material: Material = _material_for(source_material)
		# A flat colour drawn by its family's material: the colour goes into every vertex instead.
		var colour: Variant = stored_colour((source_material as StandardMaterial3D).albedo_color) if material != source_material else null
		# Per batch: source vertex -> its index in the batch.
		var remaps: Dictionary = {}
		for t: int in range(0, source_indices.size() - 2, 3):
			var a: int = source_indices[t]
			var b: int = source_indices[t + 1]
			var c: int = source_indices[t + 2]
			var cell: Vector3i = whole if whole != null else cell_of((placed[a] + placed[b] + placed[c]) / 3.0)
			var batch: Batch = _batch(cell, settings_key, material)
			if not remaps.has(batch):
				remaps[batch] = {}
			var remap: Dictionary = remaps[batch]
			var corners: PackedInt32Array = PackedInt32Array([a, c, b]) if flip else PackedInt32Array([a, b, c])
			if source_normals.size() != source_vertices.size():
				var flat: Vector3 = (placed[c] - placed[a]).cross(placed[b] - placed[a]).normalized()
				for k: int in corners:
					turned[k] = flat
			for k: int in corners:
				if not remap.has(k):
					remap[k] = batch.vertices.size()
					batch.vertices.append(placed[k])
					batch.normals.append(turned[k])
					if k < source_uvs.size():
						batch.uvs.append(source_uvs[k])
						batch.has_uv = true
					else:
						batch.uvs.append(Vector2.ZERO)
					if colour != null:
						batch.colors.append(colour)
						batch.has_color = true
					elif k < source_colors.size():
						batch.colors.append(source_colors[k])
						batch.has_color = true
					else:
						batch.colors.append(Color.WHITE)
				batch.indices.append(int(remap[k]))
			triangles += 1

	return triangles


## The material a source material is drawn by in the bake: itself, or (`consolidate_colours`) its colour family's.
func _material_for(material: Material) -> Material:
	if not consolidate_colours or material == null:
		return material
	var id: int = material.get_instance_id()
	if not _drawn_by.has(id):
		var family: String = colour_family(material)
		if family.is_empty():
			_drawn_by[id] = material
		else:
			if not _families.has(family):
				_families[family] = make_colour_material(material as StandardMaterial3D)
			_drawn_by[id] = _families[family]
	return _drawn_by[id]


## A flat-coloured material's family (empty when it is not one): a plain `StandardMaterial3D` with no texture of any kind, opaque, its
## albedo not from the vertices, no next pass. Two materials are in the same family when everything they store but `albedo_color` is the
## same: drawn by `make_colour_material` with each one's colour in the vertices, they look the same (to the 8-bit step of a vertex colour).
static func colour_family(material: Material) -> String:
	if not (material is StandardMaterial3D) or material.get_script() != null:
		return ""
	var standard: StandardMaterial3D = material as StandardMaterial3D
	if standard.vertex_color_use_as_albedo or standard.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or standard.next_pass != null or standard.albedo_color.a < 1.0:
		return ""
	for property: Dictionary in standard.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_STORAGE != 0 and standard.get(property["name"]) is Texture:
			return ""
	return _resource_text(standard, 0, ["albedo_color"]).md5_text()


## The material a colour family is drawn by: the family's own settings, white, the albedo from the vertices' colours (sRGB, as a material's
## albedo colour is).
static func make_colour_material(material: StandardMaterial3D) -> StandardMaterial3D:
	var colours: StandardMaterial3D = material.duplicate() as StandardMaterial3D
	colours.albedo_color = Color.WHITE
	colours.vertex_color_use_as_albedo = true
	colours.vertex_color_is_srgb = true
	colours.resource_name = "TownColours"
	return colours


## The colour a vertex is given for a flat colour: a vertex keeps 8 bits a channel, cut down as the engine stores it, so half a step is
## added to keep the nearest step (`read_colour`: what is kept).
static func stored_colour(colour: Color) -> Color:
	return Color(_half_step_up(colour.r), _half_step_up(colour.g), _half_step_up(colour.b), 1.0)


static func read_colour(colour: Color) -> Color:
	return Color(roundf(clampf(colour.r, 0.0, 1.0) * 255.0) / 255.0, roundf(clampf(colour.g, 0.0, 1.0) * 255.0) / 255.0, roundf(clampf(colour.b, 0.0, 1.0) * 255.0) / 255.0, 1.0)


static func _half_step_up(value: float) -> float:
	return minf((roundf(clampf(value, 0.0, 1.0) * 255.0) + 0.5) / 255.0, 1.0)


func _batch(cell: Vector3i, settings_key: String, material: Material) -> Batch:
	if not _visual.has(cell):
		_visual[cell] = {}
	var groups: Dictionary = _visual[cell]
	if not groups.has(settings_key):
		groups[settings_key] = {}
	var batches: Dictionary = groups[settings_key]
	var key: int = material.get_instance_id() if material != null else 0
	if not batches.has(key):
		var batch: Batch = Batch.new()
		batch.material = material
		batches[key] = batch
	return batches[key]


## The render settings a merged mesh must keep from its sources (only sources that agree on all of them share a mesh).
func _settings_key(leaf: GeometryInstance3D) -> String:
	var values: Dictionary = {
		"shadow": leaf.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "cast_shadow": leaf.cast_shadow, "layers": leaf.layers,
		"gi_mode": leaf.gi_mode, "visibility_range_begin": leaf.visibility_range_begin, "visibility_range_end": leaf.visibility_range_end,
		"visibility_range_begin_margin": leaf.visibility_range_begin_margin, "visibility_range_end_margin": leaf.visibility_range_end_margin,
		"visibility_range_fade_mode": leaf.visibility_range_fade_mode, "transparency": leaf.transparency,
		"ignore_occlusion_culling": leaf.ignore_occlusion_culling, "lod_bias": leaf.lod_bias, "extra_cull_margin": leaf.extra_cull_margin,
	}
	var key: String = var_to_str(values).sha256_text().substr(0, 12)
	if not _settings.has(key):
		_settings[key] = values
	return key


func _make_instance(batches: Dictionary, settings: Dictionary) -> MeshInstance3D:
	var mesh: ArrayMesh = ArrayMesh.new()
	for key: int in batches:
		var batch: Batch = batches[key]
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = batch.vertices
		arrays[Mesh.ARRAY_NORMAL] = batch.normals
		if batch.has_uv:
			arrays[Mesh.ARRAY_TEX_UV] = batch.uvs
		if batch.has_color:
			arrays[Mesh.ARRAY_COLOR] = batch.colors
		arrays[Mesh.ARRAY_INDEX] = batch.indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, batch.material)

	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = settings["cast_shadow"]
	instance.layers = settings["layers"]
	instance.gi_mode = settings["gi_mode"]
	instance.visibility_range_begin = settings["visibility_range_begin"]
	instance.visibility_range_end = settings["visibility_range_end"]
	instance.visibility_range_begin_margin = settings["visibility_range_begin_margin"]
	instance.visibility_range_end_margin = settings["visibility_range_end_margin"]
	instance.visibility_range_fade_mode = settings["visibility_range_fade_mode"]
	instance.transparency = settings["transparency"]
	instance.ignore_occlusion_culling = settings["ignore_occlusion_culling"]
	instance.lod_bias = settings["lod_bias"]
	instance.extra_cull_margin = settings["extra_cull_margin"]
	return instance


# ============================================================
# COLLISION
# ============================================================

func _add_shape(cell: Vector3i, shape_name: String, shape: Shape3D, xform: Transform3D, layer: int, mask: int, priority: float) -> void:
	if not _shapes.has(cell):
		_shapes[cell] = []
	(_shapes[cell] as Array).append({"name": shape_name, "shape": shape, "xform": xform, "layer": layer, "mask": mask, "priority": priority})


## The cell's static body (one per layer, mask and priority; all the town's are the default ones), its shapes in the order they came.
func _make_body(holder: Node3D, entries: Array) -> int:
	var bodies: Dictionary = {}
	for entry: Dictionary in entries:
		var key: String = "%d_%d_%.3f" % [entry["layer"], entry["mask"], entry["priority"]]
		if not bodies.has(key):
			var body: StaticBody3D = StaticBody3D.new()
			body.name = "Body" if bodies.is_empty() else "Body%d" % (bodies.size() + 1)
			body.collision_layer = entry["layer"]
			body.collision_mask = entry["mask"]
			body.collision_priority = entry["priority"]
			holder.add_child(body, true)
			bodies[key] = body
		var shape_holder: CollisionShape3D = CollisionShape3D.new()
		shape_holder.name = entry["name"]
		shape_holder.shape = entry["shape"]
		shape_holder.transform = entry["xform"]
		(bodies[key] as StaticBody3D).add_child(shape_holder, true)
	return entries.size()


func _check_body(body: StaticBody3D) -> void:
	if body.physics_material_override != null or body.constant_linear_velocity != Vector3.ZERO or body.constant_angular_velocity != Vector3.ZERO or body.get_groups().size() > 0:
		_warnings.append("%s: a body with settings of its own (physics material, velocity or groups), merged as a plain one" % body.get_parent().name)


func _transform_faces(faces: PackedVector3Array, xform: Transform3D) -> PackedVector3Array:
	var result: PackedVector3Array = PackedVector3Array()
	result.resize(faces.size())
	var flip: bool = xform.basis.determinant() < 0.0
	for i: int in range(0, faces.size() - 2, 3):
		result[i] = xform * faces[i]
		result[i + 1] = xform * faces[i + 2 if flip else i + 1]
		result[i + 2] = xform * faces[i + 1 if flip else i + 2]
	return result


func _shape_name(leaf: Node) -> String:
	return ("%s_%s" % [leaf.get_parent().name, leaf.name]).validate_node_name()


# ============================================================
# THE SCENE
# ============================================================

## Frees the groups the merge left empty, from the bottom up (anchors, markers and everything else that still holds something stay).
func _prune(node: Node, map_root: Node3D) -> void:
	for child: Node in node.get_children():
		if node == map_root and KEPT_ROOTS.has(String(child.name)):
			continue
		_prune(child, map_root)
		if child.get_child_count() == 0 and child.get_class() == "Node3D" and not _anchors.has(child):
			node.remove_child(child)
			child.free()


## Groups a node was put in at run time are not saved by a packed scene unless persistent: the stairs' slope bodies (`stairs`) need theirs.
func _make_groups_persistent(root: Node) -> void:
	for node: Node in [root] + root.find_children("*", "", true, false):
		for group: StringName in node.get_groups():
			if String(group).begins_with("_"):
				continue
			node.remove_from_group(group)
			node.add_to_group(group, true)


func _own(node: Node, root: Node) -> void:
	for child: Node in node.get_children():
		child.owner = root
		_own(child, root)


## The tree parts' MultiMeshes (the generator's one per part, under `TREE_SOURCE_ROOTS`) split into the forest's cells, under `FOREST_PATH`.
## Each instance goes to the cell its mesh's middle stands in (`forest_cell_of`, in the town's frame), unless the bake leaves it out
## (`keeps_instance`: a far-band trunk of `FAR_BAND_OMITTED_PARTS`, judged by where it stands, not by its cell); each cell gets, in the
## parts' order, one MultiMesh per part with instances there, and a part with none there gets no node. That MultiMesh's node is a copy of
## its part's (every setting kept: the material, the shadows, the layers, ...) and stands in its part's frame, so the instances' transforms
## are the same floats; its MultiMesh has its part's mesh and format and the cell's instances in their order, and no box of its own (the
## renderer's is the box of its instances' meshes). The parts' own nodes go. Returns the counts, and by part the instances left out
## (`left_out`).
func _partition_forest(town: TownBlockout, map_root: Node3D) -> Dictionary:
	var bounds: Rect2 = town.playable_bounds
	var sources: Array[MultiMeshInstance3D] = []
	for root_path: String in TREE_SOURCE_ROOTS:
		var root: Node = town.get_node_or_null(root_path)
		if root == null:
			continue
		for node: Node in root.find_children("*", "MultiMeshInstance3D", true, false):
			var multimesh: MultiMesh = (node as MultiMeshInstance3D).multimesh
			if multimesh == null or multimesh.mesh == null or multimesh.transform_format != MultiMesh.TRANSFORM_3D:
				_warnings.append("%s: not a tree part (no 3D MultiMesh with a mesh), kept as it is" % town.get_path_to(node))
			elif multimesh.custom_aabb.has_volume() or (node as GeometryInstance3D).custom_aabb.has_volume() or multimesh.visible_instance_count != -1:
				_warnings.append("%s: a box or a visible count of its own, kept as it is" % town.get_path_to(node))
			else:
				sources.append(node as MultiMeshInstance3D)

	# Which instances of which part each cell gets, in their order.
	var members: Dictionary = {}
	var buffers: Array[PackedFloat32Array] = []
	var left_out: Dictionary = {}
	for p: int in sources.size():
		var part_name: String = str(sources[p].name)
		buffers.append(sources[p].multimesh.buffer)
		var points: PackedVector3Array = instance_points(sources[p], town)
		for i: int in points.size():
			if not keeps_instance(part_name, points[i], bounds):
				left_out[part_name] = int(left_out.get(part_name, 0)) + 1
				continue
			var cell: Vector3i = forest_cell_of(points[i], bounds)
			if not members.has(cell):
				members[cell] = {}
			if not (members[cell] as Dictionary).has(p):
				members[cell][p] = []
			(members[cell][p] as Array).append(i)

	var forest: Node3D = Node3D.new()
	forest.name = FOREST_PATH.get_file()
	map_root.add_child(forest)
	var cells: Array = members.keys()
	cells.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.z < b.z or (a.z == b.z and (a.y < b.y or (a.y == b.y and a.x < b.x))))
	var made: int = 0
	var instances: Dictionary = {"near": 0, "far": 0}
	for cell: Vector3i in cells:
		var holder: Node3D = Node3D.new()
		holder.name = forest_cell_name(cell)
		forest.add_child(holder)
		var to_holder: Transform3D = frame_in(holder, map_root).affine_inverse()
		for p: int in sources.size():
			if not (members[cell] as Dictionary).has(p):
				continue
			var source: MultiMeshInstance3D = sources[p]
			var indices: Array = members[cell][p]
			var stride: int = instance_stride(source.multimesh)
			var data: PackedFloat32Array = PackedFloat32Array()
			data.resize(indices.size() * stride)
			var at: int = 0
			for i: int in indices:
				for k: int in stride:
					data[at] = buffers[p][i * stride + k]
					at += 1
			var multimesh: MultiMesh = MultiMesh.new()
			multimesh.transform_format = source.multimesh.transform_format
			multimesh.use_colors = source.multimesh.use_colors
			multimesh.use_custom_data = source.multimesh.use_custom_data
			multimesh.physics_interpolation_quality = source.multimesh.physics_interpolation_quality
			multimesh.mesh = source.multimesh.mesh
			multimesh.instance_count = indices.size()
			multimesh.buffer = data
			var part: MultiMeshInstance3D = source.duplicate() as MultiMeshInstance3D
			part.name = source.name
			part.multimesh = multimesh
			part.transform = to_holder * frame_in(source, map_root)
			holder.add_child(part)
			made += 1
			instances["near" if cell.z == roundi(FOREST_NEAR_CELL) else "far"] += indices.size()
	for source: MultiMeshInstance3D in sources:
		source.get_parent().remove_child(source)
		source.free()
	var near_cells: int = cells.filter(func(cell: Vector3i) -> bool: return cell.z == roundi(FOREST_NEAR_CELL)).size()
	var left_out_total: int = 0
	for part_name: String in left_out:
		left_out_total += int(left_out[part_name])
	return {"parts": sources.size(), "cells": cells.size(), "near_cells": near_cells, "far_cells": cells.size() - near_cells, "multimeshes": made, "near_instances": instances["near"], "far_instances": instances["far"], "left_out": left_out, "left_out_instances": left_out_total}


## The outer town's meshes cut into cells (`OUTER_PATH`). They are grouped by what draws them (`outer_groups`); each group gets a node in
## the place of its first mesh, named for the group, holding one mesh per cell with triangles of the group's (`cut_outer`), the cells in
## order (by z, then x), each a copy of the group's first mesh node (every setting kept: the material, the shadows, the layers, ...) in its
## frame, with its own mesh: one surface, the renderer's format, the group's triangles there with their vertices' bytes, and the box of its
## vertices. The group's meshes go. A mesh the cut cannot copy (`outer_unsplittable`) is kept as it is. Returns the counts and, by group,
## the meshes it gathers (`groups`).
func _partition_outer(town: TownBlockout) -> Dictionary:
	var outer: Node3D = town.get_node_or_null(OUTER_PATH) as Node3D
	if outer == null:
		return {}
	var groups: Array[Dictionary] = outer_groups(town)
	var cuts: Array[Dictionary] = []
	var templates: Array[MeshInstance3D] = []
	var source_triangles: int = 0
	var source_vertices: int = 0
	var kept_whole: PackedStringArray = PackedStringArray()
	for group: Dictionary in groups:
		var members: Array = group["members"]
		if bool(group["whole"]):
			kept_whole.append(str(group["name"]))
			_warnings.append("%s/%s: %s, kept as it is" % [OUTER_PATH, group["name"], group["reason"]])
			cuts.append({})
			templates.append(null)
			continue
		for member: MeshInstance3D in members:
			source_triangles += int(member.mesh.surface_get_array_index_len(0) / 3.0)
			source_vertices += int(RenderingServer.mesh_get_surface(member.mesh.get_rid(), 0).get("vertex_count", 0))
		cuts.append(cut_outer(members, bool(group["wide"]), town))
		templates.append((members[0] as MeshInstance3D).duplicate() as MeshInstance3D)

	# The children's order, each group in the place of its first mesh; then the groups' meshes go.
	var order: Array = []
	var firsts: Dictionary = {}
	var gone: Dictionary = {}
	for g: int in groups.size():
		if not bool(groups[g]["whole"]):
			firsts[groups[g]["members"][0]] = g
			for member: Node in groups[g]["members"]:
				gone[member] = true
	for child: Node in outer.get_children():
		if firsts.has(child):
			order.append(firsts[child])
		elif not gone.has(child):
			order.append(child)
	for member: Node in gone:
		outer.remove_child(member)
		member.free()

	var holders: Dictionary = {}
	var made: int = 0
	var triangles: int = 0
	var vertices: int = 0
	var by_group: Dictionary = {}
	for g: int in groups.size():
		var group: Dictionary = groups[g]
		by_group[str(group["name"])] = group["member_names"]
		if bool(group["whole"]):
			continue
		var holder: Node3D = Node3D.new()
		holder.name = str(group["name"])
		outer.add_child(holder)
		holders[g] = holder
		var to_holder: Transform3D = frame_in(holder, town).affine_inverse()
		var chunks: Dictionary = cuts[g]
		var cells: Array = chunks.keys()
		cells.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
		for cell: Vector3i in cells:
			var chunk: OuterChunk = chunks[cell]
			var mesh: ArrayMesh = ArrayMesh.new()
			for property: String in group["mesh_settings"]:
				mesh.set(property, group["mesh_settings"][property])
			mesh.set("_surfaces", [outer_surface(chunk)])
			var part: MeshInstance3D = templates[g].duplicate() as MeshInstance3D
			part.name = outer_cell_name(cell)
			part.mesh = mesh
			part.transform = to_holder * (group["frame"] as Transform3D)
			holder.add_child(part)
			made += 1
			triangles += chunk.triangles
			vertices += chunk.vertex_count
		templates[g].free()
	for i: int in order.size():
		var node: Node = holders[order[i]] if order[i] is int else order[i]
		outer.move_child(node, i)
	if triangles != source_triangles:
		_warnings.append("%s: %d triangles in, %d out" % [OUTER_PATH, source_triangles, triangles])
	return {"meshes": groups.reduce(func(total: int, group: Dictionary) -> int: return total + (group["members"] as Array).size(), 0), "groups": by_group, "kept_whole": kept_whole, "chunks": made, "source_triangles": source_triangles, "triangles": triangles, "source_vertices": source_vertices, "vertices": vertices}


## A hash of everything the baked town is (sha256): every node in tree order (its path, class, transform, visibility, persistent groups,
## metadata, script), what each mesh draws (arrays and materials, by `material_signature`), every collision shape (its faces or size, sides,
## the body's layers), every MultiMesh (its mesh and instances) and `baked_data`. The same for a town before it is saved and after it is
## loaded; the same for two bakes of the same town (the scene file itself may differ: a packed scene gives its nodes ids of its own).
static func content_hash(root: Node) -> String:
	var context: HashingContext = HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	var signatures: Dictionary = {}
	for node: Node in [root] + root.find_children("*", "", true, false):
		var groups: Array = []
		for group: StringName in node.get_groups():
			if not String(group).begins_with("_"):
				groups.append(String(group))
		groups.sort()
		var metas: Dictionary = {}
		for meta: StringName in node.get_meta_list():
			metas[String(meta)] = node.get_meta(meta)
		var node_script: Script = node.get_script() as Script
		context.update(var_to_bytes([str(root.get_path_to(node)), node.get_class(), groups, metas, node_script.resource_path if node_script != null else ""]))
		if node is Node3D:
			context.update(var_to_bytes([(node as Node3D).transform, (node as Node3D).visible]))
		if node is GeometryInstance3D:
			var geometry: GeometryInstance3D = node as GeometryInstance3D
			context.update(var_to_bytes([geometry.cast_shadow, geometry.layers, geometry.visibility_range_begin, geometry.visibility_range_end, geometry.gi_mode, geometry.transparency, geometry.ignore_occlusion_culling]))
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
			var instance: MeshInstance3D = node as MeshInstance3D
			for s: int in instance.mesh.get_surface_count():
				_hash_arrays(context, instance.mesh.surface_get_arrays(s))
				context.update(_signature_of(instance.get_active_material(s), signatures).to_utf8_buffer())
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
			var multimesh: MultiMesh = (node as MultiMeshInstance3D).multimesh
			context.update(var_to_bytes([multimesh.instance_count, multimesh.transform_format, multimesh.use_colors, multimesh.use_custom_data]))
			context.update(var_to_bytes(multimesh.buffer))
			if multimesh.mesh != null:
				for s: int in multimesh.mesh.get_surface_count():
					_hash_arrays(context, multimesh.mesh.surface_get_arrays(s))
					context.update(_signature_of(multimesh.mesh.surface_get_material(s), signatures).to_utf8_buffer())
			context.update(_signature_of((node as GeometryInstance3D).material_override, signatures).to_utf8_buffer())
		elif node is CollisionShape3D:
			var shape: Shape3D = (node as CollisionShape3D).shape
			if shape is ConcavePolygonShape3D:
				context.update(var_to_bytes([(shape as ConcavePolygonShape3D).backface_collision]))
				context.update(var_to_bytes((shape as ConcavePolygonShape3D).get_faces()))
			elif shape != null:
				context.update(_resource_text(shape, 0).to_utf8_buffer())
			context.update(var_to_bytes([(node as CollisionShape3D).disabled]))
		elif node is CollisionObject3D:
			var body: CollisionObject3D = node as CollisionObject3D
			context.update(var_to_bytes([body.collision_layer, body.collision_mask, body.collision_priority]))
		elif node is OccluderInstance3D or node is Light3D or node is CSGShape3D:
			context.update(node.get_class().to_utf8_buffer())
	var baked: Variant = root.get("baked_data")
	if baked is Dictionary:
		context.update(var_to_bytes(baked))
	return context.finish().hex_encode()


static func _hash_arrays(context: HashingContext, arrays: Array) -> void:
	for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX]:
		context.update(var_to_bytes(arrays[kind]) if arrays[kind] != null else PackedByteArray([0]))


static func _signature_of(material: Material, signatures: Dictionary) -> String:
	var key: int = material.get_instance_id() if material != null else 0
	if not signatures.has(key):
		signatures[key] = material_signature(material)
	return signatures[key]


## Gives every built-in resource under `root` an id in the order it is found (nodes in tree order, then their properties), so that two bakes
## of the same town save the same bytes. Returns how many there are.
func assign_stable_ids(root: Node) -> int:
	var seen: Dictionary = {}
	var order: Array[Resource] = []
	for node: Node in [root] + root.find_children("*", "", true, false):
		_walk_object(node, seen, order)
	for i: int in order.size():
		order[i].resource_scene_unique_id = "t%05d" % i
	return order.size()


func _walk_object(object: Object, seen: Dictionary, order: Array[Resource]) -> void:
	for property: Dictionary in object.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_STORAGE == 0:
			continue
		_walk_value(object.get(property["name"]), seen, order)


func _walk_value(value: Variant, seen: Dictionary, order: Array[Resource]) -> void:
	if value is Resource:
		var resource: Resource = value as Resource
		if seen.has(resource):
			return
		seen[resource] = true
		if not resource.resource_path.is_empty() and not resource.resource_path.contains("::"):
			return
		order.append(resource)
		_walk_object(resource, seen, order)
	elif value is Array:
		for item: Variant in value:
			_walk_value(item, seen, order)
	elif value is Dictionary:
		for key: Variant in value:
			_walk_value(key, seen, order)
			_walk_value(value[key], seen, order)


# ============================================================
# MEASURES (the bake's manifest and its tests)
# ============================================================

## Sums over every triangle the meshes and CSG solids under `root` draw (MultiMeshes are left out, and so is what lies under `skipped`, paths
## from `root`), per material and per cast-shadow setting: the triangles, and the sums of their corners' positions (and squares), normals, UVs
## and colours, in `root`'s frame. Two towns that draw the same triangles with the same materials give the same sums, however their meshes are
## cut up and merged; a missing, doubled or moved piece, a changed normal or UV or a wrong material does not. Keys: `material_signature` +
## "|shadow" or "|noshadow". By default the outer town and the hill trees (most of the triangles) are skipped: the bake's tests check the outer
## town's on their own (`outer_records`), and the hill trees are MultiMeshes.
static func visual_sums(root: Node3D, skipped: PackedStringArray = ["MapRoot/OuterTown", "MapRoot/HillForest"], consolidate: bool = true) -> Dictionary:
	var sums: Dictionary = {}
	var to_root: Transform3D = root.global_transform.affine_inverse()
	var signatures: Dictionary = {}
	var skipped_nodes: Array[Node] = []
	for path: String in skipped:
		var skipped_node: Node = root.get_node_or_null(NodePath(path))
		if skipped_node != null:
			skipped_nodes.append(skipped_node)
	for node: Node in root.find_children("*", "GeometryInstance3D", true, false):
		if skipped_nodes.any(func(skipped_node: Node) -> bool: return skipped_node.is_ancestor_of(node)):
			continue
		var mesh: Mesh = null
		var materials: Array[Material] = []
		if node is CSGShape3D:
			var csg: CSGShape3D = node as CSGShape3D
			if not csg.is_root_shape() or not csg.is_visible_in_tree():
				continue
			mesh = csg.bake_static_mesh()
			if mesh == null:
				continue
			for s: int in mesh.get_surface_count():
				var material: Material = csg.material_override if csg.material_override != null else mesh.surface_get_material(s)
				materials.append(material if material != null else csg.get("material") as Material)
		elif node is MeshInstance3D:
			var instance: MeshInstance3D = node as MeshInstance3D
			if instance.mesh == null or not instance.is_visible_in_tree():
				continue
			mesh = instance.mesh
			for s: int in mesh.get_surface_count():
				materials.append(instance.get_active_material(s))
		else:
			continue

		var shadow: String = "noshadow" if (node as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else "shadow"
		var xform: Transform3D = to_root * (node as Node3D).global_transform
		var normal_basis: Basis = xform.basis.inverse().transposed()
		for s: int in mesh.get_surface_count():
			var material: Material = materials[s]
			var material_id: int = material.get_instance_id() if material != null else 0
			# With `consolidate`, a flat colour counts as its family's material with its colour in the vertices (as the bake draws it).
			if not signatures.has(material_id):
				var family: bool = consolidate and not colour_family(material).is_empty()
				signatures[material_id] = [material_signature(make_colour_material(material as StandardMaterial3D) if family else material), read_colour((material as StandardMaterial3D).albedo_color) if family else null]
			var effective_colour: Variant = signatures[material_id][1]
			var key: String = "%s|%s" % [signatures[material_id][0], shadow]
			if not sums.has(key):
				sums[key] = {"triangles": 0, "p": [0.0, 0.0, 0.0], "pp": [0.0, 0.0, 0.0], "n": [0.0, 0.0, 0.0], "uv": [0.0, 0.0], "c": [0.0, 0.0, 0.0, 0.0]}
			var entry: Dictionary = sums[key]
			var arrays: Array = mesh.surface_get_arrays(s)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var count: int = indices.size() if not indices.is_empty() else vertices.size()
			var p: Array = entry["p"]
			var pp: Array = entry["pp"]
			var n: Array = entry["n"]
			var uv: Array = entry["uv"]
			var c: Array = entry["c"]
			for i: int in count:
				var k: int = indices[i] if not indices.is_empty() else i
				var at: Vector3 = xform * vertices[k]
				p[0] += at.x
				p[1] += at.y
				p[2] += at.z
				pp[0] += at.x * at.x
				pp[1] += at.y * at.y
				pp[2] += at.z * at.z
				if k < normals.size():
					var turned: Vector3 = (normal_basis * normals[k]).normalized()
					n[0] += turned.x
					n[1] += turned.y
					n[2] += turned.z
				var uv_k: Vector2 = uvs[k] if k < uvs.size() else Vector2.ZERO
				uv[0] += uv_k.x
				uv[1] += uv_k.y
				var color_k: Color = effective_colour if effective_colour != null else (colors[k] if k < colors.size() else Color.WHITE)
				c[0] += color_k.r
				c[1] += color_k.g
				c[2] += color_k.b
				c[3] += color_k.a
			entry["triangles"] = int(entry["triangles"]) + int(count / 3.0)
	return sums


## Compares two `visual_sums`. Returns the differences found (empty: the same triangles, the same materials). Positions, UVs and colours are
## copied as they are, so their sums agree to rounding (a tolerance of 0.001 m on the sum: one triangle moved by 1 cm moves it by 0.03); the
## normals are stored again (16-bit) after turning, so they get `normal_tolerance` per corner (a flipped normal moves the sum by 2).
static func compare_sums(expected: Dictionary, actual: Dictionary, normal_tolerance: float = 0.0005) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	for key: String in expected:
		if not actual.has(key):
			problems.append("missing: %s (%d triangles)" % [key.left(60), int(expected[key]["triangles"])])
			continue
		var a: Dictionary = expected[key]
		var b: Dictionary = actual[key]
		if int(a["triangles"]) != int(b["triangles"]):
			problems.append("%s: %d triangles, expected %d" % [key.left(60), int(b["triangles"]), int(a["triangles"])])
			continue
		var corners: float = float(a["triangles"]) * 3.0
		var tolerances: Dictionary = {"p": 0.001, "pp": 0.05, "n": normal_tolerance * corners + 0.001, "uv": 0.001, "c": 0.001 + 0.0000001 * corners}
		for field: String in tolerances:
			var values_a: Array = a[field]
			var values_b: Array = b[field]
			for i: int in values_a.size():
				if absf(float(values_a[i]) - float(values_b[i])) > float(tolerances[field]):
					problems.append("%s: %s[%d] %.5f, expected %.5f" % [key.left(60), field, i, float(values_b[i]), float(values_a[i])])
	for key: String in actual:
		if not expected.has(key):
			problems.append("unexpected: %s (%d triangles)" % [key.left(60), int(actual[key]["triangles"])])
	return problems


## The largest difference per field over two `visual_sums` with the same keys (for the report).
static func largest_differences(expected: Dictionary, actual: Dictionary) -> Dictionary:
	var largest: Dictionary = {"p": 0.0, "pp": 0.0, "n_per_corner": 0.0, "uv": 0.0, "c": 0.0}
	for key: String in expected:
		if not actual.has(key) or int(expected[key]["triangles"]) != int(actual[key]["triangles"]):
			continue
		var corners: float = maxf(float(expected[key]["triangles"]) * 3.0, 1.0)
		for field: String in ["p", "pp", "n", "uv", "c"]:
			var values_a: Array = expected[key][field]
			var values_b: Array = actual[key][field]
			for i: int in values_a.size():
				var difference: float = absf(float(values_a[i]) - float(values_b[i]))
				if field == "n":
					largest["n_per_corner"] = maxf(float(largest["n_per_corner"]), difference / corners)
				else:
					largest[field] = maxf(float(largest[field]), difference)
	return largest


## The tree parts: every MultiMesh under `TREE_ROOTS` (the forest's, the eucalyptus' and the hill trees' trunks and crowns), by part (the
## node's name: the generator's one MultiMesh of it, or all the bake's cells of it): {nodes (its MultiMeshes), instances, triangles_each (its
## mesh's), source_triangles_each (the generator's primitive it was made from: the mesh's `source_primitive`, `TownBlockout.lean_tree_mesh`),
## zero_area (triangles of no area its mesh still has), triangles (what all its instances draw), instances_sha256 (its instances, sorted: the
## same however they are split; `instance_records`), settings (`part_settings`), problems (`lean_problems`, and any MultiMesh of it with
## another mesh or other settings than the first)}. The same for the generator's town and for its bake. `as_baked`, for the generator's town:
## only the instances its bake keeps (`keeps_instance`), and no part of which it keeps none.
static func tree_parts(town: Node, as_baked: bool = false) -> Dictionary:
	var nodes: Dictionary = {}
	for root_path: String in TREE_ROOTS:
		var root: Node = town.get_node_or_null(root_path)
		if root == null:
			continue
		for node: Node in root.find_children("*", "MultiMeshInstance3D", true, false):
			var multimesh: MultiMesh = (node as MultiMeshInstance3D).multimesh
			if multimesh == null or multimesh.mesh == null:
				continue
			if not nodes.has(str(node.name)):
				nodes[str(node.name)] = []
			(nodes[str(node.name)] as Array).append(node)
	var parts: Dictionary = {}
	for part: String in nodes:
		var first: MultiMeshInstance3D = nodes[part][0]
		var mesh: Mesh = first.multimesh.mesh
		var source: Mesh = mesh.get_meta(&"source_primitive") as Mesh if mesh.has_meta(&"source_primitive") else null
		var triangles: Vector2i = _triangles_of(mesh)
		var settings: Dictionary = part_settings(first, town)
		var problems: PackedStringArray = lean_problems(mesh)
		var records: PackedStringArray = PackedStringArray()
		for node: MultiMeshInstance3D in nodes[part]:
			if node.multimesh.mesh != mesh:
				problems.append("%s: another mesh" % town.get_path_to(node))
			elif part_settings(node, town) != settings:
				problems.append("%s: other settings" % town.get_path_to(node))
			var node_records: PackedStringArray = instance_records(node.multimesh)
			if as_baked:
				var points: PackedVector3Array = instance_points(node, town)
				var bounds: Rect2 = town.get("playable_bounds")
				for i: int in node_records.size():
					if keeps_instance(part, points[i], bounds):
						records.append(node_records[i])
			else:
				records.append_array(node_records)
		if as_baked and records.is_empty():
			continue
		records.sort()
		var context: HashingContext = HashingContext.new()
		context.start(HashingContext.HASH_SHA256)
		context.update("\n".join(records).to_ascii_buffer())
		parts[part] = {
			"nodes": (nodes[part] as Array).size(),
			"instances": records.size(),
			"triangles_each": triangles.x,
			"source_triangles_each": _triangles_of(source).x if source != null else triangles.x,
			"zero_area": triangles.y,
			"triangles": triangles.x * records.size(),
			"instances_sha256": context.finish().hex_encode(),
			"settings": settings,
			"problems": problems,
		}
	return parts


## The generator's tree parts' instances, by part, in their order: {records (`instance_records`), kept (1 for each instance the bake keeps,
## 0 for each it leaves out: `keeps_instance`), distance (each one's from the playable bounds, metres: `playable_distance`)}. What the bake's
## cells are checked against.
static func tree_records(town: Node) -> Dictionary:
	var bounds: Rect2 = town.get("playable_bounds")
	var records: Dictionary = {}
	for root_path: String in TREE_SOURCE_ROOTS:
		var root: Node = town.get_node_or_null(root_path)
		if root == null:
			continue
		for node: Node in root.find_children("*", "MultiMeshInstance3D", true, false):
			var multimesh: MultiMesh = (node as MultiMeshInstance3D).multimesh
			if multimesh == null or multimesh.mesh == null:
				continue
			var points: PackedVector3Array = instance_points(node as MultiMeshInstance3D, town)
			var kept: PackedByteArray = PackedByteArray()
			var distance: PackedFloat64Array = PackedFloat64Array()
			kept.resize(points.size())
			distance.resize(points.size())
			for i: int in points.size():
				kept[i] = 1 if keeps_instance(str(node.name), points[i], bounds) else 0
				distance[i] = playable_distance(points[i], bounds)
			records[str(node.name)] = {"records": instance_records(multimesh), "kept": kept, "distance": distance}
	return records


## Where each instance of a tree part's MultiMesh stands: its mesh's middle, in `town`'s frame (what `forest_cell_of` and `keeps_instance`
## are given).
static func instance_points(node: MultiMeshInstance3D, town: Node) -> PackedVector3Array:
	var multimesh: MultiMesh = node.multimesh
	var buffer: PackedFloat32Array = multimesh.buffer
	var stride: int = instance_stride(multimesh)
	var frame: Transform3D = frame_in(node, town)
	var middle: Vector3 = multimesh.mesh.get_aabb().get_center()
	var points: PackedVector3Array = PackedVector3Array()
	points.resize(multimesh.instance_count)
	for i: int in multimesh.instance_count:
		points[i] = frame * (instance_transform(buffer, i, stride) * middle)
	return points


## A MultiMesh's instances in their order, one text each: its floats as stored (`instance_stride` of them: the transform, then the colour
## and the custom data when it has them), in hex.
static func instance_records(multimesh: MultiMesh) -> PackedStringArray:
	var records: PackedStringArray = PackedStringArray()
	var size: int = instance_stride(multimesh) * 4
	var bytes: PackedByteArray = multimesh.buffer.to_byte_array()
	records.resize(multimesh.instance_count)
	for i: int in multimesh.instance_count:
		records[i] = bytes.slice(i * size, (i + 1) * size).hex_encode()
	return records


## The floats a MultiMesh keeps per instance: its transform's (12 in 3D, 8 in 2D), then 4 for its colour and 4 for its custom data when it
## has them.
static func instance_stride(multimesh: MultiMesh) -> int:
	return (12 if multimesh.transform_format == MultiMesh.TRANSFORM_3D else 8) + (4 if multimesh.use_colors else 0) + (4 if multimesh.use_custom_data else 0)


## Instance `i`'s transform in a 3D MultiMesh's buffer (`stride` floats each, the transform first: three rows of the basis, each followed by
## the origin's coordinate).
static func instance_transform(buffer: PackedFloat32Array, i: int, stride: int) -> Transform3D:
	var o: int = i * stride
	return Transform3D(Vector3(buffer[o], buffer[o + 4], buffer[o + 8]), Vector3(buffer[o + 1], buffer[o + 5], buffer[o + 9]), Vector3(buffer[o + 2], buffer[o + 6], buffer[o + 10]), Vector3(buffer[o + 3], buffer[o + 7], buffer[o + 11]))


## A tree part's node as every cell of it keeps it: each stored property of the node and of its MultiMesh but those that are its own
## (`PART_OWN_PROPERTIES`), as text (a material by `material_signature`, a mesh by its arrays), and `frame`: its transform in `town`'s frame
## (where its instances' transforms are counted from).
static func part_settings(node: MultiMeshInstance3D, town: Node) -> Dictionary:
	var settings: Dictionary = {"frame": var_to_str(frame_in(node, town))}
	for object: Object in [node, node.multimesh]:
		var prefix: String = "node." if object == node else "multimesh."
		for property: Dictionary in object.get_property_list():
			var property_name: String = property["name"]
			if int(property["usage"]) & PROPERTY_USAGE_STORAGE == 0 or PART_OWN_PROPERTIES.has(property_name):
				continue
			settings[prefix + property_name] = _setting_text(object.get(property_name))
	return settings


static func _setting_text(value: Variant) -> String:
	if value is Material:
		return material_signature(value as Material)
	if value is Mesh:
		var context: HashingContext = HashingContext.new()
		context.start(HashingContext.HASH_SHA256)
		for s: int in (value as Mesh).get_surface_count():
			_hash_arrays(context, (value as Mesh).surface_get_arrays(s))
		return "%s %s" % [(value as Mesh).get_class(), context.finish().hex_encode()]
	if value is Resource:
		return "%s %s" % [(value as Resource).get_class(), (value as Resource).resource_path]
	return var_to_str(value)


## A node's transform in `town`'s frame, through its parents (in the tree or not).
static func frame_in(node: Node, town: Node) -> Transform3D:
	var frame: Transform3D = Transform3D.IDENTITY
	var at: Node = node
	while at != null and at != town:
		if at is Node3D:
			frame = (at as Node3D).transform * frame
		at = at.get_parent()
	return frame


## How far a point of the town's plan is from the playable bounds, across the ground (x and z; metres): 0 inside them.
static func playable_distance(point: Vector3, bounds: Rect2) -> float:
	var dx: float = maxf(maxf(bounds.position.x - point.x, 0.0), point.x - bounds.end.x)
	var dz: float = maxf(maxf(bounds.position.y - point.z, 0.0), point.z - bounds.end.y)
	return sqrt(dx * dx + dz * dz)


## The forest's cell of a point of the town's plan: (x, z, size in metres), counted from `CELL_ORIGIN`. A near cell (`FOREST_NEAR_CELL`)
## under `FOREST_NEAR_DISTANCE` from the playable bounds, a far one (`FOREST_FAR_CELL`) from there on. A point on a cell's edge belongs to the
## cell beyond it; a point at exactly that distance is far.
static func forest_cell_of(point: Vector3, bounds: Rect2) -> Vector3i:
	var size: float = FOREST_FAR_CELL if in_far_band(point, bounds) else FOREST_NEAR_CELL
	return Vector3i(floori((point.x - CELL_ORIGIN.x) / size), floori((point.z - CELL_ORIGIN.y) / size), roundi(size))


## Whether a point of the town's plan is in the forest's far band: `FOREST_NEAR_DISTANCE` or more from the playable bounds.
static func in_far_band(point: Vector3, bounds: Rect2) -> bool:
	return playable_distance(point, bounds) >= FOREST_NEAR_DISTANCE


## Whether the bake keeps an instance of a tree part whose mesh's middle stands at `point` (in the town's frame): all but the far band's
## instances of `FAR_BAND_OMITTED_PARTS`. Each instance is judged by itself, wherever its cell is: a leaning tree's crown does not stand over
## its trunk's middle, so near the band's edge the two can fall either side of it.
static func keeps_instance(part: String, point: Vector3, bounds: Rect2) -> bool:
	return not (FAR_BAND_OMITTED_PARTS.has(part) and in_far_band(point, bounds))


## A forest cell's node name: `Near_<x>_<z>` or `Far_<x>_<z>`.
static func forest_cell_name(cell: Vector3i) -> String:
	return "%s_%d_%d" % ["Near" if cell.z == roundi(FOREST_NEAR_CELL) else "Far", cell.x, cell.y]


## The bake's forest as the manifest keeps it: the rule it is cut by (and the parts the far band goes without) and, per cell (in tree order),
## its parts' instances.
static func forest_layout(town: Node) -> Dictionary:
	var cells: Dictionary = {}
	var multimeshes: int = 0
	var instances: Dictionary = {"near": 0, "far": 0}
	var forest: Node = town.get_node_or_null(FOREST_PATH)
	if forest != null:
		for cell: Node in forest.get_children():
			var parts: Dictionary = {}
			for part: Node in cell.get_children():
				var multimesh: MultiMesh = (part as MultiMeshInstance3D).multimesh if part is MultiMeshInstance3D else null
				if multimesh != null:
					parts[str(part.name)] = multimesh.instance_count
					instances["near" if String(cell.name).begins_with("Near") else "far"] += multimesh.instance_count
					multimeshes += 1
			cells[str(cell.name)] = parts
	var bounds: Rect2 = town.get("playable_bounds") if town.get("playable_bounds") is Rect2 else Rect2()
	return {
		"origin": [CELL_ORIGIN.x, CELL_ORIGIN.y],
		"near_distance": FOREST_NEAR_DISTANCE,
		"near_cell": FOREST_NEAR_CELL,
		"far_cell": FOREST_FAR_CELL,
		"far_band_omitted": Array(FAR_BAND_OMITTED_PARTS),
		"playable_bounds": [bounds.position.x, bounds.position.y, bounds.end.x, bounds.end.y],
		"multimeshes": multimeshes,
		"near_instances": instances["near"],
		"far_instances": instances["far"],
		"cells": cells,
	}


## The outer town's meshes (`OUTER_PATH`'s own MeshInstance3D children, in order) by what draws them: [{name (its node's), members (the
## nodes), member_names, whole (kept as it is: `outer_unsplittable`), reason, wide (cut into the Serra's cells), frame (the members', in
## `town`'s frame), settings (`outer_settings`), mesh_settings (the mesh's stored properties but its surfaces)}], in the order of their first
## member. Meshes share a group when they have the same material (the same resource) and the same settings, frame and cells: drawn by one
## mesh, they draw as they did. A group of one mesh is named for it, one of several `OUTER_MERGED_NAME` (a number after it if that is taken).
static func outer_groups(town: Node) -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	var outer: Node = town.get_node_or_null(OUTER_PATH)
	if outer == null:
		return groups
	var by_key: Dictionary = {}
	var taken: Dictionary = {}
	for child: Node in outer.get_children():
		if not child is MeshInstance3D:
			taken[str(child.name)] = true
			continue
		var node: MeshInstance3D = child as MeshInstance3D
		var reason: String = outer_unsplittable(node)
		var wide: bool = str(node.name) == SERRA_NAME
		var settings: Dictionary = outer_settings(node, town, wide) if reason.is_empty() else {}
		var material: Material = node.get_active_material(0) if node.mesh != null and node.mesh.get_surface_count() > 0 else null
		var key: String = "%d|%s" % [material.get_instance_id() if material != null else 0, var_to_str(settings)] if reason.is_empty() else "whole|%d" % node.get_instance_id()
		if not by_key.has(key):
			by_key[key] = groups.size()
			var mesh_settings: Dictionary = {}
			if reason.is_empty():
				for property: Dictionary in node.mesh.get_property_list():
					if int(property["usage"]) & PROPERTY_USAGE_STORAGE != 0 and not MESH_OWN_PROPERTIES.has(str(property["name"])):
						mesh_settings[str(property["name"])] = node.mesh.get(property["name"])
			groups.append({"name": "", "members": [], "member_names": [], "whole": not reason.is_empty(), "reason": reason, "wide": wide, "frame": frame_in(node, town), "settings": settings, "mesh_settings": mesh_settings})
		var group: Dictionary = groups[by_key[key]]
		(group["members"] as Array).append(node)
		(group["member_names"] as Array).append(str(node.name))
	for group: Dictionary in groups:
		if bool(group["whole"]) or (group["members"] as Array).size() == 1:
			group["name"] = str((group["members"] as Array)[0].name)
			taken[group["name"]] = true
	for group: Dictionary in groups:
		if str(group["name"]).is_empty():
			var group_name: String = OUTER_MERGED_NAME
			var n: int = 2
			while taken.has(group_name):
				group_name = "%s%d" % [OUTER_MERGED_NAME, n]
				n += 1
			group["name"] = group_name
			taken[group_name] = true
	return groups


## Why one of the outer town's meshes is kept as it is (empty: `cut_outer` can copy it): it must be an ArrayMesh of one surface of indexed
## triangles the renderer holds uncompressed, with no blend shapes, bones, levels of detail, shadow mesh or box of its own, on a node with no
## box or visibility range of its own (a range is judged from the node's box, which the cut changes).
static func outer_unsplittable(node: MeshInstance3D) -> String:
	var mesh: ArrayMesh = node.mesh as ArrayMesh
	if mesh == null:
		return "not an ArrayMesh"
	if mesh.get_surface_count() != 1:
		return "%d surfaces" % mesh.get_surface_count()
	if mesh.get_blend_shape_count() > 0 or mesh.shadow_mesh != null or mesh.custom_aabb.has_volume():
		return "blend shapes, a shadow mesh or a box of its own"
	if node.custom_aabb.has_volume() or node.visibility_range_begin > 0.0 or node.visibility_range_end > 0.0 or node.skin != null:
		return "a box, a visibility range or a skin of its own"
	var surface: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(), 0)
	if surface.is_empty() or not surface.has("vertex_data"):
		return "no surface from the renderer (bake it windowed)"
	var format: int = int(surface["format"])
	if int(surface.get("primitive", -1)) != RenderingServer.PRIMITIVE_TRIANGLES or format & Mesh.ARRAY_FORMAT_INDEX == 0:
		return "not indexed triangles"
	if format & (Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS) != 0 or not (surface.get("lods", []) as Array).is_empty() or not (surface.get("skin_data", PackedByteArray()) as PackedByteArray).is_empty():
		return "compressed, with bones or with levels of detail"
	return ""


## One of the outer town's mesh nodes as its group's chunks keep it: each stored property of the node but its own (`OUTER_OWN_PROPERTIES`)
## and of its mesh but its surfaces (`MESH_OWN_PROPERTIES`), as text (`_setting_text`), its surface's format, primitive and UV scale as the
## renderer has them, `frame` (its transform in `town`'s frame) and `cells` (the rule its triangles are cut by: `wide`, the Serra's).
static func outer_settings(node: MeshInstance3D, town: Node, wide: bool) -> Dictionary:
	var settings: Dictionary = {"frame": var_to_str(frame_in(node, town)), "cells": var_to_str([SERRA_CELL, SERRA_CELL_ORIGIN] if wide else [OUTER_CELL, CELL_ORIGIN])}
	for property: Dictionary in node.get_property_list():
		var property_name: String = property["name"]
		if int(property["usage"]) & PROPERTY_USAGE_STORAGE != 0 and not OUTER_OWN_PROPERTIES.has(property_name):
			settings["node." + property_name] = _setting_text(node.get(property_name))
	if node.mesh != null:
		for property: Dictionary in node.mesh.get_property_list():
			var property_name: String = property["name"]
			if int(property["usage"]) & PROPERTY_USAGE_STORAGE != 0 and not MESH_OWN_PROPERTIES.has(property_name):
				settings["mesh." + property_name] = _setting_text(node.mesh.get(property_name))
		var surface: Dictionary = RenderingServer.mesh_get_surface(node.mesh.get_rid(), 0) if node.mesh.get_surface_count() > 0 else {}
		for key: String in ["format", "primitive", "uv_scale"]:
			settings["surface." + key] = var_to_str(surface.get(key))
	return settings


## The chunks one group of the outer town's meshes (`members`, in order: one frame, one format) is cut into: cell (Vector3i: `outer_cell_of`)
## -> OuterChunk, each holding the group's triangles whose middle stands in that cell (in `town`'s frame), member by member and each member's
## in its order. Their vertices are copied byte for byte from the renderer's surface, in the order the chunk first uses them: positions,
## normals and tangents, colours and UVs as the renderer stores them, never decoded and stored again (its normals and tangents would be
## rounded a second time). A vertex two triangles share in a member stays shared in the chunk that has both. `wide`: the Serra's cells.
static func cut_outer(members: Array, wide: bool, town: Node) -> Dictionary:
	var chunks: Dictionary = {}
	for m: int in members.size():
		var node: MeshInstance3D = members[m]
		var surface: Dictionary = RenderingServer.mesh_get_surface(node.mesh.get_rid(), 0)
		var format: int = int(surface["format"])
		var count: int = int(surface["vertex_count"])
		var position_stride: int = RenderingServer.mesh_surface_get_format_vertex_stride(format, count)
		var normal_stride: int = RenderingServer.mesh_surface_get_format_normal_tangent_stride(format, count)
		var attribute_stride: int = RenderingServer.mesh_surface_get_format_attribute_stride(format, count)
		var normals_at: int = count * position_stride
		var vertex_data: PackedByteArray = surface["vertex_data"]
		var attribute_data: PackedByteArray = surface.get("attribute_data", PackedByteArray())
		var arrays: Array = node.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var frame: Transform3D = frame_in(node, town)
		for corner: int in range(0, indices.size(), 3):
			var cell: Vector3i = outer_cell_of(frame * ((points[indices[corner]] + points[indices[corner + 1]] + points[indices[corner + 2]]) / 3.0), wide)
			var chunk: OuterChunk = chunks.get(cell)
			if chunk == null:
				chunk = OuterChunk.new()
				chunk.template = surface
				chunks[cell] = chunk
			if chunk.member != m:
				chunk.member = m
				chunk.remap = PackedInt32Array()
				chunk.remap.resize(count)
				chunk.remap.fill(-1)
			for k: int in 3:
				var i: int = indices[corner + k]
				var at: int = chunk.remap[i]
				if at < 0:
					at = chunk.vertex_count
					chunk.remap[i] = at
					chunk.vertex_count += 1
					chunk.positions.append_array(vertex_data.slice(i * position_stride, (i + 1) * position_stride))
					if normal_stride > 0:
						chunk.normals.append_array(vertex_data.slice(normals_at + i * normal_stride, normals_at + (i + 1) * normal_stride))
					if attribute_stride > 0:
						chunk.attributes.append_array(attribute_data.slice(i * attribute_stride, (i + 1) * attribute_stride))
					chunk.box = AABB(points[i], Vector3.ZERO) if at == 0 else chunk.box.expand(points[i])
				chunk.indices.append(at)
			chunk.triangles += 1
	for cell: Vector3i in chunks:
		(chunks[cell] as OuterChunk).remap = PackedInt32Array()
	return chunks


## A chunk's surface for the renderer (`cut_outer`): its first member's format, primitive and UV scale; its vertices' bytes (the positions,
## then the normals and tangents, in one buffer; colours and UVs in another); its corners, 16-bit up to 65536 vertices and 32-bit beyond (as
## the renderer reads them); the box of its vertices; no levels of detail.
static func outer_surface(chunk: OuterChunk) -> Dictionary:
	var surface: Dictionary = chunk.template.duplicate()
	var vertex_data: PackedByteArray = chunk.positions.duplicate()
	vertex_data.append_array(chunk.normals)
	surface["vertex_data"] = vertex_data
	if surface.has("attribute_data"):
		surface["attribute_data"] = chunk.attributes
	surface["vertex_count"] = chunk.vertex_count
	var wide: bool = chunk.vertex_count > 65536
	var index_data: PackedByteArray = PackedByteArray()
	index_data.resize(chunk.indices.size() * (4 if wide else 2))
	for i: int in chunk.indices.size():
		if wide:
			index_data.encode_u32(i * 4, chunk.indices[i])
		else:
			index_data.encode_u16(i * 2, chunk.indices[i])
	surface["index_data"] = index_data
	surface["index_count"] = chunk.indices.size()
	surface["aabb"] = chunk.box
	surface.erase("lods")
	return surface


## The outer town's cell of a point of the town's plan (a triangle's middle): (x, z, size in metres), `OUTER_CELL` squares counted from
## `CELL_ORIGIN`, or with `wide` (the Serra) `SERRA_CELL` squares from `SERRA_CELL_ORIGIN`. A point on a cell's edge belongs to the cell beyond.
static func outer_cell_of(point: Vector3, wide: bool) -> Vector3i:
	var size: float = SERRA_CELL if wide else OUTER_CELL
	var origin: Vector2 = SERRA_CELL_ORIGIN if wide else CELL_ORIGIN
	return Vector3i(floori((point.x - origin.x) / size), floori((point.z - origin.y) / size), roundi(size))


## An outer town chunk's node name: `Cell_<x>_<z>`.
static func outer_cell_name(cell: Vector3i) -> String:
	return "Cell_%d_%d" % [cell.x, cell.y]


## The bake's outer town as the manifest keeps it: the rules it is cut by and, per group (in tree order) and cell, its triangles and vertices
## ([triangles, vertices]; a mesh kept whole is listed by its own name with `whole` as its cell).
static func outer_layout(town: Node) -> Dictionary:
	var groups: Dictionary = {}
	var counts: Dictionary = {"chunks": 0, "triangles": 0, "vertices": 0}
	var outer: Node = town.get_node_or_null(OUTER_PATH)
	if outer != null:
		for child: Node in outer.get_children():
			var parts: Array = [child] if child is MeshInstance3D else child.get_children()
			var cells: Dictionary = {}
			for part: Node in parts:
				var mesh: Mesh = (part as MeshInstance3D).mesh if part is MeshInstance3D else null
				if mesh == null or mesh.get_surface_count() == 0:
					continue
				var triangles: int = int(mesh.surface_get_array_index_len(0) / 3.0)
				var vertices: int = mesh.surface_get_array_len(0)
				cells["whole" if part == child else str(part.name)] = [triangles, vertices]
				counts["chunks"] += 1
				counts["triangles"] += triangles
				counts["vertices"] += vertices
			if not cells.is_empty():
				groups[str(child.name)] = cells
	return {
		"origin": [CELL_ORIGIN.x, CELL_ORIGIN.y],
		"cell": OUTER_CELL,
		"serra": SERRA_NAME,
		"serra_origin": [SERRA_CELL_ORIGIN.x, SERRA_CELL_ORIGIN.y],
		"serra_cell": SERRA_CELL,
		"chunks": counts["chunks"],
		"triangles": counts["triangles"],
		"vertices": counts["vertices"],
		"groups": groups,
	}


## The generator's outer town as its bake must keep it (what `town_bake_checks.gd` `compare_outer` checks the bake against), by group
## (`outer_groups`, in order): [{name, whole, wide, members (their names), settings (`outer_settings`), triangles and vertices (its meshes',
## in all), cells: cell name -> {cell, triangles, surface (`outer_surface` of its chunk: `cut_outer`)}; a mesh kept whole: surface (its own)}].
static func outer_records(town: Node) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	for group: Dictionary in outer_groups(town):
		var members: Array = group["members"]
		var record: Dictionary = {"name": group["name"], "whole": group["whole"], "wide": group["wide"], "members": group["member_names"], "settings": group["settings"], "triangles": 0, "vertices": 0, "cells": {}}
		for member: MeshInstance3D in members:
			if member.mesh != null and member.mesh.get_surface_count() > 0:
				record["triangles"] = int(record["triangles"]) + int(member.mesh.surface_get_array_index_len(0) / 3.0)
				record["vertices"] = int(record["vertices"]) + member.mesh.surface_get_array_len(0)
		if bool(group["whole"]):
			var mesh: Mesh = (members[0] as MeshInstance3D).mesh
			record["surface"] = RenderingServer.mesh_get_surface(mesh.get_rid(), 0) if mesh != null and mesh.get_surface_count() > 0 else {}
		else:
			var chunks: Dictionary = cut_outer(members, bool(group["wide"]), town)
			for cell: Vector3i in chunks:
				record["cells"][outer_cell_name(cell)] = {"cell": cell, "triangles": (chunks[cell] as OuterChunk).triangles, "surface": outer_surface(chunks[cell])}
		records.append(record)
	return records


## What keeps a tree part's mesh from being the generator's primitive less only what is never seen (empty: nothing), against that primitive
## (the mesh's `source_primitive`). A sphere keeps the primitive's vertices as they are (positions, normals, tangents, UVs) and its triangles
## in their order, but for those of no area. A cylinder keeps the primitive's bounding box and its side between its two ends (`_cylinder_problems`).
static func lean_problems(mesh: Mesh) -> PackedStringArray:
	var source: PrimitiveMesh = mesh.get_meta(&"source_primitive") as PrimitiveMesh if mesh.has_meta(&"source_primitive") else null
	if source == null:
		return PackedStringArray(["no source_primitive"])
	if mesh.get_surface_count() != 1:
		return PackedStringArray(["%d surfaces" % mesh.get_surface_count()])
	var problems: PackedStringArray = PackedStringArray()
	var lean: Array = mesh.surface_get_arrays(0)
	var whole: Array = source.get_mesh_arrays()
	if not mesh.get_aabb().is_equal_approx(source.get_aabb()):
		problems.append("its box %s, the primitive's %s" % [mesh.get_aabb(), source.get_aabb()])
	if source is SphereMesh:
		for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV]:
			if lean[kind] != whole[kind]:
				problems.append("its vertex array %d is not the primitive's" % kind)
		var points: PackedVector3Array = whole[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = whole[Mesh.ARRAY_INDEX]
		var kept: PackedInt32Array = PackedInt32Array()
		for corner: int in range(0, indices.size(), 3):
			var a: Vector3 = points[indices[corner]]
			if (points[indices[corner + 1]] - a).cross(points[indices[corner + 2]] - a).length() >= TownBlockout.TREE_ZERO_AREA:
				kept.append_array(indices.slice(corner, corner + 3))
		if lean[Mesh.ARRAY_INDEX] != kept:
			problems.append("its triangles are not the primitive's less those of no area")
	elif source is CylinderMesh:
		problems.append_array(_cylinder_problems(lean, whole, (source as CylinderMesh).height * 0.5))
	else:
		problems.append("made from a %s" % source.get_class())
	return problems


## `lean_problems` for a cylinder (`half`: half its height). Its side's corners are the primitive's at its two ends (positions, normals and
## UVs) and the side has the primitive's side's area; every corner the primitive has between its ends lies on that side (on the line from
## its column's foot to its top: the ring there only cut the side in two); at each end, its cap (the triangles facing straight up or down
## there) is the primitive's, or it has none.
static func _cylinder_problems(lean: Array, whole: Array, half: float) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var lean_parts: Dictionary = _cylinder_parts(lean, half)
	var whole_parts: Dictionary = _cylinder_parts(whole, half)
	for corner: String in lean_parts["side_corners"]:
		if not (whole_parts["end_corners"] as Dictionary).has(corner):
			problems.append("a corner of its side the primitive's ends do not have: %s" % corner)
			break
	if not is_equal_approx(float(lean_parts["side_area"]), float(whole_parts["side_area"])):
		problems.append("its side's area %.6f, the primitive's %.6f" % [lean_parts["side_area"], whole_parts["side_area"]])
	for end: String in ["top_cap", "foot_cap"]:
		if not (lean_parts[end] as PackedStringArray).is_empty() and lean_parts[end] != whole_parts[end]:
			problems.append("a %s that is not the primitive's" % end.replace("_", " "))
	var points: PackedVector3Array = whole[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = whole[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = whole[Mesh.ARRAY_TEX_UV]
	for i: int in points.size():
		if absf(normals[i].y) > 0.9999 or absf(absf(points[i].y) - half) < 0.00001:
			continue
		var foot: Vector3 = Vector3.INF
		var top: Vector3 = Vector3.INF
		for j: int in points.size():
			if normals[j] == normals[i] and uvs[j].x == uvs[i].x and absf(absf(points[j].y) - half) < 0.00001:
				if points[j].y > 0.0:
					top = points[j]
				else:
					foot = points[j]
		if not top.is_finite() or not foot.is_finite():
			problems.append("the primitive's corner %s has no column" % points[i])
			break
		var along: Vector3 = (top - foot).normalized()
		var off: float = ((points[i] - foot) - along * (points[i] - foot).dot(along)).length()
		if off > 0.00001:
			problems.append("the primitive's corner %s is %.6f m off its side" % [points[i], off])
			break
	return problems


## A cylinder's arrays in parts: its side's area, its side's corners (as text: position, normal, UV), its corners at its two ends (the same
## text, as keys) and its two caps (each a triangle's corners as text, sorted).
static func _cylinder_parts(arrays: Array, half: float) -> Dictionary:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var corner_text: Callable = func(i: int) -> String: return var_to_str([points[i], normals[i], uvs[i]])
	var side_area: float = 0.0
	var side_corners: Dictionary = {}
	var top_cap: PackedStringArray = PackedStringArray()
	var foot_cap: PackedStringArray = PackedStringArray()
	for corner: int in range(0, indices.size(), 3):
		var triangle: PackedInt32Array = indices.slice(corner, corner + 3)
		var cap: bool = true
		for i: int in triangle:
			cap = cap and absf(normals[i].y) > 0.9999
		if cap:
			var text: String = var_to_str([points[triangle[0]], points[triangle[1]], points[triangle[2]]])
			if points[triangle[0]].y > 0.0:
				top_cap.append(text)
			else:
				foot_cap.append(text)
			continue
		side_area += 0.5 * (points[triangle[1]] - points[triangle[0]]).cross(points[triangle[2]] - points[triangle[0]]).length()
		for i: int in triangle:
			side_corners[corner_text.call(i)] = true
	top_cap.sort()
	foot_cap.sort()
	var end_corners: Dictionary = {}
	for i: int in points.size():
		if absf(absf(points[i].y) - half) < 0.00001:
			end_corners[corner_text.call(i)] = true
	return {"side_area": side_area, "side_corners": side_corners.keys(), "end_corners": end_corners, "top_cap": top_cap, "foot_cap": foot_cap}


## A mesh's triangles, and how many of them have no area (`TownBlockout.TREE_ZERO_AREA`).
static func _triangles_of(mesh: Mesh) -> Vector2i:
	var count: int = 0
	var zero_area: int = 0
	for s: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		for corner: int in range(0, indices.size(), 3):
			count += 1
			var a: Vector3 = points[indices[corner]]
			if (points[indices[corner + 1]] - a).cross(points[indices[corner + 2]] - a).length() < TownBlockout.TREE_ZERO_AREA:
				zero_area += 1
	return Vector2i(count, zero_area)


## A material as text, from its stored properties (textures by their size and pixels, or their own properties): the same for a material and
## its saved and loaded copy, different for any change that shows.
static func material_signature(material: Material) -> String:
	if material == null:
		return "none"
	return "%s:%s" % [material.get_class(), _resource_text(material, 0).md5_text()]


static func _resource_text(resource: Resource, depth: int, skipped: PackedStringArray = []) -> String:
	if resource is Image:
		var image: Image = resource as Image
		return "Image(%dx%d,%d,%s)" % [image.get_width(), image.get_height(), image.get_format(), str(hash(image.get_data()))]
	var parts: PackedStringArray = PackedStringArray([resource.get_class()])
	for property: Dictionary in resource.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_STORAGE == 0:
			continue
		var property_name: String = property["name"]
		if property_name in ["resource_name", "resource_path", "resource_local_to_scene", "resource_scene_unique_id", "script"] or skipped.has(property_name):
			continue
		var value: Variant = resource.get(property_name)
		if value is Resource:
			parts.append("%s=%s" % [property_name, _resource_text(value as Resource, depth + 1) if depth < 4 else (value as Resource).get_class()])
		elif value is Object:
			parts.append("%s=object" % property_name)
		else:
			parts.append("%s=%s" % [property_name, var_to_str(value)])
	return "{%s}" % ",".join(parts)


static func _round3(value: Vector3) -> Array:
	return [snappedf(value.x, 0.0001), snappedf(value.y, 0.0001), snappedf(value.z, 0.0001)]
