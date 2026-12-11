extends Node
class_name CampWaiting

## Sitting down to wait for Sophia (built by `FigClearingProps`), and the one small thing in the camp that is not as it was left.
##
## **Sitting.** From her arrival in the camp (Sophia's photograph read or not; only the cup below waits for `puzzles/fig_departure_done`) until the tower's cinematic has been played, the log south of the fire (`Seat2`) offers "Sit", once in each evening of the camp
## (the first clearing and the altered one, each saved apart: `FigClearingProps.done_key`): until the wait has been had (in the first clearing her line said; at the altered camp the one behind the tent found in the beam during that sitting), it is offered again. She sits ON the log with
## the fire in front of her, whichever side she came from, and how she gets there depends on where she stands (read from the real geometry, see `plan_route`):
##   - **From the fire's side of the log** (`FRONT`): she walks up to the log, looks down at it, turns round with her back to it, takes her time, and lowers herself onto it. About 4.7 s from the moment she is at the log.
##   - **From behind the log** (`STEP_OVER`): she slows, looks down at the log, shifts her weight, lifts a leg over it, transfers her weight, brings the other leg across (the body really goes over the log: its collision is
##     off for those few steps and the footstep sounds are the game's own), straightens and sits as above. About 6.1 s.
##   - **Beyond the log's ends** (`AROUND`): she walks round the end of the log (no stepping over what can be walked round) and then sits as from the front.
## The animation is a choreography of keyframed curves (`GestureCurve`): the body's walk (only in the step-over), the eyes' offset from the body (height, lean, sway), and the view's yaw, pitch and roll, each with its
## own timing, anticipation, pauses and settling, driven through the movement controller's gesture channels (nothing is a tween of the camera from A to B). Every time and amplitude is an export (`animation_speed`,
## `motion_amount`, `approach_speed`) or a key in `_build_sit_curves` / `stand_up`. The mouse is the player's again the moment she has sat.
## Cancelling: any key that would move her (or E) before she has committed (before the turn is done from the front, before the first leg lifts from behind) puts her back on her feet, easing out of the pose, where she is.
## After that the movement is finished and E (or a movement key) then stands her up: about 2.8 s, a weight shift forward, a rise, a small head adjustment, her own view untouched. Repeated presses do nothing.
##
## **The cup.** Beside Sophia's thermos on Table B stands a second enamel cup (`FigClearingProps.cup`). Once the evening has gone on (she has waited, or has been in the camp for `linger_seconds`), and at a moment when neither the
## cup's place on the table nor the place by Sophia's empty log (`FigClearingProps.cup_seat_position`) is in front of the player's eyes, the cup is on the ground by the empty log (upright, as if put down), and it stays there:
## saved (`puzzles/fig_camp_cup_moved`), once, never undone, never seen to move. If there is no such moment the change waits. It never touches the finale (`FigClearingProps.clear_log_table` takes it with the table).

signal sat_down
signal stood_up
signal cup_moved
signal audio_event(event: StringName)

enum Phase {
	NONE,
	## Walking to the log (and round it if need be).
	APPROACH,
	## The sitting choreography is playing.
	SITTING,
	## Seated, the view hers.
	SEATED,
	## The standing choreography is playing.
	STANDING,
	## Easing out of a pose she did not finish (a cancel before the sit was committed).
	EASING_OUT,
}

enum Route {
	FRONT,
	STEP_OVER,
	AROUND,
}

const STATE_SECTION: StringName = &"puzzles"
const KEY_DEPARTURE_DONE: StringName = &"fig_departure_done"
const KEY_TOWER_DONE: StringName = &"fig_tower_cinematic_done"
const KEY_WAITED: StringName = &"fig_camp_waited"
const KEY_CUP_MOVED: StringName = &"fig_camp_cup_moved"
const PROMPT_SIT: String = "PROMPT_CAMP_SIT"
const LINE_WAITING: String = "CAPTION_JULIANA_WAITING"
## The seat is the fire ring's second log; the empty one is the third.
const SEAT_INDEX: int = 1
## Where she stands when she sits: this far from the log's middle on the fire's side (her back to it, the log is 0.16 m thick and she is 0.25 m wide), where her eyes are over it (metres from the log's middle, toward
## the fire) and how high they are over the ground when she is seated (metres).
const FRONT_STAND: float = 0.5
const EYE_FORWARD: float = 0.05
const EYE_HEIGHT: float = 0.98
## Where she stands to start stepping over (behind the log, metres from its middle) and the width beyond the log's ends from which she walks round it instead.
const BEHIND_STAND: float = 0.62
const END_MARGIN: float = 0.3

@export_category("Animation")
## 1 is the authored timing; below 1 slower, above faster (everything scales together).
@export_range(0.5, 2.0, 0.05) var animation_speed: float = 1.0
## How far she dips and sways as she settles, as a multiple of the authored amounts (0 is none, 1 authored).
@export_range(0.0, 2.0, 0.05) var motion_amount: float = 1.0
## The speed of the walk that brings her to the log (a share of her walking pace) and of the last steps behind it.
@export_range(0.3, 1.2, 0.05) var approach_speed: float = 0.8
@export_range(0.3, 1.0, 0.05) var step_approach_speed: float = 0.6

