extends Node
class_name TowerThrowSequence

## The second half of the signal tower's cinematic (Part C3 of the fig clearing rework), from the moment she cannot bear the camera any longer (`TowerCameraSequence.jumpscare_peak`: it will not stop printing) to the black at the end of Sophia's return.
## It takes over what the first half holds (the view, the camera in her hands, the print: `TowerCameraSequence` is told to keep them, `hand_off_to_throw`), and:
##   1. Juliana recoils and, without aiming, throws the camera away from her, at the window: it leaves her hands and flies, on a short fixed path (no physics), to the window's central post (`TowerPolaroid.throw_target`,
##      found by a ray so that it strikes the solid wood, never the open glass);
##   2. it strikes the post, breaks (the broken twin and its loose pieces replace it), and bounces back into the cabin to its landing place on the floor (`TowerPolaroid.LANDING_AT`), the print falling
##      beside it (not a thing to take: Part D gives the photograph);
##   3. Juliana loses her balance and falls backward (`_fall_later`, `fall_seconds`): her view goes back and down to her eye on the floor, on her back, propped up (`FALL_EYE`), facing the east windows and the central post, the broken
##      camera in the foreground, lit only by the cabin's own light (no light is added for this shot); the flashlight is out. She cries out;
##   4. Sophia comes back, off-screen (`CaptionTracks.TOWER_RETURN`, captions only): "Juli?!" from the balcony as she reaches the door, her head turns to the door and the picture is cut to black on the ending riser's climax, 6 s after the
##      hanging figure appeared, before anyone is in it (a gap in her memory); "Sophia?!" is heard over the black. All of it is timed on the riser's playback (`TowerCameraSequence.final_clock`), not on timers of its own;
##   5. the black lasts a long while (`gap_seconds`, 11 s: she has lost the time between); near its end her first words, "I can fix it...", are heard over it (`first_line_lead_seconds` before anything is seen), and the
##      picture comes back slowly under them (`return_fade_seconds`): she is on her knees by the broken camera (`_repair`). The conversation runs by itself from her first words, and from the picture the player may
##      try to put the camera together (E: the cracked lens housing twisted on crooked, the flash panel pressed home till it clicks, the casing she cannot close, last) or not: the scene is the same. When the last line has been
##      said the scene ends, whatever she is doing (at "Come here." she stops and the view settles); nothing has to be done to end it;
##   6. the last fade to black raises `completed` and saves the progress (only then: the gap in the memory is not the end).
## Nothing makes a sound: `audio_event` marks the beats for the sound to come (`camera_thrown`, `camera_impact`, `camera_lands`, `juliana_falls`, `sophia_returns`, `memory_gap`, `camera_piece_picked_up`,
## `repair_piece_partial`, `repair_piece_clicked`, `repair_attempt_failed`, `camera_piece_released`, `juliana_comforted`).
##
## Part D (the camp, waking up) listens to `completed` and sets `auto_restore` false: the screen is then left black with the player held until D calls `restore_player()`. Until then `auto_restore` (true)
## gives everything back by itself so that nothing is left frozen; the camera stays broken on the floor and is not used again (`puzzles/fig_tower_cinematic_done`).

signal audio_event(event: StringName)
## The picture has faded to black and the tower's story is over: the player is still held (unless `auto_restore`), the next scene may begin.
signal completed
## The player has everything back (after `completed`, by `auto_restore` or by `restore_player`).
signal restored

const STATE_SECTION: StringName = &"puzzles"
const KEY_DONE: StringName = &"fig_tower_cinematic_done"
const LINE_THROW: String = "CAPTION_TOWER_THROW_1"
const LINE_AFTER: String = "CAPTION_TOWER_AFTER_1"
## The camera breaking on the window's post (`placeholder_camera_break.mp3`, 1.63 s: silent for its first 0.06 s, the crack at 0.07 s, measured on a 10 ms RMS window). It is played from `BREAK_FROM`, just before the crack, so that the
## crack is heard on the frame the camera strikes (the end of the throw's path); 3-D at the strike, `BREAK_DB` as set.
const BREAK_PATH: String = "res://assets/audios/placeholder_camera_break.mp3"
const BREAK_FROM: float = 0.055
const BREAK_DB: float = 2.0

var _break_played: bool = false

## The first piece of the return, in seconds on the `TOWER_RETURN` clock (see `_arrival`): her head turns to the balcony door and, before anyone could come in, the picture is cut to black.
## The last photograph's timeline, in seconds from the hanging figure's appearance on the ending riser's clock (`TowerCameraSequence.final_clock`; the reveal, the hit and the riser are at 0, the throw follows the camera
## being lowered at about 1 s, the fall runs from just after the impact for `fall_seconds`): her cry; Sophia's voice from the balcony as she comes to the door (`CaptionTracks.TOWER_RETURN`); her head turning to the door from
## `CUT_TURN` into Sophia's line; and the cut to black on the riser's climax (`EndingRiserSound.CUT_AT`, 6 s). Juliana's "Sophia?!" is said over the black.
const LINE_AFTER_AT: float = 2.9
const LINE_AFTER_SECONDS: float = 1.8
const RETURN_AT: float = 4.85
const CUT_TURN: float = 0.1
const BLACK_AT: float = EndingRiserSound.CUT_AT
## Where her eyes come to rest when she has fallen (the cabin's frame): on her back on the boards, propped up, 0.48 m over the floor, a little behind where she stood; and what they rest on (the window's central post, low).
const FALL_EYE: Vector3 = Vector3(-0.05, 3.486, 0.45)
const FALL_AIM: Vector3 = Vector3(-0.1, 3.4, -2.1)
const UPPER_DOOR_Z: float = -0.941
## Where she kneels to the broken camera, and what she looks at (tower-local metres; the camera lies at `TowerPolaroid.LANDING_AT`, its loose pieces round it), and how wide the view is.
const REPAIR_EYE: Vector3 = Vector3(-0.14, 3.34, 0.17)
const REPAIR_AIM: Vector3 = Vector3(-0.14, 3.02, -0.28)
const REPAIR_FOV: float = 58.0
## The lens ring (`TowerPolaroid.pieces`, the second) and how she holds a piece (in the view's frame).
const RING_INDEX: int = 1
## The pieces she tries to put back, in the order the player usually meets them: [index in `TowerPolaroid.pieces`, the prompt that takes it, the prompt that puts it back]; where each goes on the camera (in the broken camera's frame); and where what she is left holding is put down.
const REPAIR_PIECES: Array = [
	[1, "PROMPT_TOWER_LENS_TAKE", "PROMPT_TOWER_LENS_FIT"],
	[0, "PROMPT_TOWER_PANEL_TAKE", "PROMPT_TOWER_PANEL_FIT"],
	[4, "PROMPT_TOWER_CASING_TAKE", "PROMPT_TOWER_CASING_FIT"],
]
const PIECE_SEATS: Array[Vector3] = [Vector3(-0.004, 0.054, 0.074), Vector3(-0.026, 0.083, 0.046), Vector3(0.0, 0.0155, 0.049)]
const PUT_DOWN_AT: Vector3 = Vector3(0.12, 0.004, 0.12)
const RING_HELD: Vector3 = Vector3(0.035, -0.075, -0.3)
## How far (degrees) the view may be turned by hand while she looks at the camera.
const LOOK_LIMIT: Vector2 = Vector2(14.0, 9.0)
## How far (degrees) the view rolls when she lets her head fall on Sophia's shoulder at the end (toward the door's side).
const LEAN_ROLL_DEGREES: float = 13.0
## Where in the fall (seconds) the floor view's plainer picture comes in (`DreamFilterController.hold_clear_view`): the drop to the floor, so that the change is under the movement and done as
## the view comes to rest. Held through the black and the broken camera, let go in the black at the end (`_finish`), or at once if the scene goes.
const CLEAR_VIEW_AT: float = 1.15
const SPEAKER_SOPHIA: String = "CAPTION_SPEAKER_SOPHIA"
const SPEAKER_JULIANA: String = "CAPTION_SPEAKER_JULIANA"

