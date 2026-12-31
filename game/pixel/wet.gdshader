shader_type spatial;
// 젖은 길바닥. 아래에서 올려다본 화면(mirror)을 점마다 한 번씩만 읽어 비침도 도트로 찍힌다.
render_mode cull_disabled, specular_disabled;
#include "res://pixel/dusk.gdshaderinc"
uniform float reach = 60.;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wet : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform vec2 dots = vec2(32.);
uniform float ppm = 64.;
// 길보다 낮은 방이 있는 자리(세계 x0, z0, x1, z1). 여기는 길바닥을 깔지 않는다.
uniform vec4 pit = vec4(0.);
uniform vec4 pit_book = vec4(0.);
uniform vec4 pit_fog = vec4(0.);
// 가는 배수구(Floor.gd): 두 줄의 가운데 z, 반 너비, 서쪽 끝과 동쪽 끝 x. 이만큼 길바닥을 파낸다.
uniform vec3 slit = vec3(0.);
uniform vec2 slit_x = vec2(0.);
// 1이면 도트 그림은 그대로 두고 빛만 매끄럽게(고운 화면), 0이면 빛과 안개도 점으로 끊는다.
uniform float fine = 1.;
// 0보다 크면 물기 없이 닳아 반들거리는 돌: 색이 짙어지지 않고 웅덩이도 물결도 없이, 낮게 볼 때만 이만큼 흐리게 비친다.
uniform float polish = 0.;
// 영상(Reel.gd)의 비: 0보다 크면 빗방울 하나하나가 둥근 물결을 만든다. now 는 그 컷의 시각
uniform float rainy = 0.;
uniform float now = 0.;
varying vec3 at;
varying vec3 across;
varying vec3 downward;
varying vec2 cell;

float grid(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.));
	const int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(m[q.y * 4 + q.x]) + .5) / 16.;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// 물결의 기울기(xz)와 마루의 밝기(z)
vec3 rings(vec2 p) {
	vec3 sum = vec3(0.);
	for (int k = 0; k < 3; k++) {
		float size_ = .26 + .13 * float(k); vec2 g = p / size_ + float(k) * 7.3, id = floor(g);
		for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) {
			vec2 c = id + vec2(float(x), float(y)); float life = .55 + .35 * hash(c + 3.1), run = now / life + hash(c + float(k)), turn = floor(run), t = fract(run);
			vec2 o = (g - c - vec2(hash(c + turn * 1.7), hash(c + turn * 2.9 + 5.))) * size_; float r = length(o), front = t * .19 * (.6 + .6 * hash(c + turn));
			float w = (r - front) / (.007 + .010 * t), a = exp(-w * w * .5) * (1. - t) * (1. - t); sum.xy += o / max(r, .004) * a * -w; sum.z += a;
		}
	}
	return sum;
}

// 골목에서 들이치는 비(Squall.gd). leak: 골목의 서쪽·동쪽 끝 x, 지붕이 시작되는 z, 비가 닿는 깊이(m). leak_drain: 물이 빠지는 배수구 z
uniform vec4 leak = vec4(0.);
uniform float leak_drain = -2.32;
float puff(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
	return mix(mix(hash(i), hash(i + vec2(1., 0.)), f.x), mix(hash(i + vec2(0., 1.)), hash(i + 1.), f.x), f.y);
}
// x 젖은 정도, y 고인 정도, z 배수구로 흐르는 물의 반짝임. seam_ 은 돌 틈(1이면 틈)
vec3 leaked(vec2 p, float seam_) {
	float in_ = p.y - leak.z; vec2 q = p - vec2(max(in_, 0.) * .26, 0.);      // 바람에 밀려 동쪽으로 비껴 든다
	float side = min(q.x - leak.x, leak.y - q.x) + (puff(p * vec2(1.7, 2.3) + 9.) - .5) * .9;
	float reach_ = leak.w * (.55 + .80 * puff(vec2(q.x * .75 + 3., .5)) + .35 * (puff(vec2(q.x * 2.9, 7.)) - .5));
	float m = min(1. - in_ / reach_, side * .85 + .35);
	float rough = puff(p * 2.6) * .5 + puff(p * 7.3 + 4.) * .3 + puff(p * 21.) * .2;
	float damp = smoothstep(.0, .22, m - .34 + rough * .80 + seam_ * .45);
	// 끝자락에는 방울 자국만 점점이
	vec2 g = p * 15., c = floor(g); float h = hash(c + 5.); vec2 o = vec2(hash(c + 1.7), hash(c + 8.1)) * .6 + .2;
	float spot = step(length(g - c - o), .12 + .26 * h) * step(h, clamp(m + .55, 0., .8));
	damp = max(damp, spot * step(-.55, m) * .85);
	float pool = smoothstep(.02, .05, m - .34 + (puff(p * 1.35 + 2.) - .5) * 1.1 + (puff(p * 5.) - .5) * .16 + seam_ * .10);
	// 배수구까지 돌 틈을 따라 구불거리며 흐르는 가는 물길
	float run = 0., thin = smoothstep(.0, .12, m + .25) * step(p.y, leak_drain);
	for (int i = 0; i < 5; i++) {
		float k = float(i), x = mix(leak.x + .5, leak.y - .4, (k + .15 + .7 * hash(vec2(k, 3.))) / 5.) + (puff(vec2(p.y * 1.3, k * 9.)) - .5) * .50 + (puff(vec2(p.y * 6., k * 5.)) - .5) * .05;
		float w = .016 + .022 * puff(vec2(p.y * 3., k)), d = abs(p.x - x);
		run = max(run, step(d, w) * (.10 + .60 * step(.66, puff(vec2(p.x * 46., (p.y - now * (.42 + .16 * hash(vec2(k, 1.)))) * 9.)))));
		damp = max(damp, smoothstep(w * 3.5, w, d + rough * .02) * thin); 
	}
	return vec3(clamp(damp, 0., 1.), pool, run * thin);
}

