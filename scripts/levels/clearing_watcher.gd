extends Node
class_name ClearingWatcher

## Someone watching from behind the tent of the altered camp at site B, while Juliana sits on the log (built by `FigClearingProps`, beside `CampWaiting`).
##
## **What it is.** A black human silhouette (`SilhouetteFigure`: the project's rigged basic model, unlit, fog drawn over it) behind Juliana's tent (the camp's own `Scenery/Tent`, which the altered camp
## keeps: `TENT_AT`), on the far side of it from the log, at its right edge as she sees it from there (the fire's side): about 9.7 m from her eyes and about 50 degrees left of the fire as she sits,
## inside the seated look (75 degrees either way; at rest it is at the left edge of a 16:9 frame). Hidden, it stands upright behind the tent and the cloth covers all of it; it shows by leaning out past
## the tent's edge: the head and one shoulder only (about 250 pixels of a 1280x720 frame), the body tipped a little from the feet and the back bent further that way (a stiff lean, slightly wrong).
## Behind it is the dark of the trees past the camp (on Low, the fog's black: past 13 m it is all fog), so black on that dark it could not be told from it: in the flashlight's beam its edge catches the light
## (`_update_rim`: the silhouette's own cold rim, `rim_strength_lit`, as strong as the beam is on it, flickering with the torch), and the head and shoulder are drawn out of the dark by their outline;
## out of the beam it is black again. The tent is never touched (not moved, not animated, nothing added to it), and nothing is added to the camp or the terrain.
## (History: until 2026-12-08 it stood behind the camp's fig and could only appear once every part of it had been out of her view for a while: watching the fire or the fig, it never came. Before
## that it stood 60 degrees right (2026-12-03) and behind a tree added for it (2026-12-04 to 06; that tree is gone).)
##
## **When.** Only at the altered camp (`AlteredClearing.is_applied`, the camp at site B), once for each time she sits on the log there: `delay_seconds` after she is fully down (`CampWaiting.seated_seconds`),
## WHEREVER SHE IS LOOKING, it is behind the tent: made visible where the cloth hides all of it (nothing pops into view), it takes its one step (`_step`), and `reveal_delay_seconds` later it leans out
## past the edge over `reveal_seconds` (one eased motion, slow at both ends: the body first, the head following it out); then it holds still until the beam finds it. Looking at the tent, she hears the
## step and sees it lean out; looking anywhere else it happens unseen, and it is there when she turns. Nothing waits on her view, nothing turns it, nothing is said. Not again while one is there.
## **Its step.** One footstep on the forest floor where it stands (`_step`): one of her own forest steps (`STEP_SOUND`, from `PlayerAudioController.FOREST_STEPS`), in 3D at its feet behind the tent, its
## loudness falling off with the distance as a step's would (inverse distance), a little louder than her own steps where she sits and a little low (a heavier foot): heard over the night ambience and
## the fire, from the left (measured: see `step_volume_db`). No distance low-pass (`attenuation_filter_db` 0): Godot's default one took the crunch out of it, and the crunch is
## what carries over the ambience and tells where it is. Once for each time it comes: not again while it is there, leans out, withdraws, fades or is taken away.
## **Seen.** The flashlight's beam held on what shows of it (`is_illuminated`: in the middle part of her view, `seen_inset_degrees` inside the frame's edges; within `beam_reach_degrees` of the beam's
## own axis, its well-lit middle, not its rim; nothing solid between it and the light or her eyes but the tent it leans past) for `recognize_seconds` WITHOUT A BREAK (the clock starts again whenever the
## beam leaves it or goes off: a beam swept across it finds nothing), once it has leaned all the way out, is her having seen it: for this sitting (`seen_this_sit`, which is what makes the altered camp's
## wait on the log had: `CampWaiting._sit_complete`) and as a record (`puzzles/fig_camp_watcher_seen`). Nothing reads that record to keep it away: a game saved with it (an earlier build's) gets it all
## the same. Not seen, it comes again the next time she sits.
## **Withdrawing.** At that moment it withdraws behind the tent, as the pantry's head goes back behind its wall (`PantryWatcher.retreat`: one eased motion, slow at both ends), over `retreat_seconds`:
## the head straightens first, then the body follows it, upright, in behind the tent (to where it stood hidden: `retreat_back` farther away and `HIDE_ACROSS` in toward the tent's middle), and once all of
## it is behind the cloth it is taken away (over the last part it also thins out, which shows only if she is on her feet and sees over the tent). The tent does not move; no sound.
##
## **Gone.** When she starts to stand up (`CampWaiting.audio_event` `stands_up`) it stays as it is and is taken away at the first frame it is out of her view or unlit. If she is still looking at it, lit,
## when she is on her feet (`stood_up`), it fades into the dark over `fade_seconds` (and goes at once if the view or the light leaves it meanwhile); the beam held on it meanwhile still finds it (seen,
## it withdraws). One that is withdrawing finishes (standing up changes nothing then). It is taken away at once if anything else takes the view (another camera), if the camp is no longer the altered
## one at B, or with the scene. No sound (its one step is as it comes), no effect.

