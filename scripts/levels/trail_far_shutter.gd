extends TrailEncounter
class_name TrailFarShutter

## A Polaroid taken BEHIND her, on the walk from the altered camp at B toward the signal tower. As she walks across `trigger_point` (on the story's walk line, about 13 units past B's mouth
## and 30 short of the tower, coming over the rise), a camera's flash goes off at `source`, an authored point on the trail a few units back the way she came (where someone would stand to
## photograph her from behind, the camera held up), and its shutter clicks there. The flash lights the trail and the bushes AHEAD of her (one `SpotLight3D` aimed at `aim`, up in
## `flash_rise` and gone over `flash_fall`), and for that instant her own shadow is thrown forward along the trail in front of her: a person's shadow, hers, from a light behind her
## where nobody is. Nothing is there when she turns: no photographer, no camera, nothing to find; no camera turn, nothing said, nothing explained.
## **Her shadow.** She has no body in the game, so a stand-in casts it (`SilhouetteFigure`, standing, her height, at her feet and turned as she faces, following her for the instant of the
## flash): drawn for shadows only and on a render layer of its own (`PROXY_LAYER`), so it is never seen. Only the flash casts it: every other light that casts shadows has that layer taken
## out of its caster mask for the instant of the flash and given back after, and the flash casts nothing else (its own caster mask is the stand-in alone: one small shadow map for a
## fraction of a second). The flash, the stand-in and the sound are made when it fires and freed when it is over: nothing of it stays.
## **The sound** is the tower's own Polaroid recording (`PolaroidShutterSound.stream`, not changed), from its click for `click_seconds`: the click, the mirror's lighter second click and the
## first of the motor, faded out over `click_fade` before the print would come out. In 3D at the source, on the master bus, never an ambience bus (the tower's photographs hush those).
## It is fired between two of her own footsteps (`step_gap_share` of her stride after one), so that no step of hers covers the click; at once if she takes none within `step_wait`.
## **When.** Only once the camp has been moved and altered (state B: `ClearingSites.KEY_CAMP_ALTERED`), walking away from it toward the tower, and only before the tower's ground floor has
## begun (its encounter dormant or barricaded with its door never tried: `TowerGroundEncounter`'s saved state) and before the tower's cinematic. Once (`KEY_DONE`, written as she crosses
## the line). The tower's own photographs and its shutter through the ceiling are not touched.
## **In the game it is directed** (`directed`, set in `trail_encounters.tscn`): the `ForestDirector` fires it (`fire_from`) at the spot it gives the Polaroid, with that spot's camera and
## aim (today only this one: the defaults below), under the same story (`story_allows`); its own line and key are not used. All the rest is as above.

## Raised the moment it fires (the tests), and when its turn is over (`reason`: `&"fired"`, or `&"interrupted"`: something took her before the quiet came, and nothing was fired).
signal fired
signal ended(reason: StringName)

# ============================================================
# LEVELS
# ============================================================

## The shutter's loudness `shutter_unit_size` units from it (the recording as it is at 0 dB: its click is loud), and a little of distance's dulling (Godot's distance low-pass, this deep
## at `shutter_max_distance`) and no more, so that the click stays a click a few units off.
@export var shutter_volume_db: float = -5.0
@export var shutter_unit_size: float = 4.0
@export var shutter_max_distance: float = 40.0
@export var shutter_filter_cutoff_hz: float = 12000.0
@export var shutter_filter_db: float = -3.0
## How much of the recording plays from its click (`PolaroidShutterSound.START`): the second click is at 0.15 and the motor starts at 0.45, so this keeps the click, the second click and
## the first of the motor; faded out over its last `click_fade`.
@export var click_seconds: float = 0.75
@export var click_fade: float = 0.2
## Fired this share of her stride after the first of her footsteps after the line (her steps are a stride apart: the click falls in the quiet between two), or `step_wait` after she
## crosses the line if she takes no step before then (she has stopped).
@export var step_gap_share: float = 0.45
@export var step_wait: float = 0.6
## The flash: its peak energy (a camera flash: brighter than her torch, the leaves round the trail bleached for the instant), reach (units), half-angle (degrees), distance falloff (low: the
## trail lit well past her, so that her whole shadow lies on lit ground), colour (a cool neutral white), its rise, how long it stays at its peak and its fall (seconds), how much it lights the
## volumetric fog (High and Ultra only; kept low: a flash in mist, not a beam), and how soft her shadow's edge is (a flash is a small light: a hard edge).
@export var flash_energy: float = 20.0
@export var flash_range: float = 22.0
@export var flash_angle: float = 45.0
@export var flash_attenuation: float = 0.5
@export var flash_color: Color = Color(0.9, 0.95, 1.0)
@export var flash_rise: float = 0.03
@export var flash_hold: float = 0.05
@export var flash_fall: float = 0.3
@export var flash_fog_energy: float = 0.1
@export var shadow_blur: float = 0.4

