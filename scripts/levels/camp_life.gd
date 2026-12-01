extends Node
class_name CampLife

## The small, optional things to do in the fig tree clearing that make it a place where two people stayed (built by `FigClearingProps`; the clearing's own scene is untouched):
##   - **Add wood to the fire** (E at the little woodpile kept by the fire): she walks up to it if she is not at it, looks down, bends, takes a piece, straightens with it, turns to the fire and carries it the few steps
##     to its edge, leans in, and puts it on; the fire answers (warmer and brighter for a while, then back, by itself: `CampfireFire.set_boost`; nothing is kept alive and a fire put out by the sequence stays out). About 5 s. It
##     can be done again once the fire has settled (never stacked), nothing is counted or carried.
## The movements are keyframed (`GestureCurve`, driven through the movement controller's gesture channels) so that each phase (anticipation, the reach, the lift, the turn, the lean, the settle) has its own timing and
## easing; the times and amplitudes are in the key lists and `motion_amount` / `animation_speed`. Everything here ends the moment the camp's story moves on (the finale begins): a log in the air, the lean, the boost all
## stop, and the player is given back what they had.

signal audio_event(event: StringName)

enum Stage {
	NONE,
	## Walking up to the woodpile.
	WALK_IN,
	## Looking down, bending, taking a piece, straightening with it.
	PICK,
	## The few steps to the fire with it in hand.
	CARRY,
	## Leaning in, putting it on, straightening.
	PLACE,
}

const PROMPT_FEED: String = "PROMPT_CAMP_FEED_FIRE"
## The camp's wood is the project's own plank (`wooden_structures/plank`, 1.11 by 0.16 by 0.031 m in its file), shown cut to the size of the wood in the fire (uniformly 0.42: 0.47 by 0.07 by 0.013 m: the fire ring is 0.9 m across and the board lies inside it), and its offcut batten.
const PLANK_SCENE: PackedScene = preload("res://assets/models/wooden_structures/plank/plank.glb")
const BATTEN_SCENE: PackedScene = preload("res://assets/models/wooden_structures/wood_piece/wood_piece.glb")
const PLANK_SCALE_V: Vector3 = Vector3(0.42, 0.42, 0.42)
const PLANK_LENGTH: float = 1.112453
const PLANK_WIDTH: float = 0.160596
const PLANK_THICKNESS: float = 0.031087
const BATTEN_THICKNESS: float = 0.031087
## Where a thrown board comes to rest, in the campfire model's own space (`Scenery/Campfire`, `campfire.glb`). The burned wood in the fire is six boards (0.50 by 0.107 by 0.035 m) baked into the model's second surface together with the stones,
## so it cannot be swapped: the new board is laid ON the one that lies highest and flattest (the top of the stack: it leans 6 degrees along its length), parallel to it, 0.002 m above its face, pushed 0.02 m to the side that the leaning boards leave free (the closest it stands to
## any of them is 3 mm; the stones are clear). These numbers are read from that board's own vertices (the face normals give its axes); the board is then burnt and sinks into the one below it, so nothing stays on top of it.
const LANDING_AT: Vector3 = Vector3(0.0543, 0.1296, -0.0029)
const LANDING_LONG: Vector3 = Vector3(0.583188, -0.098598, 0.806331)
const LANDING_UP: Vector3 = Vector3(0.047124, 0.995041, 0.08759)
## How far a landed board sinks into the burning one beneath it (metres): its own thickness and a little, so that it is hidden inside the board before it is taken away.
const LANDING_SINK: float = 0.02
## The board in her arms, in the view's frame (x right, y up, -z ahead; its long axis is across her body): carried low and central, supported from underneath; drawn in to the chest to throw; out forward and down to let go. The pitch tips its far edge (degrees).
const CARRY_AT: Vector3 = Vector3(0.0, -0.3, -0.5)
## The board lies level across her arms whatever way she looks (the pitch is the view's own pitch down plus this tilt toward her: it is carried, not balanced). Was a fixed 30 degrees in the view's frame, which was 12 to 14 degrees off level in the world.
const CARRY_TILT: float = 5.0
const PREP_AT: Vector3 = Vector3(0.0, -0.27, -0.4)
const THROW_AT: Vector3 = Vector3(0.0, -0.3, -0.8)
## The board leaves her hands nose-down by this much in the WORLD (the pitch is the view's own pitch down plus this), and is drawn in to the chest level: a toss, not a dive (the fixed -12 degrees in the view's frame was 50 degrees nose-down while she looked at the fire).
const THROW_TILT: float = -10.0
## Where the flashlight's hand goes when it is stowed (added to its place in the view).
const STOW_OFFSET: Vector3 = Vector3(0.06, -0.5, 0.12)
## The woodpile's place in the clearing (its middle on the ground), just north of the fire, off the trail that crosses the clearing.
const PILE_AT: Vector3 = Vector3(0.9, 0.0, 0.95)
## Where she stands to take a piece (metres from the pile's middle toward the fire) and where she stands to put it on (metres from the fire's middle toward the pile).
const PICK_DISTANCE: float = 0.62
const PLACE_DISTANCE: float = 1.15

@export_category("Animation")
@export_range(0.5, 2.0, 0.05) var animation_speed: float = 1.0
@export_range(0.0, 2.0, 0.05) var motion_amount: float = 1.0
@export_range(0.3, 1.2, 0.05) var walk_speed_scale: float = 0.8