const STATE_SECTION: StringName = &"puzzles"
const KEY_SEEN: StringName = &"fig_camp_watcher_seen"
const SITE: StringName = &"b"
## The tent it stands behind: where the camp's `Scenery/Tent` is pitched (in site B's frame, which is the camp's frame there: `fig_clearing.tscn`), and its collider (`Scenery/Tent/TentBody`, a box
## 2.7 m square and 1.7 m high round the dome: wider than the cloth is at head height, so it is left out of the beam's and the eyes' lines to what leans past the cloth).
const TENT_AT: Vector2 = Vector2(-2.4, -3.8)
const TENT: NodePath = ^"Scenery/Tent"
const TENT_BODY: NodePath = ^"Scenery/Tent/TentBody"
## Where its feet are as it leans out, from the tent as she sees it from the log: `FEET_BEHIND` metres farther away than the tent's middle, `FEET_ACROSS` to her right of it (toward the fire's side).
## `feet_at` works them out in site B's frame. (Found by casting her eyes' lines at the tent's own faces: from these feet, in this pose, the head and one shoulder show past the cloth and nothing else.)
const FEET_BEHIND: float = 1.67
const FEET_ACROSS: float = 0.99
## Where it stands hidden (and withdraws to): `retreat_back` farther from her than its feet, and this far across her line toward the tent's middle (negative: her left), upright.
const HIDE_ACROSS: float = -0.25
## What it faces: her eyes on the log, as `CampWaiting` seats her (site B's frame).
const WATCHES: Vector2 = Vector2(0.008, 3.885)


## Its feet as it leans out (site B's frame): `FEET_BEHIND` past the tent's middle along her line of sight, `FEET_ACROSS` across it.
static func feet_at() -> Vector2:
	var along: Vector2 = (TENT_AT - WATCHES).normalized()
	var across: Vector2 = Vector2(-along.y, along.x)
	return TENT_AT + along * FEET_BEHIND + across * FEET_ACROSS
