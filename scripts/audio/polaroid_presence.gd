class_name PolaroidPresence
extends Node3D

## The presence round Sophia's Polaroid in the signal tower's cabin, once the ground floor's disturbance is over (`TowerGroundEncounter`): a low hum at the camera, alone (the whispers recording is not used here), while the forest's own
## night and wind are taken away: the natural ambience is replaced by something that comes from the camera.
##
## **The six seconds.** From the moment it begins, over `RAMP_SECONDS`, on one clock and one smooth curve (a smoothstep of the level in decibels, so the ear hears it as an even swell and not a jump):
##   - the hum rises from `START_DB` to `VOLUME_DB` (+2 dB as set: its recording's steady part averages -18.6 dB, so the camera's hum is a low, full drone that dominates the quiet);
##   - the forest's wind and night chorus are taken down by `DUCK_DB` (-34 dB: all but inaudible). That is done by asking `OutdoorAmbience` (`set_hush`, the same named request the tower's photographs use) for the hush that gives that
##     decibel level at each moment (its curve is -80 dB * hush^1.5), so it touches the one bus the outdoors goes through and nothing else: not the master, not the dialogue, the interactions, the other horror sounds or the tower's own.
## After the six seconds the level as set stays where it is; what changes as she moves is only where she hears it from (below).
## **At the scream** (2026-12-06) the ground floor's disturbance begins it with a shorter swell (`begin`'s `ramp_seconds`: `TowerGroundEncounter.PRESENCE_RAMP_SECONDS`, 3 s): the hum and the forest's drop are on the same clock,
## so the forest goes away and the hum comes up together, from the first instant of the scream, the hum still rising through it and reaching its level by the shutter. A game loaded with the disturbance over begins it with the
## six seconds.
##
## **Where from, and through what.** The hum is a 3-D sound at the camera (Godot's inverse distance model: its level as set within `UNIT_SIZE`, falling away beyond). It always goes through its own bus, `BUS` (sent to the master), whose low-pass
## and level follow how much is between her and the cabin (`muffle()`, 0 to 1, smoothed): below the cabin's floor (the ground floor, the forest round it, the foot of the ramp) all of it, so the hum is dull and low, felt through the floor
## (`MUFFLED_CUTOFF_HZ`, `MUFFLED_DB`: the ground floor's own "through the floor" sound); as her eye comes up past the floor's height on the ramp, less and less; on the balcony, outside the cabin's wall, a part of it, gone as she comes
## through the door; in the cabin, none. There used to be two buses and a switch between them at the floor's height (with a short dip): on the ramp's top steps the hum dipped and came back 6 dB louder and bright, at once. Now nothing is
## switched: the cutoff and the level glide (`MUFFLE_SMOOTHING`) with her eye, so the walk from the jacket up the ramp and in to the camera is one continuous approach.
##
## **The photography.** The hum does NOT stop when she takes the camera: it goes on, unbroken (never restarted), through the photographs. With the pickup (`TowerCameraSequence.running`) a second layer comes in, the tension
## (`TENSION_PATH`), flat (in her head, not at the camera) through the same bus: it enters on its own slow swell (the recording rises from silence over its first 14 s; it is begun `tension_start_at` in, under a short fade, `tension_fade_in`)
## while the hum settles `hum_under_tension_db` lower over `hum_settle_seconds`, so that the two together are never a jump in loudness. It steps up a little with each photograph (`tension_steps_db`: the first print, the second, the last
## shutter), under the shutter, the horror hit and the ending riser. Its steady body (`TENSION_BODY`) is looped by two players cross-fading, as the hum is, for a player who takes long.
## **Ending.** Both end on the cut to black after the hanging figure (`TowerThrowSequence`'s `memory_gap`: the riser's climax): a fast fade (`end_fade_seconds`, no click) into the black, and the forest comes back slowly, over `DUCK_RELEASE`
## seconds (not a sudden wind). If the photography ends some other way (stopped, the player taken away) they fade over `FADE_OUT`. Then the node frees itself. It is never begun twice, and it takes its hush
## request back at once if it leaves the tree (a scene change, a load): nothing is left sounding or ducked.
##
## The recording is not a loop: it fades in and out at its ends (about 20 dB under its body for the first and last second), so it is played as a loop of its steady body (`REGION`, measured: 0.25 s RMS envelope) by two players that
## cross-fade over `CROSSFADE` seconds (equal power); nothing is cut where it is loud, so there are no clicks.