@export_category("Sitting")
## How far either way of the fire she can look, and how far up and down (degrees; the movement controller's pitch is positive downward).
@export var look_range_degrees: float = 75.0
@export var look_up_degrees: float = 30.0
@export var look_down_degrees: float = 38.0
## The seconds seated at which Juliana speaks, and at which the wait counts as done (saved).
@export var line_seconds: float = 18.0
@export var done_seconds: float = 22.0
## Keys that stand her up (or cancel the approach) are ignored this long after she has begun and after she has sat.
@export var input_grace_seconds: float = 0.45

@export_category("The cup")
## Seconds in the camp (normal time) after which the cup may change by itself, without a wait.
@export var linger_seconds: float = 100.0
## How near to the edge of the picture a place may be and still count as seen (degrees).
@export var seen_margin_degrees: float = 12.0

var sequence: FigClearingSequence = null
var props: FigClearingProps = null
var dread: CampDread = null
var sit_interactable: CampInteractable = null
var phase: Phase = Phase.NONE
## True from the moment she is seated until she has stood up (`phase` says exactly where she is).
var seated: bool = false
var seated_seconds: float = 0.0
## The route the last sit took (for the tests and the tuning).
var route: Route = Route.FRONT
## 0 standing, 1 seated (the share of the way down).
var sit_amount: float = 0.0

var _player: Node3D = null
var _movement: Object = null
var _face_yaw: float = 0.0
var _forward: Vector3 = Vector3.FORWARD
var _right: Vector3 = Vector3.RIGHT
var _seat_flat: Vector3 = Vector3.ZERO
var _body_y: float = 0.0
var _drop: float = 0.6
var _eye_z: float = -0.45
var _line_said: bool = false
var _was_save_blocked: bool = false
var _cup_clock: float = 0.0
var _waited: bool = false
var _view_held: bool = false
var _scripted_flash_prev: bool = false
var _scripted_flash_held: bool = false
var _ignore_until_msec: int = 0

# The running choreography.
var _clock: float = 0.0
var _body_curve: GestureCurve = null
var _eye_curve: GestureCurve = null
var _view_curve: GestureCurve = null
var _commit_time: float = 0.0
var _committed: bool = false
## The approach was given up because she pressed a key (not because it was blocked: then another way is tried).
var _walk_cancelled: bool = false
var _total: float = 0.0
var _collision_off_from: float = -1.0
var _collision_off_to: float = -1.0
var _collision_disabled: Array[CollisionShape3D] = []
var _step_sounds: Array[float] = []
var _steps_done: int = 0
# Easing out of an unfinished pose.
var _ease_from_offset: Vector3 = Vector3.ZERO
var _ease_from_roll: float = 0.0
var _ease_from_pitch: float = 0.0
var _ease_clock: float = 0.0


func _ready() -> void:
	_setup.call_deferred()


func _exit_tree() -> void:
	if phase != Phase.NONE:
		_release(true)


func _setup() -> void:
	if props == null:
		props = get_parent() as FigClearingProps
	if sequence == null and props != null:
		sequence = props.get_parent() as FigClearingSequence
	if props == null or sequence == null:
		return

	dread = sequence.get_node_or_null("CampDread") as CampDread
	_waited = bool(SaveManager.get_state_value(STATE_SECTION, KEY_WAITED, false))
	if props.seats.size() > SEAT_INDEX:
		var seat: Node3D = props.seats[SEAT_INDEX]
		sit_interactable = CampInteractable.new()
		sit_interactable.name = "Sit"
		sit_interactable.prompt_text = PROMPT_SIT
		sit_interactable.icon_kind = &"hand"
		sit_interactable.area_size = Vector3(FigClearingProps.seat_length(SEAT_INDEX) + 0.3, 0.7, 0.8)
		sit_interactable.area_offset = Vector3(0.0, 0.3, 0.0)
		sit_interactable.condition = _can_sit
		seat.add_child(sit_interactable)
		sit_interactable.used.connect(_sit)


## The evening's story is open: Sophia has gone (her photograph was put away), the tower has not been played and the finale has not begun. (What the cup waits for.)
func _story_open() -> bool:
	if not bool(SaveManager.get_state_value(STATE_SECTION, KEY_DEPARTURE_DONE, false)):
		return false

	return _sit_open()


## The log can be sat on: from her arrival in the camp (Sophia's photograph read or not) until the tower has been played or the finale begins.
func _sit_open() -> bool:
	if bool(SaveManager.get_state_value(STATE_SECTION, KEY_TOWER_DONE, false)):
		return false

	return sequence != null and is_instance_valid(sequence) and sequence.stage == FigClearingSequence.Stage.EXPLORING


func _can_sit() -> bool:
	if phase != Phase.NONE or not _sit_open() or is_sit_done():
		return false

	var target: Node3D = _get_player()
	if target == null:
		return false

	for flag: String in ["view_locked", "cutscene_frozen", "dialogue_frozen", "modal_ui_open", "movement_held"]:
		if bool(target.get(flag)):
			return false

	return true


## The wait on the log has been had in this evening of the camp (see `FigClearingProps.done_key`): the log offers nothing more until the next evening.
func is_sit_done() -> bool:
	return props != null and props.is_done_now(&"sat")