@export_category("The fire")
## How long the fire is fed (rising, at its best, settling back), in seconds.
@export var boost_rise_seconds: float = 0.7
@export var boost_hold_seconds: float = 7.0
@export var boost_settle_seconds: float = 24.0

var sequence: FigClearingSequence = null
var props: FigClearingProps = null
var pile: Node3D = null
var pile_interactable: CampInteractable = null
var stage: Stage = Stage.NONE
## Something is being done now (a piece of the story or another action may not begin).
var busy: bool = false
var tended_count: int = 0

var _held_player: Node3D = null
var _movement: Object = null
var _was_view_locked: bool = false
var _log: Node3D = null
## The piece in the air between her hand and the flames.
var _flying: Node3D = null
## The board at the top of the pile (hidden while she holds it) and whether it is taken; the tween that chars the board on the fire.
var _top_plank: Node3D = null
var _planks: Array[Node3D] = []
var _taken_plank: Node3D = null
var _plank_thrown: bool = false
var _restock_clock: float = 0.0
var _hand_base: Vector3 = Vector3.ZERO
var _stow: float = 0.0
var _plank_start: Transform3D = Transform3D.IDENTITY
var _plank_ready: bool = false
## The board is the same either way round along its length: of its two ways round, the grip that is nearest to how it lies on the pile, so that lifting it never turns it end for end (see `_choose_grip`).
var _grip: Basis = Basis.IDENTITY
var _carry_t: float = 0.0
var _top_taken: bool = false
var _char: Tween = null
var _boost: Tween = null
var _arc: Tween = null
var _clock: float = 0.0
var _total: float = 0.0
var _eye_curve: GestureCurve = null
var _view_curve: GestureCurve = null
var _lift_curve: GestureCurve = null
var _frame_forward: Vector3 = Vector3.FORWARD
var _frame_right: Vector3 = Vector3.RIGHT
var _drop_played: bool = false
var _drop_at: float = 0.0
var _pick_spot: Vector3 = Vector3.ZERO
var _place_spot: Vector3 = Vector3.ZERO
var _fire_point: Vector3 = Vector3.ZERO
var _pile_point: Vector3 = Vector3.ZERO
## The flashlight while an action holds the view (a held view puts the light out): kept on for the bedrolls (the beam follows her eyes as they move), kept OFF for the wood (she is at a fire), and given back as it was.
var _flash_mode: int = 0
var _flash_was_on: bool = false
var _flash_prev_scripted: bool = false
var _flash_prev_locked: bool = false
var _pick_yaw_base: float = 0.0


func _ready() -> void:
	_setup.call_deferred()


func _exit_tree() -> void:
	_abort()


func _setup() -> void:
	if props == null:
		props = get_parent() as FigClearingProps
	if sequence == null and props != null:
		sequence = props.get_parent() as FigClearingSequence
	if props == null or sequence == null:
		return

	# The scene's blockout stack of cylinder logs at the clearing's edge is not wanted any more: the only fuel is the heap of planks (the scene file is left as it is; the stack is taken out in the running game).
	var stack: Node = sequence.get_node_or_null("Scenery/Firewood")
	if stack != null:
		stack.queue_free()
	_build_pile()


## The camp's own little heap of planks by the fire, lying on the ground, its face turned to the fire.
func _build_pile() -> void:
	var fire: Node3D = sequence.fire
	if fire == null:
		return

	pile = _make_plank_pile()
	props.add_child(pile)
	pile.position = PILE_AT
	var pile_world: Vector3 = pile.global_position
	var to_fire: Vector3 = Vector3(fire.global_position.x - pile_world.x, 0.0, fire.global_position.z - pile_world.z).normalized()
	# The stack's own face is its -Z side: turned so that it looks at the fire.
	pile.global_rotation = Vector3(0.0, atan2(-to_fire.x, -to_fire.z), 0.0)
	pile_interactable = _make(props, "AddWood", PILE_AT, PROMPT_FEED, &"hand", Vector3(0.8, 0.5, 0.6), Vector3(0.0, 0.2, 0.0), _can_add_wood)
	pile_interactable.global_rotation = pile.global_rotation
	pile_interactable.used.connect(_add_wood)


## A small heap of the project's own planks (`wooden_structures/plank`, shown at 0.42 of its size: 0.47 m long, so that a board lies inside the fire ring) lying on the forest floor: three side by side a little out of true, two across them and one across those; no rack, no frame, no collision (the
## boards are a centimetre thick). Each take hides the top board (`_consume`); the heap is restocked while it is out of sight. The boards are kept in `_planks`, bottom first.
func _make_plank_pile() -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "FirePile"
	_planks.clear()
	var t: float = PLANK_THICKNESS * PLANK_SCALE_V.y
	# [x, layer, z, yaw degrees]: how they were dropped. Each lies on the one(s) below it: the layer's height is its number of boards' thicknesses.
	var layout: Array = [
		[-0.035, 0, -0.1, 6.0], [0.02, 0, -0.025, -4.0], [-0.01, 0, 0.055, 3.0],
		[0.03, 1, -0.065, 27.0], [-0.025, 1, 0.035, -19.0],
		[0.0, 2, -0.01, 8.0],
	]
	for i: int in layout.size():
		var entry: Array = layout[i]
		var board: Node3D = PLANK_SCENE.instantiate() as Node3D
		board.name = "Plank%d" % i
		root.add_child(board)
		board.basis = Basis(Vector3.UP, deg_to_rad(float(entry[3]))).scaled(PLANK_SCALE_V)
		board.position = Vector3(float(entry[0]), t * (float(entry[1]) + 0.5), float(entry[2]))
		_planks.append(board)
	_refresh_top()
	return root


