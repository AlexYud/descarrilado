extends Node
class_name TowerGroundEncounter

## "The Barricade": the signal tower's ground floor once Juliana knows Sophia went up the tower (Sophia's photograph read, `puzzles/fig_departure_done`, or the tower's key taken from the J & S lockbox), a short run of physical actions in Juliana's own view. It is a child of `SignalTowerBuilder` ("GroundEncounter") and touches nothing of the cabin's sequence.
##
##   0. The front door is LOCKED (`SignalTowerBuilder.front_door_key`, the brass key from the camp's lockbox): until it is unlocked the handle is the door's own (it rattles; with the key, the key goes in and turns,
##      `DoorController.unlock_only`) and the door stays shut. Only then is the barricade met.
##   1. The front door is barricaded from inside (a barrel dragged against it, a stool wedged behind the barrel). Aiming at the door offers the hand: the first use tries it as anyone would (it gives a few degrees and stops
##      against something heavy, wood scrapes), then "Push": each press is one shove, a distinct one (the door gives a little more, the barrel scrapes along the leaf, the stool goes over), three shoves after the try, the last
##      one yielding and carrying her a half step forward. No timer, no failure, nothing to mash: every press is the next stage, and the stage is saved.
##   2. Inside, the room has been disturbed: the relay cabinet by the door, the first thing met on the right, stands with its lower doors wide open on nothing (empty: a place someone could have hidden, and nothing there; no scare, nothing to take), a stool is over, a crate has fallen, there are drag marks and a streak through the dust,
##      and farther in, in the back right corner, the staff wardrobe (`SignalTowerProps.wardrobe`: two full-height doors, 2.05 m high, a grown person could stand in it) has its right door ajar (`ENTRY_AJAR`). The first time she comes into
##      the room it shuts by itself (`_tick_entry`): once she is past the doorway and has it in view for a moment (or is near it whatever she looks at), it is pulled to its frame in under half a second, briskly but without a slam, silently, as
##      though someone inside had just pulled it shut (the wardrobe's doors make no sound, here or under the mouse). Nothing else: no turn of her head, no sting, no line; once only (saved, `KEY_WARDROBE_ENTRY`). Its knob carries the hand's mark from the first (while ajar, and as it swings: `WARDROBE_MARK_DISTANCE`); shut, its right door
##      offers the hand ("Open"); nothing else is said. (E while it still stands ajar only shuts it in her face: `_on_wardrobe_used`.)
##   3. E: she steps to her place, left of its middle and about 30 degrees off the right door's front, her hand on its knob, and her eyes settle not on the knob but on the seam between the doors at a grown person's chest
##      height (`LOOK_GRIP`), where a face would be if someone stood behind it. The door is then the mouse's (`Phase.GRIP`): moved to the right it opens, to the left it closes, still it stays (`door_drag_sensitivity`,
##      `_drive_door`), without a sound. Her view is held on it and goes with it: into the dark of the gap at the same height as it opens (`LOOK_DEEP`), her head leaning in and the lens narrowing a
##      little (`_grip_pose`), and back as it closes. Esc lets go (the door stays where it is, saved). After a while with the mouse still, one quiet hint ("Move the mouse to open").
##   4. Sophia's torn jacket, darkened and dirty (`SophiaJacket.build_hung`, its worn colours: this one only), hangs in the wardrobe from the start on a hanger on the rail at the back of the right-hand side, its front to
##      the doors: shoulders at about a short person's height, a sleeve hanging down its side, the dark above the collar. As the door opens the gap shows its right side first, a shoulder and the hanging sleeve, then
##      more of its front, at the height her eyes are already on. Her flashlight searches with her: on the seam at a grown person's upper chest while the door is shut, then into the opening as it widens, on the middle of
##      its mouth (`_beam_target`, from the door's own pose: back out with it as it closes), so that the dark in there is lit a little more with every degree and what stands in it is a shape, its edges caught by the
##      beam (a figure standing in there?). As soon as that shape could be a person (`REVEAL_AT`) the mouse lets go, the door swings on wide by itself from the speed the hand gave it, the beam is hers again, and her
##      view settles on the jacket (no other press): the hanger, the collar on it and the limp sleeve make it clothing. She says it is Sophia's, and leans in toward it.
##   5. The climax, overhead (3-D sounds from the cabin, muffled by the ceiling): a scream, quick heavy steps and a scuffle, the shutter, the print coming out, nothing. She starts at the scream, looks up, and the view is hers again before
##      the steps are over; "Sophia?!" comes when it is quiet. The sounds have no recordings yet (`TowerGroundAudio`).
##
## State (`puzzles/tower_ground_state`, 0 to 4), the push stage (`tower_ground_push`, 0 to 4), the wardrobe's stage (`tower_wardrobe_stage`, `Wardrobe`; the angle it was let go at, `tower_wardrobe_angle`) and whether it
## has shut by itself (`tower_wardrobe_entry_shut`) are saved; see `State`. It is eligible only after Photo 2 (or the key) and before the tower's cinematic; once that has played the encounter resolves
## by itself (door free, room as left, nothing replayed). The ramp to the cabin is never gated, but the cabin's balcony door is locked until the disturbance and swings open with its running steps (`_sync_upper_door`,
## `_open_upper_door`), and Sophia's camera is only on the cabin's sill once this encounter is over (`_sync_polaroid`, `TowerPolaroid.available`).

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
	## The door has been forced; the room is open; the wardrobe waits (shut, or partly open where it was let go: `wardrobe_stage`).
	OPENED,
	## The wardrobe is wide open and the jacket has been seen (the climax plays now).
	SEEN,
	## All of it is over (or was never played and the tower moved on).
	DONE,
}

enum Phase { NONE, WALK, PUSH, SETTLE, WARDROBE_WALK, GRIP_SETTLE, GRIP, LET_GO, REVEAL, LEAN, RETREAT }

## The three stages of the barricaded door (see `_plan_push`).
enum Push { TRY, GAP, FORCE }

## The wardrobe's stages (saved, `KEY_WARDROBE`): shut; let go partly open (at `KEY_WARDROBE_ANGLE`); wide open, the jacket seen; and the disturbance overhead has begun (the encounter is over).
enum Wardrobe { CLOSED, PARTIALLY_OPEN, FULLY_OPEN, DISTURBANCE_COMPLETE }

const STATE_SECTION: StringName = &"puzzles"
const KEY_STATE: StringName = &"tower_ground_state"
const KEY_PUSH: StringName = &"tower_ground_push"
const KEY_WARDROBE: StringName = &"tower_wardrobe_stage"
const KEY_WARDROBE_ANGLE: StringName = &"tower_wardrobe_angle"
## The wardrobe's right door has shut by itself as she came in (`_tick_entry`): it never does so again.
const KEY_WARDROBE_ENTRY: StringName = &"tower_wardrobe_entry_shut"
const KEY_LOOP_DONE: StringName = &"fig_loop_done"
const KEY_TOWER_DONE: StringName = &"fig_tower_cinematic_done"
## Sophia's photograph has been read (she went up the tower), and the tower's key has been taken from the J & S lockbox: either one starts the encounter (the North Trail's story).
const KEY_DEPARTURE_DONE: StringName = &"fig_departure_done"
const KEY_ITEM_ID: StringName = &"brass_signal_key"

const PROMPT_TRY: String = "PROMPT_OPEN"
const PROMPT_PUSH: String = "PROMPT_TOWER_PUSH_DOOR"
## The wardrobe's right door offers the hand with the usual words; the one hint while it is held.
const PROMPT_WARDROBE: String = "PROMPT_OPEN"
const HINT_DRAG: String = "PROMPT_WARDROBE_DRAG"
const LINE_JACKET: String = "CAPTION_JULIANA_TOWER_JACKET"
const LINE_SOPHIA: String = "CAPTION_JULIANA_TOWER_SOPHIA"
## Said once, quietly, when the first push is over and the door has stopped against what is behind it (after the handle's last sound): the door can be pushed again.
const LINE_PUSH_HARDER: String = "CAPTION_JULIANA_PUSH_HARDER"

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

