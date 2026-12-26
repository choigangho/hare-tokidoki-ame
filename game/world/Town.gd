extends "res://world/Alley.gd"
## 역 뒤 선로 옆길에서 건널목·골목으로 갈라지는 첫 구간.
const Quay := preload("res://world/districts/harbor/Quay.gd")
const Districts := preload("res://world/Districts.gd")
const PowerLine := preload("res://world/districts/school/SchoolLine.gd")
const RailFinish := preload("res://world/railway/RailFinish.gd")
const Tracks := preload("res://world/railway/Tracks.gd")
const Walk := preload("res://player/Walk.gd")
const MESH_ROOT := "res://assets/map/mesh/"
const Citrus := preload("res://world/nature/Citrus.gd")
const WestViews := preload("res://world/districts/west/WestViews.gd")
const WestBend := preload("res://world/districts/west/WestBend.gd")
const WestPark := preload("res://world/districts/west/WestPark.gd")
const SummitRest := preload("res://world/districts/hillside/SummitRest.gd")
const NetLane := preload("res://world/districts/harbor/NetLane.gd")
const TreeLane := preload("res://world/districts/harbor/TreeLane.gd")
const HarborSeat := preload("res://world/districts/harbor/HarborSeat.gd")
const RidgeSeat := preload("res://world/districts/hillside/RidgeSeat.gd")
const Underpass := preload("res://world/roads/Underpass.gd")
const StationGarden := preload("res://world/districts/station/StationGarden.gd")
const StationStop := preload("res://world/districts/station/StationStop.gd")
const NorthRest := preload("res://world/districts/hillside/NorthRest.gd")
const TrainSeat := preload("res://world/railway/TrainSeat.gd")
const Grove := preload("res://world/districts/hillside/Grove.gd")
const Garden := preload("res://world/districts/school/SchoolGarden.gd")
const Overlook := preload("res://world/districts/hillside/Overlook.gd")
var sitting := false
var sit_time := 0.
var rest_eye := Overlook.REST
var rest_view := Overlook.SEA
var start_angle := Vector2.ZERO
const HarborStop := preload("res://world/roads/Stop.gd")
var harbor_stop: HarborStop
var waterfront: Quay
var seat_hint: Label
var rooms: HareRooms
var walking_fov := 75.0
var walker := Walk.new()
var previous_eye := Vector3.ZERO
var previous_sit := 0.
var preview := false
var agent_render := "--agent-render" in OS.get_cmdline_user_args()

const PhotoStudio := preload("res://world/districts/east/Studio.gd")
var studio: PhotoStudio

func pot(at: Vector3,radius: float,color: String) -> void:
	super.pot(at,radius,color)
	walker.pots.append(at)

var measure_f6 := false

func mark_f6(stage: String) -> void:
	if measure_f6:
		print("[timing] ",stage," ",Time.get_ticks_msec())

func capture_f6(village: Districts) -> void:
	port_facades(village)
	port_houses(village)
	limit_distant_details()
	preview = true
	mark_f6("ready")
	await capture_views(village,false,true)

