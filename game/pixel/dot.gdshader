shader_type spatial;
// 도트 그림 한 장을 입은 면. 빛과 그림자를 점(1/96 m) 한가운데에서 셈해서, 한 점 안에서는 밝기가 갈리지 않는다.
render_mode cull_disabled, specular_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D glow : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform vec2 dots = vec2(32.);
// 1 m 에 찍힌 점 수
uniform float ppm = 96.;
// 여러 동작을 모은 그림이면 가로세로 칸 수와 지금 칸, 그리고 면의 방향을 담은 그림
uniform vec2 sheet = vec2(1.);
instance uniform vec2 cell_at = vec2(0.);
uniform sampler2D bump : filter_nearest_mipmap, hint_default_black;
uniform float bumpy = 0.;
// 문에 건 천(Noren.gd): 세로로 갈라진 폭 수, 폭마다 매듭의 가로세로 수, 매듭의 자리를 담은 그림
uniform float strips = 0.;
uniform vec2 knots = vec2(5., 12.);
uniform sampler2D hung : filter_nearest, repeat_disable;
// 1이면 내 손이다. 눈앞에서도 비켜 주지 않는다.
uniform float mine = 0.;
// 1이면 도트 그림은 그대로 두고 빛만 매끄럽게(고운 화면), 0이면 빛과 안개도 점으로 끊는다.
uniform float fine = 1.;
uniform float shine = 1.0;
// 저녁 공기가 다 끼는 거리(m)와 하늘에서 오는 바탕빛의 배율. 상점가 밖의 마을은 둘 다 크다(Village.gd)
uniform float reach = 60.;
uniform float open_sky = 1.;
uniform float blink = 0.;
// 같은 집을 한 번 더 세울 때 덧입히는 색(Longer.gd)
uniform vec3 tint = vec3(1.);
// 물갈기한 돌의 윤기: 0보다 크면 낮게 볼수록 노을 하늘이 길게 비친다. slab 은 돌 한 장의 크기(m)로, 장마다 조금씩 달리 비친다
uniform float gloss = 0.;
uniform vec2 slab = vec2(0.);
// 난간 사이의 바닥(육교): 가운데 x, 반너비, 바닥 높이, 켬. 난간이 트인 z 둘과 지붕이 덮인 z 둘
uniform vec4 hall = vec4(0.);
uniform vec4 hall_z = vec4(0.);
varying vec3 at;
varying vec3 across;
varying vec3 downward;
varying vec2 cell;
// 화면 한 점에 그림의 점이 몇 개 드는가. 한적한 자리(px_low_mix)에서만 잰다
varying float many;

// 매듭 넷을 지나는 곡선의 몫과 기울기
vec4 curve(float t) { return .5 * vec4(-t + 2. * t * t - t * t * t, 2. - 5. * t * t + 3. * t * t * t, t + 4. * t * t - 3. * t * t * t, -t * t + t * t * t); }
vec4 slope(float t) { return .5 * vec4(-1. + 4. * t - 3. * t * t, -10. * t + 9. * t * t, 1. + 8. * t - 9. * t * t, -2. * t + 3. * t * t); }

