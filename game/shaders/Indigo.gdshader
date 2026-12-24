shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/Breeze.gdshaderinc"
instance uniform float panel = 0.0;
varying float fold;

void vertex() {
	// 위쪽 두 집게는 고정된다. 골을 따라 바람이 내려갈 때 아랫단만 살짝 들린다.
	float t = UV.y;
	float phase = 1.28*wx_run.z + 1.14*panel - 2.45*t;
	float gust = .15*breeze_late(MODEL_MATRIX[3].xyz,.32*t)*across_cloth(MODEL_MATRIX)+.042*sin(phase);
	float pleat = 14.0*UV.x + .63*sin(phase)+panel;
	float fine = 23.*UV.x + 2.1*t;
	fold = sin(pleat)+.33*sin(fine);
	VERTEX.z += t*t*(.073+gust) + t*.022*fold;
	VERTEX.y += t*t*(.025+.22*abs(gust)+.009*fold+.044*cos(panel*1.42));
	VERTEX.x += t*t*.03*cos(phase);
	NORMAL = normalize(vec3(-t*(.52*cos(pleat)+.28*cos(fine)),.11*t,1.));
}

void fragment(){
	vec2 uv = UV;
	vec2 p = vec2((uv.x+panel*1.19)*.318,uv.y);
	float grain = sin(uv.x*210.)*sin(uv.y*393.)*.003 + sin(uv.y*623.+uv.x*24.)*.002;
	float aa = max(.002,fwidth(p.y));
	vec3 cotton = vec3(.90,.798,.577);
	vec3 blue = vec3(.021,.073,.172);
	vec3 light = vec3(.071,.271,.36);
	vec3 dye = mix(blue,light,smoothstep(.04,.72,p.y));
	float sun = length(p-vec2(.91,.324));
	dye = mix(dye,cotton,1.-smoothstep(.128-aa,.128+aa,sun));
	float ridge = .466+.043*sin(8.*p.x)+.022*sin(22.*p.x)+grain;
	dye = mix(dye,vec3(.25,.49,.53),smoothstep(ridge-aa,ridge+aa,p.y));
	ridge = .521-.06*sin(6.9*p.x+.2)+.019*cos(27.*p.x)+grain;
	dye = mix(dye,blue,smoothstep(ridge-aa,ridge+aa,p.y));
	if (p.y>.595){
		// 수면에 번지는 얇은 반사와 겹파도.
		float row = (p.y-.595)*19.;
		float u = fract(p.x*9.5+.5*floor(row))-.5;
		float v = fract(row);
		float wave = abs(length(vec2(u,v-.87))-.63);
		float line = 1.-smoothstep(.045,.065+aa*15.,wave);
		dye = mix(blue,light,.4+.55*v);
		dye = mix(dye,cotton,line*(1.-smoothstep(.005,.018,aa)));
	}
	float edge = min(uv.x,1.-uv.x)*.318;
	float hem = min(edge,min(p.y,1.-p.y));
	dye = mix(dye,cotton,1.-smoothstep(.004,.004+aa,abs(hem-.017)+grain*.27));
	float thread = sin(uv.x*527.)*sin(uv.y*941.)*(1.-smoothstep(.001,.004,aa));
	ALBEDO = dye*(.95+.067*fold+.066*thread+4.*grain);
	EMISSION = dye*.105;
	ROUGHNESS = .94;
	SPECULAR = .1;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
