class_name SophiaJacket
extends RefCounted

## Sophia's jacket: one visual identity, built from boxes, shared by every place it appears so that the player can know it again.
## The clothesline's jacket in the fig tree clearing (`FigClearingProps`) is built here; the damaged one the signal tower's ground floor will show later
## is meant to be built from the same builder (same ochre cloth, same darker wet hem, cuffs and collar, the same chest pocket with its flap and brass
## button, the same grey zip), so that what the player sees there is recognisably the coat that hung on the line.
##
## What makes it hers, and must stay the same wherever it is: the ochre cloth (`CLOTH`), the darker damp trim (`TRIM`), the pocket on the chest on the left of the zip (seen from the front)
## with a flap and a button, the low hand pocket on the right, a hem that is darker than the rest. It is about 44 cm across the shoulders and 60 cm long.
## Every node built here carries the group `GROUP` (the root) so that a level can find it, and the meta `&"belongs_to"` = `&"sophia"`.

const GROUP: StringName = &"sophia_jacket"
const OWNER_META: StringName = &"belongs_to"
const OWNER_ID: StringName = &"sophia"

const CLOTH: Color = Color(0.56, 0.45, 0.14)
const TRIM: Color = Color(0.28, 0.22, 0.08)
const BUTTON: Color = Color(0.5, 0.42, 0.2)
const ZIP: Color = Color(0.55, 0.55, 0.52)
const DROP: Color = Color(0.5, 0.6, 0.65)

## The chest pocket and its flap in the jacket's own frame (x across the chest, y up from the shoulders, z out of the front).
const CHEST_POCKET_AT: Vector3 = Vector3(-0.12, -0.215, 0.0605)
const CHEST_FLAP_AT: Vector3 = Vector3(-0.12, -0.168, 0.0615)


## A jacket hung over a rope by its shoulders, facing +Z: the origin is where the shoulders cross the rope. `wet` adds the drops under the hem.
static func build(parent: Node3D, node_name: String = "Jacket", wet: bool = true) -> Node3D:
	var cloth: StandardMaterial3D = HouseProps.material(CLOTH, 1.0)
	var trim: StandardMaterial3D = HouseProps.material(TRIM, 0.6)
	var jacket: Node3D = Node3D.new()
	jacket.name = node_name
	jacket.add_to_group(GROUP)
	jacket.set_meta(OWNER_META, OWNER_ID)
	parent.add_child(jacket)

	HouseProps.add_box(jacket, "Front", Vector3(0.44, 0.6, 0.022), Vector3(0.0, -0.31, 0.046), cloth)
	HouseProps.add_box(jacket, "Back", Vector3(0.44, 0.6, 0.022), Vector3(0.0, -0.31, -0.046), cloth)
	HouseProps.add_box(jacket, "Shoulders", Vector3(0.44, 0.03, 0.118), Vector3(0.0, -0.004, 0.0), cloth)
	HouseProps.add_box(jacket, "Collar", Vector3(0.2, 0.05, 0.12), Vector3(0.0, 0.026, 0.0), trim)
	HouseProps.add_box(jacket, "HemFront", Vector3(0.44, 0.15, 0.0225), Vector3(0.0, -0.535, 0.0462), trim)
	HouseProps.add_box(jacket, "HemBack", Vector3(0.44, 0.15, 0.0225), Vector3(0.0, -0.535, -0.0462), trim)
	for side: float in [-1.0, 1.0]:
		var sleeve: MeshInstance3D = HouseProps.add_box(
			jacket, "Sleeve", Vector3(0.12, 0.52, 0.07), Vector3(side * 0.28, -0.29, 0.0), cloth,
			Vector3(0.0, 0.0, -side * 7.0)
		)
		HouseProps.add_box(sleeve, "Cuff", Vector3(0.122, 0.07, 0.072), Vector3(0.0, -0.225, 0.0), trim)

	# The low hand pocket, and the high chest pocket with its flap and its button.
	HouseProps.add_box(jacket, "Pocket", Vector3(0.12, 0.1, 0.008), Vector3(0.11, -0.36, 0.0605), trim)
	HouseProps.add_box(jacket, "ChestPocket", Vector3(0.12, 0.1, 0.008), CHEST_POCKET_AT, trim)
	HouseProps.add_box(jacket, "ChestFlap", Vector3(0.126, 0.04, 0.01), CHEST_FLAP_AT, cloth)
	HouseProps.add_cylinder(jacket, "ChestButton", 0.006, 0.004, CHEST_FLAP_AT + Vector3(0.0, -0.008, 0.0068), HouseProps.material(BUTTON, 0.4, 0.7), Vector3(90.0, 0.0, 0.0))
	HouseProps.add_box(jacket, "Zip", Vector3(0.008, 0.52, 0.004), Vector3(0.0, -0.31, 0.0585), HouseProps.material(ZIP, 0.4, 0.7))
	if wet:
		var drop_material: StandardMaterial3D = HouseProps.material(DROP, 0.1)
		for i: int in 3:
			HouseProps.add_cylinder(jacket, "Drop%d" % i, 0.004, 0.026, Vector3(-0.14 + 0.13 * float(i), -0.63 - 0.02 * float(i % 2), 0.0), drop_material)

	return jacket


