shader_type spatial;
// 지장보살과 받침돌에만 돌결을 얹는다. 목에 두른 천과 꽃은 원래 색을 유지한다.
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 point;
varying vec3 weight;

void vertex() {
	point = VERTEX;
	vec3 n = abs(NORMAL);
	n *= n;
	weight = n/(n.x+n.y+n.z+.0001);
}

void fragment() {
	vec3 color = COLOR.rgb;
	float stone = COLOR.a;
	vec3 p = point*1.47;
	float speck = dot(weight,vec3(texture(grain,p.zy).r,texture(grain,p.xz).r,texture(grain,p.xy).r));
	float wear = texture(grain,p.xy*vec2(.93,.37)).g;
	float tone = clamp(1.12+1.37*(speck-.31)+.74*(wear-.31),.66,1.42);
	ALBEDO = color*mix(1.,tone,stone);
	ROUGHNESS = .92;
}
