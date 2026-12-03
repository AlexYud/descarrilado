extends Node
class_name AlteredClearing

## The fig tree clearing after the impossible walk (`puzzles/fig_loop_done`): the same clearing, the same camp, with Sophia taken out of it. Nothing here is a second scene or a cutscene: it is a state the one clearing is
## switched into, once, while the camp is out of view (`alter_now()`; on the two-clearing North Trail the camp is moved to site B by `ClearingSites` first), and a game loaded after it starts in it.
## It lasts until the tower's wake-up: Juliana wakes in the camp as it was (`revert()`, under the black, `FigTowerWakeUp`), and a game loaded after the wake-up (`fig_tower_wake_done`) has the original camp.
## The flags are the only state; every step is idempotent, so that a reload, a second `apply()` or re-entering the clearing can never take anything away twice or add anything twice. Nothing of Sophia's is freed: it is put away
## (hidden, not solid, not reachable, not processed) and given back by `revert()`.
##
## **What is Sophia's, and why** (what the dressing itself says of whose things they are):
##   - `Scenery/Tent2` and the pair of boots in front of its door: the tent that carries the boots is hers (the first tent carries Juliana's pack and mat, and Juliana's bedroll stands before it, and she wakes there). The boots are folded into the tent's own mesh, so hiding the tent takes them. Its collision box goes.
##   - `Bedrolls/Sophia`, her bedroll with the empty camera bag on it (the dressing names it so): its "look at" interaction goes with it. Juliana's bedroll, her sweater and boot stay where they are.
##   - `Clothesline/Jacket`, the ochre jacket (`SophiaJacket`: the one the tower's ground floor is meant to show again, torn). The rope and the two trees stay: the line is empty.
##   - `Cup`, the second enamel cup on Table B that is moved to Sophia's empty log (the cup on Table A, the thermos with her note, the J & S lockbox and the logs are the camp's and the story's: they stay, and the log she sat on stays).
## The tent's and the bedroll's places are left as bare, pressed ground (the terrain's own pale needle mulch painted over their footprints in the running game only: no authored terrain is touched).
## (A figure-like arrangement of the fig tree's roots was tried and dropped: the tree's smooth cone does not give one that does not look put there. See the milestone's report.)
## The fixed photographs of the scrapbook change with the same flag (`PhotoAlbum.altered`).

signal applied
signal reverted

const STATE_SECTION: StringName = &"puzzles"
## Juliana has woken in the camp after the tower: the camp is the original one again, for good.
const KEY_WAKE_DONE: StringName = &"fig_tower_wake_done"
const KEY_LOOP_DONE: StringName = &"fig_loop_done"
## The camp is switched into its altered state while the player is in the middle of the loop trail, before the walk is over (the camp far behind dense forest), so that nothing of it is seen to change; this flag says that it has been, and the loop's own
## flag (`fig_loop_done`) says that the walk is done. A game saved in between loads the altered camp.
const KEY_CAMP_ALTERED: StringName = &"fig_camp_altered"
const KEY_TOWER_DONE: StringName = &"fig_tower_cinematic_done"
const KEY_NOTE_READ: StringName = &"fig_ela_note_read"
const LINE_NOTE: String = "CAPTION_JULIANA_ELA_NOTE"
const SOPHIA_TENT: String = "Tent2"
## The log that stays round the fire: the one `CampWaiting` sits on (`Seat2`). The other two (the one by the trail and Sophia's empty one) are taken: nothing of them is seen or collides, their nodes stay (the finale's voice is placed from the ring's constants, not from them).
const KEPT_SEAT_INDEX: int = 1
const LANTERN_LEVEL: float = 0.75
## The altered fire's strength (`CampfireFire.baseline`): 45 % less light, a smaller reach (76 %) and a few less flames than the first clearing's; it stays plainly burning. The table's lantern is dimmer too (`LANTERN_LEVEL`). Only this clearing's own lights: no global exposure or environment is touched.
const FIRE_BASELINE: float = 0.5
## `alter_now(true)` (the North Trail's switch): the frame after the switch's own at which the altered camp's table things are built (the frame between is left to what the switch's frame hands on to
## the next physics step and the drawing: the forest's walls, the moved camp); the page the frame after them.
const SPREAD_FROM_FRAME: int = 2

## The ground under Sophia's tent and bedroll: the terrain's pale needle mulch (see `EastExitPath.WORN_ID`) over the footprint, soft at the edge; the base id and how much of it shows.
@export var ground_id: int = 5
@export var tent_half_size: Vector2 = Vector2(1.3, 1.36)
@export var bedroll_half_size: Vector2 = Vector2(0.36, 0.95)
@export var tent_patch_blend: float = 0.36
@export var bedroll_patch_blend: float = 0.22

