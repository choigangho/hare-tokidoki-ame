class_name HareResortFurniture extends HareResortKit
## 리조트 가구와 소품. 앞은 +Z 다. at 은 바닥 가운데와 방향이다.
var dice := RandomNumberGenerator.new()

func turned(at: Vector3,degrees := 0.) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,deg_to_rad(degrees)),at)

## 부딪히는 상자만(기울거나 돌아간 물건용)
func lump(at: Transform3D,low: Vector3,high: Vector3,surface := "wood") -> void:
	var p := corners(low,high)
	for s: Array in SIDES:
		wall(surface,at*p[s[0]],at*p[s[1]],at*p[s[2]],at*p[s[3]])

func tri(made: SurfaceTool,tint: Color,p: Array,n: Array) -> void:
	for i in range(3):
		made.set_color(tint)
		made.set_normal(n[i])
		made.add_vertex(p[i])

## 모서리를 r 만큼 둥글린 덩어리. puff 는 가운데가 부푸는 높이(방석).
func soft(kind: String,at: Transform3D,low: Vector3,high: Vector3,r: float,tint := Color.WHITE,puff := 0.) -> void:
	var half := (high-low)*.5
	var middle := (high+low)*.5
	r = minf(r,minf(half.x,minf(half.y,half.z)))
	var made := pot(kind,at*middle)
	var stops := [-1.,-.72,-.4,0.,.4,.72,1.] if puff>0. else [-1.,-.6,0.]
	for axis in range(3):
		var u := (axis+1)%3
		var v := (axis+2)%3
		var lines := []
		for one in [u,v]:
			var line := []
			for k in range(4):
				line.append(-half[one]+r*(1.-tan((1.-k/3.)*PI/4.)))
			if puff>0.:
				for k in range(1,4):
					line.append(lerpf(-half[one]+r,half[one]-r,k/4.))
			for k in range(4):
				line.append(half[one]-r*(1.-tan(k/3.*PI/4.)))
			lines.append(line)
		for way in [-1.,1.]:
			var spots := []
			for a: float in lines[0]:
				var row := []
				for b: float in lines[1]:
					var p := Vector3.ZERO
					p[axis] = way*half[axis]
					p[u] = a
					p[v] = b
					var core := p.clamp(-half+Vector3.ONE*r,half-Vector3.ONE*r)
					var n := (p-core).normalized()
					var lift := puff*(1.-pow(a/half[u],2.))*(1.-pow(b/half[v],2.)) if axis==1 and way>0. else 0.
					if lift>0.:
						n = (n+Vector3(a/half.x if u==0 else b/half.x,0,a/half.z if u==2 else b/half.z)*puff*2.).normalized()
					row.append([at*(middle+core+(p-core).normalized()*r+Vector3.UP*lift),(at.basis*n).normalized()])
				spots.append(row)
			for i in range(spots.size()-1):
				for j in range(spots[0].size()-1):
					var q := [spots[i][j],spots[i+1][j],spots[i+1][j+1],spots[i][j+1]]
					if way>0.:
						q.reverse()
					tri(made,tint,[q[0][0],q[1][0],q[2][0]],[q[0][1],q[1][1],q[2][1]])
					tri(made,tint,[q[0][0],q[2][0],q[3][0]],[q[0][1],q[2][1],q[3][1]])

## 굽은 통을 돌려 깎은 것. shape 는 (반지름, 높이) 줄.
func spun(kind: String,at: Transform3D,shape: Array,tint := Color.WHITE,around := 20) -> void:
	var made := pot(kind,at.origin)
	for i in range(shape.size()-1):
		var a: Vector2 = shape[i]
		var b: Vector2 = shape[i+1]
		if a.is_equal_approx(b):
			continue
		var lean := Vector2(b.y-a.y,a.x-b.x).normalized()
		for k in range(around):
			var p := []
			var n := []
			for c: Vector2i in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(1,0)]:
				var turn := (k+c.y)*TAU/around
				var one: Vector2 = b if c.x==1 else a
				p.append(at*Vector3(cos(turn)*one.x,one.y,sin(turn)*one.x))
				n.append((at.basis*Vector3(cos(turn)*lean.x,lean.y,sin(turn)*lean.x)).normalized())
			tri(made,tint,[p[0],p[1],p[2]],[n[0],n[1],n[2]])
			tri(made,tint,[p[0],p[2],p[3]],[n[0],n[2],n[3]])

