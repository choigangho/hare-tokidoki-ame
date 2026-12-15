shader_type spatial;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
void fragment(){
	float angle = UV.x*6.2831853;
	float y = UV.y+.009*sin(5.*angle)+.005*cos(3.*angle);
	float speck = texture(grain,UV*vec2(2.,.85)).g;
	float px = max(.002,fwidth(y));
	float band = 1.-smoothstep(.018-px,.018+px,abs(y-.77));
	band += .75*(1.-smoothstep(.009-px,.009+px,abs(y-.715)));
	float foot = smoothstep(.48,.53,UV2.y+.08*sin(9.*angle));
	vec3 dye = COLOR.rgb;
	if (UV2.x<1.5 || UV2.x>4.5){
		dye = mix(dye,UV2.x<.5 || UV2.x>4.5 ? vec3(.016,.059,.15) : vec3(.93,.78,.55),clamp(band,0.,1.));
	}else{
		float drip = .81+.051*sin(angle*7.)+.035*sin(angle*13.)+.05*speck;
		dye = mix(dye,vec3(.81,.77,.6),smoothstep(drip-.024,drip+.024,y)*.84);
	}
	dye *= .68+.32*smoothstep(0.,.48,y)+.056*sin(y*88.)*(1.-smoothstep(.01,.06,px));
	ALBEDO = mix(dye,vec3(.135,.065,.032),foot)*clamp(.58+speck*1.13,.52,1.37);
	ROUGHNESS = mix(.21+.12*speck,.83,foot);
}