func _ready() -> void:
	var args_f6 := OS.get_cmdline_user_args()
	var cells := args_f6.find("--f6-cells")
	var fast := cells>=0 and "--f6-fast" in args_f6
	measure_f6 = cells>=0
	mark_f6("start")
	if cells<0:
		HareAhead.start()
	var early: HareFinish = null
	if cells<0 and DisplayServer.get_name()!="headless" and "--old-look" not in args_f6 and FileAccess.file_exists("res://generated/trees.json"):
		early = HareFinish.new()
		early.prepare()
	build_alley(true,fast)
	mark_f6("alley")
	var village := Districts.new()
	village.name = "Districts"
	if cells>=0:
		if cells+1>=args_f6.size() or not args_f6[cells+1].is_absolute_path() or not (
			"--shot" in args_f6 and "--n288" in args_f6 and args_f6.find("--select-east")>cells+1
		):
			get_tree().quit(2)
			return
		village.local_folder = args_f6[cells+1]
	var full := village.build()
	mark_f6("cells")
	if cells>=0 and not full:
		get_tree().quit(2)
		return
	if full:
		add_child(village)
		if fast:
			print("[f6] fast")
			# N288은 보행 높이만 사용한다. LN144와 역 시설은 촬영 시야 밖이다.
			walker.load_map()
			if walker.heightmap.is_empty():
				get_tree().quit(2)
				return
			build_hills(village,-1,true)
			await capture_f6(village)
			return
		walker.pots.append_array(village.pots)
		# LN092 바다 쪽 포장 끝에서 9 cm 안쪽. 굽이의 넓어진 모서리도 따라간다.
		road_fence(PackedVector3Array([
			Vector3(100.65,45.50,-124.77),Vector3(99.33,45.79,-124.49),
			Vector3(97.60,46.09,-123.71),Vector3(96,46.30,-122.98),
			Vector3(94.40,46.46,-122.26),Vector3(92.80,46.59,-121.53),
			Vector3(92,46.61,-121.17),Vector3(90.16,46.40,-120.34),
			Vector3(89.50,46.37,-120.40),Vector3(88.34,46.28,-121.66),
			Vector3(87.27,46.44,-122.89),Vector3(86.51,46.69,-123.76),
			Vector3(85.63,46.95,-124.47)]),true)
	else:
		village.free()
		load_street("SM_Paths.glb")
		block(Vector3(180,1.4,-22),Vector3(174,3.0,106),"877c68","Concrete048")
		block(Vector3(176,2.6,-67),Vector3(55,1.8,16),"a49780","Concrete034")
	var finish := RailFinish.new() if full and village.ballast_texture() else null
	load_street("finish/SM_Finish_C1.glb",finish)
	if finish:
		finish.finish(village.ballast_texture(),village.surface_texture("Concrete048"),village.surfaces.get("Asphalt031"))
	var track_line := PowerLine.new()
	add_child(track_line)
	if full:
		track_line.concrete = village.surface_texture("Concrete048")
	track_line.build_track_posts()
	walker.lamp_posts.append_array(PowerLine.TRACK_POSTS)
	mark_f6("tracks")
	const NorthRow := preload("res://world/districts/west/NorthRow.gd")
	var bay_index := -1
	for house: Dictionary in world.houses:
		if house.id=="B2367":
			bay_index = house_polys.size()
		if house.id in ["B2385","B2386","B2388","B2390","B2392"]:
			continue
		# B2086은 마당까지 포함한다. 건물과 계단 경계는 보행면에 따로 구웠다. B2401은 N344 주차면으로 열었다.
		if full and house.id in ["B2086","B2401"]:
			continue
		if full and house.id not in NorthRow.SHOPS and house.id in preload("res://world/districts/station/StationRow.gd").HOUSES:
			var station_row := preload("res://world/districts/station/StationRow.gd").new()
			add_child(station_row)
			station_row.build(house,village.surface_texture("Wood098"),walker.shop_edges)
		if full and house.id=="B2292":
			# 큰길 서쪽 끝 여섯 집 (N366·N369·N370)
			var park_row := preload("res://world/districts/west/ParkRow.gd").new()
			add_child(park_row)
			park_row.build(walker.shop_edges,village.surface_texture("Wood098"))
			preload("res://world/districts/west/ParkCorner.gd").raise(self,walker.shop_edges,village.surface_texture("Wood098"))
			var step_corner := preload("res://world/districts/west/StepCorner.gd").new()
			add_child(step_corner)
			step_corner.build(walker.shop_edges,village.surface_texture("Wood098"))
		if full and house.id in ["B2491","B2492"]:
			var sides := [2,1,0] if house.id=="B2491" else [3,4]
			for side: int in sides:
				var shop := preload("res://world/districts/shopping/Kiriya.gd").new()
				add_child(shop)
				shop.stone = village.surfaces.get("Concrete034")
				var width := shop.build(house,side)
				walker.pots.append_array(shop.pots)
				var depth := .42 if house.id=="B2492" else .12
				for x: float in [.13,width-.13]:
					var pt := shop.to_global(Vector3(x,0,depth))
					walker.shop_edges.append(Vector2(pt.x,pt.z))
		if full and house.id=="B2232":
			walker.bindery = preload("res://world/districts/shopping/Bindery.gd").new()
			add_child(walker.bindery)
			walker.bindery.build(house,village.surface_texture("Concrete048"))
		if full and house.id in ["B2341","B2342"]:
			var porch := preload("res://world/districts/hillside/LanePorch.gd").new()
			add_child(porch)
			porch.build(house,village.surface_texture("Concrete048"))
			walker.lane_porches.append(porch)
		if full and house.id=="B2097":
			var upper_entry := preload("res://world/districts/hillside/UpperEntry.gd").new()
			add_child(upper_entry)
			upper_entry.build(house,village.surface_texture("Concrete048"))
			walker.upper_entry = upper_entry
		if full and house.id=="B2350":
			var stair_porch := preload("res://world/districts/hillside/StairPorch.gd").new()
			add_child(stair_porch)
			walker.stair_porch = stair_porch
			stair_porch.build(house,village.surface_texture("Wood098"),village.surface_texture("Concrete048"),village.finish("Masonry"))
		if full and house.id=="B2347":
			var balcony := preload("res://world/districts/school/GymBalcony.gd").new()
			add_child(balcony)
			balcony.hillside(house)
		if full and house.id=="B2559":
			var fish_shop := preload("res://world/districts/harbor/FishShop.gd").new()
			fish_shop.name = "FishShop"
			add_child(fish_shop)
			fish_shop.timber = village.surface_texture("Wood098")
			fish_shop.build(house)
			walker.port_windows.append(fish_shop)
			var tea := preload("res://world/districts/hillside/TeaDoor.gd").new()
			add_child(tea)
			tea.concrete = village.surfaces.get("Concrete034")
			tea.timber = village.surface_texture("Wood098")
			tea.build(house)
			walker.tea = tea
		if full and house.id in ["B2432","B2433","B2436"]:
			var passage := preload("res://world/districts/shopping/MarketPass.gd").new()
			passage.name = "MarketPass"+str(house.id)
			add_child(passage)
			passage.build(house,village.surface_texture("Wood098"))
			if house.id=="B2436":
				walker.market_store = passage
		if full and house.id=="B2432":
			var garden := preload("res://world/districts/shopping/TrackGarden.gd").new()
			garden.name = "TrackGarden"
			add_child(garden)
			garden.build(house,village.surface_texture("Wood098"),village.surface_texture("Concrete048"))
			walker.track_garden = garden
		if full and house.id=="B2430":
			var shops := preload("res://world/districts/shopping/TrackShops.gd").new()
			shops.name = "TrackShops"
			add_child(shops)
			shops.dress(house,village.surface_texture("Wood098"),village.surface_texture("Concrete048"),walker.shop_edges)
			walker.track_shops = shops
			var fork := preload("res://world/districts/harbor/MarketFork.gd").new()
			fork.name = "MarketFork"
			add_child(fork)
			fork.build(walker,village.surface_texture("Wood098"))
		if full and house.id=="B2557":
			var lane := preload("res://world/districts/shopping/BakeryLane.gd").new()
			lane.name = "BakeryLane"
			add_child(lane)
			lane.furnish(house,walker)
		if full and house.id=="B2558":
			var bakery := preload("res://world/districts/shopping/Bakery.gd").new()
			bakery.name = "Bakery"
			add_child(bakery)
			bakery.build(house,walker,village)
		if house.id == "B2376" and full:
			var sweets := preload("res://world/districts/shopping/LemonShop.gd").new()
			add_child(sweets)
			sweets.build(house)
		if house.id == "B2272" and full:
			var glory := preload("res://world/nature/Glory.gd").new()
			add_child(glory)
			glory.build(house)
		if house.id == "B2356" and full:
			var dye := preload("res://world/districts/shopping/Dye.gd").new()
			add_child(dye)
			dye.build(house)
		if house.id=="B2393" and full:
			var corner := preload("res://world/districts/school/BathCorner.gd").new()
			add_child(corner)
			corner.dress(house,village.finish("Window"))
		if house.id=="B2380" and full:
			walker.tide_cafe = Walk.TideCafe.new()
			add_child(walker.tide_cafe)
			village.plant_groups(walker.tide_cafe.build(house,village.surface_texture("Wood098"),village.finish("Masonry")))
		if house.id == "B2381" and full:
			var bath := preload("res://world/districts/shopping/Bath.gd").new()
			add_child(bath)
			bath.build(house,village.surface_texture("Concrete048"))
			walker.bath = bath
			walker.pots.append(Vector3(194.76,19.32,-122.32))
		if house.id == "B2397" and full:
			var trackside := preload("res://world/railway/Trackside.gd").new()
			add_child(trackside)
			trackside.build(house)
			walker.trackside = trackside
		if house.id == "B2373" and full:
			studio = PhotoStudio.new()
			add_child(studio)
			studio.build(house,village.surface_texture("Wood098"),village.surface_texture("Concrete048"))
			if "--studio-2036" in OS.get_cmdline_user_args():
				studio.set_year(2036)
			for x: float in [2.52,6.43]:
				var point := studio.to_global(Vector3(x,0,0.405))
				walker.studio_front.append(Vector2(point.x,point.z))
		if not full and house.id in ["B2358","B2367","B2368","B2371","B2372","B2373","B2406","B2410","B2411"]:
			build_house(house)
		var shape := PackedVector2Array()
		for j in range(house.poly.size()-1):
			var p: Array = house.poly[j]
			shape.append(Vector2(p[0],p[1]))
		if full and house.id=="B2400":
			shape = NorthRow.shutter_outline()
		house_polys.append(shape)
	for poly in house_polys:
		walker.add_home(poly)
	# 차도 북쪽 가장자리에서 LN144의 첫 단면까지
	var west := Vector3(184.4,3.898,-71.0)
	var east := Vector3(189.18,4.016,-71.0)
	var near_l := Vector3(184.46,4.51,-73.97)
	var near_r := Vector3(188.18,4.38,-73.97)
	lane_panel([west,east,near_r,near_l])
	lane_panel([near_l,near_r,lane_edge(0,1.),lane_edge(0,-1.)])
	entrance_grate(west,east,near_r)
	surface([west,east,east-Vector3.UP*.2,west-Vector3.UP*.2],[0,1,2,0,2,3],"817f78","Concrete048")
	for pair: Array in [[near_l,west],[east,near_r]]:
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		surface([a,b,b-Vector3.UP,a-Vector3.UP],[0,1,2,0,2,3],"aaa194","Concrete048")
		beam(a-Vector3.UP*.046,b-Vector3.UP*.046,.12,.134,"aaa8a0","Concrete034")
	backdrop(full)
	walker.configure(world,line,stair_start,landing,full)
	if full:
		var row := NorthRow.new()
		add_child(row)
		row.street(walker.shop_edges,walker.shop_landings)
		village.plant_groups(row.beds)
	mark_f6("roads")
	if full:
		build_hills(village,bay_index,false)
		if cells>=0:
			await capture_f6(village)
			return
		walker.hill.school_plots.verge(walker.height_at)
		var tile_garden := preload("res://world/districts/hillside/TileGarden.gd").new()
		add_child(tile_garden)
		tile_garden.terrace(village.finish("Blockwork"),village.surface_texture("Concrete048"))
		var school_line := PowerLine.new()
		add_child(school_line)
		school_line.concrete = village.surface_texture("Concrete048")
		school_line.build()
		var porch := preload("res://world/districts/school/SchoolPorch.gd").new()
		add_child(porch)
		porch.build(village.surface_texture("Wood098"))
		var entry_porch := preload("res://world/districts/school/SchoolPorch.gd").new()
		add_child(entry_porch)
		entry_porch.entry(porch.timber)
		walker.lamp_posts.append_array(school_line.POSTS)
		var lower_line := PowerLine.new()
		add_child(lower_line)
		lower_line.concrete = village.surface_texture("Concrete048")
		lower_line.build(lower_line.LOWER_POSTS,lower_line.LOWER_HOMES)
		walker.lamp_posts.append_array(lower_line.LOWER_POSTS)
		var port_line := PowerLine.new()
		add_child(port_line)
		port_line.concrete = school_line.concrete
		port_line.build(PowerLine.PORT_POSTS,PowerLine.PORT_HOMES)
		walker.lamp_posts.append_array(PowerLine.PORT_POSTS)
		var ridge_line := preload("res://world/districts/hillside/RidgeLine.gd").new()
		add_child(ridge_line)
		ridge_line.concrete = school_line.concrete
		ridge_line.build_ridge()
		var ridge_laundry := preload("res://world/districts/hillside/RidgeLaundry.gd").new()
		add_child(ridge_laundry)
		ridge_laundry.build(village.finish("Window"),village.surface_texture("Concrete034"))
		var orchard_house := preload("res://world/districts/hillside/OrchardHouse.gd").new()
		add_child(orchard_house)
		orchard_house.back_wall(village.finish("Window"))
		walker.lamp_posts.append_array(ridge_line.BANK)
		var lookout := Overlook.new()
		add_child(lookout)
		lookout.build()
		var lemon := Overlook.new()
		add_child(lemon)
		lemon.build(true)
		var grove := Grove.new()
		add_child(grove)
		grove.build()
		var culvert := preload("res://world/districts/harbor/WaterGate.gd").new()
		add_child(culvert)
		culvert.build(world.channel.portal.stair)
		seat_hint = Label.new()
		walking_fov = camera.fov
		seat_hint.text = "E"
		seat_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var keycap := StyleBoxFlat.new()
		keycap.bg_color = Color(.085,.107,.102,.70)
		keycap.border_color = Color(.96,.91,.79,.66)
		keycap.set_border_width_all(1)
		keycap.set_corner_radius_all(6)
		seat_hint.add_theme_stylebox_override("normal",keycap)
		seat_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		seat_hint.hide()
		add_child(seat_hint)
		seat_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		seat_hint.offset_left = -16
		seat_hint.offset_right = 16
		seat_hint.offset_top = -72
		seat_hint.offset_bottom = -40
		rooms = HareRooms.new()
		rooms.name = "Rooms"
		add_child(rooms)
		rooms.build(self)
		var dock := walker.hill.get_node_or_null("Quay") as Quay
		if dock:
			waterfront = dock
			dock.dress_deck(village.materials)
			var nets := NetLane.new()
			nets.name = "NetLane"
			add_child(nets)
			nets.build(walker,village.surface_texture("Wood098"),village.materials["Soil"])
			walker.net_rack = PackedVector2Array(nets.RACK)
			walker.shore_entry = Walk.ShoreSteps.new()
			walker.shore_entry.name = "ShoreSteps"
			add_child(walker.shore_entry)
			walker.shore_entry.build(nets.timber,village.surface_texture("Concrete048"))
			village.plant_groups(walker.shore_entry.bank())
			var flower_boat := Walk.FlowerBoat.new()
			flower_boat.name = "FlowerBoat"
			add_child(flower_boat)
			flower_boat.build()
			if dock.park_paths.size()==2:
				walker.market_park = Walk.MarketPark.new()
				add_child(walker.market_park)
				village.plant_groups(walker.market_park.build(dock.park_paths,village.materials["Soil"],walker.grid_height))
			harbor_stop = dock.get_node_or_null("Stop") as HarborStop
		var ferry := village.get_node_or_null("Ferry")
		var kites := preload("res://world/weather/Kite.gd").new()
		kites.name = "Kites"
		village.add_child(kites)
		var cats: Node3D = preload("res://world/animals/Cats.gd").new()
		cats.name = "Cats"
		add_child(cats)
		cats.build(walker,line,get_node_or_null("FishShop"))
		if dock and ferry:
			var boat_pos := dock.to_global(dock.berth)
			var along := dock.global_basis.x
			ferry.water.set_shader_parameter("berth",Vector4(boat_pos.x,boat_pos.z,along.x,along.z))
			var afloat := HareAfloat.new()
			afloat.name = "Afloat"
			add_child(afloat)
			# 매어 둔 배와 부표는 뒤에 놓이므로 마을을 다 지은 다음에 모은다.
			afloat.build.call_deferred(self,ferry.water,dock)
		walker.pots.append_array(walker.hill.porch_pots)
		walker.ridge_porch = Walk.RidgePorch.new()
		add_child(walker.ridge_porch)
		walker.ridge_porch.build(village.surface_texture("Wood098"))
		walker.lookout_porch = Walk.LookoutPorch.new()
		add_child(walker.lookout_porch)
		walker.lookout_porch.build(village.surface_texture("Wood098"))
		walker.fork_porch = Walk.ForkPorch.new()
		add_child(walker.fork_porch)
		walker.fork_porch.build(village.surface_texture("Wood098"))
		walker.bend_entry = Walk.BendEntry.new()
		add_child(walker.bend_entry)
		walker.bend_entry.build(village.surface_texture("Wood098"))
		walker.bank_entry = Walk.BankEntry.new()
		add_child(walker.bank_entry)
		walker.bank_entry.build(village.surface_texture("Wood098"))
		var board := preload("res://world/districts/shopping/Corner.gd").new()
		add_child(board)
		board.build(walker)
		var flowers := preload("res://world/districts/shopping/Corner.gd").new()
		add_child(flowers)
		flowers.garden(walker)
		walker.press = Walk.Press.new()
		add_child(walker.press)
		walker.press.build(world.roads,walker.height_at)
		var orchard_corner := preload("res://world/districts/hillside/OrchardCorner.gd").new()
		add_child(orchard_corner)
		orchard_corner.timber = village.surface_texture("Wood098")
		orchard_corner.build()
		for upper: bool in [true,false]:
			var bend := preload("res://world/districts/shopping/DyeBend.gd").new()
			add_child(bend)
			bend.ledge(upper)
		plant(ProjectSettings.globalize_path("res://assets/map/").simplify_path()+"/","kaki",Vector3(143.875,22.59,-100.875),.69)
		school_road(world.roads)
		var rail_garden := preload("res://world/railway/RailGarden.gd").new()
		add_child(rail_garden)
		rail_garden.build()
		var rail_landing := preload("res://world/railway/RailLanding.gd").new()
		rail_landing.name = "RailLanding"
		add_child(rail_landing)
		village.plant_groups(rail_landing.build(village.finish("Masonry")))
		var rail_homes := preload("res://world/railway/RailHomes.gd").new()
		rail_landing.add_child(rail_homes)
		village.plant_groups(rail_homes.dress(village.finish("Blockwork"),village.surface_texture("Concrete048")))
		var stone_lane := preload("res://world/districts/hillside/StoneLane.gd").new()
		stone_lane.name = "StoneLane"
		add_child(stone_lane)
		stone_lane.build(village.finish("Masonry"))
		port_facades(village)
		var noodles := preload("res://world/districts/shopping/NoodleShop.gd").new()
		add_child(noodles)
		noodles.timber = village.surface_texture("Wood098")
		noodles.build()
		port_houses(village)
		var verge := preload("res://world/districts/west/WestVerge.gd").new()
		add_child(verge)
		verge.build(village.finish("Masonry"),walker.west_edge)
		var records := preload("res://world/districts/shopping/RecordShop.gd").new()
		add_child(records)
		records.build(village.surface_texture("Wood098"),village.finish("Masonry"))
		var bend := WestBend.new()
		add_child(bend)
		bend.build(village.surface_texture("Wood098"))
		var slope_home := preload("res://world/districts/west/SlopeHome.gd").new()
		add_child(slope_home)
		slope_home.build(village.surface_texture("Concrete048"))
		var red_home := preload("res://world/districts/west/RedHome.gd").new()
		add_child(red_home)
		red_home.build(village.surface_texture("Concrete048"))
		var wall_homes := preload("res://world/districts/west/WallHomes.gd").new()
		add_child(wall_homes)
		wall_homes.build(village.surface_texture("Concrete048"))
		var corner_home := preload("res://world/districts/west/CornerHome.gd").new()
		add_child(corner_home)
		corner_home.build(village.surface_texture("Concrete048"))
		var mortar_home := preload("res://world/districts/west/MortarHome.gd").new()
		add_child(mortar_home)
		mortar_home.build(village.surface_texture("Concrete048"))
		var grey_home := preload("res://world/districts/west/GreyHome.gd").new()
		add_child(grey_home)
		grey_home.build(village.surface_texture("Concrete048"),walker.hill)
		var music := Walk.MusicWindow.new()
		add_child(music)
		music.build(village.surface_texture("Wood098"),village.surface_texture("Concrete048"))
		var park_stop := Walk.ParkStop.new()
		add_child(park_stop)
		village.plant_groups(park_stop.build(village.surface_texture("Concrete048")))
		walker.rail_yards = Walk.RailYards.new()
		add_child(walker.rail_yards)
		village.plant_groups(walker.rail_yards.dress())
		for cover: Dictionary in world.canopies:
			if cover.id=="B2301":
				var chimes := Walk.ChimeLane.new()
				add_child(chimes)
				village.plant_groups(chimes.build(cover.poly,village.surface_texture("Concrete048"),village.surface_texture("Wood098")))
			elif cover.id=="B2317":
				walker.park_cycles = Walk.ParkCycles.new()
				add_child(walker.park_cycles)
				walker.park_cycles.fit(cover.poly,village.surface_texture("Concrete048"))
		var shade := Walk.RailShade.new()
		add_child(shade)
		shade.build_shade(village.surface_texture("Wood098"))
		var boundary := Walk.RailShade.border(walker.grid_height)
		var wire := Tracks.new()
		add_child(wire)
		wire.wire_fence(boundary)
		wire.finish_parts()
		for post in boundary:
			walker.park_edge.append(Vector2(post.x,post.z))
		village.plant_groups(Walk.RailShade.verge(boundary,walker.grid_height))
		var park_walk := Walk.ParkWalk.new()
		add_child(park_walk)
		village.plant_groups(park_walk.build(village.surface_texture("Concrete048")))
		var park := WestPark.new()
		add_child(park)
		park.build(village.surface_texture("Wood098"),walker.height_at,village.surface_texture("Concrete048"))
		var car_park := preload("res://world/roads/CarPark.gd").new()
		car_park.name = "CarPark"
		add_child(car_park)
		car_park.lay(village)
		var plaza := preload("res://world/roads/Plaza.gd").new()
		plaza.name = "Plaza"
		add_child(plaza)
		plaza.lay(village)
		if DisplayServer.get_name() != "headless":
			var plaza_mirror := preload("res://world/districts/hillside/BendMirror.gd").new()
			add_child(plaza_mirror)
			plaza_mirror.build(camera,plaza.mirror_foot(),-PI*.5,false,true)
		var high_street := preload("res://world/districts/east/HighStreet.gd").new()
		high_street.name = "HighStreet"
		add_child(high_street)
		high_street.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(high_street.posts(walker.height_at))
		var street_mouth := preload("res://world/districts/east/StreetMouth.gd").new()
		street_mouth.name = "StreetMouth"
		add_child(street_mouth)
		street_mouth.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(street_mouth.posts(walker.height_at))
		var street_mid := preload("res://world/districts/east/StreetMid.gd").new()
		street_mid.name = "StreetMid"
		add_child(street_mid)
		street_mid.build(world,village,walker.height_at)
		var tea_row := preload("res://world/districts/east/TeaRow.gd").new()
		tea_row.name = "TeaRow"
		add_child(tea_row)
		tea_row.build(world,village,walker.height_at)
		var street_east := preload("res://world/districts/east/StreetEast.gd").new()
		street_east.name = "StreetEast"
		add_child(street_east)
		street_east.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(street_east.feet)
		var stair_front := preload("res://world/districts/east/StairFront.gd").new()
		stair_front.name = "StairFront"
		add_child(stair_front)
		stair_front.build(world,village,walker.height_at)
		var stair_corner := preload("res://world/districts/east/StairCorner.gd").new()
		stair_corner.name = "StairCorner"
		add_child(stair_corner)
		stair_corner.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(stair_corner.feet)
		var back_lane := preload("res://world/districts/east/BackLane.gd").new()
		back_lane.name = "BackLane"
		add_child(back_lane)
		back_lane.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(back_lane.feet)
		var rear_walls := preload("res://world/districts/east/RearWalls.gd").new()
		rear_walls.name = "RearWalls"
		add_child(rear_walls)
		rear_walls.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(rear_walls.feet)
		var lane_south := preload("res://world/districts/east/LaneSouth.gd").new()
		lane_south.name = "LaneSouth"
		add_child(lane_south)
		lane_south.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(lane_south.feet)
		var lane_shore := preload("res://world/districts/east/LaneShore.gd").new()
		lane_shore.name = "LaneShore"
		add_child(lane_shore)
		lane_shore.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(lane_shore.feet)
		var lane_mouth := preload("res://world/districts/east/LaneMouth.gd").new()
		lane_mouth.name = "LaneMouth"
		add_child(lane_mouth)
		lane_mouth.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(lane_mouth.feet)
		var sea_walk := preload("res://world/districts/east/SeaWalk.gd").new()
		sea_walk.name = "SeaWalk"
		add_child(sea_walk)
		sea_walk.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(sea_walk.feet)
		var sea_tower := preload("res://world/districts/east/SeaTower.gd").new()
		sea_tower.name = "SeaTower"
		add_child(sea_tower)
		sea_tower.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(sea_tower.feet)
		var sea_lot := preload("res://world/districts/east/SeaLot.gd").new()
		sea_lot.name = "SeaLot"
		add_child(sea_lot)
		sea_lot.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(sea_lot.feet)
		var sea_loft := preload("res://world/districts/east/SeaLoft.gd").new()
		sea_loft.name = "SeaLoft"
		add_child(sea_loft)
		sea_loft.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(sea_loft.feet)
		var sea_side := preload("res://world/districts/east/SeaSide.gd").new()
		sea_side.name = "SeaSide"
		add_child(sea_side)
		sea_side.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(sea_side.feet)
		var arcade := preload("res://world/districts/east/Arcade.gd").new()
		arcade.name = "Arcade"
		add_child(arcade)
		arcade.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(arcade.feet)
		# 상점가 동쪽 끝 임시 가림막. 상점가를 더 이으면 이 다섯 줄과 ArcadeEnd.gd 를 지운다.
		var arcade_end := preload("res://world/districts/east/ArcadeEnd.gd").new()
		arcade_end.name = "ArcadeEnd"
		add_child(arcade_end)
		arcade_end.stand(village,walker.height_at,walker.hill)
		walker.lamp_posts.append_array(arcade_end.feet)
		sunbeams = HareSunbeams.new()
		add_child(sunbeams)
		sunbeams.build(walker.grove,arcade)
		var step_tea := preload("res://world/districts/hillside/StepTea.gd").new()
		add_child(step_tea)
		step_tea.build()
		var gym_notes := preload("res://world/districts/school/GymNotes.gd").new()
		add_child(gym_notes)
		gym_notes.build()
		var clock_shop := preload("res://world/districts/east/ClockShop.gd").new()
		add_child(clock_shop)
		clock_shop.build()
		var reed_house := preload("res://world/districts/hillside/ReedHouse.gd").new()
		add_child(reed_house)
		reed_house.build()
		var balcony := preload("res://world/districts/school/GymBalcony.gd").new()
		add_child(balcony)
		balcony.build()
		var homes := preload("res://world/districts/hillside/NorthHomes.gd").new()
		add_child(homes)
		homes.build(village)
		var rear := preload("res://world/districts/shrine/ShrineGarden.gd").new()
		add_child(rear)
		rear.build(village)
		var landing := preload("res://world/districts/hillside/GroveLanding.gd").new()
		add_child(landing)
		landing.build()
		if DisplayServer.get_name() != "headless":
			var mirror := preload("res://world/districts/hillside/BendMirror.gd").new()
			add_child(mirror)
			mirror.build(camera,Vector3(214.64,17.77,-155.74),-.63)
			var school_mirror := preload("res://world/districts/west/SchoolMirror.gd").new()
			add_child(school_mirror)
			school_mirror.attach(camera)
			school_mirror.junction(camera)
			var hill_mirror := preload("res://world/districts/hillside/BendMirror.gd").new()
			add_child(hill_mirror)
			hill_mirror.build(camera,Vector3(25.89,75.71,-220.98),.81)
			var fork_mirror := preload("res://world/districts/hillside/BendMirror.gd").new()
			add_child(fork_mirror)
			fork_mirror.build(camera,Vector3(47.21,30.07,-96.325),.28,true)
			var port_mirror := preload("res://world/districts/hillside/BendMirror.gd").new()
			add_child(port_mirror)
			port_mirror.build(camera,Vector3(8.52,60.97,-195.91),-2.36)
		var west_avenue := preload("res://world/roads/WestAvenue.gd").new()
		west_avenue.road_material = village.finish("Paving")
		west_avenue.name = "WestAvenue"
		add_child(west_avenue)
		west_avenue.build(world.roads,walker,village.surfaces.get("Asphalt031"))
		var park_line := PowerLine.new()
		add_child(park_line)
		park_line.concrete = school_line.concrete
		park_line.build(west_avenue.PARK_POSTS,west_avenue.SHOP_HOOKS)
		west_avenue.cool_posts(park_line)
		walker.lamp_posts.append_array(west_avenue.PARK_POSTS)
		road_fence(west_avenue.guard.slice(0,west_avenue.split),false,true)
		road_fence(west_avenue.guard.slice(west_avenue.split),false,true)
		var underpass := Underpass.new()
		add_child(underpass)
		underpass.build(village.surface_texture("Concrete048"))
		walker.station_garden = StationGarden.new()
		add_child(walker.station_garden)
		walker.station_garden.soil = village.finish("Soil")
		walker.station_garden.build(village.surface_texture("Wood098"),village.finish("Masonry"),walker.grid_height,village.surface_texture("Concrete048"))
		var station_edge := preload("res://world/districts/station/StationEdge.gd").new()
		add_child(station_edge)
		station_edge.build(village.surface_texture("Wood098"))
		var corner_bank := preload("res://world/districts/station/CornerBank.gd").new()
		corner_bank.name = "CornerBank"
		add_child(corner_bank)
		corner_bank.build(village.surface_texture("Concrete048"))
		var sea_corner := preload("res://world/districts/station/SeaCorner.gd").new()
		sea_corner.name = "SeaCorner"
		sea_corner.road = village.finish("Paving")
		add_child(sea_corner)
		sea_corner.build(village.surface_texture("Concrete048"))
		var coast_line := PowerLine.new()
		add_child(coast_line)
		coast_line.concrete = village.surface_texture("Concrete048")
		coast_line.build(station_edge.POSTS,[])
		walker.lamp_posts.append_array(station_edge.POSTS)
		var station_stop := StationStop.new()
		add_child(station_stop)
		station_stop.build(village.surface_texture("Wood098"))
		var shore_row := preload("res://world/districts/harbor/ShoreRow.gd").new()
		add_child(shore_row)
		shore_row.build(village.surface_texture("Wood098"),village.surface_texture("Concrete048"))
		var sail_shop := preload("res://world/districts/harbor/ShoreRow.gd").new()
		add_child(sail_shop)
		sail_shop.closed_shop(shore_row.timber,shore_row.typeface)
		var avenue := preload("res://world/roads/Avenue.gd").new()
		avenue.name = "Avenue"
		avenue.soil = village.finish("Soil")
		add_child(avenue)
		avenue.build(world.roads,walker,village.surfaces.get("Asphalt031"))
		var west_road := preload("res://world/districts/east/WestRoad.gd").new()
		west_road.name = "WestRoad"
		add_child(west_road)
		west_road.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(west_road.feet)
		var station_road := preload("res://world/districts/east/StationRoad.gd").new()
		station_road.name = "StationRoad"
		add_child(station_road)
		station_road.build_road(village,walker.height_at)
		var backs := preload("res://world/districts/east/AvenueBacks.gd").new()
		backs.name = "AvenueBacks"
		add_child(backs)
		backs.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(backs.feet)
		var road_backs := preload("res://world/districts/east/RoadBacks.gd").new()
		road_backs.name = "RoadBacks"
		add_child(road_backs)
		road_backs.build(world,village,walker.height_at)
		var shops := preload("res://world/districts/east/AvenueShops.gd").new()
		shops.name = "AvenueShops"
		add_child(shops)
		shops.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(shops.feet)
		var hall := preload("res://world/districts/east/WhiteHall.gd").new()
		hall.name = "WhiteHall"
		add_child(hall)
		hall.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(hall.feet)
		walker.east_avenue = preload("res://world/roads/EastAvenue.gd").new()
		add_child(walker.east_avenue)
		walker.east_avenue.stone = village.surfaces.get("Concrete034")
		walker.east_avenue.build(world.roads,walker,village.surfaces.get("Asphalt031"))
		var sail_row := preload("res://world/districts/harbor/SailRow.gd").new()
		add_child(sail_row)
		sail_row.timber = village.surface_texture("Wood098")
		sail_row.build(world.roads,walker)
		var shrine_steps := preload("res://world/districts/east/ShrineSteps.gd").new()
		shrine_steps.name = "ShrineSteps"
		add_child(shrine_steps)
		shrine_steps.build_steps(walker.hill.shrine_steps,village,walker.height_at)
		walker.lamp_posts.append_array(shrine_steps.feet)
		var school_front := preload("res://world/districts/east/SchoolFront.gd").new()
		school_front.name = "SchoolFront"
		add_child(school_front)
		school_front.build_front(walker.hill.school_steps,village,walker.height_at)
		walker.lamp_posts.append_array(school_front.feet)
		var gate_house := preload("res://world/districts/east/GateHouse.gd").new()
		gate_house.name = "GateHouse"
		add_child(gate_house)
		gate_house.build_house(walker.hill.school_steps,village,walker.height_at)
		walker.lamp_posts.append_array(gate_house.feet)
		var school_steps := preload("res://world/districts/east/SchoolSteps.gd").new()
		school_steps.name = "SchoolSteps"
		add_child(school_steps)
		school_steps.build_steps_up(walker.hill.school_steps,village,walker.height_at)
		walker.lamp_posts.append_array(school_steps.feet)
		var alley_row := preload("res://world/districts/east/AlleyRow.gd").new()
		alley_row.name = "AlleyRow"
		add_child(alley_row)
		alley_row.build_row(village,walker.height_at)
		var tile_path := preload("res://world/districts/east/TilePath.gd").new()
		tile_path.name = "TilePath"
		add_child(tile_path)
		tile_path.build_path(village,walker.height_at)
		walker.lamp_posts.append_array(tile_path.feet)
		var school_pass := preload("res://world/districts/east/SchoolPass.gd").new()
		school_pass.name = "SchoolPass"
		add_child(school_pass)
		school_pass.build_pass(village,walker.height_at)
		walker.lamp_posts.append_array(school_pass.feet)
		var gym_lane := preload("res://world/districts/east/GymLane.gd").new()
		gym_lane.name = "GymLane"
		add_child(gym_lane)
		gym_lane.build_gym_lane(village,walker.height_at)
		walker.lamp_posts.append_array(gym_lane.feet)
		var shrine_yard := preload("res://world/districts/east/ShrineYard.gd").new()
		shrine_yard.name = "ShrineYard"
		add_child(shrine_yard)
		shrine_yard.build_yard(village,walker.height_at)
		walker.lamp_posts.append_array(shrine_yard.feet)
		var shrine_east := preload("res://world/districts/east/ShrineEast.gd").new()
		shrine_east.name = "ShrineEast"
		add_child(shrine_east)
		shrine_east.build_east(village,walker.height_at)
		walker.lamp_posts.append_array(shrine_east.feet)
		var shrine_lane := preload("res://world/districts/east/ShrineLane.gd").new()
		shrine_lane.name = "ShrineLane"
		add_child(shrine_lane)
		shrine_lane.build_lane(village,walker.height_at)
		walker.lamp_posts.append_array(shrine_lane.feet)
		var tea_lane := preload("res://world/districts/east/TeaLane.gd").new()
		tea_lane.name = "TeaLane"
		add_child(tea_lane)
		tea_lane.build_tea(village,walker.height_at)
		walker.lamp_posts.append_array(tea_lane.feet)
		var tin_row := preload("res://world/districts/east/TinRow.gd").new()
		tin_row.name = "TinRow"
		add_child(tin_row)
		tin_row.build_row(village,walker.height_at)
		walker.lamp_posts.append_array(tin_row.feet)
		var lane_row := preload("res://world/districts/east/LaneRow.gd").new()
		lane_row.name = "LaneRow"
		add_child(lane_row)
		lane_row.build_lane_row(village,walker.height_at)
		walker.lamp_posts.append_array(lane_row.feet)
		var lot_home := preload("res://world/districts/east/LotHome.gd").new()
		lot_home.name = "LotHome"
		add_child(lot_home)
		lot_home.build_home(village,walker.height_at)
		var gate_lane := preload("res://world/districts/east/GateLane.gd").new()
		gate_lane.name = "GateLane"
		add_child(gate_lane)
		gate_lane.build_gate(village,walker.height_at)
		walker.lamp_posts.append_array(gate_lane.feet)
		var gate_stone := preload("res://world/districts/east/GateStone.gd").new()
		gate_stone.name = "GateStone"
		add_child(gate_stone)
		gate_stone.build_stone(village,walker.height_at)
		walker.lamp_posts.append_array(gate_stone.feet)
		var school_stair := preload("res://world/districts/west/SchoolStair.gd").new()
		school_stair.name = "SchoolStair"
		add_child(school_stair)
		school_stair.build_stair(walker.hill.school_flight,village,walker.height_at,walker.hill.school_curb)
		var lookout_stair := preload("res://world/districts/west/LookoutStair.gd").new()
		lookout_stair.name = "LookoutStair"
		add_child(lookout_stair)
		lookout_stair.build_top(walker.hill,village,walker.height_at)
		var lookout_brow := preload("res://world/districts/west/LookoutBrow.gd").new()
		lookout_brow.name = "LookoutBrow"
		add_child(lookout_brow)
		lookout_brow.build_brow(walker.hill,village,walker.height_at)
		var lower_roofs := preload("res://world/districts/west/LowerRoofs.gd").new()
		lower_roofs.name = "LowerRoofs"
		add_child(lower_roofs)
		lower_roofs.build_roofs(walker.hill,village,walker.height_at)
		var vine_lane := preload("res://world/districts/west/VineLane.gd").new()
		vine_lane.name = "VineLane"
		add_child(vine_lane)
		vine_lane.build_vine(walker.hill,village,walker.height_at)
		var bank_fork := preload("res://world/districts/west/BankFork.gd").new()
		bank_fork.name = "BankFork"
		add_child(bank_fork)
		bank_fork.build_bank(village,walker.height_at)
		var school_yard := preload("res://world/districts/west/SchoolYard.gd").new()
		school_yard.name = "SchoolYard"
		add_child(school_yard)
		school_yard.build_yard(village,walker.height_at)
		for part: Array in [["ShadeFork",preload("res://world/districts/west/ShadeFork.gd")],["ShadeHomes",preload("res://world/districts/west/ShadeHomes.gd")],["ShadeFoot",preload("res://world/districts/west/ShadeFoot.gd")],["ShadeTop",preload("res://world/districts/west/ShadeTop.gd")]]:
			var forked: Node3D = part[1].new()
			forked.name = part[0]
			add_child(forked)
			forked.build_shade(village,walker.height_at)
		var school_terrace := preload("res://world/districts/west/SchoolTerrace.gd").new()
		school_terrace.name = "SchoolTerrace"
		add_child(school_terrace)
		school_terrace.build_terrace(walker.hill,village,walker.height_at)
		var hill_end := preload("res://world/districts/east/HillEnd.gd").new()
		hill_end.name = "HillEnd"
		add_child(hill_end)
		hill_end.build_hill_end(village,walker.height_at)
		walker.lamp_posts.append_array(hill_end.feet)
		# [구역 E01]
		var street_goods := preload("res://world/districts/east/StreetGoods.gd").new()
		street_goods.name = "StreetGoods"
		add_child(street_goods)
		street_goods.build_goods(world,village,walker.height_at)
		walker.lamp_posts.append_array(street_goods.feet)
		var mouth_goods := preload("res://world/districts/east/MouthGoods.gd").new()
		mouth_goods.name = "MouthGoods"
		add_child(mouth_goods)
		mouth_goods.build_mouth(world,walker.height_at)
		walker.lamp_posts.append_array(mouth_goods.feet)
		var mid_goods := preload("res://world/districts/east/MidGoods.gd").new()
		mid_goods.name = "MidGoods"
		add_child(mid_goods)
		mid_goods.build_mid(world,walker.height_at)
		walker.lamp_posts.append_array(mid_goods.feet)
		var east_goods := preload("res://world/districts/east/EastGoods.gd").new()
		east_goods.name = "EastGoods"
		add_child(east_goods)
		east_goods.build_east(world,walker.height_at)
		walker.lamp_posts.append_array(east_goods.feet)
		var rear_goods := preload("res://world/districts/east/RearGoods.gd").new()
		rear_goods.name = "RearGoods"
		add_child(rear_goods)
		rear_goods.build_rear(world,walker.height_at)
		walker.lamp_posts.append_array(rear_goods.feet)
		# [구역 E02]
		# [구역 E06] 자기 구역 줄 바로 아래에만 더한다(AGENTS.md 여러 구역 동시 작업)
		var school_road := preload("res://world/districts/east/SchoolRoad.gd").new()
		school_road.name = "SchoolRoad"
		add_child(school_road)
		school_road.build_road(village,walker.height_at,preload("res://world/roads/PlazaHouse.gd").home())
		walker.lamp_posts.append_array(school_road.feet)
		# [구역 E11]
		var shrine_corner := preload("res://world/districts/east/ShrineCorner.gd").new()
		shrine_corner.name = "ShrineCorner"
		add_child(shrine_corner)
		shrine_corner.build_corner(village,walker.height_at)
		walker.lamp_posts.append_array(shrine_corner.feet)
		var corner_east := preload("res://world/districts/east/CornerEast.gd").new()
		corner_east.name = "CornerEast"
		add_child(corner_east)
		corner_east.build_east(village,walker.height_at)
		walker.lamp_posts.append_array(corner_east.feet)
		var lane_rise := preload("res://world/districts/east/LaneRise.gd").new()
		lane_rise.name = "LaneRise"
		add_child(lane_rise)
		lane_rise.build_rise(village,walker.height_at)
		walker.lamp_posts.append_array(lane_rise.feet)
		var shrine_back := preload("res://world/districts/east/ShrineBack.gd").new()
		shrine_back.name = "ShrineBack"
		add_child(shrine_back)
		shrine_back.build_back(village,walker.height_at)
		# [구역 E14]
		for part: Array in [["EastStreet",preload("res://world/districts/east/EastStreet.gd")],["EastSouth",preload("res://world/districts/east/EastSouth.gd")],["HondoriGoods",preload("res://world/districts/east/HondoriGoods.gd")]]:
			var east_row: Node3D = part[1].new()
			east_row.name = part[0]
			add_child(east_row)
			east_row.build(world,village,walker.height_at)
			walker.lamp_posts.append_array(east_row.feet)
		# [구역 E15]
		var plaza_front := preload("res://world/districts/east/PlazaFront.gd").new()
		plaza_front.name = "PlazaFront"
		add_child(plaza_front)
		plaza_front.build_front(village,walker.height_at)
		walker.lamp_posts.append_array(plaza_front.feet)
		var stone_niche := preload("res://world/districts/east/StoneNiche.gd").new()
		stone_niche.name = "StoneNiche"
		add_child(stone_niche)
		stone_niche.build_niche(village)
		walker.lamp_posts.append_array(stone_niche.feet)
		# [구역 E25]
		# [구역 E35]
		for part: Array in [[preload("res://world/districts/east/PassClimb.gd"),"PassClimb","build_climb"],[preload("res://world/districts/east/ShrineFork.gd"),"ShrineFork","build_fork"]]:
			var place: Node3D = part[0].new()
			place.name = part[1]
			add_child(place)
			place.call(part[2],village,walker.height_at)
			walker.lamp_posts.append_array(place.feet)
		var lane_goods := preload("res://world/districts/east/LaneGoods.gd").new()
		lane_goods.name = "LaneGoods"
		add_child(lane_goods)
		lane_goods.build(walker.height_at)
		walker.lamp_posts.append_array(lane_goods.feet)
		# 서부 W18 N027·N013
		var ridge_lane := preload("res://world/districts/west/RidgeLane.gd").new()
		ridge_lane.name = "RidgeLane"
		add_child(ridge_lane)
		ridge_lane.build_ridge(village,walker.height_at)
		walker.lamp_posts.append_array(ridge_lane.feet)
		var ridge_goods := preload("res://world/districts/west/RidgeGoods.gd").new()
		ridge_goods.name = "RidgeGoods"
		add_child(ridge_goods)
		ridge_goods.build(walker.height_at)
		walker.lamp_posts.append_array(ridge_goods.feet)
		# 서부 W13 능선
		var stone_ridge := preload("res://world/districts/west/StoneRidge.gd").new()
		stone_ridge.name = "StoneRidge"
		add_child(stone_ridge)
		stone_ridge.build_stone(village,walker.height_at)
		walker.lamp_posts.append_array(stone_ridge.feet)
		var stone_goods := preload("res://world/districts/west/StoneGoods.gd").new()
		stone_goods.name = "StoneGoods"
		add_child(stone_goods)
		stone_goods.build(walker.height_at,stone_ridge.climb_at)
		walker.lamp_posts.append_array(stone_goods.feet)
		# 서부 W17 산 위 호텔 앞마당
		var hotel_yard := preload("res://world/districts/west/HotelYard.gd").new()
		hotel_yard.name = "HotelYard"
		add_child(hotel_yard)
		hotel_yard.build_hotel(village,walker.height_at)
		walker.lamp_posts.append_array(hotel_yard.feet)
		# 서부 W16 대숲 갈림길
		var bamboo_turn := preload("res://world/districts/west/BambooTurn.gd").new()
		bamboo_turn.name = "BambooTurn"
		add_child(bamboo_turn)
		bamboo_turn.build_turn(village,walker.height_at)
		walker.lamp_posts.append_array(bamboo_turn.feet)
		# 서부 W02 N218 빈집과 텃밭
		var empty_house := preload("res://world/districts/west/EmptyHouse.gd").new()
		empty_house.name = "EmptyHouse"
		add_child(empty_house)
		empty_house.build_house(village,walker.height_at)
		# [구역 E42]
		var shrine_west := preload("res://world/districts/east/ShrineWest.gd").new()
		shrine_west.name = "ShrineWest"
		add_child(shrine_west)
		shrine_west.build_west(village,walker.height_at)
		walker.lamp_posts.append_array(shrine_west.feet)
		# [구역 끝]
		var big_steps := preload("res://world/districts/east/BigSteps.gd").new()
		big_steps.name = "BigSteps"
		add_child(big_steps)
		big_steps.build_big(walker.hill.big_steps,village,walker.height_at)
		walker.lamp_posts.append_array(big_steps.feet)
		var steps_props := preload("res://world/districts/east/StepsProps.gd").new()
		steps_props.name = "StepsProps"
		add_child(steps_props)
		steps_props.build(walker.height_at)
		walker.lamp_posts.append_array(steps_props.feet)
		var tile_props := preload("res://world/districts/east/TileProps.gd").new()
		tile_props.name = "TileProps"
		add_child(tile_props)
		tile_props.build(walker.height_at)
		walker.lamp_posts.append_array(tile_props.feet)
		var alley_props := preload("res://world/districts/east/AlleyProps.gd").new()
		alley_props.name = "AlleyProps"
		add_child(alley_props)
		alley_props.build(walker.height_at)
		walker.lamp_posts.append_array(alley_props.feet)
		var alley_east := preload("res://world/districts/east/AlleyEastGoods.gd").new()
		alley_east.name = "AlleyEastGoods"
		add_child(alley_east)
		alley_east.build(walker.height_at)
		walker.lamp_posts.append_array(alley_east.feet)
		var hill_goods := preload("res://world/districts/east/HillGoods.gd").new()
		hill_goods.name = "HillGoods"
		add_child(hill_goods)
		hill_goods.build(walker.height_at)
		walker.lamp_posts.append_array(hill_goods.feet)
		var pass_props := preload("res://world/districts/east/PassProps.gd").new()
		pass_props.name = "PassProps"
		add_child(pass_props)
		pass_props.build(walker.height_at)
		walker.lamp_posts.append_array(pass_props.feet)
		var bank := preload("res://world/districts/east/EastBank.gd").new()
		add_child(bank)
		bank.timber = sail_row.timber
		bank.plaster = village.surfaces.get("Concrete034")
		bank.hillside()
		if full:
			var tree_lane := TreeLane.new()
			tree_lane.name = "TreeLane"
			add_child(tree_lane)
			tree_lane.build(village,walker)
		var crossing := Vector2(305,-135)
		for role: Dictionary in world.roles:
			if role.id == "SANDO_X":
				crossing = Vector2(role.at[0],-float(role.at[1]))
		var rail_posts := PackedVector3Array()
		for rail_line: Dictionary in world.rails:
			var tracks := Tracks.new()
			add_child(tracks)
			tracks.build(rail_line,crossing,village.ballast_texture())
			if not tracks.edge.is_empty():
				walker.track_edge = tracks.edge
				rail_posts = tracks.fence_posts
		var rail_walk := preload("res://world/districts/east/RailWalk.gd").new()
		rail_walk.name = "RailWalk"
		add_child(rail_walk)
		rail_walk.build(avenue,walker.east_avenue,rail_posts,village.surfaces.get("Asphalt031"))
		plaza_front.fence_foot(rail_posts)
		walker.lamp_posts.append_array(rail_walk.feet)
		var corner := preload("res://world/districts/east/AvenueCorner.gd").new()
		corner.name = "AvenueCorner"
		add_child(corner)
		corner.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(corner.feet)
		var bronze := preload("res://world/districts/east/BronzeRow.gd").new()
		bronze.name = "BronzeRow"
		add_child(bronze)
		bronze.build_row(village,walker.height_at)
		walker.lamp_posts.append_array(bronze.feet)
		var avenue_goods := preload("res://world/districts/east/AvenueGoods.gd").new()
		avenue_goods.name = "AvenueGoods"
		add_child(avenue_goods)
		avenue_goods.build(world,village,walker.height_at)
		walker.lamp_posts.append_array(avenue_goods.feet)
		var hill_terrace := preload("res://world/districts/east/HillTerrace.gd").new()
		hill_terrace.name = "HillTerrace"
		add_child(hill_terrace)
		hill_terrace.build_hill(village,walker.height_at)
		var upper_lane := preload("res://world/districts/east/UpperLane.gd").new()
		upper_lane.name = "UpperLane"
		add_child(upper_lane)
		upper_lane.build_lane(village,walker.height_at)
		walker.lamp_posts.append_array(upper_lane.feet)
		var path_house := preload("res://world/districts/east/PathHouse.gd").new()
		path_house.name = "PathHouse"
		add_child(path_house)
		path_house.build_path(village,walker.height_at)
		var path_goods := preload("res://world/districts/east/PathGoods.gd").new()
		path_goods.name = "PathGoods"
		add_child(path_goods)
		path_goods.build_goods(village,walker.height_at)
		walker.lamp_posts.append_array(path_goods.feet)
		var pink_back := preload("res://world/districts/east/PinkBack.gd").new()
		pink_back.name = "PinkBack"
		add_child(pink_back)
		pink_back.build_back(village,walker.height_at)
		var gable_lane := preload("res://world/districts/east/GableLane.gd").new()
		gable_lane.name = "GableLane"
		add_child(gable_lane)
		gable_lane.build_gable(village,walker.height_at,walker.hill.lane_rails)
		walker.lamp_posts.append_array(gable_lane.feet)
		var gable_house := preload("res://world/districts/east/GableHouse.gd").new()
		gable_house.name = "GableHouse"
		add_child(gable_house)
		gable_house.build_tile_house(village,walker.height_at)
		var gable_goods := preload("res://world/districts/east/GableGoods.gd").new()
		gable_goods.name = "GableGoods"
		add_child(gable_goods)
		gable_goods.build_goods(village,walker.height_at)
		walker.lamp_posts.append_array(gable_goods.feet)
		var lane_end := preload("res://world/districts/east/LaneEnd.gd").new()
		lane_end.name = "LaneEnd"
		add_child(lane_end)
		lane_end.build_end(village,walker.height_at)
		walker.lamp_posts.append_array(lane_end.feet)
		var lane_gate := preload("res://world/districts/east/LaneGate.gd").new()
		lane_gate.name = "LaneGate"
		add_child(lane_gate)
		lane_gate.build_gate(village,walker.height_at)
		walker.lamp_posts.append_array(lane_gate.feet)
		HareLaneMarks.build(self,walker.height_at)
		var platform := preload("res://world/districts/station/StationPlatform.gd").new()
		add_child(platform)
		platform.build(world)
		var supports := Tracks.new()
		add_child(supports)
		supports.gantry(world)
		walker.lamp_posts.append_array(supports.station_posts)
		var big_crossing := HareCrossing.new()
		add_child(big_crossing)
		big_crossing.build(world,village.ballast_texture(),[village.surfaces.get("Asphalt031"),village.surface_texture("Concrete048")])
		big_crossing.feeders(supports.west_arm)
		walker.lamp_posts.append_array(big_crossing.feet)
		walker.railway = preload("res://world/railway/Railway.gd").new()
		add_child(walker.railway)
		walker.railway.build(world)
		for item: Dictionary in world.bridges:
			if item.id == "w466766613":
				var bridge := Walk.Bridge.new()
				add_child(bridge)
				bridge.build(item,village.surface_texture("Concrete048"))
				bridge.join_approach(walker.hill.rails,walker.fence[-1])
				var rail_bank := preload("res://world/districts/east/RailBank.gd").new()
				rail_bank.name = "RailBank"
				add_child(rail_bank)
				rail_bank.build(walker.fence,walker.height_at,village.surface_texture("Concrete048"))
				# [구역 E01] 육교 북쪽 받침과 아치 담
				var rail_abut := preload("res://world/districts/east/RailAbut.gd").new()
				rail_abut.name = "RailAbut"
				add_child(rail_abut)
				rail_abut.build_abut(village)
				walker.bridge = bridge
				# [구역 E01] 육교·선로 둑·전차선 기둥이 모두 선 뒤라야 놓을 수 있다.
				var bridge_goods := preload("res://world/districts/east/BridgeGoods.gd").new()
				bridge_goods.name = "BridgeGoods"
				add_child(bridge_goods)
				bridge_goods.build_bridge(world,bridge,supports.station_posts,walker.height_at)
				walker.lamp_posts.append_array(bridge_goods.feet)
		# 전선과 난간이 모두 놓인 뒤에 새가 앉을 자리를 고른다.
		var wires: Array[Array] = []
		for child in get_children():
			if child is PowerLine:
				wires.append_array((child as PowerLine).runs)
		var voices := preload("res://world/animals/Voices.gd").new()
		voices.name = "Voices"
		add_child(voices)
		voices.build(walker,village.camphors)
		(get_node("Cats") as HareCats).voices = voices
		var birds := preload("res://world/animals/Birds.gd").new()
		birds.name = "Birds"
		birds.voices = voices
		add_child(birds)
		birds.build(walker,world.houses,wires,walker.hill.get_node_or_null("Quay"))
		var swarm := preload("res://world/animals/Swarm.gd").new()
		swarm.name = "Swarm"
		add_child(swarm)
		swarm.build(walker)
	# 잡초와 마른 잎, 땅에 닿는 선. 집과 담이 모두 선 뒤에 놓는다.
	if full and not HareSow.off:
		sow = HareSow.new()
		sow.name = "Sow"
		add_child(sow)
		sow.build(self)
	if full and DisplayServer.get_name()!="headless":
		limit_distant_details()
		var occluders := HareOccluders.new()
		occluders.name = "Occluders"
		add_child(occluders)
		occluders.build(self)
		if early:
			toggle_look(early)
		if HareSteady.wanted():
			add_child(HareSteady.new())
	if full:
		HareVault.close()
		HareAhead.close()
	preview = "--shot" in OS.get_cmdline_user_args()
	reset()
	if full and not preview and not agent_render and DisplayServer.get_name()!="headless":
		dev_panel = HareDevPanel.new()
		dev_panel.name = "DevPanel"
		add_child(dev_panel)
		dev_panel.build(self)
	if preview:
		if "--bridge" in OS.get_cmdline_user_args():
			bridge_views()
		if "--eastlane" in OS.get_cmdline_user_args():
			views.clear()
			var paths: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://generated/routes.json"))
			var lane: Array = paths.EAST_LANE
			for direction: int in [1,-1]:
				for step in range(0,lane.size()-5,6):
					var i: int = step if direction>0 else lane.size()-1-step
					var p := Vector2(lane[i][0],-lane[i][1])
					var aim: Array = lane[i+5*direction]
					var h := walker.height_at(p)
					assert(is_finite(h))
					views.append([Vector3(p.x,h+Walk.EYE,p.y),Vector3(aim[0],h+1.22,-aim[1])])
		if "--coastroad" in OS.get_cmdline_user_args():
			views.clear()
			var dock := walker.hill.get_node("Quay") as Node3D
			for aim: Array in [[0,0,47,5],[12,1,68,7],[35,4,98,11],[42,6,0,0],
				[0,0,-40,10],[-12,1,-47,13],[-28,5,-58,20],[-27,7,0,0],
				[-10,-6,-44,7],[11,-6,43,4]]:
				var eye := dock.to_global(Vector3(aim[0],0,aim[1]))
				eye.y = walker.height_at(Vector2(eye.x,eye.z))+Walk.EYE
				assert(is_finite(eye.y))
				views.append([eye,dock.to_global(Vector3(aim[2],.89,aim[3]))])
			for x: float in [-51,54]:
				views.append([dock.to_global(Vector3(x,68,18)),dock.to_global(Vector3(x,0,8))])
		if "--stop" in OS.get_cmdline_user_args():
			views.clear()
			var dock := walker.hill.get_node("Quay") as Node3D
			for aim: Array in [[0,1,-5,1,-7],[1,-6,-7,1,-7],[-3.55,-6.4,-4.24,1.55,-5.52],
				[-6,-5.7,-7.45,1,-7.6],[-7.2,-7.02,0,1,14],[-9,-6,-10.6,.7,-7.7],
				[3,-6,6.2,1,-7.5],[5.9,-5.6,0,1,-6],[0,9,0,1,-6],[2.4,-12,0,1,7]]:
				var eye := dock.to_global(Vector3(aim[0],0,aim[1]))
				eye.y = walker.height_at(Vector2(eye.x,eye.z))+Walk.EYE
				views.append([eye,dock.to_global(Vector3(aim[2],aim[3],aim[4]))])
		if "--quay" in OS.get_cmdline_user_args():
			views.clear()
			for aim: Array in [[268.7,52,2.55,272,36],[270,47,2.45,275,28],
				[272,38,2.4,278,12],[274,30,2.22,280,8],[276,22,2.1,282,3],
				[279,13,2.15,286,-8],[283,5,2.2,287,-15],[284,3,2.32,295,-31],
				[279,13,2.15,298,22],[279,13,2.15,259,-2],[279,13,2.15,273,35],
				[284,5,26.,278,9],[273,35,2.32,269,53],[270,47,2.45,266,65]]:
				views.append([Vector3(aim[0],aim[2]+Walk.EYE,-aim[1]),Vector3(aim[3],2.4,-aim[4])])
			var quay := walker.hill.get_node("Quay") as Node3D
			for aim: Array in [[0,6,0,1.6,24],[-4,9,1,.4,19],[-8,12,3,.1,18],[.1,14.9,2,-1.,18],
				[6.5,14.8,1,-1.,18],[16.7,14,-9,.6,12],[13,11,-4,1,10],[0,14,0,2,-20],[-10,12,-12,1,8],
				[-15,14,-47,1,38],[15,14,61,1,36],[0,14,-30,2,40],[0,14,48,2,41]]:
				views.append([quay.to_global(Vector3(aim[0],Walk.EYE,aim[1])),quay.to_global(Vector3(aim[2],aim[3],aim[4]))])
			views.append([quay.to_global(Vector3(0,92,34)),quay.to_global(Vector3(0,0,19))])
		if "--shops" in OS.get_cmdline_user_args():
			views.clear()
			for aim: Array in [[265,70,267,60],[265,67,266.5,66],[265,65,263.6,64.4],
				[266,61,265,71],[268.7,52,271,45],[270,47,271.5,47.5],[271,42,269,41.5],[272,38,271,48]]:
				var flat := Vector2(aim[0],-aim[1])
				views.append([Vector3(flat.x,walker.height_at(flat)+Walk.EYE,flat.y),Vector3(aim[2],4.36,-aim[3])])
		if "--market" in OS.get_cmdline_user_args():
			views.clear()
			for aim: Array in [[264.36,85.66,265,75],[265,82,265,71],[265,78,265,66],
				[265,75,253,70],[262,74,251,70],[255,71,241,69],[250,69,262,74],
				[258,72,266,77],[265,74,265,85],[265,74,273,74],[265,70,267,57],
				[265,67,268,55],[266,61,270,50],[266,60,265,76],[265,68,260,76]]:
				var flat := Vector2(aim[0],-aim[1])
				var h := walker.height_at(flat)
				views.append([Vector3(flat.x,h+Walk.EYE,flat.y),Vector3(aim[2],h+1.13,-aim[3])])
		if "--kiriya" in OS.get_cmdline_user_args():
			bridge_views()
			views = views.slice(6,12)
			for aim: Array in [[266.79,81.57,262,82,5],[265.02,83.27,262.48,81.68,5],
				[264.36,85.66,262.48,81.68,5.4],[263.58,82.37,262.48,81.68,4.84],
				[258.92,86.47,258.8,81.6,5.5],[257.28,84.33,259.2,82,5],
				[253.46,81.2,255.41,78.92,4.9],[251.48,80.43,256,79,5]]:
				var flat := Vector2(aim[0],-aim[1])
				views.append([Vector3(flat.x,walker.height_at(flat)+Walk.EYE,flat.y),Vector3(aim[2],aim[4],-aim[3])])
		if "--routes" in OS.get_cmdline_user_args():
			route_views()
		if "--ridge" in OS.get_cmdline_user_args():
			views.clear()
			var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
			for record: Dictionary in records:
				if not record.has("walk"):
					continue
				var steps: Array = record.walk
				for pair: Array in [[0,.35],[.55,.8],[.95,.65]]:
					var shot := []
					for fraction: float in pair:
						var xy: Array = steps[roundi(fraction*(steps.size()-1))]
						var flat := Vector2(xy[0],-xy[1])
						shot.append(Vector3(flat.x,walker.height_at(flat)+Walk.EYE,flat.y))
					shot[1].y = lerpf(shot[0].y,shot[1].y,.74)-.44
					views.append(shot)
		if "--hill" in OS.get_cmdline_user_args():
			views.clear()
			var way: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/routes.json"))["HARBOR_VIEW"]
			for pair: Array in [[-27,-18],[-20,-15],[-14,-9],[-10,-18],[-5,-10],[-3,-7],[-1,-6]]:
				var shot := []
				for i: int in pair:
					var flat := Vector2(way[i][0],-float(way[i][1]))
					shot.append(Vector3(flat.x,walker.height_at(flat)+Walk.EYE,flat.y))
				views.append(shot)
			for pair: Array in [[Vector2(89.25,-185),Vector2(89,-176)],[Vector2(98,-166),Vector2(97,-159)],[Vector2(95.75,-157),Vector2(91,-150)]]:
				views.append([Vector3(pair[0].x,walker.height_at(pair[0])+Walk.EYE,pair[0].y),Vector3(pair[1].x,walker.height_at(pair[1])+Walk.EYE,pair[1].y)])
			views.append([Vector3(109.3,62.2,-176.2),Vector3(113.67,65.4,-181.68)])
			views.append([Vector3(110.8,64.1,-178.1),Vector3(113.67,65.7,-181.68)])
			views.append([Vector3(105.1,64.5,-176.4),Vector3(112,64.5,-182)])
		if "--ascent" in OS.get_cmdline_user_args() or "--trails" in OS.get_cmdline_user_args() or "--turn" in OS.get_cmdline_user_args():
			views.clear()
			var way: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/routes.json"))["HARBOR_VIEW"]
			var stops := range(0,way.size()-3,9)
			if "--trails" in OS.get_cmdline_user_args():
				stops = [60,61,64,68,73,78,81,84,85,89,106,110,115,120,126,132,137,143,151]
			if "--turn" in OS.get_cmdline_user_args():
				stops = [149,150,151,152,153,154,155]
			for k: int in stops:
				var shot := []
				for j: int in [k,k+3]:
					var flat := Vector2(way[j][0],-float(way[j][1]))
					shot.append(Vector3(flat.x,walker.height_at(flat)+Walk.EYE,flat.y))
				shot[1].y = lerpf(shot[0].y,shot[1].y,.62)-.55
				views.append(shot)
		if "--school" in OS.get_cmdline_user_args() or "--gymhill" in OS.get_cmdline_user_args():
			views.clear()
			for aim: Array in [
				[260,207,233,203,29],[249,208,231,212,29],[241,217,230,216,28],
				[239,226,228,216,29],[236,228,221,219,29],[225,234,218,222,29],
				[234,213,230,217,25.6],[231,219,229,217,25.6],[240,204,234,201,29],
				[275,193,263,183,24],[264,203,255,180,24],[218,235.5,205,210,29],
				[232,217,229.54,217.22,25.27],[231.5,215,229.54,217.22,24.66],
				[241,163,245,164,20.17],[240.5,162,244,168,21.4],
				[241,154,241,164,20.4],[241,159,242,164,20.8],[241,163,241,155,15.8],
				[244,164,240,163,20.25]]:
				var flat := Vector2(aim[0],-aim[1])
				var eye := Vector3(flat.x,walker.height_at(flat)+Walk.EYE,flat.y)
				views.append([eye,Vector3(aim[2],aim[4],-aim[3])])
		if "--gymhill" in OS.get_cmdline_user_args():
			views = views.slice(16)
			for aim: Array in [
				[241,157,245,150,17.5],[241,154,245,149,17.5],[241,151,245,146,17],
				[241.5,148,244,144,15.7],[242,144,244,143,15.2],[242,140,246,144,16],
				[241,135,247,141,16],[242,143,236,151,19],[241,154,236,155,19],
				[241,156,241,143,14],[241,159,244,154,17],[241,147,241,158,17]]:
				var flat := Vector2(aim[0],-aim[1])
				var eye := Vector3(flat.x,walker.height_at(flat)+Walk.EYE,flat.y)
				views.append([eye,Vector3(aim[2],aim[4],-aim[3])])
		if "--downhill" in OS.get_cmdline_user_args():
			views.clear()
			for aim: Array in [
				[241.5,152,242,140,13.8],[242,146,242,135,12.3],[242,141,243,130,11.7],
				[242,138,245,132,12.1],[241,135,243,122,11.5],[241,131,244,118,11],
				[241,127,245,112,10.4],[244,122,246,107,10],[245,116,243,103,9],
				[245,110,234,101,9],[241,106,229,98,8],[245,115,243,130,12],
				[241,127,242,144,15],[241,134,242,147,16],[242,138,245,144,15]]:
				var flat := Vector2(aim[0],-aim[1])
				var eye := Vector3(flat.x,walker.height_at(flat)+Walk.EYE,flat.y)
				views.append([eye,Vector3(aim[2],aim[4],-aim[3])])
		if "--checkglass" in OS.get_cmdline_user_args():
			views.clear()
			for mark: Array in [[-17.64,7.65,-28.73,-.44,.9],[341.02,20.13,-202.81,-.41,-.91],[223.98,23.53,-156.95,-.94,.34]]:
				var at := Vector3(mark[0],mark[1],mark[2])
				for offset: float in [0.,2.5,-2.5]:
					views.append([at+Vector3(mark[3]*3+mark[4]*offset,.3,mark[4]*3-mark[3]*offset),at])
			var door := Vector3(340.41214,19.08,-202.5498)
			var front := Vector3(-.41276288,0,-.91083848)
			for offset: float in [-2.4,-1.3,0.,1.3,2.4]:
				var here := door+front*2.36+Vector3.UP.cross(front)*offset
				here.y = walker.height_at(Vector2(here.x,here.z))+Walk.EYE
				views.append([here,door+Vector3.UP*.89])
		if "--shrine" in OS.get_cmdline_user_args():
			views.clear()
			for aim: Array in [
				[274,202,282,208],[272,211,286,222],[281,216,287,230],[293,215,286,231],
				[290,223,286,232],[288.84,225.66,285,233],[285,224,291,216],[266,210,258,220],
				[281,215,282,210],[290,207,284,207],[273,220,262,225],[260,209,261,216],
				[282,223,278,226],[285,216,281,208],[285,223,282,225],[282,223,284,224],
				[264,211,262,216],[263,213,262,215],[275,196,275,209]]:
				var flat := Vector2(aim[0],-aim[1])
				var eye := Vector3(flat.x,walker.height_at(flat)+Walk.EYE,flat.y)
				views.append([eye,Vector3(aim[2],27.7,-aim[3])])
		if "--viewwalk" in OS.get_cmdline_user_args():
			views.clear()
			var way: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/routes.json"))["HARBOR_VIEW"]
			for k: int in [36,81,107,137,169,192,231,254,269,274,277]:
				var point: Array = way[mini(k,way.size()-1)]
				var flat := Vector2(point[0],-float(point[1]))
				var at := Vector3(flat.x,walker.height_at(flat)+Walk.EYE,flat.y)
				views.append([at,at+Vector3(4,-19,100)])
		var ferry_test := full and "--ferry" in OS.get_cmdline_user_args() and village.has_node("Ferry")
		if ferry_test:
			views.clear()
			var ferry := village.get_node("Ferry")
			ferry.set_process(false)
			for xz: Vector2 in [Vector2(110.75,-174.25),Vector2(104.75,-172.125),Vector2(99.375,-169.625)]:
				var at := Vector3(xz.x,walker.height_at(xz)+Walk.EYE,xz.y)
				views.append([at,Vector3(216,6,254)])
			views.append_array([
				[Vector3(105,16,184),Vector3(74,1.5,225)],
				[Vector3(191,17,191),Vector3(180,1.5,245)],
				[Vector3(254,14,220),Vector3(286,1.5,265)],
				[Vector3(149,36,117),Vector3(180,1.5,245)],
				[Vector3(384,42.56,220),Vector3(344,14,275)]])
			var pier := Vector2(285.95,-1.1)
			views.append([Vector3(pier.x,walker.height_at(pier)+Walk.EYE,pier.y),Vector3(379,5,270)])
		if "--f6" in OS.get_cmdline_user_args() and not full:
			push_error("[town] F6 촬영 전에 전체 지도를 생성하세요.")
			get_tree().quit(1)
			return
		if full:
			WestViews.configure(self,AIR.size())
		if "--harbor" in OS.get_cmdline_user_args():
			views.clear()
			for xy: Vector2 in [Vector2(92,88.625),Vector2(84.875,134),Vector2(94,174.875),Vector2(92.875,187.75),Vector2(158.625,215),Vector2(280.875,275.75)]:
				var at := Vector3(xy.x,walker.height_at(Vector2(xy.x,-xy.y))+Walk.EYE,-xy.y)
				views.append([at,at+Vector3(38,-22,100)])
				views.append([at,at+Vector3(-50,-22,100)])
		if "--studio" in OS.get_cmdline_user_args():
			views = [
				[Vector3(162,5.35,-56),Vector3(169,9,-64)],
				[Vector3(172,5.31,-60),Vector3(169,9,-64)],
				[Vector3(178,5.38,-63.7),Vector3(169,8,-64)],
				[Vector3(171.6,5.29,-60.3),Vector3(169,5.15,-63.73)],
				[Vector3(169.84,5.31,-62.72),Vector3(169.13,4.96,-63.82)],
				[Vector3(167.1,5.31,-60.53),Vector3(166.36,5.19,-62.0)]]
		if "--thresholds" in OS.get_cmdline_user_args():
			views.clear()
			var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/stoops.json"))
			var focus := PackedStringArray()
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--doors="):
					focus = arg.trim_prefix("--doors=").split(",")
			for item: Dictionary in entries:
				if focus.is_empty():
					if item.status not in ["묻힘 후보","고저차 별도 확인","통행 폭·경사 확인"]:
						continue
				elif not focus.has(str(int(item.id))):
					continue
				var door := Vector3(item.at[0],item.at[1],item.at[2])
				var front := Vector3(item.front[0],0,item.front[2])
				var stepped := int(item.get("steps",0))>=3
				var best := INF
				var camera_at := Vector3.ZERO
				for d: float in [3.85,3.25,2.75,2.25,1.75,1.25,.85,.65,.5,.36]:
					for side: float in [0,.35,-.35,.7,-.7,1.45,-1.45]:
						var eye := door+front*d+Vector3.UP.cross(front)*side
						var h := walker.height_at(Vector2(eye.x,eye.z))
						var score := absf(d-(3.85 if stepped else 2.6))+absf(side-(-1.45 if stepped else .22))*.45+absf(h-door.y+float(item.get("drop",0)))*.75
						# 가까운 맞은편 집을 사이에 두고 찍지 않도록 열린 시선을 우선한다.
						if not is_finite(h) or score>=best:
							continue
						for fraction: float in [.32,.45,.58,.71,.84]:
							var probe := door.lerp(eye,fraction)
							if not is_finite(walker.height_at(Vector2(probe.x,probe.z))):
								score += .75
						if score<best:
							camera_at = Vector3(eye.x,h+Walk.EYE,eye.z)
							best = score
				if is_finite(best):
					print("[town] 현관 사진 ",views.size()," 문 ",int(item.id))
					views.append([camera_at,door+Vector3.UP*(.26 if stepped else .64)])
		if "--cliffs" in OS.get_cmdline_user_args():
			views.clear()
			for row: Array in [[151.945,-180.545,150.12,39.36,-179.42],[149.936,-177.762,150.12,39.32,-179.42],
					[15.21,-156.949,13.61,50.03,-159.27],[13.143,-157.126,13.61,50.03,-159.27],
					[10.612,-157.912,10.6,50.48,-160.52],[215.172,-150.818,214.07,20.66,-146.42],
					[217.492,-144.102,214.07,20.66,-146.42],[216.531,-147.376,214.07,20.66,-146.42]]:
				var spot := Vector2(row[0],row[1])
				var h := walker.height_at(spot)
				if is_finite(h):
					views.append([Vector3(spot.x,h+Walk.EYE,spot.y),Vector3(row[2],row[3],row[4])])
		if "--shop-steps" in OS.get_cmdline_user_args():
			views.clear()
			var steps: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://generated/routes.json"))["shop_steps"]
			for key: String in steps:
				var route: Array = steps[key]
				var a: Array = route[0]
				var b: Array = route[-1]
				var end := Vector3(b[0],b[1],b[2])
				var along := Vector3(a[0]-b[0],0,a[2]-b[2]).normalized()
				var side := along.cross(Vector3.UP)
				if key=="B2109":
					side = -side
				for spot: Vector2 in [Vector2(3.15,1.06),Vector2(2.72,-1.04)]:
					var eye := end+along*spot.x+side*spot.y
					eye.y = walker.height_at(Vector2(eye.x,eye.z))+Walk.EYE
					if is_finite(eye.y):
						print("[town] 상점 시점 ",views.size()," ",key)
						views.append([eye,end+Vector3.UP*.24])
		if "--upper" in OS.get_cmdline_user_args():
			views.clear()
			for deck: Dictionary in walker.hill.decks:
				var at: Vector3 = deck.origin
				var frame: Basis = deck.axis
				var spots: Array = {"B2119":[[.86,3.2],[-1.35,2.2]],
						"B2272":[[1.85,.73],[-1.8,2.65]],
						"B2331":[[-1.8,.98],[1.45,1.6]]}[deck.lane]
				for spot: Array in spots:
					var eye := at+frame*Vector3(spot[0],0,spot[1])
					eye.y = walker.height_at(Vector2(eye.x,eye.z))+Walk.EYE
					if is_finite(eye.y):
						views.append([eye,at+Vector3.UP*.57])
		if "--stoops" in OS.get_cmdline_user_args():
			views.clear()
			var data_stoops: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://generated/routes.json"))
			for item: Dictionary in data_stoops.stoops:
				var door := Vector3(item.at[0],item.at[1],item.at[2])
				var front := Vector3(item.front[0],0,item.front[2])
				var origin := door+front*(float(item.depth)+1.08)+Vector3.UP.cross(front)*.39
				origin.y = walker.height_at(Vector2(origin.x,origin.z))+Walk.EYE
				views.append([origin,door+Vector3.UP*.27])
		if "--entries" in OS.get_cmdline_user_args():
			views.clear()
			for row: Array in [[84.07,-137.95,81.28,51.75,-139.63],[68.39,-99.42,71.64,37.47,-99.46],
					[129.04,-126.51,126.72,37.58,-124.23],[151.2,-101.34,149.63,23.92,-104.19],
					[221.13,-155.21,224.18,23.48,-156.32],[123.89,-38.75,122.83,4.58,-41.82],
					[151.55,-48.98,150.43,5.05,-52.03],[157.69,-52.86,155.99,5.05,-55.64],
					[279.59,-80.44,278.37,4.65,-83.45],[272.66,-74.67,273.92,4.25,-71.67],
					[249.14,-65.11,250.35,4.5,-62.09],
					[69.07,-101.43,71.27,37.03,-99.52],[69.11,-97.68,70.5,37.15,-100.15],
					[221.86,-157.60,224.18,23.18,-156.32],[222.39,-153.81,224.18,23.05,-156.32]]:
				var flat := Vector2(row[0],row[1])
				views.append([Vector3(flat.x,walker.height_at(flat)+Walk.EYE,flat.y),Vector3(row[2],row[3],row[4])])
		if "--garden" in OS.get_cmdline_user_args():
			views = [
				[Vector3(237.42,4.60,-59.42),Vector3(238.38,3.48,-57.68)],
				[Vector3(242.18,4.61,-61.53),Vector3(242.72,3.42,-59.56)],
				[Vector3(231.92,4.61,-56.8),Vector3(237,4.16,-55)],
				[Vector3(236.38,4.60,-59.04),Vector3(241,4.06,-58)]]
		if "--windows" in OS.get_cmdline_user_args():
			views = [
				[Vector3(238,4.83,-62),Vector3(243,5.6,-59)],
				[Vector3(234,4.9,-61.7),Vector3(238.15,6.8,-56.91)],
				[Vector3(244.7,4.91,-65.7),Vector3(240,7,-58)],
				[Vector3(174.62,5.49,-67.21),Vector3(173,5.9,-73)],
				[Vector3(225.12,8.76,-94.25),Vector3(237,6,-95)]]
		if "--units" in OS.get_cmdline_user_args():
			views = [
				[Vector3(250.51,4.59,-55.79),Vector3(251.8,3.67,-56.33)],
				[Vector3(255.91,4.59,-43.56),Vector3(256.79,3.95,-43.75)],
				[Vector3(227.46,4.78,-40.92),Vector3(226.75,4.1,-42.79)],
				[Vector3(191.05,14.69,-98.65),Vector3(190.55,13.8,-100.59)],
				[Vector3(34.63,4.05,-27.95),Vector3(32.63,3.5,-27.93)],
				[Vector3(204.55,4.59,-20.82),Vector3(205.35,4.0,-22.11)]]
		if "--blinds" in OS.get_cmdline_user_args():
			views = [
				[Vector3(244.65,4.86,-61.95),Vector3(246.07,4.9,-60.4)],
				[Vector3(162.55,5.53,-75.26),Vector3(161.73,5.45,-76.23)],
				[Vector3(154.8,5.38,-64.37),Vector3(154.55,5.45,-61.97)]]
		if "--avenue" in OS.get_cmdline_user_args():
			views = [
				[Vector3(225.12,8.76,-94.25),Vector3(237,6,-95)],
				[Vector3(211,4.7,-54),Vector3(235,4,-73)],
				[Vector3(238,4.82,-75),Vector3(252,4,-84)],
				[Vector3(260,11.14,-93),Vector3(244,3,-80)],
				[Vector3(266,5.3,-97),Vector3(251,4,-86)],
				[Vector3(282,5.48,-106),Vector3(298,5,-116)]]
		if "--slope" in OS.get_cmdline_user_args():
			views = [
				[Vector3(210.15,7.59,-83.25),Vector3(215,7.6,-86.99)],
				[Vector3(225.12,8.76,-94.25),Vector3(237,6,-95)],
				[Vector3(248.52,11.09,-112.29),Vector3(240,9,-105)],
				[Vector3(240.45,10.16,-106.07),Vector3(251,10,-113)],
				[Vector3(255,11.14,-103),Vector3(238,7,-104)]]
		if "--overview" in OS.get_cmdline_user_args():
			views.append_array([
				[Vector3(165,94,14),Vector3(161,17,-114)],
				[Vector3(216,49,-42),Vector3(181,7,-86)],
				[Vector3(194,15,-62),Vector3(153,8,-87)],
				[Vector3(88,94,-208),Vector3(188,1,-63)]])
		await capture_views(village,ferry_test,full)
	elif not agent_render and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func build_hills(village: Districts,bay_index: int,local_shot: bool) -> void:
	walker.hill = preload("res://world/districts/hillside/Hill.gd").new()
	add_child(walker.hill)
	walker.hill.masonry = village.finish("Masonry")
	if not local_shot:
		walker.west_rise = preload("res://world/districts/west/WestRise.gd").new()
		add_child(walker.west_rise)
		walker.west_rise.build(world.lanes,walker.hill,village.surface_texture("Concrete048"),walker.hill.masonry)
	walker.hill.harbor_turn.road_material = village.finish("Paving")
	walker.hill.build(village.surfaces.get("Concrete034"),village.surface_texture("Wood098"),village.surface_texture("Concrete048"),walker.height_at,village.surface_texture("Rock020"),local_shot)
	# 학교 앞 갈림길을 돌리면서 조금 들어간 제본소 모서리(SchoolTurn.gd)
	for i in walker.homes.size():
		var poly: PackedVector2Array = walker.homes[i]
		for k in poly.size():
			if poly[k].distance_to(HareSchoolTurn.TIP)<.1:
				var now := HareSchoolTurn.moved(Vector3(poly[k].x,0,-poly[k].y))
				poly[k] = Vector2(now.x,-now.z)
		walker.homes[i] = poly
	mark_f6("hill")
	if HareGrove.ready():
		walker.grove = HareGrove.new()
		walker.grove.crossed = enter_wood
		add_child(walker.grove)
		walker.grove.build(village.find_children("Soil*","MeshInstance3D",true,false))
		walker.grove.camera = camera
		walker.grove.shade = contact_material
	village.plant_groups(walker.hill.orchard_trail.plants)
	walker.lamp_posts.append(preload("res://world/districts/hillside/RidgeGable.gd").PERSIMMON)
	add_child(preload("res://world/nature/Daylily.gd").new().bank(walker.hill.tile_beds))
	# 구운 집이 안쪽으로 물러난 경우에만 같은 윤곽으로 보행 경계를 갱신한다.
	if (local_shot or bay_index>=0) and not walker.hill.bay_house.is_empty():
		if not local_shot:
			house_polys[bay_index] = walker.hill.bay_house
			walker.homes[bay_index] = walker.hill.bay_house
		var garden_data := ProjectSettings.globalize_path("res://assets/map/").simplify_path()+"/"
		var rooftops := preload("res://world/districts/harbor/BayRoofs.gd").new()
		add_child(rooftops)
		rooftops.build()
		village.plant_groups(walker.hill.tile_beds)
		for root_at: Vector3 in walker.hill.bay_shrubs:
			plant(garden_data,"shrub",root_at,.29+.106*sin(3.*root_at.z),.95)
		for bed: Vector4 in [Vector4(121.35,15.55,-62.57,.78),Vector4(121.16,15.56,-63.06,.65),
				Vector4(122.41,12.95,-61.58,.79),Vector4(123.22,12.93,-61.18,.68),
				Vector4(124.03,12.81,-60.81,.84),Vector4(124.62,12.81,-60.99,.48),
				Vector4(125.39,12.36,-60.87,.75),Vector4(126.48,11.64,-60.92,.62)]:
			plant(garden_data,"shrub",Vector3(bed.x,bed.y,bed.z),bed.w*.56,.94)
		plant(garden_data,"kaki",Vector3(146.94,4.55,-59.83),.64)
		for root_at: Vector3 in [Vector3(147.75,4.54,-59.13),Vector3(147.78,4.56,-60.71),Vector3(147.86,5.14,-71.39)]:
			plant(garden_data,"shrub",root_at,.83,1.58)

