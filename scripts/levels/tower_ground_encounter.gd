extends Node
class_name TowerGroundEncounter

## "The Barricade": the signal tower's ground floor once Juliana knows Sophia went up the tower (Sophia's photograph read, `puzzles/fig_departure_done`, or the tower's key taken from the J & S lockbox), a short run of physical actions in Juliana's own view. It is a child of `SignalTowerBuilder` ("GroundEncounter") and touches nothing of the cabin's sequence.
##
##   0. The front door is LOCKED (`SignalTowerBuilder.front_door_key`, the brass key from the camp's lockbox): until it is unlocked the handle is the door's own (it rattles; with the key, the key goes in and turns,
##      `DoorController.unlock_only`) and the door stays shut. Only then is the barricade met.
##   1. The front door is barricaded from inside (a barrel dragged against it, a stool wedged behind the barrel). Aiming at the door offers the hand: the first use tries it as anyone would (it gives a few degrees and stops
##      against something heavy, wood scrapes), then "Push": each press is one shove, a distinct one (the door gives a little more, the barrel scrapes along the leaf, the stool goes over), three shoves after the try, the last
##      one yielding and carrying her a half step forward. No timer, no failure, nothing to mash: every press is the next stage, and the stage is saved.
##   2. Inside, the room has been disturbed: the cabinet's doors stand part open (its inside is all relay coils: no one could have hidden in it), a stool is over, a crate has fallen, there are drag marks and a streak through the dust,
##      and under the big old workbench on the right wall (its wall side and foot end are boarded up, a tarpaulin hangs over most of the aisle side, only the head end is open and black: a space nearly 0.8 m high and over a metre and a half deep) there is a dark recess. The eye is offered there.
##   3. The look: she goes to the cot, lowers herself, almost to the floor, slowly (a breath, a hand to the knee, a pause, down onto her knees) and leans in; as her head goes down her flashlight gutters and dies. The gap is black, the existing hint
##      "Press F to turn on the flashlight" appears, and nothing happens until she does it (E, or backing away with S, gives it up with everything as it was).
##   4. The reveal: the beam finds Sophia's torn jacket (`SophiaJacket.build_torn`: the clothesline's jacket, the same cloth, pocket and hem, a sleeve torn off and caught on a nail). When the light actually falls on it the caught sleeve
##      slips off the nail and swings (a little cloth, a tick of metal). She looks at it; says it is Sophia's; and gets up.
##   5. The climax, overhead (3-D sounds from the cabin, muffled by the ceiling): a scream, quick heavy steps and a scuffle, the shutter, the print coming out, nothing. She starts at the scream, looks up, and the view is hers again before
##      the steps are over; "Sophia?!" comes when it is quiet. The sounds have no recordings yet (`TowerGroundAudio`).
##
## State (`puzzles/tower_ground_state`, 0 to 4) and the push stage (`tower_ground_push`, 0 to 4) are saved; see `State`. It is eligible only after Photo 2 (or the key) and before the tower's cinematic; once that has played the encounter resolves
## by itself (door free, room as left, nothing replayed). The ramp to the cabin is never gated, but Sophia's camera is only on the cabin's sill once this encounter is over (`_sync_polaroid`,
## `TowerPolaroid.available`): reaching the cabin first finds no camera and no message.

signal state_changed(state: int)
signal door_pushed(stage: int)
signal jacket_revealed
signal climax_finished
## What the sequence is doing, for the sound and the tests (`&"scream"`, `&"steps"`, `&"shutter"`, `&"eject"`, ...).
signal audio_event(event: StringName)

enum State {
	## Not eligible (the loop has not happened, or the tower has been played): the tower is as it always was.
	DORMANT,
	## The door is barricaded.
	BARRICADED,
	## The door has been forced; the room is open; the gap under the desk waits.
	OPENED,
	## The jacket has been seen (the climax plays now).
	SEEN,
	## All of it is over (or was never played and the tower moved on).
	DONE,
}

enum Phase { NONE, WALK, PUSH, LOOK_WALK, LOOK_DOWN, WAIT_F, REVEAL, LEAN, RETREAT, RISE, STARTLE, SETTLE }

## The three stages of the barricaded door (see `_plan_push`).
enum Push { TRY, GAP, FORCE }

const STATE_SECTION: StringName = &"puzzles"
const KEY_STATE: StringName = &"tower_ground_state"
const KEY_PUSH: StringName = &"tower_ground_push"
const KEY_LOOP_DONE: StringName = &"fig_loop_done"
const KEY_TOWER_DONE: StringName = &"fig_tower_cinematic_done"
## Sophia's photograph has been read (she went up the tower), and the tower's key has been taken from the J & S lockbox: either one starts the encounter (the North Trail's story).
const KEY_DEPARTURE_DONE: StringName = &"fig_departure_done"
const KEY_ITEM_ID: StringName = &"brass_signal_key"

const PROMPT_TRY: String = "PROMPT_OPEN"
const PROMPT_PUSH: String = "PROMPT_TOWER_PUSH_DOOR"
const PROMPT_LOOK: String = "PROMPT_TOWER_LOOK_UNDER"
const LINE_JACKET: String = "CAPTION_JULIANA_TOWER_JACKET"
const LINE_SOPHIA: String = "CAPTION_JULIANA_TOWER_SOPHIA"

# -- The door and what is against it (tower-local metres, x and z) --
const HINGE: Vector2 = Vector2(-1.355, 2.125)
## The door's angle (degrees from shut) after each stage: untouched, tried, shoved once, twice, forced.
const ANGLES: Array[float] = [0.0, 5.0, 12.5, 24.0, 78.0]
const BARREL_RADIUS: float = 0.26
## How far along the leaf from the hinge the barrel rides, and its place when the door is wide open (against the left wall).
const RIDE: float = 0.63
const BARREL_FINAL: Vector2 = Vector2(-1.68, 1.62)
## The stool wedged behind the barrel, where the barrel's ride first meets it (at about 24 degrees), and where it lies after it has gone over (seat toward the back of the room).
const STOOL_WEDGE: Vector2 = Vector2(-1.02, 1.17)
const STOOL_FALLEN: Vector2 = Vector2(-0.95, 0.95)
const STOOL_FIRST_ANGLE: float = 24.0
## Where she stands to push (outside, in front of the door), tower-local x and z.
const PUSH_SPOT: Vector2 = Vector2(-0.955, 3.0)
## Between the key's bolt and the hand on the handle (the first stage is one press: key, handle, the cautious push).
const KEY_TO_TRY_PAUSE: float = 0.25
## She pushes from where she stands if she is this near the door (metres, flat, to its middle) and in front of it (`_in_front_of_door`); farther, she steps up first.
const AT_HANDLE_REACH: float = 1.3
## How far (degrees of the view's yaw, the movement controller's sign) her head turns toward the gap after the second shove, while she still leans.
const GAP_TURN: float = 5.0
## After the second shove her eyes settle on the slit by the leaf's free edge: this far (metres) beyond the edge, at the handle's height, over `GLIMPSE_SETTLE_SECONDS`.
const GLIMPSE_TOWARD_GAP: float = 0.03
const GLIMPSE_SETTLE_SECONDS: float = 1.5
## The hand's box on the handle once the door has been tried (centred on the handle, so the icon stays on it): wide enough that a view resting on the gap beside the handle still offers the next push.
const DOOR_AREA_TRIED: Vector3 = Vector3(0.5, 0.45, 0.4)

# -- The workbench (all in the look frame: a node on the bench's head half, turned so that -Z points across the bench from the aisle; +X runs along the bench toward its foot; the bench is 1.86 m long, 0.86 m deep, its top 0.93 m high) --
const GAP_FOCUS: Vector3 = Vector3(0.72, 0.08, 0.0)
const STAND_AT: Vector3 = Vector3(-0.8, 0.0, 0.62)
## Where her gaze goes on the way down (`_plan_look_down`), in the look's frame: the bench's aisle edge halfway along (as she stands, unsure), the dark under its apron there, a point deeper under it.
const GAZE_COT: Vector3 = Vector3(0.45, 0.93, 0.43)
const GAZE_EDGE: Vector3 = Vector3(0.35, 0.5, 0.43)
const GAZE_UNDER: Vector3 = Vector3(0.6, 0.25, 0.2)
## When her light starts to gutter on the way down (seconds into the look; it is out 0.9 s later).
const LIGHT_GUTTER_AT: float = 5.0
## How the jacket lies: turned so that its collar points away from her low eye (the hem toward her), a little off square.
const JACKET_YAW_OFF: float = 9.0
## Where the light is held when her eye is all the way down (the view's frame: right, up, back): by her cheek, a little ahead.
const LOW_HAND: Vector3 = Vector3(0.11, -0.06, -0.14)
const EYE_HEIGHT_UNDER: float = 0.22
const LEAN_FORWARD: float = 0.35
## The look frame: its origin on the cot's head half (the open window under the cot), in the cot's frame.
const FRAME_AT: Vector3 = Vector3(0.0, 0.0, -0.45)
## Far back in the gap, against the wall: from standing no sight line passes the drawer to it (the beam finds nothing but the dark), from down on the floor it is in plain view. Crumpled, it is smaller than the jacket on the line.
const JACKET_AT: Vector3 = Vector3(0.72, 0.0, -0.02)
const JACKET_SCALE: float = 1.0
## The faint fill under the cot while she is down at the floor with her light out: soft room-light coming in low through the open head end (just under the frame there), only strong enough to tell the cot's lower edge, the floor, the depth and a vague dark mass from the dark. (Frame
## coordinates of the look frame; the energy is the full amount, ramped in as she goes down and out again when the flashlight comes on.)
const FILL_AT: Vector3 = Vector3(0.25, 0.3, 0.0)
## How the fill falls off (an omni light's attenuation: lower is flatter, so the whole of the recess gets the same faint light, to its far end).
const FILL_ATTENUATION: float = 0.7
const FILL_ENERGY: float = 0.8
const FILL_RANGE: float = 2.6
## How much of `FILL_ENERGY` the fill has when she is down and has not asked for her light, and the share it rises to with the light.
const FILL_BEFORE_F: float = 0.5
const FILL_ON_F: float = 0.55
const FILL_COLOR: Color = Color(0.5, 0.58, 0.8)
## The jacket is on a render layer of its own that the fill does not light: until the flashlight finds it, it is only a dark, irregular mass against the lit floor and wall (nothing of its colour, its pocket or its sleeve can be read).
const JACKET_LAYER: int = 1 << 9
## The cabin's middle, where the sounds come from (tower-local).
const CABIN_AT: Vector3 = Vector3(0.0, 3.5, -0.4)
## The upstairs event's clock (seconds from the first footfall): the scream a second into the running; her voice the moment the scream (2.12 s of the recording) is over; the Polaroid a second after that (the shutter's sound lasts 2.4 s, and is
## the last there is); the end 2.6 s after it begins. After the line she has been told so (`LINE_JACKET`, on screen for `LINE_JACKET_SECONDS`) she leans in (`LEAN_REACH` metres farther) and the event begins `LEAN_EVENT_AT` seconds into the lean.
const CLIMAX_SCREAM_AT: float = 1.0
const CLIMAX_LINE_AT: float = 3.2
const CLIMAX_SHUTTER_AT: float = 4.3
const CLIMAX_END_AT: float = 6.9
const LINE_JACKET_SECONDS: float = 2.7
const LEAN_REACH: float = 0.32
const LEAN_EVENT_AT: float = 1.5
## After the disturbance, a presence round Sophia's Polaroid (`PolaroidPresence`: a hum at the camera, upstairs): it begins this long after the last beat (`CLIMAX_END_AT`, which is after the shutter's
## last sound: the shutter is heard from 4.3 to 6.7 s), so that there is a breath of silence first; on a game loaded with this encounter over and the cabin not yet played, it is there from the start.
const PRESENCE_AFTER_END: float = 1.0
## Where the running starts and ends in the cabin (offsets from its middle; the cabin is 4 m across): about two metres, along the way from the east window toward the stair side.
const STEPS_FROM: Vector3 = Vector3(1.0, -0.4, -0.9)
const STEPS_TO: Vector3 = Vector3(-0.6, -0.4, 0.7)

