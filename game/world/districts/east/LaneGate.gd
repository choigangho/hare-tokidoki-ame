extends "res://world/districts/east/PathHouse.gd"
## 골목 동쪽 끝(N108·N106·N104·N101). 화강암 석축과 그 위의 물때 낀 콘크리트 담, 기와 대문과 화강암 단, 창고집 앞면, 남색 골함석지붕, 종려나무다.
## 자리는 LaneEnd.gd의 대문(GATE_AT)과 HillEnd.gd의 돌계단(RISE_FOOT)에 맞췄고 높이는 네 지점 사진에서 함께 쟀다.
## 대문 안쪽과 창고집의 문 안은 사진에 보이지 않아 어둡게만 두었다.
const CarvedWall := preload("res://world/districts/east/CarvedWall.gd")
const GATE_AT := Vector3(335.95,0,-178.0)
const GATE_X := Vector3(.888,0,-.46)
const GATE_W := 3.05
const GATE_GROUND := 14.93
const GATE_FLOOR := 15.705
const GREYS := ["b4b6b2","c2c3be","a7aaa7","cbc9c0","9b9f9e","bdb9ac","aeb1ae","c6bfae","969a99","b9b9b2","a9adab"]
const WARM_GREYS := ["aca89d","9d9a91","b8b2a4","a6a39a","918f89","b0aa9d","bcb6a8"]
# 석축 앞선과 아래, 돌 윗선, 콘크리트 윗선
const FRONT := [Vector2(338.72,179.16),Vector2(340.52,180.12),Vector2(342.2,180.80),Vector2(343.25,181.12)]
const FRONT_LOW := [14.62,14.45,14.05,13.3]
const FRONT_STONE := [17.22,17.18,17.12,17.05]
const FRONT_TOP := [17.98,17.82,17.64,17.52]
const RISE_FOOT := Vector2(344.95,182.35)
const RISE_UP := Vector2(-.286,.958)
const STORE_AT := Vector3(348.95,0,-181.65)

func build_gate(village: Node3D,height: Callable) -> void:
	start(village,height)
	dice.seed = 1080
	world_frame()
	stone_faces()
	cement_tops()
	drain_tiles()
	close("LaneGateWall_")
	gate()
	close("LaneGate_")
	store()
	close("LaneStore_")
	world_frame()
	navy_roof()
	close("LaneNavy_")
	old_palm(Vector3(343.4,12.3,-174.5))
	close("LanePalm_")
	cut_tree(Vector3(342.1,17.5,-183.1),1.0,41)
	close("LaneGateTree_")
	leaves_over_walls()
	creepers()
	finish_coats()
	gear.finish()

func rise_at(a: float,s: float) -> Vector2:
	return RISE_FOOT+Vector2(.958,.286)*a+RISE_UP*s

func gate_at(x: float,z: float) -> Vector2:
	var p := GATE_AT+GATE_X.normalized()*x+GATE_X.normalized().cross(Vector3.UP)*z
	return Vector2(p.x,-p.z)

# --- 석축 ----------------------------------------------------------------------

func granite_face(face: CarvedWall,title: String) -> void:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = face.mesh()
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = HarePictures.gen("p_stone_grain","Color")
	skin.normal_enabled = true
	skin.normal_texture = HarePictures.gen("p_stone_grain","NormalGL")
	skin.normal_scale = .8
	skin.roughness = .92
	skin.uv1_scale = Vector3(1./1.0,1./1.0,1.)
	skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	node.material_override = skin
	add_child(node)

func dress(face: CarvedWall,tones: Array) -> void:
	face.tones = tones
	face.roundness = .30
	face.mortar = 1.
	face.mud = Color(.74,.735,.70)
	face.drip = .24
	face.quoin = Vector3(.50,.92,.56)

