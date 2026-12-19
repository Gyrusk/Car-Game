shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
// Improved windows, shop glass, neon and emissive strips (gfx upgrade of env_window).
// Fixes: over-bright white-clipped windows/shop fronts at night, harsh pinpoint sun glints
// on big glass facades, flat unlit panels. Same vertex/UV conventions as env_window so it can
// be hot-swapped onto world materials at runtime (post_fx.gd material polish).
// COLOR.rgb = glass tint / light colour.
// UV.x = across (0..1), UV.y = vertical (0..1, 1 top).
// UV2.x = type: 0 glass window (lights up at night), 1 warm interior / shop strip, 2 neon / always bright sign light
// UV2.y = per-window random 0..1

uniform float night = 0.0;
uniform float wet = 0.0;
uniform float lit_fraction = 0.46;
uniform float glass_rough = 0.16;
uniform float emission_scale = 1.0;
uniform float day_glow = 0.10;
uniform float glass_metallic = 0.30;
uniform float glass_specular = 0.46;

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
	// faint dark frame around each pane (reads as depth / mullion)
	vec2 e2 = min(UV, vec2(1.0) - UV);
	float frame = smoothstep(0.0, 0.045, min(e2.x, e2.y));
	if (typ < 0.5) {
		// Window glass: reflective tinted glass by day, selective warm lit rooms by night.
		float threshold = lit_fraction * smoothstep(0.04, 0.45, n);
		float lit = step(rnd, threshold);
		float tone = fract(rnd * 17.31);
		// tungsten (warm amber) -> soft cream -> TV blue; all stay coloured & below clipping
		vec3 warm = mix(vec3(1.0, 0.44, 0.13), vec3(1.0, 0.66, 0.32), tone);
		warm = mix(warm, vec3(0.50, 0.68, 1.0), step(0.88, fract(rnd * 5.73)));
		float inten = mix(0.36, 0.80, fract(rnd * 3.37));
		// room depth: brighter ceiling light, soft gradient, occasional curtain split
		float grad = mix(0.32, 1.0, smoothstep(0.0, 0.72, UV.y));
		float curtain = 0.64 + 0.36 * step(0.5, hash11(floor(UV.x * 6.0 + rnd * 4.0)));
		// dim off-windows get a faint interior bounce, avoids dead black holes
		float amb = 0.025 + 0.05 * fract(rnd * 7.13);
		// Recessed window reveals. Project the view ray onto a plane behind the glass.
		vec3 ray = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		vec3 outward = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		vec2 parallax = vec2(dot(ray, cross(vec3(0.,1.,0.), outward)), ray.y);
		vec2 room = UV - parallax * vec2(0.09, 0.16) / max(0.24, dot(ray, outward));
		vec2 edge = min(room, 1.0 - room);
		float reveal = smoothstep(0.0, 0.05, min(edge.x, edge.y));
		float blinds = 0.5 + 0.5 * cos(88.0 * room.y);
		float shade = step(0.52, tone) * smoothstep(0.31 + rnd * 0.4, 0.4 + rnd * 0.4, room.y);
		float bar = 1.0 - smoothstep(0.009, 0.015 + fwidth(UV.x), abs(UV.x - 0.5));
		vec3 glass = col * (0.31 + 0.42 * UV.y) * mix(0.45, 1.0, reveal);
		glass = mix(glass, vec3(0.25, 0.23, 0.18) * (0.75 + 0.25 * blinds), shade * reveal);
		glass *= 1.0 - 0.82 * bar;
		grad *= reveal * (1.0 - bar) * (1.0 - 0.64 * shade);
		ALBEDO = mix(glass * 0.82, warm * 0.26, lit * 0.8) * mix(0.72, 1.0, frame + 0.25);
		METALLIC = mix(glass_metallic, 0.0, lit);
		ROUGHNESS = mix(mix(glass_rough, 0.55, lit * 0.8), 0.6, lit * 0.35);
		SPECULAR = mix(glass_specular, 0.25, lit);
		// controlled emission: warm colour stays saturated (no white clipping), soft room falloff
		EMISSION = warm * inten * grad * curtain * lit * (0.12 + 0.72 * n) * emission_scale
			+ warm * amb * (0.25 + 0.65 * n) * emission_scale;
		// subtle backlit rim near the top of lit rooms
		EMISSION += warm * lit * smoothstep(0.72, 1.0, UV.y) * 0.12 * n * emission_scale;
	} else if (typ < 1.5) {
		// Shop interior / lamp strip: softly warm by day, warm glow (not clipped white) at night.
		float flick = 0.94 + 0.06 * sin(TIME * 2.3 + rnd * 40.0) * step(0.7, fract(rnd * 9.1));
		float grad = mix(0.72, 1.0, UV.y);
		float shelf = 0.88 + 0.12 * smoothstep(0.35, 0.55, fract(UV.y * 3.0 + rnd));
		// tungsten-warm tint so shop fronts / sign strips glow amber-cream instead of clipping white
		vec3 wcol = mix(col, col * vec3(1.0, 0.78, 0.50), 0.82);
		ALBEDO = col * 0.44;
		ROUGHNESS = 0.5;
		SPECULAR = 0.3;
		METALLIC = 0.0;
		EMISSION = wcol * (day_glow + 0.50 * n) * emission_scale * panel * flick * grad * shelf;
	} else {
		// Neon / sign tubes: vibrant colour day and night, moderate glow so bloom stays coloured.
		float flick = 0.92 + 0.08 * sin(TIME * 7.0 + rnd * 60.0) * step(0.78, fract(rnd * 3.3));
		ALBEDO = col * 0.52;
		ROUGHNESS = 0.38;
		SPECULAR = 0.35;
		METALLIC = 0.0;
		EMISSION = col * (0.40 + 0.80 * n) * emission_scale * flick;
	}
}
