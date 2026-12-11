@tool
extends Node3D
class_name SignalTowerProps

## The furniture of the ruined signal tower, built in code from boxes and cylinders (the tower itself is
## `SignalTowerBuilder`, which adds this node as its child `Props`; both share the tower's frame: the
## origin at the middle of the foot, the front door facing +Z).
##
##   Relay room (lower level, floor at y 0.005)  the children's headquarters, in three zones around an open
##       aisle. The one photograph the album needs from this place lies out in the open (no box, nothing to unlock):
##         1. the HQ desk, back left (a makeshift table of two crates and a plank with a drawer under it, two stools, a desk
##            lamp): open on the plank, the signal operator's logbook (its last three entries). The drawer is only furniture (shut, nothing in it, nothing offered);
##         2. the staff wardrobe on the right wall (an old two-door coat wardrobe, 1.2 m wide, 0.7 m deep and 2.05 m high, shut), and beside it a short wall shelf (two wrenches, a flat tin);
##         3. the low shelf on the back wall: an open tin, with a few of a child's things on the lower board.
##       Also a relay cabinet, pipes, crates and a barrel, all kept out of the aisle.
##   Control cabin (upper level, floor at y 3.006)  the signal box's levers (a model), a stove under the stovepipe, a desk with a telegraph and a bench.
##       Nothing in it is read or picked up.
##
## The one inspectable piece is a scene (the operator's logbook); what it
## looks like is built here too, for the kind below, so that ProceduralProp can fill its `Visual` node.

const HQ_TABLE: Vector3 = Vector3(-1.15, SignalTowerBuilder.FLOOR_TOP, -1.3)
const HQ_WALL_Z: float = -2.0
## The middle of the back shelf and of the carved board over it, along the back wall.
const SHELF_X: float = 0.45
const LEVER_FRAME: Vector3 = Vector3(0.0, SignalTowerBuilder.BASE_HEIGHT, 1.35)
## The levers of the signal box (a model: a curved plate with twelve levers, two green and ten red, none broken and none that moves) and its box in its
## own file frame; the operator stands on the plate's side (+X in the file).
const LEVERS_SCENE: PackedScene = preload("res://assets/models/train_related/signal_box_levers/signal_box_levers.glb")
const LEVERS_BOX: AABB = AABB(Vector3(-0.640, 0.003, -0.934), Vector3(1.173, 1.186, 1.885))
const STOVE_POSITION: Vector3 = Vector3(-1.4, SignalTowerBuilder.BASE_HEIGHT, -0.9)

const KIND_SIGNAL_LOGBOOK: StringName = &"signal_logbook"
const LOGBOOK_SCENE_PATH: String = "res://scenes/objects/signal_tower/tower_signal_logbook.tscn"
## The logbook: one page (metres), how finely its pages are drawn (pixels a metre: two a millimetre) and the printed ruling's line spacing (pixels: 7.5 mm).
const LOGBOOK_PAGE: Vector2 = Vector2(0.165, 0.235)
const LOGBOOK_DOTS: float = 2000.0
const LOGBOOK_ROW: int = 15
## Where it lies on the HQ desk (the table's frame: on the plank, right of the lamp, toward the back, clear of the pencil and of the drawer under the front edge) and how it is turned.
const LOGBOOK_AT: Vector3 = Vector3(0.13, 0.7477, -0.07)
const LOGBOOK_YAW: float = -7.0

## The logbook's two page textures, drawn once (`_logbook_page`).
static var _logbook_pages: Array[ImageTexture] = []
## The pieces other scripts and the tests look for.
## The photographs lying in the relay room, by item id (Collectibles in the game): none now (the album's photographs are the camp's and the tower's own memory).
var photos: Dictionary = {}
## The ground floor's other items by key: `signal_logbook` (open on the desk) (an Inspectable in the game).
var ground_items: Dictionary = {}
## The desk lamp, the desk's drawer (plain furniture: a shut drawer, nothing in it, nothing offered) and the tin, for the tests.
var desk_lamp: Node3D = null
var desk_drawer: Node3D = null
var photo_tin: Node3D = null
var lever_frame: Node3D = null
## Sophia's camera on the east window's sill (the tower's cinematic drives it).
var polaroid: TowerPolaroid = null

var _iron: StandardMaterial3D
var _rust: StandardMaterial3D
var _wood: StandardMaterial3D
var _wood_pale: StandardMaterial3D
var _brass: StandardMaterial3D
var _glass: StandardMaterial3D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## The cabin's own light (the only light in it besides the player's torch): a small hurricane lantern burning low on the desk and the moon coming in through the broken east window onto the sill.
var lantern_light: OmniLight3D = null
var moonlight: SpotLight3D = null
var _lantern_noise: FastNoiseLite = null
var _lantern_clock: float = 0.0


func _process(delta: float) -> void:
	if lantern_light == null or Engine.is_editor_hint():
		return

	# The lantern is burning low and draughty: a slow, shallow breathing of its light, never a flicker.
	_lantern_clock += delta
	var wobble: float = _lantern_noise.get_noise_1d(_lantern_clock * 14.0) if _lantern_noise != null else 0.0
	lantern_light.light_energy = LANTERN_ENERGY * (1.0 + 0.09 * wobble)


func _ready() -> void:
	if get_child_count() > 0:
		return

	_rng.seed = 1994
	_make_materials()
	_build_relay_room()
	_build_zones()
	_build_cabin()


# ============================================================
# KINDS (for ProceduralProp)
# ============================================================

static func has_kind(kind: StringName) -> bool:
	return kind in [KIND_SIGNAL_LOGBOOK]


static func build(kind: StringName, root: Node3D) -> void:
	match kind:
		KIND_SIGNAL_LOGBOOK:
			_build_logbook(root)
		_:
			push_warning("SignalTowerProps: unknown prop kind '%s'." % kind)


## The signal operator's logbook, lying open at its last written pages, facing +Z, centred on the origin, its head +Y: a railway occurrence book, its
## pages 165 x 235 mm, bound in dark red cloth boards with a darker leather spine and corners (turned over, the front board's paper label). The left page
## is filled with older entries in faded ink; on the right there are only three, in pencil, at the top, and the rest of that page is blank. The paper
## has aged: yellowed toward the edges, a little foxing, the faint ring of a mug on the left page. The words are read in the inspect view
## (`readable_text`); on the pages they are only strokes of a hand, the same in every language. Each page is one texture, drawn once (`_logbook_page`).
static func _build_logbook(root: Node3D) -> void:
	# (The cloth is the colour of the log book on the cabin's desk upstairs: the same railway stationery.)
	var cloth: StandardMaterial3D = HouseProps.material(Color(0.2, 0.1, 0.07), 0.95)
	var leather: StandardMaterial3D = HouseProps.material(Color(0.13, 0.065, 0.045), 0.8)
	var page_edge: StandardMaterial3D = HouseProps.material(Color(0.7, 0.6, 0.4), 0.95)
	var width: float = LOGBOOK_PAGE.x * 2.0 + 0.016
	var height: float = LOGBOOK_PAGE.y + 0.01
	# The boards lying open, and on their outside (underneath) the leather spine, the four leather corners and the label on the front board.
	HouseProps.add_box(root, "Boards", Vector3(width, height, 0.004), Vector3(0.0, 0.0, -0.0045), cloth)
	HouseProps.add_box(root, "Spine", Vector3(0.036, height + 0.002, 0.0012), Vector3(0.0, 0.0, -0.0071), leather)
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			HouseProps.add_box(root, "Corner", Vector3(0.026, 0.026, 0.0008), Vector3(side * (width * 0.5 - 0.013), end * (height * 0.5 - 0.013), -0.0069), leather)
	HouseProps.add_box(root, "Label", Vector3(0.078, 0.034, 0.0008), Vector3(LOGBOOK_PAGE.x * 0.5 + 0.008, 0.05, -0.0069), HouseProps.material(Color(0.7, 0.62, 0.44), 0.95))
	# The two blocks of pages, each dipping a little into the gutter, with its page on top; the shadow of the gutter between them.
	for right: bool in [false, true]:
		var side: float = 1.0 if right else -1.0
		var block: MeshInstance3D = HouseProps.add_box(
			root, "PagesRight" if right else "PagesLeft", Vector3(LOGBOOK_PAGE.x, LOGBOOK_PAGE.y, 0.0075),
			Vector3(side * (LOGBOOK_PAGE.x * 0.5 + 0.002), 0.0, 0.00125), page_edge, Vector3(0.0, -side * 2.0, 0.0)
		)
		var quad: QuadMesh = QuadMesh.new()
		quad.size = LOGBOOK_PAGE
		var paper: StandardMaterial3D = HouseProps.material(Color.WHITE, 0.95)
		paper.albedo_texture = _logbook_page(1 if right else 0)
		HouseProps._add_mesh(block, "Page", quad, Vector3(0.0, 0.0, 0.00395), paper, Vector3.ZERO)
		if right:
			# The ribbon marker, faded red, from the gutter across the foot of the page.
			HouseProps.add_box(block, "Ribbon", Vector3(0.004, 0.06, 0.0006), Vector3(-0.058, -0.083, 0.0045), HouseProps.material(Color(0.42, 0.12, 0.1), 0.9), Vector3(0.0, 0.0, 28.0))
	HouseProps.add_box(root, "Gutter", Vector3(0.006, LOGBOOK_PAGE.y, 0.003), Vector3(0.0, 0.0, -0.0005), HouseProps.material(Color(0.16, 0.12, 0.08), 1.0))


