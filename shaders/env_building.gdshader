shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// World-triplanar PBR surface for buildings, concrete, pavers, roofs, props.
// Vertex COLOR tints albedo; no UVs or tangents required.

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tex_scale = 0.32;
uniform float normal_depth = 0.65;
uniform float ao_strength = 0.75;
uniform float rough_mul = 1.0;
uniform float rough_add = 0.0;
uniform float metallic = 0.0;
uniform float wet = 0.0;
uniform float brightness = 1.0;
uniform float sat = 1.0;
uniform vec3 tint = vec3(1.0);
uniform float grime = 1.0;
uniform float noise_scale = 0.21;
uniform float wet_dark = 0.72;

varying vec3 wpos;
varying vec3 wnrm;
varying vec4 vcol;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vcol = COLOR;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
			mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec3 an = abs(wnrm);
	an = pow(an, vec3(4.0));
	an /= (an.x + an.y + an.z + 0.0001);
	vec3 p = wpos * tex_scale;
	vec2 ux = p.zy;
	vec2 uy = p.xz;
	vec2 uz = p.xy;
	vec3 diff = texture(tex_albedo, ux).rgb * an.x + texture(tex_albedo, uy).rgb * an.y + texture(tex_albedo, uz).rgb * an.z;
	vec3 arm = texture(tex_arm, ux).rgb * an.x + texture(tex_arm, uy).rgb * an.y + texture(tex_arm, uz).rgb * an.z;
	vec3 nx = texture(tex_normal, ux).xyz * 2.0 - 1.0;
	vec3 ny = texture(tex_normal, uy).xyz * 2.0 - 1.0;
	vec3 nz = texture(tex_normal, uz).xyz * 2.0 - 1.0;
	// swizzle tangent space normal maps into world space for each projection
	vec3 tx = vec3(0.0, nx.y, nx.x);
	vec3 ty = vec3(ny.x, 0.0, ny.y);
	vec3 tz = vec3(nz.x, nz.y, 0.0);
	vec3 nw = normalize(wnrm + (tx * an.x + ty * an.y + tz * an.z) * normal_depth);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	// desaturate then tint, keeps plaster textures neutral enough for strong Indian colours
	float lum = dot(diff, vec3(0.299, 0.587, 0.114));
	vec3 base = mix(vec3(lum), diff, sat) * 1.42;
	base *= tint * vcol.rgb * brightness;
	// large scale weathering / stain variation
	float big = vnoise(wpos.xz * noise_scale + wpos.y * 0.07);
	float streak = vnoise(vec2(wpos.x + wpos.z, wpos.y * 0.35) * 0.6);
	base *= mix(1.0, 0.80 + 0.32 * big, grime);
	base *= mix(1.0, 0.88 + 0.22 * streak, grime * 0.6);

	float ao = mix(1.0, arm.r, ao_strength);
	float rough = clamp(arm.g * rough_mul + rough_add, 0.04, 1.0);
	float metal = metallic;

	float w = clamp(wet, 0.0, 1.0);
	// puddles / wet sheen collect more on horizontal tops and in low roughness areas
	float wetness = w * mix(0.82, 1.0, clamp(wnrm.y, 0.0, 1.0));
	base *= mix(1.0, wet_dark, wetness);
	rough = mix(rough, clamp(rough * 0.28, 0.03, 0.35), wetness);

	ALBEDO = base;
	AO = ao;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = mix(0.42, 0.62, wetness);
}
