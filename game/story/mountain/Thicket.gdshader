shader_type spatial;
render_mode cull_disabled;
// 산 바닥의 조릿대(HareBrush 의 sasa). 사람이나 끌려가는 몸이 닿으면 옆으로 벌어진다.
// press 는 닿는 것의 자리(xyz)와 반지름(w)이다. 색과 잎결 쓰는 법은 BrushLeaf 와 같다.
uniform vec4 press[4];
const float LEAF_PEAK = .8;

void vertex() {
	vec3 at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 foot = MODEL_MATRIX[3].xyz;
	float high = max(at.y-foot.y,0.);
	float calm = sin(TIME*1.1+foot.x*1.7+foot.z*2.3)*.012;
	vec3 push = vec3(calm,0.,calm*.6)*high;
	for (int i=0; i<4; i++) {
		if (abs(press[i].y-foot.y)>1.5) continue;
		vec2 off = at.xz-press[i].xz;
		float far = length(off);
		float bite = smoothstep(press[i].w,press[i].w*.25,far)*smoothstep(.02,.35,high);
		// 한 포기는 같은 쪽으로 민다. 잎마다 다른 쪽으로 밀면 늘어나 찢어진다.
		vec2 out_of = foot.xz-press[i].xz+vec2(.013,.007);
		push.xz += normalize(out_of)*bite*(press[i].w-min(far,press[i].w));
		push.y -= bite*high*.6;
	}
	VERTEX += (inverse(MODEL_MATRIX)*vec4(push,0.)).xyz;
}

void fragment() {
	float leaf = step(0.,UV.x);
	float rib = (1.-smoothstep(.02,.09,abs(UV.x-.5)))*leaf;
	// 그늘진 숲 바닥이라 볕 드는 담 위의 조릿대보다 짙다.
	ALBEDO = COLOR.rgb*vec3(1.2,1.,1.02)*(1.+.30*rib)*mix(1.,.80+.28*UV.y,leaf);
	// 손전등을 받아도 형광빛으로 뜨지 않게 누르스름하게 바랜 색을 섞는다.
	ALBEDO = mix(ALBEDO,vec3(dot(ALBEDO,vec3(.3,.6,.1)))*vec3(1.,1.08,.55),.35)*.72;
	ROUGHNESS = mix(.9,.55,leaf);
	SPECULAR = mix(.2,.35,leaf);
	if (!FRONT_FACING) ALBEDO = mix(ALBEDO,vec3(dot(ALBEDO,vec3(.333))),.25)*1.12;
}

void light() {
	float facing = dot(NORMAL,LIGHT);
	float amount = clamp(facing,0.,1.)+.40*clamp(-facing,0.,1.);
	vec3 lit = DIFFUSE_LIGHT+LIGHT_COLOR*ATTENUATION*amount/PI;
	vec3 body = lit*ALBEDO;
	DIFFUSE_LIGHT = lit*min(1.,LEAF_PEAK/max(max(body.r,max(body.g,body.b)),1e-3));
}
