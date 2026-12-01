extends Node

## Paints the two new versions of Sophia's photograph "Asleep" (`photo_sophia.png`, which stays as it was), for the camp's lockboxes:
##
##   photo_sophia_0412.png     the first camp's (Photo 2, `photo_sophia.tscn`): the same picture with a train ticket lying on the ground beside the bedrolls, its number, 0412, printed large
##                             (the lockbox's code: `FigClearingProps.LOCKBOX_CODE`). The ticket is drawn flat (a cream paper, a maroon stripe, "PASSAGEM · TREM" and the number),
##                             then laid on the ground in the picture's perspective, lit as the picture's flash lights the things near it, and given the picture's grain;
##   photo_sophia_altered.png  the altered camp's (`photo_sophia_altered.tscn`, its back says 03:17): the original picture with Juliana's sleeping bag empty and flat on her bedroll,
##                             the place where her head lay on the pillow bare. No ticket.
##
## Run it from the project folder (it needs the renderer for the ticket's lettering):
##   godot --path . res://tools/bake_photo_clues.tscn
## Then import the images (`godot --headless --path . --import`).

const DIR: String = "res://assets/textures/photos/"
const SOURCE: String = "photo_sophia.png"
const TICKET_OUT: String = "photo_sophia_0412.png"
const ALTERED_OUT: String = "photo_sophia_altered.png"

## The ticket, drawn flat (pixels) and where it is laid in the picture: its centre, its width there, the ground's foreshortening (the picture looks down at the ground at about
## 45 degrees), and its turn.
const TICKET_SIZE: Vector2i = Vector2i(560, 300)
const TICKET_AT: Vector2 = Vector2(232.0, 846.0)
const TICKET_WIDTH: float = 270.0
const TICKET_SQUASH: float = 0.74
const TICKET_TURN_DEGREES: float = -13.0
## How bright the flash leaves a pale paper there (the cream sheet on the bedroll beside it is about this bright), and how much darker the picture's corner is.
const TICKET_LIGHT: Color = Color(0.53, 0.5, 0.43)
const TICKET_VIGNETTE: float = 0.88

## Juliana in her sleeping bag (the picture's pixels): the bag runs from her head on the pillow to her feet; the pillow under her head.
const SLEEPER_HEAD: Vector2 = Vector2(666.0, 455.0)
const SLEEPER_FEET: Vector2 = Vector2(418.0, 704.0)
const SLEEPER_RADIUS: float = 44.0
const HEAD_RADIUS: float = 44.0
const PILLOW: PackedVector2Array = [Vector2(608.0, 436.0), Vector2(640.0, 416.0), Vector2(717.0, 452.0), Vector2(697.0, 489.0)]


func _ready() -> void:
	var ticket: Image = await _draw_ticket()
	var source: Image = _load(SOURCE)
	var with_ticket: Image = source.duplicate() as Image
	_lay_ticket(with_ticket, ticket)
	_save(with_ticket, TICKET_OUT)
	var altered: Image = source.duplicate() as Image
	_empty_the_bag(altered, source)
	_save(altered, ALTERED_OUT)
	get_tree().quit()


# ============================================================
# THE TICKET
# ============================================================

func _draw_ticket() -> Image:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = TICKET_SIZE
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var paper: ColorRect = ColorRect.new()
	paper.color = Color(0.88, 0.84, 0.71)
	paper.size = Vector2(TICKET_SIZE)
	viewport.add_child(paper)
	var stripe: ColorRect = ColorRect.new()
	stripe.color = Color(0.46, 0.15, 0.13)
	stripe.position = Vector2(0.0, 22.0)
	stripe.size = Vector2(TICKET_SIZE.x, 26.0)
	viewport.add_child(stripe)
	var font: SystemFont = SystemFont.new()
	font.font_names = PackedStringArray(["Courier New", "Consolas", "DejaVu Sans Mono", "monospace"])
	font.font_weight = 700
	_text(viewport, "PASSAGEM · TREM", Vector2(36.0, 66.0), 34, font, Color(0.16, 0.13, 0.1))
	_text(viewport, "0412", Vector2(36.0, 104.0), 150, font, Color(0.1, 0.08, 0.07))
	# A dashed tear line near the right edge.
	for i: int in 12:
		var dash: ColorRect = ColorRect.new()
		dash.color = Color(0.5, 0.45, 0.36)
		dash.position = Vector2(470.0, 62.0 + 20.0 * float(i))
		dash.size = Vector2(3.0, 10.0)
		viewport.add_child(dash)
	for i: int in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = viewport.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	viewport.queue_free()
	return img