func rod(kind: String,a: Vector3,b: Vector3,r: float,tint := Color.WHITE,around := 10) -> void:
	var up := (b-a).normalized()
	var x := up.cross(Vector3(.31,.2,.93)).normalized()
	var turn := Transform3D(Basis(x,up,x.cross(up)),a)
	var tall := a.distance_to(b)
	spun(kind,turn,[Vector2(0,0),Vector2(r,0),Vector2(r,tall),Vector2(0,tall)],tint,around)

func plank(kind: String,at: Transform3D,low: Vector3,high: Vector3,tint := Color.WHITE,solid := false) -> void:
	soft(kind,at,low,high,.006,tint)
	if solid:
		lump(at,low,high,surface_of(kind))

func glow(at: Transform3D,size: Vector2,tint: Color,power := 1.) -> void:
	var flat := QuadMesh.new()
	flat.size = size
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = tint*power
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	show_mesh(flat,paint,at,false)

# --- 앉는 것 ---

func sofa(at: Transform3D,seats: int,tint: Color) -> void:
	var wide := seats*.62+.34
	var h := wide*.5
	for x: float in [-h+.09,h-.09]:
		for z: float in [-.36,.34]:
			rod("dark",at*Vector3(x,0,z),at*Vector3(x,.13,z),.022)
	soft("cloth",at,Vector3(-h+.02,.12,-.42),Vector3(h-.02,.27,.4),.035,tint*.9)
	soft("cloth",at,Vector3(-h+.08,.2,-.45),Vector3(h-.08,.78,-.24),.07,tint*.95)
	for way: float in [-1.,1.]:
		soft("cloth",at,Vector3(minf(way*h,way*(h-.17)),.12,-.45),Vector3(maxf(way*h,way*(h-.17)),.58,.41),.06,tint*.95)
	for i in range(seats):
		var x := -h+.17+i*.62
		soft("cloth",at,Vector3(x+.006,.27,-.26),Vector3(x+.614,.4,.42),.05,tint,.025)
		var lean := at*Transform3D(Basis(Vector3.RIGHT,-.17),Vector3(x+.31,.42,-.2))
		soft("cloth",lean,Vector3(-.3,0,-.08),Vector3(.3,.4,.07),.065,tint*1.03)
	lump(at,Vector3(-h,0,-.45),Vector3(h,.42,.42))
	lump(at,Vector3(-h,0,-.45),Vector3(h,.8,-.2))

func low_table(at: Transform3D,size: Vector2) -> void:
	var h := size*.5
	soft("darkstone",at,Vector3(-h.x,.36,-h.y),Vector3(h.x,.39,h.y),.008)
	plank("veneer",at,Vector3(-h.x+.05,.31,-h.y+.05),Vector3(h.x-.05,.36,h.y-.05))
	plank("veneer",at,Vector3(-h.x+.08,.1,-h.y+.08),Vector3(h.x-.08,.125,h.y-.08))
	for x: float in [-h.x+.07,h.x-.07]:
		for z: float in [-h.y+.07,h.y-.07]:
			plank("veneer",at,Vector3(x-.022,0,z-.022),Vector3(x+.022,.33,z+.022))
	lump(at,Vector3(-h.x,0,-h.y),Vector3(h.x,.39,h.y))

func bench(at: Transform3D,wide: float,tint: Color) -> void:
	soft("cloth",at,Vector3(-wide*.5,.32,-.22),Vector3(wide*.5,.43,.22),.045,tint,.012)
	plank("veneer",at,Vector3(-wide*.5+.03,.26,-.19),Vector3(wide*.5-.03,.32,.19))
	for x: float in [-wide*.5+.12,wide*.5-.12]:
		plank("veneer",at,Vector3(x-.03,0,-.18),Vector3(x+.03,.27,.18))
	lump(at,Vector3(-wide*.5,0,-.22),Vector3(wide*.5,.43,.22))

# --- 식물 ---