# -- The wardrobe (all in its own frame, `SignalTowerProps.wardrobe`: the origin on the floor at the middle of its foot, +X to the right as one faces its doors, +Z out of its front; the doors' faces at z 0.35). Its right
# door is hinged on the right-hand side and opens with a positive angle: it swings away from where she stands. --
## How far the mouse can open the right door, how far it may be from shut and still count as shut (the latch takes it), how far it goes before the latch lets it go (and the first degrees, against the latch, take this
## much more of the mouse), where it comes to rest once it has been opened to the jacket, and an older game's crack (saved before the door had an angle of its own).
const DOOR_MAX: float = 95.0
const SHUT_BELOW: float = 0.5
const LATCH_AT: float = 2.0
const LATCH_GAIN: float = 0.55
const WARDROBE_OPEN: float = 92.0
const OLD_CRACK: float = 9.0
## The door's angle at which the scene takes over (`_begin_reveal`): as soon as what hangs in there reads as a figure. Up to here the gap has shown the hung jacket from its right side inward (nothing of it at 10
## degrees; a strip of its side and sleeve by 20; about half of what faces her by 30: the tests measure it on its own surface), and the beam has gone in with the opening: a shoulder, an arm down its side, a shape the
## height of a person in the dark. Wider than this, it would be plainly clothes on a hanger before the scene could show it.
const REVEAL_AT: float = 40.0
## The mouse: the door's goal moves no faster than `DRAG_MAX_SPEED` (degrees a second: a jerk of the mouse is not a door flung open), an allowance kept for up to `DRAG_BURST` seconds (so that how the mouse's
## movement falls into frames loses none of it, at any frame rate; a jerk moves it `DRAG_MAX_SPEED * DRAG_BURST` degrees at most); and the door follows its goal at `DRAG_SMOOTHING` (1/s: a little weight, no lag to
## speak of).
const DRAG_MAX_SPEED: float = 95.0
const DRAG_BURST: float = 0.1
const DRAG_SMOOTHING: float = 11.0
## Where she stands (`view_eye_flat`): left of the middle, her view of the right door's middle `VIEW_ANGLE` degrees off its front, from `VIEW_DISTANCE` metres (flat): within reach of its knob.
const VIEW_ANGLE: float = 30.0
const VIEW_DISTANCE: float = 0.9
## How far from her place a walk that stopped short may have left her and the grip still go on (the rest is taken up while she settles, over `BODY_SETTLE` seconds); farther, nothing happens.
const SPOT_SLACK: float = 0.15
const BODY_SETTLE: float = 0.4
## Taking the door (her eyes to it, her hand on the knob), and letting it go (her eye and the lens back to her own), in seconds.
const GRIP_SETTLE: float = 0.7
const LET_GO_SECONDS: float = 0.45
## Her eye while she holds the door (the wardrobe's frame): reaching to the knob (`REACH`), and leaning into the gap as it opens (`LEAN`, all of it between `LEAN_FROM` degrees and the threshold: to the right, toward the
## wardrobe and a little down: she peers round the door's edge); a slow breath. The lens narrows by up to `FOV_PUSH` degrees as the door goes to the threshold.
const REACH: Vector3 = Vector3(0.012, -0.03, -0.04)
const LEAN: Vector3 = Vector3(0.2, -0.03, -0.12)
const LEAN_FROM: float = 14.0
const LEAN_TO: float = REVEAL_AT
const BREATH_DEPTH: float = 0.003
const BREATH_RATE: float = 1.6
const FOV_PUSH: float = 5.0
## The right door's knob (where her reach goes: her body's frame is turned to it), and what her eyes rest on: not the knob but the seam between the doors at a grown person's chest height, where the gap will open
## (the door shut), and the dark behind it at the same height, just over the hung jacket's collar, where a face would be (the door open), between `GAZE_FROM` degrees and the threshold. Her eyes are about 1.5 m up: the
## view is nearly level, a few degrees down.
const KNOB_AT: Vector3 = Vector3(0.057, 1.05, 0.38)
const LOOK_GRIP: Vector3 = Vector3(0.03, 1.42, 0.35)
const LOOK_DEEP: Vector3 = Vector3(0.2, 1.46, -0.1)
const GAZE_FROM: float = 3.0
const GAZE_TO: float = REVEAL_AT
## Her flashlight while she holds the door (when it is on: the torch in her hand searching the dark, not her eyes). The door shut, it is on the seam between the doors at the upper chest of someone standing behind them
## (`BEAM_HEIGHT`, on the plane of the rail where things hang); as it opens, it goes into the opening: through the middle of its mouth, between the centre post's edge and the door's free edge wherever the door is,
## to that height in there, on what her eye sees through it (`_beam_target`, worked out from the door's pose and her eye every frame: it follows the door both ways, and the light reaches further in as the gap
## widens). The beam turns there from wherever it was pointing, closing on it at `BEAM_EASE` a second while the door is hers (close behind the opening as it moves) and `BEAM_SETTLE_EASE` as she takes hold
## (from where her view had it to the seam), never faster than `BEAM_TURN_MAX` degrees a second: a hand, never a jump. Given back to her view as she lets go or the scene takes over.
const BEAM_HEIGHT: float = 1.22
const BEAM_EASE: float = 8.0
const BEAM_SETTLE_EASE: float = 3.5
const BEAM_TURN_MAX: float = 70.0
## The hint: after this long holding the door with the mouse still (seconds), for this long; the mouse has moved it once it has gone this far (pixels).
const HINT_AFTER: float = 2.5
const HINT_SECONDS: float = 6.0
const HINT_MOVED_PIXELS: float = 40.0
## Sophia's jacket (`SophiaJacket.build_hung`, worn): its hanger's hook on the rail (`JACKET_HOOK`) just inside the right-hand side, so that its left third stands behind the centre post and the shut left door (as someone
## would, half hidden) and the gap meets its right shoulder and its hanging sleeve first, with the dark beyond them; its front to the doors, turned `JACKET_YAW` degrees toward her place; the torn-off forearm on the
## floor under it (`TORN_STRIP_AT`, `TORN_STRIP_YAW`, the wardrobe's frame); and the middle of its chest, for her eyes.
const JACKET_HOOK: Vector3 = Vector3(0.15, SignalTowerProps.WARDROBE_RAIL_Y, SignalTowerProps.WARDROBE_RAIL_Z)
const JACKET_YAW: float = -12.0
const JACKET_SCALE: float = 0.95
const TORN_STRIP_AT: Vector3 = Vector3(0.13, SignalTowerProps.WARDROBE_FLOOR, 0.02)
const TORN_STRIP_YAW: float = 35.0
const JACKET_LOOK: Vector3 = Vector3(0.17, 1.17, -0.1)
## The wardrobe's right door as the encounter finds it, before she has been in the room (`_tick_entry`): ajar `ENTRY_AJAR` degrees; it shuts once she is `ENTRY_INSIDE` metres past the doorway (tower-local z, the door's
## line) and has had the door within `ENTRY_VIEW_CONE` degrees of the middle of her view for `ENTRY_DWELL` seconds, or at once when she is within `ENTRY_NEAR` metres of it (flat); it is pulled to over
## `ENTRY_CLOSE_SECONDS`, briskly (a quick pull that eases into the frame: no slam, no bounce), with no sound while it moves (the wardrobe's doors make no sound: the user's choice) and one quiet
## dry bump as it lands in the frame (`ENTRY_BUMP_DB`: `TowerGroundAudio` `wardrobe_bump`, the first hit of the furniture's fall at the barricade). `ENTRY_LOOK`: the right door's middle (the
## wardrobe's frame).
const ENTRY_AJAR: float = 18.0
const ENTRY_INSIDE: float = 0.3
const ENTRY_VIEW_CONE: float = 22.0
const ENTRY_DWELL: float = 0.45
const ENTRY_NEAR: float = 1.5
const ENTRY_CLOSE_SECONDS: float = 0.42
## The bump as the door lands: its level (dB) and the distance (m) it is heard at full (it is at the door, in 3D).
const ENTRY_BUMP_DB: float = -20.0
const ENTRY_BUMP_UNIT: float = 2.5
## How far (metres, from her eyes) the hand's mark on the wardrobe's knob is shown: from a step or two into the room, never from the doorway; the reticle's own rules do the rest (in view, nothing solid between).
const WARDROBE_MARK_DISTANCE: float = 3.0
const ENTRY_LOOK: Vector3 = Vector3(0.3, 1.2, 0.36)
## The reveal: the door swings on from the threshold to `WARDROBE_OPEN` over `REVEAL_SWING` (from the speed her hand gave it, easing to a stop: `_swing_at`), the lens comes back to its own over
## `REVEAL_FOV_SECONDS`, and she leans on into the gap toward it (`REVEAL_STEP`, the wardrobe's frame, over the first second); then the lean toward it, as though to touch it (`LEAN_IN`).
const REVEAL_SWING: float = 1.5
const REVEAL_FOV_SECONDS: float = 1.2
const REVEAL_STEP: Vector3 = Vector3(0.14, -0.04, -0.12)
const LEAN_IN: Vector3 = Vector3(0.12, -0.08, -0.2)
## As the sounds begin she draws back: her eyes go from the jacket to the wardrobe's top, and up to the ceiling over it.
const RETREAT_LOOK: Vector3 = Vector3(0.18, 1.45, 0.3)
const RETREAT_LOOK_UP: Vector3 = Vector3(-0.3, 2.6, -0.33)
## Her line comes this long after the door has stopped wide open.
const REVEAL_LINE_AT: float = 1.1
## The cabin's middle, where the sounds come from (tower-local).
const CABIN_AT: Vector3 = Vector3(0.0, 3.5, -0.4)
## The upstairs event's clock (seconds from the first footfall): the scream a second into the running; her voice the moment the scream (2.12 s of the recording) is over; the Polaroid a second after that (the shutter's sound lasts 2.4 s, and is
## the last there is); the end 2.6 s after it begins. After the line she has been told so (`LINE_JACKET`, on screen for `LINE_JACKET_SECONDS`) she bends toward the jacket (`LEAN_IN`) and the event begins
## `LEAN_EVENT_AT` seconds into it.
const CLIMAX_SCREAM_AT: float = 1.0
const CLIMAX_LINE_AT: float = 3.2
const CLIMAX_SHUTTER_AT: float = 4.3
const CLIMAX_END_AT: float = 6.9
const LINE_JACKET_SECONDS: float = 2.7
const LEAN_EVENT_AT: float = 1.5
## The presence round Sophia's Polaroid (`PolaroidPresence`: a hum at the camera, upstairs) begins at the first instant of the scream (2026-12-06; it used to wait for a second after the shutter): the forest
## goes away and the hum comes up together over `PRESENCE_RAMP_SECONDS` (one clock, one smoothstep in decibels), so the hum is still rising through the scream and is at its level by the shutter (3.3 s after the scream).
## The scream, her line and the shutter are on their own buses, untouched. On a game loaded with this encounter over and the cabin not yet played, it is there from the start (its usual six seconds).
const PRESENCE_RAMP_SECONDS: float = 3.0
## Where the running starts and ends in the cabin (offsets from its middle; the cabin is 4 m across): about two metres, along the way from the east window toward the stair side.
const STEPS_FROM: Vector3 = Vector3(1.0, -0.4, -0.9)
const STEPS_TO: Vector3 = Vector3(-0.6, -0.4, 0.7)

