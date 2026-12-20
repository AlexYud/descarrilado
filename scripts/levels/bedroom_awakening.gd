extends Node
class_name BedroomAwakening

## Juliana wakes in her own bed after the nightmare (phase 3 of the demo ending): a camera-only shot that becomes her own view when she sits up.
##
## No body is ever seen. The player's capsule cannot lie down, so the lying part is a camera of its own (`wake_camera`, "WakeCamera", made here)
## while the player's body stands, hidden, at the `StandUp` spot beside the bed, frozen (`cutscene_frozen`: no walking, looking, inventory, map,
## flashlight or interaction, no saving). Its eye is a keyed curve (`GestureCurve`, the camp seat's) from the house's markers; where it looks
## is a smooth path through five directions (the ceiling, the room, the window, halfway up, the seat) gone along at a keyed pace in degrees,
## so that it turns evenly; the roll about the view is a keyed angle. Its turn is built every frame with `Basis.looking_at` and that roll
## (no Euler angles near the vertical).
##
## The clock (seconds from `begin`):
##   0-2        Black (the room is already there, under it).
##   2-6        The eyes open on the ceiling: the finale's heavy lids (`DreamFinale._fade_in_from_black`: open, droop, open, droop, clear),
##              scaled from its 5 s to `eyes_open_seconds` (see `lid_alpha`).
##   6-9        Held on the ceiling (the `BedWake` marker); only her breath moves the camera (`breath_amplitude`, 3 mm).
##   9-11.5     The head turns on the pillow toward the room: the wardrobe, the closed door, the nightstand, about 20 degrees of roll.
##   11.5-13.5  The head lifts a little and the eyes go down the bed to the chair and the curtained window; the roll goes.
##   13.5-16.5  She sits up and turns to the room-side edge of the bed, with a short pause halfway, and ends exactly in the player's own seated
##              view (`BedEdgeSit`: its eye, its turn, no roll, the player's field of view).
##   16.5       The hand-over: the player's camera takes the picture at the same place and turn (see `_prepare_handoff`), the WakeCamera stops.
## Seated, the mouse is hers within `look_range_degrees` either way of the seat, `look_up_degrees` up and `look_down_degrees` down (the movement
## controller's own limits, as on the camp log), with the inventory, the map and the flashlight; her feet are held and nothing can be used
## (the door is within reach of the interaction ray from the bed). After `input_grace_seconds` a movement key stands her up with the camp
## seat's standing curve (`CampWaiting.stand_up`, 2.85 s) from where she sits to the `StandUp` spot, and then the controls are the usual ones.
##
## The bedroom door is never touched. Nothing is said, captioned or played: the project has no breath or room-tone recording yet.
##
## Self-contained: put it in a scene with the house (`house_path`, an instance of `chapter_01_juliana_house.tscn`) and the player. With
## `autostart` it begins on its first frame, black from the first frame drawn. Whatever it changes on the player is given back when it ends,
## when `abort` is called, or when it leaves the tree.
##
## A host can hold the player's own controls after the hand-over (`hold_input`: the town holds them under the title card), or start it
## already seated (`begin_seated`: a game continued from the bedroom's checkpoint; no shot, the same hand-over at once).

## The eyes have opened (the lids are clear).
signal eyes_opened
## The player's own camera has the picture; she is seated, the look is hers.
signal handed_over
## A movement key has begun the standing curve.
signal standing_up
## She is on her feet and the player has the usual controls.
signal finished
## It was stopped before the end (`abort`, or it left the tree); the player has been given back.
signal interrupted

enum Phase {
	IDLE,
	## The WakeCamera's shot is playing (0 to `handoff_at`).
	LYING,
	## The player's camera is being posed in the seated view; the picture is still the WakeCamera's (a frame or two).
	HANDING_OVER,
	## Her own view, seated on the edge of the bed.
	SEATED,
	## The standing curve is playing.
	STANDING,
	DONE,
}

