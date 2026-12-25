extends "res://world/districts/east/ShopKit.gd"
## 선로 맞은편 세 칸(B2430)의 위층과 지붕, 샛길 쪽 박공벽.
## 사진(N282 H180·H225, N303 H135·H180, N298 H180)에서 옮겼고, 안쪽 깊이와 지붕 뒷면은 추정이다.
## 구운 지붕과 박공벽은 tools/world/track_upper.py가 걷는다. 좌표는 TrackShops.gd와 같다.
# 위층 전체를 사진의 처마 높이로 올린 만큼(N282 H180·H225)
const UP := .55
const SPLIT := 7.18
const END := 13.66
const RIDGE := Vector2(-4.30,8.02)
const EAVE := Vector2(.60,5.86)
const REAR := Vector2(-9.05,5.90)
const TILE := Color(.205,.215,.232)
const DUST := "8f877a"
const TIN := "4b2a25"

var marks: HareMarks
var tiler: Node3D

func stand(cement: Texture2D,wood: Texture2D) -> void:
	grain = cement
	timber = wood
	load_type()
	scans = MOUTH_SCANS.merged({"coat": ["spray_mortar",.42,.25,.7]})
	marks = HareMarks.new(2430)
	marks.name = "UpperMarks"
	add_child(marks)
	begin(2430)
	wall = Transform3D(Basis.IDENTITY,Vector3.UP*UP)
	front_bay()
	brown_bay()
	ridge_course()
	vent()
	aerial()
	filler()
	done("TrackUpper_",120.)
	gable()
	done("TrackGable_",120.)
	wall = Transform3D.IDENTITY
	kawara()
	stains()
	marks.finish()

# 기와 자리. 앞뒤 두 면과 용마루 위의 짧은 환기 지붕.
func kawara() -> void:
	tiler = preload("res://world/districts/east/ShrineLane.gd").new()
	add_child(tiler)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0 := -.36
	var wide := SPLIT+.20-x0
	var front := Vector3(0,EAVE.y-RIDGE.y,EAVE.x-RIDGE.x)
	var back := Vector3(0,REAR.y-RIDGE.y,REAR.x-RIDGE.x)
	tiler.pantiles(tool,Vector3(x0,RIDGE.y,RIDGE.x),Vector3.RIGHT,front.normalized(),wide,front.length(),8,PackedVector2Array(),TILE,.72,.30)
	tiler.pantiles(tool,Vector3(x0+wide,RIDGE.y,RIDGE.x),Vector3.LEFT,back.normalized(),wide,back.length(),5,PackedVector2Array(),TILE,.72,.30)
	for side: float in [1.,-1.]:
		var lean := Vector3(0,-.40,side).normalized()
		tiler.pantiles(tool,Vector3(3.30 if side>0. else 6.95,8.60,RIDGE.x),Vector3.RIGHT*side,lean,3.65,.70,8,PackedVector2Array(),TILE.darkened(.12),.72,.26)
	tiler.tiled(tool,"UpperKawara",.94)
	# 이 비 기와는 볕에 번들거리지 않는다. 멀리서 흰 점으로 튀는 것도 막는다.
	var clay := (tiler.get_child(-1) as MeshInstance3D).material_override as StandardMaterial3D
	clay.metallic_specular = .18
	tiler.position.y = UP

func lay(t: float,rise := 0.) -> Vector2:
	var p := RIDGE.lerp(EAVE,t)
	return Vector2(p.x,p.y+rise)

