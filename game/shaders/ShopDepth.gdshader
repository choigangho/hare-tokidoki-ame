shader_type spatial;
// 유리문 안으로 들여다보이는 가게. 얇은 판 한 장에서 시선을 안쪽 상자들과 맞대어 깊이를 만든다.
// 판의 UV 는 미터(왼쪽 아래가 0). 상자는 방 좌표(x 오른쪽, y 위, z 안쪽)로 준다.
const int MOST = 48;
uniform vec3 room = vec3(2.8,2.6,6.);
uniform int count = 0;
uniform vec3 low[MOST];
uniform vec3 high[MOST];
uniform vec3 paint[MOST] : source_color;
uniform vec3 wall_tint : source_color = vec3(.90,.80,.63);
uniform vec3 floor_tint : source_color = vec3(.42,.36,.29);
uniform float glow = .85;
varying vec3 eye;
varying vec3 at;

void vertex() {
	mat3 turn = mat3(normalize(MODEL_MATRIX[0].xyz),normalize(MODEL_MATRIX[1].xyz),normalize(MODEL_MATRIX[2].xyz));
	at = vec3(UV,0.);
	vec3 ray = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
	eye = transpose(turn)*ray;
	eye.z = -eye.z;
}

void fragment() {
	vec3 ray = normalize(eye);
	ray = mix(ray,vec3(.0001),lessThan(abs(ray),vec3(.0001)));
	vec3 inv = 1./ray;
	// 방의 안쪽 면
	vec3 far = max((vec3(0.)-at)*inv,(room-at)*inv);
	float best = min(far.x,min(far.y,far.z));
	vec3 hit = at+ray*best;
	vec3 col = wall_tint;
	float lit = .92;
	if (best==far.y) {
		if (ray.y<0.) {
			vec2 seam = abs(fract(hit.xz/.6)-.5);
			col = floor_tint*(1.-.10*smoothstep(.485,.497,max(seam.x,seam.y)));
			lit = .95;
		} else {
			// 천장의 긴 형광등
			float tube = step(abs(hit.x-room.x*.5),.07)*step(.25,fract(hit.z/1.5));
			col = mix(wall_tint*.92,vec3(2.2),tube);
		}
	} else if (best==far.x) {
		lit = .84;
	}
	// 벽이 만나는 구석은 어둡다.
	vec3 edge = min(hit,room-hit);
	float near = best==far.x ? min(edge.y,edge.z) : (best==far.y ? min(edge.x,edge.z) : min(edge.x,edge.y));
	lit *= .72+.28*smoothstep(0.,.45,near);
	for (int i=0;i<count;i++) {
		vec3 a = (low[i]-at)*inv;
		vec3 c = (high[i]-at)*inv;
		vec3 lo = min(a,c);
		vec3 hi = max(a,c);
		float t = max(lo.x,max(lo.y,lo.z));
		if (t>0. && t<best && t<min(hi.x,min(hi.y,hi.z))) {
			best = t;
			hit = at+ray*t;
			col = paint[i];
			lit = t==lo.y ? 1.02 : (t==lo.x ? .72 : .86);
			lit *= .78+.22*smoothstep(0.,.5,hit.y);
		}
	}
	// 전등빛이 조리대와 상 위에 고인다.
	lit *= .84+.30*smoothstep(2.6,.6,distance(hit.xy,vec2(room.x*.5,1.7)));
	lit *= mix(1.,.80,clamp(hit.z/room.z,0.,1.));
	col *= lit;
	ALBEDO = col*.35;
	EMISSION = (OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col)*glow;
	ROUGHNESS = .9;
	SPECULAR = .1;
}
