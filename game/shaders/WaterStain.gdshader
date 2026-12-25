shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// 시멘트 턱에서 흘러내린 검은 물때. UV.x 는 가로 길이(m), UV.y 는 위에서 아래로 0~1.
uniform vec3 soot : source_color = vec3(.17,.16,.13);
uniform float thick = .8;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.55);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}

void fragment() {
	float bend = noise(vec2(UV.x*5.,UV.y*3.))*.03;
	float x = UV.x+bend;
	float far = pow(noise(vec2(x*7.,1.)),1.6)*.75+.30*noise(vec2(x*31.,5.));
	float run = 1.-smoothstep(far*.25,far+.06,UV.y);
	float thread = .45+.55*smoothstep(.25,.7,noise(vec2(x*46.,UV.y*1.7)));
	float speck = .6+.4*noise(vec2(x*120.,UV.y*60.));
	float lip = (1.-smoothstep(.0,.16,UV.y))*(.35+.5*noise(vec2(x*9.,8.)));
	ALBEDO = soot;
	ALPHA = clamp(max(run*thread,lip)*speck*thick,0.,.92);
	ROUGHNESS = .95;
	SPECULAR = .2;
}
