extends Node3D
class_name ForestApparition

## Sophia, hanging from a tree in the forest outside the signal tower: the one thing the flash of the third shutter shows (`TowerCameraSequence._final_vision`).
##
## It is built in the real forest, ahead of the window along the line to the distant house, long before the flash, and kept HIDDEN: nothing of it is there in the dark. Built from:
##   - a tree: the nearest of the forest's own trees (the dream intro's Terrain3D instances: `find_tree`) to the chosen place, whose trunk is the anchor; where there is no such tree (a test scene, a bare floor) a plain trunk is made;
##   - a branch, a small bare limb from the trunk (the forest's trees have none at the right height and place) running sideways and a little toward the window, and a rope hanging taut from its tip;
##   - the rigged silhouette (`SilhouetteFigure`, pose `hanging`) at the end of the rope, motionless, seen nearly in profile, the feet clear of the ground. The suspension is meant to be understood at a glance: the rope is pale
##     hemp that catches the flash (the figure is black), it comes straight down from the branch to a knot under the ear and the noose round the neck (`_noose`), and the body hangs from that point (it is moved so that the knot is
##     right under the branch: the weight is under the rope), the head pulled over to the other side and the chin down, the shoulders dropped, the arms and feet hanging (`SilhouetteFigure.loll`);
##   - a couple of leafy twigs (the forest's own foliage meshes) hanging from the branch, between the window and the body, so that vegetation partly covers it;
##   - one cold light (`lamp`) between the window and the tree, that the flash is: it lights the real trunks, branches, leaves and ground round about so that the body is a black shape against lit forest, not alone.
## The silhouette is depth-tested (the real forest in front of it hides what it should), and the whole thing stays hidden until `reveal`, which happens under the flash, and goes again (`conceal`) once the light has gone out, in the dark.
##
## **How much of her is seen** (`exposure`, set with `build`): the flash should not show a whole body. The eye has to find it.
##   - `EXPOSURE_GLIMPSE` (0): only the head fallen forward, the neck under the rope and a shoulder catch the light: the cold rim is kept to the body above the chest (`SilhouetteFigure.set_rim_band`), the pale mist is a small glow
##     behind the head and one shoulder (nothing lit behind the torso or the legs: they are black on black), the flash's light is weaker and higher and reaches less far, and a hanging cluster of leaves from a lower twig of the
##     same branch covers the waist. One arm hangs a little away from the body, limp, the head lolls further: posture is what is recognized.
##   - `EXPOSURE_PARTIAL` (1): the same, with the rim and the glow down to the waist (head, shoulders, the hanging arm, the torso), the legs still lost in the dark.
##   - `EXPOSURE_FULL` (2): as it was first made: the whole body against a large glow, every edge rimmed.

## The forest's own tree assets in the Terrain3D instancer (tree_test, mediun_generic_tree, pitangueira, araucaria) and its foliage ones (big_foliage_01, medium_foliage_02) used for the twigs.
const TREE_IDS: Array[int] = [1, 2, 3, 14]
const FOLIAGE_IDS: Array[int] = [4, 9]
## How far from the chosen place a real tree may be to be used (metres).
const SEARCH_RADIUS: float = 3.4
## ... and how close to the body a trunk may be (so that the body hangs clear of it, from a branch).
const CLEARANCE: float = 1.3
## The model's pelvis above its feet, in the hanging pose (a little less than standing: the feet point), and how far above the pelvis the rope takes the neck.
const PELVIS_ABOVE_FEET: float = 0.93
const NECK_ABOVE_PELVIS: float = 0.62
const BARK: Color = Color(0.2, 0.15, 0.11)
## The rope: pale old hemp (lighter than anything round it, so that a short stretch of it catches the flash), its thickness, and the noose's loop round the neck.
const ROPE: Color = Color(0.52, 0.45, 0.34)
const ROPE_RADIUS: float = 0.017
const NOOSE_RADIUS: float = 0.072
const EXPOSURE_GLIMPSE: int = 0
const EXPOSURE_PARTIAL: int = 1
const EXPOSURE_FULL: int = 2
## For each exposure: [the rim from (m over the pelvis), the rim full at, the glow's size (m), its height over the pelvis, its strength, how far to the side of the body it is (m, toward the hanging arm), the flash's light scale, its reach (m),
## its height over the pelvis, where the leaves in front of her hang (m over the pelvis), their size].
const EXPOSURES: Array = [
	[0.3, 0.72, 2.6, 0.85, 0.5, 0.3, 0.6, 6.5, 1.5, -0.35, 0.22],
	[-0.15, 0.35, 4.0, 0.45, 0.42, 0.15, 0.75, 8.0, 1.0, -0.75, 0.24],
	[-10.0, -9.0, 9.0, 0.2, 0.42, 0.0, 1.0, 10.0, 0.6, 0.0, 0.0],
]

