class_name HareResortFront extends HareResortFurniture
## 리조트 바깥에서 보이는 것: 현관 차양과 앞벽, 객실 동의 창, 길가 옹벽과 나무, 가로등
const Z := -21.
const LIT := Color(1.,.78,.48)
var windows: ShaderMaterial = HareResortKit.paint(LIT,.0).duplicate()

func _ready() -> void:
	dice.seed = 41
	facade()
	porch()
	wing()
	road()
	pour_all()

## 때에 맞춰 창에 불이 들어온다.
func hour(day: float) -> void:
	windows.set_shader_parameter("base",Color(.16,.2,.23) if day>.6 else LIT)
	windows.set_shader_parameter("glow",0. if day>.6 else 1.5)

func pane_at(a: Vector3,size: Vector2,yaw := 180.) -> void:
	var flat := QuadMesh.new()
	flat.size = size
	show_mesh(flat,windows,turned(a,yaw),false)

# 돌 밑단, 세로 살, 그 사이의 길쭉한 창, 처마
func facade() -> void:
	for part: Vector2 in [Vector2(-20.2,-3.1),Vector2(3.1,20.2)]:
		box("darkstone",Vector3(part.x,-.1,Z-.24),Vector3(part.y,.85,Z+.02))
		box("stone",Vector3(part.x,.85,Z-.3),Vector3(part.y,.95,Z+.02),Color(1.15,1.12,1.05))
		box("plaster",Vector3(part.x,.95,Z-.14),Vector3(part.y,4.9,Z+.02),Color(.93,.87,.76))
		var many := roundi((part.y-part.x)/1.9)
		for i in many+1:
			var x := lerpf(part.x,part.y-.22,i/float(many))
			box("veneer",Vector3(x,.95,Z-.36),Vector3(x+.22,4.7,Z-.1),Color(.8,.78,.75))
			if i<many and i%3!=1:
				pane_at(Vector3(x+.22+(part.y-part.x)/many*.5-.11,2.7,Z-.15),Vector2(.7,2.5))
				box("dark",Vector3(x+.62,1.38,Z-.2),Vector3(x+1.5,1.45,Z-.13))
	box("board",Vector3(-20.8,4.62,Z-1.1),Vector3(20.6,4.78,Z+.4),Color(.9,.85,.78))
	box("dark",Vector3(-20.8,4.78,Z-1.16),Vector3(20.6,5.02,Z+.4),Color(1.6,1.5,1.4))
	# 처마 물받이가 샌 자국
	for x: float in [-15.3,-8.2,7.4,16.9]:
		box("plaster",Vector3(x,1.2,Z-.146),Vector3(x+.18+dice.randf()*.2,4.6,Z-.13),Color(.72,.66,.56),false)

# 차가 들어와 서는 차양. 굵은 기둥 넷에 나무 천장
func porch() -> void:
	var low := Vector3(-4.6,3.35,-30.)
	var high := Vector3(4.6,3.72,-23.4)
	box("board",low,high,Color(.95,.9,.82))
	box("dark",Vector3(low.x-.12,3.5,low.z-.12),Vector3(high.x+.12,3.95,high.z),Color(1.6,1.5,1.4))
	var x := low.x+.1
	while x<high.x-.1:
		box("veneer",Vector3(x,3.27,low.z+.1),Vector3(x+.12,3.35,high.z-.1),Color.WHITE,false)
		x += .4
	for px: float in [-4.1,4.1]:
		for pz: float in [-29.5,-24.4]:
			box("darkstone",Vector3(px-.38,0,pz-.38),Vector3(px+.38,.6,pz+.38))
			box("stone",Vector3(px-.29,.6,pz-.29),Vector3(px+.29,3.35,pz+.29))
			sconce(turned(Vector3(px,2.1,pz-.3),180))
	for p: Vector2 in [Vector2(-2.4,-28.4),Vector2(2.4,-28.4),Vector2(-2.4,-25.4),Vector2(2.4,-25.4)]:
		glow(Transform3D(Basis(Vector3.RIGHT,PI/2.),Vector3(p.x,3.26,p.y)),Vector2(.3,.3),Color(1.,.85,.6),2.)
	lamp(Vector3(0,3.,-27.),8.,1.5,Color(1.,.8,.54))
	words("ようこそ",turned(Vector3(0,3.72,low.z-.14),180),.32,Color(.95,.86,.62))
	box("carpet",Vector3(-1.5,.0,-26.6),Vector3(1.5,.015,-24.1),Color(1.4,.45,.4),false)
	# 현관 양옆 화단. 가지런히 깎은 나무와 막 심은 자리
	for side: float in [-1.,1.]:
		var a := Vector3(side*3.5 if side>0. else -8.4,0,-24.2)
		box("stone",a,a+Vector3(4.9,.42,1.5))
		box("soil",a+Vector3(.12,.4,.12),a+Vector3(4.78,.44,1.38),Color.WHITE,false)
		for i in 5:
			shrub(a+Vector3(.6+i*.92,.42,.75),dice.randf_range(.3,.42))

