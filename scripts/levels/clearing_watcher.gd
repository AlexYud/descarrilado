extends Node
class_name ClearingWatcher

## Someone watching from the trees of the altered camp at site B, while Juliana sits on the log (built by `FigClearingProps`, beside `CampWaiting`).
##
## **What it is.** A black human silhouette (`SilhouetteFigure`: the project's rigged basic model, unlit, fog drawn over it) standing behind the camp's own big fig (`FIG_AT`, the same tree both camps
## are built round), on the far side of it from the log: about 8.5 m from her eyes and about 20 degrees left of the fire as she sits, so IN the view at rest. Nearly all of it is behind the trunk; only
## the head and one shoulder lean out past the trunk's left edge, the body tipped a little from the feet and the back bent further that way (a stiff lean, slightly wrong). Behind it is the open night past
## the camp, so it is a black head and shoulder against the dark grey of the fog beside the fire-lit trunk; unlit it is black on that dark. It holds still until the beam finds it (then it withdraws: see
## **Seen**), makes no sound but its one step, and nothing in the game ever points to it: no camera turn, no line, no prompt.
## (History: 2026-12-03 it stood 60 degrees right, too close and too plain; 2026-12-04 and 2026-12-06 it stood behind a tree added for it left of the camp, which crowded the tent and broke the two camps'
## shared layout: that tree is gone (2026-12-06) and nothing is added to the camp or the terrain now.)
##
## **Out of the view to appear.** As it stands in the view at rest, it can only appear while she looks well away from the fire (to the right, about 45 degrees or more: see **When**); turned back,
## she finds it at the fig.
##
## **When.** Only at the altered camp (`AlteredClearing.is_applied`, the camp at site B), only while she sits, and until she has SEEN it: `delay_seconds` after she has sat down (`CampWaiting.sat_down`),
## at the first moment every part of it has been out of her view, past the edges of the frame by `view_margin_degrees` (the frame's real width, read from the camera and the window: ultrawide too), for
## `hidden_for_seconds` while the view was still. While she keeps looking its way it waits, as long as it takes. Nothing turns her view.
## **Its step.** As it appears, one footstep on the forest floor where it stands (`_step`): one of her own forest steps (`STEP_SOUND`, from `PlayerAudioController.FOREST_STEPS`), in 3D at its feet, its
## loudness falling off with the distance as a step's would, about 6 dB under her own steps where she sits: heard over the night and the fire, from the left, not a sting. (It used to be inaudible: 22 dB
## under her steps, under the ambience, from the distance and Godot's distance low-pass, which took its crunch: that filter is off for it.) Once for each time it appears: not again while it stands there, withdraws, fades or is taken away.
## **Seen.** The flashlight's beam held on it, its head and shoulder (`is_illuminated`: in the middle part of her view, `seen_inset_degrees` inside the frame's edges; within `beam_reach_degrees` of the
## beam's own axis, its well-lit middle, not its rim; nothing solid between them and the light or her eyes) for `recognize_seconds` WITHOUT A BREAK (the clock starts again whenever the beam leaves it
## or goes off: a beam swept across it finds nothing) is taken as her having seen it: saved (`puzzles/fig_camp_watcher_seen`), and it never comes again. Not seen, it comes again the next time she sits.
## (An earlier build saved `puzzles/fig_camp_watcher_done` as soon as it appeared, seen or not; that key is not read, so a game that has it gets the encounter.)
## **Withdrawing.** At that moment it withdraws behind the fig, as the pantry's head goes back behind its wall (`PantryWatcher.retreat`: one eased motion, slow at both ends), over `retreat_seconds`:
## the head straightens first, then the body follows it, upright, in behind the trunk (`RETREAT_ACROSS` from its middle as she sees it) and `retreat_back` farther away; the head and shoulder go in behind the trunk's edge
## (the trunk hides the whole body all the way), and once all of it is behind the trunk it is taken away. The fig does not move; no sound.
##
## **Gone.** When she starts to stand up (`CampWaiting.audio_event` `stands_up`) it is taken away at the first frame it is out of her view or unlit. If she is still looking at it, lit, when she is on her
## feet (`stood_up`), it fades into the dark over `fade_seconds` (and goes at once if the view or the light leaves it meanwhile); the beam held on it meanwhile still finds it (seen, it withdraws).
## One that is withdrawing finishes (standing up changes nothing then). It is taken away at once if anything else takes the view (another camera),
## if the camp is no longer the altered one at B, or with the scene. No sound (its one step is as it appears), no effect.

