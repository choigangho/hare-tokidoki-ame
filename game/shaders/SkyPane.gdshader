shader_type spatial;
// 아케이드 천창의 뿌연 유리를 밑에서 본 면(Arcade.gd). 바깥 빛이 유리에 퍼져 스스로 빛나는 것처럼 보인다.
render_mode unshaded, shadows_disabled, depth_draw_never, cull_back;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float day = 1.;
uniform vec3 sky_tint : source_color = vec3(.94,.95,.93);
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec2 q = place.xz;
	// 빗물에 쓸린 때가 고르지 않게 남고, 유리 장마다 때 탄 정도가 다르다.
	float broad = texture(grain,q*.11).r;
	float fine = texture(grain,q*.9+.3).r;
	float dirt = clamp((broad*.7+fine*.45-.42)*1.6,0.,1.);
	float sheet_tone = fract(sin(dot(floor(q/vec2(1.6,1.6)),vec2(41.7,289.3)))*4371.);
	vec3 col = sky_tint*day*mix(.62,1.06,1.-dirt)*mix(.86,1.04,sheet_tone);
	col = mix(col,col*vec3(.93,.95,.80),dirt*.8);
	ALBEDO = col;
	ALPHA = .93;
}
