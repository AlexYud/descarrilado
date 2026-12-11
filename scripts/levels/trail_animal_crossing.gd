extends TrailEncounter
class_name TrailAnimalCrossing

## A small animal crossing the trail ahead of her in the torch's beam: a rustle in the cover at one side, a tapiti (the forest's small, dark wild rabbit) bounding out and across,
## sometimes stopping dead in the light for a moment, and gone into the cover on the other side with another rustle. A false alarm, and nothing more: no sting, no figure, no camera,
## nothing said; it never touches her or stands in her way (no collision), and nothing of it is left once it has gone.
##
## **Directed only** (`ForestDirector`, kind `animal`). The director gives it a stretch of one of the long trails (`run_on`) with that stretch's crossings (lines across the trail from
## cover to cover, clear of trunks and stones either way, chosen against the terrain's plants: the director's `SPOTS`) and a number of its own (`variant`: which crossing it waits for,
## which side it comes from, whether it stops), the same for a seed and a spot.
## **When.** Armed, it waits for her: on the trail and free (`player_is_free`), not walking back down it, her torch on, and the crossing well inside its beam (`beam_margin_degrees`),
## `lead_walk` metres ahead of her (`lead_run` when she runs). A crossing she is already too near is skipped for the next; off the stretch, or past its last crossing, it is over unseen
## (`ended(&"passed")`).
## **The run.** The rustle starts in the cover (`began`: the moment is spent), it comes out `emerge_delay` later and bounds across at `run_speed` (a half-bound: hind feet, flight,
## fore feet, the hind feet swung past them), its paws pattering on the leaves, and runs `exit_depth` on into the far cover, where it is hidden and freed; the far rustle fades;
## `ended(&"done")`.
## **The stop.** Some runs (`pause_chance`, drawn from the variant), and only if she is walking, still `pause_min_distance` away and her light on the place, it stops in the middle of
## the trail for `pause_seconds`, ears up, head turned toward her, breathing; it bolts at once if she comes within `pause_flee_distance` or runs.
## **Never left.** A teleport or a load while it waits ends it `&"interrupted"` (the director keeps the spot open); a teleport once it has begun hides it at once.
## **Cheap.** About twenty small parts of one material, built hidden with the rustle, shown as it comes out and freed as it ends; the material (and its shader) is made as the
## scene loads, and its sounds once, on a worker thread, then too (`PlaceholderAudio`, until recorded ones are set).

signal began
signal ended(reason: StringName)

enum State { IDLE, ARMED, RUSTLE, RUNNING, PAUSED, GONE }

# ============================================================
# WHEN
# ============================================================

## How far ahead of her (metres along the trail) the crossing is when the rustle starts: walking, and running (faster than `running_speed` units a second; her walk is 1.3, her run 2.3).
## (It starts as soon as a crossing comes within the far end of the window with the beam on it: in practice the far end. 8 m out, a tapiti in the torch is a 30-pixel smear for
## half a second; 6 m out it is seen.)
@export var lead_walk: Vector2 = Vector2(5.0, 7.0)
@export var lead_run: Vector2 = Vector2(7.5, 10.0)
@export var running_speed: float = 1.8
## How far inside the edge of the torch's beam (degrees) the crossing's middle must be (its 20-degree cone is bright only in its inner nine or so; past that a dark tapiti on
## dark ground is barely there): where it comes into the light, and where it stops.
@export var beam_margin_degrees: float = 11.0
## This far back down the trail from the stretch's start, she has left it.
@export var disarm_back: float = 6.0

# ============================================================
# THE RUN
# ============================================================

## The rustle in the cover before it comes out (seconds).
@export var emerge_delay: float = 0.45
## Its dash (units a second), reached within `burst_seconds`; the length of one bound (units); how high its body rises in a bound.
@export var run_speed: float = 3.4
@export var burst_seconds: float = 0.12
@export var bound_length: float = 0.85
@export var bound_height: float = 0.055
## How far it runs on into the far cover before it is gone (units; the crossings are checked clear for 2).
@export var exit_depth: float = 1.4
## Its size (1: a tapiti some 35 cm long).
@export var size: float = 1.0

# ============================================================
# THE STOP
# ============================================================

