extends Node3D
class_name TrailEncounter

## One of the small, optional moments on the forest's trails (`trail_encounters.tscn`: `TrailFollowSteps`, `TrailFarShutter`, `TrailTreeGroan`): what they share.
##
## **Directed (the game's way since 2026-12-10).** With `directed` on, a moment never looks for a line of its own and keeps no key: the scene's `ForestDirector` decides whether, where and
## when it happens (its own call: `TrailFollowSteps.arm_on`, `TrailFarShutter.fire_from`, `TrailTreeGroan.play_at`) and records what became of it; the moment still makes its own sound and
## light and tidies them away, and it does nothing at all between two of its turns (no polling). What follows is how a moment works on its own (`directed` off).
##
## **Once.** Each plays at most once in a game. Its key (`done_key`, in the story state's `puzzles` section, as the camp's watcher keeps its own) is written the moment it starts and goes into
## the save with everything else: a game saved during it or after it never plays it again. A moment that must have been heard first (`mark_on_begin` false) writes it itself, once it has.
## **Only by walking there.** Each waits for the player to WALK across its line (`trigger_arc` along its trail's middle line, `trail`), in the trail's direction, having walked at least
## `min_approach` toward it on the trail first, all of it without a break. A moment met from either side also has `return_arc`, crossed the same way walking the other way
## along the trail. A teleport (the developer console, a scene placing her, a game loaded there) is never a walk: nothing happens in the moment she arrives anywhere, and walking back over
## the line does nothing. Nothing is counted while something else has the player (`player_is_free`: a cinematic or its camera, a guided
## walk, a dialogue, a held view, a full-screen view, an item or the map held up to look at).
## **Cheap.** The player is looked at every `POLL_SECONDS` (one point against a few dozen segments); a moment does work every frame only while it is playing (`_tick`).
## **Tidy.** Every sound and light a moment makes is its own child, so nothing outlives the scene.

const STATE_SECTION: StringName = &"puzzles"
## How often the player is looked at while a moment waits.
const POLL_SECONDS: float = 0.1
## A move between two looks longer than `TELEPORT_SLACK` plus `TELEPORT_SPEED` times the time between them is not a walk (her brisk walk is 2.3 units a second; a frame's hitch is allowed for).
const TELEPORT_SLACK: float = 1.0
const TELEPORT_SPEED: float = 4.0
## The story's walk line (`ClearingSites`' build data: x and z from the wagon's door to the tower), for the moments on the North Trail.
const ROUTE_PATH: String = "res://scenes/environment/clearing_sites.json"

## Played by a `ForestDirector` (see above): no line of its own, no key.
@export var directed: bool = false
## The key it is saved under.
@export var done_key: StringName = &""
## The trail's middle line (x, z), in the direction the moment is walked. The North Trail's moments take theirs from the story's walk line (`walk_route`).
@export var trail: PackedVector2Array = PackedVector2Array()
## How far from the middle line (each way) she may be and still be on the trail.
@export var corridor: float = 3.0
## How far toward the line she must have walked along the trail, without a break, for crossing it to count.
@export var min_approach: float = 2.0

## Where the line is along `trail` (each moment sets it in `_ready`, from its own point).
var trigger_arc: float = 0.0
## A second line, for a moment met from either side: crossed walking DOWN the trail (toward its start), after `min_approach` of walking that way. Negative: none (the moment is met one way).
var return_arc: float = -1.0
## Whether the key is written as the moment begins (true), or by the moment itself once it has played (only once it has been heard, say).
var mark_on_begin: bool = true
## The trail's length at each of its points.
var arcs: PackedFloat32Array = PackedFloat32Array()
## True while a moment is playing (`_tick` runs every frame then).
var playing: bool = false

static var _route_cache: PackedVector2Array = PackedVector2Array()

var _player: Node3D = null
var _poll: float = 0.0
var _last_position: Vector3 = Vector3.ZERO
var _has_last: bool = false
## Where (along the trail) her present unbroken walk toward the line began; negative while she is not walking toward it.
var _approach_from: float = -1.0
## The same for `return_arc`, walked toward from above it.
var _return_from: float = -1.0
var _last_arc: float = -INF
var _terrain_node: Terrain3D = null


func _ready() -> void:
	if Engine.is_editor_hint():
		set_process(false)
		return
	set_trail(trail)
	if directed:
		# (Idle until the director gives it a turn: each turn switches processing on and its end switches it off.)
		set_process(false)


## Sets the trail's middle line (and its lengths).
func set_trail(points: PackedVector2Array) -> void:
	trail = points
	arcs.resize(trail.size())
	var length: float = 0.0
	for i: int in trail.size():
		if i > 0:
			length += trail[i - 1].distance_to(trail[i])
		arcs[i] = length


func _process(delta: float) -> void:
	if playing:
		_tick(delta)
		return
	if directed:
		return

	_poll += delta
	if _poll < POLL_SECONDS:
		return
	var elapsed: float = _poll
	_poll = 0.0
	_look(elapsed)


# ============================================================
# WHAT EACH MOMENT GIVES
# ============================================================

## Whether the story is where this moment belongs (its own key aside).
func _eligible() -> bool:
	return true


## Every look at the player while it waits, whatever it decides (the follower's steps record her trail here).
func _on_poll(_position: Vector3, _at: Vector2) -> void:
	pass


## She has walked across the line: the moment begins (its key is already written, unless `mark_on_begin` is false).
func _begin() -> void:
	pass


## Every frame while `playing`.
func _tick(_delta: float) -> void:
	pass


# ============================================================
# THE LINE
# ============================================================