func stone_faces() -> void:
	var turn_at := rise_at(-.93,-.18)
	var line := FRONT+[turn_at]
	var low := FRONT_LOW+[12.8]
	var stone := FRONT_STONE+[17.02]
	var side := gate_at(GATE_W+.02,-2.6)
	var up := rise_at(-.93,5.9)
	# 골목 쪽 긴 면
	var face := CarvedWall.new(line,low,stone,-1.,.12,1081,.17,[side,up])
	dress(face,GREYS)
	face.backing()
	face.fill(.40,[0,1],.018,.013)
	granite_face(face,"LaneGateStone")
	# 대문 쪽으로 돌아 들어간 면은 네모로 다듬은 돌이다.
	var inner := CarvedWall.new([side,line[0]],[15.4,14.62],[17.22,17.22],-1.,.03,1082,.24,[null,line[1]])
	dress(inner,WARM_GREYS)
	inner.backing()
	inner.ashlar(.62,.44,.010,.022)
	granite_face(inner,"LaneGateStoneIn")
	# 돌계단을 따라 오르는 면
	var climb := CarvedWall.new([turn_at,rise_at(-.93,2.4),up],[12.8,14.4,16.1],[17.02,17.04,17.35],-1.,.10,1083,.24,[line[3],null])
	dress(climb,GREYS)
	climb.backing()
	climb.fill(.40,[0],.018,.013)
	granite_face(climb,"LaneGateStoneUp")
	# 대문 왼쪽: 골목 석축(GableLane.gd)의 끝이 대문까지 꺾여 들어간다.
	var west := CarvedWall.new([gate_at(-.75,.10),gate_at(-.02,.10),gate_at(-.02,-2.6)],[14.5,14.5,15.4],[18.16,18.16,18.16],-1.,.03,1084,.30)
	dress(west,["989389","8b877f","a39c90","918c83","aaa396","827e77"])
	west.backing()
	west.ashlar(.70,.48,.010,.024)
	granite_face(west,"LaneGateStoneWest")
	var a := gate_at(-.28,.12)
	var c := gate_at(-.28,-2.6)
	var m := (a+c)*.5
	solid("skin_mud",m.x,18.18,-m.y,.62,.09,2.78,"77756e",.018,Basis(GATE_X.normalized(),Vector3.UP,GATE_X.normalized().cross(Vector3.UP)))
	# 석축 속을 막는다.
	for item: Array in [[line[0],line[1]],[line[1],line[2]],[line[2],line[3]],[line[3],turn_at],[turn_at,rise_at(-.93,2.4)],[rise_at(-.93,2.4),up]]:
		var p: Vector2 = item[0]
		var q: Vector2 = item[1]
		var u := Vector3(q.x-p.x,0,-(q.y-p.y)).normalized()
		var n := u.cross(Vector3.UP)
		if p==line[0]:
			p = p.lerp(q,.30)
		var mid := Vector3((p.x+q.x)*.5,15.0,-(p.y+q.y)*.5)-n*.26
		solid("plain",mid.x,mid.y,mid.z,p.distance_to(q)+.02,4.4,.36,"57534b",.004,Basis(u,Vector3.UP,n))

# 석축 위의 콘크리트 담. 윗면에서 검은 물때가 줄줄이 흘러내렸다.
func cement_tops() -> void:
	var turn_at := rise_at(-.93,-.18)
	var up := rise_at(-.93,5.9)
	var line := [gate_at(GATE_W+.02,-2.6)]+FRONT+[turn_at,rise_at(-.93,2.4),up]
	var low := [17.22]+FRONT_STONE+[17.02,17.04,17.35]
	var top := [17.98]+FRONT_TOP+[17.50,17.62,18.05]
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var u := Vector3(c.x-a.x,0,-(c.y-a.y)).normalized()
		var n := u.cross(Vector3.UP)
		var long := a.distance_to(c)
		var parts := maxi(1,ceili(long/.10))
		var out := n*.012
		for k in parts:
			for j in 9:
				var p := []
				var tones := []
				for q: Array in [[k,j],[k+1,j],[k+1,j+1],[k,j+1]]:
					var t := float(q[0])/parts
					var s := a.lerp(c,t)
					var y0 := lerpf(low[i],low[i+1],t)
					var y1 := lerpf(top[i],top[i+1],t)
					var y := lerpf(y0-.03,y1,q[1]/9.)
					p.append(Vector3(s.x,y,-s.y)+out)
					var run := s.x*1.1+s.y*.7
					var streak := noise(Vector2(run*4.6,y*.5))*.55+noise(Vector2(run*13.,y*1.1+3.))*.45
					var fall := smoothstep(.46,.78,streak+.30*(y-y0)/(y1-y0))
					tones.append(Color("a5a59f").lerp(Color("8f908b"),noise(Vector2(run*.8,y*1.4))).lerp(Color("42433f"),.78*fall))
				soft_quad("skin_mud",p,[n,n,n,n],p.map(func(v: Vector3) -> Vector2: return Vector2(v.x-v.z*.6,v.y)),tones)
		var m := (a+c)*.5
		var lift: float = (top[i]+top[i+1])*.5
		var axes := Basis(u,Vector3.UP,n)*Basis(Vector3.BACK,atan2(float(top[i+1])-float(top[i]),long))
		var at := Vector3(m.x,lift-.05,-m.y)-n*.15
		solid("skin_mud",at.x,at.y,at.z,long+.14,.10,.33,"7d7d77",.012,axes)
		var back := Vector3(m.x,(low[i]+lift)*.5-.02,-m.y)-n*.17
		solid("skin_mud",back.x,back.y,back.z,long-.36,lift-low[i]-.04,.27,"8a8a84",.006,Basis(u,Vector3.UP,n))
		if i==0:
			# 대문 쪽 면에는 블록 줄눈이 비친다.
			for y: float in [17.42,17.62,17.82]:
				var j := Vector3(m.x,y,-m.y)+n*.014
				solid("plain",j.x,j.y,j.z,long,.010,.004,"5d594f",.001,Basis(u,Vector3.UP,n))
			for k in 9:
				var s := a.lerp(c,(k+.5)/9.)
				var y := 17.32+.20*(k%3)
				solid("plain",s.x+n.x*.014,y,-s.y+n.z*.014,.010,.20,.004,"5d594f",.001,Basis(u,Vector3.UP,n))

func front_y(x: float) -> float:
	return lerpf(14.86,14.40,clampf((x-338.7)/4.,0.,1.))

