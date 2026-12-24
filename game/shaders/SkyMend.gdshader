shader_type canvas_item;
render_mode unshaded;
// 벽 속에 든 칸은 하늘이 하나도 안 보여 0이다. 그대로 두면 옆 칸과 섞여 벽에 검은 얼룩이 진다.
// 그런 칸은 둘레의 트인 칸 값으로 메운다(world/SkyMap.gd).
uniform sampler2D open_sky : filter_nearest, repeat_disable;
const int WIDE = 512;
const int TILES = 8;

float cell(ivec3 p) {
	if (any(lessThan(p,ivec3(0))) || p.x>=WIDE || p.z>=WIDE || p.y>=TILES*TILES) return 0.;
	return texelFetch(open_sky,ivec2(p.y%TILES*WIDE+p.x,p.y/TILES*WIDE+p.z),0).r;
}

void fragment() {
	ivec2 at = ivec2(UV*float(WIDE*TILES));
	ivec2 tile = at/WIDE;
	ivec3 p = ivec3(at.x%WIDE,tile.y*TILES+tile.x,at.y%WIDE);
	float here = cell(p);
	if (here<.02) {
		float sum = 0.;
		float count = 0.;
		for (int i=0;i<27;i++) {
			ivec3 step_to = ivec3(i%3,i/3%3,i/9)-1;
			float near = cell(p+step_to);
			if (near>=.02) {
				// 옆 칸을 모서리 칸보다 크게 친다.
				float share = 1./float(1+abs(step_to.x)+abs(step_to.y)+abs(step_to.z));
				sum += near*share;
				count += share;
			}
		}
		if (count>0.) here = sum/count;
	}
	COLOR = vec4(vec3(here),1.);
}
