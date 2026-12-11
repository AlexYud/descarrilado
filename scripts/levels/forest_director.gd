extends Node
class_name ForestDirector

## The forest's director: which of the small moments on the trails (`trail_encounters.tscn`: the steps behind her when she stops, the Polaroid behind her, a trunk's groan) happens on
## which walk, if any. A scheduler of hand-placed moments and nothing more: no creature, no tension meter, nothing generated, nothing simulated. It decides whether, where and when; the
## moment itself (`TrailFollowSteps`, `TrailFarShutter`, `TrailTreeGroan`, all `directed`) makes its own sound and light and tidies them away.
##
## **Where.** The trails are cut into `SEGMENTS` (on the North Trail Train to A, A to B, B to the tower; the trailhead to the shed and to the house; the tower, the shed and the house to the
## overlook), each with its chance of a moment. Each segment has one or two `SPOTS`: a stretch of trail (`from` to `to`, metres along its route: the story's walk line, or a trail traced
## along the painted dirt, `ROUTES`) clear of every fixed scene (`SCENES`), the moments that suit it (weighted), the story it needs, where a groan would come from (20 to 24 m into the
## woods) and, for the Polaroid, where the camera stands and where it points.
## **The plan.** A game has one seed (saved). From it, once for each segment and in a fixed order: whether it gets a moment (its chance), which of its spots, which moment (`plan_for`).
## The same seed always gives the same plan, so a loaded game never draws again: a segment that drew nothing stays quiet, and a spot whose moment has played, or was let go, never has one.
## **When.** A spot's moment begins only when she walks into its stretch: across `from`, in the route's direction, having walked `approach_metres` toward it without a break (a teleport, a
## scene moving her, a guided walk or turning back starts that count again). Then it waits, while she is still in the stretch, for a quiet moment: nothing else has her
## (`TrailEncounter.player_is_free`: no cinematic or its camera, guided walk, dialogue, held view, full-screen view, item or map in her hands), no caption on the screen, no scene fading in or
## out, `settle_seconds` gone since the scene began or she was moved; and only where its story allows (`_story_allows`). The Polaroid fires only within `FLASH_LATE` of its line (its camera
## and aim are made for her there).
## **How often.** One moment a segment at most, `max_events` a game, `max_per_kind` of each kind, and between two of them `gap_seconds_min` to `gap_seconds_max` of play and `gap_metres_min`
## to `gap_metres_max` of her own walking (only walking counts: never a teleport, a scene moving her or a guided walk). A spot she reaches too soon after another moment, or once the game's
## share is used up, is let go quietly, for good (`declined`). Nothing at all once the ending has been reached.
## **Played** means heard or seen: the first step, the flash, the groan. Footsteps armed but never heard because she did not stop on the stretch are let go (`passed`); a moment cut off
## before it could be heard or seen (she was moved, a scene took her) does not spend its spot.
## **What is saved** (`puzzles/forest_director`, one dictionary of plain values): the seed, what became of each spot, her walked metres and the director's clock, and when the last moment
## was. A game saved during a moment keeps its spot open unless it has been heard.
## **Old saves.** A game saved before the director has no record: it gets a seed, and the two moments it may have had already (`TrailFollowSteps.KEY_DONE`, `TrailFarShutter.KEY_DONE`,
## left as they are) spend their spots (Train to A, B to the tower) and count as played.
## **Play tests.** The developer console's `forest` prints the plan and what became of it (`describe`); `forest seed <n>` starts again from a seed; `forest_seed=<n>` among the command
## line's user arguments seeds a new game.
## **Cost.** The player is looked at every `POLL_SECONDS` against the planned spots that are still open (a few dozen segments); nothing runs once they are all spent.
## **The small animal** (`TrailAnimalCrossing`, 2026-12-11): a false alarm, not a scare of the woods' own. Its segment (`animal`) comes after every other in the plan's order, so the plans
## of the segments before it are what they were; it only lands on a trail whose own segment drew nothing (a spot's `quiet`), and it is spaced and counted like any other moment.
## **The backpack** (`TrailBackpack`): not a moment but a thing left by the trail; whether this game has it, and whether it closes itself once, is drawn from the same seed by its own
## numbers (`backpack_for`), which touch nothing of the plan. Its place is a fixed scene (`SCENES`) the moments keep away from.

const GROUP: StringName = &"forest_director"
const STATE_SECTION: StringName = &"puzzles"
const KEY_STATE: StringName = &"forest_director"
const STATE_VERSION: int = 1
## Seeds stay under 2^31 (exact in a save's JSON).
const SEED_RANGE: int = 2147483647
const POLL_SECONDS: float = 0.1
## How often her walked metres and the clock are written into the game's state while nothing else is.
const STORE_SECONDS: float = 2.0
## Walking back down the route by more than this between two looks is turning back.
const BACK_SLACK: float = 0.75
## The Polaroid fires only this far past its line at most.
const FLASH_LATE: float = 2.0
## How much of the route each spot keeps before its stretch (beyond her approach) and after it.
const LEAD: float = 8.0
const TAIL: float = 6.0

const FOOTSTEPS: String = "footsteps"
const FLASH: String = "flash"
const GROAN: String = "groan"
const ANIMAL: String = "animal"
## (New kinds go at the end: a spot's kind is drawn in this order.)
const KINDS: Array[String] = [FOOTSTEPS, FLASH, GROAN, ANIMAL]

