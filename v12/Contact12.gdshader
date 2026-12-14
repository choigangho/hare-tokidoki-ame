shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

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
	}
	ALBEDO = vec3(.009,.018,.038);
	ALPHA = min(.52,shade*.175)*(1.-smoothstep(13.,28.,z));
}
