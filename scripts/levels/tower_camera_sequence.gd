extends Node
class_name TowerCameraSequence

## Sophia's camera in the signal tower, from the moment Juliana uses it to the moment she can bear it no longer (Part C2 of the fig clearing rework: "The Last Photographs", played by the player). It is the first half of the cabin's
## cinematic; the throw, the fall and the shot on the floor come after (`jumpscare_peak` hands over to them).
##
## Whenever the player uses the camera (it does not wait for anything else in the story). The camp's dread is stopped (`CampDread.stop`), the flashlight is held on, and Juliana WALKS to the east window (`_walk_to_window`: the game's own guided walk, `PlayerMovementController.begin_guided_walk`: her
## footsteps, her bob, her weight, the floor's collision; she slows as she arrives) and turns her head to the house (`_turn_to_house`), the camera is
## lifted off the sill and the player raises it to their eye and looks for the house far off to the east (`DistantHouse`, `SignalTowerBuilder.house`):
##   - the mouse aims the view (limited to the east window's side). The handheld sway is input-aware (see `_update_sway`): it is written to the viewfinder's frame (`ViewfinderOverlay.handheld`) and, by a hair, to the view; the mouse
##     always wins and the sway is back a moment after the hand rests. The view's aim is `look = window + aim_offset`, only ever changed by the mouse: nothing pulls it anywhere;
##   - the camera goes from her hand to her eye by one movement of the camera model (`_raise_camera`): the player's own view never moves; the viewfinder (the tunnel through the top of the camera, `PolaroidCameraModel.EYEPIECE_AT`)
##     is brought to the eye, kept `EYE_RELIEF` in front of it so that the eye is never inside the body; the model is hidden once the viewfinder has taken over, and shown again when it is lowered;
##   - the left mouse button (or E) takes a photograph while the lit window is in the middle (`aim_tolerance_degrees`: generous); the flash, the print that slides out, and the print is turned in the hands with the project's 3D
##     inspection (`PlayerInspectController`) and comes up out of the dark by itself and sooner for being turned (`tilt_gain`). That inspection is the only way a print is shown: when it is closed the print is gone and the
##     camera is raised again, and what Juliana says about a photograph she says while it is being looked at (the line comes with the detail, `LINES`).
## The story, in two photographs and a vision (the pictures are baked by `tools/bake_last_photographs.gd`, `LAST_PHOTOS`):
##   1. The house is dark, found only by its shape. Held in the viewfinder for a moment its windows come on, as if someone had noticed (once, `light_hold_seconds`). Photograph: the house with its lights on ("The lights...").
##   2. While the first print was looked at, someone came to the lit window and stands there, motionless, looking out (`DistantHouse.set_figure`). Photograph: the window and the silhouette ("Sophia...?").
##   3. Back at the camera every light is out. The player aims at the dark house and presses the shutter, and in the flash a body drops past the window, close outside the glass, and is caught by its rope in front of her
##      (`_final_vision`: not a photograph; Sophia, `WindowDrop`, seen for a fraction of a second; it replaced, 2026-12-06, a body hanging far off in the forest) and she throws the camera (`jumpscare_peak`; it says "STOP!"). No third picture is made.
## The forest goes quiet as she photographs (`_hush`, `OutdoorAmbience.set_hush`): a little after the first photograph, more after the second, none at all for the third, until `release` (Part D: when she is back at the camp).
## Nothing makes a sound (`audio_event` marks the beats for the sound to come) but the horror hit and the riser of the vision; nobody is ever on the stage: the people are only in the photographs, the window and the one vision.
##
## `hand_off_to_throw` false (the default until the throw exists): after the peak the print and the held camera go, the camera is back on its sill and everything is given back. True: everything is left as it is,
## held, and whoever continues must call `release()`.

signal audio_event(event: StringName)
## Juliana cannot bear it any longer and she is about to throw the camera: the view is still held.
signal jumpscare_peak
## The sequence is over and the player has everything back.
signal finished
## The shutter has been pressed (internal: the sequence waits for it).
signal shutter_taken

enum Stage { IDLE, RAISING, AIMING, SHUTTER, EJECTING, INSPECTING, VISION, WALKING }

const STATE_SECTION: StringName = &"puzzles"
const LINE_LIGHTS: String = "CAPTION_TOWER_LAST_01"
const LINE_WINDOW: String = "CAPTION_TOWER_LAST_02"
const PROMPT_SHUTTER: String = "PROMPT_TOWER_SHUTTER"
const HUSH_SOURCE: StringName = &"tower_photos"
## How hushed the forest is (0 as it is, 1 silent) after the first and the second photograph, and for the third shutter.
const HUSH_STEPS: Array[float] = [0.25, 0.55, 1.0]
## Where she stands at the east window to look out (tower-local x and z): the same place whatever the player's own approach was, so that the window's bars and the house's lit window keep to the same places in the view.
const VIEW_SPOT: Vector2 = Vector2(-0.72, -1.15)
## The camera model in the hand (in the view's frame: lower right, the lens away from her, tilted down a little).
const HOLD_AT: Vector3 = Vector3(0.15, -0.17, -0.31)
const HOLD_PITCH_DEGREES: float = -14.0
## How far from a waypoint of her way the next stretch of it begins (metres).
const WAYPOINT_METRES: float = 0.45
## How far from where she is looking the way ahead may be for her gaze to follow it (degrees).
const GAZE_FOLLOW_DEGREES: float = 60.0
## Her body, for finding the way: how far from her middle the stool-edge-finding rays run to either side (her width and a little more), and how far her middle is over the floor.
const WALKER_CLEARANCE: float = 0.32
const WALKER_HALF_HEIGHT: float = 0.82
## The two photographs, in the order they come out.
const LAST_PHOTOS: Array[Texture2D] = [
	preload("res://assets/textures/photos/photo_last_1.png"),
	preload("res://assets/textures/photos/photo_last_2.png"),
]
## The words and when they come: for each photograph a list of [how far up the picture is, line]: said while the print is being looked at, as the detail comes up.
const LINES: Array = [
	[[0.45, LINE_LIGHTS]],
	[[0.5, LINE_WINDOW]],
]

@export var tower: SignalTowerBuilder
## Set when the player is not the node found by group "player".
@export var player: Node3D
@export var hand_off_to_throw: bool = false

@export_category("Aiming")
## How far from the middle of the lit window the view may be and still take the photograph (degrees).
@export var aim_tolerance_degrees: float = 7.0
## How far the view can be turned from the house (degrees to either side; up; down).
@export var aim_yaw_range: float = 40.0
@export var aim_pitch_up: float = 18.0
@export var aim_pitch_down: float = 24.0
## The lens through the viewfinder (degrees; the view's own is wider) and how long the camera takes to go from her hand to her eye (and back).
@export var viewfinder_fov: float = 30.0
@export var raise_seconds: float = 0.6
@export var lower_seconds: float = 0.3
## The shutter's rest between photographs.
@export var shutter_cooldown_seconds: float = 1.2

@export_category("Handheld sway (input-aware)")
## While the mouse moves the sway is taken away over this long (fast), and when the hand has rested for `sway_idle_seconds` it comes back over this (slowly).
@export var sway_suppress_seconds: float = 0.1
@export var sway_restore_seconds: float = 0.45
@export var sway_idle_seconds: float = 0.15
## How far the sway may turn the view of the world (degrees: a hair), and how much of the frame's own movement in the hand is kept while the mouse moves (0 to 1; the frame is what visibly moves).
@export var view_sway_degrees: float = 0.04
@export_range(0.0, 1.0, 0.05) var frame_sway_while_aiming: float = 0.3
@export_range(0.0, 2.0, 0.05) var frame_sway_amount: float = 1.0

@export_category("The house notices")
## How long the lit window has to be held in the viewfinder (a continuous look; it counts back down when it is left) for the house's windows to come on, and how long they take.
@export var light_hold_seconds: float = 1.2
@export var light_up_seconds: float = 0.9

@export_category("Approach (walking to the window)")
## How fast she walks to the window (a share of her walking speed: calm, not hurried), how close counts as already there (metres: no walk), the quickest and the slowest the turn of her head to the house takes (seconds), and how long she
## stands still (the bob settling) before the camera comes up.
@export_range(0.3, 1.0, 0.05) var walk_speed_factor: float = 0.58
@export var already_there_metres: float = 0.12
@export var turn_seconds_min: float = 0.9
@export var turn_seconds_max: float = 1.8
@export var settle_seconds: float = 0.4
## How far from the window's spot her gaze goes to the house (before it she looks where she is going).
@export var turn_starts_metres: float = 1.1
## Where the view looks when she has turned, from the middle of the house's window (degrees, yaw and pitch): a little off, so that the player finds it.
@export var arrival_aim: Vector2 = Vector2(-1.5, 1.0)
## How fast her gaze may turn while she walks (degrees a second), easing in and out: the head never snaps.
@export var gaze_turn_rate: float = 55.0

