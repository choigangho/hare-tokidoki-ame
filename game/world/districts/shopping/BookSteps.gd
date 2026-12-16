extends "res://world/buildings/Structure.gd"
## 헌책방의 진열장 중심이 원점이다. 기존 기초 위에 넓은 윗참과 다섯 단을 덧댄다.
const LANDING := .79
const RUN := .20
const RISE := .184
const COUNT := 5
const TOE := LANDING+COUNT*RUN
const TOP := .014
const RAIL := "435e58"
const STONE := "918d80"
var stone: Texture2D
var left: float
var right: float
var bounds := Rect2()

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if stone and tint in [STONE,"686358","aaa495"]:
		mat.albedo_texture = stone
		mat.albedo_color *= Color(1.42,1.42,1.42)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE*1.23
	return mat

func build(w: float) -> void:
	left = -w*.5-.16
	right = w*.5+1.06
	var cx := (left+right)*.5
	var width := right-left
	for i in range(COUNT+1):
		var z := LANDING+RUN*i
		var y := TOP-RISE*i
		var d := LANDING+.035 if i==0 else RUN
		piece(Vector3(cx,(y-1.53)*.5,z-d*.5),Vector3(width,y+1.49,d),"686358")
		for j in range(7):
			var x := left+(j+.5)*width/7
			piece(Vector3(x,y-.056,z-d*.5),Vector3(width/7-.006,.112,d+.005),STONE)
			piece(Vector3(x,y-.059,z+.006),Vector3(width/7-.007,.1,.021),"aaa495")
			piece(Vector3(x,y+.001,z-.038),Vector3(width/7-.069,.003,.043),"706b60")
	for x: float in [left+.066,right-.066]:
		for i in [0,2,5]:
			var base := Vector3(x,TOP-i*RISE,LANDING+i*RUN-.079)
			piece(base+Vector3.UP*.418,Vector3(.038,.861,.038),RAIL)
			piece(base+Vector3.UP*.02,Vector3(.101,.04,.103),"566660")
		for h: float in [.43,.856]:
			var a := Vector3(x,TOP+h,LANDING-.079)
			var b := a+Vector3(0,-RISE*COUNT,RUN*COUNT)
			span(Vector3(x,a.y,.062),a,.042,.045,RAIL)
			span(a,b,.042,.045,RAIL)
			if h>.8:
				span(b,b+Vector3.BACK*.092,.043,.045,RAIL)
				piece(b+Vector3(0,-.068,.092),Vector3(.043,.175,.043),RAIL)
		piece(Vector3(x,.432,.135),Vector3(.04,.89,.04),RAIL)
	var center := to_global(Vector3(cx,0,TOE*.5))
	bounds = Rect2(Vector2(center.x,center.z)-Vector2.ONE*3.8,Vector2.ONE*7.6)
	finish_parts()

func floor_at(at: Vector2,ground: float) -> float:
	if not bounds.has_point(at):
		return ground
	var p := to_local(Vector3(at.x,global_position.y,at.y))
	if p.x<left or p.x>right or p.z<.29 or p.z>TOE+.27:
		return ground
	if p.z>TOE:
		# 기존 기초를 장애물로 처리하던 격자 한두 칸만 인접 포장 높이로 잇는다.
		return ground if is_finite(ground) else global_position.y-1.115+p.x*.008
	return global_position.y+TOP-RISE*maxi(0,ceili((p.z-LANDING)/RUN))

func blocked(at: Vector2) -> bool:
	if not bounds.has_point(at):
		return false
	var p := to_local(Vector3(at.x,global_position.y,at.y))
	if p.z<0. or p.z>TOE+.21:
		return false
	# 책장과 문 사이에서 옆걸음이 모서리에 걸리지 않도록 윗참 전체를 한 선으로 막는다.
	if p.x>=left and p.x<=right and p.z<.51:
		return true
	var dz := maxf(0,p.z-(TOE-.079))
	var dx := minf(absf(p.x-left-.066),absf(p.x-right+.066))
	return dx*dx+dz*dz<.246*.246
