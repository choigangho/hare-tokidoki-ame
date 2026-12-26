shader_type spatial;
// 분체 도장한 쇠 판
#define PART_KIND 0

// UV는 전면 중앙에서 잰 미터. 한 픽셀보다 작은 철망은 평균 밝기로 수렴한다.
float line(float x, float period, float thickness, float px) {
	float d = abs(fract(x/period+.5)-.5)*period;
	float wire = 1.0-smoothstep(thickness-.48*px,thickness+.48*px,d);
	return mix(wire,2.0*thickness/period,smoothstep(.24,.63,px/period));
}

float panel(vec2 p, vec2 half_size, float px) {
	vec2 d = abs(p)-half_size;
	return 1.0-smoothstep(-px,px,max(d.x,d.y));
}

void fragment() {
	vec2 p = UV;
	float seed = COLOR.r;
	float px = max(.0001,max(fwidth(p.x),fwidth(p.y))*.66);
	vec3 enamel = mix(vec3(.71,.72,.69),vec3(.70,.642,.52),seed);
	vec3 paint = enamel*(.84+.16*smoothstep(-.3,.16,p.y));
	vec3 steel = vec3(.28,.29,.27);
	vec3 dark = vec3(.027,.033,.035);
	vec2 label;
	if (COLOR.g<.5) {
		vec2 q = p+vec2(.08,0.);
		float radius = length(q);
		float angle = atan(q.y,q.x+.000001);
		float blade = smoothstep(-.12,.12,sin(3.0*angle+radius*12.0+seed*6.28));
		vec3 fan = mix(dark,vec3(.084,.103,.11),blade);
		float mesh;
		if (seed<.53) {
			mesh = max(line(radius,.021,.0026,px),line(sin(6.0*angle)*radius,2.0,.017,px*6.0));
		} else {
			mesh = max(line(q.x,.019,.0027,px),line(q.y,.036,.0022,px));
		}
		fan = mix(fan,enamel*.69,mesh);
		fan = mix(fan,steel,1.0-smoothstep(.048-px,.048+px,radius));
		fan = mix(fan,enamel*.84,1.0-smoothstep(.038-px,.038+px,radius));
		fan = mix(fan,steel,smoothstep(.217-px,.217+px,radius));
		fan = mix(fan,enamel*1.18,smoothstep(.226-px,.226+px,radius));
		paint = mix(paint,fan,1.0-smoothstep(.235-px,.235+px,radius));
		paint *= 1.0-.63*(1.0-smoothstep(.001,.002+px,abs(p.x-.181)));
		vec2 vent = p-vec2(.283,-.068);
		paint = mix(paint,mix(enamel*.68,dark,line(vent.y,.022,.004,px)),panel(vent,vec2(.066,.119),px));
		label = p-vec2(.28,.158);
	} else {
		vec2 vent = p-vec2(0.,.165);
		paint = mix(paint,steel,panel(vent,vec2(.164,.077),px));
		paint = mix(paint,mix(dark,enamel*.77,line(vent.y,.024,.005,px)),panel(vent,vec2(.15,.062),px));
		paint *= 1.0-.48*(1.0-smoothstep(.002,.003+px,abs(p.y+.214)));
		label = p-vec2(.104,-.12);
	}
	// 작은 무지 사양표와 모서리의 고정 나사
	paint = mix(paint,vec3(.84,.825,.76),panel(label,vec2(.06,.039),px));
	paint = mix(paint,vec3(.12,.2,.21),panel(label-vec2(0.,.026),vec2(.06,.009),px));
	paint = mix(paint,steel,panel(label+vec2(.016,.01),vec2(.033,.014),px)*line(label.y,.009,.0016,px));
	vec2 screw = abs(p)-(COLOR.g<.5 ? vec2(.364,.253) : vec2(.21,.281));
	ALBEDO = mix(paint,steel,1.0-smoothstep(.004-px,.006+px,length(screw)));
	ROUGHNESS = .50;
	SPECULAR = .45;
}
