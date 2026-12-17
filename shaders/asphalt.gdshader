shader_type spatial;
render_mode cull_disabled;
uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normals : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet;
void fragment(){
	vec2 uv = UV*vec2(1.35,1.35);
	vec3 tar = texture(asphalt,uv).rgb;
	float patch = texture(rough_map,uv*0.27).r;
	float grit = texture(rough_map,uv).r;
	float lane = abs(UV.x-0.5);
	float track = smoothstep(0.035,0.075,abs(abs(lane-0.22)-0.067));
	float line = 1.0-smoothstep(0.005,0.007+fwidth(lane),abs(lane-0.452));
	float center = (1.0-smoothstep(0.004,0.006+fwidth(lane),lane))*step(fract(UV.y*1.5),0.46);
	vec3 base = mix(tar,texture(asphalt,uv.yx*0.71).rgb,0.38);
	base = base*vec3(0.86,0.93,1.0)*(0.32+track*0.095+0.27*patch);
	float paint = clamp(0.75+(grit-0.65)*2.0,0.08,0.97);
	base = mix(base,vec3(0.68,0.65,0.55),line*paint);
	base = mix(base,vec3(0.91,0.58,0.09),center*paint);
	ALBEDO = base * (1.0-0.56*wet);
	SPECULAR = mix(0.22,0.57,wet);
	ROUGHNESS = mix(0.64+0.32*grit,0.035+0.18*patch,wet);
	NORMAL_MAP = texture(normals,uv).rgb;
	NORMAL_MAP_DEPTH = mix(0.11,0.055,wet);
}
