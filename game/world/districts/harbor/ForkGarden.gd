extends RefCounted
## 돌담 틈의 덩굴과 좁은 비탈 화단. 줄기, 잎맥, 마른 잎을 한 메시로 묶는다.
var mesh := SurfaceTool.new()
var rng := RandomNumberGenerator.new()

func facet(a: Vector3,b: Vector3,c: Vector3,n: Vector3,tone: Color,tip: Color) -> void:
	mesh.set_normal(n.normalized())
	mesh.set_color(tone)
	mesh.add_vertex(a)
	mesh.set_color(tip)
	mesh.add_vertex(b)
	mesh.add_vertex(c)

func stem(a: Vector3,b: Vector3,r: float) -> void:
	var axis := a.direction_to(b)
	var side := axis.cross(Vector3.BACK).normalized()*r
	var green := Color("433629" if r>.012 else "344826").srgb_to_linear()
	for i in 3:
		var arm := side.rotated(axis,TAU*i/3.)
		var next := arm.rotated(axis,TAU/3.)
		facet(a+arm,b+arm,b+next,arm+next,green,green)
		facet(a+arm,b+next,a+next,arm+next,green,green)

func leaf(a: Vector3,dir: Vector3,length: float,normal: Vector3) -> void:
	var wide := dir.cross(normal).normalized()
	var light := Color("265038").lerp(Color("8ea53e"),rng.randf()).srgb_to_linear()
	var mid := a+length*(dir*.45+normal*.14)
	var tip := a+length*(dir-normal*.22)
	for sign_x: float in [-1.,1.]:
		var side := wide*sign_x
		var corner := mid+length*(side*.315-normal*.052)
		var end := tip.lerp(corner,.49)+side*.047*length
		var n := (normal+side*.38).normalized()
		facet(a,mid,corner,n,light*.27,light*.72)
		facet(mid,end,corner,n,light*.56,light)
		facet(mid,tip,end,n+dir*.38,light*.63,light*1.22)
		facet(mid+normal*.001,a,mid+side*.003,n,light*1.8,light*.5)

# 가지 끝에는 밝은 새잎, 안쪽에는 넓고 짙은 잎을 모은다.
func spray(root: Vector3,axis: Vector3,size: float,slim: bool) -> void:
	var tip := root+axis
	stem(root,tip,.004*size)
	var count := 15 if slim else 10
	var tint := Color("214334").lerp(Color("6f8b38"),rng.randf()).srgb_to_linear()
	for i in count:
		var t := float(i)/count
		var a := root.lerp(tip,.34+.66*t)
		var dir := Vector3(1.,rng.randf_range(-.38,.28)+.48*t,0.).rotated(Vector3.UP,i*2.4+axis.x*12.)
		var side := dir.cross(Vector3.UP).normalized()
		var length := rng.randf_range(.13,.225)*size
		var end := a+length*(dir-Vector3.UP*.22)
		var mid := a.lerp(end,.5)+Vector3.UP*length*.21
		var tone := tint*(.45+t*.7)
		for sign_x: float in [-1.,1.]:
			var wing := side*sign_x
			var edge := mid+length*(wing*(.075 if slim else .266)-Vector3.UP*.077)
			var n := Vector3.UP+wing*.46-dir*dir.y
			facet(a,mid,edge,n,tone*.35,tone)
			facet(mid,end,edge,n+dir*.62,tone*.72,tone*1.17)

func shrub(root: Vector3,height: float,radius: float,count: int) -> void:
	for i in count:
		var dir := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var joint := root+dir*radius*.32+Vector3.UP*height*rng.randf_range(.22,.72)
		var end := joint+dir*radius*rng.randf_range(.35,.84)+Vector3.UP*height*rng.randf_range(.08,.39)
		stem(root,joint,.018)
		stem(joint,end,.011)
		for j in 6:
			var axis := Vector3(.26,rng.randf_range(-.18,.34),0.).rotated(Vector3.UP,j*2.4+i)
			spray(joint.lerp(end,.14+j*.17),axis,rng.randf_range(.78,1.51),i%4==1)

