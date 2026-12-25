extends "res://world/districts/station/CornerBank.gd"
## 은행 골목 맞은편의 생선가게(浜凪)와 뒤의 비늘판 3층집(N382·N384·N377).
## 겨자빛 앞벽이 분홍 처마 위로 올라오고, 처마 밑은 유리문에 종이가 잔뜩 붙은 가게다. 뒤쪽 깊이는 추정이다.
const LEFT_FRONT := Vector2(168.20,1.38)
const RIGHT_FRONT := Vector2(163.38,6.62)
const TOWER_NEAR := Vector2(165.20,9.80)
const TOWER_FAR := Vector2(171.50,6.90)
const FLOOR := 2.93
const MUSTARD := "band_998b72"
const SIDING := "siding_c6cccb"
const BRASS := "a98d5c"
const DARK := "2b2520"

func part_material(tint: String) -> Material:
	if tint.begins_with("band_"):
		var mat := super.part_material("chalk_"+tint.get_slice("_",1)) as ShaderMaterial
		mat.set_shader_parameter("block",Vector2(5.4,.30))
		mat.set_shader_parameter("soot",Color("5b5040"))
		mat.set_shader_parameter("grime",.62)
		return mat
	var skin := HareRowSkin.of(tint) if tint.begins_with("siding_") else null
	return skin if skin else super.part_material(tint)

func build(concrete: Texture2D) -> void:
	grain = concrete
	load_type()
	front_wall()
	stand(LEFT_FRONT,RIGHT_FRONT)
	cover()
	shop()
	papers()
	garland()
	goods()
	tower()
	finish_parts()
	finish_tubes(pipes,14)

func front_wall() -> void:
	const TOP := 9.35
	stand(LEFT_FRONT,RIGHT_FRONT)
	var l := LEFT_FRONT.distance_to(RIGHT_FRONT)
	block(.0,l,5.75,TOP,-.22,.0,MUSTARD)
	block(-.05,l+.05,TOP,TOP+.09,-.28,.07,"57452f")
	block(-.02,.10,5.75,TOP,-.05,.06,"8b754c")
	# 벽 밑으로 빗물이 스며 어두워진 띠와 처마 이음 물받이
	block(.0,l,6.95,7.10,.0,.03,"6e5a3a")
	for x: float in [1.7,4.9]:
		block(x-.03,x+.03,5.8,TOP,.0,.025,"8b754c")
	stand(RIGHT_FRONT,TOWER_NEAR)
	var side := RIGHT_FRONT.distance_to(TOWER_NEAR)
	block(.0,side,FLOOR-.2,TOP,-.22,.0,MUSTARD)
	block(-.05,side,TOP,TOP+.09,-.28,.07,"57452f")
	block(.0,side,FLOOR-.2,FLOOR+.75,.0,.05,"8d877a")
	# 골목 쪽으로 늘어뜨린 주황 줄무늬 천
	for i in 13:
		block(.18+.17*i,.35+.17*i,5.10+.03*sin(i*1.7),6.25,.10,.125,"d9772f" if i%2 else "efe0c2")
	span(home*Vector3(.12,6.27,.11),home*Vector3(2.46,6.27,.11),.035,.035,IRON)
	window(Rect2(1.1,4.0,1.3,.8),.05,2,[])
	tube(pipes,home*Vector3(3.2,5.9,.10),.045,6.4,"a99f8c")
	stand(TOWER_FAR,LEFT_FRONT)
	block(.0,TOWER_FAR.distance_to(LEFT_FRONT),FLOOR-.2,TOP,-.22,.0,MUSTARD)
	var lid := SurfaceTool.new()
	lid.begin(Mesh.PRIMITIVE_TRIANGLES)
	lid.set_normal(Vector3.UP)
	for p: Vector2 in [LEFT_FRONT,TOWER_FAR,TOWER_NEAR,LEFT_FRONT,TOWER_NEAR,RIGHT_FRONT]:
		lid.add_vertex(Vector3(p.x,TOP-.12,p.y))
	var node := MeshInstance3D.new()
	node.mesh = lid.commit()
	var tar := StandardMaterial3D.new()
	tar.albedo_color = Color("6a675f")
	tar.roughness = .95
	tar.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = tar
	add_child(node)