@export_category("Approach performance (first-person)")
## The glance down at her footing as she sets off: how far down (degrees), how long it takes to come down, and the share of the way (0 to 1) after which her eyes come back up toward the window.
@export var glance_degrees: float = 5.0
@export var glance_seconds: float = 0.7
@export_range(0.0, 1.0, 0.05) var glance_until: float = 0.5
## What each step adds to the walk's own bob, all of it fading out over the last `performance_fade_metres` before the spot: the sideways shift of weight (camera units), the roll with it and the nod of the head (degrees), and a slow
## drift of the head's turn (degrees, a quiet sway at about a third of a hertz).
@export var weight_shift: float = 0.004
@export var weight_roll_degrees: float = 0.3
@export var step_nod_degrees: float = 0.3
@export var head_drift_degrees: float = 0.9
@export var performance_fade_metres: float = 0.7

@export_category("The vision (the third shutter)")
## The body that drops past the window (`WindowDrop`): how far ahead of her eye it is caught (metres along the line to the house: the glass is about a metre ahead, so it is close outside it), how far to the side
## (negative: left, in the pane left of the window's post), how high its neck is then over her eye, how far above that it falls from (all of it above the window's head, out of the picture) and in how long;
## how long after the press it begins to fall (the flash at its peak), and how long it is held once caught (the residual motion) before the light goes out; how long the flash takes to clear, how strong its white
## is (a share of full), and how bright the cold light out past it is at the flash and a moment after.
## (2026-12-06, second pass, after a playtest found it weak: it was off to the left, turned away and slow.) Now nearly in the middle of the picture, just left of the post (so the head is clear of it), about
## 0.65 m past the glass, its head and shoulders large in the viewfinder and its legs out of the bottom; it falls in 0.17 s from wholly above the picture, and is held for only 0.22 s after the rope
## catches it before the light goes and the viewfinder goes black as she snatches it from her eye (`vision_out_seconds`: the
## shutter's own blink, `ViewfinderOverlay.blink`), and it is hidden behind that; the view comes back over the first of the lowering (`vision_unblink_seconds`): little time to study it, and it never
## visibly vanishes.
@export var vision_distance: float = 1.62
@export var vision_lateral: float = 0.06
@export var vision_neck_above_eye: float = 0.13
@export var vision_drop_height: float = 2.15
@export var vision_drop_seconds: float = 0.17
@export var vision_drop_after: float = 0.06
@export var vision_hold_seconds: float = 0.22
@export var vision_out_seconds: float = 0.08
@export var vision_unblink_seconds: float = 0.2
@export var vision_flash_seconds: float = 0.28
@export_range(0.0, 1.0, 0.05) var vision_flash_strength: float = 0.4
@export var vision_light_flash: float = 6.0
@export var vision_light_rest: float = 3.0

@export_category("Atmosphere (one value for each shutter)")
## How much of the world the viewfinder takes away, how unsteady the exposure is, and the flashlight's strength.
@export var stage_darkness: PackedFloat32Array = PackedFloat32Array([0.0, 0.1, 0.22])
@export var stage_instability: PackedFloat32Array = PackedFloat32Array([0.0, 0.08, 0.25])
@export var stage_torch: PackedFloat32Array = PackedFloat32Array([0.16, 0.14, 0.12])

@export_category("Development and inspection")
## The picture comes up over this long on its own (seconds), for each photograph.
@export var develop_seconds: PackedFloat32Array = PackedFloat32Array([7.0, 8.0])
## How fast turning the print brings the picture up (the share of the picture per second at the print's edge), the most it can bring (a share of the picture), and how much the angle shows in the sheen (0 to 1).
@export var tilt_gain: float = 0.06
@export var tilt_bonus_max: float = 0.35
@export_range(0.0, 1.0, 0.05) var sheen: float = 1.0
## A line waits this long after the picture reaches the place it is said at.
@export var dialogue_delay_seconds: float = 0.3

@export_category("Timing (seconds)")
## Taking the camera off the sill (`_take_camera`): how far her eyes go from the house to it (a share of the way), how long that takes, how long the camera takes from the sill to her hand (its path rises
## `pickup_lift_height` over the straight line, as it is lifted before it is brought in), and from what share of that her eyes go back to the house.
@export_range(0.0, 1.0, 0.05) var pickup_glance: float = 0.5
@export var pickup_glance_seconds: float = 0.6
@export var lift_seconds: float = 1.0
@export var pickup_lift_height: float = 0.16
@export_range(0.0, 1.0, 0.05) var look_back_from: float = 0.35
## A print slides out of the camera over this long, and then the inspection takes it (it has no other presentation).
@export var eject_seconds: float = 0.55
@export var flash_seconds: float = 0.45

var running: bool = false
## The tower's cinematic has been played (this session or in the saved game): the camera is not used again.
var cinematic_done: bool = false
## What the cinematic that follows needs (valid while `running`): the camera in the hands, the player and the camera of their eyes.
var held_camera: Node3D = null
var print_card: DevelopingPrint = null
var held: Node3D = null
var eyes: Camera3D = null
var stage: Stage = Stage.IDLE
## The shutter being taken (0 to 2) and how many photographs have been looked at.
var photo_index: int = -1
var photos_shown: int = 0
## Where the view is relative to the lit window (degrees, yaw and pitch): only the mouse moves it. It has no meaning until `_aim_ready` (it is taken from where the head actually is when the view is first held), and
## until then `_drive_aim` does not write the view: a stale value used to snap the head 15 degrees to the right the moment the camera came up.
var aim_offset: Vector2 = Vector2.ZERO
var _aim_ready: bool = false
## How far the print has come up (0 to 1: the time it has had) and what turning it has added.
var progress: float = 0.0
var tilt_credit: float = 0.0
var overlay: ViewfinderOverlay = null
## How much of the handheld sway is let through now (0: the mouse is moving; 1: the hand is at rest), and the vision (valid while it is there).
var sway_weight: float = 1.0
var vision: Node3D = null
## The house's windows have come on because they were looked at (once), and how many shutters have been taken.
var lights_triggered: bool = false
var shutters_taken: int = 0

var _polaroid: TowerPolaroid = null
var _house: DistantHouse = null
var _held_view_locked: bool = false
var _held_torch_on: bool = false
var _torch: Node = null
var _fill: OmniLight3D = null
var _flash_layer: CanvasLayer = null
var _flash_rect: ColorRect = null
var _prompt_layer: CanvasLayer = null
var _prompt_label: Label = null
var _time: float = 0.0
var _noise: FastNoiseLite = null
var _cooldown: float = 0.0
var _framed_eased: float = 0.0
var _idle_seconds: float = 0.0
var _frame_hold: float = 0.0
var _last_motion_time: float = -100.0
var _fired: Array[bool] = []
var _inspect_controller: Node = null
var _first_hint_done: bool = false
var _develop_on: bool = false
## Seconds since the shutter was pressed: the one clock of a photograph (the sound, the flash, the lowering of the camera and the print all read it, so that nothing drifts from the recording), and whether this press has a print.
var _press_clock: float = 0.0
var _fov_tween: Tween = null
## The glance down and the lift off the sill (`_take_camera`): killed by `release`, so that a sequence let go of half way never goes on with it (a killed tween never finishes: what waits on it never resumes).
var _take_tween: Tween = null
## Counts the runs: a wait that comes back in a later run than the one it started in goes no further (`_take_camera`).
var _run_serial: int = 0
var _look_tween: Tween = null
var _gaze_yaw: float = 0.0
var _gaze_pitch: float = 0.0
var _walk_clock: float = 0.0
var _walk_total: float = 1.0
var _apparition: WindowDrop = null
## The horror hit that is sounding (the third photograph's vision), if any.
var _hit_player: AudioStreamPlayer = null
## The ending riser (begun with the vision) and when the vision appeared (ticks): the final scene's clock.
var _riser_player: AudioStreamPlayer = null
## The same clock in game time (the frames' time since the reveal: it stops while the game is paused and follows the time scale), for when the riser is not what is heard.
var _reveal_game: float = -1.0


func _ready() -> void:
	if tower != null and tower.props != null:
		_polaroid = tower.props.polaroid
		if _polaroid != null:
			_polaroid.examined.connect(_on_examined)


func _exit_tree() -> void:
	if running:
		release()


func _input(event: InputEvent) -> void:
	# While the camera is in the hands nothing else opens over it (the inventory, the map): the print's own inspection closes with the same key it always does.
	if not running or stage == Stage.INSPECTING:
		return

	if event.is_action_pressed("inventory") or event.is_action_pressed("map"):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not running or held == null:
		return

	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		if stage == Stage.AIMING and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if motion.relative.length() > 0.5:
				_last_motion_time = _time
			var movement: Object = held.get("movement_controller") as Object
			var sensitivity: float = float(movement.get("camera_sensitivity")) * GameSettings.get_mouse_sensitivity_multiplier() * (viewfinder_fov / 75.0 + 0.25)
			aim_offset.x += motion.relative.x * sensitivity
			aim_offset.y += motion.relative.y * sensitivity * (-1.0 if GameSettings.get_invert_y() else 1.0)
			_clamp_aim()
		return

	var click: InputEventMouseButton = event as InputEventMouseButton
	var pressed: bool = (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) or (event.is_action_pressed("interact") and not event.is_echo())
	if pressed:
		press_shutter()


