extends "res://world/districts/east/GableLane.gd"
## 분홍 박공집 옆 골목(N105·N109·N118·N113)의 소품과 풀, 자국. 자리는 사진에서 쟀다.
## 블록담 위 울타리와 가지를 쳐 낸 나무 둘, 철망을 넘은 덩굴, 투기 금지 판, 세워 둔 스쿠터, 가로등 팔, 안테나다.
const SCOOTERS := [[Vector2(329.75,172.20),1.02,"e9e9e6",true],[Vector2(332.75,173.72),1.16,"8c2f2b",false],[Vector2(333.75,174.18),1.10,"dfe0de",true]]
var marks: HareMarks

func build_goods(village: Node3D,height: Callable) -> void:
	start(village,height)
	dice.seed = 1109
	line_at.append(0.)
	for i in range(1,EAST.size()):
		line_at.append(line_at[i-1]+(EAST[i] as Vector2).distance_to(EAST[i-1]))
	world_frame()
	cut_tree(Vector3(324.6,17.85,-178.0),1.15,11)
	cut_tree(Vector3(323.0,17.95,-176.3),.85,29)
	white_pole()
	old_tiles()
	aerial()
	corner_posts()
	notice()
	parked()
	close("GableGoods_")
	hedge()
	thicket()
	vines()
	traces(height)
	gear.finish()

# 굵은 가지만 남기고 바싹 쳐 낸 나무
func cut_tree(foot: Vector3,size: float,seed: int) -> void:
	dice.seed = seed
	var hub := foot+Vector3(.03,1.15,.02)*size
	limb([foot-Vector3.UP*.2,foot+Vector3(.02,.5,0)*size,hub+Vector3.UP*.15*size],[.30*size,.24*size,.26*size])
	for item: Array in [[Vector3(-.95,.35,.25),Vector3(-.35,.95,.05),.17],[Vector3(1.05,.30,-.30),Vector3(.45,1.05,-.05),.18],[Vector3(.10,.55,.70),Vector3(-.15,.55,.12),.12],[Vector3(-.15,.62,-.66),Vector3(.18,.60,-.10),.13]]:
		var elbow: Vector3 = hub+(item[0] as Vector3)*size
		var tip: Vector3 = elbow+(item[1] as Vector3)*size
		var r: float = item[2]*size
		limb([hub,hub.lerp(elbow,.55)+Vector3.DOWN*.08*size,elbow,elbow.lerp(tip,.6),tip],[r*1.25,r,r*.95,r*.82,r*.98])
		# 해마다 자른 자리가 뭉친 혹과 잔가지
		limb([tip-(tip-elbow).normalized()*.10*size,tip+Vector3.UP*.05*size],[r*1.28,r*1.12])
		for k in 7:
			var way := Vector3(dice.randf_range(-.8,.8),dice.randf_range(.5,1.),dice.randf_range(-.8,.8)).normalized()
			var from := tip+way*r
			pipe([from,from+way*.22*size+Vector3.UP*.05,from+way*dice.randf_range(.45,.8)*size+Vector3.UP*.14],.0055,"4a3b30","wood",5)

