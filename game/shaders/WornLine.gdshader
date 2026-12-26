shader_type spatial;
// 바퀴에 닳아 부스러진 흰 선. 칠이 떨어진 자리는 비워 밑의 아스팔트가 그대로 보인다.
render_mode depth_draw_opaque;
uniform vec3 paint : source_color = vec3(.79,.78,.75);
// 칠이 남은 정도. 1이면 성한 선이다.
uniform float left = .6;
varying vec2 place;

float speck(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	vec4 h = fract(sin(vec4(dot(i,vec2(12.71,31.17)),dot(i+vec2(1.,0.),vec2(12.71,31.17)),dot(i+vec2(0.,1.),vec2(12.71,31.17)),dot(i+vec2(1.,1.),vec2(12.71,31.17))))*437.585);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment() {
	float px = max(length(dFdx(place)),length(dFdy(place)));
	// 한 뼘 크기로 넓게 떨어진 자리와 잔돌 사이로 패인 자리. 멀어지면 고른 옅은 선으로 풀린다.
	float wide = speck(place*5.3);
	float stone = mix(speck(place*43.),.5,smoothstep(.008,.024,px));
	float grit = mix(speck(place*110.+7.),.5,smoothstep(.003,.010,px));
	float hold = wide*.42+stone*.36+grit*.22;
	float edge = .045+px*2.2;
	float line = mix(.72,.28,left);
	ALBEDO = paint*(.84+.20*stone);
	ALPHA = .96*smoothstep(line-edge,line+edge,hold);
	ROUGHNESS = .86;
}
