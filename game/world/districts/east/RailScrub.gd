extends Node3D
## 선로 건너 옹벽과 비탈을 덮은 마른 덩굴과 풀(N247 H315, N254 H315, N264 H315, N230 H315).
## 사진은 잎이 진 겨울이라 붉은 갈색 줄기가 엉켜 늘어지고, 밑동에만 푸른 풀이 난다. 잎 모양은 추정이다.
const STEMS := ["94805f","82694c","a99270","6f5a43","b5a07c"]
const DRY := ["8a7150","9b825d","756045","ab956e"]
# 육교 동쪽 비탈은 줄기가 더 붉다(N230 H315 평균 #63472d).
const RUST_STEMS := ["523c2c","452f22","634a37","362619","6b5743"]
const RUST_DRY := ["4e382a","5c4432","412e21","66523e"]
const FRESH := ["32491f","3e5729","283c1c"]
const GREEN_STEMS := ["3a3823","30371e","434627","27311a","3f4b26"]
const STEP := .9
const CELL := 8.
const NEAR := 38.
# 육교 동쪽 비탈. x, 밑동의 y, 밑동에서 북쪽으로 90 cm마다 잰 땅 높이(구운 땅에서 읽음)
const SLOPE := [
	[255.0,109.7,4.36,4.6,5.5,7.1,7.8,8.25,8.7],[256.5,110.6,4.36,4.72,5.69,7.31,7.94,8.33,8.77],[258.0,111.6,4.36,4.87,5.79,6.84,7.68,8.2,8.58],[259.5,112.6,4.5,5.03,5.9,6.76,7.48,8.04,8.71],
	[261.0,113.6,4.5,5.03,5.9,6.76,7.48,8.04,8.71],[262.5,114.6,4.63,5.19,6.02,6.68,7.28,7.88,8.85],[264.0,115.6,4.61,5.13,6.0,6.85,7.35,7.88,8.7],
	[265.5,116.6,4.53,5.06,6.02,6.75,7.35,8.16,9.29],[267.0,117.6,4.56,5.1,5.96,6.93,7.81,8.59,9.69],[268.5,118.5,4.54,5.13,6.14,7.17,7.94,8.98,9.63],
	[270.0,119.3,4.59,5.15,6.0,7.0,7.79,8.72,9.45],[271.5,120.1,4.53,4.89,5.55,6.54,7.54,8.7,9.68],[273.0,121.0,4.48,4.77,5.6,6.51,7.82,9.22,9.97],
	[274.5,121.8,4.41,5.0,5.86,6.93,8.28,9.53,10.03],[276.0,122.6,4.56,5.14,6.02,7.1,8.35,9.58,9.98],[277.5,123.4,5.02,5.51,6.25,7.18,8.28,9.65,10.09],
	[279.0,124.2,5.18,5.57,6.33,7.55,9.22,9.81,9.59],[280.5,125.0,5.12,5.53,6.51,7.74,8.54,8.82,8.78],[282.0,125.9,5.03,5.62,6.41,7.03,7.64,8.33,8.87],
	[283.5,126.7,5.12,5.66,6.45,7.13,7.93,8.79,9.41],[285.0,127.5,4.89,5.33,6.1,7.06,8.02,8.79,9.44],[286.5,128.3,4.75,5.17,6.02,7.09,7.84,8.72,9.3],
	[288.0,129.1,4.78,5.21,5.97,6.82,7.78,8.56,9.07],[289.5,129.9,4.89,5.2,5.66,6.83,7.87,8.64,9.13],[291.0,130.8,4.89,5.19,6.31,7.5,8.29,8.83,9.15],
	[292.5,131.7,4.86,5.7,6.79,7.65,8.38,8.94,9.11],[294.0,132.5,5.07,5.9,6.89,7.73,8.35,8.9,9.0],[295.5,133.4,5.35,6.35,7.38,8.16,8.79,8.9,8.92],
	[297.0,134.2,5.33,6.35,7.74,8.39,8.56,8.57,8.53]
]
var rng := RandomNumberGenerator.new()
var spots: Array[Array] = [[],[],[],[],[],[],[]]
# 켜면 짙은 풀빛 무더기를 주로 놓고 붉은 무더기(4~6)는 조금만 섞는다.
var lush := false
var tufts: Array[Transform3D] = []

