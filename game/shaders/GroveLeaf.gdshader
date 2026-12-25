shader_type spatial;
// 신사 뒤 숲의 잎. 잔가지 그림에 잎마다의 기울기를, 따로 뗀 작은 그림에 얇기를 담아 역광에서 잎맥까지 비친다.
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/Breeze.gdshaderinc"
#include "res://shaders/GroveFade.gdshaderinc"
uniform sampler2D foliage : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D facing : filter_linear_mipmap_anisotropic, repeat_disable;
// 잎의 얇기. 잎맥과 줄기는 두껍다.
uniform sampler2D thin : hint_default_black, filter_linear_mipmap, repeat_disable;
// 얇기 그림에서 잎이 없는 빈 칸의 값
uniform float thin_blank = 0.;
uniform float bend = .05;
uniform float glow = 1.;
uniform float gloss = .5;
// 잎줄기 가까운 안쪽을 어둡게 해 겹친 잎이 한 덩어리로 뭉치지 않게 한다.
uniform float deep = 0.;
uniform vec3 tint : source_color = vec3(1.);
uniform float finish_wet = 0.;
varying vec3 crown;
varying float tone;
varying flat float left_for_card;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	VERTEX += sway(VERTEX,MODEL_MATRIX,COLOR.g*bend);
	// 가지마다 따로 떠는 잔떨림
	VERTEX.y += sin(TIME*(3.1+COLOR.b*2.)+COLOR.b*40.)*COLOR.g*bend*.10;
	crown = normalize(mat3(MODELVIEW_MATRIX)*NORMAL);
	tone = fract(sin(dot(root.xz,vec2(12.9,78.2)))*43758.5)*.6+COLOR.b*.4;
	left_for_card = faded(MODEL_MATRIX,MAIN_CAM_INV_VIEW_MATRIX);
	if (left_for_card>=1.) VERTEX = middle;
}

void fragment() {
	if (left_for_card>0. && fade_grain(FRAGCOORD.xy)<left_for_card) discard;
	vec4 texel = texture(foliage,UV);
	// 멀리서 잎이 야위지 않게 밉 단계만큼 문턱을 낮춘다.
	vec2 sheet = vec2(textureSize(foliage,0)), across = dFdx(UV)*sheet, down = dFdy(UV)*sheet;
	float lod = max(0.,.5*log2(max(max(dot(across,across),dot(down,down)),1e-8)));
	if (texel.a<clamp(.5-.05*lod,mix(.30,.49,deep),.5)) discard;
	vec2 tilt = texture(facing,UV).xy*2.-1.;
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
	vec2 ux = dFdx(UV), uy = dFdy(UV);
	// 옆으로 선 잎은 면의 방향을 잴 수 없다. 길이 0 을 고르게 하면 값이 깨져 하얗게 번진다.
	vec3 cut = cross(px,py);
	vec3 plane = dot(cut,cut)>1e-24 ? normalize(cut) : VIEW;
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
	// 멀어지면 빈 칸이 섞여 얇기가 낮아진다. 잎이 덮은 만큼으로 되돌려 멀리서도 비치게 한다.
	float clear = clamp((texture(thin,UV).r-thin_blank*(1.-texel.a))/max(texel.a,.2),0.,1.);
	BACKLIGHT = c*vec3(1.5,1.35,.55)*clear*glow*mix(.55,1.,COLOR.r);
}
