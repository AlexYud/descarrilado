extends CharacterBody3D

## An item has been added to the inventory (picked up).
signal item_collected(item_id: String)

@onready var movement_controller: PlayerMovementController = $MovementController
@onready var interaction_controller: PlayerInteractionController = $InteractionController
@onready var inventory_controller: PlayerInventoryController = $InventoryController
@onready var inventory_ui_controller: InventoryUIController = $InventoryUIController
@onready var audio_controller: PlayerAudioController = $AudioController
@onready var inspect_controller: PlayerInspectController = $InspectController
@onready var flashlight_controller: Node = $Hand/SpotLight3D

var focus_blur: FocusBlurController = null
## The forest map the player carries, opened with its own key (see `PlayerMapController`); built in `_ready`.
var map_controller: PlayerMapController = null
var motion_blur: MotionBlurController = null
var cold_breath: ColdBreath = null

## Whether the scene is cold enough for the player's breath to smoke (see `ColdBreath`); a scene sets it, and a
## script can change it at any time (a warm room).
@export var cold_breath_enabled: bool = false:
	set(value):
		cold_breath_enabled = value
		if cold_breath != null:
			cold_breath.cold = value

var dialogue_frozen: bool = false

## True while a full-screen puzzle view (the photo album) has the player's attention.
var modal_ui_open: bool = false

## True while a scene holds the player at a fixed view of something (the overlook
## payphone): no walking, looking, interacting or flashlight, but the inventory
## still opens. See `set_view_locked`.
var view_locked: bool = false
## A scripted scene that holds the view (`view_locked`) but keeps the flashlight working (the scene itself
## switches it on and moves it).
var scripted_flashlight: bool = false
var cutscene_frozen: bool = false
## True while a scene keeps the player's FEET still but leaves the mouse and the flashlight to them (sitting by the fire, `CampWaiting`): no walking, no using things (the scene itself says what stands them up), the view free.
var movement_held: bool = false
var manual_save_blocked: bool = false

var _movement_hold_until_msec: int = 0