## Tests that play the cabin's cinematic on its own (the camera, the throw) turn this off: the camera is then on its sill whatever this encounter's state.
static var gates_the_camera: bool = true

var tower: SignalTowerBuilder = null
var props: SignalTowerProps = null
var lower_door: DoorController = null
var state: int = State.DORMANT
var push_stage: int = 0
var phase: int = Phase.NONE
var busy: bool = false
## What the interactions are doing for the tests.
var door_interactable: CampInteractable = null
var _knob_layers: Dictionary = {}
var _fill: OmniLight3D = null
var _fill_level: float = 0.0
var _fill_tween: Tween = null
var look_interactable: CampInteractable = null
var jacket: Node3D = null
var hooked_sleeve: Node3D = null
## The presence round the Polaroid upstairs (one at most; once it has ended it is not begun again in this play).
var presence: PolaroidPresence = null
var _presence_spent: bool = false
## The flashlight's strength she is giving the beam now (what `_flash_set` last set), and the hint is shown.
var flash_level: float = 1.0
var hint_shown: bool = false
var reveal_fired: bool = false
var climax_started: bool = false
var _cl_t: float = 0.0
var _cl_next: int = 0
var _cl_events: Array = []
var _cl_running: bool = false
var _cl_mover: Node3D = null

var _player: Node3D = null
var _movement: Object = null
var _was_view_locked: bool = false
var _frame_forward: Vector3 = Vector3.FORWARD
var _frame_right: Vector3 = Vector3.RIGHT
var _clock: float = 0.0
var _poll: float = 0.0
var _eye_curve: GestureCurve = null
var _view_curve: GestureCurve = null
var _door_curve: GestureCurve = null
var _cues: Array = []
var _total: float = 0.0
var _view_base: Vector3 = Vector3.ZERO
var _plan_kind: int = 0
var _knob_curve: GestureCurve = null
var _knob_turned: bool = false
var _push_scale: float = 1.0
var _drop: float = 1.0
var _look_target: Vector3 = Vector3.ZERO
var _knobs: Dictionary = {}
var _rest: Dictionary = {}
var _disturbed: bool = false
var _flash_active: bool = false
var _flash_was_on: bool = false
var _flash_prev_scripted: bool = false
var _f_override: bool = false
var _hold_flag_taken: bool = false
var _flag_pending: bool = false
var _hold_prev_scripted: bool = false
var _hold_prev_locked: bool = false
var _back_override: bool = false
var _reveal_clock: float = 0.0
var _lit_at: float = -1.0
var _slip_at: float = -1.0
var _hint_label: Label = null
var _token: int = 0
var _hook_rest_y: float = 0.0
var _hand_moved: bool = false


func _ready() -> void:
	if Engine.is_editor_hint():
		return

	tower = get_parent() as SignalTowerBuilder
	if tower == null:
		return

	props = tower.props
	lower_door = tower.lower_door
	if props == null or lower_door == null:
		return

	state = clampi(int(SaveManager.get_state_value(STATE_SECTION, KEY_STATE, State.DORMANT)), 0, State.DONE)
	push_stage = clampi(int(SaveManager.get_state_value(STATE_SECTION, KEY_PUSH, 0)), 0, ANGLES.size() - 1)
	# A game saved while the jacket was being seen does not play the climax again.
	if state == State.SEEN:
		_set_state(State.DONE)

	# The camera on the cabin's sill is there or not from the first frame.
	_sync_polaroid()
	# Built a frame late: the cabinet's doors and the desk's drawer have restored their own saved states by then.
	_start.call_deferred()


func _exit_tree() -> void:
	_token += 1
	_cl_running = false
	_release_all()


func _start() -> void:
	if not is_inside_tree():
		return

	_sync_polaroid()
	if state != State.DORMANT:
		_arrange()
		_build_interactables()
	# Loaded with the disturbance over and the cabin not yet played: the presence is already there.
	if state == State.DONE and not climax_started:
		_begin_presence(0.0)


# ============================================================
# STATE
# ============================================================

func _set_state(value: int) -> void:
	if state == value:
		return

	state = value
	SaveManager.set_state_value(STATE_SECTION, KEY_STATE, state)
	_sync_polaroid()
	state_changed.emit(state)


## Sophia's Polaroid stands on the cabin's sill only once this encounter is over (its shutter is what she hears from down here), or once the tower has been played: before that the cabin has no camera in it (`TowerPolaroid.available`), and nothing says so. It is put there while she is on the ground floor, under the cabin's floor: nobody sees it appear.
func _sync_polaroid() -> void:
	var polaroid: TowerPolaroid = props.polaroid if props != null else null
	if polaroid == null or not is_instance_valid(polaroid):
		return

	var on: bool = state == State.DONE or _tower_done() or not gates_the_camera
	if polaroid.available != on:
		polaroid.set_available(on)


func _set_push(value: int) -> void:
	push_stage = clampi(value, 0, ANGLES.size() - 1)
	SaveManager.set_state_value(STATE_SECTION, KEY_PUSH, push_stage)


## The encounter may begin: Juliana knows Sophia went up the tower (her photograph has been read) or has the tower's key (or, in an older game, the forest loop has happened), and the tower has not been played.
func is_eligible() -> bool:
	if _tower_done():
		return false

	return (
		bool(SaveManager.get_state_value(STATE_SECTION, KEY_DEPARTURE_DONE, false))
		or bool(SaveManager.get_state_value(&"collectibles", KEY_ITEM_ID, false))
		or bool(SaveManager.get_state_value(STATE_SECTION, KEY_LOOP_DONE, false))
	)


func _tower_done() -> bool:
	return bool(SaveManager.get_state_value(STATE_SECTION, KEY_TOWER_DONE, false))


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or tower == null:
		return

	_poll += delta
	if _poll >= 0.5:
		_poll = 0.0
		_watch_state()

	_tick(delta)
	_tick_climax(delta)


func _watch_state() -> void:
	_sync_polaroid()
	match state:
		State.DORMANT:
			# It is armed while nobody is near, or while the door is shut and locked (nothing inside can be seen then): nothing is ever seen to change.
			if is_eligible() and (_player_far() or (lower_door.is_locked and not lower_door.is_open and lower_door.ajar_degrees <= 0.0)):
				arm()
		State.BARRICADED, State.OPENED, State.SEEN:
			if _tower_done() and not busy and not climax_started:
				resolve_silently()


func _player_far() -> bool:
	var player: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	return player == null or player.global_position.distance_to(tower.global_position) > 14.0


## Barricades the door and disturbs the room (the encounter's start; idempotent).
func arm() -> void:
	if state != State.DORMANT:
		return

	# A door left open from an earlier visit is shut first (nobody is near).
	if lower_door.is_open or lower_door.ajar_degrees > 0.0:
		lower_door.close_instantly()
	_set_push(0)
	_set_state(State.BARRICADED)
	_arrange()
	_build_interactables()


## The tower has been played while the encounter was unfinished: the door is free, the room is as it was left, and nothing is ever played.
func resolve_silently() -> void:
	if state == State.DORMANT or state == State.DONE:
		return

	_set_push(ANGLES.size() - 1)
	_pose(ANGLES[ANGLES.size() - 1])
	_open_door_final()
	_set_state(State.DONE)
	_update_interactables()


# ============================================================
# THE ROOM
# ============================================================

## Puts the room as the state says (idempotent).
func _arrange() -> void:
	_collect()
	# The generated stand-ins of the door, the cot and the climax are made now, off the main thread, so that their first play never stalls a frame.
	TowerGroundAudio.warm_async([&"door_stop", &"furniture_fall", &"cloth", &"nail_tick", &"shutter", &"eject"])
	TowerGroundAudio.warm_files([TowerGroundAudio.PUSH_PATH, TowerGroundAudio.SCREAM_PATH, TowerGroundAudio.STEPS_PATH])
	_disturb_room()
	_clear_cot()
	_place_jacket()
	var angle: float = ANGLES[push_stage] if state == State.BARRICADED else ANGLES[ANGLES.size() - 1]
	_pose(angle)
	if state == State.BARRICADED:
		lower_door.ajar_degrees = angle
		_set_knobs(false)
	else:
		lower_door.ajar_degrees = 0.0
		_set_knobs(true)


func _node3d(path: String) -> Node3D:
	return props.get_node_or_null(path) as Node3D


## What the pieces were (their places in the room), kept before anything is moved.
func _collect() -> void:
	if not _rest.is_empty():
		return

	var room: Node = props.get_node_or_null("RelayRoom")
	if room == null:
		return

	var parts: Array[Node3D] = []
	for node: Node in room.find_children("Barrel*", "Node3D", false, false):
		parts.append(node as Node3D)

	_rest[&"barrel"] = parts
	var rest_positions: Array[Vector3] = []
	for part: Node3D in parts:
		rest_positions.append(part.position)
	_rest[&"barrel_rest"] = rest_positions
	for stool_name: String in ["StoolA", "StoolB"]:
		var stool: Node3D = _node3d("HeadQuarters/" + stool_name)
		if stool != null:
			_rest[StringName(stool_name)] = stool.transform


