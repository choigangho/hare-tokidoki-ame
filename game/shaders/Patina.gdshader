shader_type spatial;
// 재료의 결(PartCoat.gdshaderinc)
#define PART_KIND (surface_type==4 ? 0 : surface_type==2 ? 1 : surface_type==1 ? 3 : 2)
// 축대와 외벽, 난간은 같은 빗물 결을 쓰되 재료에 맞춰 탈색 정도를 다르게 한다.
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 paint : source_color;
uniform int surface_type; // 0 축대, 1 회벽, 2 목재, 3 연석, 4 철제 난간
uniform vec3 site_a;
uniform vec3 site_b;
uniform vec3 outlets_a;
uniform vec3 outlets_b;
varying vec2 plane;
varying vec2 local;
varying float up;
varying float foot;
varying float outlet_plane;
varying float front;

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 normal_world = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	up = abs(normal_world.y);
	vec3 site = p.x<334. ? site_a : site_b;
	float yaw = p.x<334. ? .046 : .064;
	vec2 axis = vec2(cos(yaw),-sin(yaw));
	vec2 rel = p.xz-site.xz;
	local = vec2(dot(rel,axis),p.y-site.y);
	front = dot(rel,vec2(-axis.y,axis.x));
	outlet_plane = p.x<334. ? 4.51 : 5.31;
	plane = up>.65 ? p.xz : vec2(abs(normal_world.x)>abs(normal_world.z) ? p.z : p.x,p.y);
	foot = VERTEX.y+.5;
}

void fragment() {
	vec2 uv = plane;
	vec3 grit = texture(grain,uv*.53).rgb;
	float grain1 = texture(noise_tex,uv*2.43).g-.31;
	float patch = texture(noise_tex,uv*.29).r-.31;
	float rain = texture(noise_tex,uv*vec2(1.79,.157)).g-.31;
	float streak = smoothstep(-.012,.109,-rain-.45*patch+.19*grain1);
	vec3 tone = paint;
	float rough = .86;
	if (surface_type==4) {
		// 손잡이 윗면은 밝아지고 세로 지주 아래는 칠이 벗겨진다.
		float base = 1.-smoothstep(.06,.34,foot);
		float chips = smoothstep(.091,.147,-grain1+.49*patch+.041*base);
		float fade = smoothstep(.014,.104,patch+.52*grain1);
		tone = mix(tone,vec3(.44,.47,.40),fade*.16);
		tone *= .91+.21*up+.56*patch+.62*grain1-.15*base;
		tone = mix(tone,vec3(.154,.078,.039),chips*(.28+.45*base));
		rough = .63+.24*chips;
	} else if (surface_type==2) {
		tone *= (.41+2.21*grit)*(.95+patch+grain1-.21*streak);
		tone = mix(tone,vec3(.205,.166,.126),.22*smoothstep(.01,.14,patch+grain1));
	} else {
		bool block = surface_type==0;
		float height = local.y+.43;
		float under_cap = surface_type==3 ? 0. : (1.-smoothstep(.0,.19,abs(height)))*(1.-up);
		float moisture = 0.;
		if (block) {
			vec3 ports = outlet_plane<5. ? outlets_a : outlets_b;
			vec2 center = vec2(local.x,local.y-ports.z);
			float width = .026+.053*clamp(-center.y,0.,1.);
			float run = min(abs(center.x-ports.x),abs(center.x-ports.y));
			float plume = 1.-smoothstep(.014,width+.086,run+.22*grain1+.15*patch);
			moisture = plume*smoothstep(-1.32,-.13,center.y)*(1.-smoothstep(-.015,.051,center.y));
			moisture *= 1.-smoothstep(.07,.12,abs(front-outlet_plane));
		}
		if (surface_type==1) {
			float splash = 1.-smoothstep(.1,.69,local.y+patch+.36*grain1);
			tone *= (.52+.83*grit)*(1.+.56*patch+.57*grain1-.15*streak-.32*splash);
		} else {
			float base = 1.-smoothstep(.01,.39,foot);
			float seep = 0.;
			if (block) {
				float line = abs(fract(local.x/.76+.5)-.5)*.76;
				seep = (1.-smoothstep(.008,.063,line+.23*rain))*smoothstep(-1.2,-.41,local.y+.35*patch);
			}
			float grime = clamp(.39*seep+.54*streak+.42*moisture+.64*under_cap+.27*base,0.,.83);
			tone *= (.5+1.83*grit)*clamp(1.+1.57*patch+1.36*grain1,.53,1.45);
			tone *= mix(vec3(1.),vec3(.38,.32,.26),grime);
			tone *= 1.-.27*moisture;
			rough = .94-.15*moisture;
		}
	}
	ALBEDO = tone;
	ROUGHNESS = rough;
}