func shrub(at: Vector3,r: float) -> void:
	spun("leaf",turned(at,dice.randf()*90.),[Vector2(r*.5,0),Vector2(r,r*.5),Vector2(r*.95,r*1.1),Vector2(r*.55,r*1.6),Vector2(0,r*1.75)],Color(.17,.29,.13).lerp(Color(.28,.36,.14),dice.randf()),7)

# 객실 동 뒤쪽의 복도 창과 층 띠
func wing() -> void:
	for y: float in [-1.8,1.4,4.6,7.8,11.]:
		box("board",Vector3(20.,y-.32,-12.5),Vector3(62.2,y-.06,-12.28),Color(.84,.79,.7),false)
		for i in 14:
			pane_at(Vector3(21.6+i*2.95,y+1.55,-12.42 if y!=7.8 else -12.44),Vector2(1.5,1.1))
			box("dark",Vector3(20.8+i*2.95,y+.94,-12.5),Vector3(22.4+i*2.95,y+1.,-12.36),Color(1.4,1.4,1.4),false)
	box("dark",Vector3(20,14.4,-12.5),Vector3(62.2,14.6,-.2),Color(1.5,1.4,1.3),false)

# 찻길 건너 옹벽, 난간, 나무
func road() -> void:
	for i in 24:
		var x := -58.+i*5.7
		var high := 1.5+.35*sin(i*.9)
		box("concrete",Vector3(x,-.2,-38.3),Vector3(x+5.62,high,-37.6),Color(.95,.94,.9)*dice.randf_range(.86,1.04))
		for k in 2:
			box("dark",Vector3(x+1.3+k*2.8,.35,-37.6),Vector3(x+1.42+k*2.8,.47,-37.57),Color.WHITE,false)
			box("concrete",Vector3(x+1.27+k*2.8,-.1,-37.598),Vector3(x+1.45+k*2.8,.36,-37.585),Color(.55,.56,.48),false)
	box("white",Vector3(-60,.004,-34.08),Vector3(80,.012,-33.96),Color.WHITE,false)
	for i in 9:
		pole(Vector3(-50.+i*15.,0,-30.9))
	for i in 46:
		var x := dice.randf_range(-58.,78.)
		var z := dice.randf_range(-58.,-41.)
		pine(Vector3(x,remap(z,-42.,-60.,3.,14.) if z<-42. else 2.6,z),dice.randf_range(4.5,8.5))
	for i in 26:
		shrub(Vector3(dice.randf_range(-56.,76.),1.7+dice.randf()*.5,dice.randf_range(-39.9,-38.6)),dice.randf_range(.5,.9))

func pole(at: Vector3) -> void:
	spun("steel",Transform3D(Basis.IDENTITY,at),[Vector2(.11,0),Vector2(.09,.25),Vector2(.05,.3),Vector2(.045,3.5)],Color(.4,.42,.4),6)
	soft("steel",Transform3D(Basis.IDENTITY,at+Vector3(0,3.5,-.35)),Vector3(-.09,0,-.35),Vector3(.09,.1,.4),.03,Color(.4,.42,.4))
	glow(Transform3D(Basis(Vector3.RIGHT,PI/2.),at+Vector3(0,3.49,-.42)),Vector2(.14,.5),Color(1.,.86,.62),1.6)

## 층층이 진 바늘잎나무. 층마다 조금씩 비뚤다.
func pine(at: Vector3,tall: float) -> void:
	rod("wood",at-Vector3(0,.4,0),at+Vector3(0,tall*.5,0),tall*.022,Color(.6,.55,.5),5)
	var tint := Color(.11,.2,.12).lerp(Color(.2,.27,.12),dice.randf())
	for i in 4:
		var y := tall*(.2+i*.2)
		var r := tall*(.24-i*.045)
		var tilt := Basis.from_euler(Vector3(dice.randf_range(-.08,.08),dice.randf()*TAU,dice.randf_range(-.08,.08)))
		spun("leaf",Transform3D(tilt,at+Vector3(0,y,0)),[Vector2(r*.35,.12*r),Vector2(r,-.1*r),Vector2(r*.5,tall*.13),Vector2(0,tall*.3)],tint*(1.+i*.1),7)
