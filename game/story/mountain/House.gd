class_name HareSunkenHouse extends Node3D
## 흙 속에 통째로 묻힌 작은 기와집. 하늘빛이 닿지 않아 등불만 비춘다(그림 층 2).
## 다락 → 벽장 천장 구멍 → 가운데 방 → 동쪽 방과 뒤쪽 툇마루, 서쪽 흙바닥 현관으로 한 바퀴 돈다.
## 사람이 살다 그대로 두고 간 살림이 남아 있고, 창과 문마다 흙이 눌려 있다.
const X := 4.5
const Z := 2.7
const LOFT := HareGrave.RIDGE-1.75
const FLOOR := LOFT-2.5
const YARD := FLOOR-.45
const LINTEL := 1.8
## 벽장 천장 구멍
const HATCH := Rect2(.08,-1.74,.76,.74)
const SHELF := .6
## 막 쏟아진 축축한 속흙
const DAMP := ["cc0/Ground037/Ground037_1K-JPG",.9,Color(.27,.20,.16),.95,"dirt"]
var form := HareForm.new()
var dice := RandomNumberGenerator.new()
var clods := FastNoiseLite.new()
var door: Node3D
var rafters: Array[MeshInstance3D] = []
var window: Node3D
var mess: MeshInstance3D
## 현관 옆에 걸린 회람판
var circular: HareForm
const BOARD := Vector3(-1.99,YARD+1.42,Z-.09)
## 아이 방의 낮은 책상 위에 펴 둔 그림일기
const DIARY := Vector3(3.62,FLOOR+.36,-1.75)
const STOVE := Vector3(-3.6,YARD+.86,-2.3)

## 짓는 동안의 자리. 용마루 가운데가 원점이다.
func at(x: float,y: float,z: float) -> Vector3:
	return Vector3(x,y,z)

## 집이 놓인 뒤의 세상 자리
func spot(x: float,y: float,z: float) -> Vector3:
	return position+Vector3(x,y,z)

func build() -> void:
	dice.seed = 31
	clods.seed = 4
	clods.frequency = 1.
	clods.fractal_octaves = 3
	form.dark = true
	form.layer = 2
	add_child(form)
	outer()
	inner()
	floors()
	loft()
	openings()
	living()
	form.pour()
	mats()

func box(kind: String,a: Vector3,b: Vector3,solid := true) -> void:
	form.box(kind,at(a.x,a.y,a.z),at(b.x,b.y,b.z),solid)

# 앞뒤에서 다 보이는 면
func both(kind: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3,solid := true) -> void:
	form.quad(kind,a,b,c,d,solid)
	form.quad(kind,a,d,c,b,false)

func post(x: float,z: float,low: float,high: float) -> void:
	box("post",Vector3(x-.06,low,z-.06),Vector3(x+.06,high,z+.06))

## 한 줄의 벽. 구멍은 [시작, 끝, 아래, 위]. along 이 참이면 x 를 따라간다.
func wall(along: bool,fixed: float,from: float,to: float,low: float,high: float,gaps: Array,thick := .045) -> void:
	var put := func(kind: String,a: float,b: float,y0: float,y1: float,half: float) -> void:
		# 다락 바닥판 밑에서 멈춘다.
		y1 = minf(y1,LOFT-.04)
		if b-a<.01 or y1-y0<.01:
			return
		if along:
			box(kind,Vector3(a,y0,fixed-half),Vector3(b,y1,fixed+half))
		else:
			box(kind,Vector3(fixed-half,y0,a),Vector3(fixed+half,y1,b))
	var here := from
	for gap: Array in gaps:
		put.call("mud",here,gap[0],low,high,thick)
		put.call("mud",gap[0],gap[1],low,gap[2],thick)
		put.call("mud",gap[0],gap[1],gap[3],high,thick)
		# 문얼굴의 위아래 나무
		put.call("post",gap[0]-.02,gap[1]+.02,gap[3],gap[3]+.09,thick+.03)
		if gap[2]>low+.05:
			put.call("post",gap[0]-.02,gap[1]+.02,gap[2]-.05,gap[2],thick+.035)
		here = gap[1]
	put.call("mud",here,to,low,high,thick)
	# 벽 중턱과 천장 밑을 가로지르는 띠
	for y: float in [LOFT-.12]:
		put.call("post",from,to,y,y+.1,thick+.02)

