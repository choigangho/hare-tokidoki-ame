shader_type spatial;
uniform sampler2D broom : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cement_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D contact_tex : filter_linear_mipmap, repeat_disable;
uniform vec4 contact_map;
varying vec3 pos;

void vertex(){
	pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y += .005;
}

void fragment(){
	float x = pos.x;
	float side = pos.z+152.73-.14*max(0.,188.-x)-.12*max(0.,x-193.);
	float slope = 22.68-.193*(x-187.);
	// 반사경을 돌면 골목 축이 달라지고 비탈도 완만해진다.
	bool lane = x>210.;
	if(lane){
		vec2 along = vec2(.342,.9397);
		vec2 offset = pos.xz-vec2(215.84,-147.8);
		x = dot(offset,along);
		side = dot(offset,vec2(along.y,-along.x));
		slope = 17.29-.074*x-.069*max(x-1.6,0.);
	}
	vec2 uv = pos.xz;
	float shade = texture(contact_tex,(vec2(pos.x,-pos.z)-contact_map.xy)*contact_map.zw).r;
	vec3 grain = texture(cement_tex,uv*.46).rgb;
	vec3 base = texture(broom,uv.yx*.62).rgb;
	float grit = texture(cement_tex,uv*3.17).g;
	float cut = x+.034*(grit-.25)+.013*sin(3.*x+side)+.003*sin(7.*side)+.018*side;
	float aa = max(.001,fwidth(cut)*.52);
	if(lane){
		if(x< -5.27 || x>3.15 || abs(side)>1.31 || abs(pos.y-slope)>.223) discard;
	}else if(x<183.5 || x>199.1 || abs(side)>1.84 || abs(pos.y-slope)>.38) discard;
	float pitch = lane ? .119 : .164;
	float d = abs(fract(cut/pitch+.5)-.5)*pitch;
	float width = lane ? .0045 : .008;
	float groove = 1.-smoothstep(width-aa,width+aa,d);
	float rim = 1.-smoothstep(.004-aa,.004+aa,abs(d-.014));
	float joint = abs(fract((x-.04*side)/3.28+.5)-.5)*3.28;
	float seam = 1.-smoothstep(.009-aa,.009+aa,joint);
	float wear = smoothstep(1.22,1.87,abs(side)+grain.r*.34);
	vec3 slab = (base*.38+grain*.63)*vec3(.69,.83,.96)*(.42+1.95*grit);
	slab *= 1.-wear*.32+(.15*rim-.49*groove)*(1.-smoothstep(.018,.068,aa))-.58*seam;
	float line = 1.-smoothstep(.033-aa,.033+aa,abs(side-1.33));
	slab = mix(slab,vec3(.72),smoothstep(188.8,189.,x)*line*clamp(.42+grit,0.,1.));
	if(lane){
		float track = smoothstep(.84,1.,side);
		slab *= mix(vec3(.97,.99,1.),vec3(.52,.57,.61),track);
	}
	ALBEDO = slab*(1.-.45*shade);
	ROUGHNESS = .92;
}