func port_facades(village: Districts) -> void:
	var port_house := preload("res://world/districts/harbor/PortHouse.gd").new()
	add_child(port_house)
	port_house.build()
	var high_windows := preload("res://world/buildings/HighWindows.gd").new()
	add_child(high_windows)
	high_windows.build(village.surface_texture("Wood098"),walker.hill.part_material("817e74"))
	var print_shop := preload("res://world/districts/harbor/PortPrint.gd").new()
	add_child(print_shop)
	print_shop.build(village.surface_texture("Wood098"),village.surface_texture("Concrete034"))

func port_houses(village: Districts) -> void:
	var lower_house := preload("res://world/districts/harbor/PortHouse.gd").new()
	add_child(lower_house)
	lower_house.downhill(village.finish("Masonry"))
	for upper: bool in [false,true]:
		var link_home := preload("res://world/districts/harbor/PortHouse.gd").new()
		add_child(link_home)
		link_home.link_house(upper)
	var ridge_windows := preload("res://world/districts/hillside/RidgeWindows.gd").new()
	add_child(ridge_windows)
	ridge_windows.build()

func capture_views(village: Districts,ferry_test: bool,full: bool) -> void:
	var folder := OS.get_user_data_dir() if OS.get_name()=="Windows" else "/tmp"
	var selection := OS.get_cmdline_user_args()
	var pick := selection.find("--select-east")
	var names := PackedStringArray()
	if pick>=0:
		if pick+2>=selection.size():
			get_tree().quit(2)
			return
		folder = selection[pick+1]
		if DirAccess.make_dir_absolute(folder)!=OK:
			get_tree().quit(2)
			return
		views.clear()
		camera.fov = 90.
		for key in selection.slice(pick+2):
			if not WestViews.select(key,add_reference_view):
				get_tree().quit(2)
				return
			names.append(key)
	for i in range(views.size()):
		if ferry_test:
			village.get_node("Ferry").sample_time([43.,53.,43.,0.,36.,78.,132.][i%7])
		if "--air-study" in OS.get_cmdline_user_args() and full:
			set_air(floori(i*.5)%AIR.size())
		show_view(i)
		if pick<0:
			await get_tree().create_timer(0.24).timeout
		elif i==0:
			await RenderingServer.frame_post_draw
			mark_f6("warm")
		await RenderingServer.frame_post_draw
		mark_f6("draw")
		var result := get_viewport().get_texture().get_image().save_png(folder.path_join(names[i]+".png" if pick>=0 else "hare-town-%d.png" % i))
		mark_f6("save")
		if result != OK:
			push_error("[town] 화면 저장 실패 " + folder)
			get_tree().quit(1)
			return
	if "--f6-fast" in selection:
		print("[f6] saved ",names.size())
	get_tree().quit()

