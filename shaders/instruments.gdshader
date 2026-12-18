shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D display : source_color, filter_linear, repeat_disable;
uniform float brightness = 1.0;

void vertex() {
	// The mirrored GLBs use a 2 x 4 atlas. Remap the existing quads in place
	// so there is no coplanar overlay fighting the original screen mesh.
	vec2 tile = floor(UV * vec2(2.0, 4.0));
	vec2 local = clamp((fract(UV * vec2(2.0, 4.0)) - vec2(0.004, 0.008)) / vec2(0.992, 0.984), 0.0, 1.0);
	bool center = tile.x + tile.y < 0.5;
	UV = vec2(center ? mix(0.626, 0.999, local.x) : mix(0.001, 0.624, local.x), local.y);
}

void fragment() {
	ALBEDO = texture(display, UV).rgb * brightness;
}