# 용마루의 켜쌓기, 박공 끝의 내림 기와, 처마 밑의 회벽 띠.
func ridge_course() -> void:
	var long := SPLIT+.62
	var mid := long*.5-.38
	for i in 4:
		solid("plain",mid,RIDGE.y+.05+i*.047,RIDGE.x,long-.02*i,.041,.36-.035*i,"3b3d41" if i%2 else "44464a",.006)
	pipe([Vector3(-.40,RIDGE.y+.25,RIDGE.x),Vector3(SPLIT+.24,RIDGE.y+.25,RIDGE.x)],.082,"3d4045","plain",12)
	for x: float in [-.41,SPLIT+.25]:
		solid("plain",x,RIDGE.y+.17,RIDGE.x,.07,.42,.42,"393b3f",.03)
		solid("plain",x,RIDGE.y+.43,RIDGE.x,.06,.16,.20,"393b3f",.03)
	# 박공 끝과 지붕 한가운데를 타고 내려오는 둥근 기와 줄
	for x: float in [-.33,3.62,SPLIT+.15]:
		var base := .05 if x>3. and x<4. else .03
		for i in 17:
			var a := lay(i/17.,base+.055)
			var c := lay((i+1.05)/17.,base+.038)
			pipe([Vector3(x,a.y,a.x),Vector3(x,c.y,c.x)],.066,["3e4146","45484d","393b40"][dice.randi()%3],"plain",10)
		var foot := lay(1.,base+.05)
		solid("plain",x,foot.y,foot.x+.01,.17,.20,.05,"35373b",.03)
	# 박공널과 처마널
	for x: float in [-.37,SPLIT+.19]:
		for pair: Array in [[RIDGE,EAVE],[RIDGE,REAR]]:
			var a: Vector2 = pair[0]
			var c: Vector2 = pair[1]
			var m := (a+c)*.5
			var tilt := Basis(Vector3.RIGHT,-atan2(c.y-a.y,c.x-a.x)) if c.x>a.x else Basis(Vector3.RIGHT,atan2(c.y-a.y,a.x-c.x))
			solid("wood",x,m.y-.13,m.x,.035,.19,a.distance_to(c),"4b4038",.006,tilt)
	var run := SPLIT+.52
	var cx := run*.5-.36
	solid("wood",cx,EAVE.y-.05,EAVE.x-.02,run,.10,.04,"4e443b",.006)
	solid("wood",cx,REAR.y-.05,REAR.x+.02,run,.10,.04,"4e443b",.006)
	# 앞처마 밑면은 흙벽처럼 바른 비스듬한 면이다.
	patch("coat",Vector3(-.36,5.52,-.10),Vector3(run,0,0),Vector3(0,.24,.68),Color(DUST).darkened(.10),.35)
	# 양옆은 판을 서까래 밑에 대었다.
	for x: float in [-.35,SPLIT-.12]:
		patch("wood",Vector3(x,REAR.y-.10,REAR.x),Vector3(.32,0,0),Vector3(0,RIDGE.y-REAR.y,RIDGE.x-REAR.x),Color("463c34"),.5)
		patch("wood",Vector3(x,RIDGE.y-.10,RIDGE.x),Vector3(.32,0,0),Vector3(0,EAVE.y-RIDGE.y,EAVE.x-RIDGE.x),Color("463c34"),.5)
	# 뒤 처마 밑과 서쪽 박공의 삼각 벽
	solid("wood",cx,REAR.y-.02,-8.73,run,.03,.62,"40372f",.004)
	for i in 16:
		var z := -8.44+i*.528
		var high := roof_at(z+.264)-.06
		if high>6.05:
			patch("coat",Vector3(SPLIT-.02,6.0,z+.528),Vector3(0,0,-.528),Vector3(0,high-6.0,0),Color(DUST),.5)
	# 물받이와 이음매 자리의 두 선홈통
	pipe([Vector3(-.38,EAVE.y-.13,EAVE.x+.07),Vector3(SPLIT+.2,EAVE.y-.18,EAVE.x+.07)],.050,"605a52","tin",10)
	for i in 9:
		solid("steel",-.2+i*.9,EAVE.y-.14,EAVE.x+.04,.018,.11,.10,"4a4640",.003)
	pipe([Vector3(SPLIT-.03,EAVE.y-.18,EAVE.x+.07),Vector3(SPLIT-.03,EAVE.y-.42,EAVE.x-.05),Vector3(SPLIT-.03,5.18,.02),Vector3(SPLIT-.03,3.7,.02)],.036,"a39c8d","tin",10)

