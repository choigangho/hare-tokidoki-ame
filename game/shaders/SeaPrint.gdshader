shader_type spatial;
// 셔터에 칠한 섬과 연락선. 강판 마디에서 페인트가 벗겨진다.
void fragment(){
	vec2 p = vec2(UV.x,1.0-UV.y);
	float grain = fract(sin(dot(floor(p*vec2(830.,410.)),vec2(21.7,51.7)))*4632.);
	vec3 ink = vec3(.69,.59,.395);
	if(length((p-vec2(.71,.72))*vec2(2.,1.))<.16) ink=vec3(.84,.283,.10);
	if(p.y<.5+.09*sin(10.*p.x+.3)+.047*cos(21.*p.x)+.015*sin(58.*p.x)) ink=vec3(.255,.344,.354);
	if(p.y<.39+.16*cos(6.*p.x)+.04*sin(19.*p.x)) ink=vec3(.058,.163,.187);
	if(p.y<.354) ink=vec3(.065,.262,.308);
	if(p.y<.3 && fract(p.y*27.)<.167 && sin(63.*p.x+floor(p.y*27.)*8.)>.31) ink=vec3(.46,.60,.54);
	float x = p.x-.43;
	if(abs(x)<.127 && p.y>.344 && p.y<.427) ink=vec3(.88,.77,.535);
	if(abs(x)<.117 && p.y>.366 && p.y<.407 && fract(x*34.)<.72) ink=vec3(.04,.104,.135);
	if(abs(x)<.134 && p.y>.426 && p.y<.438) ink=vec3(.052,.113,.145);
	if(abs(x+.046)<.017 && p.y>.437 && p.y<.49) ink=vec3(.631,.164,.076);
	if(p.y>.276 && p.y<.347 && abs(x)<.123+(p.y-.276)*.54) ink=vec3(.043,.085,.123);
	float rib = fract(p.y*36.);
	ink *= .93+.06*grain+.08*smoothstep(.7,.96,rib);
	float gap = 1.-smoothstep(.025,.113,rib+.048*grain);
	gap = mix(gap,.055,smoothstep(.055,.4,fwidth(p.y)*36.));
	ALBEDO = mix(ink,vec3(.064,.079,.095),gap);
	ROUGHNESS = .82;
}
