shader_type spatial;
// 창고 전시함에 걸린 세 장의 판화. 종이 여백만큼 다음 장으로 풍경을 넘긴다.
uniform float sheet;
const vec3 NAVY = vec3(.018,.063,.092);
const vec3 PAPER = vec3(.9,.78,.54);
const vec3 VERMILION = vec3(.78,.169,.062);

float hash(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

void fragment() {
	vec2 p = vec2(UV.x+sheet*1.14,1.-UV.y);
	float x = p.x, y = p.y;
	float pixel = max(fwidth(x),fwidth(y));
	float grain = hash(floor(p*435.))-.5;
	float grit = grain*(1.-smoothstep(.002,.012,pixel));
	vec3 ink = mix(vec3(.98,.612,.31),vec3(.248,.566,.62),smoothstep(.56,1.,y));
	if (length((p-vec2(2.69,.782))*vec2(1.,.94))<.139) ink = VERMILION;
	float cloud = .801+.036*sin(x*5.)+.017*sin(x*17.);
	if (abs(y-cloud)<.012+.017*cos(x*8.) || abs(y-cloud-.041)<.006+.008*sin(x*11.)) ink=PAPER;
	if (y<.614+.053*sin(x*6.)+.024*sin(x*19.)+.006*sin(x*93.)) ink=vec3(.166,.35,.391);
	float hills = .477+.216*pow(abs(x-1.48)*.56,2.)+.047*cos(x*9.)+.014*sin(x*35.);
	if (y<hills+.014*grit) ink=vec3(.044,.187,.204);
	float row = floor(x*33.);
	float coast = .483+.026*hash(vec2(row,0.));
	if (y<coast) ink=fract(x*33.)<.73 ? vec3(.73,.528,.31) : NAVY;
	if (y<.476) ink=vec3(.041,.33,.439);
	float ripple = y*46.;
	if (y<.47 && fract(ripple)<.16 && sin(x*47.+floor(ripple)*7.)>.25)
		ink = abs(x-2.69)<.13+.098*cos(ripple*3.) ? PAPER : vec3(.19,.51,.57);
	// 수로를 건너는 작은 연락선과 선미에 길게 풀리는 물살.
	vec2 f = p-vec2(1.63,.314);
	if (abs(f.y+.021+.066*(f.x+.17))<.004 && f.x<-.17 && f.x>-.61) ink = PAPER;
	if (abs(f.x)<.199+.46*f.y && f.y>-.025 && f.y<.025) ink = NAVY;
	if (abs(f.x)<.173 && f.y>.024 && f.y<.086) ink=PAPER;
	if (abs(f.x)<.157 && f.y>.048 && f.y<.076 && fract(f.x*25.+.4)<.72) ink=NAVY;
	if (abs(f.x)<.189 && abs(f.y-.092)<.007) ink=VERMILION;
	if (abs(f.x-.067)<.049 && f.y>.096 && f.y<.128) ink=PAPER;
	if (abs(f.x+.088)<.021 && f.y>.096 && f.y<.147) ink=NAVY;
	// 비탈 아래로 겹치는 기와와 양철 지붕.
	for (int i=0;i<3;i++) {
		float k = float(i);
		float u = x*(4.4-k*.81)+k*.55;
		float seed = hash(vec2(floor(u),k));
		float eave = .147+.139*abs(x-1.55)+.088*seed-k*.122;
		float pitch = .118+.078*seed;
		float roof = eave+pitch*(.48-abs(fract(u)-.5));
		if (seed<.28) roof = eave+.037*fract(u);
		if (seed>.78) roof = min(roof,eave+.043);
		if (seed>.42 && seed<.61 && abs(fract(u)-.35)<.062 && y<eave+.11) ink = NAVY;
		if (y<roof) {
			ink = mix(vec3(.32,.219,.153),PAPER,seed);
			if (y>roof-.019-.024*seed) ink = seed>.68 ? VERMILION : NAVY;
			else if (y<eave-.053 && fract(u*5.)<.65) ink = vec3(.061,.139,.157);
		}
	}
	float wire = .88-.25*x+.103*x*x;
	float wire_dist = min(abs(y-wire),abs(y-wire+.034));
	float line = 1.-smoothstep(.004-pixel*.52,.004+pixel*.52,wire_dist);
	if (x<1.08) ink = mix(ink,NAVY,line*min(1.,.014/pixel));
	if ((abs(x-.184)<.013 && y<.94) || (abs(x-.184)<.107 && abs(y-.874)<.011)) ink=NAVY;
	ALBEDO = ink*(.98+grit*.19);
	EMISSION = ink*.19;
	ROUGHNESS = .78;
}