@export var tower: SignalTowerBuilder
@export var enabled: bool = true
## True: when the black is reached the player is given everything back (a standalone run). Part D sets it false and calls `restore_player()` when it is ready.
@export var auto_restore: bool = true

@export_category("The throw (seconds)")
@export var grab_seconds: float = 0.12
@export var throw_seconds: float = 0.26
## From the impact to the camera's landing (a fixed arc, gravity 9.8), and the little hop it makes there.
@export var bounce_seconds: float = 0.6
@export var hop_height: float = 0.035
## The fall: from the impact (a moment later) to the floor, the view going down with it.
@export var fall_delay_seconds: float = 0.1
@export var fall_seconds: float = 2.8
@export var print_fall_seconds: float = 0.8

@export_category("The stillness and the memory (seconds)")
@export var stillness_seconds: float = 0.5
@export var fade_out_seconds: float = 1.2
@export var black_hold_seconds: float = 0.5
@export var fade_in_seconds: float = 0.9
## The gap in her memory: how long the picture stays black (full black, nothing on it but the words said in it) from the cut until it starts to come back on her kneeling by the camera. Long enough to be lost
## time, not a cut between shots (2026-12-10: it was 3 s).
@export var gap_seconds: float = 11.0
## Her first words ("I can fix it...") begin this long before the picture starts to come back: heard in the black, the picture returning under them. Keep it under the line's own length (1.3 s), so that the
## picture is back before Sophia answers.
@export var first_line_lead_seconds: float = 1.0
## How long the picture takes to come back after the gap: from nothing, slowly (it was 0.25 s).
@export var return_fade_seconds: float = 1.2
## The quiet after the last line (the scene ends when it has passed, whatever the player is doing).
@export var final_pause_seconds: float = 0.9
## How long the lens ring is held in place on the camera before it gives way.
## The pause after the lines "That was my camera, Juli." and "I'm here.", and after "I know.".
@export var silence_seconds: float = 0.7

var running: bool = false
## The cinematic has been played (this session or the saved game).
var done: bool = false
## The camera of the shot on the floor (valid while it runs), and the print that fell.
var cinema: Camera3D = null
var dropped_print: DevelopingPrint = null

var _sequence: TowerCameraSequence = null
var _polaroid: TowerPolaroid = null
var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _cinema_base: Transform3D = Transform3D.IDENTITY
var _rests: Array[Vector3] = []
## The shot on the floor is live (the view follows the base plus the small offsets below).
var _view_on: bool = false
var _cinema_offset: Vector3 = Vector3.ZERO
var _look: Vector2 = Vector2.ZERO
## Her head resting on someone's shoulder at the end: the view's roll (degrees) and how far it has tipped to the side.
var _roll: float = 0.0
var _noise: FastNoiseLite = null
var _look_locked: bool = false
## True while this scene holds the dream filter's plainer picture.
var _clear_view_held: bool = false
var _breath_amp: float = 0.0
var _breath_rate: float = 2.4
var _clock: float = 0.0
## The playable memory: what the E key is asked for now (a prompt key, or empty), the ring she holds, the prompt and the mark on what it is for.
var _wanted: String = ""
var _piece: Node3D = null
var _piece_held: bool = false
var _take_mode: bool = false
var _candidates: Array[int] = []
var _chosen: int = 0
var _current: int = 0
var _marks: Array[Control] = []

## The player's side of the repair scene: it is over (the scene is ending, or she has stopped), the key was pressed, the animations in hand (the end stops them), and what was chosen.
var _ix_stop: bool = false
var _press_flag: bool = false
var _ix_tweens: Array[Tween] = []
var _hand_shake: float = 1.0
var _mark_world: Vector3 = Vector3.ZERO
var _mark_on: bool = false
var _prompt_layer: CanvasLayer = null
## Game time since the throw began (the fallback clock: paused with the game).
var _run_clock: float = 0.0


func _ready() -> void:
	if tower == null or tower.camera_sequence == null:
		return

	_sequence = tower.camera_sequence
	_polaroid = tower.props.polaroid
	_sequence.hand_off_to_throw = true
	_sequence.jumpscare_peak.connect(_on_peak)
	done = bool(SaveManager.get_state_value(STATE_SECTION, KEY_DONE, false))
	if done:
		# A game saved after it: the camera lies broken where it landed.
		_sequence.cinematic_done = true
		_polaroid.pick_up()
		_polaroid.place_broken(_landing_world())


func _exit_tree() -> void:
	_release_clear_view(true)
	if running:
		# (However the scene goes, the forest is not left silent.)
		var loop: SceneTree = Engine.get_main_loop() as SceneTree
		if loop != null:
			loop.call_group(OutdoorAmbience.GROUP, "set_hush", TowerCameraSequence.HUSH_SOURCE, 0.0)
		_free_cinema()
		if _fade_layer != null and is_instance_valid(_fade_layer):
			_fade_layer.queue_free()
		if _prompt_layer != null and is_instance_valid(_prompt_layer):
			_prompt_layer.queue_free()


func _process(delta: float) -> void:
	_clock += delta
	if running:
		_run_clock += delta
	# The shot on the floor: where it was set, plus the small offsets (her breathing, the settling) and the little she turns it by hand.
	if _view_on and cinema != null and is_instance_valid(cinema):
		var breath: float = sin(_clock * _breath_rate) * _breath_amp
		var local: Vector3 = _cinema_offset + Vector3(0.0, breath, 0.0)
		var turn: Basis = Basis(Vector3.UP, deg_to_rad(_look.x)) * Basis(Vector3.RIGHT, deg_to_rad(_look.y)) * Basis(Vector3.BACK, deg_to_rad(_roll))
		cinema.global_transform = Transform3D(_cinema_base.basis * turn, _cinema_base.origin + _cinema_base.basis * local)

	if _piece_held and _piece != null and is_instance_valid(_piece) and cinema != null and is_instance_valid(cinema):
		_piece.global_transform = cinema.global_transform * _held_pose(true)

	_update_marks()
	if _wanted != "" and Input.is_action_just_pressed("interact"):
		press_interact()