func _make(parent: Node3D, node_name: String, local_position: Vector3, prompt: String, icon: StringName, size: Vector3, offset: Vector3, condition: Callable) -> CampInteractable:
	var thing: CampInteractable = CampInteractable.new()
	thing.name = node_name
	thing.prompt_text = prompt
	thing.icon_kind = icon
	thing.area_size = size
	thing.area_offset = offset
	thing.condition = condition
	parent.add_child(thing)
	thing.position = local_position
	return thing


## The camp's story is still the exploring one (the finale has not begun): adding wood and looking are offered, and nothing is held.
func _story_open() -> bool:
	return sequence != null and is_instance_valid(sequence) and sequence.stage == FigClearingSequence.Stage.EXPLORING


func _can_add_wood() -> bool:
	if busy or not _story_open():
		return false

	var fire: CampfireFire = sequence.fire
	return fire != null and is_instance_valid(fire) and fire.is_lit and fire.boost < 0.05


func _process(delta: float) -> void:
	_restock_clock += delta
	if _restock_clock >= 0.5:
		_restock_clock = 0.0
		_restock_if_unseen()
	if busy and not _story_open():
		_abort()
		return

	match stage:
		Stage.PICK, Stage.PLACE:
			_tick(delta)
		Stage.CARRY:
			_tick_carry(delta)


# ============================================================
# THE WALK IN, AND THE FRAMES
# ============================================================

func _begin(player: Node) -> bool:
	var body: Node3D = player as Node3D
	if body == null or busy:
		return false

	busy = true
	_held_player = body
	_movement = body.get("movement_controller") as Object
	_was_view_locked = bool(body.get("view_locked"))
	return _movement != null


func _walk(point: Vector3, look: Vector3, speed_scale: float) -> bool:
	var body: Node3D = _held_player
	var gap: float = Vector2(point.x - body.global_position.x, point.z - body.global_position.z).length()
	if gap <= 0.1:
		return true

	if not bool(_movement.call("begin_guided_walk", point, look, PlayerMovementController.WALK_SPEED * speed_scale, gap / (0.6 * speed_scale) + 2.5)):
		return false

	var waited: float = 0.0
	while bool(_movement.call("is_guided_walking")) and waited < 10.0 and is_inside_tree():
		await get_tree().process_frame
		waited += get_process_delta_time()
		if not busy or not _story_open():
			_movement.call("cancel_guided_walk")
			return false

	return busy and is_instance_valid(body) and Vector2(point.x - body.global_position.x, point.z - body.global_position.z).length() < 0.45


## The frame of a movement: `forward` toward `target`, flat, and to the right of it.
func _set_frame(target: Vector3) -> void:
	var body: Node3D = _held_player
	var flat: Vector3 = Vector3(target.x - body.global_position.x, 0.0, target.z - body.global_position.z)
	_frame_forward = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	_frame_right = _frame_forward.cross(Vector3.UP)


func _yaw_toward(target: Vector3) -> float:
	var camera: Camera3D = _movement.get("camera") as Camera3D
	var to: Vector3 = target - camera.global_position
	return rad_to_deg(atan2(to.x, -to.z))


func _apply(eye: Vector3, yaw: float, pitch: float, roll: float) -> void:
	var head: Node3D = _movement.get("head") as Node3D
	var world: Vector3 = _frame_right * eye.x + Vector3.UP * eye.y + _frame_forward * eye.z
	_movement.set("gesture_offset", head.global_basis.inverse() * world)
	_movement.set("look_yaw", yaw)
	_movement.set("look_pitch", pitch)
	_movement.set("gesture_roll_degrees", roll)
	_movement.set("gesture_pitch_degrees", 0.0)


## 1 keeps the flashlight on through the action, 2 keeps it off (and the key dead); `_flash_release` gives it back.
func _flash_hold(mode: int) -> void:
	var light: Node = _held_player.get("flashlight_controller") as Node if _held_player != null else null
	if light == null or _flash_mode != 0:
		return

	_flash_mode = mode
	_flash_was_on = bool(light.get("flashlight_on"))
	_flash_prev_scripted = bool(_held_player.get("scripted_flashlight"))
	_flash_prev_locked = bool(light.get("toggle_locked"))
	if mode == 3:
		# Stowed for the wood (both hands are needed): the light goes down and out when the reach begins and comes back at the end, if it was on. Its key does nothing meanwhile; a light that was off is never touched.
		_hand_base = light.get("original_camera_local_position") as Vector3
		_held_player.set("scripted_flashlight", true)
		light.set("toggle_locked", true)
		if _flash_was_on:
			light.call("begin_scripted_light")
	elif mode == 1:
		_held_player.set("scripted_flashlight", true)
		if not _flash_was_on:
			light.call("turn_on")
	else:
		light.set("toggle_locked", true)
		if _flash_was_on:
			light.call("turn_off")


func _flash_release() -> void:
	if _flash_mode == 0:
		return

	var mode: int = _flash_mode
	_flash_mode = 0
	_stow = 0.0
	if _held_player == null or not is_instance_valid(_held_player):
		return

	var light: Node = _held_player.get("flashlight_controller") as Node
	if light == null:
		return

	if mode == 3:
		# Everything back as it was: the hand where it was, the light given back at full strength (on if it was on), the key free.
		light.set("original_camera_local_position", _hand_base)
		if _flash_was_on:
			light.call("end_scripted_light")
			light.set("visible", true)
		_held_player.set("scripted_flashlight", _flash_prev_scripted)
		light.set("toggle_locked", _flash_prev_locked)
	elif mode == 1:
		_held_player.set("scripted_flashlight", _flash_prev_scripted)
		if not _flash_was_on:
			light.call("turn_off")
	else:
		light.set("toggle_locked", _flash_prev_locked)
		if _flash_was_on:
			light.call("turn_on")