# 자기 표시 거리가 없는 작은 소품만 대상으로 삼는다. 긴 난간과 집은 유지한다.
func limit_distant_details() -> void:
	for obj: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		if obj.visibility_range_end>0. or not (obj is MultiMeshInstance3D or obj is MeshInstance3D):
			continue
		var box: AABB = obj.global_transform*obj.get_aabb()
		var extent := box.size.length()
		if extent>.001 and extent<7.:
			obj.visibility_range_end = clampf(68.+extent*22.,80.,210.)
			obj.visibility_range_end_margin = 7.

func backdrop(full: bool) -> void:
	var data := ProjectSettings.globalize_path("res://assets/map/").simplify_path()
	# 전체 마을을 굽기 전에도 남쪽 실루엣은 유지한다.
	if not full:
		for house: Dictionary in world.houses:
			var first: Array = house.poly[0]
			if first[0] < 115 or first[0] > 255 or first[1] > 45 or first[1] < -20:
				continue
			var outline := PackedVector2Array()
			var roof := PackedVector3Array()
			var h := 5.6+float(abs(hash(house.id))%3)*2.65
			for n in range(house.poly.size()-1):
				var p: Array = house.poly[n]
				outline.append(Vector2(p[0],-float(p[1])))
				roof.append(Vector3(p[0],h+2.7,-p[1]))
			surface(roof,Geometry2D.triangulate_polygon(outline),"545558","Concrete034")
			for n in range(roof.size()):
				var a := roof[n-1]
				var b := roof[n]
				if a.distance_to(b) < 0.01:
					continue
				beam(a-Vector3.UP*h*0.5,b-Vector3.UP*h*0.5,0.12,h,"d1c7b4","Plaster001")
				beam(a,b,0.42,0.18,"505560")
				if a.distance_to(b) > 3:
					for floor_idx in range(2):
						var shift := Vector3.UP*(1.45+floor_idx*2.65)
						beam(a.lerp(b,0.13)-shift,a.lerp(b,0.87)-shift,0.17,1.1,"556265")
		for pos: Vector3 in [Vector3(174,2.85,-32),Vector3(163,2.85,-34)]:
			plant(data,"kusu",pos,0.61+fmod(pos.x*0.16,0.31))
		plant(data,"kusu",Vector3(201.362,2.86,-32.866),.6348,1.47826)

