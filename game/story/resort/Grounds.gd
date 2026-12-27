class_name HareResortGrounds extends HareResortFurniture
## 아래 마당: 유리 지붕을 씌운 온수 수영장, 구근 심는 정원, 바다로 내려가는 계단과 모래밭
const Y := HareResort.KIDS
const WATER := Y-.12
const DEEP := Y-1.2
## 유리집의 네 벽
const WEST := -14.
const EAST := 16.
const NEAR := 6.1
const FAR := 24.4
## 정원에서 할아버지가 앉은 자리. 조작 없는 장면(bulb/Bulb.tscn)도 이 자리에서 열린다.
const BULB := Vector3(-19.6,Y,16.4)
const TAGS := [["3월",2],["5월",4],["8월",3],["11월",3]]
## 모래밭의 불꽃놀이 자리
const SHORE := Vector3(0,-16.13,54.)
var indoor: Array[Light3D] = []

func _ready() -> void:
	dice.seed = 77
	glasshouse()
	pool()
	loungers()
	garden()
	beach()
	pour_all()
	for x: float in [-9.,1.,11.]:
		indoor.append(lamp(Vector3(x,Y+3.6,15.),11.,1.1,Color(1.,.86,.66)))
	indoor.append(lamp(Vector3(1.,Y-.8,16.),9.,.9,Color(.35,.85,.9)))

func evening(on: bool) -> void:
	for one in indoor:
		one.visible = on

# --- 유리집 ---

func roof_y(z: float) -> float:
	return lerpf(Y+5.3,Y+3.5,(z-NEAR)/(FAR-NEAR))

func glasshouse() -> void:
	var white := Color(1.05,1.05,1.02)
	var ribs := 11
	for i in ribs:
		var x := lerpf(WEST,EAST,i/float(ribs-1))
		# 기둥 밑동은 녹이 올라왔다.
		box("white",Vector3(x-.06,Y,FAR-.12),Vector3(x+.06,roof_y(FAR),FAR),white)
		box("white",Vector3(x-.065,Y,FAR-.125),Vector3(x+.065,Y+.16,FAR+.005),Color(.62,.36,.2),false)
		beam(Vector3(x,roof_y(NEAR),NEAR),Vector3(x,roof_y(FAR),FAR),.09,white)
		if i<ribs-1:
			var next := lerpf(WEST,EAST,(i+1)/float(ribs-1))
			beam(Vector3((x+next)*.5,roof_y(NEAR),NEAR),Vector3((x+next)*.5,roof_y(FAR),FAR),.03,white)
			beam(Vector3(x,Y+2.2,FAR-.05),Vector3(next,Y+2.2,FAR-.05),.05,white)
			# 몇 장은 갈아 끼워 색이 다르다.
			var tint := Color(.72,.88,.9,.16) if i%4!=2 else Color(.8,.86,.74,.26)
			sheet_of(Vector3(x,roof_y(NEAR),NEAR),Vector3(next,roof_y(NEAR),NEAR),Vector3(next,roof_y(FAR),FAR),Vector3(x,roof_y(FAR),FAR),tint)
			sheet_of(Vector3(x,Y+.5,FAR),Vector3(next,Y+.5,FAR),Vector3(next,roof_y(FAR),FAR),Vector3(x,roof_y(FAR),FAR),tint)
	for k in 5:
		var z := lerpf(NEAR,FAR,k/4.)
		beam(Vector3(WEST,roof_y(z),z),Vector3(EAST,roof_y(z),z),.06,white)
	# 파란 타일 밑단
	box("tile",Vector3(WEST,Y,FAR-.16),Vector3(EAST,Y+.5,FAR+.05),Color(.35,.6,.72))
	for x: float in [WEST,EAST]:
		var gap := Vector2(9.,10.8) if x==WEST else Vector2(90,91)
		for z: Vector2 in [Vector2(NEAR,gap.x),Vector2(gap.y,FAR)] if x==WEST else [Vector2(NEAR,FAR)]:
			box("tile",Vector3(x-.08,Y,z.x),Vector3(x+.08,Y+.5,z.y),Color(.35,.6,.72))
			block("tile",Vector3(x-.05,Y+.5,z.x),Vector3(x+.05,Y+3.4,z.y))
		var z := NEAR
		while z<FAR-.1:
			var next := minf(z+1.83,FAR)
			if not (x==WEST and z>8.8 and z<10.6 and false):
				box("white",Vector3(x-.05,Y+(.0 if x==EAST or z<8.9 or z>10.9 else 2.2),z-.04),Vector3(x+.05,roof_y(z),z+.04),white,false)
				var low := Y+.5 if not (x==WEST and z>7.9 and z<10.8) else Y+2.2
				sheet_of(Vector3(x,low,z),Vector3(x,low,next),Vector3(x,roof_y(next),next),Vector3(x,roof_y(z),z),Color(.72,.88,.9,.16))
			z = next
	# 정원으로 나가는 문틀과 글씨
	for z: float in [9.,10.8]:
		box("white",Vector3(WEST-.08,Y,z-.05),Vector3(WEST+.08,Y+2.25,z+.05),white)
	box("white",Vector3(WEST-.08,Y+2.15,9.),Vector3(WEST+.08,Y+2.3,10.8),white)
	plate(turned(Vector3(WEST+.1,Y+2.55,9.9),90),Vector2(1.,.3),Color(.2,.34,.22),Color(.95,.93,.85),[["庭園",.2,.15]])

