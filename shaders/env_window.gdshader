shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
// Windows, shop glass, neon and emissive strips.
// COLOR.rgb = glass tint / light colour.
// UV.x = across (0..1), UV.y = vertical (0..1, 1 top).
// UV2.x = type: 0 glass window (lights up at night), 1 warm interior / shop strip, 2 neon / always bright sign light
// UV2.y = per-window random 0..1

uniform float night = 0.0;
uniform float wet = 0.0;
uniform float lit_fraction = 0.46;
uniform float glass_rough = 0.06;
uniform float emission_scale = 1.0;
uniform float day_glow = 0.3;

varying vec3 wpos;
varying vec4 vcol;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vcol = COLOR;
}

float hash11(float x) {
	return fract(sin(x * 127.1 + 311.7) * 43758.5453);
}

void fragment() {
	vec3 col = vcol.rgb;
	float typ = UV2.x;
	float rnd = UV2.y;
	float n = clamp(night, 0.0, 1.0);
	// subtle per-panel variation so big glass walls are not flat
	float panel = 0.88 + 0.24 * hash11(floor(UV.x * 9.0) * 3.17 + floor(UV.y * 5.0) * 7.31 + rnd * 13.0);
	if (typ < 0.5) {
		// Window glass: reflective dark glass; lit rooms glow at night.
		float threshold = lit_fraction * smoothstep(0.02, 0.45, n);
		float lit = step(rnd, threshold);
		float tone = fract(rnd * 17.31);
		vec3 warm = mix(vec3(1.0, 0.66, 0.32), vec3(1.0, 0.84, 0.60), tone);
		warm = mix(warm, vec3(0.72, 0.86, 1.0), step(0.86, fract(rnd * 5.73)));
		float inten = mix(0.85, 1.95, fract(rnd * 3.37));
		// curtains / ceiling gradient inside the room
		float grad = mix(0.55, 1.0, smoothstep(0.0, 0.75, UV.y));
		float curtain = 0.72 + 0.28 * step(0.5, hash11(floor(UV.x * 6.0 + rnd * 4.0)));
		vec3 glass = col * panel;
		ALBEDO = mix(glass, warm * 0.35, lit * 0.75);
		METALLIC = mix(0.62, 0.0, lit);
		ROUGHNESS = mix(mix(glass_rough, 0.025, clamp(wet, 0.0, 1.0)), 0.6, lit);
		SPECULAR = mix(0.75, 0.3, lit);
		EMISSION = warm * inten * grad * curtain * lit * (0.65 + 0.55 * n) * emission_scale;
	} else if (typ < 1.5) {
		// Shop interior / lamp strip: softly glowing in day, bright at night.
		float flick = 0.92 + 0.08 * sin(TIME * 2.3 + rnd * 40.0) * step(0.7, fract(rnd * 9.1));
		ALBEDO = col * 0.55;
		ROUGHNESS = 0.45;
		SPECULAR = 0.35;
		EMISSION = col * (day_glow + 1.35 * n) * emission_scale * panel * flick;
	} else {
		// Neon / sign tubes: always vibrant, stronger at night.
		float flick = 0.9 + 0.1 * sin(TIME * 7.0 + rnd * 60.0) * step(0.78, fract(rnd * 3.3));
		ALBEDO = col * 0.5;
		ROUGHNESS = 0.35;
		SPECULAR = 0.4;
		EMISSION = col * (0.5 + 2.2 * n) * emission_scale * flick;
	}
}
