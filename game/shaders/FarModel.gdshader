shader_type spatial;
// 먼 구역을 통째로 대신하는 가벼운 모형(world/Far.gd). 색은 원래 모습을 찍은 그림에 이미 들어 있다.
render_mode cull_disabled;
// 밤에 켜는 불의 밝기(world/weather/Sky.gd)
global uniform float wx_lamp;
uniform sampler2D look : source_color, filter_linear_mipmap, repeat_disable;
// 밤에 스스로 빛나던 자리만 찍은 그림과, 찍을 때의 불 밝기
uniform sampler2D glow : source_color, filter_linear_mipmap, repeat_disable, hint_default_black;
uniform float glow_lamp = 1.;
// 점점이 나타나기 시작하는 거리와 다 나타나는 거리
uniform vec2 swap = vec2(60.,70.);
varying vec3 place;
varying vec3 facing;
varying flat vec3 walker;

void vertex() {
	walker = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing = NORMAL;
	// 자세한 모형과 겹쳐 있는 동안에는 눈 쪽으로 조금 당겨, 두 면이 번갈아 비치지 않게 한다. 화면에서 보이는 자리는 그대로다.
	vec3 way = walker-place;
	float far = length(way);
	VERTEX += way/max(far,1.)*.08*(1.-smoothstep(swap.y+28.,swap.y+34.,far));
}

void fragment() {
	// 자세한 모형은 이 모형이 다 나타난 뒤에야 사라지므로 이쪽만 점점이 바뀌면 된다.
	float shown = smoothstep(swap.x,swap.y,distance(place,walker));
	if (fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))))>=shown) discard;
	vec3 outward = normalize(facing);
	vec3 seen_side = cross(dFdx(VERTEX),dFdy(VERTEX));
	if (dot(seen_side,VIEW)<0.) seen_side = -seen_side;
	if (dot(mat3(VIEW_MATRIX)*outward,seen_side)<0.) outward = -outward;
	NORMAL = normalize(mat3(VIEW_MATRIX)*outward);
	ALBEDO = texture(look,UV).rgb;
	ROUGHNESS = .9;
	EMISSION = texture(glow,UV).rgb*min(wx_lamp/glow_lamp,1.);
}
