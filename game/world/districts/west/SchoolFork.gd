extends RefCounted
## N098 학교 길. 두 계단 사이 좁은 삼각형에 낮은 돌과 덩굴이 붙어 있다.
const PIPE := "293235"

static func handrail(hill: HareHill,edge: PackedVector3Array) -> void:
	hill.wall_boundary(edge)
	var posts := {}
	for i in edge.size():
		var p := edge[i]
		if i%3==0 or i==edge.size()-1:
			hill.tube(posts,p+Vector3.UP*.415,.028,.93,PIPE)
			hill.tube(posts,p+Vector3.UP*.085,.052,.09,"424440")
			hill.tube(posts,p+Vector3.UP*.868,.042,.056,PIPE)
		if i>0:
			for h: float in [.39,.85]:
				hill.span(edge[i-1]+Vector3.UP*h,p+Vector3.UP*h,.034,.034,PIPE)
	hill.finish_tubes(posts,9)

static func bank(hill: HareHill) -> void:
	# 왼쪽 샛길과 오른쪽 부채꼴 첫 단 사이에서 길 쪽으로 낮아진다.
	var rim := PackedVector3Array([Vector3(171.38,29.23,-183.35),Vector3(172.65,29.18,-183.35),
		Vector3(173.38,28.69,-183.34),Vector3(174.16,28.27,-183.33),
		Vector3(174.19,28.22,-184.02),Vector3(173.27,28.66,-184.53),
		Vector3(172.46,29.1,-184.97),Vector3(171.36,29.24,-184.98)])
	var wall := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 98067
	for i in range(1,rim.size()):
		var a := rim[i-1]
		var b := rim[i]
		var steps := ceili(a.distance_to(b)/.27)
		for j in steps:
			var p := a.lerp(b,(j+.5)/steps)
			hill.piece(Vector3(p.x,(p.y+27.32)*.5,p.z),Vector3(.317,p.y-27.32,.32),"ridge_stone",Basis(Vector3.UP,rng.randf_range(-.17,.17)))
		wall.append(Vector3(a.x,27.86,a.z))
	wall.append(Vector3(rim[-1].x,27.86,rim[-1].z))
	hill.wall_boundary(wall)
	for i in 11:
		var t := i*.1
		var h := 29.18-1.02*t
		hill.piece(Vector3(171.49+2.56*t,(h+27.3)*.5,-184.16+.47*t),Vector3(.29,h-27.3,1.53-.85*t),"4a4835")
	if DisplayServer.get_name()=="headless":
		return
	var vine := preload("res://world/nature/Glory.gd").new()
	hill.add_child(vine)
	vine.position = Vector3(172.63,29.03,-184.04)
	vine.rotation.y = PI*.5
	vine.leaves.rng.seed = 98068
	for i in 8:
		vine.climb(Vector3(-.54+.14*i,-.21,.065),rng.randf_range(1.3,2.46),.06,i)
	for i in 410:
		var theta := i*2.4
		var y := rng.randf_range(.04,2.32)
		var radius := (.27+.44*sin(y*1.3))*sqrt(rng.randf())
		var tip := Vector3(cos(theta)*radius,y,radius*sin(theta)+.04)
		var color := Color("1c3824").lerp(Color("728b43"),rng.randf()*.38+y*.19)
		vine.heart(tip,rng.randf_range(.074,.167),color,sin(theta),cos(theta)*.82)
	for i in 180:
		var d := rng.randf_range(.18,1.62)
		var tip := Vector3(rng.randf_range(-.53,.53)-d*.22,.37-.66*d,d)
		vine.heart(tip,rng.randf_range(.07,.18),Color("334827").lerp(Color("77894c"),rng.randf()),cos(i),i)
	vine.finish_vines()

