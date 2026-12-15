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
		// 골의 양끝은 높고 가운데는 낮다. 얹힌 기와의 코도 같은 곡선을 따른다.
		float phase = 6.283185*p.x;
		float arch = cos(phase);
		float roll = sin(phase)*(.35+.21*arch);
		float course = p.y-.087*arch;
		vec2 id = floor(vec2(p.x,course));
		float tile = fract(sin(dot(id,vec2(3.73,49.83)))*427.6);
		float glaze = (tile-.5)*fade.x*fade.y;
		float edge_px = px.y+.48*px.x;
		float visible = 1.-smoothstep(.2,.9,edge_px);
		float joint = line(course+.035,.063,edge_px)*visible;
		float lip = line(course-.074,.051,edge_px)*visible;
		vec3 uphill = cross(NORMAL,ridge_axis);
		// 각 줄의 끝이 아래 줄 위로 살짝 들려 볕이 비치는 각도가 바뀐다.
		float pitch = (.074-.5*joint-.24*lip+.12*glaze)*visible;
		NORMAL = normalize(NORMAL+roll*fade.x*ridge_axis+pitch*uphill);
		base *= vec3(1.)+glaze*vec3(.36,.29,.21);
		base *= (1.-.66*joint+.19*lip)*(1.+(.13*arch-.24*line(p.x-.116,.038,px.x))*fade.x);
		ROUGHNESS = .665+.14*glaze+.14*joint-.084*lip;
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
