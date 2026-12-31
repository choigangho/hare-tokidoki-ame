shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// 날렵한 선: 화면에서 굵기를 정함. 양끝은 뾰족하고, 가운데 한쪽이 굵음
varying vec4 vc; varying float fade;
void vertex() {
	vec4 a = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), b = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX + normalize(TANGENT.xyz) * 0.02, 1.0);
	float z = max(a.w, 0.05); vec2 d = b.xy / max(b.w, 0.01) - a.xy / z; d.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y; d = normalize(d + vec2(1e-6)); vec2 n = vec2(-d.y, d.x);
	float s = UV.y, peak = mix(0.3, 0.7, UV2.y); float w = s < peak ? s / peak : (1.0 - s) / (1.0 - peak); w = pow(clamp(w, 0.0, 1.0), 0.7);
	float px = UV2.x * w * clamp(4.5 / z, 0.30, 1.5) * VIEWPORT_SIZE.y / 1080.0;
	a.xy += n * UV.x * px / VIEWPORT_SIZE.y * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * z;
	a.z += 0.0035 * a.z;   // 표면에 묻히지 않게 살짝 앞으로(거꾸로 된 깊이)
	POSITION = a; vc = COLOR; fade = clamp(1.25 - z / 26.0, 0.0, 0.92);
}
void fragment() { ALBEDO = vc.rgb; ALPHA = fade; }
