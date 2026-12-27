shader_type spatial;
// 숲의 줄기·뿌리·바위. 밑동과 북쪽, 위를 보는 면에 이끼가 결을 따라 낀다.
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_way : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_way : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float foot = 1.4;
uniform float cover = .5;
// 이끼의 짙기. 손전등만 비추는 밤 숲에서는 낮춰야 형광색으로 뜨지 않는다.
uniform float moss_light = 1.;
uniform vec3 tint : source_color = vec3(1.);
uniform float triplanar = 0.;
uniform float finish_wet = 0.;
varying vec3 place;
varying vec3 way;
// 땅을 판 네모(가운데 x, z, 반 너비). 그 안에 뻗은 뿌리는 삽에 끊겨 나갔다. 줄기는 남긴다.
uniform vec3 dug[6];
varying float rise;
varying float out_from;

float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float soft(vec2 p) { vec2 i=floor(p), f=fract(p); f*=f*(3.-2.*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y); }

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	way = normalize(mat3(MODEL_MATRIX)*NORMAL);
	rise = VERTEX.y;
	out_from = distance(place.xz,MODEL_MATRIX[3].xz);
}

vec4 three(sampler2D s, vec3 p, vec3 w) { return texture(s,p.zy)*w.x+texture(s,p.xz)*w.y+texture(s,p.xy)*w.z; }

void fragment() {
	if (rise<.5 && out_from>.5) {
		for (int i=0;i<6;i++) if (max(abs(place.x-dug[i].x),abs(place.z-dug[i].y))<dug[i].z) discard;
	}
	vec3 w = pow(abs(normalize(way)),vec3(5.)); w /= w.x+w.y+w.z;
	vec4 b; vec2 n;
	if (triplanar>.5) { b = three(bark,place*1.3,w); n = three(bark_way,place*1.3,w).xy*2.-1.; }
	else { b = texture(bark,UV); n = texture(bark_way,UV).xy*2.-1.; }
	vec4 m = three(moss,place*2.6,w); vec2 mn = three(moss_way,place*2.6,w).xy*2.-1.;
	float patch = soft(place.xz*2.1+place.y*1.7)*.5+soft(place.xy*6.3+place.z*5.)*.32+soft(place.zy*17.)*.18;
	float low = exp(-max(rise,0.)/foot);
	float north = clamp(-way.z*.5+way.x*.12+.5,0.,1.);
	float grow = cover*(low*1.15+max(way.y,0.)*.95+north*.38)+patch*.72-.70;
	grow = smoothstep(-.10,.16,grow+(.5-b.a)*.34+(m.a-.5)*.2);
	vec3 bare = b.rgb*tint*mix(.5,1.12,b.a);
	bare = mix(bare,bare*vec3(.86,1.,.80)+vec3(.006,.012,.004),clamp(patch*1.5-.5,0.,1.)*.6);
	vec3 green = m.rgb*mix(vec3(.80,.92,.7),vec3(1.12,1.08,.74),patch)*mix(.42,1.25,smoothstep(.15,.85,m.a));
	green = mix(vec3(dot(green,vec3(.3,.5,.2))),green,mix(.55,1.,moss_light))*moss_light;
	ALBEDO = mix(bare,green,grow)*mix(1.,.55,finish_wet*(1.-.5*grow));
	ROUGHNESS = mix(mix(.92,.97,grow),.38,finish_wet*(1.-grow));
	SPECULAR = .3;
	vec2 rough = mix(n*1.1,mn*1.3,grow);
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
	vec3 face = normalize(NORMAL);
	vec2 ux = triplanar>.5 ? dFdx(place.xz+place.xy) : dFdx(UV), uy = triplanar>.5 ? dFdy(place.xz+place.xy) : dFdy(UV);
	vec3 t = cross(py,face)*ux.x+cross(face,px)*uy.x, d = cross(py,face)*ux.y+cross(face,px)*uy.y;
	float size = inversesqrt(max(max(dot(t,t),dot(d,d)),1e-12));
	NORMAL = normalize(face*sqrt(max(1.-dot(rough,rough),.1))+(t*rough.x+d*rough.y)*size);
	AO = COLOR.r*mix(mix(.45,1.,b.a),mix(.55,1.,m.a),grow); AO_LIGHT_AFFECT = .3;
	BACKLIGHT = green*grow*.18;
}
