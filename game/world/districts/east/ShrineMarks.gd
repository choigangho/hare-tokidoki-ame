## 신사 옆 고갯길(N017), 갈림길(N012), 신사 뒷길(N022)의 벽과 바닥에 붙인 자국. 모양과 자리는 거리 사진을 보고 골랐다.
## 갈림길은 소품과 합쳐 한 화면 100개 아래로 둔다.
const PLASTER := Vector3(.55,0,.83)
const RED_TIN := Vector3(-.54,0,.84)
const BANK := Vector3(-.97,.11,.24)

static func build(parent: Node3D,height: Callable,wall: Array,top: Array) -> void:
	pass_wall(parent,wall,top)
	fork(parent,height)
	back_path(parent,height)

# 난간벽 판마다 갓돌 밑으로 흘러내린 검은 물때. 사진에서는 모서리 쪽이 가장 짙다.
static func pass_wall(parent: Node3D,wall: Array,top: Array) -> void:
	var marks := HareMarks.new(217)
	marks.name = "PassMarks"
	parent.add_child(marks)
	for i in wall.size()-1:
		var a: Vector2 = wall[i]
		var c: Vector2 = wall[i+1]
		var u := (c-a).normalized()
		var out := Vector3(u.y,0,u.x)
		var parts := maxi(1,roundi(a.distance_to(c)/1.75))
		for k in parts:
			var p := a.lerp(c,float(k)/parts)+u*.03
			var q := a.lerp(c,float(k+1)/parts)-u*.03
			var y0: float = lerpf(top[i],top[i+1],float(k)/parts)+.655
			var y1: float = lerpf(top[i],top[i+1],float(k+1)/parts)+.655
			marks.strip("cap",PackedVector3Array([Vector3(p.x,y0,-p.y),Vector3(q.x,y1,-q.y)]),out,.62,1.7)
			var m := p.lerp(q,.3+.4*float((k*7+i*3)%5)/4.)
			marks.put("drip",Vector3(m.x,lerpf(y0,y1,.5)-.03,-m.y),out,Vector2(.55,.60),1.5)
	# 붉은 갓의 흰 담: 갓 밑의 물때와 비에 튄 흙
	var white := Vector3(.18,0,.98)
	marks.strip("cap",PackedVector3Array([Vector3(243.42,34.38,-260.875),Vector3(242.3,34.32,-260.66),Vector3(240.6,34.22,-260.35)]),white,.45,1.1)
	marks.strip("foot",PackedVector3Array([Vector3(243.42,33.50,-260.875),Vector3(242.3,33.24,-260.66),Vector3(240.6,33.10,-260.35)]),white,.55,1.2)
	marks.finish()

static func fork(parent: Node3D,height: Callable) -> void:
	var marks := HareMarks.new(312)
	marks.name = "ForkMarks"
	marks.ground = func(p: Vector2) -> float: return height.call(p)+.035
	parent.add_child(marks)
	# 이층집 아래층의 바랜 회벽: 허리띠 밑과 담 위에 앉은 때, 막은 창 밑의 물때
	marks.strip("cap",PackedVector3Array([Vector3(277.05,41.42,-271.06),Vector3(280.95,41.42,-273.66)]),PLASTER,.9,1.)
	marks.strip("foot",PackedVector3Array([Vector3(277.05,39.35,-271.06),Vector3(280.95,39.35,-273.66)]),PLASTER,.65,1.1)
	for item: Array in [[277.9,40.25,.7,.9],[279.7,40.3,.6,.9]]:
		marks.put("drip",Vector3(item[0],item[1],-271.06-(item[0]-277.05)*.667),PLASTER,Vector2(item[2],item[3]),.9)
	# 붉은 함석 담의 녹
	for item: Array in [[283.72,39.30,.22,.6],[283.40,39.15,.18,.5],[283.02,39.75,.24,.7]]:
		marks.put("rust",Vector3(item[0],item[1],-273.33-(283.79-item[0])*2.54*.62),RED_TIN,Vector2(item[2],item[3]),1.2)
	# 사거리 참: 때운 아스팔트와 금
	marks.put("tarmac",Vector3(287.35,35.17,-266.05),Vector3.UP,Vector2(1.0,1.5),1.,.5)
	marks.put("crack",Vector3(286.75,35.18,-266.65),Vector3.UP,Vector2(1.1,1.1),1.,1.2)
	marks.put("stain",Vector3(288.3,35.1,-265.9),Vector3.UP,Vector2(1.2,1.0),.7)
	# 서쪽 비탈: 옹벽 밑을 따라 난 금과 땜질, 고인 낙엽
	marks.put("tarmac",Vector3(281.5,36.7,-268.9),Vector3.UP,Vector2(1.0,2.0),1.,1.1)
	marks.put("crack",Vector3(279.8,36.6,-268.6),Vector3.UP,Vector2(1.4,1.4),1.,.3)
	marks.put("leaves",Vector3(280.3,36.7,-269.75),Vector3.UP,Vector2(.6,.6),1.)
	marks.finish()

static func back_path(parent: Node3D,height: Callable) -> void:
	var marks := HareMarks.new(522)
	marks.name = "BackPathMarks"
	marks.ground = func(p: Vector2) -> float: return height.call(p)+.062
	parent.add_child(marks)
	# 사진처럼 가장자리가 얇게 번진 시멘트 땜질과 옹벽 밑의 이끼
	for item: Array in [[300.85,-255.35,.75,1.2,.2],[301.35,-253.9,.6,.8,-.5],[300.5,-256.3,.6,.6,.9]]:
		marks.put("stain",Vector3(item[0],26.4,item[1]),Vector3.UP,Vector2(item[2],item[3])*1.25,.75,item[4],Color("a3a19a"))
	marks.put("crack",Vector3(300.95,26.4,-254.6),Vector3.UP,Vector2(1.3,1.3),1.,.4)
	marks.put("stain",Vector3(301.2,26.4,-255.4),Vector3.UP,Vector2(.8,1.4),.45,.2,Color("3a4024"))
	# 옹벽의 때. 함지(-257.7)와 팻말(-255.4) 밑은 소품 쪽 자국이 있어 비운다.
	marks.put("drip",Vector3(302.16,27.45,-254.55),BANK,Vector2(.6,.9),1.3)
	marks.put("stain",Vector3(301.80,26.75,-256.30),BANK,Vector2(.9,.8),1.,0.,Color("333c20"))
	marks.put("lichen",Vector3(302.06,26.85,-254.90),BANK,Vector2(.6,.6),1.)
	marks.finish()