# 담 밑을 따라 깐 붉은 타일 덮개와 담에 붙은 헌 관
func drain_tiles() -> void:
	for i in 2:
		var a: Vector2 = FRONT[i]
		var c: Vector2 = FRONT[i+1]
		var u := Vector3(c.x-a.x,0,-(c.y-a.y)).normalized()
		var n := u.cross(Vector3.UP)
		var count := roundi(a.distance_to(c)/.30)
		if i==1:
			count -= 2
		for k in count:
			var p := a.lerp(c,(k+.5)/roundi(a.distance_to(c)/.30))
			var at := Vector3(p.x,0,-p.y)+n*.33
			var y: float = ground.call(Vector2(at.x,at.z))
			if not is_finite(y):
				y = front_y(at.x)
			# 비탈을 따라 눕혀 덮개끼리 틈 없이 잇는다.
			var gap := a.distance_to(c)/roundi(a.distance_to(c)/.30)
			var ahead: float = ground.call(Vector2(at.x+u.x*.3,at.z+u.z*.3))
			var behind: float = ground.call(Vector2(at.x-u.x*.3,at.z-u.z*.3))
			var fall := (ahead-behind)/.6 if is_finite(ahead) and is_finite(behind) and absf(ahead-behind)<.2 else -.11
			var lie := (u+Vector3.UP*fall).normalized()
			var turn := Basis(lie,n.cross(lie),n)
			solid("skin_paint",at.x,y+.020,at.z,gap-.004,.034,.36,["5a2d28","522a26","612f2a","4c2824"][(k*3+i)%4],.004,turn)
			for j in 7:
				var r := at+n*(-.15+j*.05)
				solid("skin_paint",r.x,y+.039,r.z,gap-.02,.008,.016,"663630",.002,turn)
	var s := (FRONT[0] as Vector2).lerp(FRONT[1],.93)
	var n := Vector3(.47,0,.882)
	var foot := Vector3(s.x,14.55,-s.y)+n*.19
	var head := Vector3(s.x,17.06,-s.y)+n*.075
	pipe([head-n*.10,head,foot],.034,"a9aba6","steel",14,.05)
	for t: float in [.12,.55,.9]:
		var p := head.lerp(foot,t)
		solid("steel",p.x,p.y,p.z,.10,.028,.085,"3a3c3e",.003,Basis(Vector3(.882,0,-.47),Vector3.UP,n))

# --- 대문 ----------------------------------------------------------------------

func gate() -> void:
	wall = Transform3D(Basis(GATE_X.normalized(),Vector3.UP,GATE_X.normalized().cross(Vector3.UP)),GATE_AT)
	const W := GATE_W
	const F := GATE_FLOOR
	const Z := -2.35
	const DARK := "2f231b"
	const PLANK := "3a2b21"
	# 다듬은 화강암 다섯 단. 단코가 밝고 뒤쪽 구석에 때가 앉았다.
	for i in 5:
		var y := GATE_GROUND+.155*(i+1)
		var parts := [0.,1.32,W-.52] if i%2 else [0.,1.74,W-.52]
		for k in 2:
			var a: float = parts[k]+(.02 if k else -.10)
			var c: float = parts[k+1]
			solid("skin_mud",(a+c)*.5,y-.24,-.24-i*.33,c-a-.008,.48,.40,["9a9b97","a3a39e","929390"][(i+k)%3],.014)
		# 두 돌의 이음매를 메운 회
		solid("skin_mud",parts[1]+.01,y-.25,-.25-i*.33,.06,.48,.40,"77756e",.002)
		solid("skin_mud",(W-.52)*.5,y-.150,-.052-i*.33,W-.55,.012,.03,"4f4c45",.002)
	solid("skin_mud",(W-.5)*.5-.06,F-.10,-2.35,W-.40,.20,1.05,"989893",.010)
	solid("skin_mud",(W-.5)*.5,F-.35,-2.9,W-.4,.5,2.2,"6d695f",.010)
	# 오른쪽의 비스듬한 시멘트 턱
	var tilt := Basis(Vector3.RIGHT,atan2(.80,1.72))
	solid("skin_mud",W-.27,GATE_GROUND+.42,-.92,.46,.22,1.98,"969691",.020,tilt)
	solid("skin_mud",W-.27,GATE_GROUND-.02,-.86,.45,.84,1.86,"83837e",.012)
	# 기둥과 인방
	for x: float in [.16,W-.16]:
		solid("wood",x,F+1.18,Z,.19,2.36,.19,DARK,.008)
		solid("skin_stone",x,F+.05,Z,.30,.12,.30,"86827a",.012)
	patch("skin_paint",Vector3(.02,F,Z-.04),Vector3(.16,0,0),Vector3(0,2.3,0),Color("a59c85"),.3)
	solid("wood",W*.5,F+2.32,Z,W+.06,.20,.18,DARK,.008)
	solid("wood",W*.5,F+2.02,Z+.01,W-.36,.11,.12,PLANK,.005)
	solid("wood",W*.5,F+.03,Z+.01,W-.36,.07,.16,"4a3a2d",.005)
	# 인방 위의 어두운 널
	patch("wood",Vector3(.2,F+2.07,Z-.03),Vector3(W-.4,0,0),Vector3(0,.18,0),Color("241b15"),.3)
	# 처마 밑에 건 대나무
	pipe([Vector3(.22,F+2.16,Z+.17),Vector3(W-.24,F+2.13,Z+.17)],.030,"a88546","wood",14)
	for k in 6:
		var x := .5+k*.42
		pipe([Vector3(x,F+2.157-(x-.22)*.0115,Z+.17),Vector3(x+.012,F+2.157-(x-.22)*.0115,Z+.17)],.034,"8c6c38","wood",14)
	for x: float in [.62,W-.66]:
		pipe([Vector3(x,F+2.12,Z+.17),Vector3(x,F+2.26,Z+.12)],.006,"2b2622","steel",6)
	# 살문 두 짝: 뒤 널, 세로 살, 가로 띠
	patch("wood",Vector3(.25,F+.06,Z-.055),Vector3(W-.5,0,0),Vector3(0,1.92,0),Color("120e0b"),.3)
	for leaf_i in 2:
		var x0 := .26 if leaf_i==0 else W*.5+.02
		var x1 := W*.5+.05 if leaf_i==0 else W-.26
		var z := Z+.02-leaf_i*.045
		for x: float in [x0+.035,x1-.035]:
			solid("wood",x,F+1.02,z,.07,1.92,.042,DARK,.004)
		for y: float in [.10,.42,.50,1.22,1.30,1.94]:
			solid("wood",(x0+x1)*.5,F+y,z+.002,x1-x0-.10,.045,.036,"35271e",.003)
		var bars := 13
		for i in bars:
			solid("wood",lerpf(x0+.10,x1-.10,i/(bars-1.)),F+1.02,z-.004,.026,1.84,.028,["35271e","3d2d22","2d211a"][(i*2+leaf_i)%3],.003)
	solid("skin_paint",.52,F+1.40,Z+.052,.050,.20,.012,"d6d2c4",.003)
	solid("steel",W*.5-.03,F+.98,Z+.046,.020,.11,.008,"8f8b7f",.002)
	# 왼쪽 벽의 작은 이름판 자리(글자 없음)와 초인종
	solid("skin_paint",.10,F+1.42,Z+.108,.065,.17,.014,"cfcbbd",.003)
	solid("steel",.10,F+1.22,Z+.106,.055,.075,.016,"5d5e5c",.004)
	gate_roof(Z)
	# 푸른 유약 화분과 가는 올리브 나무
	olive(Vector3(W-.62,F,-1.72))
	for i in 10:
		feet.append(wall*Vector3(W*i/9.,F,Z+.25))
	world_frame()

