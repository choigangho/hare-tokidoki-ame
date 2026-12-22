class_name HareHill extends "res://world/buildings/Structure.gd"
## 전망길. 단을 가르는 선에서 높은 쪽으로 코를 두고 바깥 끝을 따라 난간을 잇는다.
const BayLane := preload("res://world/districts/hillside/BayLane.gd")
const LemonBend := preload("res://world/districts/hillside/LemonBend.gd")
const Boats := preload("res://world/districts/harbor/BoatWindow.gd")
const PianoFoot := preload("res://world/districts/hillside/PianoFoot.gd")
const QuayRise := preload("res://world/districts/west/QuayRise.gd")
const PortPass := preload("res://world/districts/harbor/PortPass.gd")
const FruitStand := preload("res://world/districts/shopping/FruitStand.gd")
var wash := preload("res://world/districts/school/SchoolWash.gd").new()
var school_plots := preload("res://world/districts/school/SchoolGarden.gd").new()
var bath_fence := preload("res://world/districts/shopping/BathFence.gd").new()
var harbor_turn := preload("res://world/districts/harbor/HarborTurn.gd").new()
var harbor_door := preload("res://world/districts/harbor/HarborDoor.gd").new()
var rain_row := preload("res://world/districts/hillside/RainRow.gd").new()
var orchard_trail := preload("res://world/districts/hillside/OrchardTrail.gd").new()
var farm_trees := PackedVector2Array()
var lemon_trees := PackedVector2Array()
var porch_paths: Dictionary = {}
var porch_pots := PackedVector3Array()
var hydrangea: ArrayMesh
const SummitRest := preload("res://world/districts/hillside/SummitRest.gd")
const RidgeDeck := preload("res://world/districts/hillside/RidgeDeck.gd")
var ridge_decks: Array[RidgeDeck] = []
var decks: Array[Dictionary] = []
var limits: Array[Rect2] = []
var book_steps: Node3D
var shops: Array[Node3D] = []
var landing_texture: Texture2D
var aggregate: Texture2D
var masonry: Material
var west_front: Transform3D
const Handrail := preload("res://world/roads/Handrail.gd")
var wood_top := Handrail.new(.88,.049,.047,.009)
var wood_bar := Handrail.new(.48,.024,.024,0.)
var sea_top := Handrail.new(.89,.052,.045,.008)
var sea_low := Handrail.new(.35,.022,.023,0.)
var sea_high := Handrail.new(.61,.022,.023,0.)
var curbs := SurfaceTool.new()
var rails: Array[PackedVector3Array] = []
var bay_house := PackedVector2Array()
var bay_shrubs := PackedVector3Array()
var tile_beds: Array = []
var thread_row := preload("res://world/districts/shopping/ThreadRow.gd").new()
const PassHouse := preload("res://world/districts/hillside/PassHouse.gd")
var pass_house: PassHouse
const HydrangeaHouse := preload("res://world/districts/hillside/HydrangeaHouse.gd")
var hydrangea_house: HydrangeaHouse
var lookout_walls: Array[Rect2] = []

func part_material(tint: String) -> Material:
	if tint=="ridge_stone" and masonry:
		return masonry
	if aggregate and tint in ["938e80","628080","758e89","537374","9d9586","817e74"]:
		var worn := ShaderMaterial.new()
		worn.shader = preload("res://shaders/Patina.gdshader")
		worn.set_shader_parameter("grain",aggregate)
		worn.set_shader_parameter("noise_tex",aggregate)
		worn.set_shader_parameter("paint",Color(tint))
		worn.set_shader_parameter("surface_type",3 if tint in ["938e80","9d9586","817e74"] else 4)
		return worn
	if tint=="west_landing" and landing_texture:
		var paving := ShaderMaterial.new()
		paving.shader = preload("res://shaders/Avenue.gdshader")
		paving.set_shader_parameter("paint",Color("a59c8c"))
		paving.set_shader_parameter("grain",landing_texture)
		return paving
	if tint=="west_landing":
		return super.part_material("a59c8c")
	if tint=="nosing":
		var strip := ShaderMaterial.new()
		strip.shader = preload("res://shaders/Nosing.gdshader")
		if aggregate:
			strip.set_shader_parameter("grain",aggregate)
		return strip
	return super.part_material(tint)

func build_neighbours(timber: Texture2D,cement: Texture2D) -> void:
	school_door_rail()
	var quay_shops := preload("res://world/districts/harbor/QuayShops.gd").new()
	add_child(quay_shops)
	quay_shops.build(timber)
	add_child(rain_row)
	rain_row.build(cement)
	orchard_corner()
	orchard_trail.bank(self,tile_beds)
	add_child(thread_row)
	thread_row.build_row(timber,cement,masonry,tile_beds)
	quay_steps()
	# B2345 측구를 비켜 꺾은 현관. 길과 만나는 아래 참은 열어 둔다.
	fence([[175.97,159.39,27.258],[175.97,160.245,27.258],
		[175.97,161.055,26.772],[175.97,161.865,26.286]],true)
	harbor_yard()
	harbor_turn.build(self)
	preload("res://world/districts/harbor/PortTerrace.gd").build(self)
	PortPass.build(self)
	var harbor_seat := preload("res://world/districts/harbor/HarborSeat.gd").new()
	add_child(harbor_seat)
	harbor_seat.build(timber)
	add_child(harbor_door)
	harbor_door.build(self)
	add_child(bath_fence)
	bath_fence.trellis()
	rails.append(PackedVector3Array(bath_fence.FORK))
	limits.append(Rect2(215.7,-132.5,6.6,4.8))

func build(concrete: Texture2D = null,timber: Texture2D = null,cement: Texture2D = null,ground := Callable(),rock: Texture2D = null,f6_only := false) -> void:
	aggregate = cement
	var file := "res://generated/hill.json"
	if not FileAccess.file_exists(file):
		push_warning("[town] 전망길 마감 자료 없음")
		return
	landing_texture = concrete
	curbs.begin(Mesh.PRIMITIVE_TRIANGLES)
	curbs.set_smooth_group(-1)
	if f6_only:
		# 사전 생성한 노드의 수명은 유지하되 원거리 형상 생성을 생략한다.
		for child in [rain_row,thread_row,harbor_door,bath_fence,school_plots,wash]:
			add_child(child)
	else:
		build_neighbours(timber,cement)
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string(file))
	join_landings(records)
	bay_parapet(BayLane.BRICK_START)
	tile_beds.append_array([["kaki",79.96,27.79,-65.,.98,1.24],["lemon",86.,26.84,-66.,1.08,.7],
		["shrub",79.,28.6,-67.,.88,2.],["shrub",80.,27.84,-66.,.84,1.],
		["ajisai",81.,27.4,-67.,.92,1.],["ajisai",82.,27.32,-67.,.67,2.5],
		["shrub",87.,27.26,-67.,.91,.54],["shrub",88.,26.96,-66.,.79,2.67]])
	var leaves := preload("res://world/nature/StepLeaves.gd").new()
	var extension: Array = []
	var turn: Array = []
	for record: Dictionary in records:
		if f6_only and record.lane not in ["bay_stairs","port_link","LN011_port","tile_pass"]:
			continue
		if record.lane=="ridge_link":
			var gable := preload("res://world/districts/hillside/RidgeGable.gd").new()
			add_child(gable)
			gable.build(timber,tile_beds)
		if record.lane=="LN136":
			inn_landing()
		if record.lane=="tile_pass":
			var tile_porch := preload("res://world/districts/hillside/TilePorch.gd").new()
			add_child(tile_porch)
			tile_porch.build(timber,cement)
			var arbor := preload("res://world/districts/hillside/TileArbor.gd").new()
			add_child(arbor)
			arbor.plant()
			preload("res://world/districts/hillside/TileFlight.gd").new().build(self,tile_beds)
			var inn := preload("res://world/districts/hillside/InnGate.gd").new()
			add_child(inn)
			var rim := inn.build(timber,record.rails[0][-1],tile_beds)
			var area := Rect2(Vector2(rim[0].x,rim[0].z),Vector2.ZERO)
			for point in rim:
				area = area.expand(Vector2(point.x,point.z))
			rails.append(rim)
			limits.append(area.grow(.35))
			tile_terraces(record.rails)
			tile_porch.corner(tile_beds)
		if record.lane=="bay_stairs":
			bay_garden(record.rails[1])
			bay_cut(record.rails[1])
			var lane := BayLane.new()
			add_child(lane)
			for edge in lane.build(tile_beds,part_material,ground):
				wall_boundary(edge)
			leaves.verge(lane.shade_frame(),ground)
			for at: Vector3 in lane.verge_leaves:
				leaves.deposit(at)
			for i in record.setback.size()-1:
				var xy: Array = record.setback[i]
				bay_house.append(Vector2(xy[0],xy[1]))
		if record.lane=="port_link":
			port_bank(record.bank)
		if record.has("port_crest"):
			var bank := preload("res://world/nature/BankPlants.gd").new()
			add_child(bank)
			bank.port_wall(record.port_crest)
			var coffee := preload("res://world/nature/BankPlants.gd").new()
			add_child(coffee)
			coffee.coffee_wall()
			preload("res://world/districts/harbor/Coffee.gd").bank(self)
		if record.has("porch_guard"):
			var guard := PackedVector3Array()
			var bounds := Rect2()
			for row: Array in record.porch_guard:
				var foot := Vector3(row[0],row[1],row[2])
				var at := Vector2(foot.x,foot.z)
				bounds = Rect2(at,Vector2.ZERO) if guard.is_empty() else bounds.expand(at)
				if not guard.is_empty():
					entry_rail(guard[-1],foot,guard.size()==1,true)
				guard.append(foot)
			rails.append(guard)
			limits.append(bounds.grow(.35))
		if record.has("school_edge"):
			extension = record.school_edge
			turn = record.get("school_corner",[])
		if record.has("orchard"):
			terraces(record.orchard)
		for data: Dictionary in record.get("shops",[]):
			var shop := preload("res://world/districts/shopping/Market.gd").new()
			add_child(shop)
			shop.timber = timber
			shop.build(data)
			shops.append(shop)
			if data.shop=="books":
				var stairs := preload("res://world/districts/shopping/BookSteps.gd").new()
				shop.add_child(stairs)
				stairs.stone = concrete
				stairs.build(shop.width)
				book_steps = stairs
		if record.has("quay"):
			var quay := preload("res://world/districts/harbor/Quay.gd").new()
			quay.name = "Quay"
			add_child(quay)
			quay.build(record.quay,timber,cement)
			var garden := preload("res://world/districts/harbor/HarborGarden.gd").new()
			add_child(garden)
			garden.build(concrete)
		if record.has("porch"):
			build_porch(record.porch,record.lane)
		if record.has("deck"):
			upper_entry(record.deck,record.lane)
		if ground.is_valid() and record.lane in ["LN040","west_loop","ridge_link","tile_pass","bay_stairs","upper_bend","piano_lane","north_loop","LN143","LN098","LN029","four_steps","east_climb","east_ridge","east_upper"]:
			leaves.scatter(record.lips,ground)
		if record.lane=="LN011":
			harbor_door.descent_finish(record.lips,aggregate)
		if record.lane=="LN134" and record.has("route"):
			preload("res://world/districts/west/LookoutBank.gd").corner(self,tile_beds)
		if record.lane=="LN074" and DisplayServer.get_name()!="headless":
			preload("res://world/districts/west/LookoutBank.gd").treads(self,record.lips,aggregate)
		for lip: Array in record.lips:
			if record.lane=="LN074" and lip[7]==1 and lip[1]>158.94:
				continue # 돌계단 코는 treads에서 함께 만든다.
			var a := Vector3(lip[0],lip[2],-lip[1])
			var b := Vector3(lip[3],lip[5],-lip[4])
			var slope := Vector3(lip[6],0,-lip[7])
			var offset := slope*0.052-Vector3.UP*0.009
			span(a+offset,b+offset,0.106,0.029,"nosing")
		for xy: Array in record.get("trunks",[]):
			if record.lane=="bath_path":
				lemon_trees.append(Vector2(xy[0],-xy[1]))
			else:
				farm_trees.append(Vector2(xy[0],-xy[1]))
		for points: Array in record.get("wall_rails",[]):
			bath_handrail(points)
		if record.lane=="north_rest":
			var pavilion := preload("res://world/districts/hillside/NorthRest.gd").new()
			add_child(pavilion)
			pavilion.build(timber,part_material("ridge_stone"),part_material("west_landing"),record.patio,record.rails)
		if record.lane=="west_loop":
			var ivy := preload("res://world/nature/BankPlants.gd").new()
			add_child(ivy)
			ivy.stair_bank(record.bank)
			if record.has("lower_rail"):
				fence(record.lower_rail,false,false,false,false,true)
				fence(record.door,false,false,false,false,false,[0,1])
				var shrine := preload("res://world/roads/Roadside.gd").new()
				add_child(shrine)
				shrine.build(timber,part_material("ridge_stone"),aggregate)
		if record.lane=="needle_lane":
			needle_handrail(record.lips)
			needle_garden()
		if record.lane=="twin_porch":
			twin_porch()
		if record.lane=="shop_walk":
			var storefront := preload("res://world/districts/hillside/SlopeShops.gd").new()
			add_child(storefront)
			storefront.build(timber)
		if record.lane=="upper_bend":
			var home := preload("res://world/buildings/RooftopHome.gd").new()
			add_child(home)
			home.build(timber)
			upper_screen(record.rails[0][record.gates[0][2]])
		if record.lane=="piano_lane":
			var yard := preload("res://world/districts/hillside/UpperGarden.gd").new()
			add_child(yard)
			yard.piano_yard(concrete,self,masonry)
			var school := preload("res://world/districts/hillside/PianoSchool.gd").new()
			add_child(school)
			school.build(timber)
			var foot := PianoFoot.new()
			add_child(foot)
			foot.build(timber,concrete,tile_beds)
			var boats := Boats.new()
			add_child(boats)
			boats.build(self,timber)
			fence(record.porch_rail,false,false,false,false,true)
		if record.lane=="north_loop":
			thread_row.tie(record.rails[4])
		if record.lane=="west_fork":
			# 삼거리 위 첫 돌계단 아래에서 경사로가 낮아지는 동쪽 모서리를 받친다.
			span(Vector3(47.77,83.671,-222.713),Vector3(50.31,83.671,-223.031),.392,1.816,"ridge_stone")
		if record.lane=="LN135":
			hydrangea_house = HydrangeaHouse.new()
			add_child(hydrangea_house)
			fence(hydrangea_house.entry_rail(timber,concrete,record.lips),false,false,false,false,true,[],true)
		if record.lane=="LN126":
			pass_house = PassHouse.new()
			add_child(pass_house)
			pass_house.build(timber)
			var tiles := preload("res://world/roads/ChannelTiles.gd").new()
			add_child(tiles)
			tiles.build(timber)
		if record.lane=="LN011_port":
			var bend := preload("res://world/districts/harbor/PressBend.gd").new()
			add_child(bend)
			wall_boundary(bend.build(part_material,tile_beds,timber))
			wall_boundary(bend.screen_edge)
			bend.worn_steps(aggregate)
		for points: Array in record.rails:
			if record.lane=="LN011_port" and points!=record.rails[-1]:
				# 아래 열세 단은 담이 난간 자리를 대신한다. 뒤쪽 여섯 단은 원래 난간을 쓴다.
				var edge := PackedVector3Array()
				for row: Array in points:
					edge.append(Vector3(row[0],row[2],-row[1]))
				wall_boundary(edge)
				continue
			if record.lane=="LN013" and points==record.rails[0]:
				harbor_door.bend_verge(self,points)
			if record.lane=="LN011" and points==record.rails[1]:
				harbor_door.passage_rail(self,points)
				continue
			if record.lane=="LN011" and points==record.rails[0]:
				harbor_door.connect_rail(self,points)
				continue
			if record.lane=="LN126":
				fence(points,false,false,false,false,true,[],true)
				continue
			if record.lane=="LN143":
				fence(points,false,false,false,false,true,[],true)
				lookout_bed()
				preload("res://world/districts/west/LookoutBank.gd").trail_verge(self,tile_beds,points)
				continue
			if (record.lane=="LN064" and points.size()==88) or (record.lane=="LN047" and points.size()>22 and absf(points[20][0]-89.256)<.02):
				orchard_trail.join_stairs(self,record,points,record.lane=="LN064")
				continue
			if record.lane=="LN041" and points==record.rails[3]:
				var yard := preload("res://world/districts/hillside/SummitYard.gd").new()
				add_child(yard)
				yard.build(timber,part_material("ridge_stone"),cement)
				fence(points.slice(0,8),false,false,false,false,true)
				fence(points.slice(8),false,false,false,false,true)
				continue
			if record.lane=="LN041" and points==record.rails[2]:
				var rest := SummitRest.new()
				add_child(rest)
				rest.build(timber,part_material("ridge_stone"))
				var sides := points.duplicate(true)
				sides[6][1] = 294.85
				sides[7][1] = 294.85
				# 확장한 세 변에 중간 기둥을 넣어 기존 난간 간격을 유지한다.
				for i in [7,6,5]:
					var a: Array = sides[i]
					var b: Array = sides[i+1]
					sides.insert(i+1,[(a[0]+b[0])*.5,(a[1]+b[1])*.5,47.4])
				fence(sides,false,false,false,false,true)
				continue
			if record.lane=="LN041" and points==record.rails[1]:
				# B2080의 문으로 돌아 들어가는 두 단 폭만 비운다.
				fence(points.slice(0,21),false,false,false,false,true)
				fence(points.slice(22),false,false,false,false,true)
				rise_entry()
				continue
			# 서쪽 층계참 양쪽을 LN041과 현관 다리로 연다.
			if record.lane=="four_steps" and points in [record.rails[4],record.rails[5]]:
				fence(points.slice(0,-1),false,false,false,false,true)
				continue
			if record.lane=="port_road":
				port_barrier(points)
				continue
			if record.lane=="bay_stairs" and points==record.rails[1]:
				var porch := preload("res://world/districts/hillside/BayEntry.gd").new()
				add_child(porch)
				if porch.connect_steps(self,points,timber):
					continue
				porch.free()
			if record.lane=="upper_bend" and points==record.rails[0]:
				preload("res://world/districts/hillside/EavesWalk.gd").route(self,points,record.gates[0])
				continue
			if record.lane=="upper_bend" and points!=record.rails[-1]:
				fence(points,false,false,false,false,true,record.gates[record.rails.find(points)])
				continue
			if record.lane=="piano_lane" and points==record.rails[0]:
				LemonBend.build(self,points,record.gate)
				continue
			fence(points,record.get("entry",false),record.lane in ["gym_bank","lemon_edge"],record.lane=="orchard_path",record.lane=="LN074",record.lane in ["LN040","west_loop","north_rest","ridge_link","tile_pass","bay_stairs","port_link","shop_walk","upper_bend","sea_bend","east_steps","east_climb","east_spur","east_ridge","east_upper","north_loop","LN029","LN098","LN041","four_steps"])
		if record.lane=="east_ridge":
			var ridge_seat := preload("res://world/districts/hillside/RidgeSeat.gd").new()
			add_child(ridge_seat)
			ridge_seat.build(timber)
			ridge_seat.decking(record.planks)
		if record.lane=="LN071":
			bath_sign(rails[-1])
		if record.lane=="B1966":
			preload("res://world/districts/west/LookoutBank.gd").plant(tile_beds)
			porch(record.lips[-1])
	var port_steps := preload("res://world/districts/harbor/PortSteps.gd").new()
	add_child(port_steps)
	wall_boundary(port_steps.build(concrete,rock))
	var annex := PackedVector3Array()
	for pt: Vector2 in [Vector2(.52,.62),Vector2(.52,1.39),Vector2(1.81,1.39),Vector2(3.11,1.45),Vector2(3.11,.62)]:
		annex.append(port_steps.transform*Vector3(pt.x,.32,pt.y))
	wall_boundary(annex)
	var garden_steps := preload("res://world/districts/harbor/GardenSteps.gd").new()
	add_child(garden_steps)
	garden_steps.build(part_material,rock,concrete)
	tile_beds.append(["kusu",89.26,29.91,-69.32,.93,1.8])
	for local: Vector3 in [Vector3(.769,1.78,.29),Vector3(.771,1.47,.15),Vector3(.775,1.98,.24)]:
		var at := garden_steps.transform*local
		tile_beds.append(["fern",at.x,at.y,at.z,.34,local.y*7.])
	leaves.rng.seed = 288
	if ground.is_valid():
		for j in 180:
			var x := leaves.rng.randf_range(90.3,98.4)
			var side := -1. if j%3==0 else 1.
			var z := -71.4-.134*(x-93.55)+side*leaves.rng.randf_range(.34,.68)
			var y: float = ground.call(Vector2(x,z))
			if is_finite(y) and absf(y-29.6)<.74:
				leaves.deposit(Vector3(x,y,z))
	for i in 87:
		var x := leaves.rng.randf_range(.51,garden_steps.END)
		var y := garden_steps.upper_height(x)
		var z := -garden_steps.TURN+leaves.rng.randf_range(.32,.46)*(-1 if i%3 else 1)
		leaves.deposit(garden_steps.transform*Vector3(x,y,z))
	for k in 38:
		var i: int = [0,2,3,6,10][k%5]
		var x := leaves.rng.randf_range(.16,.44)*(-1 if k%3 else 1)
		leaves.deposit(garden_steps.transform*Vector3(x,(i+1)*garden_steps.RISE,-i*garden_steps.RUN-leaves.rng.randf_range(.08,.19)))
	leaves.finish(self)
	if not f6_only:
		build_outskirts(concrete,ground,extension,turn)
	finish_hill()

