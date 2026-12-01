extends CanvasLayer
class_name AlbumView

## Close-up of a PhotoAlbum, an open scrapbook of two pages: ordinary memories stuck in on the left, a fixed house photograph and the empty spaces (each with a faded
## pencil caption) on the right, and a tray with the photographs the player holds. Photos
## are dragged from the tray onto any space, between spaces, or back to the
## tray. The view never says whether a placement is right; PhotoAlbum decides
## when the whole order is correct and locks.
##
## The UI is built in code, like the inventory panel. Everything the mouse can
## do goes through `drop_on_slot()` / `drop_on_tray()`, so tests can drive it.

const VIEW_LAYER: int = 20
const COMPLETE_CLOSE_DELAY: float = 0.9
const PHOTO_CARD_SIZE: Vector2 = Vector2(0.088, 0.107)
const TRAY_CARD_HEIGHT: float = 104.0
const TRAY_CARD_MIN_WIDTH: float = 70.0

var album: PhotoAlbum = null

var _player: Node = null
var _open: bool = false

var _title_label: Label = null
var _tray_title_label: Label = null
var _tray_empty_label: Label = null
var _hint_label: Label = null
var _back_button: Button = null
var _tray: AlbumTrayUI = null
var _tray_row: HBoxContainer = null
var _slot_uis: Array[AlbumSlotUI] = []
var _caption_labels: Array[Label] = []
var _note_labels: Array[Label] = []
## The close-up's pictures of the fixed photographs, by fixed index (see `refresh_fixed_pictures`).
var _fixed_pictures: Dictionary = {}
var _root: Control = null
var _inspect_controller: Node = null
var _inspect_template: Node3D = null
var _taken_index: int = -1
var _inspected_index: int = -1
var _inspected_flipped: bool = false
var _note_keys: Array[String] = []


func setup(owner_album: PhotoAlbum) -> void:
	album = owner_album
	layer = VIEW_LAYER
	visible = false
	_build_ui()

	album.completed.connect(_on_album_completed)
	GameSettings.text_language_changed.connect(_on_text_language_changed)


func is_open() -> bool:
	return _open


func is_locked() -> bool:
	return album.locked


func open(player: Node) -> void:
	if _open:
		return

	_open = true
	_player = player
	visible = true
	_player.call("set_modal_ui_open", true)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_refresh()
	album.opened.emit()


func close() -> void:
	if not _open:
		return

	close_inspected()

	_open = false
	visible = false
	_player.call("set_modal_ui_open", false)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	album.closed.emit()


# ============================================================
# DRAG AND DROP
# ============================================================

func can_drop_on_slot(slot_index: int, data: Variant) -> bool:
	if album.locked or not data is Dictionary:
		return false

	var drag: Dictionary = data as Dictionary
	return drag.has("item_id") and slot_index >= 0 and slot_index < album.slots.size()


func can_drop_on_tray(data: Variant) -> bool:
	if album.locked or not data is Dictionary:
		return false

	return int((data as Dictionary).get("from_slot", -1)) >= 0


## Drops a photograph on a slot. `data` is {"item_id", "from_slot"}; from_slot
## is -1 for a photograph from the player's hands.
func drop_on_slot(slot_index: int, data: Variant) -> bool:
	if not can_drop_on_slot(slot_index, data):
		return false

	var drag: Dictionary = data as Dictionary
	var item_id: String = str(drag["item_id"])
	var from_slot: int = int(drag.get("from_slot", -1))

	if from_slot >= 0:
		album.move_between(from_slot, slot_index)
	else:
		if not bool(_player.call("has_inventory_item", item_id)):
			return false

		_player.call("consume_inventory_item", item_id)
		var displaced: String = album.place_from_hand(slot_index, item_id)
		if not displaced.is_empty():
			album.give_back(_player, displaced)

	_refresh()
	return true


