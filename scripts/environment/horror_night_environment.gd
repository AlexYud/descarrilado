@tool
extends WorldEnvironment
class_name HorrorNightEnvironment


enum EnvironmentProfile {
	DREAM_INTRO,
	MAIN_MENU
}


const QUALITY_LOW: int = 0
const QUALITY_MEDIUM: int = 1
const QUALITY_HIGH: int = 2
const QUALITY_ULTRA: int = 3

const BASE_BRIGHTNESS_META: StringName = (
	&"game_settings_base_brightness"
)

const BASE_ADJUSTMENT_ENABLED_META: StringName = (
	&"game_settings_base_adjustment_enabled"
)


# Forest fog per quality preset, used while the player is at forest altitude.
# The background is tinted to the fog colour, so objects fade into the haze
# instead of showing as silhouettes. Fog must end before the camera far plane.
# - depth_begin/depth_end: distance range of the depth fog.
# - depth_curve: lower values give a longer, softer falloff (more layering).
# - camera_far: render distance, kept shortest on weak hardware.
# - volumetric_*: real 3D mist; costly, so only High and Ultra enable it.
const DREAM_FOREST_FOG: Dictionary = {
	QUALITY_LOW: {
		"depth_begin": 1.5,
		"depth_end": 13.0,
		"depth_curve": 1.7,
		"camera_far": 15.0,
		"volumetric": false,
	},
	QUALITY_MEDIUM: {
		"depth_begin": 1.25,
		"depth_end": 17.0,
		"depth_curve": 1.5,
		"camera_far": 19.0,
		"volumetric": false,
	},
	QUALITY_HIGH: {
		"depth_begin": 1.0,
		"depth_end": 22.0,
		"depth_curve": 1.35,
		"camera_far": 25.0,
		"volumetric": true,
		"volumetric_density": 0.024,
		"volumetric_length": 16.0,
		"volumetric_emission_energy": 0.10,
	},
	QUALITY_ULTRA: {
		"depth_begin": 0.75,
		"depth_end": 28.0,
		"depth_curve": 1.25,
		"camera_far": 31.0,
		"volumetric": true,
		"volumetric_density": 0.03,
		"volumetric_length": 22.0,
		"volumetric_emission_energy": 0.12,
	},
}


# ============================================================
# SCENE PROFILE
# ============================================================

@export_category("Scene Profile")

@export var profile: EnvironmentProfile = (
	EnvironmentProfile.DREAM_INTRO
)


# ============================================================
# EDITOR CONTROL
# ============================================================

@export_category("Editor Control")

@export var apply_on_ready: bool = true

@export var apply_now: bool = false:
	set(value):
		if value:
			call_deferred("apply_environment")

		apply_now = false


# ============================================================
# OPTIONAL TUNING
# ============================================================

@export_category("Optional Tuning")

@export_range(0.5, 1.5, 0.05)
var exterior_visibility: float = 0.5


@export_range(0.5, 1.5, 0.05)
var interior_fill: float = 0.5


@export_range(0.0, 1.8, 0.05)
var fog_amount: float = 1.8


# ============================================================
# DREAM FOG ALTITUDE CONTROL
# ============================================================

@export_category("Dream Fog Altitude Control")

## Keeps the fog, view distance and lighting exactly as they are when the
## player leaves the wagon, at every altitude. While this is on, the settings
## below that reduce fog for the city vista are ignored. Turn it off once the
## descent to the overlook is ready to be tuned.
@export var lock_forest_atmosphere: bool = true

## Player height at the wagon. The ground fog layer is kept at the same
## offset above the player as it has there, wherever the player walks.
@export var forest_fog_reference_altitude: float = 0.9

## Keeps the current fog above the start altitude, then makes
## it progressively weaker as the player descends.
@export var reduce_fog_below_altitude: bool = true

## Optional. Leave empty to automatically find Player.
## If Player cannot be found, the active Camera3D is used.
@export var fog_altitude_target_path: NodePath

## The fog remains exactly as configured at and above this Y.
@export var fog_reduction_start_altitude: float = 0.0

## Fog is reduced to the low-altitude multipliers here and below.
@export var fog_reduction_end_altitude: float = -8.0

@export_range(0.0, 1.0, 0.01)
var low_altitude_fog_density_multiplier: float = 0.05

@export_range(0.0, 1.0, 0.01)
var low_altitude_height_density_multiplier: float = 0.0

## Makes the fog layer follow the player while descending.
@export var fog_height_follows_descent: bool = true


## Takes the light out of the world: 0 leaves the atmosphere as it is, 1 is pitch black (no ambient
## light, no moon, no sky, no glow, no mist light). Used by the finale; the only lights left are the
## ones a scene turns on itself. Applied after the atmosphere every frame.
@export_range(0.0, 1.0, 0.01) var blackout: float = 0.0


## The mist's own glow before the blackout took it (the atmosphere never sets it, so it is kept and given back here).
var _blackout_mist_glow: float = -1.0


func _apply_blackout() -> void:
	if blackout <= 0.0 and _blackout_mist_glow >= 0.0 and environment != null:
		environment.volumetric_fog_emission_energy = _blackout_mist_glow
		_blackout_mist_glow = -1.0

	if blackout <= 0.0 or Engine.is_editor_hint() or environment == null or not _runtime_values_ready:
		return

	var keep: float = 1.0 - blackout
	environment.ambient_light_energy *= keep
	environment.background_energy_multiplier *= keep
	environment.fog_light_energy *= keep
	if _blackout_mist_glow < 0.0:
		_blackout_mist_glow = environment.volumetric_fog_emission_energy

	# The mist glows by itself too: with the rest taken out it is what is left of the picture, so it goes as well.
	environment.volumetric_fog_emission_energy = _blackout_mist_glow * keep
	if blackout >= 0.99 and environment.glow_enabled:
		environment.glow_enabled = false

	if _runtime_moon == null or not is_instance_valid(_runtime_moon):
		_runtime_moon = _find_moon_light()

	if _runtime_moon != null:
		_runtime_moon.light_energy *= keep


