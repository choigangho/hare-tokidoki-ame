class_name HareStepsMarks
## 학교 앞 큰 계단 발치(N179·N189·N160·N172)의 벽에 붙인 자국. 모양과 짙기는 N172 h180·h225, N179 h045·h180, N160 h090 사진을 보고 골랐다.
## 옥색 옹벽의 이끼 줄이 가장 짙고, 흰 집과 모퉁이 집은 창턱과 띠 밑에만 옅게 둔다. 줄 하나하나의 자리는 추정이다.
const MOSSY := Color("39432c")
const SOOT := Color("4a463c")

static func build(parent: Node3D,home: Transform3D,feet: Array,tops: Array,stone_tops: Array,height: Callable) -> void:
	var marks := HareMarks.new(172)
	marks.name = "StepsMarks"
	parent.add_child(marks)
	low_wall(marks,feet,tops)
	parapet(marks,stone_tops)
	white_house(marks,home)
	garage(marks,home)
	corner_house(marks)
	marks.ground = height
	floor_leaves(marks,height)
	marks.finish()

# 석축 밑과 경계석 옆, 타일 길 가장자리에 모인 낙엽. 석축 위 소나무와 쉼터 나무에서 떨어진 것이다.
static func floor_leaves(marks: HareMarks,height: Callable) -> void:
	for item: Array in [[229.1,-130.05,.55],[230.7,-129.75,.45],[232.6,-129.45,.60],[234.6,-129.35,.50],[237.3,-129.45,.45],[229.9,-127.25,.45],[232.4,-126.75,.50],[242.4,-139.9,.50],[242.35,-142.6,.55],[241.85,-145.6,.50]]:
		var y: float = height.call(Vector2(item[0],item[1]))
		if is_finite(y):
			marks.put("leaves",Vector3(item[0],y+.05,item[1]),Vector3.UP,Vector2(item[2],item[2])*.8,.75,item[0])

