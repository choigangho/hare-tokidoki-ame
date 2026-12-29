// 노을진 저녁의 바탕빛과 먼 공기. 거리의 모든 그림이 이 두 값을 함께 쓴다. gloom 이 1이면 비 오는 초저녁(--gloom)이다.
global uniform float px_gloom;
#define SHADE mix(vec3(.082, .092, .122), vec3(.040, .052, .082), px_gloom)
// 지붕 없는 데의 그늘. 노을 비친 하늘이 위에서 내려와 따뜻하고, 위를 보는 면이 더 밝다
vec3 shade(float open_sky, float up) { return open_sky > 1.01 ? mix(vec3(.128, .112, .112), vec3(.052, .072, .108), px_gloom) * open_sky * (1.15 + .95 * max(up, 0.)) : SHADE * open_sky; }
#define HAZE mix(vec3(.205, .150, .150), vec3(.078, .094, .128), px_gloom)
