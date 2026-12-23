shader_type sky;
#include "res://shaders/CloudField.gdshaderinc"

uniform float overcast = 0.;
uniform bool dusk = false;
// 하늘빛을 모을 때만 쓴다. 지평선 아래를 햇빛 받은 땅빛으로 채운다.
uniform float ground_light = 0.;
void sky() {
	float h = max(EYEDIR.y,0.);
	float glow = max(0.,dot(EYEDIR,LIGHT0_DIRECTION));
	vec3 air = mix(vec3(.66,.797,.869),vec3(.056,.284,.584),1.-exp(-h*4.3));
	if (!AT_CUBEMAP_PASS) {
		vec2 uv = cloud_at(POSITION,EYEDIR,TIME);
		// 높은 구름의 가는 결은 바람에 조금 더 빨리 흐른다.
		vec2 thin = uv*vec2(1.,2.)-vec2(1.,-1.)*(TIME/3600.);
		float veil = textureLod(summer_clouds,thin,1.).r;
		air += vec3(.132,.122,.108)*smoothstep(.43,.79,veil)*smoothstep(.09,.45,h);
		vec2 offset = LIGHT0_DIRECTION.xz-EYEDIR.xz*LIGHT0_DIRECTION.y/(h+.12);
		vec2 shift = offset*inversesqrt(dot(offset,offset)+.04);
		float lod = 2.6*(1.-smoothstep(.02,.22,h));
		float density = textureLod(summer_clouds,uv,lod).r;
		float lit_side = textureLod(summer_clouds,uv+.022*shift,lod+.5).r;
		float shape = density+.12*(veil-.5)-.092*h;
		float edge = smoothstep(.485,.563,shape);
		float relief = smoothstep(-.112,.169,density-lit_side);
		float billow = smoothstep(.54,.79,shape);
		float silver = (1.-smoothstep(.53,.63,shape))*relief;
		vec3 cloud = mix(vec3(.414,.55,.688),vec3(.973,.946,.874),.17+.51*relief+.31*billow);
		cloud += vec3(.17,.156,.128)*silver;
		air = mix(air,cloud,edge*smoothstep(.028,.205,h));
		glow *= 1.-.066*edge;
	}
	air += vec3(1.,.84,.62)*(.102*pow(glow,9.)+1.3*pow(glow,620.));
	if (dusk) air = mix(air, mix(vec3(1.,.48,.26), vec3(.23,.215,.405),smoothstep(.0,.54,h)),.66);
	COLOR = mix(air,vec3(.52,.61,.72)*(.94-.48*h),overcast);
	if (AT_CUBEMAP_PASS && ground_light>0. && EYEDIR.y<0.) {
		vec3 earth = vec3(.30,.265,.215)*(dusk ? vec3(1.,.74,.62) : vec3(1.))*mix(1.,.62,overcast);
		COLOR = mix(COLOR,earth,ground_light*smoothstep(0.,.10,-EYEDIR.y));
	}
}
