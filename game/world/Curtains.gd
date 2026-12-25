class_name HareCurtains
## 창 안쪽에 거는 진짜 천. 주름이 앞뒤로 접힌 메시를 창 크기에 맞춰 걸고, 창마다 천과 묶은 모양이 다르다.
## 창에는 뒤가 막혀 있으므로 천은 벽 속에 있다. 유리 앞으로 보이게 하는 셈은 shaders/Curtain.gdshader 가 한다.
## 「창문 속 방」(HareInteriors.on)을 켤 때만 만든다.
# 천이 걸린 자리. 유리에서 안쪽으로 잰 깊이(m)
const GAP := .085
const NET_GAP := .040
# 레일은 창틀 뒤에 숨는다.
const RAIL := .03
const TALL := 1.3
# 걷은 모양마다 [폭, 주름 수, 묶음]
const SHAPES := [[.26,4,0],[.26,5,0],[.46,7,0],[.46,6,0],[.50,7,1],[.50,6,1],[.84,8,0],[.84,9,0]]
const DYES := [Color(.47,.44,.375),Color(.43,.385,.305),Color(.245,.315,.33),Color(.31,.345,.245),Color(.36,.215,.165),Color(.44,.45,.44),
	Color(.42,.325,.17),Color(.175,.215,.29),Color(.42,.335,.32),Color(.30,.245,.185),Color(.36,.42,.40),Color(.49,.47,.43)]
static var folds: Array[ArrayMesh] = []
static var net: ArrayMesh
static var cloth: ShaderMaterial
static var lace: ShaderMaterial
static var hung: Array[WeakRef] = []
static var town: WeakRef
# 밤의 불과 텔레비전. 천을 짜기 전에 받은 값도 기억한다.
static var told := {"lamp":0.}

## root 아래의 창을 모두 찾아 천을 건다. 이미 건 창은 건너뛴다.
static func hang(root: Node) -> int:
	town = weakref(root)
	if not HareInteriors.on:
		return 0
	if folds.is_empty():
		weave()
	var count := 0
	for node: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if node.has_meta("curtains") or not node.mesh:
			continue
		for s in node.mesh.get_surface_count():
			var glass := node.get_active_material(s) as ShaderMaterial
			if glass and HareInteriors.wired.any(func(held: WeakRef) -> bool: return held.get_ref()==glass):
				node.set_meta("curtains",true)
				count += dress(node,s,glass)
	if count and not HarePaneRooms.stage:
		root.add_child(HarePaneRooms.new())
	return count

static func show(value: bool) -> void:
	if value and town and town.get_ref():
		hang(town.get_ref())
	for held in hung:
		var node: Node3D = held.get_ref()
		if node:
			node.visible = value

static func tell(key: StringName,value: float) -> void:
	told[key] = value
	if cloth:
		for paint: ShaderMaterial in [cloth,lace,HarePaneRooms.paint,HarePaneRooms.drops]:
			paint.set_shader_parameter(key,value)