## 상점가에서 이어지는 분홍 처마
func cover() -> void:
	const OUT := 2.58
	block(-1.35,7.42,6.10,6.22,-.05,OUT,"rib_5a4a42")
	block(-1.40,7.45,6.42,7.32,OUT-.02,OUT+.12,"rib_d9cdd1")
	for y: float in [6.40,7.36]:
		block(-1.42,7.48,y-.035,y+.035,OUT-.05,OUT+.16,"b7aa9f")
	block(7.33,7.47,6.42,7.32,-.65,OUT+.10,"rib_d9cdd1")
	block(-1.40,7.44,6.22,6.42,OUT-.20,OUT+.04,"5a5049")
	for i in 5:
		var x := -.9+2.05*i
		block(x-.05,x+.05,5.96,6.10,.0,OUT,"5a5049")
	# 과자점 줄의 처마(ShoreRow)와 이어 샛길 위도 덮는다.
	var near := home*Vector3(-1.38,6.90,OUT+.05)
	var far := Vector3(168.75,7.0,-2.91)
	# 골이 세로로 서도록 x 가 처마를 따라가게 놓는다.
	var along := (far-near).normalized()
	piece((near+far)*.5,Vector3(near.distance_to(far),.97,.13),"rib_d9cdd1",Basis(along,Vector3.UP,along.cross(Vector3.UP)).orthonormalized())
	for y: float in [-.47,.47]:
		span(near+Vector3.UP*y,far+Vector3.UP*y,.20,.07,"b7aa9f")
	# 앞판 뒤에 바로 붙는 지붕판. 양쪽 처마와 겹쳐 사이로 하늘이 비치지 않는다.
	var turn := Basis(along,Vector3.UP,along.cross(Vector3.UP)).orthonormalized()
	piece((near+far)*.5+Vector3(0,-.42,0)+turn.z*1.42,Vector3(near.distance_to(far)+.5,.07,2.9),"rib_5a4a42",turn)
	tailor_side()
	for x: float in [.6,3.6,6.0]:
		block(x-.62,x+.62,6.00,6.07,1.35,1.52,"f0ece0")

## 양재점의 샛길 쪽 옆벽(N384 H090·H135). 거친 돌벽을 매끈한 흰 회벽과 짙은 밑동으로 덮는다.
func tailor_side() -> void:
	const PLASTER := "smooth_cbc8be"
	const LOW_WALL := "smooth_3f4448"
	for run: Array in [[Vector2(170.43,-1.39),Vector2(171.19,.57)],[Vector2(171.19,.57),Vector2(179.30,-2.34)]]:
		stand(run[0],run[1])
		var l: float = (run[0] as Vector2).distance_to(run[1])
		block(-.04,l+.12,3.75,6.62,-.05,.13,PLASTER)
		block(-.04,l+.14,2.60,3.75,-.05,.15,LOW_WALL)
	stand(LEFT_FRONT,RIGHT_FRONT)