## 0 the flashlight in its hand, 1 stowed: the hand carrying it drops away down and to the right and the beam fades with it (a light that was off stays off).
func _flash_stow(amount: float) -> void:
	if _flash_mode != 3 or _held_player == null or not is_instance_valid(_held_player):
		return

	_stow = clampf(amount, 0.0, 1.0)
	var light: Node = _held_player.get("flashlight_controller") as Node
	if light == null:
		return

	light.set("original_camera_local_position", _hand_base + STOW_OFFSET * smoothstep(0.0, 1.0, _stow))
	if _flash_was_on:
		light.call("set_scripted_light", _stow < 0.98, 1.0 - smoothstep(0.15, 0.85, _stow))


func _hold_view() -> void:
	_held_player.call("set_view_locked", true)
	_movement.set("gesture_direct", true)


# ============================================================
# ADDING WOOD
# ============================================================

func _add_wood(player: Node) -> void:
	if not _can_add_wood() or not _begin(player):
		return

	stage = Stage.WALK_IN
	_flash_hold(3)
	var fire: CampfireFire = sequence.fire
	_fire_point = fire.global_position + Vector3.UP * 0.2
	var pile_world: Vector3 = pile.global_position
	_pile_point = pile_world + Vector3.UP * 0.12
	var to_fire: Vector3 = Vector3(fire.global_position.x - pile_world.x, 0.0, fire.global_position.z - pile_world.z).normalized()
	var y: float = _held_player.global_position.y
	_pick_spot = Vector3(pile_world.x + to_fire.x * PICK_DISTANCE, y, pile_world.z + to_fire.z * PICK_DISTANCE)
	_place_spot = Vector3(fire.global_position.x - to_fire.x * PLACE_DISTANCE, y, fire.global_position.z - to_fire.z * PLACE_DISTANCE)
	# 1. To the pile, looking at it (the guided walk: her own steps). From behind the pile she walks round its end first (the pile is solid: a straight line to the front of it goes nowhere).
	var ok: bool = true
	for waypoint: Vector3 in _route_round_pile(_held_player.global_position, pile_world, to_fire, y):
		ok = await _walk(waypoint, _pile_point, walk_speed_scale)
		if not ok or not busy:
			break
	if ok and busy:
		ok = await _walk(_pick_spot, _pile_point, walk_speed_scale)
	if not ok or not busy:
		_finish()
		return

	_start_pick()


## The waypoints that take her from where she stands to the pile's fire side without crossing it: none when she is already on that side, otherwise round the nearer end of the pile (the half length is read from its logs).
func _route_round_pile(from: Vector3, pile_world: Vector3, to_fire: Vector3, y: float) -> Array[Vector3]:
	var route: Array[Vector3] = []
	var rel: Vector3 = Vector3(from.x - pile_world.x, 0.0, from.z - pile_world.z)
	var depth: float = rel.dot(to_fire)
	if depth > 0.1:
		return route

	# Round whichever end of the pile has room (the logs and the camp's gear stand close): hers first, then the other.
	var tangent: Vector3 = to_fire.cross(Vector3.UP)
	var preferred: float = 1.0 if rel.dot(tangent) >= 0.0 else -1.0
	var half: float = _pile_half_length() + 0.45
	var best: Array[Vector3] = []
	for side: float in [preferred, -preferred]:
		var candidate: Array[Vector3] = [
			Vector3(pile_world.x + tangent.x * side * half - to_fire.x * 0.2, y, pile_world.z + tangent.z * side * half - to_fire.z * 0.2),
			Vector3(pile_world.x + tangent.x * side * half + to_fire.x * 0.65, y, pile_world.z + tangent.z * side * half + to_fire.z * 0.65),
		]
		if best.is_empty():
			best = candidate
		if _way_free(from, candidate[0]) and _way_free(candidate[0], candidate[1]) and _way_free(candidate[1], _pick_spot):
			return candidate

	return best


## Whether the straight way from `from` to `to` is clear for a body (a sphere every quarter metre).
func _way_free(from: Vector3, to: Vector3) -> bool:
	var steps: int = maxi(int(ceil(from.distance_to(to) / 0.25)), 1)
	for i: int in steps + 1:
		if not _spot_free(from.lerp(to, float(i) / float(steps))):
			return false

	return true


## Whether nothing solid stands where she would (a body-sized sphere at that spot, the player's own body left out).
func _spot_free(point: Vector3) -> bool:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 0.3
	query.shape = sphere
	# Low: the logs, the pile and the gear she would walk into are knee-high (the player node is about 0.82 m over the ground).
	query.transform = Transform3D(Basis.IDENTITY, point + Vector3.UP * -0.4)
	if _held_player is CollisionObject3D:
		query.exclude = [(_held_player as CollisionObject3D).get_rid()]
	return sequence.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Half the pile's length along its logs (metres), from the logs' own boxes.
