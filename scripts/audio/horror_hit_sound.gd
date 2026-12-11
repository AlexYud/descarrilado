class_name HorrorHitSound
extends RefCounted

## The horror hit of the signal tower's third photograph (`TowerCameraSequence._final_vision`): in the flash, the hanging figure is there. One sound, played once, at the moment the figure is made visible.
## The wagon's last scare plays it too, the frame after the head's face is clear in the corridor door (`FinaleDoorScene`), with the ending riser.
##
## The recording (`placeholder_horror_hit.mp3`, 4.10 s) is a swell into a hit: its first 0.2 s is a faint rise (under -25 dB until 0.11 s, -13 dB at 0.20 s), the impact is loud from 0.22 s and its strongest stretch is
## 0.28 to 0.40 s (RMS about -6 dB, peaks 0 dB), it then sustains at -8 to -17 dB, dies away from 2.0 s and has gone by 3.26 s (silence to the end). Measured on 10 ms RMS windows. It is played from `START` (the faint rise is
## skipped: it would be heard before the picture), so that its impact lands `IMPACT_AT - START` after the call; the call is made on the frame the figure appears, which is the peak of the flash (`vision_flash`), so the
## strongest stretch begins 0.04 s after the picture: heard together. It is played to `END` and faded out over `FADE`. Heard flat (she hears it, it is not in the world), at `VOLUME_DB`: the recording peaks at 0 dB and averages
## -14 dB, which would be far over the rest of the mix (the scream and the shutter are about 12 dB under it), so it is taken down; only a
## little (2026-12-08: raised from -9 dB at the user's request: the hanging body's hit should hit hard; its peaks are at -3.5 dB).

const PATH: String = "res://assets/audios/placeholder_horror_hit.mp3"
const START: float = 0.24
const IMPACT_AT: float = 0.28
const END: float = 3.0
const FADE: float = 0.7
const VOLUME_DB: float = -3.5

static var _stream: AudioStream = null


static func stream() -> AudioStream:
	if _stream == null and ResourceLoader.exists(PATH):
		_stream = load(PATH) as AudioStream
	return _stream


## How long a play lasts, and how long after the call the impact is heard.
static func length() -> float:
	return END - START


static func impact_delay() -> float:
	return IMPACT_AT - START


## Plays it, once, flat. Returns the player (null if there is no file); it frees itself.
static func play_flat(parent: Node, volume_db: float = VOLUME_DB) -> AudioStreamPlayer:
	var sound: AudioStream = stream()
	if sound == null or parent == null or not parent.is_inside_tree():
		return null

	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = "HorrorHit"
	player.stream = sound
	player.volume_db = volume_db
	parent.add_child(player)
	player.play(START)
	var out: Tween = player.create_tween()
	out.tween_interval(length() - FADE)
	out.tween_property(player, "volume_db", -60.0, FADE)
	out.tween_callback(player.queue_free)
	return player
