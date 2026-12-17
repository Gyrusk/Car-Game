shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Soft rain streak / splash billboard.

uniform vec4 tint : source_color = vec4(0.78, 0.84, 0.95, 0.42);
uniform float streak = 1.0; // 1 = vertical streak, 0 = round splash ring

void fragment() {
	vec2 uv = UV - 0.5;
	float alpha = 0.0;
	if (streak > 0.5) {
		// UV.y: 0 top .. 1 bottom of the drop quad
		alpha = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.72, UV.y);
		alpha *= 1.0 - smoothstep(0.12, 0.5, abs(uv.x));
	} else {
		float r = length(uv) * 2.0;
		float ring = smoothstep(0.55, 0.78, r) * (1.0 - smoothstep(0.86, 1.0, r));
		float dotc = 1.0 - smoothstep(0.0, 0.32, r);
		alpha = clamp(ring * 0.9 + dotc * 0.6, 0.0, 1.0);
	}
	ALBEDO = tint.rgb;
	ALPHA = alpha * tint.a;
}
