// 마을 전체가 함께 쓰는 마감. world/Finish.gd 가 구역 셰이더의 끝에 이어 붙인다.
uniform sampler2D finish_relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D finish_grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float finish_wet = 0.;

vec2 finish_plane(vec3 p,vec3 n) {
	vec3 a = abs(n);
	if (a.y>a.x && a.y>a.z) return p.xz;
	return vec2(dot(p.xz,normalize(vec2(n.z,-n.x)+vec2(1e-5,0.))),p.y);
}

float finish_hash(vec2 p) {
	vec3 q = fract(p.xyx*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float finish_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(finish_hash(i),finish_hash(i+vec2(1.,0.)),f.x),mix(finish_hash(i+vec2(0.,1.)),finish_hash(i+1.),f.x),f.y);
}

// 한 색으로 칠한 면의 손때와 빗자국. 평균 밝기는 바꾸지 않는다.
float finish_tone(vec3 p,vec3 n,float amount) {
	vec2 q = finish_plane(p,n);
	float broad = texture(finish_grain,q*.23).g;
	float fine = texture(finish_grain,q*1.9).g;
	float run = texture(finish_grain,q*vec2(1.3,.12)).g;
	float mean = textureLod(finish_grain,vec2(.5),9.).g;
	return 1.+amount*clamp((broad-mean)*1.3+(fine-mean)*.55+(run-mean)*1.0*(1.-abs(n.y))+.16*(finish_noise(q*.9)-.5),-.3,.25);
}

void finish_surface(vec3 vertex,vec3 view,mat4 to_world,mat4 to_view,inout vec3 normal,inout vec3 albedo,inout float rough,inout float specular) {
	vec3 p = (to_world*vec4(vertex,1.)).xyz;
	vec3 n = normalize((to_world*vec4(normal,0.)).xyz);
	float range_m = length(vertex);
	float near = 1.-smoothstep(9.,34.,range_m);
	vec2 q = finish_plane(p,n);
	// 거친 면일수록 결이 깊다. 매끈한 칠과 쇠는 거의 평평하게 둔다.
	float coarse = smoothstep(.45,.92,rough);
	vec3 side = abs(n.y)>.7 ? vec3(1.,0.,0.) : normalize(vec3(n.z,0.,-n.x));
	side = normalize(side-n*dot(side,n));
	vec3 up = cross(n,side);
	vec2 bump = texture(finish_relief,q*.62).xy*2.-1.;
	bump += .6*(texture(finish_relief,q*2.3+.37).xy*2.-1.);
	n = normalize(n+(side*bump.x+up*bump.y)*mix(.05,.60,coarse)*near);
	// 재질마다 들쭉날쭉하던 흑백의 끝을 실제 물건의 범위로 모은다.
	float lum = dot(albedo,vec3(.2126,.7152,.0722));
	albedo = mix(albedo,vec3(lum),.10*smoothstep(.25,.6,(max(albedo.r,max(albedo.g,albedo.b))-min(albedo.r,min(albedo.g,albedo.b)))));
	albedo = clamp(albedo,vec3(.018),vec3(.80));
	float grain = texture(finish_grain,q*.83).g-textureLod(finish_grain,vec2(.5),9.).g;
	rough = clamp(rough+grain*.35,.05,1.);
	if (finish_wet>0.) {
		float flat_up = smoothstep(.55,.95,n.y);
		// 낮고 평평한 곳에만 얕게 고인다. 벽은 세로로 젖은 줄이 진다.
		float dip = .62*finish_noise(p.xz*.58)+.26*finish_noise(p.xz*1.9+7.)+.12*finish_noise(p.xz*6.3);
		float pool = flat_up*smoothstep(.50,.64,dip)*smoothstep(.35,1.,finish_wet);
		float streak = smoothstep(.35,.75,.6*finish_noise(q*vec2(4.7,.35))+.4*finish_noise(q*vec2(15.,.9)));
		float damp = finish_wet*(n.y<-.3 ? 0. : mix(.35+.4*streak,1.,flat_up));
		// 물을 먹는 재질일수록 짙어진다.
		albedo *= mix(1.,mix(.86,.58,coarse),damp);
		rough = mix(rough,mix(rough*.55,.20,flat_up),damp);
		rough = mix(rough,.045,pool);
		n = normalize(mix(n,vec3(0.,1.,0.),pool*.93));
		// 고인 물은 바닥색을 삼키고 하늘과 담을 되비춘다.
		albedo *= 1.-.45*pool;
		specular = mix(mix(specular,mix(.5,.8,flat_up),damp),1.,pool);
	}
	normal = normalize((to_view*vec4(n,0.)).xyz);
}