## The relay room after someone frightened has been through it: the cabinet part open, a stool over, a crate fallen, the floor scuffed.
func _disturb_room() -> void:
	if _disturbed:
		return

	_disturbed = true
	# The cabinet, its two doors a different way open (a hand, then another try): its inside is full of coils, no place for a person.
	var cabinet: WoodCabinet = props.get_node_or_null("RelayRoom/RelayCabinet") as WoodCabinet
	if cabinet != null:
		if cabinet.left_door != null and not cabinet.left_door.is_open:
			cabinet.left_door.force_open(0.0, 34.0)
		if cabinet.right_door != null and not cabinet.right_door.is_open:
			cabinet.right_door.force_open(0.0, 71.0)

	# The second stool lies on its side by the desk; the small crate that stood on the large one has fallen to the floor.
	var stool_b: Node3D = _node3d("HeadQuarters/StoolB")
	if stool_b != null:
		stool_b.position = Vector3(-1.4, 0.18, -0.15)
		stool_b.rotation_degrees = Vector3(0.0, 40.0, 90.0)
	var small: Node3D = _node3d("RelayRoom/CrateSmall")
	if small != null:
		small.position = Vector3(-0.55, SignalTowerBuilder.FLOOR_TOP, 0.1)
		small.rotation_degrees = Vector3(0.0, 31.0, 0.0)

	# The drawer is shut (a drawer left open would be in the gap).
	var drawer: DeskDrawer = props.desk_drawer
	if drawer != null and drawer.is_open:
		drawer.set_open_now(false)

	# The floor: a pair of drag marks from the barrel's old place to the door and a long streak through the dust where something was dragged from the cabinet's side toward the desk.
	var marks: Node3D = Node3D.new()
	marks.name = "DragMarks"
	props.get_node("RelayRoom").add_child(marks)
	var dark: StandardMaterial3D = HouseProps.material(Color(0.09, 0.07, 0.05), 1.0)
	# Only where the barrel stood: one short, dark scuff toward the door (no long strips: they read as boards lying on the furniture).
	_streak(marks, "BarrelDrag", Vector2(-1.62, 0.3), Vector2(-1.5, 0.75), 0.07, dark)


func _streak(parent: Node3D, node_name: String, from: Vector2, to: Vector2, width: float, material: StandardMaterial3D) -> void:
	var length: float = from.distance_to(to)
	var yaw: float = atan2(-(to.y - from.y), to.x - from.x)
	var box: MeshInstance3D = HouseProps.add_box(parent, node_name, Vector3(length, 0.0016, width), Vector3((from.x + to.x) * 0.5, SignalTowerBuilder.FLOOR_TOP + 0.0014, (from.y + to.y) * 0.5), material)
	box.rotation.y = yaw


## Sophia's torn jacket, far under the cot (made once, only here and only after the loop took the clothesline's away).
## Nothing lies on the cot: Sophia's folded letter (the ground floor's item on its mattress) is taken off it (the room itself says that someone hid there). Only when the encounter is set up (after the loop); the tower played first keeps it.
func _clear_cot() -> void:
	var letter: Node3D = props.ground_items.get(&"sophia_note") as Node3D
	if letter == null or not is_instance_valid(letter):
		return

	letter.visible = false
	letter.process_mode = Node.PROCESS_MODE_DISABLED
	for body: Node in letter.find_children("*", "CollisionObject3D", true, false):
		(body as CollisionObject3D).collision_layer = 0


func _place_jacket() -> void:
	if jacket != null and is_instance_valid(jacket):
		return

	var desk: Node3D = _desk()
	if desk == null:
		return

	jacket = SophiaJacket.build_torn(desk, "TornJacket")
	jacket.position = JACKET_AT
	# Collar away from where her eye will be (her stand, leant toward the jacket), hem toward her.
	var from_eye: Vector3 = JACKET_AT - STAND_AT
	jacket.rotation_degrees.y = rad_to_deg(atan2(-from_eye.x, -from_eye.z)) + JACKET_YAW_OFF
	jacket.scale = Vector3.ONE * JACKET_SCALE
	for mesh: Node in jacket.find_children("*", "VisualInstance3D", true, false):
		(mesh as VisualInstance3D).layers = JACKET_LAYER
	hooked_sleeve = jacket.get_node_or_null("HookedSleeve") as Node3D
	if hooked_sleeve != null:
		_hook_rest_y = hooked_sleeve.position.y


## The barricade for a door angle (degrees): the door leaf itself is turned by `DoorController.ajar_degrees`; the barrel rides the leaf (a point on it, its side against it), and the stool is met by the barrel at `STOOL_FIRST_ANGLE`, pushed
## ahead of it and going over. At the full angle the barrel stands against the left wall and the stool lies where it fell.
func _pose(angle: float) -> void:
	var barrel: Array = _rest.get(&"barrel", [])
	var rest_positions: Array = _rest.get(&"barrel_rest", [])
	var theta: float = deg_to_rad(angle)
	var leaf: Vector2 = Vector2(cos(theta), -sin(theta))
	var normal: Vector2 = Vector2(-sin(theta), -cos(theta))
	var arc: Vector2 = HINGE + leaf * RIDE + normal * (BARREL_RADIUS + 0.04)
	var settle: float = smoothstep(55.0, ANGLES[ANGLES.size() - 1], angle)
	var centre: Vector2 = arc.lerp(BARREL_FINAL, settle)
	# Untouched, the barricade is as dragged there: the barrel rides from where the leaf first meets it.
	for i: int in barrel.size():
		var part: Node3D = barrel[i] as Node3D
		if part == null or not is_instance_valid(part):
			continue

		var rest: Vector3 = rest_positions[i] as Vector3
		part.position = Vector3(centre.x, rest.y, centre.y)
		part.rotation.y = theta * 0.9

	var stool: Node3D = _node3d("HeadQuarters/StoolA")
	if stool == null:
		return

	if angle <= STOOL_FIRST_ANGLE:
		stool.position = Vector3(STOOL_WEDGE.x, SignalTowerBuilder.FLOOR_TOP, STOOL_WEDGE.y)
		stool.rotation_degrees = Vector3(0.0, 20.0, 0.0)
		return

	var q: float = clampf((angle - STOOL_FIRST_ANGLE) / (ANGLES[ANGLES.size() - 1] - STOOL_FIRST_ANGLE), 0.0, 1.0)
	var slide: Vector2 = STOOL_WEDGE.lerp(STOOL_FALLEN, smoothstep(0.0, 0.7, q))
	var tip: float = smoothstep(0.12, 0.55, q)
	stool.position = Vector3(slide.x, SignalTowerBuilder.FLOOR_TOP + 0.18 * sin(tip * PI * 0.5), slide.y)
	# Over it goes, seat toward the back of the room.
	stool.rotation_degrees = Vector3(-90.0 * tip, 20.0 * (1.0 - tip), 0.0)


func _set_knobs(enabled: bool) -> void:
	if _knobs.is_empty():
		for node: Node in lower_door.find_children("*", "DoorKnobInteractable", true, false):
			var knob: DoorKnobInteractable = node as DoorKnobInteractable
			_knobs[knob] = knob.door_controller
			var area: Area3D = knob.get_node_or_null("InteractArea") as Area3D
			if area != null:
				_knob_layers[area] = area.collision_layer

	for knob: Variant in _knobs:
		if is_instance_valid(knob):
			# With no door it belongs to, a knob offers nothing: the barricade is aimed at instead.
			(knob as DoorKnobInteractable).door_controller = _knobs[knob] as DoorController if enabled else null
	# The handle's own volume is out of the way while the barricade's stands on the same handle (the ray would meet that one first and find nothing offered).
	for area: Variant in _knob_layers:
		if is_instance_valid(area):
			(area as Area3D).collision_layer = int(_knob_layers[area]) if enabled else 0


## The door is forced: open wide (and saved so), by itself from here on like any door; the barricade is as it lies.
func _open_door_final() -> void:
	var angle: float = ANGLES[ANGLES.size() - 1]
	lower_door.ajar_degrees = 0.0
	lower_door.is_locked = false
	if not lower_door.is_open:
		lower_door.force_open(1.0, angle)
	lower_door.hinge.rotation_degrees = lower_door.closed_rotation_degrees + Vector3(0.0, angle * float(lower_door.swing_sign), 0.0)
	_set_knobs(true)


# ============================================================
# WHAT IS AIMED AT
# ============================================================

func _build_interactables() -> void:
	if door_interactable == null:
		# On the door's own handle, like every door's: a child of the leaf at the outer knob's place (it swings with the leaf), a hand's size.
		var leaf: Node3D = lower_door.door_root
		var knob: Node3D = leaf.get_node_or_null("FrontKnobInteractable") as Node3D
		var at: Vector3 = knob.position if knob != null else Vector3(0.31, 0.03, 0.0765)
		door_interactable = _make(leaf, "BarricadedDoor", at, PROMPT_TRY, &"hand", Vector3(0.3, 0.3, 0.3), Vector3.ZERO, _can_push)
		door_interactable.used.connect(_on_door_used)
		_size_door_area.call_deferred()
	var desk: Node3D = _desk()
	if look_interactable == null and desk != null:
		# In front of the cot's head half on the aisle side (in front of the mattress, so that the ray meets it first), as tall as a person looking down at the bed.
		look_interactable = _make(desk, "LookUnder", Vector3(-0.1, 0.0, 0.62), PROMPT_LOOK, &"eye", Vector3(1.0, 1.0, 0.5), Vector3(0.0, 0.5, 0.0), _can_look)
		look_interactable.used.connect(_on_look_used)
	_update_interactables()


func _make(parent: Node3D, node_name: String, local_position: Vector3, prompt: String, icon: StringName, size: Vector3, offset: Vector3, condition: Callable) -> CampInteractable:
	var thing: CampInteractable = CampInteractable.new()
	thing.name = node_name
	thing.prompt_text = prompt
	thing.icon_kind = icon
	thing.area_size = size
	thing.area_offset = offset
	thing.condition = condition
	parent.add_child(thing)
	thing.position = local_position
	return thing