func build_outskirts(concrete: Texture2D,ground: Callable,extension: Array,turn: Array) -> void:
	gym_lane()
	stationery_lane()
	east_bridges()
	var seat := preload("res://world/railway/TrainSeat.gd").new()
	add_child(seat)
	seat.build()
	add_child(school_plots)
	school_plots.build_garden()
	var side_yard := preload("res://world/districts/school/SchoolGarden.gd").new()
	add_child(side_yard)
	side_yard.build_side_yard()
	add_child(wash)
	wash.build_wash(concrete)
	school_store()
	school_bridge()
	school_garden()
	fan_window()
	ridge_entry()
	west_landing()
	# B2359.1 옆 옹벽의 높이가 같은 세 모서리를 갓돌로 잇는다.
	var elbow := Vector3(147.92,30.232,-121.02)
	var end := Vector3(148.63,30.232,-121.61)
	span(Vector3(147.25,30.232,-121.86),elbow,.39,.114,"a09a88")
	span(elbow,end,.47,.114,"a09a88")
	span(end,Vector3(149.36,30.232,-121.88),.39,.114,"a09a88")
	if ground.is_valid():
		orchard_trail.garden(self,ground)
	var tin := preload("res://world/districts/hillside/TinGarden.gd").new()
	add_child(tin)
	tin.build(concrete)
	curb_run(PackedVector3Array([Vector3(82.29,75.51,-199.32),Vector3(82.4,75.68,-199.86),
		Vector3(82.63,75.84,-200.34),Vector3(83.01,76.0,-200.71),Vector3(83.37,76.16,-201.03),
		Vector3(83.75,76.29,-201.38),Vector3(84.19,76.35,-201.74)]),false)
	# LN096의 창고 쪽 모서리에서 LN147의 낭떠러지와 위층 현관 다리까지 잇는다.
	fence([[83.24,199.21,75.53],[83.33,199.69,75.69],[83.4,199.98,75.83],
		[83.65,200.27,76.0],[83.92,200.57,76.16],[84.21,200.9,76.29],
		[84.55,201.15,76.35],[84.9,201.35,76.35],[85.36,201.45,76.26],
		[85.86,201.55,76.1],[86.78,201.91,75.96],[87.77,202.26,75.88],
		[88.44,203.02,75.92],[89.15,203.75,75.93],[89.85,204.48,75.92],
		[90.55,205.21,75.91],[91.25,205.95,75.85],[91.95,206.68,75.74],
		[92.57,207.27,75.6]])
	for west: bool in [true,false]:
		var deck := RidgeDeck.new()
		add_child(deck)
		deck.build(west,part_material("9d9586"))
		ridge_decks.append(deck)
	fence([[92.57,207.27,75.629],[93.62,206.72,75.629],[94.25,205.99,75.629],
		[94.91,205.215,75.629],[95.51,205.586,75.629]],true)
	fence([[92.6,207.97,75.629],[93.05,208.05,75.629],[94.14,207.57,75.629],
		[94.48,207.49,75.629],[94.52,207.125,75.629]],true)
	fence([[284.008,264.46,36.679],[285.14,265.19,36.679],[284.73,266.125,36.679],
		[284.3,267.27,36.58]],true)
	fence([[283.145,267.218,36.679],[283.005,266.61,36.679],[282.863,265.886,36.679]],true)
	lane_notices()
	school_rail(extension,turn)
	garden_wing(PackedVector3Array([Vector3(182.45,23.32,-153.97),Vector3(181.15,23.45,-154.2),
		Vector3(180.4,23.79,-154.4),Vector3(179.62,24.29,-154.56)]))
	garden_wing(PackedVector3Array([Vector3(185.82,23.14,-154.56),Vector3(187.18,23.17,-154.96),
		Vector3(188.5,23.29,-155.38),Vector3(190,23.48,-156),Vector3(191.5,23.52,-156.45),
		Vector3(193,23.58,-156.51),Vector3(194.5,23.55,-156.57),Vector3(196,23.49,-156.63),
		Vector3(197.5,23.44,-156.69),Vector3(199,23.4,-156.75),Vector3(200.5,23.4,-156.81),
		Vector3(202,23.41,-156.87)]))
	forest_gate()
	var stand := FruitStand.new()
	add_child(stand)
	stand.build()

func finish_hill() -> void:
	curbs.generate_normals()
	var stone := MeshInstance3D.new()
	stone.mesh = curbs.commit()
	stone.material_override = part_material("9d9586")
	add_child(stone)
	curbs = null
	wood_top.finish(self,part_material("725744"))
	wood_bar.finish(self,part_material("586561"))
	sea_top.finish(self,part_material("628080"))
	sea_low.finish(self,part_material("758e89"))
	sea_high.finish(self,part_material("758e89"))
	finish_parts()

# 붉은 기와 골목의 현관 양쪽. 각 난간의 진행 방향을 기준으로 바깥에 화단과 축대를 붙인다.
# LN136 중간. 계단 위로 튀던 B2346 옹벽 마구리를 물리고 그 뒤의 윗집 단을 받친다.
func inn_landing() -> void:
	var axis := Vector3(1,0,1).normalized()
	var frame := Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(118.,36.6,-109.07))
	# 꺾이는 모서리의 두께 없는 포장과 겹친 벽을 안쪽 한 장으로 덮는다.
	piece(frame*Vector3(-2.79,-.048,-1.241),Vector3(4.772,.135,1.317),"938e80",frame.basis)
	piece(frame*Vector3(-1.02,-.047,-2.007),Vector3(1.231,.133,.385),"938e80",frame.basis)
	piece(frame*Vector3(-.481,-1.14,-1.409),Vector3(.138,2.208,1.538),"ridge_stone",frame.basis)
	piece(frame*Vector3(-1.06,-.751,-.684),Vector3(1.259,1.44,.144),"ridge_stone",frame.basis)
	var edge := PackedVector3Array()
	for x: float in [-5.034,-3.92,-2.79,-1.66,-.532]:
		edge.append(frame*Vector3(x,.021,-.709))
	edge.append(frame*Vector3(-.532,.021,-2.093))
	landing_rail(edge)
	# 계단 반대쪽 본관 끝은 아래채 기와 위로 손잡이가 나오지 않도록 벽 쪽으로 꺾는다.
	var inn := Vector3(118.83,35.55,-104.22)
	var west := inn.direction_to(Vector3(112.6,35.55,-110.79))
	var other := Transform3D(Basis(west,Vector3.UP,west.cross(Vector3.UP)),inn)
	piece(other*Vector3(1.26,-.071,.508),Vector3(2.85,.168,1.07),"938e80",other.basis)
	piece(other*Vector3(1.26,-.79,.598),Vector3(2.821,1.481,.847),"ridge_stone",other.basis)
	landing_rail(other*PackedVector3Array([Vector3(.046,.014,.233),Vector3(.046,.014,.946),
		Vector3(1.26,.014,.946),Vector3(2.56,.014,.946)]))
	var vines := preload("res://world/nature/BankPlants.gd").new()
	add_child(vines)
	vines.transform = frame
	vines.leaves.rng.seed = 2346
	for j in 11:
		var x := -1.835+.11*j
		vines.tendril(vines,Vector3(x,.023,-.6),.44+.345*sin(j*.46)+.034*j,j*.71,true)
	vines.finish_bank()

func wall_boundary(edge: PackedVector3Array) -> void:
	var bounds := Rect2(Vector2(edge[0].x,edge[0].z),Vector2.ZERO)
	for p in edge:
		bounds = bounds.expand(Vector2(p.x,p.z))
	rails.append(edge)
	limits.append(bounds.grow(.35))

func landing_rail(edge: PackedVector3Array) -> void:
	var bounds := Rect2(Vector2(edge[0].x,edge[0].z),Vector2.ZERO)
	for i in range(1,edge.size()):
		entry_rail(edge[i-1],edge[i],i==1,true)
		bounds = bounds.expand(Vector2(edge[i].x,edge[i].z))
	rails.append(edge)
	limits.append(bounds.grow(.35))

func tile_terraces(lines: Array) -> void:
	var right: Array = lines[0]
	var left: Array = lines[1]
	var upper: Array = lines[2]
	for part: int in 3:
		var rail: Array = [right,left,upper][part]
		var rows: Array = []
		var first: int = [2,2,1][part]
		var last: int = [18,11,24][part]
		for i in range(first,last+1):
			var p: Array = rail[i]
			var a: Array = rail[maxi(0,i-1)]
			var b: Array = rail[mini(rail.size()-1,i+1)]
			var outer := Vector2(b[1]-a[1],a[0]-b[0]).normalized()*(1. if part==0 else -1.)
			var face := Vector2(p[0],p[1])+outer*.22
			var h: float = p[2]
			if part==0:
				h += .36
			elif part==1:
				h = 30.12+.097*i
			else:
				h = minf(35.75,32.55+.205*i)
			rows.append([face.x,face.y,h,outer.x,outer.y])
			if i%2==1 and (part!=1 or i<9):
				var site := face+outer*.43
				tile_beds.append(["ajisai" if (i+part)%5<2 else "shrub",site.x,h-.14,-site.y,.45+.11*sin(i*1.41),i*.93])
		if part>0:
			rows.reverse()
		port_bank(rows,4.2,true,.98)
	for side in 2:
		var rail: Array = right if side==0 else upper
		for i in range(22 if side==0 else 27,71 if side==0 else 51):
			var p: Array = rail[i]
			var b: Array = rail[i+1]
			var outer := Vector2(b[1]-p[1],p[0]-b[0]).normalized()*(1. if side==0 else -1.)
			var site := Vector2(p[0],p[1])+outer*(.46+.1*sin(1.6*i))
			if sin(i*.51+side)<-.34:
				continue
			var bush := i%3==0
			tile_beds.append(["shrub" if bush else "sedge",site.x,p[2]-.14,-site.y,.31 if bush else .68,i*2.1])

# 해협 계단 서쪽 절개지. 난간 접선을 따라 돌담을 세우고 갓돌은 계단보다 완만하게 잇는다.
func bay_cut(edge: Array) -> void:
	var rows: Array = []
	for i in range(edge.size()-2,0,-1):
		var rail: Array = edge[i]
		var h: float = rail[2]
		if h<13.18 or h>24.15:
			continue
		var a: Array = edge[i-1]
		var b: Array = edge[i+1]
		var into := Vector2(a[1]-b[1],b[0]-a[0]).normalized()
		var foot := Vector2(rail[0],rail[1])+into*.157
		var top := minf(24.02+maxf(0.,h-22.14)*.32,15.53+(h-13.36)*1.11)
		rows.append([foot.x,foot.y,top,into.x,into.y])
	if rows.size()<2:
		return
	# 아래쪽에서 기존 화단을 향해 접어 내려가고, 위쪽은 윗집 기초에 묻는다.
	rows.append([122.10,62.40,15.16,-.93,-.37])
	rows.append([122.25,61.92,14.52,-.95,-.31])
	rows.append([122.39,61.46,13.87,-.96,-.28])
	for i in range(1,rows.size(),3):
		var row: Array = rows[i]
		var inset := .49+.09*sin(i*2.2)
		bay_shrubs.append(Vector3(row[0]+inset*row[3],row[2]-.154,-row[1]-inset*row[4]))
	# 윗집 모서리에서 기존 블록담이 안으로 들어가는 구간의 기초.
	piece(Vector3(121.65,23.07,-76.04),Vector3(2.13,4.70,1.37),"ridge_stone",Basis(Vector3.UP,.40))
	piece(Vector3(122.44,24.41,-76.95),Vector3(1.43,2.32,1.43),"ridge_stone")
	piece(Vector3(122.44,25.615,-76.95),Vector3(1.50,.112,1.50),"938e80")
	piece(Vector3(122.37,24.88,-78.13),Vector3(1.24,1.39,1.48),"ridge_stone",Basis(Vector3.UP,-.32))
	var bed := Vector3(122.72,25.708,-76.62)
	piece(bed,Vector3(.74,.082,.67),"544633")
	for side: float in [-1.,1.]:
		piece(bed+Vector3(.37*side,0,0),Vector3(.048,.124,.71),"938e80")
		piece(bed+Vector3(0,0,.33*side),Vector3(.695,.124,.049),"938e80")
	bay_shrubs.append(Vector3(122.82,25.66,-76.67))
	port_bank(rows,4.3,true,1.61)
	bay_shrubs.append(Vector3(121.81,14.55,-62.09))
	bay_shrubs.append(Vector3(121.73,14.95,-62.36))
	var ivy := preload("res://world/nature/BankPlants.gd").new()
	add_child(ivy)
	ivy.stair_bank(rows)

