shader_type canvas_item;
// 감시 카메라 화면: 흑백, 가로줄, 지직거림. rush 는 빨리 돌리는 정도
uniform sampler2D screen: hint_screen_texture,filter_nearest;
uniform float rush=0.;
float dice(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
void fragment(){
	vec2 grid=vec2(320.,180.);
	vec2 at=floor(SCREEN_UV*grid)/grid;
	float line=floor(at.y*60.);
	at.x+=(dice(vec2(line,floor(TIME*20.)))-.5)*.04*rush;
	vec3 c=texture(screen,at).rgb;
	float g=dot(c,vec3(.3,.59,.11));
	g=pow(g,.8)*1.1+(dice(at+fract(TIME))-.5)*.12;
	g*=.86+.14*step(.5,fract(SCREEN_UV.y*90.));
	COLOR=vec4(g*.88,g,g*.92,1.);
}