func _ready() -> void:
	add_to_group(&"player")

	if not DialogueManager.player_freeze_changed.is_connected(
		_on_dialogue_freeze_changed
	):
		DialogueManager.player_freeze_changed.connect(
			_on_dialogue_freeze_changed
		)

	if audio_controller != null:
		audio_controller.setup(self)

	if movement_controller != null:
		movement_controller.setup(self, audio_controller)

	if interaction_controller != null:
		interaction_controller.setup(self)

	if inventory_controller != null:
		inventory_controller.setup()

	if inventory_ui_controller != null:
		inventory_ui_controller.setup(self)

	if inspect_controller != null:
		inspect_controller.setup(self)

	map_controller = PlayerMapController.new()
	map_controller.name = "MapController"
	add_child(map_controller)
	map_controller.setup(self)

	# Camera effects, each of which the player can switch off in the options.
	focus_blur = FocusBlurController.new()
	focus_blur.name = "FocusBlur"
	add_child(focus_blur)
	focus_blur.setup(self)

	motion_blur = MotionBlurController.new()
	motion_blur.name = "MotionBlur"
	add_child(motion_blur)
	motion_blur.setup(self)

	var camera: Node3D = get_node_or_null(^"Head/Camera3D") as Node3D
	if camera != null:
		cold_breath = ColdBreath.new()
		cold_breath.name = "ColdBreath"
		camera.add_child(cold_breath)
		cold_breath.setup(self)
		cold_breath.cold = cold_breath_enabled

	call_deferred("_restore_manual_save_state")

	if inventory_ui_controller != null:
		if not inventory_ui_controller.inspect_requested.is_connected(
			_on_inventory_inspect_requested
		):
			inventory_ui_controller.inspect_requested.connect(
				_on_inventory_inspect_requested
			)

		if inventory_controller != null:
			inventory_ui_controller.refresh(
				inventory_controller.get_slots()
			)

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _input(event: InputEvent) -> void:
	if cutscene_frozen:
		return

	# The map in the hands: the player stands still with it (see `is_map_holding_player`), and puts it away with its key, Esc or the
	# inventory key. While it is
	# still coming up, its key and the inventory key do nothing: a second press then is most often the same press counted twice (a
	# keyboard holding Shift and a movement key can send a key again), and it used to cut the map off as it opened.
	if inspect_controller != null and inspect_controller.is_walkable_view():
		var put_away_key: bool = (event.is_action_pressed("map") or event.is_action_pressed("inventory")) and not event.is_echo()
		if put_away_key and inspect_controller.is_arriving():
			get_viewport().set_input_as_handled()
			return

		if event.is_action_pressed("ui_cancel") or put_away_key:
			if map_controller != null:
				map_controller.close()

			get_viewport().set_input_as_handled()
			return

	if inspect_controller != null and inspect_controller.blocks_gameplay():
		var return_to_inventory: bool = false

		if inventory_ui_controller != null:
			return_to_inventory = (
				inventory_ui_controller
				.should_return_to_inventory_after_inspect()
			)

		# Back from the text of a readable spot goes to the item, not out of it.
		if (
			inspect_controller.is_reading_text()
			and (
				event.is_action_pressed("ui_cancel")
				or event.is_action_pressed("inventory")
				or (
					event is InputEventMouseButton
					and event.pressed
					and event.button_index == MOUSE_BUTTON_RIGHT
				)
			)
		):
			inspect_controller.try_close_text_overlay()
			get_viewport().set_input_as_handled()
			return

		if event.is_action_pressed("ui_cancel"):
			inspect_controller.close(return_to_inventory)

			if inventory_ui_controller != null:
				if return_to_inventory and inventory_controller != null:
					inventory_ui_controller.show_inventory(
						inventory_controller.get_slots()
					)
				else:
					inventory_ui_controller.close()

			get_viewport().set_input_as_handled()
			return

		if (
			event is InputEventMouseButton
			and event.pressed
			and event.button_index == MOUSE_BUTTON_RIGHT
		):
			inspect_controller.close(return_to_inventory)

			if inventory_ui_controller != null:
				if return_to_inventory and inventory_controller != null:
					inventory_ui_controller.show_inventory(
						inventory_controller.get_slots()
					)
				else:
					inventory_ui_controller.close()

			return

		# The map key puts the map away, as the inventory key puts away what was taken from it.
		if map_controller != null and map_controller.is_open and event.is_action_pressed("map") and not event.is_echo():
			map_controller.close()
			get_viewport().set_input_as_handled()
			return

		if event.is_action_pressed("inventory"):
			inspect_controller.close(return_to_inventory)

			if inventory_ui_controller != null:
				if return_to_inventory and inventory_controller != null:
					inventory_ui_controller.show_inventory(
						inventory_controller.get_slots()
					)
				else:
					inventory_ui_controller.close()

			return

		inspect_controller.handle_input(event)
		return

	if (
		event.is_action_pressed("ui_cancel")
		and inventory_ui_controller != null
		and inventory_ui_controller.is_inventory_open()
	):
		inventory_ui_controller.close()

		if interaction_controller != null:
			interaction_controller.clear_prompt()

		get_viewport().set_input_as_handled()
		return

	if (
		not dialogue_frozen
		and not modal_ui_open
		and inventory_ui_controller != null
		and inventory_controller != null
		and event.is_action_pressed("inventory")
	):
		inventory_ui_controller.toggle(
			inventory_controller.get_slots()
		)

		if interaction_controller != null:
			interaction_controller.clear_prompt()

		return

	if event.is_action_pressed("map") and not event.is_echo() and map_controller != null and map_controller.can_open():
		map_controller.open()
		get_viewport().set_input_as_handled()
		return

	if dialogue_frozen or modal_ui_open or view_locked:
		return

	var block_look: bool = false

	if (
		inventory_ui_controller != null
		and inventory_ui_controller.is_inventory_open()
	):
		block_look = true

	if inspect_controller != null and inspect_controller.blocks_gameplay():
		block_look = true

	if is_map_holding_player():
		block_look = true

	if movement_controller != null:
		movement_controller.handle_input(event, block_look)


