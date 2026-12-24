shader_type spatial;
// 숲 바닥. 낙엽이 쌓인 부엽토, 이끼 낀 자리, 사람이 다녀 다져진 흙길을 높이로 겹친다.
uniform sampler2D fallen : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fallen_way : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_way : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_way : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D crumb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D crumb_way : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float crumb_size = .8;
uniform float earth_size = 1.8;
uniform vec3 earth_tint : source_color = vec3(.62,.50,.40);
uniform vec3 crumb_tint : source_color = vec3(1.);
uniform float crumb_gain = 1.;
uniform float finish_wet = 0.;
varying vec3 place;

float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float soft(vec2 p) { vec2 i=floor(p), f=fract(p); f*=f*(3.-2.*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y); }

void vertex() { place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }

void fragment() {
	vec2 p = place.xz;
	mat2 r = mat2(vec2(.8,.6),vec2(-.6,.8));
	float big = soft(p*.43), mid = soft(p*1.7+9.), small = soft(p*6.1);
	vec4 a = texture(fallen,p/2.6), b = texture(fallen,(r*p)/2.23+.37);
	float pick = smoothstep(-.12,.12,(soft(p*.9+31.)-.5)*1.6+(b.a-a.a)*.55);
	vec4 f = mix(a,b,pick);
	vec2 fn = mix(texture(fallen_way,p/2.6).xy*2.-1.,transpose(r)*(texture(fallen_way,(r*p)/2.23+.37).xy*2.-1.),pick);
	vec4 m = texture(moss,p*1.9); vec2 mn = texture(moss_way,p*1.9).xy*2.-1.;
	vec4 e = texture(earth,p/earth_size); vec2 en = texture(earth_way,p/earth_size).xy*2.-1.;
	vec4 q = mix(texture(crumb,p/crumb_size),texture(crumb,(r*p)/crumb_size*.83+.2),smoothstep(.35,.65,mid));
	vec2 qn = mix(texture(crumb_way,p/crumb_size).xy*2.-1.,transpose(r)*(texture(crumb_way,(r*p)/crumb_size*.83+.2).xy*2.-1.),smoothstep(.35,.65,mid));
	// COLOR.r 길, COLOR.g 숲 가장자리(0이면 원래 땅)
	float edge = COLOR.g+(f.a-.5)*.34+(small-.5)*.30;
	if (edge<.5) discard;
	float trod = COLOR.r+(mid-.5)*.42+(small-.5)*.22;
	float path = smoothstep(.40,.62,trod-(f.a-.45)*.62);
	float green = smoothstep(.50,.66,big*.55+mid*.32+small*.16+(m.a-f.a)*.22+COLOR.b*.22-.02)*(1.-path);
	// 발이 자주 닿는 한가운데만 흙이 드러나고 양옆은 밟혀 부스러진 낙엽이다.
	float worn = smoothstep(.62,.92,COLOR.r+(mid-.5)*.55+(small-.5)*.35-(dot(q.rgb,vec3(.5))-.1)*.5);
	vec3 crushed = q.rgb*crumb_tint*crumb_gain*mix(.7,1.15,big);
	vec3 soil = mix(crushed,e.rgb*earth_tint*mix(.62,1.1,small*.6+big*.4),worn*.82);
	en = mix(qn,en,worn);
	vec3 leaves = f.rgb*mix(vec3(.80,.78,.76),vec3(1.14,1.02,.86),big);
	vec3 c = mix(mix(leaves,soil,path),m.rgb*mix(vec3(.82,.95,.72),vec3(1.12,1.08,.76),mid)*mix(.45,1.2,smoothstep(.15,.85,m.a)),green);
	float damp = max(finish_wet,.18*(1.-path));
	ALBEDO = c*mix(1.,.55,damp);
	float pool = finish_wet*path*smoothstep(.52,.72,big*.6+mid*.4+.12-e.r*.3);
	ROUGHNESS = mix(mix(mix(.86,.95,path),.42,finish_wet*(1.-green*.7)),.06,pool);
	SPECULAR = mix(.35,.5,pool);
	vec2 n = mix(mix(fn*1.05,en*.8,path),mn*.9,green)*(1.-pool);
	vec3 up = normalize(NORMAL);
	vec3 east = normalize((VIEW_MATRIX*vec4(1.,0.,0.,0.)).xyz), north = normalize((VIEW_MATRIX*vec4(0.,0.,-1.,0.)).xyz);
	NORMAL = normalize(up*sqrt(max(1.-dot(n,n),.1))+east*n.x+north*n.y);
	AO = mix(mix(mix(.35,1.,f.a),mix(.7,1.,e.r),path),mix(.5,1.,m.a),green); AO_LIGHT_AFFECT = .35;
	BACKLIGHT = m.rgb*green*.12;
}
