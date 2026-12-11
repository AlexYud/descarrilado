extends TrailEncounter
class_name TrailFollowSteps

## Footsteps behind her when she stops, on the first walk from the train to the camp at A: on the North Trail past the fork (where the A trail and the shed trail part), from `trigger_point`
## to `end_point` (about 18.5 units of the story's walk line, some 7 units short of A's mouth, so that the camp's arrival is left alone).
##
## **In the game it is directed** (`directed`, set in `trail_encounters.tscn`): the `ForestDirector` arms it on a stretch of its choosing (`arm_on`: any of the trails' spots it gives
## footsteps), and everything below about its line, its key and A is how it worked on its own. What it does once armed is the same: the stop, the one or two steps, the silence; and off
## the stretch unheard it ends `&"passed"` (the director lets that chance go for good).
##
## **Armed.** Walking across `trigger_point` (28 units of the walk line from the wagon's door, the last `min_approach` of it walked without a break) arms it; nothing is heard then. It stays
## armed while she is on the stretch (`end_point` or `disarm_back` back down the trail from the line ends it, unheard, and it can be armed again by walking across the line again).
## **Heard.** While it is armed, the first time she stops on the trail (slower than `stop_speed`, free, on the trail) and stays still for `stop_hold` seconds, someone takes one step on her
## trail `follow_distance` units of walking behind her (where she stood a few seconds ago: `_crumbs`, recorded as she goes; a fixed place in the world, never round the camera), and then,
## `second_step_delay` later, one more, `second_closer` nearer; and then nothing, for good. Each is one of a few of the forest steps her own feet make (`STEP_SOUNDS`, never the same twice), in
## 3D on the ground there, a little deeper than hers (`step_pitch_min`..`step_pitch_max`) and a little dulled (`step_filter_cutoff_hz` and `step_filter_db`: Godot's distance shelf).
## Never with a step of hers: they come only while she stands still, none within `her_step_clearance` of a step of hers, and the second is not taken if she has started walking again (one step
## then: it is over). Nothing is there: no figure, no shadow, no light, no camera turn, nothing said.
## While anything else has the player (a cinematic, a guided walk, a dialogue, the map or another full-screen view) no stop of hers counts; a teleport before the first step disarms it,
## unheard. Once the first step has sounded it is over whatever she does.
## **Once, and only the first time toward A.** Only while the camp is at A and nothing of A has been done (`_eligible`); its key (`KEY_DONE`) is written as its first step sounds (a game saved
## while it is only armed keeps the chance; one saved during or after it never plays it again), and the first time she comes within `a_reached_radius` of A's middle the chance is spent whether
## it played or not, so a later walk toward A never has it. A director may arm it itself (`arm`) and read `state`.

## Raised as it is armed, as each of its steps sounds (`final` for the second), and when it is over or disarmed (`reason`: `&"heard"`, `&"cut_short"` (one step only: she walked on),
## `&"interrupted"`, `&"passed"` (off the stretch unheard)).
signal began
signal step_played(at: Vector3, final: bool)
signal ended(reason: StringName)

# ============================================================
# LEVELS
# ============================================================

## Each step's loudness `step_unit_size` units from it (her own forest steps play unplaced at 0 dB, -2.5 to +1 at random), each a little louder or softer by up to `step_volume_jitter_db`.
@export var step_volume_db: float = 1.0
@export var step_volume_jitter_db: float = 1.0
## Inverse distance beyond this (as the camp's watcher's step).
@export var step_unit_size: float = 4.0
@export var step_max_distance: float = 30.0
## A little dulled: Godot's distance high-shelf from `step_filter_cutoff_hz` up, as deep as the step's own distance and loudness make it (at most `step_filter_db`; about 4 dB at 5 units).
## Measured (2026-12-09, the master bus captured on this trail, the night playing): 5.4 units behind her each of `STEP_SOUNDS` peaks at about -25.5 dBFS, some 7 dB under her own steps
## (-18) and 11 over the night there (its 10 ms peaks: median -41, 90th percentile -36.6).
@export var step_filter_cutoff_hz: float = 4000.0
@export var step_filter_db: float = -12.0
## Its pitch, at random between these (hers plays at 0.94 to 1.06, up to 1.1 at her brisk walk): a heavier foot than hers.
@export var step_pitch_min: float = 0.87
@export var step_pitch_max: float = 0.93

# ============================================================
# WHERE AND WHEN
# ============================================================