func _physics_process(delta: float) -> void:
	# Whatever takes the player's attention puts the map in their hands away.
	if (
		map_controller != null
		and map_controller.is_open
		and (dialogue_frozen or modal_ui_open or view_locked or cutscene_frozen)
	):
		map_controller.close()

	var interaction_blocked: bool = cutscene_frozen or movement_held

	if (
		inventory_ui_controller != null
		and inventory_ui_controller.is_inventory_open()
	):
		interaction_blocked = true

	if inspect_controller != null and inspect_controller.blocks_gameplay():
		interaction_blocked = true

	var map_holds: bool = is_map_holding_player()
	if map_holds:
		interaction_blocked = true

	var gameplay_frozen: bool = (
		dialogue_frozen
		or modal_ui_open
		or view_locked
		or cutscene_frozen
	)

	if interaction_controller != null:
		interaction_controller.update_state(
			gameplay_frozen,
			interaction_blocked
		)

	var movement_frozen: bool = gameplay_frozen or movement_held

	if inspect_controller != null and inspect_controller.blocks_gameplay():
		movement_frozen = true

	if map_holds:
		movement_frozen = true

	if Time.get_ticks_msec() < _movement_hold_until_msec:
		movement_frozen = true

	if movement_controller != null:
		movement_controller.physics_update(
			delta,
			movement_frozen
		)

	if (
		not gameplay_frozen
		and inventory_ui_controller != null
		and not inventory_ui_controller.is_inventory_open()
		and inspect_controller != null
		and not inspect_controller.blocks_gameplay()
		and not map_holds
		and not movement_held
		and Input.is_action_just_pressed("interact")
	):
		if interaction_controller != null:
			interaction_controller.try_interact(self)


## True while the map is in the hands (coming up, open, or being put away): the player stands still with it and does nothing else
## (no walking, looking, interacting or flashlight) until it is put away with its key, Esc or the inventory key.
func is_map_holding_player() -> bool:
	return inspect_controller != null and inspect_controller.is_walkable_view()


## Keeps the player's feet still for a moment (their hands are busy with a door or
## a lock). The player can still look around.
func hold_movement(seconds: float) -> void:
	_movement_hold_until_msec = maxi(
		_movement_hold_until_msec,
		Time.get_ticks_msec() + int(seconds * 1000.0)
	)


## Lets go at once, when what held the player was interrupted.
func release_movement_hold() -> void:
	_movement_hold_until_msec = 0


func set_cutscene_frozen(is_frozen: bool) -> void:
	if cutscene_frozen == is_frozen:
		return

	cutscene_frozen = is_frozen

	if movement_controller != null:
		if cutscene_frozen:
			movement_controller.begin_cutscene_camera_control(
				Vector3.ZERO,
				Vector3.ZERO
			)
		else:
			movement_controller.end_cutscene_camera_control()

	if not cutscene_frozen:
		return

	if audio_controller != null:
		audio_controller.stop_footsteps()

	if interaction_controller != null:
		interaction_controller.clear_prompt()

	if inspect_controller != null and inspect_controller.is_open():
		inspect_controller.close(false)

		if inventory_ui_controller != null:
			inventory_ui_controller.close()

	if (
		inventory_ui_controller != null
		and inventory_ui_controller.is_inventory_open()
	):
		inventory_ui_controller.close()


func set_manual_save_blocked(blocked: bool) -> void:
	manual_save_blocked = blocked


func can_manual_save() -> bool:
	if not SaveManager.has_active_game():
		return false

	if manual_save_blocked or cutscene_frozen or dialogue_frozen or modal_ui_open or view_locked:
		return false

	if DialogueManager.has_method("is_dialogue_active"):
		if DialogueManager.is_dialogue_active():
			return false

	if (
		inventory_ui_controller != null
		and inventory_ui_controller.is_inventory_open()
	):
		return false

	if inspect_controller != null and inspect_controller.is_open():
		return false

	var scene_path: String = get_current_save_scene_path()
	return (
		not scene_path.is_empty()
		and ResourceLoader.exists(scene_path, "PackedScene")
	)