## Tests that play the cabin's cinematic on its own (the camera, the throw) turn this off: the camera is then on its sill, and the cabin's door unlocked, whatever this encounter's state.
static var gates_the_camera: bool = true

## The wardrobe's door under the mouse: degrees of door per 100 pixels of horizontal mouse movement (`InputEventMouseMotion.screen_relative`), its own, apart from the view's sensitivity.
@export var door_drag_sensitivity: float = 5.0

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
var wardrobe_interactable: CampInteractable = null
## The wardrobe's stage (`Wardrobe`, saved).
var wardrobe_stage: int = Wardrobe.CLOSED
var jacket: Node3D = null
## The presence round the Polaroid upstairs (one at most; once it has ended it is not begun again in this play).
var presence: PolaroidPresence = null
var _presence_spent: bool = false
## The wardrobe has been opened wide and the jacket is in view.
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
var _look_target: Vector3 = Vector3.ZERO
var _knobs: Dictionary = {}
var _rest: Dictionary = {}
var _disturbed: bool = false
var _hold_flag_taken: bool = false
var _hold_prev_scripted: bool = false
var _hold_prev_locked: bool = false
var _token: int = 0
var _body_from: Vector3 = Vector3.ZERO
var _body_to: Vector3 = Vector3.ZERO
## The wardrobe's door under the mouse: its angle, its goal, what the mouse has given it since the last frame (degrees), how far the mouse has moved in this hold (pixels), whether the latch holds it; her eye over her body
## (taken when she took the door), the eye's gesture now, where taking the door and letting go began; the breath; the hint; the reveal's swing and lens.
var _door_angle: float = 0.0
var _door_target: float = 0.0
var _drag_pending: float = 0.0
## How far the door's goal may still move now (degrees): the speed limit's allowance (`DRAG_BURST`).
var _drag_budget: float = 0.0
var _drag_moved: float = 0.0
var _drag_learned: bool = false
var _latched: bool = true
var _eye_rest: Vector3 = Vector3.ZERO
var _eye_now: Vector3 = Vector3.ZERO
var _grip_from: Vector3 = Vector3.ZERO
var _let_go_eye: Vector3 = Vector3.ZERO
var _let_go_view: Vector3 = Vector3.ZERO
var _breath: float = 0.0
var _hint_clock: float = 0.0
var _hint_shown: bool = false
var _hint_layer: CanvasLayer = null
var _hint: InteractionPromptView = null
var _swing_from: float = 0.0
## How fast the door was going when the hand left it (degrees a second: `_drive_door`), and so how it goes on (`_swing_at`).
var _door_speed: float = 0.0
var _swing_speed: float = 0.0
var _fov_from: float = 75.0
## The right door's shutting by itself (`_tick_entry`): it waits for her (ajar), it is shutting (since `_entry_clock` seconds), and how long she has had it in view.
var _entry_waiting: bool = false
var _entry_closing: bool = false
var _entry_clock: float = 0.0
var _entry_seen: float = 0.0
## The flashlight's scripted aim is ours (`_aim_beam`), and what it was before.
var _beam_taken: bool = false
var _beam_prev: Array = []
## Where the beam points now while it is ours (eased toward `_beam_target`, from where the light pointed as it was taken).
var _beam_dir: Vector3 = Vector3.FORWARD
## The light her beam throws back off the wardrobe's wood while she is at it (`_tick_bounce`), and how far it has faded in (0 to 1).
var bounce_light: OmniLight3D = null
var _bounce_mix: float = 0.0
## The flashlight the bounce follows, kept past the end of the hold (`_tick_bounce`: it fades out after she has her view back).
var _bounce_torch: SpotLight3D = null
## A game loaded in SEEN (resolved to DONE): the cabin's door is opened once the doors have restored themselves.
var _open_door_on_start: bool = false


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
	wardrobe_stage = clampi(int(SaveManager.get_state_value(STATE_SECTION, KEY_WARDROBE, Wardrobe.CLOSED)), Wardrobe.CLOSED, Wardrobe.DISTURBANCE_COMPLETE)
	# A game saved while the jacket was being seen does not play the climax again (the cabin's door, which the disturbance opens, is opened when the doors have restored themselves: `_start`).
	if state == State.SEEN:
		_set_state(State.DONE)
		_open_door_on_start = true
	# The wardrobe as the encounter has it: shut before the room is reached, wide open once it is over (an older game, saved before there was a wardrobe, finds it so), never past where it was let go before the jacket.
	if state == State.DONE:
		_set_wardrobe(Wardrobe.DISTURBANCE_COMPLETE)
	elif state <= State.BARRICADED:
		_set_wardrobe(Wardrobe.CLOSED)
	elif wardrobe_stage > Wardrobe.PARTIALLY_OPEN:
		_set_wardrobe(Wardrobe.PARTIALLY_OPEN)

	# The camera on the cabin's sill is there or not from the first frame.
	_sync_polaroid()
	# Built a frame late: the cabinet's doors and the tower's doors have restored their own saved states by then.
	_start.call_deferred()


func _exit_tree() -> void:
	_token += 1
	_cl_running = false
	_release_all()


func _start() -> void:
	if not is_inside_tree():
		return

	_sync_polaroid()
	if _open_door_on_start:
		_open_door_on_start = false
		_open_upper_door()
	_sync_upper_door()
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
	_sync_upper_door()
	state_changed.emit(state)


## The cabin's balcony door (`SignalTowerBuilder.upper_door`) is LOCKED until the disturbance overhead (before the encounter is armed as well as while it waits): the cabin and Sophia's camera are not reached
## before it. The disturbance's first beat (the running steps, `_fire_beat`) unlocks it and swings it open into the cabin, with the door's own swing (`_open_upper_door`), so that it stands open when she comes up;
## from then on it is an ordinary door, kept as the player leaves it (the door saves itself). Once the tower has been played, or where the cabin is played on its own (`gates_the_camera` off), it is the ordinary
## door it always was. It is never locked while she is upstairs (and unlocked should she ever be inside the cabin while it is held: an older save), and an open door is only shut (at once) while she is far from
## the tower, so nobody sees it move and nobody is shut in.
func _upper_door_held() -> bool:
	return gates_the_camera and state != State.DONE and not climax_started and not _tower_done()


func _sync_upper_door() -> void:
	var door: DoorController = tower.upper_door if tower != null else null
	if door == null or not is_instance_valid(door):
		return

	if not _upper_door_held():
		if door.is_locked:
			door.unlock()
		return

	if door.is_locked:
		if _player_in_cabin():
			door.unlock()
		return

	if _player_upstairs():
		return

	if door.is_open or door.ajar_degrees > 0.0:
		if not _player_far():
			return
		door.close_instantly()
	door.lock()


## The disturbance has begun: the balcony door is unlocked and swings open into the cabin (away from the balcony she will come by), once.
func _open_upper_door() -> void:
	var door: DoorController = tower.upper_door if tower != null else null
	if door == null or not is_instance_valid(door):
		return

	door.unlock()
	if door.is_open:
		return

	var balcony: Vector3 = tower.to_global(Vector3(SignalTowerBuilder.UPPER_DOOR_X + 1.0, SignalTowerBuilder.BASE_HEIGHT + 1.0, SignalTowerBuilder.UPPER_DOOR_Z))
	door.force_open(1.0 if door.to_local(balcony).z >= 0.0 else -1.0)


## She is up at the cabin's level (in it, on the balcony or the top of the stairs).
func _player_upstairs() -> bool:
	var player: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or tower == null:
		return false
	var at: Vector3 = tower.to_local(player.global_position)
	return at.y > SignalTowerBuilder.BASE_HEIGHT - 1.5 and Vector2(at.x, at.z).length() < 6.0


## She is inside the cabin itself (inside its walls, at its floor).
func _player_in_cabin() -> bool:
	var player: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or tower == null:
		return false
	var at: Vector3 = tower.to_local(player.global_position)
	return at.y > SignalTowerBuilder.BASE_HEIGHT - 0.5 and absf(at.x) < SignalTowerBuilder.ROOM_HALF and absf(at.z) < SignalTowerBuilder.ROOM_HALF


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

	_tick_entry(delta)
	_tick(delta)
	_tick_climax(delta)
	_tick_bounce(delta)


func _watch_state() -> void:
	_sync_polaroid()
	_sync_upper_door()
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
	_set_wardrobe(Wardrobe.DISTURBANCE_COMPLETE)
	_entry_waiting = false
	_entry_closing = false
	_pose_wardrobe(_wardrobe_angle())
	_update_interactables()


# ============================================================
# THE ROOM
# ============================================================

## Puts the room as the state says (idempotent).
func _arrange() -> void:
	_collect()
	# The generated stand-ins of the door and the climax are made now, off the main thread, so that their first play never stalls a frame.
	TowerGroundAudio.warm_async([&"door_stop", &"furniture_fall", &"wardrobe_bump", &"shutter", &"eject"])
	TowerGroundAudio.warm_files([TowerGroundAudio.PUSH_PATH, TowerGroundAudio.SCREAM_PATH, TowerGroundAudio.STEPS_PATH])
	_disturb_room()
	# The jacket is in the wardrobe from the start (`_place_jacket`): what hides it is the wardrobe.
	_place_jacket()
	# Until she has been in the room its right door stands ajar (`_tick_entry`).
	_entry_waiting = _entry_pending()
	_pose_wardrobe(_wardrobe_angle())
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


