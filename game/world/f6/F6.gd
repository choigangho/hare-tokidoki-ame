extends Node3D
## F6 survey model. Local plan in metres, +Y uphill at photo heading 013.
const EYE := 1.60
const STONE := "aaa190"
const PLASTER := "e7e1d4"
const CAP := "474a4b"
const WOOD := "984f40"
const PAVING := "71685d"
# Each cross section lists south edge, north edge, height. West to east.
const ROAD := [
	[-26.9,15.,-25.6,15.,1.76,"N276"],[-26.7,12.4,-25.35,12.6,1.65,"N276"],
	[-26.35,10.45,-25.,10.9,1.56,"N281"],[-25.8,9.,-24.48,9.55,1.48,"N281"],
	[-24.15,6.6,-23.2,7.27,1.37,"N281"],[-22.,4.15,-21.3,5.12,1.28,"N299"],
	[-18.6,1.87,-18.15,3.07,1.22,"N299"],[-15.,.45,-14.81,1.79,1.14,"N300"],
	[-11.,-.41,-10.91,.94,1.03,"N294"],[-8.,-.67,-7.95,.65,.84,"N294"],
	[-5.,-.96,-5.,.52,.51,"N287"],[-3.6,-.84,-3.6,.25,.31,"N287"],
	[-2.,-.77,-2.,.21,.11,"N287"],[-.906,-.82,-.906,.533,0.,"N288"],
	[.635,-1.10,.635,.341,0.,"N288"],[1.55,-.80,1.55,.284,0.,"N288"],
	[2.2,-.79,2.2,.02,-.096,"N288"],[3.5,-.85,3.5,-.018,-.29,"N291"],[6.,-.95,6.,-.06,-.72,"N291"],
	[8.,-1.01,8.,.01,-1.03,"N292"],[11.,-.86,11.,.31,-1.24,"N292"],
	[14.,.1,14.,1.53,-1.28,"N292"],[17.,1.35,17.,2.94,-1.31,"N292"]
]
# Local evidence is required even for temporary dimensions. Never fall back to
# another district's stairs. Steps, tread, rise, landing, source, confidence.
const FLIGHTS := {
	"stone":[13,.218,.125,1.32,"N288 H315 -25","fit"],
	"wood":[12,.187,.112,.85,"N288 H045 -25","fit"],
	"return":[24,.258,.163,1.25,"N288 H315 hidden turn","provisional"],
	"press":[7,.29,.169,1.2,"N281 H180 and N276 H135","provisional"],
	"lane":[9,.29,.173,1.45,"LN011 and N276","provisional"]
}
var lips := {}
var surfaces: Array[Dictionary] = []
var materials := {}
var cam: Camera3D
var foot := Vector2.ZERO
var level := 0.
var yaw := 315.
var pitch := -15.
var reviewing := false

func xyz(p: Vector2, h: float) -> Vector3:
	return Vector3(p.x,h,-p.y)

