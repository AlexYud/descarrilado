extends CanvasLayer

## Shows captions for voiced audio, in the player's caption language.
##
## Autoload "CaptionManager". Two ways to caption:
##
## - Audio that exists: start it, then `follow_player(track_id, player)`. The
##   manager reads the player's playback position every frame, so captions stay
##   in sync through pauses, seeking and voice-language changes, and clear
##   themselves when the audio stops.
## - Scripted lines (no audio yet, or audio the level plays itself): `say()` for
##   one line or `play_scripted()` for a timed track. Runs are queued and play
##   one after another on an internal clock that stops while the game is paused.
##   `say_and_wait()` / `play_scripted_and_wait()` can be awaited.
##
## - A background line (`set_background_caption`): something heard in the world that runs on its own clock, the camp's tape recorder, which the
##   caller keeps in step with what is heard. It is shown only while nothing else is: any `say()` or scripted run (the player's own present: Juliana's
##   lines, a scene's dialogue) takes the panel while it lasts, and the background line comes back after it. It never queues and is never queued
##   behind; `clear()` takes it away too.
##
## Cue data lives in CaptionTracks. A cue may name a `speaker` (localization key)
## that is shown before the line; a cue with an empty key shows nothing, which is
## how a track keeps its length through a silent stretch.

signal run_finished(run_id: int)

## Reading speed used to size a one-off `say()` line.
const SECONDS_PER_WORD: float = 0.4
const MIN_LINE_SECONDS: float = 1.8
const LINE_TAIL_SECONDS: float = 0.8

@onready var panel: PanelContainer = $Root/Anchor/CaptionPanel
@onready var label: Label = $Root/Anchor/CaptionPanel/CaptionLabel
@onready var anchor: MarginContainer = $Root/Anchor

var _player: AudioStreamPlayer = null
var _cues: Array = []
var _shown_key: String = ""

var _runs: Array[Dictionary] = []
var _active_run: Dictionary = {}
var _clock: float = 0.0
var _clock_held: bool = false
var _next_run_id: int = 1
## The background line (see the top) and whether it is the one on the panel now.
var _background_key: String = ""
var _background_speaker: String = ""
var _background_shown: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.visible = false

	GameSettings.captions_enabled_changed.connect(_on_settings_changed)
	GameSettings.text_language_changed.connect(_on_settings_changed)
	GameSettings.caption_size_changed.connect(_on_size_changed)
	_apply_font_size()


## Starts following `player`: captions for `track_id` show while it plays.
## This takes over from any scripted run.
func follow_player(track_id: StringName, player: AudioStreamPlayer) -> void:
	_drop_runs()
	_player = player
	_cues = CaptionTracks.get_cues(track_id)
	_shown_key = ""
	set_process(true)


## Queues one caption line. `duration` <= 0 sizes it from the text length.
## Returns the run id, which `run_finished` reports.
func say(key: String, duration: float = 0.0, speaker_key: String = "") -> int:
	if duration <= 0.0:
		duration = _estimate_duration(key)

	var cue: Dictionary = {
		"start": 0.0,
		"end": duration,
		"key": key,
		"speaker": speaker_key,
	}
	return _queue_run([cue])


## Queues a timed track from CaptionTracks. Returns the run id.
func play_scripted(track_id: StringName) -> int:
	return _queue_run(CaptionTracks.get_cues(track_id))


## Stops (true) or lets go (false) the clock of scripted runs: a held run neither advances nor ends, and its caption stays as it is. For a scene change whose loading
## would otherwise eat the lines (the opening narration holds it across the hand-over to the next scene).
func hold_clock(held: bool) -> void:
	_clock_held = held


## Seconds into a scripted run (0 while it waits its turn), or -1 if it is not running (finished, dropped or never queued).
func get_run_seconds(run_id: int) -> float:
	if not _active_run.is_empty() and int(_active_run["id"]) == run_id:
		return _clock

	for run: Dictionary in _runs:
		if int(run["id"]) == run_id:
			return 0.0

	return -1.0


func say_and_wait(
	key: String,
	duration: float = 0.0,
	speaker_key: String = ""
) -> void:
	await _wait_for_run(say(key, duration, speaker_key))


func play_scripted_and_wait(track_id: StringName) -> void:
	await _wait_for_run(play_scripted(track_id))


## Shows `key` (a localization key; empty: nothing) as the background line, said by `speaker_key`, whenever nothing in the foreground is captioned. Cheap to
## call again with the same line.
func set_background_caption(key: String, speaker_key: String = "") -> void:
	_background_key = key
	_background_speaker = speaker_key
	set_process(true)


func clear_background_caption() -> void:
	set_background_caption("")


## Where the caption is on screen now (the viewport's pixels; empty when none is shown): what the rest of the HUD keeps clear of (`HudLayout`).
func get_caption_rect() -> Rect2:
	if panel == null or not panel.visible or not visible:
		return Rect2()
	return panel.get_global_rect()


## The background line now (empty: none), for the tests.
func get_background_caption() -> String:
	return _background_key


