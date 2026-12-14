shader_type spatial;
// 골목에서 보이는 섬, 지붕, 선로를 세 장의 목판화로 나눈다.
uniform int plate;
void fragment(){
	vec2 p = vec2(UV.x,1.-UV.y);
	float i = float(plate);
	float paper = fract(sin(dot(floor(p*vec2(420.,583.)),vec2(17.23,45.51)))*4829.4);
	p.x += .0025*paper;
	vec3 cream = vec3(.86,.755,.55);
	vec3 dark = vec3(.026,.095,.119);
	vec3 red = vec3(.68,.119,.044);
	vec3 ink = plate==0 ? vec3(.178,.45,.52) : (plate==1 ? cream : vec3(.898,.447,.214));
	if(length((p-vec2(.25+.218*i,.762))*vec2(.73,1.))<.123) ink=plate==1 ? red : cream;
	if(p.y<.48+.094*sin(6.*p.x+i)+.051*cos(15.*p.x)+.011*sin(69.*p.x)) ink=vec3(.138,.293,.302);
	if(p.y<.37+.083*cos(7.*p.x+2.*i)+.022*sin(23.*p.x)) ink=dark;
	if(p.y<.273){
		ink = vec3(.093,.35,.405);
		if(fract(p.y*47.)<.128 && sin(p.x*68.+floor(p.y*47.)*4.)>.13) ink=cream;
	}
	if(plate==0){
		for(int j=0;j<4;j++){
			float y = p.y-.243*float(j);
			if(y>.19 && y<.29 && abs(p.x-.72)<.023) ink=dark;
			if(y>.194 && y<.209 && abs(p.x-.72)<.093) ink=dark;
			if(abs(y-.185-.7*pow(abs(p.x-.45),2.))<.004 && p.x<.72) ink=dark;
		}
	}else if(plate==1){
		float h = .198+.134*p.x;
		if(abs(p.y-h)<.071) ink=cream;
		if(abs(p.y-h)<.031 && fract(p.x*9.)>.14) ink=dark;
		if(abs(p.y-h+.048)<.012) ink=red;
		if(abs(p.y-h-.068)<.009 || abs(p.y-h+.09)<.02) ink=dark;
	}else{
		for(int j=0;j<3;j++){
			vec2 q = p-vec2(.14+.382*float(j),.16-.038*float(j));
			if(abs(q.x)<.163 && q.y<.16) ink=cream;
			if(abs(q.x)<.194 && abs(q.y-.208+.51*abs(q.x))<.028) ink=j==1 ? red : dark;
			if(abs(q.x)<.095 && q.y<.086 && fract(q.x*21.)<.82) ink=dark;
		}
	}
	ALBEDO = ink*(.886+.17*paper);
	ROUGHNESS = .91;
}
