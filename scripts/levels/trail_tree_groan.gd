extends TrailEncounter
class_name TrailTreeGroan

## A trunk groaning somewhere off the trail, deeper in the woods: one irregular sound from where nobody walks, and nothing to see (no tree moves, nothing is added to the forest).
## Only the `ForestDirector` plays it (`play_at`, at the spot's own place for it, 20 to 24 units off the trail): it has no line and no key of its own (`directed`).
##
## **The sound** is the project's wooden creak (`SOUND_PATH`, not changed) a little lower (`pitch`, give or take `pitch_jitter`), in 3D `above_ground` over the forest floor there, on the
## master bus (never an ambience bus: the tower's photographs hush those), and a little more dulled by its distance than Godot's default (`filter_cutoff_hz`, `filter_db`: a restrained
## shelf, not a muffle). It plays once and frees itself.
## **Off by default** (`ForestDirector.groan_enabled`). Measured through the engine's mix on 2026-12-10 (the Dummy audio driver, the master bus recorded), the recording stays a short
## two-part creak even lowered to 0.8 and 22 to 30 units off: 0.86 s long, its loud part 0.46 s (a burst, then a weaker one 0.4 s later), a 345 Hz stick-slip grain, its weight between
## 250 Hz and 4 kHz. That is a chair, a bench or a floorboard taking weight, not a trunk in the wind (long, low and slowly bending in pitch). It waits for a better recording.

## Raised as it starts, and when it has finished (`&"heard"`).
signal began
signal ended(reason: StringName)

const SOUND_PATH: String = "res://assets/audios/placeholder_wooden_creak.mp3"

## The sound (empty: `SOUND_PATH`).
@export var stream: AudioStream = null
## Its loudness `unit_size` units from it, and how far it carries.
@export var volume_db: float = 6.0
@export var unit_size: float = 6.0
@export var max_distance: float = 60.0
## Lower than recorded (a bigger, slower thing), give or take a little.
@export var pitch: float = 0.8
@export var pitch_jitter: float = 0.03
## Godot's distance shelf: from `filter_cutoff_hz` up, as deep as its distance makes it (at most `filter_db`).
@export var filter_cutoff_hz: float = 1500.0
@export var filter_db: float = -18.0
## How high over the forest floor it sounds (a trunk, not the ground).
@export var above_ground: float = 3.0


func _init() -> void:
	directed = true


## Plays it once at `where` (x, z: on the forest floor there, `above_ground` up). False if it cannot (it is already playing, or there is no sound).
func play_at(where: Vector2) -> bool:
	if playing:
		return false
	var sound_stream: AudioStream = stream if stream != null else load(SOUND_PATH) as AudioStream
	if sound_stream == null:
		return false

	var player: Node3D = find_player()
	var floor_y: float = ground_at(where, player.global_position.y - 0.83 if player != null else 0.0)
	var sound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	sound.name = "TreeGroan"
	sound.stream = sound_stream
	sound.volume_db = volume_db
	sound.unit_size = unit_size
	sound.max_distance = max_distance
	sound.pitch_scale = pitch + randf_range(-pitch_jitter, pitch_jitter)
	sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	sound.attenuation_filter_cutoff_hz = filter_cutoff_hz
	sound.attenuation_filter_db = filter_db
	sound.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(sound)
	sound.global_position = Vector3(where.x, floor_y + above_ground, where.y)
	sound.finished.connect(_on_finished.bind(sound))
	playing = true
	sound.play()
	began.emit()
	return true


func _on_finished(sound: AudioStreamPlayer3D) -> void:
	sound.queue_free()
	playing = false
	ended.emit(&"heard")
