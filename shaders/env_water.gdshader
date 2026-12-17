shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
// Lake / river water: layered scrolling normal waves, fresnel colour, rain ripples.

uniform sampler2D wave_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foam_n : filter_linear_mipmap, repeat_enable;
uniform vec3 deep_color : source_color = vec3(0.03, 0.10, 0.115);
uniform vec3 shallow_color : source_color = vec3(0.085, 0.23, 0.21);
uniform vec3 sky_tint : source_color = vec3(0.55, 0.68, 0.82);
uniform float wave_strength = 0.36;
uniform float wave_scale = 0.055;
uniform float rain = 0.0;
uniform float night = 0.0;
uniform float wet = 0.0;
uniform float flow = 0.0; // river flow speed multiplier

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	vec2 base = wpos.xz * wave_scale;
	vec2 dir1 = vec2(0.035 + flow * 0.06, 0.021);
	vec2 dir2 = vec2(-0.027, 0.033 + flow * 0.04);
	vec3 n1 = texture(wave_n, base + dir1 * t).xyz * 2.0 - 1.0;
	vec3 n2 = texture(wave_n, base * 1.9 + dir2 * t * 1.3 + vec2(0.31, 0.17)).xyz * 2.0 - 1.0;
	vec3 n3 = texture(wave_n, base * 0.37 + vec2(-0.011, 0.008) * t).xyz * 2.0 - 1.0;
	float strength = wave_strength * (1.0 + rain * 0.9);
	// rain dimples
	float rip = 0.0;
	if (rain > 0.01) {
		vec2 ruv = wpos.xz * 1.7;
		float a = texture(foam_n, ruv + vec2(t * 0.11, 0.0)).r;
		float b = texture(foam_n, ruv * 1.31 + vec2(0.37, -t * 0.13)).r;
		rip = (a * b - 0.16) * rain * 1.5;
	}
	vec2 xy = (n1.xy + n2.xy * 0.55 + n3.xy * 0.7) * strength + vec2(rip);
	vec3 nw = normalize(vec3(xy.x, 1.0, xy.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	// view-dependent body colour
	vec3 view_w = normalize(CAMERA_POSITION_WORLD - wpos);
	float fres = pow(1.0 - clamp(dot(view_w, vec3(0.0, 1.0, 0.0)), 0.0, 1.0), 3.0);
	vec3 col = mix(deep_color, shallow_color, clamp(0.45 + n1.x * 0.5 + n3.y * 0.35, 0.0, 1.0));
	col = mix(col, sky_tint * mix(0.55, 0.22, night), fres * 0.55);
	// murky monsoon tint
	col = mix(col, col * vec3(0.78, 0.74, 0.62), rain * 0.55);
	col += vec3(0.02, 0.03, 0.03) * smoothstep(0.55, 0.9, n2.x) * (1.0 - night * 0.7);

	ALBEDO = col;
	METALLIC = 0.0;
	SPECULAR = 0.78;
	ROUGHNESS = mix(0.035, 0.085, clamp(rain * 0.8 + length(xy) * 0.35, 0.0, 1.0));
	AO = 1.0;
}
