class_name TowerGroundAudio
extends RefCounted

## The sounds of the signal tower's ground floor (`TowerGroundEncounter`): the door and the furniture she shoves, the cloth and the nail, and what is heard from the cabin overhead. None of these has a recording yet. Each is a SLOT:
## when a file named below exists in `DIR` it is used, otherwise a stand-in is made in code (`PlaceholderAudio`'s way) and `is_stand_in` says so, so that the missing files can be listed and nothing is claimed finished.
##
##   Slot            file in DIR (wav/ogg)             stand-in
##   door_give       door_give                          a latch rattle, a dull knock of the leaf against what is behind it
##   door_shove      door_shove                         a heavy dull thud with a creak
##   scrape_short    wood_scrape_short                  wood dragged on boards (stick and slip)
##   scrape_long     wood_scrape_long                   the same, longer and lower
##   furniture_fall  furniture_fall                     a stool going over on boards, knocking twice
##   door_stop       door_stop                          the leaf against the wall (the existing door thud)
##   cloth           cloth_rustle                       a short rustle of cloth
##   nail_tick       nail_tick                          a tiny metal tick
##   scream          sophia_scream                      NOT A VOICE: the project's impact stinger (`placeholder_horror_hit.mp3`). A frightened scream of Sophia's is REQUIRED and does not exist.
##   steps           overhead_steps_struggle            rapid heavy steps on boards ending in a brief struggle, then nothing
##   shutter         (retired: every Polaroid exposure uses `PolaroidShutterSound`)
##   eject           polaroid_eject                     the motor of the print coming out, and its last click
## (The photo-taking sound is `PolaroidShutterSound`: `placeholder_polaroid_taking_picture.mp3`.)

const MIX_RATE: int = PlaceholderAudio.MIX_RATE
const DIR: String = "res://assets/audios/tower_ground/"
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]
const SCREAM_PATH: String = "res://assets/audios/placeholder_sophias_scream.mp3"
const STEPS_PATH: String = "res://assets/audios/placeholder_scary_running_footsteps.mp3"
## One recording holds two pushes (`placeholder_pushing_door.mp3`, 3.0 s): the first from 0.00 to 1.00 s, the second from 1.65 to 2.85 s. A region is played from its start and faded out at its end.
const PUSH_PATH: String = "res://assets/audios/placeholder_pushing_door.mp3"
const PUSH_REGIONS: Dictionary = {&"push_a": Vector2(0.0, 1.0), &"push_b": Vector2(1.65, 2.85)}
const PUSH_GROUP: StringName = &"tower_door_push_sound"
## What is heard from the cabin upstairs goes through a bus of its own (the floor between): a low-pass at 1.3 kHz and 4 dB down for the running and the scream, 2.4 kHz and 6 dB down for the Polaroid (farther, duller, still recognizable). Only those sounds are routed there; the master and every other bus are untouched.
const CEILING_BUS: StringName = &"TowerCeiling"
const CEILING_FAR_BUS: StringName = &"TowerCeilingFar"
const CEILING_CUTOFF_HZ: float = 1300.0
const CEILING_FAR_CUTOFF_HZ: float = 2400.0
const CEILING_DB: float = -4.0
const CEILING_FAR_DB: float = -6.0
## The upstairs event's regions of the two recordings (measured: 5 ms RMS envelope). The running recording (6.06 s) has a footfall every ~0.23 s from 0.08 s: its first 2.24 s are about nine strides, cut on the tail of one (0.06 to 2.30 s). The scream (5.50 s) has 0.9 s of silence, then a first burst that has died away by 2.8 s and a second phase from 3.1 s: the first burst is used (0.88 to 3.00 s). The recordings are used at their own speed.
const EVENT_REGIONS: Dictionary = {
	&"steps": {"path": "res://assets/audios/placeholder_scary_running_footsteps.mp3", "span": Vector2(0.06, 2.30)},
	&"scream": {"path": "res://assets/audios/placeholder_sophias_scream.mp3", "span": Vector2(0.88, 3.00)},
}
## Slots whose stand-in is not a sound of the kind at all (a recording is needed before the scene can be called finished).
const NOT_FINISHED: Array[StringName] = []

static var _cache: Dictionary = {}
static var _stand_in: Dictionary = {}
## Stand-ins being built on worker threads (`warm_async`): the task of each slot, and what the tasks made (behind the mutex).
static var _warming: Dictionary = {}
static var _warm_made: Dictionary = {}
static var _warm_lock: Mutex = Mutex.new()
## The recordings the regions are played from, held once loaded (a recording loaded on its first play stalled that frame, and freed with its last player it was loaded again the next time), and the ones asked for on a thread.
static var _files: Dictionary = {}
static var _file_requests: Dictionary = {}


