extends SpotLight3D

## The player pressed the flashlight key and it is now `is_on`. (Scripted changes do not raise it.)
signal toggled_by_player(is_on: bool)

@export var required_item_id: String = "flashlight"
@export var flashlight_starts_on: bool = false
@export var flashlight_input_enabled: bool = true

@export_category("Startup Flicker")
@export var startup_flicker_enabled: bool = true
## 100: the light never comes on perfectly, it always stutters first (the pattern is random).
@export var startup_flicker_chance_percent: int = 100
@export var startup_flicker_duration_min: float = 0.65
@export var startup_flicker_duration_max: float = 1.0
@export var startup_flicker_on_time_min: float = 0.08
@export var startup_flicker_on_time_max: float = 0.28
@export var startup_flicker_off_time_min: float = 0.045
@export var startup_flicker_off_time_max: float = 0.16

@export_category("Continuous Flicker")
@export var flicker_enabled: bool = false
@export var flicker_chance_percent: int = 10
@export var flicker_interval_min: float = 0.05
@export var flicker_interval_max: float = 0.2

@export_category("Beam Movement")
# 0m = most centered
# 3m or more = default hand feel
@export var shift_reference_distance: float = 3.0

# Flashlight uses its own long probe
@export var probe_distance: float = 8.0
@export var probe_origin_offset: float = 0.05

## Where the hand holds the flashlight, in the view's frame (x right, y up, -z ahead): at chest height below the eyes, to the right, a little ahead, as
## a real one is held; its light comes from below the eyes, so the shadows it throws fall up and away (never from above the head).
@export var hand_offset: Vector3 = Vector3(0.17, -0.3, -0.05)
## Close to a surface a real torch's hotspot is not a white blot: the light is dimmed (by its colour's brightness, the strength the scenes set left
## alone) to `near_dim_fraction` when what it points at is `near_dim_from` metres away or nearer, back to full from `near_dim_to`.
@export_range(0.1, 1.0, 0.05) var near_dim_fraction: float = 0.45
@export var near_dim_from: float = 0.3
@export var near_dim_to: float = 1.6
## How fast the dimming is let go again (a fraction a second) when what is in front goes away: dimming is quick (`near_dim_speed`, so a wall met is never a white blot), brightening is
## slow, so that the light never flares on what it is still lighting (a gate whose leaf stops blocking the view's ray as it begins to swing).
@export var near_dim_release_speed: float = 1.2
@export var near_dim_speed: float = 6.0

@export var center_forward_offset: float = 0.08
@export var center_right_offset: float = 0.05
@export var center_down_offset: float = -0.04

@export var follow_speed: float = 12.0
@export var aim_follow_speed: float = 6.0
@export var distance_follow_speed: float = 8.0
## The beam's sense of depth (how far away what it lights is): it follows a nearer surface at `distance_follow_speed`, but a surface that goes away only at
## `depth_release_speed` (a rate a second). The view's ray can lose what is in front for a frame or for good without anything having moved: it slips between the
## boards of a fence gate, or a door switches its collision off while it swings. Followed at once, the beam's aim, its hand position and its dimming would all jump
## (the light sweeping across the gate and flaring); followed slowly, the light stays on what it lights and moves on with the view.
@export var depth_release_speed: float = 1.6
@export var shift_follow_speed: float = 8.0

# Occlusion-aware correction
@export var occlusion_check_steps: int = 6
@export var beam_start_offset: float = 0.03
@export var beam_end_tolerance: float = 0.06

var flashlight_on: bool = true
## While true the key does nothing (a scene that has the flashlight in its own hands).
var toggle_locked: bool = false
## The flashlight is broken (a story beat, see `set_failed`): it gives no light and the key does nothing until it is repaired.
var failed: bool = false
## A scene aims the beam itself (a scared hand): while on, the beam points along `scripted_aim_direction` (a world
## direction) instead of where the view points, following it `scripted_aim_speed` times as fast as usual.
var scripted_aim_on: bool = false
var scripted_aim_direction: Vector3 = Vector3.FORWARD
var scripted_aim_speed: float = 1.0
## While a script holds the light's strength (`begin_scripted_light`), the key may still switch it on and off (true): the light is then shown only while it is switched on (`flashlight_on`), at the script's strength.
var scripted_keeps_key: bool = false
var flicker_timer: float = 0.0
var flicker_forced_off: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var startup_flicker_active: bool = false
var startup_flicker_timer: float = 0.0
var startup_flicker_time_remaining: float = 0.0
var startup_flicker_forced_off: bool = false