# B1989의 낮은 층은 골목보다 2 m 아래다. 다리가 닿는 위층에 외짝 미닫이를 둔다.
# B1988 창 밑 삼각형 터. 도로와 나란한 화단의 아래 두 줄은 내리막으로 갈수록 드러난다.
func bay_garden(edge: Array) -> void:
	# 굽이 바깥쪽의 기단을 각 디딤 끝에서 이어 쌓는다.
	for i in range(1,edge.size()):
		var a: Array = edge[i-1]
		var b: Array = edge[i]
		if a[2]<11.5 or a[2]>15.4:
			continue
		var dir := Vector3(b[0]-a[0],0,a[1]-b[1]).normalized()
		var center := Vector3((a[0]+b[0])*.5,minf(a[2],b[2])-2.17,-(a[1]+b[1])*.5)
		piece(center+Vector3.UP.cross(dir)*.49,Vector3(1.3,3.84,.86),"ridge_stone",Basis.looking_at(dir))

	# 옛 지반 끝단이 계단보다 높아 아래에서 보이는 단면을 돌로 받친다.
	piece(Vector3(120.57,12.55,-62.64),Vector3(2.08,5.92,1.48),"ridge_stone")
	piece(Vector3(120.18,12.58,-63.59),Vector3(1.54,5.88,2.24),"ridge_stone",Basis(Vector3.UP,.55))
	# 층계참 바깥의 두 축대 사이를 메우고, 화단 끝은 내려가는 계단보다 낮춘다.
	for bed: Vector4 in [Vector4(122.53,61.45,12.97,1.88),Vector4(124.06,60.87,12.84,1.62),
			Vector4(125.39,60.76,12.39,1.12),Vector4(126.42,60.88,11.66,1.05)]:
		var top := Vector3(bed.x,bed.z,-bed.y)
		piece(top-Vector3.UP*2.7,Vector3(bed.w,5.4,1.68),"ridge_stone")
		piece(top,Vector3(bed.w,.09,1.67),"62513a")
		piece(top+Vector3.BACK*.82,Vector3(bed.w,.17,.15),"938e80")
	# 담의 한쪽 끝은 가게 뒤쪽, 다른 끝은 비탈집 기초에 묻는다.
	var court := PackedVector3Array([Vector3(148.66,4.77,-58.12),Vector3(148.46,4.77,-59.38),
		Vector3(148.70,4.77,-60.53),Vector3(149.22,4.77,-62.42)])
	var bend := PackedVector3Array([Vector3(150.96,4.52,-61.46),Vector3(150.98,4.72,-62.59),
		Vector3(150.79,4.83,-63.78),Vector3(149.44,5.12,-68.31),Vector3(149.05,5.26,-69.27),
		Vector3(148.41,5.36,-70.07),Vector3(147.33,5.38,-70.62),Vector3(145.22,5.42,-70.56)])
	for path: PackedVector3Array in [court,bend]:
		var border := PackedVector3Array([path[0]])
		var bounds := Rect2(Vector2(path[0].x,path[0].z),Vector2.ZERO)
		for i in range(1,path.size()):
			var a := path[i-1]
			var b := path[i]
			bounds = bounds.expand(Vector2(b.x,b.z))
			var sections := ceili(a.distance_to(b)/1.4)
			for j in range(1,sections+1):
				border.append(a.lerp(b,float(j)/sections))
			span(a-Vector3.UP*.95,b-Vector3.UP*.95,.23,1.93,"ridge_stone")
			span(a,b,.28,.081,"938e80")
			if path==court or i>=5:
				var count := ceili(a.distance_to(b)/.128)
				for j in count:
					var p := a.lerp(b,(j+.5)/count)
					var frame := Basis.looking_at(Vector3(b.x-a.x,0,b.z-a.z))
					piece(p+Vector3.UP*.352,Vector3(.049,.703,.102),"73513e",frame)
				for h: float in [.16,.59]:
					span(a+Vector3.UP*h,b+Vector3.UP*h,.069,.048,"523d32")
		rails.append(border)
		limits.append(bounds.grow(.35))
	piece(Vector3(147.48,4.04,-60.14),Vector3(2.03,1.19,3.66),"574636")
	piece(Vector3(148.04,4.04,-61.54),Vector3(1.47,1.22,1.53),"ridge_stone")
	piece(Vector3(147.66,4.26,-71.34),Vector3(2.16,1.98,1.59),"594939")

func school_garden() -> void:
	var bed := preload("res://world/nature/Glory.gd").new()
	add_child(bed)
	bed.position = Vector3(173.69,39.79,-230.71)
	bed.rotation.y = atan(.194)
	var brick := ["86604b","a47054","915b43","a96949","95634e"]
	bed.piece(Vector3(0,-.49,0),Vector3(2.79,.884,.702),"493931")
	for row in range(5):
		var y := -.063-.128*row
		for side: float in [-1,1]:
			var x := -1.42
			for j in range(11):
				var length := minf(.142 if row%2 and j==0 else .284,1.42-x)
				if length<.01:
					break
				bed.piece(Vector3(x+length*.5,y,side*.354),Vector3(length-.006,.123,.109),brick[(j*3+row*4)%5])
				x += length
			for j in range(3):
				bed.piece(Vector3(side*1.37,y,(j-1)*.201),Vector3(.104,.123,.196),brick[(j+row)%5])
	for j in range(9):
		porch_pots.append(bed.position+bed.basis*Vector3((j-4)*.32,0,.32))
	# 창살을 가리지 않도록 오른쪽 끝에 대나무 지지대를 엮는다.
	for x: float in [.55,.91,1.27]:
		bed.span(Vector3(x,-.08,-.15),Vector3(x,1.39,-.34),.027,.027,"98794e")
	for i in range(5):
		var y := .29+.245*i
		var z := -.137-y*.129
		bed.piece(Vector3(.91,y,z),Vector3(.95,.022,.022),"af905e")
		for x: float in [.55,.91,1.27]:
			bed.piece(Vector3(x,y,z-.019),Vector3(.034,.039,.055),"594637")
	bed.leaves.rng.seed = 1988
	for i in range(5):
		var x := .55+i*.18
		if i%2:
			bed.span(Vector3(x,-.05,-.14),Vector3(x,1.27,-.30),.006,.006,"c5b897")
		bed.climb(Vector3(x,-.046,-.135),[1.41,1.12,1.32,.83,1.21][i],.129,i)
	bed.finish_vines()
	bed.finish_parts()
	var plants := preload("res://world/buildings/Border.gd").new()
	plants.rng.seed = 1988
	for j in range(19):
		var root := Vector3(-1.22+j*.137,-.052,.124 if j%2 else -.093)
		var wide := j in [2,6,10,16]
		for i in range(36 if wide else 19):
			var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996+j)
			var depth := plants.rng.randf()
			var shade := Color("809641").lerp(Color("204f3a"),depth)
			plants.leaf(root,axis,(.44 if wide else .23)-.15*depth,.1+.23*depth,.067 if wide else .018,shade)
		if wide:
			for i in range(3):
				var start := plants.vertices.size()
				plants.flower(Vector3(.14*cos(i*2.1),.4+.09*sin(j+i),.13*sin(i*2.1)),Color("8594cf").lerp(Color("ebdaef"),plants.rng.randf()))
				for k in range(start,plants.vertices.size()):
					plants.vertices[k] += root
	# 벽돌 틈과 길섶의 잔풀
	for i in range(44):
		var x := plants.rng.randf_range(-1.23,1.34)
		var root := Vector3(x,-.28-.06*x,plants.rng.randf_range(.42,.56))
		for j in range(11):
			var axis := Vector3.RIGHT.rotated(Vector3.UP,j*2.39996+i)
			plants.leaf(root,axis,plants.rng.randf_range(.09,.27),plants.rng.randf_range(.04,.175),.012,Color("607734").lerp(Color("9ca552"),plants.rng.randf()))
	var leaves := MeshInstance3D.new()
	leaves.mesh = plants.mesh_from_faces(0.,.021,.62)
	leaves.visibility_range_end = 48.
	bed.add_child(leaves)

func school_bridge() -> void:
	var house := preload("res://world/buildings/Structure.gd").new()
	add_child(house)
	house.position = Vector3(171.1,39.74,-227.87)
	var front := Vector3(-.71188,0,-.7023).normalized()
	house.basis = Basis(Vector3.UP.cross(front),Vector3.UP,front)
	const DARK := "46352b"
	const WOOD := "825337"
	const METAL := "405653"
	house.piece(Vector3(1.195,1.09,.067),Vector3(2.25,2.2,.057),DARK)
	house.piece(Vector3(.65,.028,.147),Vector3(1.052,.056,.173),"999184")
	for x: float in [.145,1.159,2.25]:
		house.piece(Vector3(x,1.096,.122),Vector3(.085,2.192,.123),DARK)
	house.piece(Vector3(.65,1.303,.11),Vector3(.94,1.477,.031),"a7b8af")
	for i in range(12):
		var x := .222+i*.078
		house.piece(Vector3(x,1.3,.143),Vector3(.022,1.51,.038),WOOD)
		house.piece(Vector3(x,.319,.123),Vector3(.075,.462,.045),WOOD if i%3 else "70432e")
	for y: float in [.095,.56,.855,1.76,2.04]:
		house.piece(Vector3(.65,y,.142),Vector3(.943,.05,.044),WOOD)
	house.piece(Vector3(.243,1.02,.169),Vector3(.051,.206,.021),DARK)
	house.piece(Vector3(.243,1.02,.18),Vector3(.026,.154,.008),"b99c66")
	for i in range(13):
		house.piece(Vector3(1.244+i*.077,1.064,.115),Vector3(.074,2.111,.043),[WOOD,"70432e",DARK][i%3])
	# 빗물받이가 달린 녹청색 철판 차양. 바깥 끝은 난간 안쪽에 둔다.
	house.piece(Vector3(1.184,2.167,.159),Vector3(2.384,.133,.203),DARK)
	var tilt := Basis(Vector3.RIGHT,.17)
	house.piece(Vector3(1.194,2.264,.402),Vector3(2.502,.045,.835),METAL,tilt)
	for i in range(9):
		house.piece(Vector3(.002+i*.298,2.294,.406),Vector3(.017,.034,.83),"617c72",tilt)
	house.piece(Vector3(1.194,2.174,.817),Vector3(2.54,.073,.077),METAL)
	for x: float in [.14,2.245]:
		house.span(Vector3(x,2.233,.126),Vector3(x,2.128,.786),.064,.056,DARK)
		house.span(Vector3(x,1.878,.145),Vector3(x,2.15,.614),.049,.048,WOOD)
	# 물받이에서 창과 우편함 사이로 꺾어 아래층 배수로까지 내린다.
	house.piece(Vector3(2.39,2.111,.815),Vector3(.123,.117,.131),METAL)
	house.span(Vector3(2.39,2.075,.815),Vector3(2.596,1.782,.126),.061,.061,METAL)
	house.piece(Vector3(2.596,.129,.126),Vector3(.066,3.333,.066),METAL)
	for y: float in [-1.22,.643,1.732]:
		house.piece(Vector3(2.596,y,.089),Vector3(.101,.039,.178),"617c72")
	house.span(Vector3(2.596,-1.52,.126),Vector3(2.596,-1.61,.315),.066,.066,METAL)
	# 우수관 옆의 벽등. 낮에는 갓 안쪽의 젖빛 유리만 보인다.
	house.piece(Vector3(1.64,1.861,.235),Vector3(.071,.049,.218),METAL)
	house.piece(Vector3(1.64,1.838,.327),Vector3(.204,.056,.183),METAL)
	house.piece(Vector3(1.64,1.728,.327),Vector3(.137,.172,.126),"e2d5ab")
	house.piece(Vector3(1.64,1.638,.327),Vector3(.153,.025,.141),METAL)
	# 작은 우편함과 도자기 문패
	house.piece(Vector3(1.637,1.19,.211),Vector3(.369,.283,.151),"914537")
	house.piece(Vector3(1.637,1.344,.217),Vector3(.397,.044,.192),"ad5743")
	house.piece(Vector3(1.637,1.28,.291),Vector3(.295,.029,.014),DARK)
	house.piece(Vector3(1.637,1.16,.29),Vector3(.142,.048,.012),"d6c9a6")
	house.piece(Vector3(1.346,1.636,.157),Vector3(.086,.212,.034),"d6c9a6")
	# 위층 창의 덧살과 화분. 아래층의 처마선은 유지한다.
	for y: float in [1.478,2.19]:
		house.piece(Vector3(4.7,y,.102),Vector3(1.42,.067,.163),DARK)
	for x: float in [4.07,5.33]:
		house.piece(Vector3(x,1.83,.085),Vector3(.061,.697,.108),WOOD)
	window_garden(house.position+Vector3.UP*1.037,house.basis,4.7)
	house.finish_parts()
	# 다리 왼편의 짧은 난간은 학교 길 난간 끝과 만난다.
	fence([[170.191,227.246,39.74],[169.723,227.709,39.74],[169.58,228.18,39.96]])

# 세 갈래 계단에서 마주 보는 B2331의 위층 창. 가로대와 선반은 외벽에서 30 cm 안에 둔다.
func fan_window() -> void:
	var window := preload("res://world/buildings/Structure.gd").new()
	add_child(window)
	var side := Vector3(-.738922,0,.673791).normalized()
	window.basis = Basis(side,Vector3.UP,side.cross(Vector3.UP))
	window.position = Vector3(124.29,54.5,-173.63)-side*4.836
	for dx: float in [-.94,.94]:
		window.piece(Vector3(dx,1.28,.102),Vector3(.035,.04,.238),"454e49")
		window.span(Vector3(dx,1.11,.012),Vector3(dx,1.28,.197),.022,.018,"454e49")
	window.piece(Vector3(0,1.29,.17),Vector3(2.02,.042,.059),"584233")
	# 한쪽은 바람이 들도록 반쯤 걷어 올린다.
	for i in range(2):
		var x := -.456+i*.912
		var count := 17 if i==0 else 34
		var bottom := 1.26-count*.025
		for j in range(count):
			window.piece(Vector3(x,1.25-j*.025,.173),Vector3(.888,.021,.016),["bb955e","c3a271","ad8057"][(i+j*2)%3])
		for d: float in [-.377,0,.377]:
			window.piece(Vector3(x+d,(bottom+1.28)*.5,.183),Vector3(.012,1.28-bottom,.012),"584233")
		window.piece(Vector3(x,bottom,.178),Vector3(.902,.049,.049),"866040")
	for x: float in [-.79,-.21]:
		window.piece(Vector3(x,-.105,.141),Vector3(.033,.037,.287),"485555")
		window.span(Vector3(x,-.335,0),Vector3(x,-.12,.25),.022,.022,"485555")
	window.piece(Vector3(-.5,-.068,.145),Vector3(.86,.041,.288),"664837")
	for i in range(2):
		var pot := MeshInstance3D.new()
		pot.mesh = preload("res://world/buildings/Border.gd").new().build(i==0)
		pot.position = Vector3(-.682+.379*i,-.047,.152)
		pot.scale = Vector3.ONE*(.72 if i==0 else .53)
		pot.rotation.y = i*1.93
		pot.visibility_range_end = 52.
		window.add_child(pot)
	window.finish_parts()

