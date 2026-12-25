shader_type spatial;
render_mode cull_back, depth_draw_opaque;
// 전철의 유리. 비스듬히 볼수록 하늘이 더 비치고, 가장자리와 아래에 먼지가 남는다.
uniform vec3 tint : source_color = vec3(.05,.09,.085);
uniform float body = .42;
// 와이퍼가 닦은 자리를 그린 먼지 그림(앞유리)
uniform sampler2D film : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform bool filmed = false;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float facing = clamp(dot(NORMAL,VIEW),0.,1.);
	float edge = pow(1.-facing,4.);
	float cloud = textureLod(grit,at.xy*.21+at.zy*.17,4.).b;
	float run = smoothstep(.55,.80,textureLod(grit,vec2((at.x+at.z)*1.1,at.y*.03),3.).b);
	float dirt = .05+.10*cloud+.10*run;
	vec3 tone = tint;
	if (filmed) {
		vec4 seen = texture(film,UV);
		dirt = clamp((seen.r-.05)*.9,0.,.42);
	} else {
		dirt += .16*smoothstep(2.12,1.90,at.y);
	}
	ALBEDO = mix(tone,vec3(.30,.28,.245),dirt);
	ALPHA = clamp(body+dirt*.5+edge*.55,0.,.96);
	ROUGHNESS = mix(.035,.42,dirt);
	METALLIC = 0.;
	SPECULAR = .92;
}
