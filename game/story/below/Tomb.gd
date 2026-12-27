class_name HareTombRoom extends Node3D
## 이불이 다섯 줄로 깔린 방. 다섯 해 전 밤(then)과 진흙에서 파낸 지금이 같은 치수다.
## 원점은 방바닥 가운데. 창은 -Z 벽 가운데(WINDOW), 문은 +X 벽(DOOR), 이불은 -X 부터 다섯 장이고 머리가 창 쪽이다.
##     var room := HareTombRoom.new(); room.then = true; add_child(room); room.mud = .4
const HALF := Vector3(2.8,2.4,2.4)
const WINDOW := Vector3(0,1.35,-2.4)
const WIDE := Vector2(1.6,.9)
const DOOR := Vector3(2.8,.9,.4)
const BEDS := [-2.1,-1.25,-.4,.45,1.3]
const HEAD := -1.35
var then := false
## 창밖에 차오른 진흙. 0 이면 없고 1 이면 창이 다 막힌다.
var mud := 0.:
	set(value):
		mud = clampf(value,0.,1.)
		if outside:
			outside.scale.y = maxf(mud,.001)
			outside.visible = mud>.002
var form := HareRough.new()
var outside: Node3D
var covers: Array[HareRough] = []
var clock_hands: Node3D

func _ready() -> void:
	add_child(form)
	shell()
	goods()
	form.pour()
	for i in BEDS.size():
		covers.append(bed(i))
	# 크기를 바꿔도 밑변이 그대로 있게 자루에 매단다.
	outside = Node3D.new()
	outside.position = WINDOW-Vector3(0,WIDE.y*.5,.2)
	add_child(outside)
	var lump := MeshInstance3D.new()
	var block := BoxMesh.new()
	block.size = Vector3(WIDE.x+.1,WIDE.y,.2)
	lump.mesh = block
	lump.material_override = HareRough.coat(HareRough.LOOKS.clay)
	lump.position.y = WIDE.y*.5
	outside.add_child(lump)
	mud = mud if then else 1.

func shell() -> void:
	var burrow := HareBurrow.new(form)
	burrow.dig(Vector2(-2.8,-2.4),Vector2(2.8,2.4),HareBurrow.flat(0.),HALF.y,["mat","wall","dark"])
	# 벽장이 있는 안쪽 구석은 한 뼘 높고 천장이 낮다.
	burrow.dig(Vector2(-2.8,1.6),Vector2(-1.2,2.4),HareBurrow.flat(.12),1.9,["wood","wood","dark"])
	burrow.pass_through(Vector2(-.8,-2.8),Vector2(.8,-2.4))
	burrow.pass_through(Vector2(2.8,0.),Vector2(3.2,.8))
	burrow.build()
	var low := WINDOW.y-WIDE.y*.5
	form.box("wall",Vector3(-.8,0,-2.5),Vector3(.8,low,-2.4))
	form.box("wall",Vector3(-.8,low+WIDE.y,-2.5),Vector3(.8,HALF.y,-2.4))
	for x: float in [-.8,-.02,.76]:
		form.box("dark",Vector3(x,low,-2.46),Vector3(x+.04,low+WIDE.y,-2.38),false)
	for y: float in [low-.03,low+WIDE.y]:
		form.box("dark",Vector3(-.86,y,-2.48),Vector3(.86,y+.05,-2.34),false)
	form.box("wall",Vector3(2.8,1.8,0.),Vector3(2.9,HALF.y,.8))
	for z: float in [-.04,.78]:
		form.box("dark",Vector3(2.74,0,z),Vector3(2.86,1.85,z+.06),false)
	# 기둥과 상인방, 천장 막대. 벽이 한 장으로 보이지 않게 한다.
	for x: float in [-1.6,1.6]:
		form.box("dark",Vector3(x-.05,0,-2.44),Vector3(x+.05,HALF.y,-2.33),false)
		form.box("dark",Vector3(x-.05,0,2.33),Vector3(x+.05,HALF.y,2.44),false)
	for z: float in [-2.38,2.34]:
		form.box("dark",Vector3(-2.8,1.86,z),Vector3(2.8,1.95,z+.04),false)
	for i in range(6):
		form.box("dark",Vector3(-2.3+i*.9,HALF.y-.05,-2.4),Vector3(-2.26+i*.9,HALF.y,2.4),false)