var lane_finish := ShaderMaterial.new()

func lane_panel(points: PackedVector3Array) -> void:
	if not lane_finish.shader:
		lane_finish.shader = preload("res://shaders/LaneSlab.gdshader")
		lane_finish.set_shader_parameter("cement",material("ffffff","Concrete048").albedo_texture)
		lane_finish.set_shader_parameter("grit",material("ffffff","Concrete034").albedo_texture)
	var indices := PackedInt32Array([0,1,2,0,2,3])
	var panel := surface(points,indices,"d7cfc1","Concrete034")
	panel.material_override = lane_finish
	# 입구와 수돗가에서만 포장 삼각형으로 발 높이를 구한다.
	if points[0].z> -76. or points[2].z< -79.:
		for i in [0,3]:
			walker.slope.append(Plane(points[indices[i]],points[indices[i+1]],points[indices[i+2]]))
			for j in range(i,i+3):
				var v := points[indices[j]]
				walker.outline.append(Vector2(v.x,v.z))

func entrance_grate(west: Vector3,east: Vector3,near_r: Vector3) -> void:
	var gutter := preload("res://world/buildings/Structure.gd").new()
	add_child(gutter)
	# 비탈 양 끝의 높이가 달라서 격자도 포장 첫 삼각형의 면에 붙인다.
	var along := west.direction_to(east)
	var normal := (east-west).cross(near_r-east).normalized()
	var frame := Basis(along,normal,along.cross(normal))
	var middle := (west+east)*.5-frame.z*.121
	gutter.piece(middle-normal*.008,Vector3(4.68,.024,.212),"484743",frame)
	for offset: float in [-.098,0.,.098]:
		gutter.piece(middle+frame.z*offset+normal*.009,Vector3(4.7,.014,.016),"88877e",frame)
	for j in range(85):
		var joint := j%14==0
		gutter.piece(middle+along*(j-42)*.055+normal*.009,Vector3(.036 if joint else .014,.012,.194),"98978e",frame)
	gutter.finish_parts()

