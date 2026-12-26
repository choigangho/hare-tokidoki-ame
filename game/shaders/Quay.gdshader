shader_type spatial;
// 재료의 결(PartCoat.gdshaderinc)
#define PART_KIND (seat ? 1 : 2)
// 부두 좌표로 마모와 틈새의 그늘을 계산한다. 도로와 다른 구역의 보도에는 적용하지 않는다.
uniform mat4 quay;
uniform vec2 benches;
uniform vec2 beds;
uniform bool seat;
uniform sampler2D cement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 pos;
varying vec3 axis;
void vertex() {
	pos = (quay*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis = abs(mat3(quay)*MODEL_NORMAL_MATRIX*NORMAL);
}
float outside_box(vec2 p,vec2 radius) {
	return length(max(abs(p)-radius,vec2(0.)));
}
void fragment() {
	vec2 p = pos.xz;
	vec2 plane = axis.y>.5 ? p : vec2(axis.x>.5 ? p.y : p.x,pos.y);
	float grain = texture(cement,plane*.64).r;
	float fine = texture(cement,plane*2.63).g;
	vec3 color = COLOR.rgb;
	float rough = .85;
	if (seat) {
		if (color.r>color.g*1.5) {
			// 등받이와 좌판은 결을 수평으로, 햇볕을 받는 면은 밝고 옅게.
			float crosswise = axis.y>.5 ? pos.z : pos.y;
			vec2 board = vec2(pos.x*.44,crosswise*1.81);
			float stripe = texture(wood,board).g;
			float edge = axis.y>.5 ? abs(fract((pos.z-10.68)/.092+.5)-.5) : abs(fract((pos.y-.614)/.119+.5)-.5);
			float worn = smoothstep(.33,.48,edge);
			color = mix(color,vec3(.45,.31,.19),.13+.19*axis.y+.16*worn);
			color *= clamp(.65+stripe*1.65+grain*.23,.66,1.37);
			rough = .68;
		} else {
			color *= (.74+.68*fine)*(.62+.38*smoothstep(.0,.14,pos.y));
			rough = .58;
		}
	} else if (pos.y>.475) {
		color = texture(soil,plane*.81).rgb*vec3(.47,.34,.24);
	} else if (pos.y>.001 || axis.y<.5) {
		color *= .55+.79*grain+.41*fine;
		color *= .61+.39*smoothstep(.0,.14,pos.y);
	} else {
		float patch = texture(cement,plane*.143).g;
		float grit = texture(soil,plane*1.13).r;
		float dirt = texture(soil,plane*.21).g;
		float salt = texture(cement,vec2(plane.x*.29,plane.y*1.78)).r;
		vec2 tile = vec2(2.,2.15);
		vec2 cell = (.5-abs(fract((p-vec2(0.,5.25))/tile)-.5))*tile;
		float joint = min(cell.x,cell.y);
		float width = max(.002,fwidth(joint));
		float seam = 1.-smoothstep(.006,.018+width,joint);
		float sea = smoothstep(13.9,15.88,p.y+.46*(salt-.4));
		vec2 leg = vec2(min(abs(p.x-benches.x),abs(p.x-benches.y)),p.y-10.86);
		vec2 bed = vec2(min(abs(p.x-beds.x),abs(p.x-beds.y)),p.y-9.35);
		float edge = outside_box(bed,vec2(1.056));
		float foot = outside_box(leg-vec2(.814,0.),vec2(.085,.275));
		float shade = .69*exp(-foot*15.)+.21*exp(-outside_box(leg,vec2(.94,.28))*3.9);
		shade += .56*exp(-edge*10.)+.14*exp(-edge*2.5);
		float border = min(17.9-abs(p.x),15.77-p.y);
		shade += .48*exp(-max(0.,border)*13.);
		float stain = (1.-smoothstep(.01,.16,joint+.064*(grit-.2)))*(.042+.14*patch);
		float runoff = (1.-smoothstep(.0,.57,edge))*smoothstep(.08,.2,dirt);
		color = mix(color,vec3(.235,.246,.24),.18*sea+.11*patch);
		color *= clamp(.38+.51*grain+.39*fine+.24*patch+.45*grit+.33*dirt,.59,1.35);
		color = mix(color,vec3(.127,.095,.066),.43*runoff);
		color *= (1.-min(.87,shade))*(1.-.18*seam-stain);
		rough = .85-.15*sea;
	}
	ALBEDO = color;
	ROUGHNESS = rough;
}