# ============================================================
# OVERLOOK VISTA
# ============================================================

@export_category("Overlook Vista")

## A change of the player's distance from the focus bigger than this between two frames is not a walk (a teleport, a loaded game): the reach is taken at once.
const TELEPORT_DISTANCE: float = 4.0

## While the forest atmosphere is locked, the fog still clears and the moon rises as the
## player walks onto the city overlook, so the town in the valley can be seen. Leave empty
## to turn this off. The reveal uses the low altitude fog and camera distance values below.
@export var vista_focus_path: NodePath

## Within this distance of the focus the vista is fully shown.
@export_range(1.0, 200.0, 1.0)
var vista_full_distance: float = 14.0

## The vista starts to appear this far from the focus.
@export_range(2.0, 400.0, 1.0)
var vista_start_distance: float = 150.0

## 1 changes the view evenly over the walk; above 1 it changes even less at first and most near the end.
@export_range(1.0, 4.0, 0.1)
var vista_ease_power: float = 1.8

## The view never changes faster than this per second (1 is the whole change), however fast the walk.
@export_range(0.005, 1.0, 0.005)
var vista_max_rate: float = 0.03

## The fog's reach (where the depth fog begins and ends, and how far the camera sees) stays the forest's until the player is this close to the focus, and then
## opens. The plants and trees of the forest end at ranges of their own (they fade out over a margin, see the mesh assets of the terrain): while the fog
## still hides everything past the forest's own limit nothing can be seen to appear, and in the last stretch, where the forest is thin and the view opens
## on the valley, there is little left to appear. The light, the colour of the mist and its strength still change over the whole walk (`vista_start_distance`).
@export_range(2.0, 400.0, 1.0)
var vista_reach_distance: float = 40.0

## The reach never opens faster than this per second (1 is all of it).
@export_range(0.005, 1.0, 0.005)
var vista_reach_max_rate: float = 0.05

## Moonlight and ambient light at the full vista (the forest has almost none): enough to
## read the mountains and the town's walls from far away.
@export_range(0.0, 3.0, 0.01)
var vista_moon_energy: float = 0.045

@export_range(0.0, 3.0, 0.01)
var vista_ambient_energy: float = 0.02

## The mist of the valley (like the low cloud on the serra at Paranapiacaba): depth fog that
## starts a little way out and thickens with distance, so the far mountains fade into a hazy,
## darker mass instead of standing out against the black sky.
@export_range(0.0, 1.0, 0.01)
var vista_mist_density: float = 0.88

@export_range(0.0, 600.0, 1.0)
var vista_mist_begin: float = 70.0

@export_range(100.0, 4000.0, 1.0)
var vista_mist_end: float = 1150.0

## Above 1 the mist stays thin near and builds up far away.
@export_range(0.2, 4.0, 0.05)
var vista_mist_curve: float = 1.1

@export var vista_mist_color: Color = Color(0.02, 0.05, 0.055)

@export_range(0.0, 2.0, 0.01)
var vista_mist_energy: float = 0.16

## How much the mist also tints the sky near the horizon (0 keeps it black).
@export_range(0.0, 1.0, 0.01)
var vista_mist_sky_affect: float = 0.5

## Bloom while on the overlook, so the city lights glow in the mist (0 turns it off).
@export_range(0.0, 3.0, 0.05)
var vista_glow_intensity: float = 0.55

@export_range(0.0, 1.0, 0.01)
var vista_glow_bloom: float = 0.2

@export_range(0.0, 4.0, 0.05)
var vista_glow_threshold: float = 1.0

## A layer of mist that pools in the valley: denser below this world height (the town sits at
## about -56 and the floor at -64), so the town floats in it and the mountains rise out of it.
@export_range(-200.0, 200.0, 1.0)
var vista_mist_height: float = -34.0

@export_range(0.0, 1.0, 0.005)
var vista_mist_height_density: float = 0.06


# ============================================================
# DREAM ALTITUDE VISIBILITY
# ============================================================

@export_category("Dream Altitude Visibility")

## Uses the fog altitude transition to keep the forest inexpensive,
## then restores the long city vista as the player descends.
@export var adjust_camera_distance_with_altitude: bool = true

## Camera range at and below Fog Reduction End Altitude. The forest range
## comes from DREAM_FOREST_FOG for the active quality preset.
@export_range(32.0, 4000.0, 1.0)
var low_altitude_camera_far_distance: float = 1500.0

## The distant city remains clear until this distance.
@export_range(0.0, 4000.0, 1.0)
var low_altitude_fog_depth_begin: float = 650.0

## The low-altitude fog reaches its small maximum near the far plane.
@export_range(1.0, 4000.0, 1.0)
var low_altitude_fog_depth_end: float = 1450.0

## Higher values keep the forest dense for longer, then reveal the
## distant vista progressively near the bottom of the descent.
@export_range(0.5, 4.0, 0.1)
var altitude_visibility_curve: float = 2.0


# ============================================================
# LOW ALTITUDE LIGHTING
# ============================================================

@export_category("Low Altitude Lighting")

## Brightens the exterior vista around the lighthouse.
@export var boost_low_altitude_lighting: bool = true

## The lighting transition starts here.
@export var lighting_boost_start_altitude: float = -7.0

## The lighting boost is fully active here and below.
@export var lighting_boost_end_altitude: float = -8.0