## The figure's origin (the middle of its pelvis) over its feet.
const FEET_UNDER: float = 0.975
## The leaning pose over `SilhouetteFigure`'s standing one (degrees): the whole body tipped from the feet toward the tent's edge, the back bent further that way (shared between the three spine bones),
## the neck and head with it. `LEAN_SIDE` 1: toward her right as she looks at it (out past the tent's right edge).
const BODY_TILT: float = 4.0
const BACK_BEND: float = 20.0
const HEAD_BEND: float = 6.0
const LEAN_SIDE: float = 1.0
## The bones whose places tell whether it is in her view (and `HEAD_TOP` over the head's bone, the crown).
const VIEW_BONES: Array[String] = ["Head", "Neck", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftHand", "RightHand", "Hips", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]
const HEAD_TOP: float = 0.14

enum State {
	## Nothing to do (she is not sitting, or it is not the altered camp, or it has come in this sitting and gone).
	IDLE,
	## She sits: the delay runs.
	WAITING,
	## Behind the tent, its step taken: about to lean out, then leaning out.
	REVEALING,
	## Leaned out, holding still.
	SHOWN,
	## Found in the beam: it withdraws behind the tent, then it is gone.
	RETREATING,
	## She is standing up: it goes at the first frame it is out of view or unlit.
	LEAVING,
	## She is up and still looking at it, lit: it fades into the dark.
	FADING,
}

## Seconds she has been seated before it comes, counted from when she is fully down on the log (`CampWaiting.seated_seconds`, from the end of the sitting-down motion).
@export var delay_seconds: float = 3.0
## From its step to the start of its leaning out (a beat: the step heard, then the head), and how long the leaning out takes.
@export var reveal_delay_seconds: float = 0.5
@export var reveal_seconds: float = 1.2
## Seen: what shows of it this far (degrees) inside the frame's edges, within `beam_reach_degrees` of the beam's axis, for `recognize_seconds` without a break (long enough to make out a head and a
## shoulder: a beam passing over it is not enough).
@export var seen_inset_degrees: float = 8.0
@export var beam_reach_degrees: float = 10.0
@export var recognize_seconds: float = 0.3
## The withdrawal behind the tent: how long it takes, and how much farther from her (metres) it ends than its feet were (where it stood hidden before it leaned out).
@export var retreat_seconds: float = 0.85
@export var retreat_back: float = 0.25
## How long it takes to fade into the dark if she is still looking at it when she is on her feet.
@export var fade_seconds: float = 2.5
## Lit: the flashlight on and its beam's middle within the beam's own angle plus this (degrees) of what shows of it, within its reach.
@export var lit_margin_degrees: float = 5.0
## The beam catching its edge (`_update_rim`): the silhouette's rim this strong with the beam's middle on it (none past the beam's own angle plus `lit_margin_degrees`, none with the torch off),
## and how fast (strength a second) it follows the beam and the torch's flicker.
@export var rim_strength_lit: float = 0.55
@export var rim_follow_per_second: float = 4.0
## How wide the rim reaches in from the edge (`SilhouetteFigure.set_rim`'s power: lower is wider).
@export var rim_power: float = 1.0
## Its one step (`_step`): how loud at `step_unit_size` metres from it, the distance at which it is that loud (past it, it falls off as the inverse of the distance), and a pitch a little low (a heavier
## foot than hers). At her 9.8 m that is more than `step_max_db` allows, so it comes to 6 dB: measured on the master bus over the real night at the altered camp (the ambience and the fire, seated,
## facing the fire), its loudest 20 ms at -31.4 dBFS: 2 dB over her own forest step played as hers are (-33.5), 5 dB over the night's median (-36.3), as loud as the night's loudest moments (its
## 95th percentile -32.4, its peak -29.5), and from the left. (Until 2026-12-08 it was 3 dB at 4 m: here about -42 dBFS, 6 dB under the night's median, lost in it; at 6 dB it measured -39.2.)
@export var step_volume_db: float = 14.0
@export var step_unit_size: float = 4.0
@export var step_pitch: float = 0.92
## The ceiling on its loudness after the distance (`AudioStreamPlayer3D.max_db`: Godot's default is 3 dB; 6 is the most it allows).
@export var step_max_db: float = 6.0

## The step: one of the forest steps her own feet make on this ground (`PlayerAudioController.FOREST_STEPS`).
const STEP_SOUND: String = "res://assets/audios/footsteps/forest_step_07.wav"

var props: FigClearingProps = null
var waiting: CampWaiting = null
var altered: AlteredClearing = null
var sites: ClearingSites = null
var figure: SilhouetteFigure = null
var state: State = State.IDLE
## The places (world) of its bones as it leans out, set when it is built (for whether it is in her view); and the part of it that shows past the tent (between the head and the shoulder), for the
## light and for being seen.
var view_points: PackedVector3Array = PackedVector3Array()
var shown_point: Vector3 = Vector3.ZERO
## How long the beam has been held on it without a break (`is_illuminated`).
var seen_clock: float = 0.0
## She found it in the beam during this sitting (reset each time she sits down): what makes the altered camp's wait on the log had.
var seen_this_sit: bool = false

var _fade_clock: float = 0.0
var _camera: Camera3D = null
var _terrain_node: Terrain3D = null
var _tent_body: StaticBody3D = null
## Its two poses: hidden (upright behind the tent) and leaning out; how far out it is now (`_lean_body`, `_lean_head`: 0 hidden, 1 leaning out), and how opaque.
var _pose_hidden: Transform3D = Transform3D.IDENTITY
var _pose_peek: Transform3D = Transform3D.IDENTITY
var _lean_body: float = 0.0
var _lean_head: float = 0.0
var _alpha: float = 1.0
var _rim: float = 0.0
## The leaning out's clock (from minus `reveal_delay_seconds`: the beat after the step) and the withdrawal's (with how far out it was, and how opaque, when it began).
var _reveal_clock: float = 0.0
var _retreat_clock: float = 0.0
var _retreat_from: Vector2 = Vector2.ONE
var _retreat_alpha: float = 1.0
## The bends of the leaning pose put on its bones when it was built ([bone, axis in the parent's frame, angle, rotation before it, true for the neck and head]), so that they can be taken off and
## put back by any amount.
var _bends: Array = []


func _ready() -> void:
	set_process(false)
	_setup.call_deferred()


func _setup() -> void:
	if props == null:
		props = get_parent() as FigClearingProps
	if props == null or not is_inside_tree():
		return

	waiting = props.get_node_or_null("CampWaiting") as CampWaiting
	altered = props.get_node_or_null("AlteredClearing") as AlteredClearing
	sites = get_tree().get_first_node_in_group(ClearingSites.GROUP) as ClearingSites
	if waiting == null or altered == null or sites == null:
		return

	waiting.sat_down.connect(_on_sat_down)
	waiting.audio_event.connect(_on_waiting_event)
	waiting.stood_up.connect(_on_stood_up)
	altered.reverted.connect(_remove)
	sites.layout_changed.connect(_on_layout_changed)
	_on_layout_changed(sites.camp_site)


## She has found it in the beam at some time (the saved record). Nothing keeps it away for that: see `seen_this_sit`.
static func is_seen() -> bool:
	return bool(SaveManager.get_state_value(STATE_SECTION, KEY_SEEN, false))


## It comes when she sits: the altered camp, at B (whatever was saved about it before).
func is_eligible() -> bool:
	return _at_altered_b()


## It is there (behind the tent or leaning out of it, withdrawing or fading).
func is_shown() -> bool:
	return figure != null and figure.visible and state in [State.REVEALING, State.SHOWN, State.RETREATING, State.LEAVING, State.FADING]


## How far out past the tent it leans now (0: hidden upright behind it; 1: its head and shoulder out).
func lean_amount() -> float:
	return _lean_body


func _at_altered_b() -> bool:
	return altered != null and altered.is_applied and sites != null and sites.camp_site == SITE


# ============================================================
# THE STORY'S SIGNALS
# ============================================================

func _on_sat_down() -> void:
	seen_this_sit = false
	# One at a time: one still withdrawing or fading from the last sitting is let finish, and none comes for this one.
	if not is_eligible() or state != State.IDLE:
		return

	if figure == null:
		_build_figure()
	if figure == null:
		return

	state = State.WAITING
	set_process(true)


func _on_waiting_event(event: StringName) -> void:
	if event == &"stands_up":
		_on_standing()


func _on_standing() -> void:
	if state == State.WAITING:
		_stop_waiting()
	elif state == State.REVEALING or state == State.SHOWN:
		state = State.LEAVING


func _on_stood_up() -> void:
	if state == State.WAITING:
		_stop_waiting()
	elif state in [State.REVEALING, State.SHOWN, State.LEAVING]:
		state = State.FADING
		_fade_clock = 0.0


func _on_layout_changed(site: StringName) -> void:
	if site != SITE:
		_remove()


## She got up before it came: it stays made, hidden, for the next time she sits.
func _stop_waiting() -> void:
	state = State.IDLE
	set_process(false)


# ============================================================
# EVERY FRAME (only while she sits and after, until it is gone)
# ============================================================

func _process(delta: float) -> void:
	if figure == null:
		_remove()
		return

	if figure.visible:
		_update_rim(delta)
	var camera: Camera3D = get_viewport().get_camera_3d()
	match state:
		State.WAITING:
			if not is_eligible():
				_stop_waiting()
				return
			if waiting.phase == CampWaiting.Phase.SEATED and waiting.seated_seconds >= delay_seconds:
				_arrive(camera)
		State.REVEALING:
			if not _at_altered_b() or camera != _camera:
				_remove()
				return
			_advance_reveal(delta)
			if waiting.phase != CampWaiting.Phase.SEATED and waiting.phase != CampWaiting.Phase.STANDING:
				_on_stood_up()
		State.SHOWN:
			if not _at_altered_b() or camera != _camera:
				_remove()
				return
			if _watch_for_seen(delta):
				_begin_retreat()
				return
			if waiting.phase != CampWaiting.Phase.SEATED and waiting.phase != CampWaiting.Phase.STANDING:
				_on_stood_up()
		State.RETREATING:
			# (Standing up meanwhile changes nothing: it is going already, behind the tent.)
			if not _at_altered_b() or camera != _camera:
				_remove()
				return
			_advance_retreat(delta)
		State.LEAVING:
			if not _at_altered_b() or camera != _camera or out_of_view(0.0) or not is_lit():
				_remove()
				return
			if _watch_for_seen(delta):
				_begin_retreat()
		State.FADING:
			if not _at_altered_b() or camera != _camera or out_of_view(0.0) or not is_lit():
				_remove()
				return
			if _watch_for_seen(delta):
				_begin_retreat()
				return
			_fade_clock += delta
			var left: float = 1.0 - clampf(_fade_clock / maxf(fade_seconds, 0.01), 0.0, 1.0)
			# Eased: it thins slowly at first, then is gone.
			_set_alpha(left * left * (3.0 - 2.0 * left))
			if left <= 0.0:
				_remove()
		_:
			set_process(false)


## It comes: behind the tent, hidden by it, its step heard; it leans out after the beat (`_advance_reveal`).
func _arrive(camera: Camera3D) -> void:
	_pose_at(0.0, 0.0)
	_set_alpha(1.0)
	_rim = 0.0
	figure.set_rim(0.0)
	figure.visible = true
	_camera = camera
	state = State.REVEALING
	_reveal_clock = -reveal_delay_seconds
	seen_clock = 0.0
	_step()


## One frame of the leaning out (after the beat): eased in and out, the body over all of it, the head and neck over its last 70 % (it leans, then its head comes out with it). Out: it holds still.
func _advance_reveal(delta: float) -> void:
	_reveal_clock += delta
	if _reveal_clock <= 0.0:
		return

	var u: float = clampf(_reveal_clock / maxf(reveal_seconds, 0.01), 0.0, 1.0)
	var body_u: float = (1.0 - cos(PI * u)) * 0.5
	var head_u: float = (1.0 - cos(PI * clampf((u - 0.3) / 0.7, 0.0, 1.0))) * 0.5
	_pose_at(body_u, head_u)
	if u >= 1.0:
		state = State.SHOWN
		seen_clock = 0.0


## Its one footstep, at its feet, as it comes (a sound of its own, kept by this node: it plays out even if the figure is taken away meanwhile, and frees itself). Nothing else is done: her view is
## not turned, nothing is said.
func _step() -> void:
	var stream: AudioStream = load(STEP_SOUND) as AudioStream
	if stream == null or figure == null:
		return
	var sound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	sound.name = "WatcherStep"
	sound.stream = stream
	sound.volume_db = step_volume_db
	sound.max_db = step_max_db
	sound.unit_size = step_unit_size
	sound.max_distance = 40.0
	sound.pitch_scale = step_pitch
	sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	sound.attenuation_filter_db = 0.0
	sound.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(sound)
	# At its feet (the figure's origin is its pelvis, `FEET_UNDER` over them), on the ground.
	sound.global_position = figure.global_position - figure.global_basis * Vector3(0.0, FEET_UNDER, 0.0) + Vector3(0.0, 0.05, 0.0)
	sound.finished.connect(sound.queue_free)
	sound.play()


## Found in the beam: from now it withdraws (`_advance_retreat`), whatever she does.
func _begin_retreat() -> void:
	state = State.RETREATING
	_retreat_clock = 0.0
	_retreat_from = Vector2(_lean_body, _lean_head)
	_retreat_alpha = _alpha


## One frame of the withdrawal: eased in and out as the pantry's head goes back (`PantryWatcher.retreat`, `TRANS_SINE`/`EASE_IN_OUT`). The head and neck straighten over the first 70 % of it
## (it pulls its head in first), the body over all of it, upright, in behind the tent; all of it behind the tent, it is taken away.
func _advance_retreat(delta: float) -> void:
	_retreat_clock += delta
	var u: float = clampf(_retreat_clock / maxf(retreat_seconds, 0.01), 0.0, 1.0)
	var body_u: float = (1.0 - cos(PI * u)) * 0.5
	var head_u: float = (1.0 - cos(PI * minf(u / 0.7, 1.0))) * 0.5
	_pose_at(_retreat_from.x * (1.0 - body_u), _retreat_from.y * (1.0 - head_u))
	# Seated, the tent hides all of it well before the end; on her feet she may see over the cloth: over the last part it thins out, so that it is never taken away in sight.
	_set_alpha(_retreat_alpha * (1.0 - smoothstep(0.75, 1.0, u)))
	if u >= 1.0:
		_remove()


## Puts it this far out (0: hidden upright behind the tent; 1: leaning out): where it stands, between its two places, and the bends of its back (`body`) and of its neck and head (`head`).
func _pose_at(body: float, head: float) -> void:
	_lean_body = body
	_lean_head = head
	figure.global_transform = _pose_hidden.interpolate_with(_pose_peek, body)
	var skeleton: Skeleton3D = figure.skeleton
	for bend: Array in _bends:
		var amount: float = head if bool(bend[4]) else body
		skeleton.set_bone_pose_rotation(int(bend[0]), Quaternion(bend[1] as Vector3, float(bend[2]) * amount) * (bend[3] as Quaternion))


func _set_alpha(value: float) -> void:
	_alpha = value
	if figure != null:
		figure.set_alpha(value)


## The figure is freed. If she did not see it, it comes again the next time she sits.
func _remove() -> void:
	if figure != null and is_instance_valid(figure):
		figure.queue_free()
	figure = null
	_camera = null
	view_points = PackedVector3Array()
	state = State.IDLE
	set_process(false)


## Whether every part of it is outside the current camera's frame by at least `margin_degrees` (behind the camera counts as outside). The frame's width comes from the window's shape, so an ultrawide
## screen's wider view is kept clear too. Nothing in front of it counts as hiding it (it is the frame that matters).
func out_of_view(margin_degrees: float) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or view_points.is_empty():
		return true

	var size: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = size.x / maxf(size.y, 1.0)
	var half_v: float = deg_to_rad(camera.fov * 0.5)
	var half_h: float = atan(tan(half_v) * aspect)
	if camera.keep_aspect == Camera3D.KEEP_WIDTH:
		half_h = deg_to_rad(camera.fov * 0.5)
		half_v = atan(tan(half_h) / aspect)
	var margin: float = deg_to_rad(margin_degrees)
	var to_camera: Transform3D = camera.global_transform.affine_inverse()
	for point: Vector3 in view_points:
		var local: Vector3 = to_camera * point
		if local.z >= 0.0:
			continue
		if atan2(absf(local.x), -local.z) <= half_h + margin and atan2(absf(local.y), -local.z) <= half_v + margin:
			return false

	return true


## Whether the flashlight's beam is on the part of it that shows past the tent (only then can it be told from the dark).
func is_lit() -> bool:
	var light: SpotLight3D = _flashlight()
	if light == null or not light.is_visible_in_tree() or light.light_energy <= 0.0:
		return false

	var to: Vector3 = shown_point - light.global_position
	if to.length() > light.spot_range:
		return false

	return rad_to_deg((-light.global_basis.z).angle_to(to)) <= light.spot_angle + lit_margin_degrees


# ============================================================
# THE FIGURE
# ============================================================

## Made hidden when she sits (it costs a model and a shader: never while anything moves), both poses worked out once; then only moved between them.
func _build_figure() -> void:
	var data: Terrain3DData = _terrain_data()
	if data == null:
		return

	var frame: Transform3D = sites.site_frame(SITE)
	var feet_flat: Vector2 = feet_at()
	var feet: Vector3 = frame * Vector3(feet_flat.x, 0.0, feet_flat.y)
	feet.y = _height(data, feet)
	var eyes: Vector3 = frame * Vector3(WATCHES.x, 0.0, WATCHES.y)
	var to_eyes: Vector3 = Vector3(eyes.x - feet.x, 0.0, eyes.z - feet.z).normalized()
	_tent_body = _tent_collider()
	figure = SilhouetteFigure.new()
	figure.name = "Watcher"
	figure.fogged = true
	figure.visible = false
	add_child(figure)
	# The model faces +Z: `looking_at` turns -Z to the point given, so it is given the point behind it.
	var facing: Basis = Basis.looking_at(-to_eyes, Vector3.UP)
	var tipped: Basis = facing * Basis(Vector3.BACK, deg_to_rad(-BODY_TILT * LEAN_SIDE))
	_pose_peek = Transform3D(tipped, feet + tipped * Vector3(0.0, FEET_UNDER, 0.0))
	figure.global_transform = _pose_peek
	_bends.clear()
	_bend(["Spine", "Spine1", "Spine2"], -BACK_BEND * LEAN_SIDE)
	_bend(["Neck", "Head"], -HEAD_BEND * LEAN_SIDE, true)
	_lean_body = 1.0
	_lean_head = 1.0
	# Where it stands hidden, and withdraws to: `retreat_back` farther from her than its feet and `HIDE_ACROSS` in toward the tent's middle, upright.
	var away: Vector3 = -to_eyes
	var hidden_feet: Vector3 = feet + away * retreat_back + Vector3(-away.z, 0.0, away.x) * HIDE_ACROSS
	hidden_feet.y = _height(data, hidden_feet)
	_pose_hidden = Transform3D(facing, hidden_feet + facing * Vector3(0.0, FEET_UNDER, 0.0))

	# Read as it leans out: its bones' places, and what shows past the tent.
	var skeleton: Skeleton3D = figure.skeleton
	view_points = PackedVector3Array()
	for bone_name: String in VIEW_BONES:
		var bone: int = skeleton.find_bone(SilhouetteFigure.PREFIX + bone_name)
		if bone >= 0:
			view_points.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin)
	var head: int = skeleton.find_bone(SilhouetteFigure.PREFIX + "Head")
	if head >= 0:
		view_points.append(skeleton.global_transform * skeleton.get_bone_global_pose(head).origin + Vector3.UP * HEAD_TOP)
	# What shows past the tent: between the head and the shoulder on the side it leans to (seen from her, the model's own right: it faces her).
	var out_side: Vector3 = figure.global_basis.x.normalized() * LEAN_SIDE
	var shoulder: Vector3 = figure.global_position
	for arm: String in ["LeftArm", "RightArm"]:
		var arm_bone: int = skeleton.find_bone(SilhouetteFigure.PREFIX + arm)
		if arm_bone >= 0:
			var at: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(arm_bone).origin
			if shoulder == figure.global_position or at.dot(out_side) > shoulder.dot(out_side):
				shoulder = at
	var head_at: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(head).origin if head >= 0 else figure.global_position
	shown_point = head_at.lerp(shoulder, 0.5)
	# Until it comes: hidden, upright behind the tent.
	_pose_at(0.0, 0.0)


