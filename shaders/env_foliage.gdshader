shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_opaque;
// Alpha-scissor foliage cards tinted by vertex / instance colour, with wind sway.
// COLOR.rgb = tint, COLOR.a = sway weight (0 trunk .. 1 outer leaves).

uniform sampler2D leaf_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float alpha_cut = 0.42;
uniform float wind_strength = 0.32;
uniform float wet = 0.0;
uniform float translucency = 0.55;
uniform float tint_gain = 1.12;

varying vec3 wpos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wpos = wp;
	float sway = COLOR.a;
	float t = TIME;
	float ph = wp.x * 0.27 + wp.z * 0.23;
	vec3 off = vec3(
		sin(t * 1.55 + ph) * 0.08 + sin(t * 0.5 + ph * 0.6) * 0.14,
		sin(t * 2.3 + ph * 1.4) * 0.035,
		cos(t * 1.3 + ph * 0.8) * 0.07 + sin(t * 0.43 + ph * 1.1) * 0.10);
	VERTEX += off * sway * wind_strength;
}

void fragment() {
	vec4 tex = texture(leaf_tex, UV);
	if (tex.a < alpha_cut) {
		discard;
	}
	float lum = tex.r;
	vec3 tint = COLOR.rgb;
	// texture is grayscale leaf shading; remap so darker leaves keep saturation
	vec3 base = tint * (0.30 + 1.2 * lum) * tint_gain;
	float w = clamp(wet, 0.0, 1.0);
	base *= mix(1.0, 0.72, w * 0.85);
	float variation = 0.5 + 0.5 * sin(wpos.x * 0.83 + wpos.z * 1.28 + wpos.y * 1.47);
	base *= mix(vec3(0.73, 0.83, 0.81), vec3(1.14, 1.07, 0.86), variation);
	ALBEDO = base;
	AO = mix(0.69, 1.0, lum);
	ROUGHNESS = mix(0.88, 0.32, w * 0.75);
	SPECULAR = 0.22;
	METALLIC = 0.0;
	BACKLIGHT = base * translucency * (1.0 - w * 0.4);
}
