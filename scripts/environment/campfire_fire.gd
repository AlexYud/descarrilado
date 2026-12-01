extends Node3D
class_name CampfireFire

## Flames, embers, a flickering warm light and a crackle for a campfire. Place
## it on top of the campfire model. `extinguish()` kills all of it at once, with
## no fade and no smoke, as if the scene had cut, and leaves the pit with cold grey ash (a flat
## mound and a paler heap under it, built in code); `ignite()` brings the fire back.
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
	crackle.stream = crackle_stream if crackle_stream != null else (
		PlaceholderAudio.make_fire_crackle()
	)
	crackle.unit_size = hearing_unit_size
	crackle.max_distance = hearing_max_distance if hearing_fade_to <= 0.0 else minf(hearing_max_distance, hearing_fade_to + 1.0)
	crackle.attenuation_filter_cutoff_hz = open_cutoff_hz
	_set_lit(starts_lit)


func _process(_delta: float) -> void:
	if not is_lit:
		return

	var t: float = Time.get_ticks_msec() / 1000.0 * flicker_speed + _phase
	var wobble: float = (
		0.6 * sin(t) + 0.3 * sin(t * 2.3 + 1.7) + 0.1 * sin(t * 5.1)
	)
	light.light_energy = light_energy_lit * baseline * (1.0 - dim) * (1.0 + boost_light * boost) * (1.0 + flicker_amount * wobble)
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
		light.omni_range = _base_range * lerpf(0.7, 1.0, clampf((baseline - 0.4) / 0.6, 0.0, 1.0))
		light.light_volumetric_fog_energy = (1.0 - dim) * lerpf(0.4, 1.0, _strength())
	if flames != null and is_lit:
		flames.amount_ratio = _flame_amount()
	# The flames' own glow: their sprites are additive and unshaded, so the light's energy alone leaves them as bright as ever (that is what the eye reads as the fire's strength): their glow is dimmed and they are smaller.
	if flames != null:
		if _flame_visual == null:
			var source: Material = flames.draw_pass_1.material if flames.draw_pass_1 != null else null
			if source is StandardMaterial3D:
				_flame_visual = (source as StandardMaterial3D).duplicate() as StandardMaterial3D
				flames.material_override = _flame_visual
		if _flame_visual != null:
			_flame_visual.albedo_color = Color(1.0, 1.0, 1.0, lerpf(0.5, 1.0, _strength()))
	_apply_boost_look()


## The fire has been fed by `amount` (0 to 1; 0 gives it back): the light and the flames. Nothing happens to a fire that is not burning (and the boost goes when it is put out).
func set_boost(amount: float) -> void:
	boost = clampf(amount, 0.0, 1.0) if is_lit else 0.0
	if flames != null:
		flames.speed_scale = 1.0 + boost_flame_speed * boost
	_apply_boost_look()


## The flames larger, the light warmer and the crackle louder with the boost (and all of it back with none).
func _apply_boost_look() -> void:
	if _flame_material != null:
		var size: float = lerpf(0.62, 1.0, _strength()) * (1.0 + boost_flame_size * boost)
		_flame_material.scale_min = _flame_scale_min * size
		_flame_material.scale_max = _flame_scale_max * size
	if light != null:
		light.light_color = _base_light_color.lerp(Color(1.0, 0.62, 0.3), 0.18 * boost)
	_apply_crackle()


func _apply_crackle() -> void:
	crackle.volume_db = _base_volume_db - 50.0 * smoothstep(0.0, 0.7, muffle) + (boost_crackle_db * boost if is_lit else 0.0) + _distance_fade_db


## The crackle is muffled by `amount` (0 to 1: as if heard through a wall) and goes quieter fast, to nothing before the end.
func set_muffle(amount: float) -> void:
	muffle = clampf(amount, 0.0, 1.0)
	crackle.attenuation_filter_cutoff_hz = lerpf(open_cutoff_hz, muffled_cutoff_hz, muffle)
	_apply_crackle()

func ignite() -> void:
	if is_lit:
		return

	_set_lit(true)


## Puts the fire out instantly: flames, embers, light and sound all stop in the
## same frame. The particles are hidden too, so none linger.
func extinguish() -> void:
	if not is_lit:
		return

	boost = 0.0
	if flames != null:
		flames.speed_scale = 1.0
	_apply_boost_look()
	_set_lit(false)
	extinguished.emit()


func _set_lit(lit: bool) -> void:
	is_lit = lit
	flames.visible = lit
	embers.visible = lit
	flames.emitting = lit
	embers.emitting = lit
	light.visible = lit
	if _ash != null:
		_ash.visible = not lit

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
