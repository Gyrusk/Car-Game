shader_type sky;

uniform vec3 sun_dir = vec3(0.0, 0.7, 0.7);
uniform vec3 moon_dir = vec3(0.0, -0.7, -0.7);
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.45;
uniform float overcast : hint_range(0.0, 1.0) = 0.0;
uniform vec2 cloud_offset = vec2(0.0);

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	float day = 1.0 - night;
	vec3 sd = normalize(sun_dir);
	float sun_up = clamp(sd.y * 3.0 + 0.3, 0.0, 1.0);
	float sunset = clamp(1.0 - abs(sd.y) * 4.0, 0.0, 1.0) * step(-0.25, sd.y);

	vec3 top = mix(vec3(0.004, 0.008, 0.025), vec3(0.16, 0.36, 0.78), day);
	vec3 hor = mix(vec3(0.02, 0.035, 0.07), vec3(0.62, 0.76, 0.92), day);
	vec3 flat_sun = normalize(vec3(sd.x, 0.0, sd.z) + vec3(0.0001));
	float toward = pow(max(dot(normalize(vec3(d.x, 0.0, d.z) + vec3(0.0001)), flat_sun), 0.0), 3.0);
	hor = mix(hor, vec3(1.0, 0.45, 0.18), sunset * (0.35 + 0.65 * toward));
	top = mix(top, vec3(0.25, 0.22, 0.45), sunset * 0.35);
	vec3 grey = mix(vec3(0.015, 0.017, 0.02), vec3(0.45, 0.48, 0.52), day);
	top = mix(top, grey * 0.85, overcast);
	hor = mix(hor, grey, overcast);

	vec3 col = mix(hor, top, pow(clamp(h, 0.0, 1.0), 0.45));
	if (h < 0.0) {
		col = mix(hor, mix(vec3(0.01), vec3(0.22, 0.24, 0.26), day), clamp(-h * 4.0, 0.0, 1.0));
	}

	// sun
	float sdot = max(dot(d, sd), 0.0);
	vec3 sun_col = mix(vec3(1.0, 0.95, 0.85), vec3(1.0, 0.55, 0.25), sunset);
	col += sun_col * (pow(sdot, 1400.0) * 40.0 + pow(sdot, 12.0) * 0.35 * day) * (1.0 - overcast * 0.9) * sun_up;

	// moon + stars
	float mdot = max(dot(d, normalize(moon_dir)), 0.0);
	col += vec3(0.8, 0.85, 1.0) * (pow(mdot, 3000.0) * 6.0 + pow(mdot, 40.0) * 0.05) * night * (1.0 - overcast);
	if (!AT_CUBEMAP_PASS && night > 0.01 && h > 0.0) {
		vec3 sp = d * 220.0;
		vec2 cell = floor(sp.xz / (sp.y + 60.0) * 420.0);
		float star = step(0.9975, hash(cell)) * hash(cell + 3.1);
		col += vec3(star) * 3.0 * smoothstep(0.5, 1.0, night) * smoothstep(0.0, 0.25, h) * (1.0 - overcast);
	}

	// clouds
	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.08) * 0.55 + cloud_offset;
		float n = fbm(uv * 1.3);
		float cov = mix(cloud_cover, 0.95, overcast);
		float c = smoothstep(1.0 - cov - 0.05, 1.0 - cov + 0.35, n);
		float shade = fbm(uv * 1.3 + vec2(0.08, 0.05));
		vec3 cloud_lit = mix(vec3(1.0), vec3(1.0, 0.62, 0.38), sunset) * mix(0.03, 1.05, day);
		vec3 cloud_dark = mix(vec3(0.01, 0.012, 0.02), vec3(0.42, 0.45, 0.5), day) * mix(1.0, 0.7, overcast);
		vec3 cc = mix(cloud_lit, cloud_dark, clamp(shade * 1.4 - 0.25 + overcast * 0.5, 0.0, 1.0));
		col = mix(col, cc, c * smoothstep(0.0, 0.12, h) * 0.95);
	}
	COLOR = col;
}
