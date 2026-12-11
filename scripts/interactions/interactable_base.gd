extends Node3D
class_name Interactable

## Every usable thing is in this group, so that the interaction marks (`InteractionReticle`) can find the ones near the player.
const GROUP: StringName = &"interactables"

@export var prompt_text: String = "PROMPT_INTERACT"
## Where the interaction mark sits, from the middle of the thing's interaction shape, in that shape's own axes (zero: the middle). For
## something big, like a gate, it goes where the hand would go (a fixed place on the thing, so it is on the other side when it is seen from
## its other face).
@export var mark_offset: Vector3 = Vector3.ZERO
## How far (metres) from the eyes this thing's mark is shown, instead of the reticle's own distance (0: the reticle's). Only the mark: using it still
## takes the usual short reach. `mark_while_held` keeps the mark shown while a scene holds the player's view (a cinematic).
@export var mark_notice_distance: float = 0.0
@export var mark_while_held: bool = false
## For a mark that sits inside the thing's own collision (the payphone's handset, under the box that stands for its hood): seen from in front of the thing (its +Z, within
## `mark_open_front_degrees` of it, from the mark), its own bodies do not hide the mark; from anywhere else they do. Anything else solid always does. Off: its own bodies are like any other.
@export var mark_open_front: bool = false
@export var mark_open_front_degrees: float = 40.0
## The icon the interaction mark shows when the thing is aimed at: `&"eye"` to look at, read or inspect without doing anything with the hands, `&"hand"` to touch, take, place, sit or tend, `&"phone"` for a handset. Empty: the reticle's own
## rule for the kind of thing it is (an `Inspectable` is an eye, anything else a hand). It is only a setting of the one icon set (`InteractionReticle`).
@export var icon_kind: StringName = &""


func _enter_tree() -> void:
	add_to_group(GROUP)


func can_interact(_player: Node) -> bool:
	return true


func get_prompt_text() -> String:
	return prompt_text


func interact(_player: Node) -> void:
	pass


## Whatever is written on the thing is in Portuguese for good (see `MeshText`); only the overlay follows the player's language. Made here, once the thing and
## its parts are ready, so that every usable thing, of every kind, is covered.
func _notification(what: int) -> void:
	if what == NOTIFICATION_READY:
		MeshText.fix_all(self)
