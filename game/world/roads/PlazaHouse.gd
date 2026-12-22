extends "res://world/roads/CarPark.gd"
## 광장 옆 하늘색 담 위의 흰 2층집. 옛 B2396을 헐고 2025년 N198·N189·N223·N238·N180 사진에서 읽었다.
## 좌표 틀은 Plaza.gd와 같다: x 길을 따라 북서쪽(s), z 길 쪽(o). 두 촬영점의 방위가 만나는 자리로 쟀다.
## 집 뒤(서쪽)와 1층 남쪽은 사진에 가려 추정이다.
const BLUE := "2#8ba7b1"
const BLUE_CAP := "2#a4bac0"
const BLACK := "24262a"
const WHITE := "2#dcdedd"
const SOFFIT := "2#cfcdc4"
const BEIGE := "2#b9aa95"
const BRONZE := "2e2521"
const WOODEN := "6e4c33"
const VERDIGRIS := "2#8b9c93"
const WHITE_PIPE := "cfcdc5"
const GLASS := "glass"
const LACE := "lace"
const CLEAR := "clear"
const FLOOR := 13.65
const EAVE := 18.95
const PITCH := .36
var base := Transform3D.IDENTITY
var road: Callable
var tiles: SurfaceTool

func part_material(tint: String) -> Material:
	if tint not in [GLASS,LACE,CLEAR]:
		return super.part_material(tint)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color({GLASS:"30383a",LACE:"a5a79f",CLEAR:"b59a80a8"}[tint])
	mat.metallic_specular = .8
	mat.roughness = .12
	if tint==CLEAR:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = .45
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

func raise(village: Node3D,frame: Transform3D,road_height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	base = frame
	road = road_height
	wall = base
	yard_walls()
	garage()
	close("HouseYard_")
	body()
	roofs()
	close("HouseBody_")
	road_side()
	south_side()
	north_side()
	west_side()

# 상자를 두 모서리로 놓는다.
func box(x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,tint: String) -> void:
	b((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5,absf(x1-x0),y1-y0,absf(z1-z0),tint)

# 벽마다 가로를 x로, 밖을 +z로 잡는다. south의 x는 o, north는 -o, west는 -s다.
func aim(side: String,at: float) -> void:
	var out: Vector3 = {"road":Vector3(0,0,1),"south":Vector3(-1,0,0),"north":Vector3(1,0,0),"west":Vector3(0,0,-1)}[side]
	wall = base*Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),out*at*(-1. if side in ["south","west"] else 1.))

func window(x0: float,x1: float,low: float,high: float,panes: int,frame: String,pane:=GLASS,z:=0.) -> void:
	var m := (x0+x1)*.5
	var y := (low+high)*.5
	b(m,y,z+.012,x1-x0,high-low,.03,pane)
	for i in panes+1:
		b(lerpf(x0,x1,float(i)/panes),y,z+.04,.05 if i%panes else .07,high-low+.06,.06,frame)
	for at: float in [low,high]:
		b(m,at,z+.045,x1-x0+.07,.06,.08,frame)
	b(m,low-.055,z+.06,x1-x0+.16,.035,.13,frame)

func fence(from: Vector3,to: Vector3,high: float,gap:=.085) -> void:
	for h: float in [.06,high]:
		bar(from+Vector3.UP*h,to+Vector3.UP*h,.05,BLACK)
	var length := from.distance_to(to)
	var n := ceili(length/gap)
	for i in range(1,n):
		var p := from.lerp(to,float(i)/n)
		b(p.x,p.y+high*.5,p.z,.016,high,.016,BLACK)
	n = maxi(1,roundi(length/1.4))
	for i in n+1:
		var p := from.lerp(to,float(i)/n)
		b(p.x,p.y+high*.5+.02,p.z,.055,high+.08,.055,BLACK)

