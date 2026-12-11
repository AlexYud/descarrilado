extends CanvasLayer

## The game's picture: the dream look (assets/shaders/dream_filter.gdshader: diffusion glow, the Orton softness, halation, a milky lift in the
## blacks, grain), a layer-0 overlay of the screen. The player can take it off (Options, Graphics: `GameSettings.dream_filter_enabled`, on by
## default). It steps aside while a scene shows the camcorder / VHS look (`HorrorFilter.hold_scene_look`): the two are never stacked.
##
## While an item is held up in the inspect view its softness and glow are mostly faded out, so writing and small details stay crisp.
##
## A scene may also ask for a plainer picture while it holds a view of its own (`hold_clear_view`): the vignette taken out (to `clear_view_vignette_keep` of itself), nothing else changed.
## The signal tower's floor view after the fall is one: the camera a hand above the boards in a small pool of light, where the vignette, fixed to the screen while the floor slides under it,
## read as the light moving with the view (2026-12-09, a turn of the view across the floor: the lit floor kept 0.82 of the floor's movement across the screen with the vignette, 0.95 without
## it, 1.00 with no filter at all; the rest is the fisheye's bulge). It is let go by `release_clear_view`, or by itself the moment the node that asked for it is gone or out of the tree (an
## interruption, a load, a change of scene): it never outlives its scene.

const QUALITY_LOW: int = 0
const QUALITY_MEDIUM: int = 1

## The parameters faded while inspecting, and how much of each is left then.
const INSPECT_FADED: Array[StringName] = [&"soft_focus", &"orton_opacity", &"glow_strength", &"halation_strength", &"fringe_pixels"]
const INSPECT_KEEP: float = 0.25
const INSPECT_FADE_SECONDS: float = 0.25
## The plainer picture a scene can hold: what goes, and how quickly it goes and comes back (unless it is asked for at once).
const CLEAR_VIEW_VIGNETTE: StringName = &"vignette_strength"
const CLEAR_VIEW_FADE_SECONDS: float = 0.25

@onready var dream_rect: ColorRect = $DreamRect

## How much of the vignette is left in the plainer picture (0: none of it).
@export var clear_view_vignette_keep: float = 0.0

## 0 for the usual picture, 1 while an item is inspected.
var inspect_amount: float = 0.0
## 0 for the usual picture, 1 while a scene holds the plainer one.
var clear_view_amount: float = 0.0

var _base: Dictionary = {}
var _applied: Vector2 = Vector2(-1.0, -1.0)
var _player: Node = null
var _clear_view_holder: WeakRef = null


func _ready() -> void:
	var filter_material: ShaderMaterial = dream_rect.material as ShaderMaterial
	if filter_material != null:
		for parameter: StringName in INSPECT_FADED:
			_base[parameter] = _read_parameter(filter_material, parameter)
		_base[CLEAR_VIEW_VIGNETTE] = _read_parameter(filter_material, CLEAR_VIEW_VIGNETTE)

	if not GameSettings.quality_preset_changed.is_connected(_apply_quality_preset):
		GameSettings.quality_preset_changed.connect(_apply_quality_preset)
	if not GameSettings.dream_filter_changed.is_connected(_on_dream_filter_changed):
		GameSettings.dream_filter_changed.connect(_on_dream_filter_changed)
	_apply_quality_preset(GameSettings.get_quality_preset())
	_refresh_visible()


func _exit_tree() -> void:
	if GameSettings.quality_preset_changed.is_connected(_apply_quality_preset):
		GameSettings.quality_preset_changed.disconnect(_apply_quality_preset)
	if GameSettings.dream_filter_changed.is_connected(_on_dream_filter_changed):
		GameSettings.dream_filter_changed.disconnect(_on_dream_filter_changed)


func _process(delta: float) -> void:
	_refresh_visible()
	var target: float = 1.0 if _is_inspecting() else 0.0
	inspect_amount = move_toward(inspect_amount, target, delta / INSPECT_FADE_SECONDS)
	clear_view_amount = move_toward(clear_view_amount, 1.0 if is_clear_view_held() else 0.0, delta / CLEAR_VIEW_FADE_SECONDS)
	_apply_amounts()


## Asks for the plainer picture (see the class's notes) for as long as `holder` is in the tree, until `release_clear_view`. `instant`: at once (behind a black or a cut), not over `CLEAR_VIEW_FADE_SECONDS`.
func hold_clear_view(holder: Node, instant: bool = false) -> void:
	_clear_view_holder = weakref(holder) if holder != null else null
	if instant and is_clear_view_held():
		clear_view_amount = 1.0
		_apply_amounts()