func roof_at(z: float) -> float:
	if z>RIDGE.x:
		return lerpf(RIDGE.y,EAVE.y,(z-RIDGE.x)/(EAVE.x-RIDGE.x))
	return lerpf(RIDGE.y,REAR.y,(z-RIDGE.x)/(REAR.x-RIDGE.x))

func vent() -> void:
	# 용마루 위로 한 단 올라온 환기 지붕. 옆은 살창이다.
	solid("wood",5.12,8.20,RIDGE.x,3.30,.42,.62,"2c2723",.01)
	for side: float in [-1.,1.]:
		for i in 28:
			solid("wood",3.58+i*.114,8.22,RIDGE.x+side*.322,.030,.32,.022,"544a40",.003)
		solid("wood",5.12,8.06,RIDGE.x+side*.33,3.34,.05,.04,"4b4138",.004)
		solid("wood",5.12,8.29,RIDGE.x+side*.63,3.62,.045,.03,"4b4138",.004)
	for i in 2:
		solid("plain",5.12,8.62+i*.045,RIDGE.x,3.70-.03*i,.040,.26-.04*i,"414348",.006)
	pipe([Vector3(3.26,8.72,RIDGE.x),Vector3(6.98,8.72,RIDGE.x)],.066,"3a3d42","plain",12)

func aerial() -> void:
	var foot := Vector3(3.05,8.1,-4.55)
	pipe([foot,foot+Vector3.UP*1.75],.016,"77756f","steel",8)
	for q: Vector3 in [Vector3(-.9,.25,-.6),Vector3(.8,.20,-.5),Vector3(-.1,-.1,1.)]:
		pipe([foot+Vector3.UP*1.2,foot+Vector3(q.x,q.y-.35,q.z)],.004,"55534e","steel",5)
	for item: Array in [[1.68,.72,9],[1.32,.95,6]]:
		var y: float = foot.y+item[0]
		solid("steel",foot.x+.18,y,foot.z,item[1],.012,.012,"8a8881",.002)
		for i: int in item[2]:
			solid("steel",foot.x+.18-item[1]*.5+item[1]*i/(item[2]-1.),y+.012,foot.z,.007,.007,.40-.016*i,"8a8881",.001)

# 구운 벽 위끝과 새 지붕 사이를 막는 띠
func filler() -> void:
	solid("wood",3.55,5.72,-8.42,7.3,.62,.08,"4a433b",.004)
	solid("tin",(SPLIT+END)*.5,5.78,-8.42,END-SPLIT+.1,.72,.08,"54504a",.004)
	solid("tin",END-.02,5.90,-4.3,.06,1.0,8.4,"5a4a42",.004)
	solid("tin",END+.70,6.10,-4.3,1.4,.05,8.6,"4d4843",.004)