func _pile_half_length() -> float:
	var box: AABB = AABB()
	var first: bool = true
	for node: Node in pile.find_children("*", "MeshInstance3D", true, false):
		var mesh_node: MeshInstance3D = node as MeshInstance3D
		var placed: AABB = mesh_node.transform * mesh_node.get_aabb()
		box = placed if first else box.merge(placed)
		first = false
	return maxf(box.size.x * 0.5, 0.3)


## 2. At the pile: she looks down at the wood, bends, takes a piece, straightens with it, and turns toward the fire.
func _start_pick() -> void:
	_hold_view()
	_set_frame(_pile_point)
	var m: float = motion_amount
	var yaw0: float = _yaw_toward(_pile_point)
	var yaw_fire: float = _yaw_toward(_fire_point)
	var p0: float = float(_movement.get("look_pitch"))
	var turn: float = wrapf(yaw_fire - yaw0, -180.0, 180.0)
	# The pick-up (3.0 s): 0 to 0.7 the gaze goes down to the wood and the flashlight is stowed; 0.7 to 1.5 she bends and reaches; 1.5 to 1.65 the hands close; 1.65 to 2.4 the board is lifted off the pile and turned into the carry and she straightens with its weight;
	# 2.4 to 3.0 the weight settles, the head comes up and begins to turn toward the fire.
	_eye_curve = GestureCurve.make([
		[0.0, Vector3(0.0, 0.0, 0.0), 0.0],
		[0.35, Vector3(0.0, -0.015 * m, 0.02 * m), 0.4],
		[0.7, Vector3(0.0, -0.05 * m, 0.05 * m), 0.0],
		[1.1, Vector3(0.02 * m, -0.2 * m, 0.14 * m)],
		[1.5, Vector3(0.03 * m, -0.34 * m, 0.2 * m), 0.0],
		[1.65, Vector3(0.03 * m, -0.345 * m, 0.2 * m), 0.0],
		[2.05, Vector3(0.015 * m, -0.2 * m, 0.12 * m)],
		[2.4, Vector3(0.0, -0.07 * m, 0.04 * m), 0.0],
		[2.65, Vector3(0.0, -0.1 * m, 0.03 * m), 0.0],
		[3.0, Vector3(0.0, 0.0, 0.0), 0.0],
	])
	_view_curve = GestureCurve.make([
		[0.0, Vector3(0.0, p0, 0.0), 0.0],
		[0.7, Vector3(0.0, 26.0, 0.4 * m), 0.4],
		[1.5, Vector3(0.0, 46.0, 1.1 * m), 0.0],
		[1.65, Vector3(0.0, 47.0, 1.2 * m), 0.0],
		[2.4, Vector3(turn * 0.3, 28.0, 0.5 * m)],
		[3.0, Vector3(turn * 0.8, 16.0, 0.0), 0.0],
	])
	_lift_curve = null
	_pick_yaw_base = yaw0
	_clock = 0.0
	_total = 3.0
	_drop_played = false
	_top_taken = false
	stage = Stage.PICK
	audio_event.emit(&"wood_taken_begins")



## 3. The few steps to the fire with the piece in hand, then 4. at the fire: she leans in, puts it on, watches, straightens.
func _start_carry() -> void:
	stage = Stage.CARRY
	_movement.set("gesture_offset", Vector3.ZERO)
	_movement.set("gesture_roll_degrees", 0.0)
	# The steps are the guided walk's own, which runs only with the view free (it steers it itself): the view is held again at the fire.
	_held_player.call("set_view_locked", _was_view_locked)
	var ok: bool = await _walk(_place_spot, _fire_point, walk_speed_scale)
	if not ok or not busy:
		_finish()
		return

	_start_place()


func _start_place() -> void:
	_hold_view()
	_set_frame(_fire_point)
	var m: float = motion_amount
	var yaw: float = float(_movement.get("look_yaw"))
	var p0: float = float(_movement.get("look_pitch"))
	# The throw (2.0 s): 0 to 0.5 the weight shifts toward the fire and the board is drawn in to her chest; 0.5 to 0.85 the arms go out forward and down and the board is let go (at 0.8); then she follows it with her eyes, straightens and takes a half step back; the flashlight comes back from 1.0 to 1.6.
	_eye_curve = GestureCurve.make([
		[0.0, Vector3(0.0, 0.0, 0.0), 0.0],
		[0.25, Vector3(0.006 * m, -0.02 * m, -0.045 * m), 0.5],
		[0.5, Vector3(0.0, -0.045 * m, -0.01 * m), 0.0],
		[0.72, Vector3(0.0, -0.1 * m, 0.17 * m)],
		[0.9, Vector3(0.008 * m, -0.115 * m, 0.2 * m), 0.0],
		[1.4, Vector3(0.0, -0.06 * m, 0.08 * m)],
		[2.0, Vector3(0.0, 0.0, 0.0), 0.0],
	])
	# Where she ends: looking at the fire (the flames' middle, from her eyes), yaw and pitch both: she has watched it land and the player has the fire in the middle of the view when the view is theirs again.
	var camera: Camera3D = _movement.get("camera") as Camera3D
	var eye: Vector3 = camera.global_position if camera != null else _fire_point + Vector3.UP * 1.4
	var target_yaw: float = yaw + wrapf(_yaw_toward(_fire_point) - yaw, -180.0, 180.0)
	var flat_distance: float = Vector2(_fire_point.x - eye.x, _fire_point.z - eye.z).length()
	var fire_pitch: float = rad_to_deg(atan2(eye.y - (_fire_point.y + 0.05), maxf(flat_distance, 0.3)))
	_view_curve = GestureCurve.make([
		[0.0, Vector3(yaw, p0, 0.0), 0.0],
		[0.3, Vector3(lerpf(yaw, target_yaw, 0.5), lerpf(p0, fire_pitch * 0.55, 0.9), 0.5 * m), 0.4],
		[0.55, Vector3(lerpf(yaw, target_yaw, 0.8), fire_pitch * 0.72, -0.4 * m)],
		[0.9, Vector3(target_yaw, fire_pitch * 0.85, -0.2 * m), 0.0],
		[1.5, Vector3(target_yaw, fire_pitch * 0.92, 0.0)],
		[2.0, Vector3(target_yaw, fire_pitch * 0.94, 0.0), 0.0],
	])
	_lift_curve = null
	_clock = 0.0
	_total = 2.0
	_drop_played = false
	_drop_at = 0.8
	stage = Stage.PLACE


