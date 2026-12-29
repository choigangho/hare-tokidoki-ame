extends RefCounted
## 집의 옆벽, 뒷벽, 지붕. 앞면과 방은 가게 파일이 짓고, 골목이나 이웃집 지붕 너머로 보이는 나머지를 여기서 두른다.
## 자리는 모두 그 가게의 안쪽 좌표다(+z 가 거리, 북쪽 줄은 -x 가 서쪽이고 남쪽 줄은 +x 가 서쪽). 가게가 선 자리에 맞춰 선다.
## 벽은 바깥에서만 보인다(뒷면을 그리지 않는다). 그래서 방 안의 모습과 빛은 달라지지 않는다.
##
## 덩어리 하나: x [왼쪽, 오른쪽], p [[z, 높이], …] 앞에서 뒤로 가는 지붕의 선, 또는 g [처마, 용마루] 와 z [앞, 뒤](용마루가 안쪽으로 뻗은 맞배),
##   w 벽 그림, base [밑벽 그림, 높이], roof 지붕 그림, s 두를 쪽(L 왼쪽, R 오른쪽, B 뒤), y0 벽이 시작하는 높이, out 처마가 나온 길이,
##   lip 앞면이 지붕보다 높이 솟은 집에서 그 간판벽의 높이
## 벽에 단 것: [그림, 쪽, 자리(옆벽은 z, 뒷벽은 x), 아래 높이, 두께]. 물받이는 ["gutter", 쪽, 자리, 위 높이]
const ROOFS := ["hu_tile","hu_seam","hu_seamr","hu_tin","hu_tinr","hu_tinb"]
const VIEWS := ["dg_dusk"]
static var solid_ := {}

