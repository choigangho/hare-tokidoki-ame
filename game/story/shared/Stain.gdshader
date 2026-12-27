shader_type spatial;
render_mode cull_disabled,depth_draw_never;
// kind: 0 고인 피, 1 튄 방울, 2 끌린 자국, 3 손자국
uniform int kind = 0;
uniform vec2 size = vec2(1.);
uniform float seed = 1.;
uniform float grow = 1.;
uniform float fresh = 1.;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*.1031+seed*.137);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

void fragment() {
	vec2 p = floor((UV-.5)*size/.008)*.008;
	float d = 1.;
	if (kind==0) {
		d = length(p)/(size.x*.5)-grow*(.42+.55*value(p*5.)-.12*value(p*17.));
	} else if (kind==1) {
		vec2 cell = floor(p/.11);
		vec2 q = p-(cell+.5)*.11-(vec2(hash(cell),hash(cell+7.))-.5)*.07;
		float far = length(p)/(size.x*.5);
		d = length(q)/.05-(1.-far)*hash(cell+3.)*1.2*grow;
	} else if (kind==2) {
		float along = (p.y+size.y*.5)/size.y;
		float streak = value(vec2(p.x*55.,p.y*1.6))*.7+value(vec2(p.x*140.,p.y*3.))*.4;
		float edge = abs(p.x)/(size.x*.5)+.35*value(vec2(p.y*3.,1.));
		d = max(edge-.85,.30+.45*along-streak);
		d = max(d,1.-along-grow);
	} else {
		d = length((p-vec2(0.,.035))/vec2(.040,.045))-1.;
		for (int k=0;k<4;k++) {
			float x = (float(k)-1.5)*.021;
			vec2 q = p-vec2(x*1.5,-.045+.012*abs(float(k)-1.3));
			d = min(d,length(q/vec2(.009,.036))-1.);
		}
		d = min(d,length((p-vec2(.055,.015))/vec2(.024,.010))-1.);
		d += .55*step(.62,value(p*90.));
	}
	if (d>0.) discard;
	float thick = step(d,-.16);
	ALBEDO = mix(vec3(.045,.013,.008),vec3(.13,.005,.005),fresh)*(1.3-.55*thick);
	ROUGHNESS = mix(.85,.12,fresh);
	SPECULAR = .5;
}