## Whether its key says it has played (never, when directed: the director keeps that record).
func is_done() -> bool:
	if directed or done_key == &"":
		return false
	return bool(SaveManager.get_state_value(STATE_SECTION, done_key, false))


func mark_done() -> void:
	if directed or done_key == &"":
		return
	SaveManager.set_state_value(STATE_SECTION, done_key, true)


func _look(elapsed: float) -> void:
	if is_done():
		set_process(false)
		return

	var player: Node3D = find_player()
	if player == null:
		_has_last = false
		_approach_from = -1.0
		_return_from = -1.0
		return

	var player_at: Vector3 = player.global_position
	var jumped: bool = _has_last and player_at.distance_to(_last_position) > TELEPORT_SLACK + TELEPORT_SPEED * elapsed
	_last_position = player_at
	_has_last = true
	var at: Vector2 = project(Vector2(player_at.x, player_at.z))
	_on_poll(player_at, at)
	if is_done():
		set_process(false)
		return

	if jumped or at.y > corridor or not player_is_free(player) or not _eligible():
		_approach_from = -1.0
		_return_from = -1.0
		_last_arc = at.x
		return

	var crossed: bool = false
	if at.x < trigger_arc:
		_approach_from = at.x if _approach_from < 0.0 else minf(_approach_from, at.x)
	else:
		crossed = _approach_from >= 0.0 and _last_arc < trigger_arc and trigger_arc - _approach_from >= min_approach
		_approach_from = -1.0

	if return_arc >= 0.0 and not crossed:
		if at.x > return_arc:
			_return_from = at.x if _return_from < 0.0 else maxf(_return_from, at.x)
		else:
			crossed = _return_from >= 0.0 and _last_arc > return_arc and _return_from - return_arc >= min_approach
			_return_from = -1.0

	_last_arc = at.x
	if crossed:
		if mark_on_begin:
			mark_done()
		_begin()


## Where `point` (x, z) is on the trail: x its distance along the trail, y how far it is from the middle line.
func project(point: Vector2) -> Vector2:
	var best: Vector2 = Vector2(0.0, INF)
	for i: int in range(trail.size() - 1):
		var a: Vector2 = trail[i]
		var ab: Vector2 = trail[i + 1] - a
		var length_sq: float = ab.length_squared()
		var t: float = clampf((point - a).dot(ab) / length_sq, 0.0, 1.0) if length_sq > 0.0 else 0.0
		var distance: float = point.distance_to(a + ab * t)
		if distance < best.y:
			best = Vector2(arcs[i] + t * sqrt(length_sq), distance)
	return best


## The point of the trail's middle line `arc` along it (held at its ends).
func point_at(arc: float) -> Vector2:
	if trail.is_empty():
		return Vector2.ZERO
	for i: int in range(trail.size() - 1):
		if arc <= arcs[i + 1]:
			var span: float = arcs[i + 1] - arcs[i]
			return trail[i].lerp(trail[i + 1], clampf((arc - arcs[i]) / span, 0.0, 1.0) if span > 0.0 else 0.0)
	return trail[trail.size() - 1]


## The story's walk line between two distances along it (from `ROUTE_PATH`, read once), with a point either side.
static func walk_route(from_arc: float, to_arc: float) -> PackedVector2Array:
	if _route_cache.is_empty() and FileAccess.file_exists(ROUTE_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROUTE_PATH))
		if parsed is Dictionary:
			var flat: Array = ((parsed as Dictionary).get("route", {}) as Dictionary).get("walk", [])
			for i: int in range(0, flat.size() - 1, 2):
				_route_cache.append(Vector2(float(flat[i]), float(flat[i + 1])))

	var points: PackedVector2Array = PackedVector2Array()
	var length: float = 0.0
	for i: int in _route_cache.size():
		if i > 0:
			length += _route_cache[i - 1].distance_to(_route_cache[i])
		var next: float = length + (_route_cache[i].distance_to(_route_cache[i + 1]) if i + 1 < _route_cache.size() else 0.0)
		if next >= from_arc and length <= to_arc:
			points.append(_route_cache[i])
		elif length > to_arc:
			points.append(_route_cache[i])
			break
	return points


# ============================================================
# THE PLAYER AND THE GROUND
# ============================================================

func find_player() -> Node3D:
	if _player == null or not is_instance_valid(_player) or not _player.is_inside_tree():
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
	return _player


## False while anything else has the player: a cinematic (its camera or a freeze), a guided walk, a dialogue, a view held on something, a full-screen view, a seat, or something held up to
## look at (an item turned in the hands, or the map: `PlayerInspectController.is_open`).
static func player_is_free(player: Node) -> bool:
	if player == null or not player.is_inside_tree():
		return false
	for flag: String in ["view_locked", "cutscene_frozen", "dialogue_frozen", "modal_ui_open", "movement_held"]:
		if bool(player.get(flag)):
			return false
	var inspect: PlayerInspectController = player.get("inspect_controller") as PlayerInspectController
	if inspect != null and inspect.is_open():
		return false
	var movement: PlayerMovementController = player.get("movement_controller") as PlayerMovementController
	return movement != null and not movement.cutscene_camera_controlled and not movement.is_guided_walking()


## The ground's height under `point` (x, z); `fallback` where there is no terrain.
func ground_at(point: Vector2, fallback: float) -> float:
	var terrain: Terrain3D = _terrain()
	if terrain == null or terrain.data == null:
		return fallback
	var height: float = terrain.data.get_height(Vector3(point.x, 0.0, point.y))
	return fallback if is_nan(height) else height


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
