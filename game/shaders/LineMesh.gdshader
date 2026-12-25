shader_type spatial;
render_mode cull_disabled;
uniform bool ball_net = false;
uniform vec3 paint = vec3(.052,.111,.095);
// 철사 굵기. 1이 약 4 mm다.
uniform float gauge = 1.;
// 마름모 한 칸의 크기(m)
uniform float cell = .091;
varying vec2 fence_uv;

void vertex(){
	// 철망 코의 간격은 기둥 사이 거리와 관계없이 유지한다.
	fence_uv = VERTEX.xy*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
}

void fragment(){
	vec2 p = ball_net ? fence_uv/.054 : vec2(fence_uv.x+fence_uv.y,fence_uv.x-fence_uv.y)/cell;
	vec2 w = fwidth(p);
	vec2 edge = abs(fract(p+.5)-.5);
	vec2 wire = 1.-smoothstep(vec2(.021*gauge),vec2(.024*gauge)+min(w*.42,vec2(.084)),edge);
	if (ball_net) wire = 1.-smoothstep(vec2(.011),vec2(.014)+min(w*.23,vec2(.052)),edge);
	float cover = max(wire.x,wire.y)*(1.-smoothstep(.46,1.12,max(w.x,w.y)));
	if (cover<.47) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = ball_net ? vec3(.137,.146,.135) : paint;
	ROUGHNESS = .69;
}
