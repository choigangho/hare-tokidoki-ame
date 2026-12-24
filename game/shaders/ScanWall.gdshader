shader_type spatial;
// 상자를 이어 만든 벽에 스캔한 결을 입힌다. 자리는 세계 좌표에서 잡아 상자가 바뀌어도 무늬가 이어진다.
// 스캔의 밝기를 low 와 high 두 색 사이로 옮겨, 색은 원본 사진에 맞추고 요철과 얼룩만 스캔에서 가져온다.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dent : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mist : source_color, filter_linear_mipmap, repeat_enable;
uniform float size = 2.;
uniform vec3 low : source_color = vec3(.4);
uniform vec3 high : source_color = vec3(.8);
// 스캔 밝기(선형)에서 low 와 high 가 되는 자리
uniform vec2 span = vec2(.1,.5);
// 0 이면 스캔의 무늬 그대로, 1 이면 세로로 길게 몇 군데에만 high 가 나온다.
uniform float patchy = 0.;
// 스캔에 있는 녹빛과 흙빛을 남기는 정도
uniform float stain = .25;
uniform float relief = 1.;
uniform float grime = .3;
uniform float rough = .88;
uniform vec2 shift = vec2(0.);
varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment() {
	bool flat_top = abs(facing.y)>.6;
	vec3 along = flat_top ? vec3(1.,0.,0.) : normalize(vec3(facing.z,0.,-facing.x));
	vec3 up = flat_top ? vec3(0.,0.,-1.) : normalize(cross(facing,along));
	vec2 at = vec2(dot(place,along),dot(place,up))+shift;
	vec2 uv = vec2(at.x,-at.y)/size;
	vec3 tex = texture(skin,uv).rgb;
	float light = dot(tex,vec3(.30,.59,.11));
	float k = clamp((light-span.x)/max(.001,span.y-span.x),-.25,1.3);
	if (patchy>0.) {
		// 넓은 얼룩을 세로로 늘이고, 가장자리는 스캔의 벗겨진 모양과 잔결로 뜯는다.
		float drip = textureLod(mist,vec2(at.x*.10+.13,at.y*.05+.61),5.).r+(texture(mist,vec2(at.x*.6,at.y*.35)).r-.37)*.05+(k-.5)*.004;
		k = mix(k,k*.14+.92*smoothstep(-.0018,.0018,drip-.3695),patchy);
	}
	vec3 tone = mix(low,high,k);
	tone *= mix(vec3(1.),clamp(tex/max(.02,light),.35,1.8),stain);
	float wash = texture(mist,vec2(at.x*.43,at.y*.045)).r;
	float cloud = texture(mist,at*.09+.3).r;
	tone *= 1.-grime*(.75*smoothstep(.45,.20,wash)+.40*smoothstep(.45,.22,cloud));
	vec3 bump = texture(dent,uv).xyz*2.-1.;
	vec3 world = normalize(facing+(along*bump.x+up*bump.y)*relief);
	NORMAL = normalize((VIEW_MATRIX*vec4(world,0.)).xyz);
	ALBEDO = clamp(tone,0.,1.);
	ROUGHNESS = rough;
	SPECULAR = .35;
}