func _process(delta: float) -> void:
	_time += delta
	if _reveal_game >= 0.0:
		_reveal_game += delta
	_press_clock += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	if not running:
		return

	if _develop_on:
		_develop(delta)

	if stage == Stage.AIMING or stage == Stage.SHUTTER or stage == Stage.RAISING or stage == Stage.VISION:
		_drive_aim(delta)

	if stage == Stage.AIMING:
		_watch_house(delta)
		_idle_seconds += delta
		if _prompt_label != null:
			_prompt_label.visible = (not _first_hint_done) or _idle_seconds > 9.0


func _on_examined(who: Node) -> void:
	if running or cinematic_done:
		return

	var target: Node3D = who as Node3D
	if target == null or target.get("movement_controller") == null or bool(target.get("view_locked")):
		return

	_run(target)


# ============================================================
# THE SEQUENCE
# ============================================================

func _run(target: Node3D) -> void:
	running = true
	_run_serial += 1
	photo_index = -1
	photos_shown = 0
	lights_triggered = false
	shutters_taken = 0
	_frame_hold = 0.0
	stage = Stage.WALKING
	_aim_ready = false
	aim_offset = Vector2.ZERO
	_house = tower.house if tower != null else null
	_polaroid.busy = true
	_hold(target)
	_make_layers()
	# The house is dark when she first looks: found by its shape alone.
	if _house != null:
		_house.set_lights(false)
		_house.set_figure(false)
	audio_event.emit(&"camera_lifted")

	# She walks to the window and turns her head to the house; only then is the view hers to hold, and the camera comes off the sill into her hands.
	await _walk_to_window()
	if not running:
		return

	_lock_view()
	stage = Stage.RAISING
	# She takes the camera off the sill (`_take_camera`): her eyes go to it, it lifts and comes to her hand, and her eyes go back to the house.
	var serial: int = _run_serial
	await _take_camera()
	if not running or serial != _run_serial:
		return

	# The aim starts exactly where the head ended (the house plus `arrival_aim`): nothing is applied that she did not just turn to.
	aim_offset = _aim_from_current()
	_clamp_aim()
	_aim_ready = true

	for i: int in 2:
		await _photograph(i)
		if not running:
			return

	# The third shutter: the dark house, and what the flash shows in the forest.
	await _third_shutter()
	if not running:
		return

	jumpscare_peak.emit()
	audio_event.emit(&"camera_panic")
	if hand_off_to_throw or not running:
		return

	release()


## She takes the camera from the sill: no hand is drawn, so it is the camera itself that is seen to be taken. Her eyes go down to it a little (`pickup_glance`, over `pickup_glance_seconds`); in one frame the camera on the sill
## is taken out of the scene and the held copy is put exactly where it stood (the same model, the same place and the same turn: one object, never two, never none); it lifts off the sill and comes to her hand along a
## short curve (up first, then in toward her, `pickup_lift_height`), turning as it comes into the pose it is held in, while her eyes go back to the house over the second part of it (`look_back_from`); the small light
## that the held camera has of its own comes up as it nears her (the world's light is all it has on the sill). `lift_seconds` in all.
func _take_camera() -> void:
	var movement: Object = held.get("movement_controller") as Object
	var house_view: Vector2 = Vector2(float(movement.get("look_yaw")), float(movement.get("look_pitch")))
	var sill: Transform3D = _polaroid.intact.global_transform
	var at_camera: Vector2 = _angles_to(sill.origin + Vector3.UP * 0.05)
	var glance: Vector2 = Vector2(house_view.x + wrapf(at_camera.x - house_view.x, -180.0, 180.0) * pickup_glance, lerpf(house_view.y, at_camera.y, pickup_glance))
	var serial: int = _run_serial
	var down: Tween = create_tween()
	_take_tween = down
	down.tween_method(
		func(t: float) -> void:
			var k: float = smoothstep(0.0, 1.0, t)
			movement.set("look_yaw", lerpf(house_view.x, glance.x, k))
			movement.set("look_pitch", lerpf(house_view.y, glance.y, k)),
		0.0, 1.0, maxf(pickup_glance_seconds, 0.05)
	)
	await down.finished
	if not running or serial != _run_serial:
		return

	# The same frame: off the sill, into her hand's copy, at the same place.
	_polaroid.pick_up()
	_make_held_camera()
	held_camera.global_transform = sill
	if _fill != null:
		_fill.light_energy = 0.0
	var from_position: Vector3 = sill.origin
	var from_turn: Quaternion = sill.basis.orthonormalized().get_rotation_quaternion()
	var scale: Vector3 = sill.basis.get_scale()
	var back_yaw: float = glance.x + wrapf(house_view.x - glance.x, -180.0, 180.0)
	var lift: Tween = create_tween()
	_take_tween = lift
	lift.tween_method(
		func(t: float) -> void:
			if held_camera == null or not is_instance_valid(held_camera) or eyes == null:
				return
			var k: float = smoothstep(0.0, 1.0, t)
			# Where the hand holds it now (it follows the view as her eyes go back to the house).
			var hold: Transform3D = eyes.global_transform * _hold_pose()
			var bend: Vector3 = from_position + Vector3.UP * pickup_lift_height + (hold.origin - from_position) * 0.3
			var at: Vector3 = from_position.lerp(bend, k).lerp(bend.lerp(hold.origin, k), k)
			var turn: Quaternion = from_turn.slerp(hold.basis.orthonormalized().get_rotation_quaternion(), smoothstep(0.1, 1.0, t))
			held_camera.global_transform = Transform3D(Basis(turn).scaled(scale), at)
			if _fill != null and is_instance_valid(_fill):
				_fill.light_energy = 0.9 * smoothstep(0.35, 1.0, t)
			var v: float = smoothstep(look_back_from, 1.0, t)
			movement.set("look_yaw", lerpf(glance.x, back_yaw, v))
			movement.set("look_pitch", lerpf(glance.y, house_view.y, v)),
		0.0, 1.0, maxf(lift_seconds, 0.1)
	)
	await lift.finished
	if not running or serial != _run_serial or held_camera == null or not is_instance_valid(held_camera):
		return

	held_camera.transform = _hold_pose()
	movement.set("look_yaw", back_yaw)
	movement.set("look_pitch", house_view.y)
	if _fill != null and is_instance_valid(_fill):
		_fill.light_energy = 0.9


## The view's yaw and pitch (the movement controller's, as `_angles_to_window`) from the eyes to `point` (world).
func _angles_to(point: Vector3) -> Vector2:
	var local: Vector3 = held.global_basis.inverse() * (point - eyes.global_position).normalized()
	return Vector2(rad_to_deg(atan2(local.x, -local.z)), rad_to_deg(atan2(-local.y, Vector2(local.x, local.z).length())))


## The horizontal distance from the player's feet to `spot` (world).
func _flat_distance(spot: Vector3) -> float:
	return Vector2(spot.x - held.global_position.x, spot.z - held.global_position.z).length()


## She walks to the window: the game's own guided walk (the footsteps, the bob and the weight of the normal walk, driven by the game instead of the keys, with the floor's collision and a slowing down on arrival), at a calm
## pace, her gaze easing toward the house on the way; from wherever she is (already there: no walk at all). Then her head finishes turning to the house and she stands for a moment. Whatever happens the view is hers to hold only after.
func _walk_to_window() -> void:
	var movement: Object = held.get("movement_controller") as Object
	var spot: Vector3 = tower.to_global(Vector3(VIEW_SPOT.x, 0.0, VIEW_SPOT.y))
	spot.y = held.global_position.y
	if _flat_distance(spot) > already_there_metres and movement != null and movement.has_method("begin_guided_walk"):
		var speed: float = PlayerMovementController.WALK_SPEED * walk_speed_factor
		# The way: straight if it is clear, otherwise round whatever is in it (a stool, a desk) by a waypoint: she walks, she is not slid through the furniture. If she is held up all the same (the way looked clear and was not),
		# the way is worked out again from where she stands, and round.
		var turned: bool = false
		_gaze_yaw = float(movement.get("look_yaw"))
		_gaze_pitch = float(movement.get("look_pitch"))
		_walk_clock = 0.0
		_walk_total = maxf(_flat_distance(spot), 0.01)
		for attempt_number: int in 3:
			if attempt_number > 0 and _flat_distance(spot) < 0.3:
				break

			turned = await _walk_legs(movement, _route(spot, attempt_number > 0), spot, speed, turned)
			if not running:
				return

	_ease_out_performance(movement)

	# Held up by something and still some way off (no way found round it): a short eased step, so that the window's bars are where the framing needs them. Never expected: the cabin's floor is open.
	if _flat_distance(spot) > 0.3:
		await _slide_to(spot)
		if not running:
			return

	await _turn_to_house()


