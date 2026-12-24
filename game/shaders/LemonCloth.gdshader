shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/Breeze.gdshaderinc"
instance uniform float section = 0.;
varying float ridge;

void vertex() {
	float free_end = UV.y*UV.y;
	float phase = wx_run.z*1.84 + section*1.2 - UV.y*3.;
	float wind = breeze_late(MODEL_MATRIX[3].xyz,.28*UV.y);
	ridge = sin(15.*UV.x + section + .6*sin(phase))+.22*sin(29.*UV.x+phase);
	VERTEX.z += free_end*(.03+.17*wind*across_cloth(MODEL_MATRIX)+.028*sin(phase))+UV.y*.015*ridge;
	VERTEX.y += free_end*(.025*wind+.008*sin(phase+UV.x*5.));
	VERTEX.x += .018*free_end*sin(phase);
	NORMAL = normalize(vec3(-.49*UV.y*cos(15.*UV.x+section+.6*sin(phase)),.13*UV.y,1.));
}

void fragment() {
	vec2 p = (UV-vec2(.5,.475))*vec2(1.,1.25);
	float aa = max(.003,fwidth(p.x)+fwidth(p.y));
	vec3 cream = vec3(.97,.858,.61);
	vec3 dye = vec3(.024,.115,.139)*(.89+.13*ridge);
	float hem = min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y));
	dye = mix(dye,cream,.7*(1.-smoothstep(.002,.005+aa,abs(hem-.04))));
	// 가운데 한 조각에만 레몬 단면과 이파리를 물들인다.
	if (abs(section-1.)<.1) {
		float radius = length(p);
		float wedge = abs(sin(4.*atan(p.y,p.x)));
		float fruit = (1.-smoothstep(.275,.275+aa,radius));
		float pulp = smoothstep(.12,.185,wedge)*smoothstep(.036,.055,radius)*(1.-smoothstep(.218,.233,radius));
		dye = mix(dye,mix(cream,vec3(1.,.61,.09),pulp),fruit);
		vec2 q = p-vec2(.139,-.308);
		float leaf = abs(q.x*.9-q.y*.42)*.44+abs(q.x*.42+q.y*.9);
		dye = mix(dye,cream,1.-smoothstep(.079,.079+aa,leaf));
	}
	float weave = sin(437.*UV.x)*sin(628.*UV.y)*(1.-smoothstep(.003,.014,aa));
	ALBEDO = dye*(.92+.04*weave);
	EMISSION = dye*.14;
	ROUGHNESS = .96;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