## The relay room after someone frightened has been through it: the cabinet's lower doors wide open on nothing, a stool over, a crate fallen, the floor scuffed.
func _disturb_room() -> void:
	if _disturbed:
		return

	_disturbed = true
	# The relay cabinet by the door, its two lower doors flung wide (each a different way: a hand, then another), on nothing: empty, a place someone might have hidden. Misdirection only (no sound, nothing in it).
	var cabinet: WoodCabinet = props.get_node_or_null("RelayRoom/RelayCabinet") as WoodCabinet
	if cabinet != null:
		if cabinet.left_door != null and not cabinet.left_door.is_open:
			cabinet.left_door.force_open(0.0, 88.0)
		if cabinet.right_door != null and not cabinet.right_door.is_open:
			cabinet.right_door.force_open(0.0, 101.0)

	# The second stool lies on its side by the desk; the small crate that stood on the large one has fallen to the floor.
	var stool_b: Node3D = _node3d("HeadQuarters/StoolB")
	if stool_b != null:
		stool_b.position = Vector3(-1.4, 0.18, -0.15)
		stool_b.rotation_degrees = Vector3(0.0, 40.0, 90.0)
	var small: Node3D = _node3d("RelayRoom/CrateSmall")
	if small != null:
		small.position = Vector3(-0.55, SignalTowerBuilder.FLOOR_TOP, 0.1)
		small.rotation_degrees = Vector3(0.0, 31.0, 0.0)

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
	var right_door: Node3D = props.wardrobe_right_door
	if wardrobe_interactable == null and right_door != null:
		# On the right door, turning with it: nearly the whole of its face (no knob to hunt for), standing a little out in front of it so that the ray meets it before the leaf. Its mark sits on the knob itself
		# (`mark_offset`, in the box's frame, which turns with the leaf), offered from the first: while the door stands ajar, as it swings to, and shut (`_offer_wardrobe`).
		var door_height: float = SignalTowerProps.WARDROBE_DOOR_TOP - SignalTowerProps.WARDROBE_DOOR_BOTTOM
		wardrobe_interactable = _make(right_door, "WardrobeDoor", Vector3(-SignalTowerProps.WARDROBE_DOOR_WIDTH * 0.5, door_height * 0.5, 0.0), PROMPT_WARDROBE, &"hand", Vector3(SignalTowerProps.WARDROBE_DOOR_WIDTH - 0.06, door_height - 0.3, 0.1), Vector3(0.0, 0.0, 0.06), _offer_wardrobe)
		var box_centre: Vector3 = Vector3(-SignalTowerProps.WARDROBE_DOOR_WIDTH * 0.5, door_height * 0.5, 0.06)
		var knob: Vector3 = Vector3(-(SignalTowerProps.WARDROBE_DOOR_WIDTH - SignalTowerProps.WARDROBE_KNOB_IN), SignalTowerProps.WARDROBE_KNOB_HEIGHT - SignalTowerProps.WARDROBE_DOOR_BOTTOM, 0.042)
		wardrobe_interactable.mark_offset = knob - box_centre
		wardrobe_interactable.mark_notice_distance = WARDROBE_MARK_DISTANCE
		wardrobe_interactable.used.connect(_on_wardrobe_used)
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


## (Not while it is still ajar from before she came in, nor while it shuts by itself: it offers the hand once it is shut.)
func _can_wardrobe() -> bool:
	return state == State.OPENED and wardrobe_stage <= Wardrobe.PARTIALLY_OPEN and not busy and not climax_started and props.wardrobe != null and not _entry_waiting and not _entry_closing


## The hand's mark on the knob: as `_can_wardrobe`, and also while the right door still stands ajar before she has come in, and as it swings to (E then is `_on_wardrobe_used`'s).
func _offer_wardrobe() -> bool:
	return _can_wardrobe() or (state == State.OPENED and wardrobe_stage <= Wardrobe.PARTIALLY_OPEN and not busy and not climax_started and props.wardrobe != null and (_entry_waiting or _entry_closing))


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
	var head: Node3D = _movement.get("head") as Node3D
	var world: Vector3 = _frame_right * eye.x + Vector3.UP * eye.y + _frame_forward * eye.z
	_movement.set("gesture_offset", head.global_basis.inverse() * world)
	_eye_now = eye
	_movement.set("look_yaw", yaw)
	_movement.set("look_pitch", pitch)
	_movement.set("gesture_roll_degrees", roll)
	_movement.set("gesture_pitch_degrees", 0.0)


func _hold_view(keep_key: bool = false) -> void:
	_player.call("set_view_locked", true)
	_movement.set("gesture_direct", true)
	# A held view puts the flashlight out; here it is kept as it is while she is held (and its key kept still, unless `keep_key`: her hand on the wardrobe's door), and given back as it was.
	if not _hold_flag_taken:
		var light: Node = _player.get("flashlight_controller") as Node
		_hold_flag_taken = true
		_hold_prev_scripted = bool(_player.get("scripted_flashlight"))
		_hold_prev_locked = bool(light.get("toggle_locked")) if light != null else false
		_player.set("scripted_flashlight", true)
		if light != null and not keep_key:
			light.set("toggle_locked", true)


## The flashlight's key is still from here (the light stays as it is).
func _lock_flashlight_key() -> void:
	var light: Node = _player.get("flashlight_controller") as Node if _player != null else null
	if light != null:
		light.set("toggle_locked", true)


## Gives everything back (the view, the gestures, the saves): called at the end of every action and from `_exit_tree`.
func _release_all() -> void:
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
	_hide_hint()
	_free_beam()
	_drag_pending = 0.0
	_eye_rest = Vector3.ZERO
	_eye_now = Vector3.ZERO
	if _movement != null and is_instance_valid(_movement):
		_movement.set("scripted_fov", 0.0)
		_movement.set("gesture_direct", false)
		_movement.set("gesture_pitch_degrees", 0.0)
		_movement.set("gesture_offset", Vector3.ZERO)
		_movement.set("gesture_roll_degrees", 0.0)
	_player = null
	_movement = null
	phase = Phase.NONE
	busy = false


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
		Phase.GRIP_SETTLE, Phase.GRIP, Phase.LET_GO:
			_tick_grip(delta)
		Phase.REVEAL:
			_tick_reveal(delta)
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
	_run_cues()
	if _clock < _total:
		return

	_finish_push()


## Plays each of `_cues` (`[time, id, volume_db, ...]`) once, when the clock passes it.
func _run_cues() -> void:
	var remaining: Array = []
	for cue: Array in _cues:
		if _clock >= float(cue[0]):
			_play_door_cue(StringName(cue[1]), float(cue[2]))
		else:
			remaining.append(cue)
	_cues = remaining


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
	# The first push is over: the door gave a few degrees and stopped dead. She says, once, that it will take more (the stage is saved: the first push never plays again).
	if _plan_kind == Push.TRY and state == State.BARRICADED:
		CaptionManager.say(LINE_PUSH_HARDER)
		audio_event.emit(&"push_harder_line")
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
# THE WARDROBE
# ============================================================

## The wardrobe's frame (`SignalTowerProps.wardrobe`) to the world.
func _ward(point: Vector3) -> Vector3:
	return props.wardrobe.to_global(point)


## A direction (or offset) in the wardrobe's frame, in the world.
func _ward_dir(local: Vector3) -> Vector3:
	return props.wardrobe.global_basis.orthonormalized() * local


## Where her body stands for the door (flat, the wardrobe's frame, y 0): `VIEW_DISTANCE` from the right door's middle and `VIEW_ANGLE` degrees off its front, on the side of the wardrobe's middle (the door swings away
## from her, toward its hinge).
static func view_eye_flat() -> Vector3:
	var door_middle: float = SignalTowerProps.WARDROBE_WIDTH * 0.5 - SignalTowerProps.WARDROBE_DOOR_WIDTH * 0.5
	var a: float = deg_to_rad(VIEW_ANGLE)
	return Vector3(door_middle - VIEW_DISTANCE * sin(a), 0.0, SignalTowerProps.WARDROBE_DEPTH * 0.5 + VIEW_DISTANCE * cos(a))


## Her eye's offset from where her body has it (the wardrobe's frame) with the door at `angle`: her reach to the knob, and her lean into the gap as it opens (`LEAN`, from `LEAN_FROM` to `LEAN_TO` degrees). The tests
## measure the sight lines from this eye.
static func grip_eye_offset(angle: float) -> Vector3:
	return REACH + LEAN * smoothstep(LEAN_FROM, LEAN_TO, angle)


## The right door's angle (degrees from shut) for the saved stage: ajar while it waits to shut by itself as she comes in (`ENTRY_AJAR`); shut; where it was let go (`KEY_WARDROBE_ANGLE`; an older game saved at the old
## crack has none: `OLD_CRACK`); wide once it has been opened to the jacket.
func _wardrobe_angle() -> float:
	if state == State.DONE or wardrobe_stage >= Wardrobe.FULLY_OPEN:
		return WARDROBE_OPEN
	if wardrobe_stage == Wardrobe.PARTIALLY_OPEN:
		return clampf(float(SaveManager.get_state_value(STATE_SECTION, KEY_WARDROBE_ANGLE, OLD_CRACK)), 0.0, REVEAL_AT - 1.0)
	if _entry_waiting:
		return ENTRY_AJAR
	return 0.0


## The right door still waits to shut by itself: the encounter is armed and not over, the door has never been touched, and it has not shut before (saved). A game that has been past it (the door taken, let go, opened
## to the jacket, or the encounter over) never has it again.
func _entry_pending() -> bool:
	return (state == State.BARRICADED or state == State.OPENED) and wardrobe_stage == Wardrobe.CLOSED and not bool(SaveManager.get_state_value(STATE_SECTION, KEY_WARDROBE_ENTRY, false))