## The stream of a slot: the recording if the file exists, else the stand-in.
static func stream(id: StringName) -> AudioStream:
	if _cache.has(id):
		return _cache[id] as AudioStream

	var found: AudioStream = null
	for extension: String in EXTENSIONS:
		var path: String = DIR + _file_name(id) + "." + extension
		if ResourceLoader.exists(path):
			found = load(path) as AudioStream
			break

	_stand_in[id] = found == null
	if found == null:
		found = _take_warmed(id)
		if found == null:
			found = _make(id)

	_cache[id] = found
	return found


## Builds the stand-ins of `ids` (the slots with no recording) on worker threads, ahead of their first play: a generated sound takes up to about 0.15 s to make, and made on its first play it stalled the frame it
## was asked for in (the leaf of the tower's door jumped forward as the stool's fall was made). A slot already made or being made is left alone; `stream` waits for a task that has not finished.
static func warm_async(ids: Array) -> void:
	for id: StringName in ids:
		if _cache.has(id) or _warming.has(id) or _has_recording(id):
			continue
		_warming[id] = WorkerThreadPool.add_task(_warm_one.bind(id), false, "TowerGroundAudio stand-in")


## Loads `paths` (recordings the regions are played from) on a thread, ahead of their first play.
static func warm_files(paths: Array) -> void:
	for path: String in paths:
		if _files.has(path) or _file_requests.has(path) or not ResourceLoader.exists(path):
			continue
		if ResourceLoader.load_threaded_request(path, "AudioStream") == OK:
			_file_requests[path] = true


## A recording, loaded once and held (waiting for a threaded load that has not finished).
static func recording(path: String) -> AudioStream:
	if _files.has(path):
		return _files[path] as AudioStream
	var loaded: AudioStream = null
	if _file_requests.has(path):
		_file_requests.erase(path)
		loaded = ResourceLoader.load_threaded_get(path) as AudioStream
	if loaded == null:
		loaded = load(path) as AudioStream
	_files[path] = loaded
	return loaded


static func _warm_one(id: StringName) -> void:
	var made: AudioStream = _make(id)
	_warm_lock.lock()
	_warm_made[id] = made
	_warm_lock.unlock()


static func _take_warmed(id: StringName) -> AudioStream:
	if not _warming.has(id):
		return null
	WorkerThreadPool.wait_for_task_completion(int(_warming[id]))
	_warming.erase(id)
	_warm_lock.lock()
	var made: AudioStream = _warm_made.get(id) as AudioStream
	_warm_made.erase(id)
	_warm_lock.unlock()
	return made


static func _has_recording(id: StringName) -> bool:
	for extension: String in EXTENSIONS:
		if ResourceLoader.exists(DIR + _file_name(id) + "." + extension):
			return true
	return false


## True when the slot has no recording (the stand-in is playing).
static func is_stand_in(id: StringName) -> bool:
	stream(id)
	return bool(_stand_in.get(id, true))


## The slots that still have no recording, for the report.
static func missing() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in [&"door_give", &"door_shove", &"scrape_short", &"scrape_long", &"furniture_fall", &"door_stop", &"cloth", &"nail_tick", &"scream", &"steps", &"shutter", &"eject"]:
		if is_stand_in(id):
			out.append(id)

	return out


static func _file_name(id: StringName) -> String:
	match id:
		&"scrape_short":
			return "wood_scrape_short"
		&"scrape_long":
			return "wood_scrape_long"
		&"cloth":
			return "cloth_rustle"
		&"scream":
			return "sophia_scream"
		&"steps":
			return "overhead_steps_struggle"
		&"shutter":
			return "polaroid_shutter"
		&"eject":
			return "polaroid_eject"

	return str(id)


static func _make(id: StringName) -> AudioStream:
	match id:
		&"door_give":
			return make_door_give()
		&"door_shove":
			return make_door_shove()
		&"scrape_short":
			return make_wood_scrape(0.8, 3)
		&"scrape_long":
			return make_wood_scrape(1.5, 7)
		&"furniture_fall":
			return make_furniture_fall()
		&"wardrobe_bump":
			return make_wardrobe_bump()
		&"door_stop":
			return PlaceholderAudio.make_door_thud()
		&"cloth":
			return make_cloth_rustle()
		&"nail_tick":
			return make_nail_tick()
		&"scream":
			return recording(SCREAM_PATH)
		&"steps":
			return recording(STEPS_PATH)
		&"shutter":
			return make_shutter()
		&"eject":
			return make_eject()

	return PlaceholderAudio.make_click()


