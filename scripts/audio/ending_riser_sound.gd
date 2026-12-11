class_name EndingRiserSound
extends RefCounted

## The riser of the signal tower's last photograph: it begins with the hanging figure (`TowerCameraSequence._final_vision`, with the horror hit), builds under the throw, the fall and Sophia's call, and its climax is the cut to black. Its playback is
## the scene's clock (`TowerCameraSequence.final_clock`): every beat after the reveal waits on it, not on timers of its own.
## The wagon's last scare (`FinaleDoorScene`) plays it the same way, from its hit: its playback is that scene's clock too (`FinaleDoorScene.scare_clock`, less the output's latency), the
## black is on its loud plateau (5.5 s) and the UNRAILED title on its cut (`CUT_AT`).
##
## The recording (`placeholder_ending_riser.mp3`, 8.42 s) rises steadily from silence (under -50 dB for its first 0.4 s, -36 dB at 1 s, -22 dB at 3 s, -16 dB at 4.5 s) to a loud plateau from 6.0 s (-10 to -6 dB, 10 ms RMS) that ends in a hard cut at
## 6.48 s (-7 dB to -30 dB within 30 ms); after it a dull tail at -20 to -30 dB dies away by 8.4 s. Measured on 10 ms and 100 ms RMS windows. It is played from `START` (only the inaudible first 0.48 s skipped), so that its cut lands
## `CUT_AT` = 6.0 s after the reveal: the moment of the black. Its tail is let through the first of the black (a breath of it, then faded out over `TAIL_FADE`), never into the memory that follows. Heard flat (in her, not in the
## world) at `VOLUME_DB`: its plateau sits a few dB under the horror hit's impact and over the hum's last level.

const PATH: String = "res://assets/audios/placeholder_ending_riser.mp3"
const START: float = 0.48
const FILE_CUT: float = 6.48
const CUT_AT: float = FILE_CUT - START
const VOLUME_DB: float = -5.0
## After the cut: how long the tail is heard as it is, then faded out (seconds).
const TAIL_HOLD: float = 0.5
const TAIL_FADE: float = 1.1

static var _stream: AudioStream = null


static func stream() -> AudioStream:
	if _stream == null and ResourceLoader.exists(PATH):
		_stream = load(PATH) as AudioStream
	return _stream


## Plays it, once, flat, from `START`. Returns the player (null if there is no file); it fades its tail out and frees itself.
static func play_flat(parent: Node, volume_db: float = VOLUME_DB) -> AudioStreamPlayer:
	var sound: AudioStream = stream()
	if sound == null or parent == null or not parent.is_inside_tree():
		return null

	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = "EndingRiser"
	player.stream = sound
	player.volume_db = volume_db
	parent.add_child(player)
	player.play(START)
	var out: Tween = player.create_tween()
	out.tween_interval(CUT_AT + TAIL_HOLD)
	out.tween_property(player, "volume_db", -60.0, TAIL_FADE)
	out.tween_callback(player.queue_free)
	return player


## Seconds since the riser began (the reveal), read from what is being heard: the playback position (as of the last mix) plus the time since that mix. -1 if the player is not playing.
static func clock(player: AudioStreamPlayer) -> float:
	if player == null or not is_instance_valid(player) or not player.playing:
		return -1.0
	return player.get_playback_position() + AudioServer.get_time_since_last_mix() - START
