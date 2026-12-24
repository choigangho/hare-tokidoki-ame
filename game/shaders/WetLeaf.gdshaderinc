// 비에 젖은 잎은 하얗게 뜬 먼지가 씻겨 빛깔이 짙어지고 윤이 난다.
global uniform vec4 wx_wet;

vec3 wet_leaf(vec3 dry) {
	vec3 rich = mix(vec3(dot(dry,vec3(.2126,.7152,.0722))),dry,1.3)*vec3(.80,.90,.76);
	return mix(dry,max(rich,vec3(0.)),wx_wet.x);
}