func _unhandled_input(event: InputEvent) -> void:
	if not _view_on or not running or _look_locked:
		return

	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look.x = clampf(_look.x - motion.relative.x * 0.05, -LOOK_LIMIT.x, LOOK_LIMIT.x)
		_look.y = clampf(_look.y - motion.relative.y * 0.05, -LOOK_LIMIT.y, LOOK_LIMIT.y)


func _on_peak() -> void:
	if not enabled or running or done or not _sequence.hand_off_to_throw:
		return

	_run()


# ============================================================
# THE SEQUENCE
# ============================================================

func _run() -> void:
	running = true
	_run_clock = 0.0
	_break_played = false
	# (Nothing of an earlier play is carried over: the lean onto her shoulder at the end of the memory, the breathing, the hand's turn of the view.)
	_cinema_offset = Vector3.ZERO
	_roll = 0.0
	_look = Vector2.ZERO
	_breath_amp = 0.0
	var seq: TowerCameraSequence = _sequence
	var held_cam: Node3D = seq.held_camera
	var eyes: Camera3D = seq.eyes
	var player: Node3D = seq.held
	var movement: Object = player.get("movement_controller") as Object
	var torch: Node = player.get("flashlight_controller") as Node
	_make_fade()

	# 1. She grabs the camera up into the view and hurls it at the window: she does not aim.
	audio_event.emit(&"camera_thrown")
	seq.put_out_held_fill(grab_seconds)
	CaptionManager.say(LINE_THROW)
	_recoil(movement, player, eyes)
	var grab: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	grab.tween_property(held_cam, "position", Vector3(0.2, -0.2, -0.3), grab_seconds)
	await grab.finished
	held_cam.reparent(tower, true)
	var impact: Dictionary = _impact_point(held_cam.global_position, player)
	var held_scale: float = held_cam.global_basis.get_scale().x
	var from: Transform3D = Transform3D(held_cam.global_basis.orthonormalized(), held_cam.global_position)
	var point: Vector3 = impact["point"] as Vector3
	var normal: Vector3 = impact["normal"] as Vector3
	var at: Vector3 = point + normal * 0.05
	var towards: Basis = Basis.looking_at(normal, Vector3.UP)
	var throw: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	throw.tween_method(
		func(t: float) -> void:
			var arc: float = sin(t * PI) * 0.06
			var turn: Basis = Basis(Vector3.RIGHT, -t * TAU * 1.25)
			held_cam.global_transform = Transform3D((from.basis.slerp(towards, t) * turn).scaled(Vector3.ONE * held_scale), from.origin.lerp(at, t) + Vector3.UP * arc),
		0.0, 1.0, throw_seconds
	)
	await throw.finished

	# 2. It strikes the post and breaks (the crack on this frame, once); the print slips from her hand. No light is added for the shot on the floor: the cabin's own light is all there is.
	audio_event.emit(&"camera_impact")
	_play_break(at)
	held_cam.visible = false
	_polaroid.place_broken(Transform3D(towards, at - Vector3.UP * 0.04))
	_polaroid.reset_pieces()
	_rests.clear()
	for piece: Node3D in _polaroid.pieces:
		_rests.append(piece.position)
	_drop_print()
	_fall_later(eyes, movement, torch)
	await _bounce(at - Vector3.UP * 0.04, towards)
	audio_event.emit(&"camera_lands")

	# 3. On the floor she cries out; then Sophia's voice, from the balcony as she reaches the door, and the picture is cut off on the riser's climax, before she can be seen. (On the riser's clock: see `LINE_AFTER_AT`.)
	await _at(LINE_AFTER_AT)
	if not running:
		return
	CaptionManager.say(LINE_AFTER, LINE_AFTER_SECONDS)
	await _at(RETURN_AT)
	if not running:
		return
	var run_id: int = CaptionManager.play_scripted(CaptionTracks.TOWER_RETURN)
	await _arrival(run_id)
	if not running:
		return

	# 4. Some time has passed: the playable memory of the broken camera, ending in the fade to black.
	await _repair()
	if not running:
		return

	await _wait(black_hold_seconds)
	_finish()


## The return: Sophia's "Juli?!" (on the captions' own clock, `CaptionTracks.TOWER_RETURN`), and Juliana's head turns to the balcony door, hunting for her; the picture is cut to black (no fade) on the riser's climax (`BLACK_AT` on
## its clock), before anyone could come into view. Nothing of Sophia is ever in the picture; Juliana's answer is heard over the black.
func _arrival(run_id: int) -> void:
	# (Her first word waits behind the line she cries; the marker is at the first word.)
	await _until(run_id, 0.05)
	audio_event.emit(&"sophia_returns")
	await _until(run_id, CUT_TURN)
	if not running:
		return

	_turn_to_door(maxf(BLACK_AT - _clock_now(), 0.3))
	await _at(BLACK_AT)
	if not running:
		return
	_blackout()


## The last photograph's clock: seconds since the figure appeared, on the ending riser (`TowerCameraSequence.final_clock`); if there is none (a test, no reveal), the time since the throw began, from about 1 s.
func _clock_now() -> float:
	var heard: float = _sequence.final_clock() if _sequence != null and is_instance_valid(_sequence) else -1.0
	if heard >= 0.0:
		return heard
	return 1.0 + _run_clock


## Waits until the last photograph's clock reaches `t` (or the scene is no longer running).
func _at(t: float) -> void:
	while running and is_inside_tree() and _clock_now() < t:
		await get_tree().process_frame


## Waits until the captions' run has reached `seconds` (or is over or gone: the pictures never wait for lines that will not come).
func _until(run_id: int, seconds: float) -> void:
	while running and is_inside_tree():
		var at: float = CaptionManager.get_run_seconds(run_id)
		if at < 0.0 or at >= seconds:
			return

		await get_tree().process_frame


## The picture goes at once, with no fade: a lost moment.
func _blackout() -> void:
	_set_cover(1.0)
	_view_on = false
	audio_event.emit(&"memory_gap")


func _set_cover(alpha: float) -> void:
	if _fade_rect != null and is_instance_valid(_fade_rect):
		_fade_rect.modulate.a = alpha


