shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "light.gdshaderinc"
// 유리: 하늘빛 바탕에 비스듬한 붓질로 비침을 그림. UV 는 m 단위, UV2 = (비침, 자리)
varying vec4 vc; varying vec2 k; varying vec3 wp; varying vec3 wn;
void vertex() { vc = COLOR; k = UV2; wp = VERTEX; wn = NORMAL; }
void fragment() {
	vec4 s = texture(stroke_tex, vec2(UV.x + UV.y * 0.6, UV.y - UV.x * 0.5) / 1.3 + k.y);
	float y = UV.y + (s.r - 0.5) * 0.35;
	vec3 deep = vc.rgb * vec3(0.42, 0.50, 0.66), sky = mix(vc.rgb, vec3(0.62, 0.80, 0.92), 0.45);
	vec3 c = mix(deep, sky, smoothstep(0.25, 1.15, y) * k.x);
	float d = UV.x * 0.9 - UV.y * 0.75 + k.y * 2.0 + (s.g - 0.5) * 0.10;
	float f = fract(d * 0.8);
	c = mix(c, vec3(0.90, 0.96, 0.98), k.x * 0.62 * (step(0.30, f) * step(f, 0.46) + step(0.52, f) * step(f, 0.57)));
	ALBEDO = c * 0.25; EMISSION = c * 0.80; ROUGHNESS = 1.0;
}
void light() { DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(0.3, 0.6, ATTENUATION) * smoothstep(0.0, 0.3, dot(NORMAL, LIGHT)); }