# 굵기가 변하는 나무 가지. 껍질의 골을 따라 울퉁불퉁하다.
func limb(points: Array,radii: Array) -> void:
	const SIDES := 20
	var rings := []
	var count := points.size()
	var seed := dice.randf()*30.
	var steps := (count-1)*9
	var side := Vector3.ZERO
	for i in steps+1:
		var f := float(i)/9.
		var k := mini(int(f),count-2)
		var t := f-k
		var a: Vector3 = points[maxi(k-1,0)]
		var p0: Vector3 = points[k]
		var p1: Vector3 = points[k+1]
		var d: Vector3 = points[mini(k+2,count-1)]
		var p := p0.cubic_interpolate(p1,a,d,t)
		var along := (p0.cubic_interpolate(p1,a,d,minf(t+.05,1.))-p0.cubic_interpolate(p1,a,d,maxf(t-.05,0.))).normalized()
		if i==0:
			side = along.cross(Vector3.RIGHT if absf(along.x)<.8 else Vector3.BACK).normalized()
		side = (side-along*side.dot(along)).normalized()
		var up := along.cross(side)
		var r := lerpf(radii[k],radii[k+1],t)
		var ring := []
		for j in SIDES:
			var w := TAU*j/SIDES
			var n := side*cos(w)+up*sin(w)
			ring.append(p+n*r*(.80+.24*noise(Vector2(j*.9+seed,i*.16))+.16*noise(Vector2(j*2.1+seed,i*.5)))) 
		rings.append(ring)
	for i in steps:
		for j in SIDES:
			var m := (j+1)%SIDES
			var p := [rings[i][j],rings[i][m],rings[i+1][m],rings[i+1][j]]
			var n: Vector3 = (p[1]-p[0] as Vector3).cross(p[3]-p[0]).normalized()
			var mid: Vector3 = (rings[i][0]+rings[i][SIDES/2])*.5
			var far: Vector3 = (rings[i+1][0]+rings[i+1][SIDES/2])*.5
			var at := [[i,j],[i,m],[i+1,m],[i+1,j]]
			if n.dot(p[0]-mid)<0.:
				n = -n
				p = [p[1],p[0],p[3],p[2]]
				at = [at[1],at[0],at[3],at[2]]
			var ns := []
			var tones := []
			for q: int in 4:
				ns.append(((p[q]-(mid if q<2 else far) as Vector3).normalized()+n*.8).normalized())
				tones.append(Color("2c2621").lerp(Color("5d554b"),.9*noise(Vector2(at[q][1]*1.7+seed,at[q][0]*.22))*noise(Vector2(at[q][1]*.6+seed,at[q][0]*.5+3.))+.12))
			soft_quad("skin_stone",p,ns,at.map(func(q: Array) -> Vector2: return Vector2(q[1]*.05,q[0]*.07)),tones,seed)
	# 톱으로 자른 끝
	var last: Array = rings[-1]
	var middle := Vector3.ZERO
	for q: Vector3 in last:
		middle += q/SIDES
	var out: Vector3 = (points[-1]-points[-2] as Vector3).normalized()
	for j in SIDES:
		var p := [middle,last[j],last[(j+1)%SIDES],middle]
		if (p[1]-p[0] as Vector3).cross(p[2]-p[0]).dot(out)<0.:
			p = [middle,last[(j+1)%SIDES],last[j],middle]
		quad("wood",p,[out,out,out,out],[Vector2.ZERO,Vector2(.1,0),Vector2(.1,.1),Vector2.ZERO],Color("5b5044"))

# 비탈머리의 가는 흰 전봇대. 묶은 전선이 굽이의 전봇대로 건너가고, 골목 쪽으로 형광등 가로등이 뻗었다.
func white_pole() -> void:
	var pole := Vector3(317.05,17.92,-178.66)
	pipe([pole-Vector3.UP*.3,pole+Vector3.UP*4.2],.092,"b9b8b0","steel",20)
	pipe([pole+Vector3.UP*4.2,pole+Vector3.UP*8.1],.080,"bdbcb4","steel",20)
	for y: float in [1.62,3.9,4.2,6.85,7.25]:
		pipe([pole+Vector3.UP*(y-.018),pole+Vector3.UP*(y+.018)],.097 if y<4.3 else .086,"8f8f88","steel",20)
	solid("skin_paint",pole.x+.062,pole.y+1.42,pole.z+.082,.085,.30,.006,"5d6a72",.002,Basis(Vector3.UP,.64))
	feet.append(pole)
	for item: Array in [[7.25,6.15,.030],[7.18,5.78,.024],[6.85,5.30,.018]]:
		gear.wire(pole+Vector3.UP*float(item[0]),Vector3(322.35,16.28+float(item[1]),-168.75),.35,item[2])
		gear.wire(pole+Vector3.UP*float(item[0]),Vector3(311.2,18.9+float(item[0]),-199.),.8,item[2])
	var u := Vector3(.78,0,.62)
	var root := pole+Vector3.UP*4.35+u*.15
	pipe([root-u*.10-Vector3.UP*.35,root+u*.40+Vector3.UP*.02,root+u*.72+Vector3.UP*.22],.021,"b9bab4","steel",10,.12)
	var axes := Basis(Vector3.UP.cross(u).normalized(),Vector3.UP,u)*Basis(Vector3.RIGHT,-.42)
	var c := root+u*.98+Vector3.UP*.33
	solid("steel",c.x,c.y,c.z,.13,.065,.66,"c9cac3",.014,axes)
	var glass := c+axes*Vector3(0,-.040,0)
	solid("skin_paint",glass.x,glass.y,glass.z,.10,.030,.60,"dfe1da",.010,axes)

