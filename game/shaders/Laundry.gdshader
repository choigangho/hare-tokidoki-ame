shader_type spatial;
#include "res://shaders/Breeze.gdshaderinc"

// UV.x는 장대에서 내려온 거리의 제곱, UV.y는 같은 장대의 위상이다.
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float gust = breeze(p,TIME);
	float flutter = sin(4.65*TIME + UV.y + dot(p.xz,vec2(3.7,2.9)) + 2.2*UV.x);
	float amount = .146*gust + .032*flutter*(.45+abs(gust));
	vec2 wind = vec2(.52,-.85);
	VERTEX.xz += wind * (UV.x*amount);
	VERTEX.y += UV.x*amount*amount*.84;
	// 반대쪽 면의 법선도 자락이 기울어진 만큼 함께 기울인다.
	NORMAL.y += dot(wind,NORMAL.xz)*2.*sqrt(max(0.,UV.x))*amount;
	NORMAL = normalize(NORMAL);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .94;
}
