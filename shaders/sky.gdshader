shader_type sky;
// Procedural physically-inspired sky: Rayleigh/Mie gradient, sun & moon discs,
// stars + milky way, layered illuminated cumulus clouds, thin horizon haze, lightning.
// NOTE: uses precision-robust hashes (Dave Hoskins style). The former fract(p*vec2(123.34,456.21))
// hash produced blocky quad-shaped cloud artifacts in sky shaders on NVIDIA Vulkan.

uniform sampler2D day_photo : filter_linear, repeat_enable;
uniform sampler2D evening_photo : filter_linear, repeat_enable;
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
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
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
		// rotate + scale each octave to hide value-noise lattice alignment
		p = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v / max(norm, 0.001);
}

float hash3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 sd = normalize(sun_dir);
	vec3 md = normalize(moon_dir);
	float elev = sd.y;
	float day = smoothstep(-0.16, 0.14, elev);
	float golden = (1.0 - smoothstep(0.03, 0.42, elev)) * smoothstep(-0.12, 0.0, elev);
	float dusk = (1.0 - smoothstep(-0.02, 0.24, elev)) * smoothstep(-0.22, -0.06, elev);
	float sun_up = smoothstep(-0.06, 0.02, elev);

	vec3 fdir = normalize(vec3(d.x, 0.0001, d.z));
	vec3 fsun = normalize(vec3(sd.x, 0.0001, sd.z));
	float toward = pow(max(dot(fdir, fsun), 0.0), 2.6);
	float hh = clamp(h, 0.0, 1.0);

	// --- base scattering gradient: deep saturated zenith, luminous cyan-blue horizon ---
	vec3 day_zen = vec3(0.026, 0.115, 0.50);
	vec3 day_hor = vec3(0.44, 0.68, 0.97);
	vec3 night_zen = vec3(0.0025, 0.0055, 0.021);
	vec3 night_hor = vec3(0.016, 0.028, 0.068);
	vec3 zen = mix(night_zen, day_zen, day);
	vec3 hor = mix(night_hor, day_hor, day);
	// twilight: deep violet-blue zenith + fiery orange horizon toward the sun
	vec3 twi_zen = vec3(0.058, 0.066, 0.30);
	zen = mix(zen, twi_zen, golden * 0.72);
	vec3 twi_hor_away = vec3(0.56, 0.33, 0.44);
	vec3 twi_hor_sun = vec3(1.70, 0.50, 0.085);
	vec3 twi_hor = mix(twi_hor_away, twi_hor_sun, smoothstep(0.05, 0.95, toward));
	twi_hor = mix(twi_hor, twi_hor_sun * vec3(1.0, 0.82, 0.75), golden * 0.35);
	hor = mix(hor, twi_hor, golden * 0.92);
	// civil dusk pink belt
	hor = mix(hor, vec3(0.30, 0.19, 0.36), dusk * 0.55 * (1.0 - toward * 0.6));
	// warm glow around sun in daytime
	hor = mix(hor, vec3(1.0, 0.90, 0.72), day * toward * 0.30 * (1.0 - golden));

	vec3 col = mix(hor, zen, pow(hh, 0.50));

	// Match the HDR sky azimuth to the moving directional light. The dusk
	// image contains only the upper hemisphere. Keep the analytic horizon.
	if (h > 0.0 && day > 0.0) {
		float bearing = atan(fdir.x * fsun.z - fdir.z * fsun.x, dot(fdir.xz, fsun.xz) + 0.00001) / TAU;
		float lat = acos(clamp(h, 0.0, 1.0)) / PI;
		vec3 photo = texture(day_photo, vec2(0.595 + bearing, lat)).rgb;
		vec3 dusk_photo = texture(evening_photo, vec2(0.61 + bearing, lat)).rgb;
		photo = mix(min(photo * 1.13, vec3(3.0)), min(dusk_photo * vec3(0.54,0.39,0.32), vec3(2.4)), golden);
		col = mix(col, photo, smoothstep(0.0, 0.095, h) * day * 0.91);
	}

	// --- overcast / monsoon greying: keep brightness tied to daylight ---
	vec3 grey_top = mix(vec3(0.010, 0.013, 0.022), vec3(0.29, 0.33, 0.40), day);
	vec3 grey_hor = mix(vec3(0.020, 0.025, 0.038), vec3(0.47, 0.51, 0.57), day);
	grey_top = mix(grey_top, vec3(0.10, 0.085, 0.115), golden * 0.4 * day);
	grey_hor = mix(grey_hor, vec3(0.32, 0.23, 0.23), golden * 0.5 * day);
	vec3 grey = mix(grey_hor, grey_top, pow(hh, 0.5));
	col = mix(col, grey, clamp(overcast, 0.0, 1.0) * 0.94);

	// --- sun disc + glow ---
	float sdot = max(dot(d, sd), 0.0);
	vec3 sun_tint = mix(vec3(1.0, 0.95, 0.86), vec3(1.34, 0.55, 0.19), golden);
	float clear_occ = 1.0 - overcast * 0.93;
	col += sun_tint * (pow(sdot, 5.0) * 0.09 + pow(sdot, 42.0) * 0.32 + pow(sdot, 420.0) * 1.0) * sun_up * clear_occ * (0.55 + 0.45 * day);
	float disc = smoothstep(0.99962, 0.99986, sdot);
	col += sun_tint * disc * 46.0 * sun_up * (1.0 - overcast * 0.985);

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
		vec3 sp = d * 175.0;
		vec3 cell = floor(sp);
		float r = hash3(cell);
		float star = step(0.986, r) * hash3(cell + 3.7);
		float tw = 0.72 + 0.28 * sin(time_s * (2.0 + r * 9.0) + r * 40.0);
		vec3 star_tint = mix(vec3(0.75, 0.84, 1.0), vec3(1.0, 0.86, 0.7), hash3(cell + 9.1));
		// round sub-cell stars (per-cell constant hash rendered as blocky squares)
		vec3 fp = fract(sp) - 0.5;
		vec3 jit = vec3(hash3(cell + 1.7), hash3(cell + 4.1), hash3(cell + 8.3)) - 0.5;
		float sr = length(fp - jit * 0.55);
		star *= (1.0 - smoothstep(0.05, 0.30, sr)) * 1.8;
		// dense faint dust
		vec3 sp2 = d * 300.0;
		float dust = smoothstep(0.992, 0.999, hash3(floor(sp2))) * (1.0 - smoothstep(0.10, 0.45, length(fract(sp2) - 0.5))) * 0.35;
		float band_axis = dot(d, normalize(vec3(0.42, 0.34, 0.84)));
		float band = exp(-band_axis * band_axis * 16.0);
		float dust_band = band * fbm(d.xz * 7.0 + d.y * 3.0, 4.0) * (1.0 - smoothstep(0.15, 0.5, abs(d.y)));
		col += (star_tint * star * 3.4 * tw + vec3(0.7, 0.8, 1.0) * dust) * star_fade;
		col += vec3(0.048, 0.058, 0.100) * dust_band * star_fade;
	}

	// --- ground / below horizon ---
	if (h < 0.0) {
		float gh = smoothstep(0.0, -0.2, h);
		vec3 ground_col = mix(haze_color, vec3(0.035, 0.04, 0.045) * mix(0.3, 1.0, day), gh);
		col = mix(col, ground_col, smoothstep(0.0, -0.06, h));
	}

	// --- clouds ---
	if (h > 0.004 && (overcast > 0.06 || night > 0.06 || rain > 0.01)) {
		float oct = clamp(cloud_quality, 3.0, 6.0);
		vec2 uv = d.xz / (max(h, 0.0) + 0.42) * 0.80 + cloud_offset;
		// domain warp breaks up the planar projection and gives flowing billows
		vec2 warp = vec2(0.0);
		if (oct > 3.5) {
			warp = vec2(fbm(uv * 0.55 + vec2(3.1, 1.7), 3.0), fbm(uv * 0.55 + vec2(8.3, 5.9), 3.0)) - 0.5;
		}
		vec2 cuv = uv + warp * 0.46;
		float n1 = fbm(cuv * 1.05 + vec2(0.0, 0.3), oct);                       // large cumulus masses
		float n2 = fbm(cuv * 2.65 + vec2(11.3, 4.7), max(oct - 1.0, 2.0));      // billow detail
		float n3 = fbm(cuv * 6.10 + vec2(4.9, 8.1), max(oct - 2.0, 2.0));       // fine edge breakup
		float dens = n1 * 0.62 + n2 * 0.27 + n3 * 0.11;
		float cov = clamp(cloud_cover + overcast * 0.58, 0.0, 0.99);
		float thr = 0.90 - cov * 0.80;
		float c = smoothstep(thr - 0.012, thr + 0.105, dens);
		// directional self-shadow: density shifted toward the sun on the cloud plane
		vec2 lo = normalize(sd.xz + vec2(0.0001, 0.0001)) * 0.10;
		float n1s = fbm((cuv + lo) * 1.05 + vec2(0.0, 0.3), max(oct - 1.0, 2.0));
		float n2s = fbm((cuv + lo) * 2.65 + vec2(11.3, 4.7), max(oct - 2.0, 2.0));
		float ds = n1s * 0.68 + n2s * 0.32;
		float thickness = clamp((dens - thr) * 2.8, 0.0, 1.0);
		float lit = clamp(0.58 + (dens - ds) * 6.6 - thickness * 0.55 * (1.0 - overcast * 0.45) + (n3 - 0.5) * 0.45, 0.0, 1.0);
		// silver lining: thin edges facing the sun glow more
		lit += (1.0 - thickness) * pow(max(dot(normalize(cuv + vec2(0.0001)), normalize(lo)), 0.0), 3.0) * 0.22;

		vec3 lit_day = vec3(1.32, 1.28, 1.22);
		vec3 lit_gold = vec3(1.55, 0.78, 0.37);
		vec3 lit_col = mix(lit_day, lit_gold, golden * 0.92);
		lit_col = mix(lit_col, vec3(0.52, 0.56, 0.63), overcast * 0.88);
		lit_col *= mix(0.012, 1.0, day);

		vec3 dark_day = vec3(0.33, 0.42, 0.60);
		vec3 dark_gold = vec3(0.21, 0.13, 0.22);
		vec3 dark_col = mix(dark_day, dark_gold, golden * 0.85);
		dark_col = mix(dark_col, vec3(0.19, 0.21, 0.26), overcast);
		dark_col *= mix(0.02, 1.0, day);

		vec3 cloud = mix(dark_col, lit_col, lit);
		// sunset under-lighting on cloud bases facing the sun
		cloud += vec3(1.22, 0.45, 0.13) * golden * (0.20 + 0.80 * toward) * (1.0 - thickness * 0.45) * 0.72 * smoothstep(0.55, 0.02, h);
		// night clouds catch faint moonlight / city glow
		cloud += vec3(0.040, 0.050, 0.082) * night * (0.45 + 0.55 * toward + 0.3 * lit);
		// monsoon heavy rain shafts near horizon
		cloud = mix(cloud, vec3(0.15, 0.17, 0.21) * mix(0.06, 1.0, day), rain * overcast * 0.30 * smoothstep(0.35, 0.02, h));

		// high thin cirrus (subtle)
		float cirrus = 0.0;
		if (cov < 0.76) {
			vec2 cuv2 = vec2(cuv.x * 1.5 + cuv.y * 0.65, cuv.y * 3.8 - cuv.x * 0.45);
			cirrus = smoothstep(0.55, 0.85, fbm(cuv2 * 1.35 + vec2(4.0, 1.0), max(oct - 1.0, 3.0))) * (1.0 - overcast) * smoothstep(0.92, 0.55, cov) * 0.34;
		}
		vec3 cir_col = mix(vec3(1.06, 1.03, 1.0), vec3(1.32, 0.68, 0.45), golden * 0.8) * mix(0.02, 1.0, day);
		float cloud_a = clamp(max(c * (0.88 + 0.12 * thickness), cirrus * 0.5), 0.0, 0.98);
		float horizon_fade = smoothstep(0.018, 0.20, h);
		col = mix(col, cloud, cloud_a * horizon_fade * smoothstep(0.06, 0.36, max(overcast, night)));
		col = mix(col, cir_col, cirrus * 0.26 * smoothstep(0.015, 0.14, h) * (1.0 - cloud_a));

		// lightning lights the clouds from inside
		col += vec3(0.72, 0.78, 1.0) * flash * (0.20 + (0.5 + 0.8 * c) * (0.4 + 0.6 * smoothstep(0.1, 0.6, dens))) * smoothstep(0.0, 0.15, h);
	}
	col += vec3(0.42, 0.46, 0.60) * flash * 0.35;

	// --- horizon haze: thin band blending into scene fog; zenith stays clean & colourful ---
	float hz = pow(1.0 - smoothstep(0.0, 0.15, abs(h)), 2.2);
	col = mix(col, haze_color, clamp(hz * (haze + overcast * 0.16 + rain * 0.10), 0.0, 0.94));
	if (h < 0.0) {
		col = mix(col, haze_color * 0.55, smoothstep(0.0, -0.3, h));
	}
	COLOR = col;
}
