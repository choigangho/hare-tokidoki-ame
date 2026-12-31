shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
// 3D 표면에 붙은 붓자국. VERTEX 는 붓을 댄 점, 카드 모양은 여기서 펼침. 색, 빛, 그림자는 붓을 댄 한 점의 것만 써서
// 그림자 경계가 저절로 붓자국 모양이 됨. UV = 모서리 + 2*종류, UV2 = 길이와 폭
uniform sampler2D brush_tex : filter_linear_mipmap_anisotropic;
varying flat vec3 wn; varying flat vec4 vc; varying flat vec3 at; varying vec2 uv; varying flat float no_sun;
void vertex() {
	float id = floor(UV.x / 2.0 + 0.01); vec2 q = vec2(UV.x - id * 2.0, UV.y);
	uv = (vec2(mod(id, 4.0), floor(id / 4.0)) + mix(vec2(0.01), vec2(0.99), q)) / 4.0;
	vec3 n = normalize(NORMAL), t = normalize(TANGENT.xyz), b = normalize(cross(n, t));
	wn = n; vc = COLOR; at = (MODELVIEW_MATRIX * vec4(VERTEX + n * 0.03, 1.0)).xyz;
	VERTEX += t * (q.x - 0.5) * UV2.x + b * (q.y - 0.5) * UV2.y * 1.2;
}
void fragment() {
	vec4 s = texture(brush_tex, uv);
	ALPHA = s.a; ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 c = vc.rgb * (0.965 + 0.07 * s.r);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	LIGHT_VERTEX = at;
	ALBEDO = c; ROUGHNESS = 1.0;
	EMISSION = c * shade(wn, vc.a);
}
void light() { DIFFUSE_LIGHT += lit_tone(dot(NORMAL, LIGHT), smoothstep(0.35, 0.6, ATTENUATION), LIGHT_COLOR); }
