// 무늬는 있지만 평평한 구역 셰이더에 재료의 결을 더한다. 셰이더에 #define PART_KIND 를 적어 두면 Finish.gd 가 끝에 이어 붙인다.
//   #define PART_KIND 2                      늘 시멘트
//   #define PART_KIND (painted ? 0 : 2)      값에 따라 고름. -1 이면 입히지 않음
uniform sampler2DArray parts : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float parts_on = 1.;
#include "res://shaders/PartLook.gdshaderinc"

void finish_part(int part_made,vec3 vertex,mat4 to_world,mat4 to_view,inout vec3 normal,inout float rough,inout float specular) {
	float part_far = parts_on*(1.-smoothstep(30.,55.,length(vertex)));
	if (part_made<0 || part_far<=0.) return;
	vec3 part_p = (to_world*vec4(vertex,1.)).xyz;
	vec3 part_n = normalize(mat3(to_world)*normal);
	vec3 part_up = abs(part_n.y)>.7 ? vec3(0.,0.,1.) : vec3(0.,1.,0.);
	part_up = normalize(part_up-part_n*dot(part_up,part_n));
	vec3 part_side = cross(part_up,part_n);
	vec2 part_at = vec2(dot(part_p,part_side),-dot(part_p,part_up));
	// 나무의 결은 그림의 가로로 달린다. 세운 널로 보고 세로로 돌린다.
	vec4 part_see = part_look(parts,part_made==1 ? -part_at.yx : part_at,float(part_made));
	vec3 part_lean = part_made==1 ? part_up*part_see.x-part_side*part_see.y : part_side*part_see.x+part_up*part_see.y;
	normal = normalize(mat3(to_view)*normalize(part_n+part_lean*part_far));
	specular *= mix(1.,part_see.z,part_far);
	rough = clamp(rough+part_see.w*part_far,.16,1.);
}