## The finale's lids (`DreamFinale._fade_in_from_black`, a tween of the black's alpha): each step is [its length in the finale's 5 s, the
## alpha at its end, eased out along a sine (the tween's EASE_OUT + TRANS_SINE) or straight].
const LIDS: Array = [[1.4, 0.5, true], [0.6, 0.68, false], [1.1, 0.25, true], [0.4, 0.38, false], [1.5, 0.0, true]]
const LIDS_SECONDS: float = 5.0
## Above the picture filter (0), the inventory (10) and every other piece of the game's UI, below the pause menu (100).
const LIDS_LAYER: int = 90
## The camp seat's standing curve (`CampWaiting.stand_up`).
const STAND_SECONDS: float = 2.85
const MOVE_ACTIONS: Array[StringName] = [&"up", &"down", &"left", &"right"]
## The most the shot advances in one frame (seconds).
const MAX_STEP: float = 0.1

## The head turned on the pillow toward the room (house-local; the review's approved third view): where the eyes look and the picture's up
## (about 20 degrees of roll against the room's verticals).
const ROOM_LOOK: Vector3 = Vector3(-1.0, 0.16, 0.22)
const ROOM_UP: Vector3 = Vector3(0.0, 0.94, -0.34)
## How far the eyes move as the head rolls toward the room (kept small: they stay about 8 cm over the pillow).
const TURN_SHIFT: Vector3 = Vector3(-0.012, 0.0, 0.0)
## The head lifted a little off the pillow to look down the bed (the review's fourth view).
const LIFT_SHIFT: Vector3 = Vector3(0.0, 0.05, 0.03)
## Halfway up, where she pauses: the share of the way from the lifted head to the seated eye on each axis (mostly up and toward her feet
## first, the turn to the edge after), and how far she drifts while she pauses (metres along the rest of the way).
const MID_SHARE: Vector3 = Vector3(0.3, 0.75, 0.5)
const PAUSE_DRIFT: float = 0.012
## What she looks at as she pauses: down past the foot of the bed toward the front of the room (from the halfway eye, metres).
const MID_LOOK: Vector3 = Vector3(-1.2, -0.25, 1.2)
## The roll leaves the ceiling's a little ahead of the turn: this share of it is gone by this share of the head's turn (the picture is never
## rolled past about 25 degrees once the view is off the ceiling).
const ROLL_EASE_SHARE: float = 0.3
const ROLL_EASE_LEFT: float = 0.45
## How finely the look's path is sampled between two of its directions.
const LOOK_PATH_STEPS: int = 200

@export var house_path: NodePath = ^"../JulianaHouse"
## Begins on the first frame (the black is up from the very first frame drawn). Off, `begin` starts it.
@export var autostart: bool = true

@export_category("Timeline")
@export var black_seconds: float = 2.0
@export var eyes_open_seconds: float = 4.0
@export var ceiling_until: float = 9.0
@export var turn_until: float = 11.5
@export var window_until: float = 13.5
## The pause halfway up (its middle).
@export var pause_at: float = 15.0
@export var handoff_at: float = 16.5
## How freely the look passes the room (at `turn_until`) and the window (at `window_until`): 1 a smooth pass, 0 a stop (its pace along
## its path: `_progress_curve`).
@export_range(0.0, 1.0, 0.05) var turn_stiffness: float = 1.0
@export_range(0.0, 1.0, 0.05) var window_stiffness: float = 0.8

@export_category("Breath")
## Her breath lifts the camera this much either way (metres), this many times a second, until she sits up.
@export var breath_amplitude: float = 0.003
@export var breath_rate: float = 0.25

@export_category("Seated")
@export var look_range_degrees: float = 70.0
@export var look_up_degrees: float = 30.0
@export var look_down_degrees: float = 50.0
## After the hand-over, this long before a movement key stands her up.
@export var input_grace_seconds: float = 1.0

@export_category("Standing")
## The standing curve's small sway and head nod, as a share of the camp's.
@export_range(0.0, 2.0, 0.05) var motion_amount: float = 1.0