# B1996의 나무살 창. 보행용 앞돌 바깥으로 물건을 내밀지 않는다.
func school_store() -> void:
	var store := preload("res://world/buildings/Shop.gd").new()
	add_child(store)
	store.position = Vector3(174.79193,28.05,-199.23792)
	var front := Vector3(.87806463,0,.4785421)
	store.basis = Basis(Vector3.UP.cross(front),Vector3.UP,front)
	store.load_type()
	# 기존 돌출 간판의 양쪽 면. 계단 위와 학교 쪽에서 모두 읽힌다.
	for side: int in [-1,1]:
		store.piece(Vector3(.30+.064*side,3.70,.34),Vector3(.014,1.09,.49),"405a4a")
		store.letter("御\n茶",Vector3(.30+.078*side,3.70,.34),.293,"f1e7c9",side*PI/2)
	const CEDAR := "79523b"
	const CORD := "574537"
	# 처마 밑에서 말아 올린 갈대발 두 폭. 높이가 달라 창살 사이로 실내 그늘이 남는다.
	for j in range(2):
		var x := 1.49+j*1.366
		var count := 26 if j==0 else 41
		var base := 2.27-count*.027
		for k in range(count):
			store.piece(Vector3(x,2.27-k*.027,.492),Vector3(1.318,.023,.018),["ba9059","ad804f","c49c66"][(k*7+j)%3])
		store.piece(Vector3(x,base,.49),Vector3(1.35,.047,.052),CEDAR)
		for dx: float in [-.59,-.3,0,.3,.59]:
			store.piece(Vector3(x+dx,(base+2.41)*.5,.507),Vector3(.009,2.41-base,.009),CORD)
	# 베란다 대신 창턱에 매단 작은 화분 상자.
	var garden := preload("res://world/buildings/Border.gd").new()
	garden.rng.seed = 188
	for x: float in [1.29,2.38]:
		for dx: float in [-.32,.32]:
			store.piece(Vector3(x+dx,.354,.429),Vector3(.038,.036,.35),CORD)
			store.span(Vector3(x+dx,.14,.29),Vector3(x+dx,.35,.551),.025,.026,CORD)
		store.piece(Vector3(x,.449,.443),Vector3(.962,.158,.234),CEDAR)
		store.piece(Vector3(x,.53,.443),Vector3(.913,.012,.201),"392f27")
		for j in range(7):
			var root := Vector3(x-.38+j*.126,.535,.444)
			var tall := garden.rng.randf_range(.13,.29)
			for k in range(13):
				var axis := Vector3.RIGHT.rotated(Vector3.UP,k*2.4+j)
				garden.leaf(root,axis,tall,garden.rng.randf_range(.06,.17),.031,Color("347251").lerp(Color("90a348"),garden.rng.randf()))
			if j%3==0:
				for k in range(7):
					var axis := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/7)
					garden.leaf(root+Vector3.UP*tall*.91,axis,.051,.046,.025,Color("ef8066"))
	var foliage := MeshInstance3D.new()
	foliage.mesh = garden.mesh_from_faces(.54,.015,.3)
	store.add_child(foliage)
	for xy: Vector2 in [Vector2(-3.14,1.12),Vector2(-2.65,1.17)]:
		var pot := MeshInstance3D.new()
		pot.mesh = preload("res://world/buildings/Border.gd").new().build(true)
		pot.scale = Vector3.ONE*(.98 if xy.x< -3. else .74)
		pot.rotation.y = xy.x*5.
		pot.position = Vector3(xy.x,-.411,xy.y)
		store.add_child(pot)
		porch_pots.append(pot.global_position)
	store.finish_parts()

# 두 계단 사이의 후미진 자리에 동네 게시판을 세운다. 현수막 대신 손으로 붙인 종이 세 장.
func lane_notices() -> void:
	var board := preload("res://world/buildings/Shop.gd").new()
	add_child(board)
	board.position = Vector3(172.54,27.65,-184.18)
	board.rotation.y = PI/2
	const WOOD := "725342"
	const EDGE := "4c3930"
	const SEA := "376264"
	const WHITE := "efe8d1"
	board.load_type()
	for side: float in [-.704,.704]:
		board.piece(Vector3(side,.83,0),Vector3(.078,1.89,.084),WOOD)
		board.piece(Vector3(side,.094,0),Vector3(.133,.302,.13),"88857b")
		board.piece(Vector3(side,1.715,.045),Vector3(.068,.053,.32),EDGE)
		board.span(Vector3(side,1.52,.034),Vector3(side,1.71,.185),.043,.04,WOOD)
	board.piece(Vector3(0,1.16,0),Vector3(1.36,.952,.052),SEA)
	for y: float in [.675,1.64]:
		board.piece(Vector3(0,y,.012),Vector3(1.516,.056,.099),EDGE)
	board.piece(Vector3(0,1.775,.036),Vector3(1.69,.045,.437),SEA,Basis(Vector3.RIGHT,.13))
	board.piece(Vector3(0,1.733,.25),Vector3(1.71,.049,.024),"284549")
	board.letter("坂 道 町 内 会",Vector3(0,1.524,.032),.075,WHITE)
	for i in range(3):
		var x := (i-1)*.402
		var y := 1.16-i*.019
		var turn := Basis(Vector3.BACK,[.043,-.028,.06][i])
		var paper := Vector3(x,y,.036)
		var ink: String = ["ac422f",SEA,"374c68"][i]
		board.piece(paper,Vector3(.341,.48,.009),[WHITE,"d6dfc4","e3ddcc"][i],turn)
		board.letter(["夏 祭 り","朝の清掃","風鈴市"][i],paper+Vector3(0,.159,.009),.051,ink)
		for side: float in [-.14,.14]:
			board.piece(paper+turn*Vector3(side,.216,.008),Vector3(.014,.014,.009),EDGE)
		for j in range(6):
			var line := paper+turn*Vector3(-.014,-.027*j-.046,.006)
			board.piece(line,Vector3(.236 if j%3 else .18,.007,.002),ink,turn)
		# 등롱, 잎, 풍경의 짧은 종이띠를 서로 다른 판화로 그린다.
		for j in range(3):
			var mark := paper+turn*Vector3((j-1)*.087,.042+.013*(j%2),.006)
			if i==0:
				board.piece(mark,Vector3(.055,.069,.002),ink,turn)
				for edge: float in [-.04,.04]:
					board.piece(mark+Vector3.UP*edge,Vector3(.034,.01,.002),EDGE,turn)
			elif i==1:
				for side: float in [-1,1]:
					board.piece(mark+Vector3(side*.014,0,0),Vector3(.022,.066,.002),ink,turn*Basis(Vector3.BACK,-side*.52))
			else:
				board.piece(mark+Vector3.UP*.031,Vector3(.053,.021,.002),ink,turn)
				board.piece(mark-Vector3.UP*.013,Vector3(.015,.059,.002),ink,turn*Basis(Vector3.BACK,-.23))
	board.finish_parts()
	for j in range(5):
		porch_pots.append(board.position+board.basis*Vector3((j-2)*.34,0,0))
	var bloom := preload("res://world/buildings/Border.gd").new().build(true)
	var leaves := preload("res://world/buildings/Border.gd").new()
	leaves.rng.seed = 301
	leaves.pot()
	for i in range(32):
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)
		leaves.leaf(Vector3.UP*.27,axis,leaves.rng.randf_range(.29,.72),leaves.rng.randf_range(.1,.32),.037,Color("567440").lerp(Color("86a349"),leaves.rng.randf()))
	var grass := leaves.mesh_from_faces()
	for p: Array in [[172.87,27.64,183.51,1.21],[173.36,27.64,183.49,.78],
			[173.76,27.64,183.48,.64],[172.87,27.67,184.83,.85],[173.27,27.67,184.87,.93]]:
		var pot := MeshInstance3D.new()
		pot.mesh = bloom if p[3]>.9 else grass
		pot.position = Vector3(p[0],p[1],-p[2])
		pot.scale = Vector3.ONE*float(p[3])
		pot.rotation.y = p[0]*3.1
		add_child(pot)
		porch_pots.append(pot.position)

# 관찰원 양쪽 문기둥과 낭떠러지 위의 청록색 울타리. 비탈 아래 차도와 높이가 다르다.
func garden_wing(path: PackedVector3Array) -> void:
	const STEEL := "44655d"
	const STONE := "938979"
	var bounds := Rect2(Vector2(path[0].x,path[0].z),Vector2.ZERO)
	var at := path[0]
	porch_pots.append(at)
	var frame := Basis(Vector3.UP,.197)
	for i in range(7):
		piece(at+Vector3.UP*(i*.19-.031),Vector3(.412,.185,.407),STONE if i%3 else "8a8071",frame)
	piece(at+Vector3.UP*.545,Vector3(.401,1.38,.4),"564e43",frame)
	piece(at+Vector3.UP*1.239,Vector3(.484,.093,.48),"b8af9e",frame)
	piece(at+Vector3.UP*.053,Vector3(.473,.21,.476),"777165",frame)
	# 남빛 도기판의 해바라기 표식
	piece(at+frame*Vector3(0,.925,.213),Vector3(.244,.244,.034),"304b55",frame)
	for i in range(8):
		var angle := TAU*i/8
		var petal := Vector3(cos(angle),sin(angle),0)*.066
		piece(at+frame*(Vector3(0,.925,.235)+petal),Vector3(.057,.023,.011),"edbc5b",frame*Basis(Vector3.BACK,angle))
	piece(at+frame*Vector3(0,.925,.237),Vector3(.049,.049,.017),"e8dcb7",frame*Basis(Vector3.BACK,.785))
	for i in range(1,path.size()):
		var p := path[i]
		var a := path[i-1]
		bounds = bounds.expand(Vector2(p.x,p.z))
		piece(p+Vector3.UP*.496,Vector3(.059,1.059,.059),STEEL)
		piece(p+Vector3.UP*1.035,Vector3(.078,.044,.078),"82958b")
		piece(p+Vector3.UP*.048,Vector3(.172,.285,.172),STONE)
		span(a-Vector3.UP*.056,p-Vector3.UP*.056,.142,.334,STONE)
		for y: float in [.214,.989]:
			span(a+Vector3.UP*y,p+Vector3.UP*y,.053,.053,STEEL)
		var bars := maxi(2,roundi(Vector2(p.x-a.x,p.z-a.z).length()/.137))
		for j in range(1,bars):
			var spot := a.lerp(p,float(j)/bars)
			piece(spot+Vector3.UP*.602,Vector3(.021,.773,.021),"597b6c")
	rails.append(path)
	limits.append(bounds.grow(.54))

# 학교 쪽 비탈 위 차도 가장자리에서 30 cm 안쪽. 두 번 접은 강판을 지주 사이로 잇는다.
func school_rail(extension: Array,turn: Array) -> void:
	var line := PackedVector3Array()
	var bounds := Rect2()
	var posts := [[178.39,27.,170],[178.31,27.13,172],[178.23,27.2,174],[178.14,27.21,176],
			[178.04,27.22,178],[177.95,27.29,180],[177.8,27.45,182],[177.18,27.65,184],
			[177.17,27.68,186],[177.24,27.67,188],[177.34,27.6,190],[177.49,27.55,192],
			[177.64,27.51,194],[177.78,27.47,196],[178.05,27.43,198]]
	posts.append_array(extension)
	for row: Array in turn+posts:
		line.append(Vector3(row[0],row[1],-row[2]))
	var barrier := preload("res://world/districts/school/SchoolBarrier.gd").new()
	add_child(barrier)
	var edge := barrier.build(line,turn.size(),aggregate)
	bounds = Rect2(Vector2(edge[0].x,edge[0].z),Vector2.ZERO)
	for p in edge:
		bounds = bounds.expand(Vector2(p.x,p.z))
	rails.append(edge)
	limits.append(bounds.grow(.46))

# 고갯마루에서 계단으로 내려가는 방향. 길 안쪽에서 손잡이 아래에 보이게 단다.
func bath_sign(path: PackedVector3Array) -> void:
	var board := preload("res://world/buildings/Shop.gd").new()
	add_child(board)
	var axis := path[-3]-path[-1]
	axis.y = 0
	axis = axis.normalized()
	board.basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	board.position = path[-1]+board.basis*Vector3(.437,.607,.129)
	const BLUE := "335b69"
	const WHITE := "f3e7c8"
	const RED := "b74931"
	board.piece(Vector3.ZERO,Vector3(.83,.326,.025),BLUE)
	board.piece(Vector3(0,0,.014),Vector3(.80,.296,.008),WHITE)
	for x: float in [-.33,.33]:
		var rise := x*.19
		board.piece(Vector3(x,rise-.037,-.036),Vector3(.045,.197,.055),BLUE)
		board.piece(Vector3(x,rise-.105,-.092),Vector3(.045,.056,.125),BLUE)
		for y: float in [-.123,.123]:
			board.piece(Vector3(x,y,.019),Vector3(.014,.014,.006),BLUE)
	board.piece(Vector3(.267,0,.02),Vector3(.201,.214,.006),RED)
	board.load_type()
	board.letter("ゆ",Vector3(.267,0,.027),.166,WHITE)
	board.letter("朝霧湯",Vector3(-.037,.008,.025),.117,BLUE)
	var tip := Vector3(-.358,-.059,.024)
	board.span(tip,Vector3(-.241,.059,.024),.009,.028,RED)
	board.piece(tip+Vector3(.044,0,0),Vector3(.112,.026,.009),RED)
	board.piece(tip+Vector3(0,.044,0),Vector3(.026,.112,.009),RED)
	board.finish_parts()

# 지도 끝 너머로 이어지는 임도. 차단기 양 끝은 도로 폭보다 조금 길게 잡는다.
func forest_gate() -> void:
	var gate := preload("res://world/buildings/Shop.gd").new()
	add_child(gate)
	gate.position = Vector3(73.46,103.45,-266.58)
	var across := Vector3(.92,0,-.41).normalized()
	gate.basis = Basis(across,Vector3.UP,across.cross(Vector3.UP))
	var path := PackedVector3Array()
	var bounds := Rect2(Vector2(gate.position.x,gate.position.z),Vector2.ZERO)
	for x: float in [-2.26,-.75,.75,2.26]:
		var foot := gate.position+across*x
		path.append(foot)
		bounds = bounds.expand(Vector2(foot.x,foot.z))
	rails.append(path)
	limits.append(bounds.grow(.35))
	const PAINT := "ddd8ba"
	const IRON := "514b41"
	const RED := "b84b32"
	for side: float in [-1,1]:
		var x := side*1.81
		gate.piece(Vector3(x,-.085,0),Vector3(.32,.39,.32),"858176")
		gate.piece(Vector3(x,.57,0),Vector3(.134,1.12,.134),IRON)
		gate.piece(Vector3(x,1.13,0),Vector3(.157,.034,.157),IRON)
		gate.piece(Vector3(x,.99,0),Vector3(.14,.083,.14),PAINT)
		for y: float in [.49,.87]:
			gate.piece(Vector3(x,y,.069),Vector3(.168,.13,.135),IRON)
			gate.piece(Vector3(x*.48,y,.121),Vector3(1.75,.082,.071),PAINT)
			for u: float in [.51,1.05,1.54]:
				gate.piece(Vector3(side*u,y,.121),Vector3(.225,.086,.074),RED)
		gate.span(Vector3(x*.94,.49,.121),Vector3(side*.22,.87,.121),.038,.044,PAINT)
		gate.piece(Vector3(.063*side,.68,.121),Vector3(.055,.46,.076),IRON)
	gate.piece(Vector3(0,.708,.18),Vector3(.92,.43,.038),IRON)
	gate.piece(Vector3(0,.708,.202),Vector3(.90,.41,.009),PAINT)
	gate.load_type()
	gate.letter("林 道",Vector3(0,.832,.212),.09,IRON)
	gate.letter("通行止",Vector3(0,.653,.212),.192,RED)
	gate.finish_parts()