## The same jacket as the signal tower's ground floor shows it, torn and thrown down under the cot: lying open on the floor, the same ochre cloth and darker hem, cuffs and collar as the one that hung on the clothesline
## (`build`). It is built to read as a jacket from a low eye a metre and more away, in a flashlight's beam, not as boards: soft, rounded pieces (flattened capsules for the sleeves, the shoulders and the folds), the two
## front panels a little apart at the zip so that the dark lining shows, the collar turned over, one sleeve whole and bent at the elbow, the other torn off at the shoulder (a ragged stump), its length lying crumpled a hand's
## width away (`HookedSleeve`, the name kept from when it hung on a nail). Everything lies on the floor (the lowest faces at the root's y = 0) and nothing moves.
##
## The root's origin is on the floor under the middle of the body: +X across the shoulders (to the viewer's right), -Z toward the collar, +Z toward the hem. Nothing here is solid and nothing is interactive.
const HOOK_AT: Vector3 = Vector3(-0.42, 0.0, 0.06)
const TORN_STATE: StringName = &"torn"
const LINING: Color = Color(0.16, 0.13, 0.08)
## How far the body's collar end is lifted on the bunched fold (degrees about the hem; positive lifts the collar).
const BUNCH_DEGREES: float = 17.0


static func build_torn(parent: Node3D, node_name: String = "TornJacket") -> Node3D:
	var cloth: StandardMaterial3D = HouseProps.material(CLOTH, 1.0)
	var trim: StandardMaterial3D = HouseProps.material(TRIM, 0.95)
	var lining: StandardMaterial3D = HouseProps.material(LINING, 1.0)
	var root: Node3D = Node3D.new()
	root.name = node_name
	root.add_to_group(GROUP)
	root.set_meta(OWNER_META, OWNER_ID)
	root.set_meta(&"state", TORN_STATE)
	parent.add_child(root)

	# The body: the back underneath, the two fronts over it, a little apart at the hem (the lining between them), cloth rumpled across in two soft folds.
	var body: Node3D = Node3D.new()
	body.name = "Body"
	body.rotation_degrees = Vector3(BUNCH_DEGREES, -8.0, 0.0)
	body.position = Vector3(0.0, 0.0, 0.0)
	root.add_child(body)
	# Thrown down, it did not land flat: the shoulders lie up on a bunched fold of the back, so the open front faces the low eye (from the floor's level a flat jacket is a line).
	_soft(root, "Bunch", 0.06, 0.42, Vector3(0.0, 0.05, -0.22), cloth, 92.0, 0.75)
	_soft(root, "BunchUnder", 0.05, 0.3, Vector3(0.04, 0.035, -0.12), cloth, 80.0, 0.6)
	HouseProps.add_box(body, "Back", Vector3(0.46, 0.012, 0.58), Vector3(0.0, 0.006, 0.0), cloth, Vector3(0.0, 3.0, 0.0))
	HouseProps.add_box(body, "Lining", Vector3(0.07, 0.004, 0.34), Vector3(0.012, 0.014, 0.1), lining, Vector3(0.0, -4.0, 0.0))
	HouseProps.add_box(body, "Front", Vector3(0.225, 0.014, 0.56), Vector3(-0.112, 0.02, 0.0), cloth, Vector3(0.0, -2.0, 2.5))
	HouseProps.add_box(body, "FrontRight", Vector3(0.22, 0.014, 0.53), Vector3(0.125, 0.021, 0.02), cloth, Vector3(0.0, 5.0, -3.0))
	_soft(body, "FoldHigh", 0.022, 0.4, Vector3(-0.02, 0.026, -0.06), cloth, 84.0, 0.5)
	_soft(body, "FoldLow", 0.018, 0.3, Vector3(0.06, 0.027, 0.15), cloth, 98.0, 0.5)
	# The shoulders and the collar turned over at the far end, the darker hem band at the near end.
	_soft(body, "Shoulders", 0.04, 0.5, Vector3(0.0, 0.028, -0.27), cloth, 90.0, 0.45)
	_soft(body, "Collar", 0.03, 0.22, Vector3(0.0, 0.045, -0.31), trim, 90.0, 0.55)
	HouseProps.add_box(body, "HemFront", Vector3(0.44, 0.016, 0.05), Vector3(0.0, 0.025, 0.275), trim, Vector3(0.0, 2.0, 0.0))
	# The chest pocket with its flap and button on the left front, the low hand pocket on the right, the zip along the left front's edge.
	HouseProps.add_box(body, "ChestPocket", Vector3(0.11, 0.006, 0.1), Vector3(-0.12, 0.03, -0.13), trim)
	HouseProps.add_box(body, "ChestFlap", Vector3(0.118, 0.008, 0.04), Vector3(-0.12, 0.033, -0.175), cloth)
	HouseProps.add_cylinder(body, "ChestButton", 0.006, 0.004, Vector3(-0.12, 0.038, -0.165), HouseProps.material(BUTTON, 0.4, 0.7))
	HouseProps.add_box(body, "Pocket", Vector3(0.11, 0.006, 0.09), Vector3(0.13, 0.03, 0.14), trim, Vector3(0.0, 5.0, 0.0))
	HouseProps.add_box(body, "Zip", Vector3(0.008, 0.004, 0.5), Vector3(-0.004, 0.029, -0.01), HouseProps.material(ZIP, 0.4, 0.7))

	# The whole sleeve (the viewer's right): out from the shoulder, bent at the elbow back toward the hem, the cuff at the end.
	_soft(root, "SleeveWhole", 0.045, 0.3, Vector3(0.34, 0.025, -0.16), cloth, 62.0, 0.55)
	var forearm: MeshInstance3D = _soft(root, "SleeveWholeEnd", 0.042, 0.27, Vector3(0.42, 0.024, 0.06), cloth, 166.0, 0.55)
	_soft(forearm, "Cuff", 0.044, 0.07, Vector3(0.0, 0.135, 0.0), trim, -1.0, 1.0)

	# The torn one (the viewer's left): a ragged stump at the shoulder; the rest of the sleeve lies crumpled a little way off, torn end toward the body.
	_soft(root, "SleeveStump", 0.045, 0.12, Vector3(-0.27, 0.025, -0.24), cloth, 112.0, 0.55)
	for i: int in 3:
		HouseProps.add_box(root, "StumpRag%d" % i, Vector3(0.03, 0.012, 0.04), Vector3(-0.33 - 0.01 * float(i % 2), 0.012, -0.27 + 0.03 * float(i)), cloth, Vector3(0.0, 20.0 * float(i - 1), 0.0))
	var torn: Node3D = Node3D.new()
	torn.name = "HookedSleeve"
	torn.position = HOOK_AT
	root.add_child(torn)
	_soft(torn, "Strip", 0.043, 0.2, Vector3(0.0, 0.024, -0.08), cloth, 8.0, 0.5)
	_soft(torn, "StripEnd", 0.041, 0.17, Vector3(0.03, 0.023, 0.09), cloth, -24.0, 0.5)
	var torn_cuff: MeshInstance3D = _soft(torn, "Cuff", 0.043, 0.06, Vector3(0.06, 0.024, 0.18), trim, -24.0, 0.55)
	torn_cuff.name = "Cuff"
	for i: int in 3:
		HouseProps.add_box(torn, "Rag%d" % i, Vector3(0.028, 0.01, 0.04), Vector3(-0.025 + 0.025 * float(i), 0.01, -0.19 - 0.012 * float(i % 2)), cloth, Vector3(0.0, 15.0 * float(i - 1), 0.0))

	return root