## Bends a chain of bones sideways, about the figure's own front-to-back axis, the angle shared between them (positive tips the top toward the figure's -X, which is her left as she looks at it).
## Each bend is kept (`_bends`; `head`: the neck and head's) so that `_pose_at` can put on any part of it.
func _bend(bones: Array, degrees: float, head: bool = false) -> void:
	var skeleton: Skeleton3D = figure.skeleton
	var axis: Vector3 = (skeleton.global_basis.inverse() * figure.global_basis.z).normalized()
	# Each bone turns about the same axis, read in its parent's frame as it was before any of them turned (a turn about an axis leaves that axis where it was).
	var parents: Dictionary = {}
	for bone_name: String in bones:
		var bone: int = skeleton.find_bone(SilhouetteFigure.PREFIX + bone_name)
		if bone < 0:
			continue
		var parent: int = skeleton.get_bone_parent(bone)
		parents[bone] = skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	for bone: int in parents:
		var in_parent: Vector3 = ((parents[bone] as Basis).inverse() * axis).normalized()
		var angle: float = deg_to_rad(degrees / float(bones.size()))
		var before: Quaternion = skeleton.get_bone_pose_rotation(bone)
		_bends.append([bone, in_parent, angle, before, head])
		skeleton.set_bone_pose_rotation(bone, Quaternion(in_parent, angle) * before)


