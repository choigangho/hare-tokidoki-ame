extends RefCounted
## 돌담 틈의 덩굴과 좁은 비탈 화단. 줄기, 잎맥, 마른 잎을 한 메시로 묶는다.
const F6 := preload("res://world/districts/hillside/F6Section.gd")
var leaf_light := 1.0
var mesh := SurfaceTool.new()
var rng := RandomNumberGenerator.new()

func facet(a: Vector3,b: Vector3,c: Vector3,n: Vector3,tone: Color,tip: Color) -> void:
	mesh.set_normal(n.normalized())
	mesh.set_color(Color(tone*leaf_light,tone.a))
	mesh.add_vertex(a)
	mesh.set_color(Color(tip*leaf_light,tip.a))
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
		var length := rng.randf_range(.084,.162)*size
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
		var t := rng.randf_range(parent.BED_START+.09,parent.LENGTH-.09)
		var a := Vector3(rng.randf_range(parent.BED_OUT+.07,parent.CURB_OUT-.07),parent.SOIL+.004+parent.BED_GRADE*t,-t)
		var d := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(.022,.081)
		d.y = -parent.BED_GRADE*d.z
		var tone := Color("624835").lerp(Color("cea958"),rng.randf()).srgb_to_linear()
		for side: float in [-.26,.26]:
			var wing := d.cross(Vector3.UP)*side
			wing.y = -parent.BED_GRADE*wing.z+.006
			facet(a,a+d,a+d*.56+wing,Vector3.UP,tone*.65,tone)
	for t: float in [.86,.94,1.27,1.42,1.48,2.32]:
		spray(Vector3(-.97,parent.SOIL+parent.BED_GRADE*t,-t),Vector3(.03,.097,.01),.53,true)
	# N288 H270의 판자담 뒤에서 블록담 끝까지 겹쳐 보이는 수관.
	for j in 17:
		leaf_light = .49+.17*sin(j*2.38)
		var x := 82.6+j*.61+.18*sin(j*4.6)
		var z := -69.21-maxf(0.,x-85.)*.118+2.65*(1.-smoothstep(85.3,87.6,x))
		var root := parent.to_local(Vector3(x,30.95-maxf(0.,x-86.)*.17,z))
		var reach := parent.basis.inverse()*Vector3(.18*sin(j),0,-1.)
		var crown := root+Vector3.UP*(3.77+.42*sin(j*1.74))+reach*(.57+.32*sin(j))
		stem(root-Vector3.UP*1.08,crown,.042+.033*sin(j*1.26))
		for k in 6:
			var b := crown+Vector3.RIGHT.rotated(Vector3.UP,k*2.4)*.9+Vector3.UP*(.6*sin(k+j))
			stem(crown,b,.032)
			shrub(b,.86,.68,10)
		shrub(root+Vector3.UP*1.49-reach*.14,.85,.36,14)
	# 이어진 판자 울타리 뒤에서 골목을 덮는 잎.
	for j in 11:
		leaf_light = .42 if j<4 else 1.
		var x := 90.72+j*.663
		var base := parent.to_local(Vector3(x,29.63,-70.11-.137*(x-92.)))
		shrub(base,2.35+.33*sin(j*3.7),.46,11)
		# 담에서 길 쪽으로 늘어진 아래층 잎.
		var lip := base+parent.basis.inverse()*Vector3(0,1.58,-.56 if j>=8 else .22)
		stem(base,lip,.028)
		if j<3 or j>=8:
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
	# N288 남동쪽 담을 타는 덩굴, 넓은 잎 관목과 작은 가지.
	for j in 23:
		leaf_light = .27+.18*sin(j*1.42)
		var u := 1.44+j*.251
		var d := F6.planting(u)
		var root := parent.to_local(F6.frame()*Vector3(u,-.16+F6.GRADE*u,d))
		var out := parent.basis.inverse()*Vector3(.227,0,.974)
		var trunk := root+out*.29
		var joint := trunk+Vector3.UP*(1.32+.31*sin(j))+out*(.17+.19*sin(3.1*u)+.63*smoothstep(5.3,6.4,u))
		stem(trunk,joint,.026)
		for k in 4:
			var end := joint-out*(.23+.14*cos(j+k)-.093*k)+Vector3.UP*(k*(.33+.12*cos(u*3.)))
			stem(joint,end,.012)
			shrub(end,.57+.31*sin(j*3.4+k),.22+.08*cos(j*1.35+k),8)
		if j%3!=0 and u<5.65:
			var vine := joint-out*(.61+.12*sin(j*1.77))
			stem(joint,vine,.012)
			shrub(vine,-1.08,.24,12)
		if j%4==1:
			var crown := root+out*.77+Vector3.UP*3.35
			stem(trunk,crown,.093)
			for k in 7:
				var end := crown+Vector3.RIGHT.rotated(Vector3.UP,2.4*k)*.78+Vector3.UP*.44
				stem(crown,end,.036)
				shrub(end,1.56,.93,9)
	# 꺾인 담 윗부분에 걸친 가지. 표지판 위에서 끝낸다.
	for j in 9:
		leaf_light = .48+.32*cos(j*2.)
		var u := 5.46+j*.198
		var base := parent.to_local(Vector3(101.51-.974*u-.227*.69,30.45,-71.88+.227*u-.974*.69))
		var tip := base+parent.basis.inverse()*Vector3(-.092,.48+.093*sin(j*4.),-.32+.47*smoothstep(5.4,6.55,u))
		stem(base,tip,.016)
		shrub(tip,-.52+.19*cos(j),.25,7)
		shrub(tip,.37,.26,5)
	leaf_light = 1.
	# 서쪽 머리 위로 뻗은 가지와 계단참 회벽 위 생울타리.
	for j in 4:
		var root := Vector3(-.98+j*.36,3.01,-4.53)
		shrub(root,.84,.42,8)
	# 골목 건너편에서 자라 올라 지붕처럼 겹치는 수관. 끝으로 갈수록 작아진다.
	for j in 8:
		var x := 93.15-1.17*j
		var root := parent.to_local(Vector3(x,29.49+.19*j,-70.04+.14*j+.42*smoothstep(1.,3.,j)))
		var lift := 1.8 if j>=2 and j<=6 else 0.
		var joint := root+Vector3(-.13,1.92+.23*sin(j)+lift,.21)
		var knee := root.lerp(joint,.4)+Vector3(.14*sin(j),0,.12*cos(j))
		stem(root-Vector3.UP*1.16,knee,.098)
		stem(knee,joint,.079)
		for k in 3:
			var angle := k*2.4+j*1.71
			var elbow := joint+Vector3(.58+.54*sin(angle),.67+.14*k,.72*cos(angle))
			var tip := elbow+Vector3(.43+.32*sin(angle),.41+.18*k,.35*cos(angle))
			stem(joint,elbow,.077)
			stem(elbow,tip,.048)
			shrub(tip,1.43,.97,11)
			shrub(elbow,.94,.67,5)
		shrub(root+parent.basis.inverse()*Vector3(0,0,lift*.43),2.04,.62,10)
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
				var q := p+Vector3(0.,-.032-.013*sin(j+origin),.042*sin(.72*i+origin*4.+j))
				stem(p,q,.0023)
				var d := Vector3(-.23,-.52,1. if i%2 else -1.)
				leaf(q,d,rng.randf_range(.022,.056),Vector3.LEFT)
				p = q
	# 덮개 위에 누워 자라다가 모서리를 넘어 늘어지는 가지.
	var frame: Transform3D = parent.global_transform.affine_inverse()*F6.frame()
	for j in 19:
		var u := 5.82+j*.083
		var edge := .99+.075*sin(j*2.37)
		var crown := frame*Vector3(u,.63+.18*sin(j*.47),edge)
		stem(frame*Vector3(u,.47,edge-.31),crown,.009)
		var last := crown
		leaf_light = .42+.24*cos(j*1.31)
		for k in range(1,9):
			var t := k/8.
			var z := edge+.24*sin(t*1.81)
			var h := .62+.22*(1.-t)-t*t*(.36+.24*cos(j*1.28))
			var point := frame*Vector3(u+.064*sin(k*.8+j),h,z)
			stem(last,point,.004)
			if j%4!=0:
				var ray := frame.basis*Vector3(.81 if k%2 else -.81,-.38,.42)
				var size := rng.randf_range(.067,.143)
				var color := Color("486227") if j%3 else Color("795830")
				broad_leaf(point,ray*size,frame.basis.z,color.srgb_to_linear(),size*.24)
			last = point
	# 덮개와 표지판 사이로 처지는 낮은 잎무리.
	for j in 10:
		var root := frame*Vector3(5.46+.106*j,.87+.083*cos(j*2.),.96)
		var elbow := root+frame.basis*Vector3(.042,.02,.155+.042*sin(j))
		stem(root,elbow,.009)
		leaf_light = .36+.22*sin(j*1.32)
		shrub(elbow,-.64+.20*sin(j*2.4),.087,3)
	canopy_edge(frame)
	bed_cover(parent)
	west_canopy(parent)
	block_garden(parent)
	var node := MeshInstance3D.new()
	node.mesh = mesh.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ForkLeaves.gdshader")
	node.material_override = mat
	node.visibility_range_end = 22.
	parent.add_child(node)

