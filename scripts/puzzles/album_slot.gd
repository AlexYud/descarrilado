extends Node3D
class_name AlbumSlot

## One empty space on a photo album page, as seen in the 3D world. It only
## shows what the album's arrangement says; PhotoAlbum owns the logic.

## Unique within the game.
@export var slot_id: StringName = &""

## Inventory item id of the one photograph that belongs here. The puzzle is
## solved when every slot holds its own.
@export var correct_item_id: String = ""

## Faded pencil note beside the space: a hint about when its photo was taken.
## Shown on the 3D page and in the album close-up.
@export var caption_key: String = ""

## Room for a photograph; larger ones are scaled down to fit.
@export var slot_size: Vector2 = Vector2(0.16, 0.11)

@onready var empty_marker: Node3D = $EmptyMarker
@onready var photo_anchor: Node3D = $PhotoAnchor
@onready var caption_label: Label3D = $Caption


func _ready() -> void:
	caption_label.text = caption_key
	MeshText.fix(caption_label)
	# The empty space's outline lies on the page itself (a tenth of a millimetre over it), whatever height the slot node was placed at.
	empty_marker.position.y = PhotoAlbum.PAGE_TOP + 0.0001 - position.y


## Shows `photo_visual` (the Visual of a photograph scene) lying flat in the slot, or the empty outline when it is null. In the album it is a thin print like the fixed ones: the same 0.7 mm thickness and height above the page
## (`PhotoAlbum.PRINT_*`), a twist and a wander of its own (the same every time for the same slot), the same two strips of tape. The visual is a fresh instance of the photograph's scene each time (`PhotoAlbum._refresh_slots`), and
## only this copy is thinned: the collectible's own model, the one the inventory and the inspection turn, is never touched, and nothing is carried over from one showing to the next.
func show_photo(photo_visual: Node3D, photo_size: Vector2) -> void:
	for child: Node in photo_anchor.get_children():
		photo_anchor.remove_child(child)
		child.queue_free()

	empty_marker.visible = photo_visual == null
	if photo_visual == null:
		return

	var fit: float = minf(
		minf(slot_size.x / photo_size.x, slot_size.y / photo_size.y),
		1.0
	)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(str(slot_id))
	# The print's own frame: lying flat (its z up, out of the page), turned a little, nudged a little, and its middle at half the thickness plus the clearance above the page.
	var pivot: Node3D = Node3D.new()
	pivot.name = "Print"
	pivot.rotation = Vector3(-PI * 0.5, 0.0, deg_to_rad(rng.randf_range(-PhotoAlbum.PRINT_TWIST_DEGREES, PhotoAlbum.PRINT_TWIST_DEGREES)))
	var middle: float = PhotoAlbum.PAGE_TOP + PhotoAlbum.PRINT_CLEARANCE + PhotoAlbum.PRINT_THICKNESS * 0.5
	pivot.position = Vector3(rng.randf_range(-PhotoAlbum.PRINT_WANDER, PhotoAlbum.PRINT_WANDER), middle - position.y - photo_anchor.position.y, rng.randf_range(-PhotoAlbum.PRINT_WANDER, PhotoAlbum.PRINT_WANDER))
	photo_anchor.add_child(pivot)
	photo_visual.owner = null
	photo_visual.position = Vector3.ZERO
	photo_visual.rotation = Vector3.ZERO
	# Thinned: the card (4 mm for holding and turning) becomes the thickness of a print, and the picture's face keeps its tenth-of-a-millimetre lead over its top.
	var card: MeshInstance3D = photo_visual.get_node_or_null("Card") as MeshInstance3D
	var card_depth: float = (card.mesh as BoxMesh).size.z if card != null and card.mesh is BoxMesh else 0.004
	var thin: float = PhotoAlbum.PRINT_THICKNESS / maxf(card_depth * fit, 0.0001)
	photo_visual.scale = Vector3(fit, fit, fit * thin)
	var face: Node3D = photo_visual.get_node_or_null("Face") as Node3D
	if face != null:
		face.position.z = (PhotoAlbum.PRINT_THICKNESS * 0.5 + 0.00005) / maxf(fit * thin, 0.0001)
	pivot.add_child(photo_visual)
	var tape_frame: Node3D = Node3D.new()
	tape_frame.name = "TapeFrame"
	tape_frame.position = Vector3(0.0, 0.0, PhotoAlbum.PRINT_THICKNESS * 0.5 + 0.00005)
	tape_frame.scale = Vector3(fit, fit, 1.0)
	pivot.add_child(tape_frame)
	PhotoAlbum.add_tape(tape_frame)