const HOMES := {
	"Ramen":{"v":[
		{"x":[-3.24,1.76],"p":[[-.12,6.98],[-3.7,8.05],[-7.6,6.9]],"w":"hu_char","y0":6.9,"roof":"hu_tile","s":"LR"},
		{"x":[-3.24,1.76],"p":[[-7.55,6.9],[-7.6,6.9]],"w":"hu_char","base":["hu_conc",.5],"s":"B"},
		{"x":[-3.24,1.76],"p":[[-7.0,6.9],[-7.6,6.9]],"w":"hu_char","s":"L"}],
		"d":[["hu_win","B",-1.9,4.4,.06],["hu_bath","B",.6,1.7,.05],["hu_fan","B",-1.6,.3,.32],["hu_vent","B",-.2,2.6,.06],["hu_slit","B",.7,4.5,.05],["gutter","B",1.5,6.8]]},
	"Uta":{"v":[      # 골목 건너 콘크리트 집
		{"x":[3.26,9.74],"p":[[-.62,7.0],[-8.58,6.9]],"w":"hu_conc","roof":"hu_seam","s":"B"},
		{"x":[3.26,9.74],"p":[[-5.78,6.94],[-8.58,6.9]],"w":"hu_conc","s":"L"}],
		"d":[["hu_winw","B",8.0,4.0,.06],["hu_win","B",5.2,4.0,.06],["hu_bath","B",7.6,1.7,.05],["hu_fan","B",4.6,.3,.32],["gutter","B",3.6,6.8]]},
	"Umbrella":{"v":[
		{"x":[-3.98,3.98],"p":[[0.,3.02],[-6.62,3.02]],"w":"hu_char","s":"RB"},
		{"x":[-.29,3.98],"p":[[0.,5.80],[-3.3,7.3],[-6.62,5.80]],"w":"hu_char","y0":2.9,"s":"RB"}],
		"d":[["hu_win","B",1.9,3.9,.06],["hu_slit","B",-2.4,1.1,.05],["hu_meter","B",.2,1.4,.12],["hu_vent","R",-5.4,5.0,.05],["gutter","B",3.7,5.7]]},
	"Taiyaki":{"v":[{"x":[-2.24,2.24],"p":[[-2.1,5.36],[-6.42,5.2]],"w":"hu_tinr","s":"LB"}],
		"d":[["hu_bath","B",1.1,1.7,.05],["hu_win","B",-.9,3.5,.06],["hu_fan","B",-1.3,.3,.30],["gutter","B",2.0,5.1]]},
	"Arcade":{"v":[{"x":[-2.99,2.99],"p":[[-.2,6.05],[-6.62,5.90]],"w":"hu_grey","base":["hu_conc",.9],"roof":"hu_seam","s":"LRB","lip":6.40}],
		"d":[["hu_winw","L",-4.9,3.9,.06],["hu_wind","L",-2.5,3.8,.06],["hu_fan","L",-1.5,2.3,.32],["hu_fan","L",-2.7,2.3,.32],["hu_vent","L",-4.2,2.2,.06],["hu_vent","L",-4.8,2.2,.06],["hu_meter","L",-.9,1.3,.12],["gutter","L",-6.2,5.9],["hu_fan","B",-1.6,.2,.32],["hu_fan","B",-.4,.2,.32],["hu_wing","B",1.5,3.8,.05]]},
	"Toy":{"v":[{"x":[-2.74,2.74],"g":[5.86,6.70],"z":[-.5,-6.55],"w":"hu_clap","base":["hu_conc",.42],"roof":"hu_tile","s":"LRB"}],
		"d":[["hu_win","B",1.0,3.9,.06],["hu_slit","B",-1.2,3.9,.05],["hu_wind","B",-1.0,1.1,.05],["hu_vent","L",-5.2,5.0,.05],["hu_vent","R",-5.2,5.0,.05]]},
	"Pharmacy":{"v":[{"x":[-2.49,2.49],"p":[[0.,5.52],[-1.,6.00],[-3.4,7.05],[-6.62,5.45]],"w":"kp_plaster","base":["kp_namako",1.18],"roof":"hu_tile","rs":1,"s":"LRB"}],
		"d":[["hu_slit","B",.0,3.4,.10],["hu_vent","B",-1.6,4.4,.05],["gutter","B",2.2,5.3]]},
	"Barber":{"v":[{"x":[-2.49,2.49],"p":[[-.2,5.95],[-6.55,5.60]],"w":"hu_tinb","base":["hu_conc",.6],"roof":"hu_seam","s":"LRB","lip":6.30}],
		"d":[["hu_winw","B",.6,3.7,.06],["hu_bath","B",-1.4,1.6,.05],["hu_fan","B",1.2,.3,.30],["hu_vent","R",-4.8,4.7,.05],["gutter","B",-2.2,5.5]]},
	"Book":{"v":[{"x":[-2.49,2.49],"g":[6.14,6.92],"z":[-.2,-11.5],"w":"hu_char","roof":"hu_tile","s":"LRB"}],
		"d":[["hu_win","B",1.2,3.7,.06],["hu_win","B",-.2,3.7,.06],["hu_slit","B",-1.7,1.2,.05],["hu_slit","R",-9.6,3.9,.05],["hu_slit","L",-9.6,3.9,.05],["gutter","R",-11.2,6.1]]},
	"Record":{"v":[{"x":[-2.99,2.99],"p":[[-.12,4.50],[-8.1,4.35]],"w":"rc_flank","roof":"rc_concrete","s":"LRB","lip":4.66}],
		"d":[["hu_bath","B",1.6,2.8,.05],["hu_fan","B",-1.4,.3,.32],["hu_vent","B",.2,3.4,.05],["gutter","B",2.7,4.3]]},
	"Tea":{"v":[
		{"x":[-2.24,2.24],"p":[[0.,4.50],[-2.95,5.66],[-6.45,4.28]],"w":"hu_cream","base":["hu_char",2.1],"s":"LR"},
		{"x":[-2.24,2.24],"p":[[-6.45,2.35],[-9.05,2.35]],"w":"hu_char","s":"LRB"}],
		"d":[["hu_win","R",-2.6,2.9,.06],["hu_slit","R",-4.6,2.8,.05],["hu_meter","R",-.8,1.25,.12],["hu_vent","R",-5.6,3.3,.05],["gutter","R",-6.2,4.2]]},
	"Goldfish":{"v":[{"x":[-2.74,2.74],"p":[[0.,3.44],[-1.4,3.96],[-3.5,4.55],[-6.6,3.50]],"w":"hu_clapg","base":["hu_conc",.35],"roof":"kg_roof","rs":1,"s":"LRB"}],
		"d":[["hu_wind","B",.9,1.1,.05],["hu_vent","L",-4.6,2.6,.05],["hu_meter","L",-1.0,1.3,.12],["hu_slit","L",-2.9,1.1,.05],["gutter","B",2.4,3.4]]},
	"Studio":{"v":[{"x":[-2.99,2.99],"p":[[0.,3.95],[-2.7,6.56],[-6.6,6.74]],"w":"ys_clap","base":["hu_conc",.42],"s":"LRB"}],
		"d":[["hu_slit","R",-4.4,3.9,.05],["hu_win","R",-3.6,1.2,.06],["hu_meter","R",-1.0,1.3,.12],["hu_vent","R",-5.8,2.6,.05],["gutter","R",-6.35,6.6],["hu_bath","B",1.2,1.7,.05],["hu_wing","B",-1.0,4.0,.05]]},
	"Butcher":{"v":[{"x":[-2.49,2.49],"p":[[0.,5.52],[-3.2,6.84],[-6.5,5.45]],"w":"hu_clap","base":["fs_tile",2.95],"roof":"fs_roof","rs":1,"s":"LRB"}],
		"d":[["hu_win","L",-3.2,3.7,.06],["hu_bath","L",-5.2,1.7,.05],["hu_fan","L",-1.9,.3,.32],["hu_vent","L",-4.1,2.2,.06],["hu_meter","L",-.8,1.3,.12],["gutter","L",-6.2,5.4],["hu_win","R",-3.0,3.7,.06],["hu_vent","R",-1.6,2.2,.06],["hu_fan","R",-4.4,2.0,.32],["hu_slit","B",0.,3.7,.05]]},
	"Tailor":{"v":[{"x":[-1.49,1.49],"p":[[-7.9,3.6],[-8.05,3.6]],"w":"hu_grey","s":"B"}],
		"d":[["hu_bath","L",-3.2,1.8,.05],["hu_meter","L",-1.2,1.3,.12],["hu_fan","L",-5.6,.3,.32],["hu_vent","L",-4.4,2.6,.05],["gutter","L",-7.7,3.6],["hu_wind","B",0.,1.1,.05]]},
	"Flower":{"v":[],"d":[["hu_meter","R",-2.4,1.3,.12],["gutter","R",-6.1,3.1]]},
	"Bag":{"v":[{"x":[-3.49,3.49],"p":[[-.2,6.70],[-8.2,6.30]],"w":"hu_tin","base":["hu_conc",.5],"roof":"hu_seamr","s":"LRB","lip":7.0}],
		"d":[["hu_wind","R",-2.6,4.2,.06],["hu_win","R",-5.0,4.2,.06],["hu_vent","R",-6.8,3.6,.05],["gutter","R",-7.8,6.2],["hu_winw","B",1.2,4.1,.06],["hu_bath","B",-1.8,1.7,.05],["hu_fan","B",-2.4,.3,.32]]},
	"Sake":{"v":[{"x":[-2.49,2.49],"p":[[-.2,5.75],[-3.3,6.75],[-6.5,5.6]],"w":"hu_char","roof":"hu_tile","s":"LRB","lip":7.0}],
		"d":[["hu_win","B",.9,3.9,.06],["hu_slit","B",-1.2,1.2,.05],["hu_vent","L",-4.8,4.8,.05],["gutter","B",2.2,5.5]]},
	"Clock":{"v":[{"x":[-1.99,1.99],"p":[[-.2,6.65],[-6.1,6.35]],"w":"hu_brick","roof":"hu_seam","s":"LRB","lip":7.0}],
		"d":[["hu_wing","L",-3.0,4.9,.05],["hu_slit","B",.6,4.0,.05],["hu_slit","B",-.8,4.0,.05],["hu_vent","L",-5.2,5.4,.05],["gutter","B",1.7,6.2]]},
	"Oden":{"v":[{"x":[-2.25,2.25],"p":[[-7.9,4.6],[-8.02,4.6]],"w":"od_flank","s":"B"}],"gable":[-8.02,2.25,4.6,6.56,"od_white"],
		"d":[["hu_slit","B",0.,3.2,.08]]},
	"Dagashi":{"v":[
		{"x":[-2.99,2.99],"p":[[0.,2.92],[-2.82,4.30],[-4.05,3.72]],"w":"hu_char","base":["hu_conc",.35],"roof":"hu_tile","rs":1,"out":.3,"s":"LR"},
		{"x":[-.98,2.99],"p":[[-4.05,3.66],[-6.80,2.75]],"w":"hu_char","base":["hu_conc",.35],"roof":"hu_tinr","s":"LRB"}],
		"d":[["hu_vent","R",-3.2,2.6,.05],["hu_meter","R",-.8,1.3,.12],["hu_slit","R",-1.9,2.7,.05]]},
	"Skewer":{"v":[{"x":[-2.74,2.74],"p":[[-.2,6.10],[-3.2,6.95],[-6.55,5.75]],"w":"yt_cedar","roof":"hu_tinr","s":"LRB","lip":7.0}],
		"d":[["hu_winw","B",.9,3.7,.06],["hu_vent","L",-4.8,5.0,.05],["hu_fan","B",-1.4,.3,.32],["hu_vent","B",-1.4,2.2,.06],["gutter","B",2.5,5.7]]},
	"Shoe":{"v":[{"x":[-2.49,2.49],"p":[[-.2,6.45],[-7.2,6.05]],"w":"hu_cream","base":["hu_brick",.7],"roof":"hu_seam","s":"LRB","lip":6.95}],
		"d":[["hu_win","L",-2.2,3.9,.06],["hu_wing","L",-4.6,3.9,.05],["hu_bath","L",-5.6,1.7,.05],["hu_fan","L",-3.2,.3,.32],["hu_meter","L",-.8,1.3,.12],["hu_vent","L",-6.4,5.0,.05],["gutter","L",-6.85,6.0],["hu_winw","B",.4,4.0,.06]]},
	"Curio":{"v":[{"x":[-3.49,3.49],"p":[[0.,6.18],[-4.,6.48],[-8.12,5.35]],"w":"hu_clap","base":["hu_conc",.4],"roof":"wd_roof","rs":1,"s":"LRB"}],
		"d":[["hu_win","L",-3.0,3.9,.06],["hu_slit","L",-5.2,3.9,.05],["hu_wind","L",-2.6,1.1,.05],["hu_meter","L",-.8,1.3,.12],["hu_vent","L",-6.8,4.4,.05],["gutter","L",-7.8,5.4],["hu_slit","R",-2.8,3.9,.05],["hu_bath","R",-5.4,1.7,.05],["hu_fan","R",-3.9,.3,.32],["hu_vent","R",-6.4,4.4,.05],["gutter","R",-7.8,5.4],["hu_wind","B",1.4,3.7,.06],["hu_slit","B",-1.6,1.2,.05]]},
	"Camera":{"v":[{"x":[-1.99,1.99],"p":[[-.2,5.35],[-1.6,5.35],[-1.62,4.35],[-7.2,4.0]],"w":"kr_brick","roof":"hu_tin","s":"LRB","lip":6.10}],
		"d":[["hu_wind","R",-3.4,2.3,.05],["hu_win","L",-2.6,1.2,.06],["hu_slit","L",-4.8,1.5,.05],["hu_vent","L",-6.2,2.9,.05],["gutter","L",-6.85,4.0],["hu_slit","R",-5.4,2.2,.05],["hu_meter","R",-.8,1.3,.12],["hu_vent","R",-6.4,3.0,.05],["gutter","R",-6.85,4.0],["hu_wing","B",.4,1.9,.05]]},
	"Press":{"v":[{"x":[-2.24,2.24],"p":[[-.2,6.05],[-6.7,5.75]],"w":"hu_grey","base":["pr_tile",1.0],"roof":"hu_seamr","s":"LRB","lip":6.50}],
		"d":[["hu_win","L",-2.4,3.9,.06],["hu_wind","L",-4.8,3.8,.05],["hu_bath","L",-5.0,1.7,.05],["hu_fan","L",-3.0,.3,.32],["hu_vent","L",-1.8,2.3,.06],["hu_meter","L",-.8,1.3,.12],["gutter","L",-6.35,5.7],["hu_winw","B",0.,3.9,.06]]}}