## The torn jacket (`build_torn`) as the signal tower's wardrobe holds it: dropped in a corner and slumped there, its back against the side `lean` degrees off upright, its hem on the floor and its collar up against the side, its
## sleeves drawn in along it, the torn-off length of sleeve fallen on the floor by its foot. The root's origin is on the floor under the middle of the hem; +X toward the side it leans on, +Z along that side (the whole sleeve's
## way), Y up; the collar is 0.58 m from the hem along the lean (at 50 degrees, 0.44 m toward +X and 0.37 m up). Nothing moves and nothing is solid.
static func build_slumped(parent: Node3D, node_name: String = "TornJacket", lean: float = 25.0) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = node_name
	root.add_to_group(GROUP)
	root.set_meta(OWNER_META, OWNER_ID)
	root.set_meta(&"state", TORN_STATE)
	parent.add_child(root)

	var body: Node3D = build_torn(root, "Slumped")
	body.remove_from_group(GROUP)
	body.remove_meta(OWNER_META)
	body.remove_meta(&"state")
	# The whole sleeve drawn in along the body (it fell in a heap, it was not laid out).
	(body.get_node("SleeveWhole") as Node3D).position.x = 0.27
	(body.get_node("SleeveWholeEnd") as Node3D).position.x = 0.31
	# The torn-off length of sleeve, off the body and on the floor by its foot.
	var torn: Node3D = body.get_node("HookedSleeve") as Node3D
	body.remove_child(torn)
	root.add_child(torn)
	torn.position = Vector3(-0.07, 0.0, 0.1)
	torn.rotation_degrees = Vector3(0.0, -20.0, 0.0)
	# Stood up: across the shoulders along +Z, the collar up and toward +X by `lean`, the open front facing away from the side (and a little up).
	var a: float = deg_to_rad(lean)
	var up: Vector3 = Vector3(sin(a), cos(a), 0.0)
	var across: Vector3 = Vector3(0.0, 0.0, 1.0)
	body.basis = Basis(across, (-up).cross(across), -up)
	# The hem's edge on the floor at the origin (the body's middle is half its length up the lean).
	body.position = up * 0.29 + Vector3(0.0, 0.01, 0.0)
	return root


