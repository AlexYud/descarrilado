extends CanvasLayer
class_name TitleCard

## The UNRAILED title card: the word alone in the middle of the screen, as on the main menu (its `TitleLabel` theme variation: the same font
## and the palette's accent colour, no outline, glow, shadow or rules), 15 % of the screen's height. `play` shows it (at once, or faded in),
## holds it and fades it out. It is the demo's last card, over Juliana's bedroom once she has woken (`Chapter01Town`); until phase 4 the
## wagon finale (`DreamFinale`) showed it over its black on the riser's cut, with the same code.

## The card is fully shown (after its fade in).
signal shown

## Above the game's UI and the bedroom's lids (90), below the scene-load cover (4096).
const LAYER: int = 120
const TEXT_KEY: String = "TITLE_CARD_TEXT"
## The word's height, as a share of the screen's.
const SIZE_SHARE: float = 0.15

## The whole card (its alpha is the fade).
var card: Control = null
var title: Label = null


## A new title card under `parent`, hidden (alpha 0) until `play`.
static func make(parent: Node) -> TitleCard:
	var title_card: TitleCard = TitleCard.new()
	title_card.name = "TitleCard"
	title_card.layer = LAYER
	parent.add_child(title_card)
	return title_card


func _ready() -> void:
	card = Control.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.modulate.a = 0.0
	add_child(card)

	var screen: Vector2 = get_viewport().get_visible_rect().size
	title = Label.new()
	title.name = "Title"
	title.theme_type_variation = &"TitleLabel"
	title.text = tr(TEXT_KEY)
	title.add_theme_font_size_override(&"font_size", int(screen.y * SIZE_SHARE))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(title)


## Shows the card (faded in over `fade_in_seconds`, or at once), holds it `hold_seconds` and fades it out over `fade_out_seconds`. Its
## waits are the game's (they stand still while the game is paused).
func play(fade_in_seconds: float, hold_seconds: float, fade_out_seconds: float) -> void:
	if fade_in_seconds > 0.0:
		var fade_in: Tween = create_tween()
		fade_in.tween_property(card, "modulate:a", 1.0, fade_in_seconds)
		await fade_in.finished
	else:
		card.modulate.a = 1.0

	shown.emit()
	await get_tree().create_timer(hold_seconds, false).timeout
	var fade_out: Tween = create_tween()
	fade_out.tween_property(card, "modulate:a", 0.0, fade_out_seconds)
	await fade_out.finished
