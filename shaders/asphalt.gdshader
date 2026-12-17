shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// PBR road surface with world-space asphalt, macro variation, repair patches, cracks,
// class-dependent lane markings, wear and wet puddles.
// UV.x = 0..1 across road, UV.y = metres along road.
// UV2.x = half width (m), UV2.y = 0 city two-way, 1 divided highway, 2 narrow hill road.

uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normals : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normals_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet = 0.0;
uniform float rain = 0.0;
uniform float night = 0.0;

varying vec3 wpos;
varying float halfw;
varying float style;
varying float along;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	halfw = UV2.x;
	style = UV2.y;
	along = UV.y;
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

float fbm2(vec2 p) {
	return vnoise(p) * 0.62 + vnoise(p * 2.07 + 13.1) * 0.38;
}

// anti-aliased band mask in metres
float band(float d, float center, float half_width) {
	float aa = fwidth(d) * 0.9 + 0.004;
	return 1.0 - smoothstep(half_width - aa, half_width + aa, abs(d - center));
}

// dashed line along distance
float dashed(float s, float dash, float gap) {
	float m = mod(s, dash + gap);
	float aa = fwidth(s) * 1.2 + 0.01;
	return smoothstep(0.0, aa, m) * (1.0 - smoothstep(dash - aa, dash, m));
}