## The hand's box on the handle: a hand's size until the door has been tried, then `DOOR_AREA_TRIED` (still centred on the handle).
func _size_door_area() -> void:
	if door_interactable == null:
		return
	var shape: CollisionShape3D = door_interactable.get_node_or_null("InteractArea/CollisionShape3D") as CollisionShape3D
	if shape != null and shape.shape is BoxShape3D:
		(shape.shape as BoxShape3D).size = DOOR_AREA_TRIED if push_stage >= 1 else Vector3(0.3, 0.3, 0.3)


func _update_interactables() -> void:
	if door_interactable != null:
		if lower_door != null and lower_door.is_locked and state == State.BARRICADED:
			door_interactable.prompt_text = lower_door.locked_prompt_text
		else:
			door_interactable.prompt_text = PROMPT_TRY if push_stage == 0 else PROMPT_PUSH


func _can_push() -> bool:
	if state != State.BARRICADED or busy or lower_door.is_busy():
		return false

	# Still locked: the handle is the door's own (locked, or unlock with the key); the barricade is met once it is unlocked.
	if lower_door.is_locked and door_interactable != null:
		var player: Node = get_tree().get_first_node_in_group(&"player")
		var has_key: bool = player != null and player.has_method("has_inventory_item") and bool(player.call("has_inventory_item", lower_door.required_key_id))
		door_interactable.prompt_text = lower_door.unlock_prompt_text if has_key else lower_door.locked_prompt_text
	else:
		_update_interactables()
	return true


func _can_look() -> bool:
	return state == State.OPENED and not busy and not climax_started


# ============================================================
# HOLDING THE PLAYER (the camp's own way: `CampLife`)
# ============================================================

func _begin(player: Node) -> bool:
	var body: Node3D = player as Node3D
	if body == null or busy:
		return false

	_player = body
	_movement = body.get("movement_controller") as Object
	if _movement == null:
		return false

	busy = true
	_was_view_locked = bool(body.get("view_locked"))
	if body.has_method("set_manual_save_blocked"):
		body.call("set_manual_save_blocked", true)
	return true


func _walk(point: Vector3, look: Vector3, speed_scale: float) -> bool:
	var body: Node3D = _player
	var gap: float = Vector2(point.x - body.global_position.x, point.z - body.global_position.z).length()
	if gap <= 0.1:
		return true

	if not bool(_movement.call("begin_guided_walk", point, look, PlayerMovementController.WALK_SPEED * speed_scale, gap / (0.6 * speed_scale) + 2.5)):
		return false

	var waited: float = 0.0
	while bool(_movement.call("is_guided_walking")) and waited < 12.0 and is_inside_tree():
		await get_tree().process_frame
		waited += get_process_delta_time()
		if not busy:
			_movement.call("cancel_guided_walk")
			return false

	return busy and is_instance_valid(body) and Vector2(point.x - body.global_position.x, point.z - body.global_position.z).length() < 0.5


func _set_frame(target: Vector3) -> void:
	var body: Node3D = _player
	var flat: Vector3 = Vector3(target.x - body.global_position.x, 0.0, target.z - body.global_position.z)
	_frame_forward = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	_frame_right = _frame_forward.cross(Vector3.UP)


func _yaw_toward(target: Vector3) -> float:
	var camera: Camera3D = _movement.get("camera") as Camera3D
	var to: Vector3 = target - camera.global_position
	return rad_to_deg(atan2(to.x, -to.z))


func _pitch_toward(target: Vector3) -> float:
	var camera: Camera3D = _movement.get("camera") as Camera3D
	var to: Vector3 = target - camera.global_position
	return rad_to_deg(atan2(-to.y, Vector2(to.x, to.z).length()))


func _apply(eye: Vector3, yaw: float, pitch: float, roll: float) -> void:
	_hand_for(eye)
	var head: Node3D = _movement.get("head") as Node3D
	var world: Vector3 = _frame_right * eye.x + Vector3.UP * eye.y + _frame_forward * eye.z
	_movement.set("gesture_offset", head.global_basis.inverse() * world)
	_movement.set("look_yaw", yaw)
	_movement.set("look_pitch", pitch)
	_movement.set("gesture_roll_degrees", roll)
	_movement.set("gesture_pitch_degrees", 0.0)


## Her hand with the light: the further down her eye is (of the look's full drop), the nearer the light is held to her face (`LOW_HAND`, in the view's frame): lying at the floor's level a light held at the chest would
## be in the floor and rake the boards in front of her; held by the cheek it shines where she looks. The light follows its hand smoothly; `_release_all` gives the hand back.
func _hand_for(eye: Vector3) -> void:
	if not _flash_active or _player == null:
		return
	var light: Node = _player.get("flashlight_controller") as Node
	if light == null:
		return
	var k: float = smoothstep(0.35, 0.95, clampf(-eye.y / maxf(_drop, 0.4), 0.0, 1.0))
	light.set("original_camera_local_position", (light.get("hand_offset") as Vector3).lerp(LOW_HAND, k))
	_hand_moved = k > 0.0


func _hold_view() -> void:
	_player.call("set_view_locked", true)
	_movement.set("gesture_direct", true)
	# A held view puts the flashlight out; for the pushes it is kept on (and its key kept still) while she is held, and given back as it was.
	if not _flash_active and not _hold_flag_taken:
		var light: Node = _player.get("flashlight_controller") as Node
		_hold_flag_taken = true
		_hold_prev_scripted = bool(_player.get("scripted_flashlight"))
		_hold_prev_locked = bool(light.get("toggle_locked")) if light != null else false
		_player.set("scripted_flashlight", true)
		if light != null:
			light.set("toggle_locked", true)


## Gives everything back (the view, the gestures, the saves): called at the end of every action and from `_exit_tree`.
func _release_all() -> void:
	if _fill_tween != null and _fill_tween.is_valid():
		_fill_tween.kill()
	if _fill != null and is_instance_valid(_fill):
		_fill_set(0.0)
	# A push cut short leaves no sound behind.
	if phase == Phase.PUSH:
		TowerGroundAudio.stop_pushes(get_tree())
	if _knob_turned and lower_door != null and is_instance_valid(lower_door):
		lower_door.set_handle_turn(0.0)
		_knob_turned = false
	if _hold_flag_taken and _player != null and is_instance_valid(_player):
		var held_light: Node = _player.get("flashlight_controller") as Node
		_player.set("scripted_flashlight", _hold_prev_scripted)
		if held_light != null:
			held_light.set("toggle_locked", _hold_prev_locked)
	_hold_flag_taken = false
	if _movement != null and is_instance_valid(_player) and bool(_movement.call("is_guided_walking")):
		_movement.call("cancel_guided_walk")
	if _player != null and is_instance_valid(_player):
		_player.call("set_view_locked", _was_view_locked)
		if _player.has_method("set_manual_save_blocked"):
			_player.call("set_manual_save_blocked", false)
	if _movement != null and is_instance_valid(_movement):
		_movement.set("gesture_direct", false)
		_movement.set("gesture_pitch_degrees", 0.0)
		_movement.set("gesture_offset", Vector3.ZERO)
		_movement.set("gesture_roll_degrees", 0.0)
	if _hand_moved and _player != null and is_instance_valid(_player):
		var hand_light: Node = _player.get("flashlight_controller") as Node
		if hand_light != null:
			hand_light.set("original_camera_local_position", hand_light.get("hand_offset"))
	_hand_moved = false
	_flash_end(false)
	if _flag_pending and _player != null and is_instance_valid(_player):
		_player.set("scripted_flashlight", _flash_prev_scripted)
	_flag_pending = false
	_hide_hint()
	_player = null
	_movement = null
	phase = Phase.NONE
	busy = false


# ============================================================
# THE FLASHLIGHT (taken over for the look under the desk, and always given back)
# ============================================================

func _flash_begin() -> void:
	var light: Node = _player.get("flashlight_controller") as Node if _player != null else null
	if light == null or _flash_active:
		return

	_flash_active = true
	_flash_was_on = bool(light.get("flashlight_on"))
	_flash_prev_scripted = bool(_player.get("scripted_flashlight"))
	_flag_pending = true
	_player.set("scripted_flashlight", true)
	light.call("begin_scripted_light")
	flash_level = 1.0 if _flash_was_on else 0.0
	light.call("set_scripted_light", _flash_was_on, 1.0)


## `level` 0 to 1 of the beam's strength (0: dark). The key does nothing meanwhile (the scripted light is not the key's).
func _flash_set(level: float) -> void:
	if not _flash_active or _player == null:
		return

	var light: Node = _player.get("flashlight_controller") as Node
	if light == null:
		return

	flash_level = clampf(level, 0.0, 1.0)
	light.call("set_scripted_light", flash_level > 0.01, maxf(flash_level, 0.0))


## Gives the light back: `keep_on` leaves it on (she pressed the key: it is on, as if by the key, with its usual start-up), otherwise it is as it was before the look.
func _flash_end(keep_on: bool) -> void:
	if not _flash_active:
		return

	_flash_active = false
	var alive: bool = _player != null and is_instance_valid(_player)
	var light: Node = _player.get("flashlight_controller") as Node if alive else null
	if light != null:
		light.call("end_scripted_light")
	# The key never toggled anything while the light was hers, so an on light is still on (nothing is toggled twice); an off one is turned on only if she pressed the key.
		# (While the view may still be held: the key is only barred for a held view that is not scripted, so the light is switched before the flag is given back.)
		if not _flash_was_on:
			light.call("turn_on" if keep_on else "turn_off")
	# (The scripted flag stays raised while the view is still held, or the light that was just given back would be put out by the hold; `_release_all` gives it back.)


func _show_hint() -> void:
	if hint_shown:
		return

	hint_shown = true
	var shown: bool = false
	for node: Node in get_tree().root.find_children("*", "Node", true, false):
		if node.has_method("show_flashlight_hint"):
			node.call("show_flashlight_hint")
			shown = true
			break

	if not shown:
		_build_hint_label()


func _hide_hint() -> void:
	if not hint_shown:
		return

	hint_shown = false
	for node: Node in get_tree().root.find_children("FlashlightTutorialPrompt", "CanvasItem", true, false):
		(node as CanvasItem).visible = false
	if _hint_label != null and is_instance_valid(_hint_label):
		_hint_label.get_parent().queue_free()
	_hint_label = null


## The same words as the dream intro's hint, in a label of its own, for a scene that has no dream intro controller.
func _build_hint_label() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "TowerFlashlightHint"
	layer.layer = 40
	add_child(layer)
	_hint_label = Label.new()
	_hint_label.theme_type_variation = &"HintLabel"
	_hint_label.text = tr("TUTORIAL_FLASHLIGHT") % InputBindings.get_binding_label(&"flashlight", -1, true)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.anchor_left = 0.0
	_hint_label.anchor_right = 1.0
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.offset_top = -90.0
	_hint_label.offset_bottom = -50.0
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hint_label)


