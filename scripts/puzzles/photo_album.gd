extends Interactable
class_name PhotoAlbum

## A photo album with empty spaces (AlbumSlot children). Interacting opens a
## close-up (AlbumView) where the player drags photographs from their hands
## onto the spaces, in any order, and takes them back out again.
##
## The photographs that can go in it are `photo_scenes`. Nothing tells the player whether a
## single placement is right. The album is judged only when EVERY space is full: with each
## space holding its own photograph (the chronological order of the three story photos) it locks
## and `completed` fires; full but wrong, `wrong_arrangement` fires (the level plays a glitch)
## and everything stays as placed.
##
## `retired_photo_scenes` are photographs that used to belong to the album and no longer do. An old
## save may have one placed in a space (placing took it from the inventory): on load that space is
## emptied and the photograph goes back to the player's inventory, once, as it was.

signal arrangement_changed
## Every slot holds its own photograph. Fires once; the album is then locked.
signal completed
## Every slot is full but not with the right photographs in the right order. Fires each time
## such an arrangement is made (not again until something changes).
signal wrong_arrangement
## The close-up opened or closed.
@warning_ignore("unused_signal")
signal opened
@warning_ignore("unused_signal")
signal closed

## Every photograph that can go in this album (Collectible scenes).
@export var photo_scenes: Array[PackedScene] = []
## Photographs that no longer go in it, kept only to give them back from an old save (see the top of the file).
@export var retired_photo_scenes: Array[PackedScene] = []

## The open scrapbook's other pages (not puzzle pieces): the left page holds four ordinary memories already stuck in (`memory_textures`, each with a handwritten note, `memory_note_keys`),
## and the right page's first position holds a fixed photograph of a house (`house_texture`) with no note and nothing to do: the three missing spaces are the other three positions.
@export var memory_textures: Array[Texture2D] = []
@export var memory_note_keys: Array[String] = []
@export var house_texture: Texture2D = null

## The same fixed photographs as they are once the forest loop has happened (`ALTERED_KEY`): `altered_memory_textures[i]` is the altered version of `memory_textures[i]`, `altered_house_texture` of the house (an empty entry: that photograph does not change).
## They are the original compositions with something wrong in them, painted from the originals (`tools/bake_altered_memories.gd`). Nothing else about a fixed photograph changes: not its note, not what is written on its back.
@export var altered_memory_textures: Array[Texture2D] = []
@export var altered_house_texture: Texture2D = null

## The handwriting on the backs of the fixed photographs (the four memories', and the house's: a short, quiet line), read when the player turns one over in the close-up.
@export var memory_back_keys: Array[String] = []
@export var house_back_key: String = ""
## After the loop the three photographs that changed (not Lucas's, not the house) also read differently: their caption (which is also the red title in the close-up) and the handwriting on their back. "" keeps the original.
@export var altered_note_keys: Array[String] = ["ALBUM_NOTE_MEMORY_1_ALT", "", "ALBUM_NOTE_MEMORY_3_ALT", "ALBUM_NOTE_MEMORY_4_ALT"]
@export var altered_back_keys: Array[String] = ["ALBUM_BACK_MEMORY_1_ALT", "", "ALBUM_BACK_MEMORY_3_ALT", "ALBUM_BACK_MEMORY_4_ALT"]

## Where the four positions of each page are (the album's frame: the left page's middle is at -0.185, the right's at 0.185), row by row.
const PAGE_CELLS: Array[Vector2] = [Vector2(-0.052, -0.062), Vector2(0.052, -0.062), Vector2(-0.052, 0.062), Vector2(0.052, 0.062)]
const PRINT_SIZE: Vector2 = Vector2(0.088, 0.107)
## How every photograph lies on its page, fixed or put in (the album's frame, metres): the pages' top surface, how thick a print is (an instant print: 0.7 mm), the clearance between the page and the print's underside, and so where the
## picture's face is. The fixed prints (`_build_pages`) and the ones the player puts in (`AlbumSlot.show_photo`) both follow these, so that all eight are one kind of object, at one height.
const PAGE_TOP: float = 0.0200
const PRINT_THICKNESS: float = 0.0007
const PRINT_CLEARANCE: float = 0.00025
const PRINT_FACE: float = PAGE_TOP + PRINT_CLEARANCE + PRINT_THICKNESS + 0.00005
## How far the paper's side wall may twist (degrees) and wander (metres), the same for every print, and the card's colour.
const PRINT_TWIST_DEGREES: float = 3.5
const PRINT_WANDER: float = 0.003
const PRINT_CARD: Color = Color(0.9, 0.86, 0.76)

static var _tape_material: StandardMaterial3D = null
static var _tape_mesh: QuadMesh = null

