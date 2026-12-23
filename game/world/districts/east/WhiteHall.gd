extends "res://world/districts/east/HighStreet.gd"
## 본통 서쪽 어귀의 흰 건물(B2557). 유리 벽, 앞으로 나온 2층 띠, 서쪽 끝의 높은 탑.
## 앞면 치수는 N264·N268·N272·N293·N295 사진에서 읽었다. 옆면과 뒷면의 창은 추정이다.
const WHITE := "2#e2e0d9"
const SHADE := "2#c9c7c0"
const BRONZE := "2b2320"
const GLASS := "glass"
const BLIND := "a9aca0"
const STONE := "2#8d8b85"
const TEAL := "1d5a58"
const TOP := 12.2
const TOWER := 19.4
const EAVE := 7.2
const LIP := 8.05
const REACH := 1.5
const LEFT := 1.0
var feet := PackedVector3Array()

func part_material(tint: String) -> Material:
	if tint!=GLASS:
		return super.part_material(tint)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("38443c")
	mat.metallic = .3
	mat.metallic_specular = .9
	mat.roughness = .09
	return mat

func build(world: Dictionary,village: Node3D,_height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	for house: Dictionary in world.houses:
		if house.id=="B2557":
			shell(house)
			front(face(house,8,house.z))
			tower()
			entrance()
			close("WhiteHall_")
			return
	push_error("[town] 흰 건물 집터 B2557 없음")

# 벽면마다 흰 벽을 덧대고 지붕을 한 층 높인다. 동쪽 골목의 1층은 원래 문과 화분을 남긴다.
func shell(house: Dictionary) -> void:
	for side in 10:
		var w := face(house,side,house.z)
		var low := 3.05 if side==9 else -.1
		b(w*.5,(TOP+low)*.5,.03,w+.10,TOP-low,.10,WHITE)
		b(w*.5,TOP+.03,-.10,w+.10,.06,.38,SHADE)
		if side in [0,4,9]:
			var count := int(w/3.3)
			for i in count:
				for y: float in [4.6,7.9]:
					slot(w*(i+.5)/count,y,1.45,1.05)
		# 벽마다 틀이 다르므로 무늬가 이어지도록 따로 묶는다.
		close("HallShell%d_" % side)
	var flat := PackedVector2Array()
	for i in 10:
		flat.append(Vector2(house.poly[i][0],-float(house.poly[i][1])))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in Geometry2D.triangulate_polygon(flat):
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3(flat[k].x,house.z+TOP-.35,flat[k].y))
	var roof := MeshInstance3D.new()
	roof.name = "HallRoof"
	roof.mesh = tool.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("8f908b")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	roof.material_override = mat
	add_child(roof)

func slot(x: float,y: float,w: float,h: float) -> void:
	b(x,y,.085,w,h,.02,GLASS)
	b(x,y,.10,.05,h,.03,"77797a")
	for side: float in [-1.,1.]:
		b(x+side*w*.5,y,.11,.05,h+.05,.07,"77797a")
		b(x,y+side*h*.5,.11,w+.05,.05,.07,"77797a")

func front(w: float) -> void:
	# 유리 벽. 여덟 칸이고 문 위와 가운데에 가로대가 지난다.
	var span_w := w-LEFT-.25
	b(LEFT+span_w*.5,(EAVE+.5)*.5,.10,span_w,EAVE-.5,.04,GLASS)
	b(LEFT*.5,EAVE*.5,.20,LEFT,EAVE+.2,.40,WHITE)
	b(w*.5,.22,.22,w,.60,.44,STONE)
	b(w*.5,EAVE-.12,.20,w,.28,.36,BRONZE)
	for i in 9:
		b(LEFT+span_w*i/8.,(EAVE+.5)*.5,.17,.09,EAVE-.5,.14,BRONZE)
	for y: float in [.56,3.05,5.0]:
		b(LEFT+span_w*.5,y,.16,span_w,.08,.12,BRONZE)
	# 안쪽 세로 가리개. 위 칸은 대부분 내려져 있다.
	for i in 8:
		var x := LEFT+span_w*(i+.5)/8.
		var drop: float = [2.0,1.95,1.1,2.0,2.05,.9,2.0,1.95][i]
		for k in 9:
			b(x+(k-4)*.135,EAVE-.15-drop*.5,.125,.118,drop,.01,BLIND if (k+i)%3 else "979b8e")
	# 앞으로 나온 2층 띠
	var z := REACH*.5+.05
	band(w)
	var from := .84
	var wide := w-.44-from
	var low := LIP+1.2
	var high := TOP-1.05
	b(from+wide*.5,(low+high)*.5,REACH+.055,wide,high-low,.02,GLASS)
	for i in 48:
		if not i%12 in [3,8]:
			b(from+wide*(i+.5)/48.,(low+high)*.5-.02,REACH+.067,wide/48.-.03,high-low-.1,.006,BLIND if i%5 else "979b8e")
	for i in 13:
		b(from+wide*i/12.,(low+high)*.5,REACH+.08,.055,high-low,.06,"5d6262")
	b(from+wide*.5,low-.02,REACH+.10,wide,.06,.14,SHADE)
	b(w*.5,TOP+.03,z,w+.04,.06,REACH+.04,SHADE)