func mesh(shape: Mesh, paint: String, at: Vector3) -> MeshInstance3D:
	if not materials.has(paint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(paint)
		mat.roughness = .92
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		materials[paint] = mat
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = materials[paint]
	node.position = at
	add_child(node)
	return node

func block(at: Vector2, size: Vector2, bottom: float, top: float, paint: String, angle := 0.) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(size.x,top-bottom,size.y)
	mesh(box,paint,xyz(at,(bottom+top)*.5)).rotation.y = angle

func beam(a: Vector2,b: Vector2,z: float,h: float,w: float,paint: String) -> void:
	block((a+b)*.5,Vector2(a.distance_to(b),w),z,h,paint,(b-a).angle())

func rail(a: Vector2,b: Vector2,z: float,h: float,paint: String) -> void:
	var line := xyz(b,h)-xyz(a,z)
	var box := BoxMesh.new()
	box.size = Vector3(.032,.032,line.length())
	var node := mesh(box,paint,xyz(a,z)+line*.5)
	node.look_at(xyz(b,h))

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,paint: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [a,b,c,a,c,d]:
		tool.add_vertex(v)
	tool.generate_normals()
	mesh(tool.commit(),paint,Vector3.ZERO)

func strip(a: Vector2,b: Vector2,c: Vector2,d: Vector2,z: float,h: float,paint: String) -> void:
	# Render and walking share the same two triangles, including at turns.
	quad(xyz(a,z),xyz(b,z),xyz(c,h),xyz(d,h),paint)
	surfaces.append({"outline":PackedVector2Array([a,b,c,d]),"z":z,"h":h})

func wall(a: Vector2,b: Vector2,z: float,h: float,height: float,paint: String) -> void:
	var top := xyz(a,z+height)
	var end := xyz(b,h+height)
	quad(xyz(a,z-2.),xyz(b,h-2.),end,top,paint)
	rail(a,b,z+height,h+height,CAP)

func point(i: int, edge: int) -> Vector2:
	return Vector2(ROAD[i][edge],ROAD[i][edge+1])

func street() -> void:
	for i in [9,10]:
		var v := point(i,2)
		block(v+Vector2(.0,.55),Vector2(2.93,.65),-2.3,ROAD[i][4]+1.15,STONE)
	for i in ROAD.size()-1:
		var a := point(i,0)
		var b := point(i,2)
		var d := point(i+1,0)
		var c := point(i+1,2)
		var z: float = ROAD[i][4]
		var h: float = ROAD[i+1][4]
		strip(a,b,c,d,z,h,PAVING)
		var offset := (b-a).normalized()*.16
		quad(xyz(a,z+.004),xyz(a+offset,z+.004),xyz(d+offset,h+.004),xyz(d,h+.004),"544e47")
		if i!=2:
			wall(a,d,z,h,1.28 if i<17 else 1.66,"76878a" if i<8 else ("704d40" if i>=18 else "584e40"))
		if i<11 and i!=1:
			wall(b,c,z,h,1.02,STONE)
			quad(xyz(b,z+1.02),xyz(c,h+1.02),xyz(c,h+2.13),xyz(b,z+2.13),PLASTER)
			beam(b,c,maxf(z,h)+2.1,maxf(z,h)+2.18,.21,CAP)
		elif i==11:
			wall(b,c,z,h,1.13,STONE)
		elif i>=15:
			quad(xyz(b,z-2),xyz(c,h-2),xyz(c,1.37),xyz(b,1.37),STONE)
			quad(xyz(b,1.37),xyz(c,1.37),xyz(c+Vector2.DOWN*.85,1.37),xyz(b+Vector2.DOWN*.85,1.37),STONE)
	close_sample()

func close_sample() -> void:
	block(Vector2(-5.,0.),Vector2(80,55),-4,-2.4,"746b58")
	# End of the sample, continuing toward the brick bend.
	block(Vector2(18.2,3.4),Vector2(2,6),-3,3.6,"bcb9ac")
	block(Vector2(-26.2,16.),Vector2(5,1.8),0,4.5,PLASTER)

func flight(id: String,left: Vector2,right: Vector2,base: float,hand: int) -> Vector2:
	var data: Array = FLIGHTS[id]
	var count: int = data[0]
	var depth: float = data[1]
	var rise: float = data[2]
	var rest: float = data[3]
	var along := (right-left).normalized().orthogonal()*-1.
	var end := along*(depth*count)
	for i in count:
		var a := left+along*(i*depth)
		var b := right+along*(i*depth)
		var h := base+(i+1)*rise
		if i==0:
			lips[id] = []
		lips[id].append([xyz(a,h),xyz(b,h)])
		strip(a,b,b+along*depth,a+along*depth,h,h,"bcb6a9")
		quad(xyz(a,base-1),xyz(b,base-1),xyz(b,h),xyz(a,h),"827b71")
		for p: Vector2 in [a,b]:
			beam(p,p+along*depth,base-1,h+.07,.065,STONE)
	var top := base+count*rise
	strip(left+end,right+end,right+end+along*rest,left+end+along*rest,top,top,"bcb6a9")
	if hand!=0:
		var start := (left if hand<0 else right)+(right-left).normalized()*(-.075*hand)
		var color := PLASTER if id!="wood" else CAP
		rail(start,start+end,base+.79,top+.79,color)
		for i in range(0,count+1,3):
			var z := base+i*rise
			block(start+along*i*depth,Vector2(.036,.036),z,z+.8,color)
	return end

func fork() -> void:
	# Independent fits to H315 and H045, p-25.
	var l := Vector2(-.906,.533)
	var r := Vector2(-.555,1.614)
	var run := flight("stone",l,r,0,1)
	var up := (r-l).normalized()
	var turn := r+run
	var outer := turn+run.normalized()*float(FLIGHTS.stone[3])
	flight("return",outer,turn,1.625,1)
	var high := outer+up*7.45
	beam(outer-up*1.47,outer,-2,2.82,.16,PLASTER)
	wall(outer,high,1.625,6.24,1.17,PLASTER)
	beam(high,high-run.normalized()*1.45,3.,6.87,.18,PLASTER)
	wall(turn,turn+up*7.45,1.625,6.24,.42,STONE)
	wall(l-up*.27,outer-up*1.38,0,1.66,.14,STONE)
	rail(l-up*.27,outer-up*1.38,.19,1.95,PLASTER)
	for j in [1,2,3]:
		var post := point(9+j,0)
		block(post,Vector2(.075,.075),-1.,ROAD[9+j][4]+1.31,"47342a")
	# Narrow retaining bed between the west path and the stair.
	var side := l-up*.27
	quad(xyz(l,0),xyz(side,0),xyz(side,.20),xyz(l,.20),STONE)
	wall(point(12,2),point(13,2),.11,0.,.16,STONE)
	wall(side,side+run,0,1.625,.2,STONE)
	beam(side+run,outer-up*1.38,-2,1.68,.4,STONE)
	quad(xyz(side,.2),xyz(l,.2),xyz(l+run,1.825),xyz(side+run,1.825),"90855e")
	beam(side+run,outer-up*1.38,1.68,2.82,.12,PLASTER)
	beam(outer-up*1.47,outer,2.82,2.89,.19,CAP)
	beam(side+run,outer-up*1.38,2.82,2.89,.19,CAP)
	var a := Vector2(.635,.341)
	var b := Vector2(1.55,.284)
	var corner := Vector2(.55,1.46)
	strip(l,r,corner,a,0,0,PAVING)
	var porch := flight("wood",a,b,0,1)
	block(Vector2(-2.45,2.89),Vector2(1.,.62),-1,2.56,STONE)
	block(Vector2(-.41,4.4),Vector2(1.46,3.4),-2,2.66,PLASTER)
	for pair in [[turn,r],[r,corner],[corner,Vector2(.75,3.5)]]:
		beam(pair[0],pair[1],-1,2.20,.10,STONE)
		beam(pair[0],pair[1],2.20,2.72,.10,PLASTER)
		beam(pair[0],pair[1],2.72,2.77,.15,CAP)
	block(Vector2(.342,1.33),Vector2(.046,.046),0,2.18,PLASTER)
	# South-west corner and porch of the wooden house.
	var edge := b+Vector2(.09,0)
	beam(edge,edge+porch*1.5,-1,1.37,.16,STONE)
	block(Vector2(6.32,3.21),Vector2(9.36,5.64),-3,1.37,STONE)
	beam(Vector2(1.61,.32),Vector2(1.79,3.1),1.33,1.375,.18,PLASTER)
	block(Vector2(6.32,3.21),Vector2(9.36,5.64),1.37,5.78,WOOD)
	block(Vector2(6.32,3.21),Vector2(9.84,6.14),5.78,5.96,CAP)
	block(Vector2(1.60,1.41),Vector2(.09,1.76),2.11,3.04,"63747b")
	block(Vector2(1.6,1.41),Vector2(.12,1.88),2.,2.11,PLASTER)
	block(Vector2(1.15,3.5),Vector2(1.13,.18),1.31,4.61,"413b37")
	block(Vector2(1.13,3.03),Vector2(1.21,1.16),3.35,3.5,CAP)
	block(Vector2(1.60,1.41),Vector2(.1,1.88),3.04,3.11,PLASTER)
	block(Vector2(1.56,1.37),Vector2(.06,.046),2.10,3.06,PLASTER)
	block(Vector2(1.58,.43),Vector2(.07,.06),1.37,4.6,CAP)
	block(Vector2(6.8,.04),Vector2(.16,.16),-1.,6.,STONE)

func west() -> void:
	# Stone steps at the print works and the opposite entrance.
	var a := point(1,2)
	var b := point(2,2)
	flight("press",a,b,1.60,0)
	var step := (b-a).normalized().orthogonal()*-1.
	for p in [a,b]:
		wall(p,p+step*3.24,1.61,3.48,1.26,PLASTER)
	beam(a+step*3.23,b+step*3.23,1,5.7,.28,PLASTER)
	var l := point(3,0)
	var r := point(2,0)
	var run := flight("lane",l,r,1.50,0)
	for p in [l,r]:
		wall(p,p+run*1.55,1.48,3.9,1.12,STONE)
	beam(l+run*1.55,r+run*1.55,1,5.7,.18,PLASTER)
	block(Vector2(-20.,-.67),Vector2(12,4.6),-3,5.47,PLASTER,-.43)
	block(Vector2(-20.,-.67),Vector2(12.4,5.1),5.47,5.69,CAP,-.43)
	block(Vector2(-17.,8.),Vector2(7.,4.),0,6.,PLASTER,.38)
	block(Vector2(-10.,4.2),Vector2(7,4.),0,6.3,"c4bdb1")
	block(Vector2(-31.,4.),Vector2(6.,5.),0,7.,WOOD)

func grove() -> void:
	# Canopy volumes only, so the edge of the street remains legible.
	for i in range(8,20):
		if i==15 or i==16:
			continue
		var p := point(i,0)-Vector2(.0,1.32 if i>13 else 1.64)
		var h: float = ROAD[i][4]
		block(p,Vector2(.18,.18),h-2.,h+4.4,"59493a")
		for k in 2:
			var ball := SphereMesh.new()
			ball.radial_segments = 9
			ball.rings = 5
			var crown := mesh(ball,"55664b" if i%2 else "697951",xyz(p,h+4.55 if k else h+1.47))
			crown.scale = Vector3(5.8,3.9,3.8) if k else Vector3(4.2,2.3,2.52)

func floor_at(p: Vector2, current: float) -> float:
	var best := INF
	for s in surfaces:
		var v: PackedVector2Array = s.outline
		if not Geometry2D.is_point_in_polygon(p,v):
			continue
		var height: float = s.z
		if s.z!=s.h:
			var f: float
			if Geometry2D.point_is_inside_triangle(p,v[0],v[1],v[2]):
				f = (v[1]-v[0]).cross(p-v[0])/(v[1]-v[0]).cross(v[2]-v[0])
			else:
				f = 1.-(v[3]-v[2]).cross(p-v[2])/(v[3]-v[2]).cross(v[0]-v[2])
			height = lerpf(s.z,s.h,f)
		if absf(height-current)<minf(.23,absf(best-current)):
			best = height
	return best

func move_to(p: Vector2) -> bool:
	var h := floor_at(p,level)
	if not is_finite(h):
		return false
	for dir: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		if not is_finite(floor_at(p+dir*.135,h)):
			return false
	foot = p
	level = h
	return true

func pose() -> void:
	cam.position = xyz(foot,level+EYE)
	cam.rotation_degrees = Vector3(pitch,13.-yaw,0.)

func _physics_process(dt: float) -> void:
	if reviewing:
		return
	var dir := Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_W))-float(Input.is_key_pressed(KEY_S)))
	var step := dir.normalized().rotated(deg_to_rad(13.-yaw))*minf(.045,1.44*dt)
	if not step.is_zero_approx() and not move_to(foot+step):
		if is_zero_approx(step.x) or not move_to(foot+Vector2(step.x,0)):
			move_to(foot+Vector2(0,step.y))
	pose()