## The tent's collider (the camp's own: `TENT_BODY` under the clearing this camp is dressed in), or null.
func _tent_collider() -> StaticBody3D:
	var camp: Node = props.get_parent() if props != null else null
	return camp.get_node_or_null(TENT_BODY) as StaticBody3D if camp != null else null


## The level's terrain: a child of one of the camp's ancestors (the level's root), found by walking up, once (a search of the whole dream intro takes about 4.5 ms).
func _terrain() -> Terrain3D:
	if _terrain_node != null and is_instance_valid(_terrain_node):
		return _terrain_node

	_terrain_node = null
	var node: Node = get_parent()
	while node != null and _terrain_node == null:
		for child: Node in node.get_children():
			if child is Terrain3D:
				_terrain_node = child as Terrain3D
				break
		node = node.get_parent()
	return _terrain_node


func _terrain_data() -> Terrain3DData:
	var terrain: Terrain3D = _terrain()
	return terrain.data if terrain != null else null


func _height(data: Terrain3DData, at: Vector3) -> float:
	var h: float = data.get_height(at)
	return at.y if is_nan(h) else h


# ============================================================
# SEEN
# ============================================================

## Counts the time the beam has been held on it without a break (`is_illuminated`, once it leans all the way out; any frame without it starts the clock again); at `recognize_seconds` it has been
## seen (for this sitting, and saved as a record): true then.
func _watch_for_seen(delta: float) -> bool:
	if _lean_body < 0.98 or not is_illuminated():
		seen_clock = 0.0
		return false

	seen_clock += delta
	if seen_clock < recognize_seconds:
		return false

	seen_this_sit = true
	SaveManager.set_state_value(STATE_SECTION, KEY_SEEN, true)
	return true