## Where it is armed and where its stretch ends (on the story's walk line; their height is only for the editor).
@export var trigger_point: Vector3 = Vector3(23.9, -3.5, -8.5)
@export var end_point: Vector3 = Vector3(14.3, -0.8, -23.5)
## She has stopped: slower than `stop_speed` (units a second) for `stop_hold` seconds (plus up to `stop_hold_jitter`), free, and no farther than `corridor` from the trail's middle.
@export var stop_speed: float = 0.25
@export var stop_hold: float = 0.8
@export var stop_hold_jitter: float = 0.1
## How far behind her (units of her own walk) its first step falls (each way by up to `follow_jitter`), and how much nearer its second.
@export var follow_distance: float = 5.4
@export var follow_jitter: float = 0.3
@export var second_closer: float = 0.7
## How long after the first the second comes (seconds, at random between these: a slow, deliberate step, never a shuffle), and how many it takes (1 or 2).
@export var second_step_delay_min: float = 0.62
@export var second_step_delay_max: float = 0.78
@export var step_count: int = 2
## None of its steps within this of one of hers (seconds).
@export var her_step_clearance: float = 0.15
## Back down the trail by this from the line: disarmed.
@export var disarm_back: float = 4.0
## Within this of A's middle she has reached the camp: the chance is spent.
@export var a_reached_radius: float = 14.0

const KEY_DONE: StringName = &"trail_follow_steps_done"
## A few of the forest steps her own feet make (`PlayerAudioController.FOREST_STEPS`): close in loudness and length, none of the sharpest, and all four as loud once dulled
## (`forest_step_12`, whose peak is its crunch, falls 6 dB under the others through the shelf: left out).
const STEP_SOUNDS: Array[String] = [
	"res://assets/audios/footsteps/forest_step_03.wav",
	"res://assets/audios/footsteps/forest_step_06.wav",
	"res://assets/audios/footsteps/forest_step_09.wav",
	"res://assets/audios/footsteps/forest_step_15.wav",
]
## A's middle, if the scene has no `ClearingSites` (its site A).
const A_CENTER_FALLBACK: Vector2 = Vector2(14.0, -42.0)
## How much of the walk line is kept round the stretch: enough before it for her approach and the steps behind her, a little after it.
const LEAD_WINDOW: float = 14.0
const TAIL_WINDOW: float = 4.0
## Her trail: a point every `CRUMB_SPACING` units at most `MAX_CRUMBS` long; a gap longer than `CRUMB_BREAK` (a teleport) starts it again.
const CRUMB_SPACING: float = 0.25
const CRUMB_BREAK: float = 2.0
const MAX_CRUMBS: int = 64
## The player's body stands this far over its feet (the ground under a step, where the terrain is missing), and a step sounds this far over the ground.
const FEET_BELOW: float = 0.83
const STEP_ABOVE_GROUND: float = 0.05

## WAITING: not armed (the line not crossed yet, or disarmed); ARMED: waiting for her to stop; STEPPING: its steps are sounding; OVER: heard, or the chance spent.
enum State { WAITING, ARMED, STEPPING, OVER }

var state: State = State.WAITING
## Steps played this time (the tests read it).
var steps_played: int = 0

var _movement: PlayerMovementController = null
var _streams: Array[AudioStream] = []
var _last_stream: int = -1
var _crumbs: PackedVector3Array = PackedVector3Array()
var _clock: float = 0.0
var _last_her_step: float = -INF
var _still_for: float = 0.0
var _hold: float = 0.8
var _next_step_at: float = INF
var _first_step_at: float = INF
var _end_arc: float = 0.0
var _a_center: Vector2 = Vector2.INF


func _init() -> void:
	done_key = KEY_DONE
	corridor = 3.5
	min_approach = 6.0
	# (Its key is written by its first step, not by the line.)
	mark_on_begin = false


func _ready() -> void:
	super()
	set_trail(walk_route(0.0, INF))
	var start: float = project(Vector2(trigger_point.x, trigger_point.z)).x
	var finish: float = project(Vector2(end_point.x, end_point.z)).x
	set_trail(walk_route(start - LEAD_WINDOW, finish + TAIL_WINDOW))
	trigger_arc = project(Vector2(trigger_point.x, trigger_point.z)).x
	_end_arc = project(Vector2(end_point.x, end_point.z)).x
	for path: String in STEP_SOUNDS:
		var stream: AudioStream = load(path) as AudioStream
		if stream != null:
			_streams.append(stream)
	if is_done():
		state = State.OVER
		set_process(false)


