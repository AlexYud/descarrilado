extends Node
class_name FinaleDoorScene

## The last scene of the game, at the wagon's black corridor door (the end of `DreamFinale`): the player walks the aisle to it
## themselves, slowly; when they are close and looking at it a pale head swings in over the door, and Juliana is frightened out of
## her wits: she falls twisting away from it onto all fours, the flashlight flying out of her hand, and crawls away along the floor;
## something takes her foot, and in the dark it drags her back towards the door in three hauls while she claws at the floor; then two
## hands close on her face. The host (`DreamFinale`) gets `captured` when they have, and does the black and the hand-over to the bedroom. From her fall on it
## is a cinematic: the view is locked (which also keeps the interact key from the world) and no key changes any of it.
##
## The sounds are the player's own footsteps and, the frame after the head's face is clear in the doorway, the horror hit and the ending riser (the
## signal tower's, `HorrorHitSound` and `EndingRiserSound`) with a breath of a whisper. From the hit on, the scene keeps to the riser's own playback
## (`scare_clock`), not to timers of its own: the drag begins at `DRAG_AT` and its hauls come at `HAUL_FROM`, the hands close and the picture is black
## at `CAUGHT_AT`, the riser's tail fades out under the black (`TAIL_END_AT`) and the host hands over at `HANDOVER_AT`. Nothing here is a debug aid.
##
## How the fall and the crawl are built (the body is never seen, so only the view moves, but it moves like the head of a body that
## does these things):
##   - the camera is her head: its height is her eye height (standing, on all fours), its pitch is how she holds her head (thrown
##     back, down at her hands), its roll is where her weight is and its yaw is how her torso twists;
##   - every motion has an anticipation (the opposite way first), a fast main movement and a follow-through (overshoot, then it
##     settles), and impacts (the palms) add a short shake that dies away quickly (a "trauma" value, squared, as in the usual
##     camera-shake model);
##   - a crawl is a train of strokes, hand after hand: the head lifts and leans forward as the hand reaches, dips as it lands (the
##     weight goes onto that arm), and the shoulders sway the other way as the body is pulled past it.

## The head has begun to swing (the player has got to the door).
signal scare_started
## The hands are on her face: the host turns it black.
signal captured

## Where the corridor door is (the front face of the partition, wagon-local z) and how far from it the scare begins (the player is
## looking at the door by then; if they are not, it begins a metre further on all the same).
const DOOR_Z: float = 3.75
const TRIGGER_DISTANCE: float = 3.4
const TRIGGER_Z: float = DOOR_Z - TRIGGER_DISTANCE
## How fast the player walks to the door (a fraction of the usual pace) and how far back they may go.
const WALK_SCALE: float = 0.55
const BACK_LIMIT: float = 0.6
## If the head is somehow never drawn clear in the doorway (`FinaleCreature.face_clear`, about 0.42 s into its swing), the hit comes this long after it started all the same.
const CLEAR_TIMEOUT_SECONDS: float = 0.6
## Her eyes' height above the floor on all fours.
const EYE_CRAWLING: float = 0.6
## The pulls of the crawl, each quicker than the last (panic), how far each takes her, and the closing time of the hands.
const CRAWL_SECONDS: Array[float] = [0.55, 0.45]
const CRAWL_LENGTH: float = 0.4
const GRAB_SECONDS: float = 0.26
## The timeline from the hit, in seconds on the riser's clock (`scare_clock`; 0 is the hit, the frame after the face is clear): the drag begins (the fall and the crawl
## before it end a little sooner), the picture is black as the hands close, and stays black through the riser's hard cut (`EndingRiserSound.CUT_AT`: the file's 6.48 s,
## played from its 0.48 s) and its tail, to the hand-over (`HANDOVER_AT`). Back from the black: the hands hold a beat on her face, close in `GRAB_SECONDS`, and come a moment into the final haul (1.4 m, `_ending`), so the drag
## ends and the final haul begins at `FINAL_HAUL_AT` (about 2.5 s of drag).
const DRAG_AT: float = 2.5
const CAUGHT_AT: float = 5.5
## The riser's tail has faded out and freed itself (its hard cut at `EndingRiserSound.CUT_AT`, held, then faded: `EndingRiserSound`); half a second
## of silence later the host hands over to the bedroom. This scene, and the riser with it (its child), is never freed before then.
const TAIL_END_AT: float = EndingRiserSound.CUT_AT + EndingRiserSound.TAIL_HOLD + EndingRiserSound.TAIL_FADE
const HANDOVER_AT: float = TAIL_END_AT + 0.5
const GRAB_HOLD_SECONDS: float = 0.05
const HAUL_LEAD_SECONDS: float = 0.16
const GRAB_AT: float = CAUGHT_AT - GRAB_HOLD_SECONDS - GRAB_SECONDS
const FINAL_HAUL_AT: float = GRAB_AT - HAUL_LEAD_SECONDS
## A picture is seen about a frame after the frame that makes it (at 60 frames a second), while the clock is what is being heard: every picture of the timeline is made this much
## before its time, so that it is seen on it.
const DISPLAY_LEAD_SECONDS: float = 1.0 / 60.0
## The hauls of the drag, on the riser's clock: each pulls her back towards the door from `HAUL_FROM` to `HAUL_TO` (seconds), `HAUL_METRES` far
## (1.9 m together), eased in and out (`drag_offset`); between them she holds her ground. The body is never moved faster than `DRAG_SPEED_CAP`
## (metres a second; the fastest haul, the last, peaks at 2.25 in its middle, so the cap only guards against a late frame).
const HAUL_FROM: Array[float] = [2.6, 3.5, 4.3]
const HAUL_TO: Array[float] = [3.1, 3.9, 4.9]
const HAUL_METRES: Array[float] = [0.55, 0.45, 0.9]
const DRAG_SPEED_CAP: float = 2.4
## The drag keeps to the riser's clock smoothly (`_drag_time`): its time runs on the game's frames and is drawn towards the clock, `DRAG_CLOCK_PULL`
## of the gap a second (as a rate), because the clock, read off the sound, comes in uneven steps (a mix of the sound at a time; on 2026-12-16, at 60
## frames a second, a step of about 7 ms every tenth frame or so and 16 to 19 ms otherwise), which would make the hauls judder. More than
## `DRAG_CLOCK_SNAP` off the clock (a long hitch), it takes the clock's time at once.
const DRAG_CLOCK_PULL: float = 4.0
const DRAG_CLOCK_SNAP: float = 0.1
## How fast she claws at the floor through the drag (strokes a second): `CLAW_SLOW_RATE` at no effort, `CLAW_FAST_RATE` at all she has. Her effort
## is `CLAW_EFFORT[0]` until the first haul and climbs to the next value through the pause after each one (harder every time); while a haul
## pulls her it loses up to `CLAW_FALTER` of itself (her hands lose the floor).
const CLAW_SLOW_RATE: float = 0.55
const CLAW_FAST_RATE: float = 2.0
const CLAW_EFFORT: Array[float] = [0.35, 0.6, 0.85, 1.0]
const CLAW_FALTER: float = 0.35
## How far the view lunges with every stroke of the drag, and how much the head turns and nods with each, against a crawl's 1; a haul
## shortens her strokes by up to `GRIP_FALTER` of that.
const CLAW_REACH: float = 0.3
const CLAW_VIGOR: float = 0.6
const GRIP_FALTER: float = 0.5
## How long her lean back against a haul outlasts it (seconds): the lean rises and falls over the haul and this long after it.
const LEAN_LINGER: float = 0.2
const POSE_FIELDS: Array[String] = ["yaw", "pitch", "roll", "x", "y", "z"]

