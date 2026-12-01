extends SceneTree

## Paints the altered versions of three of the scrapbook's fixed photographs (the ones shown after the forest loop, `PhotoAlbum.altered_memory_textures`), from the originals:
##
##   photo_memory_1 (the rainy street, "after the rain")  -> the windows have gone dark, but one; the bicycle that leant at the kerb is gone.
##   photo_memory_3 (Juli at the station)                 -> nobody sits on the bench: the rails run on behind it, the two cups are still there.
##   photo_memory_4 (the bakery cat)                      -> the shop is dark and empty, and the cat on the steps is lying dead.
##
## (photo_memory_2, Lucas and the bicycle, and the house photograph are not touched.) The compositions are the originals': only what is wrong in them is painted, in the originals' own flat style, grain and vignette (the original's own pixels are copied to
## cover what is taken away, and the paint is given the original's grain). Run it from the project folder; it writes `photo_memory_N_altered.png` next to the originals:
##
##   godot --headless --path . --script res://tools/bake_altered_memories.gd
##
## Nothing here reads the game: it only needs the images.

const DIR: String = "res://assets/textures/photos/"


func _init() -> void:
	_bake_street()
	_bake_station()
	_bake_cat()
	quit()


# ============================================================
# PHOTO 1: the street
# ============================================================

func _bake_street() -> void:
	var img: Image = _load("photo_memory_1.png")
	var src: Image = img.duplicate()
	# The bicycle: two rings, a red frame and two black struts; removed by copying the ground next to them over them.
	var mask: Dictionary = {}
	var wheel_a: Vector2 = Vector2(698.9, 735.0)
	var wheel_b: Vector2 = Vector2(842.2, 735.0)
	for y: int in range(600, 810):
		for x: int in range(620, 925):
			var p: Vector2 = Vector2(x, y)
			var on: bool = absf(p.distance_to(wheel_a) - 65.5) < 10.0 or absf(p.distance_to(wheel_b) - 65.5) < 10.0
			on = on or _seg_dist(p, Vector2(697.8, 735.0), Vector2(770.0, 657.0)) < 9.0
			on = on or _seg_dist(p, Vector2(770.0, 657.0), Vector2(842.0, 735.0)) < 9.0
			on = on or _seg_dist(p, Vector2(697.8, 735.0), Vector2(790.0, 735.0)) < 9.0
			on = on or _seg_dist(p, Vector2(761.0, 615.5), Vector2(770.0, 655.5)) < 10.0
			on = on or _seg_dist(p, Vector2(826.7, 626.7), Vector2(842.0, 735.0)) < 10.0
			var c: Color = src.get_pixel(x, y)
			# The bicycle's own colours (the red frame, the black tyres and struts) within a wider reach of it.
			if not on and (c.r8 > 120 and c.g8 < 100 and c.b8 < 100 or _luma(c) < 0.15):
				on = _seg_dist(p, Vector2(697.8, 735.0), Vector2(842.0, 735.0)) < 80.0 and absf(p.y - 735.0) < 130.0
			if on:
				mask[Vector2i(x, y)] = true

	_inpaint(img, src, mask)
	# The mended ground gets a few of the street's own flat cobbles (the same greys, the same flat ovals), so that it is the same kind of surface as the rest.
	var before: Image = img.duplicate()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 311
	var greys: Array[Color] = [Color8(84, 84, 84), Color8(72, 72, 72), Color8(96, 93, 93), Color8(64, 64, 65), Color8(90, 88, 88)]
	for i: int in 11:
		var cy: float = rng.randf_range(655.0, 795.0)
		var edge: float = 771.0 + (cy - 654.0) * 0.63
		var cx: float = rng.randf_range(640.0, edge - 24.0)
		_ellipse(img, Vector2(cx, cy), Vector2(rng.randf_range(16.0, 38.0), rng.randf_range(7.0, 15.0)), 0.0, greys[rng.randi() % greys.size()])
	for y: int in range(640, 810):
		for x: int in range(620, 800):
			if not img.get_pixel(x, y).is_equal_approx(before.get_pixel(x, y)):
				var noise: float = rng.randfn(0.0, 0.0105)
				img.set_pixel(x, y, _with_grain(img.get_pixel(x, y), Color(noise, noise * 0.9, noise * 0.85, 0.0)))

	# The windows: every lit window goes out, except one in the middle of the street.
	for y: int in range(422, 592):
		for x: int in range(52, 972):
			var c: Color = src.get_pixel(x, y)
			# A lit window is a pale yellow: saturated a little, but less than the yellow house, and not as green as the green one.
			var sat: float = (c.r - c.b) / maxf(c.r, 0.01)
			if c.r > 0.62 and sat > 0.26 and sat < 0.62 and c.g / c.r > 0.8 and c.g / c.r < 1.04:
				if x >= 512 and x <= 612 and y >= 425 and y <= 520:
					continue

				# Dark glass: the grain and the light's falloff of the original are kept, the yellow is not.
				img.set_pixel(x, y, _with_grain(Color(0.07, 0.09, 0.11, 1.0), _grain(src, x, y)))
	_save(img, "photo_memory_1_altered.png")


