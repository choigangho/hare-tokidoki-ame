extends RefCounted
## N216. 동쪽은 닫힌 문, 서쪽은 빨래가 걸린 집 앞까지 올라간다.
const FOOT := -3.98
const RUN := .239
const RISE := .183
const START := .38
const COUNT := 12
const LAND := START+COUNT*RISE

static func level(u: float) -> float:
	return START+RISE*clampi(floori((FOOT-u)/RUN)+1,0,COUNT)

static func build(f: HareStructure,stone: Texture2D) -> void:
	var steps := HareStructure.new()
	f.add_child(steps)
	steps.piece(Vector3(-3.53,-.04,-.87),Vector3(1.03,.84,1.04),"85817a")
	for i in COUNT:
		var x := FOOT-(i+.5)*RUN
		var h := level(x)
		steps.piece(Vector3(x,h*.5-.2,-.734),Vector3(RUN,h+.4,1.196),"77736e")
		steps.piece(Vector3(x+.006,h-.026,-.734),Vector3(RUN+.014,.052,1.20),"928c85")
	steps.piece(Vector3(-7.16,LAND*.5,-.734),Vector3(.63,LAND,1.196),"807c76")
	steps.span(Vector3(FOOT,.63,-.083),Vector3(-6.91,2.88,-.083),.133,.26,"968982")
	for i in 13:
		var x := -3.01+(i+.5)*.257
		var h := .35+(i+1)*.174
		steps.piece(Vector3(x,h*.5-.18,-1.42),Vector3(.257,h+.36,1.126),"777675")
		steps.piece(Vector3(x-.006,h-.032,-1.42),Vector3(.27,.064,1.14),"918f8a")
	steps.piece(Vector3(.56,1.306,-1.42),Vector3(.46,2.612,1.126),"8a847d")
	# 모서리를 깎은 돌을 마름모로 엇갈려 쌓는다.
	var rng := RandomNumberGenerator.new()
	rng.seed = 21631
	for col in 22:
		for row in 13:
			var x := -7.29+col*.188
			var y := 2.29-row*.188
			if (col+row)%2==0 and y>level(x-.18)-.14:
				var w := rng.randf_range(.231,.255)
				steps.piece(Vector3(x,y,-1.322+rng.randf_range(-.012,.006)),Vector3(w,.247,.069),["36333b","484548","423e42"][(col+2*row)%3],Basis(Vector3.BACK,PI*.25+rng.randf_range(-.055,.055)))
	steps.finish_parts()
	for child: MultiMeshInstance3D in steps.get_children():
		var material := child.multimesh.mesh.surface_get_material(0) as StandardMaterial3D
		material.albedo_texture = stone
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.albedo_color = material.albedo_color.lightened(.16 if material.albedo_color.r<.31 else .38)
	# 흰 철문은 계단 폭만 막고 아랫길은 비운다.
	for z: float in [-1.97,-1.43,-.89]:
		f.piece(Vector3(-2.523,1.301,z),Vector3(.037,1.15,.034),"dbddd9")
	for i in 8:
		f.piece(Vector3(-2.523,1.301,-1.91+i*.137),Vector3(.017,1.1,.019),"e1e1db")
	for y: float in [.42,1.03,1.51]:
		f.piece(Vector3(-2.523,y+.351,-1.43),Vector3(.028,.139 if y==1.03 else .03,1.1),"dededa")
	f.piece(Vector3(-5.33,1.215,-2.04),Vector3(4.30,2.7,1.4),"807b72")
	f.piece(Vector3(-1.20,1.21,-2.39),Vector3(3.99,2.78,.82),"807670")
	f.piece(Vector3(-5.32,2.51,-1.32),Vector3(4.26,.115,.17),"918885")
	f.piece(Vector3(-4.88,2.36,-1.227),Vector3(.38,.159,.099),"dfdbcf")
	f.span(Vector3(-2.78,1.36,-1.87),Vector3(.24,3.4,-1.87),.04,.045,"a19f98")
	for x: float in [-2.78,.24]:
		f.piece(Vector3(x,1.36+(x+2.78)*.675-.39,-1.87),Vector3(.041,.87,.042),"a19f98")
	# 윗참의 미닫이문은 마지막 단 뒤에 둔다.
	f.piece(Vector3(-7.54,3.81,-.49),Vector3(.28,2.64,1.96),"756964")
	f.piece(Vector3(-7.365,3.65,-.735),Vector3(.083,2.1,1.18),"393432")
	for j in 2:
		var z := -1.004+j*.55
		f.piece(Vector3(-7.315,3.78,z),Vector3(.023,1.66,.487),"637077")
		for h: float in [3.46,4.14]:
			f.piece(Vector3(-7.30,h,z),Vector3(.04,.038,.50),"3a3430")
	f.piece(Vector3(-7.41,5.116,-.52),Vector3(1.07,.14,2.23),"363538")
	windows(f)
	greenery(f)