var wagon: Node3D = null
var creature: FinaleCreature = null

var _player: Node3D = null
var _movement: Node = null
var _torch: Node = null
var _camera: Camera3D = null
var _prop: Node3D = null
var _run: int = 0
var _clock: float = 0.0
var _eye_height: float = 1.55
var _fov_tween: Tween = null
var _tweens: Array[Tween] = []
var _dragging: bool = false
# The drag's time (`_drag_time`) as of this frame, moved on once a frame, and how far it went on since the last: the body, the strokes and the lean all
# keep to it. Whether it has had its first frame (which takes the clock as it is).
var _drag_clock: float = 0.0
var _drag_step: float = 0.0
var _drag_settled: bool = false
var _grabbing: bool = false
var _fall_z: float = 0.0
var _step_side: float = 1.0
# The hit and the riser (`_start_the_end`), and the clock's game-time stand-in: seconds since the hit (-1 before it), and whether the game has run at
# another speed since (then the stand-in is the clock: audio is not time-scaled).
var _hit: AudioStreamPlayer = null
var _riser: AudioStreamPlayer = null
var _scare_game: float = -1.0
var _clock_scaled: bool = false
# The output's latency, read once at the hit (reading it is not cheap).
var _output_latency: float = 0.0

# The hand-animated view (see `_scare_and_crawl`): the pose that the keys set, the stroke of the last hand, the strain and the shake.
var _rig_on: bool = false
var _rig_base_yaw: float = 0.0
var _pose_yaw: float = 0.0
var _pose_pitch: float = 0.0
var _pose_roll: float = 0.0
var _pose_x: float = 0.0
var _pose_y: float = 0.0
var _pose_z: float = 0.0
var _crawling: bool = false
var _crawl_phase: float = 0.0
var _crawl_rate: float = CLAW_SLOW_RATE
var _crawl_side: float = 1.0
var _effort: float = 0.0
var _strain: float = 0.0
var _stroke_gain: float = 1.0
var _stroke_offset: Vector3 = Vector3.ZERO
var _stroke_pitch: float = 0.0
var _stroke_roll: float = 0.0
var _stroke_yaw: float = 0.0
var _trauma: float = 0.0
var _jolt: float = 0.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_clock += delta
	if _scare_game >= 0.0:
		_scare_game += delta
		if not is_equal_approx(Engine.time_scale, 1.0):
			_clock_scaled = true

	_drag(delta)
	_rig_tick(delta)
	if _grabbing:
		creature.follow_camera(_camera_in_wagon())


