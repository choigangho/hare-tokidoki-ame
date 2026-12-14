shader_type spatial;

uniform sampler2D surface_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D contact_tex : filter_linear_mipmap, repeat_disable;
uniform vec4 contact_map;
uniform bool soil;
varying vec2 ground_pos;
varying vec2 map_uv;
varying float upward;

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	ground_pos = p.xz;
	map_uv = (vec2(p.x,-p.z)-contact_map.xy)*contact_map.zw;
	upward = smoothstep(0.3,0.85,(mat3(MODEL_MATRIX)*NORMAL).y);
}

void fragment() {
	vec2 contact = texture(contact_tex,map_uv).rg;
	float occlusion = contact.r*upward;
	vec3 base = texture(surface_tex,UV).rgb*COLOR.rgb*1.35;
	if (soil) {
		vec3 rough = texture(surface_tex,ground_pos*0.59).rgb;
		float noise = dot(rough,vec3(0.33));
		float edge = smoothstep(0.34,0.96,contact.g+clamp(noise-0.23,-0.16,0.23)*1.8);
		vec3 dirt = vec3(0.34,0.237,0.139)*(rough+0.22);
		base = mix(base,dirt,edge*upward*0.88);
	}
	ALBEDO = base*(1.0-occlusion*vec3(0.96,0.94,0.88));
	ROUGHNESS = 0.87;
}