func _tick(delta: float) -> void:
	_clock += delta * animation_speed
	var eye: Vector3 = _eye_curve.sample(_clock)
	var view: Vector3 = _view_curve.sample(_clock)
	match stage:
		Stage.PICK:
			_apply(eye, _pick_yaw_base + view.x, view.y, view.z)
			_pose_log_picking()
		Stage.PLACE:
			_apply(eye, view.x, view.y, view.z)
			_pose_log_placing()
	if _clock < _total:
		return

	match stage:
		Stage.PICK:
			_start_carry()
		Stage.PLACE:
			tended_count += 1
			_finish()


## While she walks to the fire with it: the board carried across her arms (the carry pose, a lag behind the view: its weight), swaying a little with her steps.
func _tick_carry(delta: float) -> void:
	_carry_t += delta
	_flash_stow(1.0)
	if _log == null or not is_instance_valid(_log):
		return

	_place_plank(CARRY_AT + Vector3(0.0, 0.006 * sin(_carry_t * 6.0), 0.0), _carry_pitch(), 2.0 * sin(_carry_t * 3.0), 0.22)


# ---- The piece of wood ---------------------------------------------------------------------------------------

## A piece of the camp's own log, in her hand: low and to the right of the view.
func _make_log() -> void:
	_free_log()
	_spawn_plank()


## The board that she takes: it starts exactly where the pile's top board lies (that one is hidden at the same moment) and goes from there.
func _spawn_plank() -> void:
	_refresh_top()
	if _top_plank == null or not is_instance_valid(_top_plank):
		return

	_log = PLANK_SCENE.instantiate() as Node3D
	_log.name = "FeedPlank"
	sequence.add_child(_log)
	_plank_start = Transform3D(_top_plank.global_basis.orthonormalized(), _top_plank.global_position)
	_log.global_transform = Transform3D(_plank_start.basis.scaled(PLANK_SCALE_V), _plank_start.origin)
	# It is the board she takes from the heap: that one is gone from it (and stays gone if it is thrown).
	_taken_plank = _top_plank
	_taken_plank.visible = false
	_top_taken = true
	_plank_thrown = false
	_plank_ready = false
	_choose_grip()


## The pitch (degrees, in the view's frame) at which the board lies level across her arms whatever way she is looking.
func _carry_pitch() -> float:
	return _view_pitch() + CARRY_TILT


## How far down she is looking (degrees, 0 to 50).
func _view_pitch() -> float:
	return clampf(float(_movement.get("look_pitch")) if _movement != null else 0.0, 0.0, 50.0)


## The pile lies with its boards' faces toward the fire, so as she stands at it the board's long axis points to her LEFT, while the carry has it across her arms pointing RIGHT: slerping from one to the other is a half turn (and a flip, the shortest way between two opposite
## orientations going through the board's end). The board is the same turned end for end, so the carry is taken with the grip that is nearer to how the board lies: the lift then turns it only by the few degrees that the pile's own yaw and her view differ.
func _choose_grip() -> void:
	_grip = Basis.IDENTITY
	var camera: Camera3D = _movement.get("camera") as Camera3D if _movement != null else null
	if camera == null:
		return

	var cam_basis: Basis = camera.global_basis.orthonormalized()
	var carry: Basis = cam_basis * Basis(Vector3.RIGHT, deg_to_rad(_carry_pitch()))
	var turned: Basis = carry * Basis(Vector3.UP, PI)
	if _plank_start.basis.get_rotation_quaternion().angle_to(turned.get_rotation_quaternion()) < _plank_start.basis.get_rotation_quaternion().angle_to(carry.get_rotation_quaternion()):
		_grip = Basis(Vector3.UP, PI)


## The top board of the heap: the highest one still lying there.
func _refresh_top() -> void:
	_top_plank = null
	for i: int in range(_planks.size() - 1, -1, -1):
		if is_instance_valid(_planks[i]) and _planks[i].visible:
			_top_plank = _planks[i]
			return


## Puts the board at a pose in the view's frame (position, tilt of its far edge, roll about the way she looks), following it with `follow` (0 to 1 per frame: a lag).
func _place_plank(at: Vector3, pitch: float, roll: float, follow: float) -> void:
	var camera: Camera3D = _movement.get("camera") as Camera3D
	if camera == null or _log == null:
		return

	var cam_basis: Basis = camera.global_basis.orthonormalized()
	var turn: Basis = Basis(Vector3.RIGHT, deg_to_rad(pitch)) * Basis(Vector3.BACK, deg_to_rad(roll))
	var target: Transform3D = Transform3D(cam_basis * turn * _grip, camera.global_position + cam_basis * at)
	_set_plank(target, follow if _plank_ready else 1.0)
	_plank_ready = true