signal ended

const HUM_PATH: String = "res://assets/audios/placeholder_creepy_hum.mp3"
## [start, end] of the recording's steady body (seconds): the hum (18.84 s, mean -18.6 dB, peaks -4.2 dB) is within 2 dB of its body from 0.8 s to 17.4 s.
const REGION: Vector2 = Vector2(0.8, 17.4)
const CROSSFADE: float = 2.0
## The six seconds: where the hum begins and ends (dB, as set on its players), and the forest's drop (dB).
const RAMP_SECONDS: float = 6.0
const START_DB: float = -18.0
const VOLUME_DB: float = 2.0
const DUCK_DB: float = -34.0
## How long the forest takes to come back when the presence ends.
const DUCK_RELEASE: float = 8.0
const HUSH_SOURCE: StringName = &"polaroid_presence"
## Distance model (metres): the level as set within `UNIT_SIZE` of the camera, falling off with distance (Godot's inverse model), silent past `MAX_DISTANCE`. `MAX_DB` lets the level as set through (the hum is above 0 dB as set).
const UNIT_SIZE: float = 5.0
const MAX_DISTANCE: float = 40.0
const MAX_DB: float = 4.0
## The hum's own start from silence (a short one: the six seconds are the swell).
const FADE_IN: float = 1.5
const FADE_OUT: float = 1.5
const SILENT_DB: float = -60.0
## Its bus: a low-pass whose cutoff goes from `CLEAR_CUTOFF_HZ` (in the cabin: nothing taken) to `MUFFLED_CUTOFF_HZ` (through the floor), and a level from 0 to `MUFFLED_DB`, both with `muffle()` (the cutoff on a log scale, as the ear hears it).
const BUS: StringName = &"PolaroidPresence"
const CLEAR_CUTOFF_HZ: float = 20000.0
const MUFFLED_CUTOFF_HZ: float = 1400.0
const MUFFLED_DB: float = -7.0
## How much is between her eye and the camera: all of it with her eye this far below the cabin's floor (metres) or lower, none from this far above it; the cabin's walls (outside its 4 x 4 m, at its height) `WALL_MUFFLE` of it, fading
## across the wall's thickness and the doorway (`WALL_FROM` to `WALL_TO`, metres from the cabin's middle).
const FLOOR_BELOW: float = 1.4
const FLOOR_ABOVE: float = 1.3
const WALL_MUFFLE: float = 0.45
const WALL_FROM: float = 1.95
const WALL_TO: float = 2.7
## The muffle follows its target with this time constant (seconds): no step, even if she is moved.
const MUFFLE_SMOOTHING: float = 0.35

## The tension that comes in with the photography: its recording (103.4 s: a swell from silence to about 14 s, a steady body at -18.5 dB (2 s RMS) to 88 s, then a fade) and the part of its body that is looped.
const TENSION_PATH: String = "res://assets/audios/placeholder_creepy_tension.mp3"
const TENSION_BODY: Vector2 = Vector2(16.0, 86.0)
const TENSION_CROSSFADE: float = 3.0

## The mix (adjustable): the tension's level as set once it has come in (dB), where in its recording it is begun (s) and the fade over its first moments (s); how much lower the hum settles while it is there (dB) and over how
## long; how much the tension rises (dB, absolute steps: before the first print, after it, after the second, at the last shutter) and how fast it moves between them; how fast both go at the cut to black (s).
@export var tension_db: float = -7.0
@export var tension_start_at: float = 2.0
@export var tension_fade_in: float = 2.5
@export var hum_under_tension_db: float = -3.0
@export var hum_settle_seconds: float = 8.0
@export var tension_steps_db: PackedFloat32Array = PackedFloat32Array([0.0, 2.0, 3.5, 4.5])
@export var tension_step_seconds: float = 3.0
@export var end_fade_seconds: float = 0.25