func outer() -> void:
	var f := FLOOR
	wall(true,Z,-X,X,YARD-.1,LOFT,[[-4.05,-2.25,YARD,YARD+1.95],[-1.8,1.8,f,f+LINTEL],[2.4,3.9,f+.7,f+LINTEL]])
	wall(true,-Z,-X,X,YARD-.1,LOFT,[[-.9,.6,f+.75,f+LINTEL]])
	wall(false,-X,-Z,Z,YARD-.1,LOFT,[[-1.2,0.,YARD+1.15,YARD+1.95]])
	wall(false,X,-Z,Z,YARD-.1,LOFT,[[-.6,1.2,f+.45,f+LINTEL]])
	for x: float in [-X,-1.8,0.,1.8,X]:
		for z: float in [-Z,Z]:
			post(x,z,YARD-.1,LOFT)
	for z: float in [-.9,.9]:
		for x: float in [-X,X]:
			post(x,z,YARD-.1,LOFT)
	# 다락을 막는 낮은 벽과 박공
	for z: float in [-Z,Z]:
		box("mud",Vector3(-X,LOFT,z-.05),Vector3(X,HareGrave.RIDGE-Z*HareGrave.PITCH-HareGrave.DECK,z+.05))
	for x: float in [-X,X]:
		for s: float in [-1.,1.]:
			var top := HareGrave.RIDGE-HareGrave.DECK
			both("mud",at(x,LOFT,0),at(x,LOFT,s*Z),at(x,top-Z*HareGrave.PITCH,s*Z),at(x,top,0))

func inner() -> void:
	var f := FLOOR
	# 흙바닥 현관과 방 사이. 기둥만 서고 트여 있다.
	wall(false,-1.8,-Z,Z,LOFT-.55,LOFT,[])
	for z: float in [-1.8,-.9,.9]:
		post(-1.8,z,f-.45,LOFT)
	box("post",Vector3(-1.87,f+LINTEL,-Z),Vector3(-1.73,f+LINTEL+.12,Z))
	# 가운데 방 북쪽 벽과 벽장
	wall(true,-.9,-1.8,1.8,f,LOFT,[[0.,1.8,f,f+LINTEL]])
	wall(true,-1.8,0.,1.8,f,LOFT,[])
	wall(false,0.,-1.8,-.9,f,LOFT,[])
	wall(false,1.8,-1.8,-.9,f,LOFT,[])
	post(0.,-.9,f,LOFT)
	post(1.8,-.9,f,LOFT)
	box("plank",Vector3(.045,f+SHELF-.035,-1.755),Vector3(1.755,f+SHELF,-.945))
	box("post",Vector3(.045,f+SHELF-.09,-.96),Vector3(1.755,f+SHELF,-.9))
	# 벽장 미닫이 한 짝은 닫힌 채로 있다.
	slider(1.35,-.885,true,0.)
	# 가운데 방과 동쪽 방 사이
	wall(false,1.8,-.9,Z,f,LOFT,[[-.84,Z-.06,f,f+LINTEL]])
	slider(2.2,1.785,false,0.)
	slider(1.32,1.825,false,0.)
	wall(false,1.8,-Z,-1.8,LOFT-.7,LOFT,[])

# 한 짝 크기는 0.9 x 1.8m. 색 바랜 종이에 옻칠한 테두리.
func slider(mid: float,line: float,along: bool,_tilt: float) -> void:
	var f := FLOOR
	var a := Vector3(mid-.45,f,line-.012) if along else Vector3(line-.012,f,mid-.45)
	var b := Vector3(mid+.45,f+LINTEL,line+.012) if along else Vector3(line+.012,f+LINTEL,mid+.45)
	box("paper",a,b)
	for part: Array in [[0.,.03],[LINTEL-.03,LINTEL]]:
		box("post",Vector3(a.x-.004,f+part[0],a.z-.004),Vector3(b.x+.004,f+part[1],b.z+.004),false)
	for s: float in [-1.,1.]:
		var c := mid+s*.437
		if along:
			box("post",Vector3(c-.013,f,line-.016),Vector3(c+.013,f+LINTEL,line+.016),false)
		else:
			box("post",Vector3(line-.016,f,c-.013),Vector3(line+.016,f+LINTEL,c+.013),false)