## The worn colours (`build_hung` with `worn`, the signal tower's wardrobe only, a trial: every other jacket keeps `CLOTH` and `TRIM`): the same cloth gone dark, dirty and dull, a deep ochre-brown (about a sixth as
## bright as `CLOTH`: the flashlight a metre off lifts anything paler back to a pale khaki, and the picture's grading takes most of the colour out of a dull one, so it keeps more of its own), grime a little darker,
## the trim and the lining near black-brown, the button and the zip dulled.
const WORN_CLOTH: Color = Color(0.145, 0.092, 0.004)
const WORN_GRIME: Color = Color(0.092, 0.06, 0.004)
const WORN_TRIM: Color = Color(0.08, 0.054, 0.006)
const WORN_LINING: Color = Color(0.032, 0.026, 0.012)
const WORN_BUTTON: Color = Color(0.2, 0.17, 0.09)
const WORN_ZIP: Color = Color(0.17, 0.17, 0.155)
## The hung jacket's body: half its width, half its depth (a flattened round: lit from the eye, as a flashlight lights it, it darkens toward its sides like a body, where flat boards would be one flat tone), and where
## it runs under the hook (from the chest down to the hem).
const HUNG_HALF_WIDTH: float = 0.215
const HUNG_HALF_DEPTH: float = 0.058
const HUNG_TOP: float = -0.19
const HUNG_HEM: float = -0.71