## Strengthens direct moonlight on exterior surfaces.
@export_range(1.0, 5.0, 0.05)
var low_altitude_moon_multiplier: float = 2.25

## Gently lifts surfaces facing away from the moon.
@export_range(1.0, 3.0, 0.05)
var low_altitude_ambient_multiplier: float = 1.40

## Slightly lifts the night sky without changing exposure.
@export_range(1.0, 2.0, 0.05)
var low_altitude_background_multiplier: float = 1.15


# ============================================================
# MENU DISTANCE FOG
# ============================================================

@export_category("Menu Distance Fog")

@export_range(0.0, 100.0, 1.0)
var menu_fog_begin: float = 11.0

@export_range(1.0, 150.0, 1.0)
var menu_fog_end: float = 30.0

@export_range(0.1, 4.0, 0.05)
var menu_fog_curve: float = 1.35


# ============================================================
# MOON
# ============================================================

@export_category("Moon")

## Leave empty if the node is named MoonLight.
@export var moon_light_path: NodePath

@export var moon_angle_degrees: Vector3 = Vector3(
	-38.0,
	-32.0,
	0.0
)


# ============================================================
# RUNTIME STATE
# ============================================================

var _fog_altitude_target: Node3D = null
var _vista_focus: Node3D = null
## The vista blend as the player has been shown it (it creeps towards the walked-to value).
var _vista_smoothed: float = 0.0
var _vista_creep_ready: bool = false
## The same for the fog's reach (see `vista_reach_distance`).
var _reach_smoothed: float = 0.0
var _reach_ready: bool = false
var _last_vista_distance: float = -1.0
var _runtime_moon: DirectionalLight3D = null

var _base_fog_density: float = 0.0
var _base_fog_height: float = 0.0
var _base_fog_height_density: float = 0.0
var _base_volumetric_fog_density: float = 0.0

var _forest_fog: Dictionary = DREAM_FOREST_FOG[QUALITY_HIGH]
var _base_fog_sky_affect: float = 1.0
var _base_fog_color: Color = Color.BLACK
var _base_fog_energy: float = 0.0
var _base_fog_curve: float = 1.0
var _dream_sky: Sky = null

var _base_moon_energy: float = 0.0
var _base_ambient_energy: float = 0.0
var _base_background_energy: float = 0.0

var _runtime_values_ready: bool = false


# ============================================================
# STARTUP
# ============================================================

func _ready() -> void:
	if not Engine.is_editor_hint():
		if not GameSettings.quality_preset_changed.is_connected(
			_on_quality_preset_changed
		):
			GameSettings.quality_preset_changed.connect(
				_on_quality_preset_changed
			)

		_fog_altitude_target = _find_altitude_target()

	if apply_on_ready:
		call_deferred("apply_environment")


func _process(_delta: float) -> void:
	_update_atmosphere()
	_apply_blackout()


## The atmosphere for this frame (the forest's, or the overlook's near the vista focus).
func _update_atmosphere() -> void:
	if Engine.is_editor_hint():
		return

	if profile != EnvironmentProfile.DREAM_INTRO:
		return

	if not _runtime_values_ready:
		return

	if environment == null:
		return

	if lock_forest_atmosphere:
		var vista: float = _get_vista_blend()
		if vista > 0.001:
			_apply_vista(vista)
			return

		if environment.glow_enabled and vista_glow_intensity > 0.0:
			environment.glow_enabled = false
		_restore_base_dream_fog()
		_restore_base_dream_lighting()
		_apply_forest_camera_distance()
		_follow_player_fog_height()
		return

	if (
		_fog_altitude_target == null
		or not is_instance_valid(_fog_altitude_target)
	):
		_fog_altitude_target = _find_altitude_target()

	if _fog_altitude_target == null:
		_restore_base_dream_fog()
		_restore_dream_camera_distance()
		_restore_base_dream_lighting()
		return

	var altitude: float = (
		_fog_altitude_target.global_position.y
	)

	if reduce_fog_below_altitude:
		_update_dream_fog_for_altitude(altitude)
	else:
		_restore_base_dream_fog()

	if adjust_camera_distance_with_altitude:
		_update_dream_camera_distance_for_altitude(altitude)
	else:
		_restore_dream_camera_distance()

	if boost_low_altitude_lighting:
		_update_dream_lighting_for_altitude(altitude)
	else:
		_restore_base_dream_lighting()


# ============================================================
# OVERLOOK VISTA
# ============================================================

## 0 in the forest, 1 on the overlook: how far the player has walked towards the focus.
func _get_vista_blend() -> float:
	if vista_focus_path.is_empty():
		return 0.0

	if _vista_focus == null or not is_instance_valid(_vista_focus):
		_vista_focus = get_node_or_null(vista_focus_path) as Node3D

	if _vista_focus == null:
		return 0.0

	if _fog_altitude_target == null or not is_instance_valid(_fog_altitude_target):
		_fog_altitude_target = _find_altitude_target()

	if _fog_altitude_target == null:
		return 0.0

	var distance: float = _fog_altitude_target.global_position.distance_to(_vista_focus.global_position)
	# The view opens up over a very long walk (vista_start_distance to vista_full_distance), eased so the
	# first stretch changes almost nothing, and the value only ever creeps (see `_vista_creep`): the
	# player never sees the fog thin or the far trees and lights appear, there is only a sense that the
	# air has gradually cleared by the time they reach the overlook.
	var linear: float = 1.0 - smoothstep(vista_full_distance, maxf(vista_start_distance, vista_full_distance + 1.0), distance)
	var reach_linear: float = 1.0 - smoothstep(vista_full_distance, maxf(vista_reach_distance, vista_full_distance + 1.0), distance)
	# The reach only ever creeps, however fast the walk (it lags behind a quick one); a jump in the position (a teleport, a loaded game) is taken at once.
	if _last_vista_distance >= 0.0 and absf(distance - _last_vista_distance) > TELEPORT_DISTANCE:
		_reach_ready = false

	_last_vista_distance = distance
	_reach_creep(pow(reach_linear, vista_ease_power))
	return _vista_creep(pow(linear, vista_ease_power))


