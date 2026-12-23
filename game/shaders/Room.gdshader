shader_type spatial;
// 실내 재질. 빛은 tools/rooms 가 미리 재어 둔 그림 넷(낮빛·등·해·안전등)을 섞어 쓴다.
render_mode unshaded,fog_disabled,shadows_disabled;
#include "Room.gdshaderinc"
uniform int kind = 0;
uniform float gloss = .0;
uniform float blur = .3;
uniform sampler2D art : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D grain : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D map_day : filter_linear,repeat_disable;
uniform sampler2D map_tube : filter_linear,repeat_disable;
uniform sampler2D map_sun : filter_linear,repeat_disable;
uniform sampler2D map_safe : filter_linear,repeat_disable;
varying vec3 spot;
varying vec3 facing;
varying vec3 tint;

void vertex() {
	spot = VERTEX;
	facing = NORMAL;
	tint = COLOR.rgb*COLOR.rgb;
}

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p-i;
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

// 이음매. 멀어지면 저절로 옅어진다.
float seam(float x,float width) {
	float d = abs(fract(x+.5)-.5);
	float w = fwidth(x);
	return (1.-smoothstep(width,width+w*1.2,d))*clamp(width*3./max(w,1e-5),0.,1.);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 base = tint;
	vec2 uv = UV;
	float shine = gloss;
	float soft = blur;
	float near = clamp(1.-fwidth(uv.x+uv.y)*90.,0.,1.);
	if(kind==1 || kind==5 || kind==6) {
		// 나무. 마룻널은 폭 9cm, 길이는 널마다 다르다.
		vec2 q = uv;
		float tone = 1.;
		float gap = 0.;
		if(kind==5) {
			float row = floor(uv.y/.09);
			float shift = hash(vec2(row,3.))*1.82;
			float board = floor((uv.x+shift)/1.82);
			tone = .84+.30*hash(vec2(row,board));
			gap = max(seam(uv.y/.09,.012),seam((uv.x+shift)/1.82,.0008));
			q += vec2(hash(vec2(board,row))*7.,row*.31);
		}
		float g = texture(grain,q.yx*vec2(1.6,.55)).g;
		tone *= mix(1.,.62+g*1.55,.62);
		base *= tone*(1.-.55*gap);
		shine *= .55+.6*g;
		// 닳은 자리. 사람이 앉고 걷는 곳은 칠이 옅다.
		float use = kind==5 ? noise(spot.xz*.9)*.6+noise(spot.xz*3.1)*.4 : noise(uv*vec2(5.,9.));
		float worn = smoothstep(.45,.85,use)*(kind==6 ? .5 : kind==5 ? .30 : .06);
		base = mix(base,vec3(dot(base,vec3(.4)))*vec3(1.25,1.12,.92),worn);
		soft += worn*.25;
	} else if(kind==2) {
		// 비닐 바닥. 자잘한 얼룩무늬와 이어 붙인 자리
		float a = noise(uv*170.)-.5;
		base *= 1.+a*.30*near+(noise(uv*2.3)-.5)*.13;
		base *= 1.-.30*seam(uv.y/1.05+.2,.0022);
	} else if(kind==3) {
		// 벌레 먹은 무늬의 흡음 천장판 91×45cm
		vec2 cell = uv/vec2(.91,.455);
		float hole = smoothstep(.70,.80,noise(uv*vec2(95.,60.)))*near;
		base *= 1.-.30*hole;
		base *= .97+.05*hash(floor(cell));
		base *= 1.-.32*max(seam(cell.x,.0032),seam(cell.y,.0064));
		// 오래된 비 샌 자국 하나
		float leak = length((spot.xz-vec2(9.6,1.3))*vec2(1.,1.25))+.10*noise(spot.xz*5.);
		base = mix(base,base*vec3(.80,.70,.52),.55*smoothstep(.50,.42,leak)*(.35+.65*smoothstep(.30,.47,leak)));
	} else if(kind==4 || kind==7) {
		// 회벽과 페인트
		float a = noise(uv*3.)*.5+noise(uv*11.)*.3+noise(uv*140.)*.2*near;
		base *= .93+.14*a;
		if(kind==7) {
			float chip = smoothstep(.80,.83,noise(uv*13.)*.7+noise(uv*47.)*.3+.10*smoothstep(.22,.0,spot.y));
			base = mix(base,vec3(.42,.38,.31),chip*.7);
		}
		// 바닥 가까이 때가 탄다
		base *= 1.-.16*smoothstep(.45,.0,spot.y)*noise(uv*vec2(4.,2.));
	} else if(kind==8) {
		base = texture(art,uv).rgb;
	} else if(kind==9) {
		// 천
		base *= .90+.20*noise(uv*vec2(420.,90.))*near;
		base *= .96+.08*noise(uv*6.);
	} else if(kind==10) {
		// 코르크·흙알 무늬
		base *= .72+.55*noise(uv*230.)*near+.28*(1.-near);
	} else if(kind==11) {
		// 인조석 물받이
		float a = noise(uv*160.);
		float b = noise(uv*95.+7.);
		base *= 1.+near*(.30*step(.72,a)-.38*step(.74,b));
	} else if(kind==12) {
		vec2 cell = uv/.098;
		base *= .93+.13*hash(floor(cell));
		base = mix(base,vec3(.40,.39,.36),max(seam(cell.x,.02),seam(cell.y,.02))*.8);
	} else if(kind==13) {
		base *= .60+.75*noise(uv*21.)*(.6+.8*noise(uv*90.));
	} else if(kind==14) {
		// 지구본
		float land = noise(uv*vec2(9.,11.))*.65+noise(uv*31.)*.35;
		base = mix(base,mix(vec3(.55,.44,.22),vec3(.30,.40,.20),noise(uv*17.)),smoothstep(.52,.54,land));
	} else if(kind==15) {
		// 실험대 상판. 긁히고 약품이 스민 검은 칠
		float a = noise(uv*vec2(7.,5.));
		base *= .85+.5*a*noise(uv*40.);
		soft += .22*a;
	} else if(kind==16) {
		// 벽돌 21×6cm. 한 줄씩 반 장 어긋난다.
		float row = floor(uv.y/.07);
		vec2 cell = vec2(uv.x/.22+.5*mod(row,2.),uv.y/.07);
		float joint = max(seam(cell.x,.022),seam(cell.y,.07));
		base *= .72+.50*hash(floor(cell)+3.);
		base *= .88+.24*noise(uv*60.);
		base = mix(base,vec3(.30,.28,.25),joint*.8);
	}
	float day_side = 1.;
	vec4 lamp = lamps(spot);
	vec2 at = UV2;
	vec3 d = texture(map_day,at).rgb;
	vec3 t = texture(map_tube,at).rgb;
	vec3 s = texture(map_sun,at).rgb;
	float r = texture(map_safe,at).r;
	d *= d*1.6;
	t *= t*1.6;
	s *= s;
	r *= r;
	vec3 light = d*day+t*tube*lamp.x+s*sun+r*safe;
	vec3 color = base*light;
	if(shine>.001) {
		vec3 look = normalize(spot-eye);
		vec3 m = n;
		if(kind==5 || kind==2)
			m = normalize(n+vec3(noise(spot.xz*2.7)-.5,0.,noise(spot.zx*2.7+4.)-.5)*.009);
		vec3 ray = reflect(look,m);
		float edge = pow(1.-clamp(-dot(look,m),0.,1.),5.);
		// 어두운 틈에서는 비침도 죽는다.
		float open = smoothstep(.0,.05,dot(d+t+s,vec3(.33))+r);
		color += mirror(spot,ray,soft)*(.045+.75*edge)*shine*open;
	}
	ALBEDO = color*gain;
}
