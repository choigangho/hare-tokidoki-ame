shader_type spatial;
render_mode cull_disabled;
uniform vec3 ink : source_color;
uniform int pattern;

float edge(float d,float w) {
	return 1.0-smoothstep(-w,w,d);
}

void fragment() {
	vec2 p = UV;
	float w = max(.001,length(fwidth(p))*.5);
	vec3 paper = vec3(.97,.83,.55);
	vec3 navy = vec3(.017,.045,.086);
	float border = max(abs(p.x)-.425,abs(p.y)+.609*abs(p.x)-.586);
	vec3 c = paper;
	if (pattern == 0) {
		c = mix(c,ink,edge(length(p-vec2(-.05,.105))-.236,w));
		for(int i=0;i<4;i++){
			float y = -.073-.109*float(i)+.053*sin(11.0*p.x+float(i));
			c = mix(c,navy,edge(p.y-y,w));
			c = mix(c,paper,edge(abs(p.y-y)-.012,w));
		}
	} else if (pattern == 1) {
		c = mix(c,ink,edge(length(p)-.36,w));
		vec2 q = mat2(vec2(.91,.415),vec2(-.415,.91))*p;
		q.x = abs(q.x);
		float wing = max(length(q-vec2(.31,-.32))-.48,.431-length(q-vec2(.425,-.435)));
		float tail = max(max(q.y+.06,-.361-q.y),abs(q.x+.415*q.y+.05)-(.078+.203*q.y));
		float bird = min(wing,min(tail,length(q*vec2(1.,.29))-.071));
		c = mix(c,paper,edge(bird-.014,w));
		c = mix(c,navy,edge(bird,w));
	} else {
		c = mix(c,vec3(.81,.066,.027),edge(length(p-vec2(.164,.268))-.106,w));
		float hill = .185-.894*abs(p.x+.08);
		c = mix(c,ink,edge(p.y-hill,w));
		c = mix(c,paper,edge(max(.043+.024*sin(p.x*52.)-p.y,p.y-hill),w));
		c = mix(c,navy,edge(p.y+.35-.215*abs(p.x),w));
	}
	c = mix(c,ink,edge(-border,w));
	ALBEDO = c * (1.-.12*edge(min(abs(abs(p.y)-.349),abs(p.x))-.005,w));
	ROUGHNESS = .91;
}
