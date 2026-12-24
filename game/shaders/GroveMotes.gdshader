shader_type spatial;
// 볕줄기 속 먼지와 꽃가루. 해가 닿는 곳에서만 빛나므로 그늘과 트인 길에서는 보이지 않는다.
render_mode skip_vertex_transform, blend_add, cull_disabled, depth_draw_never, ambient_light_disabled, specular_disabled, fog_disabled;
uniform vec3 room = vec3(9.,5.,9.);
uniform float strength = 4.;
varying float fade;

void vertex() {
	vec3 seed = INSTANCE_CUSTOM.xyz; float clock = TIME*(.6+seed.x*.6);
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 drift = vec3(.045,-.012,-.07)*TIME+vec3(sin(clock*.7+seed.y*40.),sin(clock*.5+seed.z*40.)*.8,cos(clock*.6+seed.x*40.))*.10;
	vec3 p = eye+(fract(seed+(drift-eye)/room)-.5)*room;
	float away = distance(p,eye);
	float grain = .0011+.0022*INSTANCE_CUSTOM.w*INSTANCE_CUSTOM.w;
	// 아주 작은 알갱이는 한 화소보다 얇아지지 않게 하고 그만큼 옅게 한다.
	float least = away*.75/(PROJECTION_MATRIX[1][1]*-1.*VIEWPORT_SIZE.y); least = abs(least);
	float size = max(grain,least);
	fade = strength*pow(grain/size,2.)*smoothstep(.25,.8,away)*(1.-smoothstep(room.x*.36,room.x*.5,away));
	vec3 view = (VIEW_MATRIX*vec4(p,1.)).xyz+vec3(VERTEX.xy*size*2.,0.);
	POSITION = PROJECTION_MATRIX*vec4(view,1.);
	VERTEX = view; NORMAL = vec3(0.,0.,1.);
}

void fragment() {
	vec2 q = UV*2.-1.;
	ALBEDO = vec3(1.);
	ALPHA = fade*pow(max(1.-dot(q,q),0.),1.5);
}

void light() {
	float ahead = pow(max(dot(-VIEW,LIGHT),0.),3.);
	DIFFUSE_LIGHT += LIGHT_COLOR*ATTENUATION*(.25+3.2*ahead);
}