# 길 쪽으로 뻗은 가지. 잎자루에서 넓어졌다가 끝에서 휘어지는 두 면을 잇는다.
func broad_leaf(base: Vector3,ray: Vector3,up: Vector3,tint: Color,width: float) -> void:
	var side := ray.cross(up).normalized()
	var normal := side.cross(ray).normalized()
	var length := ray.length()
	var bend := Vector3.UP*length*.19
	for sign_x: float in [-1.,1.]:
		var wing := side*sign_x
		var rib := base
		var rim := base
		for k in range(1,5):
			var t := k*.25
			var arch := sin(PI*t)
			var next := base+ray*t+bend*arch
			var edge := next+(wing-normal*.19)*width*arch
			var n := (normal+wing*.24+ray.normalized()*(t-.5)*.94).normalized()
			if k>1:
				facet(rib,rim,next,n,tint*.87,tint*.64)
			if k<4:
				facet(rim,edge,next,n,tint*.65,tint)
			rib = next
			rim = edge

func west_canopy(parent: Node3D) -> void:
	rng.seed = 288270
	for j in 9:
		var x := 85.72+j*.63
		var root := parent.to_local(Vector3(x,30.98-.16*(x-85.),-69.51-.12*(x-85.)))
		var fork := root+parent.basis.inverse()*Vector3(.27*cos(j),3.48+.38*sin(j),.48)
		stem(root-Vector3.UP*1.18,fork,.054)
		for k in 3:
			var tip := fork+parent.basis.inverse()*Vector3(.42*cos(k*2.3+j),.68+.31*sin(j+k),-.36-.13*k)
			stem(fork,tip,.026)
			leaf_light = .42+.27*cos(k*1.73+j)
			shrub(tip,.47,.44,6)
			if k==0:
				shrub(tip,-.43,.29,5)
	leaf_light = 1.