## The first time she comes into the room the ajar right door shuts by itself, as though pulled to from inside: once she is past the doorway (`ENTRY_INSIDE`) and has had it near the middle of her view for a moment
## (`ENTRY_VIEW_CONE`, `ENTRY_DWELL`: so that it is seen to move, not caught at the edge of the picture), or at once if she comes near it (`ENTRY_NEAR`) whatever she looks at. Her view is never touched. It goes
## briskly over `ENTRY_CLOSE_SECONDS` (smoothstep: a pull, eased into the frame) and lands with one quiet bump (nothing while it moves); saved as done as it begins (a reload never plays it again, and finds it shut).
func _tick_entry(delta: float) -> void:
	if _entry_closing:
		_entry_clock += delta
		var k: float = clampf(_entry_clock / ENTRY_CLOSE_SECONDS, 0.0, 1.0)
		# (Smoothstep: under way at once and quickly, easing into the frame rather than slamming into it.)
		_pose_wardrobe(ENTRY_AJAR * (1.0 - k * k * (3.0 - 2.0 * k)))
		if k >= 1.0:
			_entry_closing = false
			_pose_wardrobe(0.0)
			# One quiet bump as it lands in the frame, at the door (as though it were pulled to from inside); nothing else.
			TowerGroundAudio.play_at(tower, &"wardrobe_bump", _ward(ENTRY_LOOK), ENTRY_BUMP_DB, 1.0, false, ENTRY_BUMP_UNIT, 20.0)
			audio_event.emit(&"wardrobe_entry_shut")
		return
	if not _entry_waiting or state != State.OPENED or props.wardrobe == null:
		return

	var player: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var at: Vector3 = tower.to_local(player.global_position)
	var inside: bool = absf(at.x) < SignalTowerBuilder.ROOM_HALF and at.z > -SignalTowerBuilder.ROOM_HALF and at.z < HINGE.y - ENTRY_INSIDE and at.y > -0.6 and at.y < SignalTowerBuilder.BASE_HEIGHT - 0.6
	if not inside:
		_entry_seen = 0.0
		return
	var door_at: Vector3 = _ward(ENTRY_LOOK)
	var near: bool = Vector2(door_at.x - player.global_position.x, door_at.z - player.global_position.z).length() < ENTRY_NEAR
	var camera: Camera3D = get_viewport().get_camera_3d()
	var in_view: bool = camera != null and rad_to_deg((-camera.global_basis.z).angle_to(door_at - camera.global_position)) < ENTRY_VIEW_CONE
	_entry_seen = _entry_seen + delta if in_view else 0.0
	if near or _entry_seen >= ENTRY_DWELL:
		_begin_entry_close()


func _begin_entry_close() -> void:
	_entry_waiting = false
	_entry_closing = true
	_entry_clock = 0.0
	SaveManager.set_state_value(STATE_SECTION, KEY_WARDROBE_ENTRY, true)
	audio_event.emit(&"wardrobe_entry_close")


## The right door shut at once, with no sound (a script's press, `press_wardrobe`, before she has been in the room: never in play, where it has shut by then); saved so.
func _settle_entry() -> void:
	if not _entry_waiting and not _entry_closing:
		return
	_entry_waiting = false
	_entry_closing = false
	SaveManager.set_state_value(STATE_SECTION, KEY_WARDROBE_ENTRY, true)
	_pose_wardrobe(0.0)


## The right door is still ajar from before she came in, or shutting by itself (for the tests).
func is_wardrobe_entry_pending() -> bool:
	return _entry_waiting or _entry_closing


## The right door's angle now (degrees from shut), for the tests.
func wardrobe_door_angle() -> float:
	var door: Node3D = props.wardrobe_right_door if props != null else null
	return door.rotation_degrees.y if door != null and is_instance_valid(door) else 0.0


## Turns the right door to `angle` degrees (its collision turns with it).
func _pose_wardrobe(angle: float) -> void:
	var door: Node3D = props.wardrobe_right_door if props != null else null
	if door == null or not is_instance_valid(door):
		return
	door.rotation_degrees = Vector3(0.0, angle, 0.0)


func _set_wardrobe(value: int) -> void:
	wardrobe_stage = clampi(value, Wardrobe.CLOSED, Wardrobe.DISTURBANCE_COMPLETE)
	SaveManager.set_state_value(STATE_SECTION, KEY_WARDROBE, wardrobe_stage)


## Where the door was let go (short of the jacket): shut, or partly open at that angle (saved, and the door put there exactly).
func _save_wardrobe_angle(angle: float) -> void:
	if angle <= SHUT_BELOW:
		_pose_wardrobe(0.0)
		_set_wardrobe(Wardrobe.CLOSED)
		SaveManager.set_state_value(STATE_SECTION, KEY_WARDROBE_ANGLE, 0.0)
	else:
		_set_wardrobe(Wardrobe.PARTIALLY_OPEN)
		SaveManager.set_state_value(STATE_SECTION, KEY_WARDROBE_ANGLE, snappedf(angle, 0.1))


## Sophia's torn jacket, worn dark, hung on a hanger on the rail in the right-hand side (`JACKET_HOOK`), its front to the doors, the torn-off forearm on the floor under it (`TORN_STRIP_AT`). It is there from the moment
## the room is arranged (made once, only here, and only after the loop took the clothesline's away): nothing puts it there while anyone looks. Its shoulders stand where a short person's would and its colours are
## near the wardrobe's dark: what the gap first shows of it, by her flashlight's edge, is a shape at the height her eyes are on (the tests measure how much of it each angle shows).
func _place_jacket() -> void:
	if jacket != null and is_instance_valid(jacket):
		return
	if props.wardrobe == null:
		return

	jacket = SophiaJacket.build_hung(props.wardrobe, "TornJacket", true)
	jacket.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(JACKET_YAW)).scaled(Vector3.ONE * JACKET_SCALE), JACKET_HOOK)
	var strip: Node3D = jacket.get_node_or_null("HookedSleeve") as Node3D
	if strip != null:
		# Laid on the wardrobe's floor (its own frame, under the jacket's scale and turn).
		strip.transform = jacket.transform.affine_inverse() * Transform3D(Basis(Vector3.UP, deg_to_rad(TORN_STRIP_YAW)).scaled(Vector3.ONE * JACKET_SCALE), TORN_STRIP_AT)


## E on the right door: a few steps to her place (left of its middle, about 30 degrees off its front; none if she is there), her eyes settle on the door by its knob and her hand is on it (`GRIP_SETTLE`), and the door
## is the mouse's (`Phase.GRIP`, `_tick_grip`). Nothing opens by itself.
func _on_wardrobe_used(player: Node) -> void:
	# Before it has shut by itself: E while it stands ajar pulls it shut in her face (the same silent pull, once); E while it swings to does nothing (one press is one thing).
	if _entry_waiting and state == State.OPENED and not busy:
		_begin_entry_close()
		return
	if _entry_closing:
		return
	if not _can_wardrobe() or not _begin(player):
		return

	phase = Phase.WARDROBE_WALK
	var spot: Vector3 = _ward(view_eye_flat())
	spot.y = _player.global_position.y
	var ok: bool = await _walk(spot, _ward(LOOK_GRIP), 0.7)
	if not busy or phase != Phase.WARDROBE_WALK:
		return
	var left: float = Vector2(spot.x - _player.global_position.x, spot.z - _player.global_position.z).length()
	if not ok and left > SPOT_SLACK:
		_release_all()
		return

	# The last few centimetres of the way (the walk stops within a few) are taken up by the body while she settles (`BODY_SETTLE`).
	_body_from = _player.global_position
	_body_to = Vector3(spot.x, _player.global_position.y, spot.z)
	_set_frame(_ward(KNOB_AT))
	# The view is held; the flashlight stays as she has it, and its key still works (it is her hand on the door, not a scene).
	_hold_view(true)
	var camera: Camera3D = _movement.get("camera") as Camera3D
	_eye_rest = camera.global_position - _player.global_position
	_door_angle = wardrobe_door_angle()
	_door_target = _door_angle
	_latched = _door_angle <= SHUT_BELOW
	_drag_pending = 0.0
	_drag_budget = 0.0
	_drag_moved = 0.0
	_hint_clock = 0.0
	_hint_shown = false
	_grip_from = Vector3(float(_movement.get("look_yaw")), float(_movement.get("look_pitch")), camera.fov)
	_clock = 0.0
	phase = Phase.GRIP_SETTLE
	audio_event.emit(&"wardrobe_grip")


## Her view with the door at `angle`: `[eye offset (the gesture's frame), yaw, pitch, fov]`. The eye: `grip_eye_offset` and a slow breath; the gaze: from the seam between the doors at chest height (`LOOK_GRIP`) into the dark of
## the right-hand side at the same height, where the jacket's collar is (`LOOK_DEEP`), as the door opens (`GAZE_FROM` to `GAZE_TO` degrees: the beam, if it is on, searches the opening below her gaze, `_beam_target`); the lens: up to `FOV_PUSH` degrees narrower, all of it at the threshold (a slow push-in
## that the door itself drives: closing it gives it back).
func _grip_pose(angle: float) -> Array:
	var world: Vector3 = _ward_dir(grip_eye_offset(angle)) + Vector3.UP * sin(_breath * BREATH_RATE) * BREATH_DEPTH
	var eye: Vector3 = _player.global_position + _eye_rest + world
	var to: Vector3 = _ward(LOOK_GRIP.lerp(LOOK_DEEP, smoothstep(GAZE_FROM, GAZE_TO, angle))) - eye
	var yaw: float = rad_to_deg(atan2(to.x, -to.z))
	yaw = _grip_from.x + wrapf(yaw - _grip_from.x, -180.0, 180.0)
	var pitch: float = rad_to_deg(atan2(-to.y, Vector2(to.x, to.z).length()))
	var fov: float = PlayerMovementController.BASE_FOV - FOV_PUSH * smoothstep(0.0, REVEAL_AT, angle)
	return [Vector3(world.dot(_frame_right), world.y, world.dot(_frame_forward)), yaw, pitch, fov]


