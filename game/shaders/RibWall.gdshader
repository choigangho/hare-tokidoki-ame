shader_type spatial;
// 가로로 물결친 얇은 골강판 외벽. 골은 4 cm 마다 하나, 판은 90 cm 마다 겹친다. 색은 한 가지이고 골의 그늘과 윤기만 달라진다.
uniform vec3 tint : source_color = vec3(.75,.76,.78);
uniform float pitch = .040;
varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment() {
	float wide = fwidth(place.y);
	// 골이 화소보다 촘촘해지기 전에 거둬 어른거림을 막는다.
	float clear = 1.-smoothstep(pitch*.14,pitch*.40,wide);
	float turn = place.y/pitch*TAU;
	vec3 n = facing;
	float upright = 1.-step(.5,abs(facing.y));
	n = normalize(n+vec3(0.,1.,0.)*cos(turn)*.85*clear*upright);
	float lap = 1.-smoothstep(.003,.003+max(wide,.003),abs(fract(place.y/.90)-.5)*.90);
	float valley = .5-.5*sin(turn);
	NORMAL = normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	ALBEDO = tint*(1.-.42*valley*clear*upright)*(1.-.22*lap*upright);
	ROUGHNESS = .42;
	SPECULAR = .5;
}
