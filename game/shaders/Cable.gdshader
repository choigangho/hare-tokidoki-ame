shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

#include "res://shaders/Breeze.gdshaderinc"
// 중심선과 접선을 카메라 공간으로 옮긴 뒤 양쪽에 한 픽셀의 여백을 준다.
varying float edge_px;
varying float half_px;

void vertex() {
	// UV2.x 는 그 자리에서 전선이 처진 깊이(m). 양 끝은 0이라 움직이지 않는다.
	// 보통 바람에는 거의 멈춰 있고 10m/s 가 넘으면 눈에 띄게 흔들린다(기상청 풍력 계급표).
	vec3 hung = VERTEX;
	if (UV2.x>.02) {
		vec3 at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		float speed = wind_speed(at);
		// 줄마다 조금씩 다른 때에 흔들린다. 깊이 처진 줄일수록 느리다.
		float swing = min(.0042*speed*speed,.9)*(1.+.45*sin(wx_run.z*2.2+dot(at.xz,vec2(.05,.07))+UV.y*900.));
		hung += transpose(mat3(MODEL_MATRIX))*vec3(wx_wind.x*sin(swing),1.-cos(swing),wx_wind.y*sin(swing))*UV2.x;
	}
	vec3 eye = (MODELVIEW_MATRIX*vec4(hung,1.)).xyz;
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
