shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D facade : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gloss_data : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D offices : source_color, filter_linear_mipmap, repeat_enable;
uniform float night;
void fragment() {
	vec3 surface = texture(facade, UV).rgb;
	float rough = texture(gloss_data, UV).r;
	float pane = 1.0 - smoothstep(0.24, 0.59, rough);
	ALBEDO = surface * mix(vec3(1.06, 1.01, 0.94), vec3(0.57, 0.73, 0.86), pane);
	ROUGHNESS = clamp(rough, 0.15, 0.92);
	METALLIC = 0.32 * pane;
	SPECULAR = 0.38 + 0.16 * pane;
	EMISSION = texture(offices, UV).rgb * night * vec3(1.35, 1.01, 0.69);
}