## The texture of a page of the logbook (0: the left one, 1: the right one), drawn the first time it is wanted.
static func _logbook_page(index: int) -> ImageTexture:
	if _logbook_pages.size() < 2:
		_logbook_pages = [_draw_logbook_page(false), _draw_logbook_page(true)]
	return _logbook_pages[index]


## One page of the logbook at `LOGBOOK_DOTS` per metre: the paper, the printed ruling (a head band with the columns' titles, blue lines, a red date
## column at the left and a narrow column for the initials at the right), then the writing.
static func _draw_logbook_page(right: bool) -> ImageTexture:
	var size: Vector2i = Vector2i(roundi(LOGBOOK_PAGE.x * LOGBOOK_DOTS), roundi(LOGBOOK_PAGE.y * LOGBOOK_DOTS))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2109 if right else 1909

	# The paper: drawn small and enlarged smooth. Yellowed toward the head, the foot and the fore edge (the gutter's side kept its colour), mottled.
	@warning_ignore("integer_division")
	var small: Image = Image.create(size.x / 5, size.y / 5, false, Image.FORMAT_RGB8)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.09
	var fresh: Color = Color(0.8, 0.73, 0.55)
	var aged: Color = Color(0.58, 0.46, 0.28)
	for y: int in small.get_height():
		for x: int in small.get_width():
			var u: float = (float(x) + 0.5) / float(small.get_width())
			var v: float = (float(y) + 0.5) / float(small.get_height())
			var to_fore: float = (1.0 - u if right else u) * LOGBOOK_PAGE.x
			var to_edge: float = minf(to_fore, minf(v, 1.0 - v) * LOGBOOK_PAGE.y)
			var yellow: float = 0.55 * (1.0 - smoothstep(0.0, 0.018, to_edge)) + 0.07 + 0.07 * noise.get_noise_2d(float(x), float(y))
			small.set_pixel(x, y, fresh.lerp(aged, clampf(yellow, 0.0, 1.0)))
	var image: Image = small.duplicate() as Image
	image.resize(size.x, size.y, Image.INTERPOLATE_CUBIC)

	# A few spots of foxing, and on the left page the faint ring a mug left.
	var fox: Color = Color(0.5, 0.34, 0.18)
	for i: int in 7:
		_ink_dot(image, Vector2(rng.randf_range(10.0, size.x - 10.0), rng.randf_range(10.0, size.y - 10.0)), rng.randf_range(0.8, 2.2), fox, 0.35)
	if not right:
		var centre: Vector2 = Vector2(size.x * 0.68, size.y * 0.74)
		var radius: float = 0.034 * LOGBOOK_DOTS
		for step: int in 560:
			var angle: float = TAU * float(step) / 560.0
			if angle > 4.9 and angle < 5.6:
				continue
			var ring: float = 0.13 + 0.06 * sin(angle * 3.0)
			_ink_dot(image, centre + Vector2(cos(angle), sin(angle)) * (radius + sin(angle * 5.0) * 0.8), 1.3, Color(0.45, 0.3, 0.16), ring)

	# The ruling, printed: the head band (two rules, the columns' titles in small print), the lines, the date column (a double red rule) and the column
	# for the initials (one).
	var print_ink: Color = Color(0.24, 0.22, 0.22)
	var blue: Color = Color(0.36, 0.46, 0.6)
	var red: Color = Color(0.66, 0.16, 0.12)
	var head: int = 38
	var date_rule: int = 62
	var initials_rule: int = size.x - 46
	for y: int in [head, head + 3]:
		_rule(image, Vector2i(8, y), Vector2i(size.x - 8, y), print_ink, 0.6)
	for title: Vector2i in [Vector2i(20, 24), Vector2i(150, 60), Vector2i(size.x - 38, 26)]:
		image.fill_rect(Rect2i(title.x, 26, title.y, 5), print_ink.lerp(fresh, 0.35))
	var row_top: int = head + 18
	@warning_ignore("integer_division")
	var rows: int = (size.y - 24 - row_top) / LOGBOOK_ROW + 1
	for row: int in rows:
		var y: int = row_top + row * LOGBOOK_ROW
		_rule(image, Vector2i(8, y), Vector2i(size.x - 8, y), blue, 0.42)
	for x: int in [date_rule, date_rule + 3]:
		_rule(image, Vector2i(x, head - 6), Vector2i(x, size.y - 18), red, 0.55)
	_rule(image, Vector2i(initials_rule, head - 6), Vector2i(initials_rule, size.y - 18), red, 0.4)

	# The writing: on the left page entries all the way down, in ink gone brown with age, some initialled; on the right three entries in pencil
	# (two lines, three lines, two lines: the three days of the overlay's text) and nothing under them.
	var entries: Array[int] = [2, 3, 2]
	var ink: Color = Color(0.2, 0.2, 0.22)
	var strength: float = 0.75
	if not right:
		entries = []
		var filled: int = 0
		while filled < rows - 1:
			var lines: int = mini(rng.randi_range(1, 3), rows - 1 - filled)
			entries.append(lines)
			filled += lines
		ink = Color(0.26, 0.2, 0.16)
		strength = 0.7
	var row_at: int = 0
	for lines: int in entries:
		var baseline: float = float(row_top + (row_at + 1) * LOGBOOK_ROW) - 3.5
		# The date in its column, then the lines of the entry: the last one shorter.
		_write(image, rng, baseline, 12.0, float(date_rule) - 8.0, ink, strength)
		for line: int in lines:
			var line_end: float = float(initials_rule) - 6.0
			if line == lines - 1:
				line_end = rng.randf_range(float(date_rule) + 60.0, line_end)
			_write(image, rng, baseline + float(line * LOGBOOK_ROW), float(date_rule) + 9.0, line_end, ink, strength)
		if not right and rng.randf() < 0.5:
			_write(image, rng, baseline, float(initials_rule) + 8.0, float(size.x) - 14.0, ink, strength)
		row_at += lines

	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## A line from `from` to `to` one pixel wide (straight across or straight down), `color` laid over the paper at `alpha`.
static func _rule(image: Image, from: Vector2i, to: Vector2i, color: Color, alpha: float) -> void:
	var length: int = maxi(absi(to.x - from.x), absi(to.y - from.y))
	for i: int in length + 1:
		@warning_ignore("integer_division")
		var at: Vector2i = from + (to - from) * i / maxi(length, 1)
		image.set_pixelv(at, image.get_pixelv(at).lerp(color, alpha))


## A round spot of `radius` pixels at `centre`, `color` at `alpha` in the middle, fading out to its edge.
static func _ink_dot(image: Image, centre: Vector2, radius: float, color: Color, alpha: float) -> void:
	var reach: int = ceili(radius)
	for dy: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			var at: Vector2i = Vector2i(roundi(centre.x) + dx, roundi(centre.y) + dy)
			if at.x < 0 or at.y < 0 or at.x >= image.get_width() or at.y >= image.get_height():
				continue
			var fall: float = 1.0 - Vector2(dx, dy).length() / (radius + 0.5)
			if fall > 0.0:
				image.set_pixelv(at, image.get_pixelv(at).lerp(color, alpha * minf(fall * 1.6, 1.0)))


## A line of handwriting between `from_x` and `to_x` on `baseline` (pixels): words of joined letters (a running wave, now and then a tall stroke up
## or a tail down), gaps between them. Only strokes: no letters are read from it.
static func _write(image: Image, rng: RandomNumberGenerator, baseline: float, from_x: float, to_x: float, ink: Color, alpha: float) -> void:
	var x: float = from_x
	var drift: float = rng.randf_range(-0.6, 0.6)
	while x < to_x - 6.0:
		var word_end: float = minf(x + rng.randf_range(8.0, 34.0), to_x)
		var phase: float = rng.randf_range(0.0, TAU)
		var pace: float = rng.randf_range(0.85, 1.15)
		var tall_at: float = x + rng.randf_range(2.0, 10.0) if rng.randf() < 0.55 else -100.0
		var tail_at: float = x + rng.randf_range(4.0, 20.0) if rng.randf() < 0.3 else -100.0
		var t: float = x
		while t < word_end:
			var wave: float = 0.5 - 0.5 * cos((t - x) * pace * 1.25 + phase)
			var y: float = baseline + drift * (t - from_x) / 100.0 - wave * 3.6
			if absf(t - tall_at) < 1.6:
				y -= (1.6 - absf(t - tall_at)) * 3.4
			if absf(t - tail_at) < 1.4:
				y += (1.4 - absf(t - tail_at)) * 3.2
			_ink_dot(image, Vector2(t, y), 0.7, ink, alpha)
			t += 0.5
		x = word_end + rng.randf_range(3.5, 6.0)


# ============================================================
# MATERIALS
# ============================================================