func _tick_grip(delta: float) -> void:
	_clock += delta
	_breath += delta
	match phase:
		Phase.GRIP_SETTLE:
			if _player != null and _clock <= BODY_SETTLE + delta:
				var at: Vector3 = _body_from.lerp(_body_to, smoothstep(0.0, BODY_SETTLE, _clock))
				_player.global_position = Vector3(at.x, _player.global_position.y, at.z)
			var k: float = smoothstep(0.0, GRIP_SETTLE, _clock)
			var pose: Array = _grip_pose(_door_angle)
			_apply((pose[0] as Vector3) * k, lerpf(_grip_from.x, float(pose[1]), k), lerpf(_grip_from.y, float(pose[2]), k), 0.0)
			_set_fov(lerpf(_grip_from.z, float(pose[3]), k))
			_aim_beam(delta, BEAM_SETTLE_EASE)
			if _clock >= GRIP_SETTLE:
				phase = Phase.GRIP
				_clock = 0.0
				_drag_pending = 0.0
		Phase.GRIP:
			_drive_door(delta)
			var pose: Array = _grip_pose(_door_angle)
			_apply(pose[0] as Vector3, float(pose[1]), float(pose[2]), 0.0)
			_set_fov(float(pose[3]))
			_aim_beam(delta, BEAM_EASE)
			_tick_hint(delta)
			if _door_angle >= REVEAL_AT:
				_begin_reveal()
		Phase.LET_GO:
			# Her hand has left the knob: the door stops where it is; her eye and the lens come back to her own, the view where it is.
			var k: float = smoothstep(0.0, LET_GO_SECONDS, _clock)
			_apply(_let_go_eye * (1.0 - k), _let_go_view.x, _let_go_view.y, 0.0)
			_set_fov(lerpf(_let_go_view.z, PlayerMovementController.BASE_FOV, k))
			if _clock >= LET_GO_SECONDS:
				_save_wardrobe_angle(_door_angle)
				_release_all()


## Where her flashlight points, `eye` being where her eye is (the world): what she sees through the middle of the opening, at the upper chest of someone standing in there. The line from her eye through the
## middle of the opening's mouth (between the centre post's edge, the left side of the opening behind the left door's edge, and the right door's free edge, half way through the leaf's thickness, as the door stands
## now), on to the plane of the rail, `BEAM_HEIGHT` up. (The torch is in her hand, right of and below her eye: aimed at the opening as the torch sees it, its middle would land on what the post hides from her.) Shut,
## the post's edge and the door's are a couple of centimetres apart and the door stops the beam on the seam, at about the same height.
func _beam_target(eye: Vector3) -> Vector3:
	var mouth: Vector3 = Vector3(SignalTowerProps.WARDROBE_MULLION_WIDTH * 0.5, BEAM_HEIGHT, SignalTowerProps.WARDROBE_FRONT)
	var door: Node3D = props.wardrobe_right_door
	if door != null and is_instance_valid(door):
		var edge: Vector3 = props.wardrobe.to_local(door.to_global(Vector3(-SignalTowerProps.WARDROBE_DOOR_WIDTH, BEAM_HEIGHT - SignalTowerProps.WARDROBE_DOOR_BOTTOM, -SignalTowerProps.WARDROBE_DOOR_THICK * 0.5)))
		mouth = mouth.lerp(edge, 0.5)
	var from: Vector3 = props.wardrobe.to_local(eye)
	# (She is always in front of the doors: the line goes in, toward -Z.)
	var along: float = (SignalTowerProps.WARDROBE_RAIL_Z - from.z) / minf(mouth.z - from.z, -0.01)
	return _ward(Vector3(from.x + (mouth.x - from.x) * along, BEAM_HEIGHT, SignalTowerProps.WARDROBE_RAIL_Z))


## The faint light her flashlight's beam throws back off the wardrobe's wood, while she is at it (from her hand settling on the door to the lean after the reveal: `BOUNCE_PHASES`; not on the step to it, while the flashlight is still dimming for the near wood), so that the door's panels, its edges and the mouth of the
## opening round the lit spot are not quite black. One small omni light, no shadow, no specular, no fog: it stands where the beam lands, pulled back toward her (`BOUNCE_BACK`) and never inside the doors' line (what
## hangs in there is lit only from the mouth, from `BOUNCE_MIN_FRONT` or more away), and it is as strong as the beam is (`bounce_fraction` of its energy, in its colour, which the flashlight already dims near surfaces, tinted
## by the wood): with the flashlight off there is none. It is never switched: it eases in over `BOUNCE_IN_SECONDS` as she takes the door (the room's own light is kept, the wood comes up out of it)
## It lights the wardrobe and nothing else (2026-12-06): its cull mask is `WARDROBE_LIGHT_LAYER` alone, which every mesh of the wardrobe (carcass, doors, rail, hangers, cap, the jacket) also carries
## (`_mark_wardrobe_layer`; they stay on their own layers too, so every other light and camera sees them as before). As an unmasked omni it reached 1.7 m round in every direction: the walls beside the wardrobe,
## the floor and the ceiling came up with the wood as she took the door, which read as the room's light changing. Masked it is a little stronger (`bounce_fraction`), so the opening and the inside of the
## wardrobe have some depth (still dark: it is a share of the beam's own light, from the mouth).
## and eases out over `BOUNCE_OUT_SECONDS` when she lets go or the scene moves on (smoothstep both ways: no step in the picture's brightness at either end). Letting go hands her back her view at once, so the light the
## bounce follows is kept (`_bounce_torch`) until it has faded.
const BOUNCE_PHASES: Array[int] = [Phase.GRIP_SETTLE, Phase.GRIP, Phase.LET_GO, Phase.REVEAL, Phase.LEAN]
const BOUNCE_TINT: Color = Color(1.0, 0.8, 0.6)
const BOUNCE_BACK: float = 0.3
const BOUNCE_MIN_FRONT: float = 0.12
const BOUNCE_IN_SECONDS: float = 0.9
const BOUNCE_OUT_SECONDS: float = 0.8
## The render layer (1 to 20) only the wardrobe's meshes and its bounce light share (unused by anything else; 20 is the inspection's).
const WARDROBE_LIGHT_LAYER: int = 12
@export var bounce_fraction: float = 0.04
@export var bounce_range: float = 1.7


func _tick_bounce(delta: float) -> void:
	var wanted: bool = int(phase) in BOUNCE_PHASES
	_bounce_mix = move_toward(_bounce_mix, 1.0 if wanted else 0.0, delta / (BOUNCE_IN_SECONDS if wanted else BOUNCE_OUT_SECONDS))
	var held: SpotLight3D = _torch() as SpotLight3D
	if held != null:
		_bounce_torch = held
	var light: SpotLight3D = _bounce_torch if _bounce_torch != null and is_instance_valid(_bounce_torch) else null
	if _bounce_mix <= 0.0:
		_bounce_torch = null
	if _bounce_mix <= 0.0 or light == null or not light.is_visible_in_tree() or props == null or props.wardrobe == null:
		if bounce_light != null:
			bounce_light.visible = false
		return

	var first: bool = bounce_light == null or not bounce_light.visible
	if first:
		_mark_wardrobe_layer()
	if bounce_light == null:
		bounce_light = OmniLight3D.new()
		bounce_light.name = "WardrobeBounce"
		bounce_light.shadow_enabled = false
		bounce_light.light_specular = 0.0
		bounce_light.light_indirect_energy = 0.0
		bounce_light.light_volumetric_fog_energy = 0.0
		bounce_light.light_cull_mask = 1 << (WARDROBE_LIGHT_LAYER - 1)
		tower.add_child(bounce_light)
	bounce_light.omni_range = bounce_range
	# Where the beam lands (the player's own body aside), pulled back toward her, and kept on the room's side of the doors.
	var direction: Vector3 = -light.global_basis.z
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(light.global_position, light.global_position + direction * 4.0)
	var body: CollisionObject3D = (_player if _player != null and is_instance_valid(_player) else get_tree().get_first_node_in_group(&"player")) as CollisionObject3D
	if body != null:
		query.exclude = [body.get_rid()]
	var hit: Dictionary = light.get_world_3d().direct_space_state.intersect_ray(query)
	var spot: Vector3 = (hit["position"] as Vector3) if not hit.is_empty() else light.global_position + direction * 1.0
	var local: Vector3 = props.wardrobe.to_local(spot - direction * BOUNCE_BACK)
	local.z = maxf(local.z, SignalTowerProps.WARDROBE_DEPTH * 0.5 + BOUNCE_MIN_FRONT)
	var target: Vector3 = props.wardrobe.to_global(local)
	bounce_light.global_position = target if first else bounce_light.global_position.lerp(target, 1.0 - exp(-8.0 * delta))
	var colour: Color = light.light_color * BOUNCE_TINT
	bounce_light.light_color = Color(colour.r, colour.g, colour.b, 1.0)
	bounce_light.light_energy = bounce_fraction * light.light_energy * smoothstep(0.0, 1.0, _bounce_mix)
	bounce_light.visible = true


## Every mesh of the wardrobe (and the jacket in it) also on `WARDROBE_LIGHT_LAYER`, the only layer its bounce light lights (their own layers are kept).
func _mark_wardrobe_layer() -> void:
	if props == null or props.wardrobe == null:
		return
	for node: Node in props.wardrobe.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).set_layer_mask_value(WARDROBE_LIGHT_LAYER, true)


## Her flashlight (the node that aims the beam), or null.
func _torch() -> Node3D:
	var light: Node3D = _player.get("flashlight_controller") as Node3D if _player != null and is_instance_valid(_player) else null
	return light if light != null and is_instance_valid(light) and (&"scripted_aim_on" in light) else null