var floor_y: float = 0.0
var camera_sequence: Node = null
var stopping: bool = false
var started: bool = false

var _clock: float = 0.0
var _delay: float = 0.0
var _players: Array[AudioStreamPlayer3D] = []
var _lead: int = 0
var _on: bool = false
var _next: float = INF
var _since: float = 0.0
var _previous: int = -1
var _previous_since: float = 0.0
var _master_gain: float = 1.0
var _fade_out_left: float = -1.0
var _fade_length: float = FADE_OUT
var _cabin: Node3D = null
var _muffle: float = 1.0
var _muffle_ready: bool = false
## The forest's drop now (dB, 0 or below), and, once the presence is ending, how long is left of its release and where it was.
var _duck_db: float = 0.0
var _release_left: float = -1.0
var _release_from: float = 0.0
## Seconds since the presence began sounding (the ramp's clock).
var _ramp_clock: float = 0.0
## How long the swell is (seconds): `RAMP_SECONDS` unless `begin` was given another.
var ramp_seconds: float = RAMP_SECONDS
## The tension: its two players, which leads, when the leading one began and when the layer began (on `_clock`), its step now (dB), and the hum's settling under it (0 to 1).
var tension_on: bool = false
var _tension: Array[AudioStreamPlayer] = []
var _t_lead: int = 0
var _t_previous: int = -1
var _t_since: float = 0.0
var _t_began: float = 0.0
var _t_step_db: float = 0.0
var _settle: float = 0.0
var _throw: Node = null
var _was_running: bool = false


## Begins the presence at `at` (the camera) after `delay` seconds; `cabin_floor_y` is the height of the cabin's floor (the listener below it hears through the floor); `sequence` is the cabin's photography; `cabin` (the tower) gives the cabin's
## walls (its origin the middle of the cabin's 4 x 4 m, its axes the walls'); `swell_seconds` is the swell's length (seconds; 0 or less: `RAMP_SECONDS`).
func begin(at: Vector3, cabin_floor_y: float, delay: float, sequence: Node, cabin: Node3D = null, swell_seconds: float = 0.0) -> void:
	ramp_seconds = swell_seconds if swell_seconds > 0.0 else RAMP_SECONDS
	ensure_bus()
	global_position = at
	floor_y = cabin_floor_y
	camera_sequence = sequence
	_cabin = cabin
	_delay = maxf(delay, 0.0)
	# The cut to black after the figure (the riser's climax) is the end of both layers.
	_throw = cabin.get("throw_sequence") as Node if cabin != null and "throw_sequence" in cabin else null
	if _throw != null and _throw.has_signal(&"audio_event"):
		_throw.connect(&"audio_event", _on_throw_event)
	var stream: AudioStream = load(HUM_PATH) as AudioStream
	for i: int in 2:
		var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		player.name = "Hum_%d" % i
		player.stream = stream
		player.unit_size = UNIT_SIZE
		player.max_distance = MAX_DISTANCE
		player.max_db = MAX_DB
		player.volume_db = SILENT_DB
		player.bus = BUS
		add_child(player)
		_players.append(player)
	_update_muffle(0.0)


## The presence's bus (made once, on demand; it sends to the master).
static func ensure_bus() -> void:
	if AudioServer.get_bus_index(BUS) >= 0:
		return

	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, BUS)
	AudioServer.set_bus_send(index, &"Master")
	var filter: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
	filter.cutoff_hz = CLEAR_CUTOFF_HZ
	filter.resonance = 0.4
	AudioServer.add_bus_effect(index, filter)


func _exit_tree() -> void:
	_ask_hush(0.0)


func _process(delta: float) -> void:
	if not _players.is_empty():
		if not stopping and _should_stop():
			stop()
		_clock += delta
		_follow_photography()
		var t: float = _clock - _delay
		if t >= 0.0:
			started = true
			if not stopping:
				_ramp_clock = t
			if not _on:
				if not stopping:
					_start_player(0, _clock)
					_on = true
			elif not stopping and (_clock >= _next or _lead_near_end()):
				_start_player(1 - _lead, _clock)
			_update_muffle(delta)
			if _fade_out_left >= 0.0:
				_fade_out_left -= delta
				_master_gain = clampf(_fade_out_left / _fade_length, 0.0, 1.0)
				if _fade_out_left <= 0.0:
					_silence_players()
			_apply_volumes()
			_apply_tension()
	_update_duck(delta)


