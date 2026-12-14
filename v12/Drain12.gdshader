shader_type spatial;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

// UV는 수로 중심에서의 거리와 굽이를 따라 잰 누적 거리(m).
void fragment() {
	float x = abs(UV.x);
	float t = UV.y*2.0;
	float a = abs(fract(t)-.5)*.5;
	float aa = clamp(fwidth(UV.y)*.55,.0008,.08);
	float ax = clamp(fwidth(UV.x)*.55,.0008,.05);
	float panel = (1.-smoothstep(.244-aa,.244+aa,a))*(1.-smoothstep(.177-ax,.177+ax,x));
	float v = fract(sin(floor(t)*3.741)*427.19);
	vec3 noise = texture(grain,UV*1.7).rgb;
	vec3 cover = vec3(.109,.109,.102)*(.62+noise*1.35)*(.81+.28*v);
	float slot = length(vec2(max(0.,a-.032),x-.117));
	cover *= .21+.79*smoothstep(.010-aa,.014+aa,slot);
	if (mod(floor(t)+3.,7.)<1.) {
		float bar = abs(fract(t*13.)-.5);
		float fade = smoothstep(.004,.022,aa);
		float metal = mix(1.-smoothstep(.095,.215,bar),.31,fade);
		metal = max(metal,1.-smoothstep(.005,.011,abs(x-.073)));
		metal = max(metal,max(smoothstep(.149,.16,x),smoothstep(.226,.237,a)));
		cover = mix(vec3(.018,.019,.018),vec3(.157,.169,.153),metal)*(.69+noise);
	}
	vec3 seam = mix(vec3(.038,.035,.029),vec3(.099,.099,.091),smoothstep(.182-ax,.185+ax,x));
	ALBEDO = mix(seam,cover,panel);
	ROUGHNESS = .76;
}
