shader_type spatial;
uniform sampler2D print_image : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float fading;

void fragment() {
	// 인화지 안쪽에만 빛바랜 색을 남긴다. 종이 아래쪽 여백은 위보다 넓다.
	vec2 p = (UV-vec2(.5,.471))*vec2(1.075,1.21)+.5;
	vec2 edge = min(p,1.-p);
	vec2 aa = max(fwidth(p),vec2(.0001))*.53;
	vec2 ink = smoothstep(-aa,aa,edge);
	vec3 src = texture(print_image,p).rgb;
	float luma = dot(src,vec3(.27,.62,.11));
	vec3 paper = vec3(.83,.77,.62);
	vec3 tone = mix(src,vec3(luma)*vec3(1.11,1.,.82),fading);
	tone = max(tone-.035,vec3(0.))*1.08+vec3(.043,.031,.023);
	tone *= 1.-.36*dot(p-.5,p-.5);
	vec3 color = mix(paper,tone,ink.x*ink.y);
	ALBEDO = color;
	EMISSION = color*.095;
	ROUGHNESS = .59;
}