func _unhandled_input(event: InputEvent) -> void:
	if reviewing:
		return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw += event.relative.x*.12
		pitch = clampf(pitch-event.relative.y*.12,-85.,85.)
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed:
		if event.keycode==KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if event.keycode==KEY_R:
			foot = Vector2.ZERO
			level = 0.
			yaw = 315.
			pitch = -15.

func local_dimensions() -> bool:
	for section in ROAD:
		if section.size()!=6 or section[5] not in ["N276","N281","N287","N288","N291","N292","N294","N299","N300"]:
			return false
	for id in ["stone","wood","return","press","lane"]:
		if not FLIGHTS.has(id):
			return false
		var f: Array = FLIGHTS[id]
		if f.size()!=6 or str(f[4]).strip_edges().is_empty() or f[5] not in ["fit","provisional"]:
			return false
		for k in 4:
			if f[k]<=0:
				return false
	return true

func _ready() -> void:
	if not local_dimensions():
		push_error("F6 dimensions or local references missing")
		get_tree().quit(1)
		return
	cam = Camera3D.new()
	street()
	fork()
	west()
	grove()
	var light := DirectionalLight3D.new()
	light.shadow_enabled = true
	light.shadow_blur = 1.4
	light.directional_shadow_max_distance = 54.
	light.rotation_degrees = Vector3(-46,-79,0)
	add_child(light)
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color("d1e3eb")
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color("e6edff")
	cam.environment.ambient_light_energy = .72
	cam.near = .03
	add_child(cam)
	pose()
	var args := OS.get_cmdline_user_args()
	if args.has("--survey"):
		reviewing = true
		cam.fov = 90.
		for view in [[315,-25],[45,-25],[0,0],[90,0],[135,0],[270,0],[315,0],[45,0],[180,0],[225,0]]:
			yaw = view[0]
			pitch = view[1]
			pose()
			await RenderingServer.frame_post_draw
			var dest := "user://F6_%03d_%d.png" % view
			print(ProjectSettings.globalize_path(dest))
			get_viewport().get_texture().get_image().save_png(dest)
		for view in [[-3.95,2.26,30,1.625],[-5.,-.21,105,.51],[-9.,.0,281,.91],[-23.46,6.88,328,1.37],[-25.9,11.7,91,1.61],[4.,-.35,287,-.37]]:
			foot = Vector2(view[0],view[1])
			level = floor_at(foot,view[3])
			if not is_finite(level):
				push_error("No floor at %s" % foot)
				get_tree().quit(1)
				return
			pitch = -7
			yaw = view[2]
			pose()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://F6_walk_%d.png" % yaw)
		get_tree().quit()
	elif args.has("--check"):
		reviewing = true
		check_routes()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# Correspondences picked on the original 640 px views. This checks the fit,
