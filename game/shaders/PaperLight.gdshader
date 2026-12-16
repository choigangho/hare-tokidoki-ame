shader_type spatial;
void fragment(){
	float v=UV.y;
	float t=abs(v-.5);
	vec3 red=vec3(.79,.077,.032);
	vec3 paper=vec3(.94,.76,.47);
	vec3 navy=vec3(.045,.095,.144);
	vec3 base=COLOR.r<.25 ? red : paper;
	if (COLOR.r>.75) {
		base=mix(navy,paper,1.-smoothstep(.20,.207,t));
		vec2 p=vec2((fract(UV.x*4.+.5)-.5)*.54,v-.5);
		float disk=length(p);
		if(disk<.119) base=red;
		if(abs(disk-.143)<.008) base=navy;
	} else if(abs(t-.302)<.024 || abs(t-.356)<.008) {
		base=COLOR.r<.25 ? paper : red;
	}
	// 竹살 간격이 한 픽셀보다 작으면 평균색으로 수렴한다.
	float y=v*floor(COLOR.g*45.);
	float ribs=pow(.5+.5*cos(y*6.283185),5.);
	float shadow=mix(ribs,.246,smoothstep(.16,.6,fwidth(y)));
	float fiber=fract(sin(dot(floor(UV*vec2(420.,295.)),vec2(12.9898,78.233)))*43758.5453);
	ALBEDO=base*(1.-shadow*.29)*(.97+.06*fiber);
	EMISSION=ALBEDO*.19;
	ROUGHNESS=.89;
}
