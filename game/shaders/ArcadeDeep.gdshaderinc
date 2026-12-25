// 상점가 안으로 들어간 정도. 입구 쪽 네거리까지 0, 안쪽 깊은 곳 1(N297 H090 사진). 천창의 때와 바닥, 천장이 함께 쓴다.
// 자리와 방향은 Arcade.gd, 시작과 끝은 world/Bounce.gd 의 DEEP 과 같다.
float arcade_deep(vec2 deep_at) {
	return smoothstep(-6.,38.,dot(deep_at-vec2(278.6,-78.),vec2(.9285,-.3714)));
}
