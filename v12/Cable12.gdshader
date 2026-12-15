shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// 중심선과 접선을 카메라 공간으로 옮긴 뒤 양쪽에 한 픽셀의 여백을 준다.
varying float edge_px;
varying float half_px;

void vertex() {
	vec3 eye = (MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 tangent = mat3(MODELVIEW_MATRIX)*NORMAL;
	vec2 side = cross(eye,tangent).xy;
	side /= max(.00001,length(side));
	float px = 2.*max(.05,-eye.z)/(VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1]));
	half_px = .5*UV.y/px;
	edge_px = UV.x*(half_px+1.);
	eye.xy += side*(edge_px*px);
	POSITION = PROJECTION_MATRIX*vec4(eye,1.);
}

void fragment() {
	// 전선과 픽셀이 실제로 겹치는 폭만큼만 하늘을 가린다.
	float coverage = min(2.*half_px,half_px+.5-abs(edge_px));
	ALPHA = clamp(coverage,0.,1.);
	ALBEDO = vec3(.027,.031,.035);
}
