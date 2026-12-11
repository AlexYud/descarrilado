extends Node3D
class_name FigClearingSequence

## Orchestrates the fig tree clearing (script sequences 8 to 10): the album puzzle and the recorded memory, ONE directed sequence from the last
## photograph to the token.
##
## The reusable pieces (recorder, album, fire) only raise signals or do what they are told; every decision about what the clearing does lives
## here. Voice lines are captions until recorded audio exists (optional positional voice slots are ready), and the sounds are placeholders.
##
## Three photographs belong to the album, and nothing else stands in the way of it. Two are in the camp: the evening photograph on the memory table
## beside the album (Table A, `Scenery/CampTable`: the album, the recorder and the lantern stay on it) and Sophia's "Asleep" on the log table by the
## fire (Table B), beside the J & S lockbox (shut, 0412; the signal tower's key is in it: `FigClearingProps`). The third, the tower's window, is given at the
## wake-up (`FigTowerWakeUp`). On the North Trail the camp moves from site A to site B during the story (`ClearingSites`); nothing here depends on where it stands.
##
## The album is judged when every space is full: wrong, a short burst of static says it does not line up and the photographs stay to be
## moved; right, the sequence begins by itself (no second interaction) and the player holds still for all of it (`_hold_view`):
##   0. the last photograph registers (`last_photo_pause_seconds`), the album view is closed through its own path;
##   1. a cinematic camera low on the near side of Table A, framing the solved album, then one slow glide along the table to the recorder, whose
##      reels rewind, ending close on the recorder with the album and the lantern behind it (`album_shot`, `recorder_shot`);
##   2. the recorder plays the tape (`CaptionTracks.FIG_RECORDING`: Sophia asked to say the first camp's words again, and saying them; captions; an assigned clip on `recording_voice_player`
##      plays from the recorder), the camera pushing in very slowly, rain round it;
##   3. the camp's warm light holds through the last words (nothing fails while she speaks). At the tape's end the tape stops dead: its hiss cut clean (`_cut_hiss`), the reels still
##      with no clunk, and the forest round the camp hushed at once (`end_hush` in `hush_fall_seconds`, its own source of `OutdoorAmbience.set_hush`): a silence, the camp still lit,
##      for `silence_before_dark_seconds`;
##   4. then the light goes, quickly but smoothly (`light_collapse_seconds`, `_collapse_the_light`): the lantern on Table A (catching once on the way: one irregular flicker, no more),
##      the campfire (its light, its flames and its crackle) and the camera's fill, together. At the bottom they are out and the picture cuts to Juliana's own camera in the same frame
##      (a hard cut that the dark hides: her place unchanged, her look on Table A). No black screen, no hold in the dark and nothing added to it: the forest is as dark as it is;
##   5. `torch_after_cut_seconds` later her flashlight comes on, very weak and flickering (`torch_level`, `_flicker_level`), and the player has the view, the walking and the flashlight's
##      key back (stage SHADOW); the forest's sounds come back over `hush_return_seconds`. From the tape's end to her control is about a second, from the light's fall about half of one. Nothing turns
##      her, nothing is said, no objective is shown: a human shadow already sits on its bench at Table B with its back to her (`SeatedFigure`, the basic model as a shadow), a token in its hand over
##      the table, hard to see without the light. It stays there, however long she takes, wherever she goes, until the BEAM finds it (`_beam_on_the_shadow`: the light on, within `discover_distance`, a point of the
##      shadow within `discover_cone_degrees` of the beam's real direction, and nothing solid between the light and it) for `discover_hold_seconds` (her mind catching up);
##   6. then she is held (stage REVEAL): the head and the beam go to it in a moment (`discover_turn_seconds`, the lens punching in) and she stares at it for a second (`figure_hold_seconds`; the whole reveal is about two seconds);
##   7. it flickers out and the token falls onto the table, with a clink (no light is added anywhere: the flashlight is the only one);
##   8. the token lands and its mark is visible from where she stands (`Interactable.mark_notice_distance`), the light flickers back and the player has the view,
##      the controls and the flashlight (on or off, as it was) back.
## Table B is cleared of its thermos and lockbox when it is first off camera (`FigClearingProps.clear_log_table`).
##
## Stages: EXPLORING (photos to find; the recorder can be played by hand, `CampTapePlayer`) > FINALE (the last photograph, the camera over Table A) > RECORDING (Tape 3)
## > EMPTY_SEAT (the silence at the tape's end and the light's fall) > SHADOW (the player is free; the shadow waits to be found) > REVEAL (found: the stare, the token) > DONE.
## Saving is blocked from the last photograph until she has her view and her light back, and again from the finding to the token lying on the table. Saved: `fig_clearing_tape_done` once the tape is over and she is
## free (a game loaded then comes back to the dark camp, the shadow on its bench, the weak light: SHADOW again, nothing replayed), `fig_clearing_recording_done` once the token is down.

signal sequence_completed

enum Stage {
	EXPLORING,
	FINALE,
	RECORDING,
	EMPTY_SEAT,
	SHADOW,
	REVEAL,
	DONE,
}

const STATE_SECTION: StringName = &"puzzles"
const KEY_WHY_SAID: StringName = &"fig_clearing_why_said"
const KEY_RECORDING_DONE: StringName = &"fig_clearing_recording_done"
## The tape is over and the player is free in the dark, the shadow not yet found.
const KEY_TAPE_DONE: StringName = &"fig_clearing_tape_done"
## The forest's hush at the tape's end (`OutdoorAmbience.set_hush`: its own source, never mixed with the tower's or the camp's mood).
const HUSH_SOURCE: StringName = &"fig_finale_silence"

const LINE_WHY_THIS_PLACE: String = "CAPTION_JULIANA_WHY_THIS_PLACE"

@export_category("Puzzle")
@export var album: PhotoAlbum
@export var recorder: CassetteRecorder
## The campfire; it goes cold at the blackout.
@export var fire: CampfireFire
## The camp's props: Table B and its bench, the lantern.
@export var dressing: FigClearingProps

@export_category("The token and the figure")
## Juliana's Ficha (a Collectible scene). It lies on Table B at `token_landing()` once the sequence is over.
@export var ficha_scene: PackedScene
## The figure is the rigged basic model (`SeatedFigure.MODEL`); this is its scale (1.0 is the 1.83 m model).
@export var figure_scale: float = 0.95
## How far the figure sits towards the table from the middle of the bench's plank (metres), so that its knees go under the tabletop and the reaching arm bends.
@export var figure_forward: float = 0.04
## Where the figure sits and where the token falls, on Table B (metres): how far along the table from its middle the figure sits, which side of
## it holds the token (true: its left, the north side, which Table A sees), how far to that side the token is, how far in from the table's near
## edge (towards the middle) and how high over the tabletop the hand holds it.
@export var figure_along: float = -0.3
@export var token_on_left: bool = true
@export var token_side_offset: float = 0.24
@export var token_in_from_edge: float = 0.06
@export var token_hand_height: float = 0.07
## The quiet voice slot of the last line: it plays from the figure's head (this marker is placed there when the line is said).
@export var empty_seat: Node3D

@export_category("Voices (an empty stream = captions only)")
## Plays the recorded conversation (all of `FIG_RECORDING`) from the recorder, in step with its captions.
@export var recording_voice_player: AudioStreamPlayer3D
## A voice slot at the figure's place (unused: nothing is said there any more; kept for the scene's reference).
@export var seat_voice_player: AudioStreamPlayer3D

## The tapes played by hand at the recorder (`CampTapePlayer`): the first camp's (`CaptionTracks.FIG_TAPE_A`) and the altered camp's (`FIG_TAPE_B`). Empty: captions only. The finale's tape is `recording_voice_player`'s own stream.
@export var tape_a_voice: AudioStream
@export var tape_b_voice: AudioStream

