shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Skinned crowd shader for the packed Vinish.Dev citizens (CC BY 4.0).
// The atlas holds sRGB-encoded texels; fixed surfaces multiply by vertex colour (albedo factor),
// tintable garment surfaces hold neutral weave detail and multiply by a per-instance tint.
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
instance uniform vec4 tint_top = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform vec4 tint_bottom = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform vec4 tint_a = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform vec4 tint_b = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform vec4 tint_hair = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform float wetness = 0.0;

void fragment() {
	vec3 tex = texture(atlas, UV).rgb;
	float g = floor(COLOR.a * 6.0 + 0.02);
	vec3 tint;
	if (g < 0.5) {
		tint = COLOR.rgb;
	} else if (g < 1.5) {
		tint = tint_top.rgb;
	} else if (g < 2.5) {
		tint = tint_bottom.rgb;
	} else if (g < 3.5) {
		tint = tint_a.rgb;
	} else if (g < 4.5) {
		tint = tint_b.rgb;
	} else {
		tint = tint_hair.rgb;
	}
	vec3 alb = clamp(tex * tint, 0.0, 1.0);
	ALBEDO = pow(alb, vec3(2.2));
	ROUGHNESS = mix(0.86, 0.32, wetness);
	SPECULAR = 0.32;
}