## Drops a photograph from a slot back into the player's hands.
func drop_on_tray(data: Variant) -> bool:
	if not can_drop_on_tray(data):
		return false

	if not bool(_player.call("has_inventory_space")):
		DialogueManager.show_timed("ALBUM_NO_ROOM", 2.0)
		return false

	var taken: String = album.take_out(int((data as Dictionary)["from_slot"]))
	if taken.is_empty():
		return false

	album.give_back(_player, taken)
	_refresh()
	return true


# ============================================================
# EVENTS
# ============================================================

func _input(event: InputEvent) -> void:
	if not _open:
		return

	if _inspected_index >= 0:
		return

	var closes: bool = event.is_action_pressed("ui_cancel")
	if (
		event is InputEventMouseButton
		and event.pressed
		and event.button_index == MOUSE_BUTTON_RIGHT
		and not get_viewport().gui_is_dragging()
	):
		closes = true

	if closes:
		close()
		get_viewport().set_input_as_handled()


func _on_album_completed() -> void:
	_refresh()
	if not _open:
		return

	await get_tree().create_timer(COMPLETE_CLOSE_DELAY).timeout
	close()


func _on_text_language_changed(_locale: String) -> void:
	_apply_texts()
	_refresh()


# ============================================================
# UI
# ============================================================

func _refresh() -> void:
	if not _open:
		return

	for i: int in _slot_uis.size():
		var item_id: String = album.arrangement[i]
		var info: Dictionary = (
			album.get_photo_info(item_id) if not item_id.is_empty() else {}
		)
		_slot_uis[i].show_photo(info, item_id)

	_refresh_tray()


func _refresh_tray() -> void:
	for child: Node in _tray_row.get_children():
		child.queue_free()

	var shown: int = 0
	for item_id: String in album.get_photo_ids():
		if not bool(_player.call("has_inventory_item", item_id)):
			continue

		var info: Dictionary = album.get_photo_info(item_id)
		var card_size: Vector2 = info["card_size"] as Vector2
		var card: PhotoCardUI = PhotoCardUI.new()
		card.setup(self, info, item_id, -1)
		card.custom_minimum_size = Vector2(
			maxf(TRAY_CARD_HEIGHT * card_size.x / card_size.y, TRAY_CARD_MIN_WIDTH),
			TRAY_CARD_HEIGHT
		)
		_tray_row.add_child(card)
		shown += 1

	_tray_empty_label.visible = shown == 0