@export_category("Recording")
@export var rain_player: AudioStreamPlayer

@export_category("Camera over Table A")
## The cinematic camera's lens (one lens for the whole take) and how it stands: over the album and, at the recorder, `height` above the focus
## and `back` towards the player (the same side of the table all through). The recorder pose is where the glide ends; the push-in ends at the
## closer pose.
@export var camera_fov: float = 56.0
## The shots are placed on the line from the recorder to the album (`along`, towards the album) and across it on the side the album reads to the right
## of the recorder from (`across`), as (along, across, up) from the focus, so that the camera sits low and to the side of the table looking across it. The
## album shot frames the album with the recorder at its left edge; the glide ends at the recorder shot (the recorder in the foreground, the album and the
## lantern behind it); the push-in ends at the closer one. The focus of each is the thing, shifted along the line.
@export var album_shot: Vector3 = Vector3(-0.38, 0.36, 0.38)
@export var album_focus_shift: float = -0.1
@export var recorder_shot: Vector3 = Vector3(-0.22, 0.24, 0.29)
@export var recorder_focus_shift: float = 0.1
@export var push_shot: Vector3 = Vector3(-0.18, 0.2, 0.25)
## A faint warm fill over Table A while the cinematic camera is on it, so that the recorder reads (the lantern alone leaves it dark). It dims with
## the lantern and goes with the camera; 0 turns it off.
@export var camera_fill_energy: float = 0.45

@export_category("Timing (seconds)")
## The last photograph registers before the album closes.
@export var last_photo_pause_seconds: float = 0.7
## Looking down at the album, then the glide to the recorder, the rewind (it starts this long before the glide ends) and how long it lasts.
@export var album_hold_seconds: float = 1.0
@export var glide_seconds: float = 4.0
@export var rewind_before_glide_end_seconds: float = 1.0
@export var rewind_seconds: float = 2.2
## The push-in goes on this long past the tape's end (it is all but still by then: it eases out).
@export var push_extra_seconds: float = 1.0
## The tape's end (2026-12-08, replacing the lantern's failing dips, the recorder's clunk and the 3.5 s on the dark recorder shot): the hiss stops dead, ramped over `hiss_cut_seconds` only so that
## the cut does not click; the forest is hushed to `end_hush` (0.35 is about 17 dB down: `OutdoorAmbience._hush_db`) in `hush_fall_seconds`; the warm light still burns for
## `silence_before_dark_seconds` of that silence, then falls to nothing in `light_collapse_seconds` (the cut to her view at the bottom); `torch_after_cut_seconds` later her light comes on and she is
## free, and the forest comes back over `hush_return_seconds`.
@export var hiss_cut_seconds: float = 0.03
@export_range(0.0, 1.0, 0.05) var end_hush: float = 0.35
@export var hush_fall_seconds: float = 0.25
@export var silence_before_dark_seconds: float = 0.45
@export var light_collapse_seconds: float = 0.45
@export var torch_after_cut_seconds: float = 0.1
@export var hush_return_seconds: float = 3.0
## The cue that starts at the beam's finding of the shadow, once (`_found`, which runs once): `placeholder_tension_string.mp3`, 3.68 s. Measured (RMS, 50 ms windows): its first 0.2 s are a near-silent
## lead-in (under -47 dB), it swells from there to its peak at 0.65-0.7 s, then dies away on its own (-30 dB at 1.0 s, -50 at 2.0, under -60 from 2.35 s). It is begun `tension_start_at` in (where the swell becomes
## audible, about -40 dB, under a `tension_fade_in` ramp so the seek cannot click), so its peak lands about 0.45 s after the finding, as her head and the lens have settled on the shadow; it is left to decay
## through the flicker and the token's fall, and when the player has control back (about 2 s after the finding, its own level then near -56 dB) what is left eases out over `tension_tail_seconds` (`_fade_tension`).
const TENSION_STREAM: AudioStream = preload("res://assets/audios/placeholder_tension_string.mp3")
@export var tension_db: float = -3.0
@export var tension_start_at: float = 0.2
@export var tension_fade_in: float = 0.04
@export var tension_tail_seconds: float = 0.7
## The finding (the player's): how far the light reaches the shadow (m), how far from the beam's real direction a point of it may be (degrees: forgiving), how long the beam must be on it (s, a little forgiving of a
## flicker or a twitch: it ebbs at twice the rate when off it), and how fast her head and the beam then go to it (s).
@export var discover_distance: float = 13.0
@export var discover_cone_degrees: float = 11.0
@export var discover_hold_seconds: float = 0.35
@export var discover_turn_seconds: float = 0.25
## Once found: her hands shake this much (degrees of the scared tremble) while the head and beam go to it and while she stares; the lens punches in to `stare_fov` (its usual is 75) in `zoom_in_seconds`, the
## picture smearing, and creeps on to `stare_fov_end` while she stares for `figure_hold_seconds`.
@export_range(0.0, 3.0, 0.05) var search_shake: float = 1.0
@export var stare_fov: float = 50.0
@export var stare_fov_end: float = 42.0
@export var zoom_in_seconds: float = 0.25
## The shadow lowers its head, slowly, when she first looks straight at it once it has been found (within `beam_notice_degrees` of its head): this many degrees, over `head_bow_seconds`.
@export var beam_notice_degrees: float = 14.0
@export var head_bow_degrees: float = 22.0
@export var head_bow_seconds: float = 1.4
@export var figure_hold_seconds: float = 1.0
## How long after the flashlight's flicker (which takes the shadow) the token starts to fall, how long it falls, and how long it lies before the light returns to normal. The whole of it, from the beam's finding to the player's control
## back, is about 2 s: the head settles on the shadow (`discover_turn_seconds`, 0.25), a short fixed stare (`figure_hold_seconds`, counted from the finding: to 1.0), the flicker that takes the shadow (0.34, gone by 1.35), the token's fall
## (0.03 + 0.3 + the clink's settle 0.11, landed at about 1.8) and, with no rest, the light's quick flicker back to normal (0.2: control back at about 2.0).
@export var token_delay_seconds: float = 0.03
@export var token_fall_seconds: float = 0.3
@export var landing_rest_seconds: float = 0.0
## The flashlight from the end of the last line to the end of the scene: very weak (this share of its usual strength) and never steady: a slow
## uneven wavering with sudden near-dark dropouts. It is the only light there.
@export_range(0.02, 1.0, 0.01) var torch_level: float = 0.12
## How far from the token its mark can be seen once it has landed.
@export var token_mark_extra_distance: float = 3.0
## How near the player must be to the album to be put into the sequence when the game is loaded with the album solved and the scene unfinished.
@export var resume_max_distance: float = 5.0

## Set when the player is not the node found by group "player".
@export var player: Node3D

var stage: Stage = Stage.EXPLORING