## What makes a sit THE wait of its evening (saved when she stands up after it; a shorter one leaves the log offered): in the first clearing, Juliana's line ("Five minutes...") has been said;
## at the altered camp, the one behind the tent has been found in the beam during this sitting (`ClearingWatcher.seen_this_sit`: until then it comes again each time she sits; its saved record
## `fig_camp_watcher_seen`, from any earlier sitting or build, does not count).
func _sit_complete() -> bool:
	if props == null:
		return false

	match props.camp_visit():
		FigClearingProps.VISIT_A:
			return _line_said
		FigClearingProps.VISIT_B:
			var watcher: ClearingWatcher = props.get_node_or_null("ClearingWatcher") as ClearingWatcher
			return watcher != null and watcher.seen_this_sit
	return false


func _get_player() -> Node3D:
	if _player != null and is_instance_valid(_player):
		return _player

	if not is_inside_tree():
		return null

	return get_tree().get_first_node_in_group(&"player") as Node3D


# ============================================================
# GEOMETRY AND THE ROUTE
# ============================================================

func _seat_world() -> Vector3:
	return sequence.to_global(FigClearingProps.seat_top(SEAT_INDEX, 0.0))


## The frame of the sit, flat: from the log's middle toward the fire, to the right of that, and the way she faces when she looks at the fire.
func _read_geometry() -> void:
	_seat_flat = _seat_world()
	# Flat for the distances, but at the ground's own height: the clearing is far under world y 0, and a look target at 0 was a look at the sky.
	_seat_flat.y = props.seats[SEAT_INDEX].global_position.y
	var fire: Vector3 = sequence.fire.global_position
	var flat: Vector3 = Vector3(fire.x - _seat_flat.x, 0.0, fire.z - _seat_flat.z)
	_forward = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	_right = _forward.cross(Vector3.UP)
	_face_yaw = rad_to_deg(atan2(_forward.x, -_forward.z))


## Where the player is relative to the log: `depth` (metres toward the fire from the log's middle; negative behind it) and `along` (metres along the log, to the right of the fire's direction), and the route that follows.
func plan_route(world_position: Vector3) -> Dictionary:
	_read_geometry()
	var rel: Vector3 = Vector3(world_position.x - _seat_flat.x, 0.0, world_position.z - _seat_flat.z)
	var depth: float = rel.dot(_forward)
	var along: float = rel.dot(_right)
	var half: float = FigClearingProps.seat_length(SEAT_INDEX) * 0.5
	var chosen: Route = Route.FRONT
	if depth < 0.0:
		chosen = Route.STEP_OVER if absf(along) <= half + END_MARGIN else Route.AROUND
	return {"route": chosen, "depth": depth, "along": along, "half": half}


func _point(depth: float, along: float) -> Vector3:
	return _seat_flat + _forward * depth + _right * along


# ============================================================
# SITTING: THE APPROACH
# ============================================================

func _sit(player: Node) -> void:
	var body: Node3D = player as Node3D
	if body == null or not _can_sit():
		return

	_player = body
	_movement = body.get("movement_controller") as Object
	if _movement == null:
		return

	phase = Phase.APPROACH
	_ignore_until_msec = Time.get_ticks_msec() + int(input_grace_seconds * 1000.0)
	_body_y = body.global_position.y
	_walk_cancelled = false
	# The way to the log (`plan_approach`): the first one that is clear. Should she still be stopped on it (stuck against something), the next one is tried from where she stands then, so that E at
	# the log always ends in the sit unless she cancels it herself (a key) or the story moves on.
	var ok: bool = false
	var tried: Array = []
	while tried.size() < 4:
		var plan: Dictionary = plan_approach(body.global_position, tried)
		if plan.is_empty():
			break
		tried.append(plan["key"])
		route = plan["route"] as Route
		ok = true
		var points: Array = plan["points"]
		for i: int in points.size():
			ok = await _walk_to(points[i] as Vector3, (plan["looks"] as Array)[i] as Vector3, float((plan["speeds"] as Array)[i]))
			if not ok:
				break
		if ok or _walk_cancelled or phase != Phase.APPROACH or not is_inside_tree() or not _sit_open():
			break

	if not ok or phase != Phase.APPROACH or not is_inside_tree() or not _sit_open():
		if phase == Phase.APPROACH:
			phase = Phase.NONE
		return

	_begin_sitting(route)