func _text(parent: Node, text: String, at: Vector2, size: int, font: Font, color: Color) -> void:
	var label: Label = Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	parent.add_child(label)


## Lays the flat ticket on the picture's ground: each pixel of the picture under it samples the ticket through the inverse of (turn, foreshortening, scale), lit and grained.
func _lay_ticket(img: Image, ticket: Image) -> void:
	var scale: float = TICKET_WIDTH / float(TICKET_SIZE.x)
	var turn: float = deg_to_rad(TICKET_TURN_DEGREES)
	var forward: Transform2D = Transform2D(turn, TICKET_AT) * Transform2D(Vector2(scale, 0.0), Vector2(0.0, scale * TICKET_SQUASH), Vector2.ZERO) * Transform2D(0.0, -Vector2(TICKET_SIZE) * 0.5)
	var inverse: Transform2D = forward.affine_inverse()
	var reach: float = TICKET_WIDTH * 0.62
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 412
	var centre: Vector2 = Vector2(img.get_width(), img.get_height()) * 0.5
	for y: int in range(int(TICKET_AT.y - reach), int(TICKET_AT.y + reach)):
		for x: int in range(int(TICKET_AT.x - reach), int(TICKET_AT.x + reach)):
			# 3 x 3 samples a pixel, for clean edges and lettering.
			var sum: Color = Color(0.0, 0.0, 0.0, 0.0)
			for sy: int in 3:
				for sx: int in 3:
					var at: Vector2 = inverse * Vector2(float(x) + (float(sx) + 0.5) / 3.0, float(y) + (float(sy) + 0.5) / 3.0)
					if at.x < 0.0 or at.y < 0.0 or at.x >= float(TICKET_SIZE.x) - 1.0 or at.y >= float(TICKET_SIZE.y) - 1.0:
						continue
					var c: Color = ticket.get_pixel(int(at.x), int(at.y))
					sum += Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a)
			var cover: float = sum.a / 9.0
			if cover <= 0.0:
				continue
			var paint: Color = Color(sum.r / sum.a, sum.g / sum.a, sum.b / sum.a)
			# The flash's light on it, darker toward the picture's corner, and the grain.
			var corner: float = lerpf(1.0, TICKET_VIGNETTE, clampf((Vector2(x, y).distance_to(centre) - 300.0) / 400.0, 0.0, 1.0))
			paint = Color(paint.r * TICKET_LIGHT.r * corner, paint.g * TICKET_LIGHT.g * corner, paint.b * TICKET_LIGHT.b * corner)
			var noise: float = rng.randfn(0.0, 0.0105)
			paint = Color(clampf(paint.r + noise, 0.0, 1.0), clampf(paint.g + noise * 0.9, 0.0, 1.0), clampf(paint.b + noise * 0.85, 0.0, 1.0))
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(paint, cover))
	# A faint shadow along its lower edge, where it does not lie quite flat.
	var shadow_from: Vector2 = forward * Vector2(0.0, float(TICKET_SIZE.y))
	var shadow_to: Vector2 = forward * Vector2(float(TICKET_SIZE.x), float(TICKET_SIZE.y))
	for y: int in range(int(minf(shadow_from.y, shadow_to.y)) - 4, int(maxf(shadow_from.y, shadow_to.y)) + 8):
		for x: int in range(int(minf(shadow_from.x, shadow_to.x)), int(maxf(shadow_from.x, shadow_to.x))):
			var d: float = _seg_dist(Vector2(x, y), shadow_from, shadow_to)
			var below: bool = (Vector2(x, y) - shadow_from).cross(shadow_to - shadow_from) < 0.0
			if below and d < 5.0:
				var c: Color = img.get_pixel(x, y)
				img.set_pixel(x, y, c.darkened(0.35 * (1.0 - d / 5.0)))


# ============================================================
# THE EMPTY SLEEPING BAG
# ============================================================