## Her head turns, unhurried, from the window to the balcony door on the east wall, where the voice is: a plain turn of the view, no shake.
func _turn_to_door(seconds: float) -> void:
	if cinema == null or not is_instance_valid(cinema):
		return

	var from: Quaternion = _cinema_base.basis.get_rotation_quaternion()
	var eye: Vector3 = _cinema_base.origin
	var door: Vector3 = tower.to_global(Vector3(2.1, FALL_EYE.y + 0.25, UPPER_DOOR_Z)) - eye
	var to: Quaternion = Basis.looking_at(door, Vector3.UP).get_rotation_quaternion()
	var turn: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	turn.tween_method(
		func(t: float) -> void:
			if cinema != null and is_instance_valid(cinema):
				_cinema_base = Transform3D(Basis(from.slerp(to, t)), eye)
				cinema.global_transform = _cinema_base,
		0.0, 1.0, maxf(seconds - 0.1, 0.1)
	)


# ============================================================
# THE BROKEN CAMERA (a scene to be in, not a task)
# ============================================================

## The picture returns, after the black: she is on her knees by the broken camera, its loose pieces on the boards round it, and the two of them are talking. The conversation (`_dialogue`) begins in the black, with her
## first words, and runs by itself on its own clock; nothing the player does has any part in it. From the moment the picture is back the player may try to put the camera together, hurriedly, with E, or not: they take the loose pieces one by one (the one
## nearest the middle of the view, any order but the casing last) and each is put back in a way of its own, and none of them mends it:
##   - the lens housing (the cracked ring): twisted onto the lens in a hurry, it goes on crooked and the glass is as cracked as it was;
##   - the flash panel: pressed home, twice, quickly; it clicks in, and the body round it is still bent;
##   - the casing of the film compartment: she tries to close it, slowly now; it will not meet its edge, she pushes, it springs back, pushes again, and it does not close.
## One of them, all of them or none: the scene is the same. When the last line has been said (and a short quiet after it) the scene ends, whatever she is doing: what is in her hand stays in it, and the picture goes.
## At "Come here." she stops (no new piece is begun; whatever she was in the middle of finishes), the view settles and her hands go still.
func _repair() -> void:
	_make_prompt()
	# The black: a gap in her memory (the picture was cut off at the first sound of Sophia and is not given back for a long while). Near its end her first words are heard in it.
	var lead: float = clampf(first_line_lead_seconds, 0.0, gap_seconds)
	await _wait(gap_seconds - lead)
	if not running:
		return

	# The conversation begins in the black, and the picture comes back under her first words (neither is waited for by the other).
	_picture_back_after(lead)
	await _dialogue()
	_end_interaction()
	if not running:
		return

	await _fade_to(1.0, fade_out_seconds)


## `delay` seconds into her first words the picture starts to come back, slowly: she is on her knees by the broken camera, and the player's side of the scene begins (the fade is waited for by neither).
func _picture_back_after(delay: float) -> void:
	if delay > 0.0:
		await _wait(delay)
	if not running:
		return

	_place_view(REPAIR_EYE, REPAIR_AIM, REPAIR_FOV)
	# The camera she kneels to is lit from over it and beyond it, not from beside her eye.
	_polaroid.place_cinema_light(tower.to_global(REPAIR_EYE))
	_breath_amp = 0.006
	_breath_rate = 2.8
	_hand_shake = 1.0
	_ix_stop = false
	_press_flag = false
	_fade_to(0.0, return_fade_seconds)
	_interaction()


## The conversation, by its own clock, from her first words in the black (`_repair`): Juliana at first desperate to mend it, Sophia taking the words away from the camera and toward the two of them; her hands shake
## less as it goes. At "Come here." she stops.
func _dialogue() -> void:
	await _say("CAPTION_TOWER_RET_03", SPEAKER_JULIANA, 1.3)
	await _say("CAPTION_TOWER_RET_04", SPEAKER_SOPHIA, 1.0)
	_ease_hands(0.7)
	await _say("CAPTION_TOWER_RET_05", SPEAKER_JULIANA, 1.8)
	await _say("CAPTION_TOWER_RET_06", SPEAKER_SOPHIA, 1.6)
	await _wait(silence_seconds)
	await _say("CAPTION_TOWER_RET_07", SPEAKER_JULIANA, 1.4)
	_ease_hands(0.45)
	await _say("CAPTION_TOWER_RET_08", SPEAKER_SOPHIA, 1.0)
	await _wait(silence_seconds)
	await _say("CAPTION_TOWER_RET_09", SPEAKER_JULIANA, 1.2)
	await _wait(0.6)
	_ease_hands(0.25)
	await _say("CAPTION_TOWER_RET_10", SPEAKER_SOPHIA, 0.9)
	await _wait(silence_seconds)
	_begin_stopping()
	await _say("CAPTION_TOWER_RET_11", SPEAKER_SOPHIA, 1.1)
	await _wait(final_pause_seconds)


## Says one line and waits for it (and not for anything past the end of the memory).
func _say(key: String, speaker: String, seconds: float) -> void:
	if not running:
		return

	await CaptionManager.say_and_wait(key, seconds, speaker)


## Her hands shake `amount` as hard (0 to 1), easing there over a moment.
func _ease_hands(amount: float) -> void:
	if not running:
		return

	create_tween().tween_property(self, "_hand_shake", amount, 1.2).set_trans(Tween.TRANS_SINE)


## "Come here.": she stops. Nothing new is begun, the prompts go, her hands go still and the view settles, the head tipping to the side onto a shoulder, slowly, the breathing nearly gone (no shaking at all: the bob goes out
## quickly and the view is only tipped).
func _begin_stopping() -> void:
	if not running:
		return

	_ix_stop = true
	_take_mode = false
	_mark_on = false
	_wanted = ""
	_look_locked = true
	if _piece_held:
		audio_event.emit(&"camera_piece_released")
	audio_event.emit(&"juliana_comforted")
	var calm: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	calm.tween_property(self, "_breath_amp", 0.0, 0.8)
	calm.tween_property(self, "_hand_shake", 0.0, 1.0)
	calm.tween_property(self, "_cinema_offset", Vector3(0.09, -0.08, 0.03), 3.6)
	calm.tween_property(self, "_roll", -LEAN_ROLL_DEGREES, 3.6)
	calm.tween_property(self, "_look", Vector2(0.0, -3.0), 3.6)


## The end of the scene, whatever the player was doing: nothing more is begun and what is moving stops where it is (the picture goes with it, a moment later).
func _end_interaction() -> void:
	_ix_stop = true
	_take_mode = false
	_mark_on = false
	_wanted = ""
	for tween: Tween in _ix_tweens:
		if tween != null and tween.is_valid():
			tween.kill()
	_ix_tweens.clear()


## A tween of the player's side of the scene (so that the end can stop them all).
func _ix_tween() -> Tween:
	var tween: Tween = create_tween()
	_ix_tweens.append(tween)
	return tween