## A press of the flashlight key (a script may confirm it: the tests).
func _f_pressed() -> bool:
	if _f_override:
		_f_override = false
		return true

	return Input.is_action_just_pressed(&"flashlight")


func confirm_flashlight() -> void:
	_f_override = true


func _back_away_pressed() -> bool:
	if _back_override:
		_back_override = false
		return true

	return Input.is_action_just_pressed(&"interact") or Input.is_action_just_pressed(&"down")


## Gives the look up from a script (what E or backing away does in the dark).
func request_back_away() -> void:
	_back_override = true


# ============================================================
# THE DOOR
# ============================================================

func _on_door_used(player: Node) -> void:
	if not _can_push():
		return

	# Locked: with the key, the first stage is one beat: the key goes in and turns (the door's own `unlock_only`: its walk to the handle, the key's flight, the bolt), and in the same press she tries the handle
	# (`Push.TRY`). Without the key the handle rattles (the door's own) and nothing else happens.
	if lower_door.is_locked:
		var has_key: bool = player != null and player.has_method("has_inventory_item") and bool(player.call("has_inventory_item", lower_door.required_key_id))
		lower_door.interact(player)
		if not has_key:
			return

		busy = true
		while is_inside_tree() and lower_door.is_busy():
			await get_tree().process_frame
		busy = false
		if not is_inside_tree() or lower_door.is_locked or state != State.BARRICADED or push_stage != 0:
			return

		# (A breath between the bolt and the hand on the handle.)
		await get_tree().create_timer(KEY_TO_TRY_PAUSE).timeout
		if not is_inside_tree() or busy or state != State.BARRICADED:
			return

	if not _begin(player):
		return

	var kind: int = _next_push()
	phase = Phase.WALK
	var spot: Vector3 = tower.to_global(Vector3(PUSH_SPOT.x, 0.0, PUSH_SPOT.y))
	spot.y = _player.global_position.y
	var door_at: Vector3 = tower.to_global(Vector3(SignalTowerBuilder.DOOR_X, 1.2, 2.125))
	# She stands in front of the door, looking at it (a few steps: her own). Already in front of it and near (straight after the key, or after a shove) she does not step back first: the lean is scaled to where she stands.
	var from_handle: bool = _in_front_of_door()
	var arrived: bool = true if from_handle else await _walk(spot, door_at, 0.6)
	var distance: float = Vector2(door_at.x - _player.global_position.x, door_at.z - _player.global_position.z).length() if _player != null else 99.0
	if not busy or not arrived and distance > 1.6:
		_release_all()
		return

	_set_frame(door_at)
	# Nearer than expected (she was not walked all the way): the lean is shortened so that the view never goes into the leaf.
	_push_scale = clampf((distance - 0.36) / 0.45, 0.0, 1.0)
	_hold_view()
	_plan_push(kind)
	phase = Phase.PUSH
	_clock = 0.0


## In front of the door (outside, within a hand's reach of its width) and within `AT_HANDLE_REACH` of its middle.
func _in_front_of_door() -> bool:
	var at: Vector3 = tower.to_local(_player.global_position)
	var flat: float = Vector2(at.x - SignalTowerBuilder.DOOR_X, at.z - 2.125).length()
	return at.z > 2.125 + 0.3 and absf(at.x - SignalTowerBuilder.DOOR_X) < 0.65 and flat < AT_HANDLE_REACH


## Which of the three stages the next press plays, from the saved push stage (a save from before the stages were three, at 2, plays the glimpse from where it stands).
func _next_push() -> int:
	if push_stage <= 0:
		return Push.TRY
	if push_stage < 3:
		return Push.GAP
	return Push.FORCE


## The stage `kind` (`Push`): the body's eye, the head's angles, the leaf's angle, the handle and the sounds, all by key lists on one clock (the leaf's angle is what the barricade is posed from). The storyboard:
##   TRY (the first press, after the key): she turns the handle (the latch clicks as it bottoms out) and the leaf frees itself from the frame by a degree, and stops: stuck. A breath, the handle still held. She leans in, cautiously: it
##       yields to about 7.5 degrees, meets the barrel with a dull knock and stops dead; her head is checked back. The barrel's weight settles it back to 5 degrees (silently: the generated scrape that went with it was taken out on request) and she lets the handle go.
##   GAP (the second): she gathers herself and pushes harder; the leaf strains a few degrees against the weight, catches, then gives: the barrel is shoved across the boards (a long scrape) and the leaf opens to 24 degrees, where it jams
##       with a knock. She stays leaning a moment, her head turning a little toward the gap; then her eyes settle on the handle's edge by the gap (`_begin_settle`): a narrow slit of the dark room, and the hand still under them.
##   FORCE (the third): she throws her weight in; it holds, then gives all at once: the leaf goes, the stool goes over as the leaf passes it, the leaf meets the wall; she is carried half a step forward and gets her balance back.
func _plan_push(kind: int) -> void:
	_plan_kind = kind
	_view_base = Vector3(float(_movement.get("look_yaw")), float(_movement.get("look_pitch")), 0.0)
	var k: float = _push_scale
	_knob_curve = null
	match kind:
		Push.TRY:
			_eye_curve = GestureCurve.make([
				[0.0, Vector3.ZERO, 0.0],
				[0.4, Vector3(0.0, -0.005, 0.025 * k)],
				[0.7, Vector3(0.0, -0.006, 0.03 * k), 0.3],
				[1.05, Vector3(0.0, -0.002, 0.015 * k), 0.0],
				[1.6, Vector3(0.0, -0.02, 0.1 * k), 0.4],
				[1.72, Vector3(0.0, -0.012, 0.072 * k), 0.3],
				[2.4, Vector3(0.0, -0.004, 0.03 * k)],
				[3.0, Vector3.ZERO, 0.0],
			])
			_view_curve = GestureCurve.make([
				[0.0, Vector3.ZERO, 0.0],
				[0.4, Vector3(0.0, 0.6, 0.0)],
				[0.7, Vector3(0.0, 0.8, 0.0), 0.3],
				[1.05, Vector3(0.0, 0.4, 0.0), 0.0],
				[1.6, Vector3(0.0, 1.2, 0.3), 0.4],
				[1.72, Vector3(0.3, -0.6, -0.4), 0.4],
				[2.3, Vector3(0.1, 0.2, 0.0)],
				[3.0, Vector3.ZERO, 0.0],
			])
			_door_curve = GestureCurve.scalar([[0.0, ANGLES[0], 0.0], [0.5, ANGLES[0], 0.0], [0.7, 1.0, 0.3], [1.05, 1.0, 0.0], [1.6, 7.4], [1.67, 7.9, 0.0], [1.82, 7.5], [2.4, ANGLES[1], 0.0], [3.0, ANGLES[1], 0.0]])
			_knob_curve = GestureCurve.scalar([[0.0, 0.0, 0.0], [0.15, 0.0, 0.0], [0.5, 1.0, 0.0], [2.1, 1.0, 0.0], [2.35, 0.0, 0.0], [3.0, 0.0, 0.0]])
			# The handle (its own recording: the latch clicks 0.35 s in, as the handle bottoms out); the first of the pushing recording's two pushes, low (its strain lands on the lean); the knock on the barrel; the handle let go.
			# (Nothing for the leaf settling back against the barrel: the generated wood scrape that was there is gone, as the second push's is.)
			_cues = [[0.1, &"handle", 0.0, false], [1.0, &"push_a", -7.0, false], [1.63, &"door_stop", -20.0, false], [2.14, &"handle_back", 0.0, false]]
			_total = 3.0
		Push.GAP:
			var from: float = ANGLES[clampi(push_stage, 1, 2)]
			_eye_curve = GestureCurve.make([
				[0.0, Vector3.ZERO, 0.0],
				[0.3, Vector3(0.0, -0.02, -0.04 * k), 0.5],
				[0.85, Vector3(0.0, -0.05, 0.11 * k)],
				[0.95, Vector3(0.0, -0.05, 0.12 * k), 0.3],
				[1.4, Vector3(0.03, -0.06, 0.2 * k)],
				[1.5, Vector3(0.035, -0.055, 0.19 * k), 0.3],
				[2.3, Vector3(0.06, -0.05, 0.14 * k), 0.0],
			])
			_view_curve = GestureCurve.make([
				[0.0, Vector3.ZERO, 0.0],
				[0.3, Vector3(0.0, 0.6, 0.2)],
				[0.85, Vector3(0.0, 2.2, 0.7)],
				[0.95, Vector3(0.0, 2.4, 0.8), 0.3],
				[1.4, Vector3(GAP_TURN * 0.4, 3.0, 0.4)],
				[1.5, Vector3(GAP_TURN * 0.5, 2.2, -0.3), 0.4],
				[2.3, Vector3(GAP_TURN, 1.2, 0.0), 0.0],
			])
			_door_curve = GestureCurve.scalar([[0.0, from, 0.0], [0.3, from, 0.0], [0.8, from + 3.0], [0.95, from + 3.4, 0.3], [1.4, ANGLES[3] - 1.0], [1.48, ANGLES[3] + 0.6, 0.0], [1.8, ANGLES[3], 0.0], [2.3, ANGLES[3], 0.0]])
			# The harder push (the recording's second, whose strain fills 0.45 to 1.2 s); the knock where it jams. (Nothing for the barrel dragged over the boards: that stand-in was taken out on request.)
			_cues = [[0.3, &"push_b", 0.0, false], [1.46, &"door_stop", -14.0, false]]
			_total = 2.3
		_:
			# The last: she throws her weight in; it holds, holds, and gives all at once: the leaf goes, the stool goes over, she is carried forward half a step, her head dips, and she gets her balance back.
			_eye_curve = GestureCurve.make([
				[0.0, Vector3.ZERO, 0.0],
				[0.35, Vector3(0.0, -0.04, -0.06 * k), 0.5],
				[0.9, Vector3(0.0, -0.08, 0.18 * k)],
				[1.2, Vector3(0.02, -0.09, 0.22 * k), 0.0],
				[1.45, Vector3(0.0, -0.1, 0.3 * k)],
				[1.85, Vector3(0.0, -0.16, 0.34 * k), 0.3],
				[2.4, Vector3(0.0, -0.07, 0.12 * k)],
				[3.2, Vector3.ZERO, 0.0],
			])
			_view_curve = GestureCurve.make([
				[0.0, Vector3.ZERO, 0.0],
				[0.35, Vector3(0.0, 0.8, 0.3)],
				[0.9, Vector3(0.0, 3.0, 1.0)],
				[1.2, Vector3(0.0, 3.4, 1.2), 0.0],
				[1.45, Vector3(0.0, 4.5, -0.4)],
				[1.85, Vector3(0.0, 7.5, -1.8), 0.3],
				[2.4, Vector3(0.0, 3.0, 0.6)],
				[3.2, Vector3.ZERO, 0.0],
			])
			_door_curve = GestureCurve.scalar([[0.0, ANGLES[3], 0.0], [0.35, ANGLES[3], 0.0], [0.9, ANGLES[3] + 3.0], [1.2, ANGLES[3] + 5.5, 0.0], [1.45, 36.0], [1.75, 62.0], [2.0, 80.5], [2.2, 77.0, 0.3], [2.6, ANGLES[4], 0.0], [3.2, ANGLES[4], 0.0]])
			# The weight against it, the second push; the first again as it gives; the stool going over as the leaf passes it (about 45 degrees, 1.55 s); the leaf against the wall.
			_cues = [[0.35, &"push_b", 2.0, false], [1.3, &"push_a", 3.0, false], [1.55, &"furniture_fall", 2.0, false], [2.0, &"door_stop", -2.0, false]]
			_total = 3.2