func _make_materials() -> void:
	_iron = JunctionProps.weathered(JunctionProps.IRON, 3.0, 0.6, 0.7)
	_rust = JunctionProps.weathered(JunctionProps.RUST, 3.0, 0.9, 0.5)
	_wood = JunctionProps.weathered(JunctionProps.WOOD_OLD, 3.0, 0.9)
	_wood_pale = JunctionProps.weathered(JunctionProps.WOOD_PALE, 3.0, 0.9)
	_brass = HouseProps.material(HouseProps.BRASS, 0.4, 0.85)
	_glass = HouseProps.glass_material(Color(0.6, 0.7, 0.66, 0.22))


# ============================================================
# RELAY ROOM
# ============================================================

func _build_relay_room() -> void:
	var room: Node3D = Node3D.new()
	room.name = "RelayRoom"
	add_child(room)
	var floor_y: float = SignalTowerBuilder.FLOOR_TOP
	var inner: float = SignalTowerBuilder.ROOM_HALF

	# The relay cabinet against the right wall, toward the front: the first thing one sees on the right coming in. The wooden cabinet of the models (its doors open and close like any
	# door), turned to face the room (-X), its lower compartment empty (the coils were taken long ago: after the loop its doors stand open on nothing, a place someone might have hidden).
	var cabinet: WoodCabinet = WoodCabinet.new()
	cabinet.name = "RelayCabinet"
	cabinet.persistent_prefix = &"tower_relay_cabinet"
	cabinet.coils = false
	cabinet.position = Vector3(inner - 0.33, floor_y, CABINET_Z)
	cabinet.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	room.add_child(cabinet)

	# Conduit along the back wall under the deck, with a drop to the floor between the window and the wardrobe's corner.
	var pipe_y: float = 2.35
	HouseProps.add_cylinder(room, "ConduitBack", 0.035, inner * 2.0 - 0.1, Vector3(0.0, pipe_y, -inner + 0.06), _iron, Vector3(0.0, 0.0, 90.0))
	HouseProps.add_cylinder(room, "ConduitDrop", 0.035, pipe_y - floor_y, Vector3(1.27, floor_y + (pipe_y - floor_y) * 0.5, -inner + 0.06), _iron)
	for bracket_x: float in [-1.4, -0.4, 0.6, 1.4]:
		HouseProps.add_box(room, "Bracket", Vector3(0.04, 0.05, 0.05), Vector3(bracket_x, pipe_y, -inner + 0.03), _rust)

	# Crates and a barrel along the left wall, out of the aisle between the door and the zones.
	_crate(room, "CrateLarge", Vector3(0.55, 0.5, 0.45), Vector3(-inner + 0.4, floor_y, 0.75), 12.0)
	_crate(room, "CrateSmall", Vector3(0.42, 0.38, 0.38), Vector3(-inner + 0.4, floor_y + 0.5, 0.75), -8.0, false)
	HouseProps.add_cylinder(room, "Barrel", 0.26, 0.8, Vector3(-inner + 0.3, floor_y + 0.4, 0.0), _wood)
	for band_y: float in [0.2, 0.6]:
		HouseProps.add_cylinder(room, "BarrelBand", 0.268, 0.03, Vector3(-inner + 0.3, floor_y + band_y, 0.0), _rust)
	HouseProps.add_solid(room, "BarrelSolid", Vector3(0.5, 0.8, 0.5), Vector3(-inner + 0.3, floor_y + 0.4, 0.0))

	# A gap in the floorboards by the door: two planks snapped, and black under them.
	HouseProps.add_box(room, "FloorGap", Vector3(0.5, 0.002, 0.16), Vector3(-0.95, floor_y + 0.0012, 1.2), HouseProps.black_material(), Vector3(0.0, 14.0, 0.0))
	HouseProps.add_box(room, "BrokenPlankA", Vector3(0.42, 0.025, 0.1), Vector3(-1.27, floor_y + 0.05, 1.32), _wood, Vector3(6.0, 14.0, 8.0))
	HouseProps.add_box(room, "BrokenPlankB", Vector3(0.3, 0.025, 0.1), Vector3(-0.67, floor_y + 0.032, 1.1), _wood, Vector3(0.0, 24.0, -6.0))


# ============================================================
# THE CHILDREN'S HEADQUARTERS: three zones round an open aisle
# ============================================================

func _build_zones() -> void:
	var corner: Node3D = Node3D.new()
	corner.name = "HeadQuarters"
	add_child(corner)
	_build_desk_zone(corner)
	_build_wardrobe_zone(corner)
	_build_shelf_zone(corner)

	# Days counted in scratches on the wall beside the desk, in fives.
	for group: int in 4:
		for stroke: int in 4:
			HouseProps.add_box(
				corner, "Tally%d_%d" % [group, stroke], Vector3(0.006, 0.09, 0.004),
				Vector3(-1.72 + 0.014 * float(stroke) + 0.1 * float(group), 0.95, HQ_WALL_Z + 0.002), HouseProps.material(Color(0.12, 0.09, 0.07), 1.0)
			)
		HouseProps.add_box(
			corner, "TallyCross%d" % group, Vector3(0.06, 0.006, 0.004),
			Vector3(-1.72 + 0.021 + 0.1 * float(group), 0.95, HQ_WALL_Z + 0.002), HouseProps.material(Color(0.12, 0.09, 0.07), 1.0), Vector3(0.0, 0.0, 25.0)
		)


## Zone 1, the HQ desk in the back left corner: a table of two crates and a plank (the plank's top is 0.74 m over the floor, a real table's) with a drawer under
## the plank, two stools and a desk lamp. The operator's logbook lies open on the plank; the drawer is only furniture (`_fixed_drawer`).
func _build_desk_zone(corner: Node3D) -> void:
	var table: Node3D = Node3D.new()
	table.name = "CrateTable"
	table.position = HQ_TABLE
	table.rotation_degrees = Vector3(0.0, 6.0, 0.0)
	corner.add_child(table)
	# (The crates stand a little apart: the drawer is between them, under the plank.)
	_crate(table, "CrateLeft", Vector3(0.4, 0.70, 0.5), Vector3(-0.42, 0.0, 0.0), 0.0)
	_crate(table, "CrateRight", Vector3(0.4, 0.70, 0.5), Vector3(0.42, 0.0, 0.0), 0.0)
	HouseProps.add_box(table, "Plank", Vector3(1.24, 0.04, 0.66), Vector3(0.0, 0.72, 0.0), _wood_pale)
	HouseProps.add_solid(table, "Solid", Vector3(1.24, 0.76, 0.66), Vector3(0.0, 0.38, 0.0))
	HouseProps.add_cylinder(table, "Pencil", 0.005, 0.15, Vector3(0.2, 0.744, 0.2), HouseProps.material(Color(0.7, 0.55, 0.15), 0.6), Vector3(90.0, 40.0, 0.0))
	# The signal operator's logbook, left open at its last written pages (`_build_logbook`; read in the inspect view, nothing depends on it).
	_place_ground_item(&"signal_logbook", LOGBOOK_SCENE_PATH, table, LOGBOOK_AT, Vector3(-90.0, LOGBOOK_YAW, 0.0))

	# The desk lamp, back left on the plank: a round iron foot, a thin stem, an arm and a green enamel shade.
	desk_lamp = Node3D.new()
	desk_lamp.name = "DeskLamp"
	desk_lamp.position = Vector3(-0.4, 0.74, -0.15)
	table.add_child(desk_lamp)
	var enamel: StandardMaterial3D = HouseProps.material(Color(0.12, 0.3, 0.22), 0.5, 0.3)
	HouseProps.add_cylinder(desk_lamp, "Base", 0.07, 0.03, Vector3(0.0, 0.015, 0.0), _iron)
	HouseProps.add_cylinder(desk_lamp, "Stem", 0.009, 0.3, Vector3(0.0, 0.18, 0.0), _brass)
	HouseProps.add_box(desk_lamp, "Arm", Vector3(0.012, 0.012, 0.11), Vector3(0.0, 0.33, 0.05), _brass)
	var shade: CylinderMesh = CylinderMesh.new()
	shade.top_radius = 0.02
	shade.bottom_radius = 0.075
	shade.height = 0.09
	var shade_node: MeshInstance3D = MeshInstance3D.new()
	shade_node.name = "Shade"
	shade_node.mesh = shade
	shade_node.material_override = enamel
	shade_node.position = Vector3(0.0, 0.3, 0.1)
	desk_lamp.add_child(shade_node)
	HouseProps.add_box(desk_lamp, "Cord", Vector3(0.004, 0.004, 0.22), Vector3(0.0, 0.004, 0.1), HouseProps.black_material())

	# (No photograph lies here any more: the three of the album are the camp's and the tower's own memory, none is carried from the HQ. `_place_photo` stays for
	# whatever is laid out in the HQ later.)

	# The drawer under the plank, between the crates: its front flush with the plank's front edge. Shut, and nothing in it: plain furniture.
	desk_drawer = _fixed_drawer(table, Vector3(0.0, 0.632, 0.332), 0.42, 0.11, 0.46)

	_stool(corner, "StoolA", HQ_TABLE + Vector3(0.5, 0.0, 0.85), 20.0)
	_stool(corner, "StoolB", HQ_TABLE + Vector3(-0.45, 0.0, 0.78), -35.0)


