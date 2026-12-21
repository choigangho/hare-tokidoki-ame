shader_type spatial;
render_mode cull_disabled;
void vertex(){
	float wind = sin(TIME*1.37+VERTEX.z*3.8)+.36*sin(TIME*2.4+VERTEX.y*5.);
	VERTEX.x += .005*wind;
}
void fragment(){
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .58;
	EMISSION = COLOR.rgb*.104;
	BACKLIGHT = COLOR.rgb*.33;
}