func _build_ui() -> void:
	var root: Control = Control.new()
	_root = root
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim: ColorRect = ColorRect.new()
	dim.color = UIConfig.panel_color(0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	center.add_child(column)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.theme_type_variation = &"HeaderLabel"
	column.add_child(_title_label)

	column.add_child(_build_book())
	column.add_child(_build_tray())

	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.theme_type_variation = &"AccentLabel"
	column.add_child(_hint_label)

	_back_button = Button.new()
	_back_button.custom_minimum_size = Vector2(160.0, 40.0)
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back_button.pressed.connect(close)
	column.add_child(_back_button)

	_apply_texts()


## An open scrapbook, two pages of four positions each. The left page is a quiet one: four ordinary memories already stuck in, each with a handwritten note. The right page is
## the uneasy one: a photograph of a house stuck in its first position (nothing to do with it: it is only there) and the three missing photographs' spaces.
func _build_book() -> Control:
	var book: PanelContainer = PanelContainer.new()
	book.add_theme_stylebox_override(
		&"panel",
		_make_style(Color(0.16, 0.1, 0.08), Color(0.08, 0.05, 0.04), 3)
	)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	book.add_child(margin)

	var pages: HBoxContainer = HBoxContainer.new()
	pages.add_theme_constant_override(&"separation", 16)
	margin.add_child(pages)

	var left_page: GridContainer = _make_page(pages)
	var right_page: GridContainer = _make_page(pages)
	var tilts: Array[float] = [-1.6, 1.2, 0.9, -1.1]
	for i: int in 4:
		var texture: Texture2D = album.fixed_texture(i)
		var note_key: String = album.note_key(i)
		left_page.add_child(_make_fixed_cell(texture, note_key, tilts[i], i))

	right_page.add_child(_make_fixed_cell(album.fixed_texture(4), "", 1.4, 4))

	for i: int in album.slots.size():
		var block: VBoxContainer = VBoxContainer.new()
		block.add_theme_constant_override(&"separation", 6)
		right_page.add_child(block)

		var slot_ui: AlbumSlotUI = AlbumSlotUI.new()
		slot_ui.setup(self, i)
		block.add_child(slot_ui)
		_slot_uis.append(slot_ui)

		var caption: Label = Label.new()
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.custom_minimum_size = Vector2(AlbumSlotUI.SLOT_SIZE.x, 22.0)
		caption.add_theme_color_override(&"font_color", UIConfig.with_alpha(UIConfig.color_text, 0.55))
		block.add_child(caption)
		_caption_labels.append(caption)

	return book


## A photograph stuck in the page: a little crooked, held by two strips of tape, with its handwritten note under it (none: only room for one).
func _make_fixed_cell(texture: Texture2D, note_key: String, tilt_degrees: float, inspect_index: int) -> Control:
	var block: VBoxContainer = VBoxContainer.new()
	block.add_theme_constant_override(&"separation", 6)

	var holder: Control = Control.new()
	holder.custom_minimum_size = AlbumSlotUI.SLOT_SIZE
	holder.pivot_offset = AlbumSlotUI.SLOT_SIZE * 0.5
	holder.rotation = deg_to_rad(tilt_degrees)
	holder.mouse_filter = Control.MOUSE_FILTER_STOP if texture != null else Control.MOUSE_FILTER_IGNORE
	if texture != null:
		# The photograph is only looked at: a click turns it up in front of the album (see `inspect_fixed`); it cannot be dragged, taken or dropped on.
		holder.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		holder.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				inspect_fixed(inspect_index))
	block.add_child(holder)
	if texture != null:
		var picture: TextureRect = TextureRect.new()
		picture.texture = texture
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.set_anchors_preset(Control.PRESET_FULL_RECT)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(picture)
		_fixed_pictures[inspect_index] = picture
		for corner: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 1.0)]:
			var strip: ColorRect = ColorRect.new()
			strip.color = Color(0.86, 0.8, 0.6, 0.62)
			strip.custom_minimum_size = Vector2(40.0, 13.0)
			strip.size = Vector2(40.0, 13.0)
			strip.pivot_offset = strip.size * 0.5
			strip.position = AlbumSlotUI.SLOT_SIZE * corner - strip.size * 0.5
			strip.rotation = deg_to_rad(40.0 if corner.x == corner.y else -40.0)
			strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(strip)

	var note: Label = Label.new()
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(AlbumSlotUI.SLOT_SIZE.x, 22.0)
	note.add_theme_color_override(&"font_color", Color(0.9, 0.86, 0.7, 0.78))
	note.rotation = deg_to_rad(-tilt_degrees * 0.6)
	note.pivot_offset = Vector2(AlbumSlotUI.SLOT_SIZE.x * 0.5, 10.0)
	block.add_child(note)
	_note_labels.append(note)
	_note_keys.append(note_key)
	return block


func _make_page(parent: Control) -> GridContainer:
	var page: PanelContainer = PanelContainer.new()
	page.add_theme_stylebox_override(
		&"panel",
		_make_style(Color(0.3, 0.28, 0.22), Color(0.2, 0.18, 0.14), 2)
	)
	parent.add_child(page)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	page.add_child(margin)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 18)
	grid.add_theme_constant_override(&"v_separation", 10)
	margin.add_child(grid)
	return grid


## The fixed photographs' pictures follow the album's state (the altered versions once the forest loop has happened).
func refresh_fixed_pictures() -> void:
	for index: Variant in _fixed_pictures:
		var picture: TextureRect = _fixed_pictures[index] as TextureRect
		if picture != null and is_instance_valid(picture):
			picture.texture = album.fixed_texture(int(index))
	for i: int in mini(_note_keys.size(), 4):
		_note_keys[i] = album.note_key(i)
	if not _note_labels.is_empty():
		_apply_texts()


