shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Procedural crowd shader for the static CC0 Mint GLB citizens (sari / kurta / casual people).
// No skeleton in those single-mesh models, so the gait, idle sway and talking gestures are
// computed in the vertex stage in body-normalised space (feet y=0, head y=1, facing +Z).
uniform sampler2D clothes : source_color, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform float use_normal = 1.0;
uniform vec3 origin;
uniform float height;
instance uniform float phase = 0.0;    // walk: gait angle (rad); idle/talk: slow time (rad)
instance uniform float stride = 1.0;   // gait amplitude (0.55-1.0 for saris, 0.85-1.0 for trousers)
instance uniform float mode = 0.0;     // 0 walk, 1 idle / window-shop, 2 talking gesture
instance uniform vec4 recolor = vec4(0.0);  // x: hue centre, y: half width, z: hue shift, w: amount
instance uniform vec4 recolor2 = vec4(0.0); // optional second garment hue shift
instance uniform vec2 recolor_gate = vec2(0.14, 0.30); // saturation gate (low, high) protecting skin

varying vec3 base_srgb;
varying float v_mode;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

vec3 shift_hue(vec3 col, vec4 rc) {
	if (rc.w <= 0.001) {
		return col;
	}
	vec3 hsv = rgb2hsv(col);
	float d = abs(hsv.x - rc.x);
	d = min(d, 1.0 - d);
	// gate on saturation so skin tones and whites stay untouched
	float m = (1.0 - smoothstep(rc.y * 0.35, rc.y, d)) * smoothstep(recolor_gate.x, recolor_gate.y, hsv.y) * rc.w;
	hsv.x = fract(hsv.x + rc.z * m);
	return hsv2rgb(hsv);
}

void vertex() {
	vec3 p = (VERTEX - origin) / height; // y: 0 feet .. 1 head, +Z facing, +X person's left
	float side = smoothstep(-0.044, 0.044, p.x) * 2.0 - 1.0;
	float leg = clamp((0.52 - p.y) / 0.47, 0.0, 1.0);
	float arm = smoothstep(0.095, 0.15, abs(p.x)) * smoothstep(0.36, 0.46, p.y) * (1.0 - smoothstep(0.50, 0.79, p.y));
	v_mode = mode;
	if (mode < 0.5) {
		// ------------------------------------------------------------- walk
		float sw = sin(phase);
		float cz = cos(phase);
		float swing = sw * side * stride;
		float lift = max(0.0, cz * side); // 1 while this leg advances
		// hip swing (thigh rotation), legs opposite phase
		p.z += 0.165 * leg * swing;
		// knee flexion during swing: lower leg kicks back, foot clears the ground
		float bend = 0.72 * pow(lift, 1.35) * stride;
		float d = max(0.0, 0.29 - p.y);
		float low = smoothstep(0.31, 0.26, p.y);
		p.z -= d * sin(bend) * low;
		p.y += d * (1.0 - cos(bend)) * low;
		// whole-body bob (twice per stride) and lateral hip sway over the stance leg
		p.y += 0.012 * stride * cos(phase * 2.0 + 0.5);
		p.x += 0.014 * stride * sin(phase + 0.4) * (1.0 - 0.55 * smoothstep(0.50, 0.82, p.y));
		// torso counter-rotation against the hips
		float tw = -0.075 * sw * stride * smoothstep(0.48, 0.80, p.y);
		p.xz += vec2(-p.z, p.x) * tw;
		// arms: counter-swing, slight elbow bend forward, shoulders settle back
		p.z -= 0.092 * arm * swing;
		p.z += 0.030 * arm * smoothstep(0.62, 0.40, p.y) * (0.65 + 0.35 * stride);
		p.x += 0.008 * arm * abs(swing) * side;
	} else {
		// ------------------------------------------------------- idle / talk
		float t = phase;
		float sway = sin(t * 0.9);
		// weight shift: hips drift over one leg, shoulders lean back the other way
		p.x += 0.017 * sway * (1.0 - 0.62 * smoothstep(0.42, 0.86, p.y));
		// breathing & tiny knee relaxation
		p.y += 0.0030 * sin(t * 1.7 + 0.4) * smoothstep(0.45, 0.80, p.y);
		// head looks around (yaw about the neck) and nods slightly
		float hw = smoothstep(0.835, 0.885, p.y);
		float yaw = 0.52 * sin(t * 0.31) + 0.14 * sin(t * 0.77 + 1.0);
		float cy = cos(yaw);
		float sy = sin(yaw);
		vec2 h = p.xz - vec2(0.0, 0.015);
		vec2 hr = vec2(h.x * cy + h.y * sy, -h.x * sy + h.y * cy) + vec2(0.0, 0.015);
		p.xz = mix(p.xz, hr, hw);
		p.z += 0.02 * sin(t * 0.9 + 0.7) * arm;
		if (mode > 1.5) {
			// talking: right arm lifts from the shoulder and the forearm beats time, head nods along
			float g = 0.5 + 0.5 * sin(t * 0.62);
			float a1 = -0.26 * g;
			float a2 = -(0.55 + 0.42 * g + 0.18 * sin(t * 2.4));
			// upper arm about the shoulder
			float w1 = smoothstep(-0.10, -0.125, p.x) * smoothstep(0.85, 0.80, p.y) * smoothstep(0.60, 0.66, p.y);
			vec3 sp = vec3(-0.125, 0.805, -0.01);
			vec3 r1 = p - sp;
			float c1 = cos(a1);
			float s1 = sin(a1);
			p = mix(p, vec3(r1.x, r1.y * c1 - r1.z * s1, r1.y * s1 + r1.z * c1) + sp, w1);
			// forearm about the elbow
			float w2 = smoothstep(-0.10, -0.125, p.x) * smoothstep(0.645, 0.605, p.y) * smoothstep(0.30, 0.36, p.y);
			vec3 ep = vec3(-0.150, 0.618, -0.01);
			vec3 r2 = p - ep;
			float c2 = cos(a2);
			float s2 = sin(a2);
			p = mix(p, vec3(r2.x, r2.y * c2 - r2.z * s2, r2.y * s2 + r2.z * c2) + ep, w2);
			float hw2 = smoothstep(0.835, 0.885, p.y);
			p.z += 0.018 * sin(t * 1.35) * hw2;
			p.y += 0.006 * sin(t * 1.3 + 0.6) * smoothstep(0.75, 0.9, p.y);
		}
	}
	VERTEX = origin + p * height;
}

void fragment() {
	vec3 alb = texture(clothes, UV).rgb;
	alb = shift_hue(alb, recolor);
	alb = shift_hue(alb, recolor2);
	ALBEDO = alb;
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	if (use_normal > 0.5) {
		NORMAL_MAP = texture(normal_map, UV).rgb;
		NORMAL_MAP_DEPTH = 0.85;
	}
}