// 서쪽 어귀. mouth: 지붕이 시작되는 x, 젖어 드는 깊이(m), 길의 북쪽·남쪽 끝 z. 0 이면 끈다
uniform vec4 mouth = vec4(0.);
// 지붕 밖의 돌을 안쪽과 같은 돌로 맞추는 밝기
uniform float kin = 1.;
// 젖은 신발 자국. 사람이 드나드는 줄을 따라 안으로 갈수록 옅어진다
float prints(vec2 p, float in_) {
	float most = 0.;
	for (int i = 0; i < 7; i++) {
		float k = float(i), slant = (hash(vec2(k, 4.)) - .5) * .16, z = mix(mouth.z + .9, mouth.w - 1.1, (k + .5) / 7.) + (hash(vec2(k, 2.)) - .5) * .5 + slant * in_;
		if (abs(p.y - z) > .3) continue;
		float step_ = .60 + .12 * hash(vec2(k, 6.)), run = in_ / step_ + hash(vec2(k, 8.)), n = floor(run), foot = mod(n, 2.) * 2. - 1.;
		vec2 o = vec2((fract(run) - .5) * step_ + (hash(vec2(n, k)) - .5) * .06, p.y - z - foot * .085); o.y -= foot * o.x * .14;
		float sole = max(step(length(o * vec2(1., 1.9) - vec2(.045, 0.)), .092), step(length(o * vec2(1., 1.25) + vec2(.105, 0.)), .042));      // 앞창과 뒤꿈치
		float left_ = 1. - in_ / (mouth.y * (1.1 + 1.0 * hash(vec2(k, 9.))));      // 걸을수록 마른다
		most = max(most, sole * step(puff(p * 34.) * .6 + hash(vec2(n, k + 3.)) * .2, left_ * 1.6));
	}
	return most;
}
// leaked() 처럼 x 젖은 정도, y 고인 정도, z 반짝임
vec3 blown_in(vec2 p, float seam_) {
	float in_ = p.x - mouth.x, side = min(p.y - mouth.z, mouth.w - p.y);
	float reach_ = mouth.y * (.42 + .75 * puff(vec2(p.y * .62 + 5., 1.5)) + .40 * (puff(vec2(p.y * 2.3, 6.)) - .5)) * (.80 + .20 * smoothstep(.0, 1.4, side));
	float m = 1. - in_ / reach_, rough = puff(p * 1.9 + 3.) * .5 + puff(p * 6.1 + 4.) * .3 + puff(p * 21.) * .2;
	float damp = smoothstep(.0, .24, m - .42 + rough * .85 + seam_ * .42);
	vec2 g = p * 15., c = floor(g); float h = hash(c + 5.); vec2 o = vec2(hash(c + 1.7), hash(c + 8.1)) * .6 + .2;
	float spot = step(length(g - c - o), .12 + .26 * h) * step(h, clamp(m * .8 + .62, 0., .8));
	damp = max(damp, spot * step(-.75, m) * .85);
	damp = max(damp, prints(p, in_));
	float pool = smoothstep(.02, .05, m - .46 + (puff(p * 1.15 + 6.) - .5) * 1.2 + (puff(p * 5.) - .5) * .16);
	return vec3(clamp(damp, 0., 1.), pool, 0.);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	across = (MODEL_MATRIX * vec4(TANGENT, 0.)).xyz;
	downward = (MODEL_MATRIX * vec4(BINORMAL, 0.)).xyz;
}