func _tick(delta: float) -> void:
	match phase:
		Phase.PUSH:
			_tick_push(delta)
		Phase.LOOK_DOWN:
			_tick_look_down(delta)
		Phase.WAIT_F:
			_tick_wait_f(delta)
		Phase.REVEAL:
			_tick_reveal(delta)
		Phase.RISE:
			_tick_rise(delta)
		Phase.LEAN:
			_tick_lean(delta)
		Phase.RETREAT:
			_tick_retreat(delta)
		Phase.SETTLE:
			_tick_settle(delta)


func _tick_push(delta: float) -> void:
	_clock += delta
	_apply(_eye_curve.sample(_clock), _view_base.x + _view_curve.sample(_clock).x, _view_base.y + _view_curve.sample(_clock).y, _view_curve.sample(_clock).z)
	var angle: float = _door_curve.sample(_clock).x
	_pose(angle)
	lower_door.ajar_degrees = angle
	if _knob_curve != null:
		var turn: float = _knob_curve.sample(_clock).x
		lower_door.set_handle_turn(turn)
		_knob_turned = turn > 0.001
	var remaining: Array = []
	for cue: Array in _cues:
		if _clock >= float(cue[0]):
			_play_door_cue(StringName(cue[1]), float(cue[2]))
		else:
			remaining.append(cue)
	_cues = remaining
	if _clock < _total:
		return

	_finish_push()


func _play_door_cue(id: StringName, volume_db: float) -> void:
	# The handle: the door's own recordings (the first as it is turned, the second as it springs back), at the handle.
	if id == &"handle" or id == &"handle_back":
		lower_door.play_handle_sound(1.0 if id == &"handle" else 1.12, 0 if id == &"handle" else 1)
		audio_event.emit(id)
		return

	# At the door (its outer face, at the handle's height).
	var at: Vector3 = tower.to_global(Vector3(-0.8, 1.05, 2.2))
	if TowerGroundAudio.PUSH_REGIONS.has(id):
		TowerGroundAudio.play_region(tower, id, at, volume_db)
	else:
		TowerGroundAudio.play_at(tower, id, at, volume_db, randf_range(0.96, 1.04))
	audio_event.emit(id)


func _finish_push() -> void:
	if _knob_turned:
		lower_door.set_handle_turn(0.0)
		_knob_turned = false
	_set_push(1 if _plan_kind == Push.TRY else (3 if _plan_kind == Push.GAP else ANGLES.size() - 1))
	_size_door_area()
	if push_stage >= ANGLES.size() - 1:
		_open_door_final()
		_set_state(State.OPENED)
	else:
		lower_door.ajar_degrees = ANGLES[push_stage]
	_update_interactables()
	door_pushed.emit(push_stage)
	if state == State.BARRICADED and _begin_settle():
		return
	_release_all()


## After a shove that is not the one that opens the door the next one is one press away: her gaze comes to rest on the door's handle (its interaction area, where the leaf now stands), slowly, so that the hand icon is on it and the key is
## good at once. Nothing opens by itself. Returns whether the settling began.
func _begin_settle() -> bool:
	if _player == null or door_interactable == null or not is_instance_valid(door_interactable):
		return false

	var target: Vector2 = _knob_view(GLIMPSE_TOWARD_GAP if _plan_kind == Push.GAP else 0.0)
	_settle_seconds = GLIMPSE_SETTLE_SECONDS if _plan_kind == Push.GAP else SETTLE_SECONDS
	_settle_eye = _eye_curve.sample(_total) if _eye_curve != null else Vector3.ZERO
	var view_end: Vector3 = _view_curve.sample(_total) if _view_curve != null else Vector3.ZERO
	_settle_from = Vector2(float(_movement.get("look_yaw")), float(_movement.get("look_pitch")))
	_settle_roll = view_end.z
	_settle_to = Vector2(_settle_from.x + wrapf(target.x - _settle_from.x, -180.0, 180.0), target.y)
	_settle_clock = 0.0
	# (From where the push left her: her eye's offset and the head's roll go back to nothing along the same ease as the gaze.)
	_apply(_settle_eye, _settle_from.x, _settle_from.y, _settle_roll)
	phase = Phase.SETTLE
	return true


## The yaw and pitch (degrees, the movement controller's conventions) from the eye to the middle of the handle's interaction area.
func _knob_view(toward_gap: float = 0.0) -> Vector2:
	var camera: Camera3D = _movement.get("camera") as Camera3D
	var eye: Vector3 = camera.global_position if camera != null else _player.global_position + Vector3.UP * 1.54
	# (Where the eye will be once the gesture has let go: the settle takes the eye's offset back to nothing.)
	var head: Node3D = _movement.get("head") as Node3D
	if head != null:
		eye -= head.global_basis * (_movement.get("gesture_offset") as Vector3)
	var area_shape: Node3D = door_interactable.get_node_or_null("InteractArea/CollisionShape3D") as Node3D
	var mark: Vector3 = area_shape.global_position if area_shape != null else door_interactable.global_position
	if toward_gap != 0.0:
		# The slit by the leaf's free edge: the edge's outer corner at the handle's height (the way across the leaf, from the hinge, turns with it), `toward_gap` beyond it. The ray there still crosses the hand's box,
		# which stands out in front of the leaf, before it goes into the dark.
		var across: Vector3 = (door_interactable.global_position - lower_door.hinge.global_position)
		across.y = 0.0
		across = across.normalized()
		var edge: Vector3 = lower_door.hinge.global_position + across * lower_door.leaf_width
		mark = Vector3(edge.x, mark.y, edge.z) + across * toward_gap
	var to: Vector3 = mark - eye
	return Vector2(rad_to_deg(atan2(to.x, -to.z)), rad_to_deg(atan2(-to.y, Vector2(to.x, to.z).length())))


var _settle_from: Vector2 = Vector2.ZERO
var _settle_to: Vector2 = Vector2.ZERO
var _settle_clock: float = 0.0
var _settle_seconds: float = 0.9
var _settle_eye: Vector3 = Vector3.ZERO
var _settle_roll: float = 0.0
const SETTLE_SECONDS: float = 0.9


func _tick_settle(delta: float) -> void:
	_settle_clock += delta
	var k: float = smoothstep(0.0, 1.0, clampf(_settle_clock / _settle_seconds, 0.0, 1.0))
	_apply(_settle_eye * (1.0 - k), lerpf(_settle_from.x, _settle_to.x, k), lerpf(_settle_from.y, _settle_to.y, k), _settle_roll * (1.0 - k))
	if _settle_clock >= _settle_seconds + 0.15:
		_release_all()


## What the interaction offers can be used from a script (a test, a debug command): one press of the door.
func press_door(player: Node) -> void:
	_on_door_used(player)


# ============================================================
# LOOKING UNDER THE DESK
# ============================================================

## The fill light under the cot at `level` (0 to 1 of its full strength); made once, off.
func _fill_set(level: float) -> void:
	_fill_level = clampf(level, 0.0, 1.0)
	if _fill == null:
		var frame: Node3D = _desk()
		if frame == null:
			return

		_fill = OmniLight3D.new()
		_fill.name = "UnderFill"
		_fill.omni_range = FILL_RANGE
		_fill.light_color = FILL_COLOR
		_fill.light_specular = 0.0
		_fill.omni_attenuation = FILL_ATTENUATION
		_fill.shadow_enabled = true
		_fill.light_cull_mask = 0xFFFFF & ~JACKET_LAYER
		frame.add_child(_fill)
		_fill.position = FILL_AT
	_fill.light_energy = FILL_ENERGY * _fill_level
	_fill.visible = _fill_level > 0.002


## Fades the fill to `target` over `seconds`.
func _fill_fade(target: float, seconds: float) -> void:
	if _fill_tween != null and _fill_tween.is_valid():
		_fill_tween.kill()
	_fill_tween = create_tween()
	_fill_tween.tween_method(_fill_set, _fill_level, target, seconds)


## The look frame (made once, on the cot).
func _desk() -> Node3D:
	var cot: Node3D = _node3d("HeadQuarters/Workbench")
	if cot == null:
		return null

	var frame: Node3D = cot.get_node_or_null("LookFrame") as Node3D
	if frame == null:
		frame = Node3D.new()
		frame.name = "LookFrame"
		cot.add_child(frame)
		frame.position = FRAME_AT
		frame.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	return frame


func _on_look_used(player: Node) -> void:
	if not _can_look() or not _begin(player):
		return

	var desk: Node3D = _desk()
	if desk == null:
		_release_all()
		return

	phase = Phase.LOOK_WALK
	reveal_fired = false
	_look_target = desk.to_global(GAP_FOCUS)
	var stand: Vector3 = desk.to_global(STAND_AT)
	stand.y = _player.global_position.y
	# By way of the middle of the room: the stool lies in the straight way from the door.
	var route: Array[Vector3] = []
	var from_flat: Vector2 = Vector2(_player.global_position.x, _player.global_position.z)
	var stand_flat: Vector2 = Vector2(stand.x, stand.z)
	if from_flat.distance_to(stand_flat) > 1.6:
		var via: Vector3 = tower.to_global(Vector3(-0.35, 0.0, 0.7))
		via.y = stand.y
		route.append(via)
	route.append(stand)
	var ok: bool = true
	for point: Vector3 in route:
		ok = await _walk(point, _look_target, 0.55)
		if not ok or not busy:
			break

	if not busy:
		return

	if not ok and Vector2(stand.x - _player.global_position.x, stand.z - _player.global_position.z).length() > 1.0:
		_release_all()
		return

	_set_frame(_look_target)
	var camera: Camera3D = _movement.get("camera") as Camera3D
	var floor_y: float = tower.global_position.y + SignalTowerBuilder.FLOOR_TOP
	_drop = maxf(camera.global_position.y - floor_y - EYE_HEIGHT_UNDER, 0.4)
	_flash_begin()
	_hold_view()
	_plan_look_down()
	phase = Phase.LOOK_DOWN
	_clock = 0.0