## Walks the legs of a way (the guided walk, one stretch after another with the speed carried round the corners); true when her gaze has gone to the house. Her gaze is led by hand, a little way ahead of where it is, at a
## limited rate (`_lead_gaze`): the walk steers the view toward whatever it is given, so the head never jumps however the walk begins: she looks where she is going, and turns to the house as she slows to arrive.
func _walk_legs(movement: Object, legs: Array[Vector3], spot: Vector3, speed: float, turned_before: bool) -> bool:
	var turned: bool = turned_before
	for leg: int in legs.size():
		var goal: Vector3 = legs[leg]
		var last: bool = leg == legs.size() - 1
		turned = turned or (last and _flat_distance(spot) < turn_starts_metres)
		var started: bool = false
		# (A moment to land, if she is not on the floor yet.)
		for attempt: int in 12:
			started = bool(movement.call("begin_guided_walk", goal, _gaze_point(), speed, _flat_distance(goal) / speed * 1.6 + 2.0))
			if started or not running or leg > 0:
				break

			await get_tree().physics_frame
		if not started:
			break

		while running and bool(movement.call("is_guided_walking")):
			if last and not turned and _flat_distance(spot) < turn_starts_metres:
				turned = true
			if not last and _flat_distance(goal) < WAYPOINT_METRES:
				# The corner is turned: the next leg begins in this very frame, with the speed she has.
				movement.call("cancel_guided_walk")
				break

			_lead_gaze(movement, goal, turned)
			await get_tree().process_frame
		if not running:
			break

	return turned


## The point her gaze is at now (its own yaw and pitch, which lead the view), ahead of her eyes: what the guided walk is given to steer toward.
func _gaze_point() -> Vector3:
	var yaw: float = deg_to_rad(_gaze_yaw)
	var pitch: float = deg_to_rad(_gaze_pitch)
	return eyes.global_position + Vector3(sin(yaw), -tan(pitch), -cos(yaw)) * 8.0


## Moves her gaze toward where she is going (or, once she is slowing to arrive, the house) by at most `gaze_turn_rate` degrees a second, slowing as it comes there, and gives the guided walk the point it now is: the view
## follows the point (the walk eases it), so it is the point's rate that limits the turn. On the way it also performs the walk (`_perform_walk`): the glance down at her footing, a quiet drift of the head, and what each step adds.
func _lead_gaze(movement: Object, goal: Vector3, to_house: bool) -> void:
	var delta: float = get_process_delta_time()
	_walk_clock += delta
	var eye: Vector3 = eyes.global_position
	var target: Vector3 = _look_point() if to_house else Vector3(goal.x, eye.y, goal.z)
	var flat: Vector2 = Vector2(target.x - eye.x, target.z - eye.z)
	var spot: Vector3 = tower.to_global(Vector3(VIEW_SPOT.x, 0.0, VIEW_SPOT.y))
	var left: float = _flat_distance(spot)
	var progress_walked: float = clampf(1.0 - left / _walk_total, 0.0, 1.0)
	if flat.length() > 0.3:
		var wanted: float = rad_to_deg(atan2(flat.x, -flat.y))
		var gap: float = wrapf(wanted - _gaze_yaw, -180.0, 180.0)
		# (On the way she looks where she is going only if it is not far from where she is looking: she does not spin round to walk; her gaze stays and turns to the house as she arrives.)
		if not to_house and absf(gap) > GAZE_FOLLOW_DEGREES:
			gap = 0.0
		var step: float = minf(gaze_turn_rate, absf(gap) * 3.0) * delta
		_gaze_yaw += clampf(gap, -step, step)
		# Her eyes: down at her footing as she sets off, then coming back up to the horizon (and to the house) as she nears the window.
		var pitch_wanted: float = rad_to_deg(atan2(eye.y - target.y, flat.length())) if to_house else 1.0
		var glance: float = glance_degrees * smoothstep(0.0, glance_seconds, _walk_clock) * (1.0 - smoothstep(glance_until, minf(glance_until + 0.35, 1.0), progress_walked))
		_gaze_pitch = move_toward(_gaze_pitch, pitch_wanted + glance, gaze_turn_rate * 0.5 * delta)
	_perform_walk(movement, left, progress_walked)
	var drift: float = head_drift_degrees * sin(_walk_clock * 2.1) * _performance_weight(left)
	var yaw: float = deg_to_rad(_gaze_yaw + drift)
	var pitch: float = deg_to_rad(_gaze_pitch)
	movement.call("set_guided_look_target", eye + Vector3(sin(yaw), -tan(pitch), -cos(yaw)) * 8.0)


## How much of the walk's performance there is: nothing as she sets off (it builds over a third of a second), the whole of it while she walks, and fading to nothing over the last `performance_fade_metres`.
func _performance_weight(left: float) -> float:
	return smoothstep(0.0, 0.35, _walk_clock) * smoothstep(0.0, performance_fade_metres, left)


## What each step adds to the walk's own bob, in time with her feet (`step_phase` counts steps): her weight going over to the standing foot (a small sideways shift of the head and a little roll with it) and the nod as the heel
## comes down. Written to the movement controller's own gesture channels, which it eases toward (so nothing jumps), and taken out again by `_ease_out_performance`.
func _perform_walk(movement: Object, left: float, _progress_walked: float) -> void:
	var phase: float = float(movement.get("step_phase"))
	var weight: float = _performance_weight(left)
	movement.set("gesture_offset", Vector3(weight_shift * sin(PI * phase) * weight, 0.0, 0.0))
	movement.set("gesture_roll_degrees", weight_roll_degrees * sin(PI * phase) * weight)
	movement.set("gesture_pitch_degrees", step_nod_degrees * sin(TAU * phase) * weight)


## The performance is taken away as she arrives: every channel back to zero (the controller eases there), so that the view held a moment later has nothing left to jump.
func _ease_out_performance(movement: Object) -> void:
	if movement == null:
		return

	movement.set("gesture_offset", Vector3.ZERO)
	movement.set("gesture_roll_degrees", 0.0)
	movement.set("gesture_pitch_degrees", 0.0)


## The way to `spot`: just the spot when she can walk straight to it, otherwise a waypoint, the one that makes the walk shortest, from which both the waypoint and the spot are clear; the spot alone when there is none.
func _route(spot: Vector3, force_detour: bool = false) -> Array[Vector3]:
	var here: Vector3 = held.global_position
	if not force_detour and _clear_way(here, spot):
		return [spot]

	var best: Vector3 = Vector3.INF
	var best_length: float = INF
	for radius: float in [0.8, 1.2, 1.6, 2.0]:
		for step: int in 24:
			var angle: float = TAU * float(step) / 24.0
			var waypoint: Vector3 = Vector3(spot.x + cos(angle) * radius, here.y, spot.z + sin(angle) * radius)
			var length: float = here.distance_to(waypoint) + waypoint.distance_to(spot)
			if length < best_length and _clear_way(here, waypoint) and _clear_way(waypoint, spot):
				best = waypoint
				best_length = length
	if best == Vector3.INF:
		return [spot]

	return [best, spot]


## Whether her body can go straight from `from` to `to` (world, on the floor) without touching anything: a fan of rays side by side (her width and a little more) at a few heights above the floor (the seat of a stool, a table's
## edge, her own height) finds what is in the way; nothing is found when the way is open.
func _clear_way(from: Vector3, to: Vector3) -> bool:
	var body: CollisionObject3D = held as CollisionObject3D
	if body == null:
		return true

	var space: PhysicsDirectSpaceState3D = held.get_world_3d().direct_space_state
	var floor_y: float = held.global_position.y - WALKER_HALF_HEIGHT
	var motion: Vector3 = Vector3(to.x - from.x, 0.0, to.z - from.z)
	var side: Vector3 = motion.normalized().cross(Vector3.UP) * WALKER_CLEARANCE
	for lateral: float in [-1.0, 0.0, 1.0]:
		for height: float in [0.15, 0.5, 1.0, 1.4]:
			var a: Vector3 = Vector3(from.x, floor_y + height, from.z) + side * lateral
			var b: Vector3 = a + motion
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(a, b, 0xFFFFFFFF, [body.get_rid()])
			query.collide_with_areas = false
			if not space.intersect_ray(query).is_empty():
				return false

	return true


## Where she looks while she walks: the house's lit window.
func _look_point() -> Vector3:
	if _house != null and is_instance_valid(_house):
		return _house.get_window_world(1)

	return held.global_position + _house_direction() * 80.0


## Her head turns to the house, from wherever it is, in one eased movement (quicker the less there is to turn, and never less than it takes the walk's bob to settle), and ends at the house's window plus `arrival_aim`: the
## view the player's own aim then starts from.
func _turn_to_house() -> void:
	var movement: Object = held.get("movement_controller") as Object
	var goal: Vector2 = _angles_to_window() + arrival_aim
	var from: Vector2 = Vector2(float(movement.get("look_yaw")), float(movement.get("look_pitch")))
	var change: Vector2 = Vector2(wrapf(goal.x - from.x, -180.0, 180.0), goal.y - from.y)
	var seconds: float = clampf(maxf(absf(change.x) / 80.0, absf(change.y) / 50.0), turn_seconds_min, turn_seconds_max)
	if _look_tween != null and _look_tween.is_valid():
		_look_tween.kill()
	_look_tween = create_tween()
	_look_tween.tween_method(
		func(t: float) -> void:
			var eased: float = smoothstep(0.0, 1.0, t)
			movement.set("look_yaw", from.x + change.x * eased)
			movement.set("look_pitch", clampf(from.y + change.y * eased, -35.0, 75.0)),
		0.0, 1.0, maxf(seconds, settle_seconds)
	)
	await _look_tween.finished
	if not running:
		return

	await _wait(settle_seconds)


