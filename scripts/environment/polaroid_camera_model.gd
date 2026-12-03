extends RefCounted
class_name PolaroidCameraModel

## Sophia's instant camera, built in code: the plain box camera of the eighties (a cream housing that slopes away to the back over a
## dark film compartment, a black faceplate with the lens in a ribbed barrel, the flash bar and the viewfinder above it, a red shutter
## button, the coloured stripe down the front, the slot the print comes out of, a neck strap), and the same camera broken (`build_broken`:
## the housing cracked and skewed on its base, the film door sprung, the lens barrel knocked off its seat and the flash bar and a few
## chips of plastic as loose pieces), and one piece of it on its own (`build_fragment`: the cracked lens ring still caught in a shard of the faceplate, the one the altered camp's lockbox holds).
##
## Its own frame: metres, the camera stands on y 0, its front (the lens) faces +Z, its middle is on the Y axis. About 12 cm wide, 10 cm
## tall and 15 cm deep. Meshes only: no collision, no light, no interaction (the tower's sequence owns those).

const WIDTH: float = 0.118
const DEPTH: float = 0.15
const BASE_HEIGHT: float = 0.027
const HEIGHT: float = 0.1
## Where the print comes out: the slot in the film compartment's front edge, and a print's size.
const SLOT_AT: Vector3 = Vector3(0.0, 0.012, 0.076)
const PRINT_SIZE: Vector2 = Vector2(0.088, 0.107)
## The eyepiece: the back window of the viewfinder's tunnel (the camera's own frame), and how far behind it the eye is put (metres): the player's view is aligned to this and never goes nearer, so that it never passes through the camera's body.
const EYEPIECE_AT: Vector3 = Vector3(0.036, 0.096, -0.0204)
const EYE_RELIEF: float = 0.045

const CREAM: Color = Color(0.83, 0.8, 0.72)
const DARK: Color = Color(0.11, 0.11, 0.125)
const FACE: Color = Color(0.06, 0.06, 0.068)
const STRIPE: Array[Color] = [Color(0.78, 0.12, 0.1), Color(0.86, 0.42, 0.08), Color(0.88, 0.72, 0.1), Color(0.2, 0.55, 0.22), Color(0.12, 0.3, 0.62)]


## The camera, whole, under `root`.
static func build_intact(root: Node3D) -> void:
	_clear(root)
	var materials: Dictionary = _materials()
	var body: Node3D = _group(root, "Body")
	_base(body, materials, 0.0)
	var housing: Node3D = _group(body, "Housing")
	_housing(housing, materials)
	_lens(_group(housing, "Lens"), materials, true)
	_flash(_group(housing, "Flash"), materials)
	_strap(body, materials, false)
	FigClearingProps._merge_by_material(root, [], false)
	# The eyepiece as a marker (not drawn): where the eye is brought to look through the viewfinder.
	var eyepiece: Marker3D = Marker3D.new()
	eyepiece.name = "Eyepiece"
	eyepiece.position = EYEPIECE_AT
	root.add_child(eyepiece)


