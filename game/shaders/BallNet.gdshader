shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled;
// 운동장 공막이 그물. 멀어져도 실이 끊기지 않고 옅은 막으로 남게 덮은 만큼만 섞는다.
uniform vec3 twine = vec3(.085,.10,.088);
varying vec2 net_uv;

void vertex() {
	net_uv = VERTEX.xy*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz))/.052;
}

void fragment() {
	// 실은 팽팽하지 않아 칸이 조금씩 일그러진다.
	vec2 p = net_uv+.10*vec2(sin(net_uv.y*.37+net_uv.x*.11),sin(net_uv.x*.29+1.7));
	vec2 w = max(fwidth(p),vec2(.0001));
	const float HALF = .026;
	vec2 edge = abs(fract(p+.5)-.5);
	vec2 reach = max(vec2(HALF),w*.6);
	vec2 wire = (1.-smoothstep(reach*.6,reach*1.4,edge))*(HALF/reach);
	wire = mix(wire,vec2(HALF*2.),smoothstep(vec2(.35),vec2(.75),w));
	float knot = 1.-smoothstep(.04,.07,length(edge));
	ALBEDO = twine;
	ROUGHNESS = .8;
	ALPHA = clamp(1.-(1.-wire.x)*(1.-wire.y)+.4*knot*(1.-smoothstep(.1,.3,w.x)),0.,1.)*.92;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
