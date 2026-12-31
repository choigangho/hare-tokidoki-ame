// 노을진 저녁의 바탕빛과 먼 공기. 거리의 모든 그림이 이 두 값을 함께 쓴다. gloom 이 1이면 비 오는 초저녁(--gloom)이다.
global uniform float px_gloom;
// 낮은 해(Quiet.gd): 해가 있는 쪽과 켠 정도(w). px_low_mix 는 그늘을 낮추는 몫과 빛 안개의 몫
global uniform vec4 px_low;
global uniform vec2 px_low_mix;
#define SHADE mix(vec3(.082, .092, .122), vec3(.040, .052, .082), px_gloom)
// 지붕 없는 데의 그늘. 노을 비친 하늘이 위에서 내려와 따뜻하고, 위를 보는 면이 더 밝다
vec3 shade(float open_sky, float up) { return open_sky > 1.01 ? mix(vec3(1.), vec3(.40, .41, .56), px_low_mix.x) * mix(vec3(.128, .112, .112), vec3(.052, .072, .108), px_gloom) * open_sky * (1.15 + .95 * max(up, 0.)) : SHADE * open_sky; }
#define HAZE mix(vec3(.205, .150, .150), vec3(.078, .094, .128), px_gloom)
// 멀리 낀 공기. 낮은 해 쪽을 보면 금빛 안개가 가까이부터 짙고, 등지면 자줏빛으로 옅다
vec3 haze(vec3 v, mat4 inv, float far) {
	if (px_low_mix.y <= 0.) return HAZE * far;
	float n = max(dot(normalize((inv * vec4(v, 0.)).xyz), px_low.xyz), 0.);
	float a = 1. - exp(-max(length(v) - 10., 0.) / mix(150., 62., n * n));
	// 먼 것은 겹겹이: 안개를 다섯 겹으로 끊어 한 겹 안에서는 빛깔이 같게 한다
	float k = a * 5.;
	a = (floor(k) + smoothstep(.35, .65, fract(k))) / 5.;
	return mix(vec3(.150, .082, .110), vec3(.80, .40, .150), pow(n, 5.)) * a * px_low_mix.y;
}
