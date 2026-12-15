extends RefCounted
## 기와 골목 네 집. 각 벽의 아래 모서리를 기준으로, 창은 구운 유리면에서 잰다.
const DARK := "493d36"
const TIN := "758e89"
const OAK := "78563e"
const SILL := "938e80"
var hill: Structure12
var frame: Transform3D
var reeds := SurfaceTool.new()

func wall(origin: Vector3,axis: Vector3) -> void:
	var along := axis.normalized()
	frame = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),origin)

func bar(x: float,y: float,z: float,w: float,h: float,d: float,tint: String,tilt:=0.) -> void:
	hill.piece(frame*Vector3(x,y,z),Vector3(w,h,d),tint,frame.basis*Basis(Vector3.RIGHT,tilt))

func shade(x: float,y: float,w: float,depth: float) -> void:
	bar(x,y,depth*.47,w,.042,depth,TIN,.17)
	bar(x,y-depth*.085-.024,depth*.95,w+.019,.066,.043,DARK)
	for side: float in [-1.,1.]:
		var end := x+side*(w*.5-.164)
		hill.span(frame*Vector3(end,y-.292,.025),frame*Vector3(end,y-depth*.062-.033,depth*.77),.036,.043,OAK)

func sash(x: float,y: float,guard: bool) -> void:
	bar(x,y-.638,.077,1.827,.056,.176,DARK)
	bar(x,y-.653,.166,1.83,.032,.018,TIN)
	if not guard:
		return
	for side: float in [-1.,1.]:
		bar(x+side*.867,y-.412,.22,.038,.49,.038,DARK)
		for h: float in [-.228,-.61]:
			bar(x+side*.867,y+h,.107,.039,.035,.229,DARK)
	for h: float in [-.226,-.607]:
		bar(x,y+h,.229,1.786,.039,.039,DARK)
	for i in 13:
		bar(x+.126*(i-6),y-.42,.228,.017,.383,.018,TIN)

func screen(x: float,y: float,drop: float) -> void:
	# 대나무 발은 위 고리에 걸고 창마다 걷어 올린 길이를 다르게 둔다.
	for dx: float in [-.65,.65]:
		bar(x+dx,y+.059,.127,.024,.029,.277,DARK)
		bar(x+dx,y+.026,.237,.014,.086,.014,DARK)
	for h: float in [y,y-drop]:
		bar(x,h,.242,1.81,.041,.049,OAK)
	for j in 5:
		bar(x+.39*(j-2),y-drop*.5,.254,.009,drop,.008,DARK)
	for uv: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
		reeds.set_normal(frame.basis.z)
		reeds.set_color(Color(.32,1.76/6.,drop/4.))
		reeds.set_uv(uv+Vector2(2,0))
		reeds.add_vertex(frame*Vector3(x+(uv.x-.5)*1.76,y+(uv.y-1.)*drop,.242))

func build(host: Structure12,beds: Array) -> void:
	hill = host
	reeds.begin(Mesh.PRIMITIVE_TRIANGLES)
	# B2352. 아래층은 비탈에 묻혀 있어 위 두 층만 걸친다.
	wall(Vector3(109.09,29.7,-91.6),Vector3(6.98,0,6.43))
	for x: float in [4.745,7.909]:
		sash(x,4.85,false)
		sash(x,7.75,true)
		shade(x,5.65,1.99,.47)
	screen(4.745,5.519,.789)
	for i in 7:
		bar(1.582,4.335+i*.172,.092,1.756,.15,.052,"847569",.28)
	for h: float in [4.218,5.487]:
		bar(1.582,h,.069,1.868,.045,.153,DARK)
	for dx: float in [-.887,.887]:
		bar(1.582+dx,4.85,.076,.043,1.264,.164,DARK)
	# B2347. 흙이 아랫집 창을 가리는 두 집 사이를 석축과 작은 화단으로 막는다.
	wall(Vector3(102.48,35.55,-99.88),Vector3(5.86,0,6.44))
	bar(8.015,-.909,-.238,1.457,2.32,.636,"ridge_stone")
	bar(10.33,-.69,-.774,.354,1.19,2.19,"ridge_stone")
	bar(9.573,-1.466,.171,1.772,3.21,.921,"ridge_stone")
	bar(9.573,.143,.179,1.799,.085,.978,SILL)
	bar(9.573,.193,.184,1.62,.026,.788,"534435")
	for site: Vector3 in [Vector3(8.99,.52,.253),Vector3(9.49,.82,.121),Vector3(10.04,.6,.273)]:
		var foot := frame*Vector3(site.x,.136,site.z)
		beds.append(["ajisai" if site.x<9.2 else "shrub",foot.x,foot.y,foot.z,site.y,site.x])
	sash(6.53,1.95,true)
	shade(6.53,2.747,2.162,.58)
	sash(6.53,4.95,false)
	sash(2.177,4.95,true)
	shade(2.177,5.765,2.216,.47)
	screen(2.177,5.644,.58)
	# B2283. 산 쪽의 긴 창 아래는 바깥으로 조금 튀어나온 나무 덧문집.
	wall(Vector3(105.30,35.7,-88.37),Vector3(-5.15,0,-10.14))
	sash(5.686,1.95,false)
	shade(5.686,2.793,2.984,.548)
	sash(5.686,4.85,true)
	sash(9.477,4.85,false)
	for y: float in [1.95,4.85]:
		var x := 4.349 if y<3. else 8.141
		bar(x,y,.077,.922,1.337,.169,DARK)
		for i in 9:
			bar(x,y-.56+i*.14,.168,.829,.133,.023,OAK)
		bar(x+.327,y,.186,.03,1.22,.029,DARK)
	# B2282. 윗참을 돌아서며 보이는 두 창과 포장 틈을 받치는 기초.
	wall(Vector3(97.90,39.95,-101.07),Vector3(6.59,0,-6.81))
	for x: float in [1.579,4.738]:
		shade(x,2.916,2.137,.52)
		sash(x,2.10,x<2.)
	screen(4.738,2.772,1.267)
	bar(4.738,-.221,-.027,9.476,.564,.15,"ridge_stone")
	bar(4.738,.073,.026,9.476,.049,.102,SILL)
	var cloth := MeshInstance3D.new()
	cloth.mesh = reeds.commit()
	var woven := ShaderMaterial.new()
	woven.shader = preload("res://Window12.gdshader")
	cloth.material_override = woven
	cloth.visibility_range_end = 49.
	hill.add_child(cloth)
