shader_type spatial;
// 먼 나무 한 그루를 그림 한 장으로 세운다. 열두 방위와 네 높이에서 찍은 것(tests/Cards.gd) 가운데 보는 쪽에 가까운 것을 고르고,
// 그림에 담긴 깊이만큼 자리를 되짚어 옆으로 걸을 때 가지가 앞뒤로 움직인다. 그림자 지도에서는 해가 보는 쪽 그림이 된다.
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/Breeze.gdshaderinc"
#include "res://shaders/GroveFade.gdshaderinc"
// 색과 윤곽
uniform sampler2D look : source_color, filter_linear_mipmap, repeat_disable;
// 면의 방향(가로, 세로), 앞뒤 깊이, 그늘(.55 보다 크면 잎)
uniform sampler2D form : filter_linear_mipmap, repeat_disable;
// 칸의 반 폭, 반 높이, 가장 먼 끝까지의 거리(m)
uniform vec3 half_size = vec3(1.);
// 방위의 수, 높이의 수, 맨 아래 높이, 한 칸(라디안)
uniform vec4 sheet = vec4(12.,4.,-.349,.436);
uniform float glow = 1.;
uniform float gloss = .3;
uniform float bend = .035;
uniform float finish_wet = 0.;
varying vec3 spot;
varying flat vec3 eye;
varying flat vec3 toward;
varying flat float level;
varying flat float shown;
varying flat float tone;
varying flat vec3 ax;
varying flat vec3 ay;
varying flat vec3 az;
varying flat vec3 origin;

void vertex() {
	mat4 to_view = VIEW_MATRIX*MODEL_MATRIX;
	ax = to_view[0].xyz; ay = to_view[1].xyz; az = to_view[2].xyz; origin = to_view[3].xyz;
	float size2 = dot(ax,ax);
	// 이 나무의 자리에서 본 눈. 해 그림자를 그릴 때는 모두 한쪽에서 본다.
	level = step(.5,PROJECTION_MATRIX[3][3]);
	eye = vec3(dot(ax,-origin),dot(ay,-origin),dot(az,-origin))/size2;
	vec3 straight = vec3(ax.z,ay.z,az.z);
	vec3 gap = eye-middle;
	toward = normalize(level>.5 ? straight : gap);
	vec3 right = normalize(cross(vec3(0.,1.,0.),toward)+vec3(1e-5,0.,0.));
	vec3 up = cross(toward,right);
	// 가운데보다 앞으로 나온 가지는 더 크게 보이므로 판을 그만큼 키운다.
	float far = length(gap);
	float grown = level>.5 ? 1. : far/max(far-half_size.x,far*.35);
	vec2 corner = UV*2.-1.;
	// 그림자는 모형이 서 있는 가까운 나무까지 그림이 맡는다.
	shown = max(faded(MODEL_MATRIX,MAIN_CAM_INV_VIEW_MATRIX),level);
	spot = middle+(right*corner.x*half_size.x-up*corner.y*half_size.y)*grown;
	VERTEX = spot+sway(spot,MODEL_MATRIX,bend*smoothstep(.2,1.4,spot.y/middle.y));
	if (shown<=0.) VERTEX = middle;
	NORMAL = toward;
	tone = fract(sin(dot(MODEL_MATRIX[3].xz,vec2(12.9,78.2)))*43758.5);
}