## One of the two pushes of the door recording (`push_a`, `push_b`) at a point in the world: played from the region's start, faded out over `fade` seconds ending at the region's end, and then freed. In the group `PUSH_GROUP`, so that an
## interrupted interaction can fade them all out (`stop_pushes`).
static func play_region(parent: Node, region: StringName, at: Vector3, volume_db: float = 0.0, pitch: float = 1.0, fade: float = 0.08, bus: StringName = &"", unit_size: float = 5.0, max_distance: float = 30.0) -> AudioStreamPlayer3D:
	var path: String = PUSH_PATH
	var span: Vector2 = Vector2.ZERO
	if PUSH_REGIONS.has(region):
		span = PUSH_REGIONS[region]
	elif EVENT_REGIONS.has(region):
		path = str((EVENT_REGIONS[region] as Dictionary)["path"])
		span = (EVENT_REGIONS[region] as Dictionary)["span"]
	else:
		return null

	if parent == null or not parent.is_inside_tree() or not ResourceLoader.exists(path):
		return null

	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.stream = recording(path)
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.unit_size = unit_size
	player.max_distance = max_distance
	if not bus.is_empty():
		# Heard from below, through a floor: duller and lower, not a different room (no reverb is added).
		ensure_buses()
		player.bus = bus
		player.attenuation_filter_cutoff_hz = 2200.0
		player.attenuation_filter_db = -8.0
	player.add_to_group(PUSH_GROUP)
	parent.add_child(player)
	player.global_position = at
	player.play(span.x)
	var length: float = (span.y - span.x) / pitch
	var out: Tween = player.create_tween()
	out.tween_interval(maxf(length - fade, 0.05))
	out.tween_property(player, "volume_db", -60.0, fade)
	out.tween_callback(player.queue_free)
	return player


## The two buses of what is heard through the floor (made once, on demand; they send to the master).
static func ensure_buses() -> void:
	for spec: Array in [[CEILING_BUS, CEILING_CUTOFF_HZ, CEILING_DB], [CEILING_FAR_BUS, CEILING_FAR_CUTOFF_HZ, CEILING_FAR_DB]]:
		var bus_name: StringName = spec[0]
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue

		AudioServer.add_bus()
		var index: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")
		AudioServer.set_bus_volume_db(index, float(spec[2]))
		var filter: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
		filter.cutoff_hz = float(spec[1])
		filter.resonance = 0.4
		AudioServer.add_bus_effect(index, filter)


## The length (seconds) of a region.
static func region_length(region: StringName) -> float:
	if PUSH_REGIONS.has(region):
		return (PUSH_REGIONS[region] as Vector2).y - (PUSH_REGIONS[region] as Vector2).x
	if EVENT_REGIONS.has(region):
		var span: Vector2 = (EVENT_REGIONS[region] as Dictionary)["span"]
		return span.y - span.x
	return 0.0


## Fades out every push still sounding (an interrupted interaction), quickly and cleanly.
static func stop_pushes(tree: SceneTree, fade: float = 0.12) -> void:
	if tree == null:
		return

	for node: Node in tree.get_nodes_in_group(PUSH_GROUP):
		var player: AudioStreamPlayer3D = node as AudioStreamPlayer3D
		if player == null or not is_instance_valid(player):
			continue

		player.remove_from_group(PUSH_GROUP)
		var out: Tween = player.create_tween()
		out.tween_property(player, "volume_db", -60.0, fade)
		out.tween_callback(player.queue_free)


## Plays a slot at a point in the world (a 3-D player that frees itself): `muffled` is what is heard through a ceiling (a low-pass over the distance).
static func play_at(parent: Node, id: StringName, at: Vector3, volume_db: float = 0.0, pitch: float = 1.0, muffled: bool = false, unit_size: float = 5.0, max_distance: float = 30.0) -> AudioStreamPlayer3D:
	if parent == null or not parent.is_inside_tree():
		return null

	var sound: AudioStream = stream(id)
	if sound == null:
		return null

	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.stream = sound
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.unit_size = unit_size
	player.max_distance = max_distance
	if muffled:
		player.attenuation_filter_cutoff_hz = 1500.0
		player.attenuation_filter_db = -18.0
	parent.add_child(player)
	player.global_position = at
	player.finished.connect(player.queue_free)
	player.play()
	return player


# ============================================================
# STAND-INS (22 kHz, mono)
# ============================================================

static func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	return PlaceholderAudio._to_wav(samples, false)