## The camera, broken, lying under `root` as it came to rest (still upright on its base, skewed). Returns its loose pieces (children of
## `root`, at the camera, for the scene to scatter): the flash bar, the lens's front ring (cracked), two chips of the housing and the film compartment's casing.
static func build_broken(root: Node3D) -> Array[Node3D]:
	_clear(root)
	var materials: Dictionary = _materials()
	var body: Node3D = _group(root, "Body")
	# The film door has sprung: the front of the base hangs open.
	_base(body, materials, 24.0)
	# The housing has come off its seat at the front and sits crooked on the base.
	var housing: Node3D = _group(body, "Housing")
	housing.position = Vector3(0.004, 0.006, -0.003)
	housing.rotation_degrees = Vector3(-7.0, 5.0, 3.5)
	_housing(housing, materials)
	_cracks(housing, materials)
	# The barrel is pushed in and tilted; its front ring and glass are gone (a loose piece).
	var lens: Node3D = _group(housing, "Lens")
	lens.position = Vector3(-0.006, -0.004, -0.007)
	lens.rotation_degrees = Vector3(14.0, -11.0, 0.0)
	_lens(lens, materials, false)
	_strap(body, materials, true)
	FigClearingProps._merge_by_material(body, [], false)

	var pieces: Array[Node3D] = []
	var flash: Node3D = _group(root, "PieceFlash")
	_flash(flash, materials)
	# (Built where it sat on the housing; re-centred so that it turns about its own middle when it is scattered.)
	_recentre(flash, Vector3(-0.026, 0.083, 0.046))
	pieces.append(flash)
	var ring: Node3D = _group(root, "PieceLensRing")
	_lens_ring(ring, materials)
	ring.position = Vector3(0.0, 0.056, 0.07)
	pieces.append(ring)
	for i: int in 2:
		var chip: Node3D = _group(root, "PieceChip%d" % i)
		HouseProps.add_box(chip, "Chip", Vector3(0.028 - 0.008 * float(i), 0.004, 0.019 + 0.006 * float(i)), Vector3.ZERO, materials["cream"], Vector3(0.0, 23.0 + 40.0 * float(i), 0.0))
		chip.position = Vector3(0.03 - 0.06 * float(i), 0.09, 0.02)
		pieces.append(chip)
	# The casing of the film compartment, come off: a plate the size of the door that hangs open at the camera's front, with its latch.
	var casing: Node3D = _group(root, "PieceCasing")
	HouseProps.add_box(casing, "Plate", Vector3(WIDTH + 0.002, BASE_HEIGHT - 0.001, 0.05), Vector3.ZERO, materials["dark"])
	HouseProps.add_box(casing, "Latch", Vector3(0.016, 0.004, 0.006), Vector3(0.036, BASE_HEIGHT * 0.5, 0.022), materials["silver"])
	HouseProps.add_box(casing, "Lip", Vector3(0.094, 0.002, 0.002), Vector3(0.0, 0.0, 0.026), materials["silver"])
	casing.position = Vector3(0.0, 0.01, 0.2)
	pieces.append(casing)
	for piece: Node3D in pieces:
		FigClearingProps._merge_by_material(piece, [], false)
	return pieces


## One piece of the broken camera on its own, lying under `root` (its own frame: on y 0, about 8 by 5 cm): the lens's front ring with its cracked glass (the very piece the throw knocks off, `_lens_ring`), still caught
## in a jagged shard of the black faceplate with the stripe's colours across its lower edge (the shard the broken camera is missing, `_cracks`), and a chip of the cream housing beside it. Small enough for the lockbox,
## and recognizably that camera.
static func build_fragment(root: Node3D) -> void:
	_clear(root)
	var materials: Dictionary = _materials()
	var shard: Node3D = _group(root, "Shard")
	shard.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	shard.position = Vector3(0.0, 0.0016, 0.0)
	# The shard: three plates at angles to each other make its broken outline (the faceplate's black, 3 mm thick, lying flat, face up).
	HouseProps.add_box(shard, "PlateA", Vector3(0.05, 0.034, 0.003), Vector3.ZERO, materials["face"])
	HouseProps.add_box(shard, "PlateB", Vector3(0.026, 0.022, 0.003), Vector3(0.026, -0.008, 0.0), materials["face"], Vector3(0.0, 0.0, 27.0))
	HouseProps.add_box(shard, "PlateC", Vector3(0.022, 0.018, 0.003), Vector3(-0.025, 0.006, 0.0), materials["face"], Vector3(0.0, 0.0, -21.0))
	# The lower lip of the face, below the barrel, with the stripe's colours across it, snapped off short at one end.
	HouseProps.add_box(shard, "PlateD", Vector3(0.042, 0.016, 0.003), Vector3(-0.002, -0.033, 0.0), materials["face"], Vector3(0.0, 0.0, -4.0))
	_stripe(shard, materials, Vector3(-0.004, -0.035, 0.0018), 0.006)
	# The base of the barrel still on it, and the cracked ring and glass seated in it (glass up).
	HouseProps.add_cylinder(shard, "BarrelBase", 0.031, 0.006, Vector3(0.002, 0.004, 0.0045), materials["dark"], Vector3(90.0, 0.0, 0.0))
	var ring: Node3D = _group(shard, "LensRing")
	_lens_ring(ring, materials)
	ring.position = Vector3(0.002, 0.004, 0.011)
	# A crack through the plate from the barrel to the edge.
	HouseProps.add_box(shard, "PlateCrack", Vector3(0.0012, 0.03, 0.0035), Vector3(0.024, -0.004, 0.0002), materials["seam"], Vector3(0.0, 0.0, 38.0))
	# A chip of the cream housing beside it.
	var chip: Node3D = _group(root, "Chip")
	HouseProps.add_box(chip, "Chip", Vector3(0.022, 0.004, 0.016), Vector3.ZERO, materials["cream"], Vector3(0.0, 31.0, 0.0))
	chip.position = Vector3(0.052, 0.002, 0.026)
	FigClearingProps._merge_by_material(root, [], false)


