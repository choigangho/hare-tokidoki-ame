shader_type spatial;
// 뜨거운 잔에서 오르는 김. 세운 판 하나가 늘 눈을 본다.
render_mode unshaded,blend_mix,fog_disabled,shadows_disabled,cull_disabled,depth_draw_never;
uniform float seed = 0.;
uniform vec3 light = vec3(1.);

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p-i;
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],vec4(0.,1.,0.,0.),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}

void fragment() {
	vec2 q = vec2(UV.x,1.-UV.y);
	float t = TIME*.28;
	float bend = (noise(vec2(q.y*2.4-t*1.6,seed))-.5)*.55*q.y+(noise(vec2(q.y*6.-t*3.,seed+4.))-.5)*.22*q.y;
	float x = (q.x-.5-bend)/(.05+.20*q.y);
	float wisp = noise(vec2(x*1.7+seed,q.y*5.-t*5.))*.6+noise(vec2(x*4.,q.y*11.-t*9.)+seed)*.4;
	ALBEDO = light;
	ALPHA = exp(-x*x)*smoothstep(0.,.06,q.y)*pow(max(1.-q.y,0.),1.4)*smoothstep(.25,.75,wisp)*.34;
}