## Points her flashlight into the wardrobe (`_beam_target`) through its scripted aim: `_beam_dir` turns toward it, closing on it at `rate` a second and never faster than `BEAM_TURN_MAX`, from the light's own
## direction as it is taken (the flashlight lerps a point it aims at: one on the door just ahead swapped for one far behind it would swing the beam unevenly, so the far point starts on the same line). The aim
## it had is kept for `_free_beam`. A light that is off is aimed all the same (nothing shows): switched on, its beam is where it should be.
func _aim_beam(delta: float, rate: float) -> void:
	var light: Node3D = _torch()
	if light == null:
		return
	if not _beam_taken:
		_beam_taken = true
		_beam_prev = [light.get("scripted_aim_on"), light.get("scripted_aim_direction"), light.get("scripted_aim_speed")]
		_beam_dir = -light.global_basis.z
		# The light keeps close behind the turning direction (its own easing on top would only add lag).
		light.set("scripted_aim_speed", 3.0)
	var camera: Camera3D = _movement.get("camera") as Camera3D if _movement != null and is_instance_valid(_movement) else null
	var to: Vector3 = _beam_target(camera.global_position if camera != null else light.global_position) - light.global_position
	if to.length() > 0.05:
		var want: Vector3 = to.normalized()
		var off: float = _beam_dir.angle_to(want)
		if off > 0.0001:
			var turn: float = minf(off * (1.0 - exp(-rate * delta)), deg_to_rad(BEAM_TURN_MAX) * delta)
			_beam_dir = _beam_dir.slerp(want, turn / off).normalized()
	light.set("scripted_aim_direction", _beam_dir)
	light.set("scripted_aim_on", true)


## Gives the flashlight's aim back as it was (the beam follows the view again).
func _free_beam() -> void:
	if not _beam_taken:
		return
	_beam_taken = false
	var light: Node3D = _torch()
	if light == null or not is_instance_valid(light) or _beam_prev.size() < 3:
		return
	light.set("scripted_aim_on", _beam_prev[0])
	light.set("scripted_aim_direction", _beam_prev[1])
	light.set("scripted_aim_speed", _beam_prev[2])


## The door follows the mouse: what came in since the last frame (`_drag_pending`, degrees) moves its goal, but never faster than `DRAG_MAX_SPEED` allows (`_drag_budget`: a jerk of the mouse is not a door flung
## open; what is over is dropped, not kept for later), within 0 and `DOOR_MAX`; the door follows its goal with a little weight (`DRAG_SMOOTHING`: it stops a moment after the hand does, and stays). The latch clicks as it leaves its frame, and again as it is
## pushed home.
func _drive_door(delta: float) -> void:
	_drag_budget = minf(_drag_budget + DRAG_MAX_SPEED * delta, DRAG_MAX_SPEED * DRAG_BURST)
	var step: float = clampf(_drag_pending, -_drag_budget, _drag_budget)
	_drag_budget -= absf(step)
	_door_target = clampf(_door_target + step, 0.0, DOOR_MAX)
	_drag_pending = 0.0
	var was: float = _door_angle
	_door_angle = lerpf(_door_angle, _door_target, 1.0 - exp(-DRAG_SMOOTHING * delta))
	if absf(_door_angle - _door_target) < 0.01:
		_door_angle = _door_target
	_door_speed = (_door_angle - was) / maxf(delta, 0.0001)
	_pose_wardrobe(_door_angle)
	if _latched and _door_angle > LATCH_AT:
		_latched = false
		audio_event.emit(&"wardrobe_latch")
	elif not _latched and _door_target <= SHUT_BELOW and _door_angle <= SHUT_BELOW:
		_latched = true
		_door_angle = 0.0
		_door_target = 0.0
		_pose_wardrobe(0.0)
		audio_event.emit(&"wardrobe_shut")


## Horizontal mouse movement (screen pixels) on the door: to the right (the way its knob goes as it opens, from where she stands) opens it, to the left closes it, `door_drag_sensitivity` degrees per 100 pixels;
## the first degrees, against the latch, take a little more (`LATCH_GAIN`).
func _on_drag(pixels: float) -> void:
	if phase != Phase.GRIP:
		return
	var gain: float = door_drag_sensitivity / 100.0
	if _door_target < LATCH_AT and pixels > 0.0:
		gain *= LATCH_GAIN
	_drag_pending += pixels * gain
	_drag_moved += absf(pixels)
	if _drag_moved >= HINT_MOVED_PIXELS:
		_drag_learned = true
		_hide_hint()


func _input(event: InputEvent) -> void:
	if not busy or (phase != Phase.WARDROBE_WALK and phase != Phase.GRIP_SETTLE and phase != Phase.GRIP):
		return

	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		# Esc lets go of the door (the pause menu is not opened by this press).
		get_viewport().set_input_as_handled()
		_let_go()
		return

	if event is InputEventMouseMotion:
		# `screen_relative`: the mouse's own movement in screen pixels, not scaled with the game's picture, so the same hand movement opens the door as far at any resolution or window size. (The view is held:
		# nothing else is turned by it.)
		_on_drag((event as InputEventMouseMotion).screen_relative.x)
		get_viewport().set_input_as_handled()


## Esc before the threshold: her hand leaves the knob. The door is heavy and stays where it is (saved there: shut, or partly open), her eye and the lens come back to her own over `LET_GO_SECONDS`, and the view,
## the controls and the flashlight are hers again. E takes the door again. (On the way to her place, she simply stops.)
func _let_go() -> void:
	if phase == Phase.WARDROBE_WALK:
		_release_all()
		return
	if phase != Phase.GRIP and phase != Phase.GRIP_SETTLE:
		return

	_drag_pending = 0.0
	_door_target = _door_angle
	if _player != null:
		_player.global_position = Vector3(_body_to.x, _player.global_position.y, _body_to.z)
	_let_go_eye = _eye_now
	_let_go_view = Vector3(float(_movement.get("look_yaw")), float(_movement.get("look_pitch")), _fov_now())
	_hide_hint()
	_free_beam()
	phase = Phase.LET_GO
	_clock = 0.0
	audio_event.emit(&"wardrobe_let_go")


func _set_fov(fov: float) -> void:
	if _movement != null:
		_movement.set("scripted_fov", fov)


func _fov_now() -> float:
	var camera: Camera3D = _movement.get("camera") as Camera3D if _movement != null else null
	return camera.fov if camera != null else PlayerMovementController.BASE_FOV


## The one hint, if she holds the door and the mouse has not moved it for `HINT_AFTER` seconds (and the game's tutorial hints are on): "Move the mouse to open", the game's own prompt panel, faded in; it goes the moment
## the mouse moves the door, or after `HINT_SECONDS`, and is not shown again once the door has been moved by the mouse.
func _tick_hint(delta: float) -> void:
	if _hint_shown or _drag_learned:
		if _hint_shown and _hint_clock >= 0.0:
			_hint_clock += delta
			if _hint_clock >= HINT_SECONDS:
				_hide_hint()
				_hint_clock = -1.0
		return

	_hint_clock += delta
	if _hint_clock < HINT_AFTER or not GameSettings.get_tutorial_hints():
		return
	_hint_shown = true
	_hint_clock = 0.0
	if _hint == null or not is_instance_valid(_hint):
		_hint_layer = CanvasLayer.new()
		_hint_layer.name = "WardrobeHint"
		add_child(_hint_layer)
		_hint = InteractionPromptView.new()
		_hint_layer.add_child(_hint)
	_hint.modulate.a = 0.0
	_hint.show_prompt(tr(HINT_DRAG))
	create_tween().tween_property(_hint, "modulate:a", 1.0, 0.4)
	audio_event.emit(&"wardrobe_hint")


func _hide_hint() -> void:
	if _hint != null and is_instance_valid(_hint) and _hint.visible:
		_hint.hide_prompt()


## The text of the hint now (empty when it is not shown), for the tests.
func wardrobe_hint_text() -> String:
	return _hint.get_text() if _hint != null and is_instance_valid(_hint) else ""


## The door is open far enough for the shape in there to be a figure (`REVEAL_AT`): the mouse lets it go (nothing more is read), it swings on to `WARDROBE_OPEN` from the speed her hand gave it, easing to a stop
## (`REVEAL_SWING`, `_swing_at`), and her view goes from the dark by its collar to its chest (`JACKET_LOOK`): she leans on into the gap (`REVEAL_STEP`), the lens coming back to its own (the push-in is over).
## Saved as seen; her line a moment later; then the lean, the steps overhead, the scream, the shutter. Once.
func _begin_reveal() -> void:
	_hide_hint()
	_drag_pending = 0.0
	_set_wardrobe(Wardrobe.FULLY_OPEN)
	_set_state(State.SEEN)
	reveal_fired = true
	jacket_revealed.emit()
	# From here it is the scene's: the flashlight stays as it is (on or off) and its key is still; the beam goes where her eyes go (onto the jacket).
	_lock_flashlight_key()
	_free_beam()
	_swing_from = _door_angle
	_swing_speed = maxf(_door_speed, 0.0)
	_fov_from = _fov_now()
	var held: Vector3 = _eye_now
	var step: Vector3 = _ward_dir(REVEAL_STEP)
	step = Vector3(step.dot(_frame_right), step.y, step.dot(_frame_forward))
	_plan_gaze([
		[0.0, held, 0.0, null, 0.0, 0.0, 0.0],
		[0.5, held + step * 0.5, 0.5, LOOK_DEEP.lerp(JACKET_LOOK, 0.6), 0.1, 0.0, 0.1],
		[1.1, held + step, 0.0, JACKET_LOOK, 0.2, 0.0, 0.2],
		[2.6, held + step + Vector3(0.0, -0.004, 0.006), 0.4, JACKET_LOOK, -0.2, 0.2, 0.1],
		[REVEAL_LINE_AT + LINE_JACKET_SECONDS + 0.35, held + step + Vector3(0.0, -0.006, 0.01), 0.0, JACKET_LOOK, 0.1, -0.1, 0.0],
	], _bare_eye(held))
	phase = Phase.REVEAL
	_clock = 0.0
	_line_started = false


