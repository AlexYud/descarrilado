class_name ElaNote
extends Inspectable

## The page that lies on Table A in the second clearing, where the album stood: a sheet of paper written over, line after line, with the same two words in the same hand ("ELA SUMIU." is written ON the paper, in Portuguese, whatever the language of
## the player: like every writing on a thing, it is part of the thing). Nothing else is on it: no other word, no signature, no picture. The hand is not steady: the lines are a little crooked, the baseline wanders, the pressure grows (the ink darkens)
## and the letters get larger toward the bottom, and the last lines are crowded; all of it stays readable.
## It is an ordinary inspectable (the eye, the turning close-up). Juliana's line when the close-up is closed is `AlteredClearing`'s.

const PHRASE: String = "ELA SUMIU."
const INSPECT_ID: String = "ela_note"
## The page (metres): about an A5 sheet.
const PAGE: Vector2 = Vector2(0.15, 0.21)
const MARGIN: float = 0.011
const LINE_PITCH: float = 0.0098
const FONT_PATH: String = "res://assets/fonts/Oswald-Variable.ttf"
const FONT_SIZE: int = 72
const PIXEL_SIZE: float = 0.0000935
const INK_LIGHT: Color = Color(0.2, 0.17, 0.2)
const INK_DARK: Color = Color(0.05, 0.04, 0.06)

## The number of lines written (for the tests).
var line_count: int = 0


func _ready() -> void:
	inspect_name = "ITEM_ELA_NOTE_NAME"
	inspect_description = ""
	prompt_text = "PROMPT_INSPECT"
	if get_node_or_null("Visual") == null:
		_build()


func _build() -> void:
	var visual: Node3D = Node3D.new()
	visual.name = "Visual"
	visual.set_meta(&"inspect_id", INSPECT_ID)
	visual.set_meta(&"inspect_fit_scale", 0.85)
	# Read like every other document: the inspect view's own reading (red title, centred text), whose text is the page's words as many times as they are written.
	visual.set_meta(&"readable_text", "READABLE_ELA_NOTE")
	visual.set_meta(&"inspect_mode", "read")
	add_child(visual)
	# The sheet: cream, a little worn, with a crease where it was folded once and a stain of damp.
	var paper: StandardMaterial3D = HouseProps.material(Color(0.8, 0.76, 0.63), 0.96)
	HouseProps.add_box(visual, "Paper", Vector3(PAGE.x, PAGE.y, 0.0012), Vector3.ZERO, paper)
	HouseProps.add_box(visual, "Crease", Vector3(0.0009, PAGE.y, 0.0003), Vector3(0.0, 0.0, 0.00065), HouseProps.material(Color(0.62, 0.58, 0.48), 1.0))
	HouseProps.add_box(visual, "CreaseAcross", Vector3(PAGE.x, 0.0009, 0.0003), Vector3(0.0, 0.02, 0.00065), HouseProps.material(Color(0.62, 0.58, 0.48), 1.0))
	HouseProps.add_box(visual, "Damp", Vector3(0.05, 0.04, 0.0002), Vector3(0.04, -0.06, 0.0007), HouseProps.material(Color(0.7, 0.62, 0.46), 1.0))
	_write(visual)

	var area: Area3D = Area3D.new()
	area.name = "InteractArea"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(PAGE.x + 0.06, PAGE.y + 0.06, 0.08)
	shape.shape = box
	shape.position = Vector3(0.0, 0.0, 0.03)
	area.add_child(shape)
	add_child(area)


## The writing: the phrase repeated across each line to its end, the lines one under the other down the whole page.
func _write(visual: Node3D) -> void:
	var font: Font = load(FONT_PATH) as Font
	if font == null:
		font = ThemeDB.fallback_font
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261122
	var width: float = PAGE.x - MARGIN * 2.0
	var count: int = int(floor((PAGE.y - MARGIN * 2.0) / LINE_PITCH))
	for i: int in count:
		var t: float = float(i) / float(maxi(count - 1, 1))
		# The letters get larger and the lines more crowded as it goes on; the ink presses harder.
		var letter_scale: float = lerpf(1.0, 1.32, pow(t, 1.4)) * rng.randf_range(0.96, 1.04)
		var text: String = PHRASE
		var unit: float = font.get_string_size(PHRASE + " ", HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x * PIXEL_SIZE * letter_scale
		var repeats: int = maxi(int(floor(width / maxf(unit, 0.001))), 1)
		text = ""
		for k: int in repeats:
			text += PHRASE + (" " if k < repeats - 1 else "")
		var label: Label3D = Label3D.new()
		label.name = "Line%d" % i
		label.text = text
		label.font = font
		label.font_size = FONT_SIZE
		label.pixel_size = PIXEL_SIZE * letter_scale
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.double_sided = false
		label.shaded = false
		label.outline_size = 0
		label.modulate = INK_LIGHT.lerp(INK_DARK, clampf(t * 1.2 + rng.randf_range(-0.12, 0.12), 0.0, 1.0))
		var y: float = PAGE.y * 0.5 - MARGIN - LINE_PITCH * (float(i) + 0.5) + rng.randf_range(-0.0006, 0.0006)
		label.position = Vector3(-width * 0.5 + rng.randf_range(0.0, 0.004), y, 0.0009)
		label.rotation_degrees = Vector3(0.0, 0.0, rng.randf_range(-0.8, 0.8))
		visual.add_child(label)
		line_count += 1
