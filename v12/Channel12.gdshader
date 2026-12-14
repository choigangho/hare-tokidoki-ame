shader_type spatial;
render_mode unshaded, fog_disabled;
uniform sampler2D shore : hint_default_white, filter_linear, repeat_disable;
uniform vec4 ferry;
uniform float thrust;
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
	vec2 uv = (vec2(sea.x,-sea.y)+vec2(2105.,2205.)+vec2(ripple*3.,swell*2.))/vec2(4560.,3610.);
	float deep = texture(shore,uv).r;
	float bank = 1.0-smoothstep(.03,.34,deep);
	float breeze = noise(p*vec2(.009,.032)+t*.016);
	tone *= mix(vec3(.60,.78,.76),vec3(.89,1.,1.),deep)*(.86+.24*breeze);
	tone = mix(tone,vec3(.034,.11,.098),bank*(.52+.17*ripple));
	tone += vec3(.59,.60,.55)*shine*(1.-bank*.78)*(1.0-smoothstep(390.0,840.0,d));
	// 양방향 연락선. 항적은 출발할 때 길어지고 접안하면서 짧아진다.
	vec2 rel = sea-ferry.xy;
	float along = dot(rel,ferry.zw);
	float across = abs(dot(rel,vec2(-ferry.w,ferry.z)));
	float speed = abs(thrust);
	float stern = -along*sign(thrust)-11.0;
	float turbulence = .56*ripple+.36*glitter+.18*swell;
	float trail = 1.0-smoothstep(13.0*speed,80.0*speed+.01,stern);
	float churn = smoothstep(-4.0,3.0,stern)*(1.0-smoothstep(1.3,5.8,across+1.9*turbulence));
	float bow = stern+24.0;
	float crest = abs(across-3.8-.245*bow+1.18*turbulence);
	float arms = (1.0-smoothstep(.38,2.45,crest))*smoothstep(-1.0,4.0,bow);
	float shadow = (1.0-smoothstep(11.,16.,abs(along)))*(1.0-smoothstep(4.,9.,across+ripple));
	tone *= 1.0-.57*shadow;
	tone = mix(tone,vec3(.95,1.,.96),speed*trail*max(churn,arms)*(.75+.23*turbulence));
	ALBEDO = mix(tone,vec3(.47,.64,.73),1.0-exp(-d*.00108));
}