func get_current_save_scene_path() -> String:
	var current_scene: Node = get_tree().current_scene
	if current_scene == null:
		return ""

	return current_scene.scene_file_path


func get_manual_save_state() -> Dictionary:
	var inventory_data: Array[Dictionary] = []
	if inventory_controller != null:
		inventory_data = inventory_controller.get_serializable_slots()

	var movement_data: Dictionary = {}
	if movement_controller != null:
		movement_data = movement_controller.get_save_state()

	var flashlight_data: Dictionary = {}
	if (
		flashlight_controller != null
		and flashlight_controller.has_method("get_save_state")
	):
		flashlight_data = flashlight_controller.call("get_save_state")

	return {
		"position": _vector3_to_array(global_position),
		"rotation": _vector3_to_array(global_rotation),
		"movement": movement_data,
		"inventory": inventory_data,
		"flashlight": flashlight_data,
	}


func _restore_manual_save_state() -> void:
	var scene_path: String = get_current_save_scene_path()
	if scene_path.is_empty():
		return

	var save_data: Dictionary = SaveManager.get_manual_player_state(
		scene_path
	)
	if save_data.is_empty():
		return

	global_position = _array_to_vector3(
		save_data.get("position", []),
		global_position
	)
	global_rotation = _array_to_vector3(
		save_data.get("rotation", []),
		global_rotation
	)
	velocity = Vector3.ZERO

	var movement_value: Variant = save_data.get("movement", {})
	if movement_controller != null and movement_value is Dictionary:
		movement_controller.restore_save_state(
			movement_value as Dictionary
		)

	var inventory_value: Variant = save_data.get("inventory", [])
	if inventory_controller != null and inventory_value is Array:
		inventory_controller.restore_serializable_slots(
			inventory_value as Array
		)

	var flashlight_value: Variant = save_data.get("flashlight", {})
	if (
		flashlight_controller != null
		and flashlight_controller.has_method("restore_save_state")
		and flashlight_value is Dictionary
	):
		flashlight_controller.call(
			"restore_save_state",
			flashlight_value as Dictionary
		)

	if inventory_ui_controller != null and inventory_controller != null:
		inventory_ui_controller.refresh(
			inventory_controller.get_slots()
		)


func _vector3_to_array(value: Vector3) -> Array[float]:
	return [value.x, value.y, value.z]


func _array_to_vector3(
	value: Variant,
	fallback: Vector3
) -> Vector3:
	if not value is Array or (value as Array).size() != 3:
		return fallback

	var components: Array = value as Array
	return Vector3(
		float(components[0]),
		float(components[1]),
		float(components[2])
	)


func _on_dialogue_freeze_changed(is_frozen: bool) -> void:
	dialogue_frozen = is_frozen

	if dialogue_frozen:
		if movement_controller != null:
			movement_controller.force_stop_immediately()

		if audio_controller != null:
			audio_controller.stop_footsteps()

		if interaction_controller != null:
			interaction_controller.clear_prompt()

		if inspect_controller != null and inspect_controller.is_open():
			inspect_controller.close(false)

			if inventory_ui_controller != null:
				inventory_ui_controller.close()

		if (
			inventory_ui_controller != null
			and inventory_ui_controller.is_inventory_open()
		):
			inventory_ui_controller.close()


func has_inventory_space() -> bool:
	if inventory_controller == null:
		return false

	return inventory_controller.has_space()


func has_inventory_item(item_id: String) -> bool:
	if inventory_controller == null:
		return false

	return inventory_controller.has_item(item_id)


func consume_inventory_item(item_id: String) -> bool:
	if inventory_controller == null:
		return false

	var removed: bool = inventory_controller.remove_item(
		item_id
	)

	if removed and inventory_ui_controller != null:
		inventory_ui_controller.refresh(
			inventory_controller.get_slots()
		)

	return removed


func is_inventory_open() -> bool:
	if inventory_ui_controller == null:
		return false

	return inventory_ui_controller.is_inventory_open()


