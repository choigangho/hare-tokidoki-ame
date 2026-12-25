shader_type spatial;
// 말아 올리는 철제 셔터. 살마다 둥근 배와 접힌 골이 있고, 위에서 흘러내린 때와 아래쪽 녹이 앉는다.
// 살 간격이 화면 한 픽셀에 가까워지면 줄을 평균색으로 바꾼다.
uniform vec3 enamel : source_color;
uniform float ground = 3.42;
uniform float rusty = .62;
varying vec3 place;
varying vec3 facing;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.55);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment() {
	float along = dot(place.xz,normalize(vec2(facing.z,-facing.x)+vec2(1e-4)));
	float band = place.y/.068;
	float fade = 1.-smoothstep(.18,.62,fwidth(band));
	float at = fract(band);
	// 살의 단면: 배가 부르다가 윗살 밑으로 접혀 들어간다.
	float slope = (at-.45)*1.15;
	float seam = smoothstep(.86,.93,at)*(1.-smoothstep(.97,1.,at));
	vec3 n = normalize(facing+vec3(0.,slope*fade*step(.0,1.-abs(facing.y)-.5),0.));
	NORMAL = normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	float slat = hash(vec2(floor(band),3.));
	float run = noise(vec2(along*9.,place.y*.55))*.6+noise(vec2(along*31.,place.y*1.1+7.))*.4;
	float cloud = noise(vec2(along*1.7,place.y*1.3)+4.);
	vec3 tone = enamel*(.95+.08*(slat-.5)*fade);
	tone *= 1.-.15*smoothstep(.52,.82,run)-.13*smoothstep(.5,.85,cloud);
	tone *= 1.-.62*seam*fade-.05*(1.-fade);
	float foot = 1.-smoothstep(.0,.55,place.y-ground);
	float rust = smoothstep(.70,.90,noise(vec2(along*23.,place.y*9.))*.55+.45*run+.16*foot+.10*seam);
	tone = mix(tone,vec3(.20,.085,.035),rust*rusty);
	ALBEDO = tone;
	METALLIC = .0;
	ROUGHNESS = mix(.52,.85,rust);
}