## Juliana is not in her sleeping bag: the bag lies flat (its green, a little creased) where she was, the cream sheet over it as it was, and where her head lay the pillow (or the
## bedroll's orange edge) is bare.
func _empty_the_bag(img: Image, src: Image) -> void:
	var flat: Color = _mean(src, Rect2i(440, 770, 30, 20))
	# The pillow's own lit colour: the mean of its pixels that are not her head.
	var pillow_sum: Color = Color(0.0, 0.0, 0.0, 0.0)
	var pillow_count: int = 0
	for py: int in range(410, 495):
		for px: int in range(600, 725):
			var q: Color = src.get_pixel(px, py)
			if Geometry2D.is_point_in_polygon(Vector2(px, py), PILLOW) and _luma(q) > 0.3 and Vector2(px, py).distance_to(SLEEPER_HEAD) > HEAD_RADIUS:
				pillow_sum += q
				pillow_count += 1
	var pillow: Color = Color(pillow_sum.r / float(maxi(pillow_count, 1)), pillow_sum.g / float(maxi(pillow_count, 1)), pillow_sum.b / float(maxi(pillow_count, 1)))
	var bag_length: float = SLEEPER_HEAD.distance_to(SLEEPER_FEET)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 317
	var lo: Vector2 = Vector2(minf(SLEEPER_HEAD.x, SLEEPER_FEET.x), minf(SLEEPER_HEAD.y, SLEEPER_FEET.y)) - Vector2.ONE * (SLEEPER_RADIUS + 4.0)
	var hi: Vector2 = Vector2(maxf(SLEEPER_HEAD.x, SLEEPER_FEET.x), maxf(SLEEPER_HEAD.y, SLEEPER_FEET.y)) + Vector2.ONE * (SLEEPER_RADIUS + 4.0)
	var axis: Vector2 = (SLEEPER_HEAD - SLEEPER_FEET).normalized()
	var across: Vector2 = Vector2(-axis.y, axis.x)
	for y: int in range(int(lo.y), int(hi.y)):
		for x: int in range(int(lo.x), int(hi.x)):
			var p: Vector2 = Vector2(x, y)
			var c: Color = src.get_pixel(x, y)
			var on_head: bool = p.distance_to(SLEEPER_HEAD) < HEAD_RADIUS
			var in_bag: bool = _seg_dist(p, SLEEPER_FEET, SLEEPER_HEAD) < SLEEPER_RADIUS
			if not on_head and not in_bag:
				continue
			# Only what is Juliana in her bag: the dark head and the bag's green (the cream sheet over the bag, the pillow's own pixels and the grass stay).
			var greenish: bool = c.g > c.r * 1.05 and c.g >= c.b and _luma(c) < 0.32
			var dark: bool = _luma(c) < (0.2 if on_head else 0.11)
			if not (greenish or (on_head and dark)):
				continue
			var paint: Color
			var past_head: bool = (p - SLEEPER_FEET).dot(axis) > bag_length
			if on_head and Geometry2D.is_point_in_polygon(p, PILLOW):
				# The pillow is a box: its shading is the same all along it, so the part her head hid is taken from further along it (its uncovered end).
				var along_pillow: Vector2 = (PILLOW[2] - PILLOW[1]).normalized()
				var from: Vector2 = p - along_pillow * 58.0
				paint = src.get_pixel(int(from.x), int(from.y)) if Geometry2D.is_point_in_polygon(from, PILLOW) and from.distance_to(SLEEPER_HEAD) > HEAD_RADIUS else pillow
			elif on_head and (not in_bag or past_head):
				# Beyond the pillow: what lies just past where her head was (the bedroll's edge, the ground), taken from the same direction outside it.
				var out: Vector2 = SLEEPER_HEAD + (p - SLEEPER_HEAD).normalized() * (HEAD_RADIUS + 7.0)
				paint = _mean(src, Rect2i(int(out.x) - 2, int(out.y) - 2, 5, 5))
			else:
				# The flat bag, a little lighter along its middle where it is not quite flat, and two long creases.
				var t: float = (p - SLEEPER_FEET).dot(across)
				var along: float = (p - SLEEPER_FEET).dot(axis)
				var lift: float = 1.0 + 0.06 * (1.0 - absf(t) / SLEEPER_RADIUS)
				paint = Color(flat.r * lift, flat.g * lift, flat.b * lift)
				var crease: float = minf(absf(t - 9.0 - 5.0 * sin(along * 0.035)), absf(t + 16.0 + 4.0 * sin(along * 0.05 + 1.3)))
				if crease < 1.6:
					paint = paint.darkened(0.22 * (1.0 - crease / 1.6))
			var noise: float = rng.randfn(0.0, 0.0105)
			img.set_pixel(x, y, Color(clampf(paint.r + noise, 0.0, 1.0), clampf(paint.g + noise * 0.9, 0.0, 1.0), clampf(paint.b + noise * 0.85, 0.0, 1.0), 1.0))


# ============================================================
# IMAGES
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


func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)
