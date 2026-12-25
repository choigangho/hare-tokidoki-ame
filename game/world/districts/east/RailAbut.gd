extends "res://world/districts/east/ShopKit.gd"
## 육교 북쪽 끝을 받치는 콘크리트와 그 옆 아치 뚫린 블록 담(N230 H315). 담 뒷면은 광장(N198 H090)에서도 보인다.
## 자리는 N230 방위를 선로 쪽 벽면과 주차장 담의 면에 되비추어 얻었고, 두께와 아치 안쪽은 추정이다.
const LINE_AT := Vector3(248.9,0,-109.78)
const LINE_ON := Vector3(.9,0,-.436)
const LINE_OUT := Vector3(.436,0,.9)
const LEFT := -2.9
const RIGHT := 8.5
const LOW := 3.75
# 담: 서쪽 끝과 동쪽 끝. 동쪽은 AvenueShops.gd의 흰 담이 이어받는다.
const WEST := Vector3(252.9,0,-114.35)
const EAST := Vector3(264.5,0,-120.1)
const THICK := .20
const ROW := .20
const LONG := .40
const FOOT := 7.5
const CREAM := ["c9c2ae","c4bca7","cec8b6","bfb7a2","c7c0ab"]

var marks: HareMarks

func build_abut(village: Node3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	marks = HareMarks.new(230)
	marks.name = "AbutMarks"
	add_child(marks)
	slab_face()
	block_wall()
	marks.finish()

func top_at(s: float) -> float:
	return lerpf(8.05,8.74,smoothstep(LEFT,-.6,s))

# 위에서 선로 쪽으로 비스듬히 내려오는 한 장의 콘크리트. 양옆은 비탈 속으로 꺾여 들어간다.
func slab_face() -> void:
	const ROWS := 12
	const COLS := 34
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(s: float,t: float,back: float) -> Vector3:
		var high := top_at(s)
		var y := lerpf(LOW,high,t)
		var d := 1.20+(1.-t)*1.28-back
		# 거푸집이 조금씩 어긋나 생긴 완만한 굴곡
		d += .012*sin(s*1.9+t*4.)+.007*sin(s*5.3-t*9.)
		var p := LINE_AT+LINE_ON*s+LINE_OUT*d
		return Vector3(p.x,y,p.z)
	for part in 3:
		st.set_smooth_group(part)
		var across := COLS if part==0 else 6
		for i in across:
			for j in ROWS:
				# 오른쪽 옆면은 뒤로 갈수록 멀어지므로 앞면과 같은 차례, 왼쪽 옆면은 뒤에서 앞으로 온다.
				for k: Vector2i in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)]:
					var a := float(i+k.x)/across
					var t := float(j+k.y)/ROWS
					# 밑으로 갈수록 왼쪽으로 벌어진다.
					var s: float = [lerpf(LEFT-.55*(1.-t),RIGHT,a),RIGHT,LEFT-.55*(1.-t)][part]
					var back: float = [0.,a*2.6,(1.-a)*2.2][part]
					var p: Vector3 = put.call(s,t,back)
					st.set_color(Color(1.,1.-t,0.))
					st.set_uv(Vector2(s+back,p.y-LOW))
					st.add_vertex(p)
	st.index()
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/RailWall.gdshader")
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("smooth_tone",Vector3(.110,.104,.088))
	mat.set_shader_parameter("streaks",.95)
	mat.set_shader_parameter("moss_amount",.55)
	mat.set_shader_parameter("soot",.90)
	mat.set_shader_parameter("soot_from",-1.6)
	var node := MeshInstance3D.new()
	node.name = "AbutFace"
	node.mesh = st.commit()
	node.material_override = mat
	add_child(node)
	# 윗면. 상판 밑으로 들어가 안쪽 기초를 덮는다.
	wall = Transform3D(Basis(LINE_ON,Vector3.UP,LINE_OUT),LINE_AT)
	begin(231)
	for i in 10:
		var s0 := lerpf(LEFT,RIGHT,i/10.)
		var s1 := lerpf(LEFT,RIGHT,(i+1)/10.)
		quad("old",[Vector3(s0,top_at(s0),1.21),Vector3(s1,top_at(s1),1.21),Vector3(s1,top_at(s1),-1.2),Vector3(s0,top_at(s0),-1.2)],
			[Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP],[Vector2(s0,0),Vector2(s1,0),Vector2(s1,2.4),Vector2(s0,2.4)],Color("55513f"))
	done("AbutTop_")
	# 상판 이음매에서 새어 흐른 물과 터진 금
	var lean := (LINE_OUT+Vector3.UP*.26).normalized()
	for i in 15:
		var s := lerpf(-2.6,6.5,(i+.5)/15.)+.22*sin(i*5.1)
		var y := top_at(s)-.35
		marks.put("drip",face_at(s,y,.02),lean,Vector2(.6+.5*absf(sin(i*2.3)),2.3+1.3*absf(cos(i*1.7))),.85)
	for item: Array in [[-1.4,6.6,1.5],[3.1,6.2,1.9],[5.2,7.1,1.1]]:
		marks.put("crack",face_at(item[0],item[1],.02),lean,Vector2(.7,item[2]),.7)
	for i in 9:
		marks.put("lichen",face_at(lerpf(-3.,6.6,(i+.5)/9.),lerpf(4.5,6.6,absf(sin(i*3.7))),.02),lean,Vector2(.9,.7),.55)
	marks.put("patch",face_at(1.9,6.4,.02),lean,Vector2(.35,2.6),.6)

