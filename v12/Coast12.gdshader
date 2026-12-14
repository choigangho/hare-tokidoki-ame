shader_type spatial;
render_mode unshaded, fog_disabled;

varying vec3 town;
void vertex() {
	town = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 n = mat3(INV_VIEW_MATRIX)*NORMAL;
	float light = .42+.87*max(0.,dot(n,normalize(vec3(.19,.85,.49))));
	float d = length(VERTEX);
	vec3 tint = COLOR.rgb*light;
	vec2 cell = vec2(dot(town.xz,vec2(n.z,-n.x))/2.94,UV.y/2.85);
	vec2 px = fwidth(cell);
	if(UV.x>.5 && UV.x<1.5) {
		// 먼 섬의 집은 유리와 처마 밑 그늘만 남긴다.
		vec2 frame = abs(fract(cell)-vec2(.5,.56));
		vec2 opening = 1.-smoothstep(vec2(.265,.235)-.45*px,vec2(.265,.235)+.45*px+.001,frame);
		float window = mix(opening.x*opening.y,.215,smoothstep(.23,.67,max(px.x,px.y)));
		tint *= 1.-.32*exp(-abs(UV.y)*1.75);
		tint = mix(tint,vec3(.053,.088,.102)*light,window*.82*step(0.,UV.y));
	} else if(UV.x<.5) {
		tint *= .92+.12*sin(town.x*.054+town.z*.086)+.065*cos(town.z*.184);
	}
	vec3 haze = mix(vec3(.39,.58,.709),vec3(.62,.775,.85),smoothstep(660.,2140.,d));
	float air = 1.-exp(-d*.00110);
	ALBEDO = mix(tint,haze,air);
}
