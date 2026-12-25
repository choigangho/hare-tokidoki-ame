// Finish.gdshaderinc 와 짝. finish_shine 을 fragment 에서 먼저 정해야 하므로 셰이더의 맨 끝에 붙인다.
// 엔진의 기본 빛 계산과 같되 한 점의 밝기에 끝을 둔다. 볕이 정면으로 드는 기와와 함석에서
// 색 값이 화면 버퍼의 한계(2)를 넘으면 붉은 쪽부터 사라져 새파랗게 나온다.
const float FINISH_PEAK = 1.7;
void light() {
	vec3 fl_h = normalize(VIEW+LIGHT+NORMAL*1e-5);
	float fl_nl = clamp(dot(NORMAL,LIGHT),0.,1.);
	float fl_nv = clamp(dot(NORMAL,VIEW),1e-4,1.);
	float fl_lh = clamp(dot(LIGHT,fl_h),0.,1.);
	vec3 fl_power = LIGHT_COLOR*ATTENUATION*fl_nl;
	// 그림자도 반짝임도 없는 큰 빛은 땅에서 되비친 빛이다. 하늘빛처럼 지붕 밑까지 들지 않는다.
	if (LIGHT_IS_DIRECTIONAL && SPECULAR_AMOUNT<=0.) {
#ifdef BOUNCED
		fl_power *= finish_day*(1.-finish_gi.a);
		DIFFUSE_LIGHT += finish_gi.rgb*finish_gi.a;
#else
		fl_power *= finish_day;
#endif
	}
#ifdef BOUNCED
	else if (LIGHT_IS_DIRECTIONAL) fl_power *= finish_sun;
#endif
	float fl_edge = 2.*fl_lh*fl_lh*ROUGHNESS-.5;
	float fl_grown = (1.+fl_edge*pow(1.-fl_nv,5.))*(1.+fl_edge*pow(1.-fl_nl,5.));
	vec3 fl_lit = DIFFUSE_LIGHT+fl_power*fl_grown/PI;
	vec3 fl_body = fl_lit*ALBEDO;
	fl_lit *= min(1.,FINISH_PEAK/max(max(fl_body.r,max(fl_body.g,fl_body.b)),1e-3));
	DIFFUSE_LIGHT = fl_lit;
	if (SPECULAR_AMOUNT>0. && fl_nl>0.) {
		float fl_a = max(ROUGHNESS*ROUGHNESS,.002);
		float fl_nh = clamp(dot(NORMAL,fl_h),0.,1.);
		float fl_k = fl_nh*fl_nh*(fl_a*fl_a-1.)+1.;
		float fl_gloss = fl_a*fl_a/(PI*fl_k*fl_k)*.5/mix(2.*fl_nl*fl_nv,fl_nl+fl_nv,fl_a);
		vec3 fl_f0 = mix(vec3(.16*finish_shine*finish_shine),ALBEDO,METALLIC);
		float fl_f90 = clamp(dot(fl_f0,vec3(16.5)),METALLIC,1.);
		vec3 fl_glint = SPECULAR_LIGHT+(fl_f0+(fl_f90-fl_f0)*pow(1.-fl_lh,5.))*fl_power*fl_gloss*SPECULAR_AMOUNT;
		fl_body = fl_lit*ALBEDO;
		float fl_room = max(.1,FINISH_PEAK-max(fl_body.r,max(fl_body.g,fl_body.b)));
		SPECULAR_LIGHT = fl_glint*min(1.,fl_room/max(max(fl_glint.r,max(fl_glint.g,fl_glint.b)),1e-3));
	}
}