# ============================================================
# PHOTO 3: the station
# ============================================================

func _bake_station() -> void:
	var img: Image = _load("photo_memory_3.png")
	var src: Image = img.duplicate()
	# The bed of the track is a little darker than the floor and the wall it lies on: seen to the right of the head (y 465) and, below the bench, between the rails (y 742), where the floor beside it is also seen.
	var bed_top: Color = _mean(src, Rect2i(580, 472, 8, 16))
	var bed_offset: Color = _mean(src, Rect2i(440, 735, 30, 14)) - _mean(src, Rect2i(260, 735, 30, 14))
	var tie: Color = _mean(src, Rect2i(360, 604, 12, 8))
	var rail: Color = Color8(190, 180, 155)
	# The person: a head and a body.
	var head: Vector2 = Vector2(505.5, 456.0)
	var in_hole: Callable = func(x: int, y: int) -> bool:
		var e: Vector2 = Vector2((float(x) - head.x) / 74.5, (float(y) - head.y) / 85.0)
		if e.length() <= 1.0:
			return true
		if y >= 515 and y <= 686:
			var t: float = clampf((float(y) - 518.0) / (682.0 - 518.0), 0.0, 1.0)
			var left: float = lerpf(401.0, 368.0, t) - 3.0
			var right: float = lerpf(611.0, 645.0, t) + 3.0
			return float(x) >= left and float(x) <= right
		return false

	for y: int in range(370, 690):
		var left_mean: Color = _mean(src, Rect2i(250, y - 1, 90, 3))
		var right_mean: Color = _mean(src, Rect2i(800, y - 1, 22, 3))
		# The photograph is brightest in its middle and darkens toward its sides: the row's light is taken as c0 + k * (distance from the middle)^2 from its two clean ends.
		var span_l: float = 217.5 * 217.5
		var span_r: float = 298.5 * 298.5
		var curve: Color = (right_mean - left_mean) * (1.0 / (span_r - span_l))
		var bed: Color = bed_top.lerp(left_mean + bed_offset, clampf((float(y) - 627.0) / 13.0, 0.0, 1.0))
		for x: int in range(360, 656):
			if not in_hole.call(x, y):
				continue

			# What was behind: the wall and the floor (copied from the left of the person, the same rows, and carried across by how the rows change from left to right) ...
			var sx: int = 250 + _pingpong(x - 368, 90)
			var grain: Color = _grain(src, sx, y)
			var base: Color = src.get_pixel(sx, y)
			var here: float = (float(x) - 512.5) * (float(x) - 512.5) - span_l
			var there: float = (float(sx) - 512.5) * (float(sx) - 512.5) - span_l
			var shift: Color = curve * (here - there)
			base = Color(base.r + shift.r, base.g + shift.g, base.b + shift.b, 1.0)
			var out: Color = base
			# ... the bed of the track ...
			var right_edge: float = 578.0 + (float(y) - 420.0) * 0.283
			var left_edge: float = 1025.0 - right_edge
			if y >= 420 and y < 672:
				var cover: float = clampf(minf(float(x) - left_edge, right_edge - float(x)) + 0.5, 0.0, 1.0)
				if cover > 0.0:
					out = out.lerp(_with_grain(bed, grain), cover)
			# ... its sleepers ...
			var sleepers: Array = [[437.0, 446.0, 76.0], [456.0, 469.0, 95.0], [491.0, 504.0, 119.5], [537.0, 553.0, 134.5], [599.0, 615.0, 154.0]]
			for s: Array in sleepers:
				var y0: float = s[0] as float
				var y1: float = s[1] as float
				if float(y) >= y0 - 0.5 and float(y) <= y1 + 0.5 and y < 672:
					var half: float = (s[2] as float) + 0.7 * (float(y) - (y0 + y1) * 0.5)
					var cover: float = clampf(minf(float(x) - (512.0 - half), (512.0 + half) - float(x)) + 0.5, 0.0, 1.0)
					cover *= clampf(minf(float(y) - y0, y1 - float(y)) + 1.0, 0.0, 1.0)
					if cover > 0.0:
						out = out.lerp(_with_grain(tie, grain), cover)
			# ... and the two rails, which come down to the bench.
			if y >= 430 and y <= 672:
				var rail_right: float = 610.0 + (float(y) - 717.0) * 0.244
				var rail_left: float = 1025.0 - rail_right
				var half_w: float = 1.1 + 1.0 * (float(y) - 430.0) / 242.0
				for rx: float in [rail_left, rail_right]:
					var cover: float = clampf(half_w + 0.5 - absf(float(x) - rx), 0.0, 1.0)
					if cover > 0.0:
						out = out.lerp(_with_grain(rail, grain), cover)
			img.set_pixel(x, y, out)

	_save(img, "photo_memory_3_altered.png")


