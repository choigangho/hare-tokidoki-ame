shader_type spatial;
// 유리문 너머로만 보이는 가게 안. 방의 모형은 집 벽 뒤에 있으므로, 시선이 문을 지나는 화소만 남기고
// 깊이를 벽 바로 앞의 얇은 틈에 앞뒤 순서대로 눌러 담는다. 문틀과 유리는 그 앞에 그대로 그려진다.
// 빛은 tools/rooms 가 구운 그림 둘(문으로 드는 낮빛, 가게의 등)을 섞는다.
render_mode unshaded,fog_disabled,shadows_disabled,cull_disabled;
global uniform float wx_day;
uniform int kind = 0;              // 0 칠, 1 나무, 2 바닥 타일, 3 벽 타일, 4 그림, 5 형광등, 6 종이 등
uniform float gloss = 0.;
uniform vec3 door = vec3(2.74,2.52,.03);   // 문의 폭, 높이, 깊이를 눌러 담을 틈
uniform vec3 range = vec3(1.);
uniform float lamp = 2.1;
uniform float sky = .35;
uniform vec4 tubes[4];             // 천장 등의 가운데 x, 높이, z, 길이의 절반
uniform sampler2D art : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D grain : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D map_day : filter_linear,repeat_disable;
uniform sampler2D map_tube : filter_linear,repeat_disable;
varying vec3 spot;
varying vec3 facing;
varying vec3 tint;
varying vec3 eye;

void vertex() {
	spot = VERTEX;
	facing = NORMAL;
	tint = COLOR.rgb*COLOR.rgb;
	eye = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}

vec3 unpack(vec3 v,float top) {
	return (exp2(v*9.)-1.)/511.*top;
}

float seam(float x,float width) {
	float w = fwidth(x);
	return (1.-smoothstep(width,width+w*1.2,abs(fract(x+.5)-.5)))*clamp(width*3./max(w,1e-5),0.,1.);
}

void fragment() {
	float far = -VERTEX.z;
	float span = eye.z-spot.z;
	vec2 cross_at = mix(eye.xy,spot.xy,eye.z/span);
	vec2 px = max(fwidth(UV),vec2(1e-6));
	float shut = float(eye.z<=.05 || spot.z>-.001 || cross_at.x<0. || cross_at.y<0. || cross_at.x>door.x || cross_at.y>door.y);
	vec3 n = normalize(facing);
	vec3 ray = normalize(spot-eye);
	n = faceforward(n,ray,n);
	vec3 base = tint;
	float shine = gloss;
	if(kind==1) {
		float g = texture(grain,UV.yx*vec2(1.6,.55)).g;
		base *= mix(1.,.62+g*1.55,.62);
		shine *= .5+g;
	} else if(kind==2) {
		vec2 cell = spot.xz/.30;
		float line = max(seam(cell.x,.012),seam(cell.y,.012));
		base *= .975+.05*fract(sin(dot(floor(cell),vec2(12.9,78.2)))*43758.5);
		base *= 1.-.10*line;
		shine *= 1.-line;
	} else if(kind==3) {
		vec2 cell = UV/.10;
		float line = max(seam(cell.x,.02),seam(cell.y,.02));
		base *= 1.-.28*line;
		shine *= 1.-line;
	} else if(kind==4 || kind==6) {
		base *= texture(art,UV).rgb;
	}
	vec3 day = unpack(texture(map_day,UV2).rgb,range.x)*wx_day*sky;
	vec3 lit = unpack(texture(map_tube,UV2).rgb,range.y)*lamp+day;
	vec3 col = base*lit;
	// 매끈한 것에는 천장의 형광등이 길게 비친다.
	if(shine>0.) {
		vec3 back = reflect(ray,n);
		float glint = 0.;
		if(back.y>.02) {
			for(int i=0;i<4;i++) {
				vec2 q = abs(spot.xz+back.xz*((tubes[i].y-spot.y)/back.y)-tubes[i].xz)-vec2(.07,tubes[i].w);
				glint += 1.-smoothstep(-.02,.10,max(q.x,q.y));
			}
		}
		float edge = pow(1.-clamp(dot(-ray,n),0.,1.),5.);
		col += (glint*1.5+.35*lit)*shine*(.05+.60*edge);
	}
	if(kind==5) col = vec3(2.2,2.15,2.05);
	if(kind==6) col = base*(lit*.35+vec3(1.1,.9,.75));
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	// 벽 앞 틈에서의 자리: 문에 가까운 것일수록 앞에 온다.
	float deep = distance(mix(eye,spot,eye.z/span),spot);
	float reach = far*(eye.z-door.z/(1.+deep))/span;
	DEPTH = PROJECTION_MATRIX[3][2]/reach-PROJECTION_MATRIX[2][2];
	if(shut>.5) discard;
}
