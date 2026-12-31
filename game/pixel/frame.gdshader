shader_type spatial;
// 본편에서 오려 온 집(Frames.gd)의 도트 겉. 색은 면마다 본편의 벽·지붕 색(COLOR), 결은 도트로 그린 벽 그림의 밝고 어두움만 가져와 얹는다.
// COLOR.a 는 구워 둔 처마와 구석의 그늘, UV 는 벽 위의 자리(m), UV2 는 창이면 (씨*64+너비, 높이), 벽이면 (0, 높이).
render_mode cull_disabled, specular_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform sampler2D art : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform vec2 size = vec2(2.);
uniform float deep = 0.;
uniform float mean = .5;
uniform bool glass = false;
uniform sampler2D room : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D shelf : source_color, filter_nearest_mipmap, repeat_enable;
uniform float reach = 260.;
varying vec3 at;
varying vec2 cell;
varying vec3 side;
varying vec3 out_;
const float PPM = 96.;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	out_ = NORMAL;
	side = normalize(vec3(NORMAL.z, 0., -NORMAL.x) + vec3(1e-5, 0., 0.));
}

// 창 하나. 방 안은 벽 뒤로 물러난 그림이라 옆으로 걸으면 어긋나 보인다
vec4 pane(vec2 q, vec2 wide, float seed, vec3 eye) {
	vec2 p = (floor(q * PPM) + .5) / PPM;
	float a = hash(vec2(seed * 71., 3.)), b = hash(vec2(seed * 37., 9.)), shop = step(1.9, wide.y) + step(2.6, wide.x) * step(1.2, wide.y);
	float lit = step(shop > 0. ? .18 : .46, a);
	vec3 dark = mix(vec3(.030, .040, .062), vec3(.115, .100, .110), smoothstep(.2, 1., p.y / wide.y + (p.x / wide.x - .5) * .35));      // 꺼진 창에는 하늘이 어린다
	dark += step(.86, fract((p.x + p.y * .7) * .9 + b)) * .022;
	if (lit < .5) {      // 꺼진 창에도 커튼은 비친다
		float drape = step(p.x / wide.x, .22 + .1 * b) + step(.80 - .1 * b, p.x / wide.x);
		dark = mix(dark, vec3(.105, .092, .082) * (.82 + .18 * step(.5, fract(p.x * 9.))), drape * .6);
		return vec4(dark, 0.);
	}
	float far = shop > 0. ? 2.4 : 1.5;
	vec3 d = vec3(dot(eye, side), eye.y, -dot(eye, out_));
	vec2 back = p + d.xy / max(d.z, .12) * far;
	vec3 c;
	if (shop > 0.) {
		c = b < .55 ? texture(shelf, vec2(back.x / 5., 1. - clamp(back.y, .0, 2.55) / 2.6)).rgb : texture(room, vec2(back.x / 5., 1. - clamp(back.y, .0, 2.55) / 2.6)).rgb;
		c *= back.y > 2.55 ? .55 : 1.;
		c = mix(c, vec3(.20, .11, .05), step(p.y, .55) * .55);      // 아래쪽은 진열대에 가린다
	} else {
		c = mix(vec3(.50, .23, .065), vec3(.62, .33, .10), smoothstep(-.5, 1.5, back.y));
		float bulb = length(back - vec2(wide.x * (.3 + .4 * b), wide.y * .86));
		c += vec3(.34, .22, .08) * floor(smoothstep(.7, .0, bulb) * 4.) / 4.;
		c *= step(.12, abs(back.x - wide.x * (.15 + .5 * a)) + step(back.y, .0) ) * .35 + .65;      // 방 안의 기둥이나 장
		float folds = .80 + .20 * step(.45, fract(p.x * 8. + sin(p.y * 3.) * .15));
		float open = a < .72 ? .24 : a < .86 ? .5 : .0;
		float drape = max(step(p.x, wide.x * open), step(wide.x * (1. - open), p.x));
		vec3 cloth = b < .35 ? vec3(.42, .22, .08) : b < .7 ? vec3(.50, .30, .13) : vec3(.23, .22, .12);
		c = mix(c, cloth * folds, drape * .85);
	}
	return vec4(c, 1.);
}

void fragment() {
	float lid = step(.72, abs(out_.y));
	cell = floor(UV * PPM);
	float far_dot = smoothstep(.6, 1.6, max(fwidth(UV.x), fwidth(UV.y)) * PPM);
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float shadow = COLOR.a;
	float glow = 0.;
	vec3 c;
	if (glass && lid < .5) {
		float s = floor(UV2.x / 64.);
		vec4 w = pane(UV, vec2(UV2.x - s * 64., UV2.y), s + 1., normalize(at - CAMERA_POSITION_WORLD));
		c = w.rgb; glow = w.a;
	} else {
		c = base * .60 * vec3(1.05, .985, .92);
		c = mix(vec3(dot(c, vec3(.3, .55, .15))), c, 1.05);
		if (deep > 0.) {
			float t = dot(texture(art, vec2(UV.x, -UV.y) / size).rgb, vec3(.3, .55, .15)) / mean;
			c *= mix(1., t, deep);
			// 넓게 번진 얼룩과 위에서 흘러내린 빗물 자국. 벽 그림이 되풀이되는 것을 가린다
			vec2 g = floor(UV * 12.) / 12.;
			float blot = sin(g.x * 1.7 + sin(g.y * 1.3) * 1.4) * sin(g.y * 1.1 + 2. + sin(g.x * .9) * 1.2);
			c *= 1. + .13 * floor(blot * 4. + hash(cell) * .9) / 4.;
			float run = hash(vec2(floor(UV.x * 24.), 5.));
			c *= 1. - (1. - lid) * step(.80, run) * .16 * step(hash(cell), .8) * smoothstep(.25, .8, fract(UV.y * .29 + run * 3.));
			c = mix(c, vec3(.060, .056, .040), (1. - lid) * step(hash(cell + 7.), smoothstep(1.3, .25, UV2.y) * .55) * .6);      // 길에서 튄 흙과 물때
		}
		c *= 1. + (hash(cell) - .5) * .10 * (1. - far_dot);
	}
	// 구운 그늘은 네 단으로 끊고 사이는 점을 엇갈려 찍는다
	float d = clamp((shadow - .22) * 1.55, 0., 1.);
	d = floor(d * 5. + mix(hash(cell), .5, far_dot)) / 5.;
	float dim = mix(.30, 1., d);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y;
	ALBEDO = c * dim * (1. - .8 * glow);
	EMISSION = c * shade(3.2, up) * dim + c * glow * .80;
	float far = clamp((length(VERTEX) - 16.) / reach, 0., 1.);
	EMISSION += haze(VERTEX, INV_VIEW_MATRIX, far) * (1. - glow * .7);
	ROUGHNESS = 1.;
}
void light() {
	float a = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.) * ATTENUATION;
	a = sqrt(clamp(a, 0., 2.5));
	a = floor(a * 7. + mix(.5, grid4(cell), .7)) / 7.;
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
}
