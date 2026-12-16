shader_type spatial;
// 셔터 골과 칠이 벗겨진 자국 위로 남은 저녁 무렵의 비탈과 고양이.
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 p=vec2(UV.x*1.943,1.-UV.y);
	vec3 paper=vec3(.806,.666,.415);
	vec3 dark=vec3(.026,.072,.094);
	vec3 orange=vec3(.728,.205,.088);
	vec3 jade=vec3(.067,.246,.265);
	vec3 c=mix(vec3(.523,.654,.572),paper,smoothstep(.22,.89,1.-p.y));
	vec2 sun=p-vec2(1.334,.654);
	if(length(sun)<.213)c=orange;
	if(p.y<.447+.054*sin(7.*p.x)+.017*sin(23.*p.x))c=vec3(.247,.418,.393);
	if(p.y<.371){
		c=jade;
		float u=floor(p.y*94.);
		if(abs(sun.x+.12*(hash(vec2(u))-.5))<.027+.15*(.371-p.y) && fract(p.y*94.)<.46)c=paper;
	}
	// 산 아래의 겹지붕과 작은 창들.
	for(int i=0;i<3;i++){
		float j=float(i);
		float x=p.x+.098*j;
		float n=floor(x/.236);
		float local=fract(x/.236)-.5;
		float y=p.y-(.756-.364*x-.138*j+.091*hash(vec2(n,j)));
		float roof=.106-.172*abs(local);
		if(y<roof && x<1.18){
			c=mix(paper,vec3(.439,.531,.423),hash(vec2(j,n)));
			if(y>roof-.038 || abs(local)>.448)c=(i==0)?jade:dark;
			if(y<-.019 && y>-.084 && abs(abs(local)-.161)<.09)c=jade;
		}
	}
	if(p.y<.124+.047*sin(p.x*4.)) c=dark;
	// 돌담 위에서 등을 보이고 앉은 고양이.
	vec2 q=p-vec2(1.577,.195);
	float tail=length(vec2(q.x+.296,q.y-.044-.054*sin(9.*q.x)));
	float ears=abs(abs(q.x+.029)-.085+.12*(q.y-.32));
	if(length((q-vec2(.005,.092))*vec2(1.,.665))<.126 ||
		length((q-vec2(-.029,.291))*vec2(1.,1.13))<.108 ||
		(q.y>.322 && q.y<.429 && ears<.431-q.y && abs(q.x+.029)<.104) ||
		(q.x<0. && q.x>-.296 && abs(q.y-.044-.054*sin(q.x*9.))<.026) || tail<.026)c=dark;
	if(abs(q.x+.016)<.077 && abs(q.y-.208-.093*q.x)<.012)c=orange;
	float y=fract(UV.y*32.);
	float grit=hash(floor(p*493.));
	float wear=smoothstep(.916,1.,grit+.096*hash(floor(p*47.)));
	c=mix(c,vec3(.453,.394,.313),wear*.47);
	ALBEDO=c*(.78+.11*grit+.13*sin(y*TAU)-.25*smoothstep(.915,1.,y));
	ROUGHNESS=.83;
}