func grow(bank: Node3D,height: Callable) -> void:
	rng.seed = 315
	# 옹벽 위와 비탈은 짙은 풀빛 덤불이 빈틈없이 덮고, 잎이 진 갈색은 드문드문 섞인다(N253 H000).
	lush = true
	over_wall(bank,height)
	over_slope()
	lush = false
	over_west()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .95
	mat.metallic_specular = .12
	# 멀리서는 줄기를 줄인 모양으로 바꾸고, 그림자는 가까운 토막의 속 덩어리만 드리운다.
	var shade := lump_only(mat)
	var forms := []
	for i in spots.size():
		forms.append(tangle(i==3,mat,false,i>3))
	var grass: Mesh = preload("res://world/buildings/Border.gd").new().build(false,false)
	for i in spots.size():
		var thin := tangle(i==3,mat,true,i>3)
		for part: Array in split(spots[i]):
			scatter("Tangle%d"%i,forms[i],part,0.,NEAR)
			scatter("TangleFar%d"%i,thin,part,NEAR,110.)
			scatter("TangleShade%d"%i,shade,part,0.,NEAR,GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	for part: Array in split(tufts):
		scatter("Tufts",grass,part,0.,70.)

# 비탈을 따라 토막 내어, 건물에 가리거나 눈길 밖인 토막은 그리지 않게 한다.
func split(items: Array) -> Array:
	var cells := {}
	for item: Transform3D in items:
		var key := floori(item.origin.x/CELL)
		if not cells.has(key):
			cells[key] = []
		cells[key].append(item)
	return cells.values()

func scatter(label: String,mesh: Mesh,items: Array,near: float,far: float,shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = items.size()
	for i in items.size():
		batch.set_instance_transform(i,items[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = batch
	node.visibility_range_begin = near
	node.visibility_range_end = far
	node.cast_shadow = shadow
	add_child(node,true)

func put(at: Vector3,out: Vector3,size: float,green: float) -> void:
	var up := (Vector3.UP-out*out.y).normalized()
	var turn := Basis(up.cross(out).normalized(),up,out)*Basis(Vector3.BACK,rng.randf_range(-.45,.45))
	var kind := 3 if rng.randf()<(.90 if lush else green) else rng.randi()%3+(4 if lush else 0)
	spots[kind].append(Transform3D(turn.scaled(Vector3(size*rng.randf_range(.9,1.25),size,size*rng.randf_range(.8,1.35))),at))

# 서쪽 옹벽. 서쪽 끝은 돌이 드문드문 보이고 육교 쪽으로 갈수록 빈틈없이 덮인다.
func over_wall(bank: Node3D,height: Callable) -> void:
	for i in 300:
		var x := rng.randf_range(231.2,bank.PLAIN_X+.2)
		if rng.randf()>lerpf(.42,1.,smoothstep(232.,239.,x)):
			continue
		var t := pow(rng.randf(),1.15)*.86
		var low: float = bank.foot(x)
		var here: Vector3 = bank.spot(x,0.)
		var ahead: Vector3 = bank.spot(x+.2,0.)-here
		var out := Vector3(-ahead.z,0,ahead.x).normalized()
		if out.dot(bank.spot(x,1.)-here)<0.:
			out = -out
		var top: float = bank.road(Vector2(here.x,here.z),Vector2(out.x,out.z),height)-.20
		var at := here+out*(.30+pow(1.-t,1.5)*.95)
		at.y = lerpf(low,top,t)
		put(at,(out+Vector3.UP*lerpf(.55,.12,t)).normalized(),rng.randf_range(.8,1.2)*lerpf(1.,.72,smoothstep(.55,.86,t)),.75*(1.-t))
	for i in 700:
		var x := rng.randf_range(230.6,bank.PLAIN_X+1.)
		var d := 1.15+1.7*pow(rng.randf(),1.3)
		tufts.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(1.1,2.1)*(1.3-.24*d)),bank.spot(x,d)-Vector3.UP*.03))

func over_slope() -> void:
	for i in 520:
		var u := rng.randf()*(SLOPE.size()-1.001)
		var k := int(u)
		var a: Array = SLOPE[k]
		var c: Array = SLOPE[k+1]
		var f := rng.randf()*5.6
		var j := int(f)
		var low := lerpf(lerpf(a[2+j],c[2+j],u-k),lerpf(a[3+j],c[3+j],u-k),f-j)
		var y := lerpf(a[1],c[1],u-k)+f*STEP
		var rise := (lerpf(a[3+j],c[3+j],u-k)-lerpf(a[2+j],c[2+j],u-k))/STEP
		# 비탈은 동북쪽으로 비스듬히 달린다. 철길 쪽(남동)이 바깥이다.
		var side := Vector3(.49,0,.87)
		# 아치 담 앞은 흙이 낮다(tools/world/plaza.py의 abut).
		if a[0]<265.:
			low = minf(low,8.05)
		put(Vector3(lerpf(a[0],c[0],u-k),low,-y),(side*rise*.87+Vector3.UP).normalized(),rng.randf_range(1.0,1.5),.12)
	# 육교 받침 오른쪽 모서리를 넘어 늘어진 덩굴(N230 H315)
	for i in 46:
		var fall := rng.randf()
		put(Vector3(254.15+rng.randf_range(-.75,1.5),lerpf(8.7,5.6,fall),-(112.65+rng.randf_range(-.4,.9)-1.25*fall)),Vector3(.55,.35,.75).normalized(),rng.randf_range(.7,1.1),.12)
	for i in 44:
		var back := rng.randf()*2.6
		var s := rng.randf_range(4.3,7.3)
		put(Vector3(248.9+.9*s+.436*(1.45-back),8.72+rng.randf()*.25,-(109.78+.436*s-.9*(1.45-back))),Vector3(.3,.9,.4).normalized(),rng.randf_range(.8,1.2),.12)
	for i in 150:
		var u := rng.randf()*(SLOPE.size()-1.001)
		var k := int(u)
		var back := .5-1.4*pow(rng.randf(),1.4)
		var y := lerpf(SLOPE[k][1],SLOPE[k+1][1],u-k)+back
		tufts.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(1.,1.9)),
			Vector3(lerpf(SLOPE[k][0],SLOPE[k+1][0],u-k),lerpf(4.05,4.45,maxf(0.,back*2.)),-y)))