# 띠의 옆모습을 가로로 밀어 만든다. 아랫면은 유리 위에서 바깥쪽으로 비스듬히 들린다.
func band(w: float) -> void:
	var z := REACH+.05
	var side := [Vector2(.05,EAVE),Vector2(z,LIP),Vector2(z,TOP),Vector2(.05,TOP)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,4):
		var p: Vector2 = side[i]
		var q: Vector2 = side[(i+1)%4]
		var out := Vector3(0,p.x-q.x,q.y-p.y).normalized()
		quad(tool,[Vector3(0,p.y,p.x),Vector3(w,p.y,p.x),Vector3(w,q.y,q.x),Vector3(0,q.y,q.x)],out)
	for x: float in [0.,w]:
		var ends: Array = []
		for p: Vector2 in side:
			ends.append(Vector3(x,p.y,p.x))
		quad(tool,ends,Vector3.LEFT if x==0. else Vector3.RIGHT)
	var node := MeshInstance3D.new()
	node.name = "HallBand"
	node.mesh = tool.commit()
	node.material_override = part_material(WHITE)
	add_child(node)
	# 그늘지는 아랫면
	var slope := side[1] as Vector2-(side[0] as Vector2)
	var turn := wall.basis*Basis(Vector3.RIGHT,-atan2(slope.y,slope.x))
	piece(wall*Vector3(w*.5,(EAVE+LIP)*.5-.01,z*.5+.02),Vector3(w,.04,slope.length()),"2#8f8d87",turn)

func quad(tool: SurfaceTool,local: Array,out: Vector3) -> void:
	var order := [0,1,2,0,2,3]
	if (local[1]-local[0]).cross(local[2]-local[0]).dot(out)>0:
		order.reverse()
	for k: int in order:
		tool.set_normal(wall.basis*out)
		tool.add_vertex(wall*(local[k] as Vector3))

func tower() -> void:
	var x := 13.42
	var w := 3.72
	b(x,(TOWER-.4)*.5,-3.55,w,TOWER+.4,7.4,WHITE)
	b(x,TOWER+.23,-3.55,w+.06,.06,7.46,SHADE)
	# 지붕 위로 보이는 동쪽 옆면의 세로 창
	b(x-w*.5-.01,15.6,-3.4,.03,4.6,1.1,GLASS)
	for z: float in [-3.95,-2.85]:
		b(x-w*.5-.02,15.6,z,.06,4.7,.06,"77797a")
	# 글자를 비운 세로 간판과 안내판
	b(11.36,5.0,.72,.10,4.3,.62,TEAL)
	for y: float in [3.2,6.8]:
		b(11.46,y,.35,.05,.05,.5,BRONZE)
	b(13.5,1.55,.24,1.7,1.05,.10,"8e9290")
	b(13.5,1.55,.295,1.56,.91,.02,"d9d8cf")
	for i in 5:
		b(12.2+i*.62,.30,.42,.50,.42+.08*(i%3),.42,["4f6638","5f7541","6d7d49"][i%3])
	b(13.42,.08,.42,3.3,.26,.56,STONE)
	line(Vector2(11.7,.30),Vector2(15.2,.30))
	line(Vector2(15.25,.1),Vector2(15.25,-1.7))

func line(from: Vector2,to: Vector2) -> void:
	var count := maxi(1,ceili(from.distance_to(to)/.4))
	for i in count+1:
		var p := from.lerp(to,float(i)/count)
		feet.append(wall*Vector3(p.x,0,p.y))

func entrance() -> void:
	# 낮은 계단 세 단과 갈색 처마, 유리문
	for i in 3:
		b(3.35,.09+i*.15,.88-i*.17,5.1-i*.34,.17,1.5-i*.34,STONE)
	b(3.1,3.02,.95,3.3,.28,1.5,BRONZE)
	b(3.1,2.86,.95,3.1,.04,1.34,"c9c3b0")
	for x: float in [1.55,4.65]:
		b(x,1.7,1.55,.09,2.5,.09,BRONZE)
	for x: float in [2.35,3.1,3.85]:
		b(x,1.68,.20,.07,2.3,.08,"8b8d8a")
	for x: float in [2.98,3.22]:
		b(x,1.6,.27,.03,.7,.03,"c4c6c2")
	b(1.28,1.55,.62,.42,1.5,.06,TEAL)
	# 처마 앞의 글자와 유리 안쪽 포스터. 이름과 그림은 지어냈다(N293·N296).
	raised("汐見信用金庫  駅前支店",3.1,3.03,1.712,.150,"d9d5c6")
	for i in 5:
		var x := 6.0+i*.98
		b(x,1.72,.135,.62,.86,.012,"e4e2da")
		b(x,1.86,.143,.54,.46,.006,["5f8fa8","c98f5c","7d9c6a","b56a62","6d7fa6"][i])
		b(x-.09+.05*(i%3),1.78,.148,.20,.24,.004,["e8dfc4","f0e6cf","e6d58a","efe3d6","d9e2e6"][i])
		for k in 3:
			b(x,1.55-k*.07,.143,.46-.09*k,.025,.006,"55606a")
	# 경사로의 흰 난간벽
	for i in 10:
		b(6.2+i*.5,.50-i*.022,1.32,.51,.95-i*.044,.14,WHITE)
	b(8.4,.12,.80,4.9,.24,.95,STONE)
	# 앞에 놓인 긴 의자
	b(7.1,.43,1.83,1.75,.06,.42,"4b3a30")
	for x: float in [6.45,7.75]:
		b(x,.21,1.83,.10,.40,.36,"5d5f5e")
	line(Vector2(.85,1.45),Vector2(5.9,1.45))
	line(Vector2(6.1,1.3),Vector2(10.9,1.3))
	line(Vector2(6.3,1.83),Vector2(7.9,1.83))