## The player's side: one piece after another for as long as they want to and the scene lasts. The casing is the last.
func _interaction() -> void:
	var remaining: Array[int] = [0, 1, 2]
	while not remaining.is_empty() and running and not _ix_stop:
		# (The casing is the last: it is what she cannot close.)
		var available: Array[int] = []
		for candidate: int in remaining:
			if candidate != 2 or remaining.size() == 1:
				available.append(candidate)
		var step: int = await _choose_piece(available)
		if step < 0 or _ix_stop:
			return

		remaining.erase(step)
		await _take_piece(step)
		if _ix_stop or not running:
			return

		if not await _ask_fit(step):
			return

		match step:
			0:
				await _fit_lens()
			1:
				await _fit_panel()
			2:
				await _fit_casing()


## The picture comes back in a new place: where she kneels (tower-local eye and the point it looks at), the hand-turning reset.
func _place_view(eye_local: Vector3, aim_local: Vector3, fov: float) -> void:
	if cinema == null or not is_instance_valid(cinema):
		return

	var eye: Vector3 = tower.to_global(eye_local)
	_cinema_base = Transform3D(Basis.looking_at(tower.to_global(aim_local) - eye, Vector3.UP), eye)
	_cinema_offset = Vector3.ZERO
	_look_locked = false
	_roll = 0.0
	_look = Vector2.ZERO
	cinema.fov = fov
	cinema.global_transform = _cinema_base
	_view_on = true


## Waits for the player to choose a piece to take (E): all of `available` (indices into `REPAIR_PIECES`) are marked and the one nearest the middle of the view is the one the prompt names and E takes. Returns it, or -1 if
## the scene has ended first.
func _choose_piece(available: Array[int]) -> int:
	if not running or _ix_stop:
		return -1

	_take_mode = true
	_candidates = available
	_mark_on = true
	_wanted = str((REPAIR_PIECES[_nearest_candidate()] as Array)[1])
	_press_flag = false
	while running and not _ix_stop and not _press_flag:
		await get_tree().process_frame
	_take_mode = false
	_mark_on = false
	if _ix_stop or not _press_flag:
		return -1

	_press_flag = false
	return _chosen


## The piece (of the candidates) that is nearest the middle of the view.
func _nearest_candidate() -> int:
	var best: int = _candidates[0]
	var best_distance: float = INF
	if cinema == null or not is_instance_valid(cinema):
		return best

	var middle: Vector2 = get_viewport().get_visible_rect().size * 0.5
	for step: int in _candidates:
		var world: Vector3 = _polaroid.pieces[int((REPAIR_PIECES[step] as Array)[0])].global_position
		if cinema.is_position_behind(world):
			continue
		var distance: float = cinema.unproject_position(world).distance_to(middle)
		if distance < best_distance:
			best_distance = distance
			best = step
	return best


## Waits for E on the lens (or the camera's body) where the piece in her hand goes. False if the scene ended first.
func _ask_fit(step: int) -> bool:
	return await _ask(str((REPAIR_PIECES[step] as Array)[2]), _seat_world(step))


## Waits for the player's E: `prompt` is shown (with a mark at `at`, in the world), and nothing else moves on until it is pressed. False if the scene ended first.
func _ask(prompt: String, at: Vector3) -> bool:
	if not running or _ix_stop:
		return false

	_wanted = prompt
	_mark_world = at
	_mark_on = true
	_press_flag = false
	while running and not _ix_stop and not _press_flag:
		await get_tree().process_frame
	_mark_on = false
	_wanted = ""
	if _ix_stop or not _press_flag:
		return false

	_press_flag = false
	return true


## The E key (the interaction): only does anything while something is asked of the player (and the scene is not ending).
func press_interact() -> void:
	if _wanted == "" or _ix_stop:
		return

	if _take_mode:
		_chosen = _nearest_candidate()
	_wanted = ""
	_press_flag = true


## Marks (a soft circle) on what the prompt is about, wherever it is on the screen: on every piece that can be taken (the nearest to the middle brighter, and named by the prompt), or on the one place a piece goes.
func _update_marks() -> void:
	if cinema == null or not is_instance_valid(cinema):
		return

	var targets: Array[Vector3] = []
	if _mark_on and not _ix_stop:
		if _take_mode:
			var nearest: int = _nearest_candidate()
			for step: int in _candidates:
				targets.append(_polaroid.pieces[int((REPAIR_PIECES[step] as Array)[0])].global_position)
			_wanted = str((REPAIR_PIECES[nearest] as Array)[1])
		elif _wanted != "":
			targets.append(_mark_world)
	for i: int in _marks.size():
		var mark: Control = _marks[i]
		if mark == null or not is_instance_valid(mark):
			continue

		var show: bool = i < targets.size() and not cinema.is_position_behind(targets[i])
		mark.visible = show
		if show:
			mark.position = cinema.unproject_position(targets[i]) - mark.size * 0.5
			mark.queue_redraw()


## Smooth random noise in -1..1 for channel `channel` at the speed `rate` (no repeating pattern: the channels are different places in one noise field).
func _n(channel: float, rate: float) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.frequency = 1.0
		_noise.seed = 7
	return _noise.get_noise_2d(_clock * rate, channel * 37.0)


## How hard her hand is shaking now (0 to 1): a nervous tremor that is always there, with surges (a breath, a sob) that come and go at no regular time, and sometimes a short, small flinch.
func _tremor_level() -> float:
	var surge: float = clampf((_n(1.0, 0.5) + 0.1) * 2.4, 0.0, 1.0)
	var flinch: float = clampf((_n(2.0, 1.7) - 0.62) * 5.0, 0.0, 1.0)
	return clampf(0.22 + 0.62 * surge * surge + 0.5 * flinch, 0.0, 1.0) * _hand_shake


## The tremor as a displacement in metres (`size` at full strength): fast fine jitter plus a slow drift, each axis its own noise.
func _tremor(size: float) -> Vector3:
	var level: float = _tremor_level()
	var fine: Vector3 = Vector3(_n(3.0, 9.0), _n(4.0, 9.5), _n(5.0, 7.0) * 0.5) * 0.55
	var drift: Vector3 = Vector3(_n(6.0, 1.1), _n(7.0, 0.9), _n(8.0, 0.8) * 0.5) * 0.9
	return (fine * level + drift * (0.3 + 0.4 * level)) * size * _hand_shake


## Where a piece is in her hand, in the view's frame (a slight tilt so that it reads; it shakes, more at times).
func _held_pose(shaking: bool) -> Transform3D:
	var shake: Vector3 = _tremor(0.005) if shaking else Vector3.ZERO
	var tilt: Basis = Basis(Vector3.UP, deg_to_rad(28.0)) * Basis(Vector3.RIGHT, deg_to_rad(-22.0))
	if shaking:
		var level: float = _tremor_level()
		tilt = tilt * Basis.from_euler(Vector3(_n(9.0, 6.0), _n(10.0, 5.5), _n(11.0, 6.5)) * deg_to_rad(5.0) * level)
	return Transform3D(tilt, RING_HELD + shake)


