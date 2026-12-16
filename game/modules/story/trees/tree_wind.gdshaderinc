// 나무 바람(Trees10): 정점 색 g = 바람 세기(밑동 0 → 가지 끝 1), b = 가지 위상, a = 잎(1)이면 잎 떨림.
// 흔들림은 물체 공간 m(원래 키 기준) — MultiMesh 늘림이 그대로 곱해짐.
global uniform float rain_amount;
global uniform float rain_wet;
uniform float wind_amp = 0.25;       // 가지 끝 최대 흔들림(m)
uniform float wind_speed = 1.0;
uniform vec2 wind_dir = vec2(0.8, 0.6);

vec3 tree_wind(vec3 v, vec3 n, vec4 c, mat4 model, float t) {
	vec3 org = model[3].xyz;
	float ph = c.b * 6.2832 + dot(org.xz, vec2(0.13, 0.071));
	float gust = 0.55 + 0.45 * sin(t * 0.23 + org.x * 0.02) * sin(t * 0.37 + org.z * 0.03);
	float s = sin(t * 0.9 * wind_speed + ph * 0.3) * 0.55 + sin(t * 2.1 * wind_speed + ph) * 0.3 + sin(t * 4.3 * wind_speed + ph * 1.7) * 0.15;
	vec3 d = normalize((inverse(model) * vec4(wind_dir.x, 0.0, wind_dir.y, 0.0)).xyz + vec3(0.0001));
	float w = c.g;
	float amp = wind_amp * (1.0 + rain_amount * 0.8) * gust;
	v += d * w * amp * (0.35 + 0.65 * s);
	v.y -= w * w * amp * 0.12 * (0.5 + 0.5 * s);
	if (c.a > 0.5) {
		v += n * sin(t * 7.0 * wind_speed + ph * 11.0 + v.x * 2.3 + v.z * 1.7) * 0.025 * (0.3 + w) * (1.0 + rain_amount);
	}
	return v;
}
