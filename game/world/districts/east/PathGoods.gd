extends "res://world/districts/east/PathHouse.gd"
## 참배 돌계단 동쪽 집 앞길(N137·N127)의 소품과 풀, 자국. 자리는 사진에서 쟀다.
## 길가에 쌓인 헌 관과 휜 난간, 널, 엎어 둔 붉은 화분, 옆문 앞의 유리문짝과 물통, 턱을 넘어 늘어진 담쟁이다.

func build_goods(village: Node3D,height: Callable) -> void:
	start(village,height)
	dice.seed = 1271
	home()
	old_pipes()
	bent_rail()
	planks()
	pots()
	side_door_things()
	thin_pole()
	finish_coats()
	path_ivy()
	traces(height)

# 턱을 따라 길게 눕힌 헌 쇠관과 흰 플라스틱 관
func old_pipes() -> void:
	var lines := [
		[1.10,1.50,6.40,1.56,.030,.026,"8f918f","steel"],[1.70,1.565,7.10,1.47,.032,.024,"7b7f80","steel"],[2.60,1.44,5.30,1.52,.034,.021,"a9aaa6","steel"],
		[3.4,1.60,8.6,1.61,.165,.022,"57483d","steel"],[.6,1.58,3.9,1.63,.150,.019,"8b8d8a","steel"],[5.8,1.52,9.9,1.58,.030,.028,"4e3a2e","rust"]]
	for item: Array in lines:
		pipe([Vector3(item[0],item[4],item[1]),Vector3(lerpf(item[0],item[2],.5),float(item[4])+.006,lerpf(item[1],item[3],.5)+.01),Vector3(item[2],float(item[4])+.004,item[3])],item[5],item[6],item[7],12,.4)
	# 흩어진 조각: 흰 비닐, 깨진 관, 각목
	for i in 16:
		var x := dice.randf_range(4.2,9.8)
		var z := dice.randf_range(1.46,1.72)
		var turn := Basis(Vector3.UP,dice.randf_range(-.6,.6))*Basis(Vector3.BACK,dice.randf_range(-.12,.12))
		var kind := i%4
		if kind==0:
			solid("wood",x,.17,z,dice.randf_range(.3,.8),.035,.05,["4c4238","635a4d"][i%2],.004,turn)
		elif kind==1:
			solid("plain",x,.16,z,dice.randf_range(.16,.34),.018,.12,["84857f","6f7272"][(i/4)%2],.006,turn)
		elif kind==2:
			lump(Vector3(x,.14,z),Vector3(.16,.10,.13)*dice.randf_range(.7,1.3),Color("5d5a51"))
		else:
			solid("rust",x,.19,z,.42,.008,.10,"43312a",.002,turn)

# 넘어질 듯 휜 옛 난간과 철망 조각
func bent_rail() -> void:
	var posts := [[3.9,.62,.05,.10],[5.15,.80,-.06,.16],[6.3,.70,.10,.05],[7.5,.86,.02,.20],[8.8,.55,-.12,.12]]
	var tops: Array[Vector3] = []
	for i in posts.size():
		var p: Array = posts[i]
		var foot := Vector3(p[0],.08,1.76)
		var top := foot+Vector3(p[2],p[1],p[3])
		pipe([foot,foot.lerp(top,.55)+Vector3(.02,0,-.03),top],.017,["4c372c","8d8d87"][i%2],"rust" if i%2==0 else "steel",10,.10)
		tops.append(top)
	for i in tops.size()-1:
		var a := tops[i]
		var c := tops[i+1]
		var dip := Vector3(0,-.10-.10*(i%2),.03)
		pipe([a,a.lerp(c,.45)+dip,c],.013,"9a9b96" if i%2 else "5a4436","steel",8,.25)
		pipe([a-Vector3.UP*.30,a.lerp(c,.5)-Vector3.UP*.34+dip*1.5,c-Vector3.UP*.33],.010,"8a8b86","steel",8,.25)
	for i in 5:
		var x := 4.6+i*.82
		pipe([Vector3(x,.10,1.66),Vector3(x+.32,.34+.06*(i%3),1.70),Vector3(x+.52+.1*(i%2),.60+.05*i*(1 if i%2 else -1),1.80)],.006,["96978f","5f4636"][i%2],"steel",6,.12)
	# 접힌 철망 조각
	var from := Vector3(5.55,.12,1.80)
	for i in 13:
		var t := i/12.
		wire_bar(from+Vector3(.72*t,.02*sin(t*7.),0),from+Vector3(.72*t+.10,.46+.04*sin(t*5.),.13),.0022)
	for j in 9:
		var t := j/8.
		wire_bar(from+Vector3(.10*t,.46*t,.13*t),from+Vector3(.72+.10*t,.46*t+.03*sin(t*4.),.13*t),.0022)

