extends "res://world/buildings/Structure.gd"
## 육교 옆 녹나무 아래. 앉으면 감나무 사이로 선로와 바다가 보인다.
const SEAT := Vector3(244.94,11.21,-131.85)
const TAP := Vector3(244.06,10.80,-126.66)
const CAT := Vector3(247.65,10.53,-128.65)
const REST := SEAT+Vector3(.026,1.28,.09)
const VIEW := Vector3(254,10.3,-102)
const IRON := "395850"
const DARK := "383936"
const STEEL := "afb8b5"
const SHELL := "eeb255"
const WHITE := "fff1d3"
const ANGLE := .255
var rounds := {}

static func by_seat(eye: Vector3) -> bool:
	var p := (eye-SEAT).rotated(Vector3.UP,-ANGLE)
	return absf(p.x)<1.06 and p.z>.57 and p.z<1.39 and absf(p.y-1.5)<.25

static func blocked(at: Vector2) -> bool:
	if at.x<243 or at.x>249 or at.y< -133 or at.y> -125:
		return false
	var p := (at-Vector2(SEAT.x,SEAT.z)).rotated(ANGLE).abs()
	if p.x<1.37 and p.y<.554:
		return true
	if at.distance_squared_to(Vector2(TAP.x,TAP.z))<.63*.63:
		return true
	return at.distance_squared_to(Vector2(CAT.x,CAT.z))<.7*.7

func orb(at: Vector3,extent: Vector3,tint: String,frame:=Basis.IDENTITY) -> void:
	if not rounds.has(tint):
		rounds[tint] = []
	rounds[tint].append(Transform3D(frame*Basis.from_scale(extent),at))

