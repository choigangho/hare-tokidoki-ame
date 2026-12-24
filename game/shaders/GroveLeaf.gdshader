shader_type spatial;
// 신사 뒤 숲의 잎. 잔가지 그림에 잎마다의 기울기와 얇기를 담아 역광에서 잎맥까지 비친다.
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/Breeze.gdshaderinc"
uniform sampler2D foliage : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D facing : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float bend = .05;
uniform float glow = 1.;
uniform float gloss = .5;
// 잎줄기 가까운 안쪽을 어둡게 해 겹친 잎이 한 덩어리로 뭉치지 않게 한다.
uniform float deep = 0.;
// 스캔한 고사리: 정점 색 대신 높이로 흔들림과 그늘을 정한다.
uniform float plain = 0.;
uniform vec3 tint : source_color = vec3(1.);
uniform float finish_wet = 0.;
varying vec3 crown;
varying float tone;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	if (plain>.5) { float far = length(VERTEX); COLOR = vec4(clamp(.30+far*1.2,0.,1.),far,fract(VERTEX.x*3.1+VERTEX.z*1.7),1.); }
	VERTEX += sway(VERTEX,MODEL_MATRIX,COLOR.g*bend,TIME+COLOR.b*.9);
	// 가지마다 따로 떠는 잔떨림
	VERTEX.y += sin(TIME*(3.1+COLOR.b*2.)+COLOR.b*40.)*COLOR.g*bend*.10;
	crown = normalize(mat3(MODELVIEW_MATRIX)*NORMAL);
	tone = fract(sin(dot(root.xz,vec2(12.9,78.2)))*43758.5)*.6+COLOR.b*.4;
}

void fragment() {
	vec4 texel = texture(foliage,UV);
	// 멀리서 잎이 야위지 않게 밉 단계만큼 문턱을 낮춘다.
	float lod = textureQueryLod(foliage,UV).x;
	if (texel.a<clamp(.5-.05*lod,mix(.30,.46,deep),.5)) discard;
	vec3 map = texture(facing,UV).xyz;
	vec2 tilt = map.xy*2.-1.;
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
	vec2 ux = dFdx(UV), uy = dFdy(UV);
	vec3 plane = normalize(cross(px,py));
	if (dot(plane,VIEW)<0.) plane = -plane;
	float turn = ux.x*uy.y-ux.y*uy.x;
	vec3 t = normalize((px*uy.y-py*ux.y)*sign(turn)+1e-6), b = normalize((py*ux.x-px*uy.x)*sign(turn)+1e-6);
	vec3 soft = dot(crown,plane)<-.2 ? -crown : crown;
	NORMAL = normalize(plane*.55+soft*.55+(t*tilt.x-b*tilt.y)*.9);
	vec3 c = texel.rgb*tint;
	c = mix(c,c*vec3(1.16,1.06,.72),tone*.55)*mix(.86,1.12,tone);
	float inner = mix(1.,smoothstep(.0,.75,COLOR.r)*mix(.35,1.,smoothstep(.35,.95,texel.a)),deep);
	c *= inner;
	ALBEDO = c*mix(1.,.72,finish_wet);
	ROUGHNESS = mix(1.-gloss,.24,finish_wet*.7);
	SPECULAR = mix(.24,.45,finish_wet);
	AO = COLOR.r; AO_LIGHT_AFFECT = .25;
	BACKLIGHT = c*vec3(1.25,1.45,.42)*mix(map.z,.85,plain)*glow*mix(.55,1.,COLOR.r);
}
