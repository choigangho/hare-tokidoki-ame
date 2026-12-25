extends "res://world/districts/east/ShopKit.gd"
## 상점가 남쪽 뒤 빈터를 메우는 낮은 집과 헛간. 언덕과 육교에서 내려다보면 작은 지붕이 빽빽하다(항공사진).
## 걸을 수 없는 자리에만 세운다. 길에서는 멀리 벽만 보이므로 벽은 단순하게 두고 지붕에 손을 들였다.
const FLOOR := 2.14
const U := Vector3(.9285,0,-.3714)
const V := Vector3(.3714,0,.9285)
const HOME := Vector3(303,FLOOR,-52)
enum {SHEET,CLAY,METAL,SLATE}
var roofs: SurfaceTool

func at(u: float,v: float,y := 0.) -> Vector3:
	return HOME+U*u+V*v+Vector3.UP*y

func raise_sheds(village: Node3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	begin(5121)
	roofs = SurfaceTool.new()
	roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 자리(u0,u1,v0,v1), 처마 높이, 물매 높이, 마루가 길 방향인지, 지붕 종류, 지붕 색, 벽
	shed([-9.6,-4.6,-5.8,-1.2],3.0,1.15,true,CLAY,"5b6064","mortar","a59c8a")
	shed([-4.0,1.4,-6.0,-.4],3.3,1.05,false,METAL,"6b4636","ribup","7b7466")
	shed([-9.4,-5.2,-.6,3.6],2.5,.75,false,METAL,"54707e","ribup","8d9690")
	shed([-4.5,1.3,.2,5.2],3.1,1.20,true,CLAY,"4c5054","mortar","b3a68e")
	shed([-9.2,-5.0,4.2,7.7],2.3,.55,true,METAL,"7d4a34","ribup","6f665a")
	shed([-3.6,3.8,6.0,10.6],3.1,1.25,true,CLAY,"63605c","mortar","9d9687")
	shed([-2.9,3.3,11.3,14.6],2.45,.60,true,SLATE,"66635d","ribup","857d6c")
	# 집과 집 사이에 걸친 달개지붕
	lean_roof([-4.7,-3.9,-5.0,-2.2],2.55,2.35,METAL,"8d8c85")
	lean_roof([1.4,2.1,-5.2,-1.4],2.5,2.2,METAL,"5d7a63")
	lean_roof([-5.3,-4.4,.6,3.2],2.45,2.30,METAL,"8a5b42")
	lean_roof([-3.2,1.2,5.2,6.1],2.60,2.45,METAL,"9a9a92")
	lean_roof([-2.2,2.6,10.6,11.35],2.40,2.28,METAL,"7a4c38")
	roofs.index()
	var node := MeshInstance3D.new()
	node.name = "BackShedRoofs"
	node.mesh = roofs.commit()
	node.material_override = village.finish("Roof")
	add_child(node)
	wall = Transform3D(Basis(U,Vector3.UP,V),HOME)
	ground()
	done("BackSheds_",220.)

# 위에서 보이는 지붕 한 면. ring 은 월드 자리이고 바깥은 위쪽이다.
func roof_face(ring: Array,kind: int,tint: Color) -> void:
	var n: Vector3 = ((ring[2] as Vector3)-(ring[0] as Vector3)).cross((ring[1] as Vector3)-(ring[0] as Vector3)).normalized()
	var order := [0,1,2,0,2,3]
	if n.y<0.:
		n = -n
		order = [0,2,1,0,3,2]
	for k: int in order:
		roofs.set_normal(n)
		roofs.set_uv(Vector2(kind,0))
		roofs.set_color(tint.srgb_to_linear())
		roofs.add_vertex(ring[k])

func stand(a: Vector3,x: Vector3) -> void:
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),a)

func gable_wall(length: float,eave: float,peak: float,skin: String,tint: String) -> void:
	patch(skin,Vector3(0,-.5,0),Vector3(length,0,0),Vector3(0,eave+.5,0),Color(tint),.8,RIB_PITCH if skin=="ribup" else 0.)
	if peak>eave:
		var n := Vector3.BACK
		quad(skin,[Vector3(0,eave,0),Vector3(length,eave,0),Vector3(length*.5,peak,0),Vector3(length*.5,peak,0)],[n,n,n,n],
			[Vector2(0,eave),Vector2(length,eave),Vector2(length*.5,peak),Vector2(length*.5,peak)],Color(tint),RIB_PITCH if skin=="ribup" else 0.)
	solid("plain",length*.5,-.12,.012,length+.03,.50,.05,"77736a",.004)
	# 창 하나나 둘. 어두운 유리와 알루미늄 틀
	for k in maxi(1,int(length/3.2)):
		var x := length*(k+.5)/maxi(1,int(length/3.2))+dice.randf_range(-.3,.3)
		var w := dice.randf_range(.8,1.35)
		var h := dice.randf_range(.55,.95)
		var y := minf(1.55,eave-h*.5-.35)
		solid("steel",x,y,.02,w+.08,h+.08,.05,"8f918b",.004)
		solid("gloss",x,y,.042,w,h,.03,"2a3134",.002)
		solid("steel",x,y,.060,.035,h,.02,"8f918b",.002)