## Whether the part of it that shows past the tent is in the middle part of her view (`seen_inset_degrees` inside the frame's edges) and in the flashlight's beam (`is_lit`, the beam's full cone).
func is_looked_at() -> bool:
	return _in_view_middle() and is_lit()


## The beam really on it: the part of it that shows past the tent in the middle part of her view, within `beam_reach_degrees` of the beam's axis (its well-lit middle) and its reach, and nothing
## solid between that part and the light or her eyes (the tent's collider left out: it stands behind it, its head and shoulder past the cloth's edge).
func is_illuminated() -> bool:
	if not _in_view_middle():
		return false

	var light: SpotLight3D = _flashlight()
	if light == null or not light.is_visible_in_tree() or light.light_energy <= 0.0:
		return false

	var to: Vector3 = shown_point - light.global_position
	if to.length() > light.spot_range or rad_to_deg((-light.global_basis.z).angle_to(to)) > beam_reach_degrees:
		return false

	var camera: Camera3D = get_viewport().get_camera_3d()
	return _line_clear(light.global_position) and _line_clear(camera.global_position)


## Nothing solid on the straight line from `from` to the part of it that shows (the player's body and the tent left out; a hit within a hand's breadth of that part is that part's own place).
func _line_clear(from: Vector3) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, shown_point)
	var exclude: Array[RID] = []
	var player: CollisionObject3D = get_tree().get_first_node_in_group(&"player") as CollisionObject3D
	if player != null:
		exclude.append(player.get_rid())
	if _tent_body != null and is_instance_valid(_tent_body):
		exclude.append(_tent_body.get_rid())
	query.exclude = exclude
	var hit: Dictionary = figure.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(shown_point) < 0.3