func floors() -> void:
	var f := FLOOR
	box("earth",Vector3(-X,YARD-.2,-Z),Vector3(-1.8,YARD,Z))
	# 현관에서 마루로 오르는 디딤
	box("beam",Vector3(-2.3,YARD,-Z),Vector3(-1.8,YARD+.22,Z))
	box("plank",Vector3(-1.86,f-.5,-Z),Vector3(X,f-.045,Z))
	box("post",Vector3(-1.9,f-.12,-Z),Vector3(-1.76,f,Z))
	# 뒤쪽 툇마루
	for i in range(6):
		box("plank",Vector3(-1.76,f-.05,-Z+i*.15+.002),Vector3(X,f-.003*(i%2),-Z+(i+1)*.15-.002))
	box("plank",Vector3(-1.76,f-.05,-1.8),Vector3(0.,f-.002,-.9))
	box("plank",Vector3(0.,f-.05,-1.8),Vector3(1.8,f-.006,-.9))
	box("post",Vector3(1.8,f-.06,-1.86),Vector3(X,f+.004,-1.76))
	# 무너져 흘러든 흙더미. 동쪽 방 창 밑
	mound(Vector3(4.05,f-.02,.35),Vector3(1.05,.62,.95))
	mound(Vector3(-3.1,YARD-.03,2.45),Vector3(.8,.14,.35))
	mound(Vector3(.7,f-.02,2.5),Vector3(.7,.1,.28))

func mound(spot: Vector3,size: Vector3) -> void:
	var made := form.tool("earth")
	var high := func(u: float,v: float) -> Vector3:
		var r := minf(1.,Vector2(u,v).length())
		var y := pow(1.-r,1.25)*(1.+clods.get_noise_2d(u*3.+spot.x,v*3.)*.7)+clods.get_noise_2d(u*9.,v*9.+spot.z)*.07*(1.-r)
		return at(spot.x+u*size.x,spot.y+maxf(y,0.)*size.y,spot.z+v*size.z)
	const N := 22
	for k in range(N):
		for i in range(N):
			var u := i/float(N)*2.-1.
			var v := k/float(N)*2.-1.
			var d := 2./N
			var a: Vector3 = high.call(u,v)
			var b: Vector3 = high.call(u+d,v)
			var c: Vector3 = high.call(u+d,v+d)
			var e: Vector3 = high.call(u,v+d)
			for three: Array in [[a,b,c],[a,c,e]]:
				var n: Vector3 = (three[2]-three[0]).cross(three[1]-three[0])
				if n.length()<1e-7:
					continue
				made.set_normal(n.normalized())
				for p: Vector3 in three:
					made.add_vertex(p)

# --- 다락과 천장 ---