var player: Node = null
var camera: Camera3D = null

# Store the flashlight's original position relative to the camera.
var original_camera_local_position: Vector3 = Vector3.ZERO
var has_camera_local_position: bool = false

var smoothed_distance: float = 0.0
var has_smoothed_distance: bool = false

var current_shift_t: float = 0.0
var has_shift_t: bool = false

var smoothed_aim_target: Vector3 = Vector3.ZERO
var has_smoothed_aim_target: bool = false

var ray_exclude_rids: Array[RID] = []

var probed_target_point: Vector3 = Vector3.ZERO
var probed_distance: float = 0.0
## The beam's depth (see `depth_release_speed`) and the point it makes along the view's ray.
var beam_depth: float = 0.0
var has_beam_depth: bool = false
var beam_target_point: Vector3 = Vector3.ZERO
## How much of its light the flashlight gives now (`_dim_near_surfaces`: less close to a surface), and its own colours.
var near_dim: float = 1.0
var _base_color: Color = Color.WHITE
var _fill_base_color: Color = Color.WHITE
var _has_base_color: bool = false

## A script has taken over the light (see `begin_scripted_light`).
var _scripted: bool = false
var _scripted_on: bool = true
var _scripted_energy: float = 1.0
var _base_energy: float = 0.0
var _fill: SpotLight3D = null
var _fill_base_energy: float = 0.0


func _ready() -> void:
	rng.randomize()
	flashlight_on = flashlight_starts_on
	player = _find_player()

	_refresh_references()
	visible = false


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = _find_player()
		_refresh_references()
	elif camera == null or not is_instance_valid(camera):
		_refresh_references()

	if camera != null and not has_camera_local_position:
		original_camera_local_position = hand_offset
		has_camera_local_position = true

	if _can_toggle_flashlight() and (not _scripted or scripted_keeps_key) and not toggle_locked and Input.is_action_just_pressed("flashlight"):
		player_toggle()

	_update_dynamic_flashlight(delta)

	if _scripted:
		_apply_scripted_light()
		return

	if _should_emit_light():
		if startup_flicker_active:
			_update_startup_flicker(delta)
		else:
			_update_flicker(delta)
	else:
		_reset_light_effects()
		visible = false


## A script takes over the light for a moment (a scare): it is on or off, at a fraction of its strength,
## as `set_scripted_light` says, the key does nothing, and the beam still follows the view. End it
## with `end_scripted_light`.
func begin_scripted_light() -> void:
	if _scripted:
		return

	_scripted = true
	_reset_light_effects()
	_base_energy = light_energy
	_fill = get_node_or_null("FlashlightFill") as SpotLight3D
	_fill_base_energy = _fill.light_energy if _fill != null else 0.0
	_scripted_on = flashlight_on
	_scripted_energy = 1.0


func set_scripted_light(on: bool, energy_fraction: float = 1.0) -> void:
	_scripted_on = on
	_scripted_energy = energy_fraction
	_apply_scripted_light()


## Gives the light back at full strength (the caller then switches it on or off).
func end_scripted_light() -> void:
	if not _scripted:
		return

	_scripted = false
	scripted_keeps_key = false
	light_energy = _base_energy
	if _fill != null:
		_fill.light_energy = _fill_base_energy


func _apply_scripted_light() -> void:
	visible = _scripted_on and (flashlight_on or not scripted_keeps_key)
	light_energy = _base_energy * _scripted_energy
	if _fill != null:
		_fill.light_energy = _fill_base_energy * _scripted_energy


## What the flashlight key does: switches the light on or off (on with the usual start-up flicker).
func player_toggle() -> void:
	flashlight_on = not flashlight_on

	if flashlight_on:
		_begin_startup_flicker()
	else:
		_reset_light_effects()

	toggled_by_player.emit(flashlight_on)


func set_flashlight_input_enabled(enabled: bool) -> void:
	flashlight_input_enabled = enabled

	if not flashlight_input_enabled:
		flashlight_on = false
		_reset_light_effects()
		visible = false


## Switches the light on from script, as if the key had been pressed (with the usual start-up
## flicker). Does nothing while the flashlight cannot be used.
func turn_on() -> void:
	if not _can_toggle_flashlight():
		return

	flashlight_on = true
	_begin_startup_flicker()


## The flashlight stops working (`value` true: no light, the key does nothing; its switch is left as it was) or is repaired (false: if it was on it comes
## back with the usual start-up flicker). The story uses it for the stretch between the unfinished house's escape and Lucas's token.
func set_failed(value: bool) -> void:
	if failed == value:
		return

	failed = value
	_reset_light_effects()
	if failed:
		visible = false
	elif flashlight_on and not _scripted:
		_begin_startup_flicker()