func gate_roof(mid: float) -> void:
	const W := GATE_W
	var top := GATE_FLOOR+3.02
	var low := GATE_FLOOR+2.42
	var home_wall := wall
	for side in 2:
		wall = home_wall*(Transform3D(Basis.IDENTITY,Vector3(-.55,0,mid)) if side==0 else Transform3D(Basis(Vector3.LEFT,Vector3.UP,Vector3.FORWARD),Vector3(W+.55,0,mid)))
		var wide := W+1.1
		eave(0,wide,low,top,1.22,.0,"4a4b4a")
		# 처마 밑 서까래와 널
		var tilt := Basis(Vector3.RIGHT,atan2(top-low,1.22))
		solid("wood",wide*.5,(top+low)*.5-.085,.60,wide-.06,.024,1.30,"30251d",.003,tilt)
		for k in 14:
			solid("wood",.14+k*(wide-.28)/13.,(top+low)*.5-.125,.60,.045,.055,1.30,"3b2d23",.004,tilt)
		solid("wood",wide*.5,low-.12,1.14,wide-.04,.075,.030,"3f3025",.004)
	wall = home_wall
	for k in 3:
		solid("bare",W*.5,top+.05+k*.052,mid,W+1.14,.050,.27-k*.06,["3d3f40","454748","4c4e4e"][k],.010)
	pipe([Vector3(-.57,top+.225,mid),Vector3(W+.57,top+.225,mid)],.070,"4a4c4d","bare",14)
	for x: float in [-.57,W+.57]:
		pipe([Vector3(x-.03,top+.13,mid),Vector3(x+.03,top+.13,mid)],.125,"3f4142","bare",18)
	# 처마를 받친 도리
	for z: float in [.98,-.98]:
		solid("wood",W*.5,GATE_FLOOR+2.37,mid+z,W+.9,.11,.10,"30251d",.006)
	for x: float in [.16,W-.16]:
		solid("wood",x,GATE_FLOOR+2.40,mid,.13,.13,2.15,"30251d",.006)