## Moves the vista blend towards `target` no faster than `vista_max_rate` per second (a jump of more than a
## quarter, a teleport or a loaded game, is taken at once).
func _vista_creep(target: float) -> float:
	if not _vista_creep_ready or absf(target - _vista_smoothed) > 0.25:
		_vista_smoothed = target
		_vista_creep_ready = true
		return target

	_vista_smoothed = move_toward(_vista_smoothed, target, vista_max_rate * get_process_delta_time())
	return _vista_smoothed


## The reach of the fog, moved towards `target` no faster than `vista_reach_max_rate` per second (the first time, or after a jump in the position, at once).
func _reach_creep(target: float) -> void:
	if not _reach_ready:
		_reach_smoothed = target
		_reach_ready = true
		return

	_reach_smoothed = move_toward(_reach_smoothed, target, vista_reach_max_rate * get_process_delta_time())


## The fog and the camera distance follow the low altitude values (with their curve, so the
## forest stays dense until the player is close), the light rises to the vista values.
## The reach of the fog (its depth and the camera's far plane) has a blend of its own, which opens later (`vista_reach_distance`).
func _apply_vista(vista: float) -> void:
	var virtual_altitude: float = lerpf(fog_reduction_start_altitude, fog_reduction_end_altitude, _reach_smoothed)
	_update_dream_fog_for_altitude(virtual_altitude)
	_follow_player_fog_height()
	_update_dream_camera_distance_for_altitude(virtual_altitude)

	var light: float = pow(vista, maxf(0.1, altitude_visibility_curve))
	var reach: float = pow(_reach_smoothed, maxf(0.1, altitude_visibility_curve))

	# The valley mist: depth fog that builds up with distance, in a cool grey that the moon lights.
	environment.fog_density = lerpf(environment.fog_density, vista_mist_density, light)
	environment.fog_depth_begin = lerpf(environment.fog_depth_begin, vista_mist_begin, reach)
	environment.fog_depth_end = maxf(environment.fog_depth_begin + 1.0, lerpf(environment.fog_depth_end, vista_mist_end, reach))
	environment.fog_depth_curve = lerpf(_base_fog_curve, vista_mist_curve, reach)
	environment.fog_light_color = _base_fog_color.lerp(vista_mist_color, light)
	environment.fog_light_energy = lerpf(_base_fog_energy, vista_mist_energy, light)
	environment.fog_sky_affect = lerpf(environment.fog_sky_affect, vista_mist_sky_affect, light)
	# Bloom: only on the overlook (it is a whole-screen pass), fading in with the view.
	if vista_glow_intensity > 0.0 and light > 0.02:
		environment.glow_enabled = true
		environment.glow_intensity = vista_glow_intensity * light
		environment.glow_bloom = vista_glow_bloom
		environment.glow_hdr_threshold = vista_glow_threshold
		environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	elif environment.glow_enabled:
		environment.glow_enabled = false
	environment.fog_height = lerpf(environment.fog_height, vista_mist_height, light)
	environment.fog_height_density = lerpf(environment.fog_height_density, vista_mist_height_density, light)
	environment.ambient_light_energy = lerpf(_base_ambient_energy, maxf(vista_ambient_energy, _base_ambient_energy), light)
	environment.background_energy_multiplier = _base_background_energy * lerpf(1.0, low_altitude_background_multiplier, light)
	if _runtime_moon == null or not is_instance_valid(_runtime_moon):
		_runtime_moon = _find_moon_light()

	if _runtime_moon != null:
		_runtime_moon.light_energy = lerpf(_base_moon_energy, maxf(vista_moon_energy, _base_moon_energy), light)


# ============================================================
# ENVIRONMENT APPLICATION
# ============================================================

func apply_environment() -> void:
	_make_environment_local()

	if environment == null:
		return

	var settings: Dictionary = _get_profile_settings()
	var quality_preset: int = _get_quality_preset()
	_forest_fog = DREAM_FOREST_FOG[quality_preset]

	var exterior: float = clampf(
		exterior_visibility,
		0.5,
		1.5
	)

	var interior: float = clampf(
		interior_fill,
		0.5,
		1.5
	)

	var fog_strength: float = clampf(
		fog_amount,
		0.0,
		1.8
	)

	_cache_runtime_values(
		settings,
		fog_strength,
		exterior,
		interior
	)

	_apply_background(
		environment,
		settings,
		exterior
	)

	_apply_ambient_light(
		environment,
		settings,
		interior
	)

	_apply_fog(
		environment,
		settings,
		exterior,
		fog_strength
	)

	_apply_tonemapping(
		environment,
		settings
	)

	_apply_image_adjustments(
		environment,
		settings
	)

	_apply_ssao(
		environment,
		settings,
		quality_preset
	)

	_apply_expensive_effects(
		environment,
		quality_preset
	)
	_base_volumetric_fog_density = (
		environment.volumetric_fog_density
	)

	_apply_moon_light(
		settings,
		exterior,
		quality_preset
	)

	_reapply_saved_brightness(settings)