var town: Control
var home: Node3D

func build(shop: Node3D,title: String) -> void:
	if title not in HOMES:
		return
	town = shop.town
	home = Node3D.new()
	home.name = "hull_"+title
	home.transform = shop.transform
	shop.get_parent().add_child(home)      # 가게 속은 멀어지면 꺼지지만 껍데기는 늘 보여야 한다
	var spec: Dictionary = HOMES[title]
	var was: Array = [town.stage,town.bins]
	town.stage = home
	town.bins = {}
	for v: Dictionary in spec.v:
		body(v)
	if "gable" in spec:
		var g: Array = spec.gable
		corner(g[4],[Vector3(g[1],g[2],g[0]),Vector3(0,g[3],g[0]),Vector3(-g[1],g[2],g[0])],Vector3.LEFT,Vector3.UP)
	for d: Array in spec.d:
		hang(d,spec)
	town.pack()
	town.stage = was[0]
	town.bins = was[1]
	# 창 너머 풍경은 앞에서만 보인다. 집 뒤로 돌아가면 하늘 그림의 등이 보이지 않게 한다
	for node in shop.find_children("*","MeshInstance3D",true,false):
		if node.material_override!=null and node.material_override in VIEWS.map(func(t: String) -> ShaderMaterial: return town.skin(t)):
			node.material_override = shut(node.material_override)
	for node: MeshInstance3D in home.get_children():
		node.material_override = shut(node.material_override)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# 같은 재질이되 뒷면은 그리지 않는다
