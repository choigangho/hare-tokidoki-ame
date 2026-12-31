shader_type spatial;
// 몸, 머리, 두 팔, 든 것을 따로 찍은 그림을 깊이대로 겹쳐 한 사람을 만든다(tools/pixel/passers.py, Passers.gd).
// 그림의 R 은 색이 아니라 재료와 밝기의 번호라, 같은 그림을 사람마다 다른 색(ramp)으로 입힌다. 빛은 dot.gdshader 와 같다.
render_mode cull_disabled, specular_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
const int LAYERS = 7;
uniform sampler2D part[7] : filter_nearest, repeat_disable;
uniform vec4 spot[7];      // 그 그림에서 칸이 시작하는 점, 판에서 옮길 점
uniform vec4 box[7];       // 판에서 칸이 놓인 네모(너비 0 이면 빈 겹)
uniform vec4 bend[7];      // 깊이를 옮길 값, 뒤집기, 절반 그림이면 1
uniform sampler2D ramp : source_color, filter_nearest, repeat_disable;
uniform vec2 canvas = vec2(288., 392.);
uniform float ppm = 192.;
uniform float fine = 1.;
uniform float reach = 60.;
uniform float open_sky = 1.;
uniform float gone = 0.;      // 1 이면 다 사라졌다. 점점이 흩어진다
uniform float wet = 0.;
varying vec3 at;
varying vec3 across;
varying vec3 downward;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	across = normalize((MODEL_MATRIX * vec4(TANGENT, 0.)).xyz);
	downward = normalize((MODEL_MATRIX * vec4(BINORMAL, 0.)).xyz);
}

// 판의 한 점에서 맨 앞에 있는 겹: 번호, 면의 방향, 깊이(빈칸이면 -9)
vec4 front(ivec2 p, int lod) {
	vec4 best = vec4(0., 0., 0., -9.);
	for (int i = 0; i < LAYERS; i++) {
		if (box[i].z < .5) continue;
		ivec2 q = p - ivec2(spot[i].zw);
		bool flip = bend[i].y > .5;
		if (flip) q.x = int(canvas.x) - 1 - q.x;
		q -= ivec2(box[i].xy);
		if (q.x < 0 || q.y < 0 || q.x >= int(box[i].z) || q.y >= int(box[i].w)) continue;
		int half_ = int(bend[i].z);
		vec4 c = texelFetch(part[i], (q + ivec2(spot[i].xy)) >> max(lod, half_), max(lod - half_, 0));
		if (c.r < .002) continue;
		float z = (c.a * 255. - 1.) / 254. * 1.28 - .64 + bend[i].x;
		if (z > best.w) best = vec4(c.r, flip ? 1.004 - c.g : c.g, c.b, z);
	}
	return best;
}

vec3 tone(ivec2 p, vec4 c, int lod) {
	int n = int(c.x * 255. + .5) - 1, step_ = n % 7;
	if (lod == 0) {      // 테두리와, 앞에 겹친 팔이나 머리가 드리우는 그늘
		vec4 r = front(p + ivec2(1, 0), 0), l = front(p - ivec2(1, 0), 0), u = front(p - ivec2(0, 1), 0);
		if (r.w < -8. || l.w < -8. || u.w < -8.) step_ -= 1;
		else if (max(max(l.w, u.w), r.w) > c.w + .03) step_ -= 1;
	}
	return texelFetch(ramp, ivec2(1 + n / 7 * 7 + max(step_, 0), 0), 0).rgb;
}

// 셈이 터진 값(무한대, 수가 아닌 것). 견주는 식은 그래픽 번역기가 바꿔 버리기도 하므로 비트로 본다
bool burst(vec3 v) { uvec3 b = floatBitsToUint(v) & uvec3(0x7f800000u); return b.x == 0x7f800000u || b.y == 0x7f800000u || b.z == 0x7f800000u || max(abs(v.x), max(abs(v.y), abs(v.z))) > 1e4; }

void fragment() {
	vec2 q = UV * canvas;
	vec2 dx = dFdx(q), dy = dFdy(q);
	float wide = max(length(dx), length(dy));
	int lod = clamp(int(floor(log2(max(wide * .75, 1.)))), 0, 3);
	vec3 sum = vec3(0.);
	float n = 0.;
	if (fine > .5) {
		const vec2 taps[4] = {vec2(-.125, -.375), vec2(.375, -.125), vec2(-.375, .125), vec2(.125, .375)};
		for (int i = 0; i < 4; i++) {
			ivec2 p = ivec2(floor(q + dx * taps[i].x + dy * taps[i].y));
			vec4 c = front(p, lod);
			if (c.w > -8.) { sum += tone(p, c, lod); n += 1.; }
		}
	} else {
		vec4 c = front(ivec2(floor(q)), lod);
		if (c.w > -8.) { sum = tone(ivec2(floor(q)), c, lod); n = 4.; sum *= 4.; }
	}
	if (n < 1.5) discard;
	if (gone > 0. && gone > hash(floor(q / 2.))) discard;
	if (smoothstep(.18, .75, length(VERTEX)) < grid4(FRAGCOORD.xy / 2.)) discard;      // 얼굴 바로 앞까지 온 사람은 비켜 준다
	vec3 c = sum / n * mix(1., .80, wet);
	vec2 cell = floor(q);
	vec4 mid = front(ivec2(cell), lod);
	vec2 off = (cell + .5 - q) / ppm;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(at + across * off.x + downward * off.y, 1.)).xyz;
	vec3 out_ = normalize(FRONT_FACING ? NORMAL : -NORMAL), up = (VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz;
	if (mid.w > -8.) {
		vec3 b = vec3(mid.yz * 2. - 1., 0.);
		b.z = sqrt(max(0., 1. - dot(b.xy, b.xy)));
		NORMAL = normalize(cross(up, out_) * b.x + up * b.y + out_ * b.z);
	}
	ALBEDO = c;
	EMISSION = c * shade(open_sky, (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y);
	float far = clamp((length(VERTEX) - 16.) / reach, 0., 1.);
	far = mix(floor(far * 8. + grid4(FRAGCOORD.xy)) / 8., far, fine);
	EMISSION += HAZE * far;
	if (burst(NORMAL)) NORMAL = vec3(0., 0., 1.);
	if (burst(LIGHT_VERTEX)) LIGHT_VERTEX = VERTEX;
	if (burst(EMISSION)) EMISSION = vec3(0.);
	if (burst(ALBEDO)) ALBEDO = vec3(0.);
	ROUGHNESS = 1.;
}

void light() {
	float face = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.);
	float a = sqrt(clamp(face * ATTENUATION, 0., 2.5));
	a = mix(floor(a * 6. + .5) / 6., a, fine);
	vec3 lit = a * a * LIGHT_COLOR / PI;
	if (!burst(lit)) DIFFUSE_LIGHT += lit;
}