## The trails' segments, in the plan's order, and the chance each has of a moment (new segments go at the end, so that every seed's draws for the others stay what they were). The
## animal's chance is its chance on a game that has a quiet trail for it.
const SEGMENTS: Array = [
	["train_a", 0.20],
	["a_b", 0.45],
	["b_tower", 0.55],
	["trailhead_shed", 0.35],
	["trailhead_house", 0.50],
	["tower_overlook", 0.60],
	["shed_overlook", 0.60],
	["house_overlook", 0.60],
	["animal", 0.70],
]

## The backpack (`TrailBackpack`): the chance a game has it, and the chance it closes itself once after she has opened it and gone.
const BACKPACK_CHANCE: float = 0.6
const BACKPACK_RECLOSE_CHANCE: float = 0.35

## The trails off the North Trail's walk line (x, z), each walked from its first point: traced along the terrain's trail paint (shortest way over a 1 m grid of painted cells, simplified
## within 0.6 m; 2026-12-10). The North Trail's spots use the story's walk line (`TrailEncounter.walk_route`, from the trailhead gate).
const ROUTES: Dictionary = {
	"trailhead_shed": [Vector2(10.0, 5.0), Vector2(15.0, 6.0), Vector2(21.0, 5.4), Vector2(39.0, -7.0), Vector2(49.0, -12.6), Vector2(57.0, -15.7), Vector2(65.0, -16.0)],
	"trailhead_house": [Vector2(10.0, 5.0), Vector2(18.0, 6.1), Vector2(23.0, 7.9), Vector2(34.0, 16.0), Vector2(38.9, 21.0), Vector2(43.3, 29.0), Vector2(53.3, 42.9), Vector2(60.0, 47.1),
		Vector2(68.0, 55.0)],
	"tower_overlook": [Vector2(99.0, -37.0), Vector2(96.7, -34.5), Vector2(95.0, -30.0), Vector2(98.9, -17.0), Vector2(107.0, 1.0), Vector2(113.0, 7.7), Vector2(117.0, 9.9),
		Vector2(132.0, 14.6), Vector2(147.0, 17.0), Vector2(161.0, 23.6), Vector2(174.0, 25.0)],
	"shed_overlook": [Vector2(65.0, -16.0), Vector2(74.0, -15.7), Vector2(80.0, -13.3), Vector2(85.0, -10.0), Vector2(96.0, 0.7), Vector2(108.0, 7.1), Vector2(132.0, 14.6),
		Vector2(147.0, 17.0), Vector2(161.0, 23.6), Vector2(174.0, 25.0)],
	"house_overlook": [Vector2(68.0, 55.0), Vector2(71.0, 60.0), Vector2(82.0, 67.9), Vector2(90.0, 69.0), Vector2(99.0, 67.6), Vector2(109.0, 64.4), Vector2(143.0, 48.4),
		Vector2(174.0, 25.0)],
}

## The fixed scenes (x, z) and how far round each nothing of the director's happens (metres): the wagon (its finale), the trailhead (the map board and the first hints), the camp at A
## (its recording and album; the first walk's arrival), the watcher behind the tent at B, the signal tower (its ground floor, the wardrobe, the photographs, the fall), the waiting shed (its
## recording reaches 30 m), the unfinished house, the payphone, and the backpack on the overlook's approach (the bag and the tree its photograph shows).
const SCENES: Array = [
	["train", Vector2(0.0, 0.0), 20.0],
	["trailhead", Vector2(10.0, 5.0), 18.0],
	["camp_a", Vector2(14.0, -42.0), 18.0],
	["watcher_b", Vector2(60.5, -73.5), 25.0],
	["tower", Vector2(101.5, -36.0), 25.0],
	["shed", Vector2(65.0, -16.0), 28.0],
	["house", Vector2(68.45, 55.01), 25.0],
	["overlook", Vector2(174.46, 25.4), 28.0],
	["backpack", Vector2(131.7, 15.1), 12.0],
]