## The fallback: a slow eased step to the spot.
func _slide_to(spot: Vector3) -> void:
	var from: Vector3 = held.global_position
	var to: Vector3 = Vector3(spot.x, from.y, spot.z)
	var step: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	step.tween_method(func(t: float) -> void: held.global_position = from.lerp(to, t), 0.0, 1.0, clampf(from.distance_to(to) * 1.6, 0.4, 1.4))
	await step.finished


## One photograph, from raising the camera to the end of its inspection: she raises it and the player finds the house and presses the shutter, the print comes out and is turned in the hands until the player closes it; then
## nothing is left of it and the next begins.
func _photograph(index: int) -> void:
	photo_index = index
	progress = 0.0
	tilt_credit = 0.0
	_develop_on = false
	_fired = []
	for i: int in (LINES[index] as Array).size():
		_fired.append(false)
	_stage_atmosphere(index)
	_stage_house(index)

	# 1. The camera comes up to her eye and the viewfinder with it.
	await _raise_camera(index)
	if not running:
		return

	# 2. The player aims and takes it.
	stage = Stage.AIMING
	_idle_seconds = 0.0
	await shutter_taken
	if not running:
		return

	# 3. The flash, and the print that slides out.
	await _take_and_eject(index)
	if not running:
		return

	# 4. The print is turned in the hands (the 3D inspection) until it is closed, and that is the end of it.
	await _look_at_print()
	if not running:
		return

	photos_shown += 1


## The third shutter. The house is dark (the forest is silent), the player aims and presses; in the flash there is someone hanging ahead of her.
func _third_shutter() -> void:
	photo_index = 2
	_stage_atmosphere(2)
	_stage_house(2)
	# Preparing the photograph of the dark house, the forest is gone altogether.
	_hush(HUSH_STEPS[2])
	await _raise_camera(2)
	if not running:
		return

	# The body that will drop, built now (hidden) from where her eye is at the window.
	_build_apparition()
	stage = Stage.AIMING
	_idle_seconds = 0.0
	await shutter_taken
	if not running:
		return

	await _final_vision()


## The world is made a little worse for the photograph that is coming: what the viewfinder takes away, the exposure, and the flashlight.
func _stage_atmosphere(index: int) -> void:
	if overlay != null:
		var grade: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		grade.tween_property(overlay, "darkness", stage_darkness[index], 1.2)
		grade.tween_property(overlay, "instability", stage_instability[index], 1.2)
	_set_torch(stage_torch[index])


## The house as it is when the camera is raised for each shutter (a state, not a timeline: every one of them is set here and nowhere else, so that nothing depends on what was done before):
## 0 dark (it comes on when it is looked at); 1 lit with someone in the window; 2 dark, the window empty.
func _stage_house(index: int) -> void:
	if _house == null:
		return

	match index:
		0:
			if not lights_triggered:
				_house.set_lights(false)
			_house.set_figure(false)
		1:
			_house.set_lights(true)
			if not _house.figure.visible:
				audio_event.emit(&"window_silhouette")
			_house.set_figure(true)
		_:
			if _house.is_lit() or _house.figure.visible:
				audio_event.emit(&"house_lights_out")
			_house.set_lights(false, 0.0)
			_house.set_figure(false)


## The first time the lit window is held in the viewfinder (continuously, or nearly) the house's windows come on, and it is done for good.
func _watch_house(delta: float) -> void:
	if photo_index != 0 or lights_triggered or _house == null:
		return

	if is_framed():
		_frame_hold += delta
	else:
		_frame_hold = maxf(_frame_hold - delta * 2.0, 0.0)
	if _frame_hold >= light_hold_seconds:
		lights_triggered = true
		_house.set_lights(true, light_up_seconds)
		audio_event.emit(&"house_lights_on")


# ============================================================
# THE CAMERA, FROM THE HAND TO THE EYE
# ============================================================

## The pose of the camera model (in the view's frame) when it is in her hand.
func _hold_pose() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(HOLD_PITCH_DEGREES)), HOLD_AT)


## The pose of the camera model when she looks through it: its lens straight ahead and the eyepiece `EYE_RELIEF` in front of the eye, on the view's axis. The eye (the origin of the view) is never in the camera, and never
## nearer than the eyepiece's relief: it does not move at all; the camera comes to it.
func _eye_pose() -> Transform3D:
	var basis: Basis = Basis(Vector3.UP, PI)
	var eye_in_camera: Vector3 = PolaroidCameraModel.EYEPIECE_AT + Vector3(0.0, 0.0, -PolaroidCameraModel.EYE_RELIEF)
	return Transform3D(basis, -(basis * eye_in_camera))


## She raises the camera to her eye: one movement of the camera model, from her hand to the eyepiece (the lens narrows with it and the viewfinder comes up over the last of it); the model is hidden when it has come to
## the eye (the viewfinder is what she looks through).
func _raise_camera(_index: int) -> void:
	stage = Stage.RAISING
	var movement: Object = held.get("movement_controller") as Object
	_clamp_aim()
	held_camera.visible = true
	var from: Transform3D = held_camera.transform
	var to: Transform3D = _eye_pose()
	var from_fov: float = float(movement.get("scripted_fov"))
	if from_fov <= 0.0:
		from_fov = 75.0
	audio_event.emit(&"camera_raised")
	await _camera_move(from, to, from_fov, viewfinder_fov, raise_seconds, true)
	if not running:
		return

	if held_camera != null and is_instance_valid(held_camera):
		held_camera.visible = false


## She lowers it again: the same movement the other way (the viewfinder goes, the view opens out), so that nothing jumps.
func _lower_camera() -> void:
	var movement: Object = held.get("movement_controller") as Object
	held_camera.visible = false
	var from: Transform3D = _eye_pose()
	var to: Transform3D = _hold_pose()
	var from_fov: float = float(movement.get("scripted_fov"))
	if from_fov <= 0.0:
		from_fov = viewfinder_fov
	await _camera_move(from, to, from_fov, 75.0, lower_seconds, false)


## The movement itself: `t` 0 to 1 over `seconds` (eased); the camera model between the two poses, the lens between the two fields of view, the viewfinder in over the last of a raise (and out over the first of a lowering). The
## model is shown while it is out of the way of the eye (before 70% of a raise, after 30% of a lowering).
func _camera_move(from: Transform3D, to: Transform3D, from_fov: float, to_fov: float, seconds: float, raising: bool) -> void:
	if _fov_tween != null and _fov_tween.is_valid():
		_fov_tween.kill()
	var movement: Object = held.get("movement_controller") as Object
	_fov_tween = create_tween()
	_fov_tween.tween_method(
		func(t: float) -> void:
			if held_camera == null or not is_instance_valid(held_camera):
				return
			var eased: float = smoothstep(0.0, 1.0, t)
			held_camera.transform = from.interpolate_with(to, eased)
			movement.set("scripted_fov", lerpf(from_fov, to_fov, eased))
			if overlay != null:
				overlay.amount = smoothstep(0.4, 1.0, t) if raising else 1.0 - smoothstep(0.0, 0.6, t)
			held_camera.visible = t < 0.7 if raising else t > 0.3,
		0.0, 1.0, maxf(seconds, 0.05)
	)
	await _fov_tween.finished


# ============================================================
# THE SHUTTER
# ============================================================

## The shutter. Only while the window is framed (and, the first time, once the house has noticed) and the shutter is not resting; a press that does not count makes no photograph (and no harm).
func press_shutter() -> void:
	if not running:
		return

	if stage != Stage.AIMING or _cooldown > 0.0 or photo_index > 2:
		return

	if not can_shoot():
		audio_event.emit(&"shutter_missed")
		return

	_cooldown = shutter_cooldown_seconds
	stage = Stage.SHUTTER
	_first_hint_done = true
	if _prompt_label != null:
		_prompt_label.visible = false
	if photo_index < 2:
		# After the first photograph the forest is a little quieter, after the second a good deal.
		_hush(HUSH_STEPS[photo_index])
	shutters_taken += 1
	_press_clock = 0.0
	PolaroidShutterSound.play_flat(self)
	audio_event.emit(&"camera_shutter")
	shutter_taken.emit()


## Whether a press now would take the photograph: the lit window is in the middle of the view and, for the first photograph, the house has put its lights on (the dark house of the last shutter is photographed as it is).
func can_shoot() -> bool:
	if not is_framed():
		return false

	if photo_index == 0 and (_house == null or not _house.is_lit()):
		return false

	return true