func shut(mat: ShaderMaterial) -> ShaderMaterial:
	if mat not in solid_:
		if "shader" not in solid_:
			var sh := Shader.new()
			sh.code = (load("res://pixel/dot.gdshader") as Shader).code.replace("cull_disabled","cull_back")
			solid_.shader = sh
		var other: ShaderMaterial = mat.duplicate()
		other.shader = solid_.shader
		town.extra.append(other)
		solid_[mat] = other
	return solid_[mat]

# 평면 위의 다각형. x 와 y 는 그림의 가로세로 방향이고 바깥에서 보아 시계 방향으로 준다
func corner(title: String,v: Array,x: Vector3,y: Vector3) -> void:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var s: Vector2 = town.extent(title)
	var n := x.cross(y).normalized()
	for i in range(1,v.size()-1):
		var t := [v[0],v[i],v[i+1]]
		if (t[1]-t[0]).cross(t[2]-t[0]).dot(n)>0.:
			t = [v[0],v[i+1],v[i]]
		for p: Vector3 in t:
			tool.set_normal(n)
			tool.set_tangent(Plane(x,1.))
			tool.set_uv(Vector2(p.dot(x)/s.x,1.-p.dot(y)/s.y))
			tool.add_vertex(p)

func body(v: Dictionary) -> void:
	var a: float = v.x[0]
	var b: float = v.x[1]
	var y0: float = v.get("y0",0.)
	var line: Array = v.p if "p" in v else [[v.z[0],v.g[0]],[v.z[1],v.g[0]]]
	var base: Array = v.get("base",["",0.])
	for way: float in [-1.,1.]:
		if ("L" if way<0. else "R") not in v.s:
			continue
		var x := a if way<0. else b
		var along := Vector3(0,0,-way)
		for i in line.size()-1:
			var p: Array = line[i]
			var q: Array = line[i+1]
			if absf(p[0]-q[0])<.05:
				continue
			var low := maxf(y0,base[1])
			corner(v.w,[Vector3(x,low,p[0]),Vector3(x,p[1],p[0]),Vector3(x,q[1],q[0]),Vector3(x,low,q[0])],along,Vector3.UP)
			if base[1]>y0:
				corner(base[0],[Vector3(x,y0,p[0]),Vector3(x,base[1],p[0]),Vector3(x,base[1],q[0]),Vector3(x,y0,q[0])],along,Vector3.UP)
		var back: float = line[-1][0]
		if base[1]>y0:      # 밑벽과 윗벽 사이의 물끊기 널
			slab("hu_post",Vector3(x,base[1]-.03,(line[0][0]+back)*.5),Vector3(.05,.06,line[0][0]-back))
		slab("hu_post",Vector3(x,y0,back+.05),Vector3(.07,line[-1][1]-y0,.12))
		if y0<.1:
			town.face("hu_damp",Vector3(x+way*.004,maxf(base[1],0.)+.74,line[0][0] if way>0. else back),along,Vector3.DOWN,Vector2(line[0][0]-back,.75))
	if "B" in v.s:
		var z: float = line[-1][0]
		var top: float = line[-1][1]
		if base[1]>y0:
			corner(base[0],[Vector3(b,y0,z),Vector3(b,base[1],z),Vector3(a,base[1],z),Vector3(a,y0,z)],Vector3.LEFT,Vector3.UP)
			slab("hu_post",Vector3((a+b)*.5,base[1]-.03,z),Vector3(b-a,.06,.05))
		var low := maxf(y0,base[1])
		var over := [Vector3(b,low,z),Vector3(b,top,z),Vector3(a,top,z),Vector3(a,low,z)]
		if "g" in v:
			over.insert(2,Vector3((a+b)*.5,v.g[1],z))
		corner(v.w,over,Vector3.LEFT,Vector3.UP)
		if y0<.1:
			town.face("hu_damp",Vector3(b,base[1]+.74,z-.004),Vector3.LEFT,Vector3.DOWN,Vector2(b-a,.75))
	if "roof" in v:
		var first: int = v.get("rs",0)
		if "g" in v:
			for way: float in [-1.,1.]:
				var mid := (a+b)*.5
				var e := Vector3(b+.14 if way>0. else a-.14,v.g[0]-.05,0)
				var r := Vector3(mid,v.g[1]+.06,0)
				plate(v.roof,Vector3(e.x,e.y,v.z[0]),Vector3(r.x,r.y,v.z[0]),Vector3(0,0,v.z[1]-.22-v.z[0]))
			slab("hu_tile",Vector3((a+b)*.5,v.g[1]+.02,(v.z[0]+v.z[1]-.22)*.5),Vector3(.24,.18,v.z[0]-v.z[1]+.26))
		else:
			for i in range(first,line.size()-1):
				var p: Array = line[i]
				var q: Array = line[i+1]
				if absf(p[0]-q[0])<.05:
					continue
				var o: float = v.get("out",.22) if i==line.size()-2 else 0.
				var fall: float = (p[1]-q[1])/(p[0]-q[0])*o
				plate(v.roof,Vector3(a-.06,q[1]-fall+.05,q[0]-o),Vector3(a-.06,p[1]+.05,p[0]),Vector3(b-a+.12,0,0))
				if i>first and p[1]>q[1]+.4:
					slab("hu_tile",Vector3((a+b)*.5,p[1]+.03,p[0]),Vector3(b-a+.14,.18,.24))
	if "lip" in v:
		lip(a,b,-.03,line[0][1],v.lip)