func bed_cover(parent: Node3D) -> void:
	# 이 화단만 별도 난수열을 써 다른 골목의 가지 위치를 보존한다.
	rng.seed = 315288
	# 바람에 날린 가느다란 마른 잎이 턱과 디딤판 끝에 고인다.
	for i in 310:
		var t := rng.randf_range(.06,parent.LENGTH-.02)
		var in_bed := i<170
		var x := rng.randf_range(parent.BED_OUT+.04,parent.CURB_OUT-.04) if in_bed else rng.randf_range(-.545,.545)
		if in_bed:
			t = lerpf(parent.BED_START+.04,parent.LENGTH-.04,t/parent.LENGTH)
		else:
			t = floorf(t/parent.RUN)*parent.RUN+rng.randf_range(.047,.181)
		var y: float = parent.SOIL+parent.BED_GRADE*t if in_bed else ceilf(t/parent.RUN)*parent.RISE
		var a := Vector3(x,y+.006,-t)
		var d := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(.014,.047)
		if in_bed:
			d.y = -parent.BED_GRADE*d.z
		var wing := d.cross(Vector3.UP)*.14
		var tint := Color("966635").lerp(Color("e5c18a"),rng.randf()).srgb_to_linear()
		facet(a-d,a+wing,a+d,Vector3.UP,tint*.5,tint)
		facet(a-d,a+d,a-wing,Vector3.UP,tint*.7,tint)
	for i in 128:
		var t := rng.randf_range(parent.BED_START+.043,parent.LENGTH-.042)
		var x := rng.randf_range(parent.BED_OUT+.034,parent.CURB_OUT-.034)
		var root := Vector3(x,parent.SOIL+parent.BED_GRADE*t+.006,-t)
		var size := rng.randf_range(.024,.061)
		leaf_light = rng.randf_range(.79,1.52)
		for k in 6:
			var dir := Vector3(1.,rng.randf_range(.17,.9),0.).rotated(Vector3.UP,k*2.4+i)
			dir.y -= parent.BED_GRADE*dir.z
			leaf(root,dir,size,Vector3.UP)
	# 화단 바깥 기울어진 돌틈의 작은 풀.
	for j in 36:
		var t := rng.randf_range(1.13,parent.LENGTH)
		var drop := rng.randf_range(.055,.335*t)
		var root := Vector3(parent.BED_OUT-.094-parent.BANK_LEAN*drop,t*parent.BED_GRADE-drop,-t)
		leaf_light = rng.randf_range(.71,1.45)
		for k in 6:
			var dir := Vector3(-.46,cos(k*2.4)-.26,sin(k*2.4))
			leaf(root,dir,rng.randf_range(.028,.079),Vector3.LEFT)
	# 담 뒤의 낮게 다듬은 수관.
	for i in 8:
		var root := Vector3(-1.36+i*.27,parent.TOP+.63,-4.36)
		leaf_light = .55+.17*cos(i)
		var tip := root+Vector3(.06*sin(i),1.02+.095*cos(i*1.45),.28)
		stem(root,tip,.048)
		shrub(tip,.42,.46,15)
	# 담 모서리에서 옆 골목을 향해 뻗는 가지.
	for j in 6:
		var root := Vector3(-1.28,parent.TOP+.87,-3.28-j*.31)
		var tip := root+Vector3(.065-.12*sin(j),.91+.17*sin(j*2.),-.12)
		stem(root,tip,.029)
		leaf_light = .39+.18*cos(j)
		shrub(tip,.43,.33,11)
		shrub(tip,-.17,.19,7)
	leaf_light = 1.

