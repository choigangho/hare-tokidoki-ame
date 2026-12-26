extends "res://world/districts/east/BigSteps.gd"
## 학교 쪽 화강암 계단. N110·N107·N103 사진에서 읽었다.
## 닳은 긴 돌을 이어 놓은 스물여덟 단, 왼쪽의 갓돌, 오른쪽의 좁은 턱, 아래 양옆의 돌기둥이다.
## 단의 자리는 tools/world/school_front.py의 lips를 따른다. 왼쪽 시멘트 비탈은 GateHouse.gd에서 깐다.
const PILLARS := [Vector2(282.30,183.42),Vector2(277.52,181.47)]
const CURB := ["7d7a74","88857e","726f69","8f8b83"]

func build_steps_up(record: Dictionary,village: Node3D,height: Callable) -> void:
	level_of = height
	if record.is_empty():
		return
	var lips: Array = record.lips
	granite(lips,village,"SchoolGranite")
	var rng := RandomNumberGenerator.new()
	rng.seed = 107
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 2:
		# 갓돌은 세 단마다 하나씩 비탈을 따라 놓였다.
		var wide := .24 if side==0 else .20
		var i := 0
		while i<lips.size()-1:
			var j := mini(i+rng.randi_range(3,5),lips.size()-1)
			var a := foot_of(lips[i],side)
			var c := foot_of(lips[j],side)
			var out := (foot_of(lips[i],side)-foot_of(lips[i],1-side)).normalized()
			a += out*(wide*.5-.02)
			c += out*(wide*.5-.02)
			var turn := Basis.looking_at(c-a)
			Stones.block(st,Transform3D(turn,(a+c)*.5+Vector3.UP*(-.06+rng.randf_range(-.008,.008))),Vector3(wide,.36,a.distance_to(c)+.004),Color(CURB[rng.randi()%4]),rng,.016)
			i = j
	# 돌기둥 둘. 새긴 글은 지어내지 않고 비워 둔다.
	for k in 2:
		var p: Vector2 = PILLARS[k]
		var y := 18.84
		var axes := Basis(Vector3.UP,.355)
		Stones.block(st,Transform3D(axes,Vector3(p.x,y+1.55,-p.y)),Vector3(.35,3.12,.35),Color("8d8983"),rng,.016)
		Stones.block(st,Transform3D(axes,Vector3(p.x,y+3.13,-p.y)),Vector3(.27,.07,.27),Color("8a867f"),rng,.022)
		Stones.block(st,Transform3D(axes,Vector3(p.x,y+.03,-p.y)),Vector3(.66,.24,.66),Color("77736c"),rng,.026)
		feet.append(Vector3(p.x,y,-p.y))
	Stones.blocks_done(st,self,village,"SchoolCurbs",true)
	round_pine(Vector3(281.05,22.0,-188.35))

# 둥근 층으로 다듬은 소나무(N103). 층마다 속을 채운 덩이 위에 짧은 솔잎을 촘촘히 세운다.
func round_pine(foot: Vector3) -> void:
	const PADS := [[0.,2.72,0.,.95,.44],[-.82,2.08,.10,.60,.32],[.60,1.78,-.12,.86,.37],[.05,1.12,.22,.64,.38],[.98,1.32,-.38,.36,.22],[-.52,1.50,-.40,.42,.22]]
	const NEEDLES := ["3f5a2a","4d6a31","334c24","5b7a39"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 103
	var right := Vector3(.9375,0,-.3481)
	var back := Vector3(-.3481,0,-.9375)
	var cores: Array[Transform3D] = []
	var tufts := {}
	for tint: String in NEEDLES:
		tufts[tint] = []
	var spine := [foot-Vector3.UP*.4,foot+Vector3.UP*.55+right*.10,foot+Vector3.UP*1.2-right*.06,foot+Vector3.UP*1.9+right*.08,foot+Vector3.UP*2.6]
	for k in 4:
		span(spine[k],spine[k+1],.17-.03*k,.17-.03*k,["54463a","5f5042"][k%2])
	for pad: Array in PADS:
		var c := foot+right*float(pad[0])+Vector3.UP*float(pad[1])+back*float(pad[2])
		var wide: float = pad[3]
		var high: float = pad[4]
		var root: Vector3 = spine[clampi(int(float(pad[1])/.65),1,4)]
		span(root,c-Vector3.UP*high*.45,.07,.07,"4a3e34")
		cores.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(wide*.93,high*.90,wide*.93)),c))
		for q in int(1500*wide*(wide+high)):
			var a := rng.randf()*TAU
			var up := rng.randf_range(-.62,1.)
			var h := sqrt(1.-up*up)
			# 아랫면은 납작하고 가위로 다듬은 윗면은 고르다.
			var out := Vector3(cos(a)*h,up*1.5,sin(a)*h).normalized()
			var side := out.cross(Vector3(sin(a*3.),.1,cos(a*3.))).normalized()
			var bump := 1.+.035*sin(a*5.+up*4.)+rng.randf_range(-.03,.03)
			var at := c+Vector3(cos(a)*h*wide,up*high*(1. if up>0. else .75),sin(a)*h*wide)*bump
			tufts[NEEDLES[rng.randi()%4]].append(Transform3D(Basis(side,out,side.cross(out)).scaled_local(Vector3.ONE*rng.randf_range(.085,.125)),at))
	var ball := SphereMesh.new()
	ball.radius = 1.
	ball.height = 2.
	ball.radial_segments = 28
	ball.rings = 14
	needles(ball,cores,"26381b",true)
	for tint: String in tufts:
		needles(needle_tuft(),tufts[tint],tint,false)
	close("SchoolPine_")
	feet.append(foot)

# 이 계단의 때운 시멘트는 돌과 색이 비슷하다(N103).
func cement(rng: RandomNumberGenerator) -> Color:
	return Color(Color("8b8a86").darkened(rng.randf_range(.0,.22)),.55)