# 두께가 있는 지붕 한 판. low 에서 high 로 오르고 along 으로 뻗는다
func plate(title: String,low: Vector3,high: Vector3,along: Vector3) -> void:
	var up := (high-low).normalized()
	var x := along.normalized()
	var n := x.cross(up)
	if n.y<0.:
		low += along
		high += along
		along = -along
		x = -x
		n = -n
	var t := -n*.07
	corner(title,[low,high,high+along,low+along],x,up)
	corner("hu_post",[low+t,high+t,high+along+t,low+along+t],-x,up)
	corner("hu_post",[low,low+along,low+along+t,low+t],x,n)
	corner("hu_post",[low,high,high+t,low+t],-up,n)
	corner("hu_post",[low+along,high+along,high+along+t,low+along+t],up,n)

# 지붕보다 높이 솟은 간판벽의 뒤와 옆. 버팀목이 받친다
func lip(a: float,b: float,z: float,low: float,high: float) -> void:
	const T := .16
	corner("hu_tin",[Vector3(b,low-.2,z-T),Vector3(b,high-.01,z-T),Vector3(a,high-.01,z-T),Vector3(a,low-.2,z-T)],Vector3.LEFT,Vector3.UP)
	town.face("hu_post",Vector3(a,high-.004,z-T),Vector3.RIGHT,Vector3.BACK,Vector2(b-a,T))
	for way: float in [-1.,1.]:
		town.face("hu_post",Vector3(a if way<0. else b,high-.01,z-T if way<0. else z),Vector3(0,0,-way),Vector3.DOWN,Vector2(T,high-low+.2))
	if high-low>.5:
		for i in 3:
			var x := lerpf(a+.3,b-.3,i*.5)
			var p := Vector3(x,low+.05,z-T-(high-low)*.7)
			var q := Vector3(x,high-.18,z-T)
			beam(p,q,.07)