void vertex() {
	if (strips > 0.) {
		vec2 g = vec2(UV2.y, UV.y * (knots.y - 1.));
		vec2 k = min(floor(g), knots - 2.);
		vec4 a = curve(g.x - k.x), b = curve(g.y - k.y), da = slope(g.x - k.x), db = slope(g.y - k.y);
		vec3 mid = vec3(0.), right = vec3(0.), down = vec3(0.);
		for (int j = 0; j < 4; j++) for (int i = 0; i < 4; i++) {
			// 가장자리 밖의 매듭은 안쪽에서 곧게 이어 만든다.
			vec2 c = k + vec2(float(i), float(j)) - 1., m = clamp(c, vec2(0.), knots - 1.), w = m * 2. - c;
			ivec2 o = ivec2(int(UV2.x * knots.x), 0);
			vec3 s = texelFetch(hung, o + ivec2(m), 0).rgb;
			if (c != m) s = s * 2. - texelFetch(hung, o + ivec2(w), 0).rgb;
			mid += s * a[i] * b[j]; right += s * da[i] * b[j]; down += s * a[i] * db[j];
		}
		VERTEX = mid;
		TANGENT = normalize(right);
		BINORMAL = normalize(down);
		NORMAL = normalize(cross(down, right));
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	across = (MODEL_MATRIX * vec4(TANGENT, 0.)).xyz;
	downward = (MODEL_MATRIX * vec4(BINORMAL, 0.)).xyz;
	// 빛은 펼쳐진 자리에서 받고, 모습만 접는다. 그림자를 뜰 때도 펼쳐진 모양 그대로 쓴다.
	if (!IN_SHADOW_PASS) {
		vec3 w = folded(at);
		// 같은 자리에 겹친 면끼리 번쩍거리지 않게, 정해 둔 차례만큼 눈 쪽으로 당긴다(Street.gd 의 settled). 화면에서의 자리는 그대로다.
		if (strips == 0.) w = mix(w, CAMERA_POSITION_WORLD, UV2.x * 4e-5);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
		// 몸 가운데가 눈에서 40cm 안에 든 사람만 통째로 비킨다. 점으로 비우면 구멍이 난 것처럼 보인다.
		vec3 to_eye = CAMERA_POSITION_WORLD - NODE_POSITION_WORLD;
		if (bumpy > 0. && mine < .5 && length(to_eye - vec3(0., clamp(to_eye.y, 0., 1.4), 0.)) < .4) VERTEX = vec3(0.);
	}
}

// 비친 하늘. 구름은 뭉개져 빛깔만 남는다(sky.gdshader 의 낮은 해와 같은 색)
vec3 glossy_sky(vec3 r) {
	vec3 sun = normalize(px_low.xyz + vec3(0., 1e-4, 0.));
	float up = max(r.y, 0.), near = max(dot(r, sun), 0.);
	vec3 c = mix(vec3(.98, .56, .20), vec3(.60, .24, .20), smoothstep(.0, .30, up));
	c = mix(c, vec3(.26, .12, .21), smoothstep(.20, .70, up));
	c = mix(c, vec3(.085, .055, .125), smoothstep(.55, 1.3, up));
	c = mix(c * vec3(.62, .60, .84), c, smoothstep(-.6, .7, dot(r, sun)));
	// 해는 돌의 잔결에 세로로 길게 늘어진다
	float side = max(dot(normalize(r.xz + 1e-4), normalize(sun.xz + 1e-4)), 0.);
	c += vec3(1., .62, .24) * (pow(near, 10.) * .45 + pow(side, 90.) * exp(-abs(r.y - sun.y) * 2.2) * .9);
	return mix(c, vec3(.16, .19, .25), px_gloom);
}

void fragment() {
	// 점 가운데의 색만 읽고, 고운 화면에서는 점과 점의 경계만 화면 한 점 너비로 잇는다.
	vec2 q = UV * dots;
	vec2 wide = max(fwidth(q), vec2(1e-4));
	vec2 seam = floor(q + .5);
	vec2 uv = mix(floor(q) + .5, seam + clamp((q - seam) / wide, -.5, .5), fine) / dots;
	vec2 gx = dFdx(UV) / sheet, gy = dFdy(UV) / sheet;
	many = 0.;
	if (px_low_mix.y > 0. && fine < .5) {
		// 그림의 점이 화면의 점보다 잘면, 점 가운데를 골라 읽을수록 걸을 때마다 다른 점이 걸려 자글거린다. 멀어진 면은 고르게 섞어 읽는다.
		many = max(wide.x, wide.y);
		if (many > 1.) uv = UV;
		if (many > .8) { gx *= 1.25; gy *= 1.25; }
	}
	uv = (uv + cell_at) / sheet;
	vec4 c = textureGrad(art, uv, gx, gy);
	if (c.a < .5) discard;
	c.rgb *= tint;
	if (strips > 0.) {
		// 가까이서는 한 점 안에 날실과 씨실이 엇갈린 것까지 보인다.
		vec2 y = UV * dots * 3., f = fract(y) * 2. - 1., n = floor(y);
		float over = mod(n.x + n.y, 2.);
		float yarn = over > .5 ? 1.10 - .26 * f.x * f.x : .98 - .24 * f.y * f.y;
		yarn *= 1. + (hash(vec2(n.x, 3.)) - .5) * .16 + (hash(vec2(7., n.y)) - .5) * .16;
		c.rgb *= mix(yarn, 1., smoothstep(.25, .8, max(fwidth(y.x), fwidth(y.y))));
	}
	if (strips > 0.) c.rgb *= .58 + .50 * abs(dot(normalize(NORMAL), normalize(VERTEX)));      // 비스듬히 접힌 면은 그늘진다
	cell = floor(UV * dots);
	vec2 off = (cell + .5 - UV * dots) / ppm;
	vec3 snapped = at + across * off.x + downward * off.y;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(snapped, 1.)).xyz;
	if (bumpy > 0.) {
		vec3 b = textureLod(bump, (cell + .5) / dots / sheet + cell_at / sheet, 0.).rgb * 2. - 1.;
		b.z = sqrt(max(0., 1. - dot(b.xy, b.xy)));
		vec3 up = (VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz;
		vec3 out_ = normalize(FRONT_FACING ? NORMAL : -NORMAL);
		NORMAL = normalize(cross(up, out_) * b.x + up * b.y + out_ * b.z);
	}
	float g = textureGrad(glow, uv, gx, gy).r;
	if (blink > 0.) g *= step(.12, fract(sin(floor(TIME * 11.) * 12.99) * 437.5)) * .75 + .25;
	ALBEDO = c.rgb;
	EMISSION = c.rgb * shade(open_sky, (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y) * (fold.w < -1.5 ? fold.z : 1.) + c.rgb * g * shine;
	if (gloss > 0.) {
		vec3 n_ = normalize((INV_VIEW_MATRIX * vec4(FRONT_FACING ? NORMAL : -NORMAL, 0.)).xyz), v_ = normalize(snapped - CAMERA_POSITION_WORLD);
		vec2 id = slab.x > 0. ? floor(UV * dots / ppm / slab) : vec2(0.);
		float one = hash(id + 1.7), dust = hash(cell);
		vec3 r_ = normalize(reflect(v_, normalize(n_ + (vec3(one, .5, hash(id + 9.1)) - .5) * .014 + (vec3(dust, .5, hash(cell + 5.)) - .5) * .007)));
		vec3 seen = glossy_sky(r_);
		if (hall.w > 0. && r_.y > 0.) {
			float way = sign(r_.x), t_ = (hall.x + way * hall.y - snapped.x) / (abs(r_.x) < 1e-3 ? 1e-3 * way + 1e-5 : r_.x);
			vec3 h_ = snapped + r_ * max(t_, 0.); float high = h_.y - hall.z;
			if (high < 1.12 && !(h_.z > hall_z.x && h_.z < hall_z.y)) seen = mix(seen, high > .98 ? vec3(.10, .085, .085) : vec3(.035, .020, .018), high > .98 || high < .12 ? .9 : .66);
			vec3 k_ = snapped + r_ * max(t_ + 1.2 / max(abs(r_.x), 1e-3), 0.);
			if (high >= 1.12 && k_.y - hall.z > 2.4 && k_.z > hall_z.z && k_.z < hall_z.w) seen = vec3(.20, .105, .055);
		}
		const vec3 LUM = vec3(.3, .55, .15);
		float joint = clamp(1. - (dot(textureLod(art, uv, 4.5).rgb, LUM) - dot(c.rgb, LUM)) * 7., .25, 1.);      // 줄눈과 팬 점에서 윤기가 끊긴다
		float low_ = pow(1. - clamp(dot(-v_, n_), 0., 1.), 2.2);
		float amount = gloss * mix(.06, 1.30, low_) * mix(1., joint, smoothstep(14., 4., length(VERTEX))) * (.86 + .28 * one) * smoothstep(-.02, .06, r_.y);
		EMISSION += seen * amount * .80;
		ALBEDO *= 1. - .60 * min(amount, 1.);
	}
	// 스스로 빛나는 점은 둘레 등불을 덜 받는다. 안 그러면 그림이 하얗게 날아간다.
	ALBEDO *= 1. - g * .8;
	// 멀어질수록 노을빛 공기가 몇 단으로 끼운다.
	float far = clamp((length(VERTEX) - 16.) / reach, 0., 1.);
	far = mix(floor(far * 8. + grid4(FRAGCOORD.xy)) / 8., far, fine);
	EMISSION += haze(VERTEX, INV_VIEW_MATRIX, far) * (1. - g * .7);
	// 김 서린 안쪽: 가까운 것은 어두운 그림자로, 깊은 곳은 불빛 밴 공기로 보인다.
	vec2 m = murk(snapped);
	m.x = mix(m.x, 1., g * .45);
	ALBEDO *= m.x;
	EMISSION = EMISSION * m.x + MURK * m.y * (1. - g * .45);
	ROUGHNESS = 1.;
	// 옆에서 실낱같이 보이는 면은 셈이 깨져 그 한 점이 화면에 하얗게 번진다. 깨진 값은 max 가 0 으로 돌린다.
	NORMAL = clamp(NORMAL, vec3(-1.), vec3(1.));
	ALBEDO = min(max(ALBEDO, vec3(0.)), vec3(1.5));
	EMISSION = min(max(EMISSION, vec3(0.)), vec3(12.));
}

void light() {
	float face = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.);
	// 천은 얇아서 뒤에서 드는 빛이 조금 배어 나온다. 접힌 골은 더 어둡다.
	if (strips > 0.) face = max(clamp(dot(NORMAL, LIGHT) * .95 + .05, 0., 1.), clamp(-dot(NORMAL, LIGHT), 0., 1.) * .34);
	float a = face * ATTENUATION;
	// 여섯 단으로 끊고 사이는 점을 엇갈려 찍는다.
	a = sqrt(min(max(a, 0.), 2.5));
	a = mix(floor(a * 6. + mix(.5, many > .7 ? grid4(FRAGCOORD.xy) : grid4(cell), .7)) / 6., a, fine);
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
	if (gloss > 0.) SPECULAR_LIGHT += pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.), 60.) * step(0., dot(NORMAL, LIGHT)) * (.6 + .5 * hash(cell)) * gloss * .9 * ATTENUATION * LIGHT_COLOR / PI;
}