func _set_plank(target: Transform3D, follow: float) -> void:
	var current: Transform3D = Transform3D(_log.global_basis.orthonormalized(), _log.global_position)
	var blended: Transform3D = Transform3D(current.basis.slerp(target.basis, follow), current.origin.lerp(target.origin, follow))
	_log.global_transform = Transform3D(blended.basis.scaled(PLANK_SCALE_V), blended.origin)


func _pose_log_picking() -> void:
	# The flashlight: stowed in the first 0.7 s.
	_flash_stow(smoothstep(0.0, 0.7, _clock))
	if _log == null and _clock >= 1.55:
		_spawn_plank()
	if _log == null or not is_instance_valid(_log):
		return

	# The lift: the board rises off the pile on a short arc and turns from the pile's orientation into the carry across her arms.
	var camera: Camera3D = _movement.get("camera") as Camera3D
	var k: float = clampf((_clock - 1.65) / 0.75, 0.0, 1.0)
	var e: float = smoothstep(0.0, 1.0, k)
	var cam_basis: Basis = camera.global_basis.orthonormalized()
	var carry_basis: Basis = cam_basis * Basis(Vector3.RIGHT, deg_to_rad(_carry_pitch())) * _grip
	var carry_origin: Vector3 = camera.global_position + cam_basis * CARRY_AT
	var origin: Vector3 = _plank_start.origin.lerp(carry_origin, e) + Vector3.UP * sin(k * PI) * 0.13
	var basis: Basis = _plank_start.basis.slerp(carry_basis, smoothstep(0.1, 1.0, k))
	if _clock < 1.65:
		origin = _plank_start.origin
		basis = _plank_start.basis
	# (the weight: from the settle onward it follows the view with a lag.)
	_log.global_transform = Transform3D(basis.scaled(PLANK_SCALE_V), origin)
	_plank_ready = k >= 1.0
	_carry_t = 0.0


func _pose_log_placing() -> void:
	_flash_stow(1.0 - smoothstep(1.0, 1.6, _clock))
	if _log == null or not is_instance_valid(_log):
		return

	# The throw: drawn in to the chest (the weight shifting), then out forward and down in one move that lets go of it.
	var prep: float = smoothstep(0.0, 0.5, _clock)
	var out: float = smoothstep(0.5, 0.8, _clock)
	var at: Vector3 = CARRY_AT.lerp(PREP_AT, prep).lerp(THROW_AT, out)
	var pitch: float = lerpf(lerpf(_carry_pitch(), _carry_pitch() + 3.0, prep), _view_pitch() + THROW_TILT, out)
	_place_plank(at, pitch, 0.0, 0.5)
	if not _drop_played and _clock >= _drop_at:
		_drop_played = true
		_drop_log()


## The board in her hand: where (in the view's frame), tipped up by `pitch` degrees at its far end and rolled by `roll`; its long axis along the way she looks.



