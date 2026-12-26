shader_type spatial;
// 거칠게 쪼갠 돌결을 찍은 외벽 판. 판마다 가로 이음이 있고, 해가 비스듬히 들면 잔 턱이 드러난다.
uniform vec3 tint : source_color;
uniform bool upright = false;
varying vec3 place;
varying vec3 facing;

float hash(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1031,.11369,.13787));
	q += dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
float rough_face(vec2 p) {
	// 높이 3.8 cm 줄마다 길이가 다른 돌 조각
	float row = floor(p.y/.038);
	float x = p.x/.13+hash(vec2(row,3.))*9.;
	float chip = hash(vec2(floor(x+.5*hash(vec2(floor(x),row))),row));
	float joint = smoothstep(.0,.16,fract(p.y/.038))*(1.-smoothstep(.88,1.,fract(p.y/.038)));
	return chip*.55*joint+noise(p*vec2(38.,70.))*.30+noise(p*vec2(95.,140.))*.15;
}

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment() {
	vec3 along = normalize(vec3(facing.z,0.,-facing.x)+vec3(1e-4,0.,0.));
	vec2 p = vec2(dot(place,along),place.y);
	float fade = 1.-smoothstep(.006,.03,fwidth(p.y));
	float h = rough_face(p);
	vec2 slope = vec2(rough_face(p+vec2(.004,0.))-h,rough_face(p+vec2(0.,.004))-h);
	float seam = 1.-smoothstep(.004,.009,upright ? abs(fract(p.x/1.21)-.5)*1.21 : abs(fract(p.y/.455)-.5)*.455);
	float wash = noise(vec2(p.x*7.,p.y*.4))*.6+noise(p*vec2(1.1,.8))*.4;
	vec3 tone = tint*mix(1.,.80+.40*h,fade)*(1.-.14*smoothstep(.55,.85,wash));
	tone *= 1.-.45*seam*(1.-smoothstep(.01,.05,fwidth(p.y)));
	vec3 n = facing;
	if (abs(facing.y)<.5) {
		n = normalize(facing-(along*slope.x+vec3(0.,1.,0.)*slope.y)*.75*fade);
	}
	NORMAL = normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	ALBEDO = tone;
	ROUGHNESS = .9;
	SPECULAR = .3;
}