## Switches the light off from script. The player can switch it on again.
func turn_off() -> void:
	flashlight_on = false
	_reset_light_effects()
	visible = false


func get_save_state() -> Dictionary:
	return {"is_on": flashlight_on}


func restore_save_state(save_data: Dictionary) -> void:
	flashlight_on = bool(save_data.get("is_on", false))
	_reset_light_effects()
	visible = (
		flashlight_input_enabled
		and flashlight_on
		and _player_has_flashlight()
	)


func _refresh_references() -> void:
	if player != null:
		camera = player.get_node_or_null("Head/Camera3D") as Camera3D
		_refresh_ray_excludes()

		if camera != null and not has_camera_local_position:
			# (The hand, not where the node happens to stand at the start: the camera begins in the head-raise pose.)
			original_camera_local_position = hand_offset
			has_camera_local_position = true
	else:
		camera = null
		ray_exclude_rids.clear()


func _update_dynamic_flashlight(delta: float) -> void:
	if camera == null or not has_camera_local_position:
		return

	_probe_focus_from_camera()
	_update_beam_depth(delta)

	var raw_distance: float = min(beam_depth, shift_reference_distance)

	if not has_smoothed_distance:
		smoothed_distance = raw_distance
		has_smoothed_distance = true
	else:
		var distance_weight: float = clamp(delta * distance_follow_speed, 0.0, 1.0)
		smoothed_distance = lerp(smoothed_distance, raw_distance, distance_weight)

	# Base shift from view distance:
	# 3m = 0 shift
	# 0m = 1 shift
	var base_shift_t: float = 1.0 - (smoothed_distance / max(shift_reference_distance, 0.001))
	base_shift_t = clamp(base_shift_t, 0.0, 1.0)

	var camera_forward: Vector3 = -camera.global_transform.basis.z
	var camera_right: Vector3 = camera.global_transform.basis.x
	var camera_up: Vector3 = camera.global_transform.basis.y

	# Default flashlight position rebuilt from camera space
	var default_pos: Vector3 = camera.to_global(original_camera_local_position)

	# Close-up centered position
	var centered_pos: Vector3 = (
		camera.global_position
		+ (camera_forward * center_forward_offset)
		+ (camera_right * center_right_offset)
		+ (camera_up * center_down_offset)
	)

	# Smart correction:
	# If the beam from the current/right-sided position to the looked-at point is blocked,
	# shift inward only as much as needed to clear the obstacle.
	var target_shift_t: float = _find_required_shift_for_clear_path(
		default_pos,
		centered_pos,
		base_shift_t,
		_path_target_point()
	)

	if not has_shift_t:
		current_shift_t = target_shift_t
		has_shift_t = true
	else:
		var shift_weight: float = clamp(delta * shift_follow_speed, 0.0, 1.0)
		current_shift_t = lerp(current_shift_t, target_shift_t, shift_weight)

	var desired_pos: Vector3 = default_pos.lerp(centered_pos, current_shift_t)
	var pos_weight: float = clamp(delta * follow_speed, 0.0, 1.0)
	global_position = global_position.lerp(desired_pos, pos_weight)

	# The hand points the light at what the eyes look at (the camera probe's hit, or the point `probe_distance` ahead when nothing is hit): the
	# hotspot is in the middle of the view at every distance, though the light comes from the hand below and to the right.
	var desired_aim_target: Vector3 = beam_target_point
	if scripted_aim_on:
		desired_aim_target = global_position + scripted_aim_direction.normalized() * 6.0

	if not has_smoothed_aim_target:
		smoothed_aim_target = desired_aim_target
		has_smoothed_aim_target = true
	else:
		var aim_weight: float = clamp(delta * aim_follow_speed * (scripted_aim_speed if scripted_aim_on else 1.0), 0.0, 1.0)
		smoothed_aim_target = smoothed_aim_target.lerp(desired_aim_target, aim_weight)

	if global_position.distance_squared_to(smoothed_aim_target) > 0.0001:
		look_at(smoothed_aim_target, Vector3.UP)

	_dim_near_surfaces(delta)


## Where the hand's light must reach unblocked (the clear-path check): along the view's ray, never past what the ray meets now (the beam's depth lags behind a surface that came
## nearer, and a point behind a board is always "blocked" by it).
func _path_target_point() -> Vector3:
	var forward: Vector3 = -camera.global_transform.basis.z
	return camera.global_position + forward * (probe_origin_offset + minf(beam_depth, probed_distance))


