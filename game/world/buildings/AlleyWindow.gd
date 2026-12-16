extends RefCounted
## 첫 골목 다섯 집. 창 한 칸의 부재를 한 메시로 묶고 창별 외곽은 계단 검사에 남긴다.
var trim := StandardMaterial3D.new()
var glass := ShaderMaterial.new()
var cube := BoxMesh.new().surface_get_arrays(0)
var wood := SurfaceTool.new()
var panes := SurfaceTool.new()

func _init() -> void:
	trim.vertex_color_use_as_albedo = true
	trim.roughness = .72
	glass.shader = preload("res://shaders/Window.gdshader")

func bar(x: float,y: float,z: float,w: float,h: float,d: float,tint: String) -> void:
	var scale := Vector3(w,h,d)
	var color := Color(tint).srgb_to_linear()
	var points: PackedVector3Array = cube[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = cube[Mesh.ARRAY_NORMAL]
	for i: int in cube[Mesh.ARRAY_INDEX]:
		wood.set_color(color)
		wood.set_normal(normals[i])
		wood.add_vertex(Vector3(x,y,z)+points[i]*scale)

func panel(x: float,y: float,z: float,w: float,h: float,seed: float,kind: int) -> void:
	# 일반 창과 같은 유리 셰이더. U 시작값 2는 갈대발, 4는 젖빛 유리.
	for uv: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
		panes.set_normal(Vector3.BACK)
		panes.set_color(Color(seed,w/6.,h/4.))
		panes.set_uv(uv+Vector2(kind,0))
		panes.add_vertex(Vector3(x+(uv.x-.5)*w,y+(uv.y-.5)*h,z))

func build(id: String,side: int,level: int,slot: int,center: Vector3,out: Vector3) -> MeshInstance3D:
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var old := id in ["B2360","B2388","B2386","B2271","B2297.2"]
	var code := (int(id.right(2))*31+side*19+level*23+slot*43)%97
	var seed := (code+.5)/97.
	var small := level==0 and (id in ["B2271","B2277.3"] or (id=="B2386" and side==1) or (id=="B2392" and side==1 and slot==1) or code%7==0)
	if id=="B2254":
		small = true
	if id=="B2295":
		small = level==0
	if id=="B2297.2":
		small = slot<2
	if id=="B2256":
		small = slot==3
	var w := 1.03 if small else (1.72 if old else 1.59)
	var h := .49 if small else (1.07 if level==0 else 1.21)
	var half := w*.5
	var top := h*.5
	var frame := "503a2c" if old else "474a48"
	var sash := "755740" if old else "878681"
	var pale := "aa9171" if old else "b5b3a9"
	var frost := small or (id=="B2392" and level==0 and side==0 and slot==0)
	bar(0,0,.083,w+.104,h+.104,.082,frame)
	panel(0,0,.127,w,h,seed,4 if frost else 0)
	# 두 짝 미닫이창이 가운데에서 겹친다. 창턱은 계단 옆에서도 기존 돌출 폭을 넘지 않는다.
	for sign_x: float in [-1.,1.]:
		var depth := .145+sign_x*.009
		bar(sign_x*(half-.016),0,depth,.036,h,.031,sash)
		bar(sign_x*.014,0,depth,.027,h,.026,sash)
		for edge: float in [-1.,1.]:
			bar(sign_x*half*.5,edge*(top-.017),depth,half,.035,.029,sash)
		if old and not small:
			bar(sign_x*half*.5,-top*.36,depth,half,.024,.024,sash)
	bar(0,-top-.058,.135,w+.17,.048,.18,frame)
	bar(0,-top-.078,.219,w+.18,.025,.018,pale)
	if level==0:
		bar(.042,.015,.176,.016,.091,.021,pale)
	var screen := (id=="B2360" and slot==1) or id=="B2290" or (id=="B2297.2" and slot==2) or (id=="B2256" and slot==0) or id=="B2388" and ((side==0 and slot==0 and level==0) or (side==3 and slot==0 and level==1))
	if screen:
		var drop := .66 if level==0 else h+.08
		var high := top+.115
		panel(0,high-drop*.5,.206,w+.1,drop,seed,2)
		for y: float in [high,high-drop]:
			bar(0,y,.206,w+.17,.034,.039,"86613c")
		for x: float in [-.62,.62]:
			bar(x,high+.054,.206,.014,.11,.014,frame)
			bar(x,high+.108,.124,.031,.026,.19,frame)
		for i in range(5):
			bar((i-2)*.35,high-drop*.5,.211,.008,drop,.009,"66482c")
		bar(0,high-drop+.033,.212,w+.13,.039,.046,"977245")
	elif level==0 and (small or (id=="B2388" and side==3 and slot==1)):
		for y: float in [-top*.79,top*.79]:
			bar(0,y,.186,w+.09,.03,.045,frame)
		var n := ceili(w/(.092 if old else .14))
		for i in range(n+1):
			bar(-half+w*i/n,0,.208,.023,h+.035,.027,sash)
	elif level==1 and code%3==1 and id!="B2360":
		# 2층 창밖의 낮은 난간
		for x: float in [-half,half]:
			bar(x,-top+.15,.215,.038,.042,.19,frame)
		for y: float in [-top,-top+.36]:
			bar(0,y,.3,w+.12,.032,.037,sash)
		for i in range(13):
			bar((i-6)*w/12.,-top+.18,.3,.018,.35,.02,frame)
	if id=="B2392" and side==1 and slot==0 and level==0:
		# 게시판을 지나 보이는 계량기와 배관. 창턱 안쪽에 고정한다.
		var metal := "787b75"
		bar(.96,-.23,.095,.051,3.08,.05,metal)
		for y: float in [-1.61,-.45,.62,1.2]:
			bar(.96,y,.085,.096,.038,.108,frame)
		bar(.96,-.89,.106,.22,.286,.139,"a2a49c")
		bar(.96,-.836,.181,.147,.068,.022,"424848")
		bar(.96,-.834,.193,.095,.026,.006,"c5c6bc")
		bar(.96,-.963,.182,.052,.045,.018,metal)
		bar(.96,-1.26,.141,.065,.071,.067,"995748")
	var node := finish()
	node.transform = Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),center+Vector3.UP*(.26 if small else 0.))
	return node

func finish() -> MeshInstance3D:
	var mesh := wood.commit()
	mesh.surface_set_material(0,trim)
	panes.commit(mesh)
	mesh.surface_set_material(1,glass)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	return node