func load_street(file: String,finish: RailFinish = null) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var path := ProjectSettings.globalize_path(MESH_ROOT+file).simplify_path()
	if doc.append_from_file(path,state) != OK:
		push_error("[town] 거리 자료 읽기 실패 " + file)
		return
	var wires := PowerLine.WireSpan.new()
	for idx in range(state.get_meshes().size()):
		var tile: String = state.json.meshes[idx].name
		# 계단 쪽은 본편에서 맡고 선로 구역만 이전 자료를 쓴다.
		if file.begins_with("finish") and tile.get_slice("_",2).to_int() >= 6:
			continue
		var desc: GLTFMesh = state.get_meshes()[idx]
		var src := desc.mesh.get_mesh()
		if file.begins_with("finish"):
			src = HareCrossing.clear(src)
		var node := MeshInstance3D.new()
		node.mesh = PowerLine.track_mesh(src,wires) if file.begins_with("finish") else src
		if finish:
			finish.apply(node)
		if file.begins_with("SM_Paths"):
			var subset := ArrayMesh.new()
			for j in range(src.get_surface_count()):
				var mat := src.surface_get_material(j)
				if mat.resource_name not in ["R_asphalt","R_station_tile","S_gravel"]:
					continue
				subset.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,src.surface_get_arrays(j))
				if mat.resource_name == "R_station_tile":
					mat = material("a39d93","Concrete048")
				if mat.resource_name == "R_asphalt":
					mat = material("999897","Concrete034")
				subset.surface_set_material(subset.get_surface_count()-1,mat)
			node.mesh = subset
		add_child(node)
	wires.original()
	wires.finish(self)