## It goes from her hand into the flames in a short arc, and the fire answers when it lands.
func _drop_log() -> void:
	if _log == null or not is_instance_valid(_log):
		return

	_plank_thrown = true
	# Let go: the board leaves her hands going forward and down and comes down across the fire (a short arc, not a simulation: one controlled flight), tipping its far edge down a few degrees and turning a little as it falls; it lies across the burning wood.
	var start: Vector3 = _log.global_position
	var start_basis: Basis = _log.global_basis.orthonormalized()
	# One target for the flight and for the rest: the pose of the board it settles on (`_landing_pose`), in the world, read once here.
	var landing: Transform3D = _landing_pose(start_basis)
	var target: Vector3 = landing.origin
	var end_basis: Basis = landing.basis
	var plank: Node3D = _log
	_log = null
	_flying = plank
	_arc = create_tween()
	_arc.tween_method(
		func(t: float) -> void:
			if is_instance_valid(plank):
				# Forward and down at first (the push of the arms), then the fall: not a straight line.
				var along: float = t
				var at: Vector3 = start.lerp(target, along)
				at.y += sin(t * PI) * 0.26 - 0.1 * t * (1.0 - t)
				plank.global_position = at
				var turn: float = smoothstep(0.0, 0.85, t)
				plank.global_basis = start_basis.slerp(end_basis, turn).scaled(PLANK_SCALE_V),
		0.0, 1.0, 0.58
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_arc.tween_callback(
		func() -> void:
			var live: bool = sequence != null and is_instance_valid(sequence) and sequence.fire != null and sequence.fire.is_lit and stage != Stage.NONE
			if is_instance_valid(plank):
				plank.global_transform = Transform3D(end_basis.scaled(PLANK_SCALE_V), target)
				if live:
					_char_plank(plank)
				else:
					plank.queue_free()
			_flying = plank if (live and is_instance_valid(plank)) else null
			if live:
				audio_event.emit(&"fire_fed")
				_feed(sequence.fire)
	)


## The pose, in the world, in which a thrown board lies in the fire: `LANDING_*` (the model's own space) through the campfire node's transform. The board is the same turned end for end, so of its two ways round it takes the one that is nearer to how it is
## flying (the throw never has to spin it).
func _landing_pose(from_basis: Basis) -> Transform3D:
	var ring: Node3D = sequence.fire.get_parent() as Node3D if sequence != null and sequence.fire != null else null
	var space: Transform3D = ring.global_transform if ring != null else Transform3D(Basis.IDENTITY, _fire_point)
	var long_axis: Vector3 = LANDING_LONG.normalized()
	var up: Vector3 = LANDING_UP.normalized()
	var depth: Vector3 = long_axis.cross(up).normalized()
	up = depth.cross(long_axis).normalized()
	var local: Basis = Basis(long_axis, up, depth)
	var world: Basis = (space.basis.orthonormalized() * local).orthonormalized()
	var turned: Basis = world * Basis(Vector3.UP, PI)
	if from_basis.get_rotation_quaternion().angle_to(turned.get_rotation_quaternion()) < from_basis.get_rotation_quaternion().angle_to(world.get_rotation_quaternion()):
		world = turned
	return Transform3D(world, space * LANDING_AT)


## A board lying flat with its long axis ACROSS `forward` (the way she faces), its far edge tipped down by `pitch` degrees, and turned `yaw` radians.
func _lateral_basis(forward: Vector3, pitch: float, yaw: float) -> Basis:
	var across: Vector3 = forward.cross(Vector3.UP).normalized().rotated(Vector3.UP, yaw)
	var up: Vector3 = Vector3.UP.rotated(across, deg_to_rad(pitch))
	var depth: Vector3 = across.cross(up).normalized()
	return Basis(across, up, depth)


## A board whose long axis points along `forward` (flat on the ground) tipped by `pitch` degrees at the far end, and turned `yaw` radians.



## On the fire the board takes it: it darkens to charcoal and sinks into the flames over a moment, and is gone (it is not seen to vanish in the air: it lies in the fire first).
func _char_plank(plank: Node3D) -> void:
	var materials: Array[StandardMaterial3D] = []
	for node: Node in plank.find_children("*", "MeshInstance3D", true, false):
		var mesh_node: MeshInstance3D = node as MeshInstance3D
		var source: Material = mesh_node.get_active_material(0)
		if source is StandardMaterial3D:
			var own: StandardMaterial3D = (source as StandardMaterial3D).duplicate() as StandardMaterial3D
			mesh_node.material_override = own
			materials.append(own)
	_char = create_tween().set_parallel(true)
	for material: StandardMaterial3D in materials:
		_char.tween_property(material, "albedo_color", Color(0.05, 0.04, 0.035), 1.4)
	_char.tween_property(plank, "global_position:y", plank.global_position.y - LANDING_SINK, 2.2).set_delay(0.6)
	_char.chain().tween_callback(func() -> void:
		if is_instance_valid(plank):
			plank.queue_free()
		if _flying == plank:
			_flying = null
	)


func _free_log() -> void:
	if _log != null and is_instance_valid(_log):
		_log.queue_free()
	_log = null
	_put_top_back()


## The board taken from the top of the pile is there again (the camp's wood is not counted).
func _put_top_back() -> void:
	# A board taken and not thrown (the action was cut short) is put back; one that was thrown is gone.
	if _taken_plank != null and is_instance_valid(_taken_plank) and not _plank_thrown:
		_taken_plank.visible = true
	_taken_plank = null
	_top_taken = false
	_refresh_top()


## The heap is restocked (every board back) only when nobody can see it and it has been used up to three boards: nobody sees a board come back.
func _restock_if_unseen() -> void:
	if busy or pile == null or not is_instance_valid(pile):
		return

	var hidden: int = 0
	for board: Node3D in _planks:
		if is_instance_valid(board) and not board.visible:
			hidden += 1
	if hidden < 3:
		return

	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		var at: Vector3 = pile.global_position + Vector3.UP * 0.05
		if camera.is_position_in_frustum(at) and camera.global_position.distance_to(at) < 30.0:
			return

	for board: Node3D in _planks:
		if is_instance_valid(board):
			board.visible = true
	_refresh_top()


## The fire is fed: its light and flames rise, stay for a while, and settle back by themselves.
func _feed(fire: CampfireFire) -> void:
	if _boost != null and _boost.is_valid():
		_boost.kill()
	_boost = create_tween()
	_boost.tween_method(fire.set_boost, fire.boost, 1.0, boost_rise_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_boost.tween_interval(boost_hold_seconds)
	_boost.tween_method(fire.set_boost, 1.0, 0.0, boost_settle_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)



# ============================================================
# ENDING
# ============================================================

## The end of an action: the player is given back what they had.
func _finish() -> void:
	_free_log()
	if _held_player != null and is_instance_valid(_held_player):
		_held_player.call("set_view_locked", _was_view_locked)
	if _movement != null:
		_movement.set("gesture_direct", false)
		_movement.set("gesture_pitch_degrees", 0.0)
		_movement.set("gesture_offset", Vector3.ZERO)
		_movement.set("gesture_roll_degrees", 0.0)
	_flash_release()
	_held_player = null
	stage = Stage.NONE
	busy = false


## The story moved on in the middle of it: the log, the lean and the boost go, and the fire is left to the sequence.
func _abort() -> void:
	if _char != null and _char.is_valid():
		_char.kill()
	if _boost != null and _boost.is_valid():
		_boost.kill()
	if _arc != null and _arc.is_valid():
		_arc.kill()
	if _flying != null and is_instance_valid(_flying):
		_flying.queue_free()
	_flying = null
	if sequence != null and is_instance_valid(sequence) and sequence.fire != null and is_instance_valid(sequence.fire):
		sequence.fire.set_boost(0.0)
	if busy or _log != null:
		if _movement != null and bool(_movement.call("is_guided_walking")):
			_movement.call("cancel_guided_walk")
		_finish()
