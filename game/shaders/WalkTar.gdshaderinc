// 큰길 선로 쪽의 묵은 아스팔트(N193·N186·N230·N226). 보도(WalkTar.gdshader)와 건널목 오르막(CrossingRamp.gdshader)이 함께 쓴다.
// 재질은 world/roads/WalkTar.gd 가 만든다.
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab_dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scanned = 0.;
uniform vec3 tar = vec3(.031,.0330,.0355);
varying vec3 tar_spot;

struct Tar {
	vec3 col;
	vec2 push;
	float rough;
	float broad;
	float mid;
	float grit;
};
float tar_hash(vec2 p) {
	p = fract(p*vec2(.1031,.1030));
	p += dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x*7.13);
}
float tar_drift(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	i += 700.;
	return mix(mix(tar_hash(i),tar_hash(i+vec2(1.,0.)),f.x),mix(tar_hash(i+vec2(0.,1.)),tar_hash(i+1.),f.x),f.y);
}
// q 는 땅의 자리(m), px 는 화면 한 점의 크기(m)
Tar tar_at(vec2 q,float px) {
	Tar t;
	t.broad = tar_drift(q*.55)*.6+tar_drift(q.yx*1.7+4.)*.4;
	t.mid = tar_drift(q*5.1)*.6+tar_drift(q.yx*13.)*.4;
	// 두 크기로 겹쳐 같은 무늬가 되풀이되지 않게 한다. 그림의 평균으로 나눠 어떤 스캔이든 .5 둘레로 맞춘다.
	vec2 turned = vec2(dot(q,vec2(.8,.6)),dot(q,vec2(-.6,.8)));
	t.grit = clamp(.5+(texture(grain,q*.93).r/max(textureLod(grain,q*.93,8.).r,.01)-1.)*1.3,0.,1.);
	float stone = texture(skin,q*.5).g+texture(skin,turned*.83).g;
	float level = textureLod(skin,q*.5,8.).g+textureLod(skin,turned*.83,8.).g;
	float chip = mix(t.grit,clamp(.5+(stone/max(level,.01)-1.)*2.2+(t.grit-.5)*.7,0.,1.),scanned);
	// 밟히는 자리는 골재가 닳아 희끗하고 매끈하다.
	float worn = smoothstep(.40,.66,t.broad*.7+t.mid*.3);
	t.col = tar*mix(.42,1.68,chip)*mix(.90,1.14,worn);
	t.push = (texture(dents,q*.5).xy+texture(dents,turned*.83).xy-1.)*scanned*vec2(.75,-.75)+vec2(t.grit-.5,chip-.5)*.10;
	t.rough = .84-.16*worn*chip+.06*(1.-chip);
	// 땜질하지 않은 가는 금
	float line = abs(tar_drift(q*1.1+.35*vec2(t.mid,t.grit))-.5);
	t.col *= 1.-.5*(1.-smoothstep(.003,.007+px*.6,line))*step(.62,tar_drift(q*.31+20.))*(1.-smoothstep(.01,.04,px));
	return t;
}
// 위를 보는 면을 땅의 방향으로 push 만큼 기울인다. 멀어지면 자글거리지 않게 줄인다.
vec3 tar_tilt(vec3 face,vec2 push,float px) {
	vec3 up = face*sign(face.y+1e-5);
	return normalize(up+vec3(push.x,0.,push.y)*mix(.25,1.,1.-smoothstep(.006,.05,px)));
}