# ============================================================
# PARTS
# ============================================================

## The lens's front ring with its glass, cracked (a few pale lines across its face: they show when the ring is back on the lens, mended and not), in its own frame facing +Z.
static func _lens_ring(ring: Node3D, materials: Dictionary) -> void:
	HouseProps.add_cylinder(ring, "Ring", 0.0245, 0.007, Vector3.ZERO, materials["dark"], Vector3(90.0, 0.0, 0.0))
	HouseProps.add_cylinder(ring, "Glass", 0.0165, 0.0075, Vector3.ZERO, materials["glass"], Vector3(90.0, 0.0, 0.0))
	for i: int in 4:
		var length: float = 0.032 - 0.005 * float(i)
		HouseProps.add_box(ring, "Crack%d" % i, Vector3(0.0007, length, 0.0003), Vector3(0.002 * float(i % 2) - 0.001, 0.0, 0.0041), materials["reflector"], Vector3(0.0, 0.0, 17.0 + 49.0 * float(i)))


static func _materials() -> Dictionary:
	var glass: StandardMaterial3D = HouseProps.material(Color(0.03, 0.035, 0.05), 0.12)
	glass.metallic_specular = 0.9
	var reflector: StandardMaterial3D = HouseProps.material(Color(0.78, 0.8, 0.82), 0.35, 0.4)
	var materials: Dictionary = {
		"cream": HouseProps.material(CREAM, 0.55),
		"dark": HouseProps.material(DARK, 0.4),
		"face": HouseProps.material(FACE, 0.42),
		"seam": HouseProps.material(Color(0.012, 0.012, 0.012), 0.9),
		"glass": glass,
		"reflector": reflector,
		"silver": HouseProps.material(Color(0.6, 0.6, 0.6), 0.35, 0.7),
		"red": HouseProps.material(Color(0.7, 0.07, 0.05), 0.4),
		"strap": HouseProps.material(Color(0.05, 0.045, 0.04), 0.95),
	}
	for i: int in STRIPE.size():
		materials["stripe%d" % i] = HouseProps.material(STRIPE[i], 0.6)
	return materials


## The film compartment: a dark slab under the housing, its front edge the door with the slot the prints leave by. `door_degrees` hangs
## the door open (broken).
static func _base(body: Node3D, materials: Dictionary, door_degrees: float) -> void:
	var door_depth: float = 0.052
	var fixed_depth: float = DEPTH - door_depth
	HouseProps.add_box(body, "Base", Vector3(WIDTH, BASE_HEIGHT, fixed_depth), Vector3(0.0, BASE_HEIGHT * 0.5, -door_depth * 0.5), materials["dark"])
	# The seam between the compartment and the housing.
	HouseProps.add_box(body, "Seam", Vector3(WIDTH + 0.0012, 0.0016, DEPTH - 0.004), Vector3(0.0, BASE_HEIGHT, -0.002), materials["seam"])
	var door: Node3D = _group(body, "FilmDoor")
	# Hinged along its bottom back edge.
	door.position = Vector3(0.0, 0.002, DEPTH * 0.5 - door_depth)
	door.rotation_degrees = Vector3(door_degrees, 0.0, 0.0)
	HouseProps.add_box(door, "Door", Vector3(WIDTH, BASE_HEIGHT - 0.002, door_depth), Vector3(0.0, (BASE_HEIGHT - 0.002) * 0.5, door_depth * 0.5), materials["dark"])
	# The slot (a dark mouth with a pale lip above it) and the latch at the door's side.
	HouseProps.add_box(door, "Slot", Vector3(0.094, 0.0045, 0.002), Vector3(0.0, 0.0105, door_depth + 0.0004), materials["seam"])
	HouseProps.add_box(door, "SlotLip", Vector3(0.098, 0.0016, 0.0024), Vector3(0.0, 0.0146, door_depth + 0.0006), materials["silver"])
	HouseProps.add_box(door, "Latch", Vector3(0.003, 0.012, 0.016), Vector3(WIDTH * 0.5 + 0.001, 0.012, door_depth - 0.016), materials["cream"])
	# The stripe carries on down the door.
	_stripe(door, materials, Vector3(0.0, 0.019, door_depth + 0.0008), 0.011)