## Follows the view's ray's depth: quickly toward a nearer surface, slowly toward a farther one (`depth_release_speed`); the beam aims at that depth along the view's ray.
func _update_beam_depth(delta: float) -> void:
	if not has_beam_depth:
		beam_depth = probed_distance
		has_beam_depth = true
	else:
		var rate: float = distance_follow_speed if probed_distance < beam_depth else depth_release_speed
		beam_depth = lerpf(beam_depth, probed_distance, clampf(delta * rate, 0.0, 1.0))
	var forward: Vector3 = -camera.global_transform.basis.z
	beam_target_point = camera.global_position + forward * (probe_origin_offset + beam_depth)


## The player has been moved (and turned about the vertical by `turn` radians, counter-clockwise seen from above) with nothing between the two places for the eye to see: the beam's smoothed aim goes with them, so that it does not swing
## from the old direction to the new one after the move (it follows the view with a lag, and a move that turns the view would show that lag as a lit patch sliding across the leaves). The light itself is a child of the player's hand and has
## moved with the body.
func carry_over(from_origin: Vector3, to_origin: Vector3, turn: float) -> void:
	if has_smoothed_aim_target:
		smoothed_aim_target = to_origin + (smoothed_aim_target - from_origin).rotated(Vector3.UP, turn)


## Dims the light (its colour, the strength left to the scenes) as what it points at comes near: a readable hotspot, not a white blot.
func _dim_near_surfaces(delta: float) -> void:
	if not _has_base_color:
		_base_color = light_color
		var fill: SpotLight3D = get_node_or_null("FlashlightFill") as SpotLight3D
		_fill_base_color = fill.light_color if fill != null else Color.WHITE
		_has_base_color = true

	var wanted: float = lerpf(near_dim_fraction, 1.0, smoothstep(near_dim_from, near_dim_to, beam_depth))
	near_dim = move_toward(near_dim, wanted, delta * (near_dim_speed if wanted < near_dim else near_dim_release_speed))
	light_color = Color(_base_color.r * near_dim, _base_color.g * near_dim, _base_color.b * near_dim, _base_color.a)
	var fill_light: SpotLight3D = get_node_or_null("FlashlightFill") as SpotLight3D
	if fill_light != null:
		fill_light.light_color = Color(_fill_base_color.r * near_dim, _fill_base_color.g * near_dim, _fill_base_color.b * near_dim, _fill_base_color.a)


func _find_required_shift_for_clear_path(
	default_pos: Vector3,
	centered_pos: Vector3,
	base_shift_t: float,
	target_point: Vector3
) -> float:
	var start_pos: Vector3 = default_pos.lerp(centered_pos, base_shift_t)

	# If already clear, keep the normal distance-based shift
	if _is_light_path_clear(start_pos, target_point):
		return base_shift_t

	# Otherwise, search for the minimum extra shift needed to get a clear beam
	var steps: int = max(occlusion_check_steps, 1)

	for i in range(1, steps + 1):
		var step_t: float = float(i) / float(steps)
		var candidate_shift_t: float = lerp(base_shift_t, 1.0, step_t)
		var candidate_pos: Vector3 = default_pos.lerp(centered_pos, candidate_shift_t)

		if _is_light_path_clear(candidate_pos, target_point):
			return candidate_shift_t

	# If nothing cleared it, fall back to the most centered position
	return 1.0


func _is_light_path_clear(from_pos: Vector3, to_pos: Vector3) -> bool:
	var direction: Vector3 = to_pos - from_pos
	var total_distance: float = direction.length()

	if total_distance <= 0.001:
		return true

	var dir: Vector3 = direction / total_distance
	var ray_from: Vector3 = from_pos + (dir * beam_start_offset)
	var ray_to: Vector3 = to_pos

	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ray_from, ray_to)
	# Interaction volumes (Area3D) are not geometry: a beam that treats them as walls aims at the near face of an interaction box (the barricaded door's reaches about 2.5 m in front of it) and swings up-left of the view.
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = ray_exclude_rids

	var result: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)

	if result.is_empty():
		return true

	var hit_pos: Vector3 = result["position"]
	return hit_pos.distance_to(to_pos) <= beam_end_tolerance


