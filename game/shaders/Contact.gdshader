shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

#include "res://shaders/CloudField.gdshaderinc"
uniform vec3 sun_ray;
uniform bool fine_detail = false;

// 불투명한 면 사이의 오목한 틈. 유리와 글씨보다 먼저 그림.
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;

void vertex(){
	POSITION = vec4(VERTEX.xy, 1., 1.);
}

float distance_at(vec2 uv, vec2 unpack_z){
	float d = textureLod(depth_map, uv, 0.).r;
	return 1. / max(.0001, dot(vec2(d,1.), unpack_z));
}

// 양쪽 기울기가 상쇄되는 평면과 멀리 떨어진 윤곽은 제외.
float crease(vec2 uv, vec2 unpack_z, float z, vec2 offset, float radius){
	vec2 dz = z - vec2(distance_at(uv+offset,unpack_z), distance_at(uv-offset,unpack_z));
	vec2 slope = dz * inversesqrt(dz*dz + vec2(radius*radius));
	float fade = 1. - smoothstep(.085,.38,max(abs(dz.x),abs(dz.y)));
	return max(0., slope.x+slope.y-.075) * fade;
}

void fragment(){
	vec2 unpack_z = vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w);
	float z = distance_at(SCREEN_UV,unpack_z);
	float shade = 0.;
	if(z < 28.){
		float pixel = 2.*z*INV_PROJECTION_MATRIX[1].y / VIEWPORT_SIZE.y;
		float span = clamp(floor(.085/pixel+.5),2.,10.);
		vec2 delta = span / VIEWPORT_SIZE;
		float r = span*pixel;
		shade = crease(SCREEN_UV,unpack_z,z,vec2(delta.x,0.),r)
			+ crease(SCREEN_UV,unpack_z,z,vec2(0.,delta.y),r);
		vec2 small = floor(span*.42+.5)/VIEWPORT_SIZE;
		float s = small.y*VIEWPORT_SIZE.y*pixel*1.4142;
		shade += crease(SCREEN_UV,unpack_z,z,small,s)
			+ crease(SCREEN_UV,unpack_z,z,small*vec2(1.,-1.),s);
		// 높은 해상도에서는 같은 거리를 대각선과 가로세로로 교차해 계단과 난간 밑을 부드럽게 한다.
		if (fine_detail) {
			vec2 diag = floor(span*.7071+.5)/VIEWPORT_SIZE;
			float dr = diag.y*VIEWPORT_SIZE.y*pixel*1.4142;
			vec2 near_uv = floor(span*.59+.5)/VIEWPORT_SIZE;
			float nr = near_uv.y*VIEWPORT_SIZE.y*pixel;
			shade += crease(SCREEN_UV,unpack_z,z,diag,dr)
				+ crease(SCREEN_UV,unpack_z,z,diag*vec2(1.,-1.),dr)
				+ crease(SCREEN_UV,unpack_z,z,vec2(near_uv.x,0.),nr)
				+ crease(SCREEN_UV,unpack_z,z,vec2(0.,near_uv.y),nr);
			shade *= .55;
		}
	}
	ALBEDO = vec3(.009,.018,.038);
	float contact = min(.52,shade*.175)*(1.-smoothstep(13.,28.,z));
	// 깊이 버퍼의 한 점에서 해를 향해 올려다본 구름을 읽는다.
	vec3 ray = (INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,1.,1.)).xyz;
	vec3 world = (INV_VIEW_MATRIX*vec4(ray*z,1.)).xyz;
	float range_m = length(ray)*z;
	vec2 uv = cloud_at(world,sun_ray,TIME);
	float cover = textureLod(summer_clouds,uv,3.4).r;
	float shade_cloud = smoothstep(.466,.686,cover)*(1.-smoothstep(230.,1100.,range_m));
	ALPHA = 1.-(1.-contact)*(1.-.31*shade_cloud);
}