# 학교 서쪽 B1995 현관 계단. 아홉 번째 단부터 벽이 시작되고 마지막 단은 문 앞에 닿는다.
# B2272의 아래층 바깥마당. 바다 쪽 석축 앞면과 윗돌, 난간은 양 끝점을 공유한다.
func harbor_yard() -> void:
	var a := Vector3(66.12,41.30,-114.29)
	var b := Vector3(71.38,41.30,-110.72)
	var axis := a.direction_to(b)
	var outward := axis.cross(Vector3.UP)
	var frame := Basis(axis,Vector3.UP,outward)
	var width := a.distance_to(b)
	piece((a+b)*.5-outward*.487-Vector3.UP*2.18,Vector3(width,4.32,1.28),"ridge_stone",frame)
	var edge := []
	for i in range(5):
		var foot := a.lerp(b,i/4.)
		edge.append([foot.x,-foot.z,foot.y])
	for i in range(10):
		var p := a.lerp(b,(i+.5)/10.)
		piece(p-outward*.51-Vector3.UP*.044,Vector3(width*.1-.005,.124,1.368),"938e80",frame)
	edge.append([71.875,111.47,41.30])
	edge.append([72.37,112.22,41.30])
	fence(edge,false,false,false,false,true)
	# 좁은 화단은 난간 바깥에 걸고 계단에서 꺾어 들어오는 자리를 비운다.
	var herb := preload("res://world/buildings/Border.gd").new().build(false,false)
	var flower := preload("res://world/buildings/Border.gd").new().build(true,false)
	for x: float in [2.97,4.06,5.48]:
		var center := a+axis*x+outward*.215+Vector3.UP*.365
		piece(center,Vector3(.924,.208,.266),"99674d",frame)
		piece(center+Vector3.UP*.105,Vector3(.974,.043,.301),"c5916e",frame)
		piece(center+Vector3.UP*.129,Vector3(.907,.012,.244),"503b2c",frame)
		for dx: float in [-.31,.31]:
			var mount := center+axis*dx
			piece(mount-Vector3.UP*.119,Vector3(.03,.032,.337),"537374",frame)
			piece(mount-outward*.178+Vector3.UP*.074,Vector3(.035,.418,.039),"537374",frame)
		for j in range(5):
			var plant := MeshInstance3D.new()
			plant.mesh = flower if j==1 or (j==3 and x>4.) else herb
			plant.position = center+Vector3.UP*.132+axis*(j-2)*.176
			plant.rotation.y = x+2.4*j
			plant.scale = Vector3.ONE*(.59+.16*sin(x*2.8+j))
			plant.visibility_range_end = 43.
			add_child(plant)

# 해안길 두 가게 앞. 마루 양 끝은 길 쪽으로 꺾어 계단과 연결한다.
func quay_steps() -> void:
	QuayRise.build(self)
	piece(Vector3(60.20,3.20,-26.394),Vector3(8.03,1.38,.105),"ridge_stone")
	piece(Vector3(60.20,3.94,-26.359),Vector3(8.044,.125,.135),"938e80")
	var pot := MeshInstance3D.new()
	pot.mesh = preload("res://world/buildings/Border.gd").new().build(true)
	pot.position = Vector3(60.55,4.006,-27.91)
	pot.scale = Vector3.ONE*.85
	add_child(pot)
	porch_pots.append(pot.position)
	var front := []
	for i in 7:
		front.append([lerpf(56.09,64.31,i/6.),26.49,4.006])
	fence(front,false,false,false,false,true)
	for at: Array in [[54.5,53.675,.19],[65.68,65.731,.163]]:
		var x: float = at[0]
		var line := [[at[1],27.98,4.006],[at[1],26.49,4.006]]
		if x<55.:
			line.append([x,26.49,4.006])
		for i in [2,5]:
			line.append([x,26.39-.32*(i-.5),4.006-i*at[2]])
		fence(line,true)

func school_door_rail() -> void:
	var run := Vector3(-.19333,0,-.18845)
	var side := run.normalized().cross(Vector3.UP)
	var frame := Basis.looking_at(run)
	var first := Vector3(179.253,27.607,-202.482)+side*.354+run*.5
	var stride := run+Vector3.UP*.1774
	var last := first+stride*16
	rails.append(PackedVector3Array([first,first+stride*4,first+stride*7,first+stride*9,first+stride*12,last]))
	limits.append(Rect2(Vector2(first.x,first.z),Vector2.ZERO).expand(Vector2(last.x,last.z)).grow(.35))
	var up := Vector3.UP*.855
	var paint := "475d59"
	span(first+up,last+up,.046,.048,paint)
	for i: int in [0,4,7]:
		var foot := first+i*stride
		piece(foot+up*.5,Vector3(.041,.866,.041),paint,frame)
		piece(foot+Vector3.UP*.017,Vector3(.091,.036,.094),"787972",frame)
	span(first+up*.51,first+stride*7+up*.51,.029,.029,paint)
	for i: int in [9,12,16]:
		var hook := first+i*stride+up
		var plate := hook+side*.112-Vector3.UP*.091
		piece(plate,Vector3(.041,.114,.085),paint,frame)
		span(plate,hook,.028,.028,paint)

# 목욕탕 맞은편 계단의 아래쪽은 옹벽 안쪽에 받침쇠로, 위쪽은 디딤판에 지주로 고정한다.
func needle_garden() -> void:
	# 윗집 돌담 위의 화분이 아래 참에서 올려다볼 때 하늘에 걸린다.
	var flower := HareBorder.new().build(true,false)
	var grass := HareBorder.new().build(false,false)
	for i in 2:
		var base := Vector3(349.41,19.424,-207.035) if i==0 else Vector3(351.29,19.337,-207.14)
		var axes := Basis(Vector3.UP,.138 if i==0 else .006)
		var clay := "a9664c" if i==0 else "b9ad91"
		piece(base+Vector3.UP*.057,Vector3(.92,.237,.292),clay,axes)
		piece(base+Vector3.UP*.161,Vector3(.978,.063,.337),clay,axes)
		piece(base+Vector3.UP*.195,Vector3(.903,.012,.274),"483b30",axes)
		for j in 4:
			var plant := MeshInstance3D.new()
			plant.mesh = flower if i==1 and j!=2 else grass
			plant.position = base+axes*Vector3((j-1.5)*.219,.19,.057*cos(3.*j))
			plant.rotation.y = i+j*1.713
			plant.scale = Vector3.ONE*(.8+.19*sin(j*2.+i))
			plant.visibility_range_end = 40.
			add_child(plant)

func needle_handrail(lips: Array) -> void:
	# 아래 14단의 남쪽 끝을 따라 손잡이를 달고 양 끝을 벽 쪽으로 돌린다.
	var first: Array = lips[-14]
	var last: Array = lips[-1]
	var a := Vector3(first[0],first[2],-first[1])
	var b := Vector3(last[0],last[2],-last[1])
	var step := (b-a)/13.
	a -= step
	var wall := Vector3(-step.z,0,step.x).normalized()
	a -= wall*.012
	b -= wall*.012
	var anchors := PackedVector3Array()
	limits.append(Rect2(Vector2(a.x,a.z),Vector2(b.x-a.x,b.z-a.z)).abs().grow(.35))
	var pipes := {"896044":[],"586462":[]}
	var delta := b-a
	var axis := Basis(Quaternion(Vector3.UP,delta.normalized()))
	var up := Vector3.UP*.86
	pipes["896044"].append(Transform3D(axis*Basis.from_scale(Vector3(.021,delta.length(),.021)),a.lerp(b,.5)+up))
	for i in 5:
		anchors.append(a.lerp(b,i*.25))
		var grip := anchors[-1]+up
		var end := i==0 or i==4
		var hook := grip if end else grip-Vector3.UP*.081
		var mount := hook+wall*.072
		span(hook,mount+wall*.028,.028,.028,"586462")
		if not end:
			piece(grip-Vector3.UP*.041,Vector3(.018,.082,.018),"586462")
		piece(mount,Vector3(.068,.089,.021),"586462",Basis.looking_at(wall))
		pipes["586462"].append(Transform3D(axis*Basis.from_scale(Vector3(.024,.045,.024)),grip))
	rails.append(anchors)
	finish_tubes(pipes)

func bath_handrail(points: Array) -> void:
	var path := PackedVector3Array()
	var bounds := Rect2()
	for row: Array in points:
		var foot := Vector3(row[0],row[2],-row[1])
		var xy := Vector2(foot.x,foot.z)
		bounds = Rect2(xy,Vector2.ZERO) if path.is_empty() else bounds.expand(xy)
		path.append(foot)
	rails.append(path)
	limits.append(bounds.grow(.35))
	var wall := Vector3.RIGHT*signf(path[0].x-196.8)
	var rise := Vector3.UP*.87
	for i in range(1,path.size()):
		span(path[i-1]+rise,path[i]+rise,.053,.049,"795743")
	for t: float in [.03,.72]:
		var hook := path[0].lerp(path[1],t)+rise
		var plate := hook+wall*.062-Vector3.UP*.129
		if t>.5:
			plate.y = 19.33
		piece(plate,Vector3(.021,.092,.066),"485854")
		span(plate,hook,.027,.029,"485854")
	for i in [2,3]:
		piece(path[i]+Vector3.UP*.431,Vector3(.042,.87,.042),"485854")
		piece(path[i]+Vector3.UP*.017,Vector3(.081,.037,.08),"706e62")
	span(path[2]+Vector3.UP*.47,path[3]+Vector3.UP*.47,.026,.028,"485854")

# 다른 계단과 만나는 층계참만 먼저 잇는다. 손잡이, 연석과 충돌이 같은 굽이를 쓴다.
func join_landings(records: Array) -> void:
	var runs := {}
	for record: Dictionary in records:
		if not record.rails.is_empty() and record.lane in ["LN058","LN003","LN124","LN141","LN095","LN138","LN040"]:
			runs[record.lane] = record.rails
	# 서쪽 능선 삼거리. 남쪽 끝은 아래 길 난간까지, 북쪽은 부채꼴 단 바깥을 돌아 흙둑까지.
	if runs.has("LN040") and runs.has("LN095"):
		var lower: Array = runs.LN040[0]
		var upper: Array = runs.LN040[1]
		lower.append(runs.LN095[0][-1])
		upper.append_array([[43.49,224.78,84.95],[43.42,225.27,85.115],[43.68,225.86,85.44],
			[44.06,226.39,85.44],[44.56,226.58,85.60],[45.72,226.99,85.77],
			[46.47,227.24,85.93],[47.19,227.62,86.25],[47.96,228.06,86.58]])
	# 양철집 앞 경사로에서 내려가는 계단까지. LN096 갈림길은 반대편에 남긴다.
	if runs.has("LN095") and runs.has("LN138"):
		var down: Array = runs.LN138[0]
		down.append_array([[82.27,195.08,74.44],[81.91,195.43,74.63],
			[81.52,195.74,74.81],[81.09,196.01,75.0],[80.59,196.24,75.19],[80.12,196.39,75.31]])
		down.append_array(runs.LN095.pop_front())
	# 북서쪽 50단과 정상 샛길은 양쪽의 첫 점이 마주 본다.
	if runs.has("LN058") and runs.get("LN003",[]).size()>=3:
		var steps: Array = runs.LN058[0]
		var spur: Array = runs.LN003.pop_at(2)
		# 바깥 모서리는 마지막 디딤판보다 한 단 높은 참 위에 놓인다.
		steps[0][2] = spur[0][2]
		steps.reverse()
		steps.append_array(spur)
	# 서쪽 전망터와 지붕 옆 굽이의 두 끝 기둥을 각각 한 모서리로 합친다.
	if runs.get("LN124",[]).size()>=4:
		var west: Array = runs.LN124.pop_at(3)
		west[-1] = [28.99,134.80,42.96]
		west.append_array(runs.LN124[1].slice(1))
		runs.LN124[1] = west
		# 전망터의 옛 길과 계단 사이에 높이 5cm의 마감판을 얹는다.
		for i in range(3):
			for j in range(3):
				piece(Vector3(27.04+i*.9,42.87,-134.17-j*.812),Vector3(.896,.128,.808),"west_landing")
	if runs.get("LN141",[]).size()>=5:
		var east: Array = runs.LN141.pop_at(4)
		east[-1] = [216.68,260.76,35.56]
		east.append_array(runs.LN141[2].slice(2))
		runs.LN141[2] = east

# 연석의 단면은 항상 수직이다. 평면에서 앞뒤 방향의 이등분선을 따라 양쪽 끝점을 공유한다.
func east_bridges() -> void:
	# 비탈 위쪽 빨래 마당을 지나, 아래층 지붕과 같은 높이의 길을 따라간다.
	fence([[312.88,189.45,19.39],[313.24,188.65,19.2],[313.66,187.73,19.07],
		[313.98,186.54,18.91],[314.23,185.58,18.82],[314.49,184.61,18.72],
		[314.74,183.65,18.61],[315,182.68,18.47],[315.26,181.72,18.37],[315.54,180.65,18.24]],false,true)
	fence([[313.75,180.07,18.25],[313.98,179.23,18.12],[314.34,178.29,17.93],
		[314.66,177.36,17.65],[315,176.4,17.39],[315.34,175.46,17.14],
		[315.66,174.53,16.95],[316,173.57,16.74],[316.34,172.63,16.57]],false,false,false,false,true)
	var path := [[317.63,168.3,16.25],[318.18,167.34,16.22],[318.86,166.96,16.22],
		[319.5,166.98,16.25],[320.9,167.62,16.35],[321.7,167.99,16.35],[322.45,168.35,16.31],[323.76,168.95,16.21]]
	var joins := [[[327.38,170.61,15.95],[328.67,171.22,15.84]],
		[[332.12,172.79,15.34],[333.5,173.43,15.21],[334.84,174.06,15.11],[335.75,174.47,15.02]],
		[[338.85,175.89,14.86],[339.55,176.21,14.84],[340.38,176.59,14.77],[341.65,177.18,14.57],[342.9,177.74,14.24]]]
	var doors: Array = JSON.parse_string(FileAccess.get_file_as_string("res://world/EastDoors.json"))
	for i in range(doors.size()):
		var row: Dictionary = doors[i]
		var door := Vector3(row.door[0],row.door[1],row.door[2])
		var front := Vector3(row.normal[0],0,row.normal[1])
		var axis := Vector3.UP.cross(front)
		for sign_x: float in [1.,-1.]:
			var u := sign_x*(float(row.half)-.074)
			var a := door+axis*u+front*.082
			var b := door+axis*u+front*(float(row.depth)+float(row.skew)*u+.104)
			b.y = float(row.street)+u*float(row.grade)
			var corner := [b.x,-b.z,b.y]
			if sign_x>0:
				path.append(corner)
				fence(path,false,false,false,false,true)
			else:
				path = [corner]
				path.append_array(joins[i])
			# 현관 쪽은 세로살을 넣고 상판 아래 보를 벽체까지 뻗는다.
			entry_rail(a,b,true,true)
			rails.append(PackedVector3Array([a,b]))
			limits.append(Rect2(Vector2(a.x,a.z),Vector2.ZERO).expand(Vector2(b.x,b.z)).grow(.35))
			span(a-Vector3.UP*.27-front*.17,b-Vector3.UP*.27,.125,.165,"575c57")
		var frame := Basis(axis,Vector3.UP,front)
		var eave := door+Vector3.UP*2.235+front*.405
		var roof := frame*Basis(Vector3.RIGHT,.12)
		var width := 2.03 if i!=2 else 1.63
		piece(eave,Vector3(width,.069,.89),"526465",roof)
		piece(eave+roof.z*.44,Vector3(width+.02,.094,.041),"394d4d",roof)
		for sign_x: float in [-1.,1.]:
			var anchor := door+axis*sign_x*(width*.5-.125)
			span(anchor+Vector3.UP*1.91,anchor+Vector3.UP*2.18+front*.665,.037,.052,"625349")
		piece(door+Vector3.UP*2.104+front*.113,Vector3(.35,.053,.16),"e2d9b9",frame)
	fence(path,false,false,false,false,true)

func stationery_lane() -> void:
	var along := Vector3(4.79,0,10.51).normalized()
	var front := along.cross(Vector3.UP)
	for x: float in [-2.39,-.117,3.08]:
		var points: Array = []
		var guard := x>0
		for i in range(8 if guard else 4):
			var u := minf(11.42,3.08+i*1.2) if guard else x
			var d := 1.17 if guard else 2.32-i*.91
			var level := 19.17 if guard else 19.025+.155*roundf(i*5./3.)
			var p := Vector3(285.14,level,-181.28)+along*u+front*d
			points.append([p.x,-p.z,p.y])
		fence(points,true)

func gym_lane() -> void:
	# LN059 입구는 비탈 쪽 모서리를 돌아서 낮은 세 단까지, 위 아홉 단은 집 반대쪽에만 둔다.
	fence([[242.62,154.65,14.76],[242.65,153.69,14.66],[242.76,153.33,14.62],
		[243.16,153.30,14.625],[244.36,153.30,14.625],[244.97,153.3,14.608],
		[245.85,153.75,14.61],[246.31,153.92,14.728],[246.65,154.07,14.838],
		[247.05,154.24,14.955],[247.65,154.48,14.994]])
	fence([[253.57,157.03,16.09],[253.99,157.21,16.30],[254.56,157.46,16.45],
		[255.15,157.72,16.61],[255.53,157.89,16.76],[255.91,158.05,16.92],
		[256.23,158.23,17.07],[256.51,158.4,17.23],[256.76,158.57,17.38],
		[257.01,158.78,17.54],[257.51,159.19,17.68],[257.98,159.54,17.77]])
	# 갈림길 콘크리트 판의 배수 홈과 좁은 쇠덮개.
	piece(Vector3(243.04,14.626,-152.66),Vector3(.186,.009,1.19),"323633")
	for i in range(28):
		piece(Vector3(243.04,14.633,-152.094-i*.042),Vector3(.183,.011,.018),"777972")
	for x: float in [242.949,243.131]:
		piece(Vector3(x,14.634,-152.66),Vector3(.014,.011,1.19),"696b63")