func loft() -> void:
	var y := LOFT
	var h := HATCH
	for part: Array in [[-X,h.position.x,-Z,Z],[h.end.x,X,-Z,Z],[h.position.x,h.end.x,-Z,h.position.y],[h.position.x,h.end.x,h.end.y,Z]]:
		box("plank",Vector3(part[0],y-.04,part[2]),Vector3(part[1],y,part[3]))
	# 방 천장의 가는 살
	for i in range(20):
		var x := -X+.2+i*.45
		if x>h.position.x-.03 and x<h.end.x+.03:
			box("post",Vector3(x-.014,y-.066,h.end.y),Vector3(x+.014,y-.04,Z),false)
		else:
			box("post",Vector3(x-.014,y-.066,-Z),Vector3(x+.014,y-.04,Z),false)
	# 굽은 통나무 들보와 그 위의 짧은 기둥, 마룻대
	var top := HareGrave.RIDGE-HareGrave.DECK
	for x: float in [-3.2,-1.35,1.6,3.3]:
		var line := PackedVector3Array()
		var thick := PackedFloat32Array()
		for i in range(9):
			var t := i/8.
			line.append(at(x+.05*sin(t*5.+x),y+.06+.07*sin(t*PI),lerpf(-Z,Z,t)))
			thick.append(.1+.012*sin(t*7.+x))
		form.root("bark",line,thick)
		box("beam",Vector3(x-.05,y+.1,-.05),Vector3(x+.05,top-.12,.05))
	box("beam",Vector3(-X,top-.17,-.06),Vector3(X,top-.05,.06),false)
	for s: float in [-1.,1.]:
		var z := s*1.45
		box("beam",Vector3(-X,top-1.45*HareGrave.PITCH-.15,z-.045),Vector3(X,top-1.45*HareGrave.PITCH-.05,z+.045),false)
	# 지붕 판자. 파는 자리 밑은 HareGrave 가 낱장으로 깐다.
	var half := HareGrave.SIZE*.5
	var slope := func(x: float,z: float) -> Vector3:
		return at(x,top-absf(z)*HareGrave.PITCH,z)
	for s: float in [-1.,1.]:
		for part: Array in [[-X-.4,-half,0.,Z+.1],[half,X+.4,0.,Z+.1],[-half,half,HareGrave.CAP+HareGrave.ROW*HareGrave.ROWS,Z+.1]]:
			both("plank",slope.call(part[0],part[2]*s),slope.call(part[1],part[2]*s),slope.call(part[1],part[3]*s),slope.call(part[0],part[3]*s))
		both("plank",slope.call(-half,0.),slope.call(half,0.),slope.call(half,HareGrave.CAP*s),slope.call(-half,HareGrave.CAP*s),false)
	# 서까래는 구멍을 낼 때 걸리는 것만 치울 수 있게 하나씩 둔다.
	var rod := BoxMesh.new()
	rod.size = Vector3(.05,.06,(Z+.1)/cos(atan(HareGrave.PITCH)))
	var skin := form.paint("beam")
	for i in range(21):
		for s: float in [-1.,1.]:
			var shown := MeshInstance3D.new()
			shown.mesh = rod
			shown.material_override = skin
			shown.layers = 2
			shown.transform = Transform3D(Basis(Vector3.RIGHT,atan(HareGrave.PITCH)*s),slope.call(-4.4+i*.44,(Z+.1)*.5*s)+Vector3.DOWN*.05)
			add_child(shown)
			rafters.append(shown)

## hole 은 집 가운데에서 잰 네모
func clear_rafters(hole: Rect2) -> void:
	for one in rafters:
		var x := one.position.x
		if x>hole.position.x-.03 and x<hole.end.x+.03 and signf(one.position.z)==signf(hole.get_center().y):
			one.visible = false

# --- 살림 ---

