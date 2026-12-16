// 여름 구름 한 장을 하늘과 마을이 공유한다. 1시간 뒤 같은 무늬로 이어진다.
uniform sampler2D summer_clouds : filter_linear_mipmap, repeat_enable;
uniform vec2 cloud_origin = vec2(.60,.05);
vec2 cloud_at(vec3 point, vec3 ray, float seconds) {
	// 수평선에서 먼 구름이 한 줄로 뭉치지 않도록 완만하게 압축한다.
	vec2 hit = point.xz + ray.xz*((365.-point.y)/(.12+max(0.,ray.y)));
	return hit/1536.+cloud_origin-vec2(2.,-3.)*(seconds/3600.);
}
