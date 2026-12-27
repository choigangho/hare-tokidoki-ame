shader_type canvas_item;
// 낮은 해상도의 한 점마다 색을 줄이고 점무늬(Bayer)로 섞는다. 글자에는 걸리지 않는다.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 dots = vec2(576.,324.);
uniform float steps = 26.;
uniform float grain = 1.;
float bayer2(vec2 a) { a = floor(a); return fract(a.x*.5+a.y*a.y*.75); }
float bayer4(vec2 a) { return bayer2(a*.5)*.25+bayer2(a); }
void fragment() {
	vec2 cell = floor(SCREEN_UV*dots);
	vec3 c = textureLod(screen,(cell+.5)/dots,0.).rgb;
	// 어두운 데의 단계를 촘촘하게 해서 밤 장면이 뭉개지지 않게 한다.
	c = pow(max(c,0.),vec3(.46))*.975+.025;
	c = floor(c*steps+mix(.5,bayer4(cell),grain))/steps;
	COLOR = vec4(c*c,1.);
}
