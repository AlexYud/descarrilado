extends MeshInstance3D
class_name DevelopingPrint

## An instant print that is still developing: the real photograph's quad (`PolaroidCameraModel.PRINT_SIZE`, the picture's own cream frame) whose picture surfaces out of the
## chemical dark as `develop` goes from 0 to 1 (a murky green-black, then the shadows, then the whole picture with its colour). The frame is the picture's cream from the start.
## Unlit (a photograph in the hand is seen by its own light), no collision, nothing saved. Its origin is the middle of the print, its face toward +Z.

const SHADER_CODE: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D photo : source_color, filter_linear_mipmap;
uniform sampler2D photo_b : source_color, filter_linear_mipmap;
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
uniform float develop : hint_range(0.0, 1.0) = 0.0;
uniform float glow = 0.0;
// How much the angle the print is held at matters (0 in the hand, more in the inspection): tilted toward its edge, a faint sheen crosses it and the shadows lift a little.
uniform float sheen = 0.0;

void fragment() {
	vec4 c = mix(texture(photo, UV), texture(photo_b, UV), reveal);
	// The picture's own area in the frame (a square at the top, the broad margin below).
	vec2 inner = step(vec2(0.05, 0.04), UV) * step(UV, vec2(0.95, 0.78));
	float area = inner.x * inner.y;
	float tilt = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float glare = smoothstep(0.1, 0.55, tilt) * sheen;
	float dev = clamp(develop + glare * 0.1, 0.0, 1.0);
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	// Undeveloped: a wet green-black with a faint drift of mottling; then the dark tones come first (a steep curve), then everything.
	float mottle = 0.5 + 0.5 * sin(UV.x * 23.0 + sin(UV.y * 17.0) * 2.0);
	vec3 murk = vec3(0.045, 0.06, 0.05) + vec3(0.02, 0.03, 0.025) * mottle;
	float early = smoothstep(0.0, 0.55, dev);
	float late = smoothstep(0.35, 1.0, dev);
	vec3 toned = vec3(lum) * vec3(0.8, 1.0, 0.95);
	vec3 picture = mix(murk, mix(toned, c.rgb, late), mix(smoothstep(0.0, 0.6, lum + early - 0.35), 1.0, late) * early);
	// The sheen: a pale band that slides across the picture as it is tilted (only while it is still coming up).
	float band = 0.5 + 0.5 * sin(UV.y * 7.0 + UV.x * 3.0 + tilt * 9.0);
	picture += vec3(0.5, 0.62, 0.6) * glare * band * (1.0 - late) * 0.22;
	ALBEDO = mix(c.rgb, picture, area) * (1.0 + glow);
	// Seen from behind it is the print's plain back, never the picture mirrored through the paper.
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.8, 0.76, 0.66);
	}
}
"""

var _material: ShaderMaterial = null

## The picture it shows (the whole print: the picture and its frame). With `then`, the print shows `texture` at first and `then` as `reveal` goes from 0 to 1: a picture that gets worse while it is looked at.
func set_photo(texture: Texture2D, then: Texture2D = null) -> void:
	if _material != null:
		_material.set_shader_parameter(&"photo", texture)
		_material.set_shader_parameter(&"photo_b", then if then != null else texture)


## How much the angle it is held at counts (see the shader's `sheen`).
func set_sheen(amount: float) -> void:
	if _material != null:
		_material.set_shader_parameter(&"sheen", amount)


## The shader material (shared with the copy the inspection turns in the hands, so that what the sequence does to this print shows on that one).
func get_material() -> ShaderMaterial:
	return _material


## How far the second picture (`set_photo`'s `then`) has taken the first one's place, 0 to 1.
var reveal: float = 0.0:
	set(value):
		reveal = clampf(value, 0.0, 1.0)
		if _material != null:
			_material.set_shader_parameter(&"reveal", reveal)

## How far the picture has come up, 0 to 1.
var develop: float = 0.0:
	set(value):
		develop = clampf(value, 0.0, 1.0)
		if _material != null:
			_material.set_shader_parameter(&"develop", develop)


func _init() -> void:
	var shader: Shader = Shader.new()
	shader.code = SHADER_CODE
	_material = ShaderMaterial.new()
	_material.shader = shader
	_material.set_shader_parameter(&"photo", TowerPolaroid.PHOTO)
	_material.set_shader_parameter(&"photo_b", TowerPolaroid.PHOTO)
	_material.set_shader_parameter(&"develop", develop)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = PolaroidCameraModel.PRINT_SIZE
	mesh = quad
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