## A shut drawer under a desk, as furniture only: the boards and the brass pull a drawer has (its front panel at `front_center`, `width` x `height`, `depth` deep), and nothing
## that moves, is offered or is kept in the save. What bumps into it is the desk's own solid.
func _fixed_drawer(desk: Node3D, front_center: Vector3, width: float, height: float, depth: float) -> Node3D:
	var drawer: Node3D = Node3D.new()
	drawer.name = "Drawer"
	drawer.position = front_center + Vector3(0.0, 0.0, -depth * 0.5)
	desk.add_child(drawer)
	var panel: float = 0.022
	var wall: float = 0.012
	var floor_board: float = 0.008
	var side_height: float = height - 0.02
	HouseProps.add_box(drawer, "Front", Vector3(width, height, panel), Vector3(0.0, 0.0, depth * 0.5 - panel * 0.5), _wood_pale)
	for side: float in [-1.0, 1.0]:
		HouseProps.add_box(drawer, "Side", Vector3(wall, side_height, depth - panel), Vector3(side * (width * 0.5 - 0.02 - wall * 0.5), -0.005, -panel * 0.5), _wood)
	HouseProps.add_box(drawer, "Back", Vector3(width - 0.04 - wall * 2.0, side_height, wall), Vector3(0.0, -0.005, -depth * 0.5 + wall * 0.5), _wood)
	HouseProps.add_box(drawer, "Bottom", Vector3(width - 0.04, floor_board, depth - panel), Vector3(0.0, -height * 0.5 + 0.012 + floor_board * 0.5, -panel * 0.5), _wood)
	HouseProps.add_cylinder(drawer, "Pull", 0.0065, width * 0.3, Vector3(0.0, 0.0, depth * 0.5 + 0.028), _brass, Vector3(0.0, 0.0, 90.0))
	for post: float in [-1.0, 1.0]:
		HouseProps.add_cylinder(drawer, "PullPost", 0.005, 0.03, Vector3(post * width * 0.13, 0.0, depth * 0.5 + 0.012), _brass, Vector3(90.0, 0.0, 0.0))
	# The runners it rests on and the board that closes the space behind it.
	for side: float in [-1.0, 1.0]:
		HouseProps.add_box(drawer, "Runner", Vector3(0.024, 0.014, depth), Vector3(side * (width * 0.5 - 0.005), -height * 0.5 + 0.002, 0.0), _wood)
	HouseProps.add_box(drawer, "BackBoard", Vector3(width + 0.04, height + 0.04, 0.012), Vector3(0.0, 0.0, -depth * 0.5 - 0.012), _wood)
	return drawer


## Zone 2, the staff wardrobe on the right wall, deep in the room (the back right corner; the relay cabinet stands nearer the door on the same wall): the signal box's old coat wardrobe (where the linemen's oilskins and caps were kept), a tall, plain cupboard of dark, aged boards on a plinth under a heavy cornice, 1.2 m wide,
## 0.7 m deep and 2.05 m high (a grown person could stand in it), with two full-height panelled doors, each hung on two iron hinges at its outer edge and with a small iron knob by the middle. Inside it is all dark: a hat shelf, a
## rail under it with two empty hangers (on the left-hand side), a linesman's cap left on the shelf. Shut on the first visit and nothing is offered at it; after the loop `TowerGroundEncounter` hangs Sophia's torn jacket
## in it (on the rail, in the right-hand side) and its right door is the encounter's. Toward the front of the room, past the cabinet, a short shelf on two brackets: two wrenches and a flat tin.
## The wardrobe's frame: its origin on the floor at the middle of its foot, +X to the right as one faces its doors (the room's +Z), +Z out of its front (the room's -X).
const WARDROBE_WIDTH: float = 1.2
const WARDROBE_DEPTH: float = 0.7
const WARDROBE_HEIGHT: float = 2.05
## Where it stands (the middle of its foot, tower frame): its back a centimetre off the right wall, in the back right corner (a quarter of a metre clear of the back wall's conduit), farther in than the relay
## cabinet: coming in, the cabinet is met first and the wardrobe after it.
const WARDROBE_AT: Vector3 = Vector3(SignalTowerBuilder.ROOM_HALF - 0.01 - WARDROBE_DEPTH * 0.5, SignalTowerBuilder.FLOOR_TOP, -1.12)
## The relay cabinet's place along the right wall (tower frame, Z): toward the front, between the wardrobe and the short shelf.
const CABINET_Z: float = 0.5
const WARDROBE_BOARD: float = 0.025
## The inside's floor (over the plinth) and the underside of its top, over the room's floor.
const WARDROBE_FLOOR: float = 0.125
const WARDROBE_CEILING: float = 1.925
## The doors: their thickness, their foot and head over the floor, each one's width (they meet in the middle with a hairline between), and the knob (its height over the floor, how far in from the leaf's free edge).
const WARDROBE_DOOR_THICK: float = 0.025
const WARDROBE_DOOR_BOTTOM: float = 0.105
const WARDROBE_DOOR_TOP: float = 1.945
const WARDROBE_DOOR_WIDTH: float = 0.598
const WARDROBE_KNOB_HEIGHT: float = 1.05
const WARDROBE_KNOB_IN: float = 0.055
## The carcass's front edge (the doors close on it) and its back (wardrobe frame, Z).
const WARDROBE_FRONT: float = WARDROBE_DEPTH * 0.5 - WARDROBE_DOOR_THICK - 0.003
const WARDROBE_BACK: float = -WARDROBE_DEPTH * 0.5
## The centre stile behind the meeting doors (both close against it): its width across the middle and its depth back from the carcass's front.
const WARDROBE_MULLION_WIDTH: float = 0.09
const WARDROBE_MULLION_DEPTH: float = 0.05
## The hat shelf and the rail under it (over the floor), the shelf's depth from the back.
const WARDROBE_SHELF_Y: float = 1.6
const WARDROBE_SHELF_DEPTH: float = 0.3
const WARDROBE_RAIL_Y: float = 1.5
## The rail's place back to front (wardrobe frame, Z): under the shelf, toward the back.
const WARDROBE_RAIL_Z: float = WARDROBE_BACK + 0.012 + WARDROBE_SHELF_DEPTH * 0.7
## The wood of the furniture models (`wood_cabinet_*`), darkened and aged for this one.
const WOOD_COLOR_PATH: String = "res://assets/models/furniture/wood_cabinet_large/wood_cabinet_large_Wood051_1K-JPG_Color.jpg"
const WOOD_NORMAL_PATH: String = "res://assets/models/furniture/wood_cabinet_large/wood_cabinet_large_Wood051_1K-JPG_NormalGL.jpg"
const WOOD_ROUGHNESS_PATH: String = "res://assets/models/furniture/wood_cabinet_large/wood_cabinet_large_Wood051_1K-JPG_Roughness.png"
## The letter's shelf on the right wall, toward the front of the room past the cabinet (tower frame): its top over the floor, how far it stands out from the wall, its stretch along the wall (Z).
const LEDGE_TOP: float = 1.02
const LEDGE_DEPTH: float = 0.26
const LEDGE_FROM: float = 1.3
const LEDGE_TO: float = 1.8

## The wardrobe and its two doors (each a hinge node at the leaf's outer edge, turned about Y to open: the right door opens with a positive angle, the left with a negative one). `TowerGroundEncounter` drives the right one.
var wardrobe: Node3D = null
var wardrobe_right_door: Node3D = null
var wardrobe_left_door: Node3D = null


