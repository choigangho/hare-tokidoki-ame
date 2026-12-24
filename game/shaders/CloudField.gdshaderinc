// 여름 구름 한 장을 하늘과 마을이 공유한다. 흐른 거리는 world/weather/Weather.gd 가 바람에 맞춰 넣는다.
uniform sampler2D summer_clouds : filter_linear_mipmap, repeat_enable;
global uniform vec4 wx_cloud;
uniform vec2 cloud_origin = vec2(.60,.05);
vec2 cloud_at(vec3 point, vec3 ray) {
	// 수평선에서 먼 구름이 한 줄로 뭉치지 않도록 완만하게 압축한다.
	vec2 hit = point.xz + ray.xz*((365.-point.y)/(.12+max(0.,ray.y)));
	return hit/1536.+cloud_origin-wx_cloud.xy;
}