func build() -> void:
	bench()
	drinking_post()
	kitten()
	finish_parts()
	for tint: String in rounds:
		var ball := SphereMesh.new()
		ball.radial_segments = 16
		ball.rings = 9
		ball.material = part_material(tint)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = ball
		batch.instance_count = rounds[tint].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,rounds[tint][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		add_child(node)
	for child in get_children():
		child.visibility_range_end = 52.

func bench() -> void:
	var frame := Basis(Vector3.UP,ANGLE)
	for x: float in [-.79,.79]:
		var root := SEAT+frame.x*x
		for z: float in [-.17,.17]:
			piece(root+frame.z*z-Vector3.UP*.074,Vector3(.19,.30,.18),"998e80",frame)
			span(root+frame.z*z,root+Vector3.UP*.385+frame.z*z*.64,.063,.071,IRON)
		piece(root+Vector3.UP*.38,Vector3(.078,.069,.57),IRON,frame)
		span(root+Vector3.UP*.35-frame.z*.18,root+Vector3.UP*.89-frame.z*.33,.058,.066,IRON)
		span(root+Vector3.UP*.65-frame.z*.27,root+Vector3.UP*.635+frame.z*.17,.05,.04,IRON)
		span(root+Vector3.UP*.37+frame.z*.21,root+Vector3.UP*.64+frame.z*.16,.048,.044,IRON)
	for j in 7:
		var back := j>=5
		var axes := frame*Basis(Vector3.RIGHT,-.258 if back else 0.)
		var pos := SEAT+frame*Vector3(0,.431,(j-2)*.103)
		if back:
			pos = SEAT+frame*Vector3(0,.708+(j-5)*.123,-.222-(j-5)*.033)
		piece(pos,Vector3(2.09,.111,.043) if back else Vector3(2.09,.047,.096),["a3633a","bf8551","985a38"][j%3],axes)
		for x: float in [-.79,.79]:
			orb(pos+axes.x*x+(axes.z*.022 if back else axes.y*.024),Vector3.ONE*.019,STEEL)

func drinking_post() -> void:
	# 청록색 작은 타일과 낮은 발 씻는 수도가 달린 콘크리트 물받이.
	piece(TAP,Vector3(.69,.18,.72),"97978b")
	piece(TAP+Vector3.UP*.475,Vector3(.385,.83,.385),"dad2b9")
	for i in 8:
		for j in 4:
			for side: float in [-1.,1.]:
				var tint: String = ["448e91","529d9c","397e83"][(i+j*2)%3]
				var tile := Vector3(.092,.092,.014)
				piece(TAP+Vector3((j-1.5)*.096,.146+i*.096,.194*side),tile,tint)
				piece(TAP+Vector3(.194*side,.146+i*.096,(j-1.5)*.096),Vector3(tile.z,tile.y,tile.x),tint)
	var top := TAP+Vector3.UP*.906
	piece(top,Vector3(.56,.069,.56),"dedac7")
	orb(top+Vector3.UP*.036,Vector3(.427,.027,.427),STEEL)
	orb(top+Vector3.UP*.049,Vector3(.062,.009,.062),DARK)
	for s: float in [-1,1]:
		piece(top+Vector3(.259*s,.049,0),Vector3(.046,.058,.56),"dedac7")
		piece(top+Vector3(0,.049,.259*s),Vector3(.48,.058,.045),"dedac7")
	var spout := top+Vector3(0,.13,.171)
	piece(spout-Vector3.UP*.048,Vector3(.044,.129,.044),STEEL)
	orb(spout,Vector3(.084,.07,.091),STEEL)
	span(spout,spout+Vector3(0,.051,-.051),.034,.034,STEEL)
	piece(spout+Vector3(.061,0,0),Vector3(.07,.031,.035),IRON)
	var tap := TAP+Vector3(.319,.53,0)
	piece(tap-Vector3.RIGHT*.065,Vector3(.157,.036,.036),STEEL)
	piece(tap,Vector3(.037,.142,.037),STEEL)
	piece(tap+Vector3.UP*.076,Vector3(.042,.019,.123),STEEL)
	for i in 8:
		piece(TAP+Vector3(.293,.092,(i-3.5)*.035),Vector3(.086,.007,.017),DARK)

func kitten() -> void:
	# 스프링을 따라 고무 발판과 두 손잡이를 한 몸체에 고정한다.
	piece(CAT,Vector3(.44,.17,.49),"9d9483")
	var last := CAT+Vector3(.097,.081,0)
	for i in range(1,50):
		var t := i*TAU/12.
		var end := CAT+Vector3(.097*cos(t),.081+i*.0056,.097*sin(t))
		span(last,end,.031,.031,"a64632")
		last = end
	var belly := CAT+Vector3.UP*.484
	orb(belly,Vector3(.396,.318,.75),SHELL)
	orb(belly+Vector3(0,.126,-.063),Vector3(.314,.087,.389),"a64632")
	var head := belly+Vector3(0,.265,.298)
	orb(head,Vector3(.422,.389,.385),SHELL)
	orb(head+Vector3(0,-.061,.119),Vector3(.322,.211,.179),WHITE)
	orb(head+Vector3(0,-.021,.213),Vector3(.052,.037,.03),DARK)
	for s: float in [-1.,1.]:
		var ear := head+Vector3(.133*s,.141,0)
		piece(ear,Vector3(.119,.119,.102),SHELL,Basis(Vector3.BACK,.785))
		piece(ear+Vector3(0,.007,.054),Vector3(.071,.071,.009),"bc6b51",Basis(Vector3.BACK,.785))
		orb(head+Vector3(.083*s,.033,.174),Vector3(.047,.063,.029),DARK)
		orb(head+Vector3(.084*s,.047,.187),Vector3.ONE*.013,WHITE)
		piece(head+Vector3(.201*s,-.053,-.089),Vector3(.22,.047,.049),IRON)
		orb(head+Vector3(.308*s,-.053,-.089),Vector3.ONE*.066,IRON)
		piece(belly+Vector3(.202*s,-.101,.106),Vector3(.129,.037,.205),IRON)
		for j in 3:
			orb(belly+Vector3(.165*s,.025,-.124+j*.091),Vector3(.058,.165,.04),"b16638")
	orb(belly+Vector3(0,.127,-.317),Vector3(.109,.319,.113),SHELL,Basis(Vector3.RIGHT,-.39))
	orb(belly+Vector3(0,.259,-.374),Vector3(.105,.112,.104),WHITE)