func _build_wardrobe_zone(corner: Node3D) -> void:
	wardrobe = Node3D.new()
	wardrobe.name = "Wardrobe"
	wardrobe.position = WARDROBE_AT
	wardrobe.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	corner.add_child(wardrobe)
	var half_w: float = WARDROBE_WIDTH * 0.5
	var depth: float = WARDROBE_FRONT - WARDROBE_BACK
	var mid_z: float = (WARDROBE_FRONT + WARDROBE_BACK) * 0.5
	var board: float = WARDROBE_BOARD
	var body_top: float = WARDROBE_CEILING + board
	var outside: StandardMaterial3D = _aged_wood(Color(0.62, 0.49, 0.37))
	var panel: StandardMaterial3D = _aged_wood(Color(0.5, 0.39, 0.29))
	var inside: StandardMaterial3D = HouseProps.material(Color(0.05, 0.042, 0.035), 1.0)
	var iron: StandardMaterial3D = HouseProps.material(Color(0.08, 0.075, 0.07), 0.55, 0.6)

	# The carcass: the plinth, two sides, the bottom, the top, the back; a heavy cornice over it, proud of the front and the sides.
	HouseProps.add_box(wardrobe, "Plinth", Vector3(WARDROBE_WIDTH - 0.02, 0.1, depth - 0.04), Vector3(0.0, 0.05, mid_z - 0.01), panel)
	for side: float in [-1.0, 1.0]:
		HouseProps.add_box(wardrobe, "Side", Vector3(board, body_top - 0.1, depth), Vector3(side * (half_w - board * 0.5), 0.1 + (body_top - 0.1) * 0.5, mid_z), outside)
	HouseProps.add_box(wardrobe, "Bottom", Vector3(WARDROBE_WIDTH - board * 2.0, board, depth), Vector3(0.0, WARDROBE_FLOOR - board * 0.5, mid_z), outside)
	HouseProps.add_box(wardrobe, "Top", Vector3(WARDROBE_WIDTH, board, depth), Vector3(0.0, WARDROBE_CEILING + board * 0.5, mid_z), outside)
	HouseProps.add_box(wardrobe, "Back", Vector3(WARDROBE_WIDTH - board * 2.0, body_top - 0.1, 0.012), Vector3(0.0, 0.1 + (body_top - 0.1) * 0.5, WARDROBE_BACK + 0.006), outside)
	HouseProps.add_box(wardrobe, "Cornice", Vector3(WARDROBE_WIDTH + 0.05, 0.07, WARDROBE_DEPTH + 0.025), Vector3(0.0, body_top + 0.035, 0.0125), outside)
	HouseProps.add_box(wardrobe, "CorniceCap", Vector3(WARDROBE_WIDTH + 0.08, 0.03, WARDROBE_DEPTH + 0.04), Vector3(0.0, WARDROBE_HEIGHT - 0.015, 0.02), panel)

	# Inside: every face lined with dark, old boards (the light from the door dies in it), the hat shelf, the rail on two brackets, two empty wire hangers on the left-hand side (the right-hand side is the jacket's,
	# `TowerGroundEncounter`) and a linesman's cap on the shelf.
	var in_w: float = WARDROBE_WIDTH - board * 2.0 - 0.004
	var in_h: float = WARDROBE_CEILING - WARDROBE_FLOOR
	var in_d: float = depth - 0.012
	HouseProps.add_box(wardrobe, "InnerBack", Vector3(in_w, in_h, 0.004), Vector3(0.0, WARDROBE_FLOOR + in_h * 0.5, WARDROBE_BACK + 0.014), inside)
	HouseProps.add_box(wardrobe, "InnerFloor", Vector3(in_w, 0.004, in_d), Vector3(0.0, WARDROBE_FLOOR + 0.002, mid_z + 0.006), inside)
	HouseProps.add_box(wardrobe, "InnerTop", Vector3(in_w, 0.004, in_d), Vector3(0.0, WARDROBE_CEILING - 0.002, mid_z + 0.006), inside)
	for side: float in [-1.0, 1.0]:
		HouseProps.add_box(wardrobe, "InnerSide", Vector3(0.004, in_h, in_d), Vector3(side * (half_w - board - 0.002), WARDROBE_FLOOR + in_h * 0.5, mid_z + 0.006), inside)
	# The centre stile, floor to top, between the two doors' openings.
	HouseProps.add_box(wardrobe, "Mullion", Vector3(WARDROBE_MULLION_WIDTH, in_h, WARDROBE_MULLION_DEPTH), Vector3(0.0, WARDROBE_FLOOR + in_h * 0.5, WARDROBE_FRONT - WARDROBE_MULLION_DEPTH * 0.5), outside)
	var shelf_z: float = WARDROBE_BACK + 0.012 + WARDROBE_SHELF_DEPTH * 0.5
	HouseProps.add_box(wardrobe, "HatShelf", Vector3(in_w, 0.02, WARDROBE_SHELF_DEPTH), Vector3(0.0, WARDROBE_SHELF_Y, shelf_z), panel)
	var rail_z: float = WARDROBE_RAIL_Z
	HouseProps.add_cylinder(wardrobe, "Rail", 0.011, in_w - 0.01, Vector3(0.0, WARDROBE_RAIL_Y, rail_z), iron, Vector3(0.0, 0.0, 90.0))
	for side: float in [-1.0, 1.0]:
		HouseProps.add_box(wardrobe, "RailBracket", Vector3(0.012, 0.12, 0.03), Vector3(side * (half_w - board - 0.01), WARDROBE_RAIL_Y + 0.04, rail_z), iron)
	for hanger_x: float in [-0.43, -0.2]:
		_hanger(wardrobe, Vector3(hanger_x, WARDROBE_RAIL_Y, rail_z), iron)
	var cap: Node3D = Node3D.new()
	cap.name = "LinesmanCap"
	cap.position = Vector3(0.3, WARDROBE_SHELF_Y + 0.01, shelf_z - 0.03)
	cap.rotation_degrees = Vector3(0.0, 24.0, 0.0)
	wardrobe.add_child(cap)
	var serge: StandardMaterial3D = HouseProps.material(Color(0.07, 0.08, 0.1), 0.95)
	HouseProps.add_cylinder(cap, "Crown", 0.1, 0.065, Vector3(0.0, 0.0325, 0.0), serge)
	HouseProps.add_cylinder(cap, "Band", 0.102, 0.022, Vector3(0.0, 0.011, 0.0), HouseProps.material(Color(0.02, 0.02, 0.02), 0.5))
	HouseProps.add_box(cap, "Peak", Vector3(0.13, 0.006, 0.07), Vector3(0.0, 0.006, 0.12), HouseProps.material(Color(0.015, 0.015, 0.015), 0.3), Vector3(-8.0, 0.0, 0.0))

	# The doors: the left one (hinged on the left side) and the right one (hinged on the right side), overlaying the front; each a framed leaf (stiles and rails proud of two sunk panels) with a small iron knob by the middle.
	wardrobe_left_door = _wardrobe_door("DoorLeft", -1.0, outside, panel, iron)
	wardrobe_right_door = _wardrobe_door("DoorRight", 1.0, outside, panel, iron)
	for side: float in [-1.0, 1.0]:
		for hinge_y: float in [0.3, 1.72]:
			HouseProps.add_cylinder(wardrobe, "Hinge", 0.008, 0.07, Vector3(side * half_w, hinge_y, WARDROBE_DEPTH * 0.5 - 0.004), iron)

	# Solid: the plinth and the bottom, the two sides, the back, the top with its cornice (the inside is open: only its doors close it), and each door on its hinge.
	HouseProps.add_solid(wardrobe, "SolidBottom", Vector3(WARDROBE_WIDTH, WARDROBE_FLOOR, depth), Vector3(0.0, WARDROBE_FLOOR * 0.5, mid_z))
	for side: float in [-1.0, 1.0]:
		HouseProps.add_solid(wardrobe, "SolidSide", Vector3(board, body_top, depth), Vector3(side * (half_w - board * 0.5), body_top * 0.5, mid_z))
	HouseProps.add_solid(wardrobe, "SolidMullion", Vector3(WARDROBE_MULLION_WIDTH, in_h, WARDROBE_MULLION_DEPTH), Vector3(0.0, WARDROBE_FLOOR + in_h * 0.5, WARDROBE_FRONT - WARDROBE_MULLION_DEPTH * 0.5))
	HouseProps.add_solid(wardrobe, "SolidBack", Vector3(WARDROBE_WIDTH, body_top, 0.026), Vector3(0.0, body_top * 0.5, WARDROBE_BACK + 0.013))
	HouseProps.add_solid(wardrobe, "SolidTop", Vector3(WARDROBE_WIDTH + 0.05, WARDROBE_HEIGHT - WARDROBE_CEILING, WARDROBE_DEPTH + 0.025), Vector3(0.0, (WARDROBE_HEIGHT + WARDROBE_CEILING) * 0.5, 0.0125))

	# On the same wall toward the front, past the cabinet: the short shelf on two iron brackets with two wrenches and a flat tin on it.
	var ledge: Node3D = Node3D.new()
	ledge.name = "LetterShelf"
	ledge.position = Vector3(SignalTowerBuilder.ROOM_HALF - LEDGE_DEPTH * 0.5, SignalTowerBuilder.FLOOR_TOP, (LEDGE_FROM + LEDGE_TO) * 0.5)
	corner.add_child(ledge)
	var ledge_len: float = LEDGE_TO - LEDGE_FROM
	HouseProps.add_box(ledge, "Board", Vector3(LEDGE_DEPTH, 0.04, ledge_len), Vector3(0.0, LEDGE_TOP - 0.02, 0.0), _wood_pale)
	for bracket_z: float in [-ledge_len * 0.5 + 0.08, ledge_len * 0.5 - 0.08]:
		HouseProps.add_box(ledge, "Bracket", Vector3(LEDGE_DEPTH - 0.04, 0.03, 0.02), Vector3(0.02, LEDGE_TOP - 0.12, bracket_z), iron, Vector3(0.0, 0.0, -24.0))
	HouseProps.add_solid(ledge, "Solid", Vector3(LEDGE_DEPTH, 0.06, ledge_len), Vector3(0.0, LEDGE_TOP - 0.03, 0.0))
	HouseProps.add_box(ledge, "WrenchA", Vector3(0.02, 0.008, 0.24), Vector3(0.05, LEDGE_TOP + 0.004, ledge_len * 0.5 - 0.15), _iron, Vector3(0.0, 12.0, 0.0))
	HouseProps.add_box(ledge, "WrenchB", Vector3(0.022, 0.008, 0.2), Vector3(-0.04, LEDGE_TOP + 0.004, ledge_len * 0.5 - 0.22), _iron, Vector3(0.0, -18.0, 0.0))
	HouseProps.add_box(ledge, "FlatTin", Vector3(0.12, 0.03, 0.09), Vector3(0.0, LEDGE_TOP + 0.015, -ledge_len * 0.5 + 0.1), _brass, Vector3(0.0, 20.0, 0.0))


