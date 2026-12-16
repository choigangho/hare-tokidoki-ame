shader_type spatial;
void fragment(){
	vec2 p=UV*vec2(71.,298.);
	float h=sin(TAU*p.y+.35*sin(p.x*1.4));
	float rib=cos(TAU*p.x+.24*h);
	float grain=sin(floor(p.y)*72.3);
	vec3 straw=vec3(.57,.459,.207);
	vec2 detail=1.-smoothstep(vec2(.27),vec2(.88),fwidth(p));
	ALBEDO=straw*(.9+detail.y*(.12*grain+.14*h)+detail.x*(.09*rib-.21*smoothstep(.91,1.,rib)));
	ROUGHNESS=.9;
}