# ============================================================
# WHERE
# ============================================================

## The line she walks across (on the story's walk line).
@export var trigger_point: Vector3 = Vector3(86.7, -11.2, -65.6)
## The camera: on the trail 4.2 units back from the line the way she came (on the rise she has come down from, two units above where the line is), held at chest height (1.3 over the
## ground there). With her 4 to 6 units on, her shadow falls ahead of her along the trail, her head about four units on: her own height, not a long projection.
@export var source: Vector3 = Vector3(82.78, -7.84, -67.06)
## Where the flash is pointed: on along the trail, 7 units past the line, on the ground.
@export var aim: Vector3 = Vector3(90.78, -12.63, -60.16)

const KEY_DONE: StringName = &"trail_far_shutter_done"
## How much of the walk line is kept round the line: B's mouth is about 13 units before it.
const LEAD_WINDOW: float = 12.0
const TAIL_WINDOW: float = 8.0
## Her stand-in's render layer (19): nothing else in the game is drawn on it, and only the flash casts shadows from it.
const PROXY_LAYER: int = 1 << 18
## Her height (1.65) over the model's (1.83 at scale 1), and where her feet are under the player's body (as `TrailFollowSteps`).
const PROXY_SCALE: float = 0.9
const FEET_BELOW: float = 0.83
## The model's feet under its origin at scale 1 (`SilhouetteFigure`).
const MODEL_FEET: float = 0.975

var _movement: PlayerMovementController = null
var _clock: float = 0.0
var _fire_at: float = -1.0
var _fired_at: float = -1.0
var _last_step_at: float = -1.0
var _flash: SpotLight3D = null
var _proxy: SilhouetteFigure = null
## The other lights that cast shadows (found as she crosses the line, not on the flash's frame), and their caster masks before the flash (given back after it).
var _shadow_lights: Array[Light3D] = []
var _masked: Array[Light3D] = []
var _masks: Array[int] = []


func _init() -> void:
	done_key = KEY_DONE
	corridor = 4.0
	min_approach = 3.0


func _ready() -> void:
	super()
	set_trail(walk_route(0.0, INF))
	var at: float = project(Vector2(trigger_point.x, trigger_point.z)).x
	set_trail(walk_route(at - LEAD_WINDOW, at + TAIL_WINDOW))
	trigger_arc = project(Vector2(trigger_point.x, trigger_point.z)).x
	if is_done():
		set_process(false)


func _exit_tree() -> void:
	_give_masks_back()
	_disconnect()


func _eligible() -> bool:
	return story_allows()


## State B on its way to the tower: the camp altered, the tower's ground floor not begun, the tower not played.
static func story_allows() -> bool:
	if not bool(SaveManager.get_state_value(STATE_SECTION, ClearingSites.KEY_CAMP_ALTERED, false)):
		return false
	for key: StringName in [ClearingSites.KEY_TOWER_DONE, ClearingSites.KEY_WAKE_DONE]:
		if bool(SaveManager.get_state_value(STATE_SECTION, key, false)):
			return false
	var ground: int = int(SaveManager.get_state_value(STATE_SECTION, TowerGroundEncounter.KEY_STATE, TowerGroundEncounter.State.DORMANT))
	var push: int = int(SaveManager.get_state_value(STATE_SECTION, TowerGroundEncounter.KEY_PUSH, 0))
	return ground <= TowerGroundEncounter.State.BARRICADED and push == 0