## The swell's curve: 0 to 1 over `ramp_seconds`, a smoothstep (slow at both ends), applied to levels in decibels.
func ramp() -> float:
	var p: float = clampf(_ramp_clock / ramp_seconds, 0.0, 1.0)
	return p * p * (3.0 - 2.0 * p)


## The level (dB as set) the hum has at the present moment of the six seconds.
func target_db() -> float:
	return lerpf(START_DB, VOLUME_DB, ramp())


## How much is between her and the camera now (0: nothing, in the cabin; 1: the floor).
func muffle() -> float:
	return _muffle


## The muffle her eye's place asks for (unsmoothed).
func muffle_target() -> float:
	var listener: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if listener == null:
		return 1.0
	var eye: Vector3 = listener.global_position
	var height: float = eye.y - floor_y
	var through_floor: float = 1.0 - smoothstep(-FLOOR_BELOW, FLOOR_ABOVE, height)
	var through_wall: float = 0.0
	if _cabin != null and is_instance_valid(_cabin):
		var local: Vector3 = _cabin.to_local(eye)
		var out: float = maxf(absf(local.x), absf(local.z))
		through_wall = WALL_MUFFLE * smoothstep(WALL_FROM, WALL_TO, out) * smoothstep(-FLOOR_BELOW, 0.0, height)
	return maxf(through_floor, through_wall)


func _update_muffle(delta: float) -> void:
	var wanted: float = muffle_target()
	if not _muffle_ready:
		_muffle = wanted
		_muffle_ready = true
	else:
		_muffle = lerpf(_muffle, wanted, 1.0 - exp(-delta / MUFFLE_SMOOTHING))
	var index: int = AudioServer.get_bus_index(BUS)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, MUFFLED_DB * _muffle)
	var filter: AudioEffectLowPassFilter = AudioServer.get_bus_effect(index, 0) as AudioEffectLowPassFilter
	if filter != null:
		filter.cutoff_hz = exp(lerpf(log(CLEAR_CUTOFF_HZ), log(MUFFLED_CUTOFF_HZ), _muffle))


## The forest's drop now (dB): down with the ramp, then, once the presence is ending, back to 0 over `DUCK_RELEASE` along a curve of the same kind.
func _update_duck(delta: float) -> void:
	if started and not stopping:
		_duck_db = DUCK_DB * ramp()
	elif stopping:
		if _release_left < 0.0:
			_release_left = DUCK_RELEASE
			_release_from = _duck_db
			if absf(_release_from) < 0.01:
				_release_left = 0.0
		_release_left = maxf(_release_left - delta, 0.0)
		var p: float = 1.0 - _release_left / DUCK_RELEASE
		_duck_db = _release_from * (1.0 - p * p * (3.0 - 2.0 * p))
	else:
		return
	# `OutdoorAmbience` takes the drop as a hush (0 to 1) with the curve -80 dB * hush^1.5, which it follows no faster than a third of the way a second: the drop asked for here is slower than that (at most about 0.2 a second).
	_ask_hush(pow(clampf(-_duck_db / 80.0, 0.0, 1.0), 2.0 / 3.0))
	if stopping and _players.is_empty() and _release_left <= 0.0:
		_ask_hush(0.0)
		ended.emit()
		queue_free()


func _ask_hush(amount: float) -> void:
	if is_inside_tree():
		get_tree().call_group(OutdoorAmbience.GROUP, "set_hush", HUSH_SOURCE, amount)


## The leading player becomes `index`, started at the region's start; the one before it fades out over the cross-fade.
func _start_player(index: int, now: float) -> void:
	_players[index].play(REGION.x)
	_previous = _lead if _on else -1
	_previous_since = now
	_lead = index
	_since = now
	_next = now + (REGION.y - REGION.x) - CROSSFADE