# 철망 아래 두 집의 북쪽 지붕을 덮은 갈색 옛 기와. 몸체는 HillTerrace.gd timber_row다.
func old_tiles() -> void:
	var u := Vector3(17.35,0,-8.85)/19.477
	var row := Transform3D(Basis(u,Vector3.UP,u.cross(Vector3.UP)),Vector3(323.75,0,-159.95))
	for item: Array in [[-.2,11.25,.75,13.0,14.75],[10.85,19.65,-.15,13.5,15.2]]:
		var mid: float = (float(item[2])-6.7)*.5
		var half: float = (float(item[2])+6.7)*.5
		wall = row*Transform3D(Basis(Vector3.LEFT,Vector3.UP,Vector3.FORWARD),Vector3(item[1],0,mid))
		var wide: float = float(item[1])-float(item[0])
		eave(0,wide,float(item[3])+.10,float(item[4])+.10,half+.06,.0,"57483d")
		for k in 3:
			solid("bare",wide*.5,float(item[4])+.17+k*.055,-.02,wide+.1,.055,.30-k*.06,["463a32","4d4038","54473e"][k],.010)
		pipe([Vector3(-.08,float(item[4])+.33,-.02),Vector3(wide+.08,float(item[4])+.33,-.02)],.075,"5a4c42","bare",12)
	world_frame()

# 박공집 지붕 위의 낡은 안테나
func aerial() -> void:
	var foot := Vector3(313.6,21.6,-172.4)
	var top := foot+Vector3.UP*1.75
	pipe([foot,top],.014,"8f908b","steel",8)
	for item: Array in [[-.05,.95,9],[-.42,.7,5]]:
		var at := top+Vector3.UP*float(item[0])
		var u := Vector3(.35,0,.94)
		var long: float = item[1]
		pipe([at-u*long*.5,at+u*long*.5],.008,"9a9b96","steel",6)
		for k in item[2]:
			var p: Vector3 = at+u*long*((k+.5)/float(item[2])-.5)
			var v: Vector3 = Vector3(.94,0,-.35)*(.30-.012*k)
			pipe([p-v,p+v],.004,"9a9b96","steel",5)
	for w: Vector3 in [Vector3(1.2,-1.6,.5),Vector3(-1.1,-1.6,.7),Vector3(.1,-1.5,-1.4)]:
		pipe([top-Vector3.UP*.35,top-Vector3.UP*.35+w],.0022,"6b6c68","steel",4)

# 굽이 남쪽 박공 모서리의 잘린 나무 기둥과 녹슨 쇠기둥
func corner_posts() -> void:
	var stub := Vector3(317.80,16.24,-169.05)
	limb([stub-Vector3.UP*.1,stub+Vector3.UP*.7,stub+Vector3(.01,1.42,.0)],[.135,.128,.130])
	for y: float in [.55,1.05]:
		pipe([stub+Vector3(-.14,y,0),stub+Vector3(0,y+.01,.14),stub+Vector3(.14,y,0),stub+Vector3(0,y-.01,-.14),stub+Vector3(-.14,y,0)],.0035,"5a5c58","steel",5)
	var iron := Vector3(317.72,16.24,-168.62)
	pipe([iron,iron+Vector3.UP*4.1],.036,"76442c","rust",14)
	for y: float in [1.55,3.2]:
		pipe([iron+Vector3.UP*(y-.05),iron+Vector3.UP*(y+.05)],.047,"5f3826","rust",14)
	solid("steel",iron.x+.02,iron.y+3.55,iron.z,.16,.20,.10,"6a4a3a",.006)
	feet.append(stub)
	feet.append(iron)

