class_name PlaceholderAudio
extends RefCounted

## Generates simple stand-in sounds in code, so a scene can be played and tested
## before its recorded audio exists. Every function returns a new
## AudioStreamWAV; callers keep the one they need. Replace the call with a real
## stream (an exported AudioStream) once the recording is ready.

const MIX_RATE: int = 22050


## A short mechanical click, like a cassette key or a photo corner snapping.
static func make_click() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.09 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var noise: float = rng.randf_range(-1.0, 1.0) * exp(-t * 90.0)
		var thump: float = 0.6 * sin(TAU * 180.0 * t) * exp(-t * 60.0)
		samples[i] = (noise * 0.5 + thump) * 0.8

	return _to_wav(samples, false)


## A heavier stop: the tape mechanism clunking to a halt.
static func make_clunk() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.25 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 23

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var body: float = sin(TAU * 85.0 * t) * exp(-t * 22.0)
		var grit: float = rng.randf_range(-1.0, 1.0) * exp(-t * 55.0) * 0.4
		samples[i] = (body + grit) * 0.8

	return _to_wav(samples, false)


## A fast tape whirr that rises in pitch, for rewinding.
static func make_rewind(seconds: float = 2.2) -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var phase: float = 0.0

	for i: int in samples.size():
		var progress: float = float(i) / samples.size()
		var frequency: float = lerpf(380.0, 1100.0, progress)
		phase += TAU * frequency / MIX_RATE
		var flutter: float = 0.6 + 0.4 * sin(TAU * 38.0 * progress * seconds)
		var envelope: float = minf(progress * 8.0, 1.0) * minf((1.0 - progress) * 8.0, 1.0)
		samples[i] = (1.0 if sin(phase) > 0.0 else -1.0) * flutter * envelope * 0.12

	return _to_wav(samples, false)


## Soft filtered noise that loops seamlessly: steady rain on metal.
static func make_rain_loop(seconds: float = 4.0) -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var smoothed: float = 0.0

	for i: int in samples.size():
		smoothed = lerpf(smoothed, rng.randf_range(-1.0, 1.0), 0.35)
		samples[i] = smoothed * 0.35

	return _to_wav(samples, true)


## A heavy boot landing on wooden boards: a low thump with a dry knock.
static func make_footstep() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.34 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 61
	var smoothed: float = 0.0

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var thump: float = sin(TAU * 62.0 * t) * exp(-t * 16.0)
		smoothed = lerpf(smoothed, rng.randf_range(-1.0, 1.0), 0.25)
		var knock: float = smoothed * exp(-t * 34.0) * 0.7
		var board: float = sin(TAU * 140.0 * t) * exp(-t * 26.0) * 0.35
		samples[i] = (thump + knock + board) * 0.85

	return _to_wav(samples, false)


## A stiff iron lever thrown over: a dull thud and a short scrape of metal.
static func make_lever() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.32 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 47
	var smoothed: float = 0.0

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		smoothed = lerpf(smoothed, rng.randf_range(-1.0, 1.0), 0.18)
		var scrape: float = smoothed * minf(t * 14.0, 1.0) * exp(-t * 9.0) * 0.5
		var thud: float = sin(TAU * 120.0 * t) * exp(-t * 40.0) * 0.7 if t > 0.16 else 0.0
		var ring: float = sin(TAU * 640.0 * t) * exp(-t * 35.0) * 0.12 if t > 0.16 else 0.0
		samples[i] = scrape + thud + ring

	return _to_wav(samples, false)