## Each player's level: the six seconds' level, under the leading player's fade-in (the first time over `FADE_IN`, after that over the cross-fade), the one before it fading out over the cross-fade, and the master fade.
func _apply_volumes() -> void:
	if _players.is_empty():
		return
	var first: bool = _previous < 0
	var fade_in: float = FADE_IN if first else CROSSFADE
	var lead_gain: float = clampf((_clock - _since) / fade_in, 0.0, 1.0)
	var level: float = target_db() + _hum_settle_db()
	_players[_lead].volume_db = _db(level, lead_gain * _master_gain)
	if _previous >= 0:
		var gone: float = (_clock - _previous_since) / CROSSFADE
		var old: AudioStreamPlayer3D = _players[_previous]
		if gone >= 1.0:
			if old.playing:
				old.stop()
			old.volume_db = SILENT_DB
		else:
			old.volume_db = _db(level, (1.0 - gone) * _master_gain)


## An equal-power curve, so that two players crossing over keep the level.
func _db(base: float, gain: float) -> float:
	if gain <= 0.001:
		return SILENT_DB
	return base + linear_to_db(sin(gain * PI * 0.5))


## The photography no longer ends it: only the tower already played (`cinematic_done`, the saved flag) with nothing running, or the photography over without the cut to black (it was running and is not, and the throw is not).
func _should_stop() -> bool:
	if camera_sequence != null and is_instance_valid(camera_sequence):
		var running: bool = bool(camera_sequence.get("running"))
		if bool(camera_sequence.get("cinematic_done")) and not running:
			return true
		if _was_running and not running and not (_throw != null and is_instance_valid(_throw) and bool(_throw.get("running"))):
			return true
	return bool(SaveManager.get_state_value(&"puzzles", TowerGroundEncounter.KEY_TOWER_DONE, false))


## Fades the hum out; the forest comes back over `DUCK_RELEASE` and the node ends once it has (once).
func stop(fade_seconds: float = FADE_OUT) -> void:
	if stopping:
		return
	stopping = true
	_fade_length = maxf(fade_seconds, 0.01)
	if started:
		_fade_out_left = _fade_length
	else:
		_silence_players()


func _silence_players() -> void:
	for player: AudioStreamPlayer3D in _players:
		player.stop()
	_players.clear()
	for player: AudioStreamPlayer in _tension:
		player.stop()
		player.queue_free()
	_tension.clear()


## The leading player is near the end of the looped body by its own playback (the audio's clock, not the frames': a long frame or a hitch can put the two apart), or has stopped.
func _lead_near_end() -> bool:
	if _players.is_empty():
		return false
	var lead: AudioStreamPlayer3D = _players[_lead]
	return not lead.playing or lead.get_playback_position() >= REGION.y - CROSSFADE


## How many players are sounding now (for the tests).
func playing_count() -> int:
	var n: int = 0
	for player: AudioStreamPlayer3D in _players:
		if player.playing:
			n += 1
	return n


## The level of the hum now, in dB as set (for the tests): the louder of its two players. `id` is kept for the tests' calls (only `&"hum"` sounds; anything else is silent).
func level_db(id: StringName = &"hum") -> float:
	if id != &"hum" or _players.is_empty():
		return SILENT_DB
	var best: float = SILENT_DB
	for player: AudioStreamPlayer3D in _players:
		if player.playing:
			best = maxf(best, player.volume_db)
	return best


## The forest's drop now, in dB (for the tests).
func duck_db() -> float:
	return _duck_db


## The bus it goes through (always the same one: nothing is switched).
func current_bus() -> StringName:
	return BUS



# ---- The photography: the tension ----------------------------------------------------------------------------------

