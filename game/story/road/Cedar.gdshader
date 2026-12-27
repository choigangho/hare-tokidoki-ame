shader_type spatial;
render_mode cull_disabled;
// 밤 숲의 삼나무. COLOR.r 이 1 이면 줄기, 아니면 잎 다발이다.
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
	if (COLOR.r>.5) {
		ALBEDO = vec3(.085,.060,.045)*(.6+.8*value(vec2(UV.x*40.,UV.y*1.5)));
	} else {
		vec2 p = vec2(UV.x,UV.y*2.-1.);
		float wide = .95*sin(clamp(p.x*1.05+.03,0.,1.)*3.14159)*(.75+.5*value(vec2(p.x*9.,COLOR.g*50.)));
		float comb = value(vec2(p.x*24.+abs(p.y)*9.,p.y*5.+COLOR.g*90.));
		if (abs(p.y)>wide*(.45+.9*comb)) discard;
		ALBEDO = vec3(.030,.046,.022)*(.6+.9*comb);
	}
	ROUGHNESS = .9;
	SPECULAR = .2;
}