const STATE_SECTION: StringName = &"puzzles"
const KEY_ARRANGEMENT: StringName = &"album_arrangement"
const KEY_COMPLETE: StringName = &"album_complete"
## The saved fact that switches the fixed photographs to their altered versions (written when the forest loop walk is done).
const ALTERED_KEY: StringName = &"fig_loop_done"
## The tower's wake-up: the fixed photographs are the originals again from then on.
const WAKE_KEY: StringName = &"fig_tower_wake_done"

var slots: Array[AlbumSlot] = []

## Item id held by each slot, "" when empty. Same order as `slots`.
var arrangement: Array[String] = []

## Once complete the album can still be opened to look, but not changed.
var locked: bool = false

## The level can switch the album off while something else is happening.
var interaction_enabled: bool = true

var view: AlbumView = null

## The fixed photographs show their altered versions.
var altered: bool = false
## The 3D prints' materials, by fixed index (0 to 3 the left page, 4 the house), kept to change their pictures.
var _print_materials: Dictionary = {}

## item_id -> {scene, name, description, card_color, card_label, card_size}
var _photo_info: Dictionary = {}
## The same for `retired_photo_scenes`.
var _retired_info: Dictionary = {}
## Retired photographs a loaded save had placed, waiting to be given back.
var _retired_to_return: Array[String] = []


func _ready() -> void:
	# Altered from the loop to the tower's wake-up (Juliana wakes in the camp as it was: `AlteredClearing.revert`).
	altered = bool(SaveManager.get_state_value(STATE_SECTION, ALTERED_KEY, false)) and not bool(SaveManager.get_state_value(STATE_SECTION, WAKE_KEY, false))
	for node: Node in find_children("*", "AlbumSlot", true, false):
		slots.append(node as AlbumSlot)
		arrangement.append("")

	_read_photo_info()
	_restore_state()
	_refresh_slots()

	_build_pages()

	view = AlbumView.new()
	add_child(view)
	view.setup(self)

	if not _retired_to_return.is_empty():
		_return_retired_photos()


func can_interact(_player: Node) -> bool:
	return interaction_enabled


func get_prompt_text() -> String:
	return prompt_text


func interact(player: Node) -> void:
	view.open(player)



# ============================================================
# ARRANGEMENT
# ============================================================

func get_photo_ids() -> Array[String]:
	var ids: Array[String] = []
	for item_id: Variant in _photo_info:
		ids.append(str(item_id))

	return ids


func get_photo_info(item_id: String) -> Dictionary:
	return _photo_info.get(item_id, {})


func find_slot_of(item_id: String) -> int:
	return arrangement.find(item_id)


## Puts a photograph from the player's hands into a slot. Returns the id of the
## photograph that was in that slot, which goes back to the player ("" if none).
func place_from_hand(slot_index: int, item_id: String) -> String:
	if locked or slot_index < 0 or slot_index >= slots.size():
		return item_id

	var displaced: String = arrangement[slot_index]
	arrangement[slot_index] = item_id
	_changed()
	return displaced


## Moves a photograph already in the album to another slot; if that slot is
## occupied the two swap places.
func move_between(from_index: int, to_index: int) -> void:
	if locked or from_index == to_index:
		return

	if (
		from_index < 0 or from_index >= slots.size()
		or to_index < 0 or to_index >= slots.size()
	):
		return

	var moved: String = arrangement[from_index]
	arrangement[from_index] = arrangement[to_index]
	arrangement[to_index] = moved
	_changed()


## Takes a photograph out of the album. Returns its id ("" if the slot was empty).
func take_out(slot_index: int) -> String:
	if locked or slot_index < 0 or slot_index >= slots.size():
		return ""

	var item_id: String = arrangement[slot_index]
	arrangement[slot_index] = ""
	_changed()
	return item_id


## True when no space is empty.
func is_full() -> bool:
	if slots.is_empty():
		return false

	for item_id: String in arrangement:
		if item_id.is_empty():
			return false

	return true


## The photographs that are not in the album (in the player's hands, or still lying about).
func get_unplaced_photo_ids() -> Array[String]:
	var ids: Array[String] = []
	for item_id: String in get_photo_ids():
		if not arrangement.has(item_id):
			ids.append(item_id)

	return ids


func is_correct() -> bool:
	if slots.is_empty():
		return false

	for i: int in slots.size():
		if arrangement[i] != slots[i].correct_item_id:
			return false

	return true


## Gives a photograph back to the player's inventory. False if there is no room.
func give_back(player: Node, item_id: String) -> bool:
	var info: Dictionary = get_photo_info(item_id)
	if info.is_empty():
		info = _retired_info.get(item_id, {})
	if info.is_empty() or not player.has_method("add_item_to_inventory"):
		return false

	var scene: PackedScene = info["scene"] as PackedScene
	var photo: Node = scene.instantiate()
	var visual: Node3D = photo.get_node_or_null("Visual") as Node3D
	var template: Node3D = null
	if visual != null:
		template = visual.duplicate() as Node3D

	var added: bool = bool(player.call(
		"add_item_to_inventory",
		item_id,
		str(info["name"]),
		str(info["description"]),
		template,
		scene.resource_path
	))

	if not added and template != null:
		template.free()

	photo.free()
	return added