func _exit_tree() -> void:
	_disconnect()


func _eligible() -> bool:
	return first_walk_to_a()


## The first walk toward A: the camp is at A and nothing there has been done yet (the album not opened, the tape not played, Sophia's photograph not read, the tower's key not taken).
static func first_walk_to_a() -> bool:
	if ClearingSites.story_layout_for_flags() != &"":
		return false
	for key: StringName in [FigClearingSequence.KEY_WHY_SAID, FigClearingSequence.KEY_RECORDING_DONE, FigClearingSequence.KEY_TAPE_DONE, ClearingSites.KEY_DEPARTURE_DONE]:
		if bool(SaveManager.get_state_value(STATE_SECTION, key, false)):
			return false
	return not bool(SaveManager.get_state_value(&"collectibles", ClearingSites.KEY_ITEM_ID, false))


func _on_poll(player_at: Vector3, at: Vector2) -> void:
	if _a_center == Vector2.INF:
		_a_center = _find_a_center()
	if Vector2(player_at.x, player_at.z).distance_to(_a_center) <= a_reached_radius:
		# She has reached A: the first walk toward it is over, whatever happened on the way.
		mark_done()
		state = State.OVER
		return
	if at.y <= corridor:
		_record(player_at)
	else:
		_crumbs.clear()


func _begin() -> void:
	arm()


## Armed by a director on a stretch of its choosing: `points` the trail's middle line there (x, z, in the direction she walks it, with some of it before the stretch: where the steps
## fall if she has not walked that far yet), armed from `from_arc` along it to `to_arc` (off the stretch unheard: `ended(&"passed")`). Her trail is recorded from here (none of an
## earlier turn's is kept). Returns whether it is armed (it is not without the player).
func arm_on(points: PackedVector2Array, from_arc: float, to_arc: float) -> bool:
	if playing:
		return false
	set_trail(points)
	trigger_arc = from_arc
	_end_arc = to_arc
	_crumbs.clear()
	state = State.WAITING
	arm()
	return state == State.ARMED


## Armed: from now the first stop on the stretch is heard (the line does it; a director may too).
func arm() -> void:
	if state == State.OVER or is_done():
		return
	var player: Node3D = find_player()
	_movement = player.get("movement_controller") as PlayerMovementController if player != null else null
	if _movement == null:
		return

	state = State.ARMED
	playing = true
	set_process(true)
	_clock = 0.0
	_last_her_step = -INF
	_still_for = 0.0
	_hold = stop_hold + randf_range(0.0, maxf(stop_hold_jitter, 0.0))
	_next_step_at = INF
	_first_step_at = INF
	steps_played = 0
	_last_position = player.global_position
	if not _movement.footstep.is_connected(_on_her_step):
		_movement.footstep.connect(_on_her_step)
	began.emit()


func _tick(delta: float) -> void:
	_clock += delta
	var player: CharacterBody3D = find_player() as CharacterBody3D
	var free: bool = player != null and player_is_free(player)
	var player_at: Vector3 = player.global_position if player != null else _last_position
	var jumped: bool = player != null and player_at.distance_to(_last_position) > TELEPORT_SLACK + TELEPORT_SPEED * delta
	_last_position = player_at

	if state == State.ARMED:
		if player == null or jumped:
			_disarm(&"interrupted")
			return
		if not free:
			# (A map, a dialogue, a cinematic: no stop of hers while it lasts; still armed after it, unless it has taken her off the stretch.)
			_still_for = 0.0
			return
		_record(player_at)
		var at: Vector2 = project(Vector2(player_at.x, player_at.z))
		if at.x >= _end_arc or at.x < trigger_arc - disarm_back or at.y > corridor + 3.0:
			_disarm(&"passed")
			return
		var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
		var still: bool = speed < stop_speed and at.y <= corridor
		_still_for = _still_for + delta if still else 0.0
		if _still_for >= _hold and _clock - _last_her_step >= her_step_clearance:
			_step(false)
			if state != State.STEPPING:
				return
			_first_step_at = _clock
			_next_step_at = _clock + randf_range(second_step_delay_min, maxf(second_step_delay_max, second_step_delay_min))
		return

	if state == State.STEPPING:
		if _clock < _next_step_at:
			return
		var walking: bool = player == null or not free or Vector2(player.velocity.x, player.velocity.z).length() >= stop_speed or _last_her_step > _first_step_at
		if walking or _clock - _last_her_step < her_step_clearance:
			# She has walked on (or something has her): one step, then nothing.
			_finish(&"cut_short")
			return
		_step(true)
		_finish(&"heard")


