class_name HareWalk extends RefCounted
## 길의 평면 범위 안에서 자유롭게 이동한다. 단 위 시점은 높이를 부드럽게 잇는다.
const EavesWalk := preload("res://world/districts/hillside/EavesWalk.gd")
const MarketPark := preload("res://world/districts/harbor/MarketPark.gd")
const FlowerBoat := preload("res://world/districts/harbor/FlowerBoat.gd")
const ShoreSteps := preload("res://world/districts/harbor/ShoreSteps.gd")
const HighWindows := preload("res://world/buildings/HighWindows.gd")
const GardenSteps := preload("res://world/districts/harbor/GardenSteps.gd")
const PortPass := preload("res://world/districts/harbor/PortPass.gd")
const SLIDE_ANGLES := [0.0,0.52,-0.52,1.05,-1.05,1.38,-1.38]
const EYE := 1.56
var eye := Vector3.ZERO
var spawn := Vector3.ZERO
var speed := Vector2.ZERO
var west_edge := PackedVector2Array()
var segments: Array[PackedVector3Array] = []
var homes: Array[PackedVector2Array] = []
var bounds: Array[Rect2] = []
var heightmap := PackedByteArray()
var grid_start := Vector2.ZERO
var grid_size := Vector2i.ZERO
var scale_m := 8
const Railway := preload("res://world/railway/Railway.gd")
const Underpass := preload("res://world/roads/Underpass.gd")
const Bridge := preload("res://world/roads/Bridge.gd")
const WestPark := preload("res://world/districts/west/WestPark.gd")
const WestBend := preload("res://world/districts/west/WestBend.gd")
const Overlook := preload("res://world/districts/hillside/Overlook.gd")
const Hill := preload("res://world/districts/hillside/Hill.gd")
const Bath := preload("res://world/districts/shopping/Bath.gd")
const Press := preload("res://world/districts/shopping/Press.gd")
var press: Press
const TideCafe := preload("res://world/districts/shopping/TideCafe.gd")
var tide_cafe: TideCafe
var bath: Bath
const StationEdge := preload("res://world/districts/station/StationEdge.gd")
const StationGarden := preload("res://world/districts/station/StationGarden.gd")
var station_garden: StationGarden
var hill: Hill
const RailYards := preload("res://world/districts/west/RailYards.gd")
var rail_yards: RailYards
const SchoolParking := preload("res://world/districts/west/SchoolParking.gd")
const SchoolBankSteps := preload("res://world/districts/west/SchoolBankSteps.gd")
const MusicWindow := preload("res://world/districts/west/MusicWindow.gd")
const ParkStop := preload("res://world/districts/west/ParkStop.gd")
const ChimeLane := preload("res://world/districts/west/ChimeLane.gd")
const StepGate := preload("res://world/districts/west/StepGate.gd")
const ParkCycles := preload("res://world/districts/west/ParkCycles.gd")
var park_cycles: ParkCycles
const RailGarden := preload("res://world/railway/RailGarden.gd")
const RailShade := preload("res://world/districts/west/RailShade.gd")
var shade_east := PackedVector2Array()
var shade_edge := PackedVector2Array()
var park_edge := PackedVector2Array()
const ParkWalk := preload("res://world/districts/west/ParkWalk.gd")
const WestRise := preload("res://world/districts/west/WestRise.gd")
var west_rise: WestRise
var railway: Railway
var bridge: Bridge
var tea: Node3D
var cycle_yard: Node3D
const StairPorch := preload("res://world/districts/hillside/StairPorch.gd")
const LanePorch := preload("res://world/districts/hillside/LanePorch.gd")
const Bindery := preload("res://world/districts/shopping/Bindery.gd")
var bindery: Bindery
var lane_porches: Array[LanePorch] = []
const UpperEntry := preload("res://world/districts/hillside/UpperEntry.gd")
var upper_entry: UpperEntry
var stair_porch: StairPorch
const RidgePorch := preload("res://world/districts/hillside/RidgePorch.gd")
var ridge_porch: RidgePorch
const LookoutPorch := preload("res://world/districts/hillside/LookoutPorch.gd")
var lookout_porch: LookoutPorch
const ForkPorch := preload("res://world/districts/hillside/ForkPorch.gd")
var fork_porch: ForkPorch
const BendEntry := preload("res://world/districts/hillside/BendEntry.gd")
var bend_entry: BendEntry
const BankEntry := preload("res://world/districts/east/BankEntry.gd")
var bank_entry: BankEntry
var foot_y := 0.0
var pots := PackedVector3Array()
var port_windows: Array[Node3D] = []
var shop_landings: Array[Dictionary] = []
const TrackGarden := preload("res://world/districts/shopping/TrackGarden.gd")
var track_garden: TrackGarden
const StationWalks := preload("res://world/districts/station/StationWalks.gd")
var station_walks: Node3D
var market_store: Node3D
var net_edge := PackedVector2Array()
var market_park: MarketPark
var shore_entry: ShoreSteps
var net_rack := PackedVector2Array()
var trackside: Node3D
var track_shops: Node3D
var shop_edges := PackedVector2Array()
var studio_front := PackedVector2Array()
var corner_edges := PackedVector2Array()
var east_avenue: Node3D
var lamp_posts := PackedVector3Array()
var grove: HareGrove
var track_edge := PackedVector2Array()
var fence := PackedVector2Array()
var fence_bounds := Rect2()
var west_track: Array[PackedVector2Array] = []
var ridge_edge := PackedVector2Array()
var ridge_bounds := Rect2()
var slope: Array[Plane] = []
var outline := PackedVector2Array()
var widths := PackedFloat32Array()
var east_pagoda: HareEastPagodaWalk

