// 눈매. 얼굴 위의 자리를 눈 한가운데에서 잰 (눈꼬리 쪽, 위쪽)으로 바꾸고 눈꺼풀 선을 준다.
// 값은 tools/animals/cat.py의 BREEDS에서 온다.
uniform vec3 eye_at = vec3(.2350,.3005,.0225);
uniform float eye_half = .0150;
uniform float eye_tilt = 9.;
uniform float eye_open = 1.;
uniform float eye_heavy = .06;
uniform float eye_slant = 0.;    // +는 눈꼬리가 처져 순하고 -는 눈 앞머리가 눌려 새침하다
uniform float smile = 0.;        // 입꼬리가 올라간 높이(m)
uniform float blink = 0.;

vec2 eye_plane(vec3 rest) {
	vec3 e = vec3(rest.xy,abs(rest.z))-eye_at;
	vec3 ahead = normalize(vec3(1.,.02,.40));
	vec3 side = normalize(cross(ahead,vec3(0.,1.,0.)));
	vec3 up = cross(side,ahead);
	vec2 q = vec2(dot(e,side),dot(e,up))/eye_half;
	float s = sin(radians(eye_tilt));
	float c = cos(radians(eye_tilt));
	return vec2(q.x*c+q.y*s,q.y*c-q.x*s);
}

// 입술 선까지의 거리(m). 가운데 골과 ω 꼴 선
float lip_line(vec3 rest) {
	float w = abs(rest.z);
	if (rest.x<.244 || w>.0140) {
		return 1.;
	}
	float d = abs(rest.y-(.2746-.0032*sin(PI*clamp(w/.0125,0.,1.15))+smile*w*w/.00015625));
	return rest.y>.2746 && rest.y<.2860 && rest.x>.254 ? min(d,w) : d;
}

// 코 가죽: 위가 넓고 아래가 좁은 둥근 세모. 안쪽이 음수
float nose_leather(vec3 rest) {
	if (rest.x<.252) {
		return 1.;
	}
	float tall = clamp((rest.y-.2848)/.0070,0.,1.);
	return max(abs(rest.z)-mix(.0012,.0060,pow(tall,.75)),max(rest.y-.2920,.2848-rest.y));
}

// (윗눈꺼풀, 아랫눈꺼풀)의 높이. 위는 눈꼬리 쪽이 높고 아래는 눈 앞머리 쪽이 깊다
vec2 lids(float u,float shut) {
	float s = max(0.,1.-u*u);
	float top = eye_open*(.86*pow(s,.52)+.05*u*s)*(1.-eye_heavy)-eye_slant*u*s;
	float low = -eye_open*(.74*pow(s,.62)-.10*u*s);
	float fold = -.16-.34*s;
	return mix(vec2(top,low),vec2(fold),shut);
}
