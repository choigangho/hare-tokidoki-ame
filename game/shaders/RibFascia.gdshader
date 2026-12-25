shader_type spatial;
// 보도 지붕의 골함석. 세로 골 하나하나가 볼록하고, 골을 따라 먼지와 녹물이 내려온다.
uniform vec3 tint : source_color;
uniform float pitch = .125;
// 1 이면 지붕 밑면처럼 가로지르는 골
uniform bool under = false;
varying vec3 place;
varying vec3 facing;
varying vec3 along;

float hash(float p) {
	return fract(sin(p*127.1)*43758.55);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i.x+i.y*57.),hash(i.x+1.+i.y*57.),f.x),mix(hash(i.x+i.y*57.+57.),hash(i.x+i.y*57.+58.),f.x),f.y);
}
void vertex() {
	vec3 extent = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	place = VERTEX*extent;
	facing = normalize(mat3(MODEL_MATRIX)*NORMAL);
	along = normalize(MODEL_MATRIX[0].xyz);
}
void fragment() {
	float u = place.x/pitch;
	float fade = 1.-smoothstep(.12,.55,fwidth(u));
	float at = fract(u);
	// 넓은 평면과 좁은 골이 번갈아 온다.
	float left = smoothstep(.0,.07,at)*(1.-smoothstep(.07,.14,at));
	float right = smoothstep(.22,.29,at)*(1.-smoothstep(.29,.36,at));
	float valley = smoothstep(.05,.12,at)*(1.-smoothstep(.24,.31,at));
	float drip = noise(vec2(place.x*13.,place.y*.7));
	float dirt = noise(vec2(place.x*1.3,place.y*2.));
	vec3 tone = tint*(1.-.24*valley*fade)*(1.-.16*smoothstep(.5,.85,drip)-.10*dirt);
	if (!under) {
		tone = mix(tone,vec3(.17,.085,.045),.35*smoothstep(.80,.95,drip)*smoothstep(-.1,-.5,place.y));
	}
	vec3 n = normalize(facing+along*(right-left)*.75*fade);
	NORMAL = normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	ALBEDO = tone;
	ROUGHNESS = .58;
}