func _cache_runtime_values(
	settings: Dictionary,
	fog_strength: float,
	exterior: float,
	interior: float
) -> void:
	_base_fog_density = clampf(
		float(settings["fog_density"])
		* fog_strength,
		0.0,
		1.0
	)

	_base_fog_height = float(
		settings["fog_height"]
	)

	_base_fog_height_density = (
		float(settings["fog_height_density"])
		* fog_strength
	)

	_base_moon_energy = (
		float(settings["moon_energy"])
		* exterior
	)

	_base_ambient_energy = (
		float(settings["ambient_energy"])
		* interior
	)

	_base_background_energy = (
		float(settings["background_energy"])
		* exterior
	)

	_base_fog_sky_affect = float(
		settings["fog_sky_affect"]
	)

	_runtime_values_ready = true


func _make_environment_local() -> void:
	if environment == null:
		environment = Environment.new()
		environment.resource_local_to_scene = true
		return

	if environment.resource_local_to_scene:
		return

	var local_environment: Environment = (
		environment.duplicate(true)
		as Environment
	)

	if local_environment == null:
		return

	local_environment.resource_local_to_scene = true
	environment = local_environment


func _get_quality_preset() -> int:
	if Engine.is_editor_hint():
		return QUALITY_HIGH

	return clampi(
		GameSettings.get_quality_preset(),
		QUALITY_LOW,
		QUALITY_ULTRA
	)


func _on_quality_preset_changed(
	_preset: int
) -> void:
	apply_environment()


func _reapply_saved_brightness(
	settings: Dictionary
) -> void:
	if Engine.is_editor_hint():
		return

	if environment == null:
		return

	environment.set_meta(
		BASE_BRIGHTNESS_META,
		float(settings["brightness"])
	)

	environment.set_meta(
		BASE_ADJUSTMENT_ENABLED_META,
		true
	)

	GameSettings.set_brightness_percent(
		GameSettings.get_brightness_percent(),
		false
	)


# ============================================================
# RUNTIME ALTITUDE FOG
# ============================================================

func _update_dream_fog_for_altitude(
	altitude: float
) -> void:
	var blend: float = _get_dream_visibility_blend(altitude)

	var density_multiplier: float = lerpf(
		1.0,
		low_altitude_fog_density_multiplier,
		blend
	)

	var height_density_multiplier: float = lerpf(
		1.0,
		low_altitude_height_density_multiplier,
		blend
	)

	environment.fog_density = (
		_base_fog_density
		* density_multiplier
	)

	environment.fog_height_density = (
		_base_fog_height_density
		* height_density_multiplier
	)
	environment.fog_depth_begin = lerpf(
		float(_forest_fog["depth_begin"]),
		low_altitude_fog_depth_begin,
		blend
	)
	environment.fog_depth_end = maxf(
		environment.fog_depth_begin + 1.0,
		lerpf(
			float(_forest_fog["depth_end"]),
			low_altitude_fog_depth_end,
			blend
		)
	)

	# The sky is fully fogged in the forest, then the night sky is revealed
	# as the fog clears for the city vista.
	environment.fog_sky_affect = lerpf(
		_base_fog_sky_affect,
		0.0,
		blend
	)

	if environment.volumetric_fog_enabled:
		environment.volumetric_fog_density = (
			_base_volumetric_fog_density
			* density_multiplier
		)

	if fog_height_follows_descent:
		var descent: float = minf(
			altitude - fog_reduction_start_altitude,
			0.0
		)

		environment.fog_height = (
			_base_fog_height + descent
		)
	else:
		environment.fog_height = _base_fog_height


func _restore_base_dream_fog() -> void:
	# (The colour and strength of the fog light are given back every frame too: the blackout multiplies what it finds, so it must find the base each time, in the vista and out of it.)
	environment.fog_light_color = _base_fog_color
	environment.fog_light_energy = _base_fog_energy
	environment.fog_density = _base_fog_density
	environment.fog_height = _base_fog_height
	environment.fog_height_density = (
		_base_fog_height_density
	)
	environment.fog_depth_begin = float(_forest_fog["depth_begin"])
	environment.fog_depth_end = maxf(
		float(_forest_fog["depth_end"]),
		float(_forest_fog["depth_begin"]) + 1.0
	)
	environment.fog_sky_affect = _base_fog_sky_affect
	environment.volumetric_fog_density = (
		_base_volumetric_fog_density
	)


# ============================================================
# RUNTIME ALTITUDE VISIBILITY
# ============================================================

func _update_dream_camera_distance_for_altitude(
	altitude: float
) -> void:
	var active_camera: Camera3D = get_viewport().get_camera_3d()

	if active_camera == null:
		return
	# A camera that keeps its own render distance (the waiting shed's tape) is left as it is.
	if active_camera.has_meta(&"keep_far"):
		return

	var blend: float = _get_dream_visibility_blend(altitude)
	var target_far_distance: float = lerpf(
		float(_forest_fog["camera_far"]),
		low_altitude_camera_far_distance,
		blend
	)

	active_camera.far = maxf(
		active_camera.near + 1.0,
		target_far_distance
	)


## The ground fog layer sits at a fixed world height, so it grew denser as the
## terrain dropped away below it. Following the player keeps the fog around
## them identical to the wagon at any height.
func _follow_player_fog_height() -> void:
	if (
		_fog_altitude_target == null
		or not is_instance_valid(_fog_altitude_target)
	):
		_fog_altitude_target = _find_altitude_target()

	if _fog_altitude_target == null:
		return

	environment.fog_height = (
		_fog_altitude_target.global_position.y
		+ (_base_fog_height - forest_fog_reference_altitude)
	)


func _apply_forest_camera_distance() -> void:
	var active_camera: Camera3D = get_viewport().get_camera_3d()

	if active_camera == null:
		return
	# A camera that keeps its own render distance (the waiting shed's tape) is left as it is.
	if active_camera.has_meta(&"keep_far"):
		return

	active_camera.far = maxf(
		active_camera.near + 1.0,
		float(_forest_fog["camera_far"])
	)