# 철망에 묶어 둔 투기 금지 판. 글은 지어냈다.
func notice() -> void:
	var a := Vector2(328.67,171.22)
	var c := Vector2(327.38,170.61)
	var m := a.lerp(c,.62)
	var u := Vector3(c.x-a.x,0,-(c.y-a.y)).normalized()
	wall = Transform3D(Basis(u,Vector3.UP,u.cross(Vector3.UP)),Vector3(m.x,16.27,-m.y)+u.cross(Vector3.UP)*.035)
	solid("skin_paint",0,.28,0,.42,.56,.008,"d9d8d2",.002)
	cut_letters("ポイ捨て禁止",0,.485,.0045,.060,.001,"2c2a2a")
	for i in 5:
		cut_letters(["ごみは持ち帰りましょう。","この坂道はみんなの道です。","きれいに使ってください。","見つけた方は町内会へ。","坂の上町内会"][i],0,.385-i*.070,.0045,.029,.0008,"a4504a" if i<4 else "3a3838")
	for x: float in [-.19,.19]:
		for y: float in [.03,.53]:
			stud(Vector3(x,y,.005),.007,Color("8a8b86"))
	world_frame()

func parked() -> void:
	for item: Array in SCOOTERS:
		var p: Vector2 = item[0]
		var y: float = ground.call(Vector2(p.x,-p.y))
		if not is_finite(y):
			y = 15.6
		var turn := Basis(Vector3.UP,item[1])
		var at := Vector3(p.x,y,-p.y)
		gear.put("scooter",Transform3D(turn,at),item[2])
		if item[3]:
			# 짐칸의 흰 배달 상자
			var box := HareStreetProps.bounds("scooter")
			var c := at+turn*Vector3(box.position.x+.17,box.position.y+box.size.y*.78+.14,box.get_center().z)
			solid("skin_paint",c.x,c.y,c.z,.36,.32,.38,"d8d8d3",.030,turn)
			solid("skin_paint",c.x,c.y+.10,c.z,.372,.012,.392,"a9a9a4",.004,turn)
			solid("steel",c.x,c.y-.175,c.z,.34,.022,.22,"3a3c3d",.004,turn)
		for x: float in [-.5,0.,.5]:
			feet.append(at+turn*Vector3(x,0,0))

# 석축 위를 넘칠 듯 덮은 울타리. 아래쪽은 돌 위로 늘어진다.
func hedge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 113
	var spots: Array[Transform3D] = []
	var first := WALL_END+.35
	var last := line_at[-1]-.3
	var s := first
	while s<last:
		var at: Array = along_wall(s)
		var p: Vector2 = at[0]
		var n: Vector2 = at[1]
		var top := foot_y(s)+1.93
		var tall := lerpf(.75,1.75,smoothstep(first,first+3.2,s))*rng.randf_range(.88,1.1)
		var y := -.12
		while y<tall:
			var t := y/tall
			# 앞쪽으로 불룩하고 위로 갈수록 물러난다.
			var reach := .10+.26*sin(PI*clampf(t*.8+.15,0.,1.))-.30*t*t
			var q := p+n*(reach-.30+rng.randf_range(-.07,.07))+Vector2(-n.y,n.x)*rng.randf_range(-.10,.10)
			var lean := Basis(Vector3(-n.y,0,-n.x).normalized(),-rng.randf_range(.35,1.05)*(1.-t*.8))
			spots.append(Transform3D(lean*Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.62,.98)),Vector3(q.x,top+y,-q.y)))
			y += .21
		for k in 2:
			var q := p-n*rng.randf_range(.35,.9)
			spots.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.8,1.2)),Vector3(q.x,top+tall*rng.randf_range(.55,.95),-q.y)))
		s += .20
	plant(spots,"LaneHedge")

# 철망 바깥 비탈에서 올라온 덤불
func thicket() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 118
	var spots: Array[Transform3D] = []
	for i in range(3,RIM.size()-4):
		var a: Vector2 = RIM[i]
		var c: Vector2 = RIM[i+1]
		var u := (c-a).normalized()
		var out := Vector2(-u.y,u.x)
		if out.y>0.:
			out = -out
		var full: float = [.9,.7,1.,1.,.8,1.,.9,.55,.35][mini(i-3,8)]
		for k in ceili(a.distance_to(c)*16.*full):
			var away := rng.randf_range(.22,1.35)
			var p := a.lerp(c,rng.randf())+out*away
			var road := foot_y(clampf((p.x-321.)*1.13+13.4,13.,line_at[-1]))
			var y := road+rng.randf_range(-1.1,.72)*(1. if away<.7 else .8)
			var tilt := Basis(Vector3(u.x,0,-u.y),rng.randf_range(-.5,.5))
			spots.append(Transform3D(tilt*Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.8,1.35)),Vector3(p.x,y,-p.y)))
	plant(spots,"LaneThicket")