static func dress(node: MeshInstance3D,surface: int,glass: ShaderMaterial) -> int:
	var data := node.mesh.surface_get_arrays(surface)
	var at: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var tint: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var order := PackedInt32Array()
	if data[Mesh.ARRAY_INDEX]:
		order = data[Mesh.ARRAY_INDEX]
	else:
		order = PackedInt32Array(range(at.size()))
	# 걸 자리를 모양마다 모아 한 번에 그린다.
	var piles := {}
	# 구운 묶음은 삼각형 차례가 섞여 있다. 창의 절반인 삼각형마다 빗변의 가운데를 창의 가운데로 보고 한 번만 센다.
	var seen := {}
	for i in range(0,order.size()-2,3):
		var low := uv[order[i]].min(uv[order[i+1]]).min(uv[order[i+2]])
		var row := -1
		if low.x>7.5:
			var cell := ((low-Vector2(8,0)+Vector2(.25,.25))*.5).floor()
			row = int(cell.x+64*cell.y)
			low -= Vector2(8,0)+2.*cell
		if low.x>.5:
			continue
		var a := at[order[i]]
		var b := at[order[i+1]]
		var c := at[order[i+2]]
		# 앞면은 시계 방향으로 감긴다.
		var out := (c-a).cross(b-a)
		if out.length_squared()<1e-9:
			continue
		out = out.normalized()
		var sum := (a+b)*.5
		var long := a.distance_squared_to(b)
		for pair: Array in [[b,c],[c,a]]:
			if pair[0].distance_squared_to(pair[1])>long:
				long = pair[0].distance_squared_to(pair[1])
				sum = (pair[0]+pair[1])*.5
		var spot := Vector3i((sum*50.).round())
		if seen.has(spot):
			continue
		seen[spot] = true
		var code := tint[order[i]]
		var size := Vector2(code.g*6.,code.b*4.)
		if absf(out.y)>.2:
			continue
		var side := Vector3.UP.cross(out).normalized()
		HarePaneRooms.note(node,Basis(side,out.cross(side),out),sum,size,roundi(code.r*255.),row)
		if size.y<=.32 or size.x<=.42:
			continue
		pick(piles,Basis(side,out.cross(side),out),sum,size,roundi(code.r*255.),row)
	for key: int in piles:
		var pile: Array = piles[key]
		var group := MultiMesh.new()
		group.transform_format = MultiMesh.TRANSFORM_3D
		group.use_colors = true
		group.use_custom_data = true
		group.mesh = net if key<0 else folds[key]
		group.instance_count = pile.size()
		for i in pile.size():
			group.set_instance_transform(i,pile[i][0])
			group.set_instance_color(i,pile[i][1])
			group.set_instance_custom_data(i,pile[i][2])
		var row := MultiMeshInstance3D.new()
		row.multimesh = group
		row.material_override = lace if key<0 else cloth
		row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		row.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.add_child(row)
		hung.append(weakref(row))
	# 비치는 하늘은 그 창의 유리와 같은 지도를 읽는다.
	if glass.get_shader_parameter("rows"):
		for paint: ShaderMaterial in [cloth,lace,HarePaneRooms.paint]:
			paint.set_shader_parameter("skyline",glass.get_shader_parameter("skyline"))
			paint.set_shader_parameter("rows",glass.get_shader_parameter("rows"))
	return piles.size()

# 창 하나에 걸 천을 고른다. 셋 가운데 하나는 천이 없거나 발과 장지(Window.gdshader)다.
static func pick(piles: Dictionary,face: Basis,middle: Vector3,size: Vector2,code: int,row: int) -> void:
	var seed := code/255.
	var dice := func(k: float) -> float: return fposmod(seed*k,1.)
	var wear: float = dice.call(173.3)
	if wear<.30 or wear>=.88:
		return
	var way: float = dice.call(241.3)
	var pull: float = dice.call(59.17)
	var tie: float = dice.call(13.61)
	var one: bool = dice.call(31.73)<.5
	var wide := [0.,0.]
	var kind := 0
	if way<.24:
		wide[0 if one else 1] = lerpf(.20,.34,pull)
	elif way<.52:
		kind = 1
		wide = [lerpf(.26,.36,pull),lerpf(.26,.36,tie)]
	elif way>.90:
		kind = 2
		wide[0] = .5+(dice.call(31.73)-.5)*.12
		wide[1] = 1.02-wide[0]
	else:
		wide = [lerpf(.12,.22,pull),lerpf(.12,.22,tie)]
	var shape_seed: float = dice.call(83.9)
	var dye: Color = DYES[int(dice.call(101.9)*11.99)]
	dye.a = dice.call(67.3)
	var custom := Color(code+256*(row&7) if row>=0 else code,size.x,size.y,(row>>3) if row>=0 else -1)
	# 몇 집은 아랫단이 창턱에서 조금 떠 있다.
	var drop := size.y+RAIL-(lerpf(.03,.08,pull) if dice.call(37.7)<.35 and size.y>.9 else -.03)
	for k in 2:
		var w: float = wide[k]*size.x
		if w<=0.:
			continue
		var index := 0
		if kind==1:
			index = 4
		elif kind==2 or w>.66:
			index = 6
		elif w>.36:
			index = 2
		index += 1 if fposmod(shape_seed+k*.5,1.)<.5 else 0
		add(piles,index,face,middle+face*Vector3((-.5+k)*size.x,size.y*.5+RAIL,-GAP),Vector3((1.-2.*k)*w/SHAPES[index][0],drop/TALL,1.),dye,custom)
	if kind!=2 and dice.call(149.3)<.45:
		# 얇은 속커튼은 반이 한 짝만 친다.
		var half: bool = dice.call(19.7)>=.5
		var w := size.x*(.52 if half else 1.)
		var k := 0 if one or not half else 1
		add(piles,-1,face,middle+face*Vector3((-.5+k)*size.x,size.y*.5+RAIL,-NET_GAP),Vector3((1.-2.*k)*w/1.4,(drop-.02)/TALL,1.),Color(.74,.75,.73,tie),custom)

