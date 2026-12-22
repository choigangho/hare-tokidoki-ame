shader_type spatial;
render_mode cull_disabled, depth_draw_never;
#include "Goldfish.gdshaderinc"
varying vec3 point;
varying vec3 ray;
varying flat float who;
void vertex() {
	point = VERTEX;
	ray = COLOR.rga;
	who = float(INSTANCE_ID);
	VERTEX = swim(VERTEX,who,COLOR.a,COLOR.g);
}
void fragment() {
	vec3 tint = koi(point*vec3(.4,.4,1.),who);
	tint = mix(tint,vec3(1.,.80,.55),.10+.32*ray.y);
	// 갈수록 둘로 갈라지는 지느러미살
	float n = 18.*mix(1.,2.,step(.55,ray.y));
	float rib = abs(fract(ray.x*n)-.5)*2.;
	float bone = smoothstep(.62,.95,rib);
	ALBEDO = tint*(.72+.5*bone);
	EMISSION = tint*(.26+.22*bone);
	float torn = 1.-smoothstep(.94-.05*(1.-bone),1.,ray.y);
	ALPHA = mix(mix(.92,.42,smoothstep(0.,.9,ray.y)),.88,bone*.7)*torn;
	ROUGHNESS = .3;
}