func yard_walls() -> void:
	# 길가의 낮은 담. 윗면은 수평이고 길이 오르는 만큼 낮아 보인다.
	box(7.62,13.75,9.7,12.88,-3.25,-3.01,BLUE)
	box(7.58,13.78,12.88,12.94,-3.30,-2.97,BLUE_CAP)
	box(7.62,7.86,11.6,12.88,-5.2,-3.2,BLUE)
	box(7.58,7.90,12.88,12.94,-5.2,-3.2,BLUE_CAP)
	for y: float in [11.52,12.13]:
		box(8.96,13.75,y-.012,y+.012,-3.02,-3.003,"3a4649")
	b(12.98,12.60,-3.0,.36,.20,.05,"33322f")
	b(13.45,12.60,-3.0,.22,.10,.02,"d8d8d2")
	# 안쪽 마당과 한 단 높은 집터
	box(7.35,10.6,11.7,12.86,-25.5,-3.2,"2#6d6a52")
	box(10.5,13.75,11.7,12.86,-5.0,-3.2,"2#6d6a52")
	box(10.55,14.98,11.0,13.62,-5.12,-4.9,BLUE)
	box(10.55,10.77,12.4,13.62,-12.4,-5.0,BLUE)
	box(10.51,14.98,13.62,13.67,-5.16,-4.86,BLUE_CAP)
	box(10.51,10.81,13.62,13.67,-12.4,-5.0,BLUE_CAP)
	box(10.7,14.7,12.5,FLOOR-.03,-20.6,-5.0,"2#98958a")
	# 옛 집이 서 있던 빈 자리의 뒤뜰
	box(10.6,23.6,12.0,12.97,-25.3,-19.9,"2#7b786b")
	box(22.5,24.4,11.9,12.97,-25.3,-14.0,"2#7b786b")
	fence(Vector3(10.66,13.67,-5.01),Vector3(14.93,13.67,-5.01),.55)
	fence(Vector3(10.66,13.67,-5.01),Vector3(10.66,13.67,-8.2),.55)
	# 담 밑 배수 도랑의 쇠살 덮개와 차고 앞 붉은 철판
	var a := 8.98
	while a<20.:
		var from := Vector3(a,road.call(a,-2.75)+.02,-2.80)
		var to := Vector3(a+.46,road.call(a+.46,-2.75)+.02,-2.80)
		var plate := a>13.4
		span(wall*from,wall*to,.34 if plate else .22,.035,"2#6a3f35" if plate else "2#4f4a45")
		for k in 4:
			var lift := Vector3(0,.021,-.12+k*.08 if plate else -.075+k*.05)
			bar(from+lift,to+lift,.012,"54322b" if plate else "2a2826")
		a += .49
	# 대문: 검은 살문 두 짝, 타일 두 단
	var low: float = road.call(14.3,-2.8)
	for i in 2:
		box(13.76,14.93,low-.2,low+.24+.24*i,-3.6,-2.98-.30*i,"2#6f6a60")
	for i in 5:
		b(13.88+i*.24,low+.12,-2.975,.012,.22,.012,"47443e")
	var foot := low+.50
	box(13.64,13.77,low-.4,12.88,-5.0,-3.2,BLUE)
	box(13.78,14.92,foot,12.62,-3.42,-3.40,"191b1e")
	for x: float in [13.80,14.32,14.38,14.90]:
		b(x,(foot+12.66)*.5,-3.36,.05,12.66-foot,.05,BLACK)
	for y: float in [foot+.03,foot+.42,12.62]:
		b(14.35,y,-3.36,1.12,.05,.045,BLACK)
	for i in 12:
		b(13.86+i*.089,(foot+12.62)*.5,-3.37,.018,12.60-foot,.018,"3c4246")
	b(14.35,foot+.75,-3.32,.16,.16,.03,"3f4245")
	box(13.76,14.94,foot-.4,foot,-4.95,-3.4,"2#8b877c")