var phase: Phase = Phase.IDLE
## Seconds since `begin` (it stops at `handoff_at`).
var clock: float = 0.0
## For a review: the clock stands still (the camera holds its pose) / runs this many times faster.
var paused: bool = false
var time_scale: float = 1.0
var house: Node3D = null
var wake_camera: Camera3D = null
## The seated view's yaw and pitch as the movement controller has them (`look_yaw`, `look_pitch`: degrees, the pitch positive downward).
var seat_yaw: float = 0.0
var seat_pitch: float = 0.0
## Seconds seated (from the hand-over), and into the standing curve.
var seated_seconds: float = 0.0
var stand_clock: float = 0.0
## Held (`hold_input`): after the hand-over the player's own controls stay held and no movement key stands her up.
var input_held: bool = false

var _player: CharacterBody3D = null
var _movement: PlayerMovementController = null
var _camera: Camera3D = null
var _lids: CanvasLayer = null
var _black: ColorRect = null
var _eye_curve: GestureCurve = null
var _progress_curve: GestureCurve = null
var _path_points: PackedVector3Array = PackedVector3Array()
var _path_angles: PackedFloat32Array = PackedFloat32Array()
var _key_angles: PackedFloat32Array = PackedFloat32Array()
var _roll_curve: GestureCurve = null
var _seated_eye: Vector3 = Vector3.ZERO
var _stand_eye_curve: GestureCurve = null
var _stand_view_curve: GestureCurve = null
var _stand_right: Vector3 = Vector3.RIGHT
var _stand_forward: Vector3 = Vector3.FORWARD
var _handoff_physics_frame: int = 0
## The movement keys already down at the hand-over (held through the shot): they stand her up only once let go and pressed again.
var _held_at_handoff: Array[StringName] = []
var _eyes_open_sent: bool = false
# What the player had before (given back at the end).
var _was_frozen: bool = false
var _was_save_blocked: bool = false
var _was_motion_still: bool = false
var _was_modal: bool = false
var _was_movement_held: bool = false
var _torch_was_on: bool = false


func _ready() -> void:
	# Her seated eyes are set before the player's own physics step turns the head and places the camera, in the same step: set after it,
	# the camera would be drawn one step behind the mouse, swinging round the head.
	process_physics_priority = -10
	_make_lids()
	_make_wake_camera()
	if autostart:
		_show_black(1.0)
		begin.call_deferred()


func _exit_tree() -> void:
	if is_running():
		_release(true)


## Starts the awakening from the black (also again after it has ended or been stopped). False if the house or the player is missing.
func begin() -> bool:
	if is_running():
		return false

	house = get_node_or_null(house_path) as Node3D
	if house == null or not house.has_node(^"Markers/BedWake") or not house.has_node(^"Markers/BedEdgeSit") or not house.has_node(^"Markers/StandUp"):
		push_warning("BedroomAwakening: no house with the BedWake, BedEdgeSit and StandUp markers at %s" % house_path)
		_show_black(0.0)
		return false

	_player = get_tree().get_first_node_in_group(&"player") as CharacterBody3D if is_inside_tree() else null
	_movement = _player.get("movement_controller") as PlayerMovementController if _player != null else null
	if _movement == null or _movement.camera == null or _movement.head == null:
		push_warning("BedroomAwakening: no player to wake")
		_show_black(0.0)
		return false

	_camera = _movement.camera
	_build_curves()
	_was_frozen = _player.cutscene_frozen
	_was_save_blocked = _player.manual_save_blocked
	_was_motion_still = _movement.view_motion_still
	_was_modal = _player.modal_ui_open
	_was_movement_held = _player.movement_held

	# The body stands where she will stand up, hidden (it has no mesh), turned nowhere (the head does the turning).
	_player.global_rotation = Vector3.ZERO
	_player.global_position = stand_eye() - _movement.head.position
	_player.velocity = Vector3.ZERO
	_switch_flashlight_off()
	_player.set_cutscene_frozen(true)
	_player.set_manual_save_blocked(true)
	_movement.still_view_motion_now()

	_match_player_camera()
	wake_camera.make_current()
	clock = 0.0
	seated_seconds = 0.0
	stand_clock = 0.0
	_eyes_open_sent = false
	phase = Phase.LYING
	_apply_lying()
	return true


## Starts it already seated on the edge of the bed (a game continued from the bedroom's checkpoint): no black and no shot, the WakeCamera at
## the seated view and the hand-over at once (the same one as at the shot's end), then the seated part as usual. False as `begin`.
func begin_seated() -> bool:
	if not begin():
		return false

	seek(handoff_at)
	return true