func beam(a: Vector3,b: Vector3,r: float,tint: Color) -> void:
	var way := (b-a).normalized()
	var side := way.cross(Vector3.UP).normalized()*r
	var up := side.cross(way).normalized()*r
	var p := [a-side-up,a+side-up,a+side+up,a-side+up,b-side-up,b+side-up,b+side+up,b-side+up]
	for f: Array in [[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]]:
		quad("white",p[f[0]],p[f[1]],p[f[2]],p[f[3]],tint,false,(a+b)*.5)

func sheet_of(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	made.set_normal((b-a).cross(c-a).normalized())
	for p: Vector3 in [a,b,c,a,c,d]:
		made.add_vertex(p)
	show_mesh(made.commit(),glass(tint),Transform3D.IDENTITY,false)

# --- 수영장 ---

func pool() -> void:
	# 물에 잠긴 넓은 계단. 걸어서 들어간다.
	for i in 4:
		box("tile",Vector3(-10.+i*.55,DEEP,12.),Vector3(-10.+(i+1)*.55,Y-.3-i*.24,20.),Color(.75,.9,.95))
	# 둘레의 짙은 띠와 바닥 줄
	for z: float in [11.7,20.]:
		box("tile",Vector3(-10.3,Y,z),Vector3(12.3,Y+.035,z+.3),Color(.2,.45,.6))
	for x: float in [-10.3,12.]:
		box("tile",Vector3(x,Y,11.7),Vector3(x+.3,Y+.035,20.3),Color(.2,.45,.6))
	for z: float in [14.,16.,18.]:
		box("tile",Vector3(-6.,DEEP,z-.12),Vector3(11.4,DEEP+.008,z+.12),Color(.12,.25,.45),false)
	# 손잡이 사다리와 뛰어드는 단
	for z: float in [12.5,13.1]:
		var p := Vector3(11.9,Y,z)
		rod("steel",p+Vector3(.5,0,0),p+Vector3(.45,.75,0),.022)
		rod("steel",p+Vector3(.45,.75,0),p+Vector3(-.12,.78,0),.022)
		rod("steel",p+Vector3(-.12,.78,0),p+Vector3(-.14,-.9,0),.022)
	box("tile",Vector3(.3,Y,20.35),Vector3(1.7,Y+.34,21.1),Color(.95,.95,.9))
	box("dark",Vector3(.4,Y+.34,20.45),Vector3(1.6,Y+.352,21.),Color(3.,3.2,3.4),false)
	words("1",turned(Vector3(1.,Y+.17,20.345),180),.22,Color(.15,.3,.5))
	plate(turned(Vector3(1.,Y+2.75,NEAR+.16)),Vector2(2.6,.42),Color(.93,.95,.93),Color(.12,.3,.5),[["温水プール　水温 31℃",.19,.21]])
	plate(turned(Vector3(-4.6,Y+1.6,NEAR+.16)),Vector2(.9,.7),Color(.95,.94,.9),Color(.6,.15,.12),[["走らないでください",.075,.2],["飛び込み禁止",.085,.42]])
	ring(Vector3(5.6,WATER,17.6),.42,Color(.9,.3,.25))
	ring(Vector3(-2.6,WATER,18.4),.36,Color(.95,.75,.2))
	soft("plastic",turned(Vector3(7.8,WATER-.04,13.6),24),Vector3(-.95,0,-.36),Vector3(.95,.13,.36),.05,Color(.25,.6,.75))
	var basin := Node3D.new()
	basin.add_to_group("body_water")
	basin.set_meta("pool",AABB(Vector3(-10,DEEP,12),Vector3(22,WATER-DEEP,8)))
	add_child(basin)

func ring(at: Vector3,r: float,tint: Color) -> void:
	var sides := 10
	for i in sides:
		var a := i*TAU/sides
		var b := (i+1)*TAU/sides
		rod("plastic",at+Vector3(cos(a),0,sin(a))*r,at+Vector3(cos(b),0,sin(b))*r,.09,tint if i%2 else Color(.95,.95,.92))

func loungers() -> void:
	for i in 6:
		var x := -8.+i*3.6
		lounger(turned(Vector3(x,Y,9.2+.2*(i%2)),dice.randf_range(-8.,8.)),[Color(.85,.88,.86),Color(.3,.55,.62)][i%2])
		if i%2==0:
			low_table(turned(Vector3(x+1.5,Y,9.1)),Vector2(.5,.5))
			spun("glaze",turned(Vector3(x+1.5,Y+.39,9.1)),[Vector2(.02,0),Vector2(.035,.1),Vector2(0,.1)],Color(.95,.6,.2),6)
	for p: Vector3 in [Vector3(-13.,Y,7.2),Vector3(-13.,Y,23.3),Vector3(15.,Y,7.2),Vector3(15.,Y,23.3),Vector3(4.4,Y,23.4)]:
		palm(p,2.3,Color(.55,.36,.24))
	# 수건 선반
	box("veneer",Vector3(9.6,Y,6.25),Vector3(11.4,Y+1.5,6.7),Color.WHITE)
	for k in 3:
		for i in 5:
			soft("cloth",Transform3D(Basis.IDENTITY,Vector3(9.8+i*.34,Y+.12+k*.46,6.72)),Vector3(-.13,0,-.3),Vector3(.13,.2+dice.randf()*.1,.06),.03,Color(.93,.92,.88) if (i+k)%4 else Color(.45,.68,.72))

func lounger(at: Transform3D,tint: Color) -> void:
	soft("cloth",at,Vector3(-.32,.3,-.2),Vector3(.32,.38,1.15),.03,tint)
	soft("cloth",at*Transform3D(Basis(Vector3.RIGHT,.75),Vector3(0,.32,-.2)),Vector3(-.32,0,-.75),Vector3(.32,.08,0),.03,tint)
	for x: float in [-.33,.33]:
		rod("steel",at*Vector3(x,.3,-.2),at*Vector3(x,.3,1.15),.018)
		for z: float in [-.1,1.]:
			rod("steel",at*Vector3(x,0,z),at*Vector3(x,.3,z),.018)
	lump(at,Vector3(-.33,0,-.75),Vector3(.33,.36,1.15),"mat")

# --- 정원 ---

func garden() -> void:
	var low := Vector3(-33.,Y,7.4)
	box("grass",low,Vector3(-14.6,Y+.02,24.6),Color(1.1,1.1,1.),false)
	# 디딤돌
	var way := [Vector3(-15.,Y,9.9),Vector3(-16.1,Y,10.4),Vector3(-17.1,Y,11.2),Vector3(-17.9,Y,12.2),Vector3(-18.3,Y,13.4),Vector3(-19.4,Y,16.2),Vector3(-20.7,Y,16.9),Vector3(-22.,Y,17.2),Vector3(-23.4,Y,17.)]
	for p: Vector3 in way:
		spun("stone",turned(p,dice.randf()*90.),[Vector2(.46,0),Vector2(.42,.045),Vector2(0,.05)],Color.WHITE*dice.randf_range(.8,1.),7)
	# 구근을 심은 밭 네 두둑. 두둑마다 심은 달과 개수를 적은 이름표가 꽂혀 있다.
	for i in 4:
		var x := -28.4+i*2.6
		var a := Vector3(x,Y,12.6)
		box("darkstone",a-Vector3(.12,0,.12),a+Vector3(2.02,.16,3.12),Color(1.3,1.2,1.1))
		box("soil",a+Vector3(0,.14,0),a+Vector3(1.9,.2,3.),Color(1.2,1.05,.95),false)
		for k in TAGS[i][1]:
			var p := a+Vector3(.95,.2,.5+k*.68)
			if i<3:
				# 묻고 토닥인 자리. 앞의 둘은 벌써 싹이 났다.
				spun("soil",turned(p,k*40.),[Vector2(.3,0),Vector2(.2,.06),Vector2(0,.085)],Color(1.5,1.3,1.1),7)
				for s in (5 if i<2 else 0):
					rod("leaf",p+Vector3(.03*s-.06,.06,.0),p+Vector3(.09*s-.18,.2+.05*(s%2),.04*(s%3)),.012,Color(.35,.55,.2),4)
			else:
				# 아직 비어 있는 구덩이 셋
				spun("dark",turned(p-Vector3(0,.0,0),k*40.),[Vector2(.0,.006),Vector2(.24,.012)],Color(.8,.6,.5),8)
				spun("soil",turned(p,k*30.),[Vector2(.23,.01),Vector2(.3,.07),Vector2(.4,.0)],Color(1.5,1.3,1.1),8)
		rod("wood",a+Vector3(.95,.1,-.02),a+Vector3(.95,.72,-.02),.016,Color(1.4,1.3,1.1))
		plate(turned(a+Vector3(.95,.74,-.04),180),Vector2(.46,.24),Color(.95,.93,.86),Color(.15,.15,.15),[["%s   %d"%[String(TAGS[i][0]).replace("월","月"),TAGS[i][1]],.12,.12]])
	# 삽과 물뿌리개, 구근 바구니, 헛간
	var hut := Vector3(-31.6,Y,8.6)
	box("wood",hut-Vector3(1.1,0,.8),hut+Vector3(1.1,2.1,.8),Color(.8,.75,.68))
	for side: float in [-1.,1.]:
		quad("dark",hut+Vector3(side*1.35,2.,-1.05),hut+Vector3(side*1.35,2.,1.05),hut+Vector3(0,2.75,1.05),hut+Vector3(0,2.75,-1.05),Color(2.2,1.6,1.4),false,hut)
	box("dark",hut+Vector3(.2,0,.8),hut+Vector3(.95,1.9,.83),Color(2.,1.9,1.8),false)
	for i in 3:
		shovel(Vector3(-30.2+i*.24,Y,9.3),6.+i*3.)
	spun("steel",turned(BULB+Vector3(1.2,0,.7)),[Vector2(.13,0),Vector2(.14,.26),Vector2(.1,.28)],Color(.45,.62,.5),8)
	rod("steel",BULB+Vector3(1.32,.08,.7),BULB+Vector3(1.6,.3,.7),.02,Color(.45,.62,.5))
	spun("wood",turned(BULB+Vector3(-.1,.0,1.2)),[Vector2(.16,0),Vector2(.23,.16),Vector2(.2,.16)],Color(1.4,1.2,.9),8)
	for k in 7:
		spun("glaze",turned(BULB+Vector3(-.1+cos(k*2.4)*.03*k**.7,.13,1.2+sin(k*2.4)*.03*k**.7)),[Vector2(0,0),Vector2(.045,.03),Vector2(.02,.08),Vector2(0,.1)],Color(.62,.4,.22),6)
	# 가지런히 깎은 산울타리와 긴 의자, 돌등
	for i in 12:
		var x := -32.6+i*1.5
		soft("leaf",turned(Vector3(x,Y,24.2),0),Vector3(-.74,0,-.4),Vector3(.74,1.05+.06*(i%3),.4),.12,Color(.16,.27,.12)*dice.randf_range(.9,1.15))
	for i in 5:
		soft("leaf",turned(Vector3(-33.,Y,11.5+i*2.6),90),Vector3(-1.28,0,-.4),Vector3(1.28,1.1,.4),.12,Color(.16,.27,.12)*dice.randf_range(.9,1.15))
	bench(turned(Vector3(-21.6,Y,20.6),180),1.7,Color(.5,.38,.28))
	lantern(Vector3(-17.2,Y,18.6))
	for p: Vector3 in [Vector3(-16.4,Y,22.2),Vector3(-26.,Y,21.6),Vector3(-31.,Y,19.8)]:
		maple(p,dice.randf_range(3.2,4.2))

func shovel(at: Vector3,lean: float) -> void:
	var turn := Transform3D(Basis(Vector3.RIGHT,deg_to_rad(-lean)),at)
	rod("wood",turn*Vector3(0,.3,0),turn*Vector3(0,1.15,0),.016,Color(1.2,1.1,.9))
	plank("steel",turn,Vector3(-.09,.0,-.01),Vector3(.09,.32,.01),Color(.7,.62,.55))
	rod("wood",turn*Vector3(-.07,1.16,0),turn*Vector3(.07,1.16,0),.014)

func lantern(at: Vector3) -> void:
	var home := Transform3D(Basis.IDENTITY,at)
	spun("stone",home,[Vector2(.3,0),Vector2(.28,.12),Vector2(.11,.2),Vector2(.1,.85),Vector2(.26,.95),Vector2(.27,1.02)],Color(.9,.92,.86),6)
	spun("dark",home,[Vector2(.17,1.02),Vector2(.17,1.28)],Color(1.5,1.4,1.2),6)
	spun("stone",home,[Vector2(.19,1.28),Vector2(.42,1.3),Vector2(.12,1.5),Vector2(.05,1.62),Vector2(0,1.66)],Color(.85,.88,.8),6)
	lump(home,Vector3(-.2,0,-.2),Vector3(.2,1.6,.2),"stone")

# 단풍이 든 나무. 잎 뭉치 여럿으로 층을 만든다.
func maple(at: Vector3,tall: float) -> void:
	var top := at+Vector3(.2,tall*.55,0)
	rod("wood",at,top,.15,Color(.6,.5,.45),6)
	for i in 7:
		var a := i*2.4
		var p := top+Vector3(cos(a)*tall*.2,tall*(.02+.05*(i%4)),sin(a)*tall*.2)
		rod("wood",top-Vector3(0,.3,0),p,.055,Color(.6,.5,.45),4)
		var r := tall*dice.randf_range(.14,.2)
		spun("leaf",turned(p,i*37.),[Vector2(0,-r*.35),Vector2(r*.8,-r*.2),Vector2(r,r*.1),Vector2(r*.5,r*.5),Vector2(0,r*.6)],Color(.72,.2,.08).lerp(Color(.85,.5,.12),dice.randf()),7)
	lump(turned(at),Vector3(-.12,0,-.12),Vector3(.12,2.,.12))
	for i in 14:
		var p := at+Vector3(dice.randf_range(-1.6,1.6),.03,dice.randf_range(-1.6,1.6))
		plank("leaf",turned(p,dice.randf()*90.),Vector3(-.05,0,-.04),Vector3(.05,.006,.04),Color(.75,.28,.1))

# --- 모래밭 ---

func beach() -> void:
	# 물가의 거품 줄과 젖은 모래
	var last := Vector3.INF
	for i in 33:
		var x := -60.+i*4.
		var p := Vector3(x,-16.56,60.4+.8*sin(i*1.1)+.4*sin(i*2.7))
		if last!=Vector3.INF:
			quad("white",last,p,p+Vector3(0,0,.35),last+Vector3(0,0,.35),Color(1.05,1.08,1.1),false)
			quad("sand",last-Vector3(0,-.13,2.),p-Vector3(0,-.13,2.),p+Vector3(0,.0,.1),last+Vector3(0,.0,.1),Color(.55,.53,.5),false)
		last = p
	# 떠내려온 나무, 밧줄 감긴 부표, 끌어올린 작은 배
	rod("wood",Vector3(-3.4,-16.1,55.6),Vector3(-.6,-16.12,56.4),.13,Color(1.5,1.4,1.3),6)
	rod("wood",Vector3(-2.2,-16.05,55.9),Vector3(-2.6,-15.6,55.2),.05,Color(1.5,1.4,1.3),5)
	spun("plastic",turned(Vector3(4.6,-16.2,56.6)),[Vector2(0,0),Vector2(.22,.1),Vector2(.24,.25),Vector2(.1,.44),Vector2(0,.46)],Color(.9,.4,.12),8)
	boat(turned(Vector3(8.4,-16.,53.6),62))
	# 먼 바다의 고깃배 불빛
	for i in 4:
		glow(Transform3D(Basis(Vector3.UP,PI),Vector3(-120.+i*75.,-14.6,330.+i*26.)),Vector2(1.6,1.1),Color(1.,.9,.6),2.4)
	# 물 담은 양동이와 불꽃 봉지
	spun("steel",turned(SHORE+Vector3(.95,-.02,.6)),[Vector2(.12,0),Vector2(.15,.26),Vector2(.135,.26),Vector2(.125,.2),Vector2(0,.2)],Color(.7,.75,.8),8)

func boat(at: Transform3D) -> void:
	var line := [[-1.9,.0,.55],[-1.2,.45,.42],[0.,.6,.38],[1.2,.52,.4],[1.7,.42,.46]]
	for i in line.size()-1:
		for side: float in [-1.,1.]:
			var a: Array = line[i]
			var b: Array = line[i+1]
			var home := at*Vector3((a[0]+b[0])*.5,.5,0)
			quad("wood",at*Vector3(a[0],a[2],a[1]*side),at*Vector3(b[0],b[2],b[1]*side),at*Vector3(b[0],0,b[1]*.55*side),at*Vector3(a[0],0,a[1]*.55*side),Color(.75,.85,.9),false,home)
	quad("wood",at*Vector3(1.7,.46,-.42),at*Vector3(1.7,.46,.42),at*Vector3(1.7,0,.23),at*Vector3(1.7,0,-.23),Color(.6,.7,.75),false,at.origin)
	plank("wood",at,Vector3(-.2,.26,-.5),Vector3(.06,.3,.5),Color(1.2,1.1,1.))
	plank("wood",at,Vector3(.9,.26,-.48),Vector3(1.14,.3,.48),Color(1.2,1.1,1.))
	lump(at,Vector3(-1.8,0,-.55),Vector3(1.7,.5,.55))