func olive(foot: Vector3) -> void:
	var ring := [[.0,.17],[.02,.19],[.12,.235],[.26,.262],[.36,.255],[.405,.275],[.43,.272]]
	for i in ring.size()-1:
		for k in 28:
			var p := []
			var ns := []
			for q: Array in [[i,k],[i,k+1],[i+1,k+1],[i+1,k]]:
				var a := TAU*float(q[1])/28.
				p.append(foot+Vector3(cos(a)*ring[q[0]][1],ring[q[0]][0],sin(a)*ring[q[0]][1]))
				ns.append(Vector3(cos(a),.0,sin(a)))
			if (p[1]-p[0] as Vector3).cross(p[3]-p[0]).dot(ns[0])<0.:
				p = [p[1],p[0],p[3],p[2]]
				ns = [ns[1],ns[0],ns[3],ns[2]]
			quad("gloss_pot",p,ns,[Vector2.ZERO,Vector2(.1,0),Vector2(.1,.1),Vector2(0,.1)],Color("22394a").lerp(Color("35586b"),noise(Vector2(k*.4,i*1.3))))
	pipe([foot+Vector3(0,.37,0),foot+Vector3(0,.385,0)],.25,"3a3128","skin_mud",20)
	var at := foot+Vector3.UP*.38
	var keep := wall
	limb_thin([at,at+Vector3(.02,.35,.01),at+Vector3(-.02,.75,.02),at+Vector3(.03,1.12,0)],.016)
	for i in 58:
		var t := .30+.70*dice.randf()
		var a := dice.randf()*TAU
		var root := at+Vector3(.02*sin(t*5.),1.12*t,.01)
		var tip := root+Vector3(cos(a),.75,sin(a)).normalized()*lerpf(.36,.20,t)*dice.randf_range(.7,1.15)
		pipe([root,tip],.0035,"5a5344","wood",5)
		for k in 9:
			var p := root.lerp(tip,.25+.09*k)
			var b := a+k*2.1
			leaf_blade(p,Vector3(cos(b),.35,sin(b)).normalized(),.066,.0100,["5d6b4c","6c7a5a","4f5d42"][k%3])
	wall = keep

func limb_thin(points: Array,r: float) -> void:
	pipe(points,r,"5b5143","wood",8,.06)

# 양면으로 보이는 가는 잎 한 장
func leaf_blade(p: Vector3,way: Vector3,long: float,wide: float,tint: String) -> void:
	var side := way.cross(Vector3.UP).normalized()*wide
	var n := side.cross(way).normalized()
	if n.y<0.:
		n = -n
	var tip := p+way*long
	var mid := p+way*long*.45
	quad("cloth",[p,mid+side,tip,mid-side],[n,n,n,n],[Vector2.ZERO,Vector2(.01,0),Vector2(.01,.01),Vector2(0,.01)],Color(tint))
	quad("cloth",[p,mid-side,tip,mid+side],[-n,-n,-n,-n],[Vector2.ZERO,Vector2(.01,0),Vector2(.01,.01),Vector2(0,.01)],Color(tint).darkened(.12))

func recipe(skin: String) -> Array:
	return super.recipe("skin_paint" if skin=="gloss_pot" else skin)

# --- 창고집 --------------------------------------------------------------------