## Holds the player's own controls after the hand-over, or gives them back: while held, the look, the inventory, the map and the torch stay
## held (the player's `modal_ui_open`, as in the hand-over's own frames) and no movement key stands her up; a key held down through it
## counts only once it is let go and pressed again. For a host that shows something over the seated view (`Chapter01Town`: the title).
func hold_input(on: bool) -> void:
	input_held = on
	if not on and phase == Phase.SEATED and _player != null and is_instance_valid(_player):
		_player.set_modal_ui_open(_was_modal)


## Stops it where it is and gives the player back (their own camera, unfrozen, the usual controls).
func abort() -> void:
	if is_running():
		_release(true)


func is_running() -> bool:
	return phase != Phase.IDLE and phase != Phase.DONE


## For a review: puts the clock at `seconds` while the shot is playing (at `handoff_at` or later, the hand-over follows).
func seek(seconds: float) -> void:
	if phase != Phase.LYING:
		return

	clock = clampf(seconds, 0.0, handoff_at)
	_eyes_open_sent = clock >= black_seconds + eyes_open_seconds
	_apply_lying()


## The seated eye (world): the `BedEdgeSit` marker.
func seated_eye() -> Vector3:
	return (house.get_node(^"Markers/BedEdgeSit") as Node3D).global_position


## The standing eye (world): the `StandUp` marker.
func stand_eye() -> Vector3:
	return (house.get_node(^"Markers/StandUp") as Node3D).global_position


## The ColorRect of the lids (black, its alpha the lids).
func black_rect() -> ColorRect:
	return _black


# ============================================================
# THE SHOT
# ============================================================

## The shot's keys (house-local), read from the markers: where the eye is, how far along the look's path it has turned (degrees) and how far
## the picture is rolled about the view (degrees, against the room's verticals: `signed_roll`).
func _build_curves() -> void:
	var wake: Node3D = house.get_node(^"Markers/BedWake") as Node3D
	var sit: Node3D = house.get_node(^"Markers/BedEdgeSit") as Node3D
	var w: Vector3 = wake.position
	var s: Vector3 = sit.position
	var lifted: Vector3 = w + LIFT_SHIFT
	var mid: Vector3 = lifted + (s - lifted) * MID_SHARE
	var after_pause: Vector3 = mid + (s - mid).normalized() * PAUSE_DRIFT
	var window: Vector3 = Vector3(JulianaHouseBuilder.BEDROOM_WINDOW_X, JulianaHouseBuilder.WINDOW_CENTRE_Y - 0.15, JulianaHouseBuilder.HOUSE_DEPTH * 0.5)
	_eye_curve = GestureCurve.make([
		[0.0, w, 0.0],
		[ceiling_until, w, 0.0],
		[turn_until, w + TURN_SHIFT, 0.4],
		[window_until, lifted, 0.3],
		[pause_at - 0.12, mid, 0.0],
		[pause_at + 0.18, after_pause, 0.0],
		[handoff_at, s, 0.0],
	])
	# Where she looks: a smooth path through the five directions (the ceiling, the room, the window, halfway up, the seat), gone along at the
	# pace of `_progress_curve` (degrees turned along it), so that the view turns evenly and is exactly each direction at its time.
	_build_look_path([-wake.basis.z, ROOM_LOOK.normalized(), (window - lifted).normalized(), MID_LOOK.normalized(), -sit.basis.z])
	_progress_curve = GestureCurve.scalar([
		[0.0, 0.0, 0.0],
		[ceiling_until, 0.0, 0.0],
		[turn_until, _key_angles[1], turn_stiffness],
		[window_until, _key_angles[2], window_stiffness],
		[pause_at, _key_angles[3], 0.6],
		[handoff_at, _key_angles[4], 0.0],
	])
	# The ceiling's roll is the marker's own (the top of the picture toward the headboard); the head turned on the pillow, the review's.
	var ceiling_roll: float = signed_roll(wake.basis)
	var room_roll: float = signed_roll(Basis.looking_at(ROOM_LOOK, ROOM_UP))
	_roll_curve = GestureCurve.scalar([
		[0.0, ceiling_roll, 0.0],
		[ceiling_until, ceiling_roll, 0.0],
		[ceiling_until + (turn_until - ceiling_until) * ROLL_EASE_SHARE, lerpf(room_roll, ceiling_roll, ROLL_EASE_LEFT), 1.0],
		[turn_until, room_roll, 1.0],
		[window_until, 0.0, 0.0],
		[handoff_at, 0.0, 0.0],
	])