## Follows the cabin's photography: the pickup (the sequence begins running) brings the hum in at once if it had not begun yet, and the tension; its steps follow the photographs.
func _follow_photography() -> void:
	if camera_sequence == null or not is_instance_valid(camera_sequence) or stopping:
		return
	var running: bool = bool(camera_sequence.get("running"))
	if running and not _was_running:
		_was_running = true
		if not started:
			_delay = minf(_delay, _clock)
		_begin_tension()
	if not tension_on or tension_steps_db.is_empty():
		return
	# The step: before the first print, after it, after the second, and from the last shutter (the vision).
	# (A stand-in sequence in a test may have no photographs or stages: it stays on the first step.)
	var index_value: Variant = camera_sequence.get("photo_index")
	var stage_value: Variant = camera_sequence.get("stage")
	var index: int = int(index_value) if index_value is int else 0
	var step: int = clampi(index, 0, tension_steps_db.size() - 1)
	if (stage_value is int and int(stage_value) == TowerCameraSequence.Stage.VISION) or camera_sequence.get("vision") != null:
		step = tension_steps_db.size() - 1
	var wanted: float = tension_steps_db[step]
	var span: float = maxf(absf(tension_steps_db[tension_steps_db.size() - 1] - tension_steps_db[0]), 0.1)
	_t_step_db = move_toward(_t_step_db, wanted, span / maxf(tension_step_seconds, 0.05) * get_process_delta_time())


func _begin_tension() -> void:
	if tension_on or not ResourceLoader.exists(TENSION_PATH):
		return
	tension_on = true
	var stream: AudioStream = load(TENSION_PATH) as AudioStream
	for i: int in 2:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "Tension_%d" % i
		player.stream = stream
		player.volume_db = SILENT_DB
		player.bus = BUS
		add_child(player)
		_tension.append(player)
	_t_step_db = tension_steps_db[0] if not tension_steps_db.is_empty() else 0.0
	_tension[0].play(tension_start_at)
	_t_lead = 0
	_t_previous = -1
	_t_since = _clock
	_t_began = _clock


## The tension's levels: its own fade in (the first time) or the cross-fade of its looped body, at `tension_db` plus the step, under the master fade; and the hum's settling under it.
func _apply_tension() -> void:
	if not tension_on or _tension.is_empty():
		return
	_settle = clampf((_clock - _t_began) / maxf(hum_settle_seconds, 0.05), 0.0, 1.0)
	var lead: AudioStreamPlayer = _tension[_t_lead]
	# The body is looped: near its end the other player takes over from the body's start.
	if not stopping and lead.playing and lead.get_playback_position() >= TENSION_BODY.y and _t_previous < 0:
		_t_previous = _t_lead
		_t_lead = 1 - _t_lead
		_tension[_t_lead].play(TENSION_BODY.x)
		_t_since = _clock
	var level: float = tension_db + _t_step_db
	var fade: float = tension_fade_in if is_equal_approx(_t_since, _t_began) else TENSION_CROSSFADE
	var gain: float = clampf((_clock - _t_since) / maxf(fade, 0.01), 0.0, 1.0)
	_tension[_t_lead].volume_db = _db(level, gain * _master_gain)
	if _t_previous >= 0:
		var gone: float = (_clock - _t_since) / TENSION_CROSSFADE
		var old: AudioStreamPlayer = _tension[_t_previous]
		if gone >= 1.0:
			old.stop()
			old.volume_db = SILENT_DB
			_t_previous = -1
		else:
			old.volume_db = _db(level, (1.0 - gone) * _master_gain)


## The hum's level offset under the tension now (dB, 0 or below: a smoothstep over `hum_settle_seconds`).
func _hum_settle_db() -> float:
	return hum_under_tension_db * (_settle * _settle * (3.0 - 2.0 * _settle))


## The throw's cut to black (the riser's climax): both layers go, fast, into the black.
func _on_throw_event(event: StringName) -> void:
	if event == &"memory_gap":
		stop(end_fade_seconds)


## The level of the tension now, in dB as set (for the tests): the louder of its players, or silent.
func tension_level_db() -> float:
	var best: float = SILENT_DB
	for player: AudioStreamPlayer in _tension:
		if player.playing:
			best = maxf(best, player.volume_db)
	return best


## How many tension players are sounding (for the tests).
func tension_playing_count() -> int:
	var n: int = 0
	for player: AudioStreamPlayer in _tension:
		if player.playing:
			n += 1
	return n