func build(parent: Node3D) -> void:
	rng.seed = 288
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 계단 옆 좁은 흙에는 마른 잎 사이에 작은 풀만 남긴다.
	for j in 165:
		var t := rng.randf_range(.03,2.89)
		var a := Vector3(rng.randf_range(-1.093,-.861),.186+.6*t,-t)
		var d := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(.022,.081)
		d.y = -.6*d.z
		var tone := Color("624835").lerp(Color("cea958"),rng.randf()).srgb_to_linear()
		for side: float in [-.26,.26]:
			var wing := d.cross(Vector3.UP)*side
			wing.y = -.6*wing.z+.006
			facet(a,a+d,a+d*.56+wing,Vector3.UP,tone*.65,tone)
	for t: float in [.28,.36,1.27,1.42,1.48,2.32]:
		spray(Vector3(-.97,.18+.6*t,-t),Vector3(.03,.097,.01),.53,true)
	# 이어진 판자 울타리 뒤에서 골목을 덮는 잎.
	for j in 11:
		var x := 90.72+j*.663
		var base := parent.to_local(Vector3(x,29.63,-70.11-.137*(x-92.)))
		shrub(base,2.35+.33*sin(j*3.7),.46,11)
		# 담에서 길 쪽으로 늘어진 아래층 잎.
		var lip := base+parent.basis.inverse()*Vector3(0,1.58,-.56 if j>=6 else -.095)
		stem(base,lip,.028)
		if j<3 or j>=6:
			shrub(lip,-1.23+.26*sin(j*2.),.36,9)
		if j in [1,3,5,7,9]:
			stem(base,base+Vector3.UP*1.46,.046)
			shrub(base+Vector3.UP*1.46,2.52,.72,16)
		if j==7:
			var crown := base+Vector3.UP*3.54
			stem(base,crown,.092)
			for k in 13:
				var axis := Vector3(.46,rng.randf_range(-.4,.39),0.).rotated(Vector3.UP,k*2.4)
				var hub := crown+axis
				stem(crown,hub,.014)
				var shade := Color("395520").lerp(Color("869834"),rng.randf()).srgb_to_linear()
				for m in range(-8,9):
					var ray := axis.normalized().rotated(Vector3.UP,m*.142)
					var elbow := hub+ray*.37
					var end := elbow+ray*.19-Vector3.UP*rng.randf_range(.21,.56)
					var wing := ray.cross(Vector3.UP)*.035
					facet(hub,elbow-wing,elbow+wing,ray+Vector3.UP,shade*.38,shade*.7)
					facet(elbow-wing,elbow+wing,end,ray,shade*.7,shade*.34)
	# 서쪽 머리 위로 뻗은 가지와 계단참 회벽 위 생울타리.
	for j in 4:
		var root := Vector3(-.98+j*.36,2.78,-4.33)
		shrub(root,.84,.42,8)
	# 골목 건너편에서 자라 올라 지붕처럼 겹치는 수관. 끝으로 갈수록 작아진다.
	for j in 8:
		var x := 93.15-1.17*j
		var root := parent.to_local(Vector3(x,29.49+.19*j,-70.04+.14*j))
		var joint := root+Vector3(-.13,1.92+.23*sin(j),.21)
		stem(root-Vector3.UP*.36,joint,.128)
		for k in 3:
			var angle := k*2.4+j*1.71
			var elbow := joint+Vector3(.58+.54*sin(angle),.67+.14*k,.72*cos(angle))
			var tip := elbow+Vector3(.43+.32*sin(angle),.41+.18*k,.35*cos(angle))
			stem(joint,elbow,.077)
			stem(elbow,tip,.048)
			shrub(tip,1.43,.97,11)
			shrub(elbow,.94,.67,5)
		shrub(root,2.04,.62,10)
	for j in 9:
		var x := 1.11+j*.89
		shrub(Vector3(x,parent.upper_height(x)+.94,-4.87),1.07,.41,7)
	for k in 4:
		shrub(Vector3(-1.1,2.47,-3.51-.33*k),1.11,.45,10)
	# 계단 안쪽 난간 너머의 키 낮은 관목과 돌틈 풀.
	for j in 15:
		var x := 1.34+j*.56
		var h: float = parent.upper_height(x)
		shrub(Vector3(x,h-.49,-2.38),.97+.37*sin(j*1.9),.29,5)
		for i in 3:
			spray(Vector3(x+.046*i,h+.02,-3.928),Vector3(.07,.108,.022),.64,true)
	# 가지가 내려오며 돌의 틈을 비스듬히 따른다.
	for origin: float in [-2.45,-1.53,-.45,.17]:
		for j in 4:
			var p := Vector3(.756,2.754,origin+j*.056)
			var steps := rng.randi_range(6,24)
			for i in steps:
				var q := p+Vector3(0.,-.054,.034*sin(.72*i+origin*4.+j))
				stem(p,q,.0023)
				var d := Vector3(-.23,-.52,1. if i%2 else -1.)
				leaf(q,d,rng.randf_range(.042,.094),Vector3.LEFT)
				p = q
	var node := MeshInstance3D.new()
	node.mesh = mesh.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ForkLeaves.gdshader")
	node.material_override = mat
	node.visibility_range_end = 22.
	parent.add_child(node)