func shop() -> void:
	# 어두운 안쪽 벽과 바닥 턱
	block(.02,7.10,FLOOR-.1,5.80,-1.75,-1.65,DARK)
	block(.0,7.12,5.55,5.80,-1.7,-.02,DARK)
	block(.0,.14,FLOOR-.1,5.80,-1.7,.02,"6b5a42")
	block(6.98,7.12,FLOOR-.1,5.80,-1.7,.02,"6b5a42")
	block(.0,7.12,FLOOR-.12,FLOOR+.03,-1.7,.12,"8a857b")
	# 유리문 여섯 짝. 짝마다 세 칸 살이 있고 하나는 반쯤 열려 있다.
	for i in 6:
		var x := 1.62+.885*i+(.30 if i==1 else 0.)
		var z := -.06-.07*(i%2)
		block(x,x+.86,FLOOR+.03,FLOOR+.62,z-.03,z+.01,"5a4630")
		block(x+.07,x+.79,FLOOR+.10,FLOOR+.55,z+.01,z+.018,"6d5638")
		block(x+.04,x+.82,FLOOR+.62,5.42,z-.02,z-.008,"pane_4a463a")
		for side: float in [x+.025,x+.835]:
			block(side-.028,side+.028,FLOOR+.03,5.45,z-.03,z+.02,BRASS)
		block(x+.415,x+.445,FLOOR+.62,5.42,z-.02,z+.012,BRASS)
		for y: float in [FLOOR+.62,4.12,4.72,5.42]:
			block(x,x+.86,y-.022,y+.022,z-.03,z+.02,BRASS)
	block(1.5,7.0,5.44,5.56,-.18,.06,"4d3d2a")
	# 왼쪽은 문을 떼고 물건을 내놓은 칸
	for k in 4:
		var y := FLOOR+.45+.52*k
		block(.20,1.45,y,y+.035,-1.1,-.35,"7a6245")
		for n in 6:
			var h := .16+.10*absf(sin(n*2.1+k*1.3))
			block(.26+.195*n,.42+.195*n,y+.035,y+.035+h,-.80,-.45,["b8482f","d8b25a","5d7f86","e6dcc3","8d5a36"][(n*2+k)%5])
	for x: float in [.18,1.47]:
		block(x-.025,x+.025,FLOOR,5.2,-1.1,-.33,"5a4630")

## 유리에 붙은 종이와 차림표
func papers() -> void:
	var paint := ["efe8d3","d8c79a","c33f2e","f3efe2","e0b84e","cfdccf","e9d2b8","f3efe2"]
	var fish := ["鯛","鯵","鯖","穴子","蛸","鰆","海老","烏賊","牡蠣","鰯"]
	var turn := atan2(home.basis.z.x,home.basis.z.z)
	for i in 6:
		for j in 3:
			for k in 2:
				var n := i*6+j*2+k
				# 아래 칸은 드문드문, 위 칸은 거의 다 붙어 있다.
				if n*7%5==0 or (j==0 and n%3>0):
					continue
				var x := 1.70+.885*i+(.30 if i==1 else 0.)+.40*k
				var y := FLOOR+.70+.60*j+.03*sin(n*2.3)
				var w := .22+.09*float(n*3%4)/3.
				var h := .28+.14*float(n*5%4)/3.
				var z := -.06-.07*(i%2)
				var tone: String = paint[(n*5+j)%paint.size()]
				var ink: String = "f6efdc" if tone=="c33f2e" else ["2f2a27","9e2c22","2f3f58"][n%3]
				var mid := x+w*.5
				block(x,x+w,y,y+h,z-.007,z-.004,tone)
				if n%4==3:
					# 물고기 그림이 있는 포스터
					block(x+.02,x+w-.02,y+h*.34,y+h-.03,z-.004,z-.003,["7fa3ad","d9b26a","b86a4c"][n%3])
					for part: Array in [[-.10,.17,.12],[.02,.20,.15],[.14,.15,.10],[.27,.11,.11]]:
						piece(home*Vector3(mid+w*float(part[0]),y+h*(.62-.10*float(part[0])),z-.002),Vector3(w*float(part[1]),w*float(part[1]),.002),"e9e4d6",home.basis*Basis(Vector3.BACK,PI/4))
					block(mid-w*.15,mid-w*.13,y+h*.64,y+h*.66,z-.001,z,"2f2a27")
					for r in 3:
						block(x+.03,x+w*(.85-.14*r),y+h*.24-.026*r,y+h*.24-.019*r,z-.004,z-.003,ink)
				else:
					var word: String = fish[(n*3+j)%fish.size()]
					letter(word,home*Vector3(mid,y+h*.60,z-.002),minf(w*.86/word.length(),h*.50),ink,turn,26.)
					letter(["一盛 五百円","本日入荷","朝どれ","一尾 八百円"][n%4],home*Vector3(mid,y+h*.18,z-.002),w*.15,ink,turn,14.)
				block(mid-.02,mid+.02,y+h-.012,y+h+.012,z-.004,z-.002,"d9d3bd")
	# 처마에 매단 흰 간판
	block(.35,2.15,5.42,5.80,1.15,1.21,"e8e5da")
	block(.32,2.18,5.39,5.83,1.14,1.16,"9a958a")
	for x: float in [.6,1.9]:
		tube(pipes,home*Vector3(x,5.96,1.18),.010,.30,IRON)
	letter("浜凪 鮮魚店",home*Vector3(1.25,5.61,1.216),.27,"3b3a38",turn,80.)