func point(p: Array) -> Vector3:
	return Vector3(p[0],p[2],-p[1])

func segment(a: Vector3,b: Vector3,half: float) -> void:
	segments.append(PackedVector3Array([a,b]))
	widths.append(half)

func configure(world: Dictionary,alley: PackedVector3Array,start: int,landing: PackedVector3Array,full: bool) -> void:
	spawn = point(world.spawn.at)
	if full:
		load_map()
	if heightmap.is_empty():
		setup_first_road(world)
	setup_stairs(alley,start,landing)

func load_map() -> void:
	var path := ProjectSettings.globalize_path("res://generated/walk.bin")
	if not FileAccess.file_exists(path):
		push_warning("[town] 보행 지도가 없어 첫 구역으로 제한")
		return
	var raw := FileAccess.get_file_as_bytes(path)
	if raw.size() < 24 or raw.slice(0,4).get_string_from_ascii() != "HT12":
		push_error("[town] 보행 지도 형식 오류")
		return
	grid_start = Vector2(raw.decode_s32(4),raw.decode_s32(8))
	grid_size = Vector2i(raw.decode_u32(12),raw.decode_u32(16))
	scale_m = raw.decode_u32(20)
	var expected := grid_size.x*grid_size.y*2
	heightmap = raw.slice(24).decompress(expected,FileAccess.COMPRESSION_DEFLATE)
	if heightmap.size() != expected:
		heightmap.clear()
		push_error("[town] 보행 지도 압축 해제 실패")
		return
	# 옹벽 위로 넓힌 점포 맨 윗단은 보행 격자에 벽의 빈 칸이 남는다.
	shop_landings.clear()
	var routes_path := "res://generated/routes.json"
	if FileAccess.file_exists(routes_path):
		var routes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(routes_path))
		for step: Dictionary in routes.stoops:
			if step.landing > .8:
				var at: Array = step.at
				var front: Array = step.front
				shop_landings.append({"origin":Vector2(at[0],at[2]),"normal":Vector2(front[0],front[2]),
						"half":step.half-.22,"depth":step.landing,"top":at[1]-step.rise})
	if HareEastPagodaWalk.OPEN:
		open_east()

## 삼층탑 쪽 확장 구역의 보행 지도를 잇는다.
func open_east() -> void:
	east_pagoda = HareEastPagodaWalk.new()
	east_pagoda.load_map()

func setup_first_road(world: Dictionary) -> void:
	for road: Dictionary in world.roads:
		for i in range(1,road.pts.size()):
			var a := point(road.pts[i-1])
			var b := point(road.pts[i])
			if a.x < 158 or a.x > 197 or a.z < -75 or a.z > -49:
				continue
			segment(a,b,minf(float(road.w)*0.35,2.8))