## The WakeCamera's pose at `t` seconds, in the house's frame.
func local_pose_at(t: float) -> Transform3D:
	var eye: Vector3 = _eye_curve.sample(t)
	var look: Vector3 = look_along(_progress_curve.sample(t).x)
	var basis: Basis = Basis.looking_at(look, Vector3.UP) * Basis(Vector3.BACK, deg_to_rad(_roll_curve.sample(t).x))
	return Transform3D(basis, eye + Vector3.UP * breath_offset(t))


## The look `degrees` along its path (see `_build_look_path`).
func look_along(degrees: float) -> Vector3:
	var count: int = _path_angles.size()
	if degrees <= 0.0:
		return _path_points[0]
	if degrees >= _path_angles[count - 1]:
		return _path_points[count - 1]

	var high: int = _path_angles.bsearch(degrees)
	var low: int = high - 1
	var span: float = maxf(_path_angles[high] - _path_angles[low], 0.000001)
	return _path_points[low].slerp(_path_points[high], (degrees - _path_angles[low]) / span)


## A smooth path through some directions (a Catmull-Rom spline through them as points, every point brought back to the unit sphere),
## sampled finely with the angle turned along it so far; `_key_angles` holds that angle at each of the directions.
func _build_look_path(directions: Array[Vector3]) -> void:
	_path_points = PackedVector3Array()
	_path_angles = PackedFloat32Array()
	_key_angles = PackedFloat32Array()
	var turned: float = 0.0
	var last: int = directions.size() - 1
	for i: int in last:
		var p0: Vector3 = directions[maxi(i - 1, 0)]
		var p1: Vector3 = directions[i]
		var p2: Vector3 = directions[i + 1]
		var p3: Vector3 = directions[mini(i + 2, last)]
		for k: int in LOOK_PATH_STEPS:
			var u: float = float(k) / LOOK_PATH_STEPS
			var point: Vector3 = p1 if k == 0 else (0.5 * (2.0 * p1 + (p2 - p0) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u + (3.0 * p1 - p0 - 3.0 * p2 + p3) * u * u * u)).normalized()
			if not _path_points.is_empty():
				turned += rad_to_deg(_path_points[_path_points.size() - 1].angle_to(point))
			if k == 0:
				_key_angles.append(turned)
			_path_points.append(point)
			_path_angles.append(turned)
	turned += rad_to_deg(_path_points[_path_points.size() - 1].angle_to(directions[last]))
	_path_points.append(directions[last])
	_path_angles.append(turned)
	_key_angles.append(turned)


## How far a camera's view (`basis`, its -Z the view) is rolled from level, in degrees, signed: the roll that brings
## `Basis.looking_at(view, Vector3.UP)` to it.
static func signed_roll(basis: Basis) -> float:
	var level: Basis = Basis.looking_at(-basis.z.normalized(), Vector3.UP)
	var turn: Basis = level.inverse() * basis.orthonormalized()
	return rad_to_deg(atan2(turn.x.y, turn.x.x))


## The WakeCamera's pose at `t` seconds (world).
func pose_at(t: float) -> Transform3D:
	return house.global_transform * local_pose_at(t)


## How far a camera's picture is turned about its view against the room's verticals, in degrees (0 level). Steeper than about 60 degrees
## up or down there is no roll to speak of (looking straight up or down, none at all).
static func roll_degrees(basis: Basis) -> float:
	var forward: Vector3 = -basis.z.normalized()
	var level_up: Vector3 = Vector3.UP - forward * forward.dot(Vector3.UP)
	if level_up.length() < 0.001:
		return 0.0
	return rad_to_deg(basis.y.normalized().angle_to(level_up.normalized()))