func curb_section(path: PackedVector3Array,i: int,roof_lane: bool,top_height: float) -> PackedVector3Array:
	var p := path[i]
	var a := Vector3.UP.cross(p-path[maxi(0,i-1)]).normalized()
	var b := Vector3.UP.cross(path[mini(i+1,path.size()-1)]-p).normalized()
	var across := (a+b).normalized()
	var edge := across*.076/maxf(.55,maxf(across.dot(a),across.dot(b)))
	var top := p+Vector3.UP*top_height
	var bottom := p-Vector3.UP*.235
	if roof_lane:
		var wing := maxf(1.-absf(p.z+165.94)/2.2,1.-absf(p.z+179.3)/2.6)
		bottom.y -= smoothstep(0.,.5,wing)*1.15
	return PackedVector3Array([top-edge,top+edge,bottom+edge,bottom-edge])

func curb_face(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	for point: Vector3 in [a,b,c,a,c,d]:
		curbs.add_vertex(point)

func curb_run(path: PackedVector3Array,roof_lane: bool,top_height:=.115,end_height: float = -1.) -> void:
	var prev := curb_section(path,0,roof_lane,top_height)
	curb_face(prev[3],prev[2],prev[1],prev[0])
	for i in range(1,path.size()):
		var h := top_height
		if end_height>=0.:
			h = lerpf(top_height,end_height,smoothstep(0.,float(path.size()-1),float(i)))
		var section := curb_section(path,i,roof_lane,h)
		for j in range(4):
			var k := (j+1)%4
			curb_face(prev[j],prev[k],section[k],section[j])
		prev = section
	curb_face(prev[0],prev[1],prev[2],prev[3])

func fence(points: Array,entry := false,bank := false,farm := false,roof_lane := false,sea := false,gate: Array = [],continuous_base := false) -> void:
	var path := PackedVector3Array()
	var bounds := Rect2()
	for row: Array in points:
		var foot := Vector3(row[0],row[2],-row[1])
		var p := Vector2(foot.x,foot.z)
		bounds = Rect2(p,Vector2.ZERO) if path.is_empty() else bounds.expand(p)
		path.append(foot)
	# 단마다 폭이 달라지는 곳은 지주를 단 밖으로 보내지 않는 범위에서 완만하게 잇는다.
	var source := path.duplicate()
	if not entry and not bank and not farm:
		for i in range(1,path.size()-1):
			var midpoint := (source[i-1]+source[i+1])*0.5
			path[i] += ((midpoint-source[i])*0.65).limit_length(0.058)
	# 난간이 없는 두 짝 문도 가운데 기둥에서 충돌선을 나눈다.
	if path.size()==2 and gate==[0,1] and not sea:
		path.insert(1,path[0].lerp(path[1],.5))
		gate = [0,2]
	rails.append(path)
	limits.append(bounds.grow(0.35))
	if sea:
		if not gate.is_empty():
			var start_index := 0
			for i in range(0,gate.size(),2):
				var begin := int(gate[i])
				var finish := int(gate[i+1])
				sea_fence(path.slice(start_index,begin+1))
				garden_gate(path[begin],path[finish])
				start_index = finish
			sea_fence(path.slice(start_index))
			return
		# B2093 문 앞은 사유지 경계를 유지하면서 난간 대신 닫힌 쪽문을 둔다.
		if bounds.has_point(Vector2(318.05,-300.19)):
			var first := -1
			for i in range(1,path.size()-1):
				if path[i].distance_to(Vector3(319.076,37.053,-300.284))<.08:
					first = i
				if first>=0 and path[i].distance_to(Vector3(317.015,36.995,-300.065))<.08:
					sea_fence(path.slice(0,first+1))
					garden_gate(path[first],path[i])
					sea_fence(path.slice(i))
					return
		sea_fence(path,continuous_base)
		return
	if farm:
		farm_fence(path)
		return
	if bank:
		bank_fence(path)
		return
	if entry:
		for i in range(1,path.size()):
			entry_rail(path[i-1],path[i],i==1)
		return
	# 첫 굽이의 현관은 닫힌 쪽문으로 잇는다. 충돌선은 난간과 같은 경로를 유지한다.
	if not gate.is_empty():
		var first := int(gate[0])
		var last_index := int(gate[1])
		if first>0:
			wood_rail(path.slice(0,first+1),roof_lane)
		garden_gate(path[first],path[last_index])
		if last_index<path.size()-1:
			wood_rail(path.slice(last_index),roof_lane)
		return
	wood_rail(path,roof_lane)

func wood_rail(path: PackedVector3Array,roof_lane: bool) -> void:
	if roof_lane and path[0].distance_squared_to(Vector3(147.16,37.12,-158.71))<.001:
		preload("res://world/districts/west/LookoutBank.gd").stair_wall(self,path,tile_beds)
	curb_run(path,roof_lane)
	wood_top.run(path)
	wood_bar.run(path)
	var since := 0.0
	var last := path[0]
	for i in range(path.size()):
		var foot := path[i]
		if i>0:
			since += foot.distance_to(last)
		var corner := false
		if i>0 and i+1<path.size() and since>.53 and foot.distance_to(path[-1])>.55:
			corner = last.direction_to(foot).dot(foot.direction_to(path[i+1]))<.82
		if i==0 or i==path.size()-1 or corner or (since>1.34 and foot.distance_to(path[-1])>0.68):
			piece(foot+Vector3.UP*0.376,Vector3(0.046,1.025,0.046),"4f5a57")
			piece(foot+Vector3.UP*0.152,Vector3(0.099,0.064,0.099),"535553")
			piece(foot+Vector3.UP*0.875,Vector3(0.064,0.059,0.064),"654e3e")
			since = 0.0
		last = foot

func garden_gate(a: Vector3,b: Vector3) -> void:
	var up := Vector3.UP
	var along := a.direction_to(b)
	var front := along.cross(up)
	span(a-up*.099,b-up*.099,.37,.298,"938e80")
	for h: float in [.22,.94]:
		span(a+up*h,b+up*h,.065,.061,"523e32")
	for j in range(22):
		var p := a.lerp(b,(j+.5)/22.)
		piece(p+up*.558,Vector3(.045,.796,.035),"78573c")
	for p: Vector3 in [a,a.lerp(b,.5),b]:
		piece(p+up*.496,Vector3(.097,1.052,.093),"523e32")
		piece(p+up*1.019,Vector3(.124,.042,.12),"454341")
	piece(a.lerp(b,.43)+up*.687-front*.053,Vector3(.042,.182,.041),"a79777")

# LN013의 마지막 기둥 뒤부터 LN047의 옆벽까지. 계단 바깥에 남은 날개를 두 높이의 석축으로 받친다.
const ORCHARD_BEDS := [Rect2(82.16,-128.26,.802,.855),Rect2(82.703,-127.41,.257,.536)]

func orchard_corner() -> void:
	for i in ORCHARD_BEDS.size():
		var box: Rect2 = ORCHARD_BEDS[i]
		var width := box.size.x
		var depth := box.size.y
		var h := 48.006 if i==0 else 47.464
		var top := Vector3(box.get_center().x,h,box.get_center().y)
		piece(top-Vector3.UP*1.39,Vector3(width,2.74,depth),"ridge_stone")
		piece(top,Vector3(width-.048,.059,depth-.048),"534332")
		for side: float in [-1.,1.]:
			piece(top+Vector3(0,.02,side*(depth-.071)*.5),Vector3(width+.018,.114,.084),"938e80")
			piece(top+Vector3(side*(width-.071)*.5,.02,0),Vector3(.084,.114,depth-.155),"938e80")
		var grass := HareBorder.new().build(false,false)
		var bloom := HareBorder.new().build(true,false)
		for j in (7 if i==0 else 3):
			var plant := MeshInstance3D.new()
			plant.mesh = bloom if j==0 or j==3 else grass
			plant.position = top+Vector3(cos(j*2.4)*width*.24,.019,sin(j*2.4)*depth*.28)
			plant.rotation.y = 1.33*j
			plant.scale = Vector3.ONE*(.78+.18*sin(j+1.))*(1. if i==0 else .61)
			plant.visibility_range_end = 38.
			add_child(plant)

# LN143 끝단과 층계참 사이의 삼각형 턱. 화단 아래는 낮은 쪽 포장까지 받친다.
func lookout_bed() -> void:
	# 아랫골목 난간이 내려가는 동안 참은 수평이다. 계단 쪽에서 보이는
	# 두 판의 톱니 모양 이음매를 수직 벽으로 닫고 끝 기둥을 받친다.
	for row: Vector3 in [Vector3(149.18,.39,158.13),Vector3(149.582,.414,157.963),
			Vector3(150.119,.66,157.856)]:
		var depth := row.z-157.532
		var middle := Vector3(row.x,36.509,-157.532-depth*.5)
		lookout_walls.append(Rect2(row.x-row.y*.5,-row.z,row.y,depth).grow(.18))
		piece(middle,Vector3(row.y,.961,depth),"938e80")
		piece(middle+Vector3.UP*.505,Vector3(row.y-.003,.079,depth+.025),"9d9586")
	var at := Vector3(148.67,37.848,-154.397)
	var axes := Basis(Vector3.UP,-.138)
	piece(at-Vector3.UP*.456,Vector3(1.15,.716,.69),"938e80",axes)
	piece(at-Vector3.UP*.071,Vector3(1.11,.089,.671),"534332",axes)
	for side: float in [-1.,1.]:
		piece(at+axes*Vector3(0,-.048,.315*side),Vector3(1.18,.132,.089),"9d9586",axes)
		piece(at+axes*Vector3(.542*side,-.048,0),Vector3(.094,.132,.544),"9d9586",axes)
	var grass := HareBorder.new().build(false,false)
	var flowers := HareBorder.new().build(true,false)
	for i in 5:
		var plant := MeshInstance3D.new()
		plant.mesh = flowers if i==1 or i==3 else grass
		plant.position = at+axes*Vector3((i-2)*.204,-.04,.107*cos(2.8*i))
		plant.rotation.y = i*1.713
		plant.scale = Vector3.ONE*(.86+.17*sin(i*2.))
		plant.visibility_range_end = 48.
		add_child(plant)
		for side: float in [-1.,1.]:
			porch_pots.append(at+axes*Vector3((i-2)*.225,-.446,.173*side))

# 바다를 향한 계단. 손잡이는 경사에 맞추고 지주는 수직으로 세운다.
func sea_fence(path: PackedVector3Array,continuous_base := false) -> void:
	if continuous_base:
		curb_run(path,false)
	sea_top.run(path)
	sea_low.run(path)
	sea_high.run(path)
	var up := Vector3.UP
	var since := 0.
	for i in range(path.size()):
		var foot := path[i]
		var end := i==0 or i==path.size()-1
		if i>0:
			var a := path[i-1]
			since += a.distance_to(foot)
			if not continuous_base:
				span(a-up*.104,foot-up*.104,.177,.367,"938e80")
		if end or (since>1.25 and foot.distance_to(path[-1])>.68):
			piece(foot+up*.455,Vector3(.057,.93,.057),"537374")
			piece(foot+up*.108,Vector3(.109,.08,.109),"66665c")
			piece(foot+up*.905,Vector3(.069,.032,.069),"85a29a")
			for h: float in [.35,.61]:
				piece(foot+up*h,Vector3(.066,.04,.066),"435f62")
			if i%3==0:
				piece(foot+up*.157,Vector3(.06,.022,.06),"88563a")
			if end:
				piece(foot+up*.774,Vector3(.062,.068,.062),"d6a14b")
			since = 0.

func bay_parapet(post: Vector3) -> void:
	# 철길 쪽 마지막 기둥부터 벽돌담과 낮은 담이 하나의 경계를 쓴다.
	var edge := PackedVector3Array([post])
	var corner_post := BayLane.BRICK_END
	for i in range(1,7):
		edge.append(post.lerp(corner_post,i/6.))
	edge.append_array(PackedVector3Array([Vector3(108.19,30.23,-74.59),Vector3(109.11,30.22,-75.01),
		Vector3(110.05,30.17,-75.44),
		Vector3(110.99,30.09,-75.90),Vector3(111.48,30.04,-76.21),
		Vector3(112.21,30.,-75.42)]))
	# 마지막 꺾임은 철제 계단참 아래다. 지지벽만 남기고 보행 경계는 난간으로 옮긴다.
	wall_boundary(edge.slice(0,-1))
	wall_boundary(preload("res://world/buildings/HighWindows.gd").boundary())
	# 철제 계단 앞에서는 아랫집 옆벽이 드러나도록 난간 밑으로 낮아진다.
	curb_run(edge.slice(6,-1),false,.72,.24)
	# 아래에서 보이는 도로 단면을 덮고 담 너머에 아랫집 외벽 배관을 잇는다.
	for i in range(1,edge.size()):
		var drop := Vector3.DOWN*1.74
		span(edge[i-1]+drop,edge[i]+drop,.13,3.22,"ridge_stone")
	var axis := Vector3(9.53,0,-8.57).normalized()
	var frame := Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	var corner := Vector3(109.41,30.,-72.95)
	# 집과 담 사이에 남은 좁은 흙자리. 창살 앞 쇠덮개는 비운다.
	var soil := corner+frame*Vector3(3.43,.048,-.62)
	piece(soil,Vector3(.52,.114,.72),"493c31",frame)
	for i in 4:
		var p := soil+frame*Vector3(.092*cos(i*3.),.026,.165*i-.248)
		tile_beds.append(["fern",p.x,p.y,p.z,.62+.14*sin(2.*i),i*2.3])
	var pipe := corner+frame*Vector3(1.52,0,-.105)
	var pipes := {}
	tube(pipes,pipe+Vector3.DOWN*1.08,.034,4.7,"758e89")
	for h: float in [-2.73,-1.12,.38,1.14]:
		tube(pipes,pipe+Vector3.UP*h,.045,.034,"537374")
		piece(pipe+frame*Vector3(0,h,.058),Vector3(.032,.04,.098),"537374",frame)
	span(pipe+Vector3.UP*1.245,pipe+frame*Vector3(0,1.245,.14),.067,.068,"758e89")
	finish_tubes(pipes,10)

# 체육관 아래 밭의 낮은 철제 난간. 반사판은 양 끝 기둥에서 길 쪽을 향한다.
# 차도와 바다 사이의 둥근 강관. 바깥쪽 곡선에 맞춰 연결부를 지주 중심에 둔다.
func port_barrier(points: Array) -> void:
	var path := PackedVector3Array()
	var pipes := {}
	var bounds := Rect2()
	for row: Array in points:
		var p := Vector3(row[0],row[2],-row[1])
		var flat := Vector2(p.x,p.z)
		bounds = Rect2(flat,Vector2.ZERO) if path.is_empty() else bounds.expand(flat)
		path.append(p)
	rails.append(path)
	limits.append(bounds.grow(.36))
	curb_run(path,false)
	const PAINT := "d4d1bf"
	const BAND := "a29883"
	const EDGE := "938e80"
	for i in range(path.size()):
		var p := path[i]
		var tip := i==0 or i==path.size()-1
		tube(pipes,p+Vector3.UP*.483,.045,.803,PAINT)
		tube(pipes,p+Vector3.UP*.133,.068,.052,EDGE)
		tube(pipes,p+Vector3.UP*.881,.048,.018,BAND)
		tube(pipes,p+Vector3.UP*.901,.042,.024,PAINT)
		for h: float in [.336,.588,.823]:
			tube(pipes,p+Vector3.UP*h,.049,.065,PAINT)
			if i==0:
				continue
			var a := path[i-1]
			var along := (p-a).normalized()
			var side := Vector3.UP.cross(along).normalized()
			var axes := Basis(side,along,side.cross(along))
			var radius := .026 if h>.8 else .018
			var dimensions := Vector3(radius,p.distance_to(a),radius)
			pipes[PAINT].append(Transform3D(axes*Basis.from_scale(dimensions),a.lerp(p,.5)+Vector3.UP*h))
		if tip or i%6==3:
			for h: float in [.725,.746]:
				tube(pipes,p+Vector3.UP*h,.046,.02,"d2943e")
			tube(pipes,p+Vector3.UP*.692,.046,.016,BAND)
	finish_tubes(pipes,10)

func bank_fence(path: PackedVector3Array) -> void:
	var up := Vector3.UP
	for i in range(path.size()):
		var foot := path[i]
		var end := i==0 or i==path.size()-1
		if i>0:
			var a := path[i-1]
			span(a-up*.135,foot-up*.135,.207,.406,"938e80")
			for h: float in [.295,.575,.855]:
				var size_m := .057 if h>.8 else .035
				span(a+up*h,foot+up*h,size_m,size_m,"cecbb7")
		piece(foot+up*.475,Vector3(.082,.86,.082),"c7c5b4")
		piece(foot+up*.091,Vector3(.143,.062,.143),"77776a")
		piece(foot+up*.907,Vector3(.088,.028,.088),"acae9f")
		if end:
			piece(foot+up*.767,Vector3(.088,.081,.088),"db9a38")
			piece(foot+up*.697,Vector3(.087,.023,.087),"635747")

# 과수원 바깥의 낮은 나무 울타리. 바다 쪽으로 열린 시야를 남긴다.
func farm_fence(path: PackedVector3Array) -> void:
	for i in range(path.size()):
		var p := path[i]
		var dir := p-path[i-1] if i>0 else path[1]-p
		dir.y = 0
		var axes := Basis.looking_at(dir)
		var h := .78+.035*sin(i*4.)
		piece(p+Vector3.UP*(h-.31)*.5,Vector3(.088,h+.31,.088),"725744",axes)
		piece(p+Vector3.UP*h,Vector3(.097,.024,.097),"9d8665",axes)
		if i==0:
			continue
		var prev := path[i-1]
		for y: float in [.26,.61]:
			var offset := Vector3.UP*y+axes.x*.048
			span(prev+offset,p+offset,.037,.093,"896849")

func blocked(at: Vector2,height: float) -> bool:
	const TREE := preload("res://world/districts/west/LookoutBank.gd").BANK_TREE
	if absf(height-TREE.y)<1.25 and at.distance_squared_to(Vector2(TREE.x,TREE.z))<.36*.36:
		return true
	if PianoFoot.AREA.has_point(at) and height<5. and PianoFoot.blocked(at):
		return true
	if absf(height-LemonBend.SEAT.y)<.6 and LemonBend.blocked(at):
		return true
	if Boats.AREA.has_point(at) and absf(height-Boats.ROOT.y)<1.1 and Boats.blocked(at):
		return true
	if absf(height-33.)<.6 and preload("res://world/districts/hillside/EavesWalk.gd").PLINTH.grow(.135).has_point(at):
		return true
	if absf(height-33.)<1. and at.distance_squared_to(Vector2(PortPass.TREE.x,PortPass.TREE.z))<.36*.36:
		return true
	if PortPass.AREA.has_point(at) and PortPass.blocked(at):
		return true
	if absf(at.x-60.8)<2.2 and absf(at.y+89.3)<1.9 and absf(height-33.6)<.8 and preload("res://world/districts/harbor/PortTerrace.gd").blocked(at):
		return true
	if absf(at.y+127.6)<1.6 and orchard_trail.edge_blocked(at):
		return true
	if absf(at.x-82.6)<.77 and absf(at.y+127.57)<1.:
		for bed: Rect2 in ORCHARD_BEDS:
			if bed.grow(.16).has_point(at):
				return true
	if absf(at.x-77.7)<5. and absf(at.y+117.5)<6. and harbor_door.blocked(at):
		return true
	if absf(at.x-70.84)<1.3 and preload("res://world/districts/harbor/HarborSeat.gd").blocked(at):
		return true
	if rain_row.blocked(at):
		return true
	if at.x< -8.8 and absf(at.y+288.57)<2.42 and preload("res://world/districts/hillside/NorthRest.gd").blocked(at):
		return true
	if absf(at.x-314.5)<9. and absf(at.y+282.5)<4.7 and thread_row.blocked(at):
		return true
	if absf(at.x-149.7)<1. and absf(at.y+157.8)<.6 and absf(height-36.7)<1.:
		for wall in lookout_walls:
			if wall.has_point(at):
				return true
	if QuayRise.AREA.has_point(at) and QuayRise.blocked(at,height):
		return true
	if at.x>270.84 and at.x<271.54 and at.y< -288.42 and at.y> -290.32:
		return true
	if at.x>273. and at.x<277. and SummitRest.blocked(at):
		return true
	if at.x<4. and at.x>0. and at.y< -156. and at.y> -163. and height>45.:
		var shop := west_front*Vector3(at.x,height,at.y)
		if shop.x>0 and shop.x<5.45 and shop.z>0. and shop.z<.59:
			return true
		if Vector2(shop.x-3.5,shop.z-.48).length_squared()<.39*.39:
			return true
	if at.x>5. and at.x<30. and at.y< -102. and at.y> -122. and preload("res://world/districts/hillside/SlopeShops.gd").blocked(at,height):
		return true
	if at.x>395 and preload("res://world/districts/hillside/RidgeSeat.gd").blocked(at):
		return true
	if at.x>349 and preload("res://world/railway/TrainSeat.gd").blocked(at):
		return true
	if preload("res://world/districts/hillside/TinGarden.gd").blocked(at) or preload("res://world/districts/harbor/HarborGarden.gd").blocked(at):
		return true
	if book_steps and book_steps.blocked(at):
		return true
	if at.x>181. and at.x<201. and at.y< -125. and at.y> -151.:
		for trunk in lemon_trees:
			if trunk.distance_squared_to(at)<.32*.32:
				return true
	for trunk in farm_trees:
		if trunk.distance_squared_to(at)<.32*.32:
			return true
	if wash.blocks(at) or school_plots.blocked(at) or FruitStand.blocks(at) or bath_fence.blocked(at,height):
		return true
	if at.y< -38 and at.y> -70 and ((at.x>260 and at.x<275) or (at.x>307 and at.x<322)):
		for shop in shops:
			var local := shop.to_local(Vector3(at.x,height,at.y))
			if absf(local.y)<1.5 and absf(local.x)<shop.width/2+0.23 and local.z> -0.03 and local.z<shop.depth+0.26:
				return true
	for k in range(limits.size()):
		if not limits[k].has_point(at):
			continue
		var line := rails[k]
		for i in range(1,line.size()):
			var a := line[i-1]
			var b := line[i]
			if absf(height-a.y)>1.25:
				continue
			var p := Geometry2D.get_closest_point_to_segment(at,Vector2(a.x,a.z),Vector2(b.x,b.z))
			if at.distance_squared_to(p)<0.29*0.29:
				return true
	return false

func porch(last: Array) -> void:
	# 현관 앞은 계단 폭보다 왼쪽으로 문 한 짝만큼 넓다. 디딤판 끝에서 벽까지 1.17 m.
	var inward := Vector3(last[6],0,-last[7]).normalized()
	var across := inward.cross(Vector3.UP)
	var deck := preload("res://world/buildings/Structure.gd").new()
	add_child(deck)
	deck.position = Vector3((last[0]+last[3])*0.5,last[2],-(last[1]+last[4])*0.5)+inward*1.17
	deck.basis = Basis(across,Vector3.UP,-inward)
	deck.piece(Vector3(-1.18,-0.108,0.436),Vector3(1.42,0.22,0.91),"9b9586")
	deck.piece(Vector3(-0.68,-0.044,0.903),Vector3(2.44,0.088,0.042),"b3ab99")
	for x: float in [-1.79,-0.56]:
		deck.span(Vector3(x,-0.93,0.01),Vector3(x,-0.19,0.76),0.086,0.092,"535553")
		deck.piece(Vector3(x,-0.27,0.41),Vector3(0.085,0.099,0.83),"4f5a57")
	for x: float in [-1.84,-0.51,0.455]:
		deck.piece(Vector3(x,0.46,0.85),Vector3(.045,.94,.045),"4f5a57")
		deck.piece(Vector3(x,.04,.85),Vector3(.09,.08,.09),"535553")
	deck.span(Vector3(.38,.88,1.17),Vector3(.455,.89,.85),.049,.047,"725744")
	for h: float in [.17,.89]:
		deck.span(Vector3(-1.84,h,.85),Vector3(-.51,h,.85),.044,.045,"4f5a57")
		for x: float in [-1.84,.455]:
			deck.span(Vector3(x,h,.85),Vector3(x,h,0),.044,.045,"4f5a57")
	for i in range(10):
		deck.piece(Vector3(-1.72+i*.12,.53,.85),Vector3(.017,.72,.017),"586561")
	# 2짝 나무 미닫이와 젖빛 유리, 낮은 우편함
	for i in range(2):
		var x := -.86+i*.744
		var z := .076+.021*i
		deck.piece(Vector3(x,.98,z),Vector3(.745,1.958,.027),"694b36")
		deck.piece(Vector3(x,1.114,z+.019),Vector3(.644,1.514,.014),"899792")
		for j in range(6):
			deck.piece(Vector3(x-.238+j*.095,1.105,z+.031),Vector3(.018,1.54,.021),"624532")
		for h: float in [.72,1.48]:
			deck.piece(Vector3(x,h,z+.027),Vector3(.686,.037,.022),"694b36")
		deck.piece(Vector3(x+(.334 if i==0 else -.334),.94,z+.035),Vector3(.024,.18,.025),"353e3f")
	deck.piece(Vector3(-1.568,1.023,.112),Vector3(.386,.319,.212),"913f30")
	deck.piece(Vector3(-1.568,1.19,.116),Vector3(.418,.042,.25),"73332c")
	deck.piece(Vector3(-1.568,1.115,.225),Vector3(.303,.035,.014),"353e3f")
	deck.piece(Vector3(-1.568,1.026,.225),Vector3(.121,.047,.014),"cdc1a2")
	# 차양과 양쪽 받침쇠
	deck.piece(Vector3(-.704,2.27,.574),Vector3(2.477,.079,1.22),"506866",Basis(Vector3.RIGHT,.115))
	deck.piece(Vector3(-.704,2.197,1.177),Vector3(2.506,.098,.046),"394744")
	for x: float in [-1.78,.36]:
		deck.span(Vector3(x,2.274,.01),Vector3(x,2.157,1.11),.05,.063,"4f5a57")
		deck.span(Vector3(x,1.812,.01),Vector3(x,2.182,.715),.036,.039,"4f5a57")
	deck.finish_parts()
	for i in range(2):
		var pot := MeshInstance3D.new()
		pot.mesh = preload("res://world/buildings/Border.gd").new().build(true)
		pot.position = Vector3(-1.57+i*.37,.014,.52+i*.055)
		pot.scale = Vector3.ONE*(1.02-i*.28)
		pot.rotation.y = i*2.4
		deck.add_child(pot)

func entry_rail(a: Vector3,b: Vector3,first: bool,pickets := false) -> void:
	var metal := "485854"
	for end: Vector3 in ([a,b] if first else [b]):
		piece(end+Vector3.UP*.425,Vector3(.045,.89,.045),metal)
		piece(end+Vector3.UP*.024,Vector3(.094,.055,.094),"706e62")
	span(a+Vector3.UP*.87,b+Vector3.UP*.87,.055,.047,"795743")
	if not pickets and absf(a.y-b.y)>.05:
		span(a+Vector3.UP*.55,b+Vector3.UP*.55,.028,.028,metal)
		return
	span(a+Vector3.UP*.126,b+Vector3.UP*.126,.033,.033,metal)
	var gaps := maxi(2,ceili(a.distance_to(b)/.12))
	for i in range(1,gaps):
		piece(a.lerp(b,float(i)/gaps)+Vector3.UP*.49,Vector3(.017,.74,.017),metal)

func upper_entry(data: Dictionary,lane: String) -> void:
	var at := Vector3(data.at[0],data.at[1]+.012,data.at[2])
	var out := Vector3(data.front[0],0,data.front[2]).normalized()
	var side := Vector3.UP.cross(out)
	var frame := Basis(side,Vector3.UP,out)
	var left := float(data.left)
	var right := float(data.right)
	var depth := float(data.depth)
	var center := at+side*((left+right)*.5)+out*((depth-.04)*.5)
	piece(center-Vector3.UP*.076,Vector3(right-left,.152,depth+.04),"aaa295",frame)
	piece(center+out*((depth+.04)*.5)-Vector3.UP*.032,Vector3(right-left,.058,.021),"c4baaa",frame)
	# 아래 골목 머리 위를 비워 둔 채 벽에 고정한 받침보를 댄다.
	for x: float in [left+.19,right-.19]:
		piece(at+side*x+out*(depth*.43)-Vector3.UP*.205,Vector3(.095,.11,depth*.91),"535553",frame)
	data.origin = at
	data.axis = frame
	data.lane = lane
	decks.append(data)

const RISE_DOOR := Vector3(279.4469,40.318,-276.50793)
const RISE_AXIS := Vector3(-.555256,0,-.83168)

func rise_entry() -> void:
	var frame := Basis(RISE_AXIS,Vector3.UP,RISE_AXIS.cross(Vector3.UP))
	var front := frame.z
	var border := Basis(frame.x+.091*front,Vector3.UP,front)
	piece(RISE_DOOR+frame*Vector3(.224,-.18,.353),Vector3(1.854,.32,.845),"9d9586",border)
	for i in 6:
		for j in 3:
			var x := -.548+i*.309
			var d := .776+.091*x
			piece(RISE_DOOR+frame*Vector3(x,-.012,d-.13-(2-j)*.26),Vector3(.304,.024,.256),"a69a8a" if (i+j)%3 else "9a8d7d",border)
	var flower := MeshInstance3D.new()
	flower.mesh = preload("res://world/buildings/Border.gd").new().build(true)
	add_child(flower)
	flower.position = RISE_DOOR+frame*Vector3(-.516,0,.294)
	flower.scale = Vector3.ONE*.74
	flower.visibility_range_end = 42.
	# 아래 굽이의 삼각형 흙띠는 짧은 돌담으로 받친다.
	span(Vector3(281.47,36.42,-269.70),Vector3(282.55,36.42,-269.41),.26,1.62,"ridge_stone")
	span(Vector3(281.47,37.239,-269.70),Vector3(282.55,37.239,-269.41),.275,.068,"9d9586")

func upper_floor(flat: Vector2,feet: float,ground: float) -> float:
	if flat.x>281.22 and flat.x<282.8 and flat.y< -269.1 and flat.y> -270.:
		var cap := Geometry2D.get_closest_point_to_segment(flat,Vector2(281.47,-269.70),Vector2(282.55,-269.41))
		if cap.distance_squared_to(flat)<.31*.31:
			return -INF
	if absf(flat.x-RISE_DOOR.x)<1.6 and absf(flat.y-RISE_DOOR.z)<1.6:
		var delta := Vector3(flat.x,0,flat.y)-RISE_DOOR
		var x := delta.dot(RISE_AXIS)
		var d := delta.dot(RISE_AXIS.cross(Vector3.UP))
		if x>=-.70 and x<1.15 and d>=0 and d<.776+.091*x:
			if x<-.13 or x>.97 or d<.34:
				return -INF
			return RISE_DOOR.y
		# 난간이 끊긴 입구에서만 침식된 보행 격자를 두 디딤판의 실제 높이로 복구한다.
		if x>.15 and x<.72 and d>.76 and d<1.12 and not is_finite(ground):
			return 40.27 if x>.4 else 40.087
	for porch in ridge_decks:
		ground = porch.floor_at(flat,feet,ground)
	for deck: Dictionary in decks:
		var origin: Vector3 = deck.origin
		if absf(feet-origin.y)>.30001 or absf(flat.x-origin.x)>2.5 or absf(flat.y-origin.z)>2.5:
			continue
		var frame: Basis = deck.axis
		var local := (Vector3(flat.x,origin.y,flat.y)-origin)*frame
		if local.z>=.32 and local.z<=deck.depth and local.x>=deck.left and local.x<=deck.right:
			return origin.y
	return ground

func west_landing() -> void:
	# LN097 부채꼴 단 바깥과 LN146을 잇는 옆벽. 동쪽 모서리의 긴 틈은 작은 화단으로 닫는다.
	fence([[5.45,154.69,43.89],[5.38,155.19,44.07],[5.26,155.64,44.25],
		[5.17,156.06,44.41],[5.12,156.52,44.61],[5.1,156.98,44.87],
		[5.1,157.4,45.16],[5.1,157.87,45.61],[5.72,157.89,45.72],[6.26,157.92,45.79]])
	piece(Vector3(5.755,44.95,-157.38),Vector3(1.22,1.91,.84),"ridge_stone")
	piece(Vector3(5.755,45.908,-157.38),Vector3(1.24,.062,.86),"9d9586")
	piece(Vector3(5.755,45.943,-157.38),Vector3(1.06,.018,.69),"574938")
	for i in range(3):
		var bloom := MeshInstance3D.new()
		bloom.mesh = preload("res://world/buildings/Border.gd").new().build(i!=1,false)
		add_child(bloom)
		bloom.position = Vector3(5.41+i*.34,45.94,-157.34-.09*(i%2))
		bloom.rotation.y = i*1.7
		bloom.scale = Vector3.ONE*(.76+.07*i)
		bloom.visibility_range_end = 42.

	west_eaves()

func west_eaves() -> void:
	# B2242. 창살과 문가림은 hillside.py에서 만든 정면의 왼쪽 모서리를 원점으로 한다.
	var stall := preload("res://world/buildings/Structure.gd").new()
	add_child(stall)
	var along := Vector3(-2.27,0,-5.62).normalized()
	stall.transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),Vector3(2.76,0,-156.08))
	west_front = stall.transform.affine_inverse()
	var bell := preload("res://world/districts/hillside/ReedHouse.gd").new()
	stall.add_child(bell)
	bell.position = Vector3(1.45,48.07,.568)-bell.KNOT
	bell.bell()
	bell.finish_parts()
	bell.finish_tubes(bell.tubes)
	var tubes := {}
	# 남색 다섯 폭에 달과 잔물결. 폭 사이의 틈은 비운다.
	stall.tube(tubes,Vector3(4.482,47.742,.322),.103,.009,"e6d6ab",0,PI*.5)
	for i in range(5):
		var x := 3.848+i*.317
		for line in range(3):
			var y := 47.599-.027*line
			for k in range(8):
				var a := x-.148+.037*k
				var b := a+.037
				stall.span(Vector3(a,y+.017*cos(20.*a+line*.49),.325),
					Vector3(b,y+.017*cos(20.*b+line*.49),.325),.003,.006,"ddd4b4")
	# 창과 문 사이의 살등. 윗고리는 처마 밑 가로보에 건다.
	var lamp := Vector3(3.5,47.48,.48)
	stall.piece(Vector3(3.5,48.129,.344),Vector3(.04,.046,.45),"503d33")
	stall.tube(tubes,lamp+Vector3.UP*.46,.008,.37,"423c31")
	stall.tube(tubes,lamp,.144,.52,"f0c998")
	for side: float in [-1.,1.]:
		stall.tube(tubes,lamp+Vector3.UP*side*.27,.161,.039,"513936")
	for k in range(15):
		stall.tube(tubes,lamp+Vector3.UP*(k-7)*.032,.147,.005,"b28560")
	for k in range(6):
		var axis := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/6.)
		stall.tube(tubes,lamp+axis*.146,.006,.52,"513936")
	stall.finish_tubes(tubes,32)
	stall.finish_parts()
	for child: GeometryInstance3D in stall.find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 40.
		child.visibility_range_end_margin = 4.