## One of the wardrobe's doors: `side` -1 is the left one, +1 the right one. A hinge node at the leaf's outer front corner (it turns about Y; the leaf runs from it toward the middle), the leaf with its frame and panels, the knob.
func _wardrobe_door(door_name: String, side: float, frame: StandardMaterial3D, panel: StandardMaterial3D, iron: StandardMaterial3D) -> Node3D:
	var hinge: Node3D = Node3D.new()
	hinge.name = door_name
	hinge.position = Vector3(side * WARDROBE_WIDTH * 0.5, WARDROBE_DOOR_BOTTOM, WARDROBE_DEPTH * 0.5)
	wardrobe.add_child(hinge)
	var w: float = WARDROBE_DOOR_WIDTH
	var h: float = WARDROBE_DOOR_TOP - WARDROBE_DOOR_BOTTOM
	var t: float = WARDROBE_DOOR_THICK
	# (The leaf's middle, along it from the hinge toward the wardrobe's middle.)
	var mid_x: float = -side * w * 0.5
	HouseProps.add_box(hinge, "Leaf", Vector3(w, h, t), Vector3(mid_x, h * 0.5, -t * 0.5), panel)
	var stile: float = 0.07
	for edge: float in [0.0, 1.0]:
		HouseProps.add_box(hinge, "Stile", Vector3(stile, h, 0.008), Vector3(-side * (stile * 0.5 + edge * (w - stile)), h * 0.5, 0.004), frame)
	for rail: Vector2 in [Vector2(0.05, 0.1), Vector2(0.6, 0.08), Vector2(h - 0.04, 0.08)]:
		HouseProps.add_box(hinge, "Rail", Vector3(w - stile * 2.0, rail.y, 0.008), Vector3(mid_x, rail.x, 0.004), frame)
	var knob_x: float = -side * (w - WARDROBE_KNOB_IN)
	var knob_y: float = WARDROBE_KNOB_HEIGHT - WARDROBE_DOOR_BOTTOM
	HouseProps.add_cylinder(hinge, "KnobStem", 0.007, 0.03, Vector3(knob_x, knob_y, 0.015), iron, Vector3(90.0, 0.0, 0.0))
	HouseProps.add_cylinder(hinge, "Knob", 0.017, 0.016, Vector3(knob_x, knob_y, 0.034), iron, Vector3(90.0, 0.0, 0.0))
	HouseProps.add_box(hinge, "KnobRose", Vector3(0.03, 0.05, 0.004), Vector3(knob_x, knob_y, 0.009), iron)
	HouseProps.add_solid(hinge, "Solid", Vector3(w, h, t), Vector3(mid_x, h * 0.5, -t * 0.5))
	return hinge


## An empty wire hanger hanging from the rail at `at` (its hook on the rail, its shoulders along the wardrobe's depth).
func _hanger(parent: Node3D, at: Vector3, wire: StandardMaterial3D) -> void:
	var hanger: Node3D = Node3D.new()
	hanger.name = "Hanger"
	hanger.position = at
	parent.add_child(hanger)
	HouseProps.add_cylinder(hanger, "Hook", 0.003, 0.07, Vector3(0.0, -0.025, 0.0), wire)
	for shoulder: float in [-1.0, 1.0]:
		HouseProps.add_cylinder(hanger, "Shoulder", 0.003, 0.21, Vector3(0.0, -0.1025, shoulder * 0.095), wire, Vector3(-shoulder * 66.0, 0.0, 0.0))
	HouseProps.add_cylinder(hanger, "Bar", 0.003, 0.38, Vector3(0.0, -0.145, 0.0), wire, Vector3(90.0, 0.0, 0.0))


## The furniture models' wood (`wood_cabinet_*`: their colour, normal and roughness maps), tinted to `tint` (darker and duller for an old piece), mapped on the box's own faces at a metre a tile.
func _aged_wood(tint: Color) -> StandardMaterial3D:
	var result: StandardMaterial3D = StandardMaterial3D.new()
	result.albedo_color = tint
	result.albedo_texture = load(WOOD_COLOR_PATH) as Texture2D
	result.normal_enabled = true
	result.normal_texture = load(WOOD_NORMAL_PATH) as Texture2D
	result.normal_scale = 0.6
	result.roughness_texture = load(WOOD_ROUGHNESS_PATH) as Texture2D
	result.roughness = 1.0
	result.uv1_triplanar = true
	result.uv1_scale = Vector3(1.0, 1.0, 1.0)
	return result


## Zone 3, the low shelf on the back wall: an open tin, and a few of a child's things on the lower board.
func _build_shelf_zone(corner: Node3D) -> void:
	var shelf: Node3D = Node3D.new()
	shelf.name = "BackShelf"
	shelf.position = Vector3(SHELF_X, SignalTowerBuilder.FLOOR_TOP, HQ_WALL_Z + 0.2)
	corner.add_child(shelf)
	HouseProps.add_box(shelf, "Top", Vector3(1.1, 0.04, 0.36), Vector3(0.0, 0.44, 0.0), _wood_pale)
	HouseProps.add_box(shelf, "Lower", Vector3(1.1, 0.03, 0.36), Vector3(0.0, 0.18, 0.0), _wood)
	for side_x: float in [-0.53, 0.53]:
		HouseProps.add_box(shelf, "End", Vector3(0.04, 0.46, 0.36), Vector3(side_x, 0.23, 0.0), _wood)
	HouseProps.add_solid(shelf, "Solid", Vector3(1.1, 0.46, 0.36), Vector3(0.0, 0.23, 0.0))
	# On the lower board: a stack of three picture books and a jam jar of pencils.
	for book: int in 3:
		HouseProps.add_box(
			shelf, "Book%d" % book, Vector3(0.2, 0.025, 0.15), Vector3(-0.3, 0.2 + 0.0125 + 0.025 * float(book), 0.02),
			HouseProps.material([Color(0.5, 0.2, 0.15), Color(0.2, 0.35, 0.45), Color(0.55, 0.45, 0.2)][book], 0.9), Vector3(0.0, 6.0 * float(book - 1), 0.0)
		)
	# (An opaque clay pot: a see through glass jar sorted wrongly against the boards and seemed to glitch inside the shelf.)
	HouseProps.add_cylinder(shelf, "Pot", 0.045, 0.1, Vector3(0.3, 0.245, 0.02), HouseProps.material(Color(0.55, 0.36, 0.26), 0.85))

	# The open tin on the top board, its lid lying beside it.
	photo_tin = Node3D.new()
	photo_tin.name = "Tin"
	photo_tin.position = Vector3(-0.05, 0.464, 0.0)
	shelf.add_child(photo_tin)
	var tin_material: StandardMaterial3D = HouseProps.material(Color(0.62, 0.64, 0.6), 0.4, 0.6)
	tin_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tin_mesh: CylinderMesh = CylinderMesh.new()
	tin_mesh.top_radius = 0.095
	tin_mesh.bottom_radius = 0.09
	tin_mesh.height = 0.07
	tin_mesh.cap_top = false
	var tin_node: MeshInstance3D = MeshInstance3D.new()
	tin_node.name = "Body"
	tin_node.mesh = tin_mesh
	tin_node.material_override = tin_material
	# (Its inside is drawn from behind the wall: it must not cast a shadow onto itself, which showed as a spiky fan.)
	tin_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tin_node.position = Vector3(0.0, 0.035, 0.0)
	photo_tin.add_child(tin_node)
	HouseProps.add_cylinder(photo_tin, "Lid", 0.1, 0.008, Vector3(0.24, 0.004, 0.02), tin_material, Vector3(0.0, 0.0, 6.0))


## Puts a photograph (a Collectible scene) where it lies. Plain nodes first: in the editor the scripts of
## instanced scenes are placeholders and a cast gives nothing.
func _place_photo(item_id: String, scene_path: String, parent: Node3D, pos: Vector3, rotation_degrees_value: Vector3) -> void:
	var photo: Node3D = (load(scene_path) as PackedScene).instantiate() as Node3D
	photo.name = item_id.capitalize().replace(" ", "")
	photo.position = pos
	photo.rotation_degrees = rotation_degrees_value
	parent.add_child(photo)
	photos[item_id] = photo


func _place_ground_item(key: StringName, scene_path: String, parent: Node3D, pos: Vector3, rotation_degrees_value: Vector3) -> void:
	var item: Node3D = (load(scene_path) as PackedScene).instantiate() as Node3D
	item.name = str(key).capitalize().replace(" ", "")
	item.position = pos
	item.rotation_degrees = rotation_degrees_value
	parent.add_child(item)
	ground_items[key] = item as Inspectable


func _stool(parent: Node3D, stool_name: String, pos: Vector3, yaw: float) -> void:
	var stool: Node3D = Node3D.new()
	stool.name = stool_name
	stool.position = pos
	stool.rotation_degrees = Vector3(0.0, yaw, 0.0)
	parent.add_child(stool)
	HouseProps.add_cylinder(stool, "Seat", 0.18, 0.04, Vector3(0.0, 0.46, 0.0), _wood_pale)
	for leg: int in 3:
		var angle: float = TAU * float(leg) / 3.0
		var leg_node: MeshInstance3D = HouseProps.add_cylinder(
			stool, "Leg%d" % leg, 0.02, 0.48, Vector3(cos(angle) * 0.11, 0.23, sin(angle) * 0.11), _wood
		)
		leg_node.rotation = Vector3(-sin(angle) * 0.12, 0.0, cos(angle) * 0.12)
	HouseProps.add_solid(stool, "Solid", Vector3(0.34, 0.48, 0.34), Vector3(0.0, 0.24, 0.0))