## Gives the usual picture back (only if `holder` is the one holding it). `instant`: at once (behind a black), not over `CLEAR_VIEW_FADE_SECONDS`.
func release_clear_view(holder: Node, instant: bool = false) -> void:
	if _clear_view_holder == null or _clear_view_holder.get_ref() != holder:
		return
	_clear_view_holder = null
	if instant:
		clear_view_amount = 0.0
		_apply_amounts()


## True while a scene holds the plainer picture (its holder still in the tree).
func is_clear_view_held() -> bool:
	if _clear_view_holder == null:
		return false
	var holder: Node = _clear_view_holder.get_ref() as Node
	if holder == null or not is_instance_valid(holder) or not holder.is_inside_tree():
		_clear_view_holder = null
		return false
	return true


func _apply_amounts() -> void:
	var amounts: Vector2 = Vector2(inspect_amount, clear_view_amount)
	if amounts.is_equal_approx(_applied):
		return

	_applied = amounts
	var filter_material: ShaderMaterial = dream_rect.material as ShaderMaterial
	if filter_material == null:
		return

	for parameter: StringName in INSPECT_FADED:
		filter_material.set_shader_parameter(parameter, float(_base.get(parameter, 0.0)) * lerpf(1.0, INSPECT_KEEP, inspect_amount))
	filter_material.set_shader_parameter(CLEAR_VIEW_VIGNETTE, float(_base.get(CLEAR_VIEW_VIGNETTE, 0.0)) * lerpf(1.0, clear_view_vignette_keep, clear_view_amount))


## On when the player has it on and no scene is showing the VHS look (the HorrorFilter beside this one in the same viewport, or the autoload).
func _refresh_visible() -> void:
	var wanted: bool = GameSettings.get_dream_filter_enabled() and not _scene_look_shown()
	if visible != wanted:
		visible = wanted


func _scene_look_shown() -> bool:
	var horror: Node = get_parent().get_node_or_null(^"HorrorFilter") if get_parent() != null else null
	if horror == null or horror == self:
		horror = get_node_or_null(^"/root/HorrorFilter")
	return horror != null and horror.has_method(&"is_scene_look_held") and bool(horror.call(&"is_scene_look_held"))


func _on_dream_filter_changed(_enabled: bool) -> void:
	_refresh_visible()


func _apply_quality_preset(preset: int) -> void:
	var filter_material: ShaderMaterial = dream_rect.material as ShaderMaterial
	if filter_material == null:
		return

	match preset:
		QUALITY_LOW:
			filter_material.set_shader_parameter(&"sample_quality", 0.0)
		QUALITY_MEDIUM:
			filter_material.set_shader_parameter(&"sample_quality", 0.5)
		_:
			filter_material.set_shader_parameter(&"sample_quality", 1.0)


## True while the player has an item held up.
func _is_inspecting() -> bool:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player")
	if _player == null:
		return false

	var inspect: Variant = _player.get("inspect_controller")
	return inspect != null and bool(inspect.call("is_open"))


## Where the lens shows what the camera drew at `point` (a position in the viewport, in pixels). The shader reads the drawing at
## `p * (1 + k * |p|^2) / (1 + 2k)` for a shown position `p` (0 is the middle, 1 the edges; `k` its `fisheye_strength`), so a drawn point is shown where
## that gives it back (a few rounds of the inverse settle it). Hidden, it gives the point back. See `ScreenLens`.
func lens_position(point: Vector2, viewport_size: Vector2) -> Vector2:
	var filter_material: ShaderMaterial = dream_rect.material as ShaderMaterial
	if filter_material == null or not visible or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return point

	var fisheye: float = _read_parameter(filter_material, &"fisheye_strength")
	var drawn: Vector2 = point / viewport_size * 2.0 - Vector2.ONE
	var shown: Vector2 = drawn
	for i: int in 6:
		shown = drawn * (1.0 + 2.0 * fisheye) / (1.0 + fisheye * shown.length_squared())
	return (shown * 0.5 + Vector2(0.5, 0.5)) * viewport_size


func _read_parameter(filter_material: ShaderMaterial, parameter: StringName) -> float:
	var value: Variant = filter_material.get_shader_parameter(parameter)
	if value == null and filter_material.shader != null:
		value = RenderingServer.shader_get_parameter_default(filter_material.shader.get_rid(), parameter)
	return float(value) if value != null else 0.0
