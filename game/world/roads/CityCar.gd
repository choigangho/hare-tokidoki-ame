class_name HareCityCar extends "res://world/roads/KeiVan.gd"
## 보닛이 있는 상표 없는 승용차 두 가지. 옆에서 본 윤곽을 높이마다 고리로 쌓고, 창과 등은 CarSkin 이 그린다.
## 고리: 높이, 앞 끝, 뒤 끝, 폭의 절반, 모서리 반지름, 앞면이 불룩한 정도
const KINDS := {
	# 네모난 경차. 3.4 x 1.48 x 1.64 m
	"wagon":{
		"rings":[[.20,1.60,1.60,.64,.10,.03],[.27,1.67,1.66,.70,.15,.05],[.40,1.70,1.70,.728,.18,.06],[.56,1.70,1.70,.737,.18,.06],[.66,1.665,1.69,.737,.18,.06],
			[.80,1.645,1.685,.735,.18,.06],[.875,1.61,1.68,.731,.18,.06],[.915,1.55,1.675,.728,.18,.06],[.945,1.38,1.675,.726,.17,.05],[.975,1.12,1.67,.724,.16,.05],[1.00,.94,1.67,.722,.15,.05],
			[1.03,.885,1.665,.718,.13,.05],[1.20,.72,1.65,.700,.12,.05],[1.40,.515,1.625,.668,.12,.05],[1.53,.375,1.60,.638,.12,.05],[1.575,.30,1.575,.612,.12,.05],[1.610,.17,1.52,.565,.12,.04],[1.632,-.02,1.40,.47,.12,.03],[1.640,-.25,1.2,.33,.12,.02]],
		"body":Vector4(1.70,1.70,1.00,1.545),"cuts":Vector4(-1.0,-.10,.72,1.50),"screen":Vector3(1.0,.61,.53),
		"axle":Vector4(-1.17,1.19,.275,.325),"lamp":Vector4(.545,.765,.150,.100),"grille":Vector3(.715,.835,.34),"plate":Color("d8b83c"),"wheel":.275},
	# 일곱 사람이 타는 승합차. 4.25 x 1.68 x 1.83 m
	"mini":{
		"rings":[[.19,2.00,2.02,.72,.12,.06],[.27,2.08,2.09,.79,.20,.10],[.42,2.125,2.12,.826,.26,.13],[.58,2.115,2.125,.838,.27,.13],[.68,2.08,2.12,.840,.27,.12],
			[.80,2.02,2.115,.840,.27,.12],[.88,1.95,2.11,.838,.27,.11],[.95,1.81,2.105,.834,.26,.10],[1.01,1.57,2.10,.829,.24,.09],[1.06,1.32,2.095,.824,.22,.08],
			[1.09,1.23,2.09,.820,.18,.08],[1.28,.94,2.07,.798,.16,.08],[1.50,.595,2.04,.760,.15,.07],[1.69,.29,2.00,.714,.15,.07],[1.745,.17,1.97,.682,.15,.06],[1.790,-.02,1.90,.62,.15,.05],[1.818,-.28,1.75,.52,.15,.04],[1.830,-.6,1.5,.36,.14,.02]],
		"body":Vector4(2.125,2.125,1.06,1.71),"cuts":Vector4(-1.32,-.18,.86,1.92),"screen":Vector3(1.52,.72,.60),
		"axle":Vector4(-1.36,1.36,.315,.365),"lamp":Vector4(.63,.80,.165,.092),"grille":Vector3(.735,.850,.36),"plate":Color("dcdcd2"),"wheel":.315},
}

func make(kind: String,paint: Color) -> void:
	var spec: Dictionary = KINDS[kind]
	var rings: Array = spec.rings
	const ARC := 7
	const FACE := 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fine: Array = []
	for i in rings.size()-1:
		for k in 2:
			var row := []
			for c in 6:
				# 고리 사이를 매끈하게 잇는다.
				row.append(cubic_interpolate(rings[i][c],rings[i+1][c],rings[maxi(0,i-1)][c],rings[mini(rings.size()-1,i+2)][c],k*.5) if c else lerpf(rings[i][0],rings[i+1][0],k*.5))
			fine.append(row)
	fine.append(rings[-1])
	var n := 0
	for ring: Array in fine:
		var loop := outline(ring,ARC,FACE)
		n = loop.size()
		for p in loop:
			st.add_vertex(Vector3(p.x,ring[0],p.y))
	for i in fine.size()-1:
		for k in n:
			var a := i*n+k
			var b := i*n+(k+1)%n
			for v: int in [a,b,a+n,b,b+n,a+n]:
				st.add_index(v)
	var top := (fine.size()-1)*n
	for k in range(1,n-1):
		for v: int in [top,top+k,top+k+1]:
			st.add_index(v)
	st.generate_normals()
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/CarSkin.gdshader")
	skin.set_shader_parameter("paint",paint)
	for key: String in ["body","cuts","screen","axle","lamp","grille","plate"]:
		skin.set_shader_parameter(key,spec[key])
	var shell := MeshInstance3D.new()
	shell.mesh = st.commit()
	shell.material_override = skin
	add_child(shell)
	var rubber := flat(Color("1b1b1b"),.85)
	var trim := flat(Color("1d1f1f"),.6)
	var alloy := flat(Color("8f9391"),.35)
	alloy.metallic = .5
	var coat := flat(paint,.3)
	coat.metallic = .3
	var axle: Vector4 = spec.axle
	var r: float = spec.wheel
	var half: float = rings[3][3]
	block(Vector3(0,.42,0),Vector3(half*1.36,.52,rings[3][1]*1.72),trim)
	for side: float in [-1.,1.]:
		for z: float in [axle.x,axle.y]:
			tyre(Vector3(side*(half-.095),r,z),side,r,rubber,alloy)
		mirror(Vector3(side*(half+.055),spec.body.z+.115,spec.cuts.x+.27),side,coat,trim)
	# 지붕 안테나
	block(Vector3(-half*.45,rings[-1][0]+.10,-.30),Vector3(.008,.24,.008),trim)