var views := [
	[Vector3(162,5.35,-56),Vector3(185,5,-67)],
	[Vector3(184,5.38,-67),Vector3(192,5,-56)],
	[Vector3(184,5.38,-67),Vector3(186.9,5.96,-75)],
	[Vector3(191,5.17,-57.6),Vector3(184,5.25,-67)],
	[Vector3(186.9,6.1,-75),Vector3(187,4.85,-64)],
	[Vector3(181,8.61,-83.9),Vector3(183.6,6.6,-82.4)]
]

func bridge_views() -> void:
	views.clear()
	var b := walker.bridge
	var x := b.length
	for pair: Array in [
		[Vector3(0,11.14,0),Vector3(x,9.9,0)],
		[Vector3(8,11.14,0),Vector3(8,6,-16)],
		[Vector3(x,11.14,0),Vector3(x,5,12)],
		[Vector3(x,5.0,16),Vector3(x,8,5)],
		[Vector3(20,5.21,15),Vector3(21,9,0)],
		[Vector3(x,11.14,0),Vector3(0,10.2,0)],
		[Vector3(x,11.14,0),Vector3(x+6,7,3)],
		[Vector3(x,9.27,4.2),Vector3(x+4,7,6)],
		[Vector3(x,8.08,7.1),Vector3(x+6,6,5)],
		[Vector3(x,5.04,14),Vector3(x+4,5.1,8)],
		[Vector3(x-4,5.04,11),Vector3(x+4,6.3,5)],
		[Vector3(x-5,5.04,3),Vector3(x+5,5,2)],
		[Vector3(x-5,5.04,-6),Vector3(x+6,5,-6)],
		[Vector3(x,11.14,0),Vector3(x+5,6,-8)]]:
		views.append([b.to_global(pair[0]),b.to_global(pair[1])])

func route_views() -> void:
	var routes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://generated/routes.json"))
	views.clear()
	for id: String in ["GAKKO_ST","SHOTEN","CHIKA","RIKKYO","B2371","B2372"]:
		var path := Curve3D.new()
		for point: Array in routes[id]:
			var flat := Vector2(point[0],-float(point[1]))
			path.add_point(Vector3(flat.x,walker.height_at(flat)+Walk.EYE,flat.y))
		for ratio: float in [0.45,0.74,0.96]:
			var d := path.get_baked_length()*ratio
			var at := path.sample_baked(d)
			var aim := path.sample_baked(d+4.0)
			views.append([at,aim])
			print("[town] 시점 ", views.size()-1," ",id," ",at)

func add_reference_view(flat: Vector2,heading: float,pitch: float,height := -INF) -> void:
	var h := height if is_finite(height) else walker.height_at(flat)+Walk.EYE
	print("[F6] ",flat," ",h," ",heading," ",pitch)
	assert(is_finite(h))
	var eye := Vector3(flat.x,h,flat.y)
	var ray := Vector3.FORWARD.rotated(Vector3.RIGHT,deg_to_rad(pitch))
	views.append([eye,eye+ray.rotated(Vector3.UP,-deg_to_rad(heading))])

func show_view(i: int) -> void:
	camera.position = views[i][0]
	camera.look_at(views[i][1])

func reset() -> void:
	if rooms:
		rooms.drop_room()
	sitting = false
	sit_time = 0.
	if seat_hint:
		seat_hint.hide()
		camera.fov = walking_fov
	walker.reset()
	previous_eye = walker.eye
	previous_sit = 0.
	camera.position = walker.eye
	camera.look_at(views[0][1])

# 재질과 조명의 기준(HareLook)을 켜고 끈다. 비교할 때만 끈다.
var fresh_look: HareLook
var sunbeams: HareSunbeams
# 만드는 사람의 조작 화면(F1)
var dev_panel: HareDevPanel
var sow: HareSow
# 먼 모형을 내려놓고 다가가면 불러오는 것(--stream)
var stream: HareStream
func toggle_look(ready_finish: HareFinish = null) -> void:
	if stream:
		# 재질을 갈아입히려면 모든 모형이 올라와 있어야 한다.
		stream.leave()
		stream = null
	if fresh_look:
		fresh_look.leave()
		fresh_look = null
	else:
		fresh_look = HareLook.new()
		if ready_finish:
			fresh_look.finish = ready_finish
		add_child(fresh_look)
		fresh_look.build(self)
		if HareStream.wanted():
			stream = HareStream.new()
			add_child(stream)
			fresh_look.mapped.connect(stream.open,CONNECT_ONE_SHOT)
			# 매어 둔 배(Afloat.gd)처럼 이번 프레임 끝에 모형을 읽는 것이 먼저 끝나야 한다.
			stream.fold.call_deferred(self,camera)
	if not weather.is_inside_tree():
		set_air(air_index)
		return
	# 모습만 갈아입는다. 날씨를 다시 시작하면 태풍과 소나기가 장마로 바뀌고 흐름도 처음으로 돌아간다.
	super.set_air(air_index)
	if fresh_look:
		fresh_look.air.set_weather(air_index)

## 날씨 하나가 바람, 비, 젖음, 구름을 함께 정한다. 이름은 HareWeather.KINDS
var weather := HareWeather.new()
func set_weather(kind: String) -> void:
	set_air(HareWeather.KINDS[kind].air,kind)

func set_air(index: int,kind := "") -> void:
	if not weather.is_inside_tree():
		add_child(weather)
		weather.build(self)
		if HareWeather.KINDS.has(HareWeather.option("--weather")) and kind=="":
			set_weather(HareWeather.option("--weather"))
			return
	weather.start(kind if kind!="" else HareWeather.PLAIN[index])
	super.set_air(index)
	if fresh_look:
		fresh_look.air.set_weather(index)