const STATE_SECTION: StringName = &"puzzles"
const KEY_SEEN: StringName = &"fig_camp_watcher_seen"
const SITE: StringName = &"b"
## The fig, where the camp's `Scenery/FigTree` stands (in site B's frame, which is the camp's frame there: `fig_clearing.tscn`), and its trunk's collider (`Scenery/FigTree/TrunkBody`): the trunk
## that hides it. (Its collider, 1.54 m round, is wider than the trunk is at head height: it is left out of the beam's and the eyes' lines, as its own trunk.)
const FIG_AT: Vector2 = Vector2(3.3, -2.0)
const FIG_TRUNK: NodePath = ^"Scenery/FigTree/TrunkBody"
## Where the figure's feet are, from the fig as she sees it from the log: `FEET_BEHIND` metres farther away than the trunk's middle, `FEET_ACROSS` to its right (negative: its left). `feet_at` works them
## out in site B's frame, so that the figure, the points it is looked for at, its withdrawal and its step all follow the fig. (The trunk is about 1.45 m wide either side of its middle at hip height, as
## she sees it, and narrower higher: the body is behind it, the head and shoulder past its edge.)
const FEET_BEHIND: float = 1.75
const FEET_ACROSS: float = -1.3
## Where it withdraws to, across her line from the fig's middle (metres; its edge is about 1.15 m out at head height): well in behind the trunk, not all the way across it.
const RETREAT_ACROSS: float = -0.55
## What it faces: her eyes on the log, as `CampWaiting` seats her (site B's frame).
const WATCHES: Vector2 = Vector2(0.008, 3.885)


## Its feet (site B's frame): `FEET_BEHIND` past the fig's middle along her line of sight, `FEET_ACROSS` across it.
static func feet_at() -> Vector2:
	var along: Vector2 = (FIG_AT - WATCHES).normalized()
	var across: Vector2 = Vector2(-along.y, along.x)
	return FIG_AT + along * FEET_BEHIND + across * FEET_ACROSS