# ============================================================
# PHOTO 4: the bakery cat
# ============================================================

func _bake_cat() -> void:
	var img: Image = _load("photo_memory_4.png")
	var src: Image = img.duplicate()
	var fur: Color = _mean(src, Rect2i(400, 780, 20, 10))
	var stripe: Color = _mean(src, Rect2i(352, 700, 3, 6))
	var glass_rects: Array[Rect2i] = [Rect2i(142, 340, 396, 268), Rect2i(654, 348, 216, 172)]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1953

	# The live cat goes: its rows are copied over it from the steps and the wall to its left.
	var in_cat: Callable = func(x: int, y: int) -> bool:
		if Vector2((float(x) - 427.0) / 145.0, (float(y) - 744.0) / 82.0).length() <= 1.0:
			return true
		if Vector2((float(x) - 520.0) / 76.0, (float(y) - 722.0) / 65.0).length() <= 1.0:
			return true
		# Both ears, with a margin.
		if _in_tri(Vector2(x, y), Vector2(458, 710), Vector2(514, 630), Vector2(560, 710)) or _in_tri(Vector2(x, y), Vector2(520, 712), Vector2(572, 630), Vector2(606, 724)):
			return true
		# The tail.
		return x >= 250 and x <= 334 and y >= 742 and y <= 792

	for y: int in range(624, 824):
		for x: int in range(250, 600):
			if in_cat.call(x, y):
				img.set_pixel(x, y, _step_fill(src, x, y))

	# The shop is dark: its two glass panes are put out and the bread is gone from the window.
	for rect: Rect2i in glass_rects:
		for y: int in range(rect.position.y, rect.end.y):
			for x: int in range(rect.position.x, rect.end.x):
				var t: float = float(y - rect.position.y) / float(rect.size.y)
				var base: float = 0.135 + 0.045 * t
				var noise: float = rng.randfn(0.0, 0.0105)
				img.set_pixel(x, y, _with_grain(Color(base * 0.9, base, base * 1.2, 1.0), Color(noise, noise * 0.9, noise * 0.85, 0.0)))

	# (the steps and the wall darken toward the sides of the photograph, and so does what is copied over the cat: see `_step_fill`)
	# (A loaf of the window spilled over the frame: the frame is copied over it from higher up its bar.)
	for y: int in range(560, 610):
		for x: int in range(538, 552):
			img.set_pixel(x, y, src.get_pixel(x, y - 80))

	# The cat, lying on its side on the steps, stiff: the same cat, the same fur and stripes.
	var body_c: Vector2 = Vector2(418.0, 776.0)
	# A dark stain on the step under it.
	_ellipse(img, Vector2(430.0, 806.0), Vector2(158.0, 17.0), -0.03, Color8(92, 66, 52))
	_ellipse(img, body_c, Vector2(150.0, 35.0), -0.045, fur)
	_capsule(img, Vector2(272.0, 782.0), Vector2(176.0, 796.0), 9.0, fur)
	# Four straight legs, stiff, reaching up from the body (each ends in a paw).
	var legs: Array = [[Vector2(352, 760), Vector2(336, 710)], [Vector2(398, 756), Vector2(402, 704)], [Vector2(468, 758), Vector2(486, 708)], [Vector2(514, 762), Vector2(540, 716)]]
	for leg: Array in legs:
		_capsule(img, leg[0] as Vector2, leg[1] as Vector2, 11.0, fur)
		_ellipse(img, (leg[1] as Vector2), Vector2(13.0, 10.0), 0.0, fur)
	# The head, fallen back at the end of the body, with its ears flat.
	_ellipse(img, Vector2(584.0, 790.0), Vector2(44.0, 33.0), 0.12, fur)
	_tri(img, Vector2(566, 766), Vector2(560, 738), Vector2(592, 760), fur)
	_tri(img, Vector2(594, 764), Vector2(612, 742), Vector2(618, 776), fur)
	# The stripes of the flank, straight now.
	for i: int in 4:
		var x0: float = 330.0 + 38.0 * float(i)
		_capsule(img, Vector2(x0, 770.0), Vector2(x0 - 4.0, 794.0), 3.2, stripe)

	# The grain of the original over what was painted (the photograph's paper is one surface).
	_regrain(img, src, Rect2i(160, 690, 480, 140), rng)
	_save(img, "photo_memory_4_altered.png")