void fragment() {
	vec2 wxz = wpos.xz;
	float lat = (UV.x - 0.5) * 2.0 * halfw; // metres from centreline
	float s = along;

	// ---- base asphalt (two world scales blended to kill tiling) ----
	vec3 a1 = texture(asphalt, wxz * 0.20).rgb;
	vec3 a2 = texture(asphalt, wxz * 0.053 + vec2(0.37, 0.61)).rgb;
	float large = fbm2(wxz * 0.021);
	float mid = fbm2(wxz * 0.115 + 4.0);
	vec3 base = mix(a1, a2, 0.36) * (0.78 + 0.44 * large);
	// worn wheel tracks (polished darker bands) for two lane roads
	float track = 0.0;
	if (style < 0.5) {
		track = (band(lat, -1.75, 0.42) + band(lat, 1.75, 0.42) + band(lat, -4.15, 0.4) + band(lat, 4.15, 0.4));
	} else if (style < 1.5) {
		track = band(abs(lat), 2.45, 0.45) + band(abs(lat), 6.05, 0.45);
	} else {
		track = band(lat, 0.0, 0.5) * 0.5 + band(abs(lat), 2.2, 0.5);
	}
	base *= 1.0 - 0.16 * track;
	// repair patches: rectangular darker/lighter areas picked by cell hash
	vec2 pcell = floor(wxz / vec2(7.0, 11.0));
	float ph = hash21(pcell + floor(wxz / 31.0) * 0.1);
	vec2 pf = fract(wxz / vec2(7.0, 11.0));
	float patch_mask = step(0.80, ph) * step(0.08, pf.x) * step(pf.x, 0.92) * step(0.1, pf.y) * step(pf.y, 0.86);
	float patch_fade = 1.0;
	vec3 ab = texture(asphalt_b, wxz * 0.17).rgb;
	base = mix(base, mix(base * 0.86, ab * 0.94, 0.45), patch_mask * 0.62 * patch_fade);
	// tar snakes / cracks in older patches
	float crack_n = abs(vnoise(wxz * 0.55) - 0.5) + abs(vnoise(wxz * 1.7 + 5.0) - 0.5) * 0.5;
	float cracks = (1.0 - smoothstep(0.012, 0.035, crack_n)) * smoothstep(0.55, 0.85, fbm2(wxz * 0.06 + 9.0));
	base = mix(base, base * 0.42, cracks * 0.7);

	// ---- lane markings ----
	float wear = mix(0.55, 1.0, smoothstep(0.25, 0.75, mid)) * (1.0 - 0.55 * track);
	// chipped paint edges
	float chip = smoothstep(0.22, 0.48, vnoise(wxz * 3.1 + 2.0));
	float paint = clamp(wear * (0.55 + 0.45 * chip), 0.0, 1.0);
	float white_m = 0.0;
	float yellow_m = 0.0;
	if (style < 0.5) {
		// city two-way 12 m road: double yellow centre, dashed white lane dividers, solid edge line
		yellow_m = band(lat, -0.16, 0.055) + band(lat, 0.16, 0.055);
		white_m = band(lat, -2.9, 0.06) * dashed(s, 3.0, 4.5) + band(lat, 2.9, 0.06) * dashed(s, 3.0, 4.5);
		white_m += band(lat, -5.28, 0.07) + band(lat, 5.28, 0.07);
	} else if (style < 1.5) {
		// divided highway: solid white near median + edge, dashed lane divider
		yellow_m = band(lat, -1.02, 0.06) + band(lat, 1.02, 0.06);
		white_m = band(lat, 4.25, 0.075) * dashed(s, 3.5, 6.0) + band(lat, -4.25, 0.075) * dashed(s, 3.5, 6.0);
		white_m += band(lat, -8.05, 0.08) + band(lat, 8.05, 0.08);
	} else {
		// hill road: solid yellow centre, white edge
		yellow_m = band(lat, 0.0, 0.075);
		white_m = band(lat, -4.15, 0.07) + band(lat, 4.15, 0.07);
	}
	white_m = clamp(white_m, 0.0, 1.0);
	yellow_m = clamp(yellow_m, 0.0, 1.0);
	vec3 white_col = vec3(0.78, 0.77, 0.70) * (0.82 + 0.2 * chip);
	vec3 yellow_col = vec3(0.86, 0.58, 0.06) * (0.82 + 0.22 * chip);
	base = mix(base, white_col, white_m * paint * 0.94);
	base = mix(base, yellow_col, yellow_m * paint * 0.95);

	// edge grime: dirt / mud creeping in from road edges
	float edge = smoothstep(halfw - 0.9, halfw, abs(lat));
	float dirt_n = fbm2(wxz * 0.9);
	base = mix(base, base * vec3(0.70, 0.62, 0.52) * (0.75 + 0.4 * dirt_n), edge * 0.55);

	// ---- wetness & puddles ----
	float w = clamp(wet + rain * 0.25, 0.0, 1.0);
	float pud_n = fbm2(wxz * 0.085 + 7.3) * 0.65 + vnoise(wxz * 0.37 + 2.0) * 0.2 + mid * 0.15;
	// puddles sit in the wheel ruts and near the edges
	float rut = band(abs(lat), 1.75, 0.6) * 0.06 + band(abs(lat), 4.1, 0.5) * 0.04;
	float puddle = smoothstep(0.63 - w * 0.2, 0.72 - w * 0.2, pud_n + rut) * smoothstep(0.42, 0.8, w);
	// rain ripples in puddles
	vec2 rip_uv = wxz * 2.3;
	float rip = (vnoise(rip_uv + vec2(TIME * 1.9, 0.0)) * vnoise(rip_uv * 1.3 - vec2(0.0, TIME * 2.3)) - 0.25) * rain * puddle;

	vec3 puddle_col = base * 0.38 + vec3(0.012, 0.014, 0.018);
	base = mix(base * mix(1.0, 0.62, w), puddle_col, puddle * 0.82);

	// ---- normals / roughness ----
	float r1 = texture(rough_map, wxz * 0.20).r;
	float r2 = texture(rough_map, wxz * 0.053).r;
	vec3 n1 = texture(normals, wxz * 0.20).rgb;
	vec3 n2 = texture(normals_b, wxz * 0.17).rgb;
	vec3 nrm = mix(n1, n2, patch_mask * 0.8);
	// puddles & standing water flatten the surface; rain adds ripple perturbation
	vec3 flat_n = vec3(0.5 + rip * 1.8, 0.5 - rip * 1.4, 1.0);
	NORMAL_MAP = mix(nrm, flat_n, clamp(puddle, 0.0, 1.0));
	NORMAL_MAP_DEPTH = mix(0.95, 0.35, clamp(w * 0.5 + puddle, 0.0, 1.0));
	ALBEDO = base;
	float rough_dry = clamp(0.74 + 0.26 * r1 + (r2 - 0.5) * 0.2, 0.55, 0.98);
	ROUGHNESS = mix(rough_dry, 0.035 + 0.10 * (1.0 - puddle) * (r2 * 0.4 + 0.2), clamp(w * 0.9 + puddle, 0.0, 1.0));
	ROUGHNESS = mix(ROUGHNESS, 0.02, puddle);
	SPECULAR = mix(0.30, 0.62, clamp(w * 0.8 + puddle, 0.0, 1.0));
	METALLIC = 0.0;
	AO = mix(1.0, 0.82, cracks * 0.5 + patch_mask * 0.15);
	AO_LIGHT_AFFECT = 0.3;
}
