shader_type canvas_item;
render_mode unshaded, blend_add;
// 마을을 1m 칸으로 나누고, 칸마다 한 방향의 하늘이 보이면 조금씩 더한다. 높이별 그림을 바둑판처럼 이어 붙인다.
uniform sampler2D depth : filter_nearest, repeat_disable;
uniform vec3 corner;
uniform vec3 middle;
uniform vec3 toward;
uniform vec3 right;
uniform vec3 up;
uniform float span;
uniform float share;
const float WIDE = 512.;
const float TILES = 8.;

void fragment() {
	vec2 cell = floor(UV*WIDE*TILES);
	vec2 tile = floor(cell/WIDE);
	vec3 p = corner+vec3(cell.x-tile.x*WIDE,tile.y*TILES+tile.x,cell.y-tile.y*WIDE)+.5-middle;
	float along = dot(p,toward)+1024.;
	vec2 at = .5+vec2(dot(p,right),-dot(p,up))/span;
	float open = 0.;
	for (int i=0;i<4;i++) {
		vec2 far = textureLod(depth,at+vec2(i%2==0 ? -.35 : .35,i<2 ? -.35 : .35)/span,0.).rg;
		open += step(far.r+far.g,along+.45);
	}
	COLOR = vec4(vec3(share*open*.25),1.);
}