## True once the clearing is in its altered state.
var is_applied: bool = false
var props: FigClearingProps = null
var sequence: FigClearingSequence = null
## How many cells of ground were painted (for the tests).
var painted: int = 0
var _ground_pending: bool = false
## What was put away (the props' field name -> its node), the ground's paint before it was worn ([position, control] in the order painted), and the fire's and the lantern's strength before.
var _stashed: Dictionary = {}
var _ground_before: Array = []
var _fire_before: float = 1.0
var _lantern_before: float = 1.0
## The altered camp's own things on Table B (`FigClearingProps.build_altered_table_things`), freed by `revert()`.
var _altered_things: Array[Node3D] = []
## Counts each `apply()` and `revert()`: what `alter_now(true)` leaves to later frames is not done if the clearing has been changed again in between.
var _apply_round: int = 0
var _terrain: Terrain3D = null


func _ready() -> void:
	if Engine.is_editor_hint():
		return

	props = get_parent() as FigClearingProps
	sequence = props.get_parent() as FigClearingSequence if props != null else null
	if props == null or sequence == null:
		return

	# A game loaded after the loop: the camp's own interactions are built a frame after the dressing, so this waits for them.
	if is_altered_state():
		_apply_when_ready.call_deferred()


static func is_altered_state() -> bool:
	if bool(SaveManager.get_state_value(STATE_SECTION, KEY_WAKE_DONE, false)):
		return false

	return bool(SaveManager.get_state_value(STATE_SECTION, KEY_LOOP_DONE, false)) or bool(SaveManager.get_state_value(STATE_SECTION, KEY_CAMP_ALTERED, false))


## The player is in the middle of the loop trail, out of sight of the camp: the camp changes now (saved first).
## Alters the clearing now (the flag saved first). With `spread` (the North Trail's switch, `ClearingSites.switch_to_b`, made where neither camp can be seen) only what is taken away goes in this frame;
## the costly things nobody can see from there follow in the frames after it, one in each, so that no frame of the walk is long: the altered camp's own lockbox and photograph
## (`FigClearingProps.build_altered_table_things`: the box's model, its dial's 46 labels and its view, about 13 ms of a frame on an RX 580 at Low), then the page on Table A (`sync_table_a`, about 5 ms).
## `applied` is raised when all of it is in place.
func alter_now(spread: bool = false) -> void:
	if is_applied:
		return

	SaveManager.set_state_value(STATE_SECTION, KEY_CAMP_ALTERED, true)
	apply(spread)


func _apply_when_ready() -> void:
	await get_tree().process_frame
	if is_altered_state():
		apply()


## Switches the clearing to its altered state (idempotent). `spread`: see `alter_now`.
func apply(spread: bool = false) -> void:
	if is_applied or props == null or sequence == null:
		return

	is_applied = true
	_apply_round += 1
	_take_the_tent()
	_take_the_bedroll()
	_take_the_jacket()
	_take_the_cup()
	_take_the_table_things(not spread)
	_take_the_logs()
	_weaken_the_fire()
	_switch_the_album()
	if spread:
		_finish_later(_apply_round)
		return

	_finish()


func _finish() -> void:
	sync_table_a()
	_ground_pending = true
	_paint_the_ground.call_deferred()
	applied.emit()


## The rest of `apply(true)`, a frame for each piece (`SPREAD_FROM_FRAME`), unless the clearing has been changed again in between (`_apply_round`) or has left the game.
func _finish_later(apply_round: int) -> void:
	for _frame: int in SPREAD_FROM_FRAME:
		await get_tree().process_frame
		if not is_inside_tree() or apply_round != _apply_round:
			return

	if _altered_things.is_empty():
		_altered_things = props.build_altered_table_things()
	await get_tree().process_frame
	if not is_inside_tree() or apply_round != _apply_round:
		return

	_finish()


