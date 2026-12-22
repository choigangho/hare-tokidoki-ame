shader_type spatial;
// 가슴과 배의 솜털. 살갗을 조금씩 부풀린 막 여러 겹에 가는 털 끝만 남긴다. layer 는 뿌리 0, 끝 1
render_mode cull_disabled;
uniform float layer = .5;
uniform float longest = .008;      // 가장 긴 솜털(m)
uniform float fine = 1.;
uniform vec3 sheen : source_color = vec3(0.);
varying vec3 rest;
varying vec3 tint;
varying float len;

float hash3(vec3 p) {
	p = fract(p*vec3(.1031,.1030,.0973));
	p += dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);
}

void vertex() {
	rest = vec3(UV,UV2.x);
	tint = COLOR.rgb;
	len = COLOR.a;
	// 끝으로 갈수록 깃결을 따라 눕는다
	VERTEX += (NORMAL*layer*(1.-.25*layer)+TANGENT*layer*layer*.75)*longest*len;
}

void fragment() {
	if (len<.10) {
		discard;
	}
	// 깃결을 따라 길고 옆으로 가는 털
	vec3 p = rest*vec3(260.,620.,620.)*fine;
	float clump = noise3(rest*vec3(70.,150.,150.)*fine);
	float hair = noise3(p)*.62+noise3(p*2.1+7.)*.38;
	if (hair+.22*(clump-.5)<.22+.46*layer) {
		discard;
	}
	vec3 c = tint*(.80+.30*layer)*(.90+.22*clump);
	c += sheen*pow(clamp(dot(NORMAL,normalize(VIEW+vec3(.2,.6,.3))),0.,1.),5.)*smoothstep(.0,.12,tint.g-tint.r);
	ALBEDO = c;
	ROUGHNESS = .92;
	SPECULAR = .12;
	BACKLIGHT = c*.25;
}
