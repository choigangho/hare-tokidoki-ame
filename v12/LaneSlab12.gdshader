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

// 콘크리트 측구 덮개. 두 집 모서리에서 물길을 꺾고 양끝의 철제 격자는 같은 선을 쓴다.
vec2 reach(vec2 q, vec2 a, vec2 b, float start) {
	vec2 d = b-a;
	float t = clamp(dot(q-a,d)/dot(d,d),0.,1.);
	return vec2(length(q-a-t*d),start+t*length(d));
}

vec3 channel(vec3 tone, vec2 q, float px, float grain, float dust) {
	vec2 a = vec2(.734,3.06);
	vec2 b = vec2(-.176,7.57);
	vec2 c = vec2(-1.382,8.183);
	vec2 d = vec2(-1.456,10.107);
	float run = distance(a,b);
	vec2 st = reach(q,a,b,0.);
	vec2 next = reach(q,b,c,run);
	if(next.x<st.x) st=next;
	next = reach(q,c,d,run+distance(b,c));
	if(next.x<st.x) st=next;
	float depth = st.x+.062*(dust-.31);
	float wet = 1.-smoothstep(.117,.316,depth);
	tone *= 1.-.21*wet;
	float band = 1.-smoothstep(.116-px,.116+px,st.x);
	float joint = abs(mod(st.y+.28,.56)-.28);
	float gap = min(abs(st.x-.119),joint);
	float fade = 1.-smoothstep(.022,.068,px);
	float slit = 1.-smoothstep(.003,.008+.46*px,gap);
	float lip = 1.-smoothstep(.002,.006+.4*px,abs(gap-.012));
	vec3 slab = vec3(.212,.199,.174)*(.39+.68*grain+1.09*dust);
	slab *= 1.+.048*sin(floor(st.y/.56)*5.18)+(.19*lip-.69*slit)*fade;
	float holes = length(vec2(max(0.,st.x-.032),joint-.058));
	slab *= 1.-.8*fade*(1.-smoothstep(.005,.012+px*.34,holes));
	if(st.y<.56 || (st.y>3.92 && st.y<4.48) || st.y>7.28){
		float rib = abs(mod(st.y,.035)-.0175);
		float crossbar = min(st.x,abs(st.x-.103));
		float iron = 1.-smoothstep(.003,.007+.5*px,min(rib,crossbar));
		float lit = mix(.32,iron,1.-smoothstep(.005,.025,px));
		slab = mix(vec3(.027,.024,.021),vec3(.205,.207,.199),lit)*(.75+dust);
	}
	return mix(tone,slab,band);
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
	if (p.y>2.94) {
		float patch = texture(cement,p*.27).g;
		float grit_near = texture(grit,p*2.3).r;
		float fine = 1.-smoothstep(.012,.075,px);
		float crack = abs(mod(p.y+.072*p.x-.43,2.586)-1.293);
		float join = 1.-smoothstep(.001,.006+px*.42,crack);
		tone *= .79+.57*patch+fine*(.59*(grit_near-.42)-.43*join);
		tone = channel(tone,p,px,grit_near,dust);
		float ledge = wall_distance(p,vec2(.23,10.12),vec2(2.12,10.12));
		float around = min(ledge,wall_distance(p,vec2(1.2,7.9),vec2(1.0,8.84)));
		around = min(around,wall_distance(p,vec2(.01,5.72),vec2(-.11,6.19)));
		tone *= .53+.47*smoothstep(.055,.31,around+.072*(dust-.27));
	}
	ALBEDO = tone;
	ROUGHNESS = .94;
}