# 정류장 뒤 낮은 비탈(N264 H315). x 212~231은 서부 구역이지만 이 자리에서만 정면으로 보인다.
# 밑동 선은 x 1 m마다 72 cm씩 북쪽으로 가고, 35 cm 간격의 높이는 구운 땅에서 읽었다.
func over_west() -> void:
	const RISE := [4.18,4.36,4.62,4.98,5.40,5.78,6.18,6.55,6.98]
	var side := Vector3(.58,0,.81)
	for i in 330:
		var x := rng.randf_range(212.,230.8)
		var f := rng.randf()*lerpf(4.6,7.4,(x-212.)/18.8)
		var j := int(f)
		var steep: float = (RISE[j+1]-RISE[j])/.35
		var at := Vector3(x,lerpf(RISE[j],RISE[j+1],f-j)-.04,-(79.95+(x-212.)*.72+f*.35))
		put(at,(side*steep*.8+Vector3.UP).normalized(),rng.randf_range(.65,1.),.55*(1.-f/7.4))
	for i in 620:
		var x := rng.randf_range(211.5,231.2)
		var f := 2.6*pow(rng.randf(),1.3)-2.2*rng.randf()
		var y: float = lerpf(4.05,4.18,clampf(f+1.,0.,1.)) if f<0. else lerpf(RISE[int(f)],RISE[int(f)+1],f-int(f))
		tufts.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(1.,1.9)),Vector3(x,y-.03,-(79.95+(x-212.)*.72+f*.35))))