## Seconds since the hit, on the ending riser's own playback as it is heard (its position less the output's latency: the position alone runs 14 to 27 ms ahead of
## the sound, 2026-12-09); in game time if the riser is not playing (no recording) or the game has run at another speed since the hit (a test). -1 before the hit.
func scare_clock() -> float:
	if not _clock_scaled and is_equal_approx(Engine.time_scale, 1.0) and _riser != null and is_instance_valid(_riser):
		var heard: float = EndingRiserSound.clock(_riser)
		if heard >= 0.0:
			return maxf(heard - _output_latency, 0.0)

	return _scare_game


## Waits until `scare_clock` is at `t` (see `DISPLAY_LEAD_SECONDS`), or the scene is stopped. For the host: the hand-over, at `HANDOVER_AT`.
func until(t: float) -> void:
	await _at(_run, t)


## Gives the scene the wagon and the player, and builds what it needs (the head and hands in the wagon).
func setup(wagon_node: Node3D, player_node: Node3D) -> void:
	wagon = wagon_node
	_player = player_node
	_movement = _player.get("movement_controller") as Node
	_torch = _player.get("flashlight_controller") as Node
	_camera = _player.get_node("Head/Camera3D") as Camera3D
	creature = FinaleCreature.new()
	wagon.add_child(creature)


## The black of the corridor door (the vestibule behind it is pitch black).
func show_doorway(on: bool) -> void:
	if creature != null:
		creature.show_doorway(on)


## The scene, as a coroutine: the host calls it when the player has the controls back, facing the door.
func begin() -> void:
	_run += 1
	var generation: int = _run
	set_process(true)
	if not await _approach(generation):
		return

	scare_started.emit()
	if not await _scare_and_crawl(generation):
		return

	if not await _run_drag(generation):
		return

	await _ending(generation)
	if generation != _run:
		return

	captured.emit()


## Ends what is in progress.
func stop() -> void:
	_run += 1
	set_process(false)
	for tween: Tween in _tweens:
		if tween != null and tween.is_valid():
			tween.kill()

	_tweens.clear()
	if _fov_tween != null and _fov_tween.is_valid():
		_fov_tween.kill()

	if creature != null:
		creature.stop()

	_quiet_the_end()


## Gives the player back everything the scene changed in their view (for when the finale ends without leaving the scene).
func cleanup() -> void:
	stop()
	_grabbing = false
	_dragging = false
	_rig_end()
	_set_blur(false)
	if _movement != null:
		_movement.set("scripted_fov", 0.0)

	if _prop != null and is_instance_valid(_prop):
		_prop.queue_free()
		_prop = null


func _new_tween() -> Tween:
	var tween: Tween = create_tween()
	_tweens.append(tween)
	return tween


## The direction along the aisle from the back of the wagon to the corridor door, in the world.
func _aisle_axis() -> Vector3:
	return wagon.global_basis * Vector3.BACK


## The camera's transform in the wagon's own space.
func _camera_in_wagon() -> Transform3D:
	return wagon.global_transform.affine_inverse() * _camera.global_transform


# ============================================================
# The walk to the door
# ============================================================

## The walk is the player's: slowly, along the aisle (the corridor lock keeps them in it; the view is free). When they are
## `TRIGGER_DISTANCE` from the door and looking at it (or when they have gone a metre past that, whatever they look at) the scare begins.
func _approach(generation: int) -> bool:
	_player.set("scripted_flashlight", true)
	var start_z: float = wagon.to_local(_player.global_position).z
	_movement.call("lock_to_corridor", _player.global_position, _aisle_axis(), -BACK_LIMIT, TRIGGER_Z + 1.3 - start_z)
	_movement.set("corridor_speed_scale", WALK_SCALE)
	_movement.set("scripted_fov", 0.0)
	var door_at: Vector3 = wagon.to_global(Vector3(0.0, creature.floor_y + 1.2, DOOR_Z))
	var looking_time: float = 0.0
	while true:
		await get_tree().process_frame
		if generation != _run:
			return false

		var z: float = wagon.to_local(_player.global_position).z
		if z >= TRIGGER_Z:
			var at_door: Vector3 = (door_at - _camera.global_position).normalized()
			if (-_camera.global_basis.z).dot(at_door) > 0.85:
				looking_time += get_process_delta_time()
			else:
				looking_time = 0.0

			if looking_time >= 0.3 or z >= TRIGGER_Z + 1.0:
				break

	return true


# ============================================================
# The head, the fall and the crawl
# ============================================================

