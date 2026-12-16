shader_type spatial;
uniform int kind;
uniform sampler2D stones : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D repair : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stains : filter_linear_mipmap, repeat_disable;
uniform vec4 bounds;
varying vec3 world;
varying vec3 face;

// 첫 건널목 양끝의 레일 단면을 고무판 높이에 맞춘다.
// 두 선로는 침목 간격만큼 어긋나므로 각 선로의 마지막 이음 위치를 쓴다.
float crossing_height(vec3 p,float red){
	vec2 delta = vec2(p.x,-p.z)-vec2(192.35,56.16);
	vec2 along = vec2(.816,.577);
	float d = dot(delta,vec2(-along.y,along.x));
	float s = dot(delta,along);
	bool far_track = d>3.;
	float end = s<0. ? (far_track ? -3.95 : -4.69) : (far_track ? 3.24 : 3.70);
	if(abs(s-end)>.14 || abs(d-(far_track ? 6.5 : 0.))>1.) return p.y;
	float deck = s<0. ? (far_track ? 3.723 : 3.730) : (far_track ? 3.762 : 3.766);
	// 3.6 cm 두께의 레일 머리를 유지하고 아래 몸통은 판 아래로 접는다.
	if(red>.48 && p.y>deck+.08) return p.y-(s<0. ? (far_track ? .138 : .144) : (far_track ? .160 : .156));
	if(red<.48) return deck-.04+(p.y-deck)*.08;
	return p.y;
}

void vertex(){
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(kind==1){
		VERTEX.y += crossing_height(world,COLOR.r)-world.y;
		world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	}
	face = mat3(MODEL_MATRIX)*NORMAL;
}

void fragment(){
	vec2 p = world.xz;
	vec2 uv = abs(face.y)>.65 ? p : vec2(abs(face.x)>abs(face.z)?world.z:world.x,world.y);
	vec2 mark = texture(stains,(p*vec2(1.,-1.)-bounds.xy)/bounds.zw).rg;
	float grain = texture(cement,uv*.84).r;
	vec3 tint = COLOR.rgb;
	float wear = clamp(.67+1.24*grain,.68,1.28);
	ROUGHNESS = .88;
	if(kind==0){
		// 윗면의 쇄석, 사면과 따로 모델링된 돌 알갱이까지 같은 좌표로 잇는다.
		vec2 st = p*.39+world.y*vec2(.12,.19);
		vec3 rock = texture(stones,st).rgb;
		float luma = dot(rock,vec3(.3,.56,.14));
		vec3 stone = mix(rock,vec3(luma),.44)*vec3(.96,.89,.84);
		stone *= clamp(.79+grain,.78,1.18)*clamp(tint.r/.36,.78,1.32);
		stone *= 1.-.66*mark.r;
		ALBEDO = mix(stone,stone*vec3(1.,.54,.34),mark.g*.83);
		ROUGHNESS = .98;
	} else if(kind==1){
		float polished = step(.48,tint.r)*smoothstep(.64,.96,face.y);
		ALBEDO = mix(vec3(.174,.078,.041)*wear,vec3(.47,.465,.436),polished);
		ROUGHNESS = mix(.81,.29,polished);
		METALLIC = mix(.22,.72,polished);
	} else if(kind==2 || kind==4){
		vec3 concrete = tint*tint*wear;
		ALBEDO = mix(concrete,concrete*vec3(.82,.52,.35),mark.g*.77);
	} else if(kind>=6){
		// 차선과 덧씌운 포장, 측구에 같은 노면 입자가 이어진다.
		float grit = texture(cement,p*3.78).g;
		float dust = texture(cement,p*.27).r;
		float speck = clamp(.56+1.15*grain+.87*grit,.49,1.32);
		if(kind==6){
			float loss = 1.-smoothstep(.28,.43,.56*grit+.23*grain+.21*dust);
			ALBEDO = mix(vec3(.46,.45,.403),vec3(.075,.069,.063),loss*.93)*min(speck,1.13);
		} else if(kind==7){
			float joint = step(.15,tint.r);
			float chips = texture(repair,p*.86).r;
			float fill = texture(repair,p.yx*.34).r;
			float fleck = clamp(.81+2.9*(chips-.19)+1.78*(fill-.19),.48,1.3);
			ALBEDO = mix(vec3(.028,.026,.025),vec3(.084,.086,.092),joint)*fleck*(.78+.66*grain);
		} else {
			float dirt = smoothstep(.25,.43,dust+.26*(grain-.3));
			ALBEDO = tint*tint*speck*mix(vec3(.83,.81,.77),vec3(.54,.50,.43),dirt);
		}
	} else if(kind==3 && tint.r<.15 && abs(tint.g-tint.r)<.01 && world.y<4.1){
		ALBEDO = vec3(.043,.04,.039)*wear;
	} else {
		ALBEDO = tint*(kind==5 ? .32 : .6)*wear;
	}
}
