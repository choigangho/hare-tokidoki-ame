// 돌담 앞면은 벽을 따라 잰 거리와 높이, 갓돌·밑면은 가로와 깊이를 쓴다.
// 얇게 늘린 상자에서도 돌 크기가 달라지지 않게 수평 접선을 단위 길이로 맞춘다.
vec2 stone_plane(vec3 p, vec3 n) {
	if (abs(n.y) > .7071) {
		return p.xz;
	}
	vec2 along = normalize(vec2(n.z,-n.x));
	return vec2(dot(p.xz,along),p.y);
}