# 지붕 옆 윗골목은 사람이 비껴서기 어렵다. 장식은 돌담과 문틀 안쪽 폭만 쓴다.
func ridge_entry() -> void:
	var at := Vector3(237.98993,38.662,-278.90308)
	var out := Vector3(.9709615,0,-.239236).normalized()
	var frame := Basis(Vector3.UP.cross(out),Vector3.UP,out)
	window_garden(at,frame,-1.81)
	var lamp := at+frame*Vector3(.98,1.85,.074)
	piece(lamp,Vector3(.148,.21,.12),"424a49",frame)
	piece(lamp+out*.079,Vector3(.125,.163,.084),"efdca8",frame)
	piece(lamp+out*.04+Vector3.UP*.114,Vector3(.198,.032,.205),"384442",frame)
	for i in range(3):
		piece(lamp+out*.125+Vector3.UP*((i-1)*.053),Vector3(.14,.009,.012),"45504e",frame)

# 고갯길 30단 위 두 집. 미닫이 쪽에는 나무 차양, 여닫이 쪽에는 작은 창 아래 화분 선반.
func twin_porch() -> void:
	var origin := Vector3(297.09,40.31,-291.01)
	var frame := Basis(Vector3.UP,atan2(.53324109,.84596330))
	var slope := frame*Basis(Vector3.RIGHT,.128)
	var roof := origin+frame*Vector3(-1.27,2.29,.385)
	piece(roof,Vector3(2.39,.057,.87),"537374",slope)
	piece(roof-slope.y*.054,Vector3(2.33,.062,.82),"725744",slope)
	for i in 8:
		piece(roof+slope*Vector3((i-3.5)*.302,-.107,.008),Vector3(.044,.058,.814),"795743",slope)
	piece(roof+slope*Vector3(0,-.037,.428),Vector3(2.41,.119,.055),"485854",slope)
	for x: float in [-2.25,-.32]:
		var base := origin+frame*Vector3(x,1.85,.02)
		piece(base+Vector3.UP*.151,Vector3(.075,.39,.07),"725744",frame)
		span(base,base+frame*Vector3(0,.285,.568),.053,.055,"725744")
	# 문패 뒤에 창틀 너비만큼 판을 덧대고, 양쪽 문이 열릴 자리와 통로는 비운다.
	var cover := origin+frame*Vector3(1.79,1.22,.017)
	piece(cover,Vector3(.36,1.72,.086),"725744",frame)
	piece(cover+frame*Vector3(0,.37,.053),Vector3(.196,.264,.031),"d3c9a6",frame)
	for i in 3:
		piece(cover+frame*Vector3(0,.43-i*.059,.071),Vector3(.114 if i==0 else .064,.012,.009),"485854",frame)
	window_garden(origin,frame,2.27)
	var light := origin+frame*Vector3(-.27,1.76,.118)
	piece(light-frame.z*.067,Vector3(.138,.235,.083),"485854",frame)
	piece(light,Vector3(.12,.184,.124),"e6dec2",frame)
	for sign_y: float in [-1.,1.]:
		piece(light+Vector3.UP*.102*sign_y,Vector3(.154,.028,.167),"394744",frame)

