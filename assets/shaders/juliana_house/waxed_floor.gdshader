// Juliana's house: old floorboards, kept waxed (Planks014's boards, nails and grain; the moss in its seams is painted out as dark old
// wax: this is a home, not a ruin). The boards run along house-local Z, towards the street. The wax is worn duller and paler along
// where she walks every day (`wear_from` .. `wear_window`, house-local x and z: from the bedroom door past the bed to the window).
//
// The mesh gives UV = (house-local x, house-local z) in metres and tangents along +x.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D planks_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D planks_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D planks_roughness : hint_roughness_gray, filter_linear_mipmap, repeat_enable;
// Metres one repeat of the texture covers (it has 20 boards across).
uniform float tile_metres = 3.2;
uniform vec4 wax_tint : source_color = vec4(1.0, 0.86, 0.68, 1.0);
uniform float brightness = 1.18;
uniform vec4 seam_color : source_color = vec4(0.075, 0.05, 0.035, 1.0);
uniform float wax_roughness_low = 0.3;
uniform float wax_roughness_high = 0.55;
uniform float normal_strength : hint_range(0.0, 1.0) = 0.6;

uniform vec2 wear_from = vec2(0.7, 0.62);
uniform vec2 wear_bed = vec2(2.15, 0.9);
uniform vec2 wear_foot = vec2(2.2, 2.3);
uniform vec2 wear_window = vec2(2.65, 2.95);
uniform float wear_width = 0.3;
uniform float wear_strength : hint_range(0.0, 1.0) = 0.5;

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

float segment_distance(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return distance(p, a + ab * t);
}

void fragment() {
	vec2 board_uv = vec2(UV.y, UV.x) / tile_metres;
	vec3 color = texture(planks_albedo, board_uv).rgb;
	// Moss (green over red) becomes the dark wax in the seams.
	float moss = smoothstep(-0.02, 0.03, color.g - color.r);
	color = mix(color, seam_color.rgb, moss);
	color = pow(color, vec3(1.06)) * wax_tint.rgb * brightness;

	float closest = min(segment_distance(UV, wear_from, wear_bed), min(segment_distance(UV, wear_bed, wear_foot), segment_distance(UV, wear_foot, wear_window)));
	float wear = (1.0 - smoothstep(wear_width * 0.35, wear_width, closest)) * (0.55 + 0.45 * value_noise(UV * 6.0)) * wear_strength;
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(color, vec3(grey) * 1.25 + vec3(0.02, 0.015, 0.0), wear * 0.55);

	ALBEDO = color;
	float rough = texture(planks_roughness, board_uv).r;
	ROUGHNESS = clamp(mix(wax_roughness_low, wax_roughness_high, rough) + wear * 0.3 + moss * 0.2, 0.0, 1.0);
	vec3 n = texture(planks_normal, board_uv).rgb * 2.0 - 1.0;
	// The texture's U runs along the mesh's V: swap its two slopes into the mesh's tangent frame.
	vec3 tangent_normal = normalize(vec3(n.y * normal_strength, n.x * normal_strength, 1.0));
	NORMAL_MAP = tangent_normal * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
