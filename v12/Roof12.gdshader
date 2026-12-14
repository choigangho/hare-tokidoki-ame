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
		NORMAL = normalize(NORMAL+.41*roll*fade.x*ridge_axis);
		base *= 1.-.52*row+(.16*cos(phase)-.16*line(p.x-.5,.053,px.x))*fade.x;
		ROUGHNESS = .57;
	} else if(kind==2.) {
		float rib = line(p.x*.63,.034,px.x*.63);
		base *= 1.+(.29*rib-.43*line(p.x*.63-.049,.031,px.x*.63))*(1.-smoothstep(.3,1.,px.x));
		ROUGHNESS = .61;
	} else if(kind==3.) {
		base *= 1.-.34*row-.2*line(p.x*.75+.5*mod(floor(p.y),2.),.022,px.x*.75)*fade.x*fade.y;
	}
	ALBEDO = base;
}
