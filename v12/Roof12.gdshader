shader_type spatial;

uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 roof;
varying vec3 ridge_axis;

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n = mat3(MODEL_MATRIX)*NORMAL;
	vec3 axis = abs(n.y)>.9999 ? vec3(1.,0.,0.) : normalize(vec3(n.z,0.,-n.x));
	roof = vec2(dot(p,axis),dot(p,cross(n,axis)));
	ridge_axis = mat3(VIEW_MATRIX)*axis;
}

float line(float t,float width,float px) {
	return 1.-smoothstep(width-.5*px,width+.5*px,abs(fract(t+.5)-.5));
}

void fragment() {
	float kind = floor(UV.x+.5);
	vec2 p = roof/vec2(.285,.247);
	vec2 px = max(vec2(.001),fwidth(p));
	vec2 fade = 1.-smoothstep(vec2(.18),vec2(.87),px);
	vec3 grain_color = texture(grain,roof*.32).rgb;
	vec3 base = COLOR.rgb*(.78+.64*grain_color);
	float row = line(p.y,.045,px.y)*fade.y;
	ROUGHNESS = .82;
	if(kind==1.) {
		// 기와 골이 처마까지 이어진다. 폭이 한 픽셀에 가까워지면 굴곡을 줄인다.
		float phase = 6.283185*p.x;
		float roll = sin(phase)+.37*sin(2.*phase);
		// 기와 한 장씩 번진 유약과 빗물에 씻긴 가장자리.
		float tile = fract(sin(dot(floor(p),vec2(3.73,49.83)))*427.6);
		float glaze = (tile-.5)*fade.x*fade.y;
		base *= vec3(1.)+glaze*vec3(.235,.17,.126);
		base *= 1.+.13*line(p.y-.083,.054,px.y)*fade.y;
		NORMAL = normalize(NORMAL+.41*roll*fade.x*ridge_axis);
		base *= 1.-.52*row+(.16*cos(phase)-.16*line(p.x-.5,.053,px.x))*fade.x;
		ROUGHNESS = .57+.1*glaze;
	} else if(kind==2.) {
		// 금속 지붕의 접어 올린 이음매와 판별로 다른 바램
		float sheet = p.x*.63;
		float pixel = px.x*.63;
		float strength = 1.-smoothstep(.18,.76,pixel);
		float rib = line(sheet,.032,pixel);
		float shadow = line(sheet-.06,.043,pixel);
		float weather = fract(sin(floor(sheet)*17.69)*313.71)-.5;
		base *= 1.+(.28*rib-.48*shadow+.145*weather)*strength;
		NORMAL = normalize(NORMAL+ridge_axis*(rib-shadow)*.46*strength);
		ROUGHNESS = .61+.14*weather*strength;
	} else if(kind==3.) {
		base *= 1.-.34*row-.2*line(p.x*.75+.5*mod(floor(p.y),2.),.022,px.x*.75)*fade.x*fade.y;
	}
	ALBEDO = base;
}