func _probe_focus_from_camera() -> void:
	if camera == null:
		probed_target_point = global_position + (-global_transform.basis.z * probe_distance)
		probed_distance = probe_distance
		return

	var from: Vector3 = camera.global_position + (-camera.global_transform.basis.z * probe_origin_offset)
	var to: Vector3 = from + (-camera.global_transform.basis.z * probe_distance)

	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = ray_exclude_rids

	var result: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)

	if result.is_empty():
		probed_target_point = to
		probed_distance = probe_distance
	else:
		probed_target_point = result["position"]
		probed_distance = from.distance_to(probed_target_point)


func _refresh_ray_excludes() -> void:
	ray_exclude_rids.clear()

	if player != null:
		_add_excluded_rids(player)


func _add_excluded_rids(node: Node) -> void:
	var collision_object: CollisionObject3D = node as CollisionObject3D
	if collision_object != null:
		ray_exclude_rids.append(collision_object.get_rid())

	for child in node.get_children():
		_add_excluded_rids(child)


func _begin_startup_flicker() -> void:
	flicker_timer = 0.0
	flicker_forced_off = false

	var should_flicker: bool = (
		startup_flicker_enabled
		and rng.randf_range(0.0, 100.0)
		< clampf(float(startup_flicker_chance_percent), 0.0, 100.0)
	)

	if not should_flicker:
		_reset_startup_flicker()
		visible = true
		return

	startup_flicker_active = true
	# Half the time it starts dark, so the first beat is not always the same.
	startup_flicker_forced_off = rng.randf() < 0.5
	startup_flicker_time_remaining = _random_flicker_duration(
		startup_flicker_duration_min,
		startup_flicker_duration_max
	)
	if startup_flicker_forced_off:
		startup_flicker_timer = _random_flicker_duration(
			startup_flicker_off_time_min,
			startup_flicker_off_time_max
		)
	else:
		startup_flicker_timer = _random_flicker_duration(
			startup_flicker_on_time_min,
			startup_flicker_on_time_max
		)
	visible = not startup_flicker_forced_off


func _update_startup_flicker(delta: float) -> void:
	startup_flicker_time_remaining -= delta

	if startup_flicker_time_remaining <= 0.0:
		_reset_startup_flicker()
		visible = true
		return

	startup_flicker_timer -= delta

	if startup_flicker_timer > 0.0:
		visible = not startup_flicker_forced_off
		return

	if startup_flicker_forced_off:
		startup_flicker_forced_off = false
		startup_flicker_timer = _random_flicker_duration(
			startup_flicker_on_time_min,
			startup_flicker_on_time_max
		)
	else:
		startup_flicker_forced_off = true
		startup_flicker_timer = _random_flicker_duration(
			startup_flicker_off_time_min,
			startup_flicker_off_time_max
		)

	visible = not startup_flicker_forced_off


func _random_flicker_duration(
	minimum_duration: float,
	maximum_duration: float
) -> float:
	var safe_minimum: float = maxf(minimum_duration, 0.001)
	var safe_maximum: float = maxf(maximum_duration, safe_minimum)
	return rng.randf_range(safe_minimum, safe_maximum)


func _reset_startup_flicker() -> void:
	startup_flicker_active = false
	startup_flicker_timer = 0.0
	startup_flicker_time_remaining = 0.0
	startup_flicker_forced_off = false


func _reset_light_effects() -> void:
	_reset_startup_flicker()
	flicker_timer = 0.0
	flicker_forced_off = false


func _update_flicker(delta: float) -> void:
	if not flicker_enabled:
		visible = true
		return

	flicker_timer -= delta

	if flicker_timer <= 0.0:
		flicker_forced_off = rng.randi_range(0, 100) < flicker_chance_percent
		flicker_timer = rng.randf_range(flicker_interval_min, flicker_interval_max)

	visible = not flicker_forced_off


func _should_emit_light() -> bool:
	return flashlight_input_enabled and _player_has_flashlight() and not _player_flashlight_blocked() and flashlight_on and not failed


func _can_toggle_flashlight() -> bool:
	return flashlight_input_enabled and _player_has_flashlight() and not _player_flashlight_blocked() and not failed


func _player_has_flashlight() -> bool:
	#if player != null and player.has_method("has_inventory_item"):
	#	return bool(player.call("has_inventory_item", required_item_id))
	#return false
	return true


func _player_flashlight_blocked() -> bool:
	if player != null and player.has_method("is_flashlight_blocked"):
		return bool(player.call("is_flashlight_blocked"))
	return false


func _find_player() -> Node:
	var current: Node = self

	while current != null:
		if current is CharacterBody3D:
			return current
		current = current.get_parent()

	return null
