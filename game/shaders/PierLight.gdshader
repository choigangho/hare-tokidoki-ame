shader_type spatial;
// 바닷바람에 바랜 도장과 링 밑으로 흐른 빗물. 축 방향은 등표의 로컬 좌표로 고정한다.
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
varying vec3 n;
void vertex(){
	p = VERTEX;
	n = NORMAL;
}
void fragment(){
	vec2 wall = vec2(p.x+p.z*.76,p.y);
	vec2 side = vec2(p.z-p.x*.76,p.y);
	vec2 uv = abs(n.y)>.8 ? p.xz : (abs(n.x)>abs(n.z) ? p.zy : p.xy);
	float grain = texture(stone,uv*.8).r;
	float salt = texture(grit,wall*vec2(1.4,.47)).g;
	float drip = texture(grit,side*vec2(4.8,.31)).b;
	float h = p.y;
	float below = mod(1.04-h,1.24);
	float ledge = exp(-below*6.)*step(.62,h)*(1.-step(4.66,h));
	if(p.z<-.825 && abs(p.x)<.39 && h<2.48) ledge=0.;
	float foot = 1.-smoothstep(.2,.92,h+salt*.25);
	float cap = exp(-abs(h-4.68)*3.);
	float wash = smoothstep(.08,.55,drip+salt*.32);
	float rust = (ledge*.26+foot*.54+cap*.34)*wash;
	vec3 tint = COLOR.rgb*clamp(.65+.69*grain+.31*salt,.64,1.04);
	tint *= 1.-.26*foot-.19*ledge-.34*cap;
	ALBEDO = mix(tint,vec3(.185,.096,.038),rust);
	ROUGHNESS = .83;
}