## The way to the log from `from` ({} once every kind of way in `skip` has been tried): {"key" (&"front" or &"step"), "route", "points" (the walk's stops, the last one where the sit begins), "looks",
## "speeds"}. Both ends of the sit are looked for a way to, round whatever stands in between (`FigClearingProps.find_way`: her body's width at knee height against the camp's real collision):
## to her place in front of the log (FRONT, or AROUND from behind it) and to her place behind it (STEP_OVER). The geometry's own route (`plan_route`) is taken when it can be walked; from behind beyond
## an end she walks round only when that is no more than a short way longer than round the end of the log itself (in the first clearing the other two logs of the ring nearly meet this one's ends:
## the way round is all round the ring there, so she steps over the log from behind instead). When there is no clear way at all, the geometry's own is given (as before).
func plan_approach(from: Vector3, skip: Array = []) -> Dictionary:
	var geometry: Dictionary = plan_route(from)
	var preferred: Route = geometry["route"] as Route
	var along: float = float(geometry["along"])
	var half: float = float(geometry["half"])
	var start: Vector3 = _flat(from)
	var front: Vector3 = _flat(_point(FRONT_STAND, 0.0))
	var behind: Vector3 = _flat(_point(-BEHIND_STAND, clampf(along, -0.25, 0.25)))
	var exclude: Array[RID] = []
	if _player is CollisionObject3D:
		exclude.append((_player as CollisionObject3D).get_rid())
	var look_log: Vector3 = _seat_flat + Vector3.UP * 0.6
	# (Stepping over, she faces the way she is about to go: over the log, toward the fire, looking down at the log in front of her.)
	var look_over: Vector3 = _seat_flat + _forward * 1.6 + Vector3.UP * 0.25
	var to_front: Array[Vector3] = []
	if not skip.has(&"front"):
		to_front = props.find_way(start, front, exclude)
	var to_behind: Array[Vector3] = []
	if not skip.has(&"step"):
		to_behind = props.find_way(start, behind, exclude)
	var front_way: Dictionary = _approach(&"front", Route.AROUND if preferred == Route.AROUND else Route.FRONT, to_front, look_log)
	var step_way: Dictionary = _approach(&"step", Route.STEP_OVER, to_behind, look_over)
	if preferred == Route.AROUND and not to_front.is_empty() and not to_behind.is_empty():
		# Round the end of the log itself: past the end behind it, in front of the end, to her place.
		var side: float = 1.0 if along >= 0.0 else -1.0
		var round_end: Array[Vector3] = [_flat(_point(-0.1, side * (half + 0.75))), _flat(_point(0.75, side * (half + 0.75))), front]
		if FigClearingProps.way_length(start, to_front) > FigClearingProps.way_length(start, round_end) + 1.0:
			return step_way
	var order: Array[Dictionary] = [front_way, step_way]
	if preferred == Route.STEP_OVER:
		order = [step_way, front_way]
	for way: Dictionary in order:
		if not (way["points"] as Array).is_empty():
			return way

	# No clear way: the geometry's own, straight (it may still get there: the check is a little wider than her).
	var straight_behind: Array[Vector3] = [behind]
	var straight_front: Array[Vector3] = [front]
	if preferred == Route.STEP_OVER and not skip.has(&"step"):
		return _approach(&"step", Route.STEP_OVER, straight_behind, look_over)
	if not skip.has(&"front"):
		return _approach(&"front", preferred if preferred != Route.STEP_OVER else Route.FRONT, straight_front, look_log)
	if not skip.has(&"step"):
		return _approach(&"step", Route.STEP_OVER, straight_behind, look_over)
	return {}


## A way to one end of the sit: the stops, what she looks at on the way to each (the next stop; at the last, `look`) and how fast (the last stretch a little slower).
func _approach(key: StringName, chosen: Route, points: Array[Vector3], look: Vector3) -> Dictionary:
	var looks: Array = []
	var speeds: Array = []
	for i: int in points.size():
		var last: bool = i == points.size() - 1
		looks.append(look if last else points[i + 1])
		speeds.append(step_approach_speed if last and (chosen == Route.STEP_OVER or points.size() > 1) else approach_speed)
	return {"key": key, "route": chosen, "points": points, "looks": looks, "speeds": speeds}


## A point of a way at the height her body walks at.
func _flat(point: Vector3) -> Vector3:
	return Vector3(point.x, _body_y, point.z)


## One guided walk, polled; false when it was cancelled (a key pressed: `_walk_cancelled`), blocked, or the story moved on. A walk that cannot begin because she is off the ground for a moment
## (a step down, a bump of the forest floor) is tried again for a moment instead of being given up.
func _walk_to(point: Vector3, look: Vector3, speed_scale: float) -> bool:
	var gap: float = Vector2(point.x - _player.global_position.x, point.z - _player.global_position.z).length()
	if gap <= 0.12:
		return true

	if not _movement.has_method("begin_guided_walk"):
		return false

	var started: bool = false
	for _try: int in 30:
		started = bool(_movement.call("begin_guided_walk", point, look, PlayerMovementController.WALK_SPEED * speed_scale, gap / (0.6 * speed_scale) + 3.0))
		if started or not is_inside_tree() or phase != Phase.APPROACH:
			break
		await get_tree().physics_frame
	if not started:
		return false

	var waited: float = 0.0
	while bool(_movement.call("is_guided_walking")) and waited < 12.0 and is_inside_tree():
		await get_tree().process_frame
		waited += get_process_delta_time()
		if phase != Phase.APPROACH or not _sit_open():
			_movement.call("cancel_guided_walk")
			return false
		if Time.get_ticks_msec() > _ignore_until_msec and _wants_to_cancel():
			_walk_cancelled = true
			_movement.call("cancel_guided_walk")
			return false

	return _player != null and Vector2(point.x - _player.global_position.x, point.z - _player.global_position.z).length() < 0.4


# ============================================================
# SITTING: THE CHOREOGRAPHY
# ============================================================