# not the real-world scale (eye height is still an assumption).
func reprojection(id: String, heading: float, samples: Array) -> int:
	var view := Basis(Vector3.UP,deg_to_rad(13.-heading))*Basis(Vector3.RIGHT,deg_to_rad(-25.))
	var total := 0.
	var peak := 0.
	for sample in samples:
		for side in 2:
			var p: Vector3 = view.inverse()*(lips[id][sample[0]][side]-Vector3.UP*EYE)
			var pixel := Vector2(320,320)+Vector2(p.x,-p.y)*320./(-p.z)
			var delta := pixel.distance_to(Vector2(sample[1+2*side],sample[2+2*side]))
			total += delta
			peak = maxf(peak,delta)
	print("%s fit, mean %.2f px, max %.2f px" % [id,total/(2*samples.size()),peak])
	return int(peak>20.)

# Intersect both projected road edges with reference image rows, independently
# of the stair corners. Samples are approximate where foliage hides the paving.
func road_fit(heading: int, rows: Array) -> int:
	var view := Basis(Vector3.UP,deg_to_rad(13.-heading)).inverse()
	var peak := 0.
	for row in rows:
		var xs: Array[float] = []
		for side in [0,2]:
			var prev := Vector2.ZERO
			for i in ROAD.size():
				var p := view*xyz(point(i,side),ROAD[i][4]-EYE)
				if p.z>=0:
					prev = Vector2.ZERO
					continue
				var uv := Vector2(320,320)+Vector2(p.x,-p.y)*320./(-p.z)
				if prev!=Vector2.ZERO and minf(prev.y,uv.y)<=row[0] and row[0]<maxf(prev.y,uv.y):
					xs.append(lerpf(prev.x,uv.x,inverse_lerp(prev.y,uv.y,row[0])))
					break
				prev = uv
		if xs.size()!=2:
			return 1
		xs.sort()
		for k in 2:
			peak = maxf(peak,absf(xs[k]-row[k+1]))
	print("H%d road edge max %.2f px" % [heading,peak])
	return int(peak>22.)

