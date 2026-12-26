shader_type spatial;
// 두껍게 덧칠한 노면
#define PART_KIND 2
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 paint : source_color;
uniform bool stripe;
// 주황 중앙선처럼 두껍게 덧칠해 거북등으로 갈라진 도색
uniform bool aged;
// 칠이 벗겨진 정도. 0 이면 성한 선이다.
uniform float peel = 0.;
// 토막토막 남을 만큼 더 닳은 정도
uniform float gone = 0.;
varying vec2 place;
varying float top;

vec2 pin(vec2 p) {
	return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5453);
}

// 이웃한 두 조각 사이의 틈까지 거리
float split(vec2 p) {
	vec2 cell = floor(p);
	float near = 9.;
	float next = 9.;
	for (int y=-1;y<=1;y++) for (int x=-1;x<=1;x++) {
		vec2 c = cell+vec2(float(x),float(y));
		float d = length(c+pin(c)-p);
		if (d<near) { next = near; near = d; } else if (d<next) next = d;
	}
	return next-near;
}

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// 얇은 연석의 옆면에도 깊이 방향으로 결이 이어지도록 투영한다.
	vec3 n = normalize(mat3(MODEL_MATRIX)*NORMAL);
	place = abs(n.y)>.7 ? p.xz : vec2(dot(p.xz,vec2(n.z,-n.x)),p.y);
	top = NORMAL.y;
}

void fragment() {
	float grit = texture(grain,place*.86).r;
	float scuff = texture(grain,place*.283).r;
	float wear = texture(grain,place*vec2(.137,.169)).r;
	float dust = smoothstep(.15,.25,wear+.58*(scuff-.19));
	float fleck = 1.-smoothstep(.104,.148,grit+.38*(scuff-.19)+.063*dust);
	float close = 1.-smoothstep(.014,.066,length(fwidth(place)));
	vec3 base = paint*(.64+.27*dust+.48*(grit-.19)+.51*(scuff-.19));
	if (stripe) {
		// 차선 아래로 거친 골재가 드러난 부분. 픽셀보다 작아지면 서서히 흐린다.
		base = mix(base,vec3(.074,.075,.079),fleck*close*.86);
		if (peel>0.) {
			// 바퀴가 자주 닿는 토막만 잔돌 사이로 닳는다.
			float fine = texture(grain,place*1.9+.4).r-.19;
			float rubbed = texture(grain,place*.047+.17).r+.7*(wear-.19)+.5*(scuff-.19)+.9*(grit-.19)+.9*fine;
			base = mix(base,vec3(.078,.079,.080),peel*.86*smoothstep(.185,.29,rubbed+gone));
		}
		if (aged) {
			float px = length(fwidth(place));
			vec2 warp = place+.05*vec2(scuff-.19,grit-.19)*4.;
			float gap = split(warp*3.4)/3.4;
			// 갈라진 구간과 성한 구간이 번갈아 나온다.
			float where = smoothstep(.17,.24,texture(grain,place*.047+.31).r+.35*(wear-.19));
			float line = (1.-smoothstep(.004,.009+px*.6,gap))*(1.-smoothstep(.02,.07,px));
			base = mix(base,vec3(.030,.028,.027),line*mix(.25,.92,where));
		}
	} else {
		base = mix(paint*.75,base,.48);
		base *= mix(vec3(.72,.68,.64),vec3(1.),max(top,0.));
	}
	ALBEDO = base;
	ROUGHNESS = .88;
}
