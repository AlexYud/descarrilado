extends Node
class_name GroundClutter

## Roughens the forest floor round the fig tree clearing: a scatter of small grass tufts, fallen leaves, little flowers and small stones (the terrain's own mesh assets, instanced by the
## Terrain3D instancer, so they cost a few draws), between `inner_radius` and `outer_radius` of the clearing's centre. Nothing is saved: the authored terrain data stays as it is and the
## clutter exists only in the running game, like the vegetation's wind. A scene without the terrain (a test) gets nothing.

## Mesh asset ids in the dream intro's terrain (see its `Terrain3DAssets`).
const LEAVES_ID: int = 5
const FLOWER_IDS: Array[int] = [8, 20]
const TUFT_IDS: Array[int] = [11, 12]
const STONE_IDS: Array[int] = [17, 18]
## The terrain texture slot of the path's dirt.
const PATH_TEXTURE_ID: int = 1

@export var inner_radius: float = 8.5
@export var outer_radius: float = 26.0
## Per square metre.
@export var tuft_density: float = 3.0
@export var leaf_density: float = 1.4
@export var flower_density: float = 0.0
@export var stone_density: float = 0.07
@export var seed_value: int = 20261116

var added: int = 0


func _ready() -> void:
	_scatter.call_deferred()


func _scatter() -> void:
	await get_tree().create_timer(1.0).timeout
	var terrain: Terrain3D = _find_terrain()
	var centre_node: Node3D = get_parent() as Node3D
	if terrain == null or centre_node == null or terrain.get_instancer() == null:
		return

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var centre: Vector3 = centre_node.global_position
	var area: float = PI * (outer_radius * outer_radius - inner_radius * inner_radius)
	var batches: Dictionary = {}
	_fill(terrain, rng, centre, int(area * tuft_density), TUFT_IDS, Vector2(0.35, 0.95), batches)
	_fill(terrain, rng, centre, int(area * leaf_density), [LEAVES_ID], Vector2(0.2, 0.42), batches)
	_fill(terrain, rng, centre, int(area * flower_density), FLOWER_IDS, Vector2(0.6, 1.0), batches)
	_fill(terrain, rng, centre, int(area * stone_density), STONE_IDS, Vector2(0.1, 0.28), batches)
	var instancer: Terrain3DInstancer = terrain.get_instancer()
	for id: int in batches:
		var batch: Dictionary = batches[id]
		instancer.add_transforms(id, batch["transforms"], batch["colors"])
		added += (batch["transforms"] as Array).size()


func _fill(terrain: Terrain3D, rng: RandomNumberGenerator, centre: Vector3, count: int, ids: Array[int], scale_range: Vector2, batches: Dictionary) -> void:
	for _i: int in count:
		var angle: float = rng.randf() * TAU
		var distance: float = sqrt(rng.randf_range(inner_radius * inner_radius, outer_radius * outer_radius))
		var at: Vector3 = centre + Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
		var height: float = terrain.data.get_height(at)
		if is_nan(height):
			continue

		at.y = height
		var normal: Vector3 = terrain.data.get_normal(at)
		if normal.y < 0.8:
			continue

		# The trail stays bare: nothing is scattered over the path's dirt (it is what shows the way out of the clearing).
		if _is_path(terrain, at):
			continue

		var id: int = ids[rng.randi() % ids.size()]
		var size: float = rng.randf_range(scale_range.x, scale_range.y)
		var basis: Basis = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
		var tint: float = rng.randf_range(0.8, 1.0)
		if not batches.has(id):
			batches[id] = {"transforms": [] as Array[Transform3D], "colors": PackedColorArray()}

		(batches[id]["transforms"] as Array[Transform3D]).append(Transform3D(basis, at))
		(batches[id]["colors"] as PackedColorArray).append(Color(tint, tint, tint, 1.0))


## The path's dirt: the cell's dirt is what shows (the base when the overlay is weak, the overlay when it is strong).
static func _is_path(terrain: Terrain3D, at: Vector3) -> bool:
	var ids: Vector3 = terrain.data.get_texture_id(at)
	if ids.z < 0.5:
		return int(ids.x) == PATH_TEXTURE_ID

	return int(ids.y) == PATH_TEXTURE_ID and ids.z > 0.85


func _find_terrain() -> Terrain3D:
	for node: Node in get_tree().root.find_children("*", "Terrain3D", true, false):
		return node as Terrain3D

	return null