# ============================================================
# INTERNALS
# ============================================================

func _changed() -> void:
	_refresh_slots()
	SaveManager.set_state_value(
		STATE_SECTION,
		KEY_ARRANGEMENT,
		arrangement.duplicate()
	)
	arrangement_changed.emit()

	if not locked and is_correct():
		locked = true
		SaveManager.set_state_value(STATE_SECTION, KEY_COMPLETE, true)
		completed.emit()
	elif not locked and is_full():
		wrong_arrangement.emit()


func _refresh_slots() -> void:
	for i: int in slots.size():
		var item_id: String = arrangement[i]
		if item_id.is_empty():
			slots[i].show_photo(null, Vector2.ONE)
			continue

		var info: Dictionary = get_photo_info(item_id)
		var photo: Node = (info["scene"] as PackedScene).instantiate()
		var visual: Node3D = photo.get_node("Visual") as Node3D
		photo.remove_child(visual)
		photo.free()
		slots[i].show_photo(visual, info["card_size"] as Vector2)


func _restore_state() -> void:
	locked = bool(SaveManager.get_state_value(STATE_SECTION, KEY_COMPLETE, false))

	var saved: Variant = SaveManager.get_state_value(
		STATE_SECTION,
		KEY_ARRANGEMENT,
		[]
	)
	if not saved is Array:
		return

	var saved_list: Array = saved as Array
	for i: int in mini(saved_list.size(), slots.size()):
		var item_id: String = str(saved_list[i])
		if _retired_info.has(item_id) and not _retired_to_return.has(item_id):
			_retired_to_return.append(item_id)

		if item_id.is_empty() or not _photo_info.has(item_id):
			continue

		arrangement[i] = item_id


## Gives back the retired photographs an old save had placed (their spaces are already empty), then saves the arrangement
## without them. It waits a frame: the player restores the inventory of a loaded save just after the scene is ready, and
## that would wipe what was given before. One already in the inventory is not given twice; with no player to give them
## to, the saved arrangement is left as it was, so that the next load tries again.
func _return_retired_photos() -> void:
	await get_tree().process_frame
	var player: Node = get_tree().get_first_node_in_group(&"player")
	if player == null or not player.has_method("has_inventory_item"):
		return

	for item_id: String in _retired_to_return:
		if not bool(player.call("has_inventory_item", item_id)):
			give_back(player, item_id)

	_retired_to_return.clear()
	SaveManager.set_state_value(STATE_SECTION, KEY_ARRANGEMENT, arrangement.duplicate())


## Reads each photograph scene once for what the album and its close-up need.
func _read_photo_info() -> void:
	for scene: PackedScene in photo_scenes:
		_photo_info[_read_scene_id(scene)] = _read_scene_info(scene)

	for scene: PackedScene in retired_photo_scenes:
		_retired_info[_read_scene_id(scene)] = _read_scene_info(scene)


func _read_scene_id(scene: PackedScene) -> String:
	var photo: Node = scene.instantiate()
	var item_id: String = str(photo.get("item_id"))
	photo.free()
	return item_id


func _read_scene_info(scene: PackedScene) -> Dictionary:
	var photo: Node = scene.instantiate()
	var visual: Node3D = photo.get_node("Visual") as Node3D
	var info: Dictionary = {
		"scene": scene,
		"name": str(photo.get("item_name")),
		"description": str(photo.get("item_description")),
		"card_color": visual.get_meta("card_color", Color(0.4, 0.4, 0.4)),
		"card_label": str(visual.get_meta("card_label", "")),
		"card_texture": visual.get_meta("card_texture") if visual.has_meta("card_texture") else null,
		"card_size": visual.get_meta("card_size", Vector2(0.12, 0.12)),
	}
	photo.free()
	return info


## The scrapbook's fixed photographs, in the 3D album: the four memories on the left page and the house on the right page (its first position), each a little crooked and held by two
## strips of tape. Nothing here can be touched: the whole album is one interaction.
## Shows or hides one of the album's fixed photographs on the table (0 to 3 the left page's, 4 the house's): the one the player takes out to look at is not there while they have it.
func set_fixed_photo_visible(index: int, shown: bool) -> void:
	var print_node: Node3D = get_fixed_photo(index)
	if print_node != null:
		print_node.visible = shown


## The caption / title key of a left-page photograph (the altered one once the loop has happened and it has one).
func note_key(index: int) -> String:
	if index < 0 or index >= memory_note_keys.size():
		return ""

	if altered and index < altered_note_keys.size() and not altered_note_keys[index].is_empty():
		return altered_note_keys[index]

	return memory_note_keys[index]