# 셔터 폭 4.2 m의 차고. 처마벽과 흰 셔터 상자가 겹으로 나온다.
func garage() -> void:
	var low: float = road.call(15.,-2.8)-.5
	box(14.94,15.22,low,14.42,-5.7,-3.0,BLUE)
	box(19.78,20.06,low,14.42,-5.7,-3.0,BLUE)
	box(15.2,19.8,13.62,14.42,-5.7,-3.12,BLUE)
	box(14.90,20.10,14.40,14.47,-5.72,-2.94,BLUE_CAP)
	box(15.0,20.0,14.0,14.42,-3.12,-2.86,BLUE)
	box(14.98,20.02,13.96,14.02,-3.05,-2.82,"3a3f3f")
	box(15.22,19.78,13.52,13.98,-3.2,-2.98,"2#d5d5ce")
	for x: float in [16.35,17.5,18.65]:
		b(x,13.75,-2.972,.012,.44,.012,"a5a59e")
	var y0: float = road.call(15.2,-2.8)+.30
	var y1: float = road.call(19.8,-2.8)+.10
	box(15.22,19.78,y1-.05,13.54,-3.24,-3.18,"0#aeb0ae")
	for x: float in [15.24,19.76]:
		b(x,(y0+13.5)*.5,-3.14,.06,13.5-y0,.10,"8c8e8b")
	# 셔터 앞의 경사진 콘크리트 턱
	for i in 10:
		var p := lerpf(15.2,19.8,(i+.5)/10.)
		var g: float = road.call(p,-2.8)
		var top := maxf(y0+.0,g+.08)
		box(p-.232,p+.232,g-.3,top-.0,-3.4,-3.10,"2#a3a299")
		span(wall*Vector3(p,top-.02,-3.12),wall*Vector3(p,g+.03,-2.96),.464,.03,"2#a3a299")
	hydrant()
	b(15.08,12.8,-2.985,.10,.16,.03,"d5d7d3")

# 길에 놓인 소화전 뚜껑
func hydrant() -> void:
	var y: float = road.call(15.,-1.7)+.016
	b(15.0,y,-1.68,.66,.016,.46,"2a2622")
	b(15.0,y+.004,-1.68,.58,.016,.38,"d98a26")
	b(15.0,y+.008,-1.68,.40,.016,.17,"2a2622")
	for i in 4:
		for side: float in [-1.,1.]:
			b(14.79+i*.14,y+.006,-1.68+side*.14,.05,.016,.035,"2a2622")
	letter("消火栓",wall*Vector3(15.0,y+.020,-1.68),.115,"d98a26",atan2(wall.basis.z.x,wall.basis.z.z),30.)
	(get_child(-1) as Label3D).rotation.x = -PI*.5