@export_range(0.0, 1.0) var pause_chance: float = 0.5
@export var pause_seconds: Vector2 = Vector2(0.7, 1.3)
## It stops only if she is at least this far from it as it reaches the middle (units), and bolts at once if she comes within `pause_flee_distance` or runs.
@export var pause_min_distance: float = 4.0
@export var pause_flee_distance: float = 2.6

# ============================================================
# SOUND
# ============================================================

## The rustles in the cover, and its paws on the leaf litter (made by `PlaceholderAudio` while these are empty).
@export var rustle_streams: Array[AudioStream] = []
@export var patter_streams: Array[AudioStream] = []
## Loudness `sound_unit_size` units from each (her own forest steps play unplaced at about 0 dB).
@export var rustle_volume_db: float = 0.0
@export var patter_volume_db: float = -8.0
@export var sound_unit_size: float = 3.0
@export var sound_max_distance: float = 32.0

## Its body's height over the ground as it stands (its rig's pivot), in units at `size` 1.
const BODY_HEIGHT: float = 0.105
## How long its rustles and patters last (the placeholders).
const RUSTLE_SECONDS: Array[float] = [0.75, 0.9]

const FUR_SHADER: String = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec3 back_colour : source_color = vec3(0.24, 0.14, 0.05);
uniform vec3 belly_colour : source_color = vec3(0.48, 0.37, 0.22);
uniform float fuzz = 0.55;
varying vec3 local_position;
varying float belly;
float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
void vertex() {
	local_position = VERTEX;
	vec3 world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	belly = smoothstep(-0.15, -0.65, world_normal.y);
}
void fragment() {
	// The coat: dark brown, the hairs' tips lighter here and there (agouti), a paler belly; soft at the edges.
	float n = noise(local_position * 9.0) * 0.6 + noise(local_position * 23.0) * 0.4;
	vec3 coat = mix(back_colour, belly_colour, belly);
	ALBEDO = coat * (0.78 + 0.44 * n);
	ROUGHNESS = 0.93;
	SPECULAR = 0.25;
	RIM = fuzz;
	RIM_TINT = 0.6;
}
"""

## Its look, made once as the scene loads (the shader is compiled then, never on the frame it comes out).
static var _fur_shader: Shader = null
static var _fur: ShaderMaterial = null
static var _eye: StandardMaterial3D = null
static var _ball: SphereMesh = null
static var _eye_ball: SphereMesh = null
## The placeholder sounds, made once on a worker thread as the scene loads (each rustle takes some 20 ms to make: never on a frame of hers).
static var _made_rustles: Array[AudioStream] = []
static var _made_patters: Array[AudioStream] = []
static var _sound_task: int = -1
static var _sounds_made: bool = false

var state: State = State.IDLE
## The crossing it took (x: metres along its trail; y, z: its reach to the trail's right and left) and the side it came from; whether it will stop, and whether it did.
var crossing: Vector3 = Vector3.ZERO
var from_right: bool = true
var will_pause: bool = false
var paused: bool = false
## The animal while it is out (null otherwise; the tests follow it).
var animal: Node3D = null

var _end_arc: float = 0.0
var _crossings: Array[Vector3] = []
var _prefer: int = 0
var _pause_hold: float = 1.0
var _clock: float = 0.0
var _state_clock: float = 0.0
var _middle: Vector2 = Vector2.ZERO
var _direction: Vector2 = Vector2.RIGHT
var _s: float = 0.0
var _s_start: float = 0.0
var _s_cover_far: float = 0.0
var _s_end: float = 0.0
var _pause_s: float = 0.0
var _pause_left: float = 0.0
var _speed: float = 0.0
var _phase: float = 0.0
var _far_rustled: bool = false
var _gone_at: float = 0.0
var _patter_index: int = 0
var _sounds: Array[AudioStreamPlayer3D] = []
var _rustles: Array[AudioStream] = []
var _patters: Array[AudioStream] = []
var _ground_y: float = 0.0

var _body: Node3D = null
var _chest: Node3D = null
var _head: Node3D = null
var _ears: Array[Node3D] = []
var _hips: Array[Node3D] = []
var _hocks: Array[Node3D] = []
var _shoulders: Array[Node3D] = []


func _ready() -> void:
	super._ready()
	# (It never looks for a line of its own: the director gives it its turns.)
	set_process(false)
	if Engine.is_editor_hint():
		return
	_prepare_look()
	if rustle_streams.is_empty() or patter_streams.is_empty():
		_prepare_placeholders()


func _exit_tree() -> void:
	_clear()
	# (A worker's task is always waited for: never left running past the scene.)
	if _sound_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_sound_task)
		_sound_task = -1
		_sounds_made = true


# ============================================================
# THE DIRECTOR'S CALL
# ============================================================

## Armed by the director on a stretch: `points` the trail's middle line there (x, z, in the direction she walks it), from `from_arc` to `to_arc` along it; `crossings` where it may
## cross (x: metres along `points`; y, z: how far its run reaches to the trail's right and left); `variant` its small choices. Returns whether it is armed (not without the player or a
## crossing).
func run_on(points: PackedVector2Array, from_arc: float, to_arc: float, crossings: Array[Vector3], variant: int) -> bool:
	if playing or crossings.is_empty() or points.size() < 2:
		return false
	var player: Node3D = find_player()
	if player == null or player.get("movement_controller") == null:
		return false
	set_trail(points)
	trigger_arc = from_arc
	_end_arc = to_arc
	_crossings = crossings.duplicate()
	_crossings.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = variant
	_prefer = rng.randi_range(0, _crossings.size() - 1)
	from_right = rng.randf() < 0.5
	will_pause = rng.randf() < pause_chance
	_pause_hold = lerpf(pause_seconds.x, pause_seconds.y, rng.randf())
	paused = false
	_rustles.clear()
	_patters.clear()
	_prepare_placeholders()
	state = State.ARMED
	playing = true
	_clock = 0.0
	_last_position = player.global_position
	set_process(true)
	return true


## Ends it now (the director's, when a game is started or loaded): hidden, silent, `ended(reason)`.
func stop(reason: StringName = &"interrupted") -> void:
	if playing:
		_finish(reason)


# ============================================================
# EVERY FRAME WHILE IT IS ON
# ============================================================

func _tick(delta: float) -> void:
	_clock += delta
	var player: CharacterBody3D = find_player() as CharacterBody3D
	var player_at: Vector3 = player.global_position if player != null else _last_position
	var jumped: bool = player != null and player_at.distance_to(_last_position) > TELEPORT_SLACK + TELEPORT_SPEED * delta
	_last_position = player_at
	match state:
		State.ARMED:
			_wait_for_her(player, player_at, jumped)
		State.RUSTLE, State.RUNNING, State.PAUSED:
			if player == null or jumped:
				# (Moved away in an instant: it is simply not there any more.)
				_finish(&"interrupted")
				return
			_run(delta, player, player_at)
		State.GONE:
			if _clock >= _gone_at:
				_finish(&"done")


func _wait_for_her(player: CharacterBody3D, player_at: Vector3, jumped: bool) -> void:
	if player == null or jumped:
		_finish(&"interrupted")
		return
	var at: Vector2 = project(Vector2(player_at.x, player_at.z))
	if at.x >= _end_arc + 1.0 or at.x < trigger_arc - disarm_back or at.y > corridor + 3.0:
		_finish(&"passed")
		return
	if not player_is_free(player) or at.y > corridor:
		return
	var velocity: Vector2 = Vector2(player.velocity.x, player.velocity.z)
	var lead: Vector2 = lead_run if velocity.length() > running_speed else lead_walk
	# A crossing she is already too near is let go for the next.
	while _prefer < _crossings.size() and _crossings[_prefer].x - at.x < lead.x:
		_prefer += 1
	if _prefer >= _crossings.size():
		_finish(&"passed")
		return
	var chosen: Vector3 = _crossings[_prefer]
	if chosen.x - at.x > lead.y:
		return
	var tangent: Vector2 = (point_at(at.x + 0.5) - point_at(at.x - 0.5)).normalized()
	if velocity.dot(tangent) < -0.2:
		return
	if not in_beam(player, point_at(chosen.x)):
		return
	if not _take_sounds():
		# (Its sounds are still being made: the next frame.)
		return
	_start(chosen)


## Whether `point` (x, z; a hand's height over the ground there) is well inside her torch's beam, and the torch on.
func in_beam(player: Node, point: Vector2) -> bool:
	var light: SpotLight3D = player.get("flashlight_controller") as SpotLight3D if player != null else null
	if light == null or not light.is_visible_in_tree() or not bool(light.get("flashlight_on")):
		return false
	var target: Vector3 = Vector3(point.x, ground_at(point, light.global_position.y - 1.5) + 0.15, point.y)
	var to_target: Vector3 = target - light.global_position
	if to_target.length() > light.spot_range * 0.85:
		return false
	return rad_to_deg((-light.global_basis.z).angle_to(to_target)) < light.spot_angle - beam_margin_degrees


func _start(chosen: Vector3) -> void:
	crossing = chosen
	_middle = point_at(chosen.x)
	var tangent: Vector2 = (point_at(chosen.x + 1.0) - point_at(chosen.x - 1.0)).normalized()
	# To the right of someone walking the trail (Godot's -Z ahead, +X to the right).
	var right: Vector2 = Vector2(-tangent.y, tangent.x)
	var start_reach: float = chosen.y if from_right else chosen.z
	var end_reach: float = chosen.z if from_right else chosen.y
	_direction = -right if from_right else right
	_s_start = -start_reach
	_s_cover_far = end_reach - 0.5
	_s_end = end_reach + exit_depth
	_s = _s_start
	_pause_s = clampf(0.0, _s_start + 1.0, _s_cover_far - 0.6)
	_speed = 0.0
	_phase = 0.0
	_far_rustled = false
	_patter_index = 0
	_state(State.RUSTLE)
	_sound_at(_flat(_s_start), _rustles[0], rustle_volume_db, 1.0)
	# (Made now, in the cover and hidden, and only shown as it comes out.)
	_build_animal()
	began.emit()


func _run(delta: float, player: CharacterBody3D, player_at: Vector3) -> void:
	var her: Vector2 = Vector2(player_at.x, player_at.z)
	var running: bool = Vector2(player.velocity.x, player.velocity.z).length() > running_speed
	match state:
		State.RUSTLE:
			if _clock - _state_clock < emerge_delay:
				return
			if animal != null:
				animal.visible = true
			_state(State.RUNNING)
		State.RUNNING:
			_speed = minf(run_speed, _speed + run_speed / maxf(burst_seconds, 0.01) * delta)
			var before: float = _s
			_s += _speed * delta
			if will_pause and not paused and before < _pause_s and _s >= _pause_s and not running and her.distance_to(_flat(_pause_s)) >= pause_min_distance \
					and in_beam(player, _flat(_pause_s)):
				_s = _pause_s
				paused = true
				_pause_left = _pause_hold
				_speed = 0.0
				_state(State.PAUSED)
			if not _far_rustled and _s >= _s_cover_far:
				_far_rustled = true
				_sound_at(_flat(_s_cover_far + 0.4), _rustles[1 % _rustles.size()], rustle_volume_db, 1.0)
			_advance_gait(delta)
			if _s >= _s_end:
				_hide_animal()
				_state(State.GONE)
				_gone_at = _clock + RUSTLE_SECONDS[1] + 0.1
				return
		State.PAUSED:
			_pause_left -= delta
			if _pause_left <= 0.0 or running or her.distance_to(_flat(_s)) < pause_flee_distance:
				_state(State.RUNNING)
	_pose(her)


func _state(next: State) -> void:
	state = next
	_state_clock = _clock


## The run's point `s` units along it from the crossing's middle (x, z).
func _flat(s: float) -> Vector2:
	return _middle + _direction * s


# ============================================================
# THE GAIT
# ============================================================

## The half-bound, one bound a cycle (`_phase` 0 to 1): the hind feet land (0) and push off (to 0.25), it flies (to 0.55), the fore feet land and it rolls over them (to 0.8) as the
## hind feet swing forward past them. A paw's patter as the hind feet and the fore feet land.
func _advance_gait(delta: float) -> void:
	var before: float = _phase
	_phase += _speed / maxf(bound_length, 0.05) * delta
	var landed_hind: bool = _phase >= 1.0
	var landed_fore: bool = before < 0.55 and _phase >= 0.55
	_phase = fmod(_phase, 1.0)
	if (landed_hind or landed_fore) and not _patters.is_empty():
		_patter_index = (_patter_index + 1) % _patters.size()
		_sound_at(_flat(_s), _patters[_patter_index], patter_volume_db, randf_range(0.92, 1.1), 2.0)


func _pose(her: Vector2) -> void:
	if animal == null:
		return
	var flat: Vector2 = _flat(_s)
	var ground: float = ground_at(flat, _ground_y)
	_ground_y = ground
	var ahead: float = ground_at(flat + _direction * 0.12, ground)
	var behind: float = ground_at(flat - _direction * 0.12, ground)
	var slope: float = atan2(ahead - behind, 0.24)
	var facing: Basis = Basis.looking_at(Vector3(_direction.x, 0.0, _direction.y), Vector3.UP)
	animal.global_transform = Transform3D(facing * Basis(Vector3.RIGHT, slope) * Basis.from_scale(Vector3.ONE * size), Vector3(flat.x, ground, flat.y))

	var p: float = _phase
	var moving: float = clampf(_speed / maxf(run_speed, 0.01), 0.0, 1.0)
	if state == State.PAUSED:
		# Still, gathered, head up and turned toward her, ears up; only its breathing.
		var breath: float = sin(_clock * TAU * 2.6) * 0.012
		_body.position = Vector3(0.0, BODY_HEIGHT + 0.006, 0.0)
		_body.rotation = Vector3(deg_to_rad(6.0), 0.0, 0.0)
		_body.scale = Vector3(1.0, 1.0 + breath, 1.0)
		_chest.position = Vector3(0.0, 0.0, 0.012)
		for hip: Node3D in _hips:
			hip.rotation = Vector3(deg_to_rad(30.0), 0.0, 0.0)
		for hock: Node3D in _hocks:
			hock.rotation = Vector3(deg_to_rad(-22.0), 0.0, 0.0)
		for shoulder: Node3D in _shoulders:
			shoulder.rotation = Vector3(deg_to_rad(6.0), 0.0, 0.0)
		for ear: Node3D in _ears:
			ear.rotation.x = lerp_angle(ear.rotation.x, deg_to_rad(12.0), 0.25)
		var local_her: Vector3 = animal.global_transform.affine_inverse() * Vector3(her.x, ground + 0.15, her.y)
		var turn: float = clampf(atan2(-local_her.x, -local_her.z), deg_to_rad(-55.0), deg_to_rad(55.0))
		_head.rotation = Vector3(deg_to_rad(10.0), lerp_angle(_head.rotation.y, turn, 0.2), 0.0)
		return

	# Its body rises through the flight and pitches with the bound; it stretches in the air and gathers on the ground.
	var lift: float = sin(PI * clampf((p - 0.2) / 0.4, 0.0, 1.0)) * bound_height * moving
	var pitch: float = (9.0 * sin(TAU * (p - 0.05)) - 2.0) * moving
	var stretch: float = cos(TAU * (p - 0.42))
	_body.position = Vector3(0.0, BODY_HEIGHT + lift, 0.0)
	_body.rotation = Vector3(deg_to_rad(pitch), 0.0, 0.0)
	_body.scale = Vector3.ONE
	_chest.position = Vector3(0.0, 0.0, -0.02 * stretch * moving)
	# Hind legs: on the ground they push from under the body to far back; in the air they swing forward past the fore feet.
	var hind: float = lerpf(30.0, -50.0, p / 0.25) if p < 0.25 else lerpf(-50.0, 30.0, smoothstep(0.0, 1.0, (p - 0.25) / 0.75))
	var foot: float = -0.55 * hind - (18.0 if p < 0.3 else 0.0)
	# Fore legs: reach forward, land at 0.55, sweep back under it to 0.8, then fold forward again.
	var fore: float = 0.0
	if p >= 0.55 and p < 0.8:
		fore = lerpf(40.0, -35.0, (p - 0.55) / 0.25)
	else:
		var q: float = fmod(p - 0.8 + 1.0, 1.0) / 0.75
		fore = lerpf(-35.0, 40.0, smoothstep(0.0, 1.0, q))
	for hip: Node3D in _hips:
		hip.rotation = Vector3(deg_to_rad(lerpf(20.0, hind, moving)), 0.0, 0.0)
	for hock: Node3D in _hocks:
		hock.rotation = Vector3(deg_to_rad(lerpf(-12.0, foot, moving)), 0.0, 0.0)
	for shoulder: Node3D in _shoulders:
		shoulder.rotation = Vector3(deg_to_rad(lerpf(5.0, fore, moving)), 0.0, 0.0)
	for ear: Node3D in _ears:
		ear.rotation.x = lerp_angle(ear.rotation.x, deg_to_rad(lerpf(20.0, 62.0, moving)), 0.3)
	_head.rotation = Vector3(deg_to_rad(-pitch * 0.5), lerp_angle(_head.rotation.y, 0.0, 0.3), 0.0)


# ============================================================
# THE ANIMAL
# ============================================================

## Its coat, its eyes and the two meshes it is made of (once for the game).
static func _prepare_look() -> void:
	if _fur_shader != null:
		return
	_fur_shader = Shader.new()
	_fur_shader.code = FUR_SHADER
	_fur = ShaderMaterial.new()
	_fur.shader = _fur_shader
	_eye = StandardMaterial3D.new()
	_eye.albedo_color = Color(0.02, 0.015, 0.012)
	_eye.roughness = 0.08
	_eye.metallic_specular = 1.0
	_ball = SphereMesh.new()
	_ball.radius = 0.5
	_ball.height = 1.0
	_ball.radial_segments = 14
	_ball.rings = 7
	_eye_ball = SphereMesh.new()
	_eye_ball.radius = 0.5
	_eye_ball.height = 1.0
	_eye_ball.radial_segments = 8
	_eye_ball.rings = 4


## The tapiti, built of soft ovals on a small rig (body, chest, head and ears, the long hind feet, the fore legs), facing -Z, its feet on its origin; hidden until it comes out.
func _build_animal() -> void:
	_hide_animal()
	_prepare_look()
	var fur: ShaderMaterial = _fur
	var eye: StandardMaterial3D = _eye

	animal = Node3D.new()
	animal.name = "Tapiti"
	animal.visible = false
	add_child(animal)
	_body = _pivot(animal, Vector3(0.0, BODY_HEIGHT, 0.0))
	_part(_body, Vector3(0.0, 0.006, 0.055), Vector3(0.068, 0.072, 0.086), fur)
	_part(_body, Vector3(0.0, 0.046, 0.138), Vector3(0.02, 0.018, 0.016), fur)
	_chest = _pivot(_body, Vector3.ZERO)
	_part(_chest, Vector3(0.0, -0.004, -0.046), Vector3(0.052, 0.058, 0.08), fur)
	_part(_chest, Vector3(0.0, 0.03, -0.1), Vector3(0.034, 0.038, 0.042), fur)
	_head = _pivot(_chest, Vector3(0.0, 0.05, -0.122))
	_part(_head, Vector3(0.0, 0.0, -0.028), Vector3(0.035, 0.037, 0.048), fur, Vector3(-12.0, 0.0, 0.0))
	_part(_head, Vector3(0.0, -0.013, -0.068), Vector3(0.021, 0.021, 0.026), fur)
	_ears.clear()
	_hips.clear()
	_hocks.clear()
	_shoulders.clear()
	for side: float in [-1.0, 1.0]:
		var ear: Node3D = _pivot(_head, Vector3(0.016 * side, 0.03, -0.012))
		ear.rotation = Vector3(deg_to_rad(62.0), 0.0, deg_to_rad(-10.0 * side))
		_part(ear, Vector3(0.0, 0.038, 0.0), Vector3(0.011, 0.04, 0.019), fur)
		_ears.append(ear)
		var glint: MeshInstance3D = MeshInstance3D.new()
		glint.mesh = _eye_ball
		glint.material_override = eye
		glint.position = Vector3(0.026 * side, 0.009, -0.046)
		glint.scale = Vector3.ONE * 0.013
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_head.add_child(glint)
		var hip: Node3D = _pivot(_body, Vector3(0.042 * side, -0.005, 0.065))
		_part(hip, Vector3(0.0, -0.03, 0.0), Vector3(0.026, 0.05, 0.045), fur)
		_hips.append(hip)
		var hock: Node3D = _pivot(hip, Vector3(0.0, -0.075, 0.01))
		_part(hock, Vector3(0.0, -0.006, -0.03), Vector3(0.014, 0.011, 0.05), fur)
		_hocks.append(hock)
		var shoulder: Node3D = _pivot(_chest, Vector3(0.026 * side, -0.02, -0.075))
		_part(shoulder, Vector3(0.0, -0.04, 0.0), Vector3(0.01, 0.045, 0.011), fur)
		_part(shoulder, Vector3(0.0, -0.083, -0.006), Vector3(0.01, 0.007, 0.014), fur)
		_shoulders.append(shoulder)
	_ground_y = ground_at(_flat(_s), _last_position.y - 1.0)
	_pose(Vector2.ZERO)


func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.position = at
	parent.add_child(pivot)
	return pivot


## One soft oval of the body: centre `at`, half-sizes `radii` (units), turned `degrees`.
func _part(parent: Node3D, at: Vector3, radii: Vector3, material: Material, degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = _ball
	part.material_override = material
	part.position = at
	part.rotation_degrees = degrees
	part.scale = radii * 2.0
	parent.add_child(part)
	return part


func _hide_animal() -> void:
	if animal != null:
		animal.queue_free()
	animal = null
	_body = null
	_chest = null
	_head = null


# ============================================================
# SOUND
# ============================================================

## Its sounds for this run: the recorded ones where they are set, else the placeholders (false while those are still being made).
func _take_sounds() -> bool:
	if not _rustles.is_empty() and not _patters.is_empty():
		return true
	if (rustle_streams.is_empty() or patter_streams.is_empty()) and not placeholders_ready():
		return false
	_rustles = rustle_streams.duplicate() if not rustle_streams.is_empty() else _made_rustles.duplicate()
	_patters = patter_streams.duplicate() if not patter_streams.is_empty() else _made_patters.duplicate()
	return true


## Starts making the placeholder sounds on a worker thread (once for the game).
static func _prepare_placeholders() -> void:
	if _sounds_made or _sound_task >= 0:
		return
	_sound_task = WorkerThreadPool.add_task(func() -> void: TrailAnimalCrossing._make_placeholders(), false, "Trail animal sounds")


## Whether the placeholder sounds are made (the worker's task is let go once they are).
static func placeholders_ready() -> bool:
	if _sounds_made:
		return true
	if _sound_task < 0:
		_prepare_placeholders()
		return false
	if not WorkerThreadPool.is_task_completed(_sound_task):
		return false
	WorkerThreadPool.wait_for_task_completion(_sound_task)
	_sound_task = -1
	_sounds_made = true
	return true


## (On the worker thread: nothing of the scene is touched; the lists are handed over whole at the end.)
static func _make_placeholders() -> void:
	var rustles: Array[AudioStream] = []
	for i: int in RUSTLE_SECONDS.size():
		rustles.append(PlaceholderAudio.make_leaf_rustle(RUSTLE_SECONDS[i], 7101 + i * 13))
	var patters: Array[AudioStream] = []
	for i: int in 4:
		patters.append(PlaceholderAudio.make_leaf_patter(5203 + i * 29))
	_made_rustles = rustles
	_made_patters = patters


## A sound of its own at `point` (x, z), on the ground there; freed when it has played.
func _sound_at(point: Vector2, stream: AudioStream, volume_db: float, pitch: float, unit_size: float = -1.0) -> void:
	if stream == null:
		return
	var sound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	sound.stream = stream
	sound.volume_db = volume_db
	sound.pitch_scale = pitch
	sound.unit_size = sound_unit_size if unit_size <= 0.0 else unit_size
	sound.max_distance = sound_max_distance
	sound.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(sound)
	sound.global_position = Vector3(point.x, ground_at(point, _last_position.y - 1.0) + 0.12, point.y)
	sound.finished.connect(_on_sound_finished.bind(sound))
	_sounds.append(sound)
	sound.play()


func _on_sound_finished(sound: AudioStreamPlayer3D) -> void:
	_sounds.erase(sound)
	if is_instance_valid(sound):
		sound.queue_free()


# ============================================================
# THE END
# ============================================================

func _finish(reason: StringName) -> void:
	_clear()
	ended.emit(reason)


func _clear() -> void:
	state = State.IDLE
	playing = false
	set_process(false)
	_hide_animal()
	for sound: AudioStreamPlayer3D in _sounds:
		if is_instance_valid(sound):
			sound.queue_free()
	_sounds.clear()