# 툇마루와 현관 앞 가장자리에 눕혀 둔 널과 각관
func planks() -> void:
	for item: Array in [[10.0,13.9,1.50,.15,"5a5349"],[10.5,14.8,1.64,.10,"8b8d88"],[12.1,15.6,1.40,.055,"2c2a27"],[13.9,15.95,1.585,.12,"6b5a48"],[14.3,17.4,1.485,.040,"a4a59f"]]:
		var a: float = item[0]
		var c: float = item[1]
		solid("wood" if item[4] not in ["8b8d88","a4a59f"] else "steel",(a+c)*.5,.030,item[2],c-a,.028,item[3],item[4],.004,Basis(Vector3.UP,.010*(1. if int(a*10.)%2 else -1.)))
	for i in 3:
		lump(Vector3(14.6+i*.8,.06,1.60),Vector3(.18,.10,.14),Color("67645b"))

# 낮은 담과 타일 벽 사이에 엎어 포갠 붉은 화분과 접은 우산
func pots() -> void:
	for item: Array in [[13.545,-.06,3],[13.56,-.33,2]]:
		var y := .015
		for k in item[2]:
			terracotta(Vector3(item[0],y,item[1]),.125)
			y += .052 if k<int(item[2])-1 else 0.
	pipe([Vector3(13.49,.03,-.56),Vector3(13.50,.55,-.66)],.026,"23407c","cloth",10)
	pipe([Vector3(13.50,.55,-.66),Vector3(13.504,.70,-.69)],.008,"8f918f","steel",8)
	pipe([Vector3(13.56,.03,-.40),Vector3(13.55,.42,-.45)],.020,"7a2b28","cloth",10)

# 엎어 놓은 토분: 넓은 테가 아래로 간다.
func terracotta(at: Vector3,r: float) -> void:
	const TINT := "8a4a36"
	var shape := [[r,.0],[r,.055],[r*.90,.058],[r*.62,.215],[r*.60,.225],[r*.16,.226],[r*.15,.205]]
	const N := 28
	for i in N:
		var a0 := TAU*i/N
		var a1 := TAU*(i+1)/N
		for j in shape.size()-1:
			var p := []
			for q: Array in [[a1,j],[a0,j],[a0,j+1],[a1,j+1]]:
				p.append(at+Vector3(cos(q[0])*shape[q[1]][0],shape[q[1]][1],sin(q[0])*shape[q[1]][0]))
			var n := (p[1]-p[0] as Vector3).cross(p[3]-p[0]).normalized()
			var way := Vector3(cos((a0+a1)*.5),.35,sin((a0+a1)*.5))
			if n.dot(way)<0. and j<5:
				n = -n
				p = [p[1],p[0],p[3],p[2]]
			quad("plain",p,[n,n,n,n],p.map(func(v: Vector3) -> Vector2: return Vector2(v.x*3.,v.y*3.)),Color(TINT).darkened(.10*dice.randf() if j==1 else .0))

# 옆문 앞: 기대 둔 유리문짝, 시멘트 개수대, 물통과 비
func side_door_things() -> void:
	var lean := Basis(Vector3.RIGHT,-.18)
	for k in 2:
		var x := 17.86+k*.20
		var z := -.30+k*.10
		var axes := Basis(Vector3.UP,.10*k)*lean
		for s: float in [-.33,.33]:
			var o := Vector3(x,.62,z)+axes*Vector3(s,0,0)
			solid("steel",o.x,o.y,o.z,.040,1.22,.028,["8f9088","7c6b56"][k],.003,axes)
		for s: float in [-.60,-.05,.60]:
			var o := Vector3(x,.62,z)+axes*Vector3(0,s,0)
			solid("steel",o.x,o.y,o.z,.66,.040,.028,["8f9088","7c6b56"][k],.003,axes)
		var o := Vector3(x,.62,z)-axes*Vector3(.31,.60,0)
		patch("frost",o,axes*Vector3(.62,0,0),axes*Vector3(0,1.20,0),Color("6d7a76"),.3)
	block_of_mortar(19.14,19.70,.0,.52,-.52,-.06)
	solid("plain",19.42,.525,-.29,.44,.012,.34,"3d4440",.004)
	pipe([Vector3(19.42,.55,-.53),Vector3(19.42,.86,-.53),Vector3(19.42,.90,-.42),Vector3(19.42,.82,-.38)],.011,"9b9c98","steel",10,.03)
	gear.put("bucket",wall*Transform3D(Basis(Vector3.UP,.4),Vector3(18.92,.015,.02)),"3f6fa8")
	gear.put("bucket",wall*Transform3D(Basis(Vector3.UP,1.7),Vector3(19.52,.53,-.26)),"4a78a8")
	gear.put("broom_bamboo",wall*Transform3D(Basis(Vector3.RIGHT,-.16),Vector3(18.30,.02,-.36)))
	# 문 옆 바닥의 물병과 솔
	pipe([Vector3(17.30,.02,-.46),Vector3(17.30,.20,-.46),Vector3(17.30,.25,-.46)],.036,"8f9c98","steel",14,.02)
	pipe([Vector3(17.42,.02,-.46),Vector3(17.40,.52,-.51)],.008,"4f9d92","plain",8)
	solid("plain",17.42,.055,-.45,.10,.07,.05,"4f9d92",.01)
	# 옆문 곁의 계량기와 관
	solid("plain",17.98,1.62,BROWN_Z+.065,.19,.25,.11,"6f6e64",.022)
	solid("plain",17.98,1.65,BROWN_Z+.123,.11,.11,.008,"454a48",.006)
	pipe([Vector3(17.98,1.74,BROWN_Z+.04),Vector3(17.98,2.42,BROWN_Z+.04)],.014,"8a887d","steel",8)