func living() -> void:
	var f := FLOOR
	# 현관: 신발장과 그 위의 우산, 벗어 둔 신발 세 켤레. 하나는 작다.
	box("plank",Vector3(-4.44,YARD,1.),Vector3(-4.1,YARD+.8,1.95))
	box("post",Vector3(-4.46,YARD+.8,.97),Vector3(-4.07,YARD+.84,1.98))
	for i in range(3):
		box("post",Vector3(-4.1,YARD+.2+i*.2,1.02),Vector3(-4.085,YARD+.22+i*.2,1.93),false)
	form.stick("iron",at(-4.38,YARD+.02,2.12),at(-4.3,YARD+.86,2.3),.018,.02)
	for i in range(6):
		var small := .66 if i>3 else 1.
		var x := -2.62+(i/2)*.2
		box("beam" if i<4 else "line",Vector3(x+(i%2)*.09*small,YARD,1.1),Vector3(x+(i%2)*.09*small+.075*small,YARD+.06*small,1.1+.25*small),false)
	# 부엌: 흙바닥 안쪽의 개수대와 가마솥, 벽에 건 국자와 소쿠리
	box("block",Vector3(-4.4,YARD,-2.62),Vector3(-3.1,YARD+.72,-2.1))
	box("line",Vector3(-3.05,YARD,-2.62),Vector3(-2.3,YARD+.68,-2.12))
	box("iron",Vector3(-2.98,YARD+.62,-2.56),Vector3(-2.37,YARD+.69,-2.18),false)
	form.stick("iron",at(-3.75,YARD+.70,-2.36),at(-3.75,YARD+.92,-2.36),.2,.24)
	form.stick("plank",at(-3.75,YARD+.92,-2.36),at(-3.75,YARD+.95,-2.36),.25,.25)
	form.stick("iron",at(-2.67,YARD+1.02,-2.6),at(-2.67,YARD+1.02,-2.44),.014,.014)
	for i in range(3):
		form.stick("iron",at(-3.5+i*.22,YARD+1.5,-2.62),at(-3.5+i*.22,YARD+1.18,-2.6),.01,.012)
		form.stick("post",at(-3.5+i*.22,YARD+1.18,-2.6),at(-3.5+i*.22,YARD+1.14,-2.55),.04+.012*i,.045+.012*i)
	# 가운데 방: 낮은 상과 방석 셋, 넘어진 찻잔
	box("beam",Vector3(-1.45,f+.27,.62),Vector3(-.45,f+.32,1.38))
	for p: Vector2 in [Vector2(-1.4,.67),Vector2(-.55,.67),Vector2(-1.4,1.28),Vector2(-.55,1.28)]:
		box("beam",Vector3(p.x,f,p.y),Vector3(p.x+.05,f+.27,p.y+.05))
	for one: Array in [[-1.15,.95,0.],[-.78,1.15,0.],[-.72,.8,PI*.5]]:
		form.stick("line",at(one[0],f+(.32 if one[2]==0. else .35),one[1]),at(one[0]+(.08 if one[2]!=0. else 0.),f+(.4 if one[2]==0. else .35),one[1]),.03,.04)
	for p: Vector2 in [Vector2(-1.3,1.75),Vector2(-.55,.1),Vector2(-1.35,.05)]:
		box("mud",Vector3(p.x-.24,f,p.y-.24),Vector3(p.x+.24,f+.06,p.y+.24),false)
	# 벽의 시계와 달력
	box("beam",Vector3(-1.45,f+1.3,-.86),Vector3(-1.15,f+1.72,-.78),false)
	box("line",Vector3(-1.41,f+1.44,-.785),Vector3(-1.19,f+1.68,-.77),false)
	form.stick("iron",at(-1.3,f+1.56,-.765),at(-1.225,f+1.6,-.765),.006,.006)
	form.stick("iron",at(-1.3,f+1.56,-.765),at(-1.24,f+1.49,-.765),.005,.005)
	box("line",Vector3(-.75,f+1.15,-.855),Vector3(-.42,f+1.62,-.84),false)
	box("rust" if form.kinds.has("rust") else "iron",Vector3(-.75,f+1.5,-.845),Vector3(-.42,f+1.62,-.835),false)
	# 아이 방: 낮은 책상과 책가방, 개어 둔 이불
	box("plank",Vector3(3.1,f+.3,-2.1),Vector3(4.1,f+.34,-1.55))
	for p: Vector2 in [Vector2(3.12,-2.08),Vector2(4.03,-2.08),Vector2(3.12,-1.62),Vector2(4.03,-1.62)]:
		box("post",Vector3(p.x,f,p.y),Vector3(p.x+.05,f+.3,p.y+.05))
	box("line",Vector3(DIARY.x-.17,f+.34,DIARY.z-.12),Vector3(DIARY.x+.17,f+.352,DIARY.z+.12),false)
	for i in range(4):
		form.stick(["post","iron","line","beam"][i],at(3.2+i*.03,f+.35,-1.95+i*.02),at(3.32+i*.03,f+.35,-1.85+i*.03),.006,.006)
	box("beam",Vector3(4.12,f,-2.25),Vector3(4.4,f+.32,-1.98))
	box("post",Vector3(4.1,f+.2,-2.26),Vector3(4.42,f+.36,-1.96),false)
	for i in range(3):
		box("line" if i%2 else "mud",Vector3(2.15+.03*i,f+.12*i,-2.55),Vector3(2.95-.02*i,f+.12*(i+1)-.01,-1.95),i==0)
	# 문 옆에 못으로 건 회람판. 문을 세게 당기면 떨어진다.
	circular = HareForm.new()
	circular.dark = true
	circular.layer = 2
	add_child(circular)
	circular.position = BOARD
	circular.box("plank",Vector3(-.13,-.18,-.012),Vector3(.13,.18,.008),false)
	circular.box("line",Vector3(-.105,-.15,-.018),Vector3(.105,.13,-.012),false)
	circular.box("iron",Vector3(-.05,.12,-.026),Vector3(.05,.155,-.01),false)
	for i in range(6):
		circular.box("post",Vector3(-.085,.08-i*.036,-.0195),Vector3(.085-.03*(i%3),.086-i*.036,-.018),false)
	circular.pour()