# 앞면. x는 북쪽 모서리에서 남쪽으로, z는 골목 쪽으로. 아래층은 끝까지, 위층은 북쪽 여섯 걸음만 올라간다.
func store() -> void:
	var u := Vector3(2.8,0,8.7).normalized()
	wall = Transform3D(Basis(u,Vector3.UP,u.cross(Vector3.UP)),STORE_AT)
	const W := 9.3
	const UP := 6.35
	const SLAB := 16.02
	const EAVE := 18.05
	const PEAK := 18.98
	const DEEP := 6.3
	const Z := .14
	const WHITE := "b4b1a7"
	const CREAM := "a59b7c"
	var door := [1.95,3.75,13.05,15.35]
	ledge(-.1,W,SLAB-.05,1.5,.30)
	ledge(-.1,UP,EAVE+.1,1.1,.25)
	# 아래층 흰 판벽
	for part: Array in [[-.1,door[0],9.6,SLAB],[door[0],door[1],9.6,door[2]],[door[0],door[1],door[3],SLAB],[door[1],W,9.6,SLAB]]:
		patch("skin_paint",Vector3(part[0],part[2],Z),Vector3(part[1]-part[0],0,0),Vector3(0,part[3]-part[2],0),Color(WHITE),.35)
	for x: float in [.9,4.75,5.95,7.15,8.35]:
		solid("plain",x,(12.4+SLAB)*.5,Z+.002,.010,SLAB-12.4,.005,"7f7c72",.001)
	solid("skin_mud",W*.5,12.0,Z+.03,W+.1,1.7,.07,"807c72",.008)
	# 검은 천을 친 입구
	patch("plain",Vector3(door[0],door[2],Z-.35),Vector3(door[1]-door[0],0,0),Vector3(0,door[3]-door[2],0),Color("0e0d0c"),.4)
	for x: float in [door[0],door[1]]:
		solid("wood",x,(door[2]+door[3])*.5,Z-.10,.07,door[3]-door[2]+.06,.30,"5f5b52",.005)
	var folds := []
	for j in 9:
		var row := []
		for i in 45:
			var t := i/44.
			var v := j/8.
			row.append(Vector3(lerpf(door[0]+.03,door[1]-.03,t),lerpf(door[3]-.04,door[2]+.10,v)+.02*sin(t*9.),Z-.06+(.012+.022*v)*sin(t*62.+.8*sin(t*13.))))
		folds.append(row)
	drape(folds,1.,Color("211e1b"))
	pipe([Vector3(door[0],door[3]-.03,Z-.05),Vector3(door[1],door[3]-.03,Z-.05)],.013,"8b8d8a","steel",10)
	# 오른쪽에 붙은 셔터 상자와 옆 창
	solid("skin_paint",4.02,15.52,Z+.16,1.0,.26,.34,"a8a79f",.010)
	solid("steel",4.02,14.2,Z+.035,.86,2.35,.05,"9b9c96",.006)
	for k in 11:
		solid("steel",4.02,13.18+k*.205,Z+.064,.84,.012,.012,"7d7e79",.002)
	for x: float in [6.55,8.05]:
		solid("steel",x,14.62,Z+.02,1.12,1.02,.05,"8d8f8a",.005)
		patch("plain",Vector3(x-.50,14.17,Z+.047),Vector3(.49,0,0),Vector3(0,.90,0),Color("5a6362"),.4)
		patch("plain",Vector3(x+.01,14.17,Z+.049),Vector3(.49,0,0),Vector3(0,.90,0),Color("6b7472"),.4)
		solid("steel",x,14.62,Z+.055,.035,.92,.014,"9da09a",.002)
		solid("steel",x,14.09,Z+.08,1.2,.03,.12,"8d8f8a",.004)
	# 두 층 사이로 내민 콘크리트 차양
	solid("skin_mud",W*.5-.02,SLAB+.10,Z+.42,W+.35,.20,1.05,"a19d92",.014)
	solid("skin_mud",W*.5-.02,SLAB-.02,Z+.40,W+.28,.05,.98,"6b675e",.006)
	# 위층: 흰 미늘판, 박공의 비치는 골함석
	var lap_y := SLAB+.2
	patch("plain",Vector3(0,lap_y,Z+.006),Vector3(UP,0,0),Vector3(0,1.5,0),Color("6f6c64"),.5)
	for k in 8:
		var y := lap_y+k*.175
		solid("skin_paint",UP*.5,y+.0875,Z+.02,UP+.06,.169,.040,Color(WHITE).lightened(.06+.02*sin(k*2.1)).to_html(false),.004)
	var crown := func(x: float) -> float: return EAVE+(PEAK-EAVE)*(1.-absf(x-UP*.5)/(UP*.5))
	var ribs := roundi(UP/.076)*4
	for i in ribs:
		var x0 := UP*i/ribs
		var x1 := UP*(i+1)/ribs
		var z0 := Z+.02+.011*sin(TAU*i/4.)
		var z1 := Z+.02+.011*sin(TAU*(i+1)/4.)
		var n := Vector3(-(z1-z0),0,x1-x0).normalized()
		var y0 := lap_y+1.38
		quad("bare",[Vector3(x0,y0,z0),Vector3(x1,y0,z1),Vector3(x1,crown.call(x1)-.06,z1),Vector3(x0,crown.call(x0)-.06,z0)],[n,n,n,n],[Vector2(x0,0),Vector2(x1,0),Vector2(x1,1),Vector2(x0,1)],Color(CREAM).darkened(.12*(.5+.5*sin(TAU*(i+2.5)/4.))+.10*noise(Vector2(x0*.8,2.))),.3)
	solid("wood",UP*.5,lap_y+1.40,Z+.045,UP+.04,.05,.03,"6f675a",.004)
	# 지붕과 뒤쪽 몸체
	solid("skin_paint",W*.5,12.9,-DEEP*.5+.05,W,6.4,DEEP,"8f8b80",.01)
	solid("skin_paint",UP*.5,17.0,-DEEP*.5+.05,UP,2.2,DEEP,"9b9688",.01)
	for side: float in [-1.,1.]:
		var top := Vector3(UP*.5,PEAK+.03,0)
		var foot := Vector3(UP*.5+side*(UP*.5+.42),PEAK+.03-(PEAK-EAVE)*(UP*.5+.42)/(UP*.5),0)
		var run := foot-top
		var ax := Basis(run.normalized(),Vector3.BACK.cross(run.normalized()),Vector3.BACK)
		var m := (top+foot)*.5
		solid("steel",m.x,m.y,-DEEP*.5+.24,run.length()+.02,.045,DEEP+1.0,"5b5e5f",.006,ax)
		solid("wood",m.x,m.y-.075,Z+.60,run.length()+.02,.13,.030,"6d5f4e",.005,ax)
		solid("wood",m.x,m.y-.055,Z+.30,run.length()-.05,.03,.62,"857a68",.004,ax)
	pipe([Vector3(UP+.24,EAVE-.08,Z+.40),Vector3(UP+.24,EAVE-.24,Z+.12),Vector3(UP+.24,SLAB+.25,Z+.12)],.036,"a19a89","steel",12,.08)
	pipe([Vector3(.55,SLAB-.02,Z+.10),Vector3(.55,12.6,Z+.10)],.040,"a8a293","steel",12)
	for y: float in [15.2,14.0,13.1]:
		solid("steel",.55,y,Z+.06,.12,.028,.10,"8d897d",.003)
	# 문 앞 낮은 난간
	var rail := func(x: float) -> float: return 13.35-(x-.7)*.225
	pipe([Vector3(.7,rail.call(.7),.75),Vector3(7.8,rail.call(7.8),.75)],.022,"8f9391","steel",12)
	pipe([Vector3(.7,rail.call(.7)-.42,.75),Vector3(7.8,rail.call(7.8)-.42,.75)],.018,"8f9391","steel",12)
	for x: float in [.7,2.4,4.2,6.0,7.8]:
		pipe([Vector3(x,rail.call(x)+.01,.75),Vector3(x,rail.call(x)-1.25,.75)],.022,"858987","steel",12)

# --- 남색 골함석지붕 -------------------------------------------------------------