## 화분에 심은 야자. 잎줄기가 휘고 양쪽으로 가는 잎이 달린다.
func palm(at: Vector3,tall: float,pot_tint := Color(.86,.84,.78)) -> void:
	var home := Transform3D(Basis.IDENTITY,at)
	spun("glaze",home,[Vector2(0,0),Vector2(.17,0),Vector2(.2,.02),Vector2(.25,.4),Vector2(.265,.42),Vector2(.265,.45),Vector2(.235,.45),Vector2(.23,.4)],pot_tint,28)
	spun("soil",home,[Vector2(.235,.4),Vector2(0,.415)],Color.WHITE,16)
	lump(home,Vector3(-.22,0,-.22),Vector3(.22,tall*.55,.22),"tile")
	for i in range(11):
		var turn := i*2.4+dice.randf_range(-.3,.3)
		var out := Vector3(cos(turn),0,sin(turn))
		var reach := tall*dice.randf_range(.36,.52)*(.55+.45*(i/11.))
		var top := tall*dice.randf_range(.75,1.)*(1.-.35*i/11.)
		var from := at+Vector3(0,.41,0)+out*.05
		var before := from
		var tint := Color(.2,.36,.13).lerp(Color(.33,.46,.16),dice.randf())
		for k in range(1,15):
			var t := k/14.
			var p := from+out*reach*pow(t,1.5)+Vector3.UP*(top-.41)*(1.-pow(1.-t,1.7)-.28*pow(t,4.))
			var along := (p-before).normalized()
			rod("leaf",before,p,.008*(1.-t*.7),tint*.8,5)
			if t>.32:
				var side := along.cross(Vector3.UP).normalized()
				for way: float in [-1.,1.]:
					var long := tall*.2*sin(clampf((t-.22)*1.25,0.,1.)*PI)**.6+.04
					frond(p,(side*way+along*.75-Vector3.UP*.12).normalized(),along,long,tint*dice.randf_range(.85,1.15))
			before = p

func frond(p: Vector3,out: Vector3,along: Vector3,long: float,tint: Color) -> void:
	var made := pot("leaf",p)
	var broad := (along-out*along.dot(out)).normalized()*long*.075
	var up := broad.cross(out).normalized()
	if up.y<0.:
		up = -up
	var row := []
	for k in range(4):
		var t := k/3.
		row.append([p+out*long*t-Vector3.UP*long*.22*t*t,broad*[.5,1.,.75,.02][k]])
	for k in range(3):
		var a: Vector3 = row[k][0]
		var b: Vector3 = row[k+1][0]
		tri(made,tint,[a-row[k][1],a+row[k][1],b+row[k+1][1]],[up,up,up])
		tri(made,tint,[a-row[k][1],b+row[k+1][1],b-row[k+1][1]],[up,up,up])

# --- 벽과 천장에 다는 것 ---

func downlight(at: Vector3,power: float,angle := 52.,reach := 7.,shade := false) -> void:
	spun("white",Transform3D(Basis.IDENTITY,at),[Vector2(.062,-.001),Vector2(.078,-.006),Vector2(.084,0)],Color.WHITE,20)
	glow(Transform3D(Basis(Vector3.RIGHT,PI/2.),at-Vector3(0,.0015,0)),Vector2(.085,.085),Color(1.,.9,.74),2.2)
	if power<=0.:
		return
	var made := SpotLight3D.new()
	made.position = at-Vector3(0,.03,0)
	made.rotation_degrees.x = -90.
	made.spot_range = reach
	made.spot_angle = angle
	made.spot_angle_attenuation = .8
	made.light_energy = power
	made.light_color = Color(1.,.87,.69)
	made.light_size = .05
	made.shadow_enabled = shade
	add_child(made)

## 돔 감시 카메라
func dome(at: Vector3) -> void:
	var turn := Transform3D(Basis(Vector3.RIGHT,PI),at)
	spun("white",turn,[Vector2(.07,0),Vector2(.07,.03),Vector2(.058,.036)],Color.WHITE,20)
	var ball := []
	for k in range(7):
		ball.append(Vector2(cos(k/6.*PI/2.)*.055,.034+sin(k/6.*PI/2.)*.05))
	spun("dark",turn,ball,Color(.6,.6,.62),20)

