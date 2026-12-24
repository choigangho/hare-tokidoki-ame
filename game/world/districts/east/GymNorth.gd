class_name HareGymNorth
extends "res://world/districts/east/ShopKit.gd"
## 체육관 북쪽 벽. N102 h135 사진에서 칸 나눔과 창 모양을 읽었다.
## 아래층은 큰 유리창, 가운데 층은 안으로 물러난 골강판과 작은 창, 위층은 앞으로 나온 긴 창 띠다.
## 사진에 보이는 서쪽 한 칸을 동쪽으로 두 번 되풀이했다. 창 안쪽의 천은 지어냈다.
const COURT := 18.42
const WIDE := 25.75
const BAY := 7.7
# 기둥 줄의 가운데. 서쪽 끝이 큰 쪽이다.
const ROWS := [2.5,10.2,17.9]
const LOW_Z := .34
const MID_Z := .36
const LEDGE_Z := .52
const HIGH_Z := .74
const MAUVE := "8e8176"
const LEDGE := "95887a"
const COLUMN := "93867a"
const RIB := "a49c84"
const BOARD := "a0958a"
const SASH := "83837e"
const HOLLOW := "1e2323"

static func raise(parent: Node3D,village: Node3D,at: Vector3,along: Vector3) -> void:
	var made := HareGymNorth.new()
	made.name = "GymNorth"
	parent.add_child(made)
	made.grain = village.surface_texture("Concrete048")
	made.timber = village.surface_texture("Wood098")
	made.skins["mortar"] = HareSchoolEnd.aged_skin(made.grain,.75,.8)
	made.skins["old"] = HareSchoolEnd.aged_skin(made.grain,-9.,.6)
	made.skins["tin"] = HareSchoolEnd.aged_skin(made.grain,-9.,.7)
	made.skins["tin"].set_shader_parameter("bump",.2)
	made.wall = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),at+Vector3.UP*COURT)
	made.begin(135)
	made.lower()
	made.middle()
	made.upper()
	made.pipes()
	made.done("GymNorth",150.)

# 두 줄로 나뉜 큰 유리창. cols 는 굵은 살 사이의 칸 수들이다.
func big_window(hole: Array,groups: Array,cut: float) -> void:
	var x0: float = hole[0]
	var x1: float = hole[1]
	var y0: float = hole[2]
	var y1: float = hole[3]
	const Z := .225
	patch("plain",Vector3(x0,y0,.17),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),Color(HOLLOW),.8)
	for s: float in [y0+.025,y1-.025]:
		solid("bare",(x0+x1)*.5,s,Z,x1-x0,.05,.09,SASH,.004)
	for s: float in [x0+.025,x1-.025]:
		solid("bare",s,(y0+y1)*.5,Z,.05,y1-y0-.1,.09,SASH,.004)
	var line := lerpf(y0,y1,cut)
	solid("bare",(x0+x1)*.5,line,Z+.008,x1-x0-.1,.065,.10,SASH,.005)
	var total := 0
	for n: int in groups:
		total += n
	var x := x0
	for g in groups.size():
		var w: float = (x1-x0)*groups[g]/total
		if g>0:
			solid("bare",x,(y0+y1)*.5,Z+.012,.075,y1-y0-.1,.10,SASH,.005)
		for k in groups[g]:
			var a: float = x+w*k/groups[g]
			var c: float = x+w*(k+1)/groups[g]
			if k>0:
				solid("bare",a,(y0+y1)*.5,Z-.004,.034,y1-y0-.1,.05,SASH,.003)
			for row: Array in [[y0+.05,line-.03],[line+.03,y1-.05]]:
				pane((a+c)*.5,(row[0]+row[1])*.5,Z,c-a-.03,row[1]-row[0])
		x += w
	solid("mortar",(x0+x1)*.5,y0-.035,LOW_Z+.02,x1-x0+.16,.07,.12,"97897a",.01)

func lower() -> void:
	var holes := []
	for x: float in ROWS:
		holes.append([x+4.85,x+7.10,1.92,3.52])
		holes.append([x+1.50,x+3.62,2.02,3.44])
	for hole: Array in holes:
		ledge(hole[0]-.08,hole[1]+.08,hole[2]-.07,1.3,.65)
	ledge(0,WIDE,3.92,.5,.45)
	plaster("mortar",[0.,WIDE,-.05,4.0],LOW_Z,MAUVE,holes,.17)
	for i in holes.size():
		var hole: Array = holes[i]
		var wide := i%2==0
		big_window(hole,[3,3] if wide else [3,3],.52)
		# 양 끝에 묶어 둔 천
		curtain(hole[0]+.06,hole[0]+.36,hole[2]+.05,hole[3]-.05,.195,"8d7a62",.07,.012,i)
		if wide:
			curtain(hole[1]-.30,hole[1]-.06,hole[2]+.05,hole[3]-.05,.195,"8d7a62",.07,.012,i+2.)
	# 콘크리트 굽
	solid("old",WIDE*.5,.26,LOW_Z+.02,WIDE,.60,.08,"6f6a60",.012)
	# 층 사이 턱. 윗면이 넓어 빗물이 고이고 이끼가 앉는다.
	plaster("mortar",[0.,WIDE,3.88,4.42],LEDGE_Z,LEDGE)
	patch("old",Vector3(0,4.42,LEDGE_Z),Vector3(WIDE,0,0),Vector3(0,.05,-.26),Color("6a6450"),.4)
	patch("mortar",Vector3(0,3.88,.30),Vector3(WIDE,0,0),Vector3(0,0,LEDGE_Z-.30),Color(LEDGE).darkened(.3),.5)
	for x: float in ROWS:
		solid("mortar",x,2.16,.40,.86,4.52,.36,COLUMN,.018)
	solid("mortar",WIDE-.33,2.16,.40,.66,4.52,.38,COLUMN,.018)
	solid("mortar",.30,2.16,.40,.60,4.52,.38,COLUMN,.018)