## Whether the lit window is near enough the middle of the view for the photograph.
func is_framed() -> bool:
	return get_aim_error() <= aim_tolerance_degrees


## How far the middle of the view is from the lit window (degrees).
func get_aim_error() -> float:
	return (aim_offset + _sway()).length()


## One timeline from the press, which is the click of the recording (`PolaroidShutterSound`): 0.0 the flash on the click and the viewfinder shut; 0.07 the flash clears; the camera is lowered into her hand (0.3 s: done before the motor);
## 0.45 to 2.2 the printing mechanism runs and the print slides out of the slot over exactly that long (it is out when the motor stops on its last clunk); and only then is it hers to look at and it begins to develop (printing and chemistry are two beats).
func _take_and_eject(index: int) -> void:
	if overlay != null:
		overlay.blink = 1.0
	_flash(1.0)
	await _wait_press(0.07)
	if not running:
		return

	if overlay != null:
		create_tween().tween_property(overlay, "blink", 0.0, 0.25)
	stage = Stage.EJECTING
	await _lower_camera()
	if not running:
		return

	held_camera.visible = true
	print_card = DevelopingPrint.new()
	print_card.name = "Print%d" % (index + 1)
	print_card.set_photo(LAST_PHOTOS[index])
	held_camera.add_child(print_card)
	var slot: Vector3 = PolaroidCameraModel.SLOT_AT
	var flat: Basis = Basis(Vector3.RIGHT, deg_to_rad(-90.0))
	print_card.transform = Transform3D(flat, slot + Vector3(0.0, 0.004, -0.05))
	progress = 0.0
	tilt_credit = 0.0
	_develop_on = false
	# The motor starts: the print begins to come out.
	await _wait_press(PolaroidShutterSound.MECHANISM_START)
	if not running:
		return

	audio_event.emit(&"print_slides")
	var span: float = PolaroidShutterSound.MECHANISM_END - PolaroidShutterSound.MECHANISM_START
	var start: Vector3 = slot + Vector3(0.0, 0.004, -0.05)
	var end: Vector3 = slot + Vector3(0.0, 0.004, 0.045)
	var eject: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	eject.tween_method(
		func(t: float) -> void:
			if print_card != null and is_instance_valid(print_card):
				# (It comes out in two pulls and a last short one, as a motor feeds a sheet, not at one even speed.)
				var pulled: float = clampf(t * 1.08 + 0.035 * sin(t * TAU * 3.0), 0.0, 1.0)
				print_card.position = start.lerp(end, pulled),
		0.0, 1.0, span
	)
	await eject.finished
	if print_card != null and is_instance_valid(print_card):
		print_card.position = end
	# The motor has stopped on its last click: the print is out. Now it can be taken, and the picture begins to come.
	_develop_on = true


## Waits until `seconds` after the shutter was pressed (the one clock of a photograph: it stops with the pause).
func _wait_press(seconds: float) -> void:
	while running and _press_clock < seconds:
		await get_tree().process_frame


# ============================================================
# THE VISION
# ============================================================