func setup_stairs(alley: PackedVector3Array,start: int,landing: PackedVector3Array) -> void:
	if heightmap.is_empty():
		segment(Vector3(186.4,3.91,-69),Vector3(186.5,3.95,-71),1.28)
	for i in range(alley.size()-1):
		var width := 0.51 if i >= start else 0.65
		segment(alley[i],alley[i+1],width)
	segment(alley[-1],(landing[2]+landing[3])*0.5+Vector3.RIGHT*0.43,0.39)

func add_home(poly: PackedVector2Array) -> void:
	var box := Rect2(poly[0],Vector2.ZERO)
	for corner in poly:
		box = box.expand(corner)
	bounds.append(box.grow(0.38))
	homes.append(poly)

func clear_walls(pos: Vector2) -> Vector2:
	var flat := Vector2(pos.x,-pos.y)
	for i in range(homes.size()):
		if not bounds[i].has_point(flat):
			continue
		var poly := homes[i]
		for j in range(poly.size()):
			var foot := Geometry2D.get_closest_point_to_segment(flat,poly[j-1],poly[j])
			if flat.distance_squared_to(foot) < 0.36*0.36:
				flat = foot+foot.direction_to(flat)*0.36
	return Vector2(flat.x,-flat.y)

func reset() -> void:
	if market_park:
		market_park.riding = false
	speed = Vector2.ZERO
	foot_y = spawn.y
	eye = spawn+Vector3.UP*EYE

# 2층으로 겹치는 역 지하도와 지상 철길 가장자리에는 서로 다른 바닥이 필요하다.
func grid_height(flat: Vector2) -> float:
	var cell := Vector2i(((Vector2(flat.x,-flat.y)-grid_start)*scale_m).round())
	if cell.x<0 or cell.y<0 or cell.x>=grid_size.x or cell.y>=grid_size.y:
		return -INF
	var value := heightmap.decode_s16(2*(cell.y*grid_size.x+cell.x))
	return -INF if value == -32768 else value*0.01

func above_pass(flat: Vector2) -> bool:
	return foot_y>2.65 and absf(flat.x-88.6)<1.2 and flat.y>14. and flat.y<18.99