## A heavy mechanical CLANK-THUD that echoes away down the rails.
static func make_iron_clank() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(1.8 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 61

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var clank: float = (
			sin(TAU * 310.0 * t) + 0.7 * sin(TAU * 477.0 * t) + 0.5 * sin(TAU * 913.0 * t)
		) * exp(-t * 9.0) * 0.38
		var thud: float = sin(TAU * 62.0 * t) * exp(-t * 14.0) * 0.9 if t > 0.12 else 0.0
		var grit: float = rng.randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.35
		# An echo of the clank, fainter and later.
		var echo_t: float = t - 0.55
		var echo: float = 0.0
		if echo_t > 0.0:
			echo = (sin(TAU * 308.0 * echo_t) + 0.6 * sin(TAU * 475.0 * echo_t)) * exp(-echo_t * 7.0) * 0.12
		samples[i] = clampf(clank + thud + grit + echo, -1.0, 1.0)

	return _to_wav(samples, false)


## A brass token dropping into a metal tray and rattling to rest.
static func make_coin_clatter() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.7 * MIX_RATE))
	var hits: Array[float] = [0.0, 0.11, 0.2, 0.27, 0.32]

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var value: float = 0.0
		for h: int in hits.size():
			var local: float = t - hits[h]
			if local < 0.0:
				continue

			var strength: float = 0.5 / (1.0 + h * 1.4)
			value += (
				sin(TAU * (2400.0 - h * 160.0) * local)
				+ 0.5 * sin(TAU * (3650.0 - h * 200.0) * local)
			) * exp(-local * 70.0) * strength

		samples[i] = clampf(value, -1.0, 1.0)

	return _to_wav(samples, false)


## A subtle burst of radio static with a stutter, like a memory failing to line up: noise gated
## in uneven chunks, a little bit-crushed, a low dropout hum under it. About 0.55 s, quiet.
static func make_static_glitch() -> AudioStreamWAV:
	var seconds: float = 0.55
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 404
	var smoothed: float = 0.0
	var held: float = 0.0
	# The gate: chunk lengths in seconds, alternating open and shut.
	var chunks: Array[float] = [0.07, 0.03, 0.11, 0.05, 0.05, 0.02, 0.14, 0.08]
	var chunk_ends: Array[float] = []
	var total: float = 0.0
	for length: float in chunks:
		total += length
		chunk_ends.append(total)

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var open: bool = true
		for k: int in chunk_ends.size():
			if t < chunk_ends[k]:
				open = k % 2 == 0
				break

		var noise: float = rng.randf_range(-1.0, 1.0)
		smoothed = lerpf(smoothed, noise, 0.6)
		# Every few samples the value is held: a rough, crushed texture.
		if i % 3 == 0:
			held = smoothed

		var envelope: float = clampf(1.0 - t / seconds, 0.0, 1.0)
		var hum: float = sin(TAU * 55.0 * t) * 0.12 * envelope
		samples[i] = ((held * 0.32 if open else 0.0) + hum) * envelope

	return _to_wav(samples, false)