static func windows(f: HareStructure) -> void:
	# 수평 판벽의 아래층에는 낮은 창살, 동쪽 위층에는 좁은 발코니가 있다.
	for west: bool in [true,false]:
		var x := -5.35 if west else -1.23
		var z := -1.376 if west else -2.02
		var trim := "453431" if west else "a7a5a0"
		var width := 4.27 if west else 3.99
		var base := LAND if west else .47
		var rows := 1 if west else 2
		f.piece(Vector3(x,base+rows*1.29,z-.58),Vector3(width,rows*2.58,1.16),"a29d91")
		for row in rows:
			var y := base+row*2.58
			for j in 15:
				f.piece(Vector3(x,y+.09+j*.17,z+.012),Vector3(width,.163,.042),"989795" if west else "c3bcae")
			for j in 5:
				if not west and j==2:
					continue
				var a := x+(j-2)*.714
				f.piece(Vector3(a,y+1.129,z+.06),Vector3(.707,2.066,.052),"40505b" if j%2 else "57656c")
				for h: float in [.09,1.24,2.16]:
					f.piece(Vector3(a,y+h,z+.107),Vector3(.727,.047,.064),trim)
				for side: float in [-.347,.347]:
					f.piece(Vector3(a+side,y+1.125,z+.106),Vector3(.036,2.12,.058),trim)
			if west or row==1:
				var rail := z+(.25 if west else .48)
				f.piece(Vector3(x,y+.02,rail-.25),Vector3(width,.11,.52),trim)
				if west:
					for k in 34:
						f.piece(Vector3(x-.58+k*.036,y+.535,rail-.039),Vector3(.032,.86,.027),"563b30" if k%3 else "49332b")
				else:
					for j in 28:
						f.piece(Vector3(x+(j-13.5)*.14,y+.018,rail+.018),Vector3(.134,.104,.032),"754b3c")
				for j in 31:
					f.piece(Vector3(x+(j-15)*.117,y+.53,rail),Vector3(.015,.94,.019),trim)
				for h: float in [.12,1.]:
					f.piece(Vector3(x,y+h,rail),Vector3(3.61,.041,.055),trim)
		f.piece(Vector3(x,base+rows*2.58,z-.25),Vector3(width+.21,.114,1.97),"393838")
	# 물기 남은 옷들이 한 줄로 똑같이 늘어서지 않도록 길이와 방향을 달리한다.
	f.piece(Vector3(-5.22,4.69,-1.01),Vector3(2.26,.027,.031),"aeaca6")
	for j in 9:
		var x := -6.02+j*.198
		var h := .62+.34*absf(sin(j*1.71))
		f.piece(Vector3(x,4.615,-1.01),Vector3(.016,.142,.016),"d7d5cc")
		var tint: String = ["ddd5ce","5c6581","cdcccd","92717c","a3b8c5"][j%5]
		var turn := Basis(Vector3.UP,.91+.21*sin(j))
		for k in 4:
			f.piece(Vector3(x,4.55-h*.5,-1.01)+turn*Vector3(.089*k-.133,0,.024*(k%2)),Vector3(.094,h+.024*cos(k+j),.028),tint,turn)

static func greenery(f: HareStructure) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 216
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 56:
		var root := Vector3(-3.45,.38,-1.24)
		var tip := root+Vector3(rng.randf_range(-.34,.23),rng.randf_range(.46,1.51 if i<35 else 2.81),rng.randf_range(-.04,.24))
		f.span(root,tip,.022,.026,"503f30")
		for j in 56:
			var angle := j*2.4+i
			var leaf := tip+Vector3(cos(angle),rng.randf_range(-.77,.64),sin(angle))*rng.randf_range(.055,.322)
			var side := Vector3(-sin(angle),0,cos(angle))*.037
			var end := leaf+Vector3(cos(angle),rng.randf_range(-.67,.49),sin(angle))*.148
			var spine := (leaf+end)*.5+Vector3.UP*.024
			var tint := Color("102914").lerp(Color("48602c"),rng.randf()*clampf(.44+leaf.y*.2,.0,1.))
			for signum: float in [-1.,1.]:
				leaves.set_color(tint.lightened(.009 if signum==1. else 0.))
				for pt: Vector3 in [leaf,spine+(side*signum)-Vector3.UP*.016,end]:
					leaves.add_vertex(pt)
	leaves.generate_normals()
	var plant := MeshInstance3D.new()
	plant.mesh = leaves.commit()
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	plant.material_override = mat
	f.add_child(plant)

# 실행 때 읽는 옛 지도에도 story_bld.py의 뒷계단 자리를 내서 처마와 충돌을 맞춘다.
static func recess(poly: Array,origin: Vector3,axis: Vector3,outward: Vector3) -> Array:
	var shape := PackedVector2Array()
	for p: Array in poly:
		shape.append(Vector2(p[0],p[1]))
	var cut := PackedVector2Array()
	for corner: Vector2 in [Vector2(-7.46,-2.76),Vector2(.76,-2.76),Vector2(.76,.48),Vector2(-7.46,.48)]:
		var at := origin+axis*corner.x+outward*corner.y
		cut.append(Vector2(at.x,-at.z))
	var ring := Geometry2D.clip_polygons(shape,cut)[0]
	var result := []
	for p in ring:
		result.append([p.x,p.y])
	result.append(result[0])
	return result