func height_at(flat: Vector2) -> float:
	if bath and Rect2(201.,-114.,6.,8.).has_point(flat) and HareBath.Lane.lower_blocked(flat):
		return -INF
	if bath and Rect2(170.,-113.2,33.,15.).has_point(flat):
		var lane_y := HareBath.Lane.floor_at(flat)
		if is_finite(lane_y):
			return lane_y
	if trackside and Rect2(212.,-99.,16.,14.).has_point(flat):
		var entry_y: float = trackside.floor_at(flat)
		if is_finite(entry_y):
			return entry_y
	if hill and Rect2(108.,-50.,14.,16.).has_point(flat):
		var parking := preload("res://world/districts/west/NorthRow.gd").parking_floor(flat)
		if is_finite(parking):
			return parking
	if hill and StepGate.PINK.has_point(flat):
		return StepGate.PINK_LEVEL
	if hill and StepGate.AREA.has_point(flat):
		var gate_step := StepGate.floor_at(flat)
		if is_finite(gate_step):
			return gate_step
	if market_park and MarketPark.AREA.has_point(flat):
		var stair := MarketPark.floor_at(flat)
		if is_finite(stair):
			return stair
	if shore_entry and ShoreSteps.AREA.has_point(flat):
		var shore_height := ShoreSteps.floor_at(flat)
		if is_finite(shore_height):
			return shore_height
	if market_store and Rect2(203.4,-16.,2.,1.6).has_point(flat):
		var tread: float = market_store.step_at(flat)
		if is_finite(tread):
			return tread
	if track_garden and Rect2(194.,-31.,6.,8.).has_point(flat):
		var entry := track_garden.floor_at(flat)
		if is_finite(entry):
			return entry
	if station_walks and Rect2(177.,-42.7,10.,12.7).has_point(flat):
		var walk_top: float = station_walks.floor_at(flat)
		if is_finite(walk_top):
			return walk_top
	if station_walks and StationWalks.CORNER_AREA.has_point(flat) and not is_finite(grid_height(flat)):
		var eave_walk := StationWalks.corner_floor(flat)
		if is_finite(eave_walk):
			return eave_walk
	if track_shops and Rect2(216.,-55.,14.,8.).has_point(flat):
		var step_height: float = track_shops.floor_at(flat)
		if is_finite(step_height):
			return step_height
	# 구운 보행 지도에 남은 옛 감나무 자리만 양옆 흙길 높이로 잇는다.
	if station_garden and absf(flat.x-StationGarden.OLD_PERSIMMON.x)<.34 and absf(flat.y-StationGarden.OLD_PERSIMMON.z)<.34:
		var x := StationGarden.OLD_PERSIMMON.x
		if not is_finite(grid_height(flat)):
			return lerpf(grid_height(Vector2(x-.5,flat.y)),grid_height(Vector2(x+.5,flat.y)),flat.x-x+.5)
	if station_garden and absf(flat.x-172.)<3. and absf(flat.y+26.)<3.:
		var step := StationGarden.step_height(flat)
		if is_finite(step):
			return step
	if hill and flat.x>87. and flat.x<101. and absf(flat.y)<24.:
		var subway := Underpass.floor_at(flat)
		if is_finite(subway):
			return subway
	if hill and flat.x< -19.:
		var west := WestBend.floor_at(flat)
		if is_finite(west):
			return west
	if hill and (Overlook.orchard(flat) or (absf(flat.x-94.)<4. and absf(flat.y+175.)<3.)):
		var deck := Overlook.floor_at(flat)
		if is_finite(deck):
			return deck
	if hill and Hill.SchoolFork.PORCH.has_point(flat):
		return Hill.SchoolFork.PORCH_Y
	if hill and Hill.BrowLine.AREA.has_point(flat):
		var brow_top := Hill.BrowLine.floor_at(flat)
		if is_finite(brow_top):
			return brow_top
	if hill and Hill.QuayRise.AREA.has_point(flat):
		var quay_top := Hill.QuayRise.floor_at(flat)
		if is_finite(quay_top):
			return quay_top
	# 직접 만든 계단은 구운 지도에 덮어쓴다. 굽이가 꺾이는 곳에서는 가장 가까운 단을 쓴다.
	if heightmap.is_empty() or (flat.x>178.9 and flat.x<189.5 and flat.y<= -71. and flat.y> -85.2):
		var wash_apron := flat.x>=183.25 and flat.x<=185.48 and flat.y>=-80.81 and flat.y<=-79.75
		if (flat.y<= -71. and flat.y> -77.) or wash_apron:
			for i in slope.size():
				var j := i*3
				if Geometry2D.point_is_inside_triangle(flat,outline[j],outline[j+1],outline[j+2]):
					var plane := slope[i]
					return (plane.d-plane.normal.x*flat.x-plane.normal.z*flat.y)/plane.normal.y
		var best := INF
		var h := -INF
		for i in range(segments.size()):
			var a := segments[i][0]
			var b := segments[i][1]
			var start := Vector2(a.x,a.z)
			var d := Vector2(b.x,b.z)-start
			var t := clampf((flat-start).dot(d)/d.length_squared(),0,1)
			var distance := flat.distance_squared_to(start+d*t)
			if distance <= widths[i]*widths[i] and distance < best:
				best = distance
				h = lerpf(a.y,b.y,t)
		if is_finite(h) or heightmap.is_empty():
			return h
	if hill and HighWindows.AREA.has_point(flat):
		var upper_step := HighWindows.floor_at(flat)
		if is_finite(upper_step):
			return upper_step
	if hill and flat.x>93. and flat.x<103. and absf(flat.y+73.5)<2.4:
		var first_step := preload("res://world/districts/harbor/PortSteps.gd").floor_at(flat)
		if is_finite(first_step):
			return first_step
	if hill and GardenSteps.AREA.has_point(flat):
		var garden_step := GardenSteps.floor_at(flat)
		if is_finite(garden_step):
			return garden_step
	if hill and ParkStop.DECK.has_point(flat):
		return ParkStop.height(flat)
	var ground := grid_height(flat)
	if not is_finite(ground) and east_pagoda:
		ground = east_pagoda.grid_height(flat)
	if station_garden and flat.x>140. and flat.x<175. and absf(flat.x+flat.y-150.)<3.6:
		ground = station_garden.paving_height(flat,ground)
	if station_walks and flat.x>128. and flat.x<175. and absf(flat.x+flat.y-146.5)<4.:
		ground = station_walks.turf_floor(flat,ground)
	if station_garden and StationGarden.MOUND_AREA.has_point(flat):
		if not is_finite(ground):
			ground = StationGarden.mound_ground(flat,grid_height)
		if is_finite(ground):
			ground += StationGarden.mound_rise(flat)
	if railway and HareCrossing.CORNER_AREA.has_point(flat) and is_finite(ground):
		ground = HareCrossing.corner_floor(flat,ground)
	if station_garden and StationGarden.LAWN_AREA.has_point(flat):
		var stair := StationGarden.lawn_height(flat)
		if is_finite(stair):
			return stair
	if station_garden and not is_finite(ground) and StationEdge.WALK_AREA.has_point(flat):
		ground = StationEdge.edge_height(flat)
	if hill and is_finite(ground):
		ground = preload("res://world/districts/hillside/F6Section.gd").road_level(flat,ground)
	if not is_finite(ground):
		for step in shop_landings:
			var offset: Vector2 = flat-step.origin
			var depth := offset.dot(step.normal)
			if depth>=.4 and depth<=step.depth and absf(offset.cross(step.normal))<=step.half:
				ground = step.top
				break
	if hill and MusicWindow.AREA.has_point(flat):
		ground = MusicWindow.height(flat,ground)
	if hill and SchoolParking.BAY_RECT.has_point(flat):
		ground = SchoolParking.bay_floor(flat,ground)
	if hill and SchoolParking.AREA.has_point(flat):
		ground = SchoolParking.floor_at(flat,ground)
	if hill and SchoolBankSteps.AREA.has_point(flat):
		ground = SchoolBankSteps.floor_at(flat,ground)
	if hill and ChimeLane.AREA.has_point(flat):
		ground = ChimeLane.floor_at(flat,ground)
	if park_cycles and ParkCycles.AREA.has_point(flat):
		ground = ParkCycles.surface(flat,ground)
	if hill and RailGarden.AREA.has_point(flat):
		ground = RailGarden.floor_at(flat,ground)
	if hill and RailShade.ZONE.has_point(flat):
		ground = RailShade.floor_at(flat,ground)
	if hill and ParkWalk.AREA.has_point(flat):
		ground = ParkWalk.floor_at(flat,ground)
	if west_rise and west_rise.AREA.has_point(flat):
		ground = west_rise.floor_at(flat,ground)
	if hill and WestPark.ENTRY.has_point(flat):
		return WestPark.threshold(flat.y)
	if hill and HareHill.LemonBend.AREA.has_point(flat):
		ground = HareHill.LemonBend.floor_at(flat,ground)
	if hill and HareHill.PianoFoot.AREA.has_point(flat):
		ground = HareHill.PianoFoot.floor_at(flat,ground)
	if hill and EavesWalk.AREA.has_point(flat):
		ground = EavesWalk.floor_at(flat,ground)
	if hill and PortPass.AREA.has_point(flat):
		ground = PortPass.floor_at(flat,ground)
	if hill and preload("res://world/districts/harbor/PortTerrace.gd").STEP.has_point(flat):
		ground = preload("res://world/districts/harbor/PortTerrace.gd").step_height(flat.y)
	const PressBend := preload("res://world/districts/harbor/PressBend.gd")
	if hill and PressBend.FOOTPRINT.has_point(flat):
		ground = PressBend.step_floor(flat,ground)
	if hill and flat.x>65.5 and flat.x<71.8 and flat.y> -100.04 and flat.y< -85.5:
		ground = hill.harbor_turn.floor_at(flat,ground)
	if hill and (absf(flat.x-77.)<1.8 and absf(flat.y+114.7)<1.9 or hill.harbor_door.BEND.has_point(flat)):
		ground = hill.harbor_door.floor_at(flat,ground)
	if hill and absf(flat.x-83.)<5. and absf(flat.y+139.)<6.:
		ground = hill.rain_row.floor_at(flat,ground)
	if hill and flat.x>65.7 and flat.x<89.8 and flat.y< -146. and flat.y> -160.:
		ground = hill.orchard_trail.floor_at(flat,ground)
	if flat.x>157. and flat.x<169. and flat.y< -167. and flat.y> -180.:
		for porch in lane_porches:
			ground = porch.floor_at(flat,ground)
			if near_fence(flat,porch.fence):
				return -INF
	if bindery and absf(flat.x-166.)<4.5 and absf(flat.y+180.)<4.5:
		ground = bindery.floor_at(flat,ground)
	if hill and absf(flat.x-314.5)<9. and absf(flat.y+282.5)<4.7:
		ground = hill.thread_row.floor_at(flat,ground)
	if hill and hill.hydrangea_house and absf(flat.x-182.)<3. and absf(flat.y+263.)<2.5:
		ground = hill.hydrangea_house.floor_at(flat,ground)
	if hill and hill.pass_house and absf(flat.x-259.6)<4.7 and absf(flat.y+264.5)<1.97:
		ground = hill.pass_house.floor_at(flat,ground)
	if bank_entry and absf(flat.x-237.)<2.5 and absf(flat.y+266.)<3.7:
		ground = bank_entry.floor_at(flat,ground)
	if bend_entry and absf(flat.x-121.4)<1.4 and absf(flat.y+141.6)<1.55:
		ground = bend_entry.floor_at(flat,ground)
	if fork_porch and absf(flat.x-143.6)<2.3 and absf(flat.y+155.7)<2.5:
		ground = fork_porch.floor_at(flat,ground)
	if lookout_porch and absf(flat.x-131.8)<1.6 and absf(flat.y+139.4)<1.7:
		ground = lookout_porch.floor_at(flat,ground)
	if ridge_porch and absf(flat.x-126.)<2.5 and absf(flat.y+160.)<3.7:
		ground = ridge_porch.floor_at(flat,ground)
	if upper_entry and absf(flat.x-304.)<4. and absf(flat.y+270.)<4.:
		ground = upper_entry.floor_at(flat,ground)
	if stair_porch and absf(flat.x-124.)<3. and absf(flat.y+105.)<3.:
		ground = stair_porch.floor_at(flat,ground)
	if hill and flat.x< -13 and flat.y< -127 and flat.y> -130:
		ground = preload("res://world/districts/shopping/RecordShop.gd").step_at(flat,ground)
	if east_avenue and flat.x>=348.:
		ground = preload("res://world/nature/Citrus.gd").floor_at(flat,ground)
		if flat.x>383. and flat.y> -157.:
			ground = east_avenue.repairs.floor_at(flat,ground)
		if flat.x>369. and flat.x<380. and flat.y> -112.:
			ground = preload("res://world/districts/harbor/SailRow.gd").floor_at(flat,ground)
	if east_avenue and flat.x>343. and flat.x<349. and absf(flat.y+131.)<2.:
		ground = preload("res://world/districts/shopping/Barber.gd").floor_at(flat,ground)
	if hill and absf(flat.x-202.)<4. and absf(flat.y+199.)<4.:
		ground = hill.wash.floor_at(flat,ground)
	if tea:
		ground = tea.floor_at(flat,ground)
	if hill and Rect2(233.,-46.,15.,14.).has_point(flat):
		ground = preload("res://world/districts/harbor/TreeLane.gd").floor_at(flat,ground)
	if cycle_yard:
		ground = cycle_yard.floor_at(flat,ground)
	if hill and HareSlabs.AREA.has_point(flat):
		ground = HareSlabs.floor_at(flat,ground)
	return bath.floor_at(flat,ground) if bath and absf(flat.x-196.4)<3.6 else ground

