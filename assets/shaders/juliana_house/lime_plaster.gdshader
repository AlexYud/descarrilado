// Juliana's house: lime plaster under a coat of pale green-grey paint, kept and lived in (not the bare, stained Plaster007 of the unfinished
// house: only its relief and its roughness are used here, under the paint).
//
// The mesh gives, in house-local metres: UV (along the wall, down the wall) for the relief, VERTEX for the height above the floor, and
// COLOR.r = 1 on the inside faces of the OUTER walls, where the damp rises from the foundation: a faint, darker, mottled band in the
// bottom `damp_height` (20-30 cm with its ragged top) and a pale tide line of salt along its top. Partitions (COLOR.r = 0) stay clean.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 paint_color : source_color = vec4(0.70, 0.745, 0.69, 1.0);
uniform sampler2D plaster_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_roughness : hint_roughness_gray, filter_linear_mipmap, repeat_enable;
// How often the relief repeats per metre, and how much of it shows through the paint.
uniform float relief_scale = 0.55;
uniform float relief_strength : hint_range(0.0, 1.0) = 0.32;
uniform float roughness_low = 0.80;
uniform float roughness_high = 0.94;
// Uneven hand-applied lime: broad clouds and a finer mottle, each this much of the tone either way.
uniform float cloud_amount = 0.045;
uniform float mottle_amount = 0.022;

uniform float floor_y = 0.17;
uniform float damp_height = 0.24;
uniform float damp_ragged = 0.07;
uniform vec4 damp_tint : source_color = vec4(0.82, 0.83, 0.78, 1.0);
uniform float damp_strength : hint_range(0.0, 1.0) = 0.55;
uniform vec4 salt_color : source_color = vec4(0.88, 0.88, 0.84, 1.0);
uniform float salt_strength : hint_range(0.0, 1.0) = 0.4;

varying vec3 local_position;
varying float outer_wall;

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

void vertex() {
	local_position = VERTEX;
	outer_wall = COLOR.r;
}

void fragment() {
	vec2 relief_uv = UV * relief_scale;
	float tone = 1.0 + (fbm(UV * 0.9) - 0.5) * 2.0 * cloud_amount + (fbm(UV * 6.5 + 3.0) - 0.5) * 2.0 * mottle_amount;
	vec3 albedo = paint_color.rgb * tone;

	float height = local_position.y - floor_y;
	float edge = damp_height + (fbm(vec2(UV.x * 2.4, 5.7)) - 0.5) * 2.0 * damp_ragged;
	float below = edge - height;
	float wet = smoothstep(-0.015, 0.09, below) * (0.65 + 0.35 * fbm(UV * 9.0)) * outer_wall;
	float tide = exp(-pow(below / 0.014, 2.0)) * (0.45 + 0.55 * fbm(vec2(UV.x * 14.0, 2.0))) * outer_wall;
	albedo = mix(albedo, albedo * damp_tint.rgb, wet * damp_strength);
	albedo = mix(albedo, salt_color.rgb, tide * salt_strength);

	ALBEDO = albedo;
	float grain = texture(plaster_roughness, relief_uv).r;
	ROUGHNESS = mix(roughness_low, roughness_high, grain) - wet * 0.05;
	NORMAL_MAP = texture(plaster_normal, relief_uv).rgb;
	NORMAL_MAP_DEPTH = relief_strength;
}
