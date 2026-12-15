// 삼거리와 큰길의 주철 뚜껑. 도로 표면 좌표로 그려 경사와 이음새를 그대로 따른다.
float iron_band(float d, float width, float px) {
	return 1.-smoothstep(width-px*.5,width+px*.5,abs(d));
}

vec3 iron_cover(vec3 road, vec2 p, float px, float grain, float wear, inout float rough) {
	float r = length(p);
	float rim = r+.027*(grain-.19)+.34*(wear-.032);
	float joint = iron_band(rim-.431,.009,px);
	float collar = 1.-smoothstep(.416,.449,rim);
	vec3 repair = mix(road,vec3(.093,.085,.075)*(.44+grain*2.14+wear*4.),collar);
	repair *= 1.-joint*.43;
	float disc = 1.-smoothstep(.347-px*.5,.347+px*.5,r);
	float detail = 1.-smoothstep(.008,.026,px);
	float rust = smoothstep(.024,.052,wear+.053*(grain-.19));
	vec3 iron = mix(vec3(.038,.042,.044),vec3(.09,.055,.034),rust)*(.61+grain*1.9);
	// 엇갈려 겹치는 물결과 가운데 섬 그림. 홈의 한쪽에만 닳은 쇳빛을 남긴다.
	vec2 q = vec2(dot(p,vec2(.8,.6)),dot(p,vec2(-.6,.8)));
	float row = floor(q.y/.046);
	vec2 cell = (fract(q/vec2(.092,.046)+vec2(row*.5,0.))-.5)*vec2(.092,.046);
	float arc = length(vec2(cell.x,cell.y+.023));
	float waves = max(iron_band(arc-.043,.003,px),iron_band(arc-.029,.003,px));
	float border = iron_band(r-.292,.005,px)+iron_band(r-.103,.004,px);
	float ridge = waves*smoothstep(.104,.112,r)*(1.-smoothstep(.282,.29,r));
	float island = max(.048-abs(q.x+.02)*.85,.026-abs(q.x-.032)*.63);
	float mark = min(iron_band(q.y-island,.005,px),step(-.012,island));
	mark = max(mark,iron_band(q.y+.022,.004,px)+iron_band(q.y+.042,.004,px));
	mark *= 1.-smoothstep(.076,.082,r);
	float polish = max(max(ridge,mark),border);
	iron += vec3(.119,.117,.107)*polish*detail;
	iron *= 1.-.86*iron_band(r-.311,.006,px);
	iron += vec3(.066)*iron_band(r-.336,.004,px);
	float socket = length(vec2(max(abs(abs(q.x)-.243)-.016,0.),q.y));
	iron *= 1.-.93*iron_band(socket,.011,px);
	rough = mix(rough,.64-.24*polish*detail,disc);
	return mix(repair,iron,disc);
}
