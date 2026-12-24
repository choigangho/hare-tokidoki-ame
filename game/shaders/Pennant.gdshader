shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/Breeze.gdshaderinc"

void vertex() {
	// 돛대 쪽 두 귀는 고정하고 주름은 깃끝을 향해 흘려보낸다.
	float u = UV.x;
	float gust = breeze(MODEL_MATRIX[3].xyz);
	float phase = 10.*u-6.3*wx_run.z+1.4*gust;
	float curl = sin(phase+UV.y*.78)+.34*sin(phase*1.9-UV.y);
	VERTEX.z += u*(.18*gust*across_cloth(MODEL_MATRIX)+.083*curl*(.4+gust));
	VERTEX.y += u*(.07*curl-.30+.26*min(gust,1.2))+(.5-UV.y)*(-.113*u);
	VERTEX.x -= u*(.085-.04*gust+.039*curl);
	NORMAL = normalize(vec3(-.66*u*cos(phase+UV.y*.78),.16*curl,1.));
}
void fragment(){
	vec2 p = (UV-vec2(.438,.485))*vec2(1.92,1.);
	float aa = max(.002,fwidth(p.x)+fwidth(p.y));
	float fish = length(p*vec2(.68,1.27));
	float tail = max(abs(p.x-.35)-.105,abs(p.y)-.81*(p.x-.21));
	float d = min(fish-.201,tail);
	d = max(d,.032-length(p-vec2(-.171,-.023)));
	vec3 cloth = mix(vec3(.036,.155,.223),vec3(.81,.121,.04),smoothstep(.111,.118,UV.x));
	float edge = min(min(UV.y,1.-UV.y),1.-UV.x);
	float dye = 1.-smoothstep(-aa,aa,min(d,edge-.027));
	ALBEDO = mix(cloth,vec3(.96,.81,.55),dye);
	ROUGHNESS = .95;
}