func canopy_edge(frame: Transform3D) -> void:
	rng.seed = 288135
	# 같은 관목에서도 끝순은 밝고 아래쪽 늘어진 잎은 그늘에 묻힌다.
	for group in 32:
		var u := 2.25+group*.15
		var low := group%3==0 or group%7==4
		var h := .78+.32*sin(u*3.8) if low else 1.61+.42*sin(u*2.7)
		var d := F6.planting(u)
		var base := frame*Vector3(u,1.14,d-.31)
		var fork := frame*Vector3(u+.12*cos(group),h,d+.18)
		stem(base,fork,.012)
		var reach := .37+.12*sin(group*.7)-.19*smoothstep(5.9,6.85,u)
		for j in 4:
			var tip := fork+frame.basis*Vector3(rng.randf_range(-.23,.22),rng.randf_range(-.26,.31),reach*rng.randf_range(.42,1.))
			stem(fork,tip,.006)
			var slim := group%5==2 or group%7==6
			var tone := Color("23441c").lerp(Color("779536"),rng.randf())
			if low and j==1 and group%2==0:
				tone = Color("966633")
			leaf_light = rng.randf_range(.52,1.47)
			for k in 9:
				var angle := k*2.4+u
				var ray := Vector3(cos(angle),rng.randf_range(-.83,.31),sin(angle)).normalized()
				var length := rng.randf_range(.102,.203)
				var start := fork.lerp(tip,.54+.057*k)
				var up := Vector3.UP+Vector3.RIGHT*.38*sin(k)
				broad_leaf(start,ray*length,up,tone.srgb_to_linear()*(.48+k*.095),length*(.094 if slim else .236))
	leaf_light = 1.