var figure: SilhouetteFigure = null
var lamp: OmniLight3D = null
## The pale mist of the flash behind the body (depth-tested: the trees in front of it hide it), its material and how strong it is at full light.
var mist: MeshInstance3D = null
var mist_material: StandardMaterial3D = null
var mist_strength: float = 0.42
var _full_light: float = 6.0
## What the figure hangs from: the tree's foot in the world, whether it is one of the forest's own, how high the branch is over the ground, and where the rope's top is.
var tree_foot: Vector3 = Vector3.ZERO
var real_tree: bool = false
var rope_top: Vector3 = Vector3.ZERO
## Where the rope meets the noose (the knot, under the ear), once built.
var knot: Vector3 = Vector3.ZERO
var ground_y: float = 0.0
var exposure: int = EXPOSURE_FULL
var _light_scale: float = 1.0


## The nearest of the forest's own trees to `near` (world) that is at least `min_radius` from it, or null. Only the horizontal distance counts.
static func find_tree(tree: SceneTree, near: Vector3, radius: float = SEARCH_RADIUS, min_radius: float = 0.0) -> Variant:
	var best: Variant = null
	var best_distance: float = radius
	for node: Node in tree.root.find_children("*", "Terrain3D", true, false):
		var terrain: Terrain3D = node as Terrain3D
		if terrain == null or terrain.data == null:
			continue

		var region_size: float = float(terrain.region_size) * terrain.vertex_spacing
		for region: Terrain3DRegion in terrain.data.get_regions_active():
			var offset: Vector2 = Vector2(region.location) * region_size
			var instances: Dictionary = region.get_instances()
			for id: int in TREE_IDS:
				if not instances.has(id):
					continue

				var cells: Dictionary = instances[id]
				for cell: Variant in cells:
					for placed: Transform3D in (cells[cell][0] as Array):
						var at: Vector3 = Vector3(placed.origin.x + offset.x, placed.origin.y, placed.origin.z + offset.y)
						var distance: float = Vector2(at.x - near.x, at.z - near.z).length()
						if distance < best_distance and distance >= min_radius:
							best_distance = distance
							best = at
	return best


## The terrain's height at `at` (world), or `fallback` when there is no terrain there.
static func ground_at(tree: SceneTree, at: Vector3, fallback: float) -> float:
	for node: Node in tree.root.find_children("*", "Terrain3D", true, false):
		var terrain: Terrain3D = node as Terrain3D
		if terrain == null or terrain.data == null:
			continue

		var height: float = float(terrain.data.get_height(at))
		if not is_nan(height):
			return height

	return fallback


