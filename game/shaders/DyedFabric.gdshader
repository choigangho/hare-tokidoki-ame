shader_type spatial;
uniform vec4 dye : source_color;
varying vec2 cloth;
varying float seed;
void vertex(){
	// 직물 폭과 길이를 미터로 맞춰 원통과 평평한 견본에 같은 크기의 무늬를 찍는다.
	vec3 origin=MODEL_MATRIX[3].xyz;
	seed=floor(fract(dot(origin.xz,vec2(.691,.328)))*4.);
	bool roll=length(MODEL_MATRIX[0].xyz)<.2;
	cloth=vec2(roll ? UV.x*.603 : VERTEX.x*.47,VERTEX.y*length(MODEL_MATRIX[1].xyz));
}
void fragment(){
	vec2 p=cloth*11.;
	float d=1.;
	if(seed<1.){
		vec2 tile=fract(p)-.5;
		d=abs(abs(tile.x)+abs(tile.y)-.38);
	}else if(seed<2.){
		vec2 tile=fract(p)-.5;
		d=abs(length(tile)-.40);
		d=min(d,length(tile));
	}else if(seed<3.){
		d=abs(fract((p.x+p.y)*1.6)-.5);
	}else{
		p*=.78;
		vec2 tile=fract(p)-.5;
		vec2 other=fract(p+.5)-.5;
		d=min(abs(length(tile)-.5),abs(length(other)-.5));
	}
	float aa=clamp(fwidth(d)*.55,.008,.23);
	float resist=1.-smoothstep(.037-aa,.037+aa,d);
	ALBEDO=mix(dye.rgb,vec3(.76,.66,.51),resist*.69);
	ROUGHNESS=.89;
}
