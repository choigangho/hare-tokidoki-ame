shader_type spatial;
render_mode unshaded, cull_disabled;
uniform int kind;
uniform vec4 ink : source_color;
uniform sampler2D print_tex : source_color,filter_nearest;
uniform float now;
varying vec3 pos;
varying vec3 n;

float hash(vec2 p) {return fract(sin(dot(p,vec2(47.1,89.7)))*15413.24);}
float glow(vec2 p,float t){
	float u=sin(p.x*4.+sin(p.y*5.+t*.67)*1.7+t*.6);
	float v=sin(p.y*6.+sin(p.x*3.-t*.6)*2.-t*.77);
	return pow(1.-abs(.49*(u+v)),8.)*.68+.32*max(0.,u*v);
}
void vertex(){
	if(kind==5){
		float bend=pow(1.-UV.x,2.)*sin(now*8.+UV.x*5.+MODEL_MATRIX[3].x*27.);
		VERTEX.y+=.025*bend;
		VERTEX.z+=.035*bend;
	}
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-vec3(29.75,0.,-3.4);
	n=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 p=floor(pos*112.)/112.;
	vec2 q=abs(n.y)>.5?p.xz:(abs(n.x)>.5?p.zy:p.xy);
	float noise=hash(floor(q*112.));
	float pool=glow(p.xz+vec2(.2,p.y*.8),now);
	vec3 color=ink.rgb;
	float edge=clamp(.5+abs(n.y)*.46+n.x*.06+n.z*.23,.25,1.);
	float light=.3+.65*exp(-abs(p.x+1.2))+.25*exp(-abs(p.z+4.));
	if(kind==1 || kind==2){
		vec2 tile=fract(q*(kind==2?8.:5.));
		color*=.76+.36*hash(floor(q*(kind==2?8.:5.)));
		if(min(tile.x,tile.y)<.052)color*=.38;
	}
	if(kind==3){
		color*=.67+.5*hash(floor(q*vec2(6.,110.)));
	}
	if(kind==4 || kind==5){
		vec4 cut=texture(print_tex,UV);
		if(cut.a<.5)discard;
		color=cut.rgb*(kind==5?1.04:.74);
	}else if(kind==6){
		color*=.2+1.25*UV.y*UV.y;
		color+=vec3(.035,.27,.24)*glow(q,now)*(.15+UV.y);
	}else if(kind==11){
		float grain=hash(floor(q*63.));
		color=mix(vec3(.04,.075,.064),vec3(.32,.29,.18),grain*grain);
		color*=.52+noise*.4+glow(q*1.7,now)*.82;
		color+=vec3(.004,.066,.069);
	}else if(kind==7){
		color*=.72+noise*.35;
	}else{
		color*=edge*light*(.84+noise*.28);
		if(kind==1){
			color+=vec3(.018,.083,.089)*pool*exp(-abs(p.x+1.18)*1.4);
			color+=vec3(.16,.066,.028)*max(0.,1.+p.z*.53)*step(.24,fract((p.x+p.z*.55)*1.2));
		}
		if(kind==2 || kind==8){
			color+=vec3(.023,.21,.216)*glow(q*1.25,now)*(.18+.82*max(0.,sin(-p.z*.75)))*(.3+.7*abs(sin(p.x*1.6)));
		}
		color+=vec3(.14,.057,.018)*exp(-length((p-vec3(1.52,1.3,-4.))*vec3(2.,2.,1.)));
	}
	ALBEDO=color;
}
