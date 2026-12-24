shader_type spatial;
// 오래된 교사의 모르타르 벽. 모양은 ShopKit.gd 규칙으로 만든다(CUSTOM0 칠 색, COLOR.a 물때, UV2 벽 좌표).
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// 이 높이 아래는 그늘과 물에 검게 바랜다.
uniform float damp = 1.35;
uniform float aged = 1.;
// 모르타르의 뿜칠 요철. 강판은 거의 매끈하다.
uniform float bump = 1.3;
varying vec3 paint;

float dice(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float wash(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(dice(i),dice(i+vec2(1,0)),f.x),mix(dice(i+vec2(0,1)),dice(i+vec2(1,1)),f.x),f.y);
}
float cloud(vec2 p) {
	return wash(p)*.5+wash(p*2.03+7.1)*.28+wash(p*4.1+3.7)*.15+wash(p*8.3+1.9)*.07;
}

void vertex() {
	paint = OUTPUT_IS_SRGB ? pow(CUSTOM0.rgb,vec3(1./2.2)) : CUSTOM0.rgb;
}

void fragment() {
	vec2 q = UV2;
	float broad = cloud(q*vec2(.42,.34));
	float mid = cloud(q*vec2(1.7,1.3)+11.);
	float fine = texture(grain,q.yx*1.3).g/max(textureLod(grain,vec2(.5),12.).g,.02);
	// 위에서 아래로 흘러내린 물자국. 폭이 들쭉날쭉하고 길게 흐려진다.
	float run = wash(vec2(q.x*5.3+wash(q*1.1)*.6,q.y*.22))*.6+wash(vec2(q.x*17.,q.y*.5+4.))*.4;
	vec3 col = paint*(.80+.42*broad)*(.90+.20*mid)*mix(1.,fine,.35);
	// 덧바른 자리는 조금 밝고 결이 곱다.
	float patched = smoothstep(.70,.73,wash(q*vec2(.31,.47)+23.));
	col = mix(col,paint*1.06*mix(1.,fine,.2),patched*.35*aged);
	vec3 soot = (OUTPUT_IS_SRGB ? pow(vec3(.054,.051,.045),vec3(1./2.2)) : vec3(.054,.051,.045));
	float low = 1.-smoothstep(damp-1.25,damp+.9*(mid-.5)+.35*(run-.5),q.y);
	float sill = clamp(COLOR.a*1.5-.25+(run-.55)*1.6,0.,1.)*step(.35,q.y);
	float thread = smoothstep(.62,.80,run)*.35;
	float grime = clamp(low*(.62+.22*broad)+sill*.62+thread*(.4+.6*broad)*aged,0.,.88);
	col = mix(col,soot,grime);
	// 물이 자주 닿는 아래쪽의 옅은 이끼
	col = mix(col,col*vec3(.86,1.02,.72),low*smoothstep(.45,.7,broad)*.6);
	NORMAL_MAP = texture(relief,q/1.25).rgb;
	NORMAL_MAP_DEPTH = bump;
	if (!FRONT_FACING) col *= .6;
	ALBEDO = col;
	ROUGHNESS = .94;
	SPECULAR = .22;
}