void fragment() {
	float grain = fade_grain(FRAGCOORD.xy);
	if (grain>=shown) discard;
	// 두 방위 사이에서는 짧은 구간만 점점이 섞고 나머지는 한 장만 써 또렷하게 둔다.
	float other = fade_grain(FRAGCOORD.yx+vec2(31.,87.));
	float way = atan(toward.z,toward.x)/TAU*sheet.x;
	way = floor(way)+step(other,smoothstep(.43,.57,fract(way)));
	float row = clamp((asin(clamp(toward.y,-1.,1.))-sheet.z)/sheet.w,0.,sheet.y-1.);
	row = floor(row)+step(fract(other+.5),smoothstep(.43,.57,fract(row)));
	float turn = way*TAU/sheet.x, tip = sheet.z+sheet.w*row;
	vec3 front = vec3(cos(tip)*cos(turn),sin(tip),cos(tip)*sin(turn));
	vec3 right = normalize(cross(vec3(0.,1.,0.),front)), up = cross(front,right);
	vec3 ray = level>.5 ? -toward : normalize(spot-eye);
	vec3 from = spot-middle;
	float slant = min(dot(ray,front),-.2), ahead = dot(from,front);
	vec2 count = vec2(textureSize(look,0));
	float each = max(length(dFdx(spot)),length(dFdy(spot)));
	float lod = clamp(log2(max(each*count.x/(sheet.x*2.*half_size.x),1e-4))-.5,0.,4.);
	vec2 corner = vec2(mod(way,sheet.x),row);
	vec3 p; vec2 at; float deep = 0.;
	for (int i = 0; i<3; i++) {
		p = from+ray*((deep-ahead)/slant);
		at = vec2(dot(p,right)/half_size.x,-dot(p,up)/half_size.y)*.5+.5;
		// 뭉갠 깊이로 가지 덩이째 옮긴다. 잎 하나하나의 깊이를 쓰면 앞뒤가 바뀌는 가장자리에서 그림이 찢긴다.
		if (i<2) deep = (textureLod(form,(corner+clamp(at,.04,.96))/sheet.xy,max(lod,4.5)).z*2.-1.)*half_size.z;
	}
	if (any(lessThan(at,vec2(0.))) || any(greaterThan(at,vec2(1.)))) discard;
	vec2 uv = (corner+at)/sheet.xy;
	vec4 texel = textureLod(look,uv,lod);
	// 멀리서 잎이 야위지 않게 밉 단계만큼 문턱을 낮춘다.
	if (texel.a<.5-.06*lod) discard;
	vec4 shape = textureLod(form,uv,max(lod-1.,0.));
	p = from+ray*(((shape.z*2.-1.)*half_size.z-ahead)/slant)+middle;
	vec3 seen = origin+ax*p.x+ay*p.y+az*p.z;
	vec4 clip = PROJECTION_MATRIX*vec4(seen,1.);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	DEPTH = clip.z/clip.w*.5+.5;
#else
	DEPTH = clip.z/clip.w;
#endif
	LIGHT_VERTEX = seen;
	// 줄이며 고르게 뭉개진 잎의 기울기를 되살린다. 그대로 두면 잎 덩이가 매끈한 공처럼 빛난다.
	vec2 lean = (shape.xy*2.-1.)*1.45;
	lean /= max(1.,length(lean)*1.03);
	vec3 n = right*lean.x+up*lean.y+front*sqrt(max(1.-dot(lean,lean),.04));
	NORMAL = normalize(ax*n.x+ay*n.y+az*n.z);
	float leaf = step(.55,shape.w);
	float dim = leaf>.5 ? clamp(shape.w*2.5-1.5,.4,1.) : clamp(shape.w*2.5,.3,1.);
	vec3 c = texel.rgb;
	// 나무마다 다른 잎빛. 찍을 때는 0 이었다(GroveLeaf.gdshader 의 tone)
	float own = tone*.6;
	c = mix(c,c*mix(vec3(1.),vec3(1.16,1.06,.72),own*.55)*(1.+own*.285),leaf);
	// 멀어지면 잎 사이의 잔그늘이 한 점보다 작아져 사라진다. 그만큼 눌러 모형과 밝기를 맞춘다.
	c *= mix(1.,mix(1.12,.72,smoothstep(20.,34.,length(seen))),leaf);
	ALBEDO = c*mix(1.,mix(.55,.72,leaf),finish_wet);
	ROUGHNESS = mix(mix(.92,1.-gloss,leaf),mix(.38,.24,leaf),finish_wet*.7);
	SPECULAR = mix(.27,.45,finish_wet*leaf);
	AO = dim; AO_LIGHT_AFFECT = .45;
	BACKLIGHT = c*vec3(1.25,1.45,.42)*glow*leaf*mix(.55,1.,dim);
}
