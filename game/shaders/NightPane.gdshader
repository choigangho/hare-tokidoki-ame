shader_type spatial;
// 가게와 집 창에 끼운 맑은 유리(ShopKit.gd). 낮에는 옅은 유리이고, 저녁이면 몇 집의 위층 창에서 커튼 너머로 불빛이 번진다.
// INSTANCE_CUSTOM: r 창마다 다른 수(0이면 켜지 않음, 음수면 바로 뒤가 천이라 비침이 없는 먼지 낀 유리), g·b 유리의 폭과 높이(m), a 창 안에서의 가로 자리(m)
render_mode blend_mix, depth_draw_never;
uniform vec4 tint : source_color = vec4(.6,.66,.68,.2);
global uniform float wx_lamp;
#include "res://shaders/GlassGleam.gdshaderinc"
varying flat vec4 own;

void vertex() {
	own = INSTANCE_CUSTOM;
}

void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = tint.a;
	ROUGHNESS = .06;
	SPECULAR = .7;
	float near = own.r<0. ? 0. : gleam_near(length(VERTEX));
	if (own.r<0.) {
		ROUGHNESS = .45;
		SPECULAR = .3;
		ALPHA = tint.a*.35;
	}
	if (near>0.) {
		// 비친 그림이 투명도에 깎이지 않도록, 유리가 가리는 몫만큼 쇠처럼 되비춘다. 나머지는 앉은 먼지다.
		vec3 out_way = mat3(INV_VIEW_MATRIX)*NORMAL;
		vec3 place = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*gleam_wave(place,out_way)*near);
		float share = gleam_share(dot(NORMAL,VIEW));
		float dust = .10;
		float hide = dust+share*(1.-dust);
		float grey = dust*dot(tint.rgb,vec3(.333));
		ALPHA = mix(tint.a,hide,near);
		ALBEDO = mix(tint.rgb,vec3((share+grey)/hide),near);
		METALLIC = share/(share+grey)*near;
		ROUGHNESS = mix(.06,.02,near);
	}
	float mine = abs(own.r);
	if (wx_lamp>0. && mine>0. && fract(mine*57.31)<.40) {
		float other = fract(mine*91.7);
		vec2 p = (UV-.5)*own.gb+vec2(own.a,0.);
		// 등은 창 위쪽 어딘가에 있고, 천의 주름이 그 빛을 가른다.
		vec2 from_bulb = (p-vec2(other*.8-.4,own.b*-.28))*vec2(.8,1.);
		float fold = 1.-.22*(.5+.5*cos(p.x*62.+1.7*sin(p.x*9.)))*(1.-smoothstep(.010,.035,fwidth(p.x)));
		vec3 warm = mix(vec3(1.,.47,.17),vec3(1.,.65,.36),other);
		float on = min(1.,wx_lamp);
		ALPHA = mix(ALPHA,.62,on);
		ALBEDO *= 1.-on;
		METALLIC *= 1.-on;
		EMISSION = warm*wx_lamp*fold*(.08+.48*exp(-dot(from_bulb,from_bulb)*.75));
	}
}