## The cream housing, sloping away to the back, with the black faceplate, the viewfinder, the shutter button and the stripe.
static func _housing(housing: Node3D, materials: Dictionary) -> void:
	var front_z: float = 0.05
	var back_z: float = -DEPTH * 0.5 + 0.004
	# The side profile (z, y), extruded across the width: a tall front that leans back a little, a short flat top, a long slope to the back.
	var profile: PackedVector2Array = PackedVector2Array([
		Vector2(front_z, BASE_HEIGHT), Vector2(front_z - 0.004, 0.09), Vector2(front_z - 0.014, HEIGHT), Vector2(front_z - 0.045, HEIGHT),
		Vector2(back_z + 0.006, 0.05), Vector2(back_z, 0.042), Vector2(back_z, BASE_HEIGHT),
	])
	var shell: MeshInstance3D = MeshInstance3D.new()
	shell.name = "Shell"
	shell.mesh = _extruded(profile, WIDTH - 0.004)
	shell.material_override = materials["cream"]
	housing.add_child(shell)
	# The faceplate, leaning with the front.
	var lean: float = rad_to_deg(atan2(0.004, 0.09 - BASE_HEIGHT))
	var plate: Node3D = _group(housing, "Faceplate")
	plate.position = Vector3(0.0, 0.058, front_z - 0.0018)
	plate.rotation_degrees = Vector3(-lean, 0.0, 0.0)
	HouseProps.add_box(plate, "Plate", Vector3(0.106, 0.056, 0.003), Vector3.ZERO, materials["face"])
	# The exposure slider under the lens and the shutter button beside it.
	HouseProps.add_box(plate, "SliderTrack", Vector3(0.03, 0.004, 0.0012), Vector3(0.0, -0.0225, 0.002), materials["silver"])
	HouseProps.add_box(plate, "SliderKnob", Vector3(0.005, 0.006, 0.003), Vector3(0.004, -0.0225, 0.003), materials["cream"])
	HouseProps.add_cylinder(plate, "ShutterButton", 0.0075, 0.008, Vector3(0.041, -0.005, 0.005), materials["red"], Vector3(90.0, 0.0, 0.0))
	HouseProps.add_cylinder(plate, "ShutterRing", 0.0092, 0.004, Vector3(0.041, -0.005, 0.003), materials["silver"], Vector3(90.0, 0.0, 0.0))
	# The stripe, from under the lens to the bottom of the plate.
	_stripe(plate, materials, Vector3(0.0, -0.0265, 0.0018), 0.003)
	# The viewfinder: a short tunnel through the top of the housing, a dark window at each end.
	HouseProps.add_box(housing, "Viewfinder", Vector3(0.026, 0.02, 0.06), Vector3(0.036, HEIGHT - 0.004, front_z - 0.04), materials["face"])
	HouseProps.add_box(housing, "ViewfinderFront", Vector3(0.02, 0.014, 0.001), Vector3(0.036, HEIGHT - 0.004, front_z - 0.0096), materials["glass"])
	HouseProps.add_box(housing, "ViewfinderBack", Vector3(0.014, 0.011, 0.001), Vector3(0.036, HEIGHT - 0.004, front_z - 0.0704), materials["glass"])
	# The strap lugs.
	for side: float in [-1.0, 1.0]:
		HouseProps.add_box(housing, "Lug", Vector3(0.004, 0.011, 0.014), Vector3(side * (WIDTH * 0.5 - 0.001), 0.064, 0.0), materials["silver"])