# 엉킨 덩굴 한 무더기. 어두운 속 위로 줄기가 휘어 늘어지고 마른 잎이 붙는다.
func tangle(green: bool,mat: Material,thin := false,red := false) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	core(tool,Color("2b3a1e") if green else Color("2d2118" if red else "54462f"),3 if thin else 6)
	# 줄인 모양은 줄기 수를 셋에 하나로 하고 그만큼 굵게 한다.
	for i in 14 if thin else 40:
		var p := Vector2(rng.randf_range(-.6,.6),rng.randf_range(-.1,.65))
		var way := Vector2(rng.randf_range(-1.,1.),-rng.randf_range(.3,1.4)).normalized()
		var tint := Color((GREEN_STEMS if green else RUST_STEMS if red else STEMS)[rng.randi()%STEMS.size()])
		var wide := rng.randf_range(.006,.013)*(2.4 if thin else 1.)
		var lift := rng.randf_range(.03,.13)
		var before := Vector3(p.x,p.y,lump(p.x,p.y)+.02)
		var steps := 3 if thin else 5
		for s in steps:
			way = way.rotated(rng.randf_range(-.55,.55))
			p += way*rng.randf_range(.12,.22)*5./steps
			var after := Vector3(p.x,p.y,lump(p.x,p.y)+.02+lift*sin(PI*(s+1)/float(steps)))
			strip(tool,before,after,wide*(1.-.6*s/steps),tint)
			if rng.randf()<(.80 if green else .42):
				for n in 2 if thin else 4 if green else 3:
					leaf(tool,before.lerp(after,rng.randf()),Color((FRESH if green and rng.randf()<.95 else RUST_DRY if red else DRY)[rng.randi()%3]).darkened(rng.randf()*.25),(1.7 if thin else 1.)*(1.75 if green else 1.))
			before = after
	tool.set_material(mat)
	return tool.commit()

func lump(x: float,y: float) -> float:
	return .17*(1.-smoothstep(.25,1.,Vector2(x/.72,y/.62).length()))-.05+.03*sin(x*9.+y*5.)

func core(tool: SurfaceTool,tint: Color,count: int) -> void:
	for i in count:
		for j in count:
			for q: Array in [[0,0],[0,1],[1,1],[0,0],[1,1],[1,0]]:
				var x := lerpf(-.72,.72,float(i+q[0])/count)
				var y := lerpf(-.62,.62,float(j+q[1])/count)
				tool.set_color(tint.lightened(.10*float((i*7+j*3)%5)/4.))
				tool.set_normal(Vector3(x*.7,y*.7+.25,1.).normalized())
				tool.add_vertex(Vector3(x,y,lump(x,y)))

# 그림자만 드리우는 속 덩어리
func lump_only(mat: Material) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	core(tool,Color.WHITE,4)
	tool.set_material(mat)
	return tool.commit()

func strip(tool: SurfaceTool,a: Vector3,c: Vector3,w: float,tint: Color) -> void:
	var side := (c-a).cross(Vector3.BACK).normalized()*w
	for v: Vector3 in [a-side,a+side,c+side,a-side,c+side,c-side]:
		tool.set_color(tint)
		tool.set_normal(Vector3(0,.35,1.).normalized())
		tool.add_vertex(v)

func leaf(tool: SurfaceTool,at: Vector3,tint: Color,size := 1.) -> void:
	var turn := Basis(Vector3.BACK,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-1.,1.))
	var long := rng.randf_range(.035,.075)*size
	var n := (turn*Vector3.BACK+Vector3(0,.5,.8)).normalized()
	for v: Vector3 in [Vector3.ZERO,Vector3(long*.45,long*.5,.008),Vector3(0,long*1.1,0),Vector3.ZERO,Vector3(0,long*1.1,0),Vector3(-long*.45,long*.5,.008)]:
		tool.set_color(tint)
		tool.set_normal(n)
		tool.add_vertex(at+turn*v+Vector3(0,0,.015))