func _tick_reveal(delta: float) -> void:
	_clock += delta
	var view: Vector3 = _view_curve.sample(_clock)
	_apply(_eye_curve.sample(_clock), _view_base.x + view.x, _view_base.y + view.y, view.z)
	if _clock <= REVEAL_SWING + delta:
		_door_angle = _swing_at(clampf(_clock / REVEAL_SWING, 0.0, 1.0))
		_pose_wardrobe(_door_angle)
	_set_fov(lerpf(_fov_from, PlayerMovementController.BASE_FOV, smoothstep(0.0, REVEAL_FOV_SECONDS, _clock)))
	if not _line_started and _clock >= REVEAL_LINE_AT:
		_line_started = true
		CaptionManager.say(LINE_JACKET, LINE_JACKET_SECONDS)
		audio_event.emit(&"jacket_line")
	if _clock < _total:
		return

	_plan_lean()
	phase = Phase.LEAN
	_clock = 0.0


var _line_started: bool = false


## The door's angle `k` of the way through the reveal's swing (0 to 1): from where the hand left it, going on at the speed it had (`_swing_speed`), to `WARDROBE_OPEN`, coming to rest there (a cubic: no jump in where it
## is or how fast it goes; the hand's speed is held to three times the swing's mean, beyond which it would overshoot and come back). Left still at the threshold it gathers speed and slows again.
func _swing_at(k: float) -> float:
	var span: float = WARDROBE_OPEN - _swing_from
	var push: float = clampf(_swing_speed * REVEAL_SWING, 0.0, maxf(span, 0.0) * 3.0)
	var k2: float = k * k
	var k3: float = k2 * k
	return _swing_from * (2.0 * k3 - 3.0 * k2 + 1.0) + push * (k3 - 2.0 * k2 + k) + WARDROBE_OPEN * (3.0 * k2 - 2.0 * k3)


## Slowly, toward it: she leans on in (`LEAN_IN`, her eyes on it), as though she will reach out and touch it (no hand, nothing is taken). About two seconds, eased; the upstairs event starts in the last part of it
## (`LEAN_EVENT_AT`).
func _plan_lean() -> void:
	var held: Vector3 = _eye_curve.sample(_total)
	var reach: Vector3 = _ward_dir(LEAN_IN)
	var lean_to: Vector3 = held + Vector3(reach.dot(_frame_right), reach.y, reach.dot(_frame_forward))
	_plan_gaze([
		[0.0, held, 0.0, null, 0.0, 0.0, 0.0],
		[0.5, held.lerp(lean_to, 0.12), 0.5, JACKET_LOOK, 0.2, 0.0, 0.2],
		[1.0, held.lerp(lean_to, 0.6), 0.0, JACKET_LOOK, 0.0, 0.0, 0.4],
		[1.5, lean_to, 0.0, JACKET_LOOK, -0.2, 0.1, 0.3],
		[2.6, lean_to + Vector3(0.0, -0.005, 0.01), 0.0, JACKET_LOOK, 0.0, 0.0, 0.2],
	], _bare_eye(held))


func _tick_lean(delta: float) -> void:
	_clock += delta
	var view: Vector3 = _view_curve.sample(_clock)
	_apply(_eye_curve.sample(_clock), _view_base.x + view.x, _view_base.y + view.y, view.z)
	if _clock >= LEAN_EVENT_AT and not climax_started:
		_start_climax()


## What the wardrobe offers can be used from a script (a test, a debug command): E on its right door. (If it has not yet shut by itself, it is shut first, silently: `_settle_entry`.)
func press_wardrobe(player: Node) -> void:
	if state == State.OPENED:
		_settle_entry()
	_on_wardrobe_used(player)


## The mouse on the door, from a script: `pixels` of horizontal movement (as `screen_relative.x`).
func drag_wardrobe(pixels: float) -> void:
	_on_drag(pixels)


## Esc on the door, from a script.
func let_go_wardrobe() -> void:
	_let_go()


## She holds the door and the mouse moves it.
func is_gripping_wardrobe() -> bool:
	return phase == Phase.GRIP


## `_eye_curve` and `_view_curve` from keys `[time, eye offset (right, up, forward: `_frame_right`, up, `_frame_forward`), stiffness, what the gaze is on (a point of the wardrobe's frame; null: the view she has now), pitch
## drift, yaw drift, roll]` (drifts in degrees: a gaze is never quite still): at each key the view is worked out from where her eye will be then (`eye0`, her eye with no gesture, plus the key's offset), and kept as angles
## from the view she has now (`_view_base`).
func _plan_gaze(keys: Array, eye0: Vector3) -> void:
	var yaw0: float = float(_movement.get("look_yaw"))
	var p0: float = float(_movement.get("look_pitch"))
	_view_base = Vector3(yaw0, p0, 0.0)
	var eye_keys: Array = []
	var view_keys: Array = []
	for key: Array in keys:
		var offset: Vector3 = key[1]
		eye_keys.append([key[0], offset, key[2]])
		if key[3] == null:
			view_keys.append([key[0], Vector3(float(key[5]), float(key[4]), float(key[6])), key[2]])
			continue
		var eye: Vector3 = eye0 + _frame_right * offset.x + Vector3.UP * offset.y + _frame_forward * offset.z
		var to: Vector3 = _ward(key[3] as Vector3) - eye
		var yaw: float = rad_to_deg(atan2(to.x, -to.z))
		var pitch: float = rad_to_deg(atan2(-to.y, Vector2(to.x, to.z).length()))
		view_keys.append([key[0], Vector3(wrapf(yaw - yaw0, -180.0, 180.0) + float(key[5]), pitch - p0 + float(key[4]), float(key[6])), key[2]])
	_eye_curve = GestureCurve.make(eye_keys)
	_view_curve = GestureCurve.make(view_keys)
	_total = float((keys[keys.size() - 1] as Array)[0])


## Her eye with no gesture on it (where the body has it: `_eye_rest` over the body, kept when she took the door; else the camera less the gesture `offset` she has now).
func _bare_eye(offset: Vector3) -> Vector3:
	if _player != null and is_instance_valid(_player) and _eye_rest != Vector3.ZERO:
		return _player.global_position + _eye_rest
	var camera: Camera3D = _movement.get("camera") as Camera3D
	return camera.global_position - (_frame_right * offset.x + Vector3.UP * offset.y + _frame_forward * offset.z)


# ============================================================
# OVERHEAD
# ============================================================

## The upstairs event begins (while she is bending toward the jacket). It runs on ONE clock (`_cl_t`, seconds from the first footfall: no chain of timers to drift): the running begins at once, the scream a second into it, her voice the instant the scream is over, the Polaroid a second later, and
## then nothing. She stops at once, freezes for a breath, straightens and draws back from the wardrobe, and her eyes go up to the ceiling (2.5 s); the view is hers again then, with the running still on and the scream just ending.
func _start_climax() -> void:
	climax_started = true
	_token += 1
	phase = Phase.RETREAT
	var here: Vector3 = _eye_curve.sample(_clock)
	var eye0: Vector3 = _bare_eye(here)
	_clock = 0.0
	# The withdrawal (2.5 s): 0 to 0.3 she stops dead and holds (the startle, the head checked back a hair); 0.3 to 1.4 she straightens and draws back, the scream coming in the middle of it (at 1.0), her eyes leaving the
	# jacket for the wardrobe's top; 1.4 to 2.5 she is upright, half a step back, and her eyes go up to the ceiling over it.
	_plan_gaze([
		[0.0, here, 0.0, null, 0.0, 0.0, 0.0],
		[0.3, here + Vector3(0.0, 0.006, -0.018), 0.5, null, -1.2, 0.0, 0.3],
		[0.85, here.lerp(Vector3.ZERO, 0.5) + Vector3(0.0, 0.0, -0.05), 0.7, RETREAT_LOOK, 0.0, 0.0, 0.8],
		[1.4, here.lerp(Vector3.ZERO, 0.85) + Vector3(0.0, 0.0, -0.06), 0.7, RETREAT_LOOK.lerp(RETREAT_LOOK_UP, 0.5), 0.0, 0.0, 0.4],
		[1.95, Vector3(0.0, 0.0, -0.04), 0.5, RETREAT_LOOK_UP, 0.0, 0.0, 0.1],
		[2.5, Vector3.ZERO, 0.0, RETREAT_LOOK_UP, -0.4, 0.2, 0.0],
	], eye0)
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
			# The state is DONE from here: no reload plays it again. The cabin's door is unlocked and swings open with the steps (the same moment: a save never has one without the other).
			_set_wardrobe(Wardrobe.DISTURBANCE_COMPLETE)
			_set_state(State.DONE)
			_open_upper_door()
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
			# The forest out and the hum in, from this instant.
			_begin_presence(0.0, PRESENCE_RAMP_SECONDS)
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
			# (Begun at the scream; this only covers a scream that could not begin it.)
			_begin_presence(0.0, PRESENCE_RAMP_SECONDS)


## The hum at Sophia's camera upstairs (`PolaroidPresence`), once: never before this encounter is over, never once the cabin has been played or its photography has begun.
func _begin_presence(delay: float, ramp: float = 0.0) -> void:
	if _presence_spent or (presence != null and is_instance_valid(presence)) or _tower_done() or tower == null:
		return
	var sequence: Node = tower.get_node_or_null("CameraSequence")
	if sequence != null and (bool(sequence.get("running")) or bool(sequence.get("cinematic_done"))):
		return
	presence = PolaroidPresence.new()
	presence.name = "PolaroidPresence"
	tower.add_child(presence)
	presence.begin(_polaroid_at(), _upstairs().y, delay, sequence, tower, ramp)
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