## The spots. `from`/`to`: the stretch, metres along `route`; `kinds`: the moments that suit it and their weights; `needs`: the story it waits for ("" any; `first_walk_to_a`: the camp at A
## with nothing of it done, as `TrailFollowSteps` always had; `leaving_a`: the story's walk from A to B, before the camp moves; the Polaroid also needs `TrailFarShutter.story_allows`);
## `groan`: where a groan comes from (x, z; a spot that may groan); `flash_from`/`flash_aim`: the Polaroid's camera and aim; `quiet`: drawn only when that segment drew nothing.
## The animal's spots are the long trails' own stretches (the ones their moments use, so already clear of every scene), each kept for a walk its trail's segment left quiet; `cross`: where
## it may cross (x the route's metres; y and z how far its run reaches each side of the middle line: to the route's right, then its left), each line chosen across the terrain's plants on
## 2026-12-11 (cover at both ends, no trunk or stone within reach of it, either way; `TrailAnimalCrossing`).
## Train to A keeps clear of the trailhead's hints and map board and of A's arrival; A to B ends 3.5 m before the walk where the camp can move to B (`ClearingSites`: 29 m from A); B to
## the tower is the Polaroid's own line (its camera 4.2 m back on the rise, chosen and checked for its shadow on 2026-12-08/09), between the watcher's 25 m and the tower's.
const SPOTS: Array = [
	{"id": "north_first_bend", "segment": "train_a", "route": "walk", "from": 26.0, "to": 45.0, "kinds": {FOOTSTEPS: 1, GROAN: 1}, "needs": "first_walk_to_a",
		"groan": Vector2(39.1, -30.4)},
	{"id": "north_a_exit", "segment": "a_b", "route": "walk", "from": 85.0, "to": 95.0, "kinds": {FOOTSTEPS: 1, GROAN: 1}, "needs": "leaving_a",
		"groan": Vector2(22.2, -83.6)},
	{"id": "north_tower_rise", "segment": "b_tower", "route": "walk", "from": 150.85, "to": 159.0, "kinds": {FLASH: 2, FOOTSTEPS: 1, GROAN: 1}, "needs": "",
		"groan": Vector2(110.0, -75.5), "flash_from": Vector3(82.78, -7.84, -67.06), "flash_aim": Vector3(90.78, -12.63, -60.16)},
	{"id": "shed_trail", "segment": "trailhead_shed", "route": "trailhead_shed", "from": 24.0, "to": 32.0, "kinds": {FOOTSTEPS: 1, GROAN: 1}, "needs": "",
		"groan": Vector2(45.8, 12.6)},
	{"id": "house_trail_upper", "segment": "trailhead_house", "route": "trailhead_house", "from": 24.0, "to": 38.0, "kinds": {FOOTSTEPS: 1, GROAN: 1}, "needs": "",
		"groan": Vector2(19.5, 35.6)},
	{"id": "house_trail_lower", "segment": "trailhead_house", "route": "trailhead_house", "from": 38.0, "to": 53.0, "kinds": {FOOTSTEPS: 1, GROAN: 1}, "needs": "",
		"groan": Vector2(25.2, 44.9)},
	{"id": "tower_descent", "segment": "tower_overlook", "route": "tower_overlook", "from": 30.0, "to": 44.0, "kinds": {FOOTSTEPS: 1, GROAN: 1}, "needs": "",
		"groan": Vector2(127.0, -13.0)},
	{"id": "shed_junction", "segment": "shed_overlook", "route": "shed_overlook", "from": 30.0, "to": 46.0, "kinds": {FOOTSTEPS: 1, GROAN: 1}, "needs": "",
		"groan": Vector2(85.7, 22.4)},
	{"id": "house_ridge", "segment": "house_overlook", "route": "house_overlook", "from": 30.0, "to": 46.0, "kinds": {FOOTSTEPS: 1, GROAN: 1}, "needs": "",
		"groan": Vector2(107.6, 90.0)},
	{"id": "house_long_straight", "segment": "house_overlook", "route": "house_overlook", "from": 60.0, "to": 80.0, "kinds": {FOOTSTEPS: 1, GROAN: 1}, "needs": "",
		"groan": Vector2(140.0, 76.4)},
	{"id": "animal_house_trail", "segment": "animal", "route": "trailhead_house", "from": 26.0, "to": 50.0, "kinds": {ANIMAL: 1}, "needs": "", "quiet": "trailhead_house",
		"cross": [Vector3(34.0, 1.7, 1.9), Vector3(41.0, 1.2, 2.4), Vector3(46.0, 1.1, 3.3), Vector3(50.0, 1.5, 3.0), Vector3(53.0, 1.1, 3.1)]},
	{"id": "animal_tower_descent", "segment": "animal", "route": "tower_overlook", "from": 30.0, "to": 44.0, "kinds": {ANIMAL: 1}, "needs": "", "quiet": "tower_overlook",
		"cross": [Vector3(39.0, 2.2, 3.3), Vector3(42.0, 1.9, 3.3), Vector3(44.0, 2.4, 1.7), Vector3(46.0, 2.6, 1.9)]},
	{"id": "animal_shed_junction", "segment": "animal", "route": "shed_overlook", "from": 30.0, "to": 46.0, "kinds": {ANIMAL: 1}, "needs": "", "quiet": "shed_overlook",
		"cross": [Vector3(37.0, 2.4, 2.1), Vector3(42.0, 3.5, 1.2), Vector3(46.0, 3.7, 1.4), Vector3(49.0, 3.8, 0.9)]},
	{"id": "animal_house_straight", "segment": "animal", "route": "house_overlook", "from": 60.0, "to": 80.0, "kinds": {ANIMAL: 1}, "needs": "", "quiet": "house_overlook",
		"cross": [Vector3(67.0, 2.2, 2.3), Vector3(71.0, 2.2, 1.8), Vector3(75.0, 2.1, 1.6), Vector3(78.0, 2.2, 1.8)]},
]

## The plan has been drawn again (a scene began, a game was started or loaded, a test restarted it): the backpack asks again whether this game has it.
signal reloaded

## The moments it plays (the scene's own nodes; their siblings by default).
@export var follow_steps: TrailFollowSteps
@export var far_shutter: TrailFarShutter
@export var tree_groan: TrailTreeGroan
@export var animal_crossing: TrailAnimalCrossing
## The groan is off until a better recording (see `TrailTreeGroan`): off, no plan draws it.
@export var groan_enabled: bool = false
## A game's share: moments in all, and of each kind.
@export var max_events: int = 4
@export var max_per_kind: int = 2
## Between two moments, at least (drawn from the seed for each gap, between these): seconds of play, and metres of her own walking.
@export var gap_seconds_min: float = 45.0
@export var gap_seconds_max: float = 60.0
@export var gap_metres_min: float = 35.0
@export var gap_metres_max: float = 40.0
## How far she must have walked toward a stretch, without a break, for walking into it to count.
@export var approach_metres: float = 6.0
## Nothing begins this long after the scene begins or she is moved.
@export var settle_seconds: float = 4.0
## How far from a route's middle line she may be and still be on it: the walk line, and the traced trails.
@export var walk_corridor: float = 3.5
@export var trail_corridor: float = 4.0
## A new game's seed (negative: a random one).
@export var fixed_seed: int = -1