func plant(spots: Array[Transform3D],title: String) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = HareBorder.new().build(false,false)
	batch.instance_count = spots.size()
	for i in spots.size():
		batch.set_instance_transform(i,spots[i])
	var node := MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = batch
	node.visibility_range_end = 120.
	add_child(node)

# 석축 위로 늘어진 담쟁이와 철망을 넘은 덩굴
func vines() -> void:
	var ivy := preload("res://world/nature/BankPlants.gd").new()
	ivy.name = "LaneIvy"
	add_child(ivy)
	ivy.leaves.rng.seed = 1180
	var rng: RandomNumberGenerator = ivy.leaves.rng
	for item: Array in [[15.4,1.0,.45],[16.9,.8,.30],[18.9,.35,1.25],[21.0,1.3,.40],[23.6,.9,.55],[25.6,1.2,.35]]:
		for i in ceili(float(item[1])/.09):
			var t := (i+.5)/ceili(float(item[1])/.09)
			var s: float = item[0]+(t-.5)*float(item[1])
			var at: Array = along_wall(s)
			var n := Vector3(at[1].x,0,-at[1].y)
			var turn := Basis(Vector3.UP.cross(n).normalized(),Vector3.UP,n)
			ivy.tendril(ivy,on_stone(Vector2(s,stone_top(s)+.02),.03),float(item[2])*(.35+.65*sin(PI*t))*rng.randf_range(.5,1.2),rng.randf()*TAU,true,turn)
	# 철망: 길 바깥에서 기어올라 윗줄을 넘는다.
	for i in range(3,RIM.size()-5):
		var a: Vector2 = RIM[i]
		var c: Vector2 = RIM[i+1]
		var u := Vector3(c.x-a.x,0,-(c.y-a.y)).normalized()
		var road := u.cross(Vector3.UP)
		var full := .85 if i in [4,5,6,8,9] else .45
		for k in 15:
			if rng.randf()>full:
				continue
			var p := a.lerp(c,(k+rng.randf())/15.)
			var y: float = ground.call(Vector2(p.x,-p.y)-Vector2(-road.x,-road.z)*.35)
			if not is_finite(y):
				continue
			var way := road if rng.randf()<.35 else -road
			var turn := Basis(Vector3.UP.cross(way).normalized(),Vector3.UP,way)
			ivy.tendril(ivy,Vector3(p.x,y+rng.randf_range(.75,1.12),-p.y)+way*.03,rng.randf_range(.35,.95),rng.randf()*TAU,true,turn)
	ivy.finish_bank()

# 담 윗면에서 흘러내린 물때와 바닥에 닿는 자리의 때
func traces(height: Callable) -> void:
	marks = HareMarks.new(109)
	marks.name = "GableMarks"
	marks.ground = height
	add_child(marks)
	gable_frame()
	var out := wall.basis.z
	for item: Array in [[.98,1.05,.5],[2.05,1.15,.55]]:
		marks.put("drip",wall*Vector3(item[0],18.74,.185),out,Vector2(.34,float(item[1])),item[2])
	marks.strip("cap",PackedVector3Array([wall*Vector3(.0,20.20,.178),wall*Vector3(4.13,21.78,.178),wall*Vector3(8.2,20.20,.178)]),out,.55,.55)
	world_frame()
	# 붉은 녹물이 난간 지주에서 턱으로 번졌다.
	for i in range(3,WEST.size()-1):
		var p: Vector2 = WEST[i]
		var y: float = lane_y(p.y)+.078
		marks.put("stain",Vector3(p.x-.06,y,-p.y),Vector3.UP,Vector2(.30,.24),.55,dice.randf()*TAU,Color("7a4a30"))
	marks.finish()