## Where the piece of this step goes on the camera (the world): the middle of its place.
func _seat_world(step: int) -> Vector3:
	return _polaroid.broken.to_global(PIECE_SEATS[step] as Vector3)


## The piece from the boards into her hand (quicker for the first, slower for the last: she is running out of hurry).
func _take_piece(step: int) -> void:
	_current = step
	_piece = _polaroid.pieces[int((REPAIR_PIECES[step] as Array)[0])]
	audio_event.emit(&"camera_piece_picked_up")
	_piece_held = false
	var from: Transform3D = _piece.global_transform
	var seconds: float = [0.45, 0.5, 0.85][step]
	var lift: Tween = _ix_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	lift.tween_method(
		func(t: float) -> void:
			if cinema == null or not is_instance_valid(cinema):
				return
			var to: Transform3D = cinema.global_transform * _held_pose(false)
			var raised: Transform3D = from.interpolate_with(to, t)
			raised.origin += Vector3.UP * sin(t * PI) * 0.03
			_piece.global_transform = raised,
		0.0, 1.0, seconds
	)
	await lift.finished
	_piece_held = true
	await _wait(0.12)


## The seat of the piece of this step on the camera, as a transform (the world), with `tilt` turned on the way and `offset` metres along the camera's own axes.
func _seat_transform(step: int, tilt: Basis = Basis.IDENTITY, offset: Vector3 = Vector3.ZERO) -> Transform3D:
	return _polaroid.broken.global_transform * Transform3D(Basis.IDENTITY, PIECE_SEATS[step] as Vector3) * Transform3D(tilt, offset)


## Moves the piece in her hand to `to` over `seconds` (it leaves her hand: the tremor is not on it now).
func _move_piece(to: Transform3D, seconds: float, ease_type: Tween.EaseType = Tween.EASE_IN_OUT) -> void:
	_piece_held = false
	var from: Transform3D = _piece.global_transform
	var move: Tween = _ix_tween().set_trans(Tween.TRANS_SINE).set_ease(ease_type)
	move.tween_method(func(t: float) -> void: _piece.global_transform = from.interpolate_with(to, t), 0.0, 1.0, seconds)
	await move.finished


## The lens housing: in a hurry, it is turned onto the lens like a screw (a quick quarter turn and a bit), and it goes on, but crooked and not home: the ring sits proud of the lens and the glass in it is as cracked as it was.
func _fit_lens() -> void:
	var step: int = 0
	await _move_piece(_seat_transform(step, Basis.IDENTITY, Vector3(0.0, 0.0, 0.035)), 0.5)
	var screw_from: Transform3D = _seat_transform(step, Basis.IDENTITY, Vector3(0.0, 0.0, 0.035))
	var home: Transform3D = _seat_transform(step, Basis(Vector3.RIGHT, deg_to_rad(-7.0)) * Basis(Vector3.UP, deg_to_rad(5.0)), Vector3(0.001, -0.002, 0.008))
	var turn: Tween = _ix_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	turn.tween_method(
		func(t: float) -> void:
			var place: Transform3D = screw_from.interpolate_with(home, t)
			place.basis = place.basis * Basis(Vector3.BACK, deg_to_rad(110.0) * t)
			place.origin += _tremor(0.002)
			_piece.global_transform = place,
		0.0, 1.0, 0.5
	)
	await turn.finished
	_piece.global_transform = home
	await _wait(0.25)
	audio_event.emit(&"repair_piece_partial")


## The flash panel: pressed home at once, and again (two quick presses with the heel of the hand), and it clicks in; it sits a little crooked in a body that is bent.
func _fit_panel() -> void:
	var step: int = 1
	await _move_piece(_seat_transform(step, Basis.IDENTITY, Vector3(0.0, 0.03, 0.0)), 0.42)
	for press: int in 2:
		await _move_piece(_seat_transform(step, Basis(Vector3.BACK, deg_to_rad(2.0 * float(press))), Vector3(0.0, 0.0, 0.0)), 0.09, Tween.EASE_IN)
		if press == 0:
			await _move_piece(_seat_transform(step, Basis.IDENTITY, Vector3(0.0, 0.012, 0.0)), 0.07, Tween.EASE_OUT)
	var home: Transform3D = _seat_transform(step, Basis(Vector3.BACK, deg_to_rad(5.0)) * Basis(Vector3.RIGHT, deg_to_rad(-4.0)), Vector3(0.0, -0.001, 0.0))
	await _move_piece(home, 0.08, Tween.EASE_IN)
	audio_event.emit(&"repair_piece_clicked")
	await _wait(0.25)


## The casing: slowly now, it is brought to its edge and pushed; it will not meet it; it springs back; she pushes again, harder and longer, and her hands shake with it; it does not close, and she lets it come away, back into her
## hand. It is the last thing she tries.
func _fit_casing() -> void:
	var step: int = 2
	var open: Basis = Basis(Vector3.RIGHT, deg_to_rad(-16.0))
	await _move_piece(_seat_transform(step, open, Vector3(0.0, 0.012, 0.012)), 0.9)
	# First push: it comes down to a hand's breadth of closing, stops, trembles, and springs back.
	await _move_piece(_seat_transform(step, Basis(Vector3.RIGHT, deg_to_rad(-7.0)), Vector3(0.0, 0.002, 0.003)), 0.7, Tween.EASE_IN)
	var jam: Tween = _ix_tween()
	jam.tween_method(func(_t: float) -> void: _piece.global_transform = _seat_transform(step, Basis(Vector3.RIGHT, deg_to_rad(-7.0)), Vector3(0.0, 0.002, 0.003) + _tremor(0.003)), 0.0, 1.0, 0.5)
	await jam.finished
	await _move_piece(_seat_transform(step, open, Vector3(0.0, 0.01, 0.01)), 0.25, Tween.EASE_OUT)
	await _wait(0.2)
	# Second push: slower, longer, and it still does not close.
	await _move_piece(_seat_transform(step, Basis(Vector3.RIGHT, deg_to_rad(-6.0)), Vector3(0.0, 0.001, 0.004)), 1.3, Tween.EASE_IN)
	var strain: Tween = _ix_tween()
	strain.tween_method(func(_t: float) -> void: _piece.global_transform = _seat_transform(step, Basis(Vector3.RIGHT, deg_to_rad(-6.0)), Vector3(0.0, 0.001, 0.004) + _tremor(0.004)), 0.0, 1.0, 0.8)
	await strain.finished
	audio_event.emit(&"repair_attempt_failed")
	# She lets it come away: back into her hand, and she stays with it.
	var away_from: Transform3D = _piece.global_transform
	var back: Tween = _ix_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	back.tween_method(func(t: float) -> void: _piece.global_transform = away_from.interpolate_with(cinema.global_transform * _held_pose(false), t) if cinema != null and is_instance_valid(cinema) else away_from, 0.0, 1.0, 0.7)
	await back.finished
	_piece_held = true