func _restore_dream_camera_distance() -> void:
	var active_camera: Camera3D = get_viewport().get_camera_3d()

	if active_camera == null:
		return
	# A camera that keeps its own render distance (the waiting shed's tape) is left as it is.
	if active_camera.has_meta(&"keep_far"):
		return

	active_camera.far = maxf(
		active_camera.near + 1.0,
		low_altitude_camera_far_distance
	)


# ============================================================
# RUNTIME ALTITUDE LIGHTING
# ============================================================

func _update_dream_lighting_for_altitude(
	altitude: float
) -> void:
	var blend: float = _get_descending_altitude_blend(
		altitude,
		lighting_boost_start_altitude,
		lighting_boost_end_altitude
	)

	environment.ambient_light_energy = (
		_base_ambient_energy
		* lerpf(
			1.0,
			low_altitude_ambient_multiplier,
			blend
		)
	)

	environment.background_energy_multiplier = (
		_base_background_energy
		* lerpf(
			1.0,
			low_altitude_background_multiplier,
			blend
		)
	)

	if (
		_runtime_moon == null
		or not is_instance_valid(_runtime_moon)
	):
		_runtime_moon = _find_moon_light()

	if _runtime_moon != null:
		_runtime_moon.light_energy = (
			_base_moon_energy
			* lerpf(
				1.0,
				low_altitude_moon_multiplier,
				blend
			)
		)


func _restore_base_dream_lighting() -> void:
	environment.ambient_light_energy = (
		_base_ambient_energy
	)

	environment.background_energy_multiplier = (
		_base_background_energy
	)

	if (
		_runtime_moon == null
		or not is_instance_valid(_runtime_moon)
	):
		_runtime_moon = _find_moon_light()

	if _runtime_moon != null:
		_runtime_moon.light_energy = _base_moon_energy


func _get_descending_altitude_blend(
	altitude: float,
	start_altitude: float,
	end_altitude: float
) -> float:
	var safe_end_altitude: float = minf(
		end_altitude,
		start_altitude - 0.1
	)

	var altitude_range: float = (
		start_altitude - safe_end_altitude
	)

	var blend: float = clampf(
		(start_altitude - altitude)
		/ altitude_range,
		0.0,
		1.0
	)

	return blend * blend * (3.0 - 2.0 * blend)


func _get_dream_visibility_blend(altitude: float) -> float:
	var smooth_blend: float = _get_descending_altitude_blend(
		altitude,
		fog_reduction_start_altitude,
		fog_reduction_end_altitude
	)

	return pow(
		smooth_blend,
		maxf(0.1, altitude_visibility_curve)
	)


func _find_altitude_target() -> Node3D:
	if not fog_altitude_target_path.is_empty():
		var assigned_target: Node3D = (
			get_node_or_null(
				fog_altitude_target_path
			)
			as Node3D
		)

		if assigned_target != null:
			return assigned_target

	# The scene this node belongs to (not the tree's current scene: the menu's night is also seen while another scene is the current one).
	var current_scene: Node = owner if owner != null else get_tree().current_scene

	if current_scene != null:
		var player_node: Node3D = (
			current_scene.find_child(
				"Player",
				true,
				false
			)
			as Node3D
		)

		if player_node != null:
			return player_node

	return get_viewport().get_camera_3d()


# ============================================================
# PROFILE VALUES
# ============================================================

func _get_profile_settings() -> Dictionary:
	match profile:
		EnvironmentProfile.MAIN_MENU:
			# The menu shares the forest look of the dream intro (fog colour, sky,
			# moon, volumetric mist), so both scenes feel like the same night.
			var menu_settings: Dictionary = _get_dream_intro_profile()
			# Same fog colour and sky, but the player has no flashlight in
			# the menu, so the moon and ambient light are brighter to keep
			# the scenery readable.
			menu_settings["moon_energy"] = 0.36
			menu_settings["ambient_energy"] = 0.22
			return menu_settings

		_:
			return _get_dream_intro_profile()


func _get_dream_intro_profile() -> Dictionary:
	return {
		"background_color": Color("#050916"),
		"background_energy": 0.22,

		"ambient_color": Color("#3f5068"),
		"ambient_energy": 0.055,

		# The atmosphere has a controlled blue-grey floor, while the steeper
		# depth curve keeps nearby and mid-distance geometry dark.
		"fog_color": Color("#26363a"),
		"fog_energy": 0.24,
		"fog_density": 0.78,
		"fog_height": 1.30,
		"fog_height_density": 0.18,
		"fog_sky_affect": 1.0,
		"fog_sun_scatter": 0.0,

		"exposure": 0.92,
		"agx_contrast": 1.15,
		"brightness": 0.95,
		"contrast": 1.03,
		"saturation": 0.82,

		"ssao_intensity": 0.95,

		"moon_color": Color("#8fa8c4"),
		"moon_energy": 0.048,
		"moon_specular": 0.08,
		"moon_shadow_opacity": 0.72,
		"moon_volumetric_energy": 0.0
	}


func _get_main_menu_profile() -> Dictionary:
	return {
		"background_color": Color("#091225"),
		"background_energy": 0.32,

		"ambient_color": Color("#566c87"),
		"ambient_energy": 0.18,

		"fog_color": Color("#111a2b"),
		"fog_energy": 0.55,
		"fog_density": 0.98,

		"fog_height": 1.30,
		"fog_height_density": 0.0,
		"fog_sky_affect": 1.0,
		"fog_sun_scatter": 0.04,

		"exposure": 0.98,
		"agx_contrast": 1.10,
		"brightness": 1.0,
		"contrast": 1.02,
		"saturation": 0.84,

		"ssao_intensity": 0.80,

		"moon_color": Color("#9db7d2"),
		"moon_energy": 0.85,
		"moon_specular": 0.10,
		"moon_shadow_opacity": 0.66,
		"moon_volumetric_energy": 0.20
	}


