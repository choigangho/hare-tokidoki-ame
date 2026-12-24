shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// 하늘의 한 방향에서 본 마을의 깊이. world/SkyMap.gd 가 방향마다 한 번씩 쓴다.
uniform vec3 middle;
uniform vec3 toward;
varying float along;

void vertex() {
	along = dot((MODEL_MATRIX*vec4(VERTEX,1.)).xyz-middle,toward)+1024.;
}

void fragment() {
	// 반정밀도로는 큰 수의 소수점이 뭉개지므로 몫과 나머지로 나눠 적는다.
	ALBEDO = vec3(floor(along),fract(along),0.);
}