## Takes one of the fixed photographs (0 to 3 the left page's, 4 the house's) up in the hands like any other photograph: the player's inspect close-up turns it in 3D (drag to rotate, wheel to zoom, R or a click to turn it over to the handwriting) and Esc puts it back, to the album still open.
func inspect_fixed(index: int) -> void:
	if not _open or _inspected_index >= 0 or index < 0 or index > 4 or _player == null:
		return

	var controller: Node = _player.get("inspect_controller") as Node
	var texture: Texture2D = album.fixed_texture(index)
	if controller == null or texture == null:
		return

	_inspect_template = _make_photo_template(texture, _back_key(index), index)
	_inspected_index = index
	_inspected_flipped = false
	_inspect_controller = controller
	# It leaves the album on the table where it lay (the photograph comes up from there) and the album's screen steps out of the way.
	var start: Variant = null
	var on_table: Node3D = album.get_fixed_photo(index)
	if on_table != null:
		start = Transform3D(on_table.global_basis.orthonormalized(), on_table.global_position)
	var opened: bool = bool(controller.call("open_inventory", {"name": _title_key(index), "description": "", "inspect_visual_template": _inspect_template}, start))
	if not opened:
		_end_inspection()
		return

	controller.set("closes_to_external_ui", true)
	album.set_fixed_photo_visible(index, false)
	_taken_index = index
	_set_backdrop(true)
	if not controller.is_connected("inspect_closed", _on_inspect_closed):
		controller.connect("inspect_closed", _on_inspect_closed)
	if not controller.is_connected("back_revealed", _on_inspect_back_revealed):
		controller.connect("back_revealed", _on_inspect_back_revealed)


## Puts the photograph in hand back (the album itself stays open).
func close_inspected() -> void:
	if _inspected_index < 0:
		return

	var controller: Node = _inspect_controller
	if controller != null and is_instance_valid(controller):
		if controller.is_connected("inspect_closed", _on_inspect_closed):
			controller.disconnect("inspect_closed", _on_inspect_closed)
		if controller.is_connected("back_revealed", _on_inspect_back_revealed):
			controller.disconnect("back_revealed", _on_inspect_back_revealed)
		controller.call("close", true)
	_end_inspection()


## Turns the photograph in hand over (to the writing, and back).
func flip_inspected() -> void:
	if _inspected_index >= 0 and _inspect_controller != null and is_instance_valid(_inspect_controller):
		_inspect_controller.call("_flip")


func is_inspecting() -> bool:
	return _inspected_index >= 0


## The handwriting on the back of the photograph in hand ("" when none is).
func inspected_back_text() -> String:
	return tr(_back_key(_inspected_index)) if _inspected_index >= 0 else ""


func is_inspected_flipped() -> bool:
	return _inspected_flipped


## The red title over a fixed photograph's handwriting, like the collectible photographs have: the album's own caption for it (the house's is its Polaroid name).
func _title_key(index: int) -> String:
	if index == 4:
		return "ITEM_PHOTO_HOUSE_NAME"

	return album.note_key(index)


func _back_key(index: int) -> String:
	return album.back_key(index)


func _on_inspect_back_revealed(_inspect_id: String) -> void:
	_inspected_flipped = true


func _on_inspect_closed(_inspect_id: String) -> void:
	_end_inspection()


func _end_inspection() -> void:
	if _taken_index >= 0:
		album.set_fixed_photo_visible(_taken_index, true)
		_taken_index = -1
	var controller_ref: Node = _inspect_controller
	if controller_ref != null and is_instance_valid(controller_ref):
		if controller_ref.is_connected("inspect_closed", _on_inspect_closed):
			controller_ref.disconnect("inspect_closed", _on_inspect_closed)
		if controller_ref.is_connected("back_revealed", _on_inspect_back_revealed):
			controller_ref.disconnect("back_revealed", _on_inspect_back_revealed)
	_inspected_index = -1
	_inspected_flipped = false
	_inspect_controller = null
	if _inspect_template != null:
		_inspect_template.queue_free()
		_inspect_template = null
	if controller_ref != null and is_instance_valid(controller_ref):
		controller_ref.set("closes_to_external_ui", false)
	_set_backdrop(false)
	if _open:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_restore_mouse.call_deferred()