## Her breath (metres up): a slow rise and fall while she lies there, gone by the time she is up.
func breath_offset(t: float) -> float:
	var weight: float = 1.0 - smoothstep(window_until, handoff_at - 0.5, t)
	return breath_amplitude * sin(TAU * breath_rate * t) * weight


## The black's alpha at `t` seconds: all black until `black_seconds`, then the lids over `eyes_open_seconds`.
func lid_alpha_at(t: float) -> float:
	return lid_alpha(t - black_seconds, eyes_open_seconds)


## The finale's heavy lids (`LIDS`), stretched or squeezed to `seconds`: the black's alpha `since_open` seconds after they begin to open.
static func lid_alpha(since_open: float, seconds: float) -> float:
	if since_open <= 0.0:
		return 1.0
	if since_open >= seconds:
		return 0.0

	var u: float = since_open / seconds * LIDS_SECONDS
	var from: float = 1.0
	var start: float = 0.0
	for step: Array in LIDS:
		var length: float = float(step[0])
		if u < start + length:
			var k: float = (u - start) / length
			if bool(step[2]):
				k = sin(k * PI * 0.5)
			return lerpf(from, float(step[1]), k)
		from = float(step[1])
		start += length
	return 0.0


func _apply_lying() -> void:
	wake_camera.global_transform = pose_at(clock)
	_show_black(lid_alpha_at(clock))
	if not _eyes_open_sent and clock >= black_seconds + eyes_open_seconds:
		_eyes_open_sent = true
		eyes_opened.emit()


# ============================================================
# THE CLOCK
# ============================================================

func _process(delta: float) -> void:
	if not is_running():
		return

	if _player == null or not is_instance_valid(_player) or not _player.is_inside_tree():
		_release(true)
		return

	match phase:
		Phase.LYING:
			if not paused:
				# A long frame (a scene still settling in) does not skip the shot ahead.
				clock += minf(delta, MAX_STEP) * time_scale
			if clock >= handoff_at:
				clock = handoff_at
				_apply_lying()
				_prepare_handoff()
			else:
				_apply_lying()
		Phase.HANDING_OVER:
			# The player's own step has placed its camera (a physics step since `_prepare_handoff`): the picture is theirs from this frame.
			if Engine.get_physics_frames() > _handoff_physics_frame:
				_complete_handoff()
		Phase.SEATED:
			_process_seated(delta)


func _physics_process(delta: float) -> void:
	match phase:
		Phase.HANDING_OVER, Phase.SEATED:
			_set_eye(_seated_eye)
		Phase.STANDING:
			_process_standing(delta)


# ============================================================
# THE HAND-OVER
# ============================================================

## At the end of the shot: the player's own view is set to the seated one (the movement controller's look, and its eye moved there by the
## gesture offset, as the camp seat does), still under the WakeCamera's picture; the next physics step places the player's camera there.
func _prepare_handoff() -> void:
	phase = Phase.HANDING_OVER
	_player.set_cutscene_frozen(false)
	_player.set("movement_held", true)
	# For the frame or two before the switch, nothing the player presses does anything yet (no look: the picture is still the WakeCamera's; no
	# inventory, map or torch), as a screen of the game's own would hold them (`view_locked` would still let the inventory open).
	_player.set_modal_ui_open(true)
	_movement.still_view_motion_now()
	_movement.gesture_direct = true
	_movement.gesture_pitch_degrees = 0.0
	_movement.gesture_roll_degrees = 0.0
	_seated_eye = seated_eye()
	var look: Vector3 = _player.global_basis.inverse() * -(house.get_node(^"Markers/BedEdgeSit") as Node3D).global_basis.z
	seat_yaw = rad_to_deg(atan2(look.x, -look.z))
	seat_pitch = rad_to_deg(atan2(-look.y, Vector2(look.x, look.z).length()))
	_movement.look_yaw = seat_yaw
	_movement.look_pitch = seat_pitch
	_set_eye(_seated_eye)
	_handoff_physics_frame = Engine.get_physics_frames()


