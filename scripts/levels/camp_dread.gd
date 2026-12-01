extends Node
class_name CampDread

## The camp's slow change of mood, from the moment Sophia's photograph has been put away (`FigDepartureMemory.finished`) until the story takes Juliana away from the camp (`stop`, called by the tower part and by the
## finale). The class keeps its old name and its small public interface (`start`, `stop`, `state`, `dread`, `takeover`, `blackouts`, the signals) because the tower, the wake-up and the tests find it by them; what it does is
## not what it did: it used to count thirty seconds to a game over (a hand, a drag, a blackout, the player put back at the trailhead). **None of that exists any more.** Nothing here can take the player's control, move them, hurt
## them or end anything.
##
## While the player is in the camp the time they spend there (`camp_time`, in seconds; it passes `waiting_rate` times faster while they sit by the fire, see `CampWaiting`) makes `dread` (0 to 1: how far the evening has come)
## rise over `ramp_seconds`. What the evening does is mild and capped, and is given back entirely when the player walks away or the story moves on:
##   - the forest's sounds are pushed back a little (`OutdoorAmbience.set_hush`, its own source, `max_hush`: the tower's photographs have their own source and the two are never mixed);
##   - the campfire's light weakens a little (`CampfireFire.set_dim`, at most `max_fire_dim`; it is never put out here: the finale does that);
##   - the night is a little less friendly (`HorrorNightEnvironment.blackout`, at most `max_darkness`: the flashlight and the camp's own light are untouched, and the camp stays easy to walk in);
##   - Juliana says what she feels, twice, once each (`CAPTION_JULIANA_DREAD_1`, `_2`).
## The flashlight is never touched. The effect fades with the distance from the clearing (`full_radius` to `fade_radius`), so going down the trail gives the world back.
##
## Saved: `puzzles/fig_camp_time` (seconds spent), so that a loaded game does not start the evening again. `puzzles/fig_dread_blackouts` is still read (and never written): old saves have it.
## Nothing here plays a sound of its own (`audio_event` marks the beats).

signal audio_event(event: StringName)
## Kept for the tests and any listener of the old behaviour; never emitted now.
@warning_ignore("unused_signal")
signal blacked_out
@warning_ignore("unused_signal")
signal respawned

enum State {
	IDLE,
	RISING,
	## Never entered now (kept so that the old names keep meaning something).
	BLACKOUT,
	STOPPED,
}

const STATE_SECTION: StringName = &"puzzles"
const KEY_DEPARTURE_DONE: StringName = &"fig_departure_done"
const KEY_BLACKOUTS: StringName = &"fig_dread_blackouts"
const KEY_TIME: StringName = &"fig_camp_time"
## The signal tower's cinematic has been played (`TowerThrowSequence`): the camp's evening is over for good, in this game and in a loaded one.
const KEY_TOWER_DONE: StringName = &"fig_tower_cinematic_done"
const LINE_UNEASE: String = "CAPTION_JULIANA_DREAD_1"
const LINE_FEAR: String = "CAPTION_JULIANA_DREAD_2"
const HUSH_SOURCE: StringName = &"camp_atmosphere"

@export var memory: FigDepartureMemory
@export var sequence: FigClearingSequence
## Set when the player is not the node found by group "player".
@export var player: Node3D
## The node whose `blackout` takes a little light from the world. Empty: the first `HorrorNightEnvironment` in the tree (a scene without one only loses that part).
@export var night: Node

@export_category("Atmosphere")
## Seconds in the camp (sitting counts `waiting_rate` times) from the start of the evening to its fullest, which is still mild.
@export var ramp_seconds: float = 150.0
## How many times faster the evening passes while Juliana sits by the fire.
@export var waiting_rate: float = 5.0
## The effect is full within `full_radius` of the clearing's centre and gone at `fade_radius` (down the trail); the time only passes inside `time_radius`.
@export var full_radius: float = 9.0
@export var fade_radius: float = 17.0
@export var time_radius: float = 12.0
## The seconds the effect takes to follow the player in or out of the clearing.
@export var proximity_ease_seconds: float = 4.0
## The caps (all mild): how much of the night's light is taken (0 to 1), how much of the campfire's light and flames, and how hushed the forest gets (see `OutdoorAmbience.set_hush`).
@export_range(0.0, 0.3, 0.01) var max_darkness: float = 0.1
@export_range(0.0, 0.5, 0.01) var max_fire_dim: float = 0.25
@export_range(0.0, 0.5, 0.01) var max_hush: float = 0.32
## The dread at which Juliana speaks.
@export var unease_at: float = 0.55
@export var fear_at: float = 0.97

var state: State = State.IDLE
## How far the evening has come (0 to 1), and the same as the old name for it.
var dread: float = 0.0
var takeover: float = 0.0
## Never raised any more (see the top).
var blackouts: int = 0
## How near the player is to the clearing's centre (1 within `full_radius`, 0 past `fade_radius`) and how strong the effect is where they stand.
var proximity: float = 0.0
var intensity: float = 0.0
## Seconds spent in the camp since the evening began (saved).
var camp_time: float = 0.0
## True while Juliana sits by the fire (`CampWaiting`): the time passes faster.
var waiting: bool = false

var _unease_said: bool = false
var _fear_said: bool = false
var _applied: bool = false
var _saved_at: float = 0.0
var _env_hushed: bool = false


func _ready() -> void:
	blackouts = int(SaveManager.get_state_value(STATE_SECTION, KEY_BLACKOUTS, 0))
	if memory != null:
		memory.finished.connect(start)
	_resume_when_ready.call_deferred()


func _exit_tree() -> void:
	_release_effects()