## The third shutter: the flash, and at its peak (`vision_drop_after`) a body drops past the window from above it, close outside the glass (`WindowDrop`: the rigged silhouette, black, limp, the head fallen, on a
## rope), and the rope catches it in front of her with a jerk (`vision_drop_seconds` after it began to fall); a little residual motion, held for `vision_hold_seconds`, the cold light out past it fading
## from the flash; then the light goes out, it is hidden in the dark, she lowers the camera (the same movement as always) and the throw begins. The riser starts `HorrorHitSound.impact_delay` before the catch is
## due (as it always has: everything after is timed on it); the horror hit begins on the frame after the rope catches (the catch seen first, by one frame, as light comes before sound); `vision_drop` marks the
## fall's start and `vision_appears` the hit on the catch.
func _final_vision() -> void:
	stage = Stage.VISION
	if _apparition == null or not is_instance_valid(_apparition):
		_build_apparition()
	_flash(vision_flash_strength, vision_flash_seconds)
	await _wait(vision_drop_after)
	if not running or _apparition == null:
		return

	vision = _apparition
	_apparition.drop(vision_light_flash)
	audio_event.emit(&"vision_drop")
	var light: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	light.tween_method(_apparition.set_light, vision_light_flash, vision_light_rest, vision_flash_seconds + vision_drop_seconds)
	await _wait(maxf(vision_drop_seconds - HorrorHitSound.impact_delay(), 0.0))
	if not running or _apparition == null:
		return

	# The riser (`EndingRiserSound`: its playback is the clock of everything after, `final_clock`, up to the cut to black on its climax). It starts where it always has, a moment before the
	# catch (its first second is inaudible), so that nothing timed on it moves.
	if _riser_player == null or not is_instance_valid(_riser_player):
		_riser_player = EndingRiserSound.play_flat(self)
		_reveal_game = 0.0
		audio_event.emit(&"riser_starts")
	while running and _apparition != null and is_instance_valid(_apparition) and not _apparition.caught:
		await get_tree().process_frame
	if not running or _apparition == null:
		return

	# The horror hit, on the catch itself, not on a timer (once: `_hit_player` is kept so that an interruption can take it down). `caught` is set in the drop's own `_process` on the frame the
	# rope catches (that frame is drawn with the catch), and this loop wakes at the start of the next frame: the hit begins one frame after the catch is on screen. Its recording is loud from
	# its first played sample (`HorrorHitSound.START`), so there is no lead-in to allow for: the picture leads the sound by that one frame, as light does, never the other way.
	if _hit_player == null or not is_instance_valid(_hit_player):
		_hit_player = HorrorHitSound.play_flat(self)
	audio_event.emit(&"vision_appears")
	await _wait(vision_hold_seconds)
	if not running or _apparition == null:
		return

	# The light goes and the viewfinder goes black with it (she snatches the camera from her eye); hidden behind the black, it is gone when the view comes back as the camera comes down.
	var out: Tween = create_tween().set_parallel(true)
	out.tween_method(_apparition.set_light, vision_light_rest, 0.0, vision_out_seconds)
	if overlay != null:
		out.tween_property(overlay, "blink", 1.0, vision_out_seconds)
	await out.finished
	if not running or _apparition == null:
		return

	_apparition.conceal()
	vision = null
	if overlay != null:
		create_tween().tween_property(overlay, "blink", 0.0, vision_unblink_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await _lower_camera()
	if not running:
		return

	held_camera.visible = true


## The body that drops past the window, built hidden from her eye and the line to the house (`WindowDrop`).
func _build_apparition() -> void:
	if _apparition != null and is_instance_valid(_apparition):
		return

	_apparition = WindowDrop.new()
	_apparition.name = "WindowDrop"
	tower.add_child(_apparition)
	var forward: Vector3 = _window_direction() if _house != null else _house_direction()
	_apparition.build(eyes.global_position, forward, vision_distance, vision_lateral, vision_neck_above_eye, vision_drop_height, vision_drop_seconds)


# ============================================================
# THE PRINT, LOOKED AT
# ============================================================

## The print in her hands is looked at with the 3D inspection and with nothing else: it opens from where the print is, comes up while it is turned, and when the player closes it that is that (the print is gone at once and the
## camera is raised again). Whatever she has still to say about it she says as it is closed.
func _look_at_print() -> void:
	_open_inspection()
	while running and stage == Stage.INSPECTING:
		await get_tree().process_frame


func _open_inspection() -> void:
	if print_card == null or not is_instance_valid(print_card) or held == null:
		_end_print()
		return

	var controller: Node = held.get("inspect_controller") as Node
	if controller == null or bool(controller.call("is_open")):
		_end_print()
		return

	var template: Node3D = _make_print_template()
	var start: Transform3D = Transform3D(print_card.global_basis.orthonormalized(), print_card.global_position)
	var opened: bool = bool(controller.call("open_inventory", {"name": "", "description": "", "inspect_visual_template": template}, start))
	template.queue_free()
	if not opened:
		_end_print()
		return

	_inspect_controller = controller
	controller.set("closes_to_external_ui", false)
	if not controller.is_connected("inspect_closed", _on_inspect_closed):
		controller.connect("inspect_closed", _on_inspect_closed)
	print_card.set_sheen(sheen)
	print_card.visible = false
	stage = Stage.INSPECTING
	audio_event.emit(&"print_inspected")
	if photo_index == 0 and _house != null:
		# While she looks at the first print, someone comes to the lit window.
		_house.set_figure(true)
		audio_event.emit(&"window_silhouette")


## The inspection reports that it is closing (when it begins to close, not when it is over): the print is over with it. The copy the inspection was turning is taken away at once, not flown anywhere (that flight was a second
## showing of the same picture), and the mouse is hers again.
func _on_inspect_closed(_inspect_id: String) -> void:
	if _inspect_controller != null and is_instance_valid(_inspect_controller) and _inspect_controller.is_connected("inspect_closed", _on_inspect_closed):
		_inspect_controller.disconnect("inspect_closed", _on_inspect_closed)
	if not running:
		return

	# (Deferred: the inspection is in the middle of its own `close`, which goes on to start the flight that this ends.)
	_finish_inspection.call_deferred()


func _finish_inspection() -> void:
	if _inspect_controller != null and is_instance_valid(_inspect_controller):
		_inspect_controller.call("_force_close_immediate")
	_inspect_controller = null
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if not running:
		return

	# What she had still to say about it, she says now (the line is not lost by closing early, and it does not hold anything up).
	for i: int in _fired.size():
		if not _fired[i]:
			_fired[i] = true
			CaptionManager.say(str(((LINES[photo_index] as Array)[i] as Array)[1]))
	_end_print()


## The print is over: it is freed (nothing of it is held up, put away or shown again) and the sequence goes on.
func _end_print() -> void:
	_develop_on = false
	if print_card != null and is_instance_valid(print_card):
		print_card.queue_free()
	print_card = null
	if stage == Stage.INSPECTING or stage == Stage.EJECTING:
		stage = Stage.RAISING


## The print as the inspection turns it: the picture's quad (its material is the print's own, shared, so that what comes up in the hand comes up in the inspection) on a thin cream card.
func _make_print_template() -> Node3D:
	var visual: Node3D = Node3D.new()
	visual.name = "Visual"
	visual.set_meta("inspect_id", "tower_print_%d" % (photo_index + 1))
	visual.set_meta("card_size", PolaroidCameraModel.PRINT_SIZE)
	var card: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(PolaroidCameraModel.PRINT_SIZE.x, PolaroidCameraModel.PRINT_SIZE.y, 0.003)
	card.mesh = box
	var card_material: StandardMaterial3D = StandardMaterial3D.new()
	card_material.albedo_color = Color(0.8, 0.76, 0.66)
	card_material.roughness = 0.9
	card.material_override = card_material
	visual.add_child(card)
	var face: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = PolaroidCameraModel.PRINT_SIZE
	face.mesh = quad
	face.position = Vector3(0.0, 0.0, 0.0017)
	face.material_override = print_card.get_material()
	visual.add_child(face)
	return visual


## How much of the picture is up now (0 to 1): what the time has brought and what turning the print has added.
func get_shown() -> float:
	return 1.0 if progress >= 1.0 else clampf(progress + tilt_credit, 0.0, 1.0)


## While the print comes up: its time, what turning it adds, and the words that come when the picture reaches their place. The picture's state is given to the print (and so to the copy in the inspection).
func _develop(delta: float) -> void:
	if print_card == null or not is_instance_valid(print_card) or photo_index < 0 or photo_index > 1:
		return

	if stage == Stage.INSPECTING and _inspect_controller != null and is_instance_valid(_inspect_controller):
		var copy: Node3D = _inspect_controller.get("current_visual_copy") as Node3D
		if copy != null and is_instance_valid(copy) and eyes != null:
			# How far the print is tilted away from facing her (0: square to her eyes, 1: edge-on).
			var tilt: float = 1.0 - absf(copy.global_basis.z.normalized().dot(eyes.global_basis.z.normalized()))
			tilt_credit = minf(tilt_credit + delta * tilt_gain * smoothstep(0.1, 0.55, tilt), tilt_bonus_max)
	progress = clampf(progress + delta / maxf(develop_seconds[photo_index], 1.0), 0.0, 1.0)
	var shown: float = get_shown()
	print_card.develop = shown
	var lines: Array = LINES[photo_index]
	for i: int in lines.size():
		if i < _fired.size() and not _fired[i] and shown >= float((lines[i] as Array)[0]):
			_fired[i] = true
			_say_later(str((lines[i] as Array)[1]))


func _say_later(key: String) -> void:
	await _wait(dialogue_delay_seconds)
	if running:
		CaptionManager.say(key)


# ============================================================
# AIMING
# ============================================================

## The view each frame: the direction of the lit window plus the player's own offset from it (only the mouse changes that), plus a hair of sway; and the frame of the viewfinder moved in the hand. Nothing here is accumulated and
## nothing is pulled anywhere: `look = window + aim_offset + sway`, recomputed from scratch each frame.
func _drive_aim(delta: float) -> void:
	if held == null or not is_instance_valid(held) or eyes == null or not _aim_ready:
		return

	_update_sway(delta)
	var movement: Object = held.get("movement_controller") as Object
	var target: Vector2 = _angles_to_window()
	var sway: Vector2 = _sway()
	movement.set("look_yaw", target.x + aim_offset.x + sway.x)
	movement.set("look_pitch", clampf(target.y + aim_offset.y + sway.y, -35.0, 75.0))
	var framed: float = smoothstep(aim_tolerance_degrees * 1.8, aim_tolerance_degrees * 0.5, get_aim_error())
	_framed_eased = lerpf(_framed_eased, framed if stage == Stage.AIMING else 0.0, 1.0 - exp(-6.0 * delta))
	if overlay != null:
		overlay.framed = _framed_eased
		overlay.handheld = _frame_sway() * frame_sway_amount


## The sway is input-aware: while the mouse moves it is taken away fast (`sway_suppress_seconds`), and when the hand has rested for `sway_idle_seconds` it comes back slowly (`sway_restore_seconds`): the mouse always wins,
## and the sway is back as the hand lets go.
func _update_sway(delta: float) -> void:
	var resting: bool = _time - _last_motion_time > sway_idle_seconds
	var wanted: float = 1.0 if resting else 0.0
	var seconds: float = sway_restore_seconds if wanted > sway_weight else sway_suppress_seconds
	sway_weight = lerpf(sway_weight, wanted, 1.0 - exp(-delta / maxf(seconds, 0.01)))


func _noise_at(channel: float, rate: float) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.frequency = 1.0
		_noise.seed = 19
	return _noise.get_noise_2d(_time * rate, channel * 11.0)


## The hair of sway that reaches the view of the world (degrees, yaw and pitch): slow smooth noise, taken away while the mouse moves.
func _sway() -> Vector2:
	var instability: float = overlay.instability if overlay != null else 0.0
	return Vector2(_noise_at(1.0, 0.55), _noise_at(2.0, 0.5)) * view_sway_degrees * (1.0 + instability) * sway_weight


## How the frame of the viewfinder sits in the hand (x, y in -1..1, z the turn): this is the visible handheld movement, and it is only partly taken away while the mouse moves.
func _frame_sway() -> Vector3:
	var instability: float = overlay.instability if overlay != null else 0.0
	var share: float = lerpf(frame_sway_while_aiming, 1.0, sway_weight)
	return Vector3(_noise_at(3.0, 0.6), _noise_at(4.0, 0.5), _noise_at(5.0, 0.4)) * share * (1.0 + instability)


## The view angles (the movement controller's yaw and pitch, degrees) that point at the lit window of the house from her eyes.
func _angles_to_window() -> Vector2:
	var direction: Vector3 = _window_direction()
	var local: Vector3 = held.global_basis.inverse() * direction
	return Vector2(rad_to_deg(atan2(local.x, -local.z)), rad_to_deg(atan2(-local.y, Vector2(local.x, local.z).length())))


func _window_direction() -> Vector3:
	if _house != null and is_instance_valid(_house):
		return (_house.get_window_world(1) - eyes.global_position).normalized()
	return _house_direction()


## Where the view is now, as an offset from the lit window (so that the first raising starts from wherever she is looking).
func _aim_from_current() -> Vector2:
	var movement: Object = held.get("movement_controller") as Object
	var target: Vector2 = _angles_to_window()
	return Vector2(wrapf(float(movement.get("look_yaw")) - target.x, -180.0, 180.0), float(movement.get("look_pitch")) - target.y)


func _clamp_aim() -> void:
	aim_offset.x = clampf(aim_offset.x, -aim_yaw_range, aim_yaw_range)
	aim_offset.y = clampf(aim_offset.y, -aim_pitch_up, aim_pitch_down)


# ============================================================
# THE FLASH AND THE LAYERS
# ============================================================

func _make_layers() -> void:
	_flash_layer = CanvasLayer.new()
	_flash_layer.name = "CameraFlash"
	_flash_layer.layer = 90
	_flash_rect = ColorRect.new()
	_flash_rect.color = Color(1.0, 0.97, 0.9)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.modulate.a = 0.0
	_flash_layer.add_child(_flash_rect)
	add_child(_flash_layer)
	overlay = ViewfinderOverlay.new()
	add_child(overlay)
	_prompt_layer = CanvasLayer.new()
	_prompt_layer.name = "ShutterHint"
	_prompt_layer.layer = 121
	_prompt_label = Label.new()
	_prompt_label.visible = false
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_label.anchor_left = 0.0
	_prompt_label.anchor_right = 1.0
	_prompt_label.anchor_top = 1.0
	_prompt_label.anchor_bottom = 1.0
	_prompt_label.offset_top = -132.0
	_prompt_label.offset_bottom = -92.0
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 22)
	_prompt_label.add_theme_color_override("font_color", Color(0.9, 0.86, 0.78, 0.85))
	_prompt_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_prompt_label.add_theme_constant_override("outline_size", 8)
	_prompt_label.text = "[LMB]  " + tr(PROMPT_SHUTTER)
	_prompt_layer.add_child(_prompt_label)
	add_child(_prompt_layer)
	_first_hint_done = false