func _flashlight() -> SpotLight3D:
	var player: Node = get_tree().get_first_node_in_group(&"player")
	return player.get("flashlight_controller") as SpotLight3D if player != null else null


## The part of it that shows past the tent is in the middle part of her view: `seen_inset_degrees` inside the frame's edges (the frame's real width, from the window).
func _in_view_middle() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or figure == null or not figure.visible or camera.is_position_behind(shown_point):
		return false

	var size: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = size.x / maxf(size.y, 1.0)
	var half_v: float = deg_to_rad(camera.fov * 0.5)
	var half_h: float = atan(tan(half_v) * aspect)
	if camera.keep_aspect == Camera3D.KEEP_WIDTH:
		half_h = deg_to_rad(camera.fov * 0.5)
		half_v = atan(tan(half_h) / aspect)
	var inset: float = deg_to_rad(seen_inset_degrees)
	var local: Vector3 = camera.global_transform.affine_inverse() * shown_point
	if atan2(absf(local.x), -local.z) > half_h - inset or atan2(absf(local.y), -local.z) > half_v - inset:
		return false

	return true


# ============================================================
# THE BEAM ON IT
# ============================================================

## The beam catching its edge: the silhouette's rim (`SilhouetteFigure.set_rim`) as strong as the beam is on what shows of it (`_beam_on_it`), eased toward it at `rim_follow_per_second`.
func _update_rim(delta: float) -> void:
	_rim = move_toward(_rim, rim_strength_lit * _beam_on_it(), rim_follow_per_second * delta)
	figure.set_rim(_rim, Color(0.3, 0.36, 0.42), rim_power)


## How much of the beam is on what shows of it (0 to 1): all of it within `beam_reach_degrees` of the beam's axis, none past the beam's own angle plus `lit_margin_degrees` or past its reach;
## times the torch's brightness now against its own (its flicker; the torch off: none).
func _beam_on_it() -> float:
	var light: SpotLight3D = _flashlight()
	if light == null or not light.is_visible_in_tree() or light.light_energy <= 0.0:
		return 0.0

	var to: Vector3 = shown_point - light.global_position
	var reach: float = 1.0 - smoothstep(light.spot_range * 0.85, light.spot_range, to.length())
	var edge: float = maxf(light.spot_angle + lit_margin_degrees, beam_reach_degrees + 1.0)
	var cone: float = 1.0 - smoothstep(beam_reach_degrees, edge, rad_to_deg((-light.global_basis.z).angle_to(to)))
	var base: Variant = light.get("_base_energy")
	var energy: float = clampf(light.light_energy / float(base), 0.0, 1.0) if base != null and float(base) > 0.0 else 1.0
	return reach * cone * energy
