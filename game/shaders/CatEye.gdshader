shader_type spatial;
uniform vec3 iris : source_color = vec3(.52,.50,.22);
uniform vec3 inner : source_color = vec3(.36,.43,.20);
uniform float pupil : hint_range(0.,1.) = .36;   // 어두울수록 넓어진다
float grain(float a) {
	return fract(sin(a*91.7)*437.5);
}
void fragment() {
	vec2 p = (UV-.5)*2.;
	float r = length(p);
	float a = atan(p.y,p.x);
	float ray = mix(grain(floor(a*31.)),grain(floor(a*31.)+1.),fract(a*31.));
	vec3 tint = mix(inner,iris,smoothstep(.28,.72,r+ray*.12));
	tint *= (.80+.18*ray)*.85+.22*smoothstep(.15,-.6,p.y);
	tint *= 1.-.80*smoothstep(.76,.90,r);
	float slit = length(p/vec2(mix(.07,.60,pupil),mix(.66,.68,pupil)));
	tint = mix(vec3(.004),tint,smoothstep(.93,1.06,slit));
	// 윗눈꺼풀 그늘
	tint *= 1.-.45*smoothstep(.22,.62,p.y);
	ALBEDO = tint*.8;
	ROUGHNESS = .04;
	SPECULAR = .7;
	EMISSION = tint*.05;
}
