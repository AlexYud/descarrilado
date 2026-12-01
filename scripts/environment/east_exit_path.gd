extends Node
class_name EastExitPath

## The fig tree clearing's way out to the signal cabin, made easier to find without drawing anything on the screen: the worn dirt of the path is made continuous where the clearing meets it (the terrain's own
## dirt texture, painted along the way the path already takes) and the small plants that grew over that dirt (grass tufts, leaves) are taken off it. There is no sign, post or marker of any kind: the way is found by its
## shape. Nothing is saved: the authored terrain stays as it is and all of it exists only in the running game (like `GroundClutter`).
## A scene without the terrain (a test) gets nothing. No arrow, no marker.
##
## **The fire's glow.** The camp's fire lights the clearing's floor out to about 8 m and the trail leaves the clearing at 7 to 9 m: past the rim the way was pure black, with the flashlight on or off. One faint warm light (`PathGlow`, no shadows, nothing
## visible of its own) is hung over the first stretch of the way as the fire's light would fall through the gap in the trees: it is the fire's own, so it follows the fire (its flicker and what the camp's mood takes from it) and is out when the
## fire is out (the finale's darkness is untouched). It shows the ground of the way and the shape of the opening; it points nowhere.
##
## **What is seen from where.** The fig tree stands between the memory table and the mouth of the trail, so from the table the mouth itself is hidden: what is seen there is the worn track that leaves the fire's side of the camp (`WAY`'s first points) and passes south of the trunk (a second, small
## glow, `TrackGlow`, brings it out of the floor's colour), and as soon as the player steps aside the mouth: a dark gap, its ground paler than the leaves, between two walls of lit foliage (the taller plants are taken off the first stretch so that the gap is open, the ones beside it stay).

## The way, in the clearing's frame (x east, z south): from the camp's floor (the worn track that leaves the fire's side and passes south of the fig tree, which hides the mouth of the trail from the memory table: from there it is the track that is seen) to the clearing's rim and on to where the path meets the loop's east leg. It follows the path's own cells.
const WAY: Array[Vector2] = [
	Vector2(2.2, 1.9), Vector2(3.8, 1.2), Vector2(5.2, 0.2), Vector2(6.5, -1.0), Vector2(10.0, -0.5), Vector2(14.0, -0.5), Vector2(17.0, 0.0), Vector2(20.0, 1.0), Vector2(22.5, 2.0),
	Vector2(24.5, 3.5), Vector2(26.0, 5.0), Vector2(27.0, 7.0), Vector2(27.5, 9.5), Vector2(27.8, 12.0),
]
const DIRT_ID: int = 1
## The lighter ground mixed into the worn middle of the way (pine needle mulch: a paler brown than the leaf litter and the moss round it), so that a flashlight beam on it reads as a path and not as one more patch of ground.
const WORN_ID: int = 5
## Small plants (the terrain's mesh asset ids: leaves, grass tufts) taken off the way.
const SMALL_PLANT_IDS: Array[int] = [5, 6, 9, 11, 12]
## The taller plants (big and tall foliage, kelp) taken off the way's first stretch as well, so that the way is open for the eye (the ones beside it stay: they are the walls of the gap).
const TALL_PLANT_IDS: Array[int] = [0, 4, 7, 10, 13]
## How far along the way (metres from the rim) the taller plants are cleared.
@export var open_length: float = 17.0

@export var half_width: float = 1.4
## The glow over the way: where it hangs (clearing frame), how strong it is at the fire's full light, and how far it reaches.
@export var glow_at: Vector3 = Vector3(8.5, 1.5, -0.5)
@export var glow_energy: float = 1.8
@export var glow_range: float = 11.0
## The second, small glow over the worn track on the camp's floor (where the fire's own light is already strong: it only brings the track out of the floor's colour), and where it hangs.
@export var track_glow_energy: float = 0.7
@export var track_glow_at: Vector3 = Vector3(4.6, 1.0, 0.7)
@export var track_glow_range: float = 4.5
## How much of the paler ground shows in the worn middle (0 to 0.45: past 0.5 the cell would no longer count as path dirt).
@export_range(0.0, 0.45, 0.01) var worn_blend: float = 0.3
@export var soft_edge: float = 0.55
## Whether the way is worn into the terrain at run time (its dirt painted, its small plants taken off). Off in the dream intro: the worn way and its cleared plants are baked into the terrain at
## both camp sites (`tools/build_two_clearings.gd`), so the camp can stand at either without editing the terrain while it is played; only the glows are made here.
@export var wear_ground: bool = true
@export var clear_plants: bool = true
## The instancer's brush size (it removes inside about 0.4 of it).
@export var brush_size: float = 3.0

## How many path cells were worn / how many brush strokes cleared plants (for the tests).
var painted: int = 0
var glow: OmniLight3D = null
var track_glow: OmniLight3D = null
var cleared_strokes: int = 0


func _ready() -> void:
	_build.call_deferred()


func _build() -> void:
	var parent: Node3D = get_parent() as Node3D
	if parent == null:
		return

	_build_glow(parent)
	await get_tree().create_timer(1.2).timeout
	var terrain: Terrain3D = _find_terrain()
	if terrain == null or terrain.data == null:
		return

	if not wear_ground:
		return

	_wear_the_way(parent, terrain)
	if clear_plants:
		_clear_small_plants(parent, terrain)
		# The terrain rebuilds the instance groups it took plants out of: they are given the wind's material again.
		for wait: int in 3:
			await get_tree().physics_frame
			for wind: Node in get_tree().root.find_children("*", "VegetationWind", true, false):
				(wind as VegetationWind).refresh_instances()