func beam(p: Vector3,q: Vector3,w: float) -> void:
	var y := (q-p).normalized()
	var x := Vector3.RIGHT
	var n := x.cross(y).normalized()
	for k: Array in [[x,n],[-n,x],[-x,-n],[n,-x]]:
		town.face("hu_post",q+(k[1]-k[0])*w*.5,k[0],-y,Vector2(w,p.distance_to(q)))

func slab(title: String,at: Vector3,size_in: Vector3) -> void:
	town.crate(title,title,at,size_in.z,0.,true,Vector2(size_in.x,size_in.y))

func hang(d: Array,spec: Dictionary) -> void:
	var v: Dictionary = spec.v[0] if spec.v else {"x":[-2.49,2.49],"p":[[0.,3.],[-6.4,3.]]}
	var way: float = {"L":-1.,"R":1.,"B":0.}[d[1]]
	var at := Vector3(d[2],d[3],v.p[-1][0] if "p" in v else v.z[1]) if way==0. else Vector3(v.x[0] if way<0. else v.x[1],d[3],d[2])
	var turned := PI if way==0. else way*PI*.5
	var out := Vector3(way,0,-1. if way==0. else 0.)
	if d[0]=="gutter":
		# 홈통: 처마 밑 깔때기에서 땅까지
		at.y = 0.
		town.crate("hu_pipe","hu_pipe",at+out*.07,.07,turned,true,Vector2(.07,d[3]-.12))
		town.crate("hu_pipe","hu_pipe",at+out*.08+Vector3.UP*(d[3]-.22),.14,turned,true,Vector2(.18,.16))
		for y: float in [.5,1.9,3.3,4.7]:
			if y<d[3]-.3:
				town.crate("hu_post","hu_post",at+out*.05+Vector3.UP*y,.11,turned,true,Vector2(.12,.03))
		return
	var s: Vector2 = town.extent(d[0])
	var thick: float = d[4]
	town.crate(d[0],"hu_box" if thick>.1 else "hu_post",at+out*(thick*.5+.002),thick,turned,false,s)
	if d[0]=="hu_fan":      # 실외기는 받침 위에, 관은 벽 속으로
		for q: float in [-.3,.3]:
			var along := Vector3(0,0,q) if way!=0. else Vector3(q,0,0)
			town.crate("hu_post","hu_post",at+along+out*.17+Vector3.DOWN*.10,.36,turned,true,Vector2(.05,.10))
	elif d[0].begins_with("hu_win") or d[0]=="hu_bath":      # 창 위의 작은 눈썹 처마
		town.crate("hu_post","hu_post",at+out*.11+Vector3.UP*(s.y+.03),.22,turned,true,Vector2(s.x+.16,.035))
