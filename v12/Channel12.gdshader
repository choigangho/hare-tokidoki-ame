shader_type spatial;
render_mode unshaded, fog_disabled;
varying vec2 sea;
void vertex() {
	sea = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
float hash(vec2 p) {
	vec3 q = fract(p.xyx*vec3(0.1031,0.1030,0.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 b = floor(p);
	vec2 u = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(hash(b),hash(b+vec2(1,0)),u.x),mix(hash(b+vec2(0,1)),hash(b+vec2(1,1)),u.x),u.y);
}
float wave(vec2 p) {
	return sin(p.x+sin(p.y*0.27))*cos(p.y+cos(p.x*0.32));
}
void fragment() {
	float d = length(VERTEX);
	float t = mod(TIME,3600.0);
	vec2 p = vec2(sea.x*0.955+sea.y*0.298,sea.y*0.955-sea.x*0.298);
	float ripple = noise(p*vec2(.35,1.18)+vec2(.22,.31)*t)*2.0-1.0;
	float swell = wave(sea*vec2(.054,.28)-vec2(.083,.21)*t);
	float glitter = noise(p*vec2(.59,2.69)-vec2(.05,.47)*t);
	float shine = smoothstep(1.25,1.87,ripple*.74+glitter+0.48*swell);
	vec3 tone = mix(vec3(.061,.232,.254),vec3(.175,.384,.44),.46+.27*swell+.19*ripple);
	tone += vec3(.56,.56,.51)*shine*(1.0-smoothstep(380.0,810.0,d));
	ALBEDO = mix(tone,vec3(.51,.67,.75),1.0-exp(-d*.00133));
}