# 동쪽 칸 2층. 바랜 함석, 덧문을 반쯤 민 어두운 창, 젖빛 유리창이 차례로 있다.
func front_bay() -> void:
	ledge(-.1,SPLIT,5.55,.9,.5)
	ledge(1.35,3.62,4.52,.6,.5)
	ledge(4.55,6.35,4.45,.6,.6)
	shade(-.1,SPLIT,5.62,.75,.42)
	var hole := [[1.45,3.52,4.58,5.42],[4.65,6.25,4.52,5.36]]
	wavy([-.10,1.36,3.00,5.60],-.085,"8a877c",.032,.0045)
	plaster("coat",[1.36,SPLIT,3.00,5.60],-.10,"978e80",hole)
	for x: float in [1.36,3.60,4.52,6.40,7.08]:
		solid("wood",x,4.58,-.085,.085,2.06,.05,"5a4d41",.006)
	solid("wood",3.5,5.50,-.08,7.2,.075,.055,"564a3f",.006)
	solid("wood",-.075,4.6,-.075,.075,2.1,.09,"54483d",.006)
	# 어두운 창
	solid("plain",2.485,5.0,-.22,2.05,.84,.02,"171614",.002)
	for y: float in [4.565,5.435]:
		solid("wood",2.485,y,-.07,2.16,.042,.12,"4c4036",.004)
	for x: float in [1.43,3.54]:
		solid("wood",x,5.0,-.07,.045,.87,.12,"4c4036",.004)
	solid("wood",1.98,5.0,-.055,.98,.82,.022,"6b5f52",.004)
	for i in 5:
		solid("wood",1.59+i*.195,5.0,-.040,.020,.80,.014,"5b5045",.003)
	pane(3.01,5.0,-.11,.98,.80)
	solid("wood",2.52,5.0,-.09,.035,.82,.028,"4a3f35",.004)
	# 젖빛 유리창과 낮은 쇠 난간
	solid("plain",5.45,4.94,-.17,1.58,.82,.02,"a7a596",.002)
	frame(5.45,4.94,-.10,1.58,.82,[.25,.5,.75],"5b4c3f","wood",.034,[.52])
	for y: float in [4.42,4.60,4.76]:
		pipe([Vector3(4.50,y,.10),Vector3(6.40,y,.10)],.009,"5e4335","tin",7)
	for i in 5:
		solid("tin",4.52+i*.465,4.58,.10,.014,.42,.014,"5e4335",.002)
	for x: float in [4.52,6.38]:
		pipe([Vector3(x,4.42,.10),Vector3(x,4.42,-.09)],.008,"5e4335","tin",6)
	# 창 옆으로 늘어진 전선과 계량기 함
	pipe([Vector3(.32,5.46,-.04),Vector3(.58,5.05,.0),Vector3(1.05,4.86,.0),Vector3(1.38,5.02,-.03),Vector3(1.42,5.46,-.03)],.009,"2a2927","plain",6)
	pipe([Vector3(.32,5.46,-.05),Vector3(.32,3.7,-.05)],.013,"6f6b62","plain",7)
	solid("steel",.62,4.40,-.03,.26,.34,.11,"8d8a7f",.012)
	for i in 3:
		var y := 5.18-.12*i
		solid("bare",-.13,y+.1,.06,.05,.07,.05,"d9d5c8",.014)

