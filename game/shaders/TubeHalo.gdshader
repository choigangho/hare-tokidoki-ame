shader_type spatial;
// 천장 형광등 둘레에 번지는 따뜻한 빛(Arcade.gd). 천장 판 바로 밑에 한 장씩 붙인다.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform vec2 size = vec2(3.8,1.5);
uniform float long = 2.4;

// 천장이 휘어 있어 가장자리로 갈수록 처지게 해야 판에 파묻혀 잘리지 않는다.
void vertex() {
	VERTEX.y -= .45*VERTEX.z*VERTEX.z;
}

void fragment() {
	vec2 p = (UV-.5)*size;
	float far = length(vec2(max(abs(p.x)-long*.5,0.),p.y));
	float edge = smoothstep(0.,.25,min(size.x*.5-abs(p.x),size.y*.5-abs(p.y)));
	ALBEDO = vec3(1.,.56,.24)*(.34*exp(-far*9.)+.12*exp(-far*3.2))*edge;
}