func move(direction: Vector3,dt: float) -> void:
	if railway:
		railway.advance(dt,eye)
	if market_park and market_park.riding:
		speed = Vector2.ZERO
		eye = market_park.ride(dt,EYE)
		foot_y = eye.y-EYE
		return
	var pace := 2.05
	if market_park and MarketPark.AREA.has_point(Vector2(eye.x,eye.z)):
		var local := MarketPark.FRAME.affine_inverse()*eye
		if absf(local.x)<.39 and local.z>=MarketPark.FOOT-.43 and local.z<.19:
			pace = .89
	speed = speed.move_toward(Vector2(direction.x,direction.z)*pace,dt*12.0)
	var flat := Vector2(eye.x,eye.z)
	var steps := maxi(1,ceili(speed.length()*dt/0.05))
	var advance := speed*(dt/steps)
	if not speed.is_zero_approx():
		for n in range(steps):
			# 벽을 만나면 바로 멈추지 않고 진행 방향을 따라 비켜간다.
			for attempt in range(SLIDE_ANGLES.size()+2):
				var next := flat
				if attempt<SLIDE_ANGLES.size():
					var turn: float = SLIDE_ANGLES[attempt]
					next += advance.rotated(turn)*cos(turn)
				# 격자 경계에 밀착하면 비스듬한 후보도 전부 막힌다. 벽을 따르는 성분은 남긴다.
				elif attempt==SLIDE_ANGLES.size():
					next.x += advance.x
				else:
					next.y += advance.y
				if next==flat:
					continue
				if heightmap.is_empty() or (next.x>178 and next.x<190 and next.y< -70 and next.y> -86):
					next = clear_walls(next)
				if near_obstacle(next):
					continue
				var h := grid_height(next) if above_pass(next) else height_at(next)
				if hill:
					h = hill.upper_floor(next,foot_y,h)
				if bridge:
					h = bridge.floor_for(next,foot_y,h)
				if east_pagoda:
					h = east_pagoda.floor_for(next,foot_y,h)
				# 센티미터 정수 지도의 30 cm 단차는 부동소수점 반올림 오차를 허용한다.
				if absf(h-foot_y)>0.30001:
					continue
				flat = next
				foot_y = h
				break
	eye = Vector3(flat.x,lerpf(eye.y,foot_y+EYE,1.0-exp(-16.0*dt)),flat.y)

