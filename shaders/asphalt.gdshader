shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// PBR road surface with world-space asphalt, macro variation, repair patches, cracks,
// class-dependent lane markings, wear and wetness (continuous water film + soft puddles).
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
uniform float albedo_gain = 0.82;
uniform float puddle_amount = 1.0;
uniform float marking_boost = 1.0;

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
	float px_m = max(length(fwidth(wxz)), 0.0005); // approx metres per pixel (for detail fade)

	// ---- base asphalt: two world scales blended to kill tiling, plus macro tone & aggregate detail ----
	vec3 a1 = texture(asphalt, wxz * 0.20).rgb;
	vec3 a2 = texture(asphalt, wxz * 0.052 + vec2(0.37, 0.61)).rgb;
	float large = fbm2(wxz * 0.021);
	float mid = fbm2(wxz * 0.115 + 4.0);
	vec3 base = mix(a1, a2, 0.36) * (0.78 + 0.44 * large);
	base *= vec3(0.94, 0.96, 1.0);
	// coarse aggregate sparkle close-up (fades out before it can alias)
	float close_detail = 1.0 - smoothstep(0.012, 0.045, px_m);
	float agg = vnoise(wxz * 23.0) * 0.6 + vnoise(wxz * 41.0 + 3.7) * 0.4;
	base *= 1.0 + (agg - 0.5) * 0.20 * close_detail;

	// worn wheel tracks (polished, slightly darker bands) for each road class
	float track = 0.0;
	if (style < 0.5) {
		track = (band(lat, -1.75, 0.42) + band(lat, 1.75, 0.42) + band(lat, -4.15, 0.4) + band(lat, 4.15, 0.4));
	} else if (style < 1.5) {
		track = band(abs(lat), 2.45, 0.45) + band(abs(lat), 6.05, 0.45);
	} else {
		track = band(lat, 0.0, 0.5) * 0.5 + band(abs(lat), 2.2, 0.5);
	}
	// Twin polished wheel paths, softened to avoid ruler-straight black stripes.
	float lane_width = style < 0.5 ? 2.75 : (style < 1.5 ? 3.55 : 4.2);
	float lateral = abs(lat) - (style > 0.5 && style < 1.5 ? 0.85 : 0.0);
	float path = abs(mod(lateral + 0.10 * (mid - 0.5), lane_width) - lane_width * 0.5);
	track = (1.0 - smoothstep(0.06, 0.48 + px_m, abs(path - 0.76))) * (0.4 + 0.6 * mid);
	float shoulder = smoothstep(halfw - 1.05, halfw - 0.08, abs(lat) + 0.28 * (mid - 0.5));
	base *= 1.0 - 0.22 * track;
	base = mix(base, vec3(0.245, 0.177, 0.115) * (0.64 + agg * 0.54), shoulder * mid * 0.57 * (1.0 - wet));

	// repair patches: rectangular darker/lighter areas picked by cell hash (anti-aliased edges)
	vec2 pcoord = wxz / vec2(7.0, 11.0);
	vec2 pcell = floor(pcoord);
	vec2 pf = fract(pcoord);
	vec2 paa = fwidth(pcoord) * 1.5 + 0.0015;
	float ph = hash21(pcell + floor(wxz / 31.0) * 0.1);
	float patch_mask = step(0.80, ph)
		* smoothstep(0.08, 0.08 + paa.x, pf.x) * (1.0 - smoothstep(0.92 - paa.x, 0.92, pf.x))
		* smoothstep(0.10, 0.10 + paa.y, pf.y) * (1.0 - smoothstep(0.86 - paa.y, 0.86, pf.y));
	vec3 ab = texture(asphalt_b, wxz * 0.165).rgb;
	base = mix(base, mix(base * 0.84, ab * 0.92, 0.48), patch_mask * 0.66);

	// tar snakes / cracks in older patches
	float crack_n = abs(vnoise(wxz * 0.55) - 0.5) + abs(vnoise(wxz * 1.7 + 5.0) - 0.5) * 0.5;
	float cracks = (1.0 - smoothstep(0.012, 0.035, crack_n)) * smoothstep(0.55, 0.85, fbm2(wxz * 0.06 + 9.0));
	base = mix(base, base * 0.38, cracks * 0.72);

	// ---- lane markings (crisp, chipped, worn by traffic) ----
	float wear = mix(0.62, 1.0, smoothstep(0.22, 0.72, mid)) * (1.0 - 0.5 * track);
	float chip = smoothstep(0.20, 0.46, vnoise(wxz * 3.1 + 2.0));
	float paint = clamp(wear * (0.62 + 0.38 * chip) * marking_boost, 0.0, 1.0);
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
	vec3 white_col = vec3(0.86, 0.85, 0.79) * (0.84 + 0.18 * chip);
	vec3 yellow_col = vec3(0.94, 0.62, 0.045) * (0.84 + 0.20 * chip);
	base = mix(base, white_col, white_m * paint * 0.95);
	base = mix(base, yellow_col, yellow_m * paint * 0.96);
	float marking = clamp(white_m + yellow_m, 0.0, 1.0) * paint;

	// edge grime: dirt / mud creeping in from road edges
	float edge = smoothstep(halfw - 0.9, halfw, abs(lat));
	float dirt_n = fbm2(wxz * 0.9);
	base = mix(base, base * vec3(0.70, 0.62, 0.52) * (0.75 + 0.4 * dirt_n), edge * 0.55);

	// ---- wetness: continuous thin water film + soft standing puddles in ruts / low spots ----
	float w = clamp(wet + rain * 0.18, 0.0, 1.0);
	float film = smoothstep(0.02, 0.85, w);
	// low-frequency puddle field (broad soft shapes, not speckled blobs)
	float pud_big = fbm2(wxz * 0.032 + 7.3);
	float pud_mid = fbm2(wxz * 0.105 + 2.6);
	float rut = (style < 0.5) ? (band(abs(lat), 1.75, 0.8) * 0.55 + band(abs(lat), 4.1, 0.7) * 0.30)
			: ((style < 1.5) ? band(abs(lat), 2.45, 0.8) * 0.5 : band(lat, 0.0, 0.9) * 0.45);
	float pud_v = pud_big * 0.58 + pud_mid * 0.30 + mid * 0.12 + rut * 0.12 + (film - 0.5) * 0.08;
	float puddle = smoothstep(0.615, 0.80, pud_v) * smoothstep(0.48, 0.88, w) * puddle_amount;
	puddle = clamp(puddle, 0.0, 1.0);
	// gentle wind/rain ripples on standing water (radial-ish noise, small amplitude, zero mean)
	vec2 rip_uv = wxz * 2.6;
	float rip = (vnoise(rip_uv + vec2(TIME * 1.5, 0.0)) + vnoise(rip_uv * 1.63 - vec2(0.4, TIME * 1.9)) - 1.0) * rain * puddle;
	float rip2 = (vnoise(rip_uv * 4.1 + vec2(-TIME * 2.3, 0.7)) - 0.5) * rain * film * (1.0 - puddle);

	// wet albedo: darken & add slight saturation (like real wet tarmac); paint stays a bit brighter
	float darken = mix(1.0, mix(0.60, 0.78, marking), film * 0.88);
	base *= darken;
	vec3 puddle_col = base * 0.42 + vec3(0.006, 0.009, 0.016);
	base = mix(base, puddle_col, puddle * 0.88);

	// ---- normals / roughness ----
	float r1 = texture(rough_map, wxz * 0.20).r;
	float r2 = texture(rough_map, wxz * 0.052).r;
	vec3 n1 = texture(normals, wxz * 0.20).rgb;
	vec3 n2 = texture(normals_b, wxz * 0.165).rgb;
	vec3 nrm = mix(n1, n2, patch_mask * 0.8);
	// puddles flatten the surface; rain adds small ripples instead of a blotchy mirror
	vec3 flat_n = vec3(0.5 + rip * 0.85, 0.5 - rip * 0.65, 1.0);
	NORMAL_MAP = mix(nrm, flat_n, puddle);
	NORMAL_MAP_DEPTH = mix(mix(0.95, 0.72, film * 0.8), 0.36, puddle);
	NORMAL_MAP = mix(NORMAL_MAP, vec3(0.5 + rip2 * 0.35, 0.5 - rip2 * 0.35, 1.0), 0.5 * (1.0 - puddle));

	ALBEDO = base * albedo_gain;
	float rough_dry = clamp(0.61 + 0.29 * r1 + (r2 - 0.5) * 0.18 - track * 0.14 + (agg - 0.5) * 0.06 * close_detail, 0.42, 0.98);
	// wet film: glossy enough to catch soft sky / lamp reflections, rough enough that heavy monsoon
	// overcast skies don't bloom into a blown-white sheet (kept below glow threshold)
	float rough_film = 0.26 + 0.14 * r2 - 0.03 * track;
	ROUGHNESS = mix(mix(rough_dry, rough_film, film * 0.9), 0.075, puddle * 0.85);
	SPECULAR = mix(0.32, 0.46, clamp(film * 0.8 + puddle * 0.5, 0.0, 1.0));
	METALLIC = 0.0;
	AO = mix(1.0, 0.80, cracks * 0.5 + patch_mask * 0.15);
	AO_LIGHT_AFFECT = 0.3;
}
