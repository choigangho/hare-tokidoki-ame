shader_type spatial;
render_mode cull_disabled;
// 새 게임 인물. 모난 면에 작은 그림(cast.py 의 PNG)을 처음 자세의 앞뒤에서 비춘다.
// kind: 0 살, 1 그린 옷, 2 신, 3 한 가지 빛깔(머리카락, 넥타이, 가방), 4 얼굴
uniform int kind = 0;
uniform sampler2D sheet : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec3 tone : source_color = vec3(.62,.44,.34);
uniform float rough = .8;
uniform float wet = .0;
// 흙이 묻은 정도
uniform float mud = .0;
// 얼굴 그림 고르기
uniform float talk = .0;
uniform float blink = .0;
// 죽은 살빛 0~1. 얼굴 그림도 바뀐다
uniform float pale = .0;
// 젖은 진흙 속에서 희게 굳은 몸 0~1. 옷까지 같은 빛이 된다
uniform float chalk = .0;
// 피. 자리(처음 자세)와 퍼진 넓이(m) 여섯 군데. fresh 0 은 마른 피, 1 은 방금
uniform vec4 blood[6];
uniform float fresh = 1.;
// 1인칭 몸으로 쓸 때 눈에 바짝 붙은 데를 잘라 낸다. player/body/Suit.gdshader 와 같은 일
uniform float veil = .0;
// 가슴과 배는 팔보다 넓게 잘라 낸다. 내려다볼 때 제 몸통이 화면을 막지 않는다. 손과 팔뚝은 거의 자르지 않는다.
uniform float core = .0;
varying vec3 at;
varying float ahead;

float hash(vec3 p) {
	p = fract(p*vec3(.1031,.1030,.0973));
	p += dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}

float value(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}

void vertex() {
	at = vec3(UV,UV2.x);
	ahead = UV2.y;
}

void fragment() {
	if (!IN_SHADOW_PASS && length(VERTEX)<(abs(at.x)>.48 ? veil*.4 : ((abs(at.x)<.206 || (abs(at.x)<.32 && at.y<1.2)) && at.y>(core>.6 ? .83 : .86) ? max(veil,core) : veil))) discard;
	// 모난 면 그대로 빛을 받는다.
	vec3 flat_ = normalize(cross(dFdy(VERTEX),dFdx(VERTEX)));
	NORMAL = dot(flat_,VERTEX)>0. ? -flat_ : flat_;
	if (veil>0. && !FRONT_FACING) NORMAL = normalize(-VERTEX);
	vec3 c = tone;
	float r = rough;
	SPECULAR = .3;
	if (kind==1 || kind==2) {
		vec2 dot_ = vec2((at.x+.96)/.006+(ahead<0. ? 320. : 0.),(1.86-at.y)/.006);
		vec2 flat_at = at.xy/.006/vec2(1024.,-312.);
		c = textureGrad(sheet,dot_/vec2(1024.,312.),dFdx(flat_at),dFdy(flat_at)).rgb;
	} else if (kind==4) {
		vec2 dot_ = vec2(64.+at.x*500.,64.-(at.y-1.678)*500.);
		float front = step(.012,at.z-.020)*step(.02,ahead)*step(abs(dot_.x-64.),60.)*step(abs(dot_.y-64.),60.);
		vec2 near_at = at.xy*500./vec2(1024.,-312.);
		if (front>.5) c = textureGrad(sheet,(dot_+vec2(640.+128.*(pale>.5 ? 2. : talk),128.*blink))/vec2(1024.,312.),dFdx(near_at),dFdy(near_at)).rgb;
		else c *= at.y<1.60 ? .86 : (abs(at.x)>.078 ? .92 : .95);
	} else {
		c *= .88+.24*value(at*vec3(180.,60.,180.));
	}
	// 1인칭으로 내려다보면 지워진 앞섶으로 옷의 안쪽 면이 보인다. 옷 속이니 어둡다.
	if (veil>0. && !FRONT_FACING && abs(at.x)<.24) c = vec3(.052,.056,.054)*(.7+.6*value(vec3(at.x*30.,at.y*8.,at.z*30.)));
	if (kind==0 || kind==4) c = mix(c,mix(vec3(dot(c,vec3(.3,.5,.2))),vec3(.38,.40,.36),.35),pale*.6);
	// 피는 네모 점으로 번지고 아래로 흘러내린다.
	vec3 s = floor(at/.006)*.006;
	float wound = 0.;
	for (int k=0;k<6;k++) {
		if (blood[k].w<=0.) continue;
		vec3 q = s-blood[k].xyz;
		q.y *= q.y<0. ? .55+.35*value(vec3(s.x*90.,1.,s.z*90.)) : 1.;
		float ragged = value(s*70.)*.45+value(s*160.)*.35;
		wound = max(wound,step(length(q)/blood[k].w+ragged,1.02)*(.75+.25*step(length(q)/blood[k].w+ragged,.72)));
	}
	if (wound>0.) {
		c = mix(c,mix(vec3(.055,.012,.008),vec3(.17,.006,.006),fresh)*(1.45-.7*wound),wound>.9 ? .97 : .82);
		r = mix(r,mix(.8,.22,fresh),wound);
	}
	if (mud>0. && kind<4) {
		// 무릎, 정강이, 팔꿈치 아래와 손에 많이, 나머지는 얼룩으로
		vec3 q = floor(at/.012)*.012;
		float low = smoothstep(1.02,.30,q.y)*.34+.22*exp(-pow((q.y-.50)/.09,2.))*smoothstep(-.02,.06,q.z);
		float arm = smoothstep(.40,.74,abs(q.x))*.36;
		float cake = value(q*13.)*.6+value(q*47.)*.4;
		c = mix(c,mix(vec3(.040,.025,.014),vec3(.115,.078,.048),value(q*60.)),mud*step(.68,cake+low+arm));
	}
	if (chalk>0.) c = mix(c,vec3(.50,.47,.39)*(.62+.38*value(at*22.))*(.75+.5*dot(c,vec3(.4))),chalk*.88);
	ALBEDO = mix(c,c*.6,wet);
	ROUGHNESS = clamp(mix(r,r*.45,wet),.05,1.);
}