var _why_said: bool = false
var _recording_done: bool = false
var _ficha: Collectible = null
## The tension cue's player while it sounds.
var _tension: AudioStreamPlayer = null
## True while this sequence holds the player's manual save block.
var _holding_save_block: bool = false
## What the sequence holds of the player's (and gives back): the player, their view lock, their flashlight's own key lock and scripted flag.
var _held: Node3D = null
var _held_view_locked: bool = false
var _held_scripted_flashlight: bool = false
var _held_toggle_lock: bool = false
var _torch: Node = null
var _cinema: Camera3D = null
## What the scene's camera is focused on, from where to where (it moves with the shot): the subject is sharp and what is behind it blurred (`FocusBlur`).
var _focus_from: Vector3 = Vector3.ZERO
var _focus_to: Vector3 = Vector3.ZERO
var _has_focus: bool = false
var _cinema_fill: OmniLight3D = null
var _figure: SeatedFigure = null
var _held_flashlight_on: bool = false
## The light's fall at the tape's end (`_collapse_the_light`) and the hiss's cut while they run.
var _collapse: Tween = null
var _hiss_cut: Tween = null
## True while this sequence holds a hush of the forest (given back at the handoff, or when the scene goes).
var _hushed: bool = false
## The shadow has lowered its head (once).
var _head_bowed: bool = false
## She is staring at the shadow: the view and the beam tremble about `_stare_goal` (yaw, pitch).
var _staring: bool = false
var _stare_goal: Vector2 = Vector2.ZERO
## True while the flashlight flickers back to its normal strength at the end, and what the flashlight is left as when the view is given back.
var _returning_to_normal: bool = false
var _end_with_light_on: bool = false
## The flashlight's energy at the moment the shadow was taken (a test reads it: it must be dark then).
var _light_when_shadow_left: float = -1.0
## While true the flashlight is on, weak and flickering (see `_flicker_level`).
var _flickering: bool = false
var _flash_time: float = 0.0
## `_flash_time` when the figure came into view.
var _figure_shown_at: float = 0.0
## `_flash_time` when the beam found the figure and she began to stare.
var _focus_started_at: float = 0.0
var _zoom: Tween = null
## The sequence is running (so nothing else starts it again).
var _running: bool = false
## The recorder played by hand (made in `_ready`).
var tape_player: CampTapePlayer = null
## How long the beam has been on the shadow (the finding's clock).
var _discover_seen: float = 0.0


func _ready() -> void:
	_why_said = _read_flag(KEY_WHY_SAID)
	_recording_done = _read_flag(KEY_RECORDING_DONE)

	tape_player = CampTapePlayer.new()
	tape_player.name = "TapePlayer"
	add_child(tape_player)
	tape_player.setup(self, tape_a_voice, tape_b_voice)
	_connect_signals()
	_restore_stage()


## A sequence cut short (the clearing unloaded mid way) gives back what it holds, and only that.
func _exit_tree() -> void:
	_release_view()
	if _hushed:
		_hush_forest(0.0, -1.0)
	if _holding_save_block:
		_set_saving_blocked(false)


func _process(delta: float) -> void:
	_flash_time += delta
	if stage == Stage.SHADOW:
		_watch_for_the_shadow(delta)
	if _flickering and _torch != null and is_instance_valid(_torch):
		_torch.call("set_scripted_light", true, _flicker_level())
	if _staring and _held != null and is_instance_valid(_held):
		var shake: Vector2 = _tremble(_flash_time) * search_shake
		var eyes: Object = _held.get("movement_controller") as Object
		eyes.set("look_yaw", _stare_goal.x + shake.x * 0.12)
		eyes.set("look_pitch", _stare_goal.y + shake.y * 0.12)
		_aim_beam(_held, _stare_goal + shake * 0.5)
	if _figure != null and is_instance_valid(_figure) and _figure.visible and not _head_bowed and _held != null and is_instance_valid(_held):
		var look: Camera3D = (_held.get("movement_controller") as Object).get("camera") as Camera3D
		var to_head: Vector3 = (_figure.to_global(_figure.head_point) - look.global_position).normalized()
		if (-look.global_basis.z).dot(to_head) > cos(deg_to_rad(beam_notice_degrees)):
			_head_bowed = true
			_figure.lower_head(head_bow_degrees, head_bow_seconds)
	if _cinema_fill != null and is_instance_valid(_cinema_fill) and dressing != null:
		_cinema_fill.light_energy = camera_fill_energy * dressing.lantern_level


## The weak flashlight's strength now: `torch_level` wavering slowly and unevenly, and, a dozen times a second, a chance of a dropout to almost nothing.
func _flicker_level() -> float:
	var wave: float = 0.65 + 0.35 * sin(_flash_time * 11.3) * sin(_flash_time * 4.1 + 0.7)
	var raw: float = sin(floorf(_flash_time * 13.0) * 12.9898) * 43758.5453
	var gate: float = raw - floorf(raw)
	return torch_level * wave * (0.04 if gate > 0.8 else 1.0)


func _connect_signals() -> void:
	album.opened.connect(_on_album_opened)
	album.completed.connect(_on_album_completed)
	album.wrong_arrangement.connect(_on_album_wrong)


## Resumes from saved progress. A memory already seen is never replayed: the fire is cold ash, the camp is dark, Table B is clear and the Ficha
## lies on it unless it has been taken (the Collectible removes itself then). An album solved with the scene unfinished (a game left in the middle)
## begins the sequence when the player is next at the album, with nothing open.
## The finale is under way (from the last photograph to the end).
func is_running() -> bool:
	return _running


func _restore_stage() -> void:
	if _recording_done:
		_apply_finished_state()
		_place_ficha()
		stage = Stage.DONE
		return

	# Loaded after the tape, the shadow not yet found: the dark camp, the shadow on its bench, the weak light, the player free (nothing replayed).
	if _read_flag(KEY_TAPE_DONE):
		_running = true
		stage = Stage.SHADOW
		_resume_shadow.call_deferred()
		return

	# (The reels are still until a tape is played: `CampTapePlayer`, or the finale's.)
	if album.locked:
		_resume_when_ready.call_deferred()


func _apply_finished_state() -> void:
	fire.extinguish()
	if dressing != null:
		dressing.put_out_lights()
		dressing.clear_log_table()


func _resume_when_ready() -> void:
	while is_inside_tree() and stage == Stage.EXPLORING:
		if _can_start_here():
			_run_sequence(true)
			return
		await _wait(0.3)


## Whether the player may be taken into the sequence from where they are: free (no panel, dialogue or cutscene of another system) and near the album.
func _can_start_here() -> bool:
	var target: Node3D = _get_player()
	if target == null or not is_instance_valid(target):
		return false

	var movement: Object = target.get("movement_controller") as Object
	if movement == null or movement.get("camera") == null:
		return false

	for flag: String in ["view_locked", "cutscene_frozen", "dialogue_frozen", "modal_ui_open"]:
		if bool(target.get(flag)):
			return false

	var inspect: Object = target.get("inspect_controller") as Object
	if inspect != null and bool(inspect.call("is_open")):
		return false

	var inventory: Object = target.get("inventory_ui_controller") as Object
	if inventory != null and bool(inventory.call("is_inventory_open")):
		return false

	return (movement.get("camera") as Camera3D).global_position.distance_to(album.global_position) <= resume_max_distance


# ============================================================
# TRIGGERS AND ALBUM
# ============================================================

## Opening the album for the first time gives Juliana's first line.
func _on_album_opened() -> void:
	if stage != Stage.EXPLORING or _why_said:
		return

	_why_said = true
	_write_flag(KEY_WHY_SAID)
	CaptionManager.say(LINE_WHY_THIS_PLACE)


func _on_album_completed() -> void:
	_run_sequence(false)


## Every space is full and it is not right: a subtle burst of static, nothing else.
func _on_album_wrong() -> void:
	var glitch: AudioStreamPlayer = AudioStreamPlayer.new()
	glitch.stream = PlaceholderAudio.make_static_glitch()
	glitch.volume_db = -13.0
	add_child(glitch)
	glitch.finished.connect(glitch.queue_free)
	glitch.play()


# ============================================================
# THE SEQUENCE
# ============================================================

