shader_type sky;
uniform sampler2D sky_tex : source_color, filter_linear, repeat_disable;
uniform float drift = 0.0;
void sky() {
	float az = degrees(atan(EYEDIR.x, -EYEDIR.z)) - drift, el = degrees(asin(clamp(EYEDIR.y, -1.0, 1.0)));
	COLOR = texture(sky_tex, vec2(clamp((az + 80.0) / 160.0, 0.001, 0.999), clamp((90.0 - el) / 100.0, 0.001, 0.999))).rgb;
}