func _plan_look_down() -> void:
	var d: float = _drop
	var f: float = LEAN_FORWARD
	var desk: Node3D = _desk()
	var camera: Camera3D = _movement.get("camera") as Camera3D
	var eye0: Vector3 = camera.global_position
	var yaw0: float = float(_movement.get("look_yaw"))
	var p0: float = float(_movement.get("look_pitch"))
	_view_base = Vector3(yaw0, p0, 0.0)
	# 8.4 s. Her gaze goes to the dark under the cot early and stays there: at every key it looks from where her eye is at that moment (standing, bending, kneeling, down at the floor) to a point of the look's frame that goes
	# from the cot itself (the edge of the mattress, as she stands unsure) to the dark under its frame and on into the depth (`GAP_FOCUS`, just short of what lies there), so that as she goes down the dark opens up in
	# front of her instead of the floor filling the view (the steepest she looks down is the cot's edge from standing). The body's timing: she stands a moment, unsure (a breath, the weight back); goes down part way
	# (a hand to the knee) and stops again; onto her knees; and lower, slower and slower, her head last, to the floor's level; there she holds, in the dark, before the light. [time, eye offset (right, up, forward),
	# stiffness, what the gaze is on (a point of the look's frame; null: the view she arrived with), pitch drift, yaw drift, roll] (drifts in degrees: a person's gaze is never fixed on a point).
	var keys: Array = [
		[0.0, Vector3.ZERO, 0.0, null, 0.0, 0.0, 0.0],
		[0.9, Vector3(0.010, -0.010, -0.012), 0.4, GAZE_COT, 0.8, -0.6, 0.3],
		[1.7, Vector3(0.012, -0.014, -0.008), 0.0, GAZE_COT.lerp(GAZE_EDGE, 0.5), 0.6, 0.4, 0.3],
		[2.9, Vector3(-0.006, -0.26 * d, 0.05 * f), 0.4, GAZE_EDGE, 0.4, 0.0, 0.6],
		[3.6, Vector3(0.004, -0.34 * d, 0.08 * f), 0.0, GAZE_UNDER, 0.3, -0.3, 0.8],
		[4.2, Vector3(0.006, -0.35 * d, 0.09 * f), 0.0, GAZE_UNDER, 0.1, 0.2, 0.7],
		[5.3, Vector3(-0.004, -0.68 * d, 0.26 * f), 0.4, GAZE_UNDER.lerp(GAP_FOCUS, 0.55), 0.0, 0.0, 1.2],
		[6.3, Vector3(-0.008, -0.93 * d, 0.62 * f), 0.4, GAP_FOCUS, -0.3, -0.4, 1.0],
		[7.1, Vector3(0.002, -1.0 * d, 0.94 * f), 0.4, GAP_FOCUS, -0.6, 0.2, -0.4],
		[7.7, Vector3(0.008, -1.0 * d, 1.0 * f), 0.0, GAP_FOCUS, -0.2, 0.0, -0.8],
		[8.4, Vector3(0.008, -1.0 * d, 1.0 * f), 0.0, GAP_FOCUS, -0.6, 0.2, -0.7],
	]
	var eye_keys: Array = []
	var view_keys: Array = []
	for key: Array in keys:
		var offset: Vector3 = key[1]
		eye_keys.append([key[0], offset, key[2]])
		if key[3] == null:
			view_keys.append([key[0], Vector3.ZERO, key[2]])
			continue
		var eye: Vector3 = eye0 + _frame_right * offset.x + Vector3.UP * offset.y + _frame_forward * offset.z
		var to: Vector3 = desk.to_global(key[3] as Vector3) - eye
		var yaw: float = rad_to_deg(atan2(to.x, -to.z))
		var pitch: float = rad_to_deg(atan2(-to.y, Vector2(to.x, to.z).length()))
		view_keys.append([key[0], Vector3(wrapf(yaw - yaw0, -180.0, 180.0) + float(key[5]), pitch - p0 + float(key[4]), float(key[6])), key[2]])
	_eye_curve = GestureCurve.make(eye_keys)
	_view_curve = GestureCurve.make(view_keys)
	_total = float((keys[keys.size() - 1] as Array)[0])


func _tick_look_down(delta: float) -> void:
	_clock += delta
	var view: Vector3 = _view_curve.sample(_clock)
	_apply(_eye_curve.sample(_clock), _view_base.x + view.x, _view_base.y + view.y, view.z)
	# The room's faint light finds the space under the cot only as her eye comes down to it, and only a little: the cot's underside, the edge of its frame, a faint floor going away, something on it far in that is not yet a thing.
	_fill_set(FILL_BEFORE_F * smoothstep(3.4, 7.4, _clock))
	# Her light gutters as her head goes down (about the time she is on her knees) and goes out before she is all the way down: the last of the way down is in the dark.
	if _clock >= LIGHT_GUTTER_AT and _flash_was_on:
		var u: float = clampf((_clock - LIGHT_GUTTER_AT) / 0.9, 0.0, 1.0)
		var flicker: Array[float] = [1.0, 0.35, 0.9, 0.12, 0.55, 0.0]
		var at: float = u * float(flicker.size() - 1)
		var i: int = mini(int(floor(at)), flicker.size() - 2)
		_flash_set(lerpf(flicker[i], flicker[i + 1], at - float(i)))
	elif _clock >= LIGHT_GUTTER_AT:
		_flash_set(0.0)
	if _clock < _total:
		return

	_flash_set(0.0)
	phase = Phase.WAIT_F
	_clock = 0.0
	_show_hint()


## The hold at the gap, black: the view breathes a little, nothing else. Only the light key goes on from here (or she gives it up).
func _tick_wait_f(delta: float) -> void:
	_clock += delta
	var breath: float = sin(_clock * 1.7) * 0.004
	var view: Vector3 = _view_curve.sample(_total)
	_apply(_eye_curve.sample(_total) + Vector3(0.0, breath, 0.0), _view_base.x + view.x + sin(_clock * 0.6) * 0.15, _view_base.y + view.y + sin(_clock * 0.9) * 0.2, view.z)
	if _clock < 0.35:
		return

	if _f_pressed():
		_begin_reveal()
	elif _back_away_pressed():
		_back_away()


## She gives it up: up again, the light as it was, nothing seen, the eye offered again.
func _back_away() -> void:
	_hide_hint()
	_fill_fade(0.0, 0.8)
	_flash_end(false)
	_plan_rise(false)
	phase = Phase.RISE
	_clock = 0.0
	_climax_after_rise = false


var _climax_after_rise: bool = false


func _begin_reveal() -> void:
	_hide_hint()
	# Her light comes up in a short flutter (over 0.5 s) and the cold fill under the cot rises with it, a little, over 0.9 s: the same space, better seen, and nothing pops (no global exposure or ambient is touched).
	_fill_fade(FILL_ON_F, 0.9)
	jacket_revealed.emit()
	_set_state(State.SEEN)
	phase = Phase.REVEAL
	_reveal_clock = 0.0
	_lit_at = -1.0
	_slip_at = -1.0
	reveal_fired = false


## The beam comes up with a start-up flutter. When it is really on the jacket (the light is on, the beam is on it) she sees it: the jacket does not move. A moment to take it in, then the line; and when the line is over she leans a little farther in (`_plan_lean`: as though she will crawl
## forward for it) and the upstairs event begins.
func _tick_reveal(delta: float) -> void:
	_reveal_clock += delta
	var t: float = _reveal_clock
	var flutter: Array[float] = [0.0, 0.25, 0.0, 0.6, 0.2, 0.9, 1.0]
	var at: float = clampf(t / 0.5, 0.0, 1.0) * float(flutter.size() - 1)
	var i: int = mini(int(floor(at)), flutter.size() - 2)
	_flash_set(lerpf(flutter[i], flutter[i + 1], at - float(i)))
	var view: Vector3 = _view_curve.sample(_total)
	var eye: Vector3 = _eye_curve.sample(_total)
	# A small start as the light finds it (the head draws back a hair, then comes forward again to look), then still.
	if _lit_at >= 0.0:
		var s: float = t - _lit_at
		eye += Vector3(0.0, 0.0, -0.014 * clampf(exp(-s * 2.5), 0.0, 1.0))
		view += Vector3(0.0, -0.6 * clampf(exp(-s * 2.5), 0.0, 1.0), 0.0)
	_apply(eye, _view_base.x + view.x, _view_base.y + view.y, view.z)

	if _lit_at < 0.0 and _jacket_is_lit():
		_lit_at = t
		reveal_fired = true
	# After the light finds it: a moment to see what it is, then the line; and when it has been said, a beat, and she leans in.
	if reveal_fired and t >= _lit_at + 1.1 and not _line_started:
		_line_started = true
		_line_at = t
		CaptionManager.say(LINE_JACKET, LINE_JACKET_SECONDS)
		audio_event.emit(&"jacket_line")
	if _line_started and t >= _line_at + LINE_JACKET_SECONDS + 0.35:
		_line_started = false
		_plan_lean()
		phase = Phase.LEAN
		_clock = 0.0


var _line_started: bool = false
var _line_at: float = 0.0


## The beam is really on the jacket: the light is on (and not still dead), and the view's beam points at the jacket.
func _jacket_is_lit() -> bool:
	if jacket == null or _player == null:
		return false

	var light: Node3D = _player.get("flashlight_controller") as Node3D
	if light == null or not light.visible or flash_level < 0.8:
		return false

	var to: Vector3 = (jacket.global_position - light.global_position).normalized()
	var beam: Vector3 = -light.global_basis.z
	return beam.dot(to) > cos(deg_to_rad(32.0))


