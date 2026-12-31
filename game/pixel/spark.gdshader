shader_type spatial;
// 숯불에서 튀어 오르는 불티. 점 하나 크기로 구불거리며 오르다 식는다(Reel.gd).
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
varying float heat;
void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float t = floor(TIME * 30.) / 30.;
	float age = fract(t * (.32 + r.w * .35) + r.y);
	vec3 p = vec3((r.x - .5) * .95, age * (.45 + r.z * .75), (r.z - .5) * .30);
	p.x += sin(age * 9. + r.x * 30.) * .05 * age * 2. + age * .10;
	p.z += cos(age * 7. + r.y * 20.) * .05 - age * age * .35;
	heat = pow(1. - age, .7) * step(.05, age) * step(.35, fract(r.w * 17. + age * 3.) + .3);
	vec3 w = (MODEL_MATRIX * vec4(p, 1.)).xyz;
	vec3 to = normalize(CAMERA_POSITION_WORLD - w), side = normalize(cross(vec3(0., 1., 0.), to)), up = cross(to, side);
	float s = mix(.007, .014, r.z);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w + side * VERTEX.x * s + up * VERTEX.y * s * (1. + r.x), 1.)).xyz;
}
void fragment() { ALBEDO = mix(vec3(1., .16, .03), vec3(1., .42, .08), heat * heat) * heat * 2.2; }