# ============================================================
# DRAWING
# ============================================================

func _load(file: String) -> Image:
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(DIR + file))
	img.convert(Image.FORMAT_RGBA8)
	return img


func _save(img: Image, file: String) -> void:
	var path: String = ProjectSettings.globalize_path(DIR + file)
	img.save_png(path)
	print("wrote ", path)


func _luma(c: Color) -> float:
	return (c.r + c.g + c.b) / 3.0


func _mean(img: Image, rect: Rect2i) -> Color:
	var sum: Color = Color(0.0, 0.0, 0.0, 0.0)
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			sum += img.get_pixel(x, y)

	var count: float = float(rect.size.x * rect.size.y)
	return Color(sum.r / count, sum.g / count, sum.b / count, 1.0)


## The high-frequency part of a pixel (the paper's grain): the pixel minus the mean of the five pixels along its row (so that a horizontal edge in the picture is not taken for grain), held within a small range.
func _grain(img: Image, x: int, y: int) -> Color:
	var sum: Color = Color(0.0, 0.0, 0.0, 0.0)
	for dx: int in range(-2, 3):
		sum += img.get_pixel(x + dx, y)

	var mean: Color = Color(sum.r / 5.0, sum.g / 5.0, sum.b / 5.0, 1.0)
	var c: Color = img.get_pixel(x, y)
	return Color(clampf(c.r - mean.r, -0.05, 0.05), clampf(c.g - mean.g, -0.05, 0.05), clampf(c.b - mean.b, -0.05, 0.05), 0.0)


func _with_grain(base: Color, grain: Color) -> Color:
	return Color(clampf(base.r + grain.r, 0.0, 1.0), clampf(base.g + grain.g, 0.0, 1.0), clampf(base.b + grain.b, 0.0, 1.0), 1.0)


## Gives painted pixels the paper's grain: every pixel of `rect` that differs from `src` gets a little seeded noise of the size of the original's grain.
func _regrain(img: Image, src: Image, rect: Rect2i, rng: RandomNumberGenerator) -> void:
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var painted: Color = img.get_pixel(x, y)
			var before: Color = src.get_pixel(x, y)
			if painted.is_equal_approx(before):
				continue

			var noise: float = rng.randfn(0.0, 0.0105)
			img.set_pixel(x, y, _with_grain(painted, Color(noise, noise * 0.9, noise * 0.85, 0.0)))


func _pingpong(v: int, length: int) -> int:
	var m: int = posmod(v, length * 2)
	return m if m < length else length * 2 - 1 - m


func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _in_tri(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d1: float = (p.x - b.x) * (a.y - b.y) - (a.x - b.x) * (p.y - b.y)
	var d2: float = (p.x - c.x) * (b.y - c.y) - (b.x - c.x) * (p.y - c.y)
	var d3: float = (p.x - a.x) * (c.y - a.y) - (c.x - a.x) * (p.y - a.y)
	var neg: bool = d1 < 0.0 or d2 < 0.0 or d3 < 0.0
	var pos: bool = d1 > 0.0 or d2 > 0.0 or d3 > 0.0
	return not (neg and pos)


func _blend(img: Image, x: int, y: int, color: Color, cover: float) -> void:
	if cover <= 0.0 or x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return

	img.set_pixel(x, y, img.get_pixel(x, y).lerp(color, clampf(cover, 0.0, 1.0)))


func _ellipse(img: Image, centre: Vector2, radii: Vector2, angle: float, color: Color) -> void:
	var reach: int = int(maxf(radii.x, radii.y)) + 3
	var rot: Transform2D = Transform2D(angle, Vector2.ZERO).affine_inverse()
	for y: int in range(int(centre.y) - reach, int(centre.y) + reach):
		for x: int in range(int(centre.x) - reach, int(centre.x) + reach):
			var local: Vector2 = rot * (Vector2(x, y) - centre)
			var d: float = Vector2(local.x / radii.x, local.y / radii.y).length()
			var edge: float = (1.0 - d) * minf(radii.x, radii.y)
			_blend(img, x, y, color, edge + 0.5)


func _capsule(img: Image, a: Vector2, b: Vector2, radius: float, color: Color) -> void:
	var lo: Vector2 = Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(radius + 2.0, radius + 2.0)
	var hi: Vector2 = Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(radius + 2.0, radius + 2.0)
	for y: int in range(int(lo.y), int(hi.y) + 1):
		for x: int in range(int(lo.x), int(hi.x) + 1):
			var d: float = _seg_dist(Vector2(x, y), a, b)
			_blend(img, x, y, color, radius - d + 0.5)


func _tri(img: Image, a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	var lo: Vector2 = Vector2(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y))) - Vector2(2, 2)
	var hi: Vector2 = Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y))) + Vector2(2, 2)
	for y: int in range(int(lo.y), int(hi.y) + 1):
		for x: int in range(int(lo.x), int(hi.x) + 1):
			var p: Vector2 = Vector2(x, y)
			if _in_tri(p, a, b, c):
				_blend(img, x, y, color, 1.0)
			else:
				var d: float = minf(_seg_dist(p, a, b), minf(_seg_dist(p, b, c), _seg_dist(p, c, a)))
				_blend(img, x, y, color, 0.5 - d)