func body() -> void:
	# 본채, 발코니 밑, 현관 옆방
	box(14.6,22.6,10.9,EAVE,-20.,-5.7,WHITE)
	box(13.0,14.7,12.3,EAVE,-20.,-10.5,BEIGE)
	box(13.0,14.7,12.3,16.5,-10.5,-5.78,WHITE)
	box(12.6,14.7,12.3,16.08,-8.2,-5.5,WHITE)
	# 옆방 지붕
	box(11.98,14.62,16.06,16.13,-8.8,-4.9,SOFFIT)
	box(11.94,14.62,16.12,16.24,-8.84,-4.86,VERDIGRIS)
	# 발코니 난간벽
	box(12.98,13.12,16.24,17.50,-10.5,-5.68,WHITE)
	box(12.98,14.62,16.24,17.50,-5.82,-5.68,WHITE)
	box(12.95,13.15,17.50,17.55,-10.5,-5.65,BRONZE)
	box(12.95,14.62,17.50,17.55,-5.85,-5.65,BRONZE)
	# 발코니를 덮는 갈색 골조와 반투명 지붕
	for z: float in [-5.75,-7.3,-8.9,-10.4]:
		b(13.05,18.0,z,.09,1.0,.09,BRONZE)
	var outer := 18.48
	var inner := 18.88
	bar(Vector3(12.55,outer,-5.35),Vector3(12.55,outer,-10.7),.11,BRONZE)
	bar(Vector3(13.6,lerpf(outer,inner,.51),-5.35),Vector3(13.6,lerpf(outer,inner,.51),-10.7),.06,BRONZE)
	for i in 8:
		var z := lerpf(-5.38,-10.66,i/7.)
		bar(Vector3(12.55,outer,z),Vector3(14.6,inner,z),.06,BRONZE)
	for i in 7:
		var z := lerpf(-5.38,-10.66,(i+.5)/7.)
		span(wall*Vector3(12.6,outer+.04,z),wall*Vector3(14.58,inner+.04,z),.70,.012,CLEAR)
	# 북쪽 욕실채
	box(22.5,23.65,11.6,18.25,-14.2,-9.35,WHITE)
	box(22.5,23.1,11.6,17.85,-9.4,-8.25,WHITE)
	box(22.5,23.70,18.22,18.30,-14.25,-9.30,SOFFIT)
	box(22.5,23.15,17.82,17.90,-9.4,-8.20,SOFFIT)
	box(22.5,23.68,11.6,12.95,-14.23,-9.32,"2#93a3a6")
	box(22.5,23.13,11.6,12.85,-9.4,-8.22,"2#93a3a6")
	# 북쪽 길가의 낮은 블록담과 푸른 난간
	var line := [Vector3(22.72,0,-7.3),Vector3(25.3,0,-10.4),Vector3(24.5,0,-14.6)]
	var top := [12.62,13.05,13.25]
	for i in 2:
		var from: Vector3 = line[i]
		var to: Vector3 = line[i+1]
		span(wall*(from+Vector3.UP*(top[i]-.65)),wall*(to+Vector3.UP*(top[i+1]-.65)),.15,1.3,"2#8d8a80")
		for h: float in [.28,.52]:
			bar(from+Vector3.UP*(top[i]+h),to+Vector3.UP*(top[i+1]+h),.045,"43535f")
		for k in 4:
			var p := from.lerp(to,k/3.)
			b(p.x,lerpf(top[i],top[i+1],k/3.)+.26,p.z,.05,.58,.05,"43535f")
	box(22.6,25.2,11.6,12.55,-14.6,-10.2,"2#7b786b")

# --- 기와지붕 ------------------------------------------------------------

func roofs() -> void:
	tiles = SurfaceTool.new()
	tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
	box(14.0,23.2,EAVE-.02,EAVE+.10,-20.6,-5.1,SOFFIT)
	box(12.4,14.05,EAVE-.02,EAVE+.10,-20.6,-9.95,SOFFIT)
	hip(14.0,23.2,-20.6,-5.1,EAVE+.10)
	hip(12.4,23.2,-20.6,-9.95,EAVE+.10)
	# 현관채: 낮은 기와지붕과 작은 박공
	box(11.0,13.05,16.42,16.52,-12.5,-8.1,WOODEN)
	hip(10.7,15.2,-12.8,-7.8,16.52,.34,13.0)
	gable(10.62,12.9,-10.3,.98,16.62)
	# 뒤쪽 낮은 부엌채
	box(13.6,19.2,12.3,15.5,-24.9,-20.,BEIGE)
	box(13.1,19.7,15.46,15.56,-25.3,-19.9,WOODEN)
	hip(13.1,19.7,-25.3,-15.,15.56,.34,INF,-20.)
	tiles.generate_normals()
	tiles.generate_tangents()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = picture("Color")
	mat.albedo_color = Color(.80,.82,.84)
	mat.normal_enabled = true
	mat.normal_scale = 1.4
	mat.normal_texture = picture("NormalGL")
	mat.roughness = .62
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var node := MeshInstance3D.new()
	node.name = "HouseTiles"
	node.mesh = tiles.commit()
	node.material_override = mat
	add_child(node)

func picture(channel: String) -> Texture2D:
	var image := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/gen/p_kawara_ibushi_%s.png"%channel))
	image.generate_mipmaps(channel!="Color")
	return ImageTexture.create_from_image(image)