## The lens: a ribbed barrel on the faceplate, a bright ring and the glass in it (`whole` false: the ring and the glass are gone).
static func _lens(lens: Node3D, materials: Dictionary, whole: bool) -> void:
	var at: Vector3 = Vector3(0.0, 0.056, 0.05)
	HouseProps.add_cylinder(lens, "BarrelBase", 0.031, 0.006, at + Vector3(0.0, 0.0, 0.002), materials["dark"], Vector3(90.0, 0.0, 0.0))
	HouseProps.add_cylinder(lens, "Barrel", 0.0265, 0.016, at + Vector3(0.0, 0.0, 0.01), materials["face"], Vector3(90.0, 0.0, 0.0))
	for rib: int in 3:
		HouseProps.add_cylinder(lens, "Rib%d" % rib, 0.0275, 0.0016, at + Vector3(0.0, 0.0, 0.006 + 0.004 * float(rib)), materials["dark"], Vector3(90.0, 0.0, 0.0))
	if whole:
		HouseProps.add_cylinder(lens, "Ring", 0.0245, 0.004, at + Vector3(0.0, 0.0, 0.019), materials["silver"], Vector3(90.0, 0.0, 0.0))
		HouseProps.add_cylinder(lens, "Glass", 0.019, 0.0045, at + Vector3(0.0, 0.0, 0.0195), materials["glass"], Vector3(90.0, 0.0, 0.0))
	else:
		HouseProps.add_cylinder(lens, "Hollow", 0.021, 0.004, at + Vector3(0.0, 0.0, 0.0165), materials["seam"], Vector3(90.0, 0.0, 0.0))


## The flash bar on the housing's top, left of the viewfinder: a dark case with the pale reflector in its face.
static func _flash(flash: Node3D, materials: Dictionary) -> void:
	var at: Vector3 = Vector3(-0.026, 0.083, 0.046)
	HouseProps.add_box(flash, "Case", Vector3(0.058, 0.026, 0.02), at + Vector3(0.0, 0.006, 0.0), materials["face"])
	HouseProps.add_box(flash, "Reflector", Vector3(0.046, 0.016, 0.0016), at + Vector3(0.0, 0.006, 0.0102), materials["reflector"])
	HouseProps.add_box(flash, "ReflectorRim", Vector3(0.05, 0.02, 0.001), at + Vector3(0.0, 0.006, 0.0098), materials["silver"])


## Five thin bars of colour side by side, `height` tall, centred on `at` (in `parent`'s frame, on its front).
static func _stripe(parent: Node3D, materials: Dictionary, at: Vector3, height: float) -> void:
	for i: int in STRIPE.size():
		HouseProps.add_box(parent, "Stripe%d" % i, Vector3(0.0034, height, 0.0008), at + Vector3((float(i) - 2.0) * 0.0036, 0.0, 0.0), materials["stripe%d" % i])