func _input(event: InputEvent) -> void:
	if preview or agent_render:
		return
	if event is InputEventMouseButton and event.pressed and not (dev_panel and dev_panel.opened):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera.rotation.y -= event.relative.x*0.0024
		camera.rotation.x = clampf(camera.rotation.x-event.relative.y*0.0024,-1.4,1.4)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_G:
			set_fine_detail(not fine_detail)
		elif event.keycode == KEY_F7:
			set_air((air_index+1)%AIR.size())
		elif event.keycode == KEY_F10:
			set_weather(HareWeather.RAINS[(HareWeather.RAINS.find(weather.kind)+1)%HareWeather.RAINS.size()])
		elif event.keycode == KEY_F11:
			# 새벽, 아침, 낮, 해 질 녘, 해가 진 뒤, 밤. 날씨는 그대로 둔다.
			sky.set_hour([5.,6.6,12.,18.4,19.4,21.][posmod([5.,6.6,12.,18.4,19.4,21.].find_custom(func(at: float) -> bool: return at>sky.hour+.01),6)])
		elif event.keycode == KEY_F9 and fresh_look:
			fresh_look.air.next_pour()
		elif event.keycode == KEY_F8:
			toggle_look()
		elif event.keycode == KEY_F6:
			set_compact_shadows(not compact_shadows)
		elif event.keycode == KEY_E:
			if rooms and rooms.use():
				pass
			elif walker.market_park and Walk.MarketPark.on_deck(walker.eye):
				walker.market_park.sit(walker.eye)
			else:
				toggle_seat()
		elif event.keycode == KEY_R:
			reset()

func near_bench() -> bool:
	if waterfront and waterfront.seat_index(walker.eye)>=0:
		return true
	if harbor_stop and harbor_stop.by_seat(walker.eye):
		return true
	if not walker.net_edge.is_empty() and NetLane.by_seat(walker.eye):
		return true
	return TreeLane.by_seat(walker.eye) or HareHill.LemonBend.by_seat(walker.eye) or HarborSeat.by_seat(walker.eye) or NorthRest.by_seat(walker.eye) or StationGarden.by_seat(walker.eye) or Walk.ParkStop.by_seat(walker.eye) or StationStop.by_seat(walker.eye) or Underpass.by_seat(walker.eye) or WestBend.by_seat(walker.eye) or WestPark.by_seat(walker.eye) or Walk.RailShade.by_seat(walker.eye) or Citrus.seat(walker.eye)!=0. or SummitRest.by_seat(walker.eye) or RidgeSeat.by_seat(walker.eye) or TrainSeat.by_seat(walker.eye) or Overlook.by_seat(walker.eye) or Garden.by_seat(walker.eye) or Garden.by_arbor(walker.eye) or Grove.by_seat(walker.eye)

func toggle_seat() -> void:
	if sitting:
		sitting = false
	elif walker.hill and sit_time==0. and near_bench():
		var lemon := Overlook.near_lemon(walker.eye)
		rest_eye = Overlook.LEMON_REST if lemon else Overlook.REST
		rest_view = Overlook.HARBOR if lemon else Overlook.SEA
		if Garden.by_seat(walker.eye):
			rest_eye = Garden.REST
			rest_view = Garden.VIEW
		if Garden.by_arbor(walker.eye):
			rest_eye = Garden.SEA_REST
			rest_view = Garden.SEA_VIEW
		if Grove.by_seat(walker.eye):
			rest_eye = Grove.REST
			rest_view = Grove.VIEW
		if WestBend.by_seat(walker.eye):
			rest_eye = WestBend.REST
			rest_view = WestBend.VIEW
		if Walk.RailShade.by_seat(walker.eye):
			rest_eye = Walk.RailShade.REST
			rest_view = Walk.RailShade.VIEW
		if WestPark.by_seat(walker.eye):
			rest_eye = WestPark.REST
			rest_view = WestPark.VIEW
		if SummitRest.by_seat(walker.eye):
			rest_eye = SummitRest.REST
			rest_view = SummitRest.VIEW
		if waterfront:
			var index := waterfront.seat_index(walker.eye)
			if index>=0:
				rest_eye = waterfront.seat_eye(index)
				rest_view = waterfront.seat_view(index)
		if harbor_stop and harbor_stop.by_seat(walker.eye):
			rest_eye = harbor_stop.seat_eye
			rest_view = harbor_stop.sea_view
		if NetLane.by_seat(walker.eye):
			rest_eye = NetLane.REST
			rest_view = NetLane.VIEW
		if TreeLane.by_seat(walker.eye):
			rest_eye = TreeLane.REST
			rest_view = TreeLane.VIEW
		if HarborSeat.by_seat(walker.eye):
			rest_eye = HarborSeat.REST
			rest_view = HarborSeat.VIEW
		if HareHill.LemonBend.by_seat(walker.eye):
			rest_eye = HareHill.LemonBend.REST
			rest_view = HareHill.LemonBend.VIEW
		if RidgeSeat.by_seat(walker.eye):
			rest_eye = RidgeSeat.REST
			rest_view = RidgeSeat.VIEW
		if Underpass.by_seat(walker.eye):
			rest_eye = Underpass.REST
			rest_view = Underpass.VIEW
		if StationGarden.by_seat(walker.eye):
			rest_eye = StationGarden.REST
			rest_view = StationGarden.VIEW
		if Walk.ParkStop.by_seat(walker.eye):
			rest_eye = Walk.ParkStop.REST
			rest_view = Walk.ParkStop.VIEW
		if StationStop.by_seat(walker.eye):
			rest_eye = StationStop.REST
			rest_view = StationStop.VIEW
		if NorthRest.by_seat(walker.eye):
			rest_eye = NorthRest.REST
			rest_view = NorthRest.VIEW
		if TrainSeat.by_seat(walker.eye):
			rest_eye = TrainSeat.REST
			rest_view = TrainSeat.VIEW
		var bench := Citrus.seat(walker.eye)
		if bench!=0.:
			rest_eye = Citrus.rest(bench)
			rest_view = rest_eye+Citrus.FACE*14.+Citrus.SIDE*6.-Vector3.UP*.7
		sitting = true
		walker.speed = Vector2.ZERO
		start_angle = Vector2(camera.rotation.x,camera.rotation.y)

func _process(delta: float) -> void:
	if preview:
		return
	# 충돌은 물리 틱에서만 판정한다. 시선 회전에는 보간 지연을 넣지 않는다.
	var fraction := clampf(Engine.get_physics_interpolation_fraction(),0.,1.)
	present_camera(fraction)
	if walker.railway:
		walker.railway.present_cars(fraction)
	if agent_render:
		return
	camera.rotation.y += Input.get_axis("ui_right","ui_left")*delta*1.8
	camera.rotation.x = clampf(camera.rotation.x+Input.get_axis("ui_down","ui_up")*delta,-1.4,1.4)

func present_camera(fraction: float) -> void:
	var eye := previous_eye.lerp(walker.eye,fraction)
	if sit_time<=0.:
		camera.position = eye
		if previous_sit>0.:
			camera.fov = walking_fov
		return
	# 끝에 도달하면 시야각과 방향이 직전 그리기 시점에 따라 달라지지 않게 고정한다.
	var phase := 1. if sit_time>=1. else lerpf(previous_sit,sit_time,fraction)
	var blend := smoothstep(0.,1.,phase)
	camera.fov = lerpf(walking_fov,walking_fov*.84,blend)
	# 옆에서 앉으면 먼저 벤치 위로 다가간 뒤 눈높이를 낮춘다.
	camera.position = eye.lerp(rest_eye,smoothstep(0.,.84,phase))
	camera.position.y = lerpf(eye.y,rest_eye.y,smoothstep(.44,1.,phase))
	if sitting and previous_sit<1.:
		var target := Basis.looking_at(rest_view-rest_eye).get_euler()
		camera.rotation = Vector3(lerpf(start_angle.x,target.x,blend),lerp_angle(start_angle.y,target.y,blend),0)

func walk_direction() -> Vector3:
	if agent_render:
		return Vector3.ZERO
	var dx := float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	var dz := float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	return Vector3(dx,0,dz).normalized().rotated(Vector3.UP,camera.rotation.y)

func _physics_process(delta: float) -> void:
	if preview:
		return
	previous_eye = walker.eye
	previous_sit = sit_time
	var direction := walk_direction()
	if rooms and rooms.inside():
		rooms.move(direction,delta)
		seat_hint.visible = not rooms.action().is_empty()
		return
	if sit_time>0. or sitting:
		if walker.railway:
			walker.railway.advance(delta,walker.eye)
		if not direction.is_zero_approx():
			sitting = false
		sit_time = move_toward(sit_time,1. if sitting else 0.,delta/.85)
		if sit_time<=0. or sit_time>=1.:
			present_camera(1.)
	else:
		walker.move(direction,delta)
	if seat_hint:
		var deck := walker.market_park!=null and not walker.market_park.riding and Walk.MarketPark.on_deck(walker.eye)
		seat_hint.visible = sit_time==0. and (deck or near_bench() or not rooms.action().is_empty())

func school_road(roads: Array) -> void:
	var lower := PackedVector3Array()
	var upper := PackedVector3Array()
	var half := 0.
	var lower_half := 0.
	for road: Dictionary in roads:
		var pts: Array = road.pts
		if pts.is_empty():
			continue
		var first := walker.point(pts[0])
		if first.distance_to(Vector3(221.62,13.51,-134.11))<.1:
			bend_drain(pts,road.w*.5)
		elif first.distance_to(Vector3(188.36,3.96,-69.94))<.1:
			lower_half = float(road.w)*.5
			for pt: Array in pts:
				lower.append(walker.point(pt))
		elif first.distance_to(Vector3(211.4,6.11,-83.68))<.1:
			half = float(road.w)*.5
			for pt: Array in pts:
				upper.append(walker.point(pt))
	if lower.size()<28 or upper.size()<47 or lower[-1].distance_to(upper[0])>.05:
		push_error("[town] 선로 옆 오르막 연결 자료 누락")
		return

	var edge := PackedVector3Array()
	# N285 건널목 출구를 남기고 전봇대 앞쪽까지 방호판과 충돌선을 잇는다.
	for i in range(3,lower.size()-1):
		var before := (lower[i]-lower[i-1]).cross(Vector3.DOWN).normalized()
		var after := (lower[i+1]-lower[i]).cross(Vector3.DOWN).normalized()
		var miter := (before+after)/(1.+before.dot(after))
		var width := lerpf(1.64,lower_half-.33,smoothstep(18,21,i))
		width = lerpf(width,half-.05,smoothstep(23,27,i))
		edge.append(lower[i]-miter*width)
	var side := (upper[29]-upper[0]).cross(Vector3.DOWN).normalized()
	for i in range(47):
		edge.append(upper[i]-side*(half-.10+.16*smoothstep(7,33,i)))
	road_fence(edge)
	# 선로 옆 측구는 rail_lane.track_drain에서 실제 차도 면에 맞춰 생성한다.

func bend_drain(pts: Array,half: float) -> void:
	var edge := PackedVector3Array()
	var curb := preload("res://world/buildings/Structure.gd").new()
	add_child(curb)
	var last := Vector3.ZERO
	# 과자점 쪽으로 올라가며 굽이 바깥쪽의 두 변을 이어 붙인다.
	for i in range(6,32):
		var p := walker.point(pts[i])
		var before := (p-walker.point(pts[i-1])).cross(Vector3.DOWN).normalized()
		var after := (walker.point(pts[i+1])-p).cross(Vector3.DOWN).normalized()
		var side := (before+after)/(1.+before.dot(after))
		edge.append(p-side*(half-.23))
		var at := p-side*(half+.032)
		if i>6:
			curb.span(last-Vector3.UP*.83,at-Vector3.UP*.83,.16,1.7,"716f65")
			curb.span(last+Vector3.UP*.055,at+Vector3.UP*.055,.164,.104,"b5b0a2")
		last = at
	school_drain(edge)
	curb.finish_parts()

func school_drain(points: PackedVector3Array) -> void:
	var ditch := preload("res://world/buildings/Structure.gd").new()
	add_child(ditch)
	for i in range(points.size()-1):
		var a := points[i]
		var b := points[i+1]
		var side := (b-a).cross(Vector3.DOWN).normalized()
		var along := a.direction_to(b)
		ditch.span(a-Vector3.UP*0.036,b-Vector3.UP*0.036,0.385,0.092,"514d45")
		for j in range(2):
			var k := 2*i+j
			var p := a.lerp(b,j*0.5)+along*0.009
			var q := a.lerp(b,(j+1)*0.5)-along*0.009
			var mid := (p+q)*0.5
			if k%13 == 4:
				ditch.span(p+Vector3.UP*0.009,q+Vector3.UP*0.009,0.35,0.028,"302f2a")
				for n in range(12):
					var bar := p.lerp(q,(n+0.5)/12.0)+Vector3.UP*0.026
					ditch.span(bar-side*0.174,bar+side*0.174,0.019,0.012,"888982")
			else:
				var tint: String = ["a29c8e","979288","a59e92","99958b","9f998e"][k%5]
				ditch.span(p,q,0.35,0.052,tint)
				for edge: float in [-0.115,0.115]:
					var slot := mid+side*edge+Vector3.UP*0.027
					ditch.span(slot-along*0.044,slot+along*0.044,0.024,0.004,"484642")
	ditch.finish_parts()

func road_fence(points: PackedVector3Array, ridge := false, west_track := false) -> void:
	var edge := PackedVector2Array()
	var bounds := Rect2()
	var rail := preload("res://world/buildings/Structure.gd").new()
	add_child(rail)
	var last := Vector3.ZERO
	for i in range(points.size()):
		var at := points[i]
		var flat := Vector2(at.x,at.z)
		edge.append(flat)
		bounds = Rect2(flat,Vector2.ZERO) if i==0 else bounds.expand(flat)
		# 육교 쪽(x>230.2)의 난간은 RailBank.gd가 그린다.
		var drawn := ridge or west_track or last.x<230.2 or i==0
		if i>0 and not ridge and not west_track and preload("res://world/railway/Trackside.gd").guard(rail,last,at,i):
			last = at
			continue
		if i>0 and west_track and preload("res://world/districts/west/NorthRow.gd").mesh_fence(rail,last,at):
			last = at
			continue
		if i>0 and drawn:
			rail.span(last-Vector3.UP*0.087,at-Vector3.UP*0.087,0.212,0.40,"8a8477")
			rail.span(last+Vector3.UP*0.128,at+Vector3.UP*0.128,0.227,0.04,"b4ad9c")
			for height: float in [0.42,0.72,1.075]:
				var off := Vector3.UP*height
				var width := 0.048 if height>1 else 0.027
				rail.span(last+off,at+off,width,width,"798e89" if height>1 else "526660")
		if ridge or (i%2==0 and drawn):
			rail.piece(at+Vector3.UP*0.61,Vector3(0.066,0.96,0.066),"536c67")
			rail.piece(at+Vector3.UP*0.177,Vector3(0.118,0.067,0.118),"464b45")
			rail.piece(at+Vector3.UP*1.08,Vector3(0.078,0.067,0.078),"8b9c91")
			if i%8==0 or i==points.size()-1:
				rail.piece(at+Vector3.UP*0.9,Vector3(0.072,0.093,0.072),"e1bd79")
		last = at
	if west_track:
		walker.west_track.append(edge)
	elif ridge:
		walker.ridge_edge = edge
		walker.ridge_bounds = bounds.grow(.34)
	else:
		walker.fence = edge
		walker.fence_bounds = bounds.grow(.34)
	rail.finish_parts()