func _on_her_step(_wants_sprint: bool, _strength: float) -> void:
	_last_her_step = _clock
	if state == State.ARMED:
		_still_for = 0.0


## One of its steps, `follow_distance` behind her on her trail (the second, `final`, `second_closer` nearer).
func _step(final: bool) -> void:
	if _streams.is_empty():
		_finish(&"interrupted")
		return

	if steps_played == 0:
		# Heard: its chance is spent now (and goes into a save from now on).
		mark_done()
		state = State.STEPPING if step_count > 1 else State.OVER
	var distance: float = follow_distance + randf_range(-follow_jitter, follow_jitter) - (second_closer if final else 0.0)
	var at: Vector3 = point_behind(distance)
	var pick: int = randi() % _streams.size()
	if pick == _last_stream and _streams.size() > 1:
		pick = (pick + 1 + randi() % (_streams.size() - 1)) % _streams.size()
	_last_stream = pick

	var sound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	sound.name = "FollowStep"
	sound.stream = _streams[pick]
	sound.volume_db = step_volume_db + randf_range(-step_volume_jitter_db, step_volume_jitter_db * 0.4)
	sound.unit_size = step_unit_size
	sound.max_distance = step_max_distance
	sound.pitch_scale = randf_range(step_pitch_min, maxf(step_pitch_max, step_pitch_min))
	sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	sound.attenuation_filter_cutoff_hz = step_filter_cutoff_hz
	sound.attenuation_filter_db = step_filter_db
	sound.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(sound)
	sound.global_position = at
	sound.finished.connect(sound.queue_free)
	sound.play()
	steps_played += 1
	step_played.emit(at, final)
	if state == State.OVER:
		_finish(&"heard")


## The place on her trail `distance` units of walking behind where she is now (on the ground): along what she walked, then on back along the trail's middle line if she has not walked
## that far yet.
func point_behind(distance: float) -> Vector3:
	var player: Node3D = find_player()
	var here: Vector3 = player.global_position if player != null else _last_position
	var previous: Vector2 = Vector2(here.x, here.z)
	var remaining: float = distance
	for i: int in range(_crumbs.size() - 1, -1, -1):
		var crumb: Vector2 = Vector2(_crumbs[i].x, _crumbs[i].z)
		var span: float = previous.distance_to(crumb)
		if span >= remaining and span > 0.0:
			return _on_ground(previous.lerp(crumb, remaining / span), here.y)
		remaining -= span
		previous = crumb
	return _on_ground(point_at(project(previous).x - remaining), here.y)


func _on_ground(point: Vector2, body_y: float) -> Vector3:
	return Vector3(point.x, ground_at(point, body_y - FEET_BELOW) + STEP_ABOVE_GROUND, point.y)


func _record(player_at: Vector3) -> void:
	var flat: Vector2 = Vector2(player_at.x, player_at.z)
	if not _crumbs.is_empty():
		var last: Vector3 = _crumbs[_crumbs.size() - 1]
		var gap: float = flat.distance_to(Vector2(last.x, last.z))
		if gap < CRUMB_SPACING:
			return
		if gap > CRUMB_BREAK:
			_crumbs.clear()
	_crumbs.append(_on_ground(flat, player_at.y))
	if _crumbs.size() > MAX_CRUMBS:
		_crumbs.remove_at(0)


## Unheard: back to waiting for the line (its chance kept; directed, the director decides).
func _disarm(reason: StringName) -> void:
	playing = false
	state = State.WAITING
	_approach_from = -1.0
	_return_from = -1.0
	_disconnect()
	if directed:
		set_process(false)
	ended.emit(reason)


## Heard: over for good.
func _finish(reason: StringName) -> void:
	playing = false
	state = State.OVER
	_next_step_at = INF
	_disconnect()
	set_process(false)
	ended.emit(reason)


func _disconnect() -> void:
	if _movement != null and is_instance_valid(_movement) and _movement.footstep.is_connected(_on_her_step):
		_movement.footstep.disconnect(_on_her_step)


func _find_a_center() -> Vector2:
	var sites: ClearingSites = get_tree().get_first_node_in_group(ClearingSites.GROUP) as ClearingSites
	if sites != null and not sites.frames.is_empty():
		var origin: Vector3 = sites.site_frame(&"a").origin
		return Vector2(origin.x, origin.z)
	return A_CENTER_FALLBACK