## The flash: the picture whitens at once and comes back (over `seconds`, by default about half a second), the light by the camera flaring with it. One flash is a flash; they are never run together faster than the eye can bear.
func _flash(strength: float, seconds: float = -1.0) -> void:
	if _flash_rect == null or not is_instance_valid(_flash_rect):
		return

	var fade: float = seconds if seconds > 0.0 else flash_seconds * 0.9
	var burst: Tween = create_tween()
	burst.tween_property(_flash_rect, "modulate:a", 0.78 * strength, 0.04)
	burst.tween_property(_flash_rect, "modulate:a", 0.0, fade).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _fill != null and is_instance_valid(_fill):
		var flare: Tween = create_tween()
		flare.tween_property(_fill, "light_energy", 5.0 * strength, 0.04)
		flare.tween_property(_fill, "light_energy", 0.9, flash_seconds)


## The forest's hush (0 as it is, 1 silent): asked of `OutdoorAmbience`, which fades to it smoothly and touches nothing but the outside. Whatever the way out of the sequence, `release` asks for 0.
func _hush(amount: float) -> void:
	if is_inside_tree():
		get_tree().call_group(OutdoorAmbience.GROUP, "set_hush", HUSH_SOURCE, amount)


func _set_torch(energy: float) -> void:
	if _torch != null and is_instance_valid(_torch):
		_torch.call("set_scripted_light", true, energy)


# ============================================================
# THE HOLD
# ============================================================

func _hold(target: Node3D) -> void:
	held = target
	var movement: Object = target.get("movement_controller") as Object
	eyes = movement.get("camera") as Camera3D
	_held_view_locked = bool(target.get("view_locked"))
	if target.has_method("set_manual_save_blocked"):
		target.call("set_manual_save_blocked", true)

	_torch = target.get("flashlight_controller") as Node
	if _torch != null:
		_held_torch_on = bool(_torch.get("flashlight_on"))
		_torch.call("begin_scripted_light")
		_torch.call("set_scripted_light", true, stage_torch[0])

	var dread: CampDread = _find_dread(get_tree().root)
	if dread != null:
		dread.stop()


## The view is held from here: she stands still at the window, her eyes where the framing needs them.
func _lock_view() -> void:
	held.call("set_view_locked", true)


func _find_dread(node: Node) -> CampDread:
	if node is CampDread:
		return node as CampDread

	for child: Node in node.get_children():
		var found: CampDread = _find_dread(child)
		if found != null:
			return found

	return null


## Gives everything back (the player, the flashlight as it was, the camera on its sill unless `restore_camera` is false: the camera is broken) and removes what the sequence made.
## Seconds since the hanging figure appeared (the reveal), on the ending riser's own playback (what is heard), or in game time once the riser has gone (or if there is no recording, or the game runs at another speed); -1 before the reveal. The throw, the fall, Sophia's
## return and the cut to black all wait on it (`TowerThrowSequence`).
func final_clock() -> float:
	# What is heard is the clock while it plays at the game's own speed (audio is not time-scaled: a test running the game faster keeps to the game's time).
	if is_equal_approx(Engine.time_scale, 1.0) and _riser_player != null and is_instance_valid(_riser_player):
		var heard: float = EndingRiserSound.clock(_riser_player)
		if heard >= 0.0:
			return heard
	return _reveal_game


## An interruption takes a horror hit that is still sounding down over a moment (it never cuts).
func _quiet_hit() -> void:
	if _hit_player != null and is_instance_valid(_hit_player):
		var quiet: Tween = _hit_player.create_tween()
		quiet.tween_property(_hit_player, "volume_db", -60.0, 0.4)
		quiet.tween_callback(_hit_player.queue_free)
	_hit_player = null
	if _riser_player != null and is_instance_valid(_riser_player):
		var riser_out: Tween = _riser_player.create_tween()
		riser_out.tween_property(_riser_player, "volume_db", -60.0, 0.5)
		riser_out.tween_callback(_riser_player.queue_free)
	_riser_player = null
	_reveal_game = -1.0


func release(restore_camera: bool = true) -> void:
	if not running:
		return

	running = false
	_aim_ready = false
	_develop_on = false
	stage = Stage.IDLE
	_hush(0.0)
	_quiet_hit()
	if _fov_tween != null and _fov_tween.is_valid():
		_fov_tween.kill()
	if _look_tween != null and _look_tween.is_valid():
		_look_tween.kill()
	if _take_tween != null and _take_tween.is_valid():
		_take_tween.kill()
	if held != null and is_instance_valid(held):
		var walker: Object = held.get("movement_controller") as Object
		if walker != null and walker.has_method("cancel_guided_walk"):
			walker.call("cancel_guided_walk")
	if _polaroid != null:
		_polaroid.busy = false
	_punch_lens(0.0, 0.0)
	if _inspect_controller != null and is_instance_valid(_inspect_controller):
		if _inspect_controller.is_connected("inspect_closed", _on_inspect_closed):
			_inspect_controller.disconnect("inspect_closed", _on_inspect_closed)
		if bool(_inspect_controller.call("is_open")):
			_inspect_controller.call("_force_close_immediate")
	_inspect_controller = null
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	for node: Node in [print_card, held_camera, _apparition, _flash_layer, overlay, _prompt_layer]:
		if node != null and is_instance_valid(node):
			node.queue_free()
	print_card = null
	held_camera = null
	vision = null
	_apparition = null
	_flash_layer = null
	_flash_rect = null
	overlay = null
	_prompt_layer = null
	_prompt_label = null
	photo_index = -1
	if _house != null and is_instance_valid(_house):
		# The world's house is dark (as it was found); the lights were the camera's doing.
		_house.set_lights(false)
		_house.set_figure(false)
	if _fill != null and is_instance_valid(_fill):
		_fill.queue_free()
	_fill = null
	if held != null and is_instance_valid(held):
		var head_controller: Object = held.get("movement_controller") as Object
		if head_controller != null:
			head_controller.set("gesture_offset", Vector3.ZERO)
			head_controller.set("gesture_pitch_degrees", 0.0)
			head_controller.set("gesture_roll_degrees", 0.0)
	if _torch != null and is_instance_valid(_torch):
		_torch.set("flashlight_on", _held_torch_on)
		_torch.call("set_scripted_light", _held_torch_on, 1.0)
		_torch.call("end_scripted_light")
		_torch.set("scripted_aim_on", false)
	_torch = null
	if _polaroid != null and restore_camera:
		_polaroid.put_back()
	if held != null and is_instance_valid(held):
		held.call("set_view_locked", _held_view_locked)
		if held.has_method("set_manual_save_blocked"):
			held.call("set_manual_save_blocked", false)
	held = null
	finished.emit()


## The faint light of the camera in her hands goes out over `seconds` (the camera has left her hands: the throw). Nothing else is lit by it after that.
func put_out_held_fill(seconds: float = 0.15) -> void:
	if _fill == null or not is_instance_valid(_fill):
		return
	var out: Tween = create_tween()
	out.tween_property(_fill, "light_energy", 0.0, maxf(seconds, 0.01))
	out.tween_callback(func() -> void:
		if _fill != null and is_instance_valid(_fill):
			_fill.visible = false)


## A copy of the camera's model in the lower part of the view, its lens away from her, with a faint light of its own (the world gives it nothing).
func _make_held_camera() -> void:
	held_camera = Node3D.new()
	held_camera.name = "HeldCamera"
	PolaroidCameraModel.build_intact(held_camera)
	eyes.add_child(held_camera)
	held_camera.position = Vector3(0.15, -0.5, -0.3)
	held_camera.basis = _hold_pose().basis
	_fill = OmniLight3D.new()
	_fill.name = "HeldFill"
	_fill.light_color = Color(1.0, 0.92, 0.8)
	_fill.light_energy = 0.9
	_fill.omni_range = 0.9
	_fill.shadow_enabled = false
	_fill.light_volumetric_fog_energy = 0.0
	eyes.add_child(_fill)
	_fill.position = Vector3(0.0, 0.1, -0.1)


# ============================================================
# VIEW
# ============================================================

## The direction she looks out of the window (the tower's east, in the world).
func _house_direction() -> Vector3:
	return tower.global_basis * Vector3.FORWARD


func _punch_lens(fov: float, seconds: float) -> void:
	if held == null or not is_instance_valid(held):
		return

	var movement: Object = held.get("movement_controller") as Object
	if movement == null:
		return

	if fov <= 0.0:
		movement.set("scripted_fov", 0.0)
		return

	var start: float = float(movement.get("scripted_fov"))
	if start <= 0.0:
		start = 75.0
	var punch: Tween = create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	punch.tween_method(func(value: float) -> void: movement.set("scripted_fov", value), start, fov, maxf(seconds, 0.01))


func _wait(seconds: float) -> void:
	# Not "process always": the pause menu also pauses the sequence.
	await get_tree().create_timer(seconds, false).timeout
