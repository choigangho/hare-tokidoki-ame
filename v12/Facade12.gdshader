shader_type spatial;

uniform sampler2D plaster : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shade_map : hint_default_white, filter_linear, repeat_disable;
varying vec2 wall;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	vec3 n = mat3(MODEL_MATRIX)*NORMAL;
	wall = vec2(dot(p.xz,vec2(n.z,-n.x)),p.y);
}

// 화면에서 한 픽셀보다 가늘어지면 줄눈을 부드럽게 지운다.
float seam(float t, float width, float pixel) {
	float d = abs(fract(t+0.5)-0.5);
	return (1.0-smoothstep(width-pixel*0.45,width+pixel*0.45,d))*(1.0-smoothstep(0.12,0.52,pixel));
}

void fragment() {
	vec2 px = max(fwidth(wall),vec2(0.0001));
	float style = floor(UV.x+0.00015);
	vec3 coat = texture(plaster,wall/2.8).rgb;
	vec3 tint = COLOR.rgb*mix(vec3(1.0),coat*1.36,0.68);
	ROUGHNESS = 0.87;
	if (style==1.0) {
		float y = wall.y/0.30;
		tint *= 1.0-0.31*seam(y,0.018,px.y/0.30)+0.09*seam(y-0.036,0.012,px.y/0.30);
		tint *= 1.0-0.14*seam(wall.x/3.6,0.0016,px.x/3.6);
	} else if (style==2.0) {
		vec3 grain = texture(wood,wall/2.0).rgb;
		tint = COLOR.rgb*(vec3(0.55)+grain*1.48);
	} else if (style==3.0) {
		vec2 t = wall/vec2(0.23,0.072);
		t.x += mod(floor(t.y),2.0)*0.5;
		float gap = max(seam(t.x,0.017,px.x/0.23),seam(t.y,0.052,px.y/0.072));
		tint *= 1.0-0.31*gap;
		ROUGHNESS = 0.53;
	} else if (style==4.0) {
		tint *= 0.93+0.14*sin(wall.x*83.7758)*(1.0-smoothstep(0.01,0.038,px.x));
		ROUGHNESS = 0.57;
	} else if (style==5.0) {
		tint *= 1.0-0.17*max(seam(wall.y/0.9,0.006,px.y/0.9),seam(wall.x/1.8,0.003,px.x/1.8));
	}
	// 정수부는 재질, 소수부는 벽별 음영 지도 좌표. 먼 거리에서는 얇은 음영을 줄인다.
	float ao = texture(shade_map,vec2(fract(UV.x),UV.y)).r;
	float weight = 1.0-0.7*smoothstep(28.0,78.0,length(VERTEX));
	ALBEDO = tint*mix(vec3(1.0),vec3(ao,ao*0.97+0.03,ao*0.88+0.12),weight);
}
