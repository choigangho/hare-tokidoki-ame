shader_type spatial;
uniform sampler2D grain : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 place;
varying vec3 wall;
varying vec2 local_pos;
varying vec2 dims;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 along=normalize(vec2(4.25,-7.04));
	vec2 d=p.xz-vec2(79.41,-136.60);
	place=vec3(dot(d,along),p.y-50.3,dot(d,vec2(-along.y,along.x)));
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	wall=vec3(dot(n.xz,along),n.y,dot(n.xz,vec2(-along.y,along.x)));
	local_pos=VERTEX.xz;
	dims=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
}

void fragment(){
	vec2 p=wall.y>.9 ? place.xz : vec2(abs(wall.x)>.9?place.z:place.x,place.y);
	float dust=texture(grain,p*.49).r;
	float grit=texture(grain,p*3.25).r;
	float streak=texture(grain,p*vec2(1.7,.26)).g;
	float px=max(.001,length(fwidth(p)));
	vec3 stone=vec3(.318,.292,.255)*(.68+.64*dust+.43*grit);
	if(wall.y>.9){
		vec2 edge=(.5-abs(local_pos))*dims;
		float lip=min(edge.x,edge.y);
		stone*=1.+.25*(1.-smoothstep(.003,.015+px,lip));
		float footing=min(place.z-.08,length(max(abs(place.xz-vec2(5.69,1.94))-vec2(1.03,.29),vec2(0.))));
		stone*=.54+.46*smoothstep(.0,.31,footing+.094*(dust-.33));
		// 두 계단의 코에 홈을 내고 먼 곳에서는 서서히 지운다.
		if((place.x>6.94 && place.z>1.63)||(place.x>=3.12 && place.x<4.33 && place.z>2.59)){
			float nose=(local_pos.y+.5)*dims.y;
			float grooves=min(abs(nose-.036),abs(nose-.057));
			stone*=1.-.51*(1.-smoothstep(.002,.005+px,grooves))*(1.-smoothstep(.006,.018,px));
		}
	}else{
		stone*=mix(vec3(.38,.34,.29),vec3(.86,.85,.84),smoothstep(-.11,.46,place.y+.21*(streak-.35)));
	}
	ALBEDO=stone;
	ROUGHNESS=.91;
}