## 누런 물결 차양과 줄줄이 매단 작은 종이등
func garland() -> void:
	for part: Array in [[1.35,4.35],[4.95,7.05]]:
		var from: float = part[0]
		var to: float = part[1]
		piece(home*Vector3((from+to)*.5,6.00,.62),Vector3(to-from,.03,1.05),"d6ae52",home.basis*Basis(Vector3.RIGHT,.16))
		var n := roundi((to-from)/.20)
		for i in n:
			var x := from+(i+.5)*(to-from)/n
			block(x-.098,x+.098,5.76,5.93,1.12,1.14,"e0ba5e" if i%2 else "d3a748")
			block(x-.062,x+.062,5.69,5.76,1.12,1.14,"e0ba5e" if i%2 else "d3a748")
	var hues := ["c8402a","e8a13c","d9622c","efe2c4"]
	for row in 2:
		var z := .42+.36*row
		var from := .9+.4*row
		for i in 27-row*3:
			var x := from+.225*i
			var y := 5.52-.10*row-.045*absf(sin(i*PI/6.75))
			tube(pipes,home*Vector3(x,y,z),.078,.15,hues[(i*3+row)%4])
			for side: float in [-.083,.083]:
				tube(pipes,home*Vector3(x,y+side,z),.045,.022,"3a322b")
		span(home*Vector3(from-.2,5.62-.10*row,z),home*Vector3(from+5.95-.6*row,5.62-.10*row,z),.012,.012,"3a322b")

## 가게 앞 얼음 상자와 종이 상자. 보도로 60cm 넘게 내밀지 않는다.
func goods() -> void:
	block(4.35,6.85,FLOOR+.66,FLOOR+.74,.10,.66,"8f9794")
	for x: float in [4.45,5.6,6.75]:
		block(x-.04,x+.04,FLOOR,FLOOR+.66,.14,.62,"6d7472")
	block(4.4,6.8,FLOOR+.22,FLOOR+.26,.14,.62,"8f9794")
	for j in 4:
		var x := 4.42+.61*j
		block(x,x+.56,FLOOR+.74,FLOOR+.90,.14,.62,"dfe3df")
		block(x+.03,x+.53,FLOOR+.86,FLOOR+.895,.17,.59,"f4f6f4")
		for k in 4:
			var tone: String = ["a9b4b8","cf8a6c","98a5a6","bdbcae"][(j+k)%4]
			# 얼음 위에 나란히 누운 생선: 몸통, 뾰족한 머리, 꼬리
			var lie := home.basis*Basis(Vector3.UP,.10*sin(k*2.+j))
			var at := home*Vector3(x+.10+.115*k,FLOOR+.912,.38)
			piece(at,Vector3(.058,.040,.17),tone,lie)
			piece(at+lie*Vector3(0,-.004,.085),Vector3(.041,.034,.041),tone,lie*Basis(Vector3.UP,PI/4))
			piece(at+lie*Vector3(0,-.006,-.10),Vector3(.034,.026,.05),tone,lie)
			piece(at+lie*Vector3(0,-.008,-.135),Vector3(.036,.016,.036),"6f7a7c",lie*Basis(Vector3.UP,PI/4))
			piece(at+Vector3(0,.0205,0),Vector3(.018,.002,.15),"5f6f78",lie)
		block(x+.16,x+.40,FLOOR+.93,FLOOR+1.08,.60,.612,"f3efe2")
		block(x+.19,x+.36,FLOOR+.98,FLOOR+1.02,.612,.614,"b03a2a")
	for box: Array in [[2.55,.52,.42,"b08a57"],[3.12,.62,.36,"a47f4e"],[3.16,.50,.30,"bd9763",.36]]:
		var lift: float = box[4] if box.size()>4 else 0.
		block(box[0],box[0]+box[1],FLOOR+lift,FLOOR+lift+box[2],.14,.58,box[3])
		block(box[0]+box[1]*.42,box[0]+box[1]*.58,FLOOR+lift+box[2],FLOOR+lift+box[2]+.004,.14,.58,"d8bf8e")
	for i in 3:
		block(.28+.40*i,.62+.40*i,FLOOR,FLOOR+.28,.12,.50,["3f6f8f","b8482f","d8b25a"][i])
		block(.30+.40*i,.60+.40*i,FLOOR+.26,FLOOR+.30,.14,.48,"e6e9e6")