## Fired by a director: the camera at `from`, pointed at `to` (she is on the trail between them, walking toward `to`); it waits for the quiet between two of her steps as on its line, then
## fires. `ended` says how it went.
func fire_from(from: Vector3, to: Vector3) -> void:
	if playing:
		return
	source = from
	aim = to
	_begin()
	set_process(true)


## She has crossed the line: it waits for the quiet between two of her steps (or `step_wait`), then fires.
func _begin() -> void:
	var player: Node3D = find_player()
	_movement = player.get("movement_controller") as PlayerMovementController if player != null else null
	_clock = 0.0
	_fired_at = -1.0
	_last_step_at = -1.0
	_fire_at = step_wait
	_find_shadow_lights()
	playing = true
	if _movement != null and not _movement.footstep.is_connected(_on_her_step):
		_movement.footstep.connect(_on_her_step)


func _on_her_step(wants_sprint: bool, _strength: float) -> void:
	if _fired_at >= 0.0:
		return
	if _last_step_at >= 0.0:
		return
	# (Her first step after the line: the click goes into the quiet after it, before her next one. Her stride, measured on this trail: 0.55 s at her walk, 0.36 at her brisk walk.)
	_last_step_at = _clock
	_fire_at = _clock + (0.36 if wants_sprint else 0.55) * step_gap_share


func _tick(delta: float) -> void:
	_clock += delta
	if _fired_at < 0.0:
		if _clock < _fire_at:
			return
		var player: Node3D = find_player()
		if player == null or not player_is_free(player):
			# (Something has taken her between the line and the quiet: it is not fired over that.)
			_end()
			return
		_fire(player)
		return

	var t: float = _clock - _fired_at
	if _flash != null and is_instance_valid(_flash):
		_flash.light_energy = flash_energy * flash_level(t)
	_place_proxy()
	if t >= flash_rise + flash_hold + flash_fall:
		_end()


## The flash's strength `t` seconds after it went off (0 to 1): up in `flash_rise`, held `flash_hold`, gone over `flash_fall`.
func flash_level(t: float) -> float:
	if t < flash_rise:
		return clampf(t / maxf(flash_rise, 0.001), 0.0, 1.0)
	if t < flash_rise + flash_hold:
		return 1.0
	return pow(clampf(1.0 - (t - flash_rise - flash_hold) / maxf(flash_fall, 0.001), 0.0, 1.0), 2.0)


func _fire(player: Node3D) -> void:
	_fired_at = _clock
	_disconnect()
	_mask_other_lights()
	_make_proxy(player)
	_make_flash()
	_click()
	fired.emit()


## The lights that may cast shadows (once, before the flash: a walk of the whole tree is a few milliseconds).
func _find_shadow_lights() -> void:
	_shadow_lights.clear()
	for node: Node in get_tree().root.find_children("*", "Light3D", true, false):
		if node != _flash:
			_shadow_lights.append(node as Light3D)


## Every other light that casts shadows stops casting her stand-in's (for the flash only).
func _mask_other_lights() -> void:
	_masked.clear()
	_masks.clear()
	for light: Light3D in _shadow_lights:
		if light == null or not is_instance_valid(light) or not light.shadow_enabled or (light.shadow_caster_mask & PROXY_LAYER) == 0:
			continue
		_masked.append(light)
		_masks.append(light.shadow_caster_mask)
		light.shadow_caster_mask = light.shadow_caster_mask & ~PROXY_LAYER


func _give_masks_back() -> void:
	for i: int in _masked.size():
		if is_instance_valid(_masked[i]):
			_masked[i].shadow_caster_mask = _masks[i]
	_masked.clear()
	_masks.clear()