## The camp as it was before the loop (Juliana wakes in it after the tower; called under the black): Sophia's things, the logs, the fire's and the lantern's strength, the album's photographs, Table A and the ground. Idempotent.
func revert() -> void:
	if not is_applied:
		# (A game loaded half way through the wake-up: the album read the flags before the wake-up was written.)
		if sequence != null and sequence.album != null:
			sequence.album.set_altered(false)
		sync_table_a()
		return

	is_applied = false
	_apply_round += 1
	var scenery: Node = _scenery()
	var tent: Node3D = scenery.get_node_or_null(SOPHIA_TENT) as Node3D if scenery != null else null
	if tent != null:
		tent.visible = true
		for shape: Node in tent.find_children("*", "CollisionShape3D", true, false):
			(shape as CollisionShape3D).set_deferred("disabled", false)
	var roll: Node3D = props.sleeping_area.get_node_or_null("Sophia") as Node3D if props.sleeping_area != null else null
	if roll != null:
		roll.visible = true
	for i: int in props.seats.size():
		var seat: Node3D = props.seats[i]
		if i == KEPT_SEAT_INDEX or seat == null or not is_instance_valid(seat):
			continue
		seat.visible = true
		for shape: Node in seat.find_children("*", "CollisionShape3D", true, false):
			(shape as CollisionShape3D).set_deferred("disabled", false)
	for thing: Node3D in _altered_things:
		if thing != null and is_instance_valid(thing):
			thing.queue_free()
	_altered_things.clear()
	for field: StringName in _stashed.keys():
		var node: Node3D = _stashed[field] as Node3D
		if node != null and is_instance_valid(node):
			_present(node, true)
			props.set(field, node)
	_stashed.clear()
	var fire: CampfireFire = sequence.fire
	if fire != null and is_instance_valid(fire):
		fire.set_baseline(_fire_before)
	if not props.lights_out:
		props.set_lantern_level(_lantern_before)
	if sequence.album != null:
		sequence.album.set_altered(false)
	sync_table_a()
	_restore_the_ground()
	reverted.emit()


# ============================================================
# TABLE A: THE ALBUM AND THE RECORDER, AND THE PAGE
# ============================================================

## The page that lies where the album stood (null when there is none).
var note: ElaNote = null
var _presence: Dictionary = {}
var _note_connected: bool = false


## What lies on Table A: the camp as it was (A) and as it is again after the tower (C) has the album and the recorder; the altered camp before the tower (B) has the recorder (its own tape) but not the album, and the page where the album stood. Idempotent; the states are the saved flags'.
func sync_table_a() -> void:
	var altered_before_tower: bool = is_applied and not bool(SaveManager.get_state_value(STATE_SECTION, KEY_TOWER_DONE, false))
	_present(sequence.album, not altered_before_tower)
	# The recorder stays where it is in every state: its tape changes with the story (`CampTapePlayer`).
	_present(sequence.recorder, true)
	# The photograph on Table A ("Bus Stop Departure"), if it has not been taken: it belongs with the album, and it is there again when the camp is (C). Taken, it is not in the scene at all.
	_present(_first_photo(), not altered_before_tower)
	if altered_before_tower:
		_ensure_note()
	else:
		_free_note()


## The wake-up has put Juliana back in the camp under the black: the table is as it was (the album and the recorder are there, the page is not).
func restore_table_a() -> void:
	sync_table_a()


## Shows or hides a piece of the table (the node, what it does while it is hidden, and what in it can be reached), remembering what it was.
func _present(node: Node3D, on: bool) -> void:
	if node == null or not is_instance_valid(node):
		return

	if not on:
		if _presence.has(node):
			return

		var layers: Dictionary = {}
		for body: Node in node.find_children("*", "CollisionObject3D", true, false):
			layers[body] = (body as CollisionObject3D).collision_layer
			(body as CollisionObject3D).collision_layer = 0
		var interaction: Variant = node.get("interaction_enabled")
		_presence[node] = {"layers": layers, "interaction": interaction, "mode": node.process_mode}
		node.set("interaction_enabled", false)
		node.visible = false
		node.process_mode = Node.PROCESS_MODE_DISABLED
		return

	if not _presence.has(node):
		return

	var saved: Dictionary = _presence[node]
	_presence.erase(node)
	node.visible = true
	node.process_mode = int(saved["mode"]) as Node.ProcessMode
	for body: Variant in saved["layers"]:
		if is_instance_valid(body):
			(body as CollisionObject3D).collision_layer = int((saved["layers"] as Dictionary)[body])
	if saved["interaction"] != null:
		node.set("interaction_enabled", saved["interaction"])


## The first photograph on Table A (`Props/PhotoEvening`; null once it has been taken).
func _first_photo() -> Node3D:
	var photo: Node3D = sequence.get_node_or_null("Props/PhotoEvening") as Node3D if sequence != null else null
	return photo if photo != null and is_instance_valid(photo) and not photo.is_queued_for_deletion() else null