# 처마 안쪽 다각형 한 면. along은 처마 방향, up은 용마루 쪽(수평)이다.
func slope(points: Array,along: Vector3,up: Vector3,pitch: float) -> void:
	for i in range(1,points.size()-1):
		var tri := [points[0],points[i],points[i+1]]
		if (tri[1]-tri[0]).cross(tri[2]-tri[0]).y>0:
			tri = [tri[0],tri[2],tri[1]]
		for p: Vector3 in tri:
			tiles.set_uv(Vector2(p.dot(along)/1.96,-p.dot(up)*sqrt(1.+pitch*pitch)/1.88))
			tiles.add_vertex(wall*p)

# 네모 처마 위의 모임지붕. x_limit·z_limit에서 자르면 벽에 기댄 지붕이 된다.
func hip(x0: float,x1: float,z0: float,z1: float,y: float,pitch:=PITCH,x_limit:=INF,z_limit:=INF) -> void:
	var half := minf(x1-x0,z1-z0)*.5
	var rise := half*pitch
	var a := Vector3(x0,y,z0)
	var d := Vector3(x1,y,z1)
	var c := Vector3(x0,y,z1)
	var e := Vector3(x1,y,z0)
	var r0 := Vector3(x0+half,y+rise,z0+half)
	var r1 := Vector3(x1-half,y+rise,z1-half)
	var faces := [[[a,c,r1 if x1-x0<z1-z0 else r0,r0],Vector3(0,0,1),Vector3(1,0,0)],
		[[e,d,r1,r0 if x1-x0<z1-z0 else r1],Vector3(0,0,1),Vector3(-1,0,0)],
		[[c,d,r1,r1 if x1-x0<z1-z0 else r0],Vector3(1,0,0),Vector3(0,0,-1)],
		[[a,e,r0 if x1-x0<z1-z0 else r1,r0],Vector3(1,0,0),Vector3(0,0,1)]]
	for face_data: Array in faces:
		var points := trim(trim(face_data[0],0,x_limit),2,z_limit)
		if points.size()>2:
			slope(points,face_data[1],face_data[2],pitch)
	# 용마루와 추녀마루
	for run: Array in [[a,r0],[e,r0 if x1-x0<z1-z0 else r1],[c,r1 if x1-x0<z1-z0 else r0],[d,r1],[r0,r1]]:
		var line := trim([run[0],run[1]],0,x_limit)
		line = trim(line,2,z_limit)
		if line.size()<2 or line[0].distance_to(line[1])<.05:
			continue
		var lift := Vector3.UP*.06
		span(wall*(line[0]+lift),wall*(line[1]+lift),.24,.13,"4b4f53")
		span(wall*(line[0]+lift*2.4),wall*(line[1]+lift*2.4),.15,.09,"5a5e62")
		if run[1]!=r1 or run[0]!=r0:
			piece(wall*(line[0]+Vector3.UP*.13),Vector3(.20,.18,.20),"44484c",wall.basis)
	# 처마 끝 둥근 기와
	for edge: Array in [[a,c],[e,d],[c,d],[a,e]]:
		var line := trim(trim(edge,0,x_limit),2,z_limit)
		if line.size()<2:
			continue
		var n := maxi(1,roundi(line[0].distance_to(line[1])/.28))
		for i in n:
			var p: Vector3 = line[0].lerp(line[1],(i+.5)/n)
			b(p.x,p.y+.02,p.z,.11,.09,.11,"565a5e")

func trim(points: Array,axis: int,limit: float) -> Array:
	if limit==INF:
		return points
	var out := []
	var keep := func(p: Vector3) -> bool: return p[axis]<=limit+.0001 if axis==0 else p[axis]<=limit+.0001
	var n := points.size()
	for i in n if n>2 else n-1:
		var p: Vector3 = points[i]
		var q: Vector3 = points[(i+1)%n]
		if keep.call(p):
			out.append(p)
		if keep.call(p)!=keep.call(q):
			out.append(p.lerp(q,(limit-p[axis])/(q[axis]-p[axis])))
		if n==2 and keep.call(q):
			out.append(q)
	return out

