shader_type spatial;
// 깃 한 장마다 깃대와 깃가지, 옅은 끝, 어두운 가로띠를 그린다. 몸통은 짧은 깃이 겹친 결로 칠한다.
render_mode cull_disabled;
uniform bool quill = false;
varying vec3 tint;
varying vec3 rest;
varying flat float bare;
varying flat float own;
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);
}
void vertex() {
	tint = COLOR.rgb;
	bare = COLOR.a;
	own = quill ? UV2.x : 0.;
	rest = quill ? vec3(UV,0.) : vec3(UV,UV2.x);
}
void fragment() {
	vec3 c = tint;
	if (quill) {
		float across = rest.x;
		float along = rest.y;
		c *= .80+.42*fract(own*7.31);
		float barb = sin((along*70.-abs(across)*7.)*6.283);
		c *= 1.+.10*barb*smoothstep(1.2,.2,fwidth(along)*70.);
		float band = smoothstep(.55,.95,sin(along*24.+own*9.+across*.8));
		c *= 1.-.26*band*smoothstep(.12,.35,along);
		c = mix(c,c*1.75+vec3(.018,.012,.006),smoothstep(.70,1.,abs(across))*.40*smoothstep(.9,.5,along)+smoothstep(.90,1.,along)*.38);
		c = mix(c,vec3(.10,.072,.045),smoothstep(.10,.04,abs(across))*.8);
	} else if (bare>.5) {
		vec2 q = vec2(rest.x*120.,(rest.z+rest.y*.8)*210.);
		q.y += .5*mod(floor(q.x),2.);
		vec2 f = fract(q);
		float edge = length((f-vec2(.0,.5))*vec2(.9,1.6));
		c *= .74+.5*hash(floor(q))+.35*smoothstep(.75,.35,edge)-.2;
		c = mix(c,c*.45,smoothstep(.16,.05,abs(f.y-.5))*.55);
	}
	ALBEDO = c;
	ROUGHNESS = bare>.5 ? .82 : .4;
	SPECULAR = .25;
	BACKLIGHT = quill ? c*.55 : vec3(0.);
	if (!FRONT_FACING) {
		NORMAL = NORMAL;
	}
}
