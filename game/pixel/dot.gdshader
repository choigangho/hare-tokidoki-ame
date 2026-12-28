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
// 문에 건 천: 세로로 갈라진 폭 수. push 는 지나가는 사람의 자리와 세기
uniform float strips = 0.;
instance uniform vec4 push = vec4(0.);
// 1이면 도트 그림은 그대로 두고 빛만 매끄럽게(고운 화면), 0이면 빛과 안개도 점으로 끊는다.
uniform float fine = 1.;
uniform float shine = 1.0;
uniform float blink = 0.;
varying vec3 at;
varying vec3 across;
varying vec3 downward;
varying vec2 cell;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	if (strips > 0.) {
		// 천은 위가 매여 있고, 바람에 물결치며 사람이 지나가면 양옆과 안쪽으로 젖혀진다.
		float n = floor(UV.x * strips - .001), low = UV.y;
		float t = floor(TIME * 15.) / 15.;
		at.z += (sin(t * 1.7 + n * 1.3) * .035 + sin(t * 3.1 - low * 3. + UV.x * 9.) * .018) * low;
		float mid = at.x - push.x;
		float near = exp(-mid * mid * 1.6) * push.w * smoothstep(0., .8, low);
		at.x += sign(mid + .001) * near * .5;
		at.z += push.z * near * .24;
		at.y += near * .16 * low;
	}
	across = (MODEL_MATRIX * vec4(TANGENT, 0.)).xyz;
	downward = (MODEL_MATRIX * vec4(BINORMAL, 0.)).xyz;
	// 빛은 펼쳐진 자리에서 받고, 모습만 접는다. 그림자를 뜰 때도 펼쳐진 모양 그대로 쓴다.
	if (!IN_SHADOW_PASS) VERTEX = (inverse(MODEL_MATRIX) * vec4(folded(at), 1.)).xyz;
	else if (strips > 0.) VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.)).xyz;
}

void fragment() {
	// 점 가운데의 색만 읽고, 고운 화면에서는 점과 점의 경계만 화면 한 점 너비로 잇는다.
	vec2 q = UV * dots;
	vec2 wide = max(fwidth(q), vec2(1e-4));
	vec2 seam = floor(q + .5);
	vec2 uv = mix(floor(q) + .5, seam + clamp((q - seam) / wide, -.5, .5), fine) / dots;
	uv = (uv + cell_at) / sheet;
	vec2 gx = dFdx(UV) / sheet, gy = dFdy(UV) / sheet;
	vec4 c = textureGrad(art, uv, gx, gy);
	if (c.a < .5) discard;
	// 얼굴 바로 앞까지 온 천과 사람은 점점이 비켜 준다.
	if ((strips > 0. || bumpy > 0.) && smoothstep(.18, .75, length(VERTEX)) < grid4(FRAGCOORD.xy / 2.)) discard;
	cell = floor(UV * dots);
	vec2 off = (cell + .5 - UV * dots) / ppm;
	vec3 snapped = at + across * off.x + downward * off.y;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(snapped, 1.)).xyz;
	if (bumpy > 0.) {
		vec3 b = textureLod(bump, (cell + .5) / dots / sheet + cell_at / sheet, 0.).rgb * 2. - 1.;
		vec3 up = (VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz;
		vec3 out_ = normalize(FRONT_FACING ? NORMAL : -NORMAL);
		NORMAL = normalize(cross(up, out_) * b.x + up * b.y + out_ * b.z);
	}
	float g = textureGrad(glow, uv, gx, gy).r;
	if (blink > 0.) g *= step(.12, fract(sin(floor(TIME * 11.) * 12.99) * 437.5)) * .75 + .25;
	ALBEDO = c.rgb;
	EMISSION = c.rgb * SHADE * (fold.w < -1.5 ? fold.z : 1.) + c.rgb * g * shine;
	// 스스로 빛나는 점은 둘레 등불을 덜 받는다. 안 그러면 그림이 하얗게 날아간다.
	ALBEDO *= 1. - g * .8;
	// 멀어질수록 노을빛 공기가 몇 단으로 끼운다.
	float far = clamp((length(VERTEX) - 16.) / 60., 0., 1.);
	far = mix(floor(far * 8. + grid4(FRAGCOORD.xy)) / 8., far, fine);
	EMISSION += HAZE * far * (1. - g * .7);
	// 김 서린 안쪽: 가까운 것은 어두운 그림자로, 깊은 곳은 불빛 밴 공기로 보인다.
	vec2 m = murk(snapped);
	m.x = mix(m.x, 1., g * .45);
	ALBEDO *= m.x;
	EMISSION = EMISSION * m.x + MURK * m.y * (1. - g * .45);
	ROUGHNESS = 1.;
}

void light() {
	float face = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.);
	float a = face * ATTENUATION;
	// 여섯 단으로 끊고 사이는 점을 엇갈려 찍는다.
	a = sqrt(clamp(a, 0., 2.5));
	a = mix(floor(a * 6. + mix(.5, grid4(cell), .7)) / 6., a, fine);
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
}
