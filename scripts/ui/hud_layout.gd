extends RefCounted
class_name HudLayout

## The one rule that keeps the HUD's few pieces of text apart (the game's HUD is minimal: the captions, a tutorial hint now and then, the prompt over what is looked at).
##
## Priority, highest first:
##   1. The captions (`CaptionManager`: what is said, a tape's recorded voice): they keep their place at the bottom, and nothing ever moves them or hides them.
##   2. The interaction prompt (`InteractionPromptView`, a little under the middle): it stays where it is unless a caption would reach it, and then it rises clear of the caption.
##   3. A tutorial hint (`TutorialHintController`): its own place is just above the captions' band; while a caption is on screen (or comes while the hint shows) it takes the safe place near the top of
##      the screen instead, where nothing else is ever drawn, and keeps it until it goes (no jumping back and forth as the lines of a tape come and go). It is never dropped for a caption, and its time on
##      screen is not shortened.
## Everything is in the viewport's pixels; the bands are fractions of the screen's height, so they hold at every resolution.

## The gap kept between two pieces of text (pixels).
const GAP: float = 12.0
## The tutorial hint's safe place, while a caption has the bottom: its top, as a fraction of the screen's height from the top.
const HINT_SAFE_TOP_RATIO: float = 0.1


## The rectangle the caption takes on screen now (in the viewport's pixels), or an empty one when no caption is shown.
static func caption_rect() -> Rect2:
	var captions: Node = _caption_manager()
	if captions == null or not captions.has_method("get_caption_rect"):
		return Rect2()
	return captions.call("get_caption_rect") as Rect2


## True while a caption is on screen.
static func caption_showing() -> bool:
	return caption_rect().has_area()


## The lowest a piece of text `height` pixels tall may put its top so that its bottom stays `GAP` above the caption now shown (or `wanted_top` itself when there is no caption, or it is already clear).
static func top_clear_of_captions(wanted_top: float, height: float) -> float:
	var caption: Rect2 = caption_rect()
	if not caption.has_area():
		return wanted_top
	return minf(wanted_top, caption.position.y - GAP - height)


## The top of the tutorial hint's safe place on a screen `screen_height` pixels tall.
static func hint_safe_top(screen_height: float) -> float:
	return round(screen_height * HINT_SAFE_TOP_RATIO)


static func _caption_manager() -> Node:
	var loop: SceneTree = Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return null
	return loop.root.get_node_or_null("CaptionManager")
