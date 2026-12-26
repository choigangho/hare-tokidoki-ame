// 색만 있던 부재의 재질 넷. 0 칠한 쇠, 1 나무, 2 시멘트, 3 회벽(tools/finish/parts.py).
// 색은 바꾸지 않는다. 요철, 거칠기, 비침만 재료마다 달라 빛이 드는 쪽에 따라 다르게 보인다.
// 돌려주는 값: xy 기울기, z 비침에 곱할 몫, w 거칠기에 더할 값
// 화소보다 고운 요철은 사라지지 않고 거칠기로 넘어간다. 멀리서도 반짝임이 번져 매끈한 플라스틱처럼 보이지 않는다.
vec4 part_look(sampler2DArray sheet,vec2 at,float made_of) {
	// 유약 바른 기와와 타일은 칠한 쇠보다 조금 거친 물결로 읽는다.
	float glazed = step(4.5,made_of);
	made_of *= 1.-glazed;
	const vec4 DEEP = vec4(.035,.20,.26,.42);
	// 멀리서 보이는 너른 굴곡. 얇은 쇠판은 비친 하늘이 일렁이고 벽은 흙손이 지나간 만큼만 고르지 않다.
	const vec4 WIDE = vec4(.011,.0,.004,.006);
	// 길 건너에서도 남는 손바닥만 한 굴곡. 고운 결은 다섯 걸음 밖에서 뭉개지므로 이것이 재료를 가른다.
	const vec4 MIDDLE = vec4(.010,.055,.070,.075);
	const vec4 MATT = vec4(.075,.075,.055,.045);
	// 번호로 칸을 바로 고르면 그래픽카드에 따라 셰이더를 줄이지 못한다. 곱해서 고른다.
	vec4 pick = vec4(equal(ivec4(int(made_of+.5)),ivec4(0,1,2,3)));
	float deep = dot(DEEP,pick)*(1.+glazed);
	float matt = dot(MATT,pick);
	at *= made_of<1.5 ? .80 : 1.15;
	vec4 near = (texture(sheet,vec3(at,made_of))-.5)/.15;
	vec4 far = (textureLod(sheet,vec3(at.yx*.11+.37,made_of),5.)-.5)/.15;
	vec4 middle = (textureLod(sheet,vec3(at*.37+.61,made_of),2.5)-.5)/.15;
	vec2 tilt = middle.xy*dot(MIDDLE,pick)+near.xy*deep+far.yx*dot(WIDE,pick)*4.;
	float px = max(length(dFdx(at)),length(dFdy(at)))*1024.;
	float lost = deep*smoothstep(1.,12.,px);
	return vec4(tilt,clamp(1.+near.z*.28,.25,1.2),near.w*matt+far.w*matt*.3+lost*.35);
}