## A wooden crate: corner posts and a band of slats at the top and bottom. `solid` adds the collision.
func _crate(parent: Node3D, crate_name: String, size: Vector3, pos: Vector3, yaw: float, solid: bool = true) -> void:
	var crate: Node3D = Node3D.new()
	crate.name = crate_name
	crate.position = pos
	crate.rotation_degrees = Vector3(0.0, yaw, 0.0)
	parent.add_child(crate)
	HouseProps.add_box(crate, "Body", size, Vector3(0.0, size.y * 0.5, 0.0), _wood)
	for post_x: float in [-1.0, 1.0]:
		for post_z: float in [-1.0, 1.0]:
			HouseProps.add_box(
				crate, "Post", Vector3(0.045, size.y + 0.004, 0.045),
				Vector3(post_x * (size.x * 0.5 - 0.02), size.y * 0.5, post_z * (size.z * 0.5 - 0.02)), _wood_pale
			)
	for slat_y: float in [0.05, size.y - 0.05]:
		HouseProps.add_box(crate, "Slat", Vector3(size.x + 0.008, 0.06, size.z + 0.008), Vector3(0.0, slat_y, 0.0), _wood_pale)
	if solid:
		HouseProps.add_solid(crate, "Solid", size, Vector3(0.0, size.y * 0.5, 0.0))


# ============================================================
# THE CONTROL CABIN
# ============================================================

func _build_cabin() -> void:
	var cabin: Node3D = Node3D.new()
	cabin.name = "Cabin"
	add_child(cabin)
	_build_lever_frame(cabin)
	_build_stove(cabin)
	_build_desk(cabin)
	_build_bench(cabin)
	_scatter_glass(cabin)
	_build_polaroid(cabin)
	_build_cabin_lighting(cabin)


## The signal box's levers (the model), standing on the floor in front of the windows with the plate towards the room: the file's +X (the operator's
## side) is turned to face -Z and its length runs along X.
## Sophia's instant camera, left on the east window's sill with its lens to the glass.
func _build_polaroid(cabin: Node3D) -> void:
	polaroid = TowerPolaroid.new()
	polaroid.name = "SophiaCamera"
	cabin.add_child(polaroid)
	polaroid.stand_on_sill()


## Where the lantern stands (on the desk, tower frame), how strong its light is and how far it reaches; where the moon comes from and what it falls on (the sill). The lantern is at the desk's end by the camera's window,
## the back corner, at the sill's height: its warm light rakes along the sill and picks the camera out from the room (and from the door, its glow leads the eye to it), while the moon comes in on it cold from outside.
const LANTERN_AT: Vector3 = Vector3(-0.12, SignalTowerBuilder.BASE_HEIGHT + 0.775, -1.86)
const LANTERN_ENERGY: float = 0.3
const LANTERN_RANGE: float = 2.9
const MOON_FROM: Vector3 = Vector3(-0.2, 6.5, -4.7)
const MOON_AT: Vector3 = Vector3(-0.95, 3.85, -2.03)
const MOON_ENERGY: float = 2.4


## The cabin's light and the traces of the last person who used the camera: all of it small, and all of it within a metre or two of the camera's window.
func _build_cabin_lighting(cabin: Node3D) -> void:
	_build_desk_lantern(cabin)
	_build_window_moonlight(cabin)
	_build_camera_traces(cabin)


## A hurricane lantern on the desk, turned down low, as someone left it: the same design as the camp's (`FigClearingProps`), a smaller light. It is what the room is lit by when the player comes in: a warm pool on the desk
## and the log book, the telegraph catching it, and the window's end of the room just reached.
func _build_desk_lantern(cabin: Node3D) -> void:
	var lantern: Node3D = Node3D.new()
	lantern.name = "DeskLantern"
	lantern.position = LANTERN_AT
	cabin.add_child(lantern)
	var iron: StandardMaterial3D = HouseProps.material(Color(0.08, 0.08, 0.09), 0.5, 0.6)
	HouseProps.add_cylinder(lantern, "Base", 0.058, 0.02, Vector3(0.0, 0.01, 0.0), iron)
	HouseProps.add_cylinder(lantern, "Fuel", 0.04, 0.03, Vector3(0.0, 0.035, 0.0), HouseProps.material(Color(0.55, 0.5, 0.35), 0.5, 0.6))
	var glass: StandardMaterial3D = HouseProps.material(Color(1.0, 0.8, 0.5), 0.3)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.66, 0.3)
	glass.emission_energy_multiplier = 1.5
	HouseProps.add_cylinder(lantern, "Glass", 0.046, 0.13, Vector3(0.0, 0.115, 0.0), glass)
	for rib: int in 4:
		var around: float = deg_to_rad(45.0 + 90.0 * float(rib))
		HouseProps.add_cylinder(lantern, "Rib", 0.004, 0.14, Vector3(sin(around) * 0.049, 0.115, cos(around) * 0.049), iron)
	HouseProps.add_cylinder(lantern, "Top", 0.062, 0.022, Vector3(0.0, 0.192, 0.0), iron)
	HouseProps.add_cylinder(lantern, "Chimney", 0.02, 0.035, Vector3(0.0, 0.22, 0.0), iron)
	HouseProps.add_ring(lantern, "Bail", 0.052, 0.058, Vector3(0.0, 0.225, 0.0), iron)
	var flame: StandardMaterial3D = HouseProps.material(Color(1.0, 0.9, 0.6), 0.3)
	flame.emission_enabled = true
	flame.emission = Color(1.0, 0.8, 0.45)
	flame.emission_energy_multiplier = 2.2
	HouseProps.add_cylinder(lantern, "Flame", 0.008, 0.03, Vector3(0.0, 0.075, 0.0), flame)
	HouseProps.add_solid(lantern, "Solid", Vector3(0.12, 0.2, 0.12), Vector3(0.0, 0.1, 0.0))
	lantern_light = OmniLight3D.new()
	lantern_light.name = "Light"
	lantern_light.position = Vector3(0.0, 0.12, 0.0)
	lantern_light.light_color = Color(1.0, 0.68, 0.38)
	lantern_light.light_energy = LANTERN_ENERGY
	# No specular: the floorboards are glossy, and seen from the floor (the fall shot, Juliana on her back) the lantern on the desk under the window made a soft bright blob on them that slid across the floor as the camera moved
	# (a highlight is view dependent: it is not a light that moves). Its diffuse light, the warm pool on the desk, the wall and the floor near it, is unchanged.
	lantern_light.light_specular = 0.0
	lantern_light.omni_range = LANTERN_RANGE
	lantern_light.omni_attenuation = 1.3
	lantern_light.light_volumetric_fog_energy = 0.0
	lantern_light.shadow_enabled = false
	lantern.add_child(lantern_light)
	_lantern_noise = FastNoiseLite.new()
	_lantern_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_lantern_noise.seed = 77


## The moon, coming in through the broken east window: a narrow cold light from outside and above that falls on the window's sill, the camera on it, and a little of the floor inside; its window is the pattern (the panes'
## cross, a projected texture), so it is the window's own light and not a spot. No shadows (it reaches only what the window opens on, and what is behind the wall is not lit from this side).
func _build_window_moonlight(cabin: Node3D) -> void:
	moonlight = SpotLight3D.new()
	moonlight.name = "WindowMoonlight"
	moonlight.light_color = Color(0.62, 0.76, 0.96)
	moonlight.light_energy = MOON_ENERGY
	moonlight.light_specular = 0.5
	moonlight.light_indirect_energy = 0.0
	moonlight.light_volumetric_fog_energy = 0.0
	moonlight.spot_range = 8.0
	moonlight.spot_angle = 15.0
	moonlight.spot_attenuation = 0.8
	moonlight.shadow_enabled = false
	moonlight.light_projector = _window_pattern()
	cabin.add_child(moonlight)
	moonlight.transform = Transform3D(Basis.looking_at(MOON_AT - MOON_FROM, Vector3.UP), MOON_FROM)


## The pattern the moon is cut into by the window: a rounded pane of light divided by the cross of the frame, soft at the edges (the texture is filtered), black outside the window.
func _window_pattern() -> ImageTexture:
	var size: int = 128
	var image: Image = Image.create(size, size, false, Image.FORMAT_L8)
	for y: int in size:
		for x: int in size:
			var nx: float = (float(x) + 0.5) / float(size) - 0.5
			var ny: float = (float(y) + 0.5) / float(size) - 0.5
			var inside: float = smoothstep(0.34, 0.3, absf(nx)) * smoothstep(0.38, 0.34, absf(ny))
			var bar_v: float = smoothstep(0.012, 0.03, absf(nx - 0.2))
			var bar_h: float = smoothstep(0.012, 0.03, absf(ny + 0.22))
			var lit: float = inside * bar_v * bar_h
			image.set_pixel(x, y, Color(lit, lit, lit, 1.0))
	return ImageTexture.create_from_image(image)