func _build_glow(parent: Node3D) -> void:
	track_glow = _make_glow(parent, "TrackGlow", track_glow_at, track_glow_range)
	glow = _make_glow(parent, "PathGlow", glow_at, glow_range)
	set_process(true)


func _make_glow(parent: Node3D, glow_name: String, at: Vector3, reach: float) -> OmniLight3D:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.name = glow_name
	lamp.light_color = Color(1.0, 0.58, 0.28)
	lamp.light_energy = 0.0
	lamp.omni_range = reach
	lamp.shadow_enabled = false
	lamp.light_specular = 0.0
	lamp.light_volumetric_fog_energy = 0.0
	lamp.distance_fade_enabled = false
	parent.add_child(lamp)
	lamp.position = at
	return lamp


## The glow is the fire's: it takes the fire's own light (flicker, dimming, out when it is out).
func _process(_delta: float) -> void:
	if glow == null or not is_instance_valid(glow) or track_glow == null:
		return

	var sequence: FigClearingSequence = null
	var node: Node = get_parent()
	while node != null and sequence == null:
		sequence = node as FigClearingSequence
		node = node.get_parent()

	var fire: CampfireFire = sequence.fire if sequence != null else null
	if fire == null or not is_instance_valid(fire) or not fire.is_lit or fire.light == null:
		glow.visible = false
		track_glow.visible = false
		return

	var level: float = clampf(fire.light.light_energy / maxf(fire.light_energy_lit, 0.01), 0.0, 1.6)
	glow.visible = true
	glow.light_energy = glow_energy * level
	track_glow.visible = true
	track_glow.light_energy = track_glow_energy * level


func _ground(terrain: Terrain3D, world: Vector3) -> float:
	if terrain == null or terrain.data == null:
		return world.y

	var height: float = terrain.data.get_height(world)
	return world.y if is_nan(height) else height


## The dirt of the path is carried along the way: full in the middle, thinning to the edges (the ground there keeps whatever it had).
func _wear_the_way(parent: Node3D, terrain: Terrain3D) -> void:
	var data: Terrain3DData = terrain.data
	_wear_one(parent, data, WAY)
	data.update_maps(Terrain3DRegion.TYPE_CONTROL, true, false)


func _wear_one(parent: Node3D, data: Terrain3DData, way: Array) -> void:
	for i: int in way.size() - 1:
		var from: Vector2 = way[i]
		var to: Vector2 = way[i + 1]
		var length: float = from.distance_to(to)
		var across: Vector2 = (to - from).normalized().orthogonal()
		var steps: int = maxi(int(ceil(length / 0.5)), 1)
		for step: int in steps + 1:
			var centre: Vector2 = from.lerp(to, float(step) / float(steps))
			for lane: int in range(-4, 5):
				var lateral: float = float(lane) * 0.4
				var weight: float = 1.0 - smoothstep(half_width - soft_edge, half_width + soft_edge, absf(lateral))
				if weight <= 0.05:
					continue

				var at: Vector2 = centre + across * lateral
				var world: Vector3 = parent.to_global(Vector3(at.x, 0.0, at.y))
				if is_nan(data.get_height(world)):
					continue

				data.set_control_auto(world, false)
				if weight > 0.5:
					# The very middle is paler (worn by feet): the pale ground is its base with a little dirt over it. The rest of the way is the path's own dirt.
					var core: bool = absf(lateral) < half_width * 0.55
					data.set_control_base_id(world, WORN_ID if core else DIRT_ID)
					data.set_control_overlay_id(world, DIRT_ID)
					data.set_control_blend(world, worn_blend if core else 0.0)
				else:
					var current: Vector3 = data.get_texture_id(world)
					if int(current.x) != DIRT_ID:
						data.set_control_base_id(world, DIRT_ID)
					data.set_control_blend(world, minf(current.z, 0.35))

				painted += 1


## The small plants on the worn dirt are taken off it (the taller ferns and bushes beside it stay: they are what frames the way).
func _clear_small_plants(parent: Node3D, terrain: Terrain3D) -> void:
	var instancer: Terrain3DInstancer = terrain.get_instancer()
	if instancer == null:
		return

	var travelled: float = 0.0
	for i: int in WAY.size() - 1:
		var from: Vector2 = WAY[i]
		var to: Vector2 = WAY[i + 1]
		var length: float = from.distance_to(to)
		var steps: int = maxi(int(ceil(length / 1.2)), 1)
		for step: int in steps + 1:
			var at: Vector2 = from.lerp(to, float(step) / float(steps))
			var world: Vector3 = parent.to_global(Vector3(at.x, 0.0, at.y))
			world.y = _ground(terrain, world)
			var ids: Array[int] = SMALL_PLANT_IDS.duplicate()
			if travelled <= open_length:
				ids.append_array(TALL_PLANT_IDS)
			for id: int in ids:
				instancer.remove_instances(world, {"asset_id": id, "size": brush_size, "strength": 1.0, "slope": Vector2(0.0, 90.0), "modifier_alt": false, "modifier_ctrl": true})
				cleared_strokes += 1

			travelled += length / float(steps)


func _find_terrain() -> Terrain3D:
	if not is_inside_tree():
		return null

	for node: Node in get_tree().root.find_children("*", "Terrain3D", true, false):
		return node as Terrain3D

	return null
