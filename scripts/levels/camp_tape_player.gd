extends Node
class_name CampTapePlayer

## The camp's cassette recorder, played by hand (`Props/CassetteRecorder` on Table A; the camp is one scene that `ClearingSites` puts at site A or B). E plays the tape; E again
## stops it. The player is never held: they can walk about while it plays. Which tape it is depends only on the saved story (`current_tape`), never on where the camp stands:
##   - the camp as it first is (Clearing A): `CaptionTracks.FIG_TAPE_A`, the two of them looking through photographs;
##   - the altered camp (after the loop or the switch to B, until the tower's wake-up: `AlteredClearing.is_altered_state`): `FIG_TAPE_B`, what came after it on the tape;
##   - the camp after the tower: nothing by hand. Its tape is the album's finale (`FigClearingSequence`), which plays by itself; the recorder offers nothing then, nor once the
##     finale has begun or is over.
## Both are optional: nothing in the story waits for them, and nothing is saved.
##
## What is heard: the tape's voices from the recorder's own 3-D `VoicePlayer` (a stream per tape, `FigClearingSequence.tape_a_voice` / `tape_b_voice`; with none, the tape is captions
## only, timed by hand in `CaptionTracks`), the machine's motor (the waiting shed's player's running loop, `TapePlayerSounds`, quiet, from the recorder), the tape's hiss (the same soft noise bed at the same level as the finale's Tape 3 runs on,
## `FigClearingSequence.TAPE_HISS_DB`, from the recorder too: it starts with the tape, runs under the voices and the silences between them, and goes with the tape's stop; it never runs
## together with the finale's own), the recorder's click to start and clunk to stop, its reels turning while it plays.
##
## What is read: the tape's lines as the captions' background line (`CaptionManager.set_background_caption`): they run on the tape's own clock (the voice's playback position when there
## is one), and anything said in the present (Juliana's own lines, a scene's dialogue) takes the panel while it lasts without the tape losing its place. They are shown only within
## `CAPTION_RANGE` of the recorder (farther, the tape is still heard, fainter, but not followed); a stopped tape clears its line.
##
## The tape stops by itself at its end, or at once (without its clunk) when the story moves the camp on under it (the switch to B, the alteration, the wake-up) or the finale begins;
## and when the camp leaves the tree. A tape is always started from its beginning.

signal tape_started(tape: StringName)
signal tape_stopped(tape: StringName, finished: bool)

const TAPE_A: StringName = &"a"
const TAPE_B: StringName = &"b"
## The tapes' caption tracks.
const TRACKS: Dictionary = {TAPE_A: CaptionTracks.FIG_TAPE_A, TAPE_B: CaptionTracks.FIG_TAPE_B}
const PROMPT_PLAY: String = "PROMPT_PLAY_TAPE"
const PROMPT_STOP: String = "PROMPT_STOP_TAPE"
## The tape's lines are followed (captioned) within this distance of the recorder (metres, from the player's eyes). The voice itself carries farther, fainter (`VoicePlayer`).
const CAPTION_RANGE: float = 10.0
## The machine's motor under the voices: its level and how far it carries.
const MOTOR_DB: float = -20.0
const MOTOR_UNIT_SIZE: float = 0.8
const MOTOR_MAX_DISTANCE: float = 9.0
## The hiss carries as far as the voice does (`VoicePlayer`: 2.5 m of full level, 16 m of reach), so it is the finale's level close to the recorder and fades with the voice.
const HISS_UNIT_SIZE: float = 2.5
const HISS_MAX_DISTANCE: float = 16.0
const HISS_FADE_SECONDS: float = 0.2
## The interaction's box on the recorder (its own frame): a little bigger than the machine, so that it is easy to aim at on the table.
const AREA_SIZE: Vector3 = Vector3(0.3, 0.2, 0.24)
const AREA_OFFSET: Vector3 = Vector3(0.0, 0.07, 0.0)
## While a tape is heard, and `QUIET_AFTER` seconds after it stops, Juliana's own lines (her unease, the wait by the fire, the page in B, what she says on looking at things) are held back: the recordings speak for themselves
## (`tape_holds_lines`). The finale's tape (Tape 3) holds them too.
const GROUP: StringName = &"camp_tape_player"
const QUIET_AFTER: float = 4.0

