extends CanvasLayer
class_name ViewfinderOverlay

## What looking through Sophia's old Polaroid is like (`TowerCameraSequence`): one full-screen pass over the 3D view and nothing else (no second camera, no viewport), an optical viewfinder and not a screen. It reads the picture and gives it
##   - a slight barrel bend toward the edges, and softness that grows out from the middle (a coarse mip of the picture: the centre stays clear),
##   - a dark irregular rim with a vignette that is uneven from side to side, like a lens that has been dropped,
##   - the colour drawn down toward grey and the blacks deepened, the lights kept warm (the window is the one bright thing),
##   - fine grain, and an exposure that drifts a little and, when `instability` is raised, wanders more,
##   - a very faint ring in the middle that firms up a little when the house is framed (`framed`: the picture also steadies and brightens a touch).
## No green, no scanlines, no numbers. All the numbers are exported so that the look can be tuned: `darkness` (how much the world has been taken away), `desaturation`, `grain`, `edge_softness`, `distortion`, `vignette`,
## `contrast`, `exposure`, `instability`. `blink` shuts the viewfinder (the shutter) and `amount` fades the whole effect in and out.

@export_range(0.0, 1.0, 0.01) var darkness: float = 0.0
@export_range(0.0, 1.0, 0.01) var desaturation: float = 0.35
@export_range(0.0, 0.15, 0.001) var grain: float = 0.05
@export_range(0.0, 6.0, 0.05) var edge_softness: float = 3.0
@export_range(0.0, 0.3, 0.005) var distortion: float = 0.07
@export_range(0.0, 1.0, 0.01) var vignette: float = 0.9
@export_range(0.5, 2.0, 0.01) var contrast: float = 1.2
@export_range(0.3, 2.0, 0.01) var exposure: float = 1.0
@export_range(0.0, 1.0, 0.01) var instability: float = 0.0
## How far (screen share, and radians) the frame may wander in the hand: the sway of `TowerCameraSequence` is written into `handheld` and `handheld_roll` (it never moves the view of the world by more than a hair).
@export_range(0.0, 0.05, 0.001) var handheld_reach: float = 0.012
@export_range(0.0, 0.1, 0.001) var handheld_roll_reach: float = 0.015

## The frame's place in the hand, -1 to 1 each way (times `handheld_reach`), and its turn.
var handheld: Vector3 = Vector3.ZERO

## 0: no viewfinder, 1: the whole of it.
var amount: float = 0.0:
	set(value):
		amount = clampf(value, 0.0, 1.0)
		_update()
## 1 when the house is framed (the picture firms up), eased by the caller.
var framed: float = 0.0:
	set(value):
		framed = clampf(value, 0.0, 1.0)
		_update()
## 1 while the shutter is closed (the picture is black).
var blink: float = 0.0:
	set(value):
		blink = clampf(value, 0.0, 1.0)
		_update()