func outline(ring: Array,arc: int,face: int) -> PackedVector2Array:
	var half: float = ring[3]
	var r: float = ring[4]
	var out := PackedVector2Array()
	for corner: Array in [[1.,1.],[-1.,1.],[-1.,-1.],[1.,-1.]]:
		var ahead: float = corner[1]
		var deep: float = ring[2] if ahead>0. else ring[1]
		var from := [0.,.5,1.,1.5][[[1.,1.],[-1.,1.],[-1.,-1.],[1.,-1.]].find(corner)] as float
		for k in arc:
			var a := PI*(from+.5*k/(arc-1))
			out.append(Vector2(corner[0]*(half-r)+cos(a)*r,ahead*(deep-r)+sin(a)*r))
		if corner[0]*ahead>0.:
			# 앞면과 뒷면의 가운데
			for k in range(1,face):
				out.append(Vector2(corner[0]*(half-r)*(1.-2.*k/face),ahead*deep))
	for i in out.size():
		if out[i].y<0.:
			var t := out[i].x/half
			out[i].y += ring[5]*t*t*smoothstep(ring[1]-.7,ring[1]-.1,-out[i].y)
	return out

func tyre(p: Vector3,side: float,r: float,rubber: Material,alloy: Material) -> void:
	var turned := Basis(Vector3.BACK,-PI*.5*side)
	var dark := flat(Color("0d0d0d"),.95)
	for part: Array in [[r,r*.98,.165,0.,rubber],[r*.94,r*.94,.172,0.,rubber],[r*.69,r*.69,.176,0.,dark]]:
		put(part[0],part[1],part[2],Transform3D(turned,p),part[4])
	var ring := TorusMesh.new()
	ring.inner_radius = r*.60
	ring.outer_radius = r*.70
	ring.rings = 32
	ring.ring_segments = 8
	var rim := MeshInstance3D.new()
	rim.mesh = ring
	rim.material_override = alloy
	rim.transform = Transform3D(turned,p+Vector3(side*.086,0,0))
	add_child(rim)
	put(.045,.055,.02,Transform3D(turned,p+Vector3(side*.088,0,0)),alloy)
	for k in 6:
		var a := TAU*k/6.
		var arm := MeshInstance3D.new()
		var bar := BoxMesh.new()
		bar.size = Vector3(.016,r*.60,.045)
		arm.mesh = bar
		arm.material_override = alloy
		arm.transform = Transform3D(Basis(Vector3.RIGHT,a),p+Vector3(side*.086,cos(a)*r*.33,sin(a)*r*.33))
		add_child(arm)

func put(top: float,bottom: float,high: float,where: Transform3D,mat: Material) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = top
	disc.bottom_radius = bottom
	disc.height = high
	disc.radial_segments = 32
	disc.rings = 1
	var node := MeshInstance3D.new()
	node.mesh = disc
	node.transform = where
	node.material_override = mat
	add_child(node)

func mirror(p: Vector3,side: float,coat: Material,trim: Material) -> void:
	var ball := SphereMesh.new()
	ball.radius = .5
	ball.height = 1.
	ball.radial_segments = 20
	ball.rings = 10
	var cup := MeshInstance3D.new()
	cup.mesh = ball
	cup.material_override = coat
	cup.transform = Transform3D(Basis.from_scale(Vector3(.17,.155,.11)),p+Vector3(side*.045,0,0))
	add_child(cup)
	block(p+Vector3(side*.045,0,.040),Vector3(.135,.115,.03),flat(Color("5d6a70"),.05))
	block(p+Vector3(-side*.045,-.045,0),Vector3(.10,.04,.05),trim)
