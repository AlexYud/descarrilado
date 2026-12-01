extends Interactable
class_name CampInteractable

## A small, optional thing to do in the fig tree clearing (tend the fire, look at a bedroll, sit by the fire): an `Interactable` with its own interaction area (a box, in this node's own frame), a prompt, and a condition the
## owner gives it. It does nothing by itself but say `used`: `CampLife` and `CampWaiting` decide what happens. Nothing here is solid: the area is only what the interaction ray finds, so the player walks through it.

signal used(player: Node)

## The box the interaction ray can hit (metres, in this node's frame, centred `area_offset` over its origin).
@export var area_size: Vector3 = Vector3(0.6, 0.5, 0.6)
@export var area_offset: Vector3 = Vector3.ZERO
## Switched off by the owner (while the thing is being used, or is of no use any more).
var enabled: bool = true
## Asked each time the prompt is considered: when it returns false the thing offers nothing (`Callable() -> bool`; empty: always).
var condition: Callable = Callable()


func _ready() -> void:
	var area: Area3D = Area3D.new()
	area.name = "InteractArea"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = area_size
	shape.shape = box
	shape.position = area_offset
	area.add_child(shape)
	add_child(area)


func can_interact(player: Node) -> bool:
	if player == null or not enabled:
		return false

	if condition.is_valid() and not bool(condition.call()):
		return false

	return true


func interact(player: Node) -> void:
	used.emit(player)
