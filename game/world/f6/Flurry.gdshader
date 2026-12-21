shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float clock;
uniform float rain;
uniform float snow;
varying float visibility;
void vertex(){
	float id = float(INSTANCE_ID);
	vec3 seed = INSTANCE_CUSTOM.xyz;
	float speed = mix(4.+5.*rain,.59,snow)*(.72+.52*seed.x);
	vec3 pos = seed*vec3(16.,10.,16.);
	float crosswind = .24+rain*.92;
	pos.y -= speed*clock;
	pos.x += clock*crosswind+.34*sin(clock*1.44+id)*snow;
	pos.z += .21*sin(id*3.+clock*.9)*snow;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	pos = mod(pos-eye+vec3(8.,5.,8.),vec3(16.,10.,16.))-vec3(8.,5.,8.)+eye;
	float r = mix(.0056,.024,snow)*(.65+seed.z);
	visibility = step(INSTANCE_CUSTOM.w,max(rain,snow))*smoothstep(.43,1.25,length(pos-eye));
	vec3 offset = INV_VIEW_MATRIX[0].xyz*VERTEX.x*r;
	offset += mix(vec3(-crosswind,speed,0.)*.021,INV_VIEW_MATRIX[1].xyz*r,snow)*VERTEX.y;
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos+offset,1.);
}
void fragment(){
	float dist = length(UV-.5);
	ALBEDO = vec3(.83,.93,1.);
	ALPHA = visibility*(1.-smoothstep(.19,.51,dist))*mix(.55,.94,snow);
}
