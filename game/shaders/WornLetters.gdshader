shader_type spatial;
// 바퀴에 닳아 군데군데 벗겨진 길 글씨(N264 H135). 벗겨진 자리로 아스팔트가 드러난다.
uniform vec3 tint : source_color = vec3(.66,.65,.60);
uniform float worn = .46;
varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.,1.,fract(p));
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}

void vertex() {
	at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	float left = .45*noise(at.xz*3.1)+.33*noise(at.xz*11.)+.22*noise(at.xz*46.);
	if (left<worn) discard;
	ALBEDO = tint*(.55+.6*smoothstep(worn,worn+.22,left));
	ROUGHNESS = .95;
	SPECULAR = .18;
}