func is_flashlight_blocked() -> bool:
	if cutscene_frozen:
		return true

	if dialogue_frozen or modal_ui_open or (view_locked and not scripted_flashlight):
		return true

	if (
		inventory_ui_controller != null
		and inventory_ui_controller.is_inventory_open()
	):
		return true

	if inspect_controller != null and inspect_controller.blocks_gameplay():
		return true

	if is_map_holding_player():
		return true

	return false


func add_item_to_inventory(
	item_id: String,
	item_name: String,
	item_description: String = "",
	inspect_visual_template: Node3D = null,
	item_scene_path: String = ""
) -> bool:
	if inventory_controller == null:
		return false

	var added: bool = inventory_controller.add_item(
		item_id,
		item_name,
		item_description,
		inspect_visual_template,
		item_scene_path
	)

	if added and inventory_ui_controller != null:
		inventory_ui_controller.refresh(
			inventory_controller.get_slots()
		)

	if added:
		item_collected.emit(item_id)

	return added


func start_world_inspect(inspectable: Inspectable) -> bool:
	if cutscene_frozen:
		return false

	if inspectable == null:
		return false

	if (
		inventory_ui_controller != null
		and inventory_ui_controller.is_inventory_open()
	):
		return false

	if interaction_controller != null:
		interaction_controller.clear_prompt()

	if inspect_controller == null:
		return false

	if movement_controller != null:
		movement_controller.force_stop_immediately()

	var opened: bool = inspect_controller.open_world(
		inspectable
	)

	if opened and inventory_ui_controller != null:
		inventory_ui_controller.show_inspect(
			inspectable.get_inspect_data(),
			false
		)

	return opened


## Called by a full-screen puzzle view when it opens and closes: the player
## stops moving, looking, interacting and using the flashlight meanwhile.
func set_modal_ui_open(is_open: bool) -> void:
	if modal_ui_open == is_open:
		return

	modal_ui_open = is_open

	if not modal_ui_open:
		return

	if movement_controller != null:
		movement_controller.force_stop_immediately()

	if audio_controller != null:
		audio_controller.stop_footsteps()

	if interaction_controller != null:
		interaction_controller.clear_prompt()


## Holds the player at a fixed view (a scene supplies its own camera): they stop
## moving, looking, interacting and using the flashlight; the inventory still opens.
func set_view_locked(locked: bool) -> void:
	if view_locked == locked:
		return

	view_locked = locked

	if locked:
		if movement_controller != null:
			movement_controller.force_stop_immediately()

		if audio_controller != null:
			audio_controller.stop_footsteps()

		if interaction_controller != null:
			interaction_controller.clear_prompt()


## Shows an item that has just entered the inventory, flying in from where it
## lay, so the player sees what was taken. Closing the view returns to the game
## (not to the inventory panel).
func show_pickup_inspect(
	item_id: String,
	start_transform: Transform3D,
	held_open: bool = false
) -> void:
	if cutscene_frozen or inspect_controller == null:
		return

	var slot_data: Dictionary = _find_inventory_slot(item_id)
	if slot_data.is_empty():
		return

	if movement_controller != null:
		movement_controller.force_stop_immediately()

	if interaction_controller != null:
		interaction_controller.clear_prompt()

	var opened: bool = inspect_controller.open_inventory(
		slot_data,
		start_transform,
		held_open
	)

	if opened and inventory_ui_controller != null:
		inventory_ui_controller.show_inspect(slot_data, false)


func _find_inventory_slot(item_id: String) -> Dictionary:
	if inventory_controller == null:
		return {}

	for slot_data: Dictionary in inventory_controller.get_slots():
		if str(slot_data.get("id", "")) == item_id:
			return slot_data

	return {}


func _on_inventory_inspect_requested(
	slot_data: Dictionary
) -> void:
	if cutscene_frozen:
		return

	if inspect_controller == null:
		return

	if movement_controller != null:
		movement_controller.force_stop_immediately()

	var opened: bool = inspect_controller.open_inventory(
		slot_data
	)

	if opened and inventory_ui_controller != null:
		inventory_ui_controller.show_inspect(
			slot_data,
			true
		)
