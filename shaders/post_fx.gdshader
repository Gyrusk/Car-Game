shader_type canvas_item;
render_mode unshaded;
// Final-screen post process (runs on a CanvasLayer BELOW the HUD so UI stays untouched & crisp):
//  - clamped unsharp / CAS-style 5-tap luminance-aware sharpening (recovers crispness without halos)
//  - wide-radius clarity (local contrast)
//  - filmic grade: saturation, contrast + S-curve, split-tone warmth, soft vignette, optional grain
// Reads the already tone-mapped 3D frame, one extra full-screen pass at native window resolution.

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;

uniform float sharpen : hint_range(0.0, 1.0) = 0.45;
uniform float clarity : hint_range(0.0, 0.5) = 0.15;
uniform float contrast : hint_range(0.85, 1.25) = 1.045;
uniform float s_curve : hint_range(0.0, 0.5) = 0.13;
uniform float saturation : hint_range(0.6, 1.5) = 1.07;
uniform float warmth : hint_range(-0.15, 0.15) = 0.03;
uniform float vignette : hint_range(0.0, 0.6) = 0.14;
uniform float grain : hint_range(0.0, 0.04) = 0.0;

float fx_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec3 fx_tap(vec2 uv) {
	return texture(screen_tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = texture(screen_tex, uv).rgb;
	vec3 outc = c;

	// --- 5-tap sharpening (unsharp cross, overshoot-clamped to kill halos/ringing) ---
	if (sharpen > 0.002) {
		vec3 n = fx_tap(uv + vec2(0.0, -px.y));
		vec3 s = fx_tap(uv + vec2(0.0, px.y));
		vec3 w = fx_tap(uv + vec2(-px.x, 0.0));
		vec3 e = fx_tap(uv + vec2(px.x, 0.0));
		vec3 blur = (n + s + w + e) * 0.25;
		vec3 mn = min(min(min(n, s), min(w, e)), c);
		vec3 mx = max(max(max(n, s), max(w, e)), c);
		vec3 rng = mx - mn;
		vec3 lo = mn - rng * 0.22;
		vec3 hi = mx + rng * 0.22;
		float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
		// full strength in mid-tones, gentler in crushed shadows and near-white highlights
		float gain = 2.1 * sharpen * mix(0.70, 1.0, smoothstep(0.015, 0.22, l) * (1.0 - 0.35 * smoothstep(0.84, 1.0, l)));
		outc = clamp(c + (c - blur) * gain, lo, hi);
	}

	// --- clarity: wide-radius local contrast (diagonal taps 3.5 px out) ---
	if (clarity > 0.002) {
		vec2 d = px * 3.5;
		vec3 wide = (fx_tap(uv + vec2(d.x, d.y)) + fx_tap(uv + vec2(-d.x, d.y))
			+ fx_tap(uv + vec2(d.x, -d.y)) + fx_tap(uv + vec2(-d.x, -d.y))) * 0.25;
		outc = max(outc + (outc - wide) * clarity, vec3(0.0));
	}

	// --- filmic grade (display-referred) ---
	float lum = dot(outc, vec3(0.2126, 0.7152, 0.0722));
	outc = mix(vec3(lum), outc, saturation);
	outc = clamp((outc - 0.42) * contrast + 0.42, 0.0, 1.0);
	vec3 sc = outc * outc * (3.0 - 2.0 * outc);
	outc = mix(outc, sc, s_curve);
	// split-tone: slightly cool shadows, slightly warm highlights
	vec3 shadow_tint = vec3(1.0 - warmth * 0.35, 1.0 - warmth * 0.10, 1.0 + warmth * 0.45);
	vec3 high_tint = vec3(1.0 + warmth * 0.55, 1.0 + warmth * 0.16, 1.0 - warmth * 0.42);
	outc *= mix(shadow_tint, high_tint, smoothstep(0.06, 0.78, lum));

	// --- soft vignette (keeps focus on centre, subtle on 16:9) ---
	float r = length((uv - 0.5) * vec2(1.12, 1.02));
	float vig = smoothstep(0.34, 0.84, r);
	outc *= 1.0 - vignette * vig;

	// --- optional fine grain (off by default; presentation only) ---
	if (grain > 0.0005) {
		float g = fx_hash(FRAGCOORD.xy + floor(TIME * 24.0) * 17.0) - 0.5;
		outc += g * grain;
	}

	COLOR = vec4(clamp(outc, 0.0, 1.0), 1.0);
}