## The pose of a piece lying on the broken camera's floor (`at` in the camera's frame, turned `degrees`).
func _floor_pose(at: Vector3, degrees: Vector3) -> Transform3D:
	var turned: Basis = Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z)))
	return _polaroid.broken.global_transform * Transform3D(turned, at)


func _make_prompt() -> void:
	if _prompt_layer != null and is_instance_valid(_prompt_layer):
		return

	_prompt_layer = CanvasLayer.new()
	_prompt_layer.name = "TowerRepairPrompt"
	_prompt_layer.layer = 121
	_marks.clear()
	for i: int in 3:
		var mark: Control = RingMark.new()
		mark.visible = false
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.size = Vector2(96.0, 96.0)
		_prompt_layer.add_child(mark)
		_marks.append(mark)
	add_child(_prompt_layer)


## A soft circle that breathes in and out, drawn over what the prompt is about, with the game's own hand icon in it (the pieces are taken and put back by hand: the same icon the interaction marks use).
class RingMark extends Control:
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
		var centre: Vector2 = size * 0.5
		draw_arc(centre, 30.0 + 6.0 * pulse, 0.0, TAU, 48, Color(1.0, 0.95, 0.85, 0.35 + 0.4 * pulse), 2.0, true)
		InteractionReticle.draw_icon(self, InteractionReticle.KIND_HAND, centre, 13.0, 0.55 + 0.4 * pulse, size.y / 96.0)





# ============================================================
# THE THROW AND THE BREAKING
# ============================================================

## Her instinct: the head jerks up and round toward the thing she is throwing at (a little more than half the way: no shake, no roll).
func _recoil(movement: Object, player: Node3D, eyes: Camera3D) -> void:
	var to: Vector3 = player.global_basis.inverse() * (_polaroid.throw_target() - eyes.global_position)
	var yaw: float = float(movement.get("look_yaw"))
	var pitch: float = float(movement.get("look_pitch"))
	var yaw_to: float = yaw + wrapf(rad_to_deg(atan2(to.x, -to.z)) - yaw, -180.0, 180.0) * 0.6
	var pitch_to: float = lerpf(pitch, rad_to_deg(atan2(-to.y, Vector2(to.x, to.z).length())), 0.5)
	var recoil: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	recoil.tween_method(
		func(t: float) -> void:
			movement.set("look_yaw", lerpf(yaw, yaw_to, t))
			movement.set("look_pitch", lerpf(pitch, pitch_to, t)),
		0.0, 1.0, 0.3
	)


## Where the thrown camera meets the solid post: a ray from the camera to the throw's aim (the glass has no collision, the wood has).
func _impact_point(from: Vector3, player: Node3D) -> Dictionary:
	var aim: Vector3 = _polaroid.throw_target()
	var direction: Vector3 = (aim - from).normalized()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, aim + direction * 0.6)
	query.collide_with_areas = false
	if player is CollisionObject3D:
		query.exclude = [(player as CollisionObject3D).get_rid()]
	var hit: Dictionary = tower.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return {"point": aim, "normal": -direction}

	return {"point": hit["position"], "normal": hit["normal"]}


## The broken camera, off the post and back into the cabin to its landing place: a fixed arc (the post's face to the floor under gravity), turning as it goes, its loose pieces flying out to where they lie, then one little hop.
func _bounce(start: Vector3, _towards: Basis) -> void:
	var land: Vector3 = _landing_world().origin
	var final_basis: Basis = _landing_world().basis
	var seconds: float = bounce_seconds
	var vy: float = (land.y - start.y + 0.5 * 9.8 * seconds * seconds) / seconds
	var flight: Tween = create_tween()
	flight.tween_method(
		func(t: float) -> void:
			var time: float = t * seconds
			var position: Vector3 = Vector3(lerpf(start.x, land.x, t), start.y + vy * time - 4.9 * time * time, lerpf(start.z, land.z, t))
			var tumble: Basis = Basis(Vector3.RIGHT, (1.0 - t) * TAU * 1.1) * Basis(Vector3.UP, (1.0 - t) * 1.2)
			_polaroid.broken.global_transform = Transform3D(final_basis * tumble, position)
			_scatter_pieces(t),
		0.0, 1.0, seconds
	)
	await flight.finished
	_scatter_pieces(1.0)
	var hop: Tween = create_tween()
	hop.tween_property(_polaroid.broken, "global_position:y", land.y + hop_height, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(_polaroid.broken, "global_position:y", land.y, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await hop.finished
	_polaroid.broken.global_transform = _landing_world()


## The loose pieces go from the camera to where they lie (`t` 0 to 1), each on its own low arc.
func _scatter_pieces(t: float) -> void:
	var out: float = 1.0 - pow(1.0 - t, 2.0)
	for i: int in _polaroid.pieces.size():
		var piece: Node3D = _polaroid.pieces[i]
		var rest: Vector3 = _rests[i]
		var lifted: Vector3 = Vector3(0.0, 0.06, 0.0).lerp(rest, out)
		piece.position = lifted + Vector3.UP * sin(t * PI) * (0.1 + 0.04 * float(i))


## Where the broken camera lies (the world): the landing spot, a little turned, its front to where Juliana sits.
func _landing_world() -> Transform3D:
	return tower.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(16.0)), TowerPolaroid.LANDING_AT)


## The print drops from her hand and lies on the floor near the camera (face up), a picture and nothing to take.
func _drop_print() -> void:
	var card: DevelopingPrint = _sequence.print_card
	if card == null or not is_instance_valid(card):
		return

	card.reparent(tower, true)
	dropped_print = card
	_sequence.print_card = null
	var from: Transform3D = card.global_transform
	var rest: Transform3D = tower.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(24.0)) * Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(-0.42, 3.009, -0.5))
	var drop: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_method(func(t: float) -> void: card.global_transform = from.interpolate_with(rest, t), 0.0, 1.0, print_fall_seconds)


# ============================================================
# THE FALL AND THE SHOT ON THE FLOOR
# ============================================================

