extends Node3D
class_name CampfireFire

## Flames, embers, a flickering warm light and a crackle for a campfire. Place
## it on top of the campfire model. `extinguish()` kills all of it at once, with
## no fade and no smoke, as if the scene had cut, and (unless told not to) leaves the pit with cold grey ash (a flat
## mound and a paler heap under it, built in code); `die_out()` lets it die in its own wood, far too fast and for no reason: the flames
## sink and gutter and the light and the crackle go with them, the last small flames go out, a few coals glow red in the wood and fade, a few
## wisps of smoke rise and thin out (no ash: the wood stays as it is); `ignite()` brings the fire back.
##
## The light is a single OmniLight3D without shadows, to stay cheap. Crackle is
## a generated placeholder until a recording is assigned to `crackle_stream`.

signal extinguished

const GROUP: StringName = &"campfire_fire"

@export var starts_lit: bool = true
@export var light_energy_lit: float = 2.4

## How strongly the light wavers (0 = steady) and how fast.
@export_range(0.0, 0.6, 0.01) var flicker_amount: float = 0.22
@export var flicker_speed: float = 9.0
## The wind that bends the flames and carries the embers, as the vegetation's (same direction and slow gusts): how hard it pushes the flames sideways (m/s of acceleration) and the embers.
@export var wind_direction: Vector2 = Vector2(1.0, 0.35)
@export var flame_wind: float = 0.55
@export var ember_wind: float = 0.9

## The recorded crackle, a looping sound (the fire scene sets `campfire_placeholder.wav`); null uses the generated
## placeholder.
@export var crackle_stream: AudioStream

## How far the crackle carries: at full volume out to `hearing_unit_size` metres, then fading, and inaudible past `hearing_max_distance` (the camp's fire is heard all through its clearing).
@export var hearing_unit_size: float = 3.0
## The crackle's volume (dB) at no dread.
@export var crackle_volume_db: float = 0.0
@export var hearing_max_distance: float = 25.0
## Past `hearing_fade_from` metres the crackle also fades out (as the forest swallows it) to nothing at `hearing_fade_to`, where it is cut (`max_distance`): it is the camp's sound and is not heard out on the trails round it. 0 turns
## the fade off (only the attenuation and `hearing_max_distance`).
@export var hearing_fade_from: float = 0.0
@export var hearing_fade_to: float = 0.0
## The crackle's low-pass at no muffle (Hz) and at full muffle.
@export var open_cutoff_hz: float = 5000.0
@export var muffled_cutoff_hz: float = 500.0

@onready var light: OmniLight3D = $Light
@onready var flames: GPUParticles3D = $Flames
@onready var embers: GPUParticles3D = $Embers
@onready var crackle: AudioStreamPlayer3D = $Crackle

var is_lit: bool = false

## 0 to 1: how much the fire is dimmed (its light and its flames) and how muffled its crackle is (the camp's dread, `CampDread`).
var dim: float = 0.0
var muffle: float = 0.0
## 0 to 1: how much the fire has been fed (a log put on it): its light is warmer and stronger by up to `boost_light` of its own, and its flames speed up a little. It settles back by itself (`set_boost` is told how); nothing here
## can keep a fire alive: `extinguish` ends the boost with the fire.
var boost: float = 0.0
## The most a fire can be fed (`set_boost`): 1 is a log on it (the camp's fire as it always was); more is a fire made up for the night (`CampLife`, the first clearing).
const MAX_BOOST: float = 3.0
## How much farther a fed fire's light reaches: a share of its reach for each unit of boost (0, the default: the reach never changes with the boost).
var boost_reach: float = 0.0
## 0 to 1 while the fire dies (`die_out`): how far the flames have sunk and the light has drained.
var snuffed: float = 0.0

## How the fire dies (`die_out`), in seconds from when it begins to: the flames sink, gutter and go, the light and the crackle with them, over `die_seconds` (fast at first, the
## last small flames lingering; out, `extinguished`, at its end). The coals in the wood glow up as the flames go, are held `coal_hold_seconds` and fade over `coal_fade_seconds`
## (to nothing: the fire stays out); the smoke rises from a little before the end for `smoke_seconds`, thinning, its last wisps gone `smoke_lifetime` later.
@export var die_seconds: float = 2.2
@export var coal_hold_seconds: float = 0.8
@export var coal_fade_seconds: float = 3.4
@export var smoke_seconds: float = 2.8
@export var smoke_lifetime: float = 3.2
## The coals' red glow on the wood round them (its light energy at their brightest; small and short: they light their own wood and stones).
@export var coal_light_energy: float = 0.45


