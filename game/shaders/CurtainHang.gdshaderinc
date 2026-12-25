// 창 안의 모형(Curtain, CurtainLace)이 함께 쓰는 자리와 빛. 천과 방, 유리의 물방울이 같은 셈을 쓴다. PaneLife.gdshaderinc 다음에 넣는다.
// 창 뒤는 벽으로 막혀 있다. 모습은 벽 속의 제자리에 두고 깊이 값만 유리 바로 앞으로 옮겨, 비스듬히 보면 창틀에 가려지고 방과 어긋나 보인다.
uniform sampler2D skyline : filter_linear, repeat_disable;
uniform float rows = 0.;
uniform float lamp = 0.;
uniform float stirring = 1.;
// 천이 물러난 깊이 가운데 가장 깊은 곳(m)
const float DEEP = .16;
const float RAIL = .03;
// 1 이면 천 대신 방의 모형(Curtain), 2 이면 유리에 맺힌 물(CurtainLace)이다. 셰이더를 늘리지 않으려고 한데 둔다.
uniform float solid = 0.;
varying vec3 hang_at;
varying flat vec3 hang_eye;
varying flat vec4 hang_code;
varying flat vec3 hang_side;
varying flat vec3 hang_out;
varying vec3 hang_norm;

// 창의 가운데를 원점으로, 오른쪽·위·바깥을 축으로 삼는다.
#define HANG_VERTEX(gap) \
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz)); \
	hang_out = MODEL_MATRIX[2].xyz/size.z; \
	hang_side = normalize(cross(vec3(0.,1.,0.),hang_out)); \
	float flip = sign(dot(MODEL_MATRIX[0].xyz,hang_side)); \
	hang_code = INSTANCE_CUSTOM; \
	vec3 corner = vec3(-.5*flip*hang_code.y,.5*hang_code.z+RAIL,-gap); \
	if (solid>0.) corner = vec3(-COLOR.r*flip*size.x,-COLOR.g*size.y,0.); \
	hang_at = corner+VERTEX*size*vec3(flip,1.,1.); \
	hang_norm = normalize(NORMAL/size*vec3(flip,1.,1.)); \
	vec3 middle = MODEL_MATRIX[3].xyz-hang_side*corner.x-vec3(0.,corner.y,0.)-hang_out*corner.z; \
	vec3 from = CAMERA_POSITION_WORLD-middle; \
	hang_eye = vec3(dot(from,hang_side),from.y,dot(from,hang_out)); \
	vec3 world = middle+hang_side*hang_at.x+vec3(0.,hang_at.y,0.)+hang_out*hang_at.z; \
	POSITION = PROJECTION_MATRIX*(VIEW_MATRIX*vec4(world,1.)); \
	float thin = solid>1.5 ? .020 : solid>0. ? .001+.011/(1.-min(hang_at.z,0.)) : .014+.004*clamp((hang_at.z+DEEP)/DEEP,0.,1.); \
	float share = (hang_eye.z-thin)/max(hang_eye.z-hang_at.z,.001); \
	vec4 near = PROJECTION_MATRIX*(VIEW_MATRIX*vec4(mix(CAMERA_POSITION_WORLD,world,share),1.)); \
	POSITION.z = near.z/near.w*POSITION.w;

// 시선이 유리를 지나는 자리(m)
vec2 hang_glass() {
	return mix(hang_eye.xy,hang_at.xy,hang_eye.z/max(hang_eye.z-hang_at.z,.001));
}

float hang_seed() {
	return mod(floor(hang_code.x+.5),256.)/255.;
}

// 유리에 비친 하늘. Window.gdshader 와 같은 셈이다.
vec3 hang_sky(vec3 ray, float facing, float dist) {
	vec3 reflected = reflect(-ray,hang_out);
	float sky = smoothstep(-.24,.5,reflected.y);
	float row = hang_code.w<0. ? -1. : hang_code.w*8.+floor((hang_code.x+.5)/256.);
	if (row>=0. && row<rows) {
		float azimuth = .5+atan(dot(reflected,hang_side),facing)/PI;
		float height = texture(skyline,vec2(azimuth,(row+.5)/rows)).r;
		float angle = .5+asin(clamp(reflected.y,-1.,1.))/PI;
		float blur = mix(.038,.009,1.-smoothstep(8.,26.,dist));
		sky = smoothstep(height-blur,height+blur,angle);
	}
	return mix(vec3(.009,.015,.019),vec3(.091,.136,.18),sky)*(.53+pow(1.-facing,3.))*wx_day;
}

// 밤에 방의 불이나 텔레비전 불빛이 천을 지나 나온다.
vec3 hang_lamp(float seed, uint layers) {
	if (lamp<=0.) return vec3(0.);
	vec2 size_m = hang_code.yz;
	float pick = fract(seed*97.31);
	vec2 uv = hang_at.xy/size_m+.5;
	float share = (layers&131072u)==0u ? .12 : 1.;
	if (pick<.36) {
		vec2 bulb = (uv-vec2(.3+.4*fract(seed*31.73),.84))*size_m*vec2(.9,1.15);
		return lamp*share*pane_bulb(seed)*2.9*(.20+1.05*exp(-dot(bulb,bulb)*1.9));
	}
	if (stirring>0. && pick<.46 && size_m.x>.8 && size_m.y>.7) {
		vec2 from_set = (uv-vec2(fract(seed*59.17)<.5 ? .22 : .78,.12))*size_m;
		return lamp*share*stirring*pane_screen(PANE_NOW,seed)*1.5*(.10+.95*exp(-dot(from_set,from_set)*.9));
	}
	return vec3(0.);
}
