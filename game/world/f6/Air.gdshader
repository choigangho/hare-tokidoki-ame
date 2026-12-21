shader_type sky;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform vec4 horizon : source_color;
uniform vec4 blue : source_color;
uniform vec4 mist : source_color;
uniform float clock;
void sky(){
	vec2 uv = EYEDIR.xz/(.23+max(0.,EYEDIR.y))*.46;
	uv.y += .0035*sin(uv.x*26.+clock*.63)*(1.-smoothstep(.0,.33,EYEDIR.y));
	float n = texture(field,uv*.64+vec2(.012*clock,0.)).r*.74+texture(field,uv*1.9+vec2(.025*clock,.24)).r*.26;
	float clouds = smoothstep(.46,.54,n)*.56+smoothstep(.54,.63,n)*.38;
	COLOR = mix(mix(horizon.rgb,blue.rgb,smoothstep(.0,.69,EYEDIR.y)),mist.rgb,clouds);
}
