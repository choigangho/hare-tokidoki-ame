shader_type spatial;
// 햇살 줄기 속의 먼지. 줄기 밖으로는 나가지 않고, 볕이 닿은 동안만 빛난다.
render_mode unshaded,blend_add,fog_disabled,shadows_disabled,cull_disabled,depth_draw_never,skip_vertex_transform;
#include "Sunbeam.gdshaderinc"
uniform float strength = 1.;
varying float glow;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float clock = TIME*(.35+.5*seed.x);
	// 천천히 내려앉으며 맴돈다. 창 크기로 나누어 어느 창이든 같은 빠르기로 움직인다
	vec3 size = vec3(length(u),length(v),length(way));
	vec3 drift = vec3(sin(clock*.7+seed.y*40.)*.07,cos(clock*.5+seed.z*40.)*.05,TIME*.018*(.4+seed.w)+.05*sin(clock*.6+seed.x*40.));
	vec3 q = fract(seed.xyz+drift/size);
	vec3 p = (MODEL_MATRIX*vec4(corner+u*q.x+v*q.y+way*q.z,1.)).xyz;
	vec3 seen = (VIEW_MATRIX*vec4(p,1.)).xyz;
	float away = length(seen);
	float grain = .0007+.0016*seed.w*seed.w*seed.w;
	// 한 화소보다 작아지는 알갱이는 크기를 붙들고 그만큼 옅게 한다
	float least = away*.8/abs(PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y);
	float wide = max(grain,least);
	// 구르며 반짝인다
	float glint = .35+.65*pow(.5+.5*sin(TIME*(.8+2.*seed.y)+seed.z*60.),3.);
	vec3 gaze = normalize(p-CAMERA_POSITION_WORLD);
	float ahead = pow(max(dot(gaze,-normalize(mat3(MODEL_MATRIX)*way)),0.),2.);
	glow = strength*glint*daylight(q)*pow(grain/wide,2.)*smoothstep(.12,.45,away)*(.5+1.8*ahead);
	VERTEX = seen+vec3(VERTEX.xy*wide*2.,0.);
	NORMAL = vec3(0.,0.,1.);
}

void fragment() {
	vec2 q = UV*2.-1.;
	ALBEDO = sun*glow*pow(max(1.-dot(q,q),0.),1.5);
	ALPHA = 1.;
}