## 처마 뒤로 솟은 옅은 비늘판 3층집
func tower() -> void:
	const TOP := 15.3
	stand(TOWER_FAR,TOWER_NEAR)
	var l := TOWER_FAR.distance_to(TOWER_NEAR)
	var hole := Rect2(.42,11.75,2.25,1.45)
	wall(.0,l,FLOOR-.3,TOP,-.25,.0,[hole],SIDING)
	pair_window(hole)
	block(-.06,l+.06,TOP,TOP+.10,-.32,.07,"8d9191")
	for x: float in [.0,l*.52,l]:
		block(x-.035,x+.035,FLOOR,TOP,-.02,.022,"a9afae")
	var lane := Vector2(.355,.935).normalized()
	stand(TOWER_NEAR,TOWER_NEAR+lane*5.4)
	var holes := [Rect2(1.0,6.2,1.5,1.2),Rect2(1.0,9.0,1.5,1.2),Rect2(1.0,11.8,1.5,1.2),Rect2(3.5,9.0,.8,.9),Rect2(3.5,11.8,.8,.9)]
	wall(.0,5.4,FLOOR-.3,TOP,-.25,.0,holes,SIDING)
	for rect: Rect2 in holes:
		pair_window(rect)
	block(-.06,5.46,TOP,TOP+.10,-.32,.07,"8d9191")
	tube(pipes,home*Vector3(.35,9.0,.07),.045,12.4,"b9bdbb")
	block(2.9,4.5,FLOOR,FLOOR+2.1,.0,.05,"7a7f7d")
	stand(TOWER_FAR+lane*5.4,TOWER_FAR)
	block(.0,5.4,FLOOR-.3,TOP,-.25,.0,SIDING)
	stand(TOWER_NEAR+lane*5.4,TOWER_FAR+lane*5.4)
	block(.0,l,FLOOR-.3,TOP,-.25,.0,SIDING)
	stand(TOWER_FAR,TOWER_NEAR)
	block(.1,l-.1,TOP-.20,TOP-.10,-5.3,-.1,"8f908c")

func pair_window(hole: Rect2) -> void:
	var x0 := hole.position.x
	var x1 := hole.end.x
	var y0 := hole.position.y
	var y1 := hole.end.y
	block(x0,x1,y0,y1,-.14,-.10,"pane_39434a")
	block(x0+.05,lerpf(x0,x1,.48),y0+(y1-y0)*.35,y1-.04,-.10,-.09,"d9d8cf")
	for x: float in [x0+.025,(x0+x1)*.5,x1-.025]:
		block(x-.028,x+.028,y0,y1,-.11,.03,"b7bab8")
	for y: float in [y0+.025,y1-.32,y1-.025]:
		block(x0,x1,y-.025,y+.025,-.11,.03,"b7bab8")
	block(x0-.06,x1+.06,y0-.06,y0,-.05,.08,"a7abaa")