# 찻길 옆 옥색 옹벽: 턱 밑으로 흘러내린 검푸른 줄과 벽 밑의 이끼
static func low_wall(marks: HareMarks,feet: Array,tops: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 172
	for i in feet.size()-1:
		var a: Vector3 = feet[i]
		var c: Vector3 = feet[i+1]
		var out := (c-a).slide(Vector3.UP).cross(Vector3.UP).normalized()
		if out.z>0.:
			out = -out
		var n := ceili(a.distance_to(c)/.5)
		var foot := PackedVector3Array()
		var rim := PackedVector3Array()
		for k in n+1:
			var p := a.lerp(c,lerpf(.02,.98,float(k)/n))
			foot.append(p+Vector3.UP*.02)
			rim.append(Vector3(p.x,lerpf(tops[i],tops[i+1],float(k)/n)-.05,p.z))
		marks.strip("moss",foot,out,.42,1.3)
		marks.strip("cap",rim,out,.62,1.2)
		for k in roundi(a.distance_to(c)/.75):
			var t := clampf((k+rng.randf_range(.2,.8))/(a.distance_to(c)/.75),.06,.94)
			var p := a.lerp(c,t)
			p.y = lerpf(tops[i],tops[i+1],t)-.05
			marks.put("drip",p,out,Vector2(rng.randf_range(.45,.8),rng.randf_range(.55,1.0)),rng.randf_range(.8,1.3),0.,MOSSY)

# 석축 위 콘크리트 담(N172 h000·h315): 윗선을 따라 짙게 앉은 이끼와 갓돌 위에 고인 흙. 높이와 두께는 SchoolRoad.gd의 stone_parapet과 같다.
static func parapet(marks: HareMarks,tops: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 315
	for i in tops.size()-1:
		var a: Vector3 = tops[i]
		var c: Vector3 = tops[i+1]
		var inward := Vector3.UP.cross((c-a).slide(Vector3.UP)).normalized()
		var face := inward*.085+Vector3.UP*.165
		var high := .92 if i<3 else .66
		var n := ceili(a.distance_to(c)/.5)
		var rim := PackedVector3Array()
		var foot := PackedVector3Array()
		for k in n+1:
			var p := a.lerp(c,lerpf(.03,.97,float(k)/n))+face
			rim.append(p+Vector3.UP*(high-.01))
			foot.append(p+Vector3.UP*.01)
		marks.strip("cap",rim,-inward,high*.72,1.7)
		marks.strip("foot",foot,-inward,.26,.8)
		for k in maxi(1,roundi(a.distance_to(c)/.8)):
			var p := a.lerp(c,rng.randf_range(.12,.88))+face
			marks.put("stain",p+Vector3.UP*(high-.24),-inward,Vector2(rng.randf_range(.5,.9),.42),1.2,0.,Color("2e2c1f"))

# 흰 집 북쪽: 창턱, 환기구, 빗물관 옆의 옅은 물때와 벽 밑의 흙
static func white_house(marks: HareMarks,home: Transform3D) -> void:
	var out := home.basis.z
	for item: Array in [[22.10,14.56,-8.85,.40,.75,.5],[23.05,14.56,-8.85,.40,.9,.6],[22.60,16.38,-8.85,.36,.7,.9],[23.52,14.0,-8.35,.35,.65,.7],[24.18,14.0,-8.35,.35,.75,.8],[21.45,18.3,-8.40,.55,1.6,.5],[20.62,14.25,-8.40,.40,.8,.5]]:
		marks.put("drip",home*Vector3(item[0],item[1],item[2]),out,Vector2(item[3],item[4]),item[5],0.,SOOT)
	for row: Array in [[20.5,21.7,-8.38],[21.78,23.32,-8.83],[23.40,24.32,-8.33]]:
		marks.strip("foot",PackedVector3Array([home*Vector3(row[0],12.74,row[2]),home*Vector3((row[0]+row[1])*.5,12.74,row[2]),home*Vector3(row[1],12.74,row[2])]),out,.50,.8)
	# 현관 밑 옥색 벽(길 쪽 면)
	var side := home.basis.x
	marks.strip("cap",PackedVector3Array([home*Vector3(20.44,13.59,-5.75),home*Vector3(20.44,13.59,-6.7),home*Vector3(20.44,13.59,-7.65)]),side,.34,.8)
	marks.strip("foot",PackedVector3Array([home*Vector3(20.44,13.14,-5.75),home*Vector3(20.44,13.14,-7.0),home*Vector3(20.44,13.12,-8.30)]),side,.22,.8)

# 광장 쪽 차고와 하늘색 담: 셔터 밑의 흙, 갓 밑의 물때, 셔터 상자의 녹
static func garage(marks: HareMarks,home: Transform3D) -> void:
	var out := home.basis.z
	var line := func(x0: float,x1: float,y0: float,y1: float,z: float) -> PackedVector3Array:
		var points := PackedVector3Array()
		var n := maxi(1,ceili((x1-x0)/.7))
		for i in n+1:
			points.append(home*Vector3(lerpf(x0,x1,float(i)/n),lerpf(y0,y1,float(i)/n),z))
		return points
	marks.strip("foot",line.call(15.35,19.7,10.98,10.98,-3.18),out,.70,.9)
	marks.strip("cap",line.call(15.05,19.95,14.38,14.38,-2.86),out,.34,.8)
	marks.strip("cap",line.call(8.9,13.6,12.87,12.87,-3.01),out,.55,1.)
	for item: Array in [[15.34,13.0,.16,.5],[19.66,12.8,.18,.6],[17.42,13.5,.14,.4]]:
		marks.put("rust",home*Vector3(item[0],item[1],-3.18),out,Vector2(item[2],item[3]),.8)

# 모퉁이 집: 층 사이 띠와 발코니 철물 밑, 창턱 끝의 물때와 녹
static func corner_house(marks: HareMarks) -> void:
	var along := Vector3(6.5,0,-1.8).normalized()
	var wall := Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),Vector3(245.1,0,-138.5))
	var out := wall.basis.z
	var band := PackedVector3Array()
	for i in 9:
		band.append(wall*Vector3(lerpf(.15,6.6,i/8.),17.36,.11))
	marks.strip("cap",band,out,.75,1.)
	for item: Array in [[.86,15.18,.45,.6,.8],[2.62,15.18,.45,.55,.7],[3.92,15.2,.40,.55,.8],[5.70,15.2,.40,.6,.8],[3.3,17.3,.8,1.4,.6]]:
		marks.put("drip",wall*Vector3(item[0],item[1],.11),out,Vector2(item[2],item[3]),item[4],0.,SOOT)
	for x: float in [1.85,4.12,6.40]:
		marks.put("rust",wall*Vector3(x,16.44,.11),out,Vector2(.18,.7),1.)
	# 낡은 널벽(N160 h090): 밑단의 검은 때와 처마 밑 물때
	var plank := Transform3D(Basis(Vector3(.1577,0,.9875),Vector3.UP,Vector3(.1577,0,.9875).cross(Vector3.UP)),Vector3(243.2,0,-150.4))
	marks.strip("foot",PackedVector3Array([plank*Vector3(10.2,14.52,.155),plank*Vector3(11.1,14.52,.155),plank*Vector3(12.02,14.52,.155)]),plank.basis.z,.75,1.1)
	marks.strip("cap",PackedVector3Array([plank*Vector3(10.2,17.36,.155),plank*Vector3(11.1,17.36,.155),plank*Vector3(12.02,17.36,.155)]),plank.basis.z,1.1,.8)
	for item: Array in [[10.55,16.6,.45,1.5],[11.05,16.9,.40,1.7],[11.62,16.4,.50,1.4]]:
		marks.put("drip",plank*Vector3(item[0],item[1],.155),plank.basis.z,Vector2(item[2],item[3]),.55,0.,Color("4c4a34"))
