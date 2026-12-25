shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled;
// 낙엽 더미 밑에 깔린 부서진 잎과 흙. COLOR.r 이 쌓인 정도이고, 적은 곳은 부스러기 몇 점만 남아 길바닥과 섞인다.
uniform vec3 fresh : source_color = vec3(.60,.48,.35);
uniform vec3 rotten : source_color = vec3(.20,.145,.10);
// 부스러기의 길이와 폭 비율. 침엽은 길쭉하게 준다.
uniform float slim = 1.8;
varying vec3 place;

vec3 roll(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q,q.yxz+33.33);
	return fract((q.xxy+q.yzz)*q.zyx);
}

// 저마다 다른 쪽을 보는 부스러기 한 겹. xyz 는 빛깔을 고를 값과 덮인 정도, 도드라진 정도
vec3 crumbs(vec2 at,float cell,float amount,float px) {
	vec2 g = at/cell;
	vec2 id = floor(g);
	vec3 best = vec3(0.);
	for (int y=-1;y<=1;y++) for (int x=-1;x<=1;x++) {
		vec2 c = id+vec2(float(x),float(y));
		vec3 r = roll(c+17.);
		vec3 s = roll(c+91.);
		if (s.x>amount) continue;
		vec2 d = g-c-r.xy;
		float a = r.z*6.283;
		d = vec2(cos(a)*d.x+sin(a)*d.y,cos(a)*d.y-sin(a)*d.x);
		// 양 끝이 뾰족한 잎 모양에서 한쪽이 비스듬히 부서져 나갔다.
		float half_long = .30+.42*s.y*s.y;
		float away = max(abs(d.y)*slim*1.5-(half_long*half_long-d.x*d.x)/half_long,d.x*.8+d.y*(s.z*3.-1.5)-half_long*(.1+.9*s.y));
		float on = 1.-smoothstep(-px/cell,px/cell+.03,away);
		if (on>best.y*.9 && on>.02) best = vec3(s.z,on,clamp(-away*3.,0.,1.));
	}
	return best;
}

float drift(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(roll(i).x,roll(i+vec2(1.,0.)).x,f.x),mix(roll(i+vec2(0.,1.)).x,roll(i+vec2(1.)).x,f.x),f.y);
}

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec2 at = place.xz;
	// 가장자리가 매끈한 선으로 끊기지 않게 잘게 흩는다.
	float heap = clamp(COLOR.r+(drift(at*11.)+drift(at*31.+5.)-1.)*.42*smoothstep(0.,.25,COLOR.r),0.,1.);
	float px = max(.0004,length(fwidth(at)));
	float far = smoothstep(.006,.03,px);
	vec3 small = crumbs(at,.016,clamp(heap*1.25,0.,1.),px);
	vec3 large = crumbs(at+3.7,.041,clamp(heap*1.05-.08,0.,1.),px);
	// 바닥에 눌어붙은 삭은 층
	float mat = smoothstep(.45,1.05,heap)*(.55+.6*drift(at*70.));
	vec3 base = rotten*(.75+.5*roll(floor(at/.006)).x);
	vec3 c = base;
	c = mix(c,mix(rotten*.7,fresh*.8,small.x*small.x)*(.7+.4*small.z),small.y);
	c = mix(c,mix(rotten*.9,fresh,large.x*large.x)*(.7+.4*large.z),large.y);
	float cover = clamp(max(mat,max(small.y,large.y)*.95),0.,1.);
	vec3 blur = mix(rotten,fresh,.33);
	ALBEDO = mix(c,blur,far);
	ALPHA = mix(cover,smoothstep(.02,.75,heap)*.9,far)*smoothstep(.0,.05,heap);
	ROUGHNESS = .95;
	SPECULAR = .15;
}