static func add(piles: Dictionary,key: int,face: Basis,at: Vector3,scale: Vector3,dye: Color,custom: Color) -> void:
	if not piles.has(key):
		piles[key] = []
	piles[key].append([Transform3D(face*Basis.from_scale(scale),at),dye,custom])

# 천의 메시는 켤 때 한 번 짠다.
static func weave() -> void:
	cloth = ShaderMaterial.new()
	cloth.shader = preload("res://shaders/Curtain.gdshader")
	lace = ShaderMaterial.new()
	lace.shader = preload("res://shaders/CurtainLace.gdshader")
	HarePaneRooms.mix()
	told["stirring"] = float(HareInteriors.stirring)
	for key: String in told:
		tell(key,told[key])
	for i in SHAPES.size():
		folds.append(sew(SHAPES[i][0],SHAPES[i][1],SHAPES[i][2]==1,.030,i*3.+1.))
	net = sew(1.4,17,false,.013,41.)

static func noise(x: float,y: float) -> float:
	var i := floorf(x)
	var j := floorf(y)
	var f := smoothstep(0.,1.,x-i)
	var g := smoothstep(0.,1.,y-j)
	return lerpf(lerpf(roll(i,j),roll(i+1,j),f),lerpf(roll(i,j+1),roll(i+1,j+1),f),g)

static func roll(i: float,j: float) -> float:
	return fposmod(sin(i*127.1+j*311.7)*43758.5453,1.)

