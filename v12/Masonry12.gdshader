shader_type spatial;

uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 wall;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	vec3 n = mat3(MODEL_MATRIX) * NORMAL;
	wall = vec2(abs(n.x)>abs(n.z) ? p.z : p.x,p.y);
}

vec3 stone_seed(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(.1031,.1030,.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy+p.yzz)*p.zyx);
}

void fragment() {
	vec3 grit = texture(grain,wall*.48).rgb;
	vec3 sand = texture(grain,wall*1.85).rgb;
	vec2 p = wall*vec2(2.72,3.95) + .56*vec2(grit.r,sand.b);
	p.x += .16*sin(p.y*1.3);
	vec2 base = floor(p);
	vec2 f = fract(p);
	float first = 9.;
	float second = 9.;
	vec2 face = vec2(0.);
	float tone = .5;
	for(int y=-1;y<=1;y++){
		for(int x=-1;x<=1;x++){
			vec2 k = vec2(float(x),float(y));
			vec3 seed = stone_seed(base+k);
			vec2 d = f-k-.5-(seed.xy-.5)*vec2(.76,.58);
			float r = dot(d,d);
			second = min(second,max(first,r));
			if(r<first){
				first = r;
				face = d;
				tone = seed.z;
			}
		}
	}
	float edge = (second-first)*.5;
	float blur = min(.25,length(fwidth(wall))*1.4);
	float joint = smoothstep(.009-blur,.027+blur,edge);
	float bevel = (1.-smoothstep(.02,.095+blur,edge))*clamp(face.y*1.65-.22,-.8,.55);
	vec3 color = mix(vec3(.115,.111,.103),vec3(.222,.211,.193),tone);
	color *= .48+grit*3.4+sand*1.65;
	float near_weight = 1.-smoothstep(.045,.19,blur);
	ALBEDO = mix(vec3(.154,.145,.128)*(.75+grit*1.95),mix(vec3(.055,.049,.041)*(.6+grit*3.),color*(1.+bevel),joint),near_weight);
	ROUGHNESS = .95;
}