# 현관 위의 작은 박공. x0에서 앞을 본다.
func gable(x0: float,x1: float,z: float,half: float,y: float) -> void:
	var top := y+half*.62
	for side: float in [-1.,1.]:
		slope([Vector3(x0,y,z+side*half),Vector3(x1,y,z+side*half),Vector3(x1,top,z),Vector3(x0,top,z)],Vector3(1,0,0),Vector3(0,0,-side),.62)
		span(wall*Vector3(x0-.02,y-.02,z+side*half),wall*Vector3(x0-.02,top-.01,z),.05,.12,WOODEN)
	for i in 6:
		var t := (i+.5)/6.
		b(x0+.12,lerpf(y-.04,top-.06,t),z,.05,(top-y)/6.+.02,2.*half*(1.-t)*.92,"3a2c23")
	span(wall*Vector3(x0-.1,top+.06,z),wall*Vector3(x1,top+.06,z),.2,.14,"4b4f53")
	piece(wall*Vector3(x0-.1,top+.16,z),Vector3(.14,.26,.24),"44484c",wall.basis)

# --- 벽마다 다른 창 --------------------------------------------------------

func road_side() -> void:
	aim("road",-5.7)
	# 2층 돌출창
	b(17.72,17.78,.15,1.62,1.66,.30,BRONZE)
	b(17.72,17.82,.305,1.44,1.42,.02,LACE)
	for x: float in [16.93,17.45,17.99,18.51]:
		b(x,17.80,.32,.06,1.66,.05,BRONZE)
	for y: float in [17.05,18.58]:
		b(17.72,y,.32,1.66,.07,.06,BRONZE)
	for x: float in [16.905,18.535]:
		b(x,17.82,.15,.02,1.40,.20,LACE)
	b(17.72,18.66,.18,1.74,.05,.42,BRONZE)
	b(17.72,16.92,.13,1.50,.10,.22,BRONZE)
	# 1층 창과 차양
	window(16.6,18.5,14.55,15.98,2,BRONZE,LACE)
	b(17.55,16.34,.26,2.35,.055,.56,VERDIGRIS)
	b(17.55,16.29,.24,2.27,.05,.50,WHITE)
	# 차고 위로 난 가로 살창
	b(21.35,15.62,.012,1.6,.42,.03,"1f1d1b")
	for i in 5:
		b(21.35,15.46+i*.08,.04,1.6,.022,.03,WHITE_PIPE)
	# 벽 이음매, 홈통, 배관
	for x: float in [16.35,18.95,20.75]:
		b(x,16.6,.003,.012,4.6,.006,"b3b1a8")
	b(14.70,16.4,.07,.075,5.0,.075,WHITE_PIPE)
	b(14.70,18.86,.22,.10,.14,.42,WHITE_PIPE)
	b(15.35,14.65,.05,.05,1.1,.05,"8d8f8b")
	b(15.35,15.22,.09,.10,.12,.14,"8d8f8b")
	b(22.52,15.2,.07,.075,7.4,.075,WHITE_PIPE)
	b(18.6,EAVE+.02,.64,9.2,.10,.10,"9aa39d")
	close("HouseRoad_")
	aim("road",-5.5)
	window(12.92,13.30,14.70,15.82,1,BRONZE)
	window(13.68,14.42,14.70,15.82,2,BRONZE)
	b(13.49,14.9,.06,.06,2.5,.06,WHITE_PIPE)
	close("HouseWing_")