# 세로 골을 세운 강판. 가는 줄이 .2 m마다 선다.
func siding(area: Array,z: float,holes := []) -> void:
	for c: Array in open_columns(area,holes):
		patch("tin",Vector3(c[0],c[2],z),Vector3(c[1]-c[0],0,0),Vector3(0,c[3]-c[2],0),Color(RIB).darkened(.16),.4,.3)
	for k in range(ceili(area[0]/.2),floori(area[1]/.2)+1):
		var x := k*.2
		for c: Array in open_columns([x-.001,x+.004,area[2],area[3]],holes):
			var tone := Color(RIB).darkened(.05*dice.randf()).to_html(false)
			solid("tin",x,(c[2]+c[3])*.5,z+.016,.048,c[3]-c[2],.040,tone,.010)

func small_window(hole: Array,parts: int,cloth: String) -> void:
	var w: float = hole[1]-hole[0]
	var h: float = hole[3]-hole[2]
	var x: float = (hole[0]+hole[1])*.5
	var y: float = (hole[2]+hole[3])*.5
	patch("plain",Vector3(hole[0],hole[2],.235),Vector3(w,0,0),Vector3(0,h,0),Color(HOLLOW),.8)
	if cloth!="":
		curtain(x+.02,hole[1]-.04,hole[2]+.03,hole[3]-.03,.262,cloth,.09,.010,x)
	var cuts := []
	for i in range(1,parts):
		cuts.append(float(i)/parts)
	frame(x,y,.32,w-.07,h-.07,cuts,SASH,"bare",.034)

func middle() -> void:
	const LOW := 4.40
	const HIGH := 6.75
	var holes := []
	for x: float in ROWS:
		holes.append_array([[x+5.52,x+6.90,5.75,6.36],[x+5.52,x+6.90,4.56,5.14],[x+1.92,x+3.32,5.82,6.42],[x+1.92,x+3.32,4.62,5.20]])
	for hole: Array in holes:
		ledge(hole[0]-.06,hole[1]+.06,hole[2]-.05,.6,.7)
	# 위층 밑으로 들어간 자리라 윗부분이 어둡다.
	shade(0.,WIDE,HIGH,1.1,.42)
	siding([.55,WIDE-.60,LOW,HIGH],MID_Z,holes)
	for i in holes.size():
		small_window(holes[i],4 if i%4<2 else 3,["","2f6b4c","",""][i%4] if i<8 else ["","2f6b4c","","8b8570"][i%4])
	for x: float in ROWS:
		solid("mortar",x,5.55,.42,.78,2.36,.40,COLUMN,.018)
		solid("mortar",x+4.35,5.57,MID_Z+.03,.24,2.36,.20,"8f8874",.012)
		# 엇갈린 빗대와 가운데 이음판
		var a := Vector3(x+4.50,6.48,MID_Z+.085)
		var c := Vector3(x+7.24,4.52,MID_Z+.085)
		var turn := atan2(c.y-a.y,c.x-a.x)
		for item: Array in [[turn,0.],[-turn,.018]]:
			var axes := Basis(Vector3.BACK,item[0])
			var m := (a+c)*.5+Vector3(0,0,item[1])
			var long := a.distance_to(c)
			solid("tin",m.x,m.y,m.z,long,.085,.012,"979077",.002,axes)
			solid("tin",m.x,m.y,m.z-.022,long,.012,.05,"978d71",.002,axes)
		var mid := (a+c)*.5
		solid("tin",mid.x,mid.y,mid.z+.032,.30,.24,.012,"979077",.004)
		for dx: float in [-.10,-.035,.035,.10]:
			for dy: float in [-.07,.07]:
				stud(mid+Vector3(dx,dy*absf(dx)/.10,.040),.013,Color("8d8268"))
		for at: Vector3 in [a,c,Vector3(a.x,c.y,a.z),Vector3(c.x,a.y,a.z)]:
			solid("tin",at.x,at.y,at.z,.18,.18,.014,"979077",.004)
	solid("mortar",WIDE-.33,5.55,.42,.66,2.36,.42,COLUMN,.018)
	solid("mortar",.30,5.55,.42,.60,2.36,.42,COLUMN,.018)