## While a photograph is in hand the open album stays behind it, faint (and not to be clicked).
func _set_backdrop(on: bool) -> void:
	if _root == null:
		return

	_root.visible = not on


func _restore_mouse() -> void:
	if _open and _inspected_index < 0:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

## The same little card the collectible photographs are (a thin card, the picture on its face, the handwriting on the back), built here for the album's fixed ones.
func _make_photo_template(texture: Texture2D, back_key: String, index: int) -> Node3D:
	var visual: Node3D = Node3D.new()
	visual.name = "Visual"
	visual.set_meta("inspect_id", "album_photo_%d" % index)
	visual.set_meta("card_texture", texture)
	visual.set_meta("card_size", PHOTO_CARD_SIZE)
	visual.set_meta("inspect_back_normal", Vector3(0.0, 0.0, -1.0))

	var card: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(PHOTO_CARD_SIZE.x, PHOTO_CARD_SIZE.y, 0.004)
	card.mesh = box
	var card_material: StandardMaterial3D = StandardMaterial3D.new()
	card_material.albedo_color = Color(0.9, 0.86, 0.76)
	card_material.roughness = 0.9
	card.material_override = card_material
	visual.add_child(card)

	var face: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = PHOTO_CARD_SIZE
	face.mesh = quad
	face.position = Vector3(0.0, 0.0, 0.0021)
	var face_material: StandardMaterial3D = StandardMaterial3D.new()
	face_material.albedo_texture = texture
	face_material.roughness = 0.55
	face.material_override = face_material
	visual.add_child(face)

	if not back_key.is_empty():
		var note: ReadableSpot = ReadableSpot.new()
		note.name = "BackNote"
		note.spot_id = &"back_note"
		note.title_key = ""
		note.text_key = back_key
		note.obvious = true
		note.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -0.0026))
		visual.add_child(note)

	return visual


func _build_tray() -> Control:
	_tray = AlbumTrayUI.new()
	_tray.setup(self)
	_tray.custom_minimum_size = Vector2(0.0, TRAY_CARD_HEIGHT + 56.0)
	_tray.add_theme_stylebox_override(
		&"panel",
		_make_style(Color(0.1, 0.1, 0.11), Color(0.25, 0.25, 0.27), 2)
	)

	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	_tray.add_child(margin)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	margin.add_child(box)

	_tray_title_label = Label.new()
	_tray_title_label.modulate = Color(1.0, 1.0, 1.0, 0.7)
	box.add_child(_tray_title_label)

	_tray_row = HBoxContainer.new()
	_tray_row.add_theme_constant_override(&"separation", 14)
	box.add_child(_tray_row)

	_tray_empty_label = Label.new()
	_tray_empty_label.modulate = Color(1.0, 1.0, 1.0, 0.45)
	box.add_child(_tray_empty_label)
	return _tray


func _apply_texts() -> void:
	_title_label.text = tr("ALBUM_VIEW_TITLE")
	_tray_title_label.text = tr("ALBUM_VIEW_TRAY_TITLE")
	_tray_empty_label.text = tr("ALBUM_VIEW_TRAY_EMPTY")
	_hint_label.text = tr("ALBUM_VIEW_HINT")
	_back_button.text = tr("OPTIONS_BACK")

	for i: int in _caption_labels.size():
		_caption_labels[i].text = tr(album.slots[i].caption_key)

	for i: int in _note_labels.size():
		_note_labels[i].text = tr(_note_keys[i]) if not _note_keys[i].is_empty() else ""


func _make_style(fill: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(4)
	return style