## The plan (segment -> {"spot", "kind"}, or {} for a quiet segment) and the saved record.
var plan: Dictionary = {}
var record: Dictionary = {}
## Her walked metres and the director's clock (seconds), and both at the last moment played (negative: none yet).
var walked_metres: float = 0.0
var clock_seconds: float = 0.0
var last_moment_metres: float = -1.0
var last_moment_seconds: float = -1.0

var _spots: Dictionary = {}
var _open: Array[Spot] = []
var _active: Spot = null
var _active_kind: String = ""
var _player: Node3D = null
var _poll: float = 0.0
var _since_store: float = 0.0
var _settle: float = 0.0
var _last_position: Vector3 = Vector3.ZERO
var _has_last: bool = false


## One spot (`SPOTS`): its stretch, its route's middle line round it (with the route's own metres), and how she is walking it now.
class Spot:
	var id: String = ""
	var segment: String = ""
	var route: String = ""
	var start: float = 0.0
	var finish: float = 0.0
	var kinds: Dictionary = {}
	var needs: String = ""
	var groan_at: Vector2 = Vector2.ZERO
	var flash_from: Vector3 = Vector3.ZERO
	var flash_aim: Vector3 = Vector3.ZERO
	## The animal's crossings (`SPOTS`' `cross`: the route's metres, and its reach to the left and right).
	var crossings: Array[Vector3] = []
	var corridor: float = 3.5
	var points: PackedVector2Array = PackedVector2Array()
	var arcs: PackedFloat32Array = PackedFloat32Array()
	## Where her unbroken walk along the route began (negative: she is not walking it), where she was at the last look, and whether she has walked into the stretch this time.
	var walk_from: float = -1.0
	var last_arc: float = -INF
	var inside: bool = false

	## Where `point` (x, z) is on the route: x the route's metres, y how far it is from the middle line.
	func project(point: Vector2) -> Vector2:
		var best: Vector2 = Vector2(0.0, INF)
		for i: int in range(points.size() - 1):
			var a: Vector2 = points[i]
			var ab: Vector2 = points[i + 1] - a
			var length_sq: float = ab.length_squared()
			var t: float = clampf((point - a).dot(ab) / length_sq, 0.0, 1.0) if length_sq > 0.0 else 0.0
			var distance: float = point.distance_to(a + ab * t)
			if distance < best.y:
				best = Vector2(arcs[i] + t * sqrt(length_sq), distance)
		return best

	## The middle line's point `arc` metres along the route (held at the ends of what the spot keeps).
	func point_at(arc: float) -> Vector2:
		for i: int in range(points.size() - 1):
			if arc <= arcs[i + 1]:
				var span: float = arcs[i + 1] - arcs[i]
				return points[i].lerp(points[i + 1], clampf((arc - arcs[i]) / span, 0.0, 1.0) if span > 0.0 else 0.0)
		return points[points.size() - 1] if not points.is_empty() else Vector2.ZERO


func _ready() -> void:
	add_to_group(GROUP)
	if Engine.is_editor_hint():
		set_process(false)
		return
	_build_spots()
	_hook_moments()
	reload()
	if not SaveManager.active_slot_changed.is_connected(_on_slot_changed):
		SaveManager.active_slot_changed.connect(_on_slot_changed)


func _exit_tree() -> void:
	if SaveManager.active_slot_changed.is_connected(_on_slot_changed):
		SaveManager.active_slot_changed.disconnect(_on_slot_changed)
	if not record.is_empty():
		_store()


func _process(delta: float) -> void:
	clock_seconds += delta
	if _settle > 0.0:
		_settle -= delta
	_since_store += delta
	if _since_store >= STORE_SECONDS:
		_store()
	_poll += delta
	if _poll < POLL_SECONDS:
		return
	var elapsed: float = _poll
	_poll = 0.0
	_look(elapsed)


# ============================================================
# THE PLAN
# ============================================================

## The plan a seed gives: for each segment (`SEGMENTS`) the spot and the moment of its walk (`{"spot": id, "kind": kind}`), or `{}` (quiet). Three draws a segment, always, so that no
## segment's draw depends on another's.
static func plan_for(seed_value: int, groan_on: bool) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var result: Dictionary = {}
	for entry: Array in SEGMENTS:
		var segment: String = entry[0]
		var roll: float = rng.randf()
		var spot_draw: float = rng.randf()
		var kind_draw: float = rng.randf()
		result[segment] = {}
		if roll >= float(entry[1]):
			continue
		var choices: Array[Dictionary] = []
		for choice: Dictionary in spots_of(segment):
			# (A spot kept for a quiet walk: only if that segment, drawn before it, drew nothing.)
			if not choice.has("quiet") or (result.get(String(choice["quiet"]), {}) as Dictionary).is_empty():
				choices.append(choice)
		if choices.is_empty():
			continue
		var chosen: Dictionary = choices[mini(int(spot_draw * choices.size()), choices.size() - 1)]
		var kind: String = _weighted_kind(chosen["kinds"] as Dictionary, kind_draw, groan_on)
		if kind != "":
			result[segment] = {"spot": chosen["id"], "kind": kind}
	return result


