shader_type spatial;
// 빗줄기, 튀는 물방울, 전선처럼 가는 것. 멀어도 화면 한 점보다 가늘어지지 않는다.
render_mode unshaded, cull_disabled, shadows_disabled;
// 0 전선, 1 빗줄기, 2 튀는 물방울
uniform int kind = 0;
uniform vec3 tint : source_color = vec3(.05);
uniform float pixel = .0032;
uniform float fine = 1.;
// 비가 오지 않는 안쪽
uniform float dry = 0.;
// 1이면 간판 불빛에 푸르게 반짝인다. 영상(Reel.gd)에서는 0
uniform float neon = 1.;
// 지붕 밑으로 뚫린 어귀를 가로질러 보이는 빗줄기를 이만큼 솎는다. 안에도 비가 오는 것처럼 보이지 않게(Reel.gd)
uniform float spare = 0.;
uniform vec4 roofed = vec4(-29.4, 190., -3.4, 4.3);
varying vec2 uv;
varying float fade;
varying float pick;
void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	uv = UV; fade = 1.; pick = 0.;
	if (kind == 0) {
		vec3 p = VERTEX;
		vec3 side = normalize(cross(NORMAL, p - eye));
		VERTEX = p + side * (UV.x - .5) * max(.018, length(p - eye) * pixel * mix(1., .45, fine));
	} else {
		vec4 r = INSTANCE_CUSTOM;
		float t = floor(TIME * 24.) / 24.;
		vec3 p;
		if (kind == 1) {
			vec2 q = mod(r.xz * 40. - eye.xz, 40.) - 20. + eye.xz;
			float y = mod(r.y * 14. - t * (11. + r.w * 5.), 14.);
			p = vec3(q.x + y * .09, y, q.y);
		} else {
			float turn = floor(t * 4. + r.w * 9.);
			vec2 h = fract(sin(vec2(r.x * 91.7 + turn * 3.1, r.z * 57.3 + turn * 7.7)) * 4375.5);
			p = vec3(-52. + h.x * 24., .06, -9. + h.y * 16.);
			pick = step(.5, fract(t * 4. + r.w * 9.));
		}
		fade = 1. - dry;
		bool under = p.x > roofed.x && p.x < roofed.y && p.z > roofed.z && p.z < roofed.w && p.y < 9.;
		bool built = p.x > -28.6 && !((p.x > -15.8 && p.x < -10.2 && p.z < 0.) || (p.x > -20.3 && p.x < -16.7 && p.z > 0.)) && p.y < 9.;
		if (under || built || (kind == 1 && p.x > -36.2 && p.x < -28.5 && p.z > 4.3 && p.y < 8.2)) fade = 0.;
		vec3 to = p - eye;
		if (spare > 0. && kind == 1 && length(to) < 1.9) fade = 0.;      // 렌즈 코앞의 빗줄기는 뿌연 띠가 되어 뺀다
		if (spare > 0. && kind == 1 && to.x > .01 && eye.x < roofed.x) {
			vec3 q = eye + to * (roofed.x - eye.x) / to.x;
			if (q.z > roofed.z && q.z < roofed.w && q.y < 7.2 && fract(r.w * 37.) < spare) fade = 0.;
		}
		vec3 side = normalize(cross(vec3(0., 1., 0.), to));
		float d = length(to);
		if (kind == 1) p += side * (UV.x - .5) * max(.007, d * pixel * mix(1., .5, fine)) + vec3(.09, 1., 0.) * (UV.y - .5) * (.35 + r.w * .5);
		else p += side * (UV.x - .5) * .25 + vec3(0., (.5 - UV.y) * .16, 0.);
		VERTEX = p * fade;
		// 간판 가까이를 지날 때만 그 색으로 반짝인다.
		pick = kind == 1 ? clamp(1.3 - length(p - vec3(-31., 6.5, .6)) / 8., 0., 1.) * neon : pick;
	}
}
uniform sampler2D drop0 : filter_nearest;
uniform sampler2D drop1 : filter_nearest;
void fragment() {
	if (fade < .5) discard;
	ALBEDO = tint;
	if (kind == 1) {
		int g = int(FRAGCOORD.x) + int(FRAGCOORD.y);
		if (fine < .5 && g % 2 == 0 && pick < .35) discard;
		ALBEDO = mix(tint * mix(1., .45, fine), vec3(.35, .75, .95), pick);
	} else if (kind == 2) {
		vec4 c = pick > .5 ? texture(drop1, uv) : texture(drop0, uv);
		if (c.a < .5) discard;
		ALBEDO = tint * 1.6;
	}
}
