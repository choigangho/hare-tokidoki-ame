shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
uniform vec4 pigment : source_color;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float breeze;
uniform float wet;
uniform float frost;
uniform float shade;
uniform float glow;
uniform bool leaves;
uniform bool glass;
uniform bool accent;
uniform bool ground;
varying vec3 place;
varying vec3 face;

void vertex(){
	place = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	face = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	if(leaves){
		float wind = sin(clock*1.69+place.x*0.91+place.z*0.71);
		float flutter = sin(3.73*clock+place.x*3.2+place.y*3.7);
		VERTEX += inverse(mat3(MODEL_MATRIX))*vec3(.068*wind+.017*flutter,.023*flutter,.036*wind)*breeze;
	}
}

void fragment(){
	vec3 ink = pigment.rgb;
	float top = abs(face.y);
	if(leaves){
		ink *= COLOR.rgb;
		ink = mix(ink,vec3(.17,.19,.20),max(frost*.76,wet*.52));
	}
	vec2 q = place.xz + vec2(.8,.51)*place.y;
	vec2 drift = vec2(.018*clock,.009*sin(clock*.88))*breeze;
	float light = texture(field,q*.115+drift).r*.68 + texture(field,q*.39+drift*2.).r*.32;
	float patches = smoothstep(.46,.53,light);
	float cloud = texture(field,place.xz*.024+vec2(.037*clock,.17)).r;
	float dark = (1.-patches)*.6 + smoothstep(.45,.74,cloud)*.4;
	ink *= mix(vec3(1.06,1.03,.98),vec3(.36,.48,.62),shade*dark);
	float texture_value = texture(field,(place.xz+vec2(place.y*.3,place.y))*vec2(.65,1.84)).r;
	ink *= .935+.13*texture_value;
	float deposit = smoothstep(.58,.89,top+texture_value*.17)*frost;
	if(ground){
		ink *= 1.-wet*.47;
		float damp = smoothstep(.35,.62,texture_value)*top*wet;
		vec2 uv = place.xz*3.25;
		vec2 cell = floor(uv);
		float phase = fract(sin(dot(cell,vec2(37.2,45.1)))*212.73);
		float age = fract(clock*1.7+phase);
		float ripple = 1.-smoothstep(.008,.038,abs(length(fract(uv)-.5)-.43*age));
		ink += vec3(.29,.4,.54)*damp*(.24+ripple*(1.-age)*step(phase,wet));
		ROUGHNESS = .84-.68*damp;
	} else {
		ROUGHNESS = .87;
	}
	ink = mix(ink,vec3(.83,.9,.98),deposit*.96);
	if(accent){EMISSION = pigment.rgb*.22;}
	if(glass){
		EMISSION = vec3(1.,.49,.16)*glow;
	}
	ALBEDO = ink;
}