# 샛길 바깥 경계에 함석을 겹쳐 올린다. 앞판 아래 녹은 물이 고이는 골에 몰린다.
static func screen_wall(hill: HareHill,edge: PackedVector3Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 98053
	for i in range(0,edge.size(),2):
		var p := edge[i]+Vector3(-.256,.54,.092)
		hill.piece(p,Vector3(.546,2.26,.037),"758e89")
		hill.piece(p+Vector3(0,1.13,0),Vector3(.546,.024,.053),"628080")
		for j in 9:
			var rib := p+Vector3(.03+.06*j-.27,0,-.021)
			hill.piece(rib,Vector3(.021,2.26,.016),"758e89")
			for h: float in [-.55,.88]:
				var rust := rng.randf_range(.022,.3) if h<0 else rng.randf_range(.01,.07)
				hill.piece(rib+Vector3(0,h-rust*.5,-.009),Vector3(.019,rust,.004),"84553f")

# N067. 학교 쪽 옛 널담은 계단 바깥을 따라 돌고 손잡이는 그 안쪽을 지난다.
static func ridge(hill: HareHill,edge: PackedVector3Array) -> void:
	handrail(hill,edge)
	hill.curb_run(edge,false)
	if DisplayServer.get_name()=="headless":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 67023
	var ends := PackedVector3Array()
	for i in edge.size():
		var axis := edge[mini(i+1,edge.size()-1)]-edge[maxi(0,i-1)]
		ends.append(edge[i]+Vector3.UP.cross(axis).normalized()*.16)
	for i in range(1,ends.size()):
		var a := ends[i-1]
		var b := ends[i]
		var flat := (b-a)*Vector3(1,0,1)
		var n := maxi(1,roundi(flat.length()/.123))
		var basis := Basis.looking_at(flat)
		for h: float in [.23,.81]:
			hill.span(a+Vector3.UP*h,b+Vector3.UP*h,.042,.054,"4b413a")
		for j in n:
			var p := a.lerp(b,(j+.5)/n)
			var height := rng.randf_range(1.18,1.27)
			var size := Vector3(.032,height,flat.length()/n-.023)
			var wood: String = ["school_oak","school_ash","school_oak"][rng.randi_range(0,2)]
			hill.piece(p+Vector3.UP*(height*.5-.22)-basis.x*.033,size,wood,basis*Basis(Vector3.RIGHT,rng.randf_range(-.021,.021)))

# 두 길 사이 주택 기초의 꺾인 모서리. 바깥면만 따라 붙여 양쪽 계단 폭을 보존한다.
static func buttress(hill: HareHill) -> void:
	var trace := PackedVector2Array([Vector2(163.78,-190.76),Vector2(164.78,-191.65),
		Vector2(165.61,-192.79),
		Vector2(165.97,-193.67),Vector2(165.82,-194.22),Vector2(165.43,-195.58),Vector2(164.65,-197.06)])
	for i in range(1,trace.size()):
		var a := trace[i-1]
		var b := trace[i]
		var base := a.lerp(b,.5)
		var dir := Vector3(b.x-a.x,0,b.y-a.y)
		var frame := Basis.looking_at(dir)
		hill.piece(Vector3(base.x,35.23,base.y),Vector3(.193,3.67,dir.length()+.064),"school_rock",frame)
		hill.piece(Vector3(base.x,37.075,base.y),Vector3(.265,.074,dir.length()+.104),"938e80",frame)

	# 모서리 왼쪽 처마에서 내려온 빗물관이 아랫단 옆으로 꺾인다.
	var pipes := {}
	var bottom := Vector3(165.33,34.02,-192.12)
	hill.tube(pipes,bottom+Vector3.UP*1.47,.042,2.94,"868988")
	for h: float in [.42,1.79,2.76]:
		hill.tube(pipes,bottom+Vector3.UP*h,.052,.05,"5b5851")
		hill.piece(bottom+Vector3(-.07,h,-.065),Vector3(.032,.034,.15),"5b5851")
	hill.finish_tubes(pipes,10)
	hill.span(bottom+Vector3.UP*2.94,Vector3(165.18,37.27,-192.28),.078,.078,"868988")
	hill.span(bottom,Vector3(165.78,33.81,-192.75),.077,.077,"686967")

static func surface(tint: String) -> Material:
	var mat := StandardMaterial3D.new()
	var rock := tint=="school_rock"
	var key := "p_stone_ishigaki" if rock else "p_sd_wood"
	mat.albedo_texture = HarePictures.gen(key,"Color")
	mat.normal_enabled = true
	mat.normal_texture = HarePictures.gen(key,"NormalGL")
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE*.54 if rock else Vector3(.67,.53,.67)
	mat.albedo_color = Color(1.48,1.41,1.27) if rock else Color("7d7778" if tint=="school_oak" else "635e5e")
	return mat
