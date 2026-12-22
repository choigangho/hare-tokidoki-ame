// 등뼈를 따라 머리에서 꼬리로 흐르는 물결. 몸과 지느러미가 같은 식을 쓴다.
vec3 swim(vec3 p,float who,float fin,float reach) {
	float beat = TIME*7.8+who*2.4;
	float back = smoothstep(.030,-.113,p.x);
	p.z += sin(beat+p.x*25.)*(.0016+.0225*back*back);
	p.z += fin*reach*reach*.0035*sin(beat*.8+p.x*60.+p.y*90.);
	return p;
}

// 무늬 다섯 가지: 붉은 것, 사라사, 노란 것, 검붉은 것, 흰 바탕에 붉은 등
float blot(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f*f*(3.-2.*f);
	vec4 h = fract(sin(vec4(dot(i,vec2(127.1,311.7)),dot(i+vec2(1,0),vec2(127.1,311.7)),dot(i+vec2(0,1),vec2(127.1,311.7)),dot(i+vec2(1,1),vec2(127.1,311.7))))*43758.5);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}

vec3 koi(vec3 p,float who) {
	float kind = mod(who,5.);
	float n = blot(p.xy*62.+who*3.7)*.7+blot(p.xy*150.+who)*.3;
	vec3 red = vec3(.86,.105,.012);
	vec3 milk = vec3(.86,.74,.60);
	if (kind<.5) {
		return mix(red,vec3(.93,.25,.03),n*.8);
	} else if (kind<1.5) {
		return mix(milk,red,smoothstep(.47,.55,n+p.y*3.));
	} else if (kind<2.5) {
		return mix(vec3(.90,.38,.045),vec3(.95,.55,.12),n);
	} else if (kind<3.5) {
		return mix(vec3(.050,.040,.034),vec3(.62,.13,.02),smoothstep(.55,.75,n-p.y*7.));
	}
	return mix(milk,red,smoothstep(.0,.010,p.y+n*.018-.010));
}