## The figure's origin (the middle of its pelvis) over its feet.
const FEET_UNDER: float = 0.975
## The pose over `SilhouetteFigure`'s standing one (degrees): the whole body tipped from the feet toward the trunk's edge, the back bent further that way (shared between the three spine bones), the
## neck and head with it. `LEAN_SIDE` -1: toward her left as she looks at it (out past the trunk's left edge).
const BODY_TILT: float = 6.0
const BACK_BEND: float = 30.0
const HEAD_BEND: float = 8.0
const LEAN_SIDE: float = -1.0
## The bones whose places must all be out of her view before it appears (and `HEAD_TOP` over the head's bone, the crown).
const VIEW_BONES: Array[String] = ["Head", "Neck", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftHand", "RightHand", "Hips", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]
const HEAD_TOP: float = 0.14

enum State {
	## Nothing to do (she is not sitting, or it is not the altered camp, or it has been seen).
	IDLE,
	## She sits: waiting for the time and for a moment it cannot be seen appearing.
	WAITING,
	## It is there.
	SHOWN,
	## Found in the beam: it withdraws behind the fig, then it is gone.
	RETREATING,
	## She is standing up: it goes at the first frame it is out of view or unlit.
	LEAVING,
	## She is up and still looking at it, lit: it fades into the dark.
	FADING,
}

## Seconds she has been seated before it may appear, counted from when she is fully down on the log (`CampWaiting.seated_seconds`, from the end of the sitting-down motion).
@export var delay_seconds: float = 3.0
## How long every part of it must have been out of her view, at once, before it appears.
@export var hidden_for_seconds: float = 0.5
## How far past the edges of the frame (degrees) every part of it must be (at rest, facing the fire, it is in the frame: she has to have looked well to the right); nothing of it can be drawn in the frame
## when it appears (the body reaches about 1 degree past its bones).
@export var view_margin_degrees: float = 3.0
## While the view turns faster than this (degrees a second) the moment is not counted (it appears while the view is still, so that a turn cannot bring it into the frame the moment it is there).
@export var max_turn_degrees_per_second: float = 30.0
## Seen: its head and shoulder this far (degrees) inside the frame's edges, within `beam_reach_degrees` of the beam's axis, for `recognize_seconds` without a break (long enough to make out a
## head and a shoulder: a beam passing over it is not enough).
@export var seen_inset_degrees: float = 8.0
@export var beam_reach_degrees: float = 10.0
@export var recognize_seconds: float = 0.3
## The withdrawal behind the fig: how long it takes, and how much farther from her (metres) it ends than its feet were.
@export var retreat_seconds: float = 0.85
@export var retreat_back: float = 0.25
## How long it takes to fade into the dark if she is still looking at it when she is on her feet.
@export var fade_seconds: float = 2.5
## Lit: the flashlight on and its beam's middle within the beam's own angle plus this (degrees) of its head and shoulder, within its reach.
@export var lit_margin_degrees: float = 5.0
## Its one step as it appears (`_step`): how loud at `step_unit_size` metres from it (a little louder than her own step: a heavier foot, and panned hard to one side, which takes some off where she hears it), the distance at which it is that loud (past it, it falls off as the inverse of the
## distance: at her 7.7 m about 6 dB under her own steps and 5 to 6 over the ambience, measured over the night ambience and the fire), and a pitch a little low (a heavier foot than hers). No distance low-pass
## (`attenuation_filter_db` 0): Godot's default one took the crunch out of it, and the crunch is what is heard over the ambience and where it comes from.
@export var step_volume_db: float = 3.0
@export var step_unit_size: float = 4.0
@export var step_pitch: float = 0.92

## The step: one of the forest steps her own feet make on this ground (`PlayerAudioController.FOREST_STEPS`).
const STEP_SOUND: String = "res://assets/audios/footsteps/forest_step_07.wav"

var props: FigClearingProps = null
var waiting: CampWaiting = null
var altered: AlteredClearing = null
var sites: ClearingSites = null
var figure: SilhouetteFigure = null
var state: State = State.IDLE
## The places (world) that must be out of view, set when it is built; and the part of it that shows past the trunk (between the head and the shoulder), for the light and for being seen.
var view_points: PackedVector3Array = PackedVector3Array()
var shown_point: Vector3 = Vector3.ZERO
## How long the beam has been held on it without a break (`is_illuminated`).
var seen_clock: float = 0.0

var _hidden_clock: float = 0.0
var _fade_clock: float = 0.0
var _last_forward: Vector3 = Vector3.ZERO
var _camera: Camera3D = null
var _terrain_node: Terrain3D = null
var _trunk_body: StaticBody3D = null
## The withdrawal: its clock, where the figure stands as it leans out and where it ends up (upright, behind the trunk), and the bends put on its bones when it was posed
## ([bone, axis in the parent's frame, angle, rotation before it, true for the neck and head]) so that they can be taken off as it goes.
var _retreat_clock: float = 0.0
var _pose_from: Transform3D = Transform3D.IDENTITY
var _pose_to: Transform3D = Transform3D.IDENTITY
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


## She has seen it (saved): it never comes again.
static func is_seen() -> bool:
	return bool(SaveManager.get_state_value(STATE_SECTION, KEY_SEEN, false))


## The altered camp, at B, and she has not seen it yet.
func is_eligible() -> bool:
	return _at_altered_b() and not is_seen()


func is_shown() -> bool:
	return figure != null and figure.visible and state in [State.SHOWN, State.RETREATING, State.LEAVING, State.FADING]


func _at_altered_b() -> bool:
	return altered != null and altered.is_applied and sites != null and sites.camp_site == SITE


# ============================================================
# THE STORY'S SIGNALS
# ============================================================

func _on_sat_down() -> void:
	if not is_eligible() or state != State.IDLE:
		return

	if figure == null:
		_build_figure()
	if figure == null:
		return

	state = State.WAITING
	_hidden_clock = 0.0
	_last_forward = Vector3.ZERO
	set_process(true)


func _on_waiting_event(event: StringName) -> void:
	if event == &"stands_up":
		_on_standing()


func _on_standing() -> void:
	if state == State.WAITING:
		_stop_waiting()
	elif state == State.SHOWN:
		state = State.LEAVING


func _on_stood_up() -> void:
	if state == State.WAITING:
		_stop_waiting()
	elif state in [State.SHOWN, State.LEAVING]:
		state = State.FADING
		_fade_clock = 0.0


func _on_layout_changed(site: StringName) -> void:
	if site != SITE:
		_remove()


## She got up before it could appear: it stays made, unseen, for the next time she sits.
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

	var camera: Camera3D = get_viewport().get_camera_3d()
	match state:
		State.WAITING:
			if not is_eligible():
				_stop_waiting()
				return
			var turning: bool = _turn_rate(camera, delta) > max_turn_degrees_per_second
			if waiting.phase != CampWaiting.Phase.SEATED or waiting.seated_seconds < delay_seconds or turning or not out_of_view(view_margin_degrees):
				_hidden_clock = 0.0
				return
			_hidden_clock += delta
			if _hidden_clock >= hidden_for_seconds:
				_appear(camera)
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
			# (Standing up meanwhile changes nothing: it is going already, behind the trunk.)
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
			figure.set_alpha(left * left * (3.0 - 2.0 * left))
			if left <= 0.0:
				_remove()
		_:
			set_process(false)


func _appear(camera: Camera3D) -> void:
	figure.visible = true
	figure.set_alpha(1.0)
	_camera = camera
	state = State.SHOWN
	seen_clock = 0.0
	_step()


## Its one footstep, at its feet, as it appears (a sound of its own, kept by this node: it plays out even if the figure is taken away meanwhile, and frees itself). Nothing else is done: her view is
## not turned, nothing is said.
func _step() -> void:
	var stream: AudioStream = load(STEP_SOUND) as AudioStream
	if stream == null or figure == null:
		return
	var sound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	sound.name = "WatcherStep"
	sound.stream = stream
	sound.volume_db = step_volume_db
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


## One frame of the withdrawal: eased in and out as the pantry's head goes back (`PantryWatcher.retreat`, `TRANS_SINE`/`EASE_IN_OUT`). The head and neck straighten over the first 70 % of it
## (it pulls its head in first), the body over all of it, upright, in behind the trunk; all of it behind the trunk, it is taken away.
func _advance_retreat(delta: float) -> void:
	_retreat_clock += delta
	var u: float = clampf(_retreat_clock / maxf(retreat_seconds, 0.01), 0.0, 1.0)
	var body_u: float = (1.0 - cos(PI * u)) * 0.5
	var head_u: float = (1.0 - cos(PI * minf(u / 0.7, 1.0))) * 0.5
	figure.global_transform = _pose_from.interpolate_with(_pose_to, body_u)
	_set_lean(1.0 - body_u, 1.0 - head_u)
	if u >= 1.0:
		_remove()


## The bends of its pose, each this much of what it was (1: as posed, leaning out; 0: upright): the back's (`body`) and the neck and head's (`head`).
func _set_lean(body: float, head: float) -> void:
	var skeleton: Skeleton3D = figure.skeleton
	for bend: Array in _bends:
		var amount: float = head if bool(bend[4]) else body
		skeleton.set_bone_pose_rotation(int(bend[0]), Quaternion(bend[1] as Vector3, float(bend[2]) * amount) * (bend[3] as Quaternion))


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


## Whether the flashlight's beam is on the part of it that shows past the trunk (only then can it be told from the dark).
func is_lit() -> bool:
	var player: Node = get_tree().get_first_node_in_group(&"player")
	var light: SpotLight3D = player.get("flashlight_controller") as SpotLight3D if player != null else null
	if light == null or not light.is_visible_in_tree() or light.light_energy <= 0.0:
		return false

	var to: Vector3 = shown_point - light.global_position
	if to.length() > light.spot_range:
		return false

	return rad_to_deg((-light.global_basis.z).angle_to(to)) <= light.spot_angle + lit_margin_degrees


func _turn_rate(camera: Camera3D, delta: float) -> float:
	if camera == null or delta <= 0.0:
		return 0.0

	var forward: Vector3 = -camera.global_basis.z
	var rate: float = 0.0 if _last_forward == Vector3.ZERO else rad_to_deg(_last_forward.angle_to(forward)) / delta
	_last_forward = forward
	return rate


# ============================================================
# THE FIGURE
# ============================================================

## Made hidden when she first sits (it costs a model and a shader: never while anything moves), posed once, never moved.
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
	_trunk_body = _fig_trunk()
	figure = SilhouetteFigure.new()
	figure.name = "Watcher"
	figure.fogged = true
	figure.visible = false
	add_child(figure)
	# The model faces +Z: `looking_at` turns -Z to the point given, so it is given the point behind it.
	var facing: Basis = Basis.looking_at(-to_eyes, Vector3.UP)
	var tipped: Basis = facing * Basis(Vector3.BACK, deg_to_rad(-BODY_TILT * LEAN_SIDE))
	figure.global_transform = Transform3D(tipped, feet + tipped * Vector3(0.0, FEET_UNDER, 0.0))
	_bends.clear()
	_bend(["Spine", "Spine1", "Spine2"], -BACK_BEND * LEAN_SIDE)
	_bend(["Neck", "Head"], -HEAD_BEND * LEAN_SIDE, true)
	# Where it withdraws to: in behind the trunk (`RETREAT_ACROSS` from its middle as she sees it), `retreat_back` farther away than its feet were, upright.
	var tree_at: Vector3 = frame * Vector3(FIG_AT.x, 0.0, FIG_AT.y)
	var away: Vector3 = Vector3(tree_at.x - eyes.x, 0.0, tree_at.z - eyes.z).normalized()
	var hidden_feet: Vector3 = tree_at + away * (Vector3(feet.x - tree_at.x, 0.0, feet.z - tree_at.z).dot(away) + retreat_back) + Vector3(-away.z, 0.0, away.x) * RETREAT_ACROSS
	hidden_feet.y = _height(data, hidden_feet)
	_pose_from = figure.global_transform
	_pose_to = Transform3D(facing, hidden_feet + facing * Vector3(0.0, FEET_UNDER, 0.0))

	var skeleton: Skeleton3D = figure.skeleton
	view_points = PackedVector3Array()
	for bone_name: String in VIEW_BONES:
		var bone: int = skeleton.find_bone(SilhouetteFigure.PREFIX + bone_name)
		if bone >= 0:
			view_points.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin)
	var head: int = skeleton.find_bone(SilhouetteFigure.PREFIX + "Head")
	if head >= 0:
		view_points.append(skeleton.global_transform * skeleton.get_bone_global_pose(head).origin + Vector3.UP * HEAD_TOP)
	# What shows past the trunk: between the head and the shoulder on the side it leans to (seen from her, the model's own left: it faces her).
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


