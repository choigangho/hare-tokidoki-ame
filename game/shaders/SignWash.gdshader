shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// 간판 위로 내민 등이 밤에 간판을 비추는 빛. 진짜 조명을 늘리지 않고 판 앞의 얇은 면에 더한다.
global uniform float wx_lamp;
// 등마다의 자리(가로, 높이)와 간판에서 떨어진 거리(m)
uniform vec4 lamps[4];
uniform vec3 warm : source_color = vec3(1.,.90,.74);
uniform float power = 1.;
// 1이면 등의 유리 자체다.
uniform float lens = 0.;

void fragment() {
	float glow = lens;
	if (lens<=0.) {
		for (int i=0;i<4;i++) {
			vec2 off = UV-lamps[i].xy;
			float h = lamps[i].z;
			// 등은 아래를 보므로 등보다 위로는 거의 새지 않는다.
			glow += h*h*h*h*pow(h*h+dot(off,off*vec2(1.3,.42)),-2.)*smoothstep(.55,-.35,off.y);
		}
		// 골판의 골은 빛을 덜 받는다.
		float rib = fract(UV.x/.1914);
		glow *= .86+.14*smoothstep(.0,.08,rib)*(1.-smoothstep(.5,.58,rib))/max(1.,fwidth(UV.x)*12.);
	}
	ALBEDO = warm*glow*power*min(wx_lamp,1.2);
}