## Her stand-in: the standing silhouette, her height, for shadows only, on its own layer.
func _make_proxy(player: Node3D) -> void:
	_proxy = SilhouetteFigure.new()
	_proxy.name = "ShadowProxy"
	_proxy.build()
	var solid: StandardMaterial3D = StandardMaterial3D.new()
	solid.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	solid.albedo_color = Color.BLACK
	for node: Node in _proxy.find_children("*", "GeometryInstance3D", true, false):
		var geometry: GeometryInstance3D = node as GeometryInstance3D
		geometry.material_override = solid
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		geometry.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		geometry.layers = PROXY_LAYER
	add_child(_proxy)
	_place_proxy(player)


## At her feet, facing as she faces.
func _place_proxy(player: Node3D = null) -> void:
	if _proxy == null or not is_instance_valid(_proxy):
		return
	if player == null:
		player = find_player()
	if player == null:
		return
	var body: Vector3 = player.global_position
	var feet: float = ground_at(Vector2(body.x, body.z), body.y - FEET_BELOW)
	var facing: Vector3 = Vector3.FORWARD
	if _movement != null and is_instance_valid(_movement) and _movement.camera != null:
		facing = -_movement.camera.global_basis.z
	facing.y = 0.0
	if facing.length_squared() < 0.0001:
		facing = Vector3.FORWARD
	_proxy.global_position = Vector3(body.x, feet + MODEL_FEET * PROXY_SCALE, body.z)
	# (The model is built facing +Z.)
	_proxy.look_at(_proxy.global_position - facing.normalized(), Vector3.UP)
	_proxy.scale = Vector3.ONE * PROXY_SCALE


## The flash: a spot from the camera behind her, pointed on past her; the only light that casts her stand-in's shadow, and it casts nothing else.
func _make_flash() -> void:
	_flash = SpotLight3D.new()
	_flash.name = "FlashBehind"
	_flash.light_color = flash_color
	_flash.light_energy = 0.0
	_flash.light_indirect_energy = 0.0
	_flash.light_specular = 0.3
	_flash.light_volumetric_fog_energy = flash_fog_energy
	_flash.spot_range = flash_range
	_flash.spot_angle = flash_angle
	_flash.spot_attenuation = flash_attenuation
	_flash.shadow_enabled = true
	_flash.shadow_caster_mask = PROXY_LAYER
	_flash.shadow_blur = shadow_blur
	add_child(_flash)
	_flash.global_position = source
	_flash.look_at(aim, Vector3.UP)


## The shutter: from the recording's click, `click_seconds` of it (both clicks and the first of the motor), faded out before the print would come.
func _click() -> void:
	var stream: AudioStream = PolaroidShutterSound.stream()
	if stream == null:
		return

	var sound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	sound.name = "BehindShutter"
	sound.stream = stream
	sound.volume_db = shutter_volume_db
	sound.unit_size = shutter_unit_size
	sound.max_distance = shutter_max_distance
	sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	sound.attenuation_filter_cutoff_hz = shutter_filter_cutoff_hz
	sound.attenuation_filter_db = shutter_filter_db
	sound.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(sound)
	sound.global_position = source
	sound.play(PolaroidShutterSound.START)
	var out: Tween = sound.create_tween()
	out.tween_interval(maxf(click_seconds - click_fade, 0.0))
	out.tween_property(sound, "volume_db", -60.0, click_fade)
	out.tween_callback(sound.queue_free)


## Over: the flash and the stand-in are taken away, the other lights get their masks back (the sound frees itself when it has faded).
func _end() -> void:
	if _flash != null and is_instance_valid(_flash):
		_flash.queue_free()
	_flash = null
	if _proxy != null and is_instance_valid(_proxy):
		_proxy.queue_free()
	_proxy = null
	_give_masks_back()
	_disconnect()
	var was_playing: bool = playing
	playing = false
	set_process(false)
	if was_playing:
		ended.emit(&"fired" if _fired_at >= 0.0 else &"interrupted")


func _disconnect() -> void:
	if _movement != null and is_instance_valid(_movement) and _movement.footstep.is_connected(_on_her_step):
		_movement.footstep.disconnect(_on_her_step)