# 주름 하나하나의 폭과 깊이가 다르고, 머리에서는 촘촘히 집혔다가 내려오며 합쳐진다. 접힌 옆면은 겹쳐서 말린다.
static func sew(wide: float,count: int,tied: bool,deep: float,key: float) -> ArrayMesh:
	var cols := count*(8 if deep<.02 else 12)
	var rows := 34 if tied else 22
	var marks := PackedFloat32Array([0.])
	for i in count:
		marks.append(marks[i]+lerpf(.55,1.65,roll(i,key)))
	var knot := .60
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	for r in rows+1:
		var v := float(r)/rows
		var y := v*TALL
		var loose := smoothstep(.02,.40,y)
		var grip := 0.
		var band := 1.
		if tied:
			# 끈 자리에서 가장 좁고 위로 갈수록 둥글게 벌어진다.
			band = lerpf(1.,.30,pow(v/knot,2.2)) if v<knot else lerpf(.30,.50,smoothstep(knot,1.,v))
			grip = exp(-pow((v-knot)/.10,2.))
		for c in cols+1:
			var s := float(c)/cols*count
			# 주름의 자리가 아래로 갈수록 조금씩 쏠린다.
			var run := s+loose*(.60*(noise(s*.8+key,y*1.1)-.5)*2.)
			var id := clampi(floori(run),0,count-1)
			var f := clampf(run-id,0.,1.)
			var power := lerpf(.38,1.25,roll(id+3.,key+5.))
			# 이웃 주름과 깊이를 이어 준다.
			var next := lerpf(.38,1.25,roll(mini(id+1,count-1)+3.,key+5.))
			var prev := lerpf(.38,1.25,roll(maxi(id-1,0)+3.,key+5.))
			power = lerpf(power,(power+next)*.5,smoothstep(.5,1.,f)) if f>.5 else lerpf((power+prev)*.5,power,smoothstep(0.,.5,f))
			var turn := TAU*f
			var pinch := .55+.45*loose
			var size := deep*power*pinch*(1.-.62*grip)
			var pitch := wide/count
			var x := lerpf(marks[id],marks[id+1],f)/marks[count]*wide
			# 앞자락이 뒷자락보다 넓은 오메가 꼴
			x += minf(pitch*.24,size*.75)*sin(turn*2.)*loose
			var z := -size*cos(turn)
			z += loose*deep*.95*(noise(s*1.7+key*2.,y*2.6+s*.5)-.5)
			z += loose*deep*.34*(noise(s*4.1+key,y*7.3)-.5)
			if tied:
				# 묶은 끈 위로 천이 불룩하게 처지고 주름이 끈 쪽으로 쏠린다.
				x = x*band+.012*grip
				z += .020*exp(-pow((v-knot+.13)/.09,2.))
			else:
				x *= 1.+.05*sin(y*2.1+key)*loose
			# 아랫단은 주름마다 조금씩 오르내린다.
			var fall := y-.010*v*(1.+cos(turn))*power
			if tied and v<knot:
				# 멀리서 끌려온 자락일수록 더 처진다.
				fall += .055*sin(PI*v/knot)*(s/count)
			at.append(Vector3(x,-fall,z))
			uv.append(Vector2(s/count*wide*1.9,y))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows+1:
		for c in cols+1:
			var i := r*(cols+1)+c
			# 둘레보다 뒤로 들어간 골은 하늘빛을 덜 받는다.
			var top := at[i].z
			for k in range(-7,8):
				top = maxf(top,at[r*(cols+1)+clampi(c+k,0,cols)].z)
			var hide := clampf((top-at[i].z)/(deep*2.1),0.,1.)
			var across := at[r*(cols+1)+mini(c+1,cols)]-at[r*(cols+1)+maxi(c-1,0)]
			var along := at[mini(r+1,rows)*(cols+1)+c]-at[maxi(r-1,0)*(cols+1)+c]
			tool.set_normal(along.cross(across).normalized())
			tool.set_uv(uv[i])
			tool.set_uv2(Vector2(1.-.72*pow(hide,.8),0.))
			tool.add_vertex(at[i])
	for r in rows:
		for c in cols:
			var i := r*(cols+1)+c
			for k: int in [i,i+1,i+cols+2,i,i+cols+2,i+cols+1]:
				tool.add_index(k)
	if tied:
		strap(tool,wide,(cols+1)*(rows+1),knot)
	var shape := ImporterMesh.new()
	shape.add_surface(Mesh.PRIMITIVE_TRIANGLES,tool.commit_to_arrays())
	shape.generate_lods(60.,0.,[])
	return shape.get_mesh()

# 천을 감은 끈
static func strap(tool: SurfaceTool,wide: float,first: int,knot: float) -> void:
	const AROUND := 20
	const ACROSS := 4
	for i in AROUND+1:
		var a := TAU*i/AROUND
		for j in ACROSS+1:
			var t := float(j)/ACROSS*2.-1.
			var puff := .004*(1.-t*t)
			var x := (.5+.5*cos(a))
			tool.set_normal((Vector3(cos(a)*.6,0,sin(a))+Vector3.UP*-t*.35).normalized())
			tool.set_uv(Vector2(i*.02,t*.026))
			tool.set_uv2(Vector2(lerpf(.7,1.,.5+.5*sin(a)),1.))
			tool.add_vertex(Vector3(-.006+x*(wide*.30+.026),-knot*TALL+t*.022-.035*x,sin(a)*(.030+puff)))
	for i in AROUND:
		for j in ACROSS:
			var k := first+i*(ACROSS+1)+j
			for n: int in [k,k+1,k+ACROSS+2,k,k+ACROSS+2,k+ACROSS+1]:
				tool.add_index(n)