# 길 들머리의 가는 푸른 잿빛 기둥(N137 서쪽)
func thin_pole() -> void:
	pipe([Vector3(-.78,-.55,1.56),Vector3(-.90,4.6,1.58)],.052,PIPE_BLUE,"steel",16)
	collar(Vector3(-.80,.92,1.56),Vector3(-.803,1.0,1.56),.056,"6e7a80")
	pipe([Vector3(-1.02,4.1,1.57),Vector3(-.76,4.1,1.58)],.014,"5e6a70","steel",8)
	feet.append(wall*Vector3(-.78,-.2,1.56))

# 비탈에서 올라와 턱을 넘은 담쟁이
func path_ivy() -> void:
	home()
	var ivy := preload("res://world/nature/BankPlants.gd").new()
	ivy.name = "PathIvy"
	add_child(ivy)
	ivy.leaves.rng.seed = 1277
	var rng: RandomNumberGenerator = ivy.leaves.rng
	var out := wall.basis.z
	var turn := Basis(Vector3.UP.cross(out).normalized(),Vector3.UP,out)
	for item: Array in [[2.2,1.6,.5],[4.6,1.2,.35],[8.4,2.2,.9],[11.0,2.4,1.1],[13.0,1.6,1.3],[15.0,1.8,1.0]]:
		var n := ceili(float(item[1])/.085)
		for i in n:
			var t := (i+.5)/n
			var x: float = item[0]+(t-.5)*float(item[1])
			ivy.tendril(ivy,wall*Vector3(x,.15+rng.randf_range(-.02,.03),1.84),float(item[2])*(.35+.65*sin(PI*t))*rng.randf_range(.5,1.25),rng.randf()*TAU,true,turn)
			if rng.randf()<.35:
				# 길 쪽으로도 한 뼘 넘어온다.
				var back := Basis(Vector3.UP.cross(-out).normalized(),Vector3.UP,-out)
				ivy.tendril(ivy,wall*Vector3(x,.17,1.66),rng.randf_range(.10,.17),rng.randf()*TAU,true,back)
	ivy.finish_bank()
	# 턱 바로 밑 비탈의 덤불
	var spots: Array[Transform3D] = []
	for i in 130:
		var x := rng.randf_range(.8,15.6)
		var z := rng.randf_range(2.10,3.0)
		var y := rng.randf_range(-1.7,.02)-.25*(z-2.1)
		spots.append(Transform3D(Basis(wall.basis.x,rng.randf_range(-.5,.5))*Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.85,1.4)),wall*Vector3(x,y,z)))
	plant(spots,"PathThicket")

func traces(height: Callable) -> void:
	home()
	marks = HareMarks.new(137)
	marks.name = "PathMarks"
	marks.ground = height
	add_child(marks)
	var out := wall.basis.z
	for item: Array in [[.8,.6,.5],[4.3,.7,.55],[8.8,.7,.5]]:
		marks.put("drip",wall*Vector3(item[0],.89,.283),out,Vector2(.8,float(item[1])),item[2])
	for item: Array in [[1.6,.45,.9],[3.6,.60,.8],[7.6,.50,1.0]]:
		marks.put("lichen",wall*Vector3(item[0],item[1],.284),out,Vector2.ONE*float(item[2]),.5)
	for item: Array in [[13.84,1.60],[17.60,1.60]]:
		marks.put("stain",wall*Vector3(item[0],.02,item[1]),Vector3.UP,Vector2(.5,.45),.6,dice.randf()*TAU,Color("7a4a30"))
	marks.finish()