## The key of the handwriting on the back of a fixed photograph (0 to 3 the left page's, 4 the house's), altered like its picture.
func back_key(index: int) -> String:
	if index == 4:
		return house_back_key

	if index < 0 or index >= memory_back_keys.size():
		return ""

	if altered and index < altered_back_keys.size() and not altered_back_keys[index].is_empty():
		return altered_back_keys[index]

	return memory_back_keys[index]


## The picture of a fixed photograph (0 to 3 the left page's, 4 the house): its altered version when the forest loop has happened and the photograph has one, else the original.
func fixed_texture(index: int) -> Texture2D:
	if index == 4:
		return altered_house_texture if altered and altered_house_texture != null else house_texture

	if index < 0 or index >= memory_textures.size():
		return null

	if altered and index < altered_memory_textures.size() and altered_memory_textures[index] != null:
		return altered_memory_textures[index]

	return memory_textures[index]


## Switches the fixed photographs to their altered versions (or back): the prints on the table and the close-up's pictures. Called when the loop is done; a game loaded after it starts altered (`_ready`).
func set_altered(on: bool) -> void:
	if altered == on:
		return

	altered = on
	for index: Variant in _print_materials:
		(_print_materials[index] as StandardMaterial3D).albedo_texture = fixed_texture(int(index))
	if view != null:
		view.refresh_fixed_pictures()


func get_fixed_photo(index: int) -> Node3D:
	var pages: Node = get_node_or_null("Pages")
	if pages == null or index < 0 or index >= pages.get_child_count():
		return null

	return pages.get_child(index) as Node3D


## The two strips of tape across opposite corners of a print, lying on its face: `parent` is the print's own frame (x and y across the picture, z out of it). The same strips for every photograph in the album.
static func add_tape(parent: Node3D) -> void:
	if _tape_material == null:
		_tape_material = StandardMaterial3D.new()
		_tape_material.albedo_color = Color(0.86, 0.8, 0.6, 0.55)
		_tape_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tape_material.roughness = 0.7
		_tape_mesh = QuadMesh.new()
		_tape_mesh.size = Vector2(0.022, 0.0075)
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, 1.0)]:
		var strip: MeshInstance3D = MeshInstance3D.new()
		strip.name = "Tape"
		strip.mesh = _tape_mesh
		strip.material_override = _tape_material
		strip.position = Vector3(corner.x * PRINT_SIZE.x * 0.5, corner.y * PRINT_SIZE.y * 0.5, 0.0006)
		strip.rotation = Vector3(0.0, 0.0, corner.x * corner.y * deg_to_rad(40.0))
		parent.add_child(strip)


## The thin card of a fixed print: the cream paper under the picture, so that its edge is a 0.7 mm paper wall like the prints that are put in. `parent` is the picture's own frame; the card's top is just under the face.
static func add_card(parent: Node3D) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(PRINT_SIZE.x, PRINT_SIZE.y, PRINT_THICKNESS)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = PRINT_CARD
	material.roughness = 0.9
	var card: MeshInstance3D = MeshInstance3D.new()
	card.name = "Card"
	card.mesh = mesh
	card.material_override = material
	card.position = Vector3(0.0, 0.0, -0.00005 - PRINT_THICKNESS * 0.5)
	parent.add_child(card)


func _build_pages() -> void:
	var pages: Node3D = Node3D.new()
	pages.name = "Pages"
	add_child(pages)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 311
	var fixed: Array = []
	for i: int in mini(memory_textures.size(), PAGE_CELLS.size()):
		fixed.append([fixed_texture(i), Vector2(-0.185, 0.0) + PAGE_CELLS[i]])
	if house_texture != null:
		fixed.append([fixed_texture(4), Vector2(0.185, 0.0) + PAGE_CELLS[0]])

	for entry: Array in fixed:
		var cell: Vector2 = entry[1] as Vector2
		var quad: MeshInstance3D = MeshInstance3D.new()
		var mesh: QuadMesh = QuadMesh.new()
		mesh.size = PRINT_SIZE
		quad.mesh = mesh
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_texture = entry[0] as Texture2D
		material.roughness = 0.6
		_print_materials[pages.get_child_count()] = material
		quad.material_override = material
		var turn: float = deg_to_rad(rng.randf_range(-PRINT_TWIST_DEGREES, PRINT_TWIST_DEGREES))
		quad.position = Vector3(cell.x + rng.randf_range(-PRINT_WANDER, PRINT_WANDER), PRINT_FACE, cell.y + rng.randf_range(-PRINT_WANDER, PRINT_WANDER))
		quad.rotation = Vector3(-PI * 0.5, 0.0, turn)
		pages.add_child(quad)
		add_card(quad)
		add_tape(quad)