## 벽 등: 놋쇠 받침에 젖빛 갓
func sconce(at: Transform3D,power := .5) -> void:
	plank("brass",at,Vector3(-.05,-.13,0),Vector3(.05,.13,.015))
	rod("brass",at*Vector3(0,-.06,.01),at*Vector3(0,-.06,.1),.008)
	var shade := at*Transform3D(Basis.IDENTITY,Vector3(0,-.07,.11))
	var cup := CylinderMesh.new()
	cup.top_radius = .075
	cup.bottom_radius = .05
	cup.height = .17
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(1.,.93,.8)
	paint.emission_enabled = true
	paint.emission = Color(1.,.8,.52)
	paint.emission_energy_multiplier = 1.3
	show_mesh(cup,paint,shade*Transform3D(Basis.IDENTITY,Vector3(0,.09,0)),false)
	lamp(at*Vector3(0,.1,.28),2.8,power,Color(1.,.82,.58))

## 벽에 붙이는 표지판. 줄마다 [글, 글자 높이, 위에서부터 자리]
func plate(at: Transform3D,size: Vector2,ground: Color,ink: Color,lines: Array) -> void:
	soft("paper",at,Vector3(-size.x*.5,-size.y*.5,0),Vector3(size.x*.5,size.y*.5,.018),.005,ground)
	for one: Array in lines:
		var said := words(one[0],at*Transform3D(Basis.IDENTITY,Vector3(0,size.y*.5-one[2],.0195)),one[1],ink)
		if one.size()>3:
			said.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			said.position = at*Vector3(-size.x*.5+one[3],size.y*.5-one[2],.0195)

## 비상구 등. 초록 바탕에 흰 글씨만 둔다.
func way_out(at: Transform3D) -> void:
	soft("white",at,Vector3(-.2,-.1,0),Vector3(.2,.1,.05),.008)
	glow(at*Transform3D(Basis.IDENTITY,Vector3(0,0,.052)),Vector2(.38,.18),Color(.05,.55,.3),1.1)
	var said := words("非常口",at*Transform3D(Basis.IDENTITY,Vector3(0,0,.054)),.085,Color(.95,1.,.96))
	said.shaded = false

func picture(at: Transform3D,size: Vector2,paint: Material) -> void:
	var h := size*.5
	for one: Array in [[-h.x-.04,-h.y-.04,h.x+.04,-h.y],[-h.x-.04,h.y,h.x+.04,h.y+.04],[-h.x-.04,-h.y,-h.x,h.y],[h.x,-h.y,h.x+.04,h.y]]:
		plank("veneer",at,Vector3(one[0],one[1],0),Vector3(one[2],one[3],.035))
	var flat := QuadMesh.new()
	flat.size = size
	show_mesh(flat,paint,at*Transform3D(Basis.IDENTITY,Vector3(0,0,.012)),false)

## 소화기 함
func extinguisher(at: Transform3D) -> void:
	soft("paper",at,Vector3(-.16,0,0),Vector3(.16,.78,.2),.012,Color(.72,.09,.07))
	plank("dark",at,Vector3(-.11,.14,.2),Vector3(.11,.62,.203))
	spun("glaze",at*Transform3D(Basis.IDENTITY,Vector3(0,.15,.13)),[Vector2(.0,0),Vector2(.07,0),Vector2(.07,.34),Vector2(.03,.41),Vector2(.02,.44)],Color(.8,.1,.07),16)
	var said := words("消火器",at*Transform3D(Basis.IDENTITY,Vector3(0,.7,.202)),.07,Color.WHITE)
	said.shaded = true
	lump(at,Vector3(-.16,0,0),Vector3(.16,.78,.2),"metal")

## 주름 잡힌 커튼. a 에서 b 까지 폭, 위에서 아래로.
func curtain(a: Vector3,b: Vector3,tall: float,tint: Color) -> void:
	var made := pot("cloth",(a+b)*.5)
	var way := (b-a).normalized()
	var out := way.cross(Vector3.UP)
	var count := int(a.distance_to(b)/.018)
	for i in range(count):
		var p := []
		var n := []
		for k: int in [i,i+1]:
			var s := k*.018
			var turn := s*TAU/.115
			p.append(a+way*s+out*(sin(turn)*.035+sin(s*9.)*.008))
			n.append((out-way*cos(turn)*1.6).normalized())
		var down := Vector3.DOWN*tall
		tri(made,tint,[p[0],p[1],p[1]+down],[n[0],n[1],n[1]])
		tri(made,tint,[p[0],p[1]+down,p[0]+down],[n[0],n[1],n[0]])