## Builds it in the world: `eye` is the window's view, `forward` the horizontal direction to the house, `distance` how far ahead the body hangs, `lateral` how far to the side of that line (negative: left), `ground_fallback` the
## ground's height when there is no terrain, `feet_above_ground` how high the body hangs and `rope_length` how long the rope is (the branch is that much higher than the neck). The branch runs to it from the nearest tree trunk that
## is clear of it (the forest's own when there is one, a plain one otherwise). Must be inside the tree.
func build(eye: Vector3, forward: Vector3, distance: float, lateral: float, ground_fallback: float, feet_above_ground: float, rope_length: float, how_much: int = EXPOSURE_FULL) -> void:
	exposure = clampi(how_much, EXPOSURE_GLIMPSE, EXPOSURE_FULL)
	var look: Array = EXPOSURES[exposure]
	_light_scale = float(look[6])
	var flat: Vector3 = Vector3(forward.x, 0.0, forward.z).normalized()
	var across: Vector3 = flat.cross(Vector3.UP)
	var body_at: Vector3 = eye + flat * distance + across * lateral
	var found: Variant = find_tree(get_tree(), body_at, SEARCH_RADIUS, CLEARANCE)
	real_tree = found != null
	if real_tree:
		tree_foot = found as Vector3
		ground_y = tree_foot.y
	else:
		# A plain trunk, to the side of the body.
		ground_y = ground_at(get_tree(), body_at, ground_fallback)
		tree_foot = Vector3(body_at.x, ground_y, body_at.z) + across * 1.9
	# (The ground under the body, which can be a little different from the trunk's.)
	ground_y = ground_at(get_tree(), body_at, ground_y)

	var bark: StandardMaterial3D = StandardMaterial3D.new()
	bark.albedo_color = BARK
	bark.roughness = 0.95
	# The body: pelvis so that the feet are `feet_above_ground` over the ground, the neck's rope `rope_length` under the branch.
	var pelvis_y: float = ground_y + feet_above_ground + PELVIS_ABOVE_FEET
	var branch_y: float = pelvis_y + NECK_ABOVE_PELVIS + rope_length
	# The branch: from the trunk's axis to over the body, rising a touch.
	var over: Vector3 = Vector3(body_at.x - tree_foot.x, 0.0, body_at.z - tree_foot.z)
	var branch_direction: Vector3 = over.normalized()
	var side: float = signf(across.dot(branch_direction)) if absf(across.dot(branch_direction)) > 0.01 else 1.0
	var start: Vector3 = Vector3(tree_foot.x, branch_y - 0.12, tree_foot.z)
	var tip: Vector3 = Vector3(body_at.x, branch_y + 0.08, body_at.z)
	rope_top = tip
	if not real_tree:
		_limb(Vector3(tree_foot.x, ground_y - 0.1, tree_foot.z), Vector3(tree_foot.x, branch_y + 1.6, tree_foot.z), 0.34, 0.2, bark)
	_limb(start, tip, 0.15, 0.04, bark)
	# A short side twig, so that the branch does not read as a pole.
	_limb(start + branch_direction * over.length() * 0.5 + Vector3.UP * 0.05, start + branch_direction * over.length() * 0.75 + across * side * 0.2 + Vector3.UP * 0.6, 0.045, 0.015, bark)
	# The figure: seen nearly in profile, its face turned a little toward the window, the head pulled over and down by the noose.
	figure = SilhouetteFigure.new()
	figure.name = "Figure"
	figure.pose = &"hanging"
	add_child(figure)
	if exposure != EXPOSURE_FULL:
		figure.loll()
	var facing: Basis = Basis.looking_at(flat, Vector3.UP) * Basis(Vector3.UP, deg_to_rad(66.0 * side))
	figure.global_transform = Transform3D(facing, Vector3(rope_top.x, pelvis_y, rope_top.z))
	# The knot is under the ear on the side the head is pulled away from; the body is moved (level) so that the knot is right under the branch's tip: it hangs from there.
	knot = _knot_point()
	figure.global_position += Vector3(rope_top.x - knot.x, 0.0, rope_top.z - knot.z)
	knot = _knot_point()
	# The rope, taut, straight down from the branch to the knot, and the noose round the neck.
	var hemp: StandardMaterial3D = StandardMaterial3D.new()
	hemp.albedo_color = ROPE
	hemp.roughness = 1.0
	_limb(rope_top + Vector3.UP * 0.03, knot, ROPE_RADIUS, ROPE_RADIUS, hemp)
	_noose(hemp)
	figure.set_rim(0.5, Color(0.3, 0.36, 0.42), 3.0)
	figure.set_rim_band(pelvis_y + float(look[0]), pelvis_y + float(look[1]))
	figure.material.render_priority = 1
	# Leafy twigs from the forest's own foliage, hanging in front of the body.
	_twigs(tip, flat, across, side)
	if exposure != EXPOSURE_FULL:
		_waist_leaves(tip, flat, across, side, pelvis_y + float(look[9]), float(look[10]), bark)
	# The flash: a cold light between the window and the tree, a little above the body, reaching the trunk, the leaves and the ground about it.
	lamp = OmniLight3D.new()
	lamp.name = "Flash"
	lamp.light_color = Color(0.78, 0.86, 1.0)
	lamp.light_energy = 0.0
	lamp.omni_range = float(look[7])
	lamp.omni_attenuation = 1.2
	lamp.light_specular = 0.2
	lamp.light_volumetric_fog_energy = 0.0
	lamp.shadow_enabled = false
	add_child(lamp)
	lamp.global_position = Vector3(rope_top.x, pelvis_y + float(look[8]), rope_top.z) - flat * 3.2 - across * side * 0.4
	mist_strength = float(look[4])
	_make_mist(Vector3(rope_top.x, pelvis_y + float(look[3]), rope_top.z) + flat * 3.5 + across * side * float(look[5]), float(look[2]))
	visible = false