func _ensure_note() -> void:
	if note != null and is_instance_valid(note):
		return

	var album: Node3D = sequence.album
	var scenery: Node = _scenery()
	var top: MeshInstance3D = scenery.get_node_or_null("CampTable/TableTop") as MeshInstance3D if scenery != null else null
	if album == null or top == null:
		return

	note = ElaNote.new()
	note.name = "ElaNote"
	album.get_parent().add_child(note)
	var surface: float = (top.global_transform * Vector3(0.0, top.get_aabb().end.y, 0.0)).y
	note.global_position = Vector3(album.global_position.x, surface + 0.0009, album.global_position.z)
	note.global_basis = Basis(Vector3.UP, album.global_rotation.y + deg_to_rad(7.0)) * Basis(Vector3.RIGHT, -PI * 0.5)
	set_process(true)


func _free_note() -> void:
	if note != null and is_instance_valid(note):
		note.queue_free()
	note = null


## Waits for the page's close-up to be closed (listens to the player's inspect controller once it can).
func _process(_delta: float) -> void:
	if note == null or not is_instance_valid(note):
		set_process(false)
		return

	if _note_connected:
		return

	var player: Node = get_tree().get_first_node_in_group(&"player")
	var controller: Node = player.get("inspect_controller") as Node if player != null else null
	if controller == null:
		return

	controller.connect(&"inspect_closed", _on_inspect_closed)
	_note_connected = true


## The page's close-up has been closed for the first time: Juliana says it (once: saved).
func _on_inspect_closed(inspect_id: String) -> void:
	if inspect_id != ElaNote.INSPECT_ID or bool(SaveManager.get_state_value(STATE_SECTION, KEY_NOTE_READ, false)):
		return

	SaveManager.set_state_value(STATE_SECTION, KEY_NOTE_READ, true)
	# Not over Tape 2: said once it has stopped (and a moment after).
	while is_inside_tree() and CampTapePlayer.tape_holds_lines(get_tree()):
		await get_tree().create_timer(0.25, false).timeout
	if is_inside_tree():
		CaptionManager.say(LINE_NOTE, 2.6)


func _scenery() -> Node:
	return sequence.get_node_or_null("Scenery")


func _take_the_tent() -> void:
	var scenery: Node = _scenery()
	var tent: Node3D = scenery.get_node_or_null(SOPHIA_TENT) as Node3D if scenery != null else null
	if tent == null:
		return

	tent.visible = false
	# Its collision box (the body is kept in the scene; nothing is freed that the scene authored).
	for shape: Node in tent.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).set_deferred("disabled", true)


func _take_the_bedroll() -> void:
	if props.sleeping_area == null:
		return

	var roll: Node3D = props.sleeping_area.get_node_or_null("Sophia") as Node3D
	if roll == null:
		return

	roll.visible = false


## The first camp's J & S lockbox, its photograph and the thermos on Table B go (the table and its bench stay for the finale); the altered camp's own lockbox and photograph take their places. Put away (and
## the altered ones taken away again) by `revert()`.
func _take_the_table_things(build_now: bool = true) -> void:
	_put_away(&"thermos")
	_put_away(&"lockbox")
	# (Sophia's photograph beside it has always been taken by then: the camp only changes after it has been read.)
	_put_away(&"sophia_photo")
	# In their places, the altered camp's own: the same lockbox with a state of its own (0317, a piece of Sophia's camera in it) and the photograph as it is now (`FigClearingProps.build_altered_table_things`).
	if build_now and _altered_things.is_empty():
		_altered_things = props.build_altered_table_things()


## One of the props' things (by its field: `jacket`, `cup`, `thermos`, `lockbox`) is put away: hidden, not solid, not reachable, not processed, and the props' reference cleared (so nothing of the camp uses it) until `revert()`.
func _put_away(field: StringName) -> void:
	# (A thing that frees itself when it is taken, the photograph, may be gone already: it is not cast while freed.)
	var value: Variant = props.get(field)
	var node: Node3D = value as Node3D if is_instance_valid(value) else null
	if node != null and not node.is_queued_for_deletion():
		_present(node, false)
		_stashed[field] = node
	props.set(field, null)


## Two of the three logs round the fire are taken (nothing visible, nothing solid): only the one she sits on stays.
func _take_the_logs() -> void:
	for i: int in props.seats.size():
		if i == KEPT_SEAT_INDEX:
			continue

		var seat: Node3D = props.seats[i]
		if seat == null or not is_instance_valid(seat):
			continue

		seat.visible = false
		for shape: Node in seat.find_children("*", "CollisionShape3D", true, false):
			(shape as CollisionShape3D).set_deferred("disabled", true)


## The fire burns weaker here (the light and the flames, not the world's light).
func _weaken_the_fire() -> void:
	var fire: CampfireFire = sequence.fire
	if fire != null and is_instance_valid(fire):
		_fire_before = fire.baseline
		fire.set_baseline(FIRE_BASELINE)
	_lantern_before = props.lantern_level
	props.set_lantern_level(LANTERN_LEVEL)