## What is left of the one who used the camera last, within reach of her hand: two scraps of film backing, one on the sill and one that fell, and a clean patch in the dust on the sill where the camera was set down.
func _build_camera_traces(cabin: Node3D) -> void:
	var traces: Node3D = Node3D.new()
	traces.name = "CameraTraces"
	cabin.add_child(traces)
	var paper: StandardMaterial3D = HouseProps.material(Color(0.62, 0.6, 0.55), 0.95)
	var wipe: StandardMaterial3D = HouseProps.material(Color(0.86, 0.85, 0.82), 0.9)
	wipe.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wipe.albedo_color.a = 0.4
	var sill: float = TowerPolaroid.SILL_AT.y
	HouseProps.add_box(traces, "Wipe", Vector3(0.21, 0.0006, 0.15), Vector3(TowerPolaroid.SILL_AT.x - 0.005, sill + 0.0008, TowerPolaroid.SILL_AT.z + 0.01), wipe, Vector3(0.0, 8.0, 0.0))
	HouseProps.add_box(traces, "Scrap0", Vector3(0.05, 0.001, 0.068), Vector3(TowerPolaroid.SILL_AT.x - 0.17, sill + 0.001, TowerPolaroid.SILL_AT.z + 0.03), paper, Vector3(0.0, 34.0, 0.0))
	HouseProps.add_box(traces, "Scrap1", Vector3(0.048, 0.0012, 0.064), Vector3(TowerPolaroid.SILL_AT.x - 0.03, SignalTowerBuilder.BASE_HEIGHT + 0.0015, TowerPolaroid.SILL_AT.z + 0.46), paper, Vector3(2.0, -52.0, 3.0))


func _build_lever_frame(cabin: Node3D) -> void:
	lever_frame = Node3D.new()
	lever_frame.name = "LeverFrame"
	lever_frame.position = LEVER_FRAME
	cabin.add_child(lever_frame)

	var model: Node3D = LEVERS_SCENE.instantiate() as Node3D
	model.name = "Model"
	var turn: Basis = Basis(Vector3.UP, PI * 0.5)
	var centre: Vector3 = LEVERS_BOX.get_center()
	model.transform = Transform3D(turn, -(turn * Vector3(centre.x, LEVERS_BOX.position.y, centre.z)))
	lever_frame.add_child(model)
	# The plate is solid up to knee height; the levers themselves are thin and are not.
	HouseProps.add_solid(lever_frame, "Solid", Vector3(1.9, 0.5, 1.17), Vector3(0.0, 0.25, 0.0))


func _build_stove(cabin: Node3D) -> void:
	var stove: Node3D = Node3D.new()
	stove.name = "Stove"
	stove.position = STOVE_POSITION
	cabin.add_child(stove)
	HouseProps.add_cylinder(stove, "Body", 0.27, 0.72, Vector3(0.0, 0.5, 0.0), _iron)
	HouseProps.add_cylinder(stove, "Top", 0.29, 0.03, Vector3(0.0, 0.875, 0.0), _rust)
	for leg: int in 4:
		var angle: float = TAU * (float(leg) + 0.5) / 4.0
		HouseProps.add_box(stove, "Leg%d" % leg, Vector3(0.05, 0.14, 0.05), Vector3(cos(angle) * 0.2, 0.07, sin(angle) * 0.2), _iron)
	HouseProps.add_box(stove, "Door", Vector3(0.2, 0.22, 0.02), Vector3(0.0, 0.5, 0.265), _rust)
	HouseProps.add_box(stove, "DoorHandle", Vector3(0.02, 0.1, 0.02), Vector3(0.07, 0.5, 0.285), _brass)
	# The pipe up to the ceiling (where the roof's stovepipe takes it on).
	var pipe_height: float = SignalTowerBuilder.STOVE_PIPE_TOP - 0.9
	HouseProps.add_cylinder(stove, "Pipe", 0.075, pipe_height, Vector3(0.0, 0.9 + pipe_height * 0.5, 0.0), _iron)
	HouseProps.add_cylinder(stove, "PipeBand", 0.085, 0.05, Vector3(0.0, 1.6, 0.0), _rust)
	HouseProps.add_solid(stove, "Solid", Vector3(0.56, 0.9, 0.56), Vector3(0.0, 0.45, 0.0))


func _build_desk(cabin: Node3D) -> void:
	var desk: Node3D = Node3D.new()
	desk.name = "Desk"
	desk.position = Vector3(0.4, SignalTowerBuilder.BASE_HEIGHT, -1.68)
	cabin.add_child(desk)
	HouseProps.add_box(desk, "Top", Vector3(1.3, 0.05, 0.6), Vector3(0.0, 0.75, 0.0), _wood)
	for leg_x: float in [-0.6, 0.6]:
		for leg_z: float in [-0.25, 0.25]:
			HouseProps.add_box(desk, "Leg", Vector3(0.06, 0.74, 0.06), Vector3(leg_x, 0.37, leg_z), _wood)
	HouseProps.add_box(desk, "Drawer", Vector3(0.5, 0.14, 0.5), Vector3(0.35, 0.64, 0.0), _wood_pale)
	HouseProps.add_box(desk, "DrawerKnob", Vector3(0.04, 0.02, 0.02), Vector3(0.35, 0.64, 0.26), _brass)
	HouseProps.add_solid(desk, "Solid", Vector3(1.3, 0.8, 0.6), Vector3(0.0, 0.4, 0.0))

	# The telegraph: a brass key on a wooden base with a sounder beside it, and the open log book.
	HouseProps.add_box(desk, "TelegraphBase", Vector3(0.24, 0.03, 0.14), Vector3(-0.4, 0.79, 0.05), _wood_pale)
	HouseProps.add_box(desk, "TelegraphKey", Vector3(0.1, 0.012, 0.02), Vector3(-0.4, 0.82, 0.06), _brass, Vector3(0.0, 0.0, 4.0))
	HouseProps.add_cylinder(desk, "TelegraphKnob", 0.012, 0.02, Vector3(-0.35, 0.84, 0.06), HouseProps.material(Color(0.05, 0.05, 0.05), 0.5))
	HouseProps.add_box(desk, "Sounder", Vector3(0.07, 0.07, 0.05), Vector3(-0.47, 0.84, 0.0), _iron)
	HouseProps.add_box(desk, "LogCover", Vector3(0.34, 0.012, 0.24), Vector3(0.1, 0.781, 0.05), HouseProps.material(Color(0.2, 0.1, 0.07), 0.9), Vector3(0.0, 8.0, 0.0))
	HouseProps.add_box(desk, "LogPages", Vector3(0.3, 0.014, 0.21), Vector3(0.1, 0.789, 0.05), HouseProps.material(HouseProps.PAPER, 0.96), Vector3(0.0, 8.0, 0.0))
	# (No stool by it: the one that stood here was in the way from the door to the camera on the sill, and in the line of sight to it.)


## A plain wooden bench along the +X wall, between the balcony door and the small window.
func _build_bench(cabin: Node3D) -> void:
	var bench: Node3D = Node3D.new()
	bench.name = "Bench"
	# (Its legs stand 0.03 m off the wall: they used to sink into it.)
	bench.position = Vector3(SignalTowerBuilder.ROOM_HALF - 0.255, SignalTowerBuilder.BASE_HEIGHT, 0.45)
	cabin.add_child(bench)
	HouseProps.add_box(bench, "Seat", Vector3(0.42, 0.04, 1.1), Vector3(0.0, 0.42, 0.0), _wood_pale)
	for leg_x: float in [-0.17, 0.17]:
		for leg_z: float in [-0.46, 0.46]:
			HouseProps.add_box(bench, "Leg", Vector3(0.05, 0.4, 0.05), Vector3(leg_x, 0.2, leg_z), _wood)
	HouseProps.add_box(bench, "Stretcher", Vector3(0.04, 0.04, 0.9), Vector3(0.0, 0.14, 0.0), _wood)
	HouseProps.add_solid(bench, "Solid", Vector3(0.42, 0.44, 1.1), Vector3(0.0, 0.22, 0.0))


## Splinters of the broken panes on the floor under the windows.
func _scatter_glass(cabin: Node3D) -> void:
	var shards: Node3D = Node3D.new()
	shards.name = "GlassShards"
	cabin.add_child(shards)
	var reach: float = SignalTowerBuilder.ROOM_HALF - 0.15
	for i: int in 26:
		var wall: int = _rng.randi_range(0, 2)
		var along: float = _rng.randf_range(-1.5, 1.5)
		var out: float = reach - _rng.randf_range(0.0, 0.7)
		var pos: Vector3 = Vector3(along, SignalTowerBuilder.BASE_HEIGHT + 0.006, out)
		if wall == 1:
			pos = Vector3(along, SignalTowerBuilder.BASE_HEIGHT + 0.006, -out)
		elif wall == 2:
			pos = Vector3(-out, SignalTowerBuilder.BASE_HEIGHT + 0.006, along)

		var shard: MeshInstance3D = HouseProps.add_box(
			shards, "Shard%d" % i, Vector3(_rng.randf_range(0.02, 0.09), 0.003, _rng.randf_range(0.02, 0.09)), pos, _glass
		)
		shard.rotation_degrees = Vector3(0.0, _rng.randf_range(0.0, 180.0), 0.0)