## How much brighter a fully fed fire is (a share of its own light: the light wavers by +-22 % by itself, so the flames carry the rest), how much faster and larger its flames go, how much warmer the light and how much louder (dB) the crackle.
@export var boost_light: float = 0.25
@export var boost_flame_speed: float = 0.25
@export var boost_flame_size: float = 0.3
@export var boost_crackle_db: float = 3.0

## The fire's own strength (1: as the first clearing's; the altered clearing sets less): a factor on its light and a little on how full its flames are. The boost of a fed fire and the dread's dimming are on top of it, and `extinguish` ends everything.
var baseline: float = 1.0

var _phase: float = 0.0
var _ash: Node3D = null
var _base_volume_db: float = 0.0
var _flame_material: ParticleProcessMaterial = null
var _ember_material: ParticleProcessMaterial = null
var _flame_gravity: Vector3 = Vector3.ZERO
var _flame_scale_min: float = 1.0
var _flame_scale_max: float = 1.0
var _base_light_color: Color = Color.WHITE
var _base_range: float = 10.0
var _flame_visual: StandardMaterial3D = null
var _ember_gravity: Vector3 = Vector3.ZERO
var _distance_fade_db: float = 0.0
var _baseline_range: float = 10.0
var _flames_y: float = 0.0
## The dying (`die_out`): under way (out or not yet), its clock, the boost the fire had when it began (it goes with the flames), and the guttering now (0 steady, 1 a deep dip).
var _dying: bool = false
var _die_clock: float = 0.0
var _die_boost: float = 0.0
var _gutter: float = 0.0
## Whether the pit shows cold ash while the fire is out (`extinguish`).
var _ash_on_out: bool = true
## What a dying fire leaves (built the first time one dies): the coals, their glow on the wood, the smoke.
var _coals: GPUParticles3D = null
var _coal_visual: StandardMaterial3D = null
var _coal_glow: OmniLight3D = null
var _smoke: GPUParticles3D = null