func _begin_sitting(chosen: Route) -> void:
	var body: Node3D = _get_player()
	if body == null:
		phase = Phase.NONE
		return

	_read_geometry()
	var camera: Camera3D = _movement.get("camera") as Camera3D
	_body_y = body.global_position.y
	var ground: float = props.seats[SEAT_INDEX].global_position.y
	var rest_eye: float = camera.global_position.y - float((_movement.get("gesture_offset") as Vector3).y) * absf(body.global_basis.get_scale().y)
	_drop = maxf(rest_eye - (ground + EYE_HEIGHT), 0.3)
	_eye_z = -(FRONT_STAND - EYE_FORWARD)
	_was_save_blocked = bool(body.get("manual_save_blocked"))
	body.call("set_manual_save_blocked", true)
	body.set("movement_held", true)
	body.call("set_view_locked", true)
	_view_held = true
	# A held view puts the flashlight out; here it stays as it is (the beam follows her eyes down to the log and round to the fire).
	_scripted_flash_prev = bool(body.get("scripted_flashlight"))
	body.set("scripted_flashlight", true)
	_scripted_flash_held = true
	_movement.set("gesture_direct", true)
	_ignore_until_msec = Time.get_ticks_msec() + int(input_grace_seconds * 1000.0)
	_build_sit_curves(chosen)
	_clock = 0.0
	_committed = false
	_steps_done = 0
	phase = Phase.SITTING
	audio_event.emit(&"sits_down_begins")


## The sitting choreography's keyframes (seconds from the moment she is at the log). Three curves read together: the body along the way (only in the step-over, metres from the log's middle toward the fire), the eyes' offset
## from the body (x to her right, y up, z toward the fire; metres) and the view (yaw round from facing the fire in degrees, pitch down in degrees, roll in degrees).
func _build_sit_curves(chosen: Route) -> void:
	var m: float = motion_amount
	var d: float = _drop
	var zt: float = _eye_z
	var p0: float = float(_movement.get("look_pitch"))
	# Where she ends looking: straight at the middle of the flames from her seated eyes (the fire is along the way she faces, the empty log is in the edge of the picture).
	var fire_node: Node3D = sequence.fire
	var eye_y: float = props.seats[SEAT_INDEX].global_position.y + EYE_HEIGHT
	var to_flames: float = maxf(Vector2(fire_node.global_position.x - _seat_flat.x, fire_node.global_position.z - _seat_flat.z).length() - EYE_FORWARD, 0.5)
	var p_fire: float = clampf(rad_to_deg(atan2(eye_y - (fire_node.global_position.y + 0.45), to_flames)), 6.0, look_down_degrees)
	var body_keys: Array = []
	var eye_keys: Array = []
	var view_keys: Array = []
	var lower_at: float = 0.0
	_collision_off_from = -1.0
	_collision_off_to = -1.0
	_step_sounds = []
	if chosen == Route.STEP_OVER:
		# She stands behind the log facing the way she will go; the walk's own steps stay: nothing here fakes them.
		body_keys = [
			[0.0, Vector3(-BEHIND_STAND, 0.0, 0.0), 0.0], [0.6, Vector3(-0.56, 0.0, 0.0), 0.0], [1.1, Vector3(-0.56, 0.0, 0.0), 0.0],
			[1.55, Vector3(-0.40, 0.0, 0.0)], [2.0, Vector3(-0.18, 0.0, 0.0)], [2.35, Vector3(0.02, 0.0, 0.0)],
			[2.7, Vector3(0.20, 0.0, 0.0)], [3.0, Vector3(0.33, 0.0, 0.0)], [3.35, Vector3(FRONT_STAND, 0.0, 0.0), 0.0],
			[6.2, Vector3(FRONT_STAND, 0.0, 0.0), 0.0],
		]
		eye_keys = [
			[0.0, Vector3(0.0, 0.0, 0.0), 0.0],
			# 1. She slows and looks down at the log.
			[0.6, Vector3(0.0, -0.02 * m, 0.03 * m), 0.0],
			# 2. She shifts her weight onto the trailing foot.
			[1.1, Vector3(0.05 * m, -0.03 * m, 0.02 * m), 0.3],
			# 3. The lead leg goes up and over: the body rises and leans.
			[1.55, Vector3(0.03 * m, 0.05 * m, 0.12 * m)],
			[2.0, Vector3(0.0, 0.0, 0.14 * m)],
			# 4. The lead foot lands on the far side: a dip, and the weight crosses.
			[2.35, Vector3(-0.02 * m, -0.06 * m, 0.12 * m)],
			[2.7, Vector3(0.0, -0.03 * m, 0.08 * m)],
			# 5. The trailing leg comes across, a lift, and the landing.
			[3.0, Vector3(0.0, 0.03 * m, 0.04 * m)],
			[3.35, Vector3(0.0, -0.025 * m, 0.0), 0.3],
			# 6. She straightens.
			[3.8, Vector3(0.0, 0.0, 0.0), 0.0],
		]
		view_keys = [
			[0.0, Vector3(0.0, p0, 0.0), 0.0],
			[0.6, Vector3(0.0, 34.0, 0.0), 0.3],
			[1.1, Vector3(0.0, 36.0, -1.3 * m), 0.3],
			[1.55, Vector3(2.0, 40.0, -0.6 * m)],
			[2.0, Vector3(1.0, 38.0, 0.5 * m)],
			[2.35, Vector3(-1.5, 30.0, 0.8 * m)],
			[2.7, Vector3(0.0, 24.0, 0.2 * m)],
			[3.35, Vector3(-4.0, 16.0, -0.4 * m), 0.4],
			# 7. A glance back at where she will sit, and she turns square to the fire.
			[3.6, Vector3(-11.0, 20.0, -0.5 * m), 0.0],
			[3.95, Vector3(-3.0, 16.0, 0.0), 0.5],
		]
		lower_at = 3.8
		_commit_time = 1.1
		_collision_off_from = 1.05
		_collision_off_to = 3.4
		_step_sounds = [2.35, 3.35]
	else:
		# From the fire's side: a glance down at the log, a moment's hesitation, the turn with her back to it, a small adjustment.
		eye_keys = [
			[0.0, Vector3(0.0, 0.0, 0.0), 0.0],
			[0.8, Vector3(0.012 * m, -0.01 * m, 0.0), 0.3],
			[1.4, Vector3(-0.012 * m, 0.0, -0.005 * m), 0.5],
			[2.0, Vector3(0.01 * m, -0.005 * m, 0.0), 0.5],
			[2.4, Vector3(0.0, 0.0, 0.0), 0.0],
		]
		view_keys = [
			[0.0, Vector3(180.0, p0, 0.0), 0.0],
			[0.45, Vector3(179.0, 22.0, 0.3 * m), 0.3],
			[0.95, Vector3(176.0, 25.0, 0.9 * m), 0.3],
			[1.35, Vector3(130.0, 17.0, 1.0 * m)],
			[1.85, Vector3(40.0, 11.0, -0.7 * m)],
			[2.15, Vector3(4.0, 13.0, -0.3 * m), 0.4],
			[2.4, Vector3(0.0, 15.0, 0.0), 0.0],
		]
		lower_at = 2.4
		_commit_time = 2.15
	# The lowering, the settle and the head lifting toward the fire and the empty log: the same from either side.
	var t0: float = lower_at
	eye_keys.append_array([
		[t0 + 0.35, Vector3(0.005 * m, -d * 0.08, zt * 0.08), 0.5],
		[t0 + 0.7, Vector3(0.012 * m, -d * 0.45, zt * 0.5)],
		[t0 + 1.05, Vector3(-0.008 * m, -d * 0.92, zt * 0.95)],
		# The settle: a touch past, then back.
		[t0 + 1.3, Vector3(-0.004 * m, -d - 0.02 * m, zt * 1.02)],
		[t0 + 1.75, Vector3(0.0, -d + 0.008 * m, zt), 0.5],
		[t0 + 2.3, Vector3(0.0, -d, zt), 0.0],
	])
	view_keys.append_array([
		[t0 + 0.5, Vector3(0.0, 24.0, 0.5 * m), 0.5],
		[t0 + 1.1, Vector3(0.0, 22.0, -0.35 * m), 0.5],
		[t0 + 1.3, Vector3(0.0, 20.0, 0.0), 0.5],
		[t0 + 1.8, Vector3(0.0, p_fire + 3.0, 0.0), 0.6],
		[t0 + 2.3, Vector3(0.0, p_fire, 0.0), 0.0],
	])
	_total = t0 + 2.3
	_body_curve = GestureCurve.make(body_keys) if not body_keys.is_empty() else null
	_eye_curve = GestureCurve.make(eye_keys)
	_view_curve = GestureCurve.make(view_keys)


