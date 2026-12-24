shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/Breeze.gdshaderinc"
// 네 폭 전체에 걸쳐 놓은 달과 흰 실로 누빈 물결. 윗단은 막대에 고정한다.
uniform float panel;
uniform float breadth;
varying vec2 cloth;
void vertex() {
	cloth = vec2((UV.x+panel)*breadth,1.-UV.y);
	float hem = UV.y * UV.y;
	float fold = sin(UV.x*12.566+panel*1.47);
	VERTEX.z += .019*fold + hem*(.02+.14*breeze(MODEL_MATRIX[3].xyz)*across_cloth(MODEL_MATRIX)+(.3+breeze(MODEL_MATRIX[3].xyz))*(.030*sin(wx_run.z*1.55-cloth.x*3.)+.021*sin(wx_run.z*2.34+panel*2.)));
	VERTEX.y += .012*hem*fold;
	NORMAL = normalize(vec3(-.45*cos(UV.x*12.566+panel*1.47),0.,1.));
}
float wave(vec2 p) {
	vec2 u = vec2(fract(p.x)-.5,fract(p.y));
	float r = length(u);
	float stitch = abs(fract(r*5.)-.5);
	float thread = 1.-smoothstep(.075,.14+fwidth(r)*3.,stitch);
	return thread*step(.2,fract(atan(u.y,u.x)*19.))*step(r,.5);
}
void fragment() {
	vec2 p = cloth*vec2(1.,.61);
	float faded = .5+.25*sin(12.*p.x+6.*p.y)+.21*sin(41.*p.y+4.*p.x);
	vec3 dye = mix(vec3(.017,.046,.087),vec3(.033,.123,.19),faded);
	vec3 rice = vec3(.86,.767,.541);
	float moon = length(p-vec2(.62,.391));
	float aa = max(.001,fwidth(moon));
	dye = mix(dye,vec3(.86,.32,.115),1.-smoothstep(.116-aa,.116+aa,moon));
	vec2 q = p/.275;
	float stitch = max(wave(q),wave(q+vec2(.5,.5)));
	float swell = .197+.057*sin(6.*p.x)+.03*cos(11.*p.x);
	float line = 1.-smoothstep(swell,swell+.006,p.y);
	float hem = 1.-smoothstep(.002,.004+aa,abs(p.y-.029));
	float seam = hem*step(.22,fract(p.x*63.));
	float distant = smoothstep(.006,.025,aa);
	ALBEDO = mix(dye,rice,max(seam,mix(stitch,.16,distant)*line)*.85);
	ROUGHNESS = .94;
}