## The bone `bone_name`'s origin in the world (the posed figure).
func _bone_world(bone_name: String) -> Vector3:
	var skeleton: Skeleton3D = figure.skeleton
	var bone: int = skeleton.find_bone(SilhouetteFigure.PREFIX + bone_name)
	if bone < 0:
		return figure.global_position + Vector3.UP * NECK_ABOVE_PELVIS
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin


## Where the knot sits: at the top of the neck, under the ear on the side away from where the head has fallen (the rope pulls up on that side), a little behind.
func _knot_point() -> Vector3:
	var neck: Vector3 = _bone_world("Neck")
	var head: Vector3 = _bone_world("Head")
	var right: Vector3 = figure.global_basis.x.normalized()
	var lean: float = signf((head - neck).dot(right))
	if lean == 0.0:
		lean = 1.0
	var back: Vector3 = -figure.global_basis.z.normalized()
	return head.lerp(neck, 0.2) - right * lean * NOOSE_RADIUS * 0.9 + back * 0.02 + Vector3.UP * 0.03


## The noose: a loop of the same rope round the neck, tilted up toward the knot (the rope pulls it there), and the knot itself, a thick wrap.
func _noose(hemp: Material) -> void:
	var neck: Vector3 = _bone_world("Neck").lerp(_bone_world("Head"), 0.45)
	var loop: TorusMesh = TorusMesh.new()
	loop.inner_radius = NOOSE_RADIUS - ROPE_RADIUS * 1.6
	loop.outer_radius = NOOSE_RADIUS
	loop.rings = 16
	loop.ring_segments = 6
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.name = "Noose"
	ring.mesh = loop
	ring.material_override = hemp
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	# Its plane: level round the neck, then tipped so that its high side is the knot's.
	var middle: Vector3 = Vector3(neck.x, (neck.y + knot.y) * 0.5 - 0.02, neck.z)
	var to_knot: Vector3 = (knot - middle)
	var flat_to_knot: Vector3 = Vector3(to_knot.x, 0.0, to_knot.z)
	var tilt_axis: Vector3 = Vector3.UP.cross(flat_to_knot).normalized() if flat_to_knot.length() > 0.001 else Vector3.RIGHT
	ring.global_transform = Transform3D(Basis(tilt_axis, deg_to_rad(-28.0)), middle + flat_to_knot.normalized() * 0.005)
	var wrap: CylinderMesh = CylinderMesh.new()
	wrap.top_radius = ROPE_RADIUS * 1.9
	wrap.bottom_radius = ROPE_RADIUS * 2.1
	wrap.height = 0.07
	wrap.radial_segments = 6
	wrap.rings = 1
	var tie: MeshInstance3D = MeshInstance3D.new()
	tie.name = "Knot"
	tie.mesh = wrap
	tie.material_override = hemp
	tie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tie)
	tie.global_position = knot + Vector3.DOWN * 0.01


## A tapered limb from `from` to `to` (world): a cylinder, thick end at `from`.
func _limb(from: Vector3, to: Vector3, radius_from: float, radius_to: float, material: Material) -> void:
	var length: float = from.distance_to(to)
	if length < 0.01:
		return

	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.bottom_radius = radius_from
	mesh.top_radius = radius_to
	mesh.height = length
	mesh.radial_segments = 6
	mesh.rings = 1
	var limb: MeshInstance3D = MeshInstance3D.new()
	limb.mesh = mesh
	limb.material_override = material
	limb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(limb)
	var up: Vector3 = (to - from).normalized()
	var axis: Vector3 = Vector3.UP.cross(up)
	var turn: Basis = Basis.IDENTITY
	if axis.length() > 0.0001:
		turn = Basis(axis.normalized(), Vector3.UP.angle_to(up))
	elif up.y < 0.0:
		turn = Basis(Vector3.RIGHT, PI)
	limb.global_transform = Transform3D(turn, (from + to) * 0.5)