func south_side() -> void:
	# 현관 옆방의 검은 살문
	aim("south",12.6)
	b(-7.0,14.72,.012,1.40,2.12,.03,"1d1e20")
	for i in 5:
		b(-7.7+i*.35,14.72,.04,.06,2.16,.05,BLACK)
	for y: float in [13.72,15.0,15.78]:
		b(-7.0,y,.045,1.46,.06,.05,BLACK)
	for i in 4:
		b(-7.52+i*.35,15.38,.03,.18,.55,.02,"8e979b")
	b(-6.02,15.72,.08,.30,.11,.14,"e4e4dc")
	close("HouseSideDoor_")
	aim("south",13.0)
	for x: float in [-7.4,-9.0]:
		b(x,17.02,.01,.20,.36,.03,BRONZE)
	# 2층 남쪽: 검은 띠, 나무 창 여덟 짝, 낮은 난간
	b(-15.25,18.62,.03,9.5,.62,.06,"2a2826")
	window(-18.8,-11.0,16.75,18.28,8,WOODEN,LACE)
	b(-14.9,16.62,.06,8.0,.14,.10,WOODEN)
	for h: float in [16.82,17.36]:
		b(-14.9,h,.26,7.9,.035,.035,"a89d8a")
	for i in 53:
		b(-18.82+i*.151,17.09,.26,.014,.54,.014,"a89d8a")
	for i in 7:
		b(-18.85+i*1.317,17.02,.15,.035,.75,.26,"8d7a63")
	# 1층: 검은 널과 넓은 창
	b(-16.2,15.0,.03,7.4,2.9,.06,"3#4a3a2f")
	window(-19.2,-16.4,14.0,15.75,4,BRONZE,GLASS,.05)
	window(-15.6,-13.2,14.0,15.75,3,BRONZE,LACE,.05)
	b(-16.2,16.5,.32,7.6,.06,.62,"4a4d4e")
	b(-19.93,15.8,.07,.075,6.2,.075,WHITE_PIPE)
	b(-15.3,EAVE+.02,.64,10.6,.10,.10,"9aa39d")
	close("HouseSouth_")
	# 현관: 나무 기둥, 크림색 미닫이
	aim("south",12.1)
	b(-10.3,15.05,-.02,3.0,2.8,.06,"2#cfc6b2")
	window(-11.4,-9.2,13.72,15.75,4,"b9ad96",LACE,.02)
	for i in 14:
		b(-10.3,13.80+i*.075,.05,2.1,.02,.02,"b9ad96")
	b(-10.3,16.1,.04,2.4,.34,.05,"c8bfa9")
	for x: float in [-12.15,-8.45]:
		b(x,15.0,.55,.16,2.85,.16,WOODEN)
		b(x,15.0,-.45,.10,2.85,1.0,"2#cfc6b2")
	b(-10.3,13.60,.55,3.9,.14,1.3,"2#85827a")
	close("HouseEntry_")

func north_side() -> void:
	aim("north",22.6)
	window(6.3,7.9,16.95,17.55,2,BRONZE)
	b(6.05,14.7,.07,.075,8.2,.075,WHITE_PIPE)
	b(6.05,17.4,.10,.22,.24,.18,"8d8f8b")
	window(15.6,17.6,16.7,18.0,3,BRONZE,LACE)
	window(16.0,17.2,14.4,15.6,2,BRONZE)
	close("HouseNorth_")
	aim("north",23.1)
	window(8.5,8.95,14.75,15.75,1,BRONZE)
	b(8.72,15.9,.12,.62,.05,.26,VERDIGRIS)
	close("HouseBath_")
	aim("north",23.65)
	window(9.75,10.75,14.4,15.6,2,BRONZE)
	for i in 9:
		b(9.72+i*.13,15.0,.11,.02,1.3,.02,"4c4a46")
	for y: float in [14.45,15.55]:
		b(10.24,y,.11,1.1,.03,.03,"4c4a46")
	b(12.0,15.6,.003,.012,5.2,.006,"b3b1a8")
	close("HouseAnnex_")

func west_side() -> void:
	aim("west",-20.)
	window(-21.4,-19.6,16.75,18.05,3,BRONZE,LACE)
	window(-17.2,-15.4,16.75,18.05,3,BRONZE)
	b(-22.45,15.4,.07,.075,7.0,.075,WHITE_PIPE)
	close("HouseWest_")
	aim("south",13.6)
	window(-24.0,-21.4,13.9,15.1,4,BRONZE)
	close("HouseKitchen_")
	wall = base