static func make_wood_scrape(seconds: float, seed_value: int) -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 700 + seed_value
	var fast: float = 0.0
	var slow: float = 0.0
	var grain_phase: float = 0.0
	var groan_phase: float = 0.0
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var env: float = pow(sin(PI * clampf(t / seconds, 0.0, 1.0)), 0.55)
		var white: float = rng.randf_range(-1.0, 1.0)
		fast = lerpf(fast, white, 0.3)
		slow = lerpf(slow, fast, 0.045)
		# Stick and slip: the wood grabs and lets go at about ten times a second, never quite regularly.
		grain_phase += TAU * (9.0 + 5.0 * sin(t * 2.3) + 2.0 * sin(t * 7.1)) / MIX_RATE
		var grip: float = 0.35 + 0.65 * absf(sin(grain_phase))
		groan_phase += TAU * (78.0 + 22.0 * grip) / MIX_RATE
		var groan: float = (sin(groan_phase) + 0.4 * sin(groan_phase * 2.03)) * 0.09
		samples[i] = clampf(((fast - slow) * 0.85 * grip + groan * grip) * env, -1.0, 1.0)

	return _wav(samples)


static func make_door_give() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.9 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 41
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var v: float = 0.0
		# The latch letting go.
		v += (rng.randf_range(-1.0, 1.0) * exp(-t * 130.0) * 0.45) + sin(TAU * 1250.0 * t) * exp(-t * 150.0) * 0.18
		# The leaf comes up against something heavy: a dull knock and a short grating.
		var u: float = t - 0.24
		if u > 0.0:
			v += (sin(TAU * 66.0 * u) * exp(-u * 17.0) * 0.8 + sin(TAU * 140.0 * u) * exp(-u * 30.0) * 0.35 + rng.randf_range(-1.0, 1.0) * exp(-u * 70.0) * 0.3)
			v += sin(TAU * (96.0 + 18.0 * u) * u) * exp(-u * 6.0) * 0.09
		samples[i] = clampf(v, -1.0, 1.0)

	return _wav(samples)


static func make_door_shove() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.7 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 43
	var low: float = 0.0
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.12)
		var v: float = sin(TAU * 58.0 * t) * exp(-t * 11.0) * 0.9 + low * exp(-t * 20.0) * 0.5
		v += sin(TAU * (150.0 + 40.0 * t) * t) * exp(-t * 5.0) * 0.07 * (0.5 + 0.5 * sin(t * 40.0))
		samples[i] = clampf(v, -1.0, 1.0)

	return _wav(samples)


static func make_furniture_fall() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(1.3 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 47
	var hits: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(0.17, 0.75), Vector2(0.29, 0.55), Vector2(0.37, 0.35), Vector2(0.42, 0.2)]
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var v: float = 0.0
		for hit: Vector2 in hits:
			var u: float = t - hit.x
			if u <= 0.0 or u > 0.5:
				continue

			v += (sin(TAU * (118.0 - 20.0 * hit.x) * u) * exp(-u * 26.0) * 0.7 + sin(TAU * 310.0 * u) * exp(-u * 55.0) * 0.3 + rng.randf_range(-1.0, 1.0) * exp(-u * 95.0) * 0.4) * hit.y
		# A little rattle of the legs after it has settled.
		var r: float = t - 0.55
		if r > 0.0 and r < 0.4:
			v += rng.randf_range(-1.0, 1.0) * exp(-r * 22.0) * (0.5 + 0.5 * sin(TAU * 29.0 * r)) * 0.12
		samples[i] = clampf(v, -1.0, 1.0)

	return _wav(samples)


## One dry, muted wooden bump: the first hit of `make_furniture_fall` alone (the same body, box tone and attack), shorter and softer at the attack, without the falls after it or the rattle: a wardrobe's door
## pulled into its frame (`TowerGroundEncounter`: the ajar door shutting by itself as she comes in).
static func make_wardrobe_bump() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.32 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 47
	for i: int in samples.size():
		var u: float = float(i) / MIX_RATE
		var v: float = sin(TAU * 118.0 * u) * exp(-u * 34.0) * 0.7 + sin(TAU * 310.0 * u) * exp(-u * 55.0) * 0.3 + rng.randf_range(-1.0, 1.0) * exp(-u * 120.0) * 0.25
		# (A few milliseconds of attack, so that it is a bump and not a click.)
		samples[i] = clampf(v * minf(u / 0.003, 1.0), -1.0, 1.0)

	return _wav(samples)