## The neck strap, from the lugs: lying in a loop behind the camera (`loose` true: fallen to one side, as after a throw).
static func _strap(body: Node3D, materials: Dictionary, loose: bool) -> void:
	var points: Array[Vector3] = []
	var lug: float = WIDTH * 0.5 + 0.001
	if loose:
		points = [Vector3(lug, 0.064, 0.0), Vector3(lug + 0.03, 0.02, -0.01), Vector3(lug + 0.075, 0.003, -0.045), Vector3(lug + 0.06, 0.003, -0.12),
			Vector3(0.02, 0.003, -0.15), Vector3(-0.05, 0.003, -0.125), Vector3(-lug - 0.02, 0.02, -0.05), Vector3(-lug, 0.064, 0.0)]
	else:
		points = [Vector3(lug, 0.064, 0.0), Vector3(lug + 0.012, 0.03, -0.02), Vector3(lug + 0.02, 0.003, -0.06), Vector3(0.045, 0.003, -0.13),
			Vector3(-0.01, 0.003, -0.15), Vector3(-0.06, 0.003, -0.12), Vector3(-lug - 0.018, 0.003, -0.055), Vector3(-lug - 0.01, 0.03, -0.02), Vector3(-lug, 0.064, 0.0)]
	for i: int in points.size() - 1:
		var from: Vector3 = points[i]
		var to: Vector3 = points[i + 1]
		var along: Vector3 = (to - from).normalized()
		var side: Vector3 = along.cross(Vector3.UP if absf(along.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT).normalized()
		var segment: MeshInstance3D = HouseProps.add_box(body, "Strap%d" % i, Vector3(0.012, from.distance_to(to) + 0.004, 0.0022), (from + to) * 0.5, materials["strap"])
		segment.basis = Basis(side, along, side.cross(along))


## Dark, jagged lines across the housing where it split.
static func _cracks(housing: Node3D, materials: Dictionary) -> void:
	var line: Array[Vector3] = [Vector3(-0.057, 0.04, 0.03), Vector3(-0.057, 0.058, 0.012), Vector3(-0.057, 0.066, -0.004), Vector3(-0.057, 0.06, -0.028)]
	for i: int in line.size() - 1:
		var from: Vector3 = line[i]
		var to: Vector3 = line[i + 1]
		var along: Vector3 = (to - from).normalized()
		var crack: MeshInstance3D = HouseProps.add_box(housing, "Crack%d" % i, Vector3(0.0016, from.distance_to(to) + 0.002, 0.0022), (from + to) * 0.5, materials["seam"])
		crack.basis = Basis(Vector3.RIGHT, along, Vector3.RIGHT.cross(along))
	# A piece of the top is missing (dark where it was).
	HouseProps.add_box(housing, "Gap", Vector3(0.03, 0.002, 0.022), Vector3(0.018, HEIGHT - 0.0006, 0.018), materials["seam"], Vector3(0.0, 18.0, 0.0))
	HouseProps.add_box(housing, "FaceCrack", Vector3(0.0014, 0.05, 0.001), Vector3(-0.03, 0.056, 0.0502), materials["silver"], Vector3(0.0, 0.0, 24.0))
	# Where a shard of the faceplate broke away under the lens (the stripe gone with it): the housing's dark inside shows (the same shard the altered camp's lockbox holds, `build_fragment`).
	HouseProps.add_box(housing, "FaceShardGap", Vector3(0.042, 0.02, 0.0012), Vector3(-0.012, 0.034, 0.0503), materials["seam"], Vector3(0.0, 0.0, -9.0))


# ============================================================
# HELPERS
# ============================================================

static func _group(parent: Node3D, group_name: String) -> Node3D:
	var group: Node3D = Node3D.new()
	group.name = group_name
	parent.add_child(group)
	return group


static func _clear(root: Node3D) -> void:
	for child: Node in root.get_children():
		root.remove_child(child)
		child.free()


## Moves a group's children so that `centre` (in the group's frame) becomes its origin, and puts the group there.
static func _recentre(group: Node3D, centre: Vector3) -> void:
	for child: Node in group.get_children():
		(child as Node3D).position -= centre
	group.position = centre


## A flat-shaded solid: the closed polygon `profile` (x of a point is the solid's z, y its y; wound counter-clockwise seen from +X)
## extruded `width` across X, centred.
static func _extruded(profile: PackedVector2Array, width: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half: float = width * 0.5
	var count: int = profile.size()
	# The rim: one quad per edge.
	for i: int in count:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[(i + 1) % count]
		var corners: Array[Vector3] = [Vector3(-half, a.y, a.x), Vector3(half, a.y, a.x), Vector3(half, b.y, b.x), Vector3(-half, b.y, b.x)]
		var normal: Vector3 = (corners[1] - corners[0]).cross(corners[3] - corners[0]).normalized()
		for index: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(normal)
			tool.add_vertex(corners[index])
	# The two sides: a fan each (the profile is convex).
	for side: float in [-1.0, 1.0]:
		for i: int in range(1, count - 1):
			var points: Array[Vector2] = [profile[0], profile[i], profile[i + 1]]
			if side < 0.0:
				points.reverse()
			for point: Vector2 in points:
				tool.set_normal(Vector3(side, 0.0, 0.0))
				tool.add_vertex(Vector3(side * half, point.y, point.x))
	return tool.commit()