func _complete_handoff() -> void:
	_camera.make_current()
	if not input_held:
		_player.set_modal_ui_open(_was_modal)
	_movement.set_look_limits(seat_yaw, look_range_degrees, look_up_degrees, look_down_degrees)
	# The body's own small motion comes back slowly from nothing (the movement controller's fade), never as a jolt.
	_movement.view_motion_still = _was_motion_still
	_show_black(0.0)
	phase = Phase.SEATED
	seated_seconds = 0.0
	_held_at_handoff.clear()
	for action: StringName in MOVE_ACTIONS:
		if Input.is_action_pressed(action):
			_held_at_handoff.append(action)
	handed_over.emit()


## The eye at `eye` (world) through the movement controller's gesture offset (in the head's frame, which turns with the look; the look of this
## very step is read, so the eye stays where it is however the head turns).
func _set_eye(eye: Vector3) -> void:
	var head: Node3D = _movement.head
	var origin: Vector3 = _player.global_transform * head.position
	var turn: Basis = _player.global_basis * Basis(Vector3.UP, -deg_to_rad(_movement.look_yaw))
	_movement.gesture_offset = turn.inverse() * (eye - origin)


# ============================================================
# SEATED, AND STANDING
# ============================================================

func _process_seated(delta: float) -> void:
	seated_seconds += delta
	if input_held:
		for action: StringName in MOVE_ACTIONS:
			if Input.is_action_pressed(action) and not _held_at_handoff.has(action):
				_held_at_handoff.append(action)
		return

	var wants_up: bool = false
	for action: StringName in MOVE_ACTIONS:
		var down: bool = Input.is_action_pressed(action)
		if not down:
			_held_at_handoff.erase(action)
		elif not _held_at_handoff.has(action) or Input.is_action_just_pressed(action):
			wants_up = true
	# Not in the first moments of her own view (a key pressed then and still down counts once they are over), nor while the keys are the
	# inventory's, an item's or the map's.
	if wants_up and seated_seconds >= input_grace_seconds and not _player_busy():
		_begin_standing()


## The inventory, an item held up or the map in her hands: the keys are theirs.
func _player_busy() -> bool:
	if bool(_player.call("is_inventory_open")) or bool(_player.call("is_map_holding_player")):
		return true

	var inspect: PlayerInspectController = _player.get("inspect_controller") as PlayerInspectController
	return inspect != null and inspect.is_open()


## The camp seat's standing curve (`CampWaiting.stand_up`, the same keys): a weight shift forward, the rise, up a touch past and settled, in
## the frame from where she sits to where she stands (`d` down and `zt` back from the standing eye); the head dips a little as she pushes up
## (added to her own look: the mouse is hers, its limits let go).
func _begin_standing() -> void:
	var origin: Vector3 = _player.global_transform * _movement.head.position
	var to_seat: Vector3 = _seated_eye - origin
	var flat: Vector3 = Vector3(to_seat.x, 0.0, to_seat.z)
	_stand_forward = -flat.normalized() if flat.length() > 0.01 else -(house.get_node(^"Markers/BedEdgeSit") as Node3D).global_basis.z.slide(Vector3.UP).normalized()
	_stand_right = _stand_forward.cross(Vector3.UP)
	var d: float = -to_seat.y
	var zt: float = -flat.length()
	var m: float = motion_amount
	_stand_eye_curve = GestureCurve.make([
		[0.0, Vector3(0.0, -d, zt), 0.0],
		[0.35, Vector3(0.0, -d + 0.005, zt + 0.01), 0.0],
		[0.85, Vector3(0.006 * m, -d + 0.05, zt + 0.15)],
		[1.45, Vector3(0.0, -d * 0.5, zt * 0.28)],
		[2.05, Vector3(-0.008 * m, -0.04, -0.03)],
		[2.5, Vector3(0.0, 0.012 * m, 0.0)],
		[STAND_SECONDS, Vector3(0.0, 0.0, 0.0), 0.0],
	])
	_stand_view_curve = GestureCurve.make([
		[0.0, Vector3(0.0, 0.0, 0.0), 0.0],
		[0.55, Vector3(0.0, -5.0 * m, 0.4 * m)],
		[1.3, Vector3(0.0, -6.0 * m, -0.3 * m)],
		[2.05, Vector3(0.0, -2.0 * m, 0.2 * m)],
		[STAND_SECONDS, Vector3(0.0, 0.0, 0.0), 0.0],
	])
	_movement.clear_look_limits()
	stand_clock = 0.0
	phase = Phase.STANDING
	standing_up.emit()


