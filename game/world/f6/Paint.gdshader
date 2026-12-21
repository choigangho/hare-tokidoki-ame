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
uniform bool hair;
uniform bool fringe;
uniform bool tartan;
uniform bool masonry;
uniform bool textile;
uniform float turn;
varying vec3 place;
varying vec3 face;

void vertex(){
	place = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	face = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	if(fringe){
		float strand = sin(clock*2.1-UV.y*2.8+VERTEX.x*5.);
		VERTEX.x += .012*turn*(1.-UV.y)+.016*strand*UV.y*UV.y*breeze;
		VERTEX.z += .013*UV.y*abs(strand)*breeze;
	}
	if(hair){
		float lag = UV.y*UV.y;
		float gust = sin(2.47*clock-UV.y*2.1)+.35*sin(4.51*clock+VERTEX.x*8.-UV.y*4.);
		VERTEX.x += lag*(.096*turn+.044*gust*breeze);
		VERTEX.z -= lag*(.023+.019*breeze*(1.+sin(2.15*clock-UV.y)));
		VERTEX.y += lag*.012*abs(gust)*breeze;
	}
	if(leaves){
		float cel = floor(clock*6.)/6.;
		float wind = sin(clock*1.69+place.x*0.91+place.z*0.71);
		float flutter = sin(3.73*cel+place.x*3.2+place.y*3.7);
		VERTEX += inverse(mat3(MODEL_MATRIX))*vec3(.083*wind+.028*flutter,.023*flutter,.036*wind)*breeze;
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
	float edge = .065+.035*sin(clock*.89+q.x*1.7+q.y);
	float patches = smoothstep(.49-edge,.49+edge,light);
	float cloud = texture(field,place.xz*.024+vec2(.037*clock,.17)).r;
	float dark = (1.-patches)*.6 + smoothstep(.45,.74,cloud)*.4;
	ink *= mix(vec3(1.06,1.03,.98),vec3(.36,.48,.62),shade*dark);
	float texture_value = texture(field,(place.xz+vec2(place.y*.3,place.y))*vec2(.65,1.84)).r;
	ink *= .935+.13*texture_value;
	if(masonry){
		// Surface-locked strokes. Vary density, never displace the wall.
		vec2 paper = vec2(place.x*.78+place.z*.64,place.y+place.x*.19-place.z*.15);
		vec2 grain = paper*vec2(.088,.71);
		float tide = sin(clock*.65+paper.x*1.76+paper.y*.83);
		float dry = texture(field,grain+vec2(.006*tide,.021*tide)).r;
		float stroke = smoothstep(.31,.7,dry+texture_value*.12-.07);
		float pool = texture(field,paper*.12+vec2(.014*clock,0.)).r;
		float bloom = smoothstep(.31,.67,pool+.089*tide);
		vec3 tint = mix(vec3(.72,.83,1.08),vec3(1.16,1.01,.82),bloom);
		ink *= mix(vec3(1.),tint,.77)*(.83+.32*stroke);
		ink *= 1.+.085*tide*(1.-dark);
		ink = mix(ink,ink.bgr*vec3(.54,.83,1.13),wet*.51);
		ink += vec3(.017,.024,.039)*wet*bloom;
	}
	if(tartan){
		vec2 grid = UV*vec2(12.,4.6);
		vec2 d = abs(fract(grid)-.5);
		vec2 band = 1.-smoothstep(vec2(.09),vec2(.16),d);
		vec2 thread = 1.-smoothstep(vec2(.012),vec2(.04)+min(fwidth(grid)*.35,vec2(.09)),abs(d-.23));
		ink *= 1.-.32*(band.x+band.y);
		ink += vec3(.078,.074,.068)*(thread.x+thread.y);
	}
	float deposit = smoothstep(.58,.89,top+texture_value*.17)*frost*(textile ? 0. : 1.);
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
	if(textile){EMISSION = pigment.rgb*.17;}
	if(accent){EMISSION = pigment.rgb*.22;}
	if(glass){
		EMISSION = vec3(1.,.49,.16)*glow;
	}
	ALBEDO = ink;
}