func _process(delta: float) -> void:
	_poll_cup(delta)
	if phase == Phase.NONE:
		return

	var body: Node3D = _get_player()
	if body == null or not is_instance_valid(body) or _movement == null:
		_release(true)
		return

	match phase:
		Phase.SITTING:
			_process_sitting(delta)
		Phase.SEATED:
			_process_seated(delta, body)
		Phase.STANDING:
			_process_standing(delta)
		Phase.EASING_OUT:
			_process_easing(delta)


func _physics_process(_delta: float) -> void:
	# The body's own walk over the log (only in the step-over): set here, in the physics step, so that it moves with the rest of the body.
	if phase != Phase.SITTING or _body_curve == null:
		return

	var body: Node3D = _get_player()
	if body == null:
		return

	var s: float = _body_curve.sample(_clock).x
	var at: Vector3 = _seat_flat + _forward * s
	body.global_position = Vector3(at.x, _body_y, at.z)
	if body is CharacterBody3D:
		(body as CharacterBody3D).velocity = Vector3.ZERO


func _process_sitting(delta: float) -> void:
	_clock += delta * animation_speed
	if not _committed and _clock >= _commit_time:
		_committed = true
	elif not _committed and Time.get_ticks_msec() > _ignore_until_msec and _wants_to_cancel():
		_begin_easing_out()
		return

	# The log is stepped over with the body's collision off, and only for those steps.
	if _collision_off_from >= 0.0:
		if _clock >= _collision_off_from and _clock < _collision_off_to:
			_set_collision(false)
		elif _clock >= _collision_off_to:
			_set_collision(true)

	while _steps_done < _step_sounds.size() and _clock >= _step_sounds[_steps_done]:
		_steps_done += 1
		_footstep()

	var eye: Vector3 = _eye_curve.sample(_clock)
	var view: Vector3 = _view_curve.sample(_clock)
	_apply_eye(eye)
	_movement.set("look_yaw", _face_yaw + view.x)
	_movement.set("look_pitch", view.y)
	_movement.set("gesture_roll_degrees", view.z)
	_movement.set("gesture_pitch_degrees", 0.0)
	sit_amount = clampf(-eye.y / maxf(_drop, 0.01), 0.0, 1.0)
	if _clock >= _total:
		_finish_sitting()


