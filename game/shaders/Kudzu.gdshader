shader_type spatial;
render_mode cull_disabled;
// 칡잎(nature/Kudzu.gd). 마을 공통의 light() 를 바로 써서 공통 마감이 건너뛰게 한다.
#include "res://shaders/WetLeaf.gdshaderinc"
varying float finish_shine;
varying float finish_day;

void fragment() {
	// 잎 뒷면은 허옇고, 볕을 받은 앞면은 노란 기가 돈다.
	vec3 leaf = COLOR.rgb*COLOR.rgb;
	leaf = FRONT_FACING ? leaf : mix(leaf,vec3(.34,.42,.25),.45);
	// 잎맥
	float rib = smoothstep(.030,.0,abs(UV.x-.5));
	leaf *= 1.+rib*.35;
	leaf *= .80+.30*smoothstep(.0,.42,abs(UV.x-.5));
	ALBEDO = wet_leaf(leaf);
	ROUGHNESS = mix(.62,.35,wx_wet.x);
	SPECULAR = .25;
	finish_shine = 0.;
	finish_day = 1.;
}
#include "res://shaders/FinishLight.gdshaderinc"
