// 하늘빛이 드는 정도를 적은 입체 지도(world/SkyMap.gd)와 세기. 세기가 0이면 쓰지 않는다.
uniform sampler3D finish_sky : filter_linear, repeat_disable, hint_default_white;
uniform float finish_sky_on = 0.;
// 하늘이 안 보이는 곳의 밝기. 밤에는 Finish.gd 가 올린다.
global uniform float wx_under;
// 다 트인 곳의 밝기, 다 트였다고 치는 값
uniform vec2 finish_sky_curve = vec2(1.06,.72);
// 하늘 대신 둘레의 벽과 바닥에서 되비친 빛의 빛깔
uniform vec3 finish_bounce = vec3(1.03,1.,.95);
const vec3 FINISH_SKY_CORNER = vec3(-60.,-4.,-400.);
const vec3 FINISH_SKY_SIZE = vec3(512.,64.,512.);
varying float finish_day;

// 면에서 조금 떨어진 자리의 값을 읽는다. 면 바로 위는 자기 자신에 가린다.
float finish_daylight(vec3 vertex,vec3 normal,mat4 to_world) {
	if (finish_sky_on<=0.) return 1.;
	vec3 fs_n = normalize(mat3(to_world)*normal);
	vec3 fs_p = (to_world*vec4(vertex,1.)).xyz+fs_n*1.05;
	vec3 fs_at = vec3(fs_p.x-FINISH_SKY_CORNER.x,fs_p.z-FINISH_SKY_CORNER.z,fs_p.y-FINISH_SKY_CORNER.y)/FINISH_SKY_SIZE.xzy;
	if (any(lessThan(fs_at,vec3(.002))) || any(greaterThan(fs_at,vec3(.998)))) return 1.;
	float fs_open = textureLod(finish_sky,fs_at,0.).r;
	// 둘레에서 되비친 빛이 있어 새까맣지는 않다. 트인 길은 지금 밝기를 지킨다.
	return mix(1.,mix(wx_under,finish_sky_curve.x,pow(clamp(fs_open/finish_sky_curve.y,0.,1.),.85)),finish_sky_on);
}

// 벽과 바닥에서 튕긴 빛(world/Bounce.gd). 상점가에만 있다. 세기가 0이면 쓰지 않는다.
uniform sampler3D fb_light : filter_linear, repeat_disable;
uniform sampler3D fb_lean : filter_linear, repeat_disable;
uniform mat4 fb_frame;
uniform float fb_on = 0.;
const vec3 FB_SIZE = vec3(138.,11.25,22.5);
// 마을 길 둘레의 튕긴 빛(world/TownLight.gd). 걷는 사람을 따라다니는 그림이고, 세기는 이미 믿는 정도를 곱해 두었다.
uniform sampler3D tl_light : filter_linear, repeat_disable;
uniform sampler3D tl_lean : filter_linear, repeat_disable;
uniform float tl_on = 0.;
global uniform vec4 wx_light_at;
const vec3 TL_SIZE = vec3(128.,48.,128.);

// 상점가의 튕긴 빛에 믿는 정도를 곱한 빛깔과, 상점가와 마을을 합쳐 믿는 정도. 둘레로 갈수록 0.
// roofed 는 상점가 그림, street 는 마을 길 그림의 빛깔과 믿는 정도(빛깔에 곱하지 않음)다.
vec4 finish_bounced(vec3 vertex,vec3 normal,mat4 to_world,out vec4 roofed,out vec4 street) {
	vec4 fb_out = vec4(0.);
	street = vec4(0.);
	roofed = vec4(0.);
	if (fb_on<=0. && tl_on<=0.) return fb_out;
	vec3 fb_n = normalize(mat3(to_world)*normal);
	vec3 fb_p = (to_world*vec4(vertex,1.)).xyz+fb_n*.55;
	if (fb_on>0.) {
		vec3 fb_at = (fb_frame*vec4(fb_p,1.)).xyz/FB_SIZE;
		if (all(greaterThan(fb_at,vec3(0.))) && all(lessThan(fb_at,vec3(1.)))) {
			vec4 fb_sum = textureLod(fb_light,fb_at,0.);
			vec3 fb_way = textureLod(fb_lean,fb_at,0.).xyz;
			float fb_face = max(1.+2.*dot(fb_way,mat3(fb_frame)*fb_n),.12);
			// 사진은 어디에 서서 찍어도 상점가의 먼 쪽이 어둑하게 가라앉는다(N297·N222).
			fb_face *= mix(1.,.42,smoothstep(16.,75.,length(vertex)));
			roofed = vec4(fb_sum.rgb*fb_face*fb_on,fb_sum.a);
			fb_out = vec4(roofed.rgb*roofed.a,roofed.a);
		}
	}
	if (tl_on>0. && fb_out.a<.99) {
		vec3 tl_at = (fb_p-wx_light_at.xyz)/TL_SIZE;
		if (all(greaterThan(tl_at,vec3(0.))) && all(lessThan(tl_at,vec3(1.)))) {
			vec4 tl_sum = textureLod(tl_light,tl_at,0.);
			float tl_face = max(1.+2.*dot(textureLod(tl_lean,tl_at,0.).xyz*2.-1.,fb_n),.38);
			street = vec4(tl_sum.rgb*tl_face/max(tl_sum.a,.001),tl_sum.a*(1.-fb_out.a));
			fb_out.a += street.a;
		}
	}
	return fb_out;
}

// 반사 상자의 한 면을 찍는 중인지. 상자에서는 CAMERA_VISIBLE_LAYERS 가 온통 켜져 있어 층으로는 가려지지 않고, 작은 정사각형에 90도로 찍는 것은 상자뿐이다.
bool finish_mirrored(vec2 canvas,mat4 lens) {
	return canvas.x==canvas.y && canvas.x<=1024. && abs(abs(lens[0][0])-1.)<.001;
}

// 해의 그림자는 화질에 따라 48~90 m 까지만 그리고 끝에서 차츰 옅어진다(Alley.gd). 그 너머의 지붕 밑 바닥에 볕이 그대로 들면 상점가 끝이 하얗게 뜨므로
// 하늘이 덜 보이는 만큼 해를 가린다. trust 는 상점가의 튕긴 빛 그림을 믿는 정도로, 상점가 밖은 건드리지 않는다.
float finish_sunlit(vec3 vertex,bool mirrored,float open_sky,float trust) {
	// 반사 상자는 그림자 없이 찍는다. 가까운 지붕 밑도 가려진 것으로 보아야 볕 든 바닥이 비치지 않는다.
	float shadowless = mirrored ? 1. : smoothstep(34.,44.,length(vertex));
	return 1.-shadowless*trust*(1.-smoothstep(.65,1.,open_sky));
}