func _finish_sitting() -> void:
	_set_collision(true)
	var body: Node3D = _get_player()
	if body != null:
		body.call("set_view_locked", false)
		_restore_scripted_flash(body)
	_view_held = false
	phase = Phase.SEATED
	seated = true
	seated_seconds = 0.0
	sit_amount = 1.0
	_line_said = false
	_hold_look(true)
	_ignore_until_msec = Time.get_ticks_msec() + int(input_grace_seconds * 1000.0)
	if dread != null:
		dread.set_waiting(true)
	audio_event.emit(&"sits_down")
	sat_down.emit()


## The eyes' offset in the seat's frame to the movement controller's own (the head's local axes, which follow where she looks).
func _apply_eye(offset: Vector3) -> void:
	var head: Node3D = _movement.get("head") as Node3D
	if head == null:
		return

	var world: Vector3 = _right * offset.x + Vector3.UP * offset.y + _forward * offset.z
	_movement.set("gesture_offset", head.global_basis.inverse() * world)


func _footstep() -> void:
	var body: Node3D = _get_player()
	if body == null:
		return

	var audio: Object = body.get("audio_controller") as Object
	if audio != null and audio.has_method("trigger_footstep"):
		audio.call("trigger_footstep", false, 0.7)


func _set_collision(enabled: bool) -> void:
	var body: Node3D = _get_player()
	if body == null:
		return

	if enabled:
		for shape: CollisionShape3D in _collision_disabled:
			if is_instance_valid(shape):
				shape.disabled = false
		_collision_disabled.clear()
		return

	if not _collision_disabled.is_empty():
		return

	for node: Node in body.find_children("*", "CollisionShape3D", false, false):
		var shape: CollisionShape3D = node as CollisionShape3D
		if shape != null and not shape.disabled:
			shape.disabled = true
			_collision_disabled.append(shape)


# ============================================================
# SEATED, AND STANDING
# ============================================================

func _process_seated(delta: float, body: Node3D) -> void:
	# The story moving on (the finale, the tower) or anything else taking the player stands her up (properly).
	if not _sit_open() or bool(body.get("view_locked")) or bool(body.get("cutscene_frozen")) or bool(body.get("dialogue_frozen")) or bool(body.get("modal_ui_open")):
		stand_up()
		return

	seated_seconds += delta
	if Time.get_ticks_msec() >= _ignore_until_msec and _wants_to_cancel():
		stand_up()
		return

	_pose_seated()
	_keep_time()


## The steady seated pose: the eyes over the log, low, the head free within its limits (held by `_hold_look`).
func _pose_seated() -> void:
	_apply_eye(Vector3(0.0, -_drop, _eye_z))
	_movement.set("gesture_pitch_degrees", 0.0)
	_movement.set("gesture_roll_degrees", 0.0)


## The seated look's limits: held by the movement controller itself, as the mouse moves (`PlayerMovementController.set_look_limits`), about the fixed way the seat
## faces (`_face_yaw`), so that no frame is drawn past them. (Clamped here instead, after the player's own update had already turned the head, every frame
## that had mouse motion was drawn past the limit and the next one pulled back: the view shook against it.)
func _hold_look(held: bool) -> void:
	if _movement == null or not is_instance_valid(_movement) or not _movement.has_method("set_look_limits"):
		return
	if held:
		_movement.call("set_look_limits", _face_yaw, look_range_degrees, look_up_degrees, look_down_degrees)
	else:
		_movement.call("clear_look_limits")


## E, or one of the movement keys, pressed now.
func _wants_to_cancel() -> bool:
	for action: StringName in [&"interact", &"up", &"down", &"left", &"right"]:
		if Input.is_action_just_pressed(action):
			return true

	return false


## She stands up (the standing choreography: a weight shift forward, the rise, a small head adjustment; her own view untouched).
func stand_up() -> void:
	if phase != Phase.SEATED:
		return

	var d: float = _drop
	var zt: float = _eye_z
	var m: float = motion_amount
	_eye_curve = GestureCurve.make([
		[0.0, Vector3(0.0, -d, zt), 0.0],
		[0.35, Vector3(0.0, -d + 0.005, zt + 0.01), 0.0],
		# The weight goes forward over the feet.
		[0.85, Vector3(0.006 * m, -d + 0.05, zt + 0.15)],
		# The rise, the push through the legs.
		[1.45, Vector3(0.0, -d * 0.5, zt * 0.28)],
		[2.05, Vector3(-0.008 * m, -0.04, -0.03)],
		# Up and a touch past, then settled.
		[2.5, Vector3(0.0, 0.012 * m, 0.0)],
		[2.85, Vector3(0.0, 0.0, 0.0), 0.0],
	])
	# The head: down a little as she pushes up, then level (additive to her own look: the mouse is hers).
	_view_curve = GestureCurve.make([
		[0.0, Vector3(0.0, 0.0, 0.0), 0.0],
		[0.55, Vector3(0.0, -5.0 * m, 0.4 * m)],
		[1.3, Vector3(0.0, -6.0 * m, -0.3 * m)],
		[2.05, Vector3(0.0, -2.0 * m, 0.2 * m)],
		[2.85, Vector3(0.0, 0.0, 0.0), 0.0],
	])
	_hold_look(false)
	_clock = 0.0
	_total = 2.85
	phase = Phase.STANDING
	if dread != null:
		dread.set_waiting(false)
	audio_event.emit(&"stands_up")


