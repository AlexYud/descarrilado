class_name PolaroidShutterSound
extends RefCounted

## The one sound of a Polaroid being taken, for every photograph in the signal tower: the three exposures of the upper cabin (`TowerCameraSequence`) and the shutter heard from the ground floor through the ceiling (`TowerGroundEncounter`).
## The print's ejection is a different sound and stays its own (`TowerGroundAudio`'s `eject`).

const PATH: String = "res://assets/audios/placeholder_polaroid_taking_picture.mp3"
## The recording (7.73 s) has 1.0 s of silence before the click (at 1.025 s), then the mechanism and the print's ejection until 3.34 s, then nothing: played from 1.0 to 3.4 s so that the sound is at the moment of the press.
const START: float = 1.0
const END: float = 3.4
const FADE: float = 0.12
## What is in the played stretch, measured on the recording (5 ms RMS and zero crossings), in seconds from the start of the play: the shutter's click at 0.0 (a lighter second click at 0.15, the mirror closing), a quiet gap, then the printing mechanism: its motor runs
## from 0.45 to 2.1 and ends on a last clunk at about 2.2. The picture on the screen follows these: the flash on the click, the print coming out of the camera while the motor runs, and out when it stops.
const CLICK_AT: float = 0.0
const MECHANISM_START: float = 0.45
const MECHANISM_END: float = 2.2


## How long a play lasts.
static func length() -> float:
	return END - START

static var _stream: AudioStream = null


static func stream() -> AudioStream:
	if _stream == null and ResourceLoader.exists(PATH):
		_stream = load(PATH) as AudioStream
	return _stream


## In her hands (not placed in the world): the upper cabin's photographs. Returns the player (null if there is no file).
static func play_flat(parent: Node, volume_db: float = 0.0) -> AudioStreamPlayer:
	var sound: AudioStream = stream()
	if sound == null or parent == null or not parent.is_inside_tree():
		return null

	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = "PolaroidShutter"
	player.stream = sound
	player.volume_db = volume_db
	parent.add_child(player)
	_arrange_end(player)
	return player


## From a place in the world (the cabin, heard through the ceiling): spatial, on `bus` (a bus of the floor's filtering) if one is given.
static func play_at(parent: Node, at: Vector3, volume_db: float = 0.0, bus: StringName = &"", unit_size: float = 6.0, max_distance: float = 40.0) -> AudioStreamPlayer3D:
	var sound: AudioStream = stream()
	if sound == null or parent == null or not parent.is_inside_tree():
		return null

	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.name = "PolaroidShutter"
	player.stream = sound
	player.volume_db = volume_db
	player.unit_size = unit_size
	player.max_distance = max_distance
	if not bus.is_empty():
		TowerGroundAudio.ensure_buses()
		player.bus = bus
		player.attenuation_filter_cutoff_hz = 2200.0
		player.attenuation_filter_db = -8.0
	parent.add_child(player)
	player.global_position = at
	_arrange_end(player)
	return player


## Plays from `START`, fades out over the last `FADE` seconds before `END` and frees itself.
static func _arrange_end(player: Node) -> void:
	player.call("play", START)
	var out: Tween = player.create_tween()
	out.tween_interval(length() - FADE)
	out.tween_property(player, "volume_db", -60.0, FADE)
	out.tween_callback(player.queue_free)