## Bends a chain of bones sideways, about the figure's own front-to-back axis, the angle shared between them (positive tips the top toward the figure's -X, which is her left as she looks at it).
## Each bend is kept (`_bends`; `head`: the neck and head's) so that the withdrawal can take it off.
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


## The fig's trunk collider (the camp's own: `FIG_TRUNK` under the clearing this camp is dressed in), or null.
func _fig_trunk() -> StaticBody3D:
	var camp: Node = props.get_parent() if props != null else null
	return camp.get_node_or_null(FIG_TRUNK) as StaticBody3D if camp != null else null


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

## Counts the time the beam has been held on it without a break (`is_illuminated`; any frame without it starts the clock again); at `recognize_seconds` it has been seen (saved once): true then.
func _watch_for_seen(delta: float) -> bool:
	if not is_illuminated():
		seen_clock = 0.0
		return false

	seen_clock += delta
	if seen_clock < recognize_seconds:
		return false

	SaveManager.set_state_value(STATE_SECTION, KEY_SEEN, true)
	return true


## Whether the part of it that shows past the trunk is in the middle part of her view (`seen_inset_degrees` inside the frame's edges) and in the flashlight's beam (`is_lit`, the beam's full cone).
func is_looked_at() -> bool:
	return _in_view_middle() and is_lit()


## The beam really on it: the part of it that shows past the trunk in the middle part of her view, within `beam_reach_degrees` of the beam's axis (its well-lit middle) and its reach, and nothing
## solid between that part and the light or her eyes (the fig's trunk collider left out: it stands behind it, its head and shoulder past the edge).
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


## Nothing solid on the straight line from `from` to the part of it that shows (the player's body and the trunk left out; a hit within a hand's breadth of that part is that part's own place).
func _line_clear(from: Vector3) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, shown_point)
	var exclude: Array[RID] = []
	var player: CollisionObject3D = get_tree().get_first_node_in_group(&"player") as CollisionObject3D
	if player != null:
		exclude.append(player.get_rid())
	if _trunk_body != null and is_instance_valid(_trunk_body):
		exclude.append(_trunk_body.get_rid())
	query.exclude = exclude
	var hit: Dictionary = figure.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(shown_point) < 0.3


func _flashlight() -> SpotLight3D:
	var player: Node = get_tree().get_first_node_in_group(&"player")
	return player.get("flashlight_controller") as SpotLight3D if player != null else null


## The part of it that shows past the trunk is in the middle part of her view: `seen_inset_degrees` inside the frame's edges (the frame's real width, from the window).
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