var sequence: FigClearingSequence = null
var recorder: CassetteRecorder = null
var voice: AudioStreamPlayer3D = null
var streams: Dictionary = {}
## The tape playing now (empty: none).
var playing: StringName = &""
var interactable: CampInteractable = null

var _clock: float = 0.0
var _motor: AudioStreamPlayer3D = null
var _hiss: AudioStreamPlayer3D = null
var _hiss_fade: Tween = null
var _line: String = ""
var _quiet_left: float = 0.0


## Sets it up on the camp's recorder: `tape_a` / `tape_b` are the voices (null: captions only).
func setup(owner_sequence: FigClearingSequence, tape_a: AudioStream, tape_b: AudioStream) -> void:
	add_to_group(GROUP)
	sequence = owner_sequence
	recorder = owner_sequence.recorder
	voice = owner_sequence.recording_voice_player
	streams = {TAPE_A: tape_a, TAPE_B: tape_b}
	TapePlayerSounds.prepare()
	interactable = CampInteractable.new()
	interactable.name = "TapeButton"
	interactable.prompt_text = PROMPT_PLAY
	interactable.icon_kind = &"hand"
	interactable.area_size = AREA_SIZE
	interactable.area_offset = AREA_OFFSET
	interactable.condition = _can_use
	recorder.add_child(interactable)
	interactable.used.connect(_on_used)
	_motor = AudioStreamPlayer3D.new()
	_motor.name = "TapeMotor"
	_motor.volume_db = MOTOR_DB
	_motor.unit_size = MOTOR_UNIT_SIZE
	_motor.max_distance = MOTOR_MAX_DISTANCE
	recorder.add_child(_motor)
	_motor.position = AREA_OFFSET
	_hiss = AudioStreamPlayer3D.new()
	_hiss.name = "TapeHiss"
	_hiss.stream = PlaceholderAudio.make_rain_loop()
	_hiss.volume_db = FigClearingSequence.TAPE_HISS_DB
	_hiss.unit_size = HISS_UNIT_SIZE
	_hiss.max_distance = HISS_MAX_DISTANCE
	recorder.add_child(_hiss)
	_hiss.position = AREA_OFFSET


## The tape the recorder holds now, from the saved story (empty: none to play by hand).
func current_tape() -> StringName:
	if sequence == null or sequence.stage != FigClearingSequence.Stage.EXPLORING or sequence.is_running():
		return &""
	if bool(SaveManager.get_state_value(&"puzzles", FigClearingSequence.KEY_RECORDING_DONE, false)):
		return &""
	if bool(SaveManager.get_state_value(&"puzzles", AlteredClearing.KEY_WAKE_DONE, false)) or bool(SaveManager.get_state_value(&"puzzles", AlteredClearing.KEY_TOWER_DONE, false)):
		return &""
	return TAPE_B if AlteredClearing.is_altered_state() else TAPE_A


func is_playing() -> bool:
	return not playing.is_empty()


## Seconds into the tape playing now (-1: none).
func position() -> float:
	return _clock if is_playing() else -1.0


func _can_use() -> bool:
	if recorder == null or not recorder.is_visible_in_tree() or recorder.process_mode == Node.PROCESS_MODE_DISABLED:
		return false
	if is_playing():
		interactable.prompt_text = PROMPT_STOP
		return true
	interactable.prompt_text = PROMPT_PLAY
	return not current_tape().is_empty()


func _on_used(_player: Node) -> void:
	if is_playing():
		stop()
	else:
		play(current_tape())


## Plays `tape` from its beginning (nothing if it is not one of the tapes or another is playing).
func play(tape: StringName) -> void:
	if is_playing() or not TRACKS.has(tape):
		return

	playing = tape
	_clock = 0.0
	_line = ""
	recorder.play_click()
	recorder.start_turning()
	var stream: AudioStream = streams.get(tape) as AudioStream
	voice.stream = stream
	if stream != null:
		voice.play()
	_motor.stream = TapePlayerSounds.start_stream()
	_motor.play(TapePlayerSounds.LOOP_BEGIN)
	_start_hiss()
	tape_started.emit(tape)


