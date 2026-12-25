shader_type spatial;
// 재료의 결(PartCoat.gdshaderinc). 젖빛 유리에는 입히지 않는다.
#define PART_KIND (finish==2. ? -1 : finish>=3. ? 0 : 1)
uniform sampler2D timber : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world;
varying vec2 local;
varying flat float finish;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	finish = floor(UV.x*.25+.5);
	local = UV-vec2(finish*4.,0.);
}

void fragment() {
	vec2 board = finish==1. ? local.xy : local.yx;
	vec2 seed = (world.xz-local.x*vec2(.19,.43))*.013;
	vec3 grain = texture(timber,board*vec2(.64,1.77)+seed).rgb;
	vec3 tone = COLOR.rgb;
	float foot = smoothstep(.01,.28,local.y);
	if(finish==2.) {
		// 젖빛 유리 안의 부드러운 명암과 바깥 하늘이 비치는 각도. 실내는 그리지 않는다.
		vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float sky = smoothstep(-.45,.57,ray.y);
		float graininess = texture(timber,local*vec2(3.2,2.4)).g;
		float haze = smoothstep(.3,1.82,local.y+.22*graininess);
		float edge = abs(dot(NORMAL,VIEW));
		vec3 reflection = mix(vec3(.085,.083,.07),vec3(.39,.55,.69),sky);
		vec3 frost = tone*mix(vec3(.51,.44,.34),vec3(1.12,1.07,1.),haze);
		float ripple = sin(local.x*530.)*(1.-smoothstep(.002,.009,fwidth(local.x)));
		ALBEDO = mix(frost,reflection,.17+.44*pow(1.-clamp(edge,0.,1.),3.))*(.938+.36*graininess+.036*ripple);
		ROUGHNESS = .37;
	} else if(finish>=3.) {
		ALBEDO = tone*(.86+.71*grain.g);
		METALLIC = finish==3. ? .56 : .12;
		ROUGHNESS = .45;
	} else {
		vec3 wood = clamp(vec3(1.)+2.8*(grain-vec3(.254,.145,.073)),vec3(.56),vec3(1.61));
		ALBEDO = tone*wood*mix(.66,1.,foot);
		ROUGHNESS = .72;
	}
}