func shed(area: Array,eave: float,rise: float,along: bool,kind: int,cover: String,skin: String,tint: String) -> void:
	var u0: float = area[0]
	var u1: float = area[1]
	var v0: float = area[2]
	var v1: float = area[3]
	stand(at(u0,v1),U)
	gable_wall(u1-u0,eave,eave if along else eave+rise,skin,tint)
	stand(at(u1,v0),-U)
	gable_wall(u1-u0,eave,eave if along else eave+rise,skin,tint)
	stand(at(u1,v1),-V)
	gable_wall(v1-v0,eave,eave+rise if along else eave,skin,tint)
	stand(at(u0,v0),V)
	gable_wall(v1-v0,eave,eave+rise if along else eave,skin,tint)
	# 처마를 내민 두 면. 마루를 따라 s, 마루에서 처마로 t.
	var half := (v1-v0 if along else u1-u0)*.5
	var long := u1-u0 if along else v1-v0
	const OUT := .42
	const GABLE := .28
	var drop := rise*OUT/half
	var spot := func(s: float,t: float,lift: float) -> Vector3:
		var y := eave+rise-(rise+drop)*absf(t)+lift
		var across := (half+OUT)*t
		return at(u0+s,(v0+v1)*.5+across,y) if along else at((u0+u1)*.5+across,v0+s,y)
	var paint := Color(cover)
	for t: float in [-1.,1.]:
		roof_face([spot.call(-GABLE,0.,.09),spot.call(long+GABLE,0.,.09),spot.call(long+GABLE,t,.09),spot.call(-GABLE,t,.09)],kind,paint)
		# 갈아 끼운 자리와 덧댄 판
		for k in 2+dice.randi()%2:
			var s := dice.randf_range(.1,maxf(.2,long-1.7))
			var from := dice.randf_range(.12,.55)
			var wide := dice.randf_range(.7,1.6)
			var deep := dice.randf_range(.22,.42)
			var new := kind if dice.randf()<.55 else METAL
			var other := paint.lerp([Color("8b8b84"),Color("6b4333"),Color("3f4245"),Color("9a8f78")][dice.randi()%4],.55)
			roof_face([spot.call(s,t*from,.115),spot.call(s+wide,t*from,.115),spot.call(s+wide,t*(from+deep),.115),spot.call(s,t*(from+deep),.115)],new,other)
	# 밑면과 옆 두께, 마루
	wall = Transform3D.IDENTITY
	var dark := Color("40362d")
	for t: float in [-1.,1.]:
		var ring := [spot.call(-GABLE,t,.0),spot.call(long+GABLE,t,.0),spot.call(long+GABLE,0.,.0),spot.call(-GABLE,0.,.0)]
		if (((ring[1] as Vector3)-(ring[0] as Vector3)).cross((ring[2] as Vector3)-(ring[0] as Vector3))).y>0.:
			ring.reverse()
		var n: Vector3 = ((ring[1] as Vector3)-(ring[0] as Vector3)).cross((ring[2] as Vector3)-(ring[0] as Vector3)).normalized()
		quad("wood",ring,[n,n,n,n],[Vector2(0,0),Vector2(long,0),Vector2(long,half),Vector2(0,half)],dark)
		rafter(spot.call(-GABLE,t,.045),spot.call(long+GABLE,t,.045),.05,.13,"5a554b")
		for s: float in [-GABLE,long+GABLE]:
			rafter(spot.call(s,0.,.045),spot.call(s,t,.045),.05,.13,"5a4a3c")
	rafter(spot.call(-GABLE,0.,.13),spot.call(long+GABLE,0.,.13),.24,.13,paint.darkened(.12).to_html(false))

# 월드 두 점을 잇는 각재
func rafter(a: Vector3,c: Vector3,w: float,h: float,tint: String) -> void:
	var z := (c-a).normalized()
	var x := Vector3.UP.cross(z).normalized()
	wall = Transform3D(Basis(x,z.cross(x),z),(a+c)*.5)
	solid("wood",0,0,0,w,h,a.distance_to(c),tint,.004)
	wall = Transform3D.IDENTITY

func lean_roof(area: Array,high: float,low: float,kind: int,cover: String) -> void:
	var a := at(area[0],area[2],high)
	var c := at(area[1],area[2],high)
	var d := at(area[1],area[3],low)
	var e := at(area[0],area[3],low)
	roof_face([a,c,d,e],kind,Color(cover))
	for pair: Array in [[a,c],[c,d],[d,e],[e,a]]:
		rafter(pair[0]+Vector3.DOWN*.04,pair[1]+Vector3.DOWN*.04,.04,.07,"4f463b")

# 집 사이 땅과 마당에 놓인 것
func ground() -> void:
	# 앞쪽 서쪽은 걸을 수 있는 풀밭이라 비워 둔다.
	solid("plain",-4.1,-.27,.7,12.2,.60,15.,"77736a",.02)
	solid("plain",.2,-.275,11.65,7.6,.60,7.,"77736a",.02)
	for c: Array in [[-3.9,11.6,.45,.7,"8c8a80"],[2.0,1.5,.5,1.3,"8b8f8c"],[2.0,-3.0,.55,.9,"6d5a48"],[-9.9,1.0,.4,1.2,"72706a"]]:
		solid("steel",c[0],c[3]*.5,c[1],c[2],c[3],c[2]*1.6,c[4],.02)
