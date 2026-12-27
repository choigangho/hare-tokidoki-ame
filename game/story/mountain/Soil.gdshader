shader_type spatial;
// 산비탈의 흙. COLOR.r 밟아 다져진 길, COLOR.g 파헤친 흙, COLOR.b 이끼. 파낸 벽은 가파르므로 세 방향에서 입힌다.
uniform sampler2D fallen : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fallen_way : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_way : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 place;
varying vec3 way;

float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float soft(vec2 p) { vec2 i=floor(p), f=fract(p); f*=f*(3.-2.*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y); }

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	way = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment() {
	vec2 p = place.xz;
	mat2 r = mat2(vec2(.8,.6),vec2(-.6,.8));
	float big = soft(p*.43), mid = soft(p*1.7+9.), small = soft(p*7.3);
	vec4 a = texture(fallen,p/2.6), b = texture(fallen,(r*p)/2.23+.37);
	float pick = smoothstep(-.12,.12,(soft(p*.9+31.)-.5)*1.6+(b.a-a.a)*.55);
	vec4 f = mix(a,b,pick);
	vec2 fn = mix(texture(fallen_way,p/2.6).xy*2.-1.,transpose(r)*(texture(fallen_way,(r*p)/2.23+.37).xy*2.-1.),pick);
	vec3 w = pow(abs(normalize(way)),vec3(4.)); w /= w.x+w.y+w.z;
	vec3 q = place/1.15;
	vec3 e = texture(earth,q.zy).rgb*w.x+texture(earth,q.xz).rgb*w.y+texture(earth,q.xy).rgb*w.z;
	vec2 ex = texture(earth_way,q.zy).xy*2.-1., ey = texture(earth_way,q.xz).xy*2.-1., ez = texture(earth_way,q.xy).xy*2.-1.;
	float tone = dot(e,vec3(.33));
	float dug = smoothstep(.42,.58,COLOR.g+(tone-.3)*.35+(small-.5)*.2);
	float trod = smoothstep(.40,.66,COLOR.r+(mid-.5)*.42+(small-.5)*.22-(f.a-.45)*.6);
	vec4 m = texture(moss,p*1.6);
	float green = smoothstep(.55,.72,big*.5+mid*.3+(m.a-f.a)*.2+COLOR.b*.4)*(1.-trod)*(1.-dug);
	vec3 leaves = f.rgb*mix(vec3(.74,.72,.70),vec3(1.05,.95,.82),big);
	vec3 path = mix(f.rgb*.55,e*vec3(.60,.49,.40),.7);
	// 속흙은 축축해서 겉흙보다 붉고 어둡다.
	vec3 deep = mix(vec3(tone),e,.6)*vec3(.44,.31,.235)*mix(.6,1.05,small);
	ALBEDO = mix(mix(mix(leaves,path,trod),mix(vec3(dot(m.rgb,vec3(.33))),m.rgb,.6)*.5,green),deep,dug);
	ROUGHNESS = mix(.88,.8,dug);
	SPECULAR = .3;
	vec3 n = normalize(way);
	vec3 bump = vec3(ey.x*w.y+ez.x*w.z,ex.y*w.x+ez.y*w.z,-ey.y*w.y+ex.x*w.x)*1.1;
	vec3 lay = vec3(fn.x,0.,-fn.y);
	NORMAL = normalize((VIEW_MATRIX*vec4(normalize(n+mix(lay*mix(1.,.5,trod),bump,max(dug,trod*.6))),0.)).xyz);
	AO = mix(mix(.4,1.,f.a),mix(.55,1.,smoothstep(.1,.5,tone)),max(dug,trod)); AO_LIGHT_AFFECT = .3;
}
