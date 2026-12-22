shader_type spatial;
render_mode unshaded;
uniform sampler2D street : source_color, filter_linear, repeat_disable;
uniform float scale_uv;
varying vec3 local_eye;

void vertex() {
	local_eye = inverse(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz)-VERTEX;
}

void fragment() {
	vec2 p = (UV-.5)*vec2(2.,-2.);
	float rr = dot(p,p);
	if (rr>1.) discard;
	float curve = .52*length(MODEL_MATRIX[0].xyz);
	vec3 n = normalize(vec3(p*curve-vec2(0.,.14),1.));
	vec3 ray = reflect(-normalize(local_eye),n);
	vec2 uv = .5-ray.xy*scale_uv/max(ray.z,.05);
	float edge = max(abs(uv.x-.5),abs(uv.y-.5));
	vec3 color = texture(street,uv).rgb;
	vec3 haze = mix(vec3(.17,.19,.19),vec3(.52,.69,.81),smoothstep(-.35,.18,ray.y));
	color = mix(color,haze,.13+.87*smoothstep(.39,.51,edge));
	ALBEDO = color*(1.-.36*smoothstep(.8,1.,rr))+.04;
}
