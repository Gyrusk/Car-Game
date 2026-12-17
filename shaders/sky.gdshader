shader_type sky;
// Procedural physically-inspired sky: Rayleigh/Mie gradient, sun & moon discs,
// stars + milky way, two-layer illuminated cumulus clouds, horizon haze, lightning.

uniform vec3 sun_dir = vec3(0.0, 0.7, 0.7);
uniform vec3 moon_dir = vec3(0.0, -0.7, -0.7);
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.42;
uniform float overcast : hint_range(0.0, 1.0) = 0.0;
uniform vec2 cloud_offset = vec2(0.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float haze : hint_range(0.0, 1.0) = 0.15;
uniform vec3 haze_color : source_color = vec3(0.64, 0.74, 0.86);
uniform float cloud_quality = 4.0;
uniform float time_s = 0.0;
uniform float rain : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p, float oct) {
	float v = 0.0;
	float a = 0.5;
	float norm = 0.0;
	for (int i = 0; i < 6; i++) {
		if (float(i) >= oct) {
			break;
		}
		v += a * noise(p);
		norm += a;
		p = p * 2.04 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v / max(norm, 0.001);
}

float hash3(vec3 p) {
	p = fract(p * vec3(123.34, 456.21, 871.17));
	p += dot(p, p.yzx + 45.32);
	return fract(p.x * p.y * p.z);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 sd = normalize(sun_dir);
	vec3 md = normalize(moon_dir);
	float elev = sd.y;
	float day = smoothstep(-0.16, 0.14, elev);
	float golden = (1.0 - smoothstep(0.04, 0.34, elev)) * smoothstep(-0.14, 0.0, elev);
	float dusk = (1.0 - smoothstep(-0.02, 0.24, elev)) * smoothstep(-0.22, -0.06, elev);
	float sun_up = smoothstep(-0.06, 0.02, elev);

	vec3 fdir = normalize(vec3(d.x, 0.0001, d.z));
	vec3 fsun = normalize(vec3(sd.x, 0.0001, sd.z));
	float toward = pow(max(dot(fdir, fsun), 0.0), 2.6);
	float hh = max(h, 0.0);

	// --- base scattering gradient ---
	vec3 day_zen = vec3(0.055, 0.185, 0.58);
	vec3 day_hor = vec3(0.44, 0.64, 0.90);
	vec3 night_zen = vec3(0.004, 0.008, 0.026);
	vec3 night_hor = vec3(0.022, 0.034, 0.075);
	vec3 zen = mix(night_zen, day_zen, day);
	vec3 hor = mix(night_hor, day_hor, day);
	// twilight: deep violet zenith + fiery horizon toward the sun
	vec3 twi_zen = vec3(0.085, 0.095, 0.29);
	zen = mix(zen, twi_zen, golden * 0.72);
	vec3 twi_hor_away = vec3(0.60, 0.36, 0.42);
	vec3 twi_hor_sun = vec3(1.22, 0.48, 0.13);
	vec3 twi_hor = mix(twi_hor_away, twi_hor_sun, smoothstep(0.05, 0.95, toward));
	hor = mix(hor, twi_hor, golden * 0.9);
	// civil dusk pink belt
	hor = mix(hor, vec3(0.34, 0.20, 0.36), dusk * 0.55 * (1.0 - toward * 0.6));
	// warm glow around sun in daytime
	hor = mix(hor, vec3(1.0, 0.90, 0.74), day * toward * 0.35 * (1.0 - golden));

	vec3 col = mix(hor, zen, pow(clamp(hh, 0.0, 1.0), 0.42));

	// --- overcast / monsoon greying: keep brightness tied to daylight ---
	vec3 grey_top = mix(vec3(0.012, 0.015, 0.022), vec3(0.34, 0.37, 0.43), day);
	vec3 grey_hor = mix(vec3(0.024, 0.028, 0.040), vec3(0.52, 0.55, 0.60), day);
	grey_top = mix(grey_top, vec3(0.10, 0.085, 0.11), golden * 0.4 * day);
	grey_hor = mix(grey_hor, vec3(0.30, 0.22, 0.22), golden * 0.5 * day);
	vec3 grey = mix(grey_hor, grey_top, pow(clamp(hh, 0.0, 1.0), 0.5));
	col = mix(col, grey, clamp(overcast, 0.0, 1.0) * 0.94);

	// --- sun disc + glow ---
	float sdot = max(dot(d, sd), 0.0);
	vec3 sun_tint = mix(vec3(1.0, 0.96, 0.88), vec3(1.25, 0.56, 0.22), golden);
	float clear_occ = 1.0 - overcast * 0.93;
	col += sun_tint * (pow(sdot, 6.0) * 0.11 + pow(sdot, 48.0) * 0.32 + pow(sdot, 380.0) * 0.9) * sun_up * clear_occ * (0.55 + 0.45 * day);
	float disc = smoothstep(0.99962, 0.99986, sdot);
	col += sun_tint * disc * 42.0 * sun_up * (1.0 - overcast * 0.985);

	// --- moon disc + glow ---
	float mdot = max(dot(d, md), 0.0);
	float moon_vis = clamp(night, 0.0, 1.0) * smoothstep(-0.02, 0.1, md.y);
	col += vec3(0.55, 0.68, 1.0) * pow(mdot, 90.0) * 0.22 * moon_vis * (1.0 - overcast * 0.92);
	float mdisc = smoothstep(0.99955, 0.99982, mdot);
	vec3 mcrater = vec3(0.82, 0.86, 0.92) * (0.72 + 0.28 * noise(d.xz * 220.0 + 3.0));
	col += mcrater * mdisc * 5.0 * moon_vis * (1.0 - overcast * 0.9);

	// --- stars & milky way ---
	if (!AT_CUBEMAP_PASS && night > 0.02 && h > 0.0 && overcast < 0.85) {
		float star_fade = smoothstep(0.05, 0.55, night) * smoothstep(0.0, 0.18, h) * (1.0 - overcast * 0.94);
		vec3 sp = d * 210.0;
		vec3 cell = floor(sp);
		float r = hash3(cell);
		float star = smoothstep(0.9968, 0.9995, r) * hash3(cell + 3.7);
		float tw = 0.72 + 0.28 * sin(time_s * (2.0 + r * 9.0) + r * 40.0);
		vec3 star_tint = mix(vec3(0.75, 0.84, 1.0), vec3(1.0, 0.86, 0.7), hash3(cell + 9.1));
		// dense faint dust
		vec3 sp2 = d * 430.0;
		float dust = smoothstep(0.995, 0.9995, hash3(floor(sp2))) * 0.5;
		// milky way band
		float band_axis = dot(d, normalize(vec3(0.42, 0.34, 0.84)));
		float band = exp(-band_axis * band_axis * 16.0);
		float dust_band = band * fbm(d.xz * 7.0 + d.y * 3.0, 4.0) * (1.0 - smoothstep(0.15, 0.5, abs(d.y)));
		col += (star_tint * star * 3.2 * tw + vec3(0.7, 0.8, 1.0) * dust) * star_fade;
		col += vec3(0.055, 0.065, 0.11) * dust_band * star_fade;
	}

	// --- ground / below horizon ---
	if (h < 0.0) {
		float gh = smoothstep(0.0, -0.2, h);
		vec3 ground_col = mix(haze_color, vec3(0.035, 0.04, 0.045) * mix(0.3, 1.0, day), gh);
		col = mix(col, ground_col, smoothstep(0.0, -0.06, h));
	}

	// --- clouds ---
	if (h > 0.003) {
		float oct = clamp(cloud_quality, 3.0, 6.0);
		vec2 uv = d.xz / (max(h, 0.0) + 0.46) * 0.86 + cloud_offset;
		vec2 warp = vec2(0.0);
		if (oct > 3.5) {
			warp = vec2(fbm(uv * 0.62 + vec2(3.1, 1.7), 3.0), fbm(uv * 0.62 + vec2(8.3, 5.9), 3.0)) - 0.5;
		}
		vec2 cuv = uv + warp * 0.42;
		float n1 = fbm(cuv * 1.02 + vec2(0.0, 0.3), oct);
		float n2 = fbm(cuv * 2.55 + vec2(11.3, 4.7), max(oct - 1.0, 2.0));
		float dens = n1 * 0.70 + n2 * 0.30;
		float cov = clamp(cloud_cover + overcast * 0.55, 0.0, 0.99);
		float thr = 0.93 - cov * 0.74;
		float c = smoothstep(thr - 0.03, thr + 0.23, dens);
		// fake directional self shadow
		vec2 lo = normalize(sd.xz + vec2(0.0001, 0.0001)) * 0.085;
		float n1s = fbm((cuv + lo) * 1.02 + vec2(0.0, 0.3), max(oct - 1.0, 2.0));
		float n2s = fbm((cuv + lo) * 2.55 + vec2(11.3, 4.7), max(oct - 2.0, 2.0));
		float ds = n1s * 0.70 + n2s * 0.30;
		float thickness = clamp((dens - thr) * 2.2, 0.0, 1.0);
		float lit = clamp(0.66 + (dens - ds) * 4.6 - thickness * 0.42 * (1.0 - overcast * 0.5), 0.0, 1.0);

		vec3 lit_day = vec3(1.02, 0.99, 0.95);
		vec3 lit_gold = vec3(1.30, 0.66, 0.34);
		vec3 lit_col = mix(lit_day, lit_gold, golden * 0.9);
		lit_col = mix(lit_col, vec3(0.50, 0.54, 0.60), overcast * 0.88);
		lit_col *= mix(0.012, 1.0, day);
		lit_col += vec3(0.55, 0.5, 0.5) * 0.0;

		vec3 dark_day = vec3(0.40, 0.46, 0.58);
		vec3 dark_gold = vec3(0.20, 0.13, 0.21);
		vec3 dark_col = mix(dark_day, dark_gold, golden * 0.8);
		dark_col = mix(dark_col, vec3(0.20, 0.22, 0.27), overcast);
		dark_col *= mix(0.02, 1.0, day);

		vec3 cloud = mix(dark_col, lit_col, lit);
		// sunset under-lighting on cloud bases facing the sun
		cloud += vec3(1.15, 0.42, 0.14) * golden * (0.25 + 0.75 * toward) * (1.0 - thickness * 0.55) * 0.75 * smoothstep(0.6, 0.02, h);
		// night clouds catch moonlight / city glow
		cloud += vec3(0.045, 0.055, 0.085) * night * (0.45 + 0.55 * toward + 0.3 * lit);
		// monsoon heavy rain shafts near horizon
		cloud = mix(cloud, vec3(0.16, 0.18, 0.22) * mix(0.06, 1.0, day), rain * overcast * 0.35 * smoothstep(0.35, 0.02, h));

		// high thin cirrus
		float cirrus = 0.0;
		if (cov < 0.8) {
			vec2 cuv2 = vec2(cuv.x * 1.6 + cuv.y * 0.7, cuv.y * 3.6 - cuv.x * 0.5);
			cirrus = smoothstep(0.52, 0.82, fbm(cuv2 * 1.4 + vec2(4.0, 1.0), max(oct - 1.0, 3.0))) * (1.0 - overcast) * smoothstep(0.92, 0.55, cov) * 0.45;
		}
		vec3 cir_col = mix(vec3(1.0, 0.98, 0.96), vec3(1.25, 0.62, 0.42), golden * 0.8) * mix(0.02, 1.0, day);
		float cloud_a = clamp(max(c * (0.88 + 0.12 * thickness), cirrus * 0.55), 0.0, 0.98);
		col = mix(col, cloud, cloud_a * smoothstep(0.03, 0.26, h));
		col = mix(col, cir_col, cirrus * 0.35 * smoothstep(0.02, 0.16, h) * (1.0 - cloud_a));

		// lightning lights the clouds from inside
		col += vec3(0.72, 0.78, 1.0) * flash * (0.20 + (0.5 + 0.8 * c) * (0.4 + 0.6 * smoothstep(0.1, 0.6, dens))) * smoothstep(0.0, 0.15, h);
	}
	col += vec3(0.42, 0.46, 0.60) * flash * 0.35;

	// --- horizon haze (blends into scene fog) ---
	float hz = (1.0 - smoothstep(0.0, 0.20, abs(h)));
	col = mix(col, haze_color, hz * clamp(haze + overcast * 0.22 + rain * 0.18, 0.0, 0.95));
	if (h < 0.0) {
		col = mix(col, haze_color * 0.55, smoothstep(0.0, -0.3, h));
	}
	COLOR = col;
}
