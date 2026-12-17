shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Vertex-colour blended terrain: R = soil/red laterite, G = grass, B = rock, A = mud / gravel.
// Planar XZ projection with macro variation; no hard tiling thanks to dual-scale blend.

uniform sampler2D grass_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet = 0.0;
uniform float grass_scale = 0.16;
uniform float detail_fade_start = 150.0;
uniform float detail_fade_end = 420.0;

varying vec3 wpos;
varying vec3 wnrm;
varying vec4 wcol;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wcol = COLOR;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
			mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 uv = wpos.xz;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float detail = 1.0 - smoothstep(detail_fade_start, detail_fade_end, dist);

	// weights from vertex colour + noise breakup on borders
	vec4 w = wcol;
	float n1 = vnoise(uv * 0.037);
	float n2 = vnoise(uv * 0.131 + 17.0);
	w.r *= 0.6 + 0.8 * n1;              // soil
	w.g *= 0.7 + 0.6 * n2;              // grass
	w.b *= 0.75 + 0.5 * n1;             // rock
	w.a *= 0.65 + 0.7 * n2;             // mud
	w = pow(w + vec4(0.0001), vec4(2.2));
	w /= (w.r + w.g + w.b + w.a);

	// macro variation across the landscape
	float macro = vnoise(uv * 0.0065) * 0.65 + vnoise(uv * 0.021 + 4.0) * 0.35;

	vec2 uv_g = uv * grass_scale;
	vec2 uv_g2 = uv * grass_scale * 0.27 + vec2(0.37, 0.71);
	vec3 g_d = mix(texture(grass_d, uv_g).rgb, texture(grass_d, uv_g2).rgb, 0.45);
	vec3 g_a = texture(grass_arm, uv_g).rgb;
	vec3 g_n = texture(grass_n, uv_g).rgb * 2.0 - 1.0;
	// lush vs dry grass tinting
	g_d *= mix(vec3(0.58, 0.88, 0.40), vec3(0.94, 1.06, 0.58), smoothstep(0.3, 0.75, macro));
	g_d *= vec3(0.98, 1.12, 0.86);

	vec2 uv_s = uv * 0.17;
	vec3 s_d = mix(texture(soil_d, uv_s).rgb, texture(soil_d, uv_s * 0.29 + vec2(0.2, 0.6)).rgb, 0.4);
	vec3 s_a = texture(soil_arm, uv_s).rgb;
	vec3 s_n = texture(soil_n, uv_s).rgb * 2.0 - 1.0;
	s_d *= 1.05;

	vec2 uv_r = uv * 0.105;
	vec3 r_d = mix(texture(rock_d, uv_r).rgb, texture(rock_d, uv_r * 0.31 + vec2(0.5, 0.1)).rgb, 0.45);
	vec3 r_a = texture(rock_arm, uv_r).rgb;
	vec3 r_n = texture(rock_n, uv_r).rgb * 2.0 - 1.0;
	r_d *= vec3(0.92, 0.90, 0.86) * mix(0.82, 1.12, n2);

	vec2 uv_m = uv * 0.19;
	vec3 m_d = texture(mud_d, uv_m).rgb;
	vec3 m_a = texture(mud_arm, uv_m).rgb;
	vec3 m_n = texture(mud_n, uv_m).rgb * 2.0 - 1.0;
	m_d *= vec3(0.84, 0.82, 0.76);

	vec3 base_d = g_d * w.g + s_d * w.r + r_d * w.b + m_d * w.a;
	vec3 arm = g_a * w.g + s_a * w.r + r_a * w.b + m_a * w.a;
	vec3 nm = g_n * w.g + s_n * w.r + r_n * w.b + m_n * w.a;

	// terrain colour grade: slightly richer in sun, faded far away
	base_d *= mix(vec3(0.96, 1.0, 0.94), vec3(1.06, 1.04, 0.96), macro);
	// wetness
	float fl = 1.0 - clamp(wet, 0.0, 1.0);
	base_d *= mix(1.0, 0.6, clamp(wet, 0.0, 1.0) * 0.85);
	float rough = clamp(arm.g, 0.18, 1.0);
	float puddle = smoothstep(0.62, 0.82, vnoise(uv * 0.075 + 3.7)) * smoothstep(0.45, 0.9, wet) * smoothstep(0.55, 0.85, w.g + w.r * 0.6);
	rough = mix(rough, 0.09, puddle);
	base_d = mix(base_d, base_d * 0.72, puddle);

	vec3 nw = normalize(vec3(nm.x * 0.85 * detail, 1.0, nm.y * 0.85 * detail));
	// recover steep slope normal detail for cliffs
	vec3 vert_n = normalize(wnrm + vec3(nw.x, 0.0, nw.z));
	NORMAL = normalize((VIEW_MATRIX * vec4(vert_n, 0.0)).xyz);

	ALBEDO = base_d;
	ROUGHNESS = mix(rough, 0.14, puddle * 0.6);
	SPECULAR = mix(0.32, 0.5, clamp(wet, 0.0, 1.0));
	AO = arm.r;
	AO_LIGHT_AFFECT = 0.5;
	METALLIC = 0.0;
}