## The head swings down out of the dark behind the door, the hit lands the frame after its face is clear in the doorway, and she jumps: the head is
## thrown up and back, and at once her legs go and she falls twisting away from it, round onto all fours in one violent movement (the
## flashlight flying out of her hand), and crawls away along the floor towards the light of the flashlight, faster and faster; and on
## the way something takes her foot.
func _scare_and_crawl(generation: int) -> bool:
	# She does not stop dead: the walk slows to nothing as the head comes down, and the view is still the player's until she jumps.
	var slow: Tween = _new_tween()
	slow.tween_property(_movement, "corridor_speed_scale", 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	creature.play_jumpscare()
	await creature.jumpscare_cue
	if generation != _run:
		return false

	# The head swings in without a sound; the frame after the one that shows its face clear in the doorway come the horror hit and the riser,
	# and her fright with them.
	var swung: float = 0.0
	while not creature.face_clear and swung < CLEAR_TIMEOUT_SECONDS:
		await get_tree().process_frame
		if generation != _run:
			return false

		swung += get_process_delta_time()

	_start_the_end()
	_play_sting(PlaceholderAudio.make_whisper(), -7.0, &"Whisper")
	_movement.set("scripted_fov", 86.0)
	_fov_tween = create_tween()
	_fov_tween.tween_property(_movement, "scripted_fov", 70.0, 0.5).set_trans(Tween.TRANS_SINE)
	# She jumps. The view is taken over from where it is (no snap), and the body goes off in an instant: the head is thrown up and back, the
	# shoulders twist, and the tremor of the fright starts.
	_eye_height = _camera.global_position.y - wagon.to_global(Vector3(0.0, creature.floor_y, 0.0)).y
	_rig_begin()
	_jolt = 1.0
	var snap: Array[Dictionary] = [
		{"t": 0.08, "yaw": 9.0, "pitch": 14.0, "roll": 8.0, "y": 0.04, "z": 0.3, "ease": "out", "shake": 1.0},
	]
	if not await _play_keys(generation, snap):
		return false

	# And at once her legs go and she throws herself round, away from it: one movement, a fall that is also a twist. The view is taken over from
	# where it is (no snap to a rest pose, no cut in the field of view): the player has stopped by now.
	_player.set("view_locked", true)
	_movement.call("release_corridor")
	# The head lets go of the door: it drops to the floor and starts to crawl after her legs, while she twists to get away.
	creature.play_face_drop()
	var hand_at: Vector3 = (_torch as Node3D).global_position
	CaptionManager.say("CAPTION_WAGON_SWEAR", 2.0)
	# The flashlight leaves her hand (and she cannot switch it on again).
	_torch.set("toggle_locked", true)
	_torch.set("scripted_aim_on", false)
	_torch.call("turn_off")
	_spawn_prop(hand_at)
	var on_all_fours: float = -(_eye_height - EYE_CRAWLING)
	var twist: Array[Dictionary] = [
		# The knees buckle and the shoulders go round: the view sinks and turns, rolling over the shoulder she turns on.
		{"t": 0.2, "yaw": -60.0, "pitch": 8.0, "roll": -18.0, "y": -0.28, "z": 0.5, "ease": "fall"},
		# Still turning, down onto the hands: the view sweeps across the wagon and looks down.
		{"t": 0.44, "yaw": -140.0, "pitch": -6.0, "roll": -12.0, "y": lerpf(0.0, on_all_fours, 0.7), "z": 0.4, "ease": "lin"},
		# The palms hit the floor, a little past where the turn has to stop...
		{"t": 0.64, "yaw": -196.0, "pitch": -28.0, "roll": -4.0, "y": on_all_fours - 0.1, "z": 0.3, "ease": "out", "shake": 0.8},
		# ...and it settles, on all fours, looking along the floor away from the door.
		{"t": 0.88, "yaw": -180.0, "pitch": 9.0, "roll": 0.0, "y": on_all_fours, "z": 0.25, "ease": "io"},
	]
	if not await _play_keys(generation, twist):
		return false

	# From here the view looks the other way: its zero is the new way.
	_rig_base_yaw += _pose_yaw
	_pose_yaw = 0.0

	# She crawls away from the door, towards the light of the flashlight lying on the floor: pulls of the arms, faster each time.
	for pull: int in CRAWL_SECONDS.size():
		if not await _crawl_pull(generation, CRAWL_SECONDS[pull], CRAWL_LENGTH, 0.35):
			return false

	# And her foot is taken: the whole body is yanked back.
	_fall_z = wagon.to_local(_player.global_position).z
	var at: Vector3 = wagon.to_local(_player.global_position)
	var jerk: Tween = _new_tween()
	jerk.tween_method(func(back: float) -> void: _player.global_position = wagon.to_global(Vector3(at.x, at.y, _fall_z + back)), 0.0, 0.25, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var yank: Array[Dictionary] = [
		{"t": 0.07, "pitch": 22.0, "roll": 12.0, "y": on_all_fours - 0.05, "z": 0.6, "ease": "out", "shake": 0.9},
		{"t": 0.3, "pitch": 12.0, "roll": 0.0, "y": on_all_fours, "z": 0.3, "ease": "io"},
	]
	if not await _play_keys(generation, yank):
		return false

	_fall_z = wagon.to_local(_player.global_position).z
	return true


## One pull of a crawl, on the floor: the body moves `distance` along the aisle, away from the door, while the view makes the
## stroke of one hand (see `_set_stroke`).
func _crawl_pull(generation: int, duration: float, distance: float, reach: float) -> bool:
	var from: Vector3 = _player.global_position
	var to: Vector3 = from - _aisle_axis() * distance
	var elapsed: float = 0.0
	while elapsed < duration:
		await get_tree().process_frame
		if generation != _run:
			return false

		elapsed += get_process_delta_time()
		var progress: float = clampf(elapsed / duration, 0.0, 1.0)
		_set_stroke(progress, _step_side, reach)
		# The body travels while the arm pulls, in the second half of the stroke.
		_player.global_position = from.lerp(to, smoothstep(0.4, 1.0, progress))

	_set_stroke(1.0, _step_side, reach)
	_step_side = -_step_side
	return true


## The view's part of one stroke of a crawl or of the drag (`progress` 0 to 1; zero at both ends): the head comes forward and a
## little up as the hand reaches, dips as it lands (the weight goes onto that arm: the head rolls towards it), and the shoulders
## sway the other way as the body is pulled past it. `side` is +1 for the right hand and -1 for the left.
func _set_stroke(progress: float, side: float, reach: float, vigor: float = 1.0) -> void:
	var reaching: float = sin(clampf(progress / 0.4, 0.0, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.5, 1.0, progress))
	var landing: float = sin(clampf((progress - 0.25) / 0.4, 0.0, 1.0) * PI)
	var pulling: float = sin(clampf((progress - 0.45) / 0.55, 0.0, 1.0) * PI)
	_stroke_offset = Vector3(
		side * 0.05 * pulling,
		0.03 * reaching - 0.07 * landing + 0.035 * pulling,
		-reach * 0.5 * reaching + reach * 0.15 * pulling
	)
	_stroke_pitch = (5.0 * reaching - 7.0 * landing + 3.0 * pulling) * vigor
	_stroke_roll = (-side * 5.0 * reaching + side * 7.0 * landing - side * 5.0 * pulling) * vigor
	_stroke_yaw = (side * 3.0 * reaching - side * 5.0 * pulling) * vigor


# ============================================================
# The view (see `_scare_and_crawl`)
# ============================================================

## Starts the hand-animated view: from here on `_rig_tick` writes the player's view every frame, from the pose that the keys
## (`_play_keys`), the strokes and the shake make up. The yaw and pitch the player had are taken over as the pose's zero.
func _rig_begin() -> void:
	_rig_base_yaw = float(_movement.get("look_yaw"))
	_pose_pitch = -float(_movement.get("look_pitch"))
	_pose_yaw = 0.0
	_pose_roll = 0.0
	_pose_x = 0.0
	_pose_y = 0.0
	_pose_z = 0.0
	_crawling = false
	_crawl_phase = 0.0
	_crawl_rate = CLAW_SLOW_RATE
	_effort = 0.0
	_strain = 0.0
	_stroke_gain = 1.0
	_stroke_offset = Vector3.ZERO
	_stroke_pitch = 0.0
	_stroke_roll = 0.0
	_stroke_yaw = 0.0
	_drag_clock = 0.0
	_drag_step = 0.0
	_drag_settled = false
	_trauma = 0.0
	_jolt = 0.0
	_movement.set("look_pitch", 0.0)
	_movement.set("gesture_direct", true)
	_rig_on = true


func _rig_end() -> void:
	_rig_on = false
	_crawling = false
	if _movement != null:
		_movement.set("gesture_direct", false)
		_movement.set("gesture_offset", Vector3.ZERO)
		_movement.set("gesture_pitch_degrees", 0.0)
		_movement.set("gesture_roll_degrees", 0.0)


## Called every frame: runs the clawing of the drag and the strain, and writes the view.
## The clawing never restarts: its strokes follow one another, hand after hand, and only their speed and size change (smoothly). Through the
## drag both, and her lean back against each haul, are read off the riser's clock (`drag_effort`, `drag_grip`, `drag_strain`), so the view is
## the same whatever the player does; after it (the final haul) the clawing slackens by itself and the lean eases off.
func _rig_tick(delta: float) -> void:
	if not _rig_on:
		return

	_movement.set("look_pitch", 0.0)
	if _dragging:
		# The strokes advance on the drag's time too (from `DRAG_AT`; `_drag` has moved it on this frame), at the effort of the middle of the frame.
		_effort = drag_effort(_drag_clock - _drag_step * 0.5)
		_crawl_rate = lerpf(CLAW_SLOW_RATE, CLAW_FAST_RATE, _effort)
		_crawl_phase += _drag_step * _crawl_rate
		_stroke_gain = drag_grip(_drag_clock)
		_strain = drag_strain(_drag_clock)
	else:
		_strain = lerpf(_strain, 0.0, 1.0 - exp(-delta * 2.5))
		if _crawling:
			_effort = maxf(_effort - delta * 0.8, 0.0)
			var wanted_rate: float = lerpf(CLAW_SLOW_RATE, CLAW_FAST_RATE, clampf(_effort, 0.0, 1.0))
			_crawl_rate = lerpf(_crawl_rate, wanted_rate, 1.0 - exp(-delta * 5.0))
			_crawl_phase += delta * _crawl_rate

	if _crawling:
		var cycle: float = floorf(_crawl_phase)
		# The hand changes where a stroke is over, when the view is at rest: no jump.
		_crawl_side = 1.0 if int(cycle) % 2 == 0 else -1.0
		_set_stroke(_crawl_phase - cycle, _crawl_side, CLAW_REACH * _stroke_gain, CLAW_VIGOR * _stroke_gain)

	_trauma = maxf(_trauma - delta * 1.7, 0.0)
	var shake: float = _trauma * _trauma
	# The start of a fright: a hard tremor that carries on through the first moments and is gone in about a second.
	_jolt = maxf(_jolt - delta * 1.3, 0.0)
	var jolt: float = _jolt * _jolt
	var noise_a: float = sin(_clock * 37.0) + sin(_clock * 61.0 + 1.3)
	var noise_b: float = sin(_clock * 43.0 + 2.1) + sin(_clock * 71.0 + 0.4)
	var noise_c: float = sin(_clock * 29.0 + 4.2) + sin(_clock * 53.0 + 3.1)
	# As the thing hauls her back she is thrown into a lean back and up against the pull (`_strain`), eased in and out, never stepped.
	_movement.set("look_yaw", _rig_base_yaw + _pose_yaw + _stroke_yaw + (shake * 2.5 + jolt * 3.0) * noise_a)
	_movement.set("gesture_pitch_degrees", _pose_pitch + _stroke_pitch + _strain * 5.0 + (shake * 2.2 + jolt * 2.5) * noise_b)
	_movement.set("gesture_roll_degrees", _pose_roll + _stroke_roll + (shake * 2.5 + jolt * 3.0) * noise_c)
	_movement.set("gesture_offset", Vector3(_pose_x, _pose_y, _pose_z) + _stroke_offset + Vector3((shake * 0.015 + jolt * 0.02) * noise_a, (shake * 0.02 + jolt * 0.02) * noise_b, _strain * 0.1 + (shake * 0.015 + jolt * 0.02) * noise_c))


## Plays a list of keys on the pose, one after the other: `t` is when the key is reached (seconds from the start of the list), then
## any of `yaw`, `pitch`, `roll`, `x`, `y`, `z` (the pose it moves to; what a key leaves out stays), `ease` ("out" arrives fast and
## slows, "in" starts slowly and arrives fast, "lin" is even, "fall" starts already moving and speeds up, anything else is smooth),
## `shake` (trauma added on arriving) and `do` (a Callable run on arriving). False when the scene was stopped.
func _play_keys(generation: int, keys: Array[Dictionary]) -> bool:
	var start_time: float = 0.0
	for key: Dictionary in keys:
		var end_time: float = key["t"]
		var duration: float = maxf(end_time - start_time, 0.001)
		var from: Dictionary = {}
		for field: String in POSE_FIELDS:
			if key.has(field):
				from[field] = float(get("_pose_" + field))

		var elapsed: float = 0.0
		while elapsed < duration:
			await get_tree().process_frame
			if generation != _run:
				return false

			elapsed += get_process_delta_time()
			var eased: float = _ease(clampf(elapsed / duration, 0.0, 1.0), String(key.get("ease", "io")))
			for field: String in from:
				set("_pose_" + field, lerpf(float(from[field]), float(key[field]), eased))

		for field: String in from:
			set("_pose_" + field, float(key[field]))

		_trauma = maxf(_trauma, float(key.get("shake", 0.0)))
		if key.has("do"):
			(key["do"] as Callable).call()

		start_time = end_time

	return true


func _ease(progress: float, mode: String) -> float:
	if mode == "out":
		return 1.0 - pow(1.0 - progress, 3.0)

	if mode == "in":
		return progress * progress * progress

	if mode == "lin":
		return progress

	# A fall that begins already moving (it takes over from a stagger) and speeds up.
	if mode == "fall":
		return progress * (0.4 + 0.6 * progress * progress)

	return smoothstep(0.0, 1.0, progress)


## The flashlight as a prop: a small cylinder with its own beam. It leaves her hand at `from` and rolls away along the aisle, away
## from the door, spinning, and lies there with its beam on the floor (the light she crawls towards).
func _spawn_prop(from: Vector3) -> void:
	_prop = Node3D.new()
	_prop.name = "RolledFlashlight"
	wagon.add_child(_prop)
	var metal: StandardMaterial3D = StandardMaterial3D.new()
	metal.albedo_color = Color(0.12, 0.12, 0.13)
	metal.metallic = 0.7
	metal.roughness = 0.4
	var body: MeshInstance3D = MeshInstance3D.new()
	var cylinder: CylinderMesh = CylinderMesh.new()
	cylinder.top_radius = 0.026
	cylinder.bottom_radius = 0.022
	cylinder.height = 0.19
	body.mesh = cylinder
	body.material_override = metal
	body.rotation_degrees.x = 90.0
	_prop.add_child(body)
	var lens: MeshInstance3D = MeshInstance3D.new()
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = 0.036
	disc.bottom_radius = 0.028
	disc.height = 0.04
	lens.mesh = disc
	var glass: StandardMaterial3D = StandardMaterial3D.new()
	glass.albedo_color = Color(0.9, 0.95, 1.0)
	glass.emission_enabled = true
	glass.emission = Color(0.9, 0.95, 1.0)
	glass.emission_energy_multiplier = 1.5
	lens.material_override = glass
	lens.rotation_degrees.x = 90.0
	lens.position = Vector3(0.0, 0.0, -0.1)
	_prop.add_child(lens)
	var beam: SpotLight3D = SpotLight3D.new()
	var player_spot: SpotLight3D = _torch as SpotLight3D
	beam.light_energy = player_spot.light_energy * 1.4
	beam.spot_range = player_spot.spot_range
	beam.spot_angle = player_spot.spot_angle
	beam.spot_attenuation = player_spot.spot_attenuation
	beam.light_color = player_spot.light_color
	beam.position = Vector3(0.0, 0.0, -0.11)
	_prop.add_child(beam)

	var floor_level: float = creature.floor_y + 0.03
	# It rolls away ahead of her, along the aisle, away from the door.
	var rest: Vector3 = wagon.to_global(Vector3(0.28, floor_level, TRIGGER_Z - 2.3))
	_prop.global_position = from
	# It spins as it rolls and ends up pointing a little to one side.
	_prop.rotation.y = 0.0
	var path: Tween = _new_tween().set_parallel(true)
	path.tween_property(_prop, "global_position:y", rest.y, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	path.tween_property(_prop, "global_position:z", rest.z, 2.0).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	path.tween_property(_prop, "global_position:x", rest.x, 2.0).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	path.tween_property(_prop, "rotation:y", 0.5 - TAU * 2.0, 2.0).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


# ============================================================
# The drag and the hands
# ============================================================

## The drag: from `DRAG_AT` until `FINAL_HAUL_AT` on the riser's clock the thing hauls her back towards the door in three hauls (`drag_offset`)
## while she claws at the floor (`_rig_tick`). It begins at `DRAG_AT`, not whenever the crawl before it ends, and everything in it is read
## off the drag's time (`_drag_time`: the clock, kept smooth), frame by frame: nothing the player presses changes it.
func _run_drag(generation: int) -> bool:
	if not await _at(generation, DRAG_AT):
		return false

	_dragging = true
	_drag_clock = DRAG_AT
	_drag_step = 0.0
	_drag_settled = false
	_crawling = true
	_crawl_phase = 0.0
	var reached: bool = await _at(generation, FINAL_HAUL_AT)
	_dragging = false
	return reached


## The drag's time a frame of `delta` on: the riser's clock as the picture now being made will be seen (`DISPLAY_LEAD_SECONDS` on, as every beat),
## kept smooth (see `DRAG_CLOCK_PULL`) and never going back. Its first frame takes the clock as it is.
func _drag_time(delta: float) -> float:
	var heard: float = scare_clock() + DISPLAY_LEAD_SECONDS
	var now: float = heard
	if _drag_settled:
		var smooth: float = _drag_clock + delta
		var off: float = heard - smooth
		if absf(off) < DRAG_CLOCK_SNAP:
			now = smooth + off * (1.0 - exp(-delta * DRAG_CLOCK_PULL))

	_drag_settled = true
	return maxf(now, _drag_clock)


## While the drag lasts she is hauled back towards the black door by `drag_offset` (from where the yank left her), never faster than `DRAG_SPEED_CAP`.
## Moves the drag's time on first (once a frame, before `_rig_tick`).
func _drag(delta: float) -> void:
	if not _dragging:
		return

	var now: float = _drag_time(delta)
	_drag_step = now - _drag_clock
	_drag_clock = now
	var wanted: float = _fall_z + drag_offset(now)
	var local: Vector3 = wagon.to_local(_player.global_position)
	var next: float = move_toward(local.z, wanted, DRAG_SPEED_CAP * delta)
	_player.global_position = wagon.to_global(Vector3(local.x, local.y, next))


## How far the drag has hauled her back towards the door `t` seconds into the riser (metres along the aisle): nothing before the first haul,
## then each haul's `HAUL_METRES`, eased in and out over its own time (so the body never jumps), 1.9 m after the last.
static func drag_offset(t: float) -> float:
	var offset: float = 0.0
	for haul: int in HAUL_METRES.size():
		offset += HAUL_METRES[haul] * smoothstep(HAUL_FROM[haul], HAUL_TO[haul], t)

	return offset


## How fast the drag is hauling her at `t` (metres a second): the slope of `drag_offset`, nothing between the hauls.
static func drag_speed(t: float) -> float:
	var speed: float = 0.0
	for haul: int in HAUL_METRES.size():
		var length: float = HAUL_TO[haul] - HAUL_FROM[haul]
		var through: float = (t - HAUL_FROM[haul]) / length
		if through > 0.0 and through < 1.0:
			speed += HAUL_METRES[haul] * 6.0 * through * (1.0 - through) / length

	return speed


## How hard the thing is pulling her at `t`: its speed against the fastest a haul gets (the middle of the last one, 1), nothing between the hauls.
static func drag_pull(t: float) -> float:
	return drag_speed(t) / _fastest_haul()


## How hard she claws at `t` (0 to 1, see `CLAW_EFFORT`): harder through every pause, and less while a haul pulls her.
static func drag_effort(t: float) -> float:
	var effort: float = CLAW_EFFORT[0]
	for haul: int in HAUL_METRES.size():
		var pause_end: float = HAUL_FROM[haul + 1] if haul + 1 < HAUL_FROM.size() else FINAL_HAUL_AT
		effort += (CLAW_EFFORT[haul + 1] - CLAW_EFFORT[haul]) * smoothstep(HAUL_TO[haul], pause_end, t)

	return effort * (1.0 - CLAW_FALTER * drag_pull(t))


## How much of each stroke she gets at `t` (1 is a whole one): a haul shortens them, the most where it pulls hardest.
static func drag_grip(t: float) -> float:
	return 1.0 - GRIP_FALTER * drag_pull(t)


## How far she is thrown back against the pull at `t` (0 to 1): each haul's lean rises and falls over the haul and `LEAN_LINGER` after it,
## so it comes a moment after the pull and outlasts it, as strong as the haul is against the fastest.
static func drag_strain(t: float) -> float:
	var strain: float = 0.0
	for haul: int in HAUL_METRES.size():
		var length: float = HAUL_TO[haul] - HAUL_FROM[haul]
		var through: float = (t - HAUL_FROM[haul]) / (length + LEAN_LINGER)
		if through > 0.0 and through < 1.0:
			strain += 1.5 * HAUL_METRES[haul] / length / _fastest_haul() * pow(sin(PI * through), 2.0)

	return strain


## The fastest any haul takes her (metres a second): the middle of the one with the highest mean speed, 1.5 times that mean.
static func _fastest_haul() -> float:
	var fastest: float = 0.0
	for haul: int in HAUL_METRES.size():
		fastest = maxf(fastest, 1.5 * HAUL_METRES[haul] / (HAUL_TO[haul] - HAUL_FROM[haul]))

	return fastest


## The drag is over: the final haul pulls her BACK, towards the door, by the legs (the body goes back and the view is thrown back and up), and the
## hands are on her face before she has gone far; all in well under a second, so as not to break the rhythm of the scene. The hands come at `GRAB_AT`
## and the black at `CAUGHT_AT` on the riser's clock, whether or not the hands have quite shut by then (a frame that came late never holds it back).
func _ending(generation: int) -> void:
	_trauma = 0.5
	var local: Vector3 = wagon.to_local(_player.global_position)
	var haul: Tween = _new_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	haul.tween_method(func(z: float) -> void: _player.global_position = wagon.to_global(Vector3(local.x, local.y, z)), local.z, local.z + 1.4, 0.4)
	haul.tween_property(self, "_pose_pitch", _pose_pitch + 24.0, 0.4)
	haul.tween_property(self, "_pose_roll", -12.0, 0.4)
	haul.tween_property(self, "_pose_z", 0.5, 0.4)
	haul.tween_property(self, "_stroke_gain", 0.3, 0.4)
	if not await _at(generation, GRAB_AT):
		return

	# Two hands slap onto her face from the sides of the view (a quarter of a second).
	_grabbing = true
	_set_blur(true)
	_torch.set("scripted_aim_on", false)
	creature.play_grab(_camera_in_wagon(), GRAB_SECONDS)
	# Hardly a beat on her face: the host turns it black.
	if not await _at(generation, CAUGHT_AT):
		_grabbing = false


## Things this close to the eyes are out of focus: the camera's near blur is switched on while the hands are on her face.
func _set_blur(on: bool) -> void:
	if _camera == null:
		return

	var attributes: CameraAttributesPractical = _camera.attributes as CameraAttributesPractical
	if attributes == null:
		return

	attributes.dof_blur_near_enabled = on
	if on:
		attributes.dof_blur_near_distance = 0.7
		attributes.dof_blur_near_transition = 0.6
		attributes.dof_blur_amount = 0.25


## The horror hit and the ending riser, flat (in her, not in the wagon), at once: from here the riser's playback is the scene's clock (`scare_clock`). Its tail goes on under
## the black and fades out by itself (`TAIL_END_AT`).
func _start_the_end() -> void:
	_quiet_the_end()
	_output_latency = AudioServer.get_output_latency()
	_hit = HorrorHitSound.play_flat(self)
	_riser = EndingRiserSound.play_flat(self)
	_scare_game = 0.0
	_clock_scaled = not is_equal_approx(Engine.time_scale, 1.0)


## The scene was stopped before its end: the hit and the riser are taken down over a moment (never cut), and the clock is gone.
func _quiet_the_end() -> void:
	if _hit != null and is_instance_valid(_hit) and _hit.playing:
		var quiet_hit: Tween = _hit.create_tween()
		quiet_hit.tween_property(_hit, "volume_db", -60.0, 0.4)
		quiet_hit.tween_callback(_hit.queue_free)

	if _riser != null and is_instance_valid(_riser) and _riser.playing:
		var quiet_riser: Tween = _riser.create_tween()
		quiet_riser.tween_property(_riser, "volume_db", -60.0, 0.4)
		quiet_riser.tween_callback(_riser.queue_free)

	_hit = null
	_riser = null
	_scare_game = -1.0
	_clock_scaled = false


## Waits until the riser's clock is at `t`, less `DISPLAY_LEAD_SECONDS` (a picture made then is seen at `t`), frame by frame: a late frame makes it late by no more than
## itself, and a time already past is not waited for at all. False if the scene was stopped.
func _at(generation: int, t: float) -> bool:
	while generation == _run and scare_clock() < t - DISPLAY_LEAD_SECONDS:
		await get_tree().process_frame

	return generation == _run


## A one-shot sound, flat (the whisper with the hit), named `sound_name`.
func _play_sting(stream: AudioStream, volume_db: float, sound_name: StringName) -> void:
	var sound: AudioStreamPlayer = AudioStreamPlayer.new()
	sound.name = sound_name
	sound.stream = stream
	sound.volume_db = volume_db
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()