void fragment() {
	bool door = false;
	if (at.x > pit.x && at.z > pit.y && at.x < pit.z && at.z < pit.w) discard;
	if (at.x > pit_fog.x && at.z > pit_fog.y && at.x < pit_fog.z && at.z < pit_fog.w) discard;
	if (at.x > pit_book.x && at.z > pit_book.y && at.x < pit_book.z && at.z < pit_book.w) discard;
	if (slit.z > 0. && at.x > slit_x.x && at.x < slit_x.y && min(abs(at.z - slit.x), abs(at.z - slit.y)) < slit.z) discard;
	// 점 가운데의 색만 읽고, 고운 화면에서는 점과 점의 경계만 화면 한 점 너비로 잇는다.
	vec2 q = UV * dots;
	vec2 wide = max(fwidth(q), vec2(1e-4));
	vec2 seam = floor(q + .5);
	vec2 uv = mix(floor(q) + .5, seam + clamp((q - seam) / wide, -.5, .5), fine) / dots;
	vec2 gx = dFdx(UV), gy = dFdy(UV);
	vec4 c = textureGrad(art, uv, gx, gy);
	c.rgb *= mix(1., kin, smoothstep(-46., -38., at.x));
	if (c.a < .5) discard;
	cell = floor(UV * dots);
	vec2 off = (cell + .5 - UV * dots) / ppm;
	vec3 snapped = at + across * off.x + downward * off.y;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(snapped, 1.)).xyz;
	float w = textureGrad(wet, uv, gx, gy).r;
	float puddle = step(.9, w), damp = 0., creek = 0., sheen = polish;
	door = mouth.y > 0. && polish > 0. && at.y < .3 && at.y > -.2 && at.x > mouth.x - 1. && at.x < mouth.x + mouth.y * 2.6;
	if (door || leak.w > 0. && at.y < .3 && at.y > -.2 && at.x > leak.x - 2. && at.x < leak.y + 3. && at.z > leak.z - .3 && at.z < leak.z + leak.w * 2.) {
		sheen *= .30 + .70 * (door ? smoothstep(mouth.y * 1.2, mouth.y * 2.4, at.x - mouth.x) : smoothstep(leak.w * 1.2, leak.w * 2., at.z - leak.z));      // 젖은 데가 도드라지게 둘레의 마른 돌은 덜 비친다
		vec3 tone = textureLod(art, (floor(UV * dots) + .5) / dots, 0.).rgb, mean = textureLod(art, uv, 4.).rgb;
		float seam_ = smoothstep(.10, .45, 1. - dot(tone, vec3(.33)) / max(dot(mean, vec3(.33)), .01));
		vec2 spot_ = (floor(snapped.xz * 96.) + .5) / 96.; vec3 l = door ? blown_in(spot_, seam_) : leaked(spot_, seam_);
		damp = l.x; creek = l.z; puddle = max(puddle * step(polish, .001), l.y); w = mix(w, max(w, .72), damp);
	}
	vec4 p0 = PROJECTION_MATRIX * vec4(VERTEX, 1.);
	vec4 p1 = PROJECTION_MATRIX * vec4(LIGHT_VERTEX, 1.);
	vec2 to = p1.xy / p1.w - p0.xy / p0.w;
	to.y *= sign((p0.y / p0.w) * (SCREEN_UV.y - .5) + 1e-9);
	vec2 look = SCREEN_UV + to * .5;
	look.y = 1. - look.y;
	float beat = floor(TIME * 7.);
	float n = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5);
	float near = clamp(6. / length(VERTEX), .15, 1.);
	// 웅덩이는 빗방울에 한 줄씩 흔들리고, 젖기만 한 돌은 위아래로 길게 번진다.
	vec3 clear = texture(mirror, look + vec2(sin(cell.y * 1.9 + cell.x * .35 + beat * 2.1) * .005 * near, sin(cell.x * .8 + beat * 1.7) * .004 * near)).rgb;
	vec3 ring = vec3(0.);
	if (rainy > 0. && length(VERTEX) < 22. && (polish <= 0. || damp > .5)) {
		ring = rings((floor(at.xz * 190.) + .5) / 190.) * smoothstep(22., 9., length(VERTEX)) * rainy;
		clear = texture(mirror, look + ring.xy * .030 * near + vec2(0., (n - .5) * .004 * near)).rgb;
	} else if (rainy > 0.) clear = texture(mirror, look).rgb;
	vec3 smear = vec3(0.);
	float sum = 0.;
	for (int i = -3; i < 9; i++) {
		float k = 1. - abs(float(i) - 1.) / 9.;
		vec3 s = texture(mirror, look + vec2((n - .5) * mix(.022, .012, fine), (float(i) + n - .5) * .026) * near).rgb;
		smear += s * s * k; sum += k;
	}
	smear = sqrt(smear / sum);
	float graze = pow(1. - clamp(dot(normalize(VIEW), NORMAL), 0., 1.), 1.6);
	vec3 seen = mix(smear * mix(.55 + .75 * n, .85 + .3 * n, fine), clear, puddle);
	seen *= 1. + clamp(ring.x + ring.y, -.6, 1.) * mix(.25, .5, puddle);
	seen += (vec3(.030, .040, .056) + seen * .5) * clamp(ring.z, 0., 1.) * mix(.35, 1., puddle);
	float amount = mix(clamp(w * 1.1, 0., 1.) * mix(.35, .95, graze), mix(.6, .95, graze), puddle);
	bool same = door || kin > 1.;      // 어귀의 돌: 젖어도 마른 돌의 6할 남짓 밝기. 나머지 차이는 비침이 만든다
	c.rgb *= same ? mix(1., .62, smoothstep(.1, .7, w)) * mix(1., .80, puddle) : mix(1., .5, w) * mix(1., .45, puddle);
	if (polish > 0. && damp > 0.) {      // 마른 돌에서 젖은 돌로: 틈부터 짙어지고 비친다
		vec3 bare = textureGrad(art, uv, gx, gy).rgb * (door ? mix(.78, 1., smoothstep(0., mouth.y * 2.6, at.x - mouth.x)) : 1.); float k = floor(damp * 4. + .5) / 4.;
		c.rgb = mix(bare, c.rgb * (door ? 1. : .62), k); seen = mix(smear * (.94 + .12 * n), seen, k); amount = mix(sheen * w * mix(.12, 1., graze), amount, k);
		seen = mix(seen, clear, k * .45 * (1. - puddle)); amount = max(amount, k * mix(.30, .85, graze)); if (door) amount *= mix(1., mix(.62, 1., puddle), k);      // 천장이 밝게 비쳐 젖은 데가 도로 밝아지지 않게
		seen += (smear * .8 + vec3(.05, .07, .10)) * creek; amount = max(amount, creek * .9);
	} else if (polish > 0.) {
		c.rgb = textureGrad(art, uv, gx, gy).rgb * (door ? mix(.78, 1., smoothstep(0., mouth.y * 2.6, at.x - mouth.x)) : 1.);
		seen = smear * (.94 + .12 * n);
		amount = sheen * w * mix(.12, 1., graze);
	}
	if (polish > 0.) amount *= mix(1., .12, smoothstep(34., 80., length(VERTEX)));      // 비친 그림은 70m 까지만 그려진다. 그 너머는 하늘만 비쳐 바닥이 하얗게 뜬다
	ALBEDO = c.rgb;
	EMISSION = c.rgb * SHADE + seen * amount;
	float g = 0.;
	// 멀어질수록 노을빛 공기가 몇 단으로 끼운다.
	float far = clamp((length(VERTEX) - 16.) / reach, 0., 1.);
	far = mix(floor(far * 8. + grid(FRAGCOORD.xy)) / 8., far, fine);
	EMISSION += HAZE * far * (1. - g * .7);
	ROUGHNESS = 1.;
}

void light() {
	float face = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.);
	float a = face * ATTENUATION;
	// 여섯 단으로 끊고 사이는 점을 엇갈려 찍는다.
	a = sqrt(clamp(a, 0., 2.5));
	a = mix(floor(a * 6. + mix(.5, grid(cell), .7)) / 6., a, fine);
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
}