## A saved game with Sophia gone begins in the evening it was in.
func _resume_when_ready() -> void:
	if state == State.IDLE and bool(SaveManager.get_state_value(STATE_SECTION, KEY_DEPARTURE_DONE, false)) and not _story_has_moved_on():
		start()


## The evening begins (the departure memory is over).
func start() -> void:
	if state != State.IDLE or _story_has_moved_on():
		return

	state = State.RISING
	camp_time = float(SaveManager.get_state_value(STATE_SECTION, KEY_TIME, 0.0))
	dread = clampf(camp_time / maxf(ramp_seconds, 1.0), 0.0, 1.0)
	takeover = dread
	_unease_said = dread >= unease_at
	_fear_said = dread >= fear_at
	audio_event.emit(&"dread_begins")


## The story takes over (the tower, the finale): the camp's light, the night and the forest's sounds are given back and nothing here runs again.
func stop() -> void:
	if state == State.STOPPED:
		return

	_save_time()
	state = State.STOPPED
	dread = 0.0
	takeover = 0.0
	waiting = false
	_release_effects()


## Juliana sits down by the fire (or stands up): the evening passes faster while she does.
func set_waiting(on: bool) -> void:
	waiting = on


## How far the evening has come (0 to 1).
func get_progress() -> float:
	return dread


## The finale sequence has begun (or ended), or the tower has been played: the camp's mood leaves the camp alone.
func _story_has_moved_on() -> bool:
	if bool(SaveManager.get_state_value(STATE_SECTION, KEY_TOWER_DONE, false)):
		return true

	return sequence != null and sequence.stage != FigClearingSequence.Stage.EXPLORING


func _process(delta: float) -> void:
	if state != State.RISING:
		return

	if _story_has_moved_on():
		stop()
		return

	var target: Node3D = _get_player()
	if target == null or not is_instance_valid(target):
		return

	var distance: float = _distance(target)
	var raw: float = 1.0 - smoothstep(full_radius, maxf(fade_radius, full_radius + 1.0), distance)
	proximity = raw if proximity_ease_seconds <= 0.0 else move_toward(proximity, raw, delta / proximity_ease_seconds)
	if distance <= time_radius and not _player_busy(target):
		camp_time += delta * (waiting_rate if waiting else 1.0)
		dread = clampf(camp_time / maxf(ramp_seconds, 1.0), 0.0, 1.0)
		takeover = dread
		if camp_time - _saved_at > 5.0:
			_save_time()

	intensity = dread * proximity
	_apply_effects()
	_speak()


func _distance(target: Node3D) -> float:
	if sequence == null:
		return 0.0

	var centre: Vector3 = sequence.global_position
	return Vector2(target.global_position.x - centre.x, target.global_position.z - centre.z).length()


## The player is in a panel, a dialogue, a cutscene or a held view: the evening waits (and never interrupts).
func _player_busy(target: Node3D) -> bool:
	for flag: String in ["view_locked", "cutscene_frozen", "dialogue_frozen", "modal_ui_open"]:
		if bool(target.get(flag)):
			return true

	return false


func _save_time() -> void:
	_saved_at = camp_time
	SaveManager.set_state_value(STATE_SECTION, KEY_TIME, snappedf(camp_time, 0.1))


# ============================================================
# WHAT THE EVENING DOES
# ============================================================

func _apply_effects() -> void:
	_applied = true
	var strength: float = smoothstep(0.0, 1.0, intensity)
	_set_night(max_darkness * strength)
	_hush(max_hush * strength)
	if sequence != null and is_instance_valid(sequence):
		var fire: CampfireFire = sequence.fire
		if fire != null and is_instance_valid(fire) and fire.is_lit:
			fire.set_dim(max_fire_dim * strength)


func _hush(amount: float) -> void:
	if not is_inside_tree():
		return

	_env_hushed = amount > 0.0 or _env_hushed
	get_tree().call_group(OutdoorAmbience.GROUP, "set_hush", HUSH_SOURCE, amount)


## Juliana says what she feels as the evening goes on: twice, once each.
func _speak() -> void:
	# Not over a recording: she waits until it has stopped (`CampTapePlayer.tape_holds_lines`).
	if CampTapePlayer.tape_holds_lines(get_tree()):
		return
	if not _unease_said and dread >= unease_at:
		_unease_said = true
		CaptionManager.say(LINE_UNEASE)
		audio_event.emit(&"dread_unease")
	elif not _fear_said and dread >= fear_at:
		_fear_said = true
		CaptionManager.say(LINE_FEAR)
		audio_event.emit(&"dread_fear")


func _release_effects() -> void:
	intensity = 0.0
	if not _applied and not _env_hushed:
		return

	_applied = false
	_set_night(0.0)
	if _env_hushed and is_inside_tree():
		_env_hushed = false
		get_tree().call_group(OutdoorAmbience.GROUP, "set_hush", HUSH_SOURCE, 0.0)
	if sequence != null and is_instance_valid(sequence):
		var fire: CampfireFire = sequence.fire
		if fire != null and is_instance_valid(fire) and fire.is_lit:
			fire.set_dim(0.0)


func _set_night(value: float) -> void:
	var node: Node = _night()
	if node != null:
		node.set("blackout", value)


func _night() -> Node:
	if night != null and is_instance_valid(night):
		return night

	if not is_inside_tree():
		return null

	night = _find_night(get_tree().root)
	return night


func _find_night(node: Node) -> Node:
	if node is HorrorNightEnvironment:
		return node

	for child: Node in node.get_children():
		var found: Node = _find_night(child)
		if found != null:
			return found

	return null


func _get_player() -> Node3D:
	if player != null and is_instance_valid(player):
		return player

	if not is_inside_tree():
		return null

	return get_tree().get_first_node_in_group(&"player") as Node3D