## The whole of it, from the last photograph to the token on the table. `resumed`: begun from a loaded game (no last photograph to register).
func _run_sequence(resumed: bool) -> void:
	if _running or stage >= Stage.FINALE:
		return

	_running = true
	stage = Stage.FINALE
	# A tape playing by hand stops at once, unheard: the recorder is the finale's now.
	if tape_player != null:
		tape_player.stop(true)
	var target: Node3D = _get_player()
	_set_saving_blocked(true)
	_hold_view(target)
	album.interaction_enabled = false

	# 0. The last photograph registers; the album view closes through its own path (the player is already held, so nothing can be walked away from).
	if not resumed:
		await _wait(last_photo_pause_seconds)
	if album.view != null and album.view.is_open():
		album.view.close()
	await get_tree().physics_frame

	# 1. Over the album, then to the recorder, in one take.
	_begin_cinema(target)
	var focus_album: Vector3 = _album_focus()
	var focus_recorder: Vector3 = _recorder_focus()
	var start: Transform3D = _cinema_pose(focus_album, album_shot)
	var arrival: Transform3D = _cinema_pose(focus_recorder, recorder_shot)
	var closer: Transform3D = _cinema_pose(focus_recorder, push_shot)
	_cinema.global_transform = start
	_focus_from = focus_album
	_focus_to = focus_recorder
	_has_focus = true
	_set_cinema_between(0.0, start, start)
	_cinema.make_current()
	# The Table B props are not needed any more and the camera cannot see them: they go now. The shadow is made now too (hidden, the token in its hand): building it takes a long
	# frame, which falls on this cut and the still shot over the album, and not on the fall of the light at the tape's end.
	if dressing != null:
		dressing.clear_log_table()
	_make_figure(target)
	await _wait(album_hold_seconds)

	recorder.stop_turning()
	var glide: Tween = create_tween()
	glide.tween_method(_set_cinema_between.bind(start, arrival), 0.0, 1.0, glide_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _wait(maxf(glide_seconds - rewind_before_glide_end_seconds, 0.0))
	recorder.rewind(rewind_seconds)
	await glide.finished
	await _wait(maxf(rewind_seconds - rewind_before_glide_end_seconds, 0.0))

	# 2. The conversation, the camera pushing in all the while and a little after (the recorder is what it is focused on).
	_focus_from = focus_recorder
	_focus_to = focus_recorder
	await _play_recording(arrival, closer)

	# 3. The tape's end: it stops dead (the hiss cut clean, the reels still with no clunk) and the forest is hushed at once; the camp's warm light still burns through that silence.
	stage = Stage.EMPTY_SEAT
	recorder.stop_turning(false)
	_cut_hiss()
	_hush_forest(end_hush, hush_fall_seconds)
	if _figure == null or not is_instance_valid(_figure):
		_make_figure(target)
	await _wait(silence_before_dark_seconds)

	# 4. The light goes, quickly but smoothly: the lantern (catching once), the fire and the fill together. At the bottom everything is out, and in the same frame the picture cuts to
	# Juliana's own view (her look on Table A, where it was): the dark hides the cut. Nothing is added to the dark: the forest is as dark as it is.
	await _collapse_the_light()
	fire.extinguish()
	fire.set_dim(0.0)
	fire.set_muffle(0.0)
	if dressing != null:
		dressing.put_out_lights()
	_cut_to_juliana(target)

	# 5. A moment later her flashlight comes on, very weak and flickering, and she is the player's again: nothing turns her to the shadow, which already sits on its bench, and the
	# forest's sounds come back slowly. The rest (6 to 8) waits for the beam to find it (`_found`).
	await _wait(torch_after_cut_seconds)
	_begin_search(target, true)
	_hush_forest(0.0, hush_return_seconds)


## The conversation, from the tape: rain round it, the camera pushing in. It ends on Sophia's "...você tá feliz." and a moment of tape with nothing on it; the camp's light stays as it
## is all through it.
func _play_recording(from: Transform3D, to: Transform3D) -> void:
	stage = Stage.RECORDING
	_play_rain(true)
	_start_voice(recording_voice_player)

	var length: float = _track_length(CaptionTracks.FIG_RECORDING)
	var push: Tween = create_tween()
	push.tween_method(_set_cinema_between.bind(from, to), 0.0, 1.0, length + push_extra_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await CaptionManager.play_scripted_and_wait(CaptionTracks.FIG_RECORDING)
	await _finish_voice(recording_voice_player)


## The flashlight flickers out and in and out again, and the shadow is gone the first time it is dark: when the light comes back there is nobody there.
func _flicker_the_shadow_away() -> void:
	_flickering = false
	var steps: Array = [[0.0, 0.07], [0.5, 0.04], [0.0, 0.1], [0.8, 0.03], [0.0, 0.1]]
	var removed: bool = false
	for step: Array in steps:
		_torch.call("set_scripted_light", float(step[0]) > 0.05, torch_level * float(step[0]))
		if not removed:
			removed = true
			_remove_figure()
			_light_when_shadow_left = float(_torch.get("light_energy"))
		await _wait(float(step[1]))
	_flickering = true


## The weak light flickers its way back to its normal strength (a few stutters, dark between, then steady and full), so that it returns to the
## player at full strength as if it had just caught.
func _flicker_to_normal() -> void:
	_returning_to_normal = true
	_flickering = false
	var steps: Array = [[0.0, 0.05], [0.5, 0.04], [0.0, 0.06], [1.0, 0.05]]
	for step: Array in steps:
		_torch.call("set_scripted_light", float(step[0]) > 0.01, float(step[0]))
		await _wait(float(step[1]))


## The tape's hiss stops dead, as no tape does: ramped over `hiss_cut_seconds` (heard as a cut, without the click of one), and left at its level for the next time.
func _cut_hiss() -> void:
	if rain_player == null or not rain_player.playing:
		return

	if _hiss_cut != null and _hiss_cut.is_valid():
		_hiss_cut.kill()
	_hiss_cut = create_tween()
	_hiss_cut.tween_method(func(gain: float) -> void: rain_player.volume_db = TAPE_HISS_DB + linear_to_db(maxf(gain, 0.0001)), 1.0, 0.0, maxf(hiss_cut_seconds, 0.01))
	_hiss_cut.tween_callback(func() -> void:
		rain_player.stop()
		rain_player.volume_db = TAPE_HISS_DB)


## The forest round the camp (`OutdoorAmbience`, through this sequence's own hush) taken down to `amount` (0: given back) in `seconds` (below 0: the ambience's own pace).
func _hush_forest(amount: float, seconds: float) -> void:
	if not is_inside_tree():
		return

	_hushed = amount > 0.0
	get_tree().call_group(OutdoorAmbience.GROUP, "set_hush", HUSH_SOURCE, amount, seconds)


## The camp's light goes, all of it together, quickly but smoothly: the lantern on Table A, the campfire (its light and flames by `CampfireFire.set_dim`, its crackle muffled and
## gone with them, `set_muffle`) and the camera's fill (it follows the lantern), over `light_collapse_seconds`. What is left falls as (1 - t)^2.2, which the eye sees as an even fall;
## the lantern catches once on the way (`_lantern_catch`): the only flicker. Pausing the game pauses it (a tween of this node). Returns when they are at nothing (not yet put out).
func _collapse_the_light() -> void:
	if _collapse != null and _collapse.is_valid():
		_collapse.kill()
	_collapse = create_tween()
	_collapse.tween_method(_set_light_left, 0.0, 1.0, maxf(light_collapse_seconds, 0.05))
	await _collapse.finished


func _set_light_left(t: float) -> void:
	var left: float = pow(1.0 - t, 2.2)
	if dressing != null:
		dressing.set_lantern_level(left * _lantern_catch(t))
	if fire != null and is_instance_valid(fire) and fire.is_lit:
		fire.set_dim(1.0 - left)
		fire.set_muffle(t)


## The lantern's one flicker on its way down: a quick dip (to a fifth of what is left at its deepest) and back, about a third of the way, some 70 ms long (four frames at 60 FPS).
func _lantern_catch(t: float) -> float:
	return 1.0 - 0.8 * maxf(1.0 - absf(t - 0.35) / 0.08, 0.0)


# ---- The cinematic camera ----------------------------------------------------------------------------------------

## A separate camera (its own lens), made once; the shots are placed on the table's line (`_shot_axis`), the same side of it all through.
func _begin_cinema(_target: Node3D) -> void:
	_free_cinema()
	_cinema = Camera3D.new()
	_cinema.name = "SequenceCamera"
	_cinema.fov = camera_fov
	add_child(_cinema)
	if camera_fill_energy > 0.0:
		_cinema_fill = OmniLight3D.new()
		_cinema_fill.name = "CinemaFill"
		_cinema_fill.light_color = Color(1.0, 0.8, 0.55)
		_cinema_fill.light_energy = camera_fill_energy
		_cinema_fill.omni_range = 2.2
		_cinema_fill.shadow_enabled = false
		add_child(_cinema_fill)
		_cinema_fill.global_position = _recorder_focus() + _shot_across() * 0.3 + Vector3.UP * 0.5


func _free_cinema() -> void:
	_has_focus = false
	if _cinema_fill != null and is_instance_valid(_cinema_fill):
		_cinema_fill.queue_free()
	_cinema_fill = null
	if _cinema != null and is_instance_valid(_cinema):
		_cinema.queue_free()
	_cinema = null


## The line the shots are placed on: from the recorder to the album, flat, and the way across it that puts the camera on the near side of the table.
func _shot_axis() -> Vector3:
	var along: Vector3 = album.global_position - recorder.global_position
	along.y = 0.0
	return along.normalized() if along.length() > 0.05 else Vector3.RIGHT


func _shot_across() -> Vector3:
	return _shot_axis().cross(Vector3.UP).normalized()


func _album_focus() -> Vector3:
	return album.global_position + Vector3(0.0, 0.04, 0.0) + _shot_axis() * album_focus_shift


## The recorder's cassette and reels, on the top of its case.
func _recorder_focus() -> Vector3:
	return recorder.global_position + Vector3(0.0, 0.07, 0.0) + _shot_axis() * recorder_focus_shift


## The camera at `offset` (along, across, up) from `focus`, looking at it.
func _cinema_pose(focus: Vector3, offset: Vector3) -> Transform3D:
	var origin: Vector3 = focus + _shot_axis() * offset.x + _shot_across() * offset.y + Vector3.UP * offset.z
	return Transform3D(Basis.looking_at(focus - origin, Vector3.UP), origin)


func _set_cinema_between(t: float, from: Transform3D, to: Transform3D) -> void:
	if _cinema != null and is_instance_valid(_cinema):
		_cinema.global_transform = Transform3D(from.basis.slerp(to.basis, t), from.origin.lerp(to.origin, t))
		if _has_focus:
			FocusBlur.focus_on(_cinema, _cinema.global_position.distance_to(_focus_from.lerp(_focus_to, t)))


# ---- Holding the player ------------------------------------------------------------------------------------------

## Takes the player's view, controls and flashlight (and remembers what was theirs): looking, walking, using things and the flashlight key
## are the sequence's from here, the flashlight held off (the external camera must not be lit by a beam from where she stands).
func _hold_view(target: Node3D) -> void:
	_held = target
	_held_view_locked = bool(target.get("view_locked"))
	_held_scripted_flashlight = bool(target.get("scripted_flashlight"))
	target.call("set_view_locked", true)
	target.set("scripted_flashlight", true)
	_torch = target.get("flashlight_controller") as Node
	if _torch != null:
		_held_toggle_lock = bool(_torch.get("toggle_locked"))
		_torch.set("toggle_locked", true)
		_held_flashlight_on = bool(_torch.get("flashlight_on"))
		_torch.call("begin_scripted_light")
		_torch.call("set_scripted_light", false, 0.0)


## Gives back only what `_hold_view` took: the view, the cameras, the flashlight (its own strength) and the key. The view is left where the
## sequence turned it; nothing is restored to what it was before.
func _release_view() -> void:
	_flickering = false
	_staring = false
	if _zoom != null and _zoom.is_valid():
		_zoom.kill()
	if _held != null and is_instance_valid(_held):
		var lens: Object = _held.get("movement_controller") as Object
		if lens != null:
			lens.set("scripted_fov", 0.0)
	_free_cinema()
	_remove_figure()
	if _torch != null and is_instance_valid(_torch):
		# The flashlight is back as the player had it (on or off) at its usual strength.
		_torch.set("scripted_keeps_key", false)
		_torch.set("scripted_aim_on", false)
		if _end_with_light_on:
			_torch.set("flashlight_on", true)
		_torch.call("set_scripted_light", _held_flashlight_on or _end_with_light_on, 1.0)
		_torch.call("end_scripted_light")
		_torch.set("toggle_locked", _held_toggle_lock)

	_torch = null
	if _held != null and is_instance_valid(_held):
		var movement: Object = _held.get("movement_controller") as Object
		if movement != null and movement.get("camera") != null and (movement.get("camera") as Camera3D).is_inside_tree():
			(movement.get("camera") as Camera3D).make_current()
		_held.set("scripted_flashlight", _held_scripted_flashlight)
		_held.call("set_view_locked", _held_view_locked)

	if _ficha != null and is_instance_valid(_ficha):
		_ficha.mark_while_held = false
	_held = null


## The hard cut, once the lamp is out, to Juliana's own camera at her own eye, her look on Table A (the look state is set, not only the camera, so that
## the first mouse movement cannot snap the view). The audio listener is the current camera's.
func _cut_to_juliana(target: Node3D) -> void:
	_free_cinema()
	var movement: Object = target.get("movement_controller") as Object
	_aim_at(target, movement, _table_a_point())
	(movement.get("camera") as Camera3D).make_current()


func _table_a_point() -> Vector3:
	return (album.global_position + recorder.global_position) * 0.5 + Vector3(0.0, 0.05, 0.0)


## Sets the player's look (yaw and pitch of the movement controller) to look from their eye at `point`.
func _aim_at(target: Node3D, movement: Object, point: Vector3) -> void:
	var angles: Vector2 = _look_angles(target, movement, point)
	var from_yaw: float = float(movement.get("look_yaw"))
	movement.set("look_yaw", from_yaw + wrapf(angles.x - from_yaw, -180.0, 180.0))
	movement.set("look_pitch", clampf(angles.y, -35.0, 75.0))


## Yaw and pitch (the movement controller's degrees) that look from the player's eye at `point`.
func _look_angles(target: Node3D, movement: Object, point: Vector3) -> Vector2:
	var eye: Vector3 = (movement.get("camera") as Camera3D).global_position
	var d: Vector3 = target.global_basis.inverse() * (point - eye)
	return Vector2(rad_to_deg(atan2(d.x, -d.z)), rad_to_deg(atan2(-d.y, Vector2(d.x, d.z).length())))


## A scared hand: the sum of a few sines, in degrees (as in the wagon's search).
func _tremble(t: float) -> Vector2:
	return Vector2(
		sin(t * 17.0) * 0.55 + sin(t * 9.3 + 1.3) * 0.7 + sin(t * 3.1) * 0.5,
		sin(t * 13.0 + 0.6) * 0.5 + cos(t * 7.1) * 0.6 + sin(t * 2.3 + 2.0) * 0.4
	)


## Points the flashlight along a view yaw and pitch (the movement controller's degrees, pitch positive down) in the world.
func _aim_beam(target: Node3D, angles: Vector2) -> void:
	if _torch == null or not is_instance_valid(_torch):
		return
	var level: Vector3 = Basis(Vector3.UP, -deg_to_rad(angles.x)) * Vector3.FORWARD
	var direction: Vector3 = level * cos(deg_to_rad(angles.y)) + Vector3.DOWN * sin(deg_to_rad(angles.y))
	_torch.set("scripted_aim_direction", target.global_basis * direction)


# ---- The shadow, found by the player ----------------------------------------------------------------------------

## The tape is over: the shadow sits on its bench (made now if it is not), the token in its hand, and the player has the view, the walking, the lens and the flashlight's key back; the light stays the weak one,
## flickering (`light_on`: switched on now, as at the end of the tape; a loaded game keeps it as it was saved). Saving is allowed again; the stage is SHADOW (saved) until the beam finds it.
func _begin_search(target: Node3D, light_on: bool) -> void:
	stage = Stage.SHADOW
	_write_flag(KEY_TAPE_DONE)
	_staring = false
	_discover_seen = 0.0
	if _figure == null or not is_instance_valid(_figure):
		_make_figure(target)
	if _figure != null:
		_show_the_figure()
	var movement: Object = target.get("movement_controller") as Object
	if movement != null:
		movement.set("scripted_fov", 0.0)
	if _torch != null and is_instance_valid(_torch):
		_torch.set("scripted_aim_on", false)
		_torch.set("toggle_locked", _held_toggle_lock)
		if light_on:
			_torch.set("flashlight_on", true)
		_sync_the_key()
	_flickering = true
	if _held != null and is_instance_valid(_held):
		_held.set("scripted_flashlight", _held_scripted_flashlight)
		_held.call("set_view_locked", _held_view_locked)
	_held = null
	_set_saving_blocked(false)


## A game loaded in SHADOW: the camp as the tape left it (the fire and the lights out, Table B cleared), the shadow on its bench, the weak flickering light taken over (as it was: on or off), the player free.
func _resume_shadow() -> void:
	var target: Node3D = _get_player()
	while is_inside_tree() and (target == null or not is_instance_valid(target) or (target.get("movement_controller") as Object) == null or target.get("flashlight_controller") == null):
		await _wait(0.2)
		target = _get_player()
	if not is_inside_tree() or stage != Stage.SHADOW:
		return
	album.interaction_enabled = false
	recorder.stop_turning(false)
	_apply_finished_state()
	_held = target
	_held_view_locked = bool(target.get("view_locked"))
	_held_scripted_flashlight = bool(target.get("scripted_flashlight"))
	_torch = target.get("flashlight_controller") as Node
	_held_toggle_lock = bool(_torch.get("toggle_locked"))
	_held_flashlight_on = bool(_torch.get("flashlight_on"))
	_torch.call("begin_scripted_light")
	_begin_search(target, false)


## Every frame of SHADOW: is the beam on the shadow? It must stay on it `discover_hold_seconds` (it ebbs at twice the rate when off it); then she has found it. Nothing counts while she cannot see (an inspection, the inventory, a panel).
func _watch_for_the_shadow(delta: float) -> void:
	_sync_the_key()
	var target: Node3D = _get_player()
	if target == null or not is_instance_valid(target) or _figure == null or not is_instance_valid(_figure):
		return
	var looking: bool = not (bool(target.get("modal_ui_open")) or bool(target.get("dialogue_frozen")) or bool(target.get("cutscene_frozen")))
	var inspect: Object = target.get("inspect_controller") as Object
	if inspect != null and bool(inspect.call("is_open")):
		looking = false
	if looking and _beam_on_the_shadow(target):
		_discover_seen += delta
	else:
		_discover_seen = maxf(_discover_seen - delta * 2.0, 0.0)
	if _discover_seen >= discover_hold_seconds:
		_found(target)


## The key switches the weak light on and off only while she can use it at all (she has the flashlight, its input is on, it was not locked): otherwise the weak light simply stays on, so that the
## shadow can always be found. Checked every frame of SHADOW (a loaded game may give the flashlight its input a moment later).
func _sync_the_key() -> void:
	if _torch == null or not is_instance_valid(_torch):
		return
	var can_switch: bool = not _held_toggle_lock and _torch.has_method("_can_toggle_flashlight") and bool(_torch.call("_can_toggle_flashlight"))
	if bool(_torch.get("scripted_keeps_key")) != can_switch:
		_torch.set("scripted_keeps_key", can_switch)
	if not can_switch and not bool(_torch.get("flashlight_on")):
		_torch.set("flashlight_on", true)


## Whether the flashlight's beam is on the shadow now: the light on (shown, with some strength), a point of the shadow (its head, its shoulders, its back) within `discover_distance` of it and within `discover_cone_degrees`
## of the beam's own direction (the light's -Z: where the beam really points, not the view), and nothing solid between the light and that point (a wall, a trunk, the tent: the ray from the light reaches it).
func _beam_on_the_shadow(target: Node3D) -> bool:
	var light: Light3D = _torch as Light3D
	if light == null or not is_instance_valid(light) or not light.is_visible_in_tree() or light.light_energy <= 0.0001:
		return false
	var from: Vector3 = light.global_position
	var beam: Vector3 = -light.global_basis.z.normalized()
	var cone: float = deg_to_rad(discover_cone_degrees)
	for point: Vector3 in shadow_points():
		var to: Vector3 = point - from
		var distance: float = to.length()
		if distance < 0.05 or distance > discover_distance:
			continue
		if beam.angle_to(to / distance) > cone:
			continue
		if _clear_between(from, point, target):
			return true
	return false


## The points of the shadow the beam can find: its head, its shoulders, the middle of its back (world). Empty when there is none.
func shadow_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	if _figure == null or not is_instance_valid(_figure):
		return points
	var head: float = _figure.head_point.y
	for drop: float in [0.0, 0.25, 0.45]:
		points.append(_figure.to_global(Vector3(_figure.head_point.x, head - drop, _figure.head_point.z)))
	return points


## For a test or a probe: turns `target`'s view (and so its beam) to the shadow's shoulders, as the mouse would. Does nothing when there is no shadow.
func point_view_at_shadow(target: Node3D) -> void:
	var point: Vector3 = shadow_point()
	var movement: Object = target.get("movement_controller") as Object if target != null else null
	if point == Vector3.INF or movement == null:
		return
	var aim: Vector2 = _look_angles(target, movement, point)
	var yaw_now: float = float(movement.get("look_yaw"))
	movement.set("look_yaw", yaw_now + wrapf(aim.x - yaw_now, -180.0, 180.0))
	movement.set("look_pitch", clampf(aim.y, -35.0, 75.0))


## Where to look to see the shadow (for a test or a probe): its shoulders.
func shadow_point() -> Vector3:
	var points: Array[Vector3] = shadow_points()
	return points[1] if points.size() > 1 else Vector3.INF


## Nothing solid between the light and `point` (the player's own body left out; anything within a hand's breadth of the point is the shadow's own place).
func _clear_between(from: Vector3, point: Vector3, target: Node3D) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, point)
	if target is CollisionObject3D:
		query.exclude = [(target as CollisionObject3D).get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return true
	return from.distance_to(hit["position"] as Vector3) >= from.distance_to(point) - 0.12


## The beam has found it: she is held, her head and the beam go to it at once (the lens punching in: the recognition), she stares, it flickers away, the token falls, and the player has everything back.
func _found(target: Node3D) -> void:
	if stage != Stage.SHADOW:
		return
	stage = Stage.REVEAL
	_start_tension()
	_set_saving_blocked(true)
	_held = target
	_held_view_locked = bool(target.get("view_locked"))
	_held_scripted_flashlight = bool(target.get("scripted_flashlight"))
	target.call("set_view_locked", true)
	target.set("scripted_flashlight", true)
	if _torch != null and is_instance_valid(_torch):
		# (The light is on: it found her. From here the key is the sequence's again.)
		_torch.set("scripted_keeps_key", false)
		_torch.set("toggle_locked", true)
	await _turn_to_the_shadow(target)

	# 6. She stares at the shadow for `figure_hold_seconds`, counted from the finding (the lens creeps in a little more, her hands trembling).
	_creep_zoom(target)
	await _wait(maxf(figure_hold_seconds - (_flash_time - _focus_started_at), 0.0))

	# 7. The flashlight flickers out and the shadow is gone when it comes back; the token falls. The string's climax was the stare: it dies away on its own from here (its recorded decay).
	await _flicker_the_shadow_away()
	await _wait(token_delay_seconds)
	await _drop_the_token(target)

	# 8. The token lies there; then the light flickers back to its normal strength and the player has the view, the controls and the flashlight again.
	if landing_rest_seconds > 0.0:
		await _wait(landing_rest_seconds)
	await _flicker_to_normal()
	_end_with_light_on = true
	_release_view()
	_fade_tension(tension_tail_seconds)
	_end_scene()


## The tension string, once, from the finding: it plays from `tension_start_at` (past the silent lead-in) under a short ramp and is not looped, and nothing starts it again (the stage guard in `_found` lets it
## run only once). It is a child of the sequence, so it goes with the clearing if the scene is left.
func _start_tension() -> void:
	if _tension != null and is_instance_valid(_tension):
		_tension.queue_free()

	_tension = AudioStreamPlayer.new()
	_tension.name = "ShadowTension"
	_tension.stream = TENSION_STREAM
	_tension.volume_db = -30.0 if tension_fade_in > 0.0 else tension_db
	add_child(_tension)
	var player_node: AudioStreamPlayer = _tension
	player_node.finished.connect(player_node.queue_free)
	player_node.play(clampf(tension_start_at, 0.0, maxf(TENSION_STREAM.get_length() - 0.5, 0.0)))
	if tension_fade_in > 0.0:
		create_tween().tween_property(player_node, "volume_db", tension_db, tension_fade_in)


## What is left of the cue (its tail) eases out over `seconds` (slow at first, so the decay is not cut) and the player goes: it does not run on far into the player's control, and a second call only ever shortens it.
func _fade_tension(seconds: float) -> void:
	if _tension == null or not is_instance_valid(_tension) or not _tension.playing:
		return
	if _tension.has_meta(&"fading") and seconds >= float(_tension.get_meta(&"fading")):
		return
	_tension.set_meta(&"fading", seconds)

	var player_node: AudioStreamPlayer = _tension
	var fade: Tween = create_tween()
	fade.tween_property(player_node, "volume_db", -60.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fade.tween_callback(player_node.queue_free)


## Her head and the beam go to the shadow in `discover_turn_seconds` (a short ease out, trembling), and the stare begins (its clock, the lens's punch, the unease).
func _turn_to_the_shadow(target: Node3D) -> void:
	var movement: Object = target.get("movement_controller") as Object
	var angles: Vector2 = _look_angles(target, movement, _reveal_point())
	var start: Vector2 = Vector2(float(movement.get("look_yaw")), float(movement.get("look_pitch")))
	var goal: Vector2 = Vector2(start.x + wrapf(angles.x - start.x, -180.0, 180.0), clampf(angles.y, -35.0, 75.0))
	if _torch != null and is_instance_valid(_torch):
		_torch.set("scripted_aim_speed", 2.5)
		_torch.set("scripted_aim_on", true)
	_begin_staring(movement)
	var turn: Tween = create_tween()
	turn.tween_method(
		func(t: float) -> void:
			var q: float = 1.0 - pow(1.0 - t, 3.0)
			var head: Vector2 = start.lerp(goal, q)
			var shake: Vector2 = _tremble(_flash_time) * search_shake
			_aim_beam(target, head + shake * 0.5)
			movement.set("look_yaw", head.x + shake.x * 0.12)
			movement.set("look_pitch", head.y + shake.y * 0.12),
		0.0, 1.0, maxf(discover_turn_seconds, 0.05)
	)
	await turn.finished
	movement.set("look_yaw", goal.x)
	movement.set("look_pitch", goal.y)
	_stare_goal = goal
	_staring = true


## The mind catches up: the stare begins (its time is counted from now) and the lens snaps in a little.
func _begin_staring(movement: Object) -> void:
	_focus_started_at = _flash_time
	_zoom_to(movement, stare_fov, zoom_in_seconds, Tween.TRANS_EXPO, Tween.EASE_OUT)
	var filter: Node = get_node_or_null("/root/HorrorFilter")
	if filter != null and filter.has_method("pulse_unease"):
		filter.call("pulse_unease", 0.9, 2.4)


## While she stares the lens creeps in a little more.
func _creep_zoom(target: Node3D) -> void:
	var movement: Object = target.get("movement_controller") as Object
	_zoom_to(movement, stare_fov_end, maxf(figure_hold_seconds, 0.1), Tween.TRANS_SINE, Tween.EASE_IN_OUT)


## Moves the lens (the player movement controller follows `scripted_fov` smoothly); 0 gives it back.
func _zoom_to(movement: Object, fov: float, seconds: float, transition: Tween.TransitionType, ease_type: Tween.EaseType) -> void:
	if _zoom != null and _zoom.is_valid():
		_zoom.kill()
	var start: float = float(movement.get("scripted_fov"))
	if start <= 0.0:
		start = 75.0
	_zoom = create_tween().set_trans(transition).set_ease(ease_type)
	_zoom.tween_method(func(value: float) -> void: movement.set("scripted_fov", value), start, fov, seconds)


## The shadow comes into view with the token in its hand.
func _show_the_figure() -> void:
	_figure.visible = true
	_figure_shown_at = _flash_time
	if _ficha != null and is_instance_valid(_ficha):
		_ficha.visible = true





## What the view is on at the reveal: the figure's shoulders and the tabletop beside it, where the token will land.
func _reveal_point() -> Vector3:
	var shoulders: Vector3 = _figure.to_global(Vector3(0.0, _figure.head_point.y - 0.25, 0.0))
	return shoulders.lerp(token_landing(), 0.45)


# ---- Table B: the figure, the token ------------------------------------------------------------------------------

## The table's frame, and where the token lies on it in the end: on the tabletop, `token_side_offset` to the side the token is held on from where
## the figure sits, `token_in_from_edge` in from the near edge.
func token_landing() -> Vector3:
	var table: Transform3D = dressing.log_table.global_transform
	var side: float = 1.0 if token_on_left else -1.0
	return table * Vector3(figure_along, FigClearingProps.TABLE_TOP_Y + 0.003, FigClearingProps.TABLE_DEPTH * 0.5 - token_in_from_edge)\
		+ _figure_frame_left() * side * token_side_offset


## Where the figure sits (on the bench, `figure_along` along it) and which way it faces (to the table's middle), as a transform.
func _figure_frame() -> Transform3D:
	var bench: Transform3D = dressing.log_bench.global_transform
	# The table is on the bench's -Z side.
	var seat: Vector3 = bench * Vector3(figure_along, FigClearingProps.BENCH_SEAT_Y, -figure_forward)
	var toward: Vector3 = dressing.log_table.global_position - seat
	toward.y = 0.0
	return Transform3D(Basis(Vector3.UP, atan2(toward.x, toward.z)), Vector3(seat.x, bench.origin.y, seat.z))


## The figure's left, in the world (flat).
func _figure_frame_left() -> Vector3:
	return _figure_frame().basis * Vector3.RIGHT


## Builds the figure on the bench, hidden, in the black (before the beam is anywhere near): sitting there, back to Juliana, the token in a hand
## over the tabletop. The Ficha is made in the same moment (not part of the figure, so that hiding the figure cannot hide it), held in the hand
## and not yet to be taken.
func _make_figure(_target: Node3D) -> void:
	_remove_figure()
	_head_bowed = false
	if dressing == null or dressing.log_bench == null:
		return

	var frame: Transform3D = _figure_frame()
	var landing: Vector3 = token_landing()
	var hold_world: Vector3 = landing + Vector3.UP * token_hand_height
	_figure = SeatedFigure.new()
	_figure.name = "SeatedFigure"
	_figure.visible = false
	# In the tree first: a skeleton posed out of the tree shows its rest (T) pose when it enters it.
	add_child(_figure)
	_figure.build(FigClearingProps.BENCH_SEAT_Y, figure_scale, {
		"token_hand": "Left" if token_on_left else "Right",
		"hold": frame.affine_inverse() * hold_world,
		"rest": Vector3((-0.2 if token_on_left else 0.2), FigClearingProps.BENCH_SEAT_Y + 0.12, 0.25),
	})
	_figure.global_transform = frame
	_figure.set_ground(frame.origin.y)
	# The token, in the hand.
	var ficha: Collectible = _make_ficha()
	if ficha != null:
		ficha.pickup_enabled = false
		ficha.global_transform = _held_token_pose()
		ficha.visible = false


## The token as the hand holds it: over the tabletop at the hold point, tilted a little, as a thumb and finger have it.
func _held_token_pose() -> Transform3D:
	var landing: Transform3D = _token_resting_pose()
	return Transform3D(landing.basis * Basis(Vector3.RIGHT, deg_to_rad(28.0)) * Basis(Vector3.FORWARD, deg_to_rad(12.0)), landing.origin + Vector3.UP * token_hand_height)


## The token flat and face up at its landing place.
func _token_resting_pose() -> Transform3D:
	var yaw: float = deg_to_rad(FigClearingProps.TABLE_YAW + 90.0)
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, deg_to_rad(-90.0)), token_landing())


func _remove_figure() -> void:
	if _figure != null and is_instance_valid(_figure):
		_figure.visible = false
		_figure.queue_free()
	_figure = null


## A Ficha of the real kind, on Table B at its resting pose; null if it was made already.
func _make_ficha() -> Collectible:
	if ficha_scene == null or dressing == null or dressing.log_table == null or _ficha != null:
		return null

	_ficha = ficha_scene.instantiate() as Collectible
	add_child(_ficha)
	_ficha.global_transform = _token_resting_pose()
	return _ficha


## Puts Juliana's Ficha on Table B at once, unless she has taken it (the Collectible removes itself then).
func _place_ficha() -> void:
	_make_ficha()


## The token falls from the hand to the tabletop (a fixed tween: no physics), turning flat as it goes, with one clink and one small settle. Then
## it can be taken, and its mark reaches as far as Juliana's eyes.
func _drop_the_token(target: Node3D) -> void:
	var ficha: Collectible = _ficha
	if ficha == null or not is_instance_valid(ficha):
		return

	var start: Transform3D = ficha.global_transform
	var final: Transform3D = _token_resting_pose()
	var fall: Tween = create_tween()
	fall.tween_method(
		func(t: float) -> void:
			var down: float = t * t
			var flat: float = 1.0 - pow(1.0 - t, 2.0)
			ficha.global_transform = Transform3D(start.basis.slerp(final.basis, flat), start.origin.lerp(final.origin, down)),
		0.0, 1.0, token_fall_seconds
	)
	await fall.finished
	if not is_instance_valid(ficha):
		return

	_play_clink(final.origin)
	var settle: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	settle.tween_property(ficha, "global_position:y", final.origin.y + 0.012, 0.05).set_ease(Tween.EASE_OUT)
	settle.tween_property(ficha, "global_position:y", final.origin.y, 0.06).set_ease(Tween.EASE_IN)
	await settle.finished
	if not is_instance_valid(ficha):
		return

	ficha.global_transform = final
	# Now it is a thing to take: its mark (not its reach) shows from where she stands.
	var movement: Object = target.get("movement_controller") as Object
	var eye: Vector3 = (movement.get("camera") as Camera3D).global_position
	ficha.pickup_enabled = true
	ficha.mark_notice_distance = eye.distance_to(final.origin) + token_mark_extra_distance
	ficha.mark_while_held = true


## One localized metallic clink at `at`.
func _play_clink(at: Vector3) -> void:
	var sound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	sound.stream = PlaceholderAudio.make_metal_clink()
	sound.volume_db = -8.0
	sound.unit_size = 3.0
	sound.max_distance = 18.0
	add_child(sound)
	sound.global_position = at
	sound.finished.connect(sound.queue_free)
	sound.play()


## The last voice slot is placed at the figure's head, where the line comes from.
func _place_voice_at_figure() -> void:
	if empty_seat != null and _figure != null:
		empty_seat.global_position = _figure.to_global(_figure.head_point)


## The scene is over and the token is down: the state is saved as done, and only then may the player save again.
func _end_scene() -> void:
	_recording_done = true
	_write_flag(KEY_RECORDING_DONE)
	album.interaction_enabled = true
	stage = Stage.DONE
	_running = false
	_set_saving_blocked(false)
	sequence_completed.emit()


# ============================================================
# HELPERS
# ============================================================

## The length of a caption track: the end of its last cue.
func _track_length(track: StringName) -> float:
	var last: float = 0.0
	for cue: Dictionary in CaptionTracks.get_cues(track):
		last = maxf(last, float(cue["end"]))
	return last


## The soft filtered-noise bed that runs under Tape 3 (the rain loop) and, from `CampTapePlayer`, under Tapes 1 and 2: one stream (`PlaceholderAudio.make_rain_loop`) and one level, so that
## the three recordings sound like the same old cassette.
const TAPE_HISS_DB: float = -16.0


func _play_rain(enabled: bool) -> void:
	if rain_player == null:
		return

	if enabled:
		rain_player.stream = PlaceholderAudio.make_rain_loop()
		rain_player.volume_db = TAPE_HISS_DB
		rain_player.play()
	else:
		rain_player.stop()


## Plays a voice clip if one is assigned. With none, the captions alone carry the line.
func _start_voice(voice: AudioStreamPlayer3D) -> void:
	if voice != null and voice.stream != null:
		voice.play()


## Waits for a voice clip that is still playing after its captions, but never longer than the clip itself: a player with
## no stream, or one that has stopped, is not waited for.
func _finish_voice(voice: AudioStreamPlayer3D) -> void:
	if voice == null or voice.stream == null:
		return

	var left: float = voice.stream.get_length() + 0.25
	while is_instance_valid(voice) and voice.playing and left > 0.0:
		await _wait(0.1)
		left -= 0.1


func _set_saving_blocked(blocked: bool) -> void:
	_holding_save_block = blocked
	var target: Node = _get_player()
	if target != null and is_instance_valid(target) and target.has_method("set_manual_save_blocked"):
		target.call("set_manual_save_blocked", blocked)


func _get_player() -> Node3D:
	if player != null:
		return player

	if not is_inside_tree():
		return null

	return get_tree().get_first_node_in_group(&"player") as Node3D


func _wait(seconds: float) -> void:
	# Not "process always": the pause menu also pauses the sequence.
	await get_tree().create_timer(seconds, false).timeout


func _read_flag(key: StringName) -> bool:
	return bool(SaveManager.get_state_value(STATE_SECTION, key, false))


func _write_flag(key: StringName) -> void:
	SaveManager.set_state_value(STATE_SECTION, key, true)