func near_fence(at: Vector2, edge: PackedVector2Array) -> bool:
	for i in range(1,edge.size()):
		var foot := Geometry2D.get_closest_point_to_segment(at,edge[i-1],edge[i])
		if at.distance_squared_to(foot) < 0.32*0.32:
			return true
	return false

func near_obstacle(at: Vector2) -> bool:
	if grove and grove.blocks(at):
		return true
	if Rect2(202.,-110.,6.,7.).has_point(at) and preload("res://world/railway/RailLanding.gd").at_gate(at):
		return true
	if hill and RailGarden.AREA.has_point(at) and RailGarden.by_bank(at):
		return true
	if Rect2(205.,-92.,10.,9.).has_point(at) and preload("res://world/railway/RailHomes.gd").at_foot_wall(at):
		return true
	if trackside and Rect2(212.,-99.,16.,14.).has_point(at) and trackside.blocked(at):
		return true
	if railway and HareCrossing.CORNER_AREA.has_point(at) and HareCrossing.blocked(at):
		return true
	if station_garden and StationEdge.WALK_AREA.has_point(at) and StationEdge.by_kerb(at):
		return true
	if hill and SchoolParking.AREA.has_point(at) and SchoolParking.blocked(at):
		return true
	if hill and GardenSteps.AREA.has_point(at) and GardenSteps.blocked(at):
		return true
	if market_park and MarketPark.AREA.has_point(at) and MarketPark.blocked(at):
		return true
	if hill and StepGate.AREA.has_point(at) and StepGate.blocked(at):
		return true
	if shore_entry and ShoreSteps.AREA.has_point(at) and ShoreSteps.blocked(at):
		return true
	if Rect2(216.,8.,5.,5.).has_point(at) and not net_edge.is_empty() and FlowerBoat.blocked(at):
		return true
	if Rect2(188.,13.,56.,14.).has_point(at) and near_fence(at,net_edge):
		return true
	if Rect2(186.,-2.,4.,8.5).has_point(at) and near_fence(at,net_rack):
		return true
	if track_garden and TrackGarden.AREA.has_point(at) and track_garden.blocked(at):
		return true
	if rail_yards and RailYards.AREA.has_point(at) and rail_yards.occupied(at):
		return true
	if hill and MusicWindow.AREA.has_point(at) and MusicWindow.blocked(at):
		return true
	if hill and ParkStop.AREA.has_point(at) and ParkStop.blocked(at):
		return true
	if hill and ChimeLane.AREA.has_point(at) and ChimeLane.blocked(at):
		return true
	if park_cycles and ParkCycles.AREA.has_point(at) and park_cycles.occupied(at):
		return true
	if hill and RailShade.ZONE.has_point(at) and RailShade.blocked(at):
		return true
	if Rect2(248.,-33.,12.,12.).has_point(at):
		if near_fence(at,shade_edge) or near_fence(at,shade_east):
			return true
		if at.y>=-25.36 and at.y<=-22.01 and absf(at.x-255.)>.44 and absf(at.x-255.)<.9:
			return true
	if foot_y>2. and Rect2(-27.,-22.,115.,50.).has_point(at) and near_fence(at,park_edge):
		return true
	if hill and ParkWalk.AREA.has_point(at) and ParkWalk.blocked(at):
		return true
	if west_rise and west_rise.AREA.has_point(at) and west_rise.in_house(at):
		return true
	if station_garden and Rect2(166.,-25.,27.,28.).has_point(at) and preload("res://world/districts/harbor/ShoreRow.gd").blocked(at):
		return true
	if station_garden and Rect2(161.,1.,14.,17.).has_point(at) and preload("res://world/districts/station/SeaCorner.gd").blocked(at):
		return true
	if station_garden and absf(at.x-177.54)<4. and absf(at.y+30.43)<4. and preload("res://world/districts/station/StationStop.gd").blocked(at):
		return true
	if station_garden and foot_y>2.65 and at.x>68. and at.x<177. and at.y> -40. and at.y<28. and station_garden.blocked(at):
		return true
	if hill and at.x>86. and at.x<106. and absf(at.y)<25.:
		if not above_pass(at) and Underpass.blocked(at):
			return true
	if at.x>93. and at.x<106. and absf(foot_y-43.14)<.65 and preload("res://world/districts/hillside/TileGarden.gd").in_beds(at):
		return true
	if at.x<4. and at.x> -21. and at.y< -116. and at.y> -127. and near_fence(at,west_edge):
		return true
	if hill and at.x< -19. and WestBend.blocked(at):
		return true
	if hill and at.x<5. and WestPark.blocked(at):
		return true
	if east_avenue and (east_avenue.blocked(at) or preload("res://world/nature/Citrus.gd").blocked(at)):
		return true
	if at.x>56. and at.x<151. and at.y< -16. and at.y> -45.:
		for edge in west_track:
			if near_fence(at,edge):
				return true
	if fence_bounds.has_point(at) and near_fence(at,fence):
		return true
	if foot_y<5.8 and at.x>199 and at.x<306 and at.y< -58 and at.y> -132 and near_fence(at,track_edge):
		return true
	if ridge_bounds.has_point(at) and near_fence(at,ridge_edge):
		return true
	if cycle_yard and cycle_yard.blocked(at):
		return true
	if tide_cafe and Rect2(166.,-119.,12.,8.).has_point(at) and tide_cafe.blocked(at):
		return true
	if foot_y>26. and Rect2(126.,-101.,12.,10.).has_point(at) and HareDye.blocked(at):
		return true
	if foot_y>25. and Rect2(130.,-105.,8.,6.).has_point(at) and preload("res://world/districts/shopping/DyeBend.gd").blocked(at):
		return true
	if press and press.blocked(at):
		return true
	if railway and railway.blocks(at):
		return true
	if hill and (preload("res://world/districts/hillside/Grove.gd").blocked(at) or Overlook.blocked(at) or hill.blocked(at,foot_y)):
		return true
	if at.x>264 and at.x<272 and at.y> -64 and at.y< -49:
		for windows in port_windows:
			var local := windows.to_local(Vector3(at.x,foot_y,at.y))
			if local.z<0. or local.z>.61:
				continue
			for pane: Vector2 in windows.cases:
				if absf(local.x-pane.x)<pane.y*.5+.19:
					return true
	if absf(foot_y-3.55)<1.:
		for i in range(0,shop_edges.size(),2):
			var hit := Geometry2D.get_closest_point_to_segment(at,shop_edges[i],shop_edges[i+1])
			if at.distance_squared_to(hit)<.29*.29:
				return true
	if absf(foot_y-4.)<.65 and at.x>180. and at.x<190. and at.y< -70. and at.y> -75.:
		for i in range(0,corner_edges.size(),2):
			var closest := Geometry2D.get_closest_point_to_segment(at,corner_edges[i],corner_edges[i+1])
			if at.distance_squared_to(closest)<.365*.365:
				return true
	if studio_front.size()==2:
		var closest := Geometry2D.get_closest_point_to_segment(at,studio_front[0],studio_front[1])
		if at.distance_squared_to(closest)<0.30*0.30:
			return true
	for pot in pots:
		if absf(pot.y-foot_y)<0.45 and at.distance_squared_to(Vector2(pot.x,pot.z))<0.4*0.4:
			return true
	for post in lamp_posts:
		if absf(post.y-foot_y)<1.8 and at.distance_squared_to(Vector2(post.x,post.z))<0.36*0.36:
			return true
	return false
