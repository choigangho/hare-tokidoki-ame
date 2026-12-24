shader_type spatial;
// 서로 높이가 다른 세 창에 주방 선반 하나가 이어진다.
uniform vec3 origin;
uniform vec3 along;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
varying vec2 pane;

void vertex(){
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz-origin;
	pane = vec2(dot(p,along),p.y);
}

float soft(float d, float blur){
	return 1.-smoothstep(-blur,blur,d);
}

void fragment(){
	vec3 eye = mat3(INV_VIEW_MATRIX)*VIEW;
	vec2 ray = vec2(dot(eye,along),eye.y)/max(.32,dot(eye,cross(along,vec3(0.,1.,0.))));
	vec3 grit = texture(grain,pane*vec2(2.7,1.5)).rgb;
	vec2 p = pane-.19*ray+.032*(grit.rg-.25);
	float blur = .017+min(.03,fwidth(p.x));
	// 선반 위에 몇 겹씩 엎어 놓은 사발. 젖빛 유리에 가까운 물건의 윤곽만 남긴다.
	float shelf = soft(abs(p.y-1.426)-.024,blur);
	float bowls = 0.;
	for(int i=0;i<3;i++){
		float x = abs(p.x-(.96+.32*float(i)));
		float y = p.y-1.453;
		float h = i==1 ? .235 : .152;
		float edge = .116-.041*smoothstep(h-.092,h,y);
		bowls = max(bowls,soft(max(x-edge,abs(y-h*.5)-h*.5),blur));
	}
	vec2 jar = abs(p-vec2(2.68,1.58));
	float crock = soft(max(jar.x-.105,jar.y-.132),blur);
	crock = max(crock,soft(max(jar.x-.074,abs(p.y-1.73)-.022),blur));
	vec2 back = pane-.42*ray;
	float lamp = exp(-10.24*(back.y-2.07)*(back.y-2.07))*(.68+.32*cos((back.x-.73)*4.));
	float light = .32+.56*lamp+.105*cos(3.*back.x)+.12*grit.r;
	light *= 1.-.66*max(shelf,max(bowls,crock));
	vec3 warm = mix(vec3(.44,.225,.087),vec3(1.,.81,.48),smoothstep(.09,.9,light));
	float edge = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO = mix(.32*warm,vec3(.31,.38,.42),edge);
	EMISSION = warm*light*(.79-.47*edge);
	ROUGHNESS = .42;
}