# 가운데 칸의 짙은 밤색 함석 앞면. 맨 위에 두꺼운 돌림띠가 있다.
func brown_bay() -> void:
	var mid := (SPLIT+END)*.5+.03
	var wide := END-SPLIT-.06
	ledge(SPLIT,END,6.02,1.1,.7)
	ledge(8.55,12.45,4.55,.5,.6)
	shade(SPLIT,END,6.02,.5,.4)
	shade(8.5,12.5,5.55,.95,.55)
	var hole := [8.62,12.38,4.55,5.46]
	var seams := [SPLIT+.03,8.05,8.62,9.56,10.50,11.44,12.38,12.99,END-.03]
	for i in seams.size()-1:
		var a: float = seams[i]
		var c: float = seams[i+1]
		for part: Array in ([[3.00,4.55],[5.46,6.04]] if a>=8.6 and c<=12.4 else [[3.00,4.86],[4.86,6.04]]):
			var tint := Color(TIN).lightened(dice.randf_range(0.,.07)).to_html(false)
			solid("tin",(a+c)*.5,(part[0]+part[1])*.5,dice.randf_range(-.002,.003),c-a-.004,part[1]-part[0]-.004,.026,tint,.003)
		solid("tin",a,4.8,.020,.034,2.5,.022,"3d211d",.005)
	# 돌림띠
	solid("tin",mid,6.22,.06,wide+.06,.36,.18,"54302a",.012)
	solid("tin",mid,6.415,.085,wide+.14,.045,.26,"3a221f",.008)
	solid("tin",mid,6.035,.07,wide+.10,.035,.20,"3f2420",.006)
	for i in 8:
		solid("tin",SPLIT+.4+i*.81,6.22,.153,.018,.35,.012,"41241f",.003)
	# 뒤로 눕는 함석 지붕. 돌림띠 뒤라 길에서는 끝만 보인다.
	var from := Vector3(SPLIT-.02,6.33,-.02)
	patch("tin",from+Vector3(0,0,0),Vector3(END-SPLIT+1.35,0,0),Vector3(0,-.20,-8.75),Color("55504a"),1.2)
	for i in 14:
		solid("tin",SPLIT+.25+i*.55,6.245,-4.4,.035,.035,8.75,"4d4843",.004,Basis(Vector3.RIGHT,-.0228))
	# 물린 창. 젖빛 유리에 녹슨 난간과 천이 뜯긴 차양 틀이 남았다.
	solid("plain",10.5,5.0,-.30,3.8,.95,.02,"1a1614",.002)
	for y: float in [4.54,5.47]:
		solid("tin",10.5,y,-.13,3.80,.03,.30,"3a231f",.004)
	for x: float in [8.61,12.39]:
		solid("tin",x,5.0,-.13,.03,.95,.30,"3a231f",.004)
	solid("plain",9.55,4.98,-.235,1.70,.80,.015,"b8b4a4",.002)
	solid("plain",11.45,4.98,-.235,1.70,.80,.015,"78776f",.002)
	frame(9.55,4.99,-.18,1.72,.82,[.33,.66],"4c4038","wood",.034,[.5])
	frame(11.45,4.99,-.18,1.72,.82,[.33,.66],"4c4038","wood",.034,[.5])
	for y: float in [4.50,4.68,4.86]:
		pipe([Vector3(8.45,y,.26),Vector3(12.55,y,.26)],.012,"6e4a37","tin",7)
	for i in 8:
		var x := 8.45+i*.5857
		solid("tin",x,4.68,.26,.018,.44,.018,"6e4a37",.003)
		if i%2==0:
			pipe([Vector3(x,4.50,.26),Vector3(x,4.50,.01)],.010,"6e4a37","tin",6)
	for x: float in [8.5,9.83,11.17,12.5]:
		pipe([Vector3(x,5.66,.02),Vector3(x,5.38,.62),Vector3(x,5.42,.02)],.010,"5d3f31","tin",6,.02)
	pipe([Vector3(8.5,5.38,.62),Vector3(12.5,5.36,.62)],.012,"5d3f31","tin",7)
	pipe([Vector3(8.5,5.52,.32),Vector3(12.5,5.51,.32)],.009,"5d3f31","tin",7)
	for item: Array in [[8.52,.52],[9.9,.34],[11.2,.75]]:
		patch("cloth",Vector3(item[0],5.39,.61),Vector3(item[1],.02,.0),Vector3(0,.27,-.58),Color("6a4a3c"),.2)
	# 두 집 이음매의 흰 관과 짧은 굽은 관
	pipe([Vector3(SPLIT+.13,6.0,.10),Vector3(SPLIT+.13,3.7,.10)],.034,"b9b4a8","plain",10)
	pipe([Vector3(SPLIT+.44,3.7,.11),Vector3(SPLIT+.44,4.62,.11),Vector3(SPLIT+.56,4.70,.02)],.030,"c6c1b5","plain",10)
	for y: float in [4.15,5.0,5.8]:
		solid("steel",SPLIT+.13,y,.08,.10,.022,.09,"77716a",.004)