func _ready() -> void:
	add_to_group(GROUP)
	_phase = randf() * 100.0
	_base_volume_db = crackle_volume_db
	crackle.volume_db = crackle_volume_db
	_build_ash()
	# Their own copies of the particle materials, so that the wind can lean them without touching the shared resources.
	if flames.process_material is ParticleProcessMaterial:
		_flame_material = (flames.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
		flames.process_material = _flame_material
		_flame_gravity = _flame_material.gravity
		_flame_scale_min = _flame_material.scale_min
		_flame_scale_max = _flame_material.scale_max
	if embers.process_material is ParticleProcessMaterial:
		_ember_material = (embers.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
		embers.process_material = _ember_material
		_ember_gravity = _ember_material.gravity
	_base_light_color = light.light_color
	_base_range = light.omni_range
	_baseline_range = _base_range
	_flames_y = flames.position.y
	crackle.stream = crackle_stream if crackle_stream != null else (
		PlaceholderAudio.make_fire_crackle()
	)
	crackle.unit_size = hearing_unit_size
	crackle.max_distance = hearing_max_distance if hearing_fade_to <= 0.0 else minf(hearing_max_distance, hearing_fade_to + 1.0)
	crackle.attenuation_filter_cutoff_hz = open_cutoff_hz
	_set_lit(starts_lit)


func _process(delta: float) -> void:
	if _dying:
		_advance_dying(delta)
	if not is_lit:
		return

	var t: float = Time.get_ticks_msec() / 1000.0 * flicker_speed + _phase
	var wobble: float = (
		0.6 * sin(t) + 0.3 * sin(t * 2.3 + 1.7) + 0.1 * sin(t * 5.1)
	)
	var drained: float = pow(1.0 - snuffed, 1.6) * (1.0 - 0.7 * _gutter)
	light.light_energy = light_energy_lit * baseline * (1.0 - dim) * (1.0 + boost_light * boost) * (1.0 + flicker_amount * wobble) * drained
	_blow(Time.get_ticks_msec() / 1000.0)
	_fade_with_distance()


## The crackle's fade past `hearing_fade_from` (from where it is heard: the view's camera).
func _fade_with_distance() -> void:
	if hearing_fade_to <= hearing_fade_from or hearing_fade_to <= 0.0:
		return

	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return

	var fade: float = -40.0 * smoothstep(hearing_fade_from, hearing_fade_to, camera.global_position.distance_to(crackle.global_position))
	if not is_equal_approx(fade, _distance_fade_db):
		_distance_fade_db = fade
		_apply_crackle()


## The flames lean with the wind and flicker back, and the embers drift along it: a slow gust over a quicker flutter, in the wind's direction (as the plants' sway).
func _blow(time: float) -> void:
	var gust: float = 0.5 + 0.5 * sin(time * 0.55 + _phase) * sin(time * 0.23 + _phase * 0.5 + 1.3)
	var flutter: float = sin(time * 3.1 + _phase) * 0.25 + sin(time * 7.3) * 0.1
	var push: float = 0.35 + gust + flutter
	var direction: Vector2 = wind_direction.normalized()
	var lean: Vector3 = Vector3(direction.x, 0.0, direction.y) * push
	if _flame_material != null:
		_flame_material.gravity = _flame_gravity + lean * flame_wind
	if _ember_material != null:
		_ember_material.gravity = _ember_gravity + lean * ember_wind

## The fire is dimmed (its light and its flames) by `amount` (0 to 1).
func set_dim(amount: float) -> void:
	dim = clampf(amount, 0.0, 1.0)
	light.light_volumetric_fog_energy = (1.0 - dim) * lerpf(0.4, 1.0, _strength())
	if flames != null and is_lit:
		flames.amount_ratio = _flame_amount()
	if embers != null and is_lit:
		embers.amount_ratio = maxf(1.0 - dim, 0.001)


## How full the flames are: the dread's dimming, and a little of the baseline (a weaker fire is a smaller one, not a different one).
func _flame_amount() -> float:
	return maxf((1.0 - dim) * lerpf(0.5, 1.0, _strength()), 0.001)


## How strong the fire's own look is (0 the weakest burning fire, 1 the original): what the baseline means for the flames (their number, their size and the strength of their glow), not only for the light they throw.
func _strength() -> float:
	return clampf((baseline - 0.3) / 0.7, 0.0, 1.0)


## The fire's own strength (see `baseline`): 1 is the original, less is a weaker burning fire.
func set_baseline(factor: float) -> void:
	baseline = clampf(factor, 0.2, 1.2)
	# A weaker fire also reaches less far (the woods round it are darker, not only its own ring): the light and the glows that follow it.
	if light != null:
		_baseline_range = _base_range * lerpf(0.7, 1.0, clampf((baseline - 0.4) / 0.6, 0.0, 1.0))
		light.omni_range = _baseline_range
		light.light_volumetric_fog_energy = (1.0 - dim) * lerpf(0.4, 1.0, _strength())
	if flames != null and is_lit:
		flames.amount_ratio = _flame_amount()
	# The flames' own glow: their sprites are additive and unshaded, so the light's energy alone leaves them as bright as ever (that is what the eye reads as the fire's strength): their glow is dimmed and they are smaller.
	_apply_flame_glow()
	_apply_boost_look()


## The flames' own glow (see `set_baseline`), and none of it left as they sink (`snuff`).
func _apply_flame_glow() -> void:
	if flames == null:
		return

	if _flame_visual == null:
		var source: Material = flames.draw_pass_1.material if flames.draw_pass_1 != null else null
		if source is StandardMaterial3D:
			_flame_visual = (source as StandardMaterial3D).duplicate() as StandardMaterial3D
			flames.material_override = _flame_visual
	if _flame_visual != null:
		_flame_visual.albedo_color = Color(1.0, 1.0, 1.0, lerpf(0.5, 1.0, _strength()) * (1.0 - pow(snuffed, 1.8)) * (1.0 - 0.75 * _gutter))


## The fire has been fed by `amount` (0 to `MAX_BOOST`; 1 is a log on it, 0 gives it back): the light and the flames. Nothing happens to a fire that is not burning (and the boost goes when it is put out).
func set_boost(amount: float) -> void:
	boost = clampf(amount, 0.0, MAX_BOOST) if is_lit else 0.0
	if flames != null:
		flames.speed_scale = 1.0 + boost_flame_speed * boost
	_apply_boost_look()


## The flames larger, the light warmer and the crackle louder with the boost (and all of it back with none).
func _apply_boost_look() -> void:
	if _flame_material != null:
		var size: float = lerpf(0.62, 1.0, _strength()) * (1.0 + boost_flame_size * boost) * lerpf(1.0, 0.2, snuffed)
		_flame_material.scale_min = _flame_scale_min * size
		_flame_material.scale_max = _flame_scale_max * size
	if light != null:
		light.light_color = _base_light_color.lerp(Color(1.0, 0.62, 0.3), minf(0.18 * boost, 0.6))
		light.omni_range = _baseline_range * (1.0 + boost_reach * boost)
	_apply_crackle()


func _apply_crackle() -> void:
	# (A dying fire's crackle goes with its flames: quieter as they sink, catching in their gutters.)
	var dying_db: float = -34.0 * pow(snuffed, 0.8) - 6.0 * _gutter
	crackle.volume_db = _base_volume_db - 50.0 * smoothstep(0.0, 0.7, muffle) + (boost_crackle_db * boost if is_lit else 0.0) + _distance_fade_db + dying_db


## The crackle is muffled by `amount` (0 to 1: as if heard through a wall) and goes quieter fast, to nothing before the end.
func set_muffle(amount: float) -> void:
	muffle = clampf(amount, 0.0, 1.0)
	crackle.attenuation_filter_cutoff_hz = lerpf(open_cutoff_hz, muffled_cutoff_hz, muffle)
	_apply_crackle()

func ignite() -> void:
	if is_lit:
		return

	_end_dying()
	_set_lit(true)


## Lets the fire die in its own wood (see the class's note and `die_seconds`): no new mesh and no new look for the pit, only its flames, light and crackle going (emission thinned, never
## frozen), then the coals and the smoke. `extinguished` when the last flames have gone. Nothing happens to a fire that is not burning or is already dying.
func die_out() -> void:
	if not is_lit or _dying:
		return

	_build_smoulder()
	_dying = true
	_die_clock = 0.0
	_die_boost = boost


func is_dying() -> bool:
	return _dying


func _advance_dying(delta: float) -> void:
	_die_clock += delta
	var t: float = _die_clock
	var u: float = clampf(t / maxf(die_seconds, 0.05), 0.0, 1.0)
	if is_lit:
		# Quick at first, the last small flames lingering; guttering as it goes (irregular dips, deepest half way).
		var gone: float = 1.0 - pow(1.0 - u, 1.3)
		_gutter = _gutter_at(t) * sin(PI * minf(u * 1.15, 1.0))
		boost = _die_boost * (1.0 - gone)
		if flames != null:
			flames.speed_scale = 1.0 + boost_flame_speed * boost
		_set_snuffed(gone)
		if u >= 1.0:
			_go_out()

	# The coals: up as the flames go, held, then fading to nothing (a slow, uneven glow).
	var coal: float = smoothstep(0.35, 1.0, u)
	var after: float = t - die_seconds
	if after > coal_hold_seconds:
		coal *= 1.0 - smoothstep(0.0, 1.0, (after - coal_hold_seconds) / maxf(coal_fade_seconds, 0.05))
	coal *= 1.0 + 0.18 * sin(t * 2.7 + _phase) * sin(t * 1.3 + 0.7)
	_set_coals(coal)
	# The smoke: from a little before the last flames, thinning out.
	if _smoke != null:
		var s: float = t - (die_seconds - 0.3)
		if s >= 0.0 and s < smoke_seconds:
			_smoke.visible = true
			_smoke.emitting = true
			_smoke.amount_ratio = maxf(1.0 - smoothstep(0.0, 1.0, s / smoke_seconds), 0.001)
		elif s >= smoke_seconds:
			_smoke.emitting = false
	if not is_lit and after > maxf(coal_hold_seconds + coal_fade_seconds, smoke_seconds + smoke_lifetime) + 0.2:
		_end_dying()


## The guttering of a dying fire at `t` seconds: 0 most of the time, short irregular dips toward 1 (three quick waves that rarely line up).
func _gutter_at(t: float) -> float:
	var n: float = 0.5 * sin(t * 23.0 + _phase) + 0.3 * sin(t * 37.0 + 1.3) + 0.2 * sin(t * 61.0 + 0.4)
	return smoothstep(0.2, 0.85, n)


func _set_snuffed(amount: float) -> void:
	snuffed = clampf(amount, 0.0, 1.0)
	if flames != null:
		# Fewer, smaller and paler flames (`_apply_boost_look`, `_apply_flame_glow`), the last few lingering to the end.
		flames.amount_ratio = maxf(_flame_amount() * pow(1.0 - snuffed, 0.6), 0.001)
		flames.position.y = _flames_y - 0.12 * snuffed
	if embers != null:
		embers.amount_ratio = maxf((1.0 - dim) * (1.0 - snuffed), 0.001)
	_apply_flame_glow()
	_apply_boost_look()


## The last flames gone: out (no ash, the wood as it is). What is still in the air finishes by itself; the coals and the smoke go on.
func _go_out() -> void:
	boost = 0.0
	_gutter = 0.0
	is_lit = false
	if flames != null:
		flames.emitting = false
		flames.speed_scale = 1.0
	if embers != null:
		embers.emitting = false
	light.visible = false
	crackle.stop()
	_ash_on_out = false
	if _ash != null:
		_ash.visible = false
	_apply_boost_look()
	extinguished.emit()


## Whatever a dying left is given back, out of sight: its flames full again (hidden while the fire is out), no coals, no smoke. The fire is out, or about to be lit.
func _end_dying() -> void:
	_dying = false
	_gutter = 0.0
	_set_coals(0.0)
	if _smoke != null:
		_smoke.emitting = false
		_smoke.visible = false
	if not is_lit:
		flames.visible = false
		embers.visible = false
	if snuffed <= 0.0:
		return

	snuffed = 0.0
	if flames != null:
		flames.amount_ratio = _flame_amount()
		flames.position.y = _flames_y
	if embers != null:
		embers.amount_ratio = maxf(1.0 - dim, 0.001)
	_apply_flame_glow()
	_apply_boost_look()


## Puts the fire out instantly: flames, embers, light and sound all stop in the
## same frame. The particles are hidden too, so none linger. `leave_ash`: the pit shows the cold ash (false: the wood as it is, as a fire that died in it).
func extinguish(leave_ash: bool = true) -> void:
	_ash_on_out = leave_ash
	if not is_lit:
		if _ash != null and not _dying:
			_ash.visible = leave_ash
		return

	boost = 0.0
	if flames != null:
		flames.speed_scale = 1.0
	_apply_boost_look()
	_set_lit(false)
	_end_dying()
	extinguished.emit()


func _set_lit(lit: bool) -> void:
	is_lit = lit
	flames.visible = lit
	embers.visible = lit
	flames.emitting = lit
	embers.emitting = lit
	light.visible = lit
	if _ash != null:
		_ash.visible = not lit and _ash_on_out

	if lit:
		light.light_energy = light_energy_lit
		crackle.play()
	else:
		crackle.stop()


## Cold ash for the burnt-out pit: a dark flat mound with a paler, lumpier heap on it. Hidden while the
## fire burns.
func _build_ash() -> void:
	_ash = Node3D.new()
	_ash.name = "ColdAsh"
	add_child(_ash)

	var dark: StandardMaterial3D = StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.12, 0.13)
	dark.roughness = 1.0
	var pale: StandardMaterial3D = StandardMaterial3D.new()
	pale.albedo_color = Color(0.42, 0.42, 0.4)
	pale.roughness = 1.0

	var base: MeshInstance3D = MeshInstance3D.new()
	var base_mesh: CylinderMesh = CylinderMesh.new()
	base_mesh.top_radius = 0.3
	base_mesh.bottom_radius = 0.36
	base_mesh.height = 0.05
	base_mesh.radial_segments = 12
	base.mesh = base_mesh
	base.material_override = dark
	base.position = Vector3(0.0, 0.0, 0.0)
	_ash.add_child(base)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 21
	for i: int in 6:
		var lump: MeshInstance3D = MeshInstance3D.new()
		var lump_mesh: SphereMesh = SphereMesh.new()
		var radius: float = rng.randf_range(0.06, 0.11)
		lump_mesh.radius = radius
		lump_mesh.height = radius * 1.3
		lump_mesh.radial_segments = 8
		lump_mesh.rings = 4
		lump.mesh = lump_mesh
		lump.material_override = pale if i % 3 != 0 else dark
		var angle: float = TAU * float(i) / 6.0 + rng.randf() * 0.5
		lump.position = Vector3(cos(angle) * rng.randf_range(0.02, 0.2), 0.04, sin(angle) * rng.randf_range(0.02, 0.2))
		_ash.add_child(lump)

	_ash.visible = false


## What a dying fire leaves, built the first time one dies (hidden otherwise, and nothing on any other fire): a few coals glowing red-orange down in the wood (small additive
## sparks that sit where they are and pulse out, as the flames' own), their glow on the wood and stones round them (a small red light, no shadows), and a few wisps of smoke (lit
## sprites, so they are seen in the coals' glow and the flashlight and are nothing in the dark: thin grey, growing and fading as they rise and drift with the wind).
func _build_smoulder() -> void:
	if _coals != null:
		return

	var soft: Texture2D = null
	if flames.draw_pass_1 != null and flames.draw_pass_1.material is StandardMaterial3D:
		soft = (flames.draw_pass_1.material as StandardMaterial3D).albedo_texture

	_coals = GPUParticles3D.new()
	_coals.name = "Coals"
	_coals.amount = 16
	_coals.lifetime = 1.6
	_coals.randomness = 0.6
	_coals.local_coords = true
	_coals.visibility_aabb = AABB(Vector3(-0.5, -0.3, -0.5), Vector3(1.0, 0.8, 1.0))
	_coals.position = Vector3(0.0, 0.13, 0.0)
	var coal_process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	coal_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	coal_process.emission_box_extents = Vector3(0.15, 0.045, 0.15)
	coal_process.direction = Vector3.UP
	coal_process.spread = 30.0
	coal_process.initial_velocity_min = 0.0
	coal_process.initial_velocity_max = 0.03
	coal_process.gravity = Vector3.ZERO
	coal_process.scale_min = 0.45
	coal_process.scale_max = 1.0
	var coal_ramp: Gradient = Gradient.new()
	coal_ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	coal_ramp.colors = PackedColorArray([Color(1.0, 0.4, 0.1, 0.0), Color(1.0, 0.36, 0.08, 0.9), Color(0.85, 0.16, 0.03, 0.6), Color(0.5, 0.05, 0.0, 0.0)])
	var coal_ramp_texture: GradientTexture1D = GradientTexture1D.new()
	coal_ramp_texture.gradient = coal_ramp
	coal_process.color_ramp = coal_ramp_texture
	_coals.process_material = coal_process
	_coal_visual = StandardMaterial3D.new()
	_coal_visual.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_coal_visual.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_coal_visual.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_coal_visual.vertex_color_use_as_albedo = true
	_coal_visual.albedo_texture = soft
	_coal_visual.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_coal_visual.billboard_keep_scale = true
	var coal_quad: QuadMesh = QuadMesh.new()
	coal_quad.size = Vector2(0.09, 0.09)
	coal_quad.material = _coal_visual
	_coals.draw_pass_1 = coal_quad
	_coals.emitting = false
	_coals.visible = false
	add_child(_coals)

	_coal_glow = OmniLight3D.new()
	_coal_glow.name = "CoalGlow"
	_coal_glow.position = Vector3(0.0, 0.14, 0.0)
	_coal_glow.light_color = Color(1.0, 0.3, 0.07)
	_coal_glow.omni_range = 1.3
	_coal_glow.omni_attenuation = 1.6
	_coal_glow.light_specular = 0.1
	_coal_glow.shadow_enabled = false
	_coal_glow.light_volumetric_fog_energy = 0.0
	_coal_glow.visible = false
	add_child(_coal_glow)

	_smoke = GPUParticles3D.new()
	_smoke.name = "Smoke"
	_smoke.amount = 14
	_smoke.lifetime = smoke_lifetime
	_smoke.randomness = 0.4
	_smoke.visibility_aabb = AABB(Vector3(-2.0, -0.5, -2.0), Vector3(4.0, 4.5, 4.0))
	_smoke.position = Vector3(0.0, 0.16, 0.0)
	var smoke_process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	smoke_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	smoke_process.emission_sphere_radius = 0.1
	smoke_process.direction = Vector3.UP
	smoke_process.spread = 14.0
	smoke_process.initial_velocity_min = 0.2
	smoke_process.initial_velocity_max = 0.38
	var drift: Vector2 = wind_direction.normalized()
	smoke_process.gravity = Vector3(drift.x * 0.07, 0.05, drift.y * 0.07)
	smoke_process.damping_min = 0.02
	smoke_process.damping_max = 0.06
	smoke_process.angle_min = -180.0
	smoke_process.angle_max = 180.0
	smoke_process.angular_velocity_min = -12.0
	smoke_process.angular_velocity_max = 12.0
	smoke_process.scale_min = 0.7
	smoke_process.scale_max = 1.3
	var grow: Curve = Curve.new()
	grow.add_point(Vector2(0.0, 0.25))
	grow.add_point(Vector2(1.0, 1.0))
	var grow_texture: CurveTexture = CurveTexture.new()
	grow_texture.curve = grow
	smoke_process.scale_curve = grow_texture
	var smoke_ramp: Gradient = Gradient.new()
	smoke_ramp.offsets = PackedFloat32Array([0.0, 0.15, 0.55, 1.0])
	smoke_ramp.colors = PackedColorArray([Color(0.5, 0.49, 0.48, 0.0), Color(0.5, 0.49, 0.48, 0.17), Color(0.46, 0.45, 0.45, 0.08), Color(0.42, 0.42, 0.42, 0.0)])
	var smoke_ramp_texture: GradientTexture1D = GradientTexture1D.new()
	smoke_ramp_texture.gradient = smoke_ramp
	smoke_process.color_ramp = smoke_ramp_texture
	_smoke.process_material = smoke_process
	var smoke_visual: StandardMaterial3D = StandardMaterial3D.new()
	smoke_visual.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_visual.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	smoke_visual.vertex_color_use_as_albedo = true
	smoke_visual.albedo_texture = _wisp_texture()
	smoke_visual.roughness = 1.0
	smoke_visual.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	smoke_visual.cull_mode = BaseMaterial3D.CULL_DISABLED
	smoke_visual.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smoke_visual.billboard_keep_scale = true
	var smoke_quad: QuadMesh = QuadMesh.new()
	smoke_quad.size = Vector2(0.34, 0.42)
	smoke_quad.material = smoke_visual
	_smoke.draw_pass_1 = smoke_quad
	_smoke.emitting = false
	_smoke.visible = false
	add_child(_smoke)


## The coals at `level` (0 none, 1 their brightest): how many glow, how brightly, and their light on the wood.
func _set_coals(level: float) -> void:
	if _coals == null:
		return

	level = clampf(level, 0.0, 1.2)
	var on: bool = level > 0.003
	if on and not _coals.emitting:
		_coals.visible = true
		_coals.emitting = true
	elif not on and _coals.emitting:
		_coals.emitting = false
	if not on and not _dying:
		_coals.visible = false
	_coals.amount_ratio = clampf(0.25 + 0.75 * level, 0.001, 1.0)
	_coal_visual.albedo_color = Color(1.0, 1.0, 1.0, clampf(level, 0.0, 1.0))
	_coal_glow.visible = on
	_coal_glow.light_energy = coal_light_energy * level


## A wisp of smoke for the smoke's sprites (made once, 64 x 64): a soft, taller-than-wide patch broken up by noise, so that no two wisps (turned at random as they rise) are round puffs.
func _wisp_texture() -> ImageTexture:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 7
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.07
	noise.fractal_octaves = 3
	var image: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in 64:
		for x: int in 64:
			var r: float = Vector2((x - 31.5) / 30.0, (y - 31.5) / 32.0).length()
			var falloff: float = 1.0 - smoothstep(0.25, 1.0, r)
			var n: float = 0.5 + 0.5 * noise.get_noise_2d(x, y)
			var alpha: float = clampf(falloff * smoothstep(0.32, 0.78, n * 0.85 + falloff * 0.25), 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(image)