static func make_cloth_rustle() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.45 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 53
	var fast: float = 0.0
	var slow: float = 0.0
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		fast = lerpf(fast, rng.randf_range(-1.0, 1.0), 0.55)
		slow = lerpf(slow, fast, 0.12)
		var env: float = pow(sin(PI * clampf(t / 0.45, 0.0, 1.0)), 1.4)
		samples[i] = (fast - slow) * env * (0.45 + 0.55 * absf(sin(TAU * 17.0 * t))) * 0.5

	return _wav(samples)


static func make_nail_tick() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.18 * MIX_RATE))
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		samples[i] = (sin(TAU * 2350.0 * t) * exp(-t * 210.0) * 0.5 + sin(TAU * 3720.0 * t) * exp(-t * 330.0) * 0.25 + sin(TAU * 1480.0 * (t - 0.05)) * exp(-maxf(t - 0.05, 0.0) * 260.0) * (0.15 if t > 0.05 else 0.0))

	return _wav(samples)


## Heavy rapid steps on boards over about three seconds, crossing the room, then a brief struggle (a heavy knock and a drag) and a cut to nothing.
static func make_overhead_steps() -> AudioStreamWAV:
	var seconds: float = 3.3
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 59
	var steps: Array[Vector2] = []
	var at: float = 0.0
	while at < 2.1:
		steps.append(Vector2(at, rng.randf_range(0.6, 1.0)))
		at += rng.randf_range(0.2, 0.3)
	# The struggle: two heavy knocks and a scuff.
	var knocks: Array[Vector2] = [Vector2(2.2, 1.0), Vector2(2.42, 0.8), Vector2(2.6, 0.55)]
	var low: float = 0.0
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var v: float = 0.0
		for step: Vector2 in steps:
			var u: float = t - step.x
			if u > 0.0 and u < 0.3:
				v += (sin(TAU * 74.0 * u) * exp(-u * 24.0) * 0.8 + rng.randf_range(-1.0, 1.0) * exp(-u * 80.0) * 0.35 + sin(TAU * 190.0 * u) * exp(-u * 40.0) * 0.25) * step.y
		for knock: Vector2 in knocks:
			var u2: float = t - knock.x
			if u2 > 0.0 and u2 < 0.4:
				v += (sin(TAU * 52.0 * u2) * exp(-u2 * 14.0) * 1.0 + rng.randf_range(-1.0, 1.0) * exp(-u2 * 50.0) * 0.5) * knock.y
		var drag: float = t - 2.6
		if drag > 0.0 and drag < 0.45:
			low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.2)
			v += low * sin(PI * drag / 0.45) * 0.45
		# A board's creak under the first steps.
		if t < 1.2:
			v += sin(TAU * (130.0 + 30.0 * sin(t * 3.0)) * t) * 0.04 * (0.5 + 0.5 * sin(t * 11.0))
		samples[i] = clampf(v, -1.0, 1.0)

	return _wav(samples)


static func make_shutter() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.3 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 61
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var v: float = rng.randf_range(-1.0, 1.0) * exp(-t * 150.0) * 0.5 + sin(TAU * 1900.0 * t) * exp(-t * 200.0) * 0.28
		var u: float = t - 0.07
		if u > 0.0:
			v += rng.randf_range(-1.0, 1.0) * exp(-u * 120.0) * 0.4 + sin(TAU * 820.0 * u) * exp(-u * 150.0) * 0.3
		samples[i] = clampf(v, -1.0, 1.0)

	return _wav(samples)


## The motor pushing the print out, a short whirr that climbs and falls (about a second and a half), and the click when it stops.
static func make_eject() -> AudioStreamWAV:
	var seconds: float = 1.7
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 67
	var phase: float = 0.0
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var run: float = clampf(t / 1.45, 0.0, 1.0)
		var freq: float = 130.0 + 85.0 * sin(PI * run * 0.9)
		phase += TAU * freq / MIX_RATE
		var env: float = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(1.3, 1.5, t))
		var tone: float = (sin(phase) + 0.5 * sin(phase * 2.0) + 0.3 * sin(phase * 3.0)) * 0.22
		var gear: float = 0.65 + 0.35 * sin(TAU * 34.0 * t)
		var v: float = tone * gear * env + rng.randf_range(-1.0, 1.0) * 0.05 * env
		var u: float = t - 1.52
		if u > 0.0:
			v += rng.randf_range(-1.0, 1.0) * exp(-u * 140.0) * 0.4 + sin(TAU * 1100.0 * u) * exp(-u * 180.0) * 0.25
		samples[i] = clampf(v, -1.0, 1.0)

	return _wav(samples)