func goods() -> void:
	# 아이 책상, 벽시계, 앉은뱅이 거울, 접어 세운 상
	form.box("wood",Vector3(1.5,.5,1.75),Vector3(2.5,.55,2.32))
	for x: float in [1.54,2.4]:
		form.box("wood",Vector3(x,0,1.8),Vector3(x+.06,.5,2.28),false)
	form.box("red",Vector3(1.72,.55,1.9),Vector3(2.02,.86,2.2),false)
	form.slab("paper",Transform3D(Basis(Vector3.UP,.3),Vector3(2.22,.56,1.98)),Vector3(.21,.01,.3),false)
	form.slab("wood",Transform3D(Basis(Vector3.RIGHT,-.2),Vector3(.5,.42,2.2)),Vector3(.95,.8,.04),false)
	form.box("dark",Vector3(2.7,1.5,-1.5),Vector3(2.79,1.95,-1.15),false)
	form.box("white",Vector3(2.69,1.62,-1.46),Vector3(2.7,1.9,-1.19),false)
	clock_hands = Node3D.new()
	clock_hands.position = Vector3(2.685,1.76,-1.325)
	add_child(clock_hands)
	for one: Array in [[.07,67.],[.105,84.]]:
		var hand := MeshInstance3D.new()
		var stick := BoxMesh.new()
		stick.size = Vector3(.004,one[0],.012)
		hand.mesh = stick
		hand.material_override = HareRough.coat(HareRough.LOOKS.black)
		var turn := Basis(Vector3.RIGHT,deg_to_rad(-one[1]))
		hand.transform = Transform3D(turn,turn*Vector3(0,one[0]*.5,0))
		clock_hands.add_child(hand)
	if then:
		return
	# 창으로 밀려든 진흙이 벽을 타고 굳었다. 파낸 삽자국과 버팀목이 남아 있다.
	heap(form,Vector3(-.1,-.05,-2.35),1.15,.95,"clay",Vector2(1.,.42))
	heap(form,Vector3(-2.75,-.05,-.6),.95,1.25,"clay",Vector2(.5,1.3))
	heap(form,Vector3(2.5,-.05,-2.2),.75,.8,"clay")
	heap(form,Vector3(-.5,-.05,2.45),.8,.55,"clay",Vector2(1.4,.5))
	for p: Vector2 in [Vector2(-1.68,.75),Vector2(1.78,.95)]:
		form.stick("wood",Vector3(p.x,0,p.y),Vector3(p.x+.05,HALF.y,p.y),.11,.11)
		form.box("wood",Vector3(p.x-.4,HALF.y-.14,p.y-.06),Vector3(p.x+.45,HALF.y-.04,p.y+.06),false)

static func heap(into: HareForm,at: Vector3,r: float,tall: float,kind: String,wide := Vector2.ONE,solid := true) -> void:
	var p := func(a: int,t: int) -> Vector3:
		var turn := (a%10)*TAU/10.
		var far: float = [r,r*.74,r*.36,0.][t]*(1.+.15*sin(a%10*2.3+at.x*3.+at.z))
		return at+Vector3(cos(turn)*far*wide.x,[-.05,tall*.5,tall*.88,tall][t],sin(turn)*far*wide.y)
	for k in range(10):
		for t in range(3):
			into.quad(kind,p.call(k,t),p.call(k+1,t),p.call(k+1,t+1),p.call(k,t+1),solid)

## 이불 한 채. 요와 베개는 바닥에, 덮는 이불만 따로 돌려준다.
func bed(i: int) -> HareRough:
	var x: float = BEDS[i]
	var under := HareRough.new()
	add_child(under)
	under.box("white",Vector3(x-.39,.0,HEAD-.32),Vector3(x+.39,.07,HEAD+1.75),false)
	under.box("cloth" if i%2 else "white",Vector3(x-.2,.07,HEAD-.26),Vector3(x+.2,.15,HEAD+.08),false)
	under.pour()
	var over := HareRough.new()
	over.position = Vector3(x,0,HEAD)
	add_child(over)
	var small := i==2
	var long := 1.2 if small else 1.72
	var p := func(a: int,b: int) -> Vector3:
		var u := a/6.-.5
		var v := b/8.
		var hill := sqrt(maxf(0.,1.-pow(absf(u)*2.,3.4)))
		var knee := .06*exp(-pow((v-.62)*6.,2.))+.05*exp(-pow((v-.95)*9.,2.))
		return Vector3(u*.9+.02*sin(v*9.+i),.065+hill*(.25+knee)+.012*sin(u*17.+v*11.+i),.24+v*(long-.24))
	for a in range(6):
		for b in range(8):
			over.quad(["cloth","mat","paper","red","mat"][i],p.call(a,b),p.call(a+1,b),p.call(a+1,b+1),p.call(a,b+1),false)
			# 안쪽에서 봐도 뚫려 보이지 않게
			over.quad(["cloth","mat","paper","red","mat"][i],p.call(a,b+1),p.call(a+1,b+1),p.call(a+1,b),p.call(a,b),false)
	over.pour()
	return over

## i 번째 이불에 사람을 눕힌다. clay 면 진흙 속에서 희게 굳은 모습이다.
func lay(i: int,who: String,clay := true) -> HareStoryPerson:
	var one := HareStoryPerson.make(who)
	add_child(one)
	one.player.play("Idle_Loop")
	one.player.seek(.3*i,true)
	var size := one.scale
	one.basis = Basis(Vector3.RIGHT,-PI/2.)
	one.scale = size
	one.position = Vector3(BEDS[i],.13,HEAD+1.62*size.y)
	# 팔을 몸에 붙인다. 이불 밖으로 삐져나오지 않게.
	for side: String in ["l","r"]:
		var arm := one.skeleton.find_bone("upperarm_"+side)
		var bent := one.skeleton.get_bone_global_pose(arm)
		var down := one.skeleton.get_bone_global_pose(one.skeleton.find_bone("hand_"+side)).origin-bent.origin
		var turn := Quaternion(down.normalized(),Vector3(.1*signf(down.x),-1.,.12).normalized())
		bent.basis = Basis(turn)*bent.basis
		one.skeleton.set_bone_global_pose(arm,bent)
		# 치마와 발끝이 이불을 뚫지 않게 이불 속 다리만 납작하게 한다.
		one.skeleton.set_bone_pose_scale(one.skeleton.find_bone("thigh_"+side),Vector3(.2,.7,.2))
	if clay:
		one.die(true)
		one.set_every("chalk",1.)
	else:
		one.face(0.,1.)
	return one

## 누운 사람이 보는 자리와 방향
func eye(i: int) -> Vector3:
	return to_global(Vector3(BEDS[i],.36,HEAD+.02))