## One bright metallic clink, a small token set down on wood: a ringing overtone pair over a
## tiny knock, decaying in about a second.
static func make_metal_clink() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(1.0 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 512

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var ring: float = (
			sin(TAU * 3120.0 * t) * 0.55
			+ sin(TAU * 4710.0 * t) * 0.3
			+ sin(TAU * 6330.0 * t) * 0.14
		) * exp(-t * 9.0)
		var knock: float = rng.randf_range(-1.0, 1.0) * exp(-t * 400.0) * 0.5
		samples[i] = clampf((ring + knock) * 0.7, -1.0, 1.0)

	return _to_wav(samples, false)


## A heavy iron latch thrown open: a hard metallic clack on a deep knock, with a short ring.
static func make_iron_clack() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.8 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2310
	var smoothed: float = 0.0

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var knock: float = sin(TAU * 74.0 * t) * exp(-t * 9.0)
		var body: float = sin(TAU * 190.0 * t) * exp(-t * 20.0) * 0.6
		smoothed = lerpf(smoothed, rng.randf_range(-1.0, 1.0), 0.8)
		var crack: float = smoothed * exp(-t * 90.0) * 1.0
		var ring: float = (sin(TAU * 1180.0 * t) * 0.35 + sin(TAU * 2310.0 * t) * 0.22 + sin(TAU * 3720.0 * t) * 0.12) * exp(-t * 14.0)
		samples[i] = clampf((knock + body + crack + ring) * 0.9, -1.0, 1.0)

	return _to_wav(samples, false)


## The line being cut at the other end: a soft, hollow click, and the hiss drops away.
static func make_disconnect_click() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.45 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 909
	var smoothed: float = 0.0

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var hollow: float = sin(TAU * 310.0 * t) * exp(-t * 38.0) * 0.8
		var body: float = sin(TAU * 150.0 * t) * exp(-t * 26.0) * 0.5
		smoothed = lerpf(smoothed, rng.randf_range(-1.0, 1.0), 0.3)
		var tick: float = smoothed * exp(-t * 160.0) * 0.5
		var line: float = rng.randf_range(-1.0, 1.0) * 0.05 * exp(-t * 14.0)
		samples[i] = clampf(hollow + body + tick + line, -1.0, 1.0)

	return _to_wav(samples, false)


## A breathy whisper of seven syllables ("you're not sup-posed to be here"): shaped noise, no pitch.
static func make_whisper() -> AudioStreamWAV:
	var seconds: float = 1.9
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3003
	# Syllable starts and lengths, and how bright each is (a hiss for the s and h sounds).
	var syllables: Array[Vector3] = [
		Vector3(0.10, 0.18, 0.3), Vector3(0.36, 0.2, 0.2), Vector3(0.66, 0.14, 0.7), Vector3(0.84, 0.18, 0.4),
		Vector3(1.08, 0.14, 0.7), Vector3(1.26, 0.12, 0.3), Vector3(1.46, 0.3, 0.9),
	]
	var low: float = 0.0
	var band: float = 0.0
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var level: float = 0.0
		var brightness: float = 0.4
		for syllable: Vector3 in syllables:
			var local: float = t - syllable.x
			if local >= 0.0 and local <= syllable.y:
				level = sin(PI * local / syllable.y)
				brightness = syllable.z

		var noise: float = rng.randf_range(-1.0, 1.0)
		# Brighter syllables keep more of the highs.
		low = lerpf(low, noise, lerpf(0.18, 0.7, brightness))
		band = lerpf(band, noise - low, 0.5)
		samples[i] = clampf((band * 1.2 + low * 0.5) * level * 0.9, -1.0, 1.0)

	return _to_wav(samples, false)


## A violent grab: a deep boom, a crack and a dissonant shriek that falls away. As loud as it gets.
static func make_grab_impact() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(1.1 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6661
	var smoothed: float = 0.0

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var boom: float = sin(TAU * 41.0 * t) * exp(-t * 4.5)
		var thud: float = sin(TAU * 88.0 * t) * exp(-t * 11.0) * 0.8
		smoothed = lerpf(smoothed, rng.randf_range(-1.0, 1.0), 0.75)
		var crack: float = smoothed * exp(-t * 28.0) * 1.1
		var sweep: float = 1.0 - 0.45 * minf(t * 1.8, 1.0)
		var shriek: float = (
			sin(TAU * 910.0 * sweep * t) + sin(TAU * 1337.0 * sweep * t) * 0.8 + sin(TAU * 2120.0 * sweep * t) * 0.5
		) * exp(-t * 3.2) * 0.3
		samples[i] = clampf((boom + thud + crack + shriek) * 0.95, -1.0, 1.0)

	return _to_wav(samples, false)


static func _to_wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i: int in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes

	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()

	return wav


## A fire's soft hiss with random pops, looping seamlessly.
static func make_fire_crackle(seconds: float = 4.0) -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 47
	var smoothed: float = 0.0
	var pop_left: int = 0
	var pop_gain: float = 0.0

	for i: int in samples.size():
		smoothed = lerpf(smoothed, rng.randf_range(-1.0, 1.0), 0.12)
		if pop_left <= 0 and rng.randf() < 0.0009:
			pop_left = int(rng.randf_range(0.002, 0.012) * MIX_RATE)
			pop_gain = rng.randf_range(0.25, 0.7)

		var pop: float = 0.0
		if pop_left > 0:
			pop = rng.randf_range(-1.0, 1.0) * pop_gain * (float(pop_left) / MIX_RATE * 90.0)
			pop_left -= 1

		samples[i] = smoothed * 0.16 + pop * 0.5

	return _to_wav(samples, true)


# ----------------------------------------------------------------------
# Doors and locks
# ----------------------------------------------------------------------
## The latch bolt pulled back by the handle: a small tick, then a duller one.
static func make_door_latch() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.16 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 83

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var first: float = (
			rng.randf_range(-1.0, 1.0) * exp(-t * 260.0) * 0.5
			+ sin(TAU * 2300.0 * t) * exp(-t * 170.0) * 0.45
		)
		var late: float = t - 0.055
		var second: float = 0.0
		if late > 0.0:
			second = (
				sin(TAU * 950.0 * late) * exp(-late * 110.0) * 0.4
				+ sin(TAU * 150.0 * late) * exp(-late * 70.0) * 0.5
			)
		samples[i] = clampf(first + second, -1.0, 1.0)

	return _to_wav(samples, false)


## A door pulled shut: the latch bolt snapping home in its keeper.
static func make_door_latch_close() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.3 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 89

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var knock: float = sin(TAU * 105.0 * t) * exp(-t * 38.0) * 0.8
		var ring: float = (
			sin(TAU * 1500.0 * t) + 0.5 * sin(TAU * 2350.0 * t)
		) * exp(-t * 85.0) * 0.3
		var grit: float = rng.randf_range(-1.0, 1.0) * exp(-t * 190.0) * 0.45
		samples[i] = clampf(knock + ring + grit, -1.0, 1.0)

	return _to_wav(samples, false)


## A heavy door coming to rest against the wall or its frame.
static func make_door_thud() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.45 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 97
	var smoothed: float = 0.0

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		smoothed = lerpf(smoothed, rng.randf_range(-1.0, 1.0), 0.3)
		var body: float = sin(TAU * 58.0 * t) * exp(-t * 12.0)
		var wood: float = sin(TAU * 140.0 * t) * exp(-t * 26.0) * 0.4
		var slap: float = smoothed * exp(-t * 45.0) * 0.5
		samples[i] = clampf((body + wood + slap) * 0.8, -1.0, 1.0)

	return _to_wav(samples, false)


## A key sliding into a lock: a thin metal scrape that ends on a tick as it seats.
static func make_key_insert() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.42 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 101
	var smoothed: float = 0.0

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		smoothed = lerpf(smoothed, rng.randf_range(-1.0, 1.0), 0.55)
		var ridges: float = 0.55 + 0.45 * sin(TAU * 62.0 * t)
		var scrape: float = 0.0
		if t < 0.33:
			scrape = smoothed * ridges * minf(t * 30.0, 1.0) * minf((0.33 - t) * 30.0, 1.0) * 0.32

		var seated: float = t - 0.34
		var tick: float = 0.0
		if seated > 0.0:
			tick = (
				sin(TAU * 2700.0 * seated) * exp(-seated * 190.0) * 0.5
				+ sin(TAU * 420.0 * seated) * exp(-seated * 120.0) * 0.4
			)
		samples[i] = clampf(scrape + tick, -1.0, 1.0)

	return _to_wav(samples, false)


## A key forced round in a stiff old lock: grinding that catches and slips.
static func make_key_turn(seconds: float = 0.7) -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 107
	var slip_phase: float = 0.0
	var y1: float = 0.0
	var y2: float = 0.0
	var pole: float = 0.986

	for i: int in samples.size():
		var progress: float = float(i) / samples.size()
		var strain: float = 0.5 + 0.5 * sin(TAU * 4.0 * progress + 1.0)
		var drive: float = sin(PI * progress) * (0.5 + 0.5 * strain)
		slip_phase += (16.0 + 14.0 * drive) / MIX_RATE
		var knock: float = 0.0
		if slip_phase >= 1.0:
			slip_phase -= 1.0
			knock = rng.randf_range(0.5, 1.0) * drive

		var omega: float = TAU * (1150.0 + 250.0 * strain) / MIX_RATE
		var y: float = knock + 2.0 * pole * cos(omega) * y1 - pole * pole * y2
		y2 = y1
		y1 = y
		var grind: float = rng.randf_range(-1.0, 1.0) * drive * 0.025
		samples[i] = clampf(y * 0.22 + grind, -1.0, 1.0)

	return _to_wav(samples, false)


## The lock's bolt thrown back: one heavy metallic knock.
static func make_bolt_throw() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.4 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 113

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var thunk: float = sin(TAU * 78.0 * t) * exp(-t * 24.0) * 0.9
		var ring: float = (
			sin(TAU * 640.0 * t) + 0.6 * sin(TAU * 1480.0 * t)
		) * exp(-t * 38.0) * 0.28
		var grit: float = rng.randf_range(-1.0, 1.0) * exp(-t * 150.0) * 0.4
		samples[i] = clampf(thunk + ring + grit, -1.0, 1.0)

	return _to_wav(samples, false)


## A locked door tried hard: the latch rattling in its keeper, three times, weaker.
static func make_locked_rattle() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.5 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 127
	var hits: Array[float] = [0.0, 0.13, 0.26]

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var value: float = 0.0
		for h: int in hits.size():
			var local: float = t - hits[h]
			if local < 0.0:
				continue

			var strength: float = 0.9 / (1.0 + h * 0.9)
			value += (
				(sin(TAU * 880.0 * local) + 0.6 * sin(TAU * 1730.0 * local)) * exp(-local * 52.0) * 0.3
				+ sin(TAU * 120.0 * local) * exp(-local * 45.0) * 0.5
				+ rng.randf_range(-1.0, 1.0) * exp(-local * 170.0) * 0.35
			) * strength

		samples[i] = clampf(value, -1.0, 1.0)

	return _to_wav(samples, false)


## A receiver lifted off its hook or put back: a short plastic knock and a click.
static func make_receiver_knock() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.3 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 101

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var knock: float = sin(TAU * 210.0 * t) * exp(-t * 38.0) * 0.7
		var plastic: float = rng.randf_range(-1.0, 1.0) * exp(-t * 130.0) * 0.4
		var click: float = sin(TAU * 1700.0 * (t - 0.14)) * exp(-(t - 0.14) * 160.0) * 0.25 if t > 0.14 else 0.0
		samples[i] = knock + plastic + click

	return _to_wav(samples, false)


## The electrical hum of a failing street lamp's ballast, looping: a low mains buzz with
## its harmonics and a slow, uneven waver.
static func make_lamp_hum(seconds: float = 2.0) -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 131
	var grit: float = 0.0

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		grit = lerpf(grit, rng.randf_range(-1.0, 1.0), 0.3)
		# Whole numbers of cycles in the loop, so it joins without a click.
		var buzz: float = (
			sin(TAU * 100.0 * t) * 0.5
			+ sin(TAU * 200.0 * t) * 0.3
			+ sin(TAU * 300.0 * t) * 0.18
			+ sin(TAU * 500.0 * t) * 0.08
		)
		var waver: float = 0.75 + 0.25 * sin(TAU * 1.0 * t)
		samples[i] = buzz * waver * 0.55 + grit * 0.06

	return _to_wav(samples, true)


## A lamp striking again after darkness: a sharp electric snap and a short ring.
static func make_lamp_pop() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.35 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 137

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var snap: float = rng.randf_range(-1.0, 1.0) * exp(-t * 160.0) * 0.9
		var zap: float = sin(TAU * 2600.0 * t) * exp(-t * 90.0) * 0.35
		var thump: float = sin(TAU * 90.0 * t) * exp(-t * 28.0) * 0.5
		samples[i] = snap + zap + thump

	return _to_wav(samples, false)


## One step of a heavy steel combination dial: TICK TICK, two short hard ticks a hair apart (the second a little lighter) with a dull ring
## of the housing behind them.
static func make_dial_tick() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.26 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 40
	var smoothed: float = 0.0
	var starts: Array[float] = [0.0, 0.068]
	var levels: Array[float] = [1.0, 0.72]

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		smoothed = lerpf(smoothed, rng.randf_range(-1.0, 1.0), 0.7)
		var value: float = 0.0
		for tick_index: int in starts.size():
			var local: float = t - starts[tick_index]
			if local < 0.0:
				continue

			var tick: float = smoothed * exp(-local * 380.0) * 0.8
			var knock: float = sin(TAU * (210.0 - 40.0 * float(tick_index)) * local) * exp(-local * 55.0) * 0.5
			var ring: float = (sin(TAU * 1620.0 * local) * 0.22 + sin(TAU * 2740.0 * local) * 0.12) * exp(-local * 60.0)
			value += (tick + knock + ring) * levels[tick_index]

		samples[i] = clampf(value, -1.0, 1.0)

	return _to_wav(samples, false)


## The latch of a lockbox letting go: a heavy CLACK of the bolt coming out of its keeper, and a lighter CLICK of the catch behind it.
static func make_lockbox_latch() -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(0.7 * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1994
	var smoothed: float = 0.0

	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		smoothed = lerpf(smoothed, rng.randf_range(-1.0, 1.0), 0.75)
		var clack: float = (
			smoothed * exp(-t * 110.0) * 0.9
			+ sin(TAU * 96.0 * t) * exp(-t * 12.0) * 0.8
			+ sin(TAU * 240.0 * t) * exp(-t * 26.0) * 0.5
			+ (sin(TAU * 1480.0 * t) * 0.3 + sin(TAU * 2980.0 * t) * 0.16) * exp(-t * 17.0)
		)
		var click: float = 0.0
		var late: float = t - 0.17
		if late > 0.0:
			click = (
				rng.randf_range(-1.0, 1.0) * exp(-late * 320.0) * 0.55
				+ sin(TAU * 3100.0 * late) * exp(-late * 140.0) * 0.5
				+ sin(TAU * 330.0 * late) * exp(-late * 70.0) * 0.3
			)

		samples[i] = clampf(clack + click, -1.0, 1.0)

	return _to_wav(samples, false)


## A wooden drawer on its runners, made from the drawer's own motion (`DeskDrawer.get_profile`), so that the sound goes with what is seen: the scrape
## follows the drawer's speed (a rough band of noise whose grain gets quicker as it does, with a low groan of old wood under it), the break away is a
## small tack, and every knock against the stop is a dull thump of wood with a short rattle of what lies in the drawer after it. `speeds` are
## recorded every `step_seconds`, `hits` are (time, strength 0 to 1) pairs, `seconds` the length of the sound.
static func make_drawer_slide(speeds: PackedFloat32Array, step_seconds: float, hits: Array[Vector2], seconds: float, opening: bool) -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1989 if opening else 1991
	var peak: float = 0.001
	for speed: float in speeds:
		peak = maxf(peak, absf(speed))

	var broke_at: float = -1.0
	for index: int in speeds.size():
		if absf(speeds[index]) > 0.02 * peak:
			broke_at = float(index) * step_seconds
			break

	var fast: float = 0.0
	var slow: float = 0.0
	var knock_fast: float = 0.0
	var groan_phase: float = 0.0
	var grain_phase: float = 0.0
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var at: float = clampf(t / step_seconds, 0.0, float(speeds.size() - 1))
		var index: int = int(floorf(at))
		var next: int = mini(index + 1, speeds.size() - 1)
		var speed: float = absf(lerpf(speeds[index], speeds[next], at - float(index))) / peak

		# The scrape: noise between about 100 Hz and 1.2 kHz, louder and grainier the faster the drawer goes.
		var white: float = rng.randf_range(-1.0, 1.0)
		fast = lerpf(fast, white, 0.3)
		slow = lerpf(slow, fast, 0.035)
		grain_phase += TAU * (14.0 + 52.0 * speed) / MIX_RATE
		var grain: float = 0.62 + 0.38 * sin(grain_phase) * sin(grain_phase * 0.37 + 1.1)
		var scrape: float = (fast - slow) * pow(speed, 0.85) * grain * 0.55

		# The groan of old wood: a low, slightly rough tone that climbs with the speed.
		groan_phase += TAU * (96.0 + 70.0 * speed + 6.0 * sin(t * 9.0)) / MIX_RATE
		var groan: float = (sin(groan_phase) + 0.45 * sin(groan_phase * 2.01)) * pow(speed, 1.4) * 0.085
		var value: float = scrape + groan

		# The tack as it breaks away from its runners.
		if broke_at >= 0.0:
			var tack: float = t - broke_at
			if tack > 0.0 and tack < 0.12:
				value += (
					white * exp(-tack * 190.0) * 0.42
					+ sin(TAU * 1450.0 * tack) * exp(-tack * 170.0) * 0.18
					+ sin(TAU * 150.0 * tack) * exp(-tack * 62.0) * 0.3
				) * 0.55

		# The knocks against the stop.
		knock_fast = lerpf(knock_fast, white, 0.5)
		for hit: Vector2 in hits:
			var u: float = t - hit.x
			if u <= 0.0 or u > 0.6:
				continue

			var strength: float = hit.y
			var knock: float = (
				sin(TAU * 74.0 * u) * exp(-u * 26.0) * 0.8
				+ sin(TAU * 188.0 * u + 0.4) * exp(-u * 48.0) * 0.45
				+ knock_fast * exp(-u * 85.0) * 0.5
			)
			var rattle: float = 0.0
			if u > 0.03:
				rattle = white * exp(-(u - 0.03) * 55.0) * (0.55 + 0.45 * sin(TAU * 31.0 * u)) * 0.16
			value += (knock + rattle) * strength * 0.88

		samples[i] = clampf(value, -1.0, 1.0)

	return _to_wav(samples, false)


## An old board of a wooden stair groaning under a step: a low, rough tone that slides a little while the wood sticks and slips (the pulsing is what makes it a
## creak), with a soft knock of the board where it starts. `seed_value` makes each one different.
static func make_stair_creak(seconds: float = 0.55, seed_value: int = 1) -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var start_frequency: float = rng.randf_range(95.0, 150.0)
	var end_frequency: float = start_frequency * rng.randf_range(0.7, 1.3)
	var slip_rate: float = rng.randf_range(24.0, 44.0)
	var phase: float = 0.0
	var slip_phase: float = 0.0
	var smoothed: float = 0.0
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var progress: float = t / seconds
		var frequency: float = lerpf(start_frequency, end_frequency, progress) * (1.0 + 0.05 * sin(TAU * 6.0 * t))
		phase += TAU * frequency / MIX_RATE
		slip_phase += TAU * slip_rate * (1.0 + 0.3 * sin(TAU * 3.1 * t)) / MIX_RATE
		# The board sticks, then lets go, again and again.
		var slip: float = pow(maxf(sin(slip_phase), 0.0), 1.6)
		var saw: float = fmod(phase / TAU, 1.0) * 2.0 - 1.0
		var tone: float = (saw + 0.5 * sin(phase * 3.0)) * slip
		smoothed = lerpf(smoothed, tone + rng.randf_range(-0.25, 0.25) * slip, 0.35)
		var envelope: float = minf(progress * 14.0, 1.0) * pow(1.0 - progress, 1.3)
		var knock: float = sin(TAU * 88.0 * t) * exp(-t * 38.0) * 0.5
		samples[i] = clampf((smoothed * envelope * 0.55 + knock) * 0.7, -1.0, 1.0)

	return _to_wav(samples, false)


## Dry leaves and low twigs pushed aside by something small going through them: many short, bright grains of noise (the leaves' edges brushing past each other), thicker where it
## pushes hardest (two or three pushes over `seconds`), now and then the tiny dry snap of a twig; no thump of its own. `seed_value` makes each one different.
static func make_leaf_rustle(seconds: float = 0.6, seed_value: int = 1) -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	# The pushes: when (s), how long (s), how hard.
	var pushes: Array[Vector3] = []
	for k: int in rng.randi_range(2, 3):
		pushes.append(Vector3(rng.randf_range(0.15, 0.75) * seconds, rng.randf_range(0.16, 0.3) * seconds, rng.randf_range(0.6, 1.0)))
	var t: float = 0.0
	while t < seconds:
		var level: float = 0.0
		for push: Vector3 in pushes:
			var d: float = (t - push.x) / push.y
			level += push.z * exp(-d * d)
		level = minf(level, 1.0)
		# About 450 grains a second where it pushes hardest; a twig about 5 a second.
		if rng.randf() < 0.9 * level:
			_add_leaf_grain(samples, int(t * MIX_RATE), int(rng.randf_range(0.004, 0.022) * MIX_RATE), rng.randf_range(0.25, 1.0) * level, rng.randf_range(0.3, 0.75), rng)
		if rng.randf() < 0.01 * level:
			_add_twig_snap(samples, int(t * MIX_RATE), rng.randf_range(0.4, 0.8) * level, rng)
		t += 0.002
	return _finish_leaves(samples, seconds, 0.015, 0.06)


## A small paw coming down on leaf litter: a soft, low touch and a quick crunch of a few leaves. `seed_value` makes each one different.
static func make_leaf_patter(seed_value: int = 1) -> AudioStreamWAV:
	var seconds: float = 0.1
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(int(seconds * MIX_RATE))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var frequency: float = rng.randf_range(70.0, 110.0)
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		samples[i] = sin(TAU * frequency * t) * exp(-t * 80.0) * 0.35
	for k: int in rng.randi_range(3, 6):
		_add_leaf_grain(samples, int(rng.randf_range(0.0, 0.035) * MIX_RATE), int(rng.randf_range(0.003, 0.012) * MIX_RATE), rng.randf_range(0.4, 1.0), rng.randf_range(0.3, 0.6), rng)
	return _finish_leaves(samples, seconds, 0.002, 0.03, false)


## One grain of the leaves: a short burst of noise (`smooth` the one-pole smoothing: lower is duller), a 1 ms rise and a fast fall.
static func _add_leaf_grain(samples: PackedFloat32Array, start: int, length: int, loudness: float, smooth: float, rng: RandomNumberGenerator) -> void:
	var held: float = 0.0
	var rise: float = 0.001 * MIX_RATE
	for j: int in length:
		var i: int = start + j
		if i >= samples.size():
			return
		held = lerpf(held, rng.randf_range(-1.0, 1.0), smooth)
		samples[i] += held * minf(float(j) / rise, 1.0) * exp(-4.0 * float(j) / float(maxi(length, 1))) * loudness * 0.35


## A twig snapping under a small weight: a click and a short, high ring.
static func _add_twig_snap(samples: PackedFloat32Array, start: int, loudness: float, rng: RandomNumberGenerator) -> void:
	var ring: float = rng.randf_range(2500.0, 4500.0)
	for j: int in int(0.008 * MIX_RATE):
		var i: int = start + j
		if i >= samples.size():
			return
		var t: float = float(j) / MIX_RATE
		samples[i] += (rng.randf_range(-1.0, 1.0) * exp(-t / 0.0012) + sin(TAU * ring * t) * exp(-t / 0.0025) * 0.6) * loudness * 0.6


## The leaves' sounds finished alike: faded in and out (`fade_in`, `fade_out` seconds), a gentle high-pass (about 250 Hz: no rumble; `high_pass` off keeps a paw's low touch), and
## brought to the same peak.
static func _finish_leaves(samples: PackedFloat32Array, seconds: float, fade_in: float, fade_out: float, high_pass: bool = true) -> AudioStreamWAV:
	var previous_in: float = 0.0
	var previous_out: float = 0.0
	var peak: float = 0.0
	for i: int in samples.size():
		var t: float = float(i) / MIX_RATE
		var x: float = samples[i] * minf(t / fade_in, 1.0) * clampf((seconds - t) / fade_out, 0.0, 1.0)
		if high_pass:
			var y: float = 0.93 * (previous_out + x - previous_in)
			previous_in = x
			previous_out = y
			x = y
		samples[i] = x
		peak = maxf(peak, absf(x))
	var gain: float = 0.8 / peak if peak > 0.0001 else 1.0
	for i: int in samples.size():
		samples[i] = clampf(samples[i] * gain, -1.0, 1.0)
	return _to_wav(samples, false)