func upper() -> void:
	const LOW := 6.72
	const HIGH := 10.02
	var bands := []
	for x: float in ROWS:
		bands.append([x+.55,x+6.95,7.46,9.52])
	ledge(0.,WIDE,HIGH,.7,.5)
	siding([0.,WIDE,LOW,HIGH],HIGH_Z,bands)
	# 앞으로 나온 층의 아랫면과 끝선
	patch("old",Vector3(0,LOW,.2),Vector3(WIDE,0,0),Vector3(0,0,HIGH_Z-.2),Color("5b5141"),.6)
	solid("tin",WIDE*.5,LOW+.02,HIGH_Z+.01,WIDE+.04,.06,.05,"8c8168",.004)
	for side: float in [0.,WIDE]:
		solid("tin",side,(LOW+HIGH)*.5,.42,.05,HIGH-LOW,HIGH_Z-.05,RIB,.004)
	for band: Array in bands:
		var a: float = band[0]
		var c: float = band[1]
		var low: float = band[2]
		var high: float = band[3]
		var sill := low+.52
		reveal("tin",band,HIGH_Z,.34,"9d9276")
		patch("plain",Vector3(a,sill,.36),Vector3(c-a,0,0),Vector3(0,high-sill,0),Color("2b3437"),.8)
		# 창 밑의 반듯한 판들
		var parts := 7
		var w := (c-a)/parts
		for i in parts:
			patch("mortar",Vector3(a+i*w,low,HIGH_Z-.075),Vector3(w,0,0),Vector3(0,sill-low,0),Color(BOARD).darkened(.06*dice.randf()),.3)
		for i in parts+1:
			solid("tin",clampf(a+i*w,a+.03,c-.03),(low+high)*.5,HIGH_Z-.05,.075 if i%2==0 else .055,high-low,.10,"958c74",.006)
		for y: float in [low+.025,high-.025]:
			solid("tin",(a+c)*.5,y,HIGH_Z-.045,c-a,.05,.10,"958c74",.005)
		solid("tin",(a+c)*.5,sill,HIGH_Z-.02,c-a+.06,.055,.15,"958c74",.006)
		var line := lerpf(sill,high,.42)
		for i in parts:
			var x := a+(i+.5)*w
			solid("bare",x,line,HIGH_Z-.10,w-.06,.036,.05,SASH,.003)
			for s: float in [-1.,1.]:
				solid("bare",x+s*(w*.5-.055),(sill+high)*.5,HIGH_Z-.10,.034,high-sill-.08,.05,SASH,.003)
			solid("bare",x,(sill+high)*.5,HIGH_Z-.10,.030,high-sill-.08,.045,SASH,.003)
			for s: float in [-1.,1.]:
				pane(x+s*w*.24,(sill+high)*.5,HIGH_Z-.11,w*.44,high-sill-.08)
			if i in [1,2,5]:
				curtain(x-w*.45,x+w*.1,sill+.03,high-.04,.40,"8f8a79",.10,.012,x)
	# 처마 홈통
	solid("tin",WIDE*.5,HIGH+.03,HIGH_Z+.06,WIDE+.3,.10,.22,"8b8068",.012)

func pipes() -> void:
	for x: float in [17.72,10.02,2.32]:
		pipe([Vector3(x,HIGH_PIPE,HIGH_Z+.09),Vector3(x,6.85,HIGH_Z+.09),Vector3(x,6.35,.71),Vector3(x,.15,.71)],.055,"8f8874","bare",12)
		HareWeatherSound.spout(self,wall*Vector3(x,.1,.8))
		for y: float in [9.2,8.0,5.6,4.2,2.6,1.1]:
			solid("steel",x,y,(HIGH_Z if y>6.8 else .60)+.07,.17,.028,.17,"857b66",.003)
	# 서쪽 모서리의 굵은 홈통
	var x := WIDE-.36
	pipe([Vector3(x,HIGH_PIPE,HIGH_Z+.09),Vector3(x,.12,HIGH_Z+.09)],.062,"8f8875","bare",14)
	for y: float in [9.3,7.7,6.2,4.3,2.7,.9]:
		solid("bare",x,y,HIGH_Z+.05,.15,.026,.21,"9ea19f",.003)
	# 창 위로 꺾여 내려오는 흰 배관
	pipe([Vector3(23.25,4.05,LEDGE_Z+.06),Vector3(24.72,4.05,LEDGE_Z+.06),Vector3(24.72,3.32,LEDGE_Z+.06)],.045,"b9b7af","bare",12,.06)
	solid("bare",23.27,4.05,LEDGE_Z+.05,.05,.12,.12,"b9b7af",.006)
	for item: Vector2 in [Vector2(23.8,4.05),Vector2(24.5,4.05),Vector2(24.72,3.6)]:
		solid("steel",item.x,item.y,LEDGE_Z+.05,.03,.11,.12,"8c8b84",.003)
	# 모서리 기둥을 감아 내려오는 가는 전선관과 상자
	pipe([Vector3(25.55,3.25,.62),Vector3(25.02,3.05,.62),Vector3(24.98,.9,.62)],.022,"a7a59b","bare",10,.08)
	solid("bare",24.98,1.55,.64,.13,.75,.10,"8f979c",.008)

const HIGH_PIPE := 9.95