# --- 흙이 눌린 창과 문 ---

func openings() -> void:
	var f := FLOOR
	# 뒤쪽 창의 한 짝은 옆으로 밀린다.
	window = Node3D.new()
	add_child(window)
	for i in range(4):
		sash(Vector3(-1.35+i*.9,f,Z),Vector3.RIGHT,.9,LINTEL,4,i==2)
	for i in range(2):
		sash(Vector3(2.775+i*.75,f+.7,Z),Vector3.RIGHT,.75,LINTEL-.7,3,false)
		sash(Vector3(-.525+i*.75,f+.75,-Z+.03*(1-i)),Vector3.LEFT,.75,LINTEL-.75,3,false,window if i==0 else null)
		sash(Vector3(X,f+.45,-.15+i*.9),Vector3.FORWARD,.9,LINTEL-.45,3,i==0)
	sash(Vector3(-X,YARD+1.15,-.6),Vector3.BACK,1.2,.8,2,false)
	# 현관문. 두 짝 가운데 한 짝이 흔들린다.
	door = Node3D.new()
	add_child(door)
	for i in range(2):
		sash(Vector3(-3.6+i*.9,YARD,Z-.02*i),Vector3.RIGHT,.9,1.95,9 if i<2 else 4,false,door if i==1 else null)

## 창 한 짝. low 는 아래 가운데, side 는 방 안에서 볼 때 오른쪽이 아니라 벽을 따라가는 쪽, 방 안은 side×위.
func sash(low: Vector3,side: Vector3,wide: float,tall: float,rows: int,cracked: bool,into: Node3D = null) -> void:
	var inward := side.cross(Vector3.UP)*-1.
	if inward.dot(-low)<0. and absf(inward.dot(low))>1.:
		inward = -inward
	var base := at(low.x,low.y,low.z)
	var frame := HareForm.new()
	frame.dark = true
	frame.layer = 2
	(into if into else self).add_child(frame)
	var turn := Basis(side,Vector3.UP,side.cross(Vector3.UP))
	var bar := func(x: float,y: float,w: float,h: float,deep: float) -> void:
		frame.slab("post",Transform3D(turn,base+side*x+Vector3.UP*y+inward*.012),Vector3(w,h,deep))
	for s: float in [-1.,1.]:
		bar.call(s*(wide*.5-.02),tall*.5,.04,tall,.034)
	bar.call(0.,.03 if rows<9 else .2,wide,.06 if rows<9 else .4,.034)
	bar.call(0.,tall-.022,wide,.044,.034)
	for i in range(1,rows):
		bar.call(0.,tall*i/rows,wide,.018,.022)
	if rows>=9:
		for i in range(1,7):
			bar.call(-wide*.5+wide*i/7.,tall*.5,.014,tall,.024)
	else:
		bar.call(0.,tall*.5,.018,tall,.022)
	frame.pour()
	pressed(base,side,inward,wide,tall,cracked)
	glass(base,side,inward,wide,tall,into)

