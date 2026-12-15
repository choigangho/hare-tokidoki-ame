shader_type spatial;
varying vec2 radial;
void vertex() {
	radial = VERTEX.xz;
}
void fragment(){
	vec2 axis = normalize(radial);
	float stripe = abs(axis.x*axis.x-axis.y*axis.y);
	float aa = max(.001,fwidth(stripe));
	float band = 1.-smoothstep(.33-aa,.33+aa,stripe);
	ALBEDO = mix(vec3(.83,.087,.017),vec3(.955,.91,.765),band);
	ROUGHNESS = .6;
}