func _take_the_jacket() -> void:
	_put_away(&"jacket")


func _take_the_cup() -> void:
	_put_away(&"cup")


func _switch_the_album() -> void:
	if sequence.album != null:
		sequence.album.set_altered(true)


# ============================================================
# THE GROUND WHERE THEIR THINGS STOOD
# ============================================================

func _paint_the_ground() -> void:
	# Not in the frame the camp changes (the terrain's paint update is the costly part: a frame of its own).
	await get_tree().create_timer(0.25).timeout
	if not is_inside_tree():
		return

	# The terrain may not be ready when a game loads: it is waited for (a few seconds at most).
	var terrain: Terrain3D = null
	for _try: int in 200:
		terrain = _find_terrain()
		if terrain != null and terrain.data != null:
			break

		await get_tree().process_frame
		if not is_inside_tree():
			return

	if terrain == null or terrain.data == null or not _ground_pending:
		return

	_ground_pending = false
	if not is_applied or not _ground_before.is_empty():
		return

	var data: Terrain3DData = terrain.data
	var scenery: Node = _scenery()
	var tent: Node3D = scenery.get_node_or_null(SOPHIA_TENT) as Node3D if scenery != null else null
	var roll: Node3D = props.sleeping_area.get_node_or_null("Sophia") as Node3D if props.sleeping_area != null else null
	# What the ground was, every point that will be painted, before any of it is (so that a point painted twice is given back as it was).
	if tent != null:
		_wear_footprint(data, tent.global_transform, tent_half_size, tent_patch_blend, true)
	if roll != null:
		_wear_footprint(data, roll.global_transform, bedroll_half_size, bedroll_patch_blend, true)
	if tent != null:
		_wear_footprint(data, tent.global_transform, tent_half_size, tent_patch_blend)
	if roll != null:
		_wear_footprint(data, roll.global_transform, bedroll_half_size, bedroll_patch_blend)

	data.update_maps(Terrain3DRegion.TYPE_CONTROL, true, false)


## The ground under Sophia's tent and bedroll as it was before it was worn.
func _restore_the_ground() -> void:
	_ground_pending = false
	if _ground_before.is_empty():
		return

	var terrain: Terrain3D = _find_terrain()
	if terrain == null or terrain.data == null:
		return

	for i: int in range(_ground_before.size() - 1, -1, -1):
		var entry: Array = _ground_before[i]
		terrain.data.set_control(entry[0] as Vector3, int(entry[1]))
	_ground_before.clear()
	terrain.data.update_maps(Terrain3DRegion.TYPE_CONTROL, true, false)


## The footprint rectangle (`half` metres each way in `frame`'s own x and z) is given the pale mulch, full inside and soft at its edge.
func _wear_footprint(data: Terrain3DData, frame: Transform3D, half: Vector2, blend: float, record_only: bool = false) -> void:
	var step: float = 0.3
	var soft: float = 0.35
	var ix: int = int(ceil((half.x + soft) / step))
	var iz: int = int(ceil((half.y + soft) / step))
	for i: int in range(-ix, ix + 1):
		for j: int in range(-iz, iz + 1):
			var local: Vector2 = Vector2(float(i), float(j)) * step
			# Distance outside the rectangle (0 inside).
			var out: Vector2 = Vector2(maxf(absf(local.x) - half.x, 0.0), maxf(absf(local.y) - half.y, 0.0))
			var weight: float = 1.0 - smoothstep(0.0, soft, out.length())
			if weight <= 0.05:
				continue

			var world: Vector3 = frame * Vector3(local.x, 0.0, local.y)
			if is_nan(data.get_height(world)):
				continue

			if record_only:
				_ground_before.append([world, data.get_control(world)])
				continue

			data.set_control_auto(world, false)
			if weight > 0.55:
				data.set_control_base_id(world, ground_id)
				data.set_control_overlay_id(world, 1)
				data.set_control_blend(world, blend)
			else:
				data.set_control_blend(world, minf(data.get_texture_id(world).z, 0.25))
			painted += 1


## The level's terrain: the one found before while it is still in the game (looking through the whole tree takes about 4.5 ms).
func _find_terrain() -> Terrain3D:
	if not is_inside_tree():
		return null

	if is_instance_valid(_terrain) and _terrain.is_inside_tree():
		return _terrain

	for node: Node in get_tree().root.find_children("*", "Terrain3D", true, false):
		_terrain = node as Terrain3D
		return _terrain

	return null
