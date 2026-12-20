// Juliana's house: the forro, a ceiling of narrow tongue-and-groove pine boards painted off-white (the first thing she sees when she
// wakes). The boards run along the mesh's V (house-local Z, towards the street); each is `board_width` wide with a small V-groove at its
// edges, a slightly different coat of paint, and the grain of PaintedWood008B under the paint (its relief only: its peeling blue colour
// is not used). One restrained humidity stain sits in the corner above the window (`stain_center`, house-local x and z).
//
// The mesh gives UV = (house-local x, house-local z) in metres and tangents along +x.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 paint_color : source_color = vec4(0.845, 0.835, 0.79, 1.0);
uniform sampler2D grain_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grain_scale = 0.9;
uniform float grain_strength : hint_range(0.0, 1.0) = 0.35;
// How much the grain's light and dark still show through the paint.
uniform float grain_tone : hint_range(0.0, 0.3) = 0.06;
uniform float board_width = 0.1;
uniform float groove_width = 0.0045;
uniform float groove_shade : hint_range(0.0, 1.0) = 0.5;
uniform float board_variation = 0.03;
uniform float roughness = 0.72;

uniform vec2 stain_center = vec2(3.55, 3.06);
uniform float stain_radius = 0.34;
uniform vec4 stain_tint : source_color = vec4(0.86, 0.8, 0.66, 1.0);
uniform vec4 stain_edge_tint : source_color = vec4(0.7, 0.62, 0.48, 1.0);
uniform float stain_strength : hint_range(0.0, 1.0) = 0.38;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float sum = 0.0;
	float amplitude = 0.5;
	for (int octave = 0; octave < 4; octave++) {
		sum += amplitude * value_noise(p);
		p = p * 2.03 + vec2(17.1, 9.4);
		amplitude *= 0.5;
	}
	return sum;
}

void fragment() {
	float across = UV.x / board_width;
	float board = floor(across);
	float within = fract(across);
	float edge_distance = min(within, 1.0 - within) * board_width;
	float in_groove = 1.0 - smoothstep(groove_width * 0.35, groove_width, edge_distance);
	// The groove's two faces slope down towards the joint: the normal leans away from the board's middle.
	float lean = (within < 0.5 ? -1.0 : 1.0) * in_groove * 0.9;

	// The grain runs along the board (texture U along the mesh's V).
	vec2 grain_uv = vec2(UV.y, UV.x + board * 0.37) * grain_scale;
	vec3 grain = texture(grain_normal, grain_uv).rgb * 2.0 - 1.0;
	float grain_luma = dot(texture(grain_color, grain_uv).rgb, vec3(0.299, 0.587, 0.114));

	vec3 albedo = paint_color.rgb * (1.0 + (hash11(board * 7.13 + 1.7) - 0.5) * 2.0 * board_variation);
	albedo *= 1.0 + (grain_luma - 0.42) * grain_tone;
	albedo *= mix(1.0, groove_shade, in_groove);

	float stain_distance = distance(UV, stain_center) / stain_radius;
	float stain_warp = stain_distance + (fbm(UV * 5.0) - 0.5) * 0.45;
	float stain_inside = 1.0 - smoothstep(0.7, 1.0, stain_warp);
	float stain_ring = exp(-pow((stain_warp - 0.97) / 0.065, 2.0)) * 0.8;
	float inner_ring = exp(-pow((stain_warp - 0.62) / 0.05, 2.0)) * 0.25;
	albedo = mix(albedo, albedo * stain_tint.rgb, stain_inside * stain_strength * (0.6 + 0.4 * fbm(UV * 11.0)));
	albedo = mix(albedo, albedo * stain_edge_tint.rgb, (stain_ring + inner_ring) * stain_strength);

	ALBEDO = albedo;
	ROUGHNESS = roughness + in_groove * 0.15;
	vec3 tangent_normal = normalize(vec3(grain.y * grain_strength + lean, grain.x * grain_strength, 1.0));
	NORMAL_MAP = tangent_normal * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
