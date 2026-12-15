shader_type spatial;

uniform sampler2D surface_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D contact_tex : filter_linear_mipmap, repeat_disable;
uniform vec4 contact_map;
uniform bool soil;
uniform sampler2D trail : hint_default_black, filter_linear, repeat_disable;
varying vec2 ground_pos;
varying vec2 map_uv;
varying float upward;
varying vec2 bank_uv;

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	ground_pos = p.xz;
	map_uv = (vec2(p.x,-p.z)-contact_map.xy)*contact_map.zw;
	vec3 n = mat3(MODEL_MATRIX)*NORMAL;
	upward = smoothstep(0.3,0.85,n.y);
	bank_uv = vec2(abs(n.x)>abs(n.z) ? p.z : p.x,p.y);
}

void fragment() {
	vec2 contact = texture(contact_tex,map_uv).rg;
	float occlusion = contact.r*upward;
	vec3 base = texture(surface_tex,UV).rgb*COLOR.rgb*1.35;
	if (soil) {
		// 급한 비탈은 위에서 투영한 흙 무늬가 늘어지므로 옆면의 높이를 쓴다.
		if (upward < .999) {
			vec3 bank = texture(surface_tex,bank_uv*.67).rgb*COLOR.rgb*1.27;
			base = mix(bank,base,upward);
		}
		vec3 rough = texture(surface_tex,ground_pos*0.59).rgb;
		float noise = dot(rough,vec3(0.33));
		float edge = smoothstep(0.34,0.96,contact.g+clamp(noise-0.23,-0.16,0.23)*1.8);
		vec3 dirt = vec3(0.34,0.237,0.139)*(rough+0.22);
		base = mix(base,dirt,edge*upward*0.88);
		// 실제 보행선에 맞춘 흙길. 양옆은 풀과 자갈이 들쭉날쭉하게 남는다.
		vec2 at = (vec2(ground_pos.x,-ground_pos.y)-vec2(210.,100.)+.0625)/vec2(100.,140.);
		float worn = texture(trail,at).r;
		// LN119에서 과수원 쪽으로 갈라지는 좁은 흙길.
		vec2 farm = ground_pos-vec2(142.65,-112.63);
		if (dot(farm,farm)<110.) {
			float along = dot(farm,vec2(.731,-.682));
			float across = dot(farm,vec2(.682,.731));
			float wander = .065*sin(2.2*along)+.041*sin(4.5*along);
			float margin = abs(across+wander)+.05*sin(8.5*along)+.24*(noise-.3);
			float band = smoothstep(-.12,.38,along)*(1.-smoothstep(9.15,9.91,along));
			worn = max(worn,band*.82*(1.-smoothstep(.06,.56,margin)));
		}
		vec3 grit = texture(surface_tex,ground_pos*1.73).rgb;
		float grain = dot(grit,vec3(.333));
		float blend = smoothstep(.06,.96,worn+(noise-.28)*1.05+(grain-.27)*.76);
		vec3 earth = vec3(.367,.283,.208)*(.21+rough*.77+grit*.48);
		base = mix(base,earth,blend*upward*min(1.,worn*6.));
	}
	// 목욕탕 동쪽 급경사의 미끄럼 방지 원형 홈. 멀리서는 윤곽을 흐린다.
	if (!soil && upward>.78 && ground_pos.x>199. && ground_pos.x<207.) {
		vec2 delta = ground_pos-vec2(204.53,-108.16);
		vec2 local = vec2(dot(delta,vec2(.938,-.347)),dot(delta,vec2(-.347,-.938)));
		float width = max(.0008,fwidth(local.x)+fwidth(local.y));
		if (local.y>0. && local.y<11.15 && abs(local.x)<1.27) {
			vec2 cell = local*vec2(1.,1.07)/.236;
			cell.x += .5*mod(floor(cell.y),2.);
			vec2 q = (fract(cell)-.5)*.236;
			float ring = 1.-smoothstep(.003,.008+width,abs(length(q)-.076));
			float visible = 1.-smoothstep(.024,.097,width);
			float joint = abs(fract(local.y/2.23+.5)-.5)*2.23;
			base = mix(base,vec3(.19,.184,.168),.45);
			base *= 1.-(.31+q.y*1.95)*ring*visible;
			base *= .63+.37*smoothstep(0.,.014+width,joint);
		}
	}
	ALBEDO = base*(1.0-occlusion*vec3(0.96,0.94,0.88));
	ROUGHNESS = 0.87;
}
