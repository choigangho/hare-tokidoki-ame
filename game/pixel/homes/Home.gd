extends RefCounted
## 마을에 진짜로 짓는 집의 바탕. 벽, 창, 기와지붕, 담을 세우는 손이 들어 있다. 집 파일은 이것을 이어받아 build() 를 쓴다.
## 기와와 나무의 그림은 집마다 tile·knob·dark·wood 로 고른다.
var tile := "bw_tile"
var knob := "bw_round"
var dark := "bw_dark"
var wood := "bw_wood"
var town: Control
var hull: RefCounted
var stage: Node3D
var kept: Node3D

func begin(village: RefCounted,at: Transform3D) -> void:
	town = village.town
	hull = village.hull
	stage = Node3D.new()
	stage.transform = at
	town.stage.add_child(stage)
	kept = town.stage
	town.stage = stage

# 겉을 묶고, 방이 있으면 방을 연다
func finish(room := "") -> void:
	town.pack()
	town.stage = kept
	if room:
		var node := Node3D.new()
		node.set_script(load(room))
		node.open_home(town,stage.transform)
		town.shops.append(node)

# ---- 손

func bit(title: String,at: Vector3,s: Vector3,turned := 0.,flank := "") -> void:
	town.crate(title,flank if flank else title,at,s.z,turned,true,Vector2(s.x,s.y))

func put(title: String,at: Vector3,right: Vector3,scaled := 1.,thick := .07,frame := "") -> void:      # 벽에 단 창. at 은 아래 가운데
	var s: Vector2 = town.extent(title)*scaled
	var n := right.cross(Vector3.UP)
	town.face(title,at+Vector3.UP*s.y-right*s.x*.5+n*thick,right,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	var turned := atan2(n.x,n.z)
	frame = frame if frame else dark
	for k: Array in [[-s.x*.5,.05,s.y,0.],[s.x*.5,.05,s.y,0.],[0.,s.x+.10,.05,s.y],[0.,s.x+.16,.05,-.05]]:
		town.crate(frame,frame,at+right*k[0]+Vector3.UP*k[3]+n*(thick*.5),thick+.05,turned,false,Vector2(k[1],k[2]))

# 구멍이 있는 벽. at 은 왼쪽 아래(밖에서 볼 때), holes 는 [왼쪽, 오른쪽, 아래, 위]
func wall(title: String,at: Vector3,right: Vector3,size_in: Vector2,holes := []) -> void:
	var cuts := [0.,size_in.x]
	for h: Array in holes:
		cuts.append_array([h[0],h[1]])
	cuts.sort()
	for i in cuts.size()-1:
		var a: float = cuts[i]
		var b: float = cuts[i+1]
		if b-a<.001:
			continue
		var spans := [[0.,size_in.y]]
		for h: Array in holes:
			if h[0]<=a+.001 and h[1]>=b-.001:
				spans = [[0.,h[2]],[h[3],size_in.y]]
		for s: Array in spans:
			if s[1]-s[0]>.001:
				town.face(title,at+right*a+Vector3.UP*s[1],right,Vector3.DOWN,Vector2(b-a,s[1]-s[0]),Vector2(a,size_in.y-s[1]))

# 두께가 있는 기와 한 판. 처마의 두 끝과 용마루의 두 끝
func tiles(e0: Vector3,e1: Vector3,r1: Vector3,r0: Vector3) -> void:
	var x := (e1-e0).normalized()
	var y := ((r0+r1)*.5-(e0+e1)*.5)
	y = (y-x*y.dot(x)).normalized()
	hull.corner(tile,[e0,e1,r1,r0],x,y)
	var d := Vector3.DOWN*.13
	hull.corner(dark,[e0+d,e1+d,r1+d,r0+d],x,y)
	for k: Array in [[e0,e1],[e1,r1],[r0,e0]]:
		var a: Vector3 = k[0]
		var b: Vector3 = k[1]
		hull.corner(wood,[a,b,b+d,a+d],(b-a).normalized(),Vector3.UP)
	var n := int(e0.distance_to(e1)/.26)      # 처마 끝의 둥근 막새
	var out := Vector3(-y.x,0,-y.z).normalized()
	for i in n:
		var p := e0.lerp(e1,(i+.5)/n)+out*.015+Vector3.UP*.02
		var right := Vector3.UP.cross(out)
		town.face(knob,p-right*.065+Vector3.UP*.065,right,Vector3.DOWN,Vector2(.13,.13),Vector2.ZERO,null,Vector2i.ONE,true)

func ridge(a: Vector3,b: Vector3,w := .26,h := .22) -> void:
	hull.beam(a+Vector3.UP*h*.4,b+Vector3.UP*h*.4,w)
	for k: Array in [[a,b],[b,a]]:      # 귀면 기와 자리
		var d: Vector3 = (k[0]-k[1]).normalized()
		bit(tile,k[0]+Vector3.DOWN*.06,Vector3(.30,.40,.12),atan2(d.x,d.z))

# 담 위에 얹은 작은 기와. p 에서 q 로
func cap(p: Vector3,q: Vector3,w := .42) -> void:
	var x := (q-p).normalized()
	var n := x.cross(Vector3.UP)
	for s: float in [-1.,1.]:
		hull.corner(tile,[p+n*w*.5*s,q+n*w*.5*s,q+Vector3.UP*.13,p+Vector3.UP*.13],x,(Vector3.UP*.13-n*w*.5*s).normalized())
		hull.corner(dark,[p+n*w*.5*s,q+n*w*.5*s,q+n*w*.5*s+Vector3.DOWN*.05,p+n*w*.5*s+Vector3.DOWN*.05],x,Vector3.UP)
	hull.beam(p+Vector3.UP*.15,q+Vector3.UP*.15,.10)

func lay(title: String,at: Vector3,turned := 0.,big := 1.) -> void:
	var s: Vector2 = town.extent(title)*big
	var b := Basis(Vector3.UP,turned)
	town.face(title,at-b.x*s.x*.5-b.z*s.y*.5,b.x,b.z,s,Vector2.ZERO,null,Vector2i.ONE,true)