## A moment after the impact her feet go: the view drops to the floor, the flashlight out of her hand's reach, and stops.
func _fall_later(eyes: Camera3D, movement: Object, torch: Node) -> void:
	await _wait(fall_delay_seconds)
	audio_event.emit(&"juliana_falls")
	cinema = Camera3D.new()
	cinema.name = "TowerFloorCamera"
	cinema.attributes = eyes.attributes
	cinema.environment = eyes.environment
	cinema.near = eyes.near
	cinema.far = eyes.far
	cinema.fov = eyes.fov
	add_child(cinema)
	var from: Transform3D = Transform3D(eyes.global_basis.orthonormalized(), eyes.global_position)
	cinema.global_transform = from
	cinema.make_current()
	movement.set("scripted_fov", 0.0)
	if torch != null and is_instance_valid(torch):
		torch.call("set_scripted_light", false, 0.0)
	var low: Vector3 = tower.to_global(FALL_EYE)
	var aim: Vector3 = tower.to_global(FALL_AIM)
	var to: Transform3D = Transform3D(Basis.looking_at(aim - low, Vector3.UP), low)
	var from_q: Quaternion = from.basis.get_rotation_quaternion()
	var to_q: Quaternion = to.basis.get_rotation_quaternion()
	var back: Vector3 = -from.basis.z
	back.y = 0.0
	back = -back.normalized()
	var fov_from: float = eyes.fov
	# She loses her balance and goes down backward, onto her back, her eyes coming to rest toward the window: one movement, no shake. [time, how far across (0 to 1), how far down (0 to 1), a step back (metres, past the
	# straight line), head pitch (degrees, + up), roll (degrees), stiffness]: staggering back from the window, the head thrown back; the balance gone, the body twisting a little; the drop, faster and faster; the floor (she
	# stops there: no bounce); and the head coming round to the window as she props herself up.
	var keys: Array = [
		[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
		[0.35, 0.05, 0.03, 0.12, 5.0, 1.2, 1.0],
		[0.8, 0.18, 0.13, 0.24, 10.0, -2.0, 1.0],
		[1.2, 0.62, 0.7, 0.16, 7.0, -3.0, 1.0],
		[1.4, 0.93, 1.0, 0.04, 3.0, -1.6, 0.0],
		[1.75, 0.98, 1.0, 0.02, 1.4, -0.8, 0.6],
		[fall_seconds, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0],
	]
	var across_keys: Array = []
	var head_keys: Array = []
	for key: Array in keys:
		across_keys.append([key[0], Vector3(key[1], key[2], key[3]), key[6]])
		head_keys.append([key[0], Vector3(key[4], key[5], 0.0), key[6]])
	var across: GestureCurve = GestureCurve.make(across_keys)
	var head: GestureCurve = GestureCurve.make(head_keys)
	var fall: Tween = create_tween()
	fall.tween_method(
		func(t: float) -> void:
			if cinema == null or not is_instance_valid(cinema):
				return
			if t >= CLEAR_VIEW_AT:
				_hold_clear_view()
			var a: Vector3 = across.sample(t)
			var h: Vector3 = head.sample(t)
			var flat: Vector3 = from.origin.lerp(low, clampf(a.x, 0.0, 1.0))
			var position: Vector3 = Vector3(flat.x, lerpf(from.origin.y, low.y, a.y), flat.z) + back * a.z
			var basis: Basis = Basis(from_q.slerp(to_q, smoothstep(0.0, 1.0, clampf(a.x, 0.0, 1.0))))
			basis = basis * Basis(Vector3.RIGHT, deg_to_rad(h.x)) * Basis(Vector3.BACK, deg_to_rad(h.y))
			cinema.global_transform = Transform3D(basis, position)
			cinema.fov = lerpf(fov_from, 75.0, smoothstep(0.0, 1.2, t)),
		0.0, fall_seconds, fall_seconds
	)
	await fall.finished
	if cinema == null or not is_instance_valid(cinema):
		return
	cinema.global_transform = to
	_cinema_base = to
	_view_on = true
	_hold_clear_view()


## The floor view's plainer picture (`CLEAR_VIEW_AT`): the dream filter's vignette, fixed to the screen, out of the way of the small pool of light on the boards while the view is turned.
func _hold_clear_view() -> void:
	if _clear_view_held or not running:
		return
	var filter: Node = get_node_or_null(^"/root/DreamFilter")
	if filter != null and filter.has_method(&"hold_clear_view"):
		filter.call(&"hold_clear_view", self, false)
		_clear_view_held = true


## The usual picture back: at the end, in the black (`instant`), or at once if the scene goes.
func _release_clear_view(instant: bool) -> void:
	if not _clear_view_held:
		return
	_clear_view_held = false
	var filter: Node = get_node_or_null(^"/root/DreamFilter")
	if filter != null and filter.has_method(&"release_clear_view"):
		filter.call(&"release_clear_view", self, instant)


# ============================================================
# THE END
# ============================================================

func _finish() -> void:
	# (In the black: the dream filter's usual picture comes back unseen.)
	_release_clear_view(true)
	done = true
	SaveManager.set_state_value(STATE_SECTION, KEY_DONE, true)
	_sequence.cinematic_done = true
	completed.emit()
	if auto_restore:
		restore_player()


## Gives the player everything back after the black (and fades in): the camera of the eyes, the view and the controls, the flashlight as it was, the manual saving. The camera stays broken on the floor
## and the print where it fell; the sequence is not played again.
func restore_player() -> void:
	if not running:
		return

	_free_cinema()
	_release_clear_view(true)
	_polaroid.set_cinema_light(false)
	_view_on = false
	_piece_held = false
	_wanted = ""
	_sequence.print_card = null
	_sequence.release(false)
	running = false
	await _fade_to(0.0, fade_in_seconds)
	if _fade_layer != null and is_instance_valid(_fade_layer):
		_fade_layer.queue_free()
	_fade_layer = null
	if _prompt_layer != null and is_instance_valid(_prompt_layer):
		_prompt_layer.queue_free()
	_prompt_layer = null
	restored.emit()


func _free_cinema() -> void:
	if cinema != null and is_instance_valid(cinema):
		var eyes: Camera3D = _sequence.eyes
		if eyes != null and is_instance_valid(eyes) and eyes.is_inside_tree():
			eyes.make_current()
		cinema.queue_free()
	cinema = null


func _make_fade() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "TowerFade"
	_fade_layer.layer = 120
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color.BLACK
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.modulate.a = 0.0
	_fade_layer.add_child(_fade_rect)
	add_child(_fade_layer)


func _fade_to(alpha: float, seconds: float) -> void:
	if _fade_rect == null or not is_instance_valid(_fade_rect):
		return

	var fade: Tween = create_tween()
	fade.tween_property(_fade_rect, "modulate:a", alpha, maxf(seconds, 0.01))
	await fade.finished


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


## The camera breaking, once per throw, 3-D at the strike: played from just before the crack so that the crack is on this frame.
func _play_break(at: Vector3) -> void:
	if _break_played or not ResourceLoader.exists(BREAK_PATH):
		return
	_break_played = true
	var sound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	sound.name = "CameraBreak"
	sound.stream = load(BREAK_PATH) as AudioStream
	sound.volume_db = BREAK_DB
	sound.unit_size = 4.0
	sound.max_distance = 30.0
	tower.add_child(sound)
	sound.global_position = at
	sound.finished.connect(sound.queue_free)
	sound.play(BREAK_FROM)
	audio_event.emit(&"camera_break_sound")