## The torn jacket hung on a wire hanger (the signal tower's wardrobe): the root's origin is where the hanger's hook rests on a rail, +X across the shoulders (to the right as one faces its front), +Z out of its front, Y up.
## It hangs as a coat hangs on someone: the collar turned up round the hook, the shoulders sloping out over the hanger's wire (about 44 cm across), the body a flattened round straight down from them (`HUNG_*`: lit
## from the front it darkens toward its sides as a body would) to the darker hem 0.71 m under the hook, the fronts meeting at the zip over a strip of the dark lining, the whole sleeve hanging down the right side
## (as one faces it, as `build_torn` has it) to its cuff, and on the left only the upper arm, torn off at the elbow in rags. The torn-off forearm (`HookedSleeve`) is a child of the root for the caller to lay on
## the floor under it. The same pockets, flap, button and zip as `build`; `worn` takes the worn colours (`WORN_CLOTH` ...) and adds
## grime. Nothing here is solid and nothing is interactive.
static func build_hung(parent: Node3D, node_name: String = "TornJacket", worn: bool = true) -> Node3D:
	var cloth: StandardMaterial3D = HouseProps.material(WORN_CLOTH if worn else CLOTH, 1.0)
	var grime: StandardMaterial3D = HouseProps.material(WORN_GRIME if worn else TRIM, 1.0)
	var trim: StandardMaterial3D = HouseProps.material(WORN_TRIM if worn else TRIM, 0.9)
	var lining: StandardMaterial3D = HouseProps.material(WORN_LINING if worn else LINING, 1.0)
	var iron: StandardMaterial3D = HouseProps.material(Color(0.08, 0.075, 0.07), 0.55, 0.6)
	var root: Node3D = Node3D.new()
	root.name = node_name
	root.add_to_group(GROUP)
	root.set_meta(OWNER_META, OWNER_ID)
	root.set_meta(&"state", TORN_STATE)
	parent.add_child(root)

	# The hanger: its hook curled over the rail (a rail of about a centimetre's radius through the origin, across the jacket), its wire down into the collar.
	HouseProps.add_box(root, "HookCurl", Vector3(0.005, 0.005, 0.032), Vector3(0.0, 0.015, -0.004), iron)
	HouseProps.add_box(root, "HookTip", Vector3(0.005, 0.02, 0.005), Vector3(0.0, 0.004, -0.02), iron)
	HouseProps.add_cylinder(root, "HookWire", 0.0028, 0.09, Vector3(0.0, -0.032, 0.012), iron)

	# The collar, turned up round the hook (the trim): its back, its sides and its two points, open at the front over the dark inside.
	HouseProps.add_box(root, "CollarInside", Vector3(0.13, 0.05, 0.06), Vector3(0.0, -0.118, 0.0), lining)
	HouseProps.add_box(root, "Collar", Vector3(0.17, 0.075, 0.022), Vector3(0.0, -0.1, -0.037), trim, Vector3(-10.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		HouseProps.add_box(root, "CollarSide", Vector3(0.02, 0.07, 0.075), Vector3(side * 0.078, -0.105, 0.0), trim, Vector3(0.0, 0.0, side * 8.0))
		HouseProps.add_box(root, "CollarPoint", Vector3(0.07, 0.065, 0.02), Vector3(side * 0.05, -0.118, 0.042), trim, Vector3(12.0, -side * 28.0, side * 10.0))

	# The shoulders, sloping out over the hanger's wire from the collar to the shoulder's point; a soft roll across the top of the back and the chest where the hanger holds the cloth out.
	for side: float in [-1.0, 1.0]:
		_limb(root, "Shoulder", 0.05, Vector3(side * 0.06, -0.125, 0.0), Vector3(side * 0.2, -0.17, 0.0), cloth, 1.0)
	_limb(root, "Chest", 0.048, Vector3(-0.17, -0.2, 0.0), Vector3(0.17, -0.2, 0.0), cloth, 1.0)

	# The body: one flattened round from the chest to the hem (a little narrower at the hem), the fronts' meeting over the dark lining down the middle, two soft folds across the front where it hangs slack, the
	# darker hem band round its foot.
	var body_mesh: CylinderMesh = CylinderMesh.new()
	body_mesh.top_radius = HUNG_HALF_WIDTH
	body_mesh.bottom_radius = HUNG_HALF_WIDTH - 0.008
	body_mesh.height = HUNG_TOP - HUNG_HEM
	body_mesh.radial_segments = 24
	body_mesh.rings = 1
	var body: MeshInstance3D = MeshInstance3D.new()
	body.name = "Body"
	body.mesh = body_mesh
	body.material_override = cloth
	root.add_child(body)
	body.position = Vector3(0.0, (HUNG_TOP + HUNG_HEM) * 0.5, 0.0)
	body.scale = Vector3(1.0, 1.0, HUNG_HALF_DEPTH / HUNG_HALF_WIDTH)
	var hem_mesh: CylinderMesh = CylinderMesh.new()
	hem_mesh.top_radius = HUNG_HALF_WIDTH - 0.004
	hem_mesh.bottom_radius = HUNG_HALF_WIDTH - 0.004
	hem_mesh.height = 0.09
	hem_mesh.radial_segments = 24
	hem_mesh.rings = 1
	var hem: MeshInstance3D = MeshInstance3D.new()
	hem.name = "Hem"
	hem.mesh = hem_mesh
	hem.material_override = trim
	root.add_child(hem)
	hem.position = Vector3(0.0, HUNG_HEM + 0.044, 0.0)
	hem.scale = Vector3(1.0, 1.0, (HUNG_HALF_DEPTH + 0.004) / (HUNG_HALF_WIDTH - 0.004))
	var front: float = HUNG_HALF_DEPTH
	HouseProps.add_box(root, "Lining", Vector3(0.026, 0.46, 0.004), Vector3(0.008, -0.47, front + 0.001), lining)
	_limb(root, "FoldHigh", 0.011, Vector3(-0.19, -0.37, _front_at(-0.19) - 0.004), Vector3(-0.03, -0.356, front - 0.004), cloth, 0.6)
	_limb(root, "FoldLow", 0.01, Vector3(0.03, -0.53, front - 0.004), Vector3(0.18, -0.545, _front_at(0.18) - 0.004), cloth, 0.6)

	# The chest pocket with its flap and button on the left front, the low hand pocket on the right, the zip down the left front's edge: each on the round of the body, turned with it.
	_on_front(root, "ChestPocket", Vector3(0.11, 0.1, 0.006), -0.12, -0.29, trim)
	_on_front(root, "ChestFlap", Vector3(0.118, 0.038, 0.01), -0.12, -0.245, cloth)
	var button: MeshInstance3D = HouseProps.add_cylinder(root, "ChestButton", 0.006, 0.004, Vector3(-0.12, -0.252, _front_at(-0.12) + 0.012), HouseProps.material(WORN_BUTTON if worn else BUTTON, 0.5, 0.5), Vector3(90.0, 0.0, 0.0))
	button.rotation_degrees.y = _front_yaw(-0.12)
	_on_front(root, "Pocket", Vector3(0.11, 0.09, 0.006), 0.115, -0.53, trim, 4.0)
	HouseProps.add_box(root, "Zip", Vector3(0.007, 0.48, 0.004), Vector3(-0.006, -0.46, front + 0.002), HouseProps.material(WORN_ZIP if worn else ZIP, 0.5, 0.6))
	if worn:
		# Dirt and old damp on it: a darker smear down the left front from the hem, another across the right, and down the whole sleeve.
		_on_front(root, "Grime", Vector3(0.07, 0.04, 0.002), 0.08, -0.39, grime, 24.0)
		_on_front(root, "GrimeLow", Vector3(0.06, 0.15, 0.002), -0.14, -0.56, grime, -11.0)

	# The whole sleeve (the right as one faces it): from the shoulder down the side, clear of the body, a little bent at the elbow, the cuff at its end.
	_limb(root, "SleeveWhole", 0.046, Vector3(0.212, -0.18, 0.0), Vector3(0.252, -0.43, -0.006), cloth, 0.85)
	_limb(root, "SleeveWholeEnd", 0.044, Vector3(0.252, -0.43, -0.006), Vector3(0.246, -0.63, 0.022), cloth, 0.85)
	_limb(root, "Cuff", 0.046, Vector3(0.246, -0.625, 0.022), Vector3(0.245, -0.68, 0.025), trim, 0.85)
	if worn:
		_limb(root, "SleeveGrime", 0.0465, Vector3(0.25, -0.47, -0.002), Vector3(0.248, -0.55, 0.01), grime, 0.85)

	# The torn one (the left as one faces it): the upper arm, torn off at the elbow, rags hanging from the tear.
	_limb(root, "SleeveStump", 0.046, Vector3(-0.212, -0.18, 0.0), Vector3(-0.245, -0.39, -0.004), cloth, 0.85)
	for i: int in 3:
		HouseProps.add_box(root, "StumpRag%d" % i, Vector3(0.03, 0.045, 0.01), Vector3(-0.222 - 0.022 * float(i), -0.42 - 0.012 * float(i % 2), 0.018 - 0.016 * float(i)), cloth, Vector3(8.0, -25.0 * float(i - 1), -12.0 * float(i - 1)))

	# The torn-off forearm, lying (`_soft`) at the origin of its own node: the caller lays it on the floor under the jacket.
	var torn: Node3D = Node3D.new()
	torn.name = "HookedSleeve"
	torn.position = Vector3(0.1, -1.37, 0.1)
	root.add_child(torn)
	_soft(torn, "Strip", 0.043, 0.2, Vector3(0.0, 0.024, -0.08), cloth, 8.0, 0.5)
	_soft(torn, "StripEnd", 0.041, 0.17, Vector3(0.03, 0.023, 0.09), cloth, -24.0, 0.5)
	var torn_cuff: MeshInstance3D = _soft(torn, "Cuff", 0.043, 0.06, Vector3(0.06, 0.024, 0.18), trim, -24.0, 0.55)
	torn_cuff.name = "Cuff"
	for i: int in 3:
		HouseProps.add_box(torn, "Rag%d" % i, Vector3(0.028, 0.01, 0.04), Vector3(-0.025 + 0.025 * float(i), 0.01, -0.19 - 0.012 * float(i % 2)), cloth, Vector3(0.0, 15.0 * float(i - 1), 0.0))
	return root


## How far out the hung jacket's front is (Z) at `x` across it, and how its face is turned there (degrees about Y): the body is a flattened round (`HUNG_HALF_WIDTH`, `HUNG_HALF_DEPTH`).
static func _front_at(x: float) -> float:
	var u: float = clampf(x / HUNG_HALF_WIDTH, -0.98, 0.98)
	return HUNG_HALF_DEPTH * sqrt(1.0 - u * u)


static func _front_yaw(x: float) -> float:
	var z: float = _front_at(x)
	return rad_to_deg(atan2(HUNG_HALF_DEPTH * HUNG_HALF_DEPTH * x, HUNG_HALF_WIDTH * HUNG_HALF_WIDTH * z))


## A flat patch (a pocket, a flap, a smear) on the hung jacket's front at `x`, `y`, lying on its round, turned `roll` degrees in its own plane.
static func _on_front(parent: Node3D, node_name: String, size: Vector3, x: float, y: float, mat: Material, roll: float = 0.0) -> MeshInstance3D:
	return HouseProps.add_box(parent, node_name, size, Vector3(x, y, _front_at(x) + size.z * 0.5 + 0.001), mat, Vector3(0.0, _front_yaw(x), roll))


## A soft piece of cloth hanging or slung between two points: a capsule of `radius` from `from` to `to` (its round ends past them), its depth (front to back, Z as near as the direction allows) `depth` of its width.
static func _limb(parent: Node3D, node_name: String, radius: float, from: Vector3, to: Vector3, mat: Material, depth: float) -> MeshInstance3D:
	var mesh: CapsuleMesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = from.distance_to(to) + radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 3
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = node_name
	piece.mesh = mesh
	piece.material_override = mat
	parent.add_child(piece)
	var axis: Vector3 = (to - from).normalized()
	var across: Vector3 = axis.cross(Vector3.BACK)
	if across.length() < 0.01:
		across = Vector3.RIGHT
	across = across.normalized()
	var out: Vector3 = across.cross(axis).normalized()
	piece.transform = Transform3D(Basis(across, axis, out * depth), (from + to) * 0.5)
	return piece


## A soft piece of cloth lying on the floor: a capsule of `radius` and `length` along the floor at `yaw` degrees (0: along -Z), flattened to `flat` of its round height. `yaw` < 0 keeps the parent's frame (a piece of a
## piece: the cuff on its sleeve).
static func _soft(parent: Node3D, node_name: String, radius: float, length: float, pos: Vector3, mat: Material, yaw: float, flat: float) -> MeshInstance3D:
	var mesh: CapsuleMesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(length, radius * 2.0)
	mesh.radial_segments = 12
	mesh.rings = 3
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = node_name
	piece.mesh = mesh
	piece.material_override = mat
	parent.add_child(piece)
	piece.position = pos
	if yaw >= 0.0:
		# The capsule's axis (its Y) laid along the floor, then turned; its Z (now up) flattened.
		piece.rotation_degrees = Vector3(90.0, yaw, 0.0)
		piece.scale = Vector3(1.0, 1.0, flat)
	return piece
