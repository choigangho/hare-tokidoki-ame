shader_type spatial;
render_mode unshaded;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int finish;
varying vec3 at;
varying vec3 normal_world;
void vertex() {
	at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world = normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment() {
	vec2 uv = finish==0 ? vec2(abs(normal_world.x)>.5 ? at.z : at.x,at.y) : at.xz;
	float grit = texture(grain,uv*.54).r;
	float patina = texture(grain,uv*.128).r;
	vec2 tiles = uv*(finish==0 ? vec2(4.,8.) : vec2(2.,2.));
	vec2 aa = max(fwidth(tiles),vec2(.001));
	vec2 gap = smoothstep(vec2(.013)-aa*.5,vec2(.013)+aa*.5,abs(fract(tiles+.5)-.5));
	float edge = 1.-gap.x*gap.y;
	float shade = fract(sin(dot(floor(tiles+.5),vec2(39.15,73.82)))*3874.);
	vec3 tone = vec3(.48,.48,.41);
	if (finish==0) {
		if (at.y<.78 || (at.y>1.44 && at.y<1.565)) tone = vec3(.054,.164,.182);
		else if (at.y<.89) tone = vec3(.14,.31,.33);
		// 통로 중간 두 벽에 유약 색을 달리한 섬과 뱃길 모자이크.
		if (abs(at.z)<6. && at.y>1.25 && at.y<2.25) {
			vec2 cell = floor(uv*16.)/16.;
			float x = cell.x*sign(normal_world.x);
			float y = cell.y-1.25;
			float hill = .38+.35*exp(-pow(abs(x+2.25)*.82,2.))+.16*exp(-pow(abs(x-2.)*.96,2.));
			tone = vec3(.49,.60,.59);
			if (length(vec2(x-3.1,y-.72))<.18) tone = vec3(.93,.46,.18);
			if (y<hill+.045*sin(x*4.)) tone = vec3(.16,.34,.35);
			if (y<.38+.21*cos(x*1.9)-.08*sin(x*4.)) tone = vec3(.084,.22,.234);
			if (y<.32) tone = mix(vec3(.043,.18,.24),vec3(.23,.46,.47),shade);
			if (y<.26 && abs(x-3.1)<.28 && shade>.41) tone = vec3(.86,.55,.26);
			if (abs(x-.38)<.43 && y>=.187 && y<.31) tone = vec3(.57,.14,.064);
			if (abs(x-.4)<.27 && y>=.31 && y<.43) tone = vec3(.84,.76,.6);
			vec2 seam = abs(fract(uv*16.)-.5);
			edge = smoothstep(.44,.50,max(seam.x,seam.y));
		}
		tone *= .89+.14*shade;
		tone *= .53+.47*smoothstep(.32,1.05,at.y);
	} else if (finish==1) {
		tone = vec3(.205,.201,.175)*(.83+.2*shade);
	} else {
		tone = vec3(.22,.225,.21);
		edge = 0.;
	}
	float bend = smoothstep(17.9,21.,abs(at.z+.25));
	float along = abs(mod(at.z+.25+2.2,4.4)-2.2);
	vec3 d = vec3(at.x-88.6,at.y-2.42,max(0.,along-.57));
	float beam = 1.45/(1.+.62*dot(d,d));
	vec3 light = vec3(.10,.13,.15)+vec3(.72,.92,.89)*beam;
	light = mix(light,vec3(.65,.64,.59)+.45*smoothstep(89.,94.,at.x),bend);
	tone *= 1.-.42*edge;
	ALBEDO = tone*light*(.80+.36*grit+.21*patina);
}
