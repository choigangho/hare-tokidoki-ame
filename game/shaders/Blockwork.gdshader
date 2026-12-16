shader_type spatial;
#include "res://shaders/StonePlane.gdshaderinc"
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 wall;

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	wall = stone_plane(p,n);
}

void fragment() {
	vec3 rough = texture(grain,wall*.62).rgb;
	vec2 q = vec2(wall.x+wall.y,wall.y-wall.x)*1.93 + .11*rough.rg;
	vec2 cell = floor(q);
	vec2 f = fract(q)-.5;
	vec2 a = abs(f);
	float edge = .5-max(a.x,a.y);
	float blur = min(.25,.5*length(fwidth(q)));
	float tone = fract(52.982*fract(dot(cell,vec2(.06711,.00584))));
	float seam = smoothstep(.009-blur,.031+blur,edge);
	float lip = (1.-smoothstep(.025,.085+blur,edge))*sign(f.x+f.y);
	vec3 block = mix(vec3(.112,.109,.103),vec3(.19,.18,.16),tone);
	block *= (.64+rough*3.55)*(1.+.26*lip);
	vec3 color = mix(vec3(.045,.042,.036),block,seam);
	ALBEDO = mix(color,vec3(.136,.13,.118)*(.64+rough*3.55),smoothstep(.09,.25,blur));
	ROUGHNESS = .94;
}