## Stops the tape playing now: by the player or at its end, with the recorder's clunk and the machine's stop; `quietly` (the story or the finale takes the recorder over) at once, with
## nothing heard.
func stop(quietly: bool = false) -> void:
	if not is_playing():
		return

	var tape: StringName = playing
	var finished: bool = _clock >= _length(tape)
	playing = &""
	if voice != null and is_instance_valid(voice) and voice.playing:
		voice.stop()
	_set_line("")
	if _motor != null and is_instance_valid(_motor):
		_motor.stop()
		if not quietly:
			_motor.stream = TapePlayerSounds.stop_stream()
			_motor.play()
	if recorder != null and is_instance_valid(recorder):
		recorder.stop_turning(not quietly)
	_stop_hiss(quietly)
	_quiet_left = QUIET_AFTER
	tape_stopped.emit(tape, finished)


func _process(delta: float) -> void:
	_quiet_left = maxf(_quiet_left - delta, 0.0)
	if not is_playing():
		return

	# The story has moved the camp on under the tape (or the finale has begun): it stops, unheard.
	if current_tape() != playing:
		stop(true)
		return

	_clock += delta
	# With a voice, its own position is the clock (what is heard).
	if voice != null and voice.playing:
		_clock = voice.get_playback_position() + AudioServer.get_time_since_last_mix()
	var length: float = _length(playing)
	if _clock >= length:
		stop()
		return

	var cue: Dictionary = _cue_at(playing, _clock)
	var key: String = str(cue.get("key", ""))
	if not key.is_empty() and not _in_range():
		key = ""
	_set_line(key, str(cue.get("speaker", "")))


## The hiss starts with the tape, at the finale's level, and runs until the tape stops.
func _start_hiss() -> void:
	if _hiss == null or not is_instance_valid(_hiss):
		return

	if _hiss_fade != null and _hiss_fade.is_valid():
		_hiss_fade.kill()

	_hiss.volume_db = FigClearingSequence.TAPE_HISS_DB
	_hiss.play()


## It fades out over a moment when the tape stops (with the recorder's clunk); `quietly` (the story or the finale takes the recorder over): at once, so that nothing runs into the finale's own.
func _stop_hiss(quietly: bool) -> void:
	if _hiss == null or not is_instance_valid(_hiss) or not _hiss.playing:
		return

	if _hiss_fade != null and _hiss_fade.is_valid():
		_hiss_fade.kill()

	if quietly or not _hiss.is_inside_tree():
		_hiss.stop()
		return

	_hiss_fade = create_tween()
	_hiss_fade.tween_property(_hiss, "volume_db", -60.0, HISS_FADE_SECONDS)
	_hiss_fade.tween_callback(_hiss.stop)


## The captions' background line: set only when it changes (and only the tape's own: it clears only what it set).
func _set_line(key: String, speaker: String = "") -> void:
	var shown: String = key + "|" + speaker
	if shown == _line:
		return
	if key.is_empty() and _line.is_empty():
		return
	_line = "" if key.is_empty() else shown
	if key.is_empty():
		CaptionManager.clear_background_caption()
	else:
		CaptionManager.set_background_caption(key, speaker)


func _in_range() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	return camera != null and camera.global_position.distance_to(recorder.global_position) <= CAPTION_RANGE


static func _cue_at(tape: StringName, at: float) -> Dictionary:
	for cue: Dictionary in CaptionTracks.get_cues(TRACKS[tape]):
		if at >= float(cue["start"]) and at < float(cue["end"]):
			return cue
	return {}


func _length(tape: StringName) -> float:
	var length: float = CaptionTracks.get_length(TRACKS[tape])
	var stream: AudioStream = streams.get(tape) as AudioStream
	if stream != null:
		length = maxf(length, stream.get_length())
	return length


func _exit_tree() -> void:
	if _hiss != null and is_instance_valid(_hiss):
		_hiss.stop()

	if is_playing():
		playing = &""
		if not _line.is_empty():
			CaptionManager.clear_background_caption()
		_line = ""


## Whether Juliana's own lines are held back now: a tape is heard (by hand, or the finale's), or one stopped less than `QUIET_AFTER` seconds ago.
func holds_lines() -> bool:
	if is_playing() or _quiet_left > 0.0:
		return true
	return sequence != null and is_instance_valid(sequence) and sequence.is_running() and (sequence.stage == FigClearingSequence.Stage.FINALE or sequence.stage == FigClearingSequence.Stage.RECORDING)


## Whether any camp's tape holds Juliana's own lines back now (false where there is no camp).
static func tape_holds_lines(tree: SceneTree) -> bool:
	if tree == null:
		return false
	for node: Node in tree.get_nodes_in_group(GROUP):
		if node is CampTapePlayer and (node as CampTapePlayer).holds_lines():
			return true
	return false