## Fills the masked pixels of `img` from the picture around them, a layer at a time from the outside in (each takes the mean of the eight neighbours that are known), and gives them the grain of a place beside them.
func _inpaint(img: Image, src: Image, mask: Dictionary, direct: Callable = Callable()) -> void:
	# The mask is grown by two pixels first (the anti-aliased edges of what is taken away).
	var grown: Dictionary = mask.duplicate()
	for _pass: int in 3:
		var next: Dictionary = grown.duplicate()
		for key: Variant in grown:
			var at: Vector2i = key as Vector2i
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					next[at + Vector2i(dx, dy)] = true
		grown = next

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1989
	var known: Dictionary = {}
	var pending: Dictionary = grown.duplicate()
	if direct.is_valid():
		for key: Variant in grown:
			var given: Variant = direct.call(key as Vector2i)
			if given != null:
				known[key] = given
				pending.erase(key)
	while not pending.is_empty():
		var filled: Array = []
		for key: Variant in pending:
			var at: Vector2i = key as Vector2i
			var sum: Color = Color(0.0, 0.0, 0.0, 0.0)
			var count: int = 0
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var q: Vector2i = at + Vector2i(dx, dy)
					if q == at:
						continue

					if known.has(q):
						sum += known[q] as Color
						count += 1
					elif not grown.has(q):
						sum += src.get_pixel(q.x, q.y)
						count += 1

			if count >= 2:
				filled.append([at, Color(sum.r / float(count), sum.g / float(count), sum.b / float(count), 1.0)])

		if filled.is_empty():
			break

		for entry: Array in filled:
			known[entry[0]] = entry[1]
			pending.erase(entry[0])

	for key: Variant in known:
		var at: Vector2i = key as Vector2i
		# The grain of the paper (about the size of the original's), drawn fresh: borrowing it from beside the mask would carry the tyres' hatching along.
		var noise: float = rng.randfn(0.0, 0.0105)
		img.set_pixel(at.x, at.y, _with_grain(known[key] as Color, Color(noise, noise * 0.9, noise * 0.85, 0.0)))


## What was behind the live cat, copied from the clean part of the same rows to its left (the steps run the same all the way along) and carried across by the way the rows darken toward the sides (the light of a row is c0 + k * (distance from the middle)^2, fitted from its two clean ends).
func _step_fill(src: Image, x: int, y: int) -> Color:
	var sx: int = 96 + _pingpong(x - 250, 150)
	var left_mean: Color = _mean(src, Rect2i(96, y - 1, 150, 3))
	var right_mean: Color = _mean(src, Rect2i(905, y - 1, 35, 3))
	var span_l: float = (511.5 - 171.0) * (511.5 - 171.0)
	var span_r: float = (922.5 - 511.5) * (922.5 - 511.5)
	var curve: Color = (right_mean - left_mean) * (1.0 / (span_r - span_l))
	var here: float = (float(x) - 511.5) * (float(x) - 511.5) - span_l
	var there: float = (float(sx) - 511.5) * (float(sx) - 511.5) - span_l
	var shift: Color = curve * (here - there)
	var c: Color = src.get_pixel(sx, y)
	return Color(c.r + shift.r, c.g + shift.g, c.b + shift.b, 1.0)