# 유리에 눌린 흙. 닿은 데는 납작하고 덜 닿은 데는 움푹하다. 뿌리와 잔돌이 박혀 있다.
func pressed(base: Vector3,side: Vector3,inward: Vector3,wide: float,tall: float,loose: bool) -> void:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := int(wide/.035)
	var rise := int(tall/.035)
	var spots := PackedVector3Array()
	var wet := PackedColorArray()
	for k in range(rise+1):
		for i in range(across+1):
			var u := (i/float(across)-.5)*wide
			var v := k/float(rise)*tall
			var p := base+side*u+Vector3.UP*v
			var n := clods.get_noise_3dv(p*5.)*.6+clods.get_noise_3dv(p*17.)*.35
			# 흙층이 비스듬히 켜를 이룬다.
			var layer := sin(p.y*21.+clods.get_noise_3dv(p*1.7)*6.+u*2.)
			var deep := maxf(0.,-n-.02)*.09+(.02 if layer>.93 else 0.)
			if loose and v>tall*.45:
				deep += smoothstep(tall*.45,tall*.8,v)*.22*smoothstep(.0,.3,wide*.5-absf(u)+.1)
			spots.append(p-inward*(.006+deep))
			var tone := lerpf(.5,1.1,clampf(.5+n*.6+layer*.14,0.,1.))
			wet.append(Color(tone,tone*.96,tone*.9))
	for k in range(rise+1):
		for i in range(across+1):
			made.set_color(wet[k*(across+1)+i])
			made.set_smooth_group(0)
			made.add_vertex(spots[k*(across+1)+i])
	for k in range(rise):
		for i in range(across):
			var a := k*(across+1)+i
			for c: int in [a,a+across+1,a+1,a+1,a+across+1,a+across+2]:
				made.add_index(c)
	made.generate_normals()
	var shown := MeshInstance3D.new()
	shown.mesh = made.commit()
	var skin: StandardMaterial3D = HareForm.skin(["cc0/Ground037/Ground037_1K-JPG",.8,Color(.50,.38,.31),.86,"dirt"],true).duplicate()
	skin.vertex_color_use_as_albedo = true
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	shown.material_override = skin
	shown.layers = 2
	add_child(shown)
	# 유리와 흙은 사람을 막는다.
	var solid := StaticBody3D.new()
	solid.set_meta("surface","plaster")
	var shape := BoxShape3D.new()
	shape.size = Vector3(wide,tall,.3)
	var holder := CollisionShape3D.new()
	holder.shape = shape
	solid.add_child(holder)
	solid.transform = Transform3D(Basis(side,Vector3.UP,side.cross(Vector3.UP)),base+Vector3.UP*tall*.5-inward*.155)
	add_child(solid)
	var roots := HareForm.new()
	roots.dark = true
	roots.layer = 2
	add_child(roots)
	for n in range(int(wide*tall*2.5)+1):
		var p := base+side*dice.randf_range(-.4,.4)*wide+Vector3.UP*dice.randf_range(.3,1.)*tall
		var line := PackedVector3Array()
		var thick := PackedFloat32Array()
		var way := Vector2(dice.randf_range(-1,1),-1.).normalized()
		for i in range(8):
			line.append(p-inward*.005)
			thick.append(lerpf(.006,.0012,i/7.))
			way = way.rotated(dice.randf_range(-.5,.5))
			p += (side*way.x+Vector3.UP*way.y)*.05
			var u := (p-base).dot(side)
			if absf(u)>wide*.46 or p.y<base.y+.05:
				break
		if line.size()>2:
			roots.root("bark",line,thick,false)
	roots.pour()

func glass(base: Vector3,side: Vector3,inward: Vector3,wide: float,tall: float,into: Node3D = null) -> void:
	var pane := QuadMesh.new()
	pane.size = Vector2(wide-.06,tall-.06)
	var shown := MeshInstance3D.new()
	shown.mesh = pane
	shown.transform = Transform3D(Basis(Vector3.UP.cross(inward),Vector3.UP,inward),base+Vector3.UP*tall*.5+inward*.003)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(.55,.58,.5,.09)
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.roughness = .12
	skin.metallic_specular = .6
	skin.ao_enabled = true
	skin.ao_texture = HareForm.night()
	shown.material_override = skin
	shown.layers = 2
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(into if into else self).add_child(shown)

# --- 창을 열면 쏟아지는 흙. grown 0~1 만큼 창틀에서 바닥까지 흘러내린 모양이다. ---

func spill(grown: float) -> void:
	if not mess:
		heap()
	# 창턱에서 흘러내려 높이와 길이가 함께 자란다.
	mess.scale = Vector3(1.,maxf(.01,grown),.35+.65*grown)
	if grown>=1. and not mess.has_meta("solid"):
		mess.set_meta("solid",true)
		var solid := HareForm.body_of(mess.mesh.get_faces(),"dirt")
		solid.position = mess.position
		add_child(solid)

