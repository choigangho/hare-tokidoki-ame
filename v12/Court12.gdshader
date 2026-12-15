shader_type spatial;
// 신사 마당. 두 번째 문을 기준으로 돌길·기단·식재와 맞닿은 자갈을 구분한다.
uniform sampler2D gravel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
varying vec2 court;

void vertex() {
	vec2 rel = (MODEL_MATRIX*vec4(VERTEX,1.)).xz-vec2(290.0306,-222.741);
	vec2 right = normalize(vec2(.9256,-.3785));
	court = vec2(dot(rel,right),dot(rel,vec2(right.y,-right.x)));
}

float gap(vec2 offset, vec2 extent) {
	return length(max(abs(offset)-extent,vec2(0.)));
}

void fragment() {
	vec2 p = court;
	vec2 turn = vec2(.8*p.x-.6*p.y,.6*p.x+.8*p.y);
	float fine = texture(grain,p*1.61).r-.31;
	float broad = texture(grain,turn*.117).r-.31;
	float drift = texture(grain,p*.42).r-.31;
	float patch = clamp(.5+2.2*broad+1.46*drift+.64*fine,.0,1.);
	vec3 stones = mix(texture(gravel,p*.65).rgb,texture(gravel,turn*.81).rgb,patch);
	float path = min(gap(p-vec2(13.945,20.75),vec2(5.775,.66)),
			gap(p-vec2(13.53,23.86),vec2(.53,2.45)));
	path = min(path,gap(p-vec2(20.52,20.75),vec2(.8,1.27)));
	path = min(path,min(gap(p-vec2(0.,2.63),vec2(1.20,1.)),gap(p-vec2(0.,4.4),vec2(1.9,.71))));
	float object = min(gap(p-vec2(0.,10.),vec2(7.9,4.90)),gap(p-vec2(0.,20.5),vec2(3.4,3.4)));
	object = min(object,gap(vec2(abs(p.x)-2.75,p.y-3.),vec2(.38)));
	object = min(object,min(length(p-vec2(8.,22.4)),length(p-vec2(15.8,26.7)))-.45);
	float bed = min(min(p.y-17.9,29.-p.y),min(p.x-6.45,18.86-p.x));
	bed = max(bed,max(17.-p.y,5.4-p.x));
	bed = max(bed,min(p.x-16.,1.46-abs(p.y-20.75)));
	bed = min(bed,min(length(p-vec2(11.55,28.33))-.75,length(p-vec2(7.46,26.7))-.4));
	float soil = 1.-smoothstep(.31,1.72,bed+.88*fine+1.59*drift+2.1*broad);
	soil = max(soil,.47*(1.-smoothstep(.02,.45,object+.79*fine+.43*drift)));
	float worn = 1.-smoothstep(.015,.39,path+.34*fine+.57*drift);
	vec3 rock = mix(stones,vec3(dot(stones,vec3(.33))),.41)*vec3(.39,.405,.42);
	rock *= clamp(.98+.56*broad+.48*drift+.57*fine,.63,1.34);
	vec3 dirt = texture(earth,turn*.39).rgb*vec3(.38,.34,.31);
	vec3 color = mix(rock,dirt,clamp(soil+.27*worn,0.,1.));
	float rim = min(path,object);
	ALBEDO = color*(1.-.52*exp(-max(.0,rim)*16.))*(1.-.19*soil);
	ROUGHNESS = .96;
}