# 샛길 쪽 박공벽. 위는 세로 널, 어깨 높이의 함석 이음 아래로는 골함석이다.
func gable() -> void:
	wall = Transform3D(Basis(Vector3(0,0,1),Vector3.UP,Vector3(-1,0,0)),Vector3(0,0,-8.46))
	var long := 8.46
	begin(2431)
	ledge(0,long,3.06,.8,.6)
	ledge(0,long,8.,3.2,.45)
	shade(0,long,3.0,.35,.4)
	var x := 0.
	while x<long-.01:
		var stop := minf(long,x+dice.randf_range(.195,.235))
		var top := minf(roof_at(x-8.46),roof_at(stop-8.46))-.05+UP
		var y := 3.05
		var tone := dice.randf_range(-.07,.07)
		while y<top-.01:
			var next := minf(top,y+dice.randf_range(1.5,2.7))
			if top-next<.4:
				next = top
			var hue := Color("57544e").lightened(maxf(0.,tone+dice.randf_range(-.02,.03))).darkened(maxf(0.,-tone))
			solid("wood",(x+stop)*.5,(y+next)*.5,.062+dice.randf_range(-.003,.003),stop-x-.006,next-y-.003,.022,hue.to_html(false),.003)
			y = next
		x = stop
	solid("plain",long*.5,4.75,.030,long,3.4,.02,"26221e",.002)
	# 함석 이음의 물끊기와 아래 골함석
	solid("tin",long*.5,3.045,.085,long+.04,.05,.09,"77736a",.008)
	solid("tin",long*.5,3.00,.060,long,.06,.03,"5c5851",.004)
	var sheet := 0.
	while sheet<long-.05:
		var stop := minf(long,sheet+.80)
		var low := 1.52 if int(sheet/.8)%2 else 1.40
		for part: Array in [[.12,low+.04],[low,3.0]]:
			var tint: String = ["4f4c47","585349","49463f","5a5046"][dice.randi()%4]
			wavy([sheet,stop+.03 if stop<long else long,part[0],part[1]],.040+(.006 if part[0]>1. else 0.)+(.003 if int(sheet/.8)%2 else 0.),tint,.076,.009)
		sheet = stop
	solid("cast",long*.5,.06,.05,long,.24,.10,"77746b",.012)
	# 앞 모서리의 판과 두 줄 홈통, 가로지르는 가는 관
	solid("wood",long+.02,4.75,.045,.09,3.5,.09,"4c453d",.006)
	solid("tin",long+.02,1.55,.045,.09,2.9,.09,"625c52",.006)
	pipe([Vector3(long-.14,5.72+UP,.42),Vector3(long-.14,5.50+UP,.12),Vector3(long-.14,.15,.12)],.034,"5e5850","tin",10)
	for y: float in [.7,1.9,3.3,4.6]:
		solid("steel",long-.14,y,.10,.09,.020,.08,"4b4740",.004)
	pipe([Vector3(long-.30,2.74,.075),Vector3(2.2,2.66,.075),Vector3(2.2,.3,.075)],.014,"8b877c","plain",8)
	for i in 6:
		solid("steel",2.6+i*1.05,2.70,.070,.03,.045,.03,"5c5850",.003)

# 물때와 녹
func stains() -> void:
	var out := Vector3(0,0,1)
	for item: Array in [[.4,5.0,.7,1.0],[4.05,4.9,.5,.8],[6.75,4.8,.5,1.0]]:
		marks.put("stain",Vector3(item[0],item[1],-.08),out,Vector2(item[2],item[3]),.55)
	for x: float in [8.3,9.1,10.7,12.2,13.1]:
		marks.put("rust",Vector3(x,5.75,.03),out,Vector2(.5,.8),.55)
	var side := Vector3(-1,0,0)
	for z: float in [-7.4,-5.6,-3.9,-2.2,-.8]:
		marks.put("stain",Vector3(-.085,5.0+.5*sin(z*3.),z),side,Vector2(1.2,2.0),.42)
		marks.put("rust",Vector3(-.075,2.4,z+.5),side,Vector2(.6,1.1),.6)