# N287 판자담 끝에서 보이는 뿌리와 블록 위로 넘어온 작은 가지.
func block_garden(parent: Node3D) -> void:
	# 골판 끝의 작은 나무는 판문 뒤에서 회벽 처마 아래까지 뻗는다.
	rng.seed = 300000
	var trunk := parent.to_local(Vector3(84.28,30.62,-69.12))
	var split := trunk+Vector3.UP*1.18
	stem(trunk,split,.073)
	for k in 11:
		var ray := parent.basis.inverse()*Vector3(.72*cos(k*2.39),.54+.086*k,.5*sin(k*2.39))
		var branch := split+ray
		stem(split,branch,.021)
		leaf_light = 1.1+.41*sin(k*3.7)
		shrub(branch,.52,.38,8)
		shrub(branch,-.31,.24,5)
	leaf_light = 1.
	rng.seed = 287270
	for j in 6:
		var x := 89.37-.99*j
		var z := -70.69+.13*j
		var root := parent.to_local(Vector3(x+.42,29.31+.15*j,z+.54))
		var fork := parent.to_local(Vector3(x+.18,31.26+.09*j,z+.37))
		stem(root,fork,.069)
		for k in 7:
			var end := parent.to_local(Vector3(x+.41*cos(k*2.3),31.76+.055*j+.18*sin(j+k),z+.42+.07*cos(k*1.8)))
			stem(fork,end,.014)
			leaf_light = .59+.34*sin(j*1.4+k)
			spray(end,Vector3(.08,.052,.14*sin(k)),.79,false)
			if k%3==1:
				shrub(end,.24,.15,4)
		if j==0:
			leaf_light = .41
			for k in 6:
				var branch := root+parent.basis.inverse()*Vector3(.08*cos(k),.38+k*.26,.02*sin(k))
				stem(root,branch,.024)
				shrub(branch,.34,.18,4)
	leaf_light = 1.

	# 담 윗면을 따라 난 잎은 앞쪽으로 몇 가닥만 떨어진다.
	for j in 22:
		var t := rng.randf_range(.1,4.42)
		var x := 89.81-t
		var z := -70.69+.13*maxf(0.,t-.46)
		var height := 31.68+.045*floorf(t+.55)
		var a := parent.to_local(Vector3(x,height,z+.15))
		var b := parent.to_local(Vector3(x+.05,height+.078,z-.02))
		stem(a,b,.005)
		leaf_light = rng.randf_range(.52,1.3)
		spray(b,Vector3(.076,.018,-.036),.52,true)
		if j%3==0:
			var end := b+parent.basis.inverse()*Vector3(-.09,-.16,-.076)
			spray(b,end-b,.48,false)
	leaf_light = 1.

	# 계단참 모서리의 가지는 골목 위에서 끝나도록 해 서쪽 시선을 비운다.
	for j in 6:
		var root := parent.to_local(Vector3(89.78+.13*j,29.95,-70.11))
		var fork := root+parent.basis.inverse()*Vector3(.23*sin(j),2.06,.09)
		var tip := parent.to_local(Vector3(90.24+.21*cos(j),33.42+.18*sin(j*2.),-71.06-.053*j))
		stem(root,fork,.039)
		stem(fork,tip,.018)
		leaf_light = .33+.16*cos(j)
		shrub(tip,.48,.36,7)
		shrub(tip,-.32,.31,5)
	leaf_light = 1.