# ============================================================
# BACKGROUND
# ============================================================

func _apply_background(
	env: Environment,
	settings: Dictionary,
	exterior: float
) -> void:
	env.background_energy_multiplier = (
		float(settings["background_energy"])
		* exterior
	)

	if _is_forest_profile():
		# A flat background colour is never fogged by the engine, so fully
		# fogged foliage rendered visibly lighter than the sky behind it. A
		# flat-colour sky goes through the same fog as every mesh, so distant
		# geometry and sky end up the same colour.
		env.background_mode = Environment.BG_SKY
		env.sky = _get_dream_sky(settings["background_color"])
		return

	env.background_mode = Environment.BG_COLOR
	env.background_color = settings["background_color"]


func _get_dream_sky(color: Color) -> Sky:
	if _dream_sky == null:
		var sky_material: ProceduralSkyMaterial = (
			ProceduralSkyMaterial.new()
		)
		sky_material.sun_angle_max = 0.0
		_dream_sky = Sky.new()
		_dream_sky.sky_material = sky_material
		# Ambient and reflections do not use the sky, so skip its cubemap.
		_dream_sky.radiance_size = Sky.RADIANCE_SIZE_32

	var material: ProceduralSkyMaterial = (
		_dream_sky.sky_material as ProceduralSkyMaterial
	)
	material.sky_top_color = color
	material.sky_horizon_color = color
	material.ground_horizon_color = color
	material.ground_bottom_color = color
	return _dream_sky


# ============================================================
# AMBIENT LIGHT
# ============================================================

func _apply_ambient_light(
	env: Environment,
	settings: Dictionary,
	interior: float
) -> void:
	env.ambient_light_source = (
		Environment.AMBIENT_SOURCE_COLOR
	)

	env.ambient_light_color = settings["ambient_color"]

	env.ambient_light_energy = (
		float(settings["ambient_energy"])
		* interior
	)

	env.ambient_light_sky_contribution = 0.0

	env.reflected_light_source = (
		Environment.REFLECTION_SOURCE_DISABLED
	)


# ============================================================
# FOG
# ============================================================

func _apply_fog(
	env: Environment,
	settings: Dictionary,
	exterior: float,
	fog_strength: float
) -> void:
	env.fog_enabled = fog_strength > 0.0
	env.fog_light_color = settings["fog_color"]

	env.fog_light_energy = (
		float(settings["fog_energy"])
		* exterior
	)

	env.fog_height = float(
		settings["fog_height"]
	)

	env.fog_height_density = (
		float(settings["fog_height_density"])
		* fog_strength
	)

	env.fog_sky_affect = float(
		settings["fog_sky_affect"]
	)

	env.fog_sun_scatter = float(
		settings["fog_sun_scatter"]
	)

	env.fog_aerial_perspective = 0.0

	_apply_dream_depth_fog(
		env,
		settings,
		fog_strength
	)

	env.volumetric_fog_enabled = false
	_base_fog_color = env.fog_light_color
	_base_fog_energy = env.fog_light_energy
	_base_fog_curve = env.fog_depth_curve


func _apply_dream_depth_fog(
	env: Environment,
	settings: Dictionary,
	fog_strength: float
) -> void:
	env.fog_mode = Environment.FOG_MODE_DEPTH

	env.fog_density = clampf(
		float(settings["fog_density"])
		* fog_strength,
		0.0,
		1.0
	)
	env.fog_depth_begin = float(_forest_fog["depth_begin"])
	env.fog_depth_end = maxf(
		float(_forest_fog["depth_end"]),
		float(_forest_fog["depth_begin"]) + 1.0
	)
	env.fog_depth_curve = float(_forest_fog["depth_curve"])


func _apply_menu_distance_fog(
	env: Environment,
	settings: Dictionary,
	fog_strength: float
) -> void:
	env.fog_mode = Environment.FOG_MODE_DEPTH

	env.fog_density = clampf(
		float(settings["fog_density"])
		* fog_strength,
		0.0,
		1.0
	)

	env.fog_depth_begin = menu_fog_begin

	env.fog_depth_end = maxf(
		menu_fog_end,
		menu_fog_begin + 1.0
	)

	env.fog_depth_curve = menu_fog_curve


# ============================================================
# TONEMAPPING
# ============================================================

func _apply_tonemapping(
	env: Environment,
	settings: Dictionary
) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_AGX

	env.tonemap_exposure = float(
		settings["exposure"]
	)

	env.tonemap_agx_contrast = float(
		settings["agx_contrast"]
	)

	env.tonemap_agx_white = 16.29


func _apply_image_adjustments(
	env: Environment,
	settings: Dictionary
) -> void:
	env.adjustment_enabled = true

	env.adjustment_brightness = float(
		settings["brightness"]
	)

	env.adjustment_contrast = float(
		settings["contrast"]
	)

	env.adjustment_saturation = float(
		settings["saturation"]
	)


# ============================================================
# SSAO
# ============================================================

func _apply_ssao(
	env: Environment,
	settings: Dictionary,
	quality_preset: int
) -> void:
	if quality_preset == QUALITY_LOW:
		env.ssao_enabled = false
		return

	env.ssao_enabled = true

	env.ssao_intensity = float(
		settings["ssao_intensity"]
	)

	if quality_preset == QUALITY_MEDIUM:
		env.ssao_radius = 0.50
		env.ssao_power = 1.15
		env.ssao_detail = 0.15
		env.ssao_sharpness = 0.82
	else:
		env.ssao_radius = 0.55
		env.ssao_power = 1.20
		env.ssao_detail = 0.30
		env.ssao_sharpness = 0.86

	env.ssao_horizon = 0.04
	env.ssao_light_affect = 0.0
	env.ssao_ao_channel_affect = 0.0