# 골목 아래 두 집 가운데 동쪽 채. 몸체는 HillTerrace.gd timber_row다.
func navy_roof() -> void:
	var u := Vector3(17.35,0,-8.85)/19.477
	wall = Transform3D(Basis(u,Vector3.UP,u.cross(Vector3.UP)),Vector3(323.75,0,-159.95))
	const X0 := 10.75
	const X1 := 19.75
	const FRONT_Z := -.10
	const BACK_Z := -6.95
	const LOW := 13.60
	const TOP := 15.42
	const MID := (FRONT_Z+BACK_Z)*.5
	const PITCH := .125
	for side in 2:
		var end := FRONT_Z if side==0 else BACK_Z
		var count := roundi((X1-X0)/PITCH)
		var fall_n := Vector3(0,absf(end-MID),(TOP-LOW)*signf(end-MID)).normalized()
		for i in count:
			var plate := floori(i/8.)
			var tone := Color("1b2430").lerp(Color("232e3b"),fposmod(sin(plate*5.7+side)*37.,1.))
			for m in 4:
				var part: Array = [[0.,.34,0.,0.],[.34,.50,0.,.020],[.50,.84,.020,.020],[.84,1.,.020,0.]][m]
				for j in 6:
					var p := []
					var tones := []
					for q: Array in [[part[0],part[2],j],[part[1],part[3],j],[part[1],part[3],j+1],[part[0],part[2],j+1]]:
						var t := float(q[2])/6.
						var at := Vector3(X0+(i+float(q[0]))*PITCH,lerpf(TOP,LOW,t),lerpf(MID,end,t))+fall_n*(float(q[1])+(.004 if i%8==0 else 0.))
						p.append(at)
						var worn := noise(Vector2(at.x*1.1,at.z*1.7+side*9.))
						tones.append(tone.lerp(Color("48525a"),.40*smoothstep(.52,.85,worn)).lerp(Color("4a3a30"),.55*smoothstep(.72,.95,noise(Vector2(at.x*3.1+4.,at.z*.9)))))
					var n := (p[1]-p[0] as Vector3).cross(p[3]-p[0]).normalized()
					if n.dot(fall_n)<0.:
						n = -n
						p = [p[1],p[0],p[3],p[2]]
						tones = [tones[1],tones[0],tones[3],tones[2]]
					soft_quad("tin",p,[n,n,n,n],p.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.z)),tones,.2)
		var turn := Basis(Vector3.RIGHT,atan2(TOP-LOW,absf(end-MID))*signf(end-MID))
		for x: float in [X0,X1]:
			solid("wood",x,(TOP+LOW)*.5-.07,(MID+end)*.5,.035,.17,Vector2(end-MID,TOP-LOW).length()+.02,"2d2722",.004,turn)
		solid("wood",(X0+X1)*.5,LOW-.07,end,X1-X0,.10,.03,"2d2722",.004)
		pipe([Vector3(X0+.1,LOW-.06,end+.07*signf(end-MID)),Vector3(X1-.1,LOW-.10,end+.07*signf(end-MID))],.048,"58595a","steel",12)
	solid("steel",(X0+X1)*.5,TOP+.035,MID,X1-X0+.06,.05,.36,"1d2732",.012)
	world_frame()

# --- 종려나무 -------------------------------------------------------------------

# 줄기에 묵은 잎이 치마처럼 매달린 종려나무
func old_palm(foot: Vector3) -> void:
	const HIGH := 4.75
	var bend := func(t: float) -> Vector3: return foot+Vector3(.10*sin(t*2.1),HIGH*t,.06*sin(t*3.))
	for i in 40:
		var a: Vector3 = bend.call(i/40.)
		var c: Vector3 = bend.call((i+1.)/40.)
		pipe([a,c+Vector3.UP*.01],.115+.018*(i%2)-.02*i/40.,["4b3f33","564838","3f352b"][i%3],"wood",14)
	# 줄기를 감싼 털과 마른 잎자루
	for i in 420:
		var t := fposmod(i*.6180,1.)
		var a := i*1.7321+sin(i*7.1)
		var out := Vector3(cos(a),0,sin(a))
		var p: Vector3 = bend.call(t)+out*.12
		var drop := lerpf(.10,.30,t)
		leaf_blade(p,(out*.30+Vector3.DOWN).normalized(),drop,.014,["5b4a37","6d5a42","493b2d","7a674c"][i%4])
	var crown: Vector3 = bend.call(1.)
	# 줄기를 치마처럼 감싸고 매달린 묵은 잎
	var rng := RandomNumberGenerator.new()
	rng.seed = 343
	for i in 130:
		var a := rng.randf()*TAU
		var t := i/129.
		var flare := lerpf(.30,.10,t)*rng.randf_range(.6,1.25)
		fan(crown+Vector3.DOWN*(-.05+2.35*t)+Vector3(cos(a),0,sin(a))*.09,Vector3(cos(a)*flare,-1.,sin(a)*flare).normalized(),.14,rng.randf_range(.38,.56),["6a5a46","78674f","5c4e3d","86745a"][i%4],true)
	for i in 34:
		var a := i*2.39996
		var lift := lerpf(1.1,-.55,i/33.)
		fan(crown+Vector3.UP*.10,Vector3(cos(a),lift,sin(a)).normalized(),lerpf(.50,.78,i/33.),.62,["33492a","3f5731","4b6438","2c4025"][i%4],false)