func face_at(s: float,y: float,lift: float) -> Vector3:
	var t := (y-LOW)/(top_at(s)-LOW)
	var p := LINE_AT+LINE_ON*s+LINE_OUT*(1.20+(1.-t)*1.28+lift+.02)
	return Vector3(p.x,y,p.z)

func wall_top(x: float,long: float) -> float:
	var y := lerpf(10.66,10.36,x/long)
	# 다리 쪽 끝은 둥글게 내려간다(N198 H090).
	if x<1.7:
		y = lerpf(9.55,y,sqrt(maxf(0.,1.-pow((1.7-x)/1.7,2.))))
	return y

func arch(x: float) -> float:
	return 9.22-1.35*pow((x-7.7)/4.1,2.)

func block_wall() -> void:
	var on := (EAST-WEST).normalized()
	var long := WEST.distance_to(EAST)
	wall = Transform3D(Basis(on,Vector3.UP,on.cross(Vector3.UP)),WEST)
	begin(232)
	# 줄눈이 되는 속판. 블록은 앞뒤로 6 mm씩 나온다.
	var n := 52
	for i in n:
		var a := long*i/n
		var c := long*(i+1)/n
		var m := (a+c)*.5
		var low := arch(m) if absf(m-7.7)<4.1 and arch(m)>FOOT else FOOT
		var high := wall_top(m,long)-.03
		solid("old",m,(low+high)*.5,-THICK*.5,c-a+.002,high-low,THICK,"8f8877",.001)
	var rows := ceili((10.7-FOOT)/ROW)
	for j in rows:
		var y0 := FOOT+j*ROW
		var x := -(LONG*.5 if j%2 else 0.)
		while x<long:
			var tint: String = CREAM[dice.randi()%CREAM.size()]
			var tone := Color(tint).darkened(dice.randf()*.10)
			var from := maxf(x,0.)+.005
			var to := minf(x+LONG,long)-.005
			var parts := 1
			var near := absf((from+to)*.5-7.7)<4.4 and y0<9.2 or (from<1.7 and y0+ROW>9.5) or y0+ROW>10.2
			if near:
				parts = 4
			for k in parts:
				var a := lerpf(from,to,float(k)/parts)
				var c := lerpf(from,to,float(k+1)/parts)
				var m := (a+c)*.5
				var low := y0+.005
				var high := minf(y0+ROW-.005,wall_top(m,long)-.02)
				if absf(m-7.7)<4.1:
					low = maxf(low,arch(m)+.015)
				if c-a>.02 and high-low>.015:
					solid("mortar",m,(low+high)*.5,-THICK*.5,c-a+(.0005 if parts>1 else 0.),high-low,THICK+.012,tone.to_html(false),.003 if parts==1 else .0008)
			x += LONG
	# 갓돌
	for i in n:
		var a := long*i/n
		var c := long*(i+1)/n
		var ya := wall_top(a,long)
		var yc := wall_top(c,long)
		var way := Vector3(c-a,yc-ya,0)
		var turn := Basis(way.normalized(),Vector3(-way.y,way.x,0).normalized(),Vector3.BACK)
		solid("old",(a+c)*.5,(ya+yc)*.5,-THICK*.5,way.length()+.004,.055,THICK+.05,"8d8778",.006,turn)
	# 아치 밑 도리와 안쪽의 어두운 빈 곳, 받침 기둥
	for i in 24:
		var a := lerpf(3.6,11.8,i/24.)
		var c := lerpf(3.6,11.8,(i+1)/24.)
		if arch((a+c)*.5)>FOOT:
			quad("old",[Vector3(a,arch(a),-1.5),Vector3(c,arch(c),-1.5),Vector3(c,arch(c),0.),Vector3(a,arch(a),0.)],
				[Vector3.DOWN,Vector3.DOWN,Vector3.DOWN,Vector3.DOWN],[Vector2(a,0),Vector2(c,0),Vector2(c,1.5),Vector2(a,1.5)],Color("5a554a"))
	solid("plain",7.7,8.2,-1.62,9.2,2.6,.2,"1d1b18",.002)
	for x: float in [6.6,8.0,9.6]:
		pipe([Vector3(x,7.4,-.55),Vector3(x,9.05,-.55)],.045,"8f8c82","steel",10)
	# 담과 주차장 턱 사이를 덮는 판
	solid("old",long*.5+.3,9.50,-1.15,long-.6,.16,1.9,"7b7669",.004)
	done("AbutWall_")
	# 위에서 흘러내린 때
	var out := wall.basis.z
	for i in 16:
		var x := long*(i+.5)/16.+.2*sin(i*4.)
		marks.put("drip",wall*Vector3(x,wall_top(x,long)-.35,.02),out,Vector2(.5,.8+.5*absf(sin(i*2.1))),.42)
	for i in 8:
		var x := 1.8+i*1.35
		marks.put("drip",wall*Vector3(x,wall_top(x,long)-.25,-THICK-.02),-out,Vector2(.45,.6),.35)
