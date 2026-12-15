shader_type spatial;
uniform sampler2D cement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz*vec2(1.,-1.)-vec2(184.4,71.);
}

float wall_distance(vec2 at,vec2 a,vec2 b) {
	vec2 axis = b-a;
	return length(at-a-axis*clamp(dot(at-a,axis)/dot(axis,axis),0.,1.));
}

void fragment() {
	float dust = texture(cement,p*.46).r;
	vec3 stone = texture(grit,p*.71).rgb;
	vec3 tone = stone*vec3(.54,.53,.52)*(.71+1.42*dust);
	float side = min(p.x-.02*p.y,4.78-.337*p.y-p.x);
	float border = min(side,p.y-.23);
	float apron = 1.-smoothstep(2.87,3.02,p.y);
	tone *= 1.-apron*.48*(1.-smoothstep(.0,.34,border+.09*dust));
	// B2388·2392와 굽이 안쪽 B2386의 기초에 닿는 물때.
	float wall = min(wall_distance(p,vec2(.22,2.96),vec2(-.69,7.37)),
	                 wall_distance(p,vec2(3.68,2.50),vec2(1.53,7.64)));
	wall = min(wall,wall_distance(p,vec2(-1.8,7.85),vec2(-1.84,11.65)));
	tone *= .54+.46*smoothstep(.0,.34,wall+.13*(dust-.22));
	tone *= mix(vec3(.71,.65,.56),vec3(1.),smoothstep(.025,.14,wall));
	// 비탈 초입의 미끄럼 방지 고리. 멀리에서는 홈이 점으로 깜빡이지 않게 한다.
	vec2 grid = vec2(p.x-.13,p.y-.43);
	grid.x += .148*mod(floor(grid.y/.258),2.);
	vec2 cell = mod(grid,vec2(.296,.258))-vec2(.148,.129);
	float radius = length(cell);
	float px = max(.0002,length(fwidth(p)));
	float cut = 1.-smoothstep(.004-px*.5,.004+px*.5,abs(radius-.079));
	float lip = 1.-smoothstep(.003-px*.5,.003+px*.5,abs(radius-.087));
	vec2 center = p-cell;
	float clearance = min(center.x-.02*center.y,4.78-.337*center.y-center.x);
	float mask = step(.16,clearance)*step(.49,center.y)*step(center.y,2.85);
	tone *= 1.+mask*(.14*lip-.46*cut)*(1.-smoothstep(.012,.05,px));
	float joint = abs(p.y-2.97);
	tone *= 1.-.54*(1.-smoothstep(.005-px*.5,.005+px*.5,joint));
	ALBEDO = tone;
	ROUGHNESS = .94;
}