func _process_standing(delta: float) -> void:
	_clock += delta * animation_speed
	var eye: Vector3 = _eye_curve.sample(_clock)
	var view: Vector3 = _view_curve.sample(_clock)
	_apply_eye(eye)
	_movement.set("gesture_pitch_degrees", view.y)
	_movement.set("gesture_roll_degrees", view.z)
	sit_amount = clampf(-eye.y / maxf(_drop, 0.01), 0.0, 1.0)
	if _clock >= _total:
		_release(false)


# ============================================================
# EASING OUT OF AN UNFINISHED POSE
# ============================================================

func _begin_easing_out() -> void:
	_set_collision(true)
	_ease_from_offset = _movement.get("gesture_offset") as Vector3
	_ease_from_roll = float(_movement.get("gesture_roll_degrees"))
	_ease_from_pitch = float(_movement.get("gesture_pitch_degrees"))
	_ease_clock = 0.0
	phase = Phase.EASING_OUT
	if dread != null:
		dread.set_waiting(false)


func _process_easing(delta: float) -> void:
	_ease_clock += delta
	var u: float = smoothstep(0.0, 1.0, clampf(_ease_clock / 0.5, 0.0, 1.0))
	_movement.set("gesture_offset", _ease_from_offset * (1.0 - u))
	_movement.set("gesture_roll_degrees", _ease_from_roll * (1.0 - u))
	_movement.set("gesture_pitch_degrees", _ease_from_pitch * (1.0 - u))
	if u >= 1.0:
		_release(false)


## The feet are hers again (and the view's own gestures are given back).
func _release(_immediately: bool) -> void:
	_set_collision(true)
	var body: Node3D = _get_player()
	if body != null and is_instance_valid(body):
		body.set("movement_held", false)
		body.call("set_manual_save_blocked", _was_save_blocked)
		if _view_held:
			body.call("set_view_locked", false)
		_restore_scripted_flash(body)
	_view_held = false
	_hold_look(false)
	if _movement != null:
		_movement.set("gesture_direct", false)
		_movement.set("gesture_offset", Vector3.ZERO)
		_movement.set("gesture_pitch_degrees", 0.0)
		_movement.set("gesture_roll_degrees", 0.0)
	if dread != null and is_instance_valid(dread):
		dread.set_waiting(false)
	var was_seated: bool = seated
	seated = false
	phase = Phase.NONE
	sit_amount = 0.0
	if was_seated and _sit_complete():
		var key: StringName = FigClearingProps.done_key(props.camp_visit(), &"sat")
		if key != &"":
			SaveManager.set_state_value(STATE_SECTION, key, true)
	if was_seated:
		stood_up.emit()


func _restore_scripted_flash(body: Node3D) -> void:
	if _scripted_flash_held:
		_scripted_flash_held = false
		body.set("scripted_flashlight", _scripted_flash_prev)


## The wait is counted for nothing but Juliana's one line and the saved fact that it happened.
func _keep_time() -> void:
	if not _line_said and seated_seconds >= line_seconds and not CampTapePlayer.tape_holds_lines(get_tree()):
		_line_said = true
		CaptionManager.say(LINE_WAITING)
		audio_event.emit(&"waiting_line")
	if not _waited and seated_seconds >= done_seconds:
		_waited = true
		SaveManager.set_state_value(STATE_SECTION, KEY_WAITED, true)


# ============================================================
# THE CUP
# ============================================================

func _poll_cup(delta: float) -> void:
	_cup_clock += delta
	if _cup_clock < 0.3:
		return

	_cup_clock = 0.0
	if props == null or props.cup == null or props.cup_moved or not _story_open():
		return

	if not _cup_due():
		return

	if _seen(props.cup_table_position()) or _seen(props.cup_seat_position()):
		return

	props.move_cup_to_seat()
	SaveManager.set_state_value(STATE_SECTION, KEY_CUP_MOVED, true)
	audio_event.emit(&"cup_changed")
	cup_moved.emit()


## The evening has gone on: she has waited, or has been in the camp a good while.
func _cup_due() -> bool:
	if _waited and phase == Phase.NONE:
		return true

	return dread != null and dread.camp_time >= linger_seconds


## Whether `point` (world) is in front of the player's eyes now: inside the view, with a margin, or close enough to be looked at by a glance.
func _seen(point: Vector3) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return false

	if camera.is_position_behind(point):
		return false

	var to: Vector3 = (point - camera.global_position).normalized()
	var angle: float = rad_to_deg((-camera.global_basis.z).angle_to(to))
	var half_view: float = camera.fov * 0.5 * 1.8 + seen_margin_degrees
	return angle < half_view
