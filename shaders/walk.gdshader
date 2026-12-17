shader_type spatial;
render_mode cull_disabled;
uniform sampler2D clothes : source_color, filter_linear_mipmap;
uniform vec3 origin;
uniform float height;
instance uniform float phase;
instance uniform float stride;
void vertex(){
	vec3 p=(VERTEX-origin)/height;
	float side = smoothstep(-0.044,0.044,p.x)*2.-1.;
	float swing = sin(phase)*side*stride;
	float leg = clamp((0.51-p.y)/0.47,0.,1.);
	float arm = smoothstep(0.095,0.15,abs(p.x))*smoothstep(0.38,0.48,p.y)*(1.-smoothstep(0.49,0.79,p.y));
	// Hip rotation, knee recovery, counter-swing and heel lift.
	VERTEX.z += height*(0.16*leg-0.094*arm)*swing;
	VERTEX.y += height*(leg*0.041*max(0.,cos(phase)*side)*stride+0.009*stride*cos(phase*2.));
	VERTEX.x += height*0.009*sin(phase)*p.y*stride;
}
void fragment(){
	ALBEDO=texture(clothes,UV).rgb;
	ROUGHNESS=0.79;
}