func check_routes() -> void:
	var center: Array[Vector2] = []
	for i in ROAD.size():
		center.append((point(i,0)+point(i,2))*.5)
	center[0] = center[0].lerp(center[1],.2)
	center[-1] = center[-1].lerp(center[-2],.2)
	var routes := [center,[Vector2.ZERO,Vector2(-.73,1.07),Vector2(-4.05,2.15),Vector2(-1.91,8.69)],
		[Vector2.ZERO,Vector2(1.09,.31),Vector2(1.26,2.99)]]
	for i in [1,2]:
		var mid := center[i].lerp(center[i+1],.5)
		var edge := 2 if i==1 else 0
		var entry := (point(i,edge)+point(i+1,edge))*.5
		routes.append([mid,entry,entry+(entry-mid).normalized()*(2.8 if i==1 else 3.5)])
	var errors := reprojection("stone",315,[[0,315,495,514,457],[3,290,366,448,348],[6,273,277,407,268],[9,262,214,382,210],[12,252,166,363,167]])
	errors += reprojection("wood",45,[[0,415,615,550,500],[3,339,438,475,388],[6,290,330,416,305],[9,250,251,364,238],[11,232,209,339,204]])
	errors += road_fit(135,[[610,115,282],[540,126,249],[500,136,222]])
	errors += road_fit(270,[[610,248,455],[540,278,435],[500,292,427]])
	for route in routes:
		for direction in 2:
			foot = route[0]
			level = floor_at(foot,level)
			if direction==0:
				level = 1.74 if route==center else (1.56 if foot.x < -20 else 0.)
			for target in route:
				while foot.distance_to(target)>.001:
					if not move_to(foot.move_toward(target,.02)):
						push_error("Blocked %s at %s to %s" % [route[0],foot,target])
						errors += 1
						break
				if foot.distance_to(target)>.001:
					break
			route.reverse()
	print("F6 routes ",routes.size()," failures ",errors)
	get_tree().quit(1 if errors else 0)
