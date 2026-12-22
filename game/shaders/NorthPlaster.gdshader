shader_type spatial;

// 벽 전체에 이어지는 벗겨진 회칠과 창 아래로 흐르는 빗자국.
varying vec2 wall;
float speck(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.11369,.13787));
	q += dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float wash(vec2 p) {
	vec2 a = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(speck(a),speck(a+vec2(1,0)),f.x),
		mix(speck(a+vec2(0,1)),speck(a+vec2(1,1)),f.x),f.y);
}
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	vec3 n = MODEL_NORMAL_MATRIX * NORMAL;
	wall = vec2(abs(n.x)>abs(n.z) ? p.z : p.x,p.y);
}
void fragment() {
	vec2 p = wall * vec2(1.1,.49);
	float dust = wash(p*54.);
	float edge = wash(p)*.52 + wash(p*3.1)*.23 + wash(p*8.7)*.15 + dust*.1;
	float rain = wash(p*vec2(10.,.45));
	float peel = smoothstep(.53,.57,edge*.92+.08*rain);
	vec3 render = mix(vec3(.276,.243,.214),vec3(.438,.391,.35),edge);
	ALBEDO = mix(render,vec3(.205,.199,.186),peel)*(.64+.32*dust+.32*rain);
	ROUGHNESS = .94;
}
