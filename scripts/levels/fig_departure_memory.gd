extends Node
class_name FigDepartureMemory

## Sophia's departure, told by her photograph and not by voices: "Asleep" (`photo_sophia`) shows Juliana sleeping on her bedroll with the album beside her, and on its back Sophia has written that she
## is going up the signal tower for a while, to see whether that strange house has its light on. The first time the player puts the photograph away after taking it, the camp's dread begins (`finished`, which starts
## `CampDread`). Nothing is said or captioned: the photograph and its handwriting tell it. Nothing else is shown but the photograph in the player's hands.
##
## What Juliana says as she puts it away (`line_key`: that Sophia went to the tower, has not come back, and she has to go after her) does not depend on the back having been read: the way forward is told to every player, with no marker or banner.
##
## It happens once (saved: `puzzles/fig_departure_done`). The `audio_event` signal marks the beats for the sound that will be added later (it plays nothing).

## The note is read / the beat after it is over (for the sound to come: nothing plays here).
signal audio_event(event: StringName)
signal finished

const STATE_SECTION: StringName = &"puzzles"
const KEY_DONE: StringName = &"fig_departure_done"

## The inspect id of the photograph and the id of the spot (its back) whose reading is the memory.
@export var photo_id: StringName = &"photo_sophia"
@export var spot_id: StringName = &"back_note"
## A beat of quiet after the note is read before the dread begins.
@export var line_seconds: float = 0.0
## The caption Juliana says when the photograph has been put away (localization key; empty: nothing is said).
@export var line_key: String = "CAPTION_JULIANA_FOLLOW_SOPHIA"

## True once it has happened (and been saved).
var done: bool = false
var running: bool = false

var _inspect: PlayerInspectController = null


func _ready() -> void:
	done = bool(SaveManager.get_state_value(STATE_SECTION, KEY_DONE, false))
	_connect_to_player.call_deferred()


func _connect_to_player() -> void:
	var player: Node = get_tree().get_first_node_in_group(&"player")
	if player == null:
		await get_tree().process_frame
		player = get_tree().get_first_node_in_group(&"player")

	if player == null:
		return

	_inspect = player.get("inspect_controller") as PlayerInspectController
	if _inspect == null:
		return

	_inspect.inspect_closed.connect(_on_inspect_closed)


## The dread begins as the player puts Sophia's photograph away (the close-up of it, taken from the box or from the inventory, is closed).
func _on_inspect_closed(closed_id: String) -> void:
	if StringName(closed_id) != photo_id or done or running:
		return

	_begin()


func _begin() -> void:
	running = true
	audio_event.emit(&"departure_begins")
	if line_seconds > 0.0:
		await get_tree().create_timer(line_seconds, false).timeout
	if not is_inside_tree():
		return

	audio_event.emit(&"sophia_leaves")
	done = true
	running = false
	SaveManager.set_state_value(STATE_SECTION, KEY_DONE, true)
	if not line_key.is_empty():
		CaptionManager.say(line_key)
	finished.emit()