const SHADER_CODE: String = """
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float amount = 1.0;
uniform float framed = 0.0;
uniform float blink = 0.0;
uniform float darkness = 0.0;
uniform float desaturation = 0.35;
uniform float grain = 0.05;
uniform float edge_softness = 3.0;
uniform float distortion = 0.07;
uniform float vignette = 0.9;
uniform float contrast = 1.2;
uniform float exposure = 1.0;
uniform float instability = 0.0;
uniform float clock = 0.0;
// Where the frame of the viewfinder (its rim, the softness round it and the ring in its middle) is held by the hand, as a share of the screen: the handheld sway lives here and not in the view of the world.
uniform vec2 handheld = vec2(0.0);
uniform float handheld_roll = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 c = uv - 0.5;
	vec2 p = vec2(c.x * aspect, c.y);
	float r = length(p);
	// The barrel bend and the softness that grows out from the middle (and less of it when the house is framed).
	vec2 bent = 0.5 + c * (1.0 - distortion * r * r * 2.2 * amount);
	float lod = edge_softness * amount * smoothstep(0.22, 0.62, length(vec2((c.x - handheld.x) * aspect, c.y - handheld.y))) * (1.0 - 0.55 * framed);
	vec3 col = textureLod(screen_tex, bent, lod).rgb;
	// Colour drawn toward grey, the blacks deepened, the lights left alone.
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	// The frame (its own centre, a touch turned).
	vec2 hc = c - handheld;
	vec2 hp = vec2(hc.x * aspect, hc.y);
	float cs = cos(handheld_roll);
	float sn = sin(handheld_roll);
	hp = vec2(hp.x * cs - hp.y * sn, hp.x * sn + hp.y * cs);
	float hr = length(hp);
	col = mix(col, vec3(l), desaturation * amount);
	col = pow(max(col, vec3(0.0)), vec3(1.0 + 0.18 * amount)) * contrast;
	// The exposure: a slow breath, and when it is made unsteady a slower, wider wander.
	float breath = 1.0 + 0.025 * sin(clock * 0.9) + instability * (0.16 * sin(clock * 1.7 + 1.3) * sin(clock * 0.43) + 0.05 * sin(clock * 5.1));
	col *= exposure * breath * (1.0 + 0.06 * framed) * (1.0 - darkness * 0.7 * amount);
	// The rim: an irregular oval window, dark beyond it, with uneven shading inside it.
	float angle = atan(hp.y, hp.x);
	float wobble = 0.03 * noise(vec2(angle * 2.3, 1.7)) + 0.015 * noise(vec2(angle * 7.1, 4.2));
	float edge = 0.6 + wobble + 0.04 * sin(angle * 1.0 + 0.6);
	float shade = smoothstep(edge, edge - 0.34, hr);
	shade *= 1.0 - 0.18 * smoothstep(-0.4, 0.5, hp.x + 0.35 * hp.y);
	float rim = smoothstep(edge + 0.02, edge - 0.02, hr);
	col *= mix(1.0, shade, vignette * amount);
	col = mix(col, vec3(0.004, 0.004, 0.005), (1.0 - rim) * amount);
	// Fine grain, and a hair ring in the middle.
	float g = hash(uv * vec2(1.0 / SCREEN_PIXEL_SIZE.x, 1.0 / SCREEN_PIXEL_SIZE.y) + fract(clock * 7.0) * 61.0) - 0.5;
	col += g * grain * amount * (0.6 + 0.8 * (1.0 - l));
	float ring = smoothstep(0.0025, 0.0, abs(hr - 0.045));
	col += vec3(1.0, 0.92, 0.8) * ring * (0.05 + 0.14 * framed) * amount;
	col *= 1.0 - blink;
	COLOR = vec4(col, 1.0);
}
"""

var _rect: ColorRect = null
var _material: ShaderMaterial = null
var _clock: float = 0.0


func _init() -> void:
	name = "Viewfinder"
	layer = 80
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var shader: Shader = Shader.new()
	shader.code = SHADER_CODE
	_material = ShaderMaterial.new()
	_material.shader = shader
	_rect.material = _material
	add_child(_rect)
	visible = false


func _process(delta: float) -> void:
	_clock += delta
	if visible:
		_update()


func _update() -> void:
	if _material == null:
		return

	visible = amount > 0.001 or blink > 0.001
	_material.set_shader_parameter(&"amount", amount)
	_material.set_shader_parameter(&"framed", framed)
	_material.set_shader_parameter(&"blink", blink)
	_material.set_shader_parameter(&"darkness", darkness)
	_material.set_shader_parameter(&"desaturation", desaturation)
	_material.set_shader_parameter(&"grain", grain)
	_material.set_shader_parameter(&"edge_softness", edge_softness)
	_material.set_shader_parameter(&"distortion", distortion)
	_material.set_shader_parameter(&"vignette", vignette)
	_material.set_shader_parameter(&"contrast", contrast)
	_material.set_shader_parameter(&"exposure", exposure)
	_material.set_shader_parameter(&"instability", instability)
	_material.set_shader_parameter(&"clock", _clock)
	_material.set_shader_parameter(&"handheld", Vector2(handheld.x, handheld.y) * handheld_reach)
	_material.set_shader_parameter(&"handheld_roll", handheld.z * handheld_roll_reach)