## Stops following the current audio, drops queued runs and hides the caption.
func clear() -> void:
	_clock_held = false
	_background_key = ""
	_background_speaker = ""
	_background_shown = false
	_player = null
	_cues = []
	_drop_runs()
	_hide_caption()


func _process(delta: float) -> void:
	if _player != null:
		_process_player_track()
		return

	_process_scripted_runs(delta)


func _process_player_track() -> void:
	if not is_instance_valid(_player) or not _player.playing:
		clear()
		return

	_show_cue_at(_cues, _get_playback_seconds())


func _process_scripted_runs(delta: float) -> void:
	if _active_run.is_empty():
		if _runs.is_empty():
			_show_background()
			return

		_active_run = _runs.pop_front()
		_clock = 0.0
		_shown_key = ""

	if not get_tree().paused and not _clock_held:
		_clock += delta

	var cues: Array = _active_run["cues"]
	if _clock >= float(_active_run["end"]):
		var finished_id: int = int(_active_run["id"])
		_active_run = {}
		_hide_caption()
		run_finished.emit(finished_id)
		return

	_show_cue_at(cues, _clock)


## Nothing in the foreground: the background line, if there is one (or the panel is let go if it was showing it).
func _show_background() -> void:
	if _background_key.is_empty() or not GameSettings.get_captions_enabled():
		if _background_shown:
			_background_shown = false
			_hide_caption()
		return

	_background_shown = true
	_show_caption(_background_key, _background_speaker)


func _show_cue_at(cues: Array, position: float) -> void:
	_background_shown = false
	if not GameSettings.get_captions_enabled():
		_hide_caption()
		return

	for cue: Dictionary in cues:
		if position >= float(cue["start"]) and position < float(cue["end"]):
			var key: String = str(cue["key"])
			if key.is_empty():
				break

			_show_caption(key, str(cue.get("speaker", "")), bool(cue.get("wide", false)))
			return

	_hide_caption()


func _queue_run(cues: Array) -> int:
	var run_id: int = _next_run_id
	_next_run_id += 1

	var end_time: float = 0.0
	for cue: Dictionary in cues:
		end_time = maxf(end_time, float(cue["end"]))

	_runs.append({"id": run_id, "cues": cues, "end": end_time})
	set_process(true)
	return run_id


func _wait_for_run(run_id: int) -> void:
	while true:
		var finished_id: int = await run_finished
		if finished_id == run_id:
			return


func _estimate_duration(key: String) -> float:
	var words: int = _translate(key).split(" ", false).size()
	return maxf(
		MIN_LINE_SECONDS,
		words * SECONDS_PER_WORD + LINE_TAIL_SECONDS
	)


## Playback position, corrected for the audio that has been mixed but not yet
## heard, so the text appears with the voice and not slightly ahead of it.
func _get_playback_seconds() -> float:
	var position: float = _player.get_playback_position()
	if not _player.stream_paused:
		position += AudioServer.get_time_since_last_mix()
		position -= AudioServer.get_output_latency()

	return maxf(position, 0.0)


## A cue marked "wide" (the opening narration's, whose lines are long) uses nearly the whole width of the screen, so that its two lines never wrap into four.
func _show_caption(key: String, speaker_key: String, wide: bool = false) -> void:
	anchor.anchor_left = 0.03 if wide else 0.2
	anchor.anchor_right = 0.97 if wide else 0.8
	var shown_id: String = key + "|" + speaker_key
	if shown_id != _shown_key:
		_shown_key = shown_id
		label.text = _compose_text(key, speaker_key)

	panel.visible = true


func _compose_text(key: String, speaker_key: String) -> String:
	if speaker_key.is_empty():
		return _translate(key)

	return "%s: %s" % [_translate(speaker_key), _translate(key)]


func _hide_caption() -> void:
	_shown_key = ""
	panel.visible = false


## Looks the key up in the caption language, not the interface language.
func _translate(key: String) -> String:
	var translation: Translation = TranslationServer.get_translation_object(
		GameSettings.get_caption_locale()
	)
	if translation != null:
		var message: String = str(translation.get_message(StringName(key)))
		if not message.is_empty():
			return message

	return tr(key)


func _on_settings_changed(_value: Variant) -> void:
	# Re-render the visible caption with the new language, or hide it.
	_shown_key = ""
	if not GameSettings.get_captions_enabled():
		_hide_caption()


func _on_size_changed(_size_index: int) -> void:
	_apply_font_size()


func _apply_font_size() -> void:
	label.add_theme_font_size_override(
		&"font_size",
		GameSettings.get_caption_font_size()
	)


## Forgets every queued and running scripted line, releasing anyone awaiting it.
func _drop_runs() -> void:
	var dropped_ids: Array[int] = []
	if not _active_run.is_empty():
		dropped_ids.append(int(_active_run["id"]))

	for run: Dictionary in _runs:
		dropped_ids.append(int(run["id"]))

	_runs.clear()
	_active_run = {}
	for run_id: int in dropped_ids:
		run_finished.emit(run_id)