func window_garden(at: Vector3,frame: Basis,offset := 1.57) -> void:
	var center := at+frame*Vector3(offset,.237,.163)
	piece(center,Vector3(1.19,.047,.324),"725744",frame)
	for x: float in [-.45,.45]:
		var bracket := center+frame*Vector3(x,-.043,-.153)
		piece(bracket+frame.z*.134,Vector3(.036,.04,.31),"394744",frame)
		span(bracket-Vector3.UP*.24,bracket+frame.z*.262,.026,.028,"394744")
		piece(bracket-Vector3.UP*.115,Vector3(.041,.29,.039),"394744",frame)
	# 처마 아래의 작은 수국과 잎 화분 두 개
	for i in range(3):
		var plant := preload("res://world/buildings/Border.gd").new()
		var item := MeshInstance3D.new()
		if i==1:
			item.mesh = plant.build(true)
		else:
			plant.rng.seed = 2338+i
			plant.pot()
			for j in range(28):
				var angle := j*2.39996
				var axis := Vector3(cos(angle),0,sin(angle))
				var shade := Color("77943e").lerp(Color("275345"),plant.rng.randf())
				plant.leaf(Vector3.UP*.267,axis,plant.rng.randf_range(.18,.46),plant.rng.randf_range(.11,.28),.032,shade)
			item.mesh = plant.mesh_from_faces()
		item.position = center+frame*Vector3((i-1)*.393,.038,.012)
		item.basis = frame*Basis(Vector3.UP,i*1.85)
		item.scale = Vector3.ONE*float([.60,.74,.53][i])
		item.visibility_range_end = 48
		add_child(item)

func umbrella_hooks(at: Vector3,frame: Basis) -> void:
	var rack := preload("res://world/buildings/Shop.gd").new()
	add_child(rack)
	rack.position = at+frame*Vector3(-1.16,1.11,.03)
	rack.basis = frame
	rack.piece(Vector3.ZERO,Vector3(.46,.11,.058),"725744")
	for i in range(3):
		var peg := Vector3((i-1)*.153,0,.084)
		rack.piece(peg,Vector3(.017,.018,.128),"394744")
		rack.piece(peg+Vector3(0,.015,.064),Vector3(.021,.048,.017),"394744")
		if i!=1:
			var tilt := -.065 if i==0 else .03
			var turn := Basis(Vector3.BACK,PI+tilt)
			rack.prop("umbrella_black_closed" if i==0 else "umbrella_vinyl_closed",peg-turn*Vector3(-.04,.04,0),1.,turn)
	rack.finish_parts()

func build_porch(data: Dictionary,lane: String) -> void:
	porch_paths[lane] = data.route
	var at := Vector3(data.at[0],data.at[1],data.at[2])
	var out := Vector3(data.front[0],0,data.front[2]).normalized()
	var side := Vector3.UP.cross(out)
	var frame := Basis(side,Vector3.UP,out)
	if lane=="B2338":
		window_garden(at,frame)
	elif lane=="B2231":
		umbrella_hooks(at,frame)
	for p: Array in data.pots:
		if not hydrangea:
			hydrangea = preload("res://world/buildings/Border.gd").new().build(true)
		var pot := MeshInstance3D.new()
		pot.mesh = hydrangea
		pot.position = Vector3(p[0],p[1],p[2])
		pot.scale = Vector3.ONE*float(p[3])
		pot.rotation.y = at.x
		add_child(pot)
		porch_pots.append(pot.position)
	# 기존 차양이 없는 집에만 처마를 덧댄다.
	if lane in ["B1976","B2122","B2351","B2243"]:
		var tilt := frame*Basis(Vector3.RIGHT,.13)
		var roof := at+frame*Vector3(0,2.3,.41)
		piece(roof,Vector3(2.33,.054,.96),"506866",tilt)
		piece(roof+tilt*Vector3(0,-.03,.47),Vector3(2.37,.09,.04),"394744",tilt)
		for i in range(-3,4):
			piece(roof+tilt*Vector3(i*.34,.032,0),Vector3(.018,.022,.94),"394744",tilt)
		for x: float in [-.94,.94]:
			var base := at+side*x
			var end := roof+tilt*Vector3(x,-.063,.33)
			span(base+Vector3.UP*2.29,end,.044,.06,"535553")
			span(base+Vector3.UP*1.86,end-out*.09,.035,.038,"535553")
	# 문 위 젖빛 등과 금속 테두리. 낮 장면에는 광원을 추가하지 않는다.
	var lamp := at+frame*Vector3(0,2.097,.072)
	var width := .28 if lane in ["B2338","B2120","B2377"] else .39
	piece(lamp,Vector3(width,.106,.16),"394744",frame)
	piece(lamp+out*.081,Vector3(width-.044,.069,.018),"e8dbb8",frame)

func terraces(rows: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6404
	var rocks := preload("res://world/buildings/Border.gd").new()
	var palette := ["776c5f","81796e","968978","8b8373","70685f"]
	for row: Dictionary in rows:
		var edge: Array = row.edge
		for i in range(1,edge.size()):
			var a := Vector3(edge[i-1][0],row.z,-edge[i-1][1])
			var b := Vector3(edge[i][0],row.z,-edge[i][1])
			var axis := Basis.looking_at(b-a)
			for course in range(3):
				var top := rng.randf_range(.175,.226) if course==2 else .19
				var center := (a+b)*.5+Vector3.UP*(.18*course-.21)
				var size_rock := Vector3(rng.randf_range(.255,.31),top,a.distance_to(b)+.036)
				var shade: String = palette[rng.randi_range(0,4)]
				var col := Color(shade).darkened(.16*(2-course))
				var corners := [Vector2(-.50,-.35),Vector2(-.34,-.5),Vector2(.38,-.5),Vector2(.5,-.36),
					Vector2(.49,.38),Vector2(.31,.5),Vector2(-.39,.5),Vector2(-.5,.33)]
				var rim := PackedVector3Array()
				for corner: Vector2 in corners:
					rim.append(axis*Vector3(corner.x*size_rock.x,0,corner.y*size_rock.z)*rng.randf_range(.96,1.05))
				var up := Vector3.UP*top*.5
				for j in range(8):
					var u := rim[j]
					var v := rim[(j+1)%8]
					var low := center-up
					var high := center+up-Vector3.UP*.022
					var a1 := center+up+u*.88
					var b1 := center+up+v*.88
					rocks.face(low+u,low+v,high+v,col.darkened(.35),col)
					rocks.face(low+u,high+v,high+u,col.darkened(.35),col)
					rocks.face(high+u,high+v,b1,col,col.lightened(.04))
					rocks.face(high+u,b1,a1,col,col.lightened(.04))
					rocks.face(center+up,a1,b1,col.lightened(.08),col)
					rocks.face(low,low+u,low+v,col.darkened(.5),col.darkened(.35))
	if not rocks.vertices.is_empty():
		var wall := MeshInstance3D.new()
		wall.mesh = rocks.mesh_from_faces()
		add_child(wall)

# 윗집 계단을 이웃집 창과 나누는 판장. 쪽문 지주에서 시작해 마지막 단까지 경사를 따른다.
func upper_screen(post: Array) -> void:
	var a := Vector3(post[0],34.01,-post[1])
	var b := Vector3(38.31,35.83,-112.72)
	var up := Vector3.UP
	var axis := Vector3(b.x-a.x,0,b.z-a.z)
	var frame := Basis(axis.normalized(),up,axis.normalized().cross(up))
	var width := axis.length()/32.
	for i in range(32):
		var p := a.lerp(b,(i+.5)/32.)
		var tint := "725744" if i%5 in [0,3] else "78573c"
		piece(p+up*.81,Vector3(width-.004,1.68,.052),tint,frame)
	for i in range(5):
		var p := a.lerp(b,i*.25)
		piece(p+frame.z*.043+up*.79,Vector3(.073,1.74,.067),"523e32",frame)
	for h: float in [.21,1.32]:
		span(a+up*h+frame.z*.034,b+up*h+frame.z*.034,.047,.068,"523e32")
	span(a+up*1.67,b+up*1.67,.158,.061,"435f62")
	span(a-up*.13,b-up*.13,.18,.44,"938e80")

# 샛계단의 각 단면에서 돌담과 갓돌, 뒤채움 흙이 같은 꼭짓점을 쓰게 한다.
func port_bank(rows: Array,depth:=2.65,curved:=false,back:=.86) -> void:
	var mesh := ArrayMesh.new()
	for layer in 3:
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		var previous := PackedVector3Array()
		var distance := 0.
		for row: Array in rows:
			var p := Vector3(row[0],row[2],-row[1])
			var into := Vector3(row[3],0,-row[4])
			var low: float = [-depth,-.083,-.083][layer]
			var high: float = [-.083,0.,-.074][layer]
			var near_edge: float = [0.,-.038,.15][layer]
			var far_edge: float = [back,.193,back][layer]
			var section := PackedVector3Array([p+into*near_edge+Vector3.UP*low,
				p+into*near_edge+Vector3.UP*high,p+into*far_edge+Vector3.UP*high,
				p+into*far_edge+Vector3.UP*low])
			if previous.is_empty():
				port_face(builder,section[0],section[3],section[2],section[1])
			else:
				var delta := (section[0]-previous[0])*Vector3(1,0,1)
				for j in 4:
					var k := (j+1)%4
					port_face(builder,previous[j],previous[k],section[k],section[j],distance,delta.length() if curved and layer==0 and j==0 else 0.)
				distance += delta.length()
			previous = section
		port_face(builder,previous[0],previous[1],previous[2],previous[3])
		var mat := part_material(["ridge_stone","938e80","544633"][layer])
		if curved and layer==0 and mat is ShaderMaterial:
			mat = mat.duplicate()
			mat.set_shader_parameter("along_path",true)
		builder.set_material(mat)
		builder.commit(mesh)
	# 양 끝 흙 단면도 돌로 마감하고 갓돌을 비탈까지 꺾어 잇는다.
	for row: Array in [rows.front(),rows.back()]:
		var p := Vector3(row[0],row[2],-row[1])
		var into := Vector3(row[3],0,-row[4])
		span(p+into*.19-Vector3.UP*.043,p+into*(back+.01)-Vector3.UP*.043,.139,.08,"938e80")
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)

func port_face(builder: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,start:=0.,width:=0.) -> void:
	for triangle: Array in [[a,b,c],[a,c,d]]:
		var first: Vector3 = triangle[0]
		var second: Vector3 = triangle[1]
		var third: Vector3 = triangle[2]
		var normal := (second-first).cross(third-first).normalized()
		for point: Vector3 in [first,third,second]:
			builder.set_normal(normal)
			builder.set_uv(Vector2(start+width if point==c or point==d else start,1.) if width>0. else Vector2.ZERO)
			builder.add_vertex(point)