## The spots of a segment, in `SPOTS`' order.
static func spots_of(segment: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for data: Dictionary in SPOTS:
		if String(data["segment"]) == segment:
			found.append(data)
	return found


## The kind `draw` (0 to 1) falls on among `kinds`' weights (in `KINDS`' order; the groan only when it is on).
static func _weighted_kind(kinds: Dictionary, draw: float, groan_on: bool) -> String:
	var total: float = 0.0
	for kind: String in KINDS:
		if kind != GROAN or groan_on:
			total += float(kinds.get(kind, 0))
	if total <= 0.0:
		return ""
	var at: float = draw * total
	for kind: String in KINDS:
		if kind == GROAN and not groan_on:
			continue
		var weight: float = float(kinds.get(kind, 0))
		if weight <= 0.0:
			continue
		if at < weight:
			return kind
		at -= weight
	return ""


## The backpack of the game with this seed: `present` (it is by the trail at all) and `recloses` (once she has opened it and gone, it is found closed again), from numbers of its own (the
## plan's draws are not touched).
static func backpack_for(seed_value: int) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value * 92821 + 6151
	var present: bool = rng.randf() < BACKPACK_CHANCE
	var recloses: bool = rng.randf() < BACKPACK_RECLOSE_CHANCE
	return {"present": present, "recloses": present and recloses}


## The fixed scene `point` (x, z) is too near (its name), or "".
static func near_scene(point: Vector2) -> String:
	for entry: Array in SCENES:
		if point.distance_to(entry[1] as Vector2) < float(entry[2]):
			return String(entry[0])
	return ""


## The ending has been reached (the call made, the demo over): nothing more.
static func story_over() -> bool:
	return bool(SaveManager.get_state_value(STATE_SECTION, DreamFinale.KEY_DEMO_COMPLETE, false)) or bool(SaveManager.get_state_value(STATE_SECTION, DreamFinale.KEY_CALL_DONE, false))


# ============================================================
# THE RECORD
# ============================================================

## Reads the game's record (or makes one: a new seed, and what an older save had already played), and draws the plan from its seed. Called as the scene begins and whenever a game is
## started or loaded.
func reload() -> void:
	_cancel()
	var stored: Variant = SaveManager.get_state_value(STATE_SECTION, KEY_STATE, null) if SaveManager.has_active_game() else null
	if stored is Dictionary and (stored as Dictionary).has("seed"):
		record = _clean(stored as Dictionary)
	else:
		record = _fresh(_first_seed())
		_take_over_old_moments()
	walked_metres = float(record["walked"])
	clock_seconds = float(record["clock"])
	last_moment_metres = float(record["last_walked"])
	last_moment_seconds = float(record["last_clock"])
	_store()
	plan = plan_for(int(record["seed"]), groan_enabled)
	_settle = settle_seconds
	_has_last = false
	_refresh_open()
	reloaded.emit()


## For the tests and play tests: starts again from `seed_value` (negative: a random one), every spot open and nothing counted (saved at once).
func restart(seed_value: int = -1) -> void:
	_cancel()
	record = _fresh(seed_value % SEED_RANGE if seed_value >= 0 else _random_seed())
	walked_metres = 0.0
	clock_seconds = 0.0
	last_moment_metres = -1.0
	last_moment_seconds = -1.0
	_store()
	plan = plan_for(int(record["seed"]), groan_enabled)
	_refresh_open()
	reloaded.emit()


## For the tests and play tests: the spot's segment gets that spot and that moment, whatever the seed drew (not saved: a load draws the plan from the seed again). False if there is no
## such spot or kind.
func force(spot_id: String, kind: String) -> bool:
	var forced: Spot = _spots.get(spot_id) as Spot
	if forced == null or not KINDS.has(kind):
		return false
	plan[forced.segment] = {"spot": spot_id, "kind": kind}
	_refresh_open()
	return true


## The seed of this game's plan.
func plan_seed() -> int:
	return int(record.get("seed", -1))


## This game's backpack (`backpack_for` its seed; nothing without a record).
func backpack() -> Dictionary:
	if record.is_empty():
		return {"present": false, "recloses": false}
	return backpack_for(plan_seed())


## What became of a spot: "played:<kind>", "passed", "declined:<why>", "legacy" (an older save's moment), or "" (open).
func outcome(spot_id: String) -> String:
	return str((record.get("spots", {}) as Dictionary).get(spot_id, ""))


func is_spent(spot_id: String) -> bool:
	return (record.get("spots", {}) as Dictionary).has(spot_id)


## A spot (the tests walk its route with it), or null.
func spot(spot_id: String) -> Spot:
	return _spots.get(spot_id) as Spot


## True while one of its moments is on (armed, waiting for its quiet, or sounding).
func is_busy() -> bool:
	return _active != null


## The plan and what became of it, for the developer console (plain text, one line a segment).
func describe() -> String:
	var lines: PackedStringArray = PackedStringArray()
	var kinds: Dictionary = record.get("kinds", {})
	lines.append("Forest director: seed %d (groan %s). Walked %.0f m, %.0f s. Played %d of %d: footsteps %d, flash %d, groan %d, animal %d (at most %d of each)." % [plan_seed(),
		"on" if groan_enabled else "off", walked_metres, clock_seconds, int(record.get("played", 0)), max_events, int(kinds.get(FOOTSTEPS, 0)), int(kinds.get(FLASH, 0)),
		int(kinds.get(GROAN, 0)), int(kinds.get(ANIMAL, 0)), max_per_kind])
	var bag: Dictionary = backpack()
	lines.append("Backpack: %s." % ("by the overlook's approach%s" % (" (closes itself once)" if bool(bag["recloses"]) else "") if bool(bag["present"]) else "not in this game"))
	if last_moment_seconds >= 0.0:
		var gap: Vector2 = _gap(int(record.get("played", 0)))
		lines.append("Next moment not before %.0f s and %.0f m." % [last_moment_seconds + gap.x, last_moment_metres + gap.y])
	var shown: Array[String] = []
	for entry: Array in SEGMENTS:
		var segment: String = entry[0]
		var head: String = "  %s (%d%%): " % [segment, roundi(float(entry[1]) * 100.0)]
		var step: Dictionary = plan.get(segment, {})
		if step.is_empty():
			lines.append(head + "quiet")
			continue
		var id: String = String(step["spot"])
		var data: Spot = _spots.get(id) as Spot
		shown.append(id)
		var state: String = outcome(id)
		if state == "":
			state = "now" if _active == data else "waiting"
		lines.append(head + "%s at %s (%s, %.0f to %.0f m): %s" % [step["kind"], id, data.route if data != null else "?", data.start if data != null else 0.0,
			data.finish if data != null else 0.0, state])
	for id: Variant in (record.get("spots", {}) as Dictionary).keys():
		if not shown.has(str(id)):
			lines.append("  %s: %s" % [str(id), outcome(str(id))])
	return "\n".join(lines)


func _fresh(seed_value: int) -> Dictionary:
	return {"version": STATE_VERSION, "seed": seed_value, "spots": {}, "played": 0, "kinds": {FOOTSTEPS: 0, FLASH: 0, GROAN: 0, ANIMAL: 0}, "walked": 0.0, "clock": 0.0,
		"last_walked": -1.0, "last_clock": -1.0}


## A stored record with every value of the right type (a save's numbers come back as floats).
func _clean(stored: Dictionary) -> Dictionary:
	var clean: Dictionary = _fresh(absi(int(stored.get("seed", 0))) % SEED_RANGE)
	var spots: Variant = stored.get("spots", {})
	if spots is Dictionary:
		for id: Variant in (spots as Dictionary).keys():
			(clean["spots"] as Dictionary)[str(id)] = str((spots as Dictionary)[id])
	clean["played"] = int(stored.get("played", 0))
	var kinds: Variant = stored.get("kinds", {})
	if kinds is Dictionary:
		for kind: String in KINDS:
			(clean["kinds"] as Dictionary)[kind] = int((kinds as Dictionary).get(kind, 0))
	for key: String in ["walked", "clock", "last_walked", "last_clock"]:
		clean[key] = float(stored.get(key, clean[key]))
	return clean


## An older save's moments (written by the moments themselves, before the director): each spends its spot and counts as played (the keys are left as they are).
func _take_over_old_moments() -> void:
	for old: Array in [[TrailFollowSteps.KEY_DONE, "north_first_bend", FOOTSTEPS], [TrailFarShutter.KEY_DONE, "north_tower_rise", FLASH]]:
		if not bool(SaveManager.get_state_value(STATE_SECTION, old[0], false)):
			continue
		(record["spots"] as Dictionary)[String(old[1])] = "legacy"
		record["played"] = int(record["played"]) + 1
		var kinds: Dictionary = record["kinds"]
		kinds[old[2]] = int(kinds.get(old[2], 0)) + 1


## Into the game's state (nothing without a game).
func _store() -> void:
	_since_store = 0.0
	if record.is_empty():
		return
	record["walked"] = walked_metres
	record["clock"] = clock_seconds
	record["last_walked"] = last_moment_metres
	record["last_clock"] = last_moment_seconds
	if SaveManager.has_active_game():
		SaveManager.set_state_value(STATE_SECTION, KEY_STATE, record.duplicate(true))


func _first_seed() -> int:
	if fixed_seed >= 0:
		return fixed_seed % SEED_RANGE
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("forest_seed=") and argument.get_slice("=", 1).is_valid_int():
			return absi(int(argument.get_slice("=", 1))) % SEED_RANGE
	return _random_seed()


static func _random_seed() -> int:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	return int(rng.randi() % SEED_RANGE)


## The least time and walking before moment `index` + 1 (drawn from the seed, the same for a loaded game).
func _gap(index: int) -> Vector2:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = plan_seed() * 7919 + (index + 1) * 104729
	return Vector2(lerpf(gap_seconds_min, gap_seconds_max, rng.randf()), lerpf(gap_metres_min, gap_metres_max, rng.randf()))


func _on_slot_changed(_slot_id: int) -> void:
	reload()


# ============================================================
# WATCHING HER WALK
# ============================================================

func _build_spots() -> void:
	var routes: Dictionary = {"walk": TrailEncounter.walk_route(0.0, INF)}
	for route_name: String in ROUTES:
		routes[route_name] = PackedVector2Array(ROUTES[route_name] as Array)
	for data: Dictionary in SPOTS:
		var made: Spot = Spot.new()
		made.id = String(data["id"])
		made.segment = String(data["segment"])
		made.route = String(data["route"])
		made.start = float(data["from"])
		made.finish = float(data["to"])
		made.kinds = data["kinds"] as Dictionary
		made.needs = String(data["needs"])
		made.groan_at = data.get("groan", Vector2.ZERO) as Vector2
		made.flash_from = data.get("flash_from", Vector3.ZERO) as Vector3
		made.flash_aim = data.get("flash_aim", Vector3.ZERO) as Vector3
		for crossing: Variant in data.get("cross", []):
			made.crossings.append(crossing as Vector3)
		made.corridor = walk_corridor if made.route == "walk" else trail_corridor
		var line: PackedVector2Array = routes.get(made.route, PackedVector2Array())
		var arcs: PackedFloat32Array = PackedFloat32Array()
		arcs.resize(line.size())
		var length: float = 0.0
		for i: int in line.size():
			if i > 0:
				length += line[i - 1].distance_to(line[i])
			arcs[i] = length
		var first: int = 0
		var last: int = line.size() - 1
		for i: int in line.size():
			if arcs[i] <= made.start - approach_metres - LEAD:
				first = i
			if arcs[i] >= made.finish + TAIL:
				last = i
				break
		made.points = line.slice(first, last + 1)
		made.arcs = arcs.slice(first, last + 1)
		_spots[made.id] = made


func _hook_moments() -> void:
	if follow_steps == null:
		follow_steps = get_node_or_null(^"../FollowSteps") as TrailFollowSteps
	if far_shutter == null:
		far_shutter = get_node_or_null(^"../FarShutter") as TrailFarShutter
	if tree_groan == null:
		tree_groan = get_node_or_null(^"../TreeGroan") as TrailTreeGroan
	if animal_crossing == null:
		animal_crossing = get_node_or_null(^"../AnimalCrossing") as TrailAnimalCrossing
	if animal_crossing != null:
		animal_crossing.began.connect(_on_animal_began)
		animal_crossing.ended.connect(_on_animal_ended)
	if follow_steps != null:
		follow_steps.step_played.connect(_on_follow_step)
		follow_steps.ended.connect(_on_follow_ended)
	if far_shutter != null:
		far_shutter.fired.connect(_on_flash_fired)
		far_shutter.ended.connect(_on_flash_ended)
	if tree_groan != null:
		tree_groan.began.connect(_on_groan_began)
		tree_groan.ended.connect(_on_groan_ended)


## The planned spots still open (a segment one of whose spots is spent has nothing more), their walks forgotten.
func _refresh_open() -> void:
	_open.clear()
	for entry: Array in SEGMENTS:
		var step: Dictionary = plan.get(entry[0], {})
		if step.is_empty():
			continue
		var planned: Spot = _spots.get(String(step["spot"])) as Spot
		if planned == null or _segment_spent(planned.segment):
			continue
		planned.walk_from = -1.0
		planned.last_arc = -INF
		planned.inside = false
		_open.append(planned)
	set_process(not _open.is_empty())


func _segment_spent(segment: String) -> bool:
	for data: Dictionary in SPOTS:
		if String(data["segment"]) == segment and is_spent(String(data["id"])):
			return true
	return false


func _look(elapsed: float) -> void:
	if _player == null or not is_instance_valid(_player) or not _player.is_inside_tree():
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
	if _player == null:
		_has_last = false
		return

	var position: Vector3 = _player.global_position
	var flat: Vector2 = Vector2(position.x, position.z)
	var jumped: bool = _has_last and position.distance_to(_last_position) > TrailEncounter.TELEPORT_SLACK + TrailEncounter.TELEPORT_SPEED * elapsed
	var moved: float = Vector2(_last_position.x, _last_position.z).distance_to(flat) if _has_last else 0.0
	_last_position = position
	_has_last = true
	var free: bool = TrailEncounter.player_is_free(_player)
	if jumped:
		_settle = maxf(_settle, settle_seconds)
	elif free:
		walked_metres += moved

	if _active != null or _open.is_empty():
		return
	var natural: bool = free and not jumped
	var calm: bool = natural and _settle <= 0.0 and _screen_quiet() and not story_over()
	for open: Spot in _open.duplicate():
		_follow(open, flat, natural, calm)
		if _active != null:
			return


## Her walk along one open spot's route: walked into its stretch (`inside`), and the moment tried while she is there and all is quiet.
func _follow(open: Spot, flat: Vector2, natural: bool, calm: bool) -> void:
	var at: Vector2 = open.project(flat)
	if not natural or at.y > open.corridor:
		open.walk_from = -1.0
		open.inside = false
		open.last_arc = at.x
		return
	if open.walk_from < 0.0 or at.x < open.last_arc - BACK_SLACK:
		open.walk_from = at.x
		open.inside = false
	if open.last_arc < open.start and at.x >= open.start and open.start - open.walk_from >= approach_metres:
		open.inside = true
	open.last_arc = at.x
	if open.inside and (at.x > open.finish or (_kind_of(open) == FLASH and at.x > open.start + FLASH_LATE)):
		open.inside = false
	if open.inside and calm:
		_try(open, flat)


func _kind_of(open: Spot) -> String:
	return String((plan.get(open.segment, {}) as Dictionary).get("kind", ""))


## She is in the stretch and all is quiet: the story, then the game's share and spacing (too soon: let go for good), then the moment.
func _try(open: Spot, flat: Vector2) -> void:
	var kind: String = _kind_of(open)
	if not _story_allows(open, kind) or not _can_play(kind) or near_scene(flat) != "":
		open.inside = false
		return
	var refusal: String = _pacing_refusal(kind)
	if refusal != "":
		_spend(open, "declined:" + refusal, "")
		return
	_begin(open, kind)


func _story_allows(open: Spot, kind: String) -> bool:
	match open.needs:
		"first_walk_to_a":
			if not TrailFollowSteps.first_walk_to_a():
				return false
		"leaving_a":
			if ClearingSites.story_layout_for_flags() != &"" or not ClearingSites.ready_to_leave_a():
				return false
	return kind != FLASH or TrailFarShutter.story_allows()


func _can_play(kind: String) -> bool:
	match kind:
		FOOTSTEPS:
			return follow_steps != null and not follow_steps.playing
		FLASH:
			return far_shutter != null and not far_shutter.playing and far_shutter.is_inside_tree()
		GROAN:
			return groan_enabled and tree_groan != null and not tree_groan.playing
		ANIMAL:
			return animal_crossing != null and not animal_crossing.playing
	return false


## Why the game's share or spacing says no now ("" if it does not).
func _pacing_refusal(kind: String) -> String:
	if int(record["played"]) >= max_events:
		return "cap"
	if int((record["kinds"] as Dictionary).get(kind, 0)) >= max_per_kind:
		return "kind_cap"
	if last_moment_seconds >= 0.0:
		var gap: Vector2 = _gap(int(record["played"]))
		if clock_seconds - last_moment_seconds < gap.x:
			return "too_soon"
		if walked_metres - last_moment_metres < gap.y:
			return "too_near"
	return ""


## A caption on the screen (a line, a recording, a dialogue) or a scene's cover fading in or out: not now.
func _screen_quiet() -> bool:
	var captions: Node = get_node_or_null(^"/root/CaptionManager")
	var panel: CanvasItem = captions.get("panel") as CanvasItem if captions != null else null
	if panel != null and panel.visible:
		return false
	var transition: Node = get_node_or_null(^"/root/SceneTransition")
	if transition != null and transition.has_method(&"is_cover_visible") and bool(transition.call(&"is_cover_visible")):
		return false
	return true


# ============================================================
# THE MOMENTS
# ============================================================

func _begin(open: Spot, kind: String) -> void:
	_active = open
	_active_kind = kind
	open.inside = false
	var started: bool = false
	match kind:
		FOOTSTEPS:
			started = follow_steps.arm_on(open.points, open.start - open.arcs[0], open.finish - open.arcs[0])
		FLASH:
			far_shutter.fire_from(open.flash_from, open.flash_aim)
			started = far_shutter.playing
		GROAN:
			started = tree_groan.play_at(open.groan_at)
		ANIMAL:
			var crossings: Array[Vector3] = []
			for crossing: Vector3 in open.crossings:
				crossings.append(Vector3(crossing.x - open.arcs[0], crossing.y, crossing.z))
			started = animal_crossing.run_on(open.points, open.start - open.arcs[0], open.finish - open.arcs[0], crossings, _variant(open.id))
	if not started and _active == open:
		_active = null
		_active_kind = ""


## Heard or seen: its spot is spent, it counts, and the spacing starts from now.
func _played(kind: String) -> void:
	if _active == null or is_spent(_active.id):
		return
	_spend(_active, "played:" + kind, kind)


func _spend(open: Spot, result: String, played_kind: String) -> void:
	(record["spots"] as Dictionary)[open.id] = result
	if played_kind != "":
		record["played"] = int(record["played"]) + 1
		var kinds: Dictionary = record["kinds"]
		kinds[played_kind] = int(kinds.get(played_kind, 0)) + 1
		last_moment_seconds = clock_seconds
		last_moment_metres = walked_metres
	open.inside = false
	_open.erase(open)
	_store()
	if _open.is_empty() and _active == null:
		set_process(false)


## Its moment is over: free for the next.
func _release() -> void:
	_active = null
	_active_kind = ""
	if _open.is_empty():
		set_process(false)


## A moment stopped without being counted (a game started or loaded meanwhile).
func _cancel() -> void:
	var was: String = _active_kind
	_active = null
	_active_kind = ""
	match was:
		FOOTSTEPS:
			if follow_steps != null and follow_steps.playing:
				follow_steps._disarm(&"interrupted")
		FLASH:
			if far_shutter != null and far_shutter.playing:
				far_shutter._end()
		ANIMAL:
			if animal_crossing != null and animal_crossing.playing:
				animal_crossing.stop(&"interrupted")


## The same small choices (which side, a pause) for the same seed and spot, a loaded game included.
func _variant(spot_id: String) -> int:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = plan_seed() * 7907 + spot_id.length() * 104723 + spot_id.unicode_at(spot_id.length() - 1)
	return int(rng.randi() % 1000000)


func _on_follow_step(_at: Vector3, _final: bool) -> void:
	if _active_kind == FOOTSTEPS:
		_played(FOOTSTEPS)


func _on_follow_ended(reason: StringName) -> void:
	if _active_kind != FOOTSTEPS or _active == null:
		return
	if reason == &"passed" and not is_spent(_active.id):
		# Armed, and she never stopped on the stretch: let go (it never plays somewhere else instead).
		_spend(_active, "passed", "")
	# (Heard: spent by its first step. Interrupted before a step (she was moved): its spot stays open.)
	_release()


func _on_flash_fired() -> void:
	if _active_kind == FLASH:
		_played(FLASH)


func _on_flash_ended(_reason: StringName) -> void:
	if _active_kind == FLASH:
		_release()


func _on_groan_began() -> void:
	if _active_kind == GROAN:
		_played(GROAN)


func _on_groan_ended(_reason: StringName) -> void:
	if _active_kind == GROAN:
		_release()


func _on_animal_began() -> void:
	if _active_kind == ANIMAL:
		_played(ANIMAL)


func _on_animal_ended(reason: StringName) -> void:
	if _active_kind != ANIMAL or _active == null:
		return
	if reason == &"passed" and not is_spent(_active.id):
		# Waited on its stretch and she never walked it facing on with her light: let go (it never runs somewhere else instead).
		_spend(_active, "passed", "")
	# (Begun: spent as its rustle started. Cut off before that (she was moved): its spot stays open.)
	_release()