## Two clusters of the forest's own foliage hanging from the branch between the window and the body.
func _twigs(tip: Vector3, flat: Vector3, across: Vector3, side: float) -> void:
	var meshes: Array[Mesh] = []
	for node: Node in get_tree().root.find_children("*", "Terrain3D", true, false):
		var terrain: Terrain3D = node as Terrain3D
		if terrain == null or terrain.assets == null:
			continue

		for id: int in FOLIAGE_IDS:
			var asset: Terrain3DMeshAsset = terrain.assets.get_mesh_asset(id)
			if asset != null and asset.get_mesh(0) != null:
				meshes.append(asset.get_mesh(0))
		break

	if meshes.is_empty():
		return

	var spots: Array[Vector3] = [
		tip - flat * 0.55 - across * side * 0.5 + Vector3.DOWN * 0.15,
		tip - flat * 0.9 - across * side * 1.0 + Vector3.DOWN * 0.7,
	]
	for i: int in spots.size():
		var cluster: MeshInstance3D = MeshInstance3D.new()
		cluster.mesh = meshes[i % meshes.size()]
		cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cluster)
		# (Hanging leaves: the mesh turned over, its stem at the branch.)
		cluster.global_transform = Transform3D(Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, deg_to_rad(70.0 * float(i))) * Basis.from_scale(Vector3.ONE * 0.45), spots[i])


## The pale mist the flash lights in the air behind the body, a soft round glow that always faces the window: what makes the black shape readable against the forest. Depth-tested, so the trunks and branches in front of it cut it.
func _make_mist(at: Vector3, size: float = 9.0) -> void:
	var glow: Image = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y: int in 128:
		for x: int in 128:
			var d: float = Vector2(float(x) - 63.5, float(y) - 63.5).length() / 64.0
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			glow.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	mist_material = StandardMaterial3D.new()
	mist_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mist_material.disable_fog = true
	mist_material.render_priority = -1
	mist_material.albedo_texture = ImageTexture.create_from_image(glow)
	mist_material.albedo_color = Color(0.46, 0.58, 0.55, 0.0)
	mist = MeshInstance3D.new()
	mist.name = "Mist"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size, size)
	mist.mesh = quad
	mist.material_override = mist_material
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)
	mist.global_position = at


## The cold light's strength (0: out), and the mist with it.
func set_light(energy: float) -> void:
	if lamp != null:
		lamp.light_energy = energy * _light_scale
	if mist_material != null:
		mist_material.albedo_color.a = clampf(energy / _full_light, 0.0, 1.0) * mist_strength


## Shown, under the flash.
func reveal(energy: float) -> void:
	visible = true
	set_light(energy)


## Gone, in the dark: the light is put out first (the caller fades it) and then everything is hidden.
func conceal() -> void:
	set_light(0.0)
	visible = false


## A thin twig down from the branch, toward the window, and a small cluster of the forest's leaves at its end, at `hang_y` in front of the body (the hips, or the knees): what is under the chest is behind leaves and in the dark.
func _waist_leaves(tip: Vector3, flat: Vector3, across: Vector3, side: float, hang_y: float, size: float, bark: Material) -> void:
	var meshes: Array[Mesh] = []
	for node: Node in get_tree().root.find_children("*", "Terrain3D", true, false):
		var terrain: Terrain3D = node as Terrain3D
		if terrain == null or terrain.assets == null:
			continue
		for id: int in FOLIAGE_IDS:
			var asset: Terrain3DMeshAsset = terrain.assets.get_mesh_asset(id)
			if asset != null and asset.get_mesh(0) != null:
				meshes.append(asset.get_mesh(0))
		break
	var hang: Vector3 = Vector3(tip.x, hang_y, tip.z) - flat * 0.7 - across * side * 0.08
	var root: Vector3 = tip - flat * 0.35 - across * side * 0.25 + Vector3.DOWN * 0.1
	_limb(root, hang + Vector3.UP * 0.25, 0.03, 0.01, bark)
	if meshes.is_empty():
		return
	var cluster: MeshInstance3D = MeshInstance3D.new()
	cluster.name = "WaistLeaves"
	cluster.mesh = meshes[0]
	cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cluster)
	cluster.global_transform = Transform3D(Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, deg_to_rad(25.0)) * Basis.from_scale(Vector3.ONE * size), hang + Vector3.UP * 0.2)
