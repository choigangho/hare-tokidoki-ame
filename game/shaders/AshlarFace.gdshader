shader_type spatial;
// 다듬은 돌판을 어긋나게 쌓은 외벽. 줄눈은 얕게 파이고 돌마다 밝기가 조금씩 다르며, 턱 밑으로 빗물이 흐른 때가 진다.
uniform vec3 tint : source_color = vec3(.7);
uniform vec3 soot : source_color = vec3(.3);
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// 돌 한 장의 가로와 세로(m). 0 이면 줄눈 없는 통돌.
uniform vec2 block = vec2(1.10,.36);
uniform float grime = .5;
varying vec3 place;
varying vec3 facing;

float hash(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1031,.11369,.13787));
	q += dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment() {
	bool lying = abs(facing.y)>.6;
	vec3 along = lying ? vec3(1.,0.,0.) : normalize(vec3(facing.z,0.,-facing.x));
	vec3 up = lying ? vec3(0.,0.,-1.) : vec3(0.,1.,0.);
	vec2 p = vec2(dot(place,along),dot(place,up));
	float fine = texture(grain,p*.62).g;
	float broad = texture(grain,p*.11+.37).g;
	float streak = texture(grain,vec2(p.x*.52,p.y*.035)+.13).g;
	vec3 tone = tint*(.80+.42*fine)*(.88+.24*broad);
	vec3 bend = vec3(0.);
	if (block.x>0. && !lying) {
		float row = floor(p.y/block.y);
		vec2 cell = vec2(p.x/block.x+.5*mod(row,2.)+.07*hash(vec2(row,2.)),p.y/block.y);
		vec2 f = fract(cell);
		tone *= .955+.08*hash(vec2(floor(cell.x),row));
		vec2 gap = min(f,1.-f)*block;
		float px = fwidth(p.y);
		float near = 1.-smoothstep(.02,.09,px);
		float cut = 1.-smoothstep(.004,.010+px,min(gap.x,gap.y));
		tone *= 1.-.24*cut*mix(.35,1.,near);
		vec2 lean = vec2(f.x<.5 ? -1. : 1.,f.y<.5 ? -1. : 1.)*(1.-smoothstep(vec2(.006),vec2(.018),gap));
		bend = (along*lean.x+up*lean.y)*.22*near;
	}
	float dirt = clamp(smoothstep(.56,.36,streak)*.75+smoothstep(.55,.35,broad)*.45,0.,1.);
	if (lying) {
		dirt = max(dirt,.55);
	}
	tone = mix(tone,tone*soot/max(.01,dot(tint,vec3(.33))),dirt*grime);
	bend += (along*(texture(grain,p*.62+vec2(.004,0.)).g-fine)+up*(texture(grain,p*.62+vec2(0.,.004)).g-fine))*1.6;
	NORMAL = normalize((VIEW_MATRIX*vec4(normalize(facing-bend),0.)).xyz);
	ALBEDO = clamp(tone,0.,1.);
	ROUGHNESS = .84;
	SPECULAR = .32;
}