func _process_standing(delta: float) -> void:
	stand_clock += delta
	var offset: Vector3 = _stand_eye_curve.sample(stand_clock)
	var view: Vector3 = _stand_view_curve.sample(stand_clock)
	var origin: Vector3 = _player.global_transform * _movement.head.position
	_set_eye(origin + _stand_right * offset.x + Vector3.UP * offset.y + _stand_forward * offset.z)
	_movement.gesture_pitch_degrees = view.y
	_movement.gesture_roll_degrees = view.z
	if stand_clock >= STAND_SECONDS:
		_release(false)


# ============================================================
# GIVING THE PLAYER BACK
# ============================================================

## Everything it changed on the player is put back: unfrozen (if it froze them), the feet, the saving, the view's still, the gestures, the look
## limits, their own camera; the black goes.
func _release(was_interrupted: bool) -> void:
	phase = Phase.DONE
	if _player != null and is_instance_valid(_player):
		if _player.cutscene_frozen and not _was_frozen:
			_player.set_cutscene_frozen(false)
		_player.set("movement_held", _was_movement_held)
		if _player.modal_ui_open != _was_modal:
			_player.set_modal_ui_open(_was_modal)
		_player.set_manual_save_blocked(_was_save_blocked)
		if was_interrupted and _torch_was_on:
			_switch_flashlight(true)
	if _movement != null and is_instance_valid(_movement):
		_movement.gesture_direct = false
		_movement.gesture_offset = Vector3.ZERO
		_movement.gesture_pitch_degrees = 0.0
		_movement.gesture_roll_degrees = 0.0
		_movement.clear_look_limits()
		_movement.view_motion_still = _was_motion_still
	if _camera != null and is_instance_valid(_camera) and _camera.is_inside_tree() and not _camera.current:
		_camera.make_current()
	_show_black(0.0)
	if was_interrupted:
		interrupted.emit()
	else:
		finished.emit()


# ============================================================
# THE CAMERA AND THE LIDS
# ============================================================

func _make_wake_camera() -> void:
	wake_camera = Camera3D.new()
	wake_camera.name = "WakeCamera"
	add_child(wake_camera)


## The WakeCamera sees as the player's camera does (its field of view at rest, its planes, layers, exposure and focus settings), so that the
## picture does not change when one hands over to the other.
func _match_player_camera() -> void:
	wake_camera.fov = _movement.scripted_fov if _movement.scripted_fov > 0.0 else PlayerMovementController.BASE_FOV
	wake_camera.near = _camera.near
	wake_camera.far = _camera.far
	wake_camera.cull_mask = _camera.cull_mask
	wake_camera.attributes = _camera.attributes
	wake_camera.environment = _camera.environment
	wake_camera.compositor = _camera.compositor
	wake_camera.h_offset = _camera.h_offset
	wake_camera.v_offset = _camera.v_offset
	wake_camera.keep_aspect = _camera.keep_aspect
	wake_camera.projection = _camera.projection


func _make_lids() -> void:
	_lids = CanvasLayer.new()
	_lids.name = "Lids"
	_lids.layer = LIDS_LAYER
	add_child(_lids)
	_black = ColorRect.new()
	_black.name = "Black"
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lids.add_child(_black)
	_show_black(0.0)


func _show_black(alpha: float) -> void:
	if _black == null:
		return

	_black.color.a = clampf(alpha, 0.0, 1.0)
	_black.visible = alpha > 0.0


## A morning: the torch she may have had on in the dream is off (she can switch it on again once she is up; stopped before the end, it is
## given back as it was).
func _switch_flashlight_off() -> void:
	var torch: Node = _player.get("flashlight_controller") as Node
	_torch_was_on = torch != null and bool(torch.get("flashlight_on"))
	if _torch_was_on:
		_switch_flashlight(false)


func _switch_flashlight(on: bool) -> void:
	var torch: Node = _player.get("flashlight_controller") as Node
	if torch != null and torch.has_method("restore_save_state"):
		torch.call("restore_save_state", {"is_on": on})