# 부챗살 잎 한 장: 잎자루와 살마다 접힌 가는 조각
func fan(root: Vector3,way: Vector3,stem: float,long: float,tint: String,dry: bool) -> void:
	var tip := root+way*stem+Vector3.DOWN*stem*stem*.16
	pipe([root,root.lerp(tip,.5)+Vector3.UP*.02,tip],.009,"6b7445" if not dry else "473c2f","wood",6,.08)
	var side := way.cross(Vector3.UP).normalized()
	var up := side.cross(way).normalized()
	const RAYS := 22
	for k in RAYS:
		var a := (k/(RAYS-1.)-.5)*(4.3 if not dry else .95)
		var dir := (way*cos(a)+side*sin(a)+up*(.12-.10*absf(a))).normalized()
		var reach := long*(1.-.13*absf(a))*(.92+.16*fposmod(sin(k*12.9+root.x*7.)*43.,1.))
		var bow := tip+dir*reach*.62
		var end := tip+dir*reach+Vector3.DOWN*reach*(.10 if not dry else .22)
		var wide := side.cross(dir).cross(dir).normalized()
		if not wide.is_finite() or wide.length()<.5:
			wide = up
		var across := dir.cross(up).normalized()*.021
		var n := across.cross(dir).normalized()
		if n.y<0.:
			n = -n
		var color := Color(tint).lightened(.05*sin(k*1.7))
		for part: Array in [[tip,bow,.35,1.],[bow,end,1.,.05]]:
			var p: Vector3 = part[0]
			var q: Vector3 = part[1]
			var w0 := across*float(part[2])
			var w1 := across*float(part[3])
			for face: float in [1.,-1.]:
				quad("cloth",[p-w0*face,q-w1*face,q+w1*face,p+w0*face],[n*face,n*face,n*face,n*face],[Vector2.ZERO,Vector2(.01,0),Vector2(.01,.01),Vector2(0,.01)],color.darkened(0. if face>0. else .10))

# 대문 왼쪽 담 위로 넘친 잔잎과 오른쪽 담 너머 굽은 나무의 잎
func leaves_over_walls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1041
	var spots: Array[Transform3D] = []
	for i in 230:
		var back := rng.randf_range(-3.2,-.10)
		var p := gate_at(-.30-absf(rng.randfn(0.,.38)),back)
		var high := 18.12+rng.randf()*(.55+.75*smoothstep(0.,-1.4,back))
		spots.append(Transform3D(Basis(Vector3(rng.randf(),0,rng.randf()).normalized(),rng.randf_range(-.7,.7))*Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.36,.60)),Vector3(p.x,high,-p.y)))
	for hub: Vector3 in [Vector3(341.0,19.95,-182.9),Vector3(343.35,19.95,-183.4),Vector3(342.1,20.0,-182.4)]:
		for i in 34:
			var q := hub+Vector3(rng.randfn(0.,.30),rng.randfn(0.,.17),rng.randfn(0.,.30))
			spots.append(Transform3D(Basis(Vector3(rng.randf(),0,rng.randf()).normalized(),rng.randf_range(-.9,.9))*Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.26,.42)),q))
	plant(spots,"LaneGateLeaves")

# --- 담쟁이 --------------------------------------------------------------------

# 계단 남쪽 낮은 막돌담(HillEnd.gd)과 석축 윗선, 철망 끝을 덮은 담쟁이
func creepers() -> void:
	var ivy := preload("res://world/nature/BankPlants.gd").new()
	ivy.name = "LaneGateIvy"
	add_child(ivy)
	ivy.leaves.rng.seed = 1040
	var rng: RandomNumberGenerator = ivy.leaves.rng
	# 두 단 담(HillEnd.gd)의 윗담 갓에서 양쪽으로 늘어지고, 아랫담에는 드문드문 내려온다.
	var rows := [[[Vector2(341.45,176.30),Vector2(343.6,176.66),Vector2(345.58,177.04)],[15.42,15.36,15.22],.050,.62,.95,.20,.62,.20],
		[[Vector2(341.95,177.36),Vector2(343.4,177.54),Vector2(345.55,177.88)],[14.54,14.44,14.12],.085,.75,0.,.15,.55,.02]]
	for row: Array in rows:
		for i in row[0].size()-1:
			var a: Vector2 = row[0][i]
			var c: Vector2 = row[0][i+1]
			var u := Vector3(c.x-a.x,0,-(c.y-a.y)).normalized()
			var count := ceili(a.distance_to(c)/float(row[2]))
			for k in count:
				var t := (k+rng.randf())/count
				var p := a.lerp(c,t)
				# 덩어리져 자란다.
				var thick := .55+.45*sin(p.x*4.3+1.)*sin(p.x*1.7)
				for side: float in [1.,-1.]:
					if rng.randf()>float(row[4] if side>0. else row[3]*thick*1.5):
						continue
					var way := u.cross(Vector3.UP)*side
					var turn := Basis(Vector3.UP.cross(way).normalized(),Vector3.UP,way)
					ivy.tendril(ivy,Vector3(p.x,lerpf(row[1][i],row[1][i+1],t)+rng.randf_range(-.03,.04),-p.y)+way*(float(row[7])+rng.randf_range(.0,.05)),rng.randf_range(row[5],row[6]),rng.randf()*TAU,true,turn)
	ivy.finish_bank()