func heap() -> void:
	mess = MeshInstance3D.new()
	mess.material_override = HareForm.skin(DAMP,true)
	mess.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mess.layers = 2
	mess.position = at(-.7,FLOOR-.012,-Z+.02)
	add_child(mess)
	const N := 64
	const WIDE := 1.4
	const LONG := 1.2
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(N+1):
		for i in range(N+1):
			var u := i/float(N)*2.-1.
			var v := k/float(N)
			# 창턱에서 흘러내려 부채꼴로 퍼진 흙. 물매는 어디나 비슷하고 끝에서만 눕는다.
			var lump := clods.get_noise_2d(u*4.3,v*4.+7.)*.10+clods.get_noise_2d(u*15.,v*11.)*.04
			var far := Vector2(maxf(0.,absf(u)*WIDE-.34),v*LONG).length()*(1.+clods.get_noise_2d(u*2.+9.,v*2.)*.35)
			var rise := .97-far*.98+.10*smoothstep(.75,1.15,far)
			var edge := smoothstep(1.,.86,maxf(absf(u),v))
			made.set_smooth_group(0)
			made.add_vertex(Vector3(u*WIDE,maxf(0.,(rise+(lump*1.3+maxf(0.,clods.get_noise_2d(u*36.+3.,v*26.))*.06)*smoothstep(0.,.25,rise))*edge),v*LONG))
	for k in range(N):
		for i in range(N):
			var a := k*(N+1)+i
			for c: int in [a,a+1,a+N+2,a,a+N+2,a+N+1]:
				made.add_index(c)
	made.generate_normals()
	mess.mesh = made.commit()

# --- 다다미. 한 장마다 결과 천 테두리가 있고 조금씩 꺼지고 들떴다. ---

func mats() -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = straw()
	skin.roughness = .9
	skin.ao_enabled = true
	skin.ao_texture = HareForm.night()
	var f := FLOOR
	var spots := [[-1.35,.0,false],[-1.35,1.8,false],[-.0,-.45,true],[.0,.45,true],[.0,1.35,true],[.0,2.25,true],[1.35,.0,false],[1.35,1.8,false],
			[2.25,-.9,false],[2.25,.9,false],[3.6,-1.35,true],[3.6,-.45,true],[3.6,.45,true],[3.6,1.35,true],[3.6,2.25,true],[2.25,2.25,true]]
	for row: Array in spots:
		var x: float = row[0]
		var z: float = row[1]
		var turned: bool = row[2]
		var size := Vector3(1.795,.05,.895) if turned else Vector3(.895,.05,1.795)
		if x>1.8 and not turned and z<0.:
			size.z = 1.795
		var node := StaticBody3D.new()
		node.set_meta("surface","leaves")
		node.transform = Transform3D(Basis.from_euler(Vector3(dice.randf_range(-.006,.006),0,dice.randf_range(-.008,.008))),at(x,f-.025+dice.randf_range(-.008,.004),z))
		var shape := BoxShape3D.new()
		shape.size = size
		var holder := CollisionShape3D.new()
		holder.shape = shape
		node.add_child(holder)
		var made := SurfaceTool.new()
		made.begin(Mesh.PRIMITIVE_TRIANGLES)
		var h := size*.5
		for c: Array in [[-1,-1],[1,-1],[1,1],[-1,-1],[1,1],[-1,1]]:
			made.set_normal(Vector3.UP)
			var u: float = (c[0]+1)*.5
			var v: float = (c[1]+1)*.5
			made.set_uv(Vector2(u,v) if not turned else Vector2(v,u))
			made.add_vertex(Vector3(c[0]*h.x,h.y,c[1]*h.z))
		var shown := MeshInstance3D.new()
		shown.mesh = made.commit()
		shown.material_override = skin
		shown.layers = 2
		node.add_child(shown)
		add_child(node)

func straw() -> ImageTexture:
	var picture := Image.create(256,512,false,Image.FORMAT_RGB8)
	var stain := FastNoiseLite.new()
	stain.frequency = .009
	stain.fractal_octaves = 4
	for y in range(512):
		for x in range(256):
			var weave := .88+.12*sin(x*PI*.5)*(1. if (y/3)%2 else -1.)+dice.randf_range(-.06,.06)
			var old := clampf(.74+stain.get_noise_2d(x,y)*.6,.3,1.)
			var tone := Color(.50,.43,.27)*weave*old
			if x<9 or x>246:
				tone = Color(.07,.08,.075)*(1.+dice.randf_range(-.2,.2))
			picture.set_pixel(x,y,tone)
	picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)