## Slowly, a little farther in, a little lower: the head and the shoulders going forward, the weight starting to shift onto the hands, as though she is going to crawl in for it (no pickup: nothing is taken). About two seconds, eased; the
## upstairs event starts in the last part of it (`LEAN_EVENT_AT`).
func _plan_lean() -> void:
	var held: Vector3 = _eye_curve.sample(_total)
	var held_view: Vector3 = _view_curve.sample(_total)
	_lean_eye = held
	_lean_view = held_view
	var lean_to: Vector3 = held + Vector3(0.004, -0.025, LEAN_REACH)
	_eye_curve = GestureCurve.make([
		[0.0, held, 0.0],
		[0.5, held + Vector3(0.0, -0.004, 0.02), 0.5],
		[1.0, held.lerp(lean_to, 0.55), 0.0],
		[1.5, lean_to, 0.0],
		[2.6, lean_to + Vector3(0.0, 0.0, 0.015), 0.0],
	])
	_view_curve = GestureCurve.make([
		[0.0, held_view, 0.0],
		[0.5, held_view + Vector3(0.0, 0.4, 0.1), 0.5],
		[1.0, held_view + Vector3(0.0, 3.2, 0.2), 0.0],
		[1.5, held_view + Vector3(0.0, 5.5, 0.0), 0.0],
		[2.6, held_view + Vector3(0.0, 5.8, 0.0), 0.0],
	])
	_total = 2.6


var _lean_eye: Vector3 = Vector3.ZERO
var _lean_view: Vector3 = Vector3.ZERO


func _tick_lean(delta: float) -> void:
	_clock += delta
	var view: Vector3 = _view_curve.sample(_clock)
	_apply(_eye_curve.sample(_clock), _view_base.x + view.x, _view_base.y + view.y, view.z)
	if _clock >= LEAN_EVENT_AT and not climax_started:
		_start_climax()


func _plan_rise(with_jacket: bool) -> void:
	var d: float = _drop
	var f: float = LEAN_FORWARD
	var base: Vector3 = _eye_curve.sample(_total)
	var view_end: Vector3 = _view_curve.sample(_total)
	var p_end: float = view_end.y
	_eye_curve = GestureCurve.make([
		[0.0, base, 0.0],
		[0.45, Vector3(0.0, -0.97 * d, 0.85 * f), 0.4],
		[1.0, Vector3(0.0, -0.62 * d, 0.45 * f)],
		[1.55, Vector3(0.0, -0.18 * d, 0.1 * f)],
		[1.95, Vector3(0.0, 0.01, 0.0), 0.3],
		[2.25, Vector3.ZERO, 0.0],
	])
	_view_curve = GestureCurve.make([
		[0.0, view_end, 0.0],
		[0.45, Vector3(view_end.x, p_end + 1.0, 0.4), 0.4],
		[1.0, Vector3(view_end.x * 0.5, p_end * 0.6, 0.2)],
		[1.55, Vector3(0.0, 4.0, 0.0)],
		[2.25, Vector3(0.0, 0.0, 0.0), 0.0],
	])
	_total = 2.25


func _tick_rise(delta: float) -> void:
	_clock += delta
	var view: Vector3 = _view_curve.sample(_clock)
	_apply(_eye_curve.sample(_clock), _view_base.x + view.x, _view_base.y + view.y, view.z)
	if _clock < _total:
		return

	if _climax_after_rise:
		_start_climax()
	else:
		_finish_look()


func _finish_look() -> void:
	_release_all()


## `press_look(player)` is what the eye offers, from a script.
func press_look(player: Node) -> void:
	_on_look_used(player)


# ============================================================
# OVERHEAD
# ============================================================

## The upstairs event begins (while she is leaning in). It runs on ONE clock (`_cl_t`, seconds from the first footfall: no chain of timers to drift): the running begins at once, the scream a second into it, her voice the instant the scream is over, the Polaroid a second later, and then
## nothing. She stops at once, freezes for a breath, pulls her head back, crawls out fast and gets up (2.5 s, against the five seconds of the way in), and looks up; the view is hers again then, with the running still on and the scream just ending.
func _start_climax() -> void:
	climax_started = true
	_token += 1
	_flash_end(true)
	_fill_fade(0.0, 2.2)
	phase = Phase.RETREAT
	var d: float = _drop
	var f: float = LEAN_FORWARD
	var here: Vector3 = _eye_curve.sample(_clock)
	var here_view: Vector3 = _view_curve.sample(_clock)
	_clock = 0.0
	_view_base = Vector3(float(_movement.get("look_yaw")) - here_view.x, float(_movement.get("look_pitch")) - here_view.y, 0.0)
	# The withdrawal (2.5 s): 0 to 0.3 she stops dead and holds (the startle); 0.3 to 0.85 the head and the shoulders are pulled back; 0.85 to 1.4 she crawls out, the scream coming in the middle of it (at 1.0); 1.4 to 1.95 she gets her hands under her and rises; 1.95 to 2.5 she is on her feet and her eyes go up.
	_eye_curve = GestureCurve.make([
		[0.0, here, 0.0],
		[0.3, here + Vector3(0.0, 0.005, -0.014), 0.5],
		[0.85, Vector3(0.0, -0.95 * d, 0.6 * f)],
		[1.4, Vector3(0.0, -0.62 * d, 0.3 * f)],
		[1.95, Vector3(0.0, -0.2 * d, 0.09 * f)],
		[2.5, Vector3.ZERO, 0.0],
	])
	_view_curve = GestureCurve.make([
		[0.0, here_view, 0.0],
		[0.3, here_view + Vector3(0.0, -1.2, 0.3), 0.5],
		[0.85, Vector3(here_view.x, here_view.y * 0.8, 1.4)],
		[1.4, Vector3(here_view.x * 0.4, here_view.y * 0.35, 0.9)],
		[1.95, Vector3(0.0, -4.0, 0.2)],
		[2.5, Vector3(0.0, -20.0, 0.0), 0.0],
	])
	_total = 2.5
	_cl_t = 0.0
	_cl_next = 0
	_cl_events = [
		[0.0, &"steps"],
		[CLIMAX_SCREAM_AT, &"scream"],
		[CLIMAX_LINE_AT, &"sophia_line"],
		[CLIMAX_SHUTTER_AT, &"shutter"],
		[CLIMAX_END_AT, &"end"],
	]
	_cl_running = true


func _tick_retreat(delta: float) -> void:
	_clock += delta
	var view: Vector3 = _view_curve.sample(_clock)
	_apply(_eye_curve.sample(_clock), _view_base.x + view.x, _view_base.y + view.y, view.z)
	if _clock >= _total:
		# On her feet and looking up: the view is hers again, the sounds go on.
		_release_all()


## The event's clock: each beat of `_cl_events` fires once, in order, when the clock passes it.
func _tick_climax(delta: float) -> void:
	if not _cl_running:
		return

	_cl_t += delta
	while _cl_next < _cl_events.size() and _cl_t >= float((_cl_events[_cl_next] as Array)[0]):
		var beat: StringName = (_cl_events[_cl_next] as Array)[1]
		_cl_next += 1
		_fire_beat(beat)


func _fire_beat(beat: StringName) -> void:
	match beat:
		&"steps":
			# The state is DONE from here: no reload plays it again.
			_set_state(State.DONE)
			_update_interactables()
			_cl_mover = Node3D.new()
			_cl_mover.name = "UpstairsSound"
			tower.add_child(_cl_mover)
			_cl_mover.global_position = _upstairs(STEPS_FROM)
			# The running crosses the small cabin (about two metres), not a hall: the same point carries the scream, which starts a second into it.
			var run: Tween = _cl_mover.create_tween()
			run.tween_property(_cl_mover, "global_position", _upstairs(STEPS_TO), TowerGroundAudio.region_length(&"steps")).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			TowerGroundAudio.play_region(_cl_mover, &"steps", _cl_mover.global_position, 0.0, 1.0, 0.06, TowerGroundAudio.CEILING_BUS, 3.5, 25.0)
			audio_event.emit(&"steps")
		&"scream":
			if _cl_mover != null and is_instance_valid(_cl_mover):
				TowerGroundAudio.play_region(_cl_mover, &"scream", _cl_mover.global_position, -1.0, 1.0, 0.18, TowerGroundAudio.CEILING_BUS, 3.5, 25.0)
			audio_event.emit(&"scream")
		&"sophia_line":
			CaptionManager.say(LINE_SOPHIA, 1.6)
			audio_event.emit(&"sophia_line")
		&"shutter":
			# Sophia's Polaroid, where it lies upstairs (the camera there is not touched: only its sound is heard): farther and duller than the rest.
			PolaroidShutterSound.play_at(tower, _polaroid_at(), 2.0, TowerGroundAudio.CEILING_FAR_BUS, 3.5, 25.0)
			audio_event.emit(&"shutter")
		&"end":
			_cl_running = false
			climax_started = false
			if _cl_mover != null and is_instance_valid(_cl_mover):
				_cl_mover.queue_free()
			_cl_mover = null
			climax_finished.emit()
			_begin_presence(PRESENCE_AFTER_END)


## The hum at Sophia's camera upstairs (`PolaroidPresence`), once: never before this encounter is over, never once the cabin has been played or its photography has begun.
func _begin_presence(delay: float) -> void:
	if _presence_spent or (presence != null and is_instance_valid(presence)) or _tower_done() or tower == null:
		return
	var sequence: Node = tower.get_node_or_null("CameraSequence")
	if sequence != null and (bool(sequence.get("running")) or bool(sequence.get("cinematic_done"))):
		return
	presence = PolaroidPresence.new()
	presence.name = "PolaroidPresence"
	tower.add_child(presence)
	presence.begin(_polaroid_at(), _upstairs().y, delay, sequence, tower)
	presence.ended.connect(func() -> void:
		_presence_spent = true
		presence = null)


## A point on the cabin's floor (offsets from its middle, in the plane): the sounds are made ON the cabin's floor, three metres over her head, not in the air round her.
func _upstairs(offset: Vector3 = Vector3.ZERO) -> Vector3:
	return tower.to_global(Vector3(CABIN_AT.x + offset.x, SignalTowerBuilder.BASE_HEIGHT + 0.1, CABIN_AT.z + offset.z))


func _cabin(offset: Vector3 = Vector3.ZERO) -> Vector3:
	return tower.to_global(CABIN_AT + offset)


## Where Sophia's Polaroid is upstairs (the camera on the sill), for its shutter.
func _polaroid_at() -> Vector3:
	var camera: Node3D = props.get_node_or_null("Cabin/SophiaCamera") as Node3D
	if camera != null and camera.is_inside_tree():
		return camera.global_position
	return _upstairs(Vector3(-0.3, 0.0, -1.4))