func _apply_expensive_effects(
	env: Environment,
	quality_preset: int
) -> void:
	env.glow_enabled = false
	env.ssil_enabled = false
	env.sdfgi_enabled = false

	var ultra_ssr_enabled: bool = (
		quality_preset == QUALITY_ULTRA
		and _is_forest_profile()
	)
	var dream_mist_enabled: bool = (
		_is_forest_profile()
		and bool(_forest_fog["volumetric"])
	)

	env.ssr_enabled = ultra_ssr_enabled
	env.volumetric_fog_enabled = dream_mist_enabled

	if ultra_ssr_enabled:
		env.ssr_max_steps = 72
		env.ssr_fade_in = 0.12
		env.ssr_fade_out = 2.4
		env.ssr_depth_tolerance = 0.18

	if dream_mist_enabled:
		# Only High and Ultra render the volume; its length stays inside the
		# depth fog so it never extends past the point where geometry fades.
		env.volumetric_fog_density = float(
			_forest_fog["volumetric_density"]
		)
		# Pure-black albedo prevents all lights from brightening the fog. A low,
		# uniform emission supplies only the muted atmospheric haze visible in
		# the reference, independent of mesh materials and flashlight direction.
		env.volumetric_fog_albedo = Color.BLACK
		env.volumetric_fog_emission = Color("#26363a")
		env.volumetric_fog_emission_energy = float(
			_forest_fog["volumetric_emission_energy"]
		)
		env.volumetric_fog_anisotropy = 0.0
		env.volumetric_fog_length = float(
			_forest_fog["volumetric_length"]
		)
		env.volumetric_fog_detail_spread = 1.80
		env.volumetric_fog_gi_inject = 0.0
		env.volumetric_fog_ambient_inject = 0.0
		env.volumetric_fog_sky_affect = 1.0
		env.volumetric_fog_temporal_reprojection_enabled = true
		env.volumetric_fog_temporal_reprojection_amount = 0.82


# ============================================================
# MOON
# ============================================================

func _apply_moon_light(
	settings: Dictionary,
	exterior: float,
	quality_preset: int
) -> void:
	var moon: DirectionalLight3D = _find_moon_light()

	if moon == null:
		push_warning(
			"HorrorNightEnvironment: MoonLight was not found. "
			+ "Assign Moon Light Path or name the node MoonLight."
		)
		return

	_runtime_moon = moon
	moon.light_color = settings["moon_color"]

	moon.light_energy = (
		float(settings["moon_energy"])
		* exterior
	)

	moon.light_indirect_energy = 0.0

	moon.light_specular = float(
		settings["moon_specular"]
	)

	moon.rotation_degrees = moon_angle_degrees

	_apply_moon_shadow_quality(
		moon,
		quality_preset
	)

	moon.shadow_opacity = float(
		settings["moon_shadow_opacity"]
	)

	moon.shadow_bias = 0.035
	moon.shadow_normal_bias = 0.65
	moon.shadow_blur = 1.55

	moon.light_volumetric_fog_energy = (
		float(settings["moon_volumetric_energy"])
		if _is_forest_profile()
		else 0.0
	)


func _apply_moon_shadow_quality(
	moon: DirectionalLight3D,
	quality_preset: int
) -> void:
	# Moon shadows are the most expensive single effect in the forest, and
	# the moon is dim, so Low skips them and each higher preset adds more.
	if quality_preset == QUALITY_LOW:
		moon.shadow_enabled = false
		return

	moon.shadow_enabled = true

	if quality_preset == QUALITY_MEDIUM:
		moon.directional_shadow_mode = (
			DirectionalLight3D.SHADOW_ORTHOGONAL
		)

		moon.directional_shadow_max_distance = 18.0
		moon.directional_shadow_fade_start = 0.75
		moon.directional_shadow_blend_splits = false
		moon.directional_shadow_pancake_size = 10.0
		return

	if quality_preset == QUALITY_HIGH:
		moon.directional_shadow_mode = (
			DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		)

		moon.directional_shadow_split_1 = 0.25
		moon.directional_shadow_max_distance = 32.0
		moon.directional_shadow_fade_start = 0.80
		moon.directional_shadow_blend_splits = false
		moon.directional_shadow_pancake_size = 12.0
		return

	moon.directional_shadow_mode = (
		DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	)

	moon.directional_shadow_split_1 = 0.10
	moon.directional_shadow_split_2 = 0.25
	moon.directional_shadow_split_3 = 0.50
	moon.directional_shadow_max_distance = 42.0
	moon.directional_shadow_fade_start = 0.82
	moon.directional_shadow_blend_splits = true
	moon.directional_shadow_pancake_size = 12.0


func _find_moon_light() -> DirectionalLight3D:
	if not moon_light_path.is_empty():
		var assigned_moon: DirectionalLight3D = (
			get_node_or_null(moon_light_path)
			as DirectionalLight3D
		)

		if assigned_moon != null:
			return assigned_moon

	var scene_parent: Node = get_parent()

	if scene_parent == null:
		return null

	return (
		scene_parent.find_child(
			"MoonLight",
			true,
			false
		)
		as DirectionalLight3D
	)


## Both the dream intro and the main menu use the forest atmosphere.
func _is_forest_profile() -> bool:
	return (
		profile == EnvironmentProfile.DREAM_INTRO
		or profile == EnvironmentProfile.MAIN_MENU
	)
