// 노을진 저녁의 바탕빛과 먼 공기. 거리의 모든 그림이 이 두 값을 함께 쓴다.
const vec3 SHADE = vec3(.082, .092, .122);
// 지붕 없는 데의 그늘. 노을 비친 하늘이 위에서 내려와 따뜻하고, 위를 보는 면이 더 밝다
vec3 shade(float open_sky, float up) { return open_sky > 1.01 ? vec3(.128, .112, .112) * open_sky * (1.15 + .95 * max(up, 0.)) : SHADE * open_sky; }
const vec3 HAZE = vec3(.205, .150, .150);
