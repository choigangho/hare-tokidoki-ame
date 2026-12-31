extends SceneTree
const Lab = preload("res://road_lab/roads.gd")
var lab := Lab.new()

func _initialize() -> void:
	lab.testing = true
	root.add_child.call_deferred(lab)
	run.call_deferred()

# Probe both sides of each traced corner in the actual collision mesh.
func check_lips(edge: Dictionary) -> int:
	var failures := 0
	for key in edge.nose_cuts:
		var i := int(key)
		var a: Array = edge.rows[i-1]
		var b: Array = edge.rows[i]
		var forward := (lab.point(b)-lab.point(a)) * Vector3(1,0,1)
		for j in edge.nose_cuts[key].size():
			var xy: Array = edge.nose_cuts[key][j]
			var anchor := Vector3(xy[0],b[2],-xy[1])
			if edge.has("tracks"):
				# The vertical face stops where the sloping panel begins.
				# Probe both heights on the stone, just clear of that seam.
				var toward := across(b,float(j))-anchor
				anchor += toward.normalized()*.035
				forward = Vector3(-toward.z,0,toward.x)
				if j == 1:
					forward = -forward
			for side in [-1,1]:
				var p := anchor+forward.normalized()*.012*float(side)
				var hit := lab.ray(p+Vector3.UP*.40,p-Vector3.UP*.40,1)
				var target := float(a[2] if side<0 else b[2])
				if side<0 and edge.has("riser_m"):
					target = move_toward(b[2],a[2],edge.riser_m[i])
				if side>0 and edge.has("side_heights"):
					var span := Vector2(b[5]-b[3],b[6]-b[4])
					var offset := Vector2(xy[0]-b[3],xy[1]-b[4])
					var levels: Array = edge.side_heights[i]
					target = lerpf(levels[0],levels[1],offset.dot(span)/span.length_squared())
				if hit.is_empty() or absf(hit.position.y-target)>.015:
					print("LIP FAILURE ",edge.id," ",key," ",xy," ",side)
					failures += 1
	return failures

func run() -> void:
	await physics_frame
	await physics_frame
	var fails := 0
	var walked := 0
	var ticks := 0
	# Euler tour of both directions of every edge, starting at the playable spawn.
	var outgoing := {}
	for e in lab.edges:
		if e.has("nose_cuts"):
			fails += check_lips(e)
		for rev in [false,true]:
			var n := int(e.nodes[int(rev)])
			if not outgoing.has(n):
				outgoing[n] = []
			outgoing[n].append([e,rev])
	var stack := [[null,false,int(lab.edges[4].nodes[0])]]
	var tour := []
	while not stack.is_empty():
		var node := int(stack.back()[2])
		if outgoing[node].is_empty():
			tour.append(stack.pop_back())
		else:
			var link: Array = outgoing[node].pop_back()
			stack.append([link[0],link[1],int(link[0].nodes[int(not link[1])])])
	tour.pop_back()
	tour.reverse()
	var start := lab.foot
	var resets := 0
	for link in tour:
		var e: Dictionary = link[0]
		var reverse: bool = link[1]
		var rows: Array = e.rows.duplicate()
		if reverse:
			rows.reverse()
		if lab.foot.distance_to(lab.point(rows[0]))>.30:
			resets += 1
			lab.foot = lab.point(rows[0])
		var ok := true
		Input.action_press("ui_up")
		for i in range(1,rows.size()):
			var end := lab.point(rows[i])
			var d := end-lab.foot
			d.y = 0
			var steps := ceili(d.length()/.05)
			if steps == 0:
				continue
			lab.face(end)
			for j in steps:
				ticks += 1
				if not lab.walk(d.length()/steps/1.65):
					print("BLOCK ",e.id," ",reverse," ",i," ",lab.foot)
					ok = false
					break
			if not ok or absf(lab.foot.y-end.y)>.30:
				if ok:
					print("HEIGHT ",e.id," ",reverse," ",i," ",lab.foot," ",end)
				ok = false
				break
		Input.action_release("ui_up")
		walked += 1
		if not ok:
			fails += 1
	print("TOUR ",tour.size()," / ",lab.edges.size()*2," RESETS ",resets," RETURN ",lab.foot.distance_to(start))
	if resets or tour.size()!=lab.edges.size()*2 or lab.foot.distance_to(start)>.30:
		fails += 1
	print("WALK ",walked," FAILED ",fails," TICKS ",ticks)
	var strips := 0
	# Step off the upper tread onto the projecting corner of the deck
	# and rejoin the main strip. The usual margin paths miss this panel.
	var corner := PackedVector3Array([
		Vector3(257.07,2.725,20.10),Vector3(256.49,2.725,20.88),
		Vector3(256.13,2.725,21.15),Vector3(256.25,2.73,21.77),
		Vector3(257.12,2.734,22.19)])
	for direction in 2:
		strips += 1
		if not walk_path(corner):
			fails += 1
			print("DECK BLOCK LN093 ",direction)
		corner.reverse()
	# Left slab at N112 bypasses the first short tread on the right.
	var slab := PackedVector3Array([
		Vector3(109.12,60.135,-173.90),Vector3(109.09,60.341,-174.51),
		Vector3(109.05,60.341,-174.76),Vector3(109.01,60.483,-175.01),
		Vector3(108.95,60.604,-175.24),Vector3(108.90,60.735,-175.57)])
	for direction in 2:
		strips += 1
		if not walk_path(slab):
			fails += 1
			print("SLAB BLOCK side0 ",direction)
		slab.reverse()
	for edge in lab.edges:
		for track in edge.get("tracks",[]):
			for offset: float in [0.0,-.65,.65]:
				var path := PackedVector3Array()
				for i in range(int(track[0])-1,int(track[1])+1):
					var t := Lab.track_position(track,i) + offset * Lab.track_half_width(track,i)
					path.append(contour(edge,i,t))
				# A vertical riser has two heights at its exact plan coordinate.
				# Cross it both ways and test the sole 1 cm on either side.
				var toe := int(track[0])-1
				if edge.rows[toe][7]:
					var contact := path[0]
					var forward := path[1] - contact
					var planar := Vector2(forward.x,forward.z).length()
					var inside := contact + forward * (.01/planar)
					var outside := contact - forward * (.01/planar)
					outside.y = edge.rows[toe-1][2]
					if edge.has("riser_m"):
						outside.y = move_toward(contact.y,outside.y,edge.riser_m[toe])
					path[0] = inside
					path.insert(0,outside)
				for direction in 2:
					strips += 1
					if not walk_path(path):
						fails += 1
						print("TRACK BLOCK ",edge.id," ",track[0]," ",offset," ",direction)
					path.reverse()
		if not edge.has("paved_strip"):
			continue
		for side in ["left","right"]:
			if edge.paved_strip.side != "both" and edge.paved_strip.side != side:
				continue
			for reverse in [false,true]:
				strips += 1
				if not check_strip(edge,reverse,side):
					fails += 1
					print("STRIP BLOCK ",edge.id," ",side," ",reverse)
	print("SIDE DIRECTIONS ",strips," TOTAL FAILURES ",fails)
	var turns := 0
	for owner in lab.edges:
		if not owner.has("junction") and not (owner.has("paving_center") and owner.has("open_sides")):
			continue
		var arms := []
		for e in lab.edges:
			if e.nodes[0] == owner.nodes[0] and e.has("mouth"):
				arms.append(e)
			elif e.nodes[1] == owner.nodes[0] and e.has("end_mouth"):
				# Approach the second junction looking out along the same link.
				var link_in: Dictionary = e
				if e.rows.size()==2:
					# N276. The apron now reaches the stair. Include the
					# actual two stone sills before turning off either way.
					for flight in lab.edges:
						if flight.nodes[1] == e.nodes[0] and flight.rows[-1] == e.rows[0]:
							link_in = flight.duplicate(true)
							link_in.rows.append(e.rows[-1])
							if link_in.has("side_heights"):
								link_in.side_heights.append([e.rows[-1][2],e.rows[-1][2]])
							break
					assert(link_in.rows.size() >= 4)
				var reversed_rows := []
				for j in range(1,4):
					var r: Array = link_in.rows[-j]
					reversed_rows.append([r[0],r[1],r[2],r[5],r[6],r[3],r[4],0,r[8]])
				arms.append({"id": e.id, "rows": reversed_rows, "reverse_link": link_in})
		if arms.size() != owner.open_sides.size():
			fails += 1
		for a in arms:
			for b in arms:
				if a.id == b.id:
					continue
				for side in [.2,.8]:
					var center := lab.point(a.rows[0])
					var entry := bank_point(a,1,side)
					var exit := bank_point(b,1,1.0-side)
					var path := PackedVector3Array([approach(a,side),entry,
						entry.lerp(center,.6),exit.lerp(center,.6),exit,approach(b,1.0-side)])
					# A reversed stair ends at a vertical face with two heights.
					# Walk both treads instead of sampling exactly on the lip.
					if a.has("reverse_link") and a.reverse_link.rows[-3][7]:
						var link: Dictionary = a.reverse_link
						path[0] = tread_point(link,link.rows.size()-3,1.0-side)
						path.insert(0,tread_point(link,link.rows.size()-4,1.0-side))
					if b.has("reverse_link") and b.reverse_link.rows[-3][7]:
						var link: Dictionary = b.reverse_link
						path[-1] = tread_point(link,link.rows.size()-3,side)
						path.append(tread_point(link,link.rows.size()-4,side))
					turns += 1
					if not walk_path(path):
						fails += 1
						print("TURN BLOCK ",a.id," -> ",b.id," ",side," ",lab.foot)
	# At the station, shrine and N312, the seams are away
	# from the T junction. Walk through them near both margins.
	var by_id := {}
	for edge in lab.edges:
		by_id[edge.id] = edge
	# Walk from the shops to the grass past each pair of drain strips.
	for street_key in ["road52:0","road58:2","road58:1","road58:0","road60"]:
		var park_road: Dictionary = by_id[street_key]
		var verges: Dictionary = park_road.park_sections
		for offset in verges.rows.size():
			var index433: int = int(verges.start)+offset
			var row433: Array = park_road.rows[index433]
			var way := PackedVector3Array()
			var split: Array = verges.rows[offset][0]
			for ratio in [float(split[0])*.53,(split[1]+split[2])*.5,.48,
					(split[3]+split[4])*.5,(split[5]+split[6])*.5]:
				var step433 := across(row433,ratio)
				step433.y = lateral_height(park_road,index433,ratio)
				way.append(step433)
			for direction in 2:
				turns += 1
				if not walk_path(way):
					fails += 1
					print("PARK CROSS BLOCK ",street_key," ",index433," ",direction)
				way.reverse()
	# N460. Cross the actual drain and lip in both directions, from
	# the high straight kerb to the lowered end beside the crossing.
	var kerb460: Dictionary = by_id["road52:0"].first_bank
	for i in range(1,kerb460.lip.size()-1):
		var outside := lab.point(kerb460.gutter[i])
		var inside := lab.point(kerb460.lip[i])
		var radial := (inside-outside)*Vector3(1,0,1)
		var across_lip := PackedVector3Array([outside-radial*.65,outside,
			inside+radial*.35,inside+radial*.8])
		for direction in 2:
			turns += 1
			if not walk_path(across_lip):
				fails += 1
				print("CURB BLOCK ",i," ",direction)
			across_lip.reverse()
	# Cross the railway avenue seam at every cut, including the two
	# sloping junction returns. A lengthwise walk can miss a narrow slit.
	var frontage: Array = by_id["osm_1463673880.0:4"].rows
	var avenue_rows: Array = by_id["osm_1033108545.0:9"].rows
	for i in range(1,frontage.size()-1):
		var street_cut: Array = avenue_rows[-2] if i == frontage.size()-2 else avenue_rows[i]
		var cross_path := PackedVector3Array([across(street_cut,.76),across(frontage[i],.72)])
		for direction in 2:
			turns += 1
			if not walk_path(cross_path):
				fails += 1
				print("FRONTAGE BLOCK ",i," ",direction)
			cross_path.reverse()
	frontage = by_id["osm_1463673880.0:5"].rows
	avenue_rows = by_id["osm_1033108545.0:7"].rows
	for i in range(1,frontage.size()-1):
		var crossing := PackedVector3Array([across(avenue_rows[i],.22),across(frontage[i],.33)])
		for direction in 2:
			turns += 1
			if not walk_path(crossing):
				fails += 1
				print("TUNNEL FRONTAGE BLOCK ",i," ",direction)
			crossing.reverse()
	# F046: step around the open leaf, then return to the stair apron.
	var gate_recess := PackedVector3Array([Vector3(461.62,14.31,-238.22),
		Vector3(458.78,14.32,-238.88),Vector3(458.14,14.34,-240.18),
		Vector3(458.6,14.323,-240.29),Vector3(460.51,14.326,-241.69)])
	for direction in 2:
		turns += 1
		if not walk_path(gate_recess):
			fails += 1
			print("F046 GATE BLOCK ",direction)
		gate_recess.reverse()
	# Cross both sides of the alley south of the traffic island, then
	# check the full oblique cut of the arterial just inside x=930.
	for market_path in [
			[Vector3(846.09,5.56,-595.24),Vector3(852.28,5.45,-599.16),
			 Vector3(855.646,5.41,-595.429),Vector3(856.41,5.41,-594.536)],
			[Vector3(844.45,5.56,-591.8),Vector3(845.6,5.56,-590.9),Vector3(852.32,5.64,-587.3),
			 Vector3(853.37,5.649,-586.173),Vector3(855.384,5.615,-588.238),Vector3(855.65,5.6,-588.46),
			 Vector3(860.889,5.18,-586.623),Vector3(862.876,5.18,-588.322)],
			[Vector3(927.235,4.196,-536.87),Vector3(929.65,4.18,-528.1),
			 Vector3(929.65,4.18,-539.5),Vector3(927.235,4.196,-536.87)]]:
		var crossing_path := PackedVector3Array(market_path)
		for direction in 2:
			turns += 1
			if not walk_path(crossing_path):
				fails += 1
				print("MARKET MOUTH BLOCK ",direction)
			crossing_path.reverse()
	# Avoid accumulated movement rounding outside the open perimeter.
	# Test both the lip and the line a pedestrian would use by the wall.
	for inset in [.05,.40]:
		var east_turn := PackedVector3Array([Vector3(692.379,2.849,-236.197),
			Vector3(697.877,2.849,-239.178),Vector3(700.35,2.64,-239.53+inset),
			Vector3(705.658,2.412,-239.076+inset),Vector3(706.329,2.382,-232.677)])
		for direction in 2:
			turns += 1
			if not walk_path(east_turn):
				fails += 1
				print("EAST FERRY CORNER BLOCK ",direction," ",inset)
			east_turn.reverse()
	var bank_walk: Array = by_id["osm_1463673880.0:8"].rows
	var bank_street: Array = by_id["osm_1033108545.0:4"].rows
	for i in range(1,bank_walk.size()-1):
		var opposite: int = clampi(bank_walk.size()-i-1,1,bank_street.size()-2)
		var traverse := PackedVector3Array([across(bank_street[opposite],.28),across(bank_walk[i],.8)])
		for direction in 2:
			turns += 1
			if not walk_path(traverse):
				fails += 1
				print("BANK PAVEMENT BLOCK ",i," ",direction)
			traverse.reverse()
	# Follow the building side through both mouths of the rail crossing.
	var rail_front := PackedVector3Array()
	for part in [["osm_1151227572.0:2",-5,-1],["osm_1151227572.0:3",1,3],
			["osm_1151227572.0:4",1,20]]:
		var cuts: Array = by_id[part[0]].rows
		for i in range(part[1],part[2]):
			rail_front.append(across(cuts[i],.16))
	for direction in 2:
		turns += 1
		if not walk_path(rail_front):
			fails += 1
			print("RAIL FRONT BLOCK ",direction)
		rail_front.reverse()
	var ferry_turn := PackedVector3Array([Vector3(686.13,2.142,-201.765),
		Vector3(685.3,2.27,-209.5),Vector3(691,2.43,-223.7),Vector3(689.6,2.63,-228.6)])
	for direction in 2:
		turns += 1
		if not walk_path(ferry_turn):
			fails += 1
			print("FERRY TURN BLOCK ",direction)
		ferry_turn.reverse()
	var clipped := PackedVector3Array([Vector3(484.495,2.151,-104.475),
		Vector3(476.5,2.15,-105.8),Vector3(462,2.07,-100.7)])
	for direction in 2:
		turns += 1
		if not walk_path(clipped):
			fails += 1
			print("PORT LIMIT BLOCK ",direction)
		clipped.reverse()
	# Leave the curved street, follow the outside of the forecourt,
	# and rejoin the north alley. Also cut across the south mouth.
	for track in [
		[Vector3(717.07,4.52,-317.49),Vector3(706.6,4.62,-314.93),
		 Vector3(712.85,4.61,-322.72),Vector3(721.3,4.54,-331.605)],
		[Vector3(717.48,4.46,-315.22),Vector3(711.0,4.49,-310.0),
		 Vector3(718.77,4.25,-301.2)]]:
		var forecourt := PackedVector3Array(track)
		for direction in 2:
			turns += 1
			if not walk_path(forecourt):
				fails += 1
				print("FORECOURT BLOCK ",direction)
			forecourt.reverse()
	# Shop and park sidewalks share the road surface. Follow both kerbs,
	# then turn off at each of the two GSI openings.
	for route in [["road53:doors","road53:2","-road55:shutter","-road55:0"],["road53:doors","road53:2","road54","road61"],
			["road55:0","road55:shutter","road54","-road62"],["road62","road61"],
			["-road67","N179:upper"],["road68","N189:lot"],["-N179:upper","N189:lot"],
			["road48","road68","road67"],["road68","road43"],["-road43","road67"],["road48","bridge"],["-road68","bridge"],
			["-osm_123167427.0:0","rail10:cross","-osm_1151227572.0:island","osm_1151227571.0:0","osm_1151227571.0:1","osm_1151227571.0:2"],
			["osm_680062761.0:5","osm_680062761.0:6","osm_680062761.0:7"],
			["osm_1151224315.0:2","osm_1151224315.0:outer"],
			["-osm_123166706.0:0","osm_1384191899.0:0","osm_1384191899.0:1","osm_1384191899.0:outer"],
			["osm_216643644.0","osm_1033108545.0:0","osm_1033108545.0:1"],
			["-osm_1151227572.0:2","-rail10:cross","-osm_1033108545.0:0"],
			["osm_1151227571.0:0","osm_1151227571.0:1","osm_1151227571.0:2","-osm_1151224315.0:1"],
			["osm_1151227572.0:0","-gsi_rdcl_211.0:0","join105","osm_1151227571.0:1","osm_1151227571.0:2"],
			["osm_123167178.0:6","osm_123167178.0:7","-osm_123166756.0:2","-osm_123166756.0:1","-osm_123166756.0:0","market919:walk"],
			["-osm_123166756.0:0","market919:street"],
			["-market919:walk","market919:street"],
			["osm_1151227572.0:0","osm_1151227572.0:1"],
			["osm_1151224315.0:0","osm_1151224315.0:1"],
			["osm_123166706.0:1","osm_123166706.0:2","-osm_123166638.0"],
			["osm_1151227576.0:0","osm_1151227576.0:1","osm_123166706.0:2"],
			["osm_1151227577.0:1","osm_123166756.0:1","osm_1151224315.0:0","-osm_1151227576.0:0"],
			["w533075207-0","w533075210-0","w533075210-1:0","w533075210-1:1"],
			["-w533075207-0","N460:turn","N460:through","N462:plate","N462:exit","-N458:front"],
			["w465893695-0:0","w465893695-0:park","w465893695-0:1","w558519991-0","park:exit"],
			["N391:east","N391:bank","-N391:west"],
			["-w465893695-0:0","join37","road57:1","road57:2","-R57"],["w533075207-0","road53:doors","road53:2"],["w533075210-0","-road51:0","road59"]]:
		for side in [.15,.85]:
			var kerb := PackedVector3Array()
			for name in route:
				var reverse_route: bool = name.begins_with("-")
				var segment: Dictionary = by_id[name.trim_prefix("-")]
				for idx in segment.rows.size():
					var row: int = segment.rows.size()-1-idx if reverse_route else idx
					var offset: float = 1.0-side if reverse_route else side
					var pt := bank_point(segment,row,offset)
					if segment.rows[row][7]:
						pt = tread_point(segment,row,offset)
					if kerb.is_empty() or pt.distance_to(kerb[-1])>.001:
						kerb.append(pt)
			for direction in 2:
				turns += 1
				if not walk_path(kerb):
					fails += 1
					print("ARCADE WALK BLOCK ",route," ",side," ",direction)
				kerb.reverse()
	# Both sides of each station kerb, including the dropped portion at
	# the corner. Keep checkpoints clear of the near-vertical faces.
	var curb_sections: Dictionary = by_id["road50"].frontage
	for name in ["park","shop"]:
		var cuts: Array = curb_sections[name]
		for i in range(1,cuts.size()-1):
			var section: Array = cuts[i]
			var top := lab.point(section[2 if name=="park" else 0])
			var toe := lab.point(section[1])
			var axis := (top-toe)*Vector3(1,0,1)
			axis = axis.normalized()
			var across_walk := PackedVector3Array([toe-.28*axis,toe-.04*axis,
					top+.04*axis,top+.43*axis])
			for direction in 2:
				turns += 1
				if not walk_path(across_walk):
					fails += 1
					print("STATION CURB BLOCK ",name," ",i," ",direction)
				across_walk.reverse()
	# N097 crest to the N166 crosswalk, without resetting at either portal.
	for side in [.2,.5,.8]:
		var passage := PackedVector3Array()
		for key in ["LN017:0","LN017:1","railpass:n","railpass:under","railpass:s"]:
			var segment: Dictionary = by_id[key]
			var backwards: bool = key in ["LN017:1","railpass:s"]
			var stops := range(1,segment.rows.size())
			if backwards:
				stops.reverse()
			for idx in stops:
				var pt := tread_point(segment,idx,1.0-side if backwards else side)
				if passage.is_empty() or pt.distance_to(passage[-1]) > .001:
					passage.append(pt)
		for direction in 2:
			turns += 1
			if not walk_path(passage):
				fails += 1
				print("RAIL PASS BLOCK ",side," ",direction," ",lab.foot)
			passage.reverse()
	for pair in [["road49:1","road37"],["road52:0","road52:1"],["north-landing","road16:2"],["LN053","LN053-outer"],
			["LN128:rise","join27"],["join27","w683812577-0"],["N142","LN053"],["LN055:0","LN055:1"],["w680495614-0","w680495615-0"],["yard-apron","east-door"],
			["R56","road56:rail"],["subway-s","w751921465"],["subway-n","w751921467"],
			["w751921465","station-s"],["w751921467","station-n:0"]]:
		var incoming: Array = by_id[pair[0]].rows
		var outgoing_rows: Array = by_id[pair[1]].rows
		for side in [.2,.8]:
			var seam := across(incoming[-1],side)
			var a := seam.move_toward(across(incoming[-2],side),.30)
			var b := seam.move_toward(across(outgoing_rows[1],side),.30)
			# An outgoing riser has a horizontal landing right up to its
			# lip. Check that surface and the next tread independently.
			if outgoing_rows[1][7]:
				# The vertical face has two possible heights at the exact
				# edge. Stop 2 cm before it, then test the next tread.
				var lip := across(outgoing_rows[1],side)
				lip.y = seam.y
				b = lip.move_toward(seam,minf(.02,lip.distance_to(seam)*.5))
			var path := PackedVector3Array([a,seam,b])
			if outgoing_rows[1][7]:
				var tread := across(outgoing_rows[1],side).lerp(across(outgoing_rows[2],side),.5)
				tread.y = outgoing_rows[1][2]
				path.append(tread)
			# Follow the exit around the wall, beyond the shared cut.
			if pair[1] in ["station-s","station-n:0"]:
				for j in range(1,14):
					path.append(across(outgoing_rows[j],side))
			for direction in 2:
				turns += 1
				if not walk_path(path):
					fails += 1
					print("SEAM BLOCK ",pair," ",side," ",direction)
				path.reverse()
	# Walk both sides of the two returns, including the narrow east
	# entrance. Sample on the tread rather than exactly on a riser.
	for pair in [["LN113","tree:lower"],["tree:side","tree:side-top"],
			["tree:east","tree:step"],["tree:west","LN125"],["tree:climb","LN032"]]:
		var a: Dictionary = by_id[pair[0]]
		var b: Dictionary = by_id[pair[1]]
		for side in [.2,.8]:
			var path := PackedVector3Array()
			for i in range(1,a.rows.size()):
				path.append(tread_point(a,i,side))
			for i in range(b.rows.size()-2,0,-1):
				path.append(tread_point(b,i,1.0-side))
			for direction in 2:
				turns += 1
				if not walk_path(path):
					fails += 1
					print("TREE BLOCK ",pair," ",side," ",direction)
				path.reverse()
	# Run along the playing field past both former cut points and
	# over the new shared section on the straight to the northeast.
	for side in [.1,.9]:
		var path := PackedVector3Array()
		for row in by_id["road15:school"].rows:
			path.append(across(row,side))
		var beyond: Array = by_id["road15:3"].rows
		for i in range(beyond.size()-2,beyond.size()-11,-1):
			path.append(across(beyond[i],1.0-side))
		for direction in 2:
			turns += 1
			if not walk_path(path):
				fails += 1
				print("FIELD BLOCK ",side," ",direction)
			path.reverse()
	# Walk the seaward edge and the inside bend off the OSM centreline.
	for points in [[[703,194],[706,191.30],[713,195.15],[719,198.48],[721,200.05]],
			[[703,205],[706.15,200.98],[708.95,199.3],[711,199.45],[720.5,204.1]]]:
		var pier_path := PackedVector3Array()
		for xy in points:
			pier_path.append(Vector3(xy[0],2.142,-xy[1]))
		for direction in 2:
			turns += 1
			if not walk_path(pier_path):
				fails += 1
				print("PIER TURN BLOCK ",points[0]," ",direction)
			pier_path.reverse()
	# Shared pavements have route guides, not independent road edges.
	# Preserve the existing through-link walks and cover every other
	# physical strip, including short branches and dead ends.
	var margin_count := 0
	for edge in lab.edges:
		if edge.has("on_paving") and edge.on_paving not in ["station:plaza","station:crosswalk"]:
			continue
		for side in [.15,.85]:
			var margin := margin_path(edge,side,by_id)
			for direction in 2:
				turns += 1
				margin_count += 1
				if not walk_path(margin):
					fails += 1
					print("MARGIN BLOCK ",edge.id," ",side," ",direction)
				margin.reverse()
	print("MARGIN DIRECTIONS ",margin_count," TOTAL FAILURES ",fails)
	# N430: walk from the opposite metal covers to both ends of
	# the shutter. The top lip is skewed with respect to the first.
	var run430: Dictionary = by_id["N430:steps"]
	for side430 in [.14,.50,.86]:
		var line430 := PackedVector3Array()
		var west430: Dictionary = by_id["road55:0"] if side430 <= .5 else by_id["road55:shutter"]
		var index430: int = west430.rows.size()-1 if side430<=.5 else 2
		if side430 < .5:
			index430 -= 2
		for f430 in [.95,.65,.3,.055]:
			line430.append(tread_point(west430,index430,f430))
		for r430 in [1,2,3,4]:
			line430.append(tread_point(run430,r430,side430))
		for direction in 2:
			turns += 1
			if not walk_path(line430):
				fails += 1
				print("N430 SHUTTER BLOCK ",side430," ",direction)
			line430.reverse()
	# F355: cross the return of the tiled step from the side lane.
	# The same step is higher by the wall. Also cross both covers at
	# the opposing recessed door without walking through its back.
	var tiled345: Dictionary = by_id["F345:tile"]
	var south_alley355: Dictionary = by_id["w123167304-0"]
	for part in [.22,.76]:
		var trace := PackedVector3Array()
		for side in [.06,.40,.77,.995]:
			trace.append(tread_point(south_alley355,4,side).lerp(tread_point(south_alley355,5,side),part))
		trace.append(tread_point(tiled345,3,.27))
		trace.append(tread_point(tiled345,1,.29))
		for direction in 2:
			turns += 1
			if not walk_path(trace):
				fails += 1
				print("F345 TILE BLOCK ",part," ",direction)
			trace.reverse()
	var door355 := PackedVector3Array()
	for side in [.92,.74,.43,.18,.05]:
		door355.append(tread_point(south_alley355,12,side))
	for direction in 2:
		turns += 1
		if not walk_path(door355):
			fails += 1
			print("F355 RECESS BLOCK ",direction)
		door355.reverse()
	# Follow each narrow sidewalk across the reversed joint, then
	# cross at the garage aprons and at the full-height kerbs.
	var avenue_paths := [PackedVector3Array(),PackedVector3Array()]
	var transverse := [322.0,326.0,332.0,338.0,346.0,350.0,354.0]
	var target73 := 0
	for key in ["road73","road73:parking","road73:rail"]:
		var avenue: Dictionary = by_id[key]
		var rear: bool = key == "road73:rail"
		var route := range(avenue.rows.size()-2,0,-1) if rear else range(1,avenue.rows.size())
		for i in route:
			for flank in 2:
				var t := .049 if flank == 0 else .88
				avenue_paths[flank].append(tread_point(avenue,i,1.0-t if rear else t))
			if target73 < transverse.size() and avenue.rows[i][0] >= transverse[target73]:
				var cross73 := PackedVector3Array()
				for t in [.049,.29,.65,.88]:
					cross73.append(tread_point(avenue,i,1.0-t if rear else t))
				avenue_paths.append(cross73)
				target73 += 1
	assert(avenue_paths.size() == 9)
	for route73 in avenue_paths:
		for direction in 2:
			turns += 1
			if not walk_path(route73):
				fails += 1
				print("RAIL AVENUE BLOCK ",route73[0]," ",direction)
			route73.reverse()
	# From the arcade, cross the grating and pass the end of the awning.
	# Turn both ways along the sidewalk and also cross the dropped kerb.
	var aisle222: Dictionary = by_id["parking-screen"]
	var spine222: Dictionary = by_id["road73"]
	for i in 3:
		var side222: float = [.09,.5,.91][i]
		var crossing222 := PackedVector3Array([lab.point(aisle222.rows[0])])
		for j in range(1,aisle222.rows.size()-1):
			crossing222.append(tread_point(aisle222,j,side222))
		if i == 1:
			for t in [.95,.83,.71,.50]:
				crossing222.append(tread_point(spine222,65,t))
		elif i == 0:
			for j in range(59,49,-1):
				crossing222.append(tread_point(spine222,j,.92))
		else:
			for j in range(4,16):
				crossing222.append(tread_point(by_id["road73:parking"],j,.92))
		for direction in 2:
			turns += 1
			if not walk_path(crossing222):
				fails += 1
				print("LOT 222 BLOCK ",direction," ",side222)
			crossing222.reverse()
	# Enter the three recessed stalls from the sidewalk, without
	# homing towards the central node or hopping to the road level.
	for j in [42,48,54,75]:
		var east222: bool = j>65
		var road222: Dictionary = by_id["road73:parking"] if east222 else spine222
		var row222: int = j-65 if east222 else j
		var trail222 := PackedVector3Array([tread_point(road222,row222,.88),
				tread_point(road222,row222,1.0)])
		var side222: float = .94 if east222 else float(j-40)/36.0
		for step222 in range(aisle222.rows.size()-2,12,-1):
			trail222.append(tread_point(aisle222,step222,side222))
		for direction in 2:
			turns += 1
			if not walk_path(trail222):
				fails += 1
				print("PARKING APRON BLOCK ",j," ",direction)
			trail222.reverse()
	# The north door sill straddles the reversed mid-link. Keep walking
	# along the actual outer stones, then cross each threshold and grate.
	var alley89paths := []
	for t in [.04,.22,.5,.81,.973]:
		var route89 := PackedVector3Array()
		for key in ["road89:0","road89:2"]:
			var lane89: Dictionary = by_id[key]
			var north89: bool = key=="road89:0"
			var seq89 := range(1,lane89.rows.size()) if north89 else range(lane89.rows.size()-2,0,-1)
			for j in seq89:
				route89.append(tread_point(lane89,j,1.0-t if north89 else t))
		alley89paths.append(route89)
	for pair89 in [["road89:0",9],["road89:0",15],["road89:2",23],
				["road89:2",9],["road89:2",3]]:
		var path89 := PackedVector3Array()
		for t in [.02,.18,.56,.92,.983]:
			path89.append(tread_point(by_id[pair89[0]],pair89[1],t))
		alley89paths.append(path89)
	for path89 in alley89paths:
		for direction in 2:
			turns += 1
			if not walk_path(path89):
				fails += 1
				print("ALLEY THRESHOLD BLOCK ",path89[0]," ",direction)
			path89.reverse()
	# Enter each private threshold only from the street, once at
	# the centre and once beside each jamb. Return down the same run.
	var apron233: Dictionary = by_id["road80"].first_bank
	for title233 in ["recess","tile"]:
		var stair233: Dictionary = apron233.stairs[title233]
		for t in [.18,.5,.82]:
			var path233 := PackedVector3Array()
			var lines233: Array = stair233.fronts
			for j in lines233.size()-1:
				var start233 := lab.point(lines233[j][0]).lerp(lab.point(lines233[j][1]),t)
				var end233 := lab.point(lines233[j+1][0]).lerp(lab.point(lines233[j+1][1]),t)
				end233.y = start233.y
				if j==0:
					var street233 := start233+(start233-end233).normalized()*.68
					street233.y = stair233.grade
					path233.append(street233)
				path233.append(start233.lerp(end233,.5))
			for direction in 2:
				turns += 1
				if not walk_path(path233):
					fails += 1
					print("N233 DOOR BLOCK ",title233," ",t," ",direction)
				path233.reverse()
	# N212 to N192. Follow each side of the paving across the seam,
	# then approach the oblique grate from the offset bicycle passage.
	var routes196 := []
	for t in [.084,.183,.794,.902]:
		var profile196 := PackedVector3Array()
		for k in ["road80:front","road80:gate","road92","osm_465916998.0","osm_465927337.0:2"]:
			var arm196: Dictionary = by_id[k]
			var rev196: bool = k=="road80:gate" or k=="osm_465916998.0"
			var series196 := range(1,arm196.rows.size()-int(arm196.get("shared_end",false)))
			if rev196:
				series196.reverse()
			for j in series196:
				profile196.append(across(arm196.rows[j],1.0-t if rev196 else t))
		routes196.append(profile196)
	var link196: Dictionary = by_id["osm_465916998.0"]
	var slot196: Dictionary = by_id["road91:1"]
	var sea196: Dictionary = by_id["osm_308674462.0"]
	for t in [.19,.50,.82]:
		var path196 := PackedVector3Array()
		for i in [3,2,1]:
			path196.append(across(slot196.rows[i],.5))
		path196.append(across(link196.rows[0],.5))
		for i in range(1,10):
			path196.append(across(sea196.rows[i],t))
		routes196.append(path196)
	for path196 in routes196:
		for direction in 2:
			turns += 1
			if not walk_path(path196):
				fails += 1
				print("ARCADE DRAIN BLOCK ",path196[0]," ",direction)
			path196.reverse()
	# N166 corner approaches and N140 lowered crossing. Read the profiles
	# from the drawn faces so every stop has an independent target height.
	var gate166: Dictionary = by_id["road73:rail"]
	var north166 := PackedVector3Array()
	var paths166 := []
	for i in range(0,52,4):
		var top := corner166(gate166,i+1,0).lerp(corner166(gate166,i+1,3),.5)
		north166.append(top)
		if i in [8,20,28,40,48]:
			var down := corner166(gate166,i+3,3)
			var over := down+(down-top).normalized()*.5
			over.y = gate166.rows[0][2]
			var across166 := PackedVector3Array([top,over])
			paths166.append(across166)
	paths166.append(north166)
	for span in [range(53,76,2),range(77,102,2)]:
		var turn166 := PackedVector3Array()
		for index in span:
			var bank := corner166(gate166,index,0)
			var inner := bank.lerp(corner166(gate166,index,2),.16)
			turn166.append(inner)
			if index in [61,69,89,97]:
				var foot166 := bank+(bank-inner).normalized()*.49
				foot166.y = gate166.rows[0][2]
				paths166.append(PackedVector3Array([inner,foot166]))
		paths166.append(turn166)
	for route166 in paths166:
		for direction in 2:
			turns += 1
			if not walk_path(route166):
				fails += 1
				print("CORNER BLOCK ",route166[0]," ",direction)
			route166.reverse()
	# F353 to F338. Start inside the south paving, cross both drain
	# covers and climb both lips, including the short eastern tread.
	for side in [.18,.50,.82]:
		var street: Dictionary = by_id["road63:drains"]
		var threshold: Dictionary = by_id["F338:entry"]
		var offset := roundi((side-.5)*6.0)
		if offset < 0:
			street = by_id["road63:west"]
			offset += street.rows.size()-1
		var section: Array = street.rows[offset]
		var cuts: Array = street.bank_cuts[offset]
		var entry_start := across(section,lerpf(cuts[3],1.0,.78))
		entry_start.y = lerpf(street.bank_levels[offset][3],street.side_heights[offset][1],.78)
		var crossing := PackedVector3Array([entry_start])
		for index in [3,2,1,0]:
			var spot := across(section,cuts[index])
			spot.y = street.bank_levels[offset][index]
			crossing.append(spot)
		for index in [1,2,3]:
			crossing.append(tread_point(threshold,index,side))
		for direction in 2:
			turns += 1
			if not walk_path(crossing):
				fails += 1
				print("F338 CROSSING BLOCK ",side," ",direction)
			crossing.reverse()
	# N402: leave the sill, cross both drains, climb the tile lip
	# and two steps, and turn onto the main sidewalk in one walk.
	for side in [.15,.5,.85]:
		var entry_path := PackedVector3Array()
		for key in ["N402:sill","N402:tiles","N402:return"]:
			var entry: Dictionary = by_id[key]
			if key == "N402:sill":
				for i in range(entry.rows.size()-1,0,-1):
					entry_path.append(tread_point(entry,i,1.0-side))
			else:
				for i in range(1,entry.rows.size()-1):
					entry_path.append(tread_point(entry,i,side))
				if key == "N402:return":
					entry_path.append(lab.point(entry.rows[-1]))
		for direction in 2:
			turns += 1
			if not walk_path(entry_path):
				fails += 1
				print("N402 TILE TURN BLOCK ",side," ",direction)
			entry_path.reverse()
	# Cut inside the corner on the house side of the return.
	var inside_turn := PackedVector3Array([
		Vector3(155.4065,2.92,12.9242), Vector3(156.0682,2.92,13.6735),
		Vector3(156.4853,2.94,14.2935), Vector3(156.9412,2.96,14.9844),
		Vector3(157.7634,2.966,15.0787), Vector3(158.2952,2.966,14.9008)])
	for direction in 2:
		turns += 1
		if not walk_path(inside_turn):
			fails += 1
			print("N402 INSIDE TURN BLOCK ",direction)
		inside_turn.reverse()
	# Cross the hinged plate at each end and between both joints.
	for key in ["road63:1","road63:quay"]:
		var span: Dictionary = by_id[key]
		var shop_left: bool = key == "road63:1"
		for index in span.rows.size():
			var row: Array = span.rows[index]
			if span.bank_cuts[index] == null:
				continue
			var side: float = 0.0 if shop_left else 1.0
			var plate_start := across(row,side)
			var cuts: Array = span.bank_cuts[index]
			var plate_inner := across(row,cuts[0 if shop_left else 2])
			if plate_start.distance_to(plate_inner) < .19:
				continue
			plate_inner.y = span.side_heights[index][0 if shop_left else 1]
			var plate_upper := across(row,cuts[1])
			plate_upper.y = span.bank_levels[index][1]
			var plate_outer := across(row,cuts[2 if shop_left else 0])
			var plate_crossing := PackedVector3Array([across(row,.5),plate_outer,plate_upper,plate_inner])
			for direction in 2:
				turns += 1
				if not walk_path(plate_crossing):
					fails += 1
					print("PLATE BLOCK ",key," ",index," ",direction)
				plate_crossing.reverse()
	# Keep a fixed distance from the platform lip through the station
	# throat. A centre-line test alone misses the return over the stair.
	for offset in [.42,1.02]:
		var path := PackedVector3Array()
		for part in ["west","stairs","east"]:
			var span: Dictionary = by_id["south:"+part]
			for row in span.rows:
				var p := across(row,0).move_toward(across(row,1),offset)
				if path.is_empty() or path[-1].distance_to(p) > .001:
					path.append(p)
		for direction in 2:
			turns += 1
			if not walk_path(path):
				fails += 1
				print("SOUTH PLATFORM BLOCK ",offset," ",direction)
			path.reverse()
	# N432 h135. Turn into the bay over the hidden landing and
	# come out along the far partition, staying above the subway.
	var bay_rows: Array = by_id["south:east"].rows
	var bay_path := PackedVector3Array([across(bay_rows[0],.25),
		across(bay_rows[0],.87),across(bay_rows[1],.87),
		across(bay_rows[2],.87),across(bay_rows[2],.25)])
	for direction in 2:
		turns += 1
		if not walk_path(bay_path):
			fails += 1
			print("SOUTH BAY BLOCK ",direction)
		bay_path.reverse()
	for t in [.18,.52,.88]:
		var landing: Array = by_id["station-s"].rows
		var throat: Array = by_id["south:stairs"].rows
		var path := PackedVector3Array([
			across(landing[0],.42).lerp(across(landing[1],.42),t),
			across(landing[0],1).lerp(across(landing[1],1),t),
			across(throat[1],.46).lerp(across(by_id["south:west"].rows[-2],.46),t)])
		for direction in 2:
			turns += 1
			if not walk_path(path):
				fails += 1
				print("SOUTH EXIT BLOCK ",t," ",direction)
			path.reverse()
	# Both through routes on the island pass two different openings.
	# Stay near the platform edges instead of visiting each junction centre.
	for flank in ["n","s"]:
		for inset in [.18,.42]:
			var path := PackedVector3Array()
			for part in ["west","lift-back","lift-"+flank,"lift-face","hall","landing","stairs-"+flank,"return","east"]:
				var span: Dictionary = by_id["island:"+part]
				var skip := int(span.shared_start)
				for i in range(skip,span.rows.size()-int(span.shared_end)):
					var t: float = inset if skip else inset*.28
					var p := across(span.rows[i],t if flank=="n" else 1.0-t)
					if path.is_empty() or path[-1].distance_to(p) > .001:
						path.append(p)
			for direction in 2:
				turns += 1
				if not walk_path(path):
					fails += 1
					print("ISLAND BLOCK ",flank," ",inset," ",direction)
				path.reverse()
	# Follow the two different paths around the arcade entrance and
	# the narrow lane to the raised bank. Negative traversal swaps sides.
	for keys in [["gsi_rdcl_136.0:0","gsi_rdcl_136.0:1","-gsi_rdcl_136.0:2"],
			["osm_123167178.0:1","-osm_123167178.0:2"],
			["osm_1463673887.0:0","-osm_1463673887.0:1"],
			["osm_308674483.0:0","osm_308674483.0:1","osm_308674483.0:2"],
			["osm_123167099.0:entry","-osm_123167099.0"],
			["osm_123166488.0:0","-osm_123166488.0:1"]]:
		for side in [.15,.85]:
			var points := PackedVector3Array()
			for key in keys:
				var inward: bool = key.begins_with("-")
				var edge: Dictionary = by_id[key.trim_prefix("-")]
				var segment := PackedVector3Array()
				for i in range(1,edge.rows.size()):
					segment.append(tread_point(edge,i,1.0-side if inward else side))
				if inward:
					segment.reverse()
				for p in segment:
					if points.is_empty() or points[-1].distance_to(p) > .001:
						points.append(p)
			for direction in 2:
				turns += 1
				if not walk_path(points):
					fails += 1
					print("ARCADE GATE BLOCK ",keys," ",side," ",direction)
				points.reverse()
	# Cross the oblique seam at N435 into the triangular bus apron.
	# The apron shares the raised sidewalk ~18 cm above the carriageway.
	var stop_path := PackedVector3Array([Vector3(116.76,3.07,26.49),
			Vector3(116.05,3.07,24.22),Vector3(115.08,3.07,27.11)])
	for direction in 2:
		turns += 1
		if not walk_path(stop_path):
			fails += 1
			print("BUS APRON BLOCK ",direction)
		stop_path.reverse()
	# Walk both margins continuously through the relocated level stretch.
	var lower_flight: Dictionary = by_id["osm_234829112.0:1"]
	var upper_flight: Dictionary = by_id["osm_234829112.0:2"]
	for side in [.15,.85]:
		var ridge_stair := PackedVector3Array()
		for i in range(1,lower_flight.rows.size()):
			ridge_stair.append(tread_point(lower_flight,i,side))
		for i in range(upper_flight.rows.size()-2,0,-1):
			ridge_stair.append(tread_point(upper_flight,i,1.-side))
		for direction in 2:
			turns += 1
			if not walk_path(ridge_stair):
				fails += 1
				print("RIDGE 528 BLOCK ",side," ",direction)
			ridge_stair.reverse()
	# The forest path has narrow inside turns. Include both sides of
	# every tread, across the next flight and the north and south arms.
	for side in [.15,.85]:
		for keys in [["osm_234829112.0:4"],["gsi_rdcl_124.0"],["gsi_rdcl_123.0"],["ridge:south"],["osm_234829112.0:3"],["osm_234829112.0:2"],["osm_454313735.0"],["saddle:elbow","saddle:toe"],["saddle:north","gsi_rdcl_116.0"],["LN083","osm_403822728.0:0"],["LN059"],["R41a"],["R41b"],["shade-apron","shade-wood","shade-landing"],["shade-middle","shade-steps"],["LN136"],["LN092","LN092-outer"],["w1463673882-2","w1463673882-3"],["bridge","bridge-s","arcade-bridge"],["w533075209-0","road69:2"],["w1463673882-3","road69:1"],["LN134","LN134-outer"],["LN022","side2"],["LN108"],["w958107647"],["w958107797-1"],["side28"],["railpass:n","railpass:under"],["side3"],["side8"],["road11","road13"],["road12"],["road17:3"],["road17:1","road17:2"],["w683814427-0"],["road10:0"],["road10:1"],["LN069"],["LN130"],["side12"],["road27:2","join8"],["west-spur:0","LN061"],["shade-low"],["LN145"],["LN145:gate"],["LN079","LN079:door"],["w600003126:north"],["LN067"],["shade-high"],["join18"],["LN114-lower"],["road40:1"],["LN029","join13"],["LN094"],["LN087:lamp","LN087:1"],["LN004"],["LN016"],["LN028"]]:
			var path := PackedVector3Array()
			for key in keys:
				var edge: Dictionary = by_id[key]
				for i in range(1,edge.rows.size()):
					path.append(tread_point(edge,i,side))
			for direction in 2:
				turns += 1
				if not walk_path(path):
					fails += 1
					print("FOREST BLOCK ",keys," ",side," ",direction)
				path.reverse()
	# Walk the low shop passage along both edges including the aprons.
	for side in [.15,.85]:
		var lane: Dictionary = by_id["camera-lane"]
		var route := PackedVector3Array()
		for i in lane.rows.size():
			route.append(tread_point(lane,i,side))
		for direction in 2:
			turns += 1
			if not walk_path(route):
				fails += 1
				print("CAMERA PASSAGE BLOCK ",side," ",direction)
			route.reverse()
	# West return. Cover the full width of the cut and both turns,
	# including the short climb between the two small footprints.
	for side in [.2,.8]:
		var lower_route := PackedVector3Array()
		var stairs_route := PackedVector3Array()
		for key in ["road28","road26:0","road26:1","road26:2","road7:1"]:
			var link: Dictionary = by_id[key]
			var first: int = link.rows.size()-10 if key=="road28" else 1
			for i in range(first,link.rows.size()):
				lower_route.append(tread_point(link,i,side))
		for key in ["join21","LN097"]:
			var link: Dictionary = by_id[key]
			for i in range(1,link.rows.size()):
				stairs_route.append(tread_point(link,i,side))
		for route in [lower_route,stairs_route]:
			for direction in 2:
				turns += 1
				if not walk_path(route):
					fails += 1
					print("WEST RETURN BLOCK ",side," ",direction)
				route.reverse()
	# Test entry into the foot flight from either direction, and leave
	# the upper landing on both the short return and the ridge stair.
	for side in [.2,.8]:
		for key in ["road28","road26:0","LN146:0","LN102"]:
			var foot_turn: bool = key in ["road28","road26:0"]
			var trace := PackedVector3Array()
			var arm: Dictionary = by_id[key]
			var run: Dictionary = by_id["join21" if foot_turn else "LN097"]
			if key in ["road28","LN146:0"]:
				for i in range(arm.rows.size()-5,arm.rows.size()-1):
					trace.append(tread_point(arm,i,side))
			else:
				for i in range(arm.rows.size()-1,0,-1):
					trace.append(tread_point(arm,i,1.0-side))
			trace.append(lab.point(run.rows[0 if foot_turn else -1]))
			for i in range(1,8):
				trace.append(tread_point(run,i if foot_turn else run.rows.size()-1-i,side))
			for direction in 2:
				turns += 1
				if not walk_path(trace):
					fails += 1
					print("WEST LANDING BLOCK ",key," ",side," ",direction)
				trace.reverse()
	# N027: cut directly across the graded pavement by the planter instead
	# of going all the way uphill to the common node at the tile roof.
	var wedge: Array = by_id["LN075"].apron
	for side in [.17,.66]:
		var shortcut := PackedVector3Array()
		for i in range(20,25):
			shortcut.append(tread_point(by_id["LN140"],i,side))
		# The 0→10 side is the planter wall. Turn on the inside edge.
		shortcut.append(lab.point(wedge[10]).lerp(lab.point(wedge[9]),.34))
		for j in range(9,1,-1):
			shortcut.append(lab.point(wedge[0]).lerp(lab.point(wedge[j]),side+.21))
		for i in range(35,30,-1):
			shortcut.append(tread_point(by_id["LN141"],i,1.0-side))
		for direction in 2:
			turns += 1
			if not walk_path(shortcut):
				fails += 1
				print("N027 PLANTER BLOCK ",side," ",direction)
			shortcut.reverse()
	# Descend into the 19.18 m return and back out along either margin.
	var hairpin: Dictionary = by_id["osm_1463675969.0"]
	for side in [.20,.80]:
		var bend_path := PackedVector3Array()
		for i in range(1,hairpin.rows.size()):
			bend_path.append(tread_point(hairpin,i,side))
			if hairpin.rows[i][0] > 697.5:
				break
		for direction in 2:
			turns += 1
			if not walk_path(bend_path):
				fails += 1
				print("EAST 692 BLOCK ",side," ",direction)
			bend_path.reverse()
	for side in [.20,.80]:
		var rail_path := PackedVector3Array()
		var rail_turn: Dictionary = by_id["N022:return"]
		for i in range(1,rail_turn.rows.size()-1):
			rail_path.append(tread_point(rail_turn,i,side))
		for direction in 2:
			turns += 1
			if not walk_path(rail_path):
				fails += 1
				print("N022 RETURN BLOCK ",side," ",direction)
			rail_path.reverse()
	# Walk both margins of the switchbacks and the F032 dead end.
	for key in ["island542:inner","island542:north","F032:entry","gsi_rdcl_29.0:1","bend444:cap",
			"house461:east","hill503:blind","LN105"]:
		var branch_steps: Dictionary = by_id[key]
		for side in [.20,.80]:
			var step_path := PackedVector3Array()
			for i in range(1,branch_steps.rows.size()-int(branch_steps.get("shared_end",false))):
				step_path.append(tread_point(branch_steps,i,side))
			for direction in 2:
				turns += 1
				if not walk_path(step_path):
					fails += 1
					print("SIDE STAIR BLOCK ",key," ",side," ",direction)
				step_path.reverse()
	# Turn from the N171 west path into each arm of the tree landing.
	for key in ["LN119","LN134","LN143"]:
		for side in [.20,.80]:
			var tree_path := PackedVector3Array()
			var west_lane: Dictionary = by_id["LN071"]
			for i in range(west_lane.rows.size()-5,west_lane.rows.size()-1):
				tree_path.append(tread_point(west_lane,i,side))
			tree_path.append(lab.point(west_lane.rows[-1]))
			if key != "LN134":
				var lower: Dictionary = by_id["bank171:steps"]
				for i in range(lower.rows.size()-2,0,-1):
					tree_path.append(tread_point(lower,i,1.0-side))
				tree_path.append(lab.point(lower.rows[0]))
			for i in range(1,9):
				tree_path.append(tread_point(by_id[key],i,side))
			for direction in 2:
				turns += 1
				if not walk_path(tree_path):
					fails += 1
					print("N171 BLOCK ",key," ",side," ",direction)
				tree_path.reverse()
	# Follow the sloping N243 landing across the drain, then turn
	# onto both shoulders. The center lies between two different grades.
	for key in ["R38","R39:screen"]:
		for side in [.18,.82]:
			var foot_flight: Dictionary = by_id["LN136"]
			var branch: Dictionary = by_id[key]
			var way := PackedVector3Array()
			for i in range(foot_flight.rows.size()-17,foot_flight.rows.size()-1):
				way.append(tread_point(foot_flight,i,side))
			way.append(lab.point(foot_flight.rows[-1]))
			for i in range(1,8):
				way.append(across(branch.rows[i if key=="R38" else -1-i],side))
			for direction in 2:
				turns += 1
				if not walk_path(way):
					fails += 1
					print("N243 BLOCK ",key," ",side," ",direction)
				way.reverse()
	# Trace the two shoulders from the door past the red corner, down
	# to the repair and into the uphill branch at the pole.
	for side in [.24,.76]:
		for arm in ["road42","road45:0"]:
			var approach := PackedVector3Array()
			var pieces := ["bath-lower","bath-exit","R44out",arm]
			if arm == "road45:0":
				pieces.append("road45:1")
			for key in pieces:
				var piece: Dictionary = by_id[key]
				var until: int = piece.rows.size()-int(piece.get("shared_end",false))
				if key in ["road42","road45:1"]:
					until = mini(10,until)
				for index in range(int(piece.get("shared_start",false)),until):
					approach.append(tread_point(piece,index,side))
			for direction in 2:
				turns += 1
				if not walk_path(approach):
					fails += 1
					print("BATH FORK BLOCK ",arm," ",side," ",direction)
				approach.reverse()
	# The two mapped stone stair flights face each other across a long landing.
	for pair in [["osm_123167321.0:0","osm_234829112.0:0"],
			["osm_123167254.0:7","osm_123167254.0:8"]]:
		for side in [.15,.85]:
			var ridge := PackedVector3Array()
			for i in 2:
				var arm: Dictionary = by_id[pair[i]]
				var points := PackedVector3Array()
				for j in range(1,arm.rows.size()-i):
					points.append(tread_point(arm,j,side if i==0 else 1.0-side))
				if i==1:
					points.reverse()
				ridge.append_array(points)
			for direction in 2:
				turns += 1
				if not walk_path(ridge):
					fails += 1
					print("SADDLE BLOCK ",pair," ",side," ",direction)
				ridge.reverse()
	# N149: cross the sloping fork from each lip, including the north survey cut.
	for pair in [["R40","R41"],["R40","R41fork"],["R41fork","R41"]]:
		for side in [.2,.8]:
			var turn := PackedVector3Array()
			for i in 2:
				var arm: Array = by_id[pair[i]].rows.duplicate()
				if pair[i]=="R40":
					arm.reverse()
					arm.append_array(by_id["road40:0"].rows.slice(1,7))
				var points := PackedVector3Array()
				var end := arm.size() if pair[i]=="R40" else mini(arm.size()-1,7)
				for j in range(1,end):
					# N150: sample inside each tread or the adjoining slope,
					# not the two possible heights at the vertical face.
					if pair[i]=="R41":
						points.append(tread_point(by_id["R41"],j,side))
					else:
						points.append(across(arm[j],side if pair[i]=="R40" or i==1 else 1.0-side))
				if i==0:
					points.reverse()
				else:
					turn.append(lab.point(by_id["R40"].paving_center))
				turn.append_array(points)
			for direction in 2:
				turns += 1
				if not walk_path(turn):
					fails += 1
					print("N149 BLOCK ",pair," ",side," ",direction)
				turn.reverse()
	# Step off the street onto the school apron, return from both posts.
	var gate: Dictionary = by_id["R41"]
	for post in [6,7]:
		var gate_path := PackedVector3Array()
		gate_path.append(across(gate.rows[8 if post==6 else 6],.5))
		gate_path.append(lab.point(gate.paving_center))
		gate_path.append(lab.point(gate.paving_center).lerp(lab.point(gate.paving[post]),.92))
		for direction in 2:
			turns += 1
			if not walk_path(gate_path):
				fails += 1
				print("N150 GATE BLOCK ",post," ",direction)
			gate_path.reverse()
	# Blue sheet: both approaches to each flight and the turn between them.
	for pair in [["R41fork","R41a"],["R41fork","R41b"],["R41a","R41b"]]:
		for side in [.2,.8]:
			var turn := PackedVector3Array()
			for i in 2:
				var edge: Dictionary = by_id[pair[i]]
				var points := PackedVector3Array()
				if pair[i]=="R41fork":
					for j in range(edge.rows.size()-2,0,-1):
						points.append(across(edge.rows[j],side))
				else:
					for j in range(1,9):
						points.append(tread_point(edge,j,side if i==1 else 1.0-side))
				if i==0:
					points.reverse()
				else:
					turn.append(lab.point(by_id["R41fork"].paving_center))
				turn.append_array(points)
			for direction in 2:
				turns += 1
				if not walk_path(turn):
					fails += 1
					print("N148 BLOCK ",pair," ",side," ",direction)
				turn.reverse()
	# Downhill past N145, including the survey cut at x=200.
	for side in [.18,.82]:
		var slope := PackedVector3Array()
		for key in ["R41","R41out","road41"]:
			var downhill_rows: Array = by_id[key].rows.duplicate()
			if key == "road41":
				downhill_rows.reverse()
			for j in downhill_rows.size():
				var row: Array = downhill_rows[j]
				if (key=="R41" and j==0) or row[0]>208 or row[0]==191.83:
					continue
				var pos := across(row,1.0-side if key=="road41" else side)
				if key=="R41":
					pos = tread_point(by_id[key],j,side)
				if slope.is_empty() or slope[-1].distance_to(pos) > .01:
					slope.append(pos)
		for direction in 2:
			turns += 1
			if not walk_path(slope):
				fails += 1
				print("N145 BLOCK ",side," ",direction)
			slope.reverse()
	# F062 west: the side flight is a dead end. Walk to its doorstep.
	for side in [.2,.8]:
		var stair: Dictionary = by_id["LN107:1"]
		var path := PackedVector3Array()
		for i in range(1,stair.rows.size()):
			path.append(tread_point(stair,i,side))
		for direction in 2:
			turns += 1
			if not walk_path(path):
				fails += 1
				print("SPUR BLOCK ",side," ",direction)
			path.reverse()
	# F039 via F062 to F084. Traverse both edges, then turn into the west lane.
	for side in [.15,.85]:
		var path := PackedVector3Array()
		for key in ["osm_599997426.0","LN109:0","LN109:1","osm_599997426.1:1","osm_599997426.1:2"]:
			var edge: Dictionary = by_id[key]
			var limit: int = edge.rows.size()-1
			for i in range(1 if edge.get("shared_start",false) else 0,limit):
				path.append(tread_point(edge,i,side))
		var west: Array = by_id["osm_683812578.0"].rows
		var arm := PackedVector3Array()
		for i in range(west.size()-1):
			arm.append(across(west[i],side))
		arm.append(across(by_id["osm_599997426.1:1"].rows[-2],side))
		for trace: PackedVector3Array in [path,arm]:
			for direction in 2:
				turns += 1
				if not walk_path(trace):
					fails += 1
					print("WOOD BLOCK ",side," ",direction)
				trace.reverse()
	# N179. Enter the flaring lower stair from the locked tile and
	# walk across the measured bends on both sides and in the middle.
	for side in [.18,.5,.82]:
		var stair: Dictionary = by_id["LN039"]
		var path := PackedVector3Array([across(by_id["tile-s"].rows[0],.4)])
		for i in range(21):
			path.append(tread_point(stair,i,side))
		for direction in 2:
			turns += 1
			if not walk_path(path):
				fails += 1
				print("GROVE ENTRY BLOCK ",side," ",direction)
			path.reverse()
	# Both shoulders of the approach across the GSI landing to LN039.
	for side in [.15,.85]:
		var path := PackedVector3Array()
		for row in by_id["w1463673886-0"].rows:
			path.append(across(row,side))
		var upper: Array = by_id["LN039"].rows
		for i in range(upper.size()-1,upper.size()-6,-1):
			path.append(tread_point(by_id["LN039"],i,1.0-side))
		for direction in 2:
			turns += 1
			if not walk_path(path):
				fails += 1
				print("GROVE LANDING BLOCK ",side," ",direction)
			path.reverse()
	# Walk through the station forecourt and turn along the former pinch.
	for side in [.15,.85]:
		var path := PackedVector3Array()
		for key in ["LN010:0","LN142","station-fork"]:
			var rows: Array = by_id[key].rows.duplicate()
			if key == "LN010:0":
				rows.reverse()
			for row in rows:
				var p := across(row,1.0-side if key == "LN010:0" else side)
				if path.is_empty() or path[-1].distance_to(p) > .001:
					path.append(p)
		for direction in 2:
			turns += 1
			if not walk_path(path):
				fails += 1
				print("STATION FRONT BLOCK ",side," ",direction)
			path.reverse()
	# Keep to each outer walkway from the apron onto the floating stage.
	for key in ["w887936476-0","w887936475-0","w887936477-0"]:
		var deck: Array = by_id[key].rows
		for side in [.1,.9]:
			var a := across(deck[0],side)
			var b := across(deck[1],side)
			var along := (b-a).normalized()
			along.y = 0
			var path := PackedVector3Array([a-along*1.4,a,a.lerp(b,.5),b,b+along*6.9])
			for direction in 2:
				turns += 1
				if not walk_path(path):
					fails += 1
					print("FERRY BLOCK ",key," ",side," ",direction)
				path.reverse()
	# Both surveys now end at one cross section on the x=380 boundary.
	for side in [.2,.8]:
		var path := PackedVector3Array()
		for row in by_id["LN089"].rows.slice(-12):
			path.append(across(row,side))
		for k in range(-2,-30,-1):
			path.append(across(by_id["osm_307858878.0:0"].rows[k],1.0-side))
		for direction in 2:
			turns += 1
			if not walk_path(path):
				fails += 1
				print("N092 BLOCK ",side," ",direction)
			path.reverse()
	# N223: enter across the gutter, cross the open bays and exit
	# through the return beside the footbridge. No step at either seam.
	var yard223 := PackedVector3Array([lab.point(by_id["road48"].rows[62]),
			Vector3(231.507,8.064,-104.646),Vector3(234.497,8.534,-109.04),
			lab.point(by_id["road48"].paving_center),Vector3(241.219,9.174,-111.695),
			Vector3(243.5,9.394,-111.85),lab.point(by_id["road68"].paving_center)])
	for direction in 2:
		turns += 1
		if not walk_path(yard223):
			fails += 1
			print("N223 PARKING BLOCK ",direction)
		yard223.reverse()
	# Enter the mapped recess near the hillside turn from the lane.
	var recess542 := PackedVector3Array([Vector3(543.22,44.48,-419.36),
			Vector3(542.34,44.48,-419.56),Vector3(541.89,44.55,-419.78)])
	for direction in 2:
		turns += 1
		if not walk_path(recess542):
			fails += 1
			print("HILL 542 RECESS BLOCK ",direction)
		recess542.reverse()
	# F125 to F108: test the sloping strip and the outer side of the
	# stone steps through the forecourt, including both approaches.
	var ridge: Dictionary = by_id["stone-ridge"]
	# Follow the narrow channel side across the short F118 stone as well.
	var lip_path := PackedVector3Array()
	for i in range(16,36):
		lip_path.append(tread_point(ridge,i,.97))
	for direction in 2:
		turns += 1
		if not walk_path(lip_path):
			fails += 1
			print("F118 CHANNEL BLOCK ",direction)
		lip_path.reverse()
	var drive: Array = by_id["road14:hotel"].rows
	var approach_road: Array = by_id["road14"].rows
	for side in [.1,.9]:
		var path := PackedVector3Array()
		for i in ridge.rows.size():
			path.append(tread_point(ridge,i,side))
		for k in range(drive.size()-2,0,-1):
			path.append(tread_point(by_id["road14:hotel"],k,1.0-side))
		path.append(lab.point(drive[0]))
		for k in range(-2,-14,-1):
			path.append(across(approach_road[k],1.0-side))
		for direction in 2:
			turns += 1
			if not walk_path(path):
				fails += 1
				print("F118 BLOCK ",side," ",direction)
			path.reverse()
	# F108: walk across the inside corner to the parking terrace as well.
	var parking: Dictionary = by_id["F110:parking"]
	var diagonal := PackedVector3Array([lab.point(drive[-1]),tread_point(by_id["road14:hotel"],drive.size()-4,.99),
			lab.point(parking.paving_center),lab.point(parking.rows[3])])
	for direction in 2:
		turns += 1
		if not walk_path(diagonal):
			fails += 1
			print("F108 BLOCK ",direction)
		diagonal.reverse()
	# F094 / F104. Cross the white stripe under the open carport,
	# then descend the outer parking edge into the shared forecourt.
	var carport_path := PackedVector3Array([lab.point(approach_road[56]),Vector3(69,104.332,-278.765),
			Vector3(67.5,103.94,-274.44),Vector3(68,103.71,-270.778),
			Vector3(69,103.366,-266.13),Vector3(71.8,103.20,-264.95),lab.point(drive[0])])
	for direction in 2:
		turns += 1
		if not walk_path(carport_path):
			fails += 1
			print("F104 BLOCK ",direction)
		carport_path.reverse()
	# At N008 both arcs end at the drain. Change sides when leaving
	# the fan-shaped stair landing in the reverse direction of LN128.
	for side in [.2,.8]:
		var approach_rows: Array = by_id["LN117"].rows
		var lane_rows: Array = by_id["LN128"].rows
		var path := PackedVector3Array([across(approach_rows[-2],side),
			across(approach_rows[-1],side),across(lane_rows[-2],1.0-side),
			across(lane_rows[-3],1.0-side)])
		for direction in 2:
			turns += 1
			if not walk_path(path):
				fails += 1
				print("N008 BLOCK ",side," ",direction)
			path.reverse()
	# N002: the apron steps and the narrow grade start at different
	# mouths on the same landing. Enter both from the grating, both ways.
	for key in ["LN128:rise","LN128:court"]:
		var arm: Dictionary = by_id[key]
		var lower_rows: Array = by_id["LN128:upper"].rows
		for side in [.2,.8]:
			var path := PackedVector3Array([across(lower_rows[-3],side),
				across(lower_rows[-2],side),lab.point(lower_rows[-1])])
			for j in range(1,arm.rows.size()):
				path.append(tread_point(arm,j,side))
			if key=="LN128:rise":
				for row in by_id["join27"].rows.slice(1):
					path.append(across(row,side))
			for direction in 2:
				turns += 1
				if not walk_path(path):
					fails += 1
					print("N002 BLOCK ",key," ",side," ",direction)
				path.reverse()
	# Follow the N096 alley through to the low side of the gate steps.
	for side in [.2,.8]:
		var alley := PackedVector3Array()
		for row in by_id["front"].rows.slice(1):
			alley.append(across(row,side))
		var west: Array = by_id["LN062:west"].rows
		for i in range(west.size()-2,0,-1):
			alley.append(across(west[i],1.0-side))
		for row in by_id["LN062"].rows.slice(1,9):
			alley.append(across(row,side))
		for direction in 2:
			turns += 1
			if not walk_path(alley):
				fails += 1
				print("N091 BYPASS BLOCK ",side," ",direction)
			alley.reverse()
	# Follow both sides of the entire bike-compound turn and the avenue
	# between adjacent junctions, where the two arms finish back to back.
	for side in [.2,.8]:
		var bend := PackedVector3Array()
		for row in by_id["LN010:1"].rows.slice(1):
			bend.append(across(row,side))
		var avenue := PackedVector3Array()
		for row in by_id["road35:0"].rows.slice(1):
			avenue.append(across(row,side))
		var other: Array = by_id["road35:park"].rows
		for i in range(other.size()-2,0,-1):
			avenue.append(across(other[i],1.0-side))
		for path: PackedVector3Array in [bend,avenue]:
			for direction in 2:
				turns += 1
				if not walk_path(path):
					fails += 1
					print("PARK BLOCK ",path[0]," ",side," ",direction)
				path.reverse()
	# Follow both OSM sidewalk traces on the shared paving.
	for avenue in ["road63:quay","osm_1033108545.0:11"]:
		var sidewalk := PackedVector3Array()
		for row in by_id[avenue].footway:
			sidewalk.append(lab.point(row))
		for direction in 2:
			turns += 1
			if not walk_path(sidewalk):
				fails += 1
				print("SIDEWALK BLOCK ",avenue," ",direction," ",lab.foot)
			sidewalk.reverse()
	for pair in [["osm_425895873.0","bank:lane"],["osm_403816087.0:1","bank:foot"],["bank:pair","osm_308680084.0"],
			["osm_308680085.0","bank:south"],["osm_403816087.0:0","bank:west"],
			["osm_307662542.0","deck:court"],["osm_307662536.0", "deck:ramp"], ["osm_307662531.0", "deck:turn"], ["osm_680062757.0", "osm_307662527.0"], ["rail:alley", "osm_307858878.0:2"],
			["osm_1033108545.0:10", "rail:deck"], ["osm_1463673880.0:2", "osm_1463673880.0:3"], ["osm_680062762.0", "osm_123166858.0:1"], ["osm_307662540.0", "osm_307662547.0"],
			["rail:carriageway","rail:cross"],["road73:parking", "road73:rail"], ["road88", "road88:east"], ["road89:2", "road89:0"], ["road91:1", "road91:2"], ["road90", "osm_1033108545.0:11"], ["rail:front", "rail:approach"],
			["road80","road80:west"],["road80:front","road80:gate"],
			["road92","osm_465916998.0"],["road77:screen","road77"],["road81:coast","road81"],
			["road76:market","road76:2"],["road79:alley","road79"],["road85:entry","road85:0"],["road85:mid","road85:1"],["road82","road82:bend"],["road86","road86:east"],
			["LN020","LN020:pier"],["LN093","LN093:pier"],
			["road84","road84:plaza"],["road63:quay","road63:1"],
			["w680493170-0:1","paving-sign"],["paving-cross","paving-cross-back"],
			["paving-link","paving-west"],["paving-soil","paving-flower"],["paving-east","paving-return"],
			["LN053-outer","join18"],["LN114","LN114-lower"],["road40:0","road40:1"],
			["paving-turn","paving-offset"],["w683812577-0","join13"],["R47","road47"],["LN139","LN139:toe"],["LN065:west","LN065:1"],["LN106","LN106:rise"],["LN028","LN126"],["road56","road49:0"],["railpass:west","railpass:apron"],["LN017:0","LN017:1"],["railpass:under","railpass:s"]]:
		for side in [.2,.8]:
			var route := PackedVector3Array()
			var first_rows: Array = by_id[pair[0]].rows
			for j in range(1,first_rows.size()):
				route.append(tread_point(by_id[pair[0]],j,side))
			var next: Array = by_id[pair[1]].rows
			for i in range(next.size()-2,0,-1):
				route.append(tread_point(by_id[pair[1]],i,1.0-side))
			for direction in 2:
				turns += 1
				if not walk_path(route):
					fails += 1
					print("LINK BLOCK ",pair," ",direction," ",side)
				route.reverse()
	for key in ["LN114","LN114-lower"]:
		var a: Dictionary = by_id[key]
		var path := PackedVector3Array()
		for i in range(a.rows.size()-4,a.rows.size()):
			path.append(tread_point(a,i,.5))
		for i in [1,2]:
			path.append(across(by_id["LN042"].rows[i],.5))
		for direction in 2:
			turns += 1
			if not walk_path(path):
				fails += 1
				print("SIDE DOOR BLOCK ",key," ",direction)
			path.reverse()
	for branch in [["LN011:0","LN011:1","side11"],["LN073:0","LN073:1","side27"],["LN073:1","LN073:2","upper-lane"]]:
		for key in [branch[0],branch[1]]:
			for side in [.2,.8]:
				var trace := PackedVector3Array()
				var edge: Dictionary = by_id[key]
				for i in [4,3,2,1]:
					var index: int = edge.rows.size()-i if key==branch[0] else i
					trace.append(tread_point(edge,index,side))
				trace.append(lab.point(by_id[branch[2]].rows[0]))
				for i in range(1,by_id[branch[2]].rows.size()):
					trace.append(tread_point(by_id[branch[2]],i,side))
				for direction in 2:
					turns += 1
					if not walk_path(trace):
						fails += 1
						print("LANDING BLOCK ",key," ",side," ",direction)
					trace.reverse()
	# CheckRoute.check_shrine_corner. These approach diagonally and can
	# leave the inside of the stair even when the centreline passes.
	for way in [[Vector2(303.55,241),Vector2(303.7,243.4),Vector2(304.3,245.2),
			Vector2(306,246.5),Vector2(309.6,247.4),Vector2(313.6,248.5),
			Vector2(317,249.7),Vector2(320.6,250.8),Vector2(323.4,251.6)],
			[Vector2(303.7,243.4),Vector2(303.95,245.9),Vector2(303.4,247.7),
			Vector2(302.5,249.6),Vector2(302.3,250.2)]]:
		for shift in [-.15,0.,.15]:
			var trace := PackedVector3Array()
			for loc in way:
				var probe := Vector3(loc.x+.6*shift,0,-loc.y+.6*shift)
				var hit: Dictionary = lab.ray(probe+Vector3.UP*27,probe+Vector3.UP*22,1)
				if hit.is_empty():
					break
				trace.append(hit.position)
			for direction in 2:
				turns += 1
				if trace.size()!=way.size() or not walk_path(trace):
					fails += 1
					print("SHRINE CORNER BLOCK ",way.size()," ",shift," ",direction)
				trace.reverse()
	# CheckRoute.check_upper_lane: cross the apartment yard, both flights
	# and the corridor along the three original lines, in both directions.
	var along := Vector2(5.9,12.2).normalized()
	var outside := Vector2(-along.y,along.x)
	for offset in [-.2,0.,.2]:
		var trail := PackedVector3Array()
		for q in [Vector3(12.1,8.72,8.4),Vector3(12.3,8.70,3.0),Vector3(13.8,8.70,2.2),
				Vector3(13.85,8.70,.66+offset),Vector3(9.4,11.87,.66+offset),
				Vector3(4.4,11.87,.66+offset),Vector3(.6,14.35,.66+offset),
				Vector3(-.6,14.35,.66+offset),Vector3(-1.5,14.35,.66+offset),Vector3(-1.55,14.35,2.6)]:
			var xy: Vector2 = Vector2(314.3,-161.6)+along*q.x+outside*q.z
			trail.append(Vector3(xy.x,q.y,xy.y))
		for direction in 2:
			turns += 1
			if not walk_path(trail):
				fails += 1
				print("TERRACE BLOCK ",offset," ",direction)
			trail.reverse()
	# Follow each panel of the school fan, including the narrow inside
	# triangle. Probe the tread interiors, away from vertical faces.
	var trunk: Dictionary = by_id["north-steps"]
	var wing: Dictionary = by_id["north-right"]
	var upper: Dictionary = by_id["north-left"]
	# The two ends formerly belonged to the same connected component
	# only via a detour. Cross the apron itself on both sides.
	var school: Dictionary = by_id["school-pass"]
	var apron: Dictionary = by_id["pass-apron"]
	for side in [.2,.5,.8]:
		var crossing := PackedVector3Array()
		for i in range(school.rows.size()-5,school.rows.size()):
			crossing.append(across(school.rows[i],side))
		crossing.append(crossing[-1].lerp(across(apron.rows[1],side),.5))
		crossing.append(across(trunk.rows[0],side))
		for i in range(1,6):
			crossing.append(tread_point(trunk,i,side))
		for direction in 2:
			turns += 1
			if not walk_path(crossing):
				fails += 1
				print("SCHOOL APRON BLOCK ",side," ",direction)
			crossing.reverse()
	for side in [.2,.8]:
		for panel in 3:
			var trail := PackedVector3Array()
			for j in range(1,17):
				trail.append(tread_point(trunk,j,side))
			trail.append(tread_point(upper,0,side).lerp(across(upper.rows[1],side),.4))
			trail[-1].y = trunk.rows[-1][2]
			if panel == 0:
				for j in range(1,upper.rows.size()):
					trail.append(tread_point(upper,j,side))
			else:
				for j in range(1,6):
					trail.append(fan_point(wing,j,panel,side))
				# N102 h045: the marker plinth occupies the inside corner.
				# Round the elbow along the 22nd tread before the ramp.
				if panel == 1:
					trail.append(fan_point(wing,5,1,.99))
					trail.append(fan_point(wing,5,2,.12))
				trail.append(across(by_id["north-ramp"].rows[1],side))
			for direction in 2:
				turns += 1
				if not walk_path(trail):
					fails += 1
					print("FAN BLOCK ",panel," ",side," ",direction)
				trail.reverse()
	for j in range(1,5):
		var cross_fan := PackedVector3Array([tread_point(upper,j,.25),tread_point(upper,j,.95),
			fan_point(wing,j,1,.1),fan_point(wing,j,1,.9),fan_point(wing,j,2,.1),fan_point(wing,j,2,.85)])
		for direction in 2:
			turns += 1
			if not walk_path(cross_fan):
				fails += 1
				print("FAN SIDE BLOCK ",j," ",direction)
			cross_fan.reverse()
	# Walk the two northern forks and both drains of the shaded spur,
	# including the skew foot of the N276 stairs.
	for pair in [["R44w","BathLane","R44e","N202-door"],["-R44e","chimney-in","chimney-stop"],
		["-chimney-stop","-chimney-in","-BathLane","N216-apron","N216-west"],["-BathLane","N216-apron","N216-east"],
		["-N216-east","N216-west"],["R38","R44w"],["R38","-LN119"],["LN119","R44w"],
		["-LN011:ridge","LN013","LN047"],["-LN011:ridge","LN012"],["-LN012","LN013","-LN092-outer"],
		["LN013","LN047"],["LN092-outer","LN047"],["LN013","-LN092-outer"],
		["LN047","LN087:0","LN087:lamp"],["LN047","LN138"],["-LN138","LN087:0"],
		["LN033","-LN054"],["LN054","LN118"],["LN033","LN118"],
			["-LN004","N022:return","LN028"],["-LN106:rise","N022:return","LN016"],
			["-LN004","LN106:rise"],["-LN028","LN016"],
			["LN055:0","LN055:1","-LN004"],["LN004","shrine-elbow","-tile31:walk","-LN025"],
			["LN055:0","LN055:1","shrine-elbow","-tile31:walk","-LN025"],
			["upper-lane","upper-east","LN112","LN050","LN033"],
			["LN048","LN112","-LN062"],["LN062","LN050","-LN078"],
			["LN078","LN033"],["upper-lane","upper-east","-LN048"],["side27","-terrace-steps","upper-east","LN112"],
			["upper-lane","terrace-steps","-side27"],
			["w958107797-1","-bay-back","-LN000","LN081","-R33e"],
			["-w958107797-west","-bay-back","-LN000","LN046"],
			["w958107797-1","w958107797-west"],["-LN046","LN081","R39","R39:screen"],
			["R39","N255:door"],["-R39:screen","N255:door"],
			["LN011:ridge","ridge-link","LN127","R33e","R39","R39:screen"],
			["north-ramp","gym","gym-steps","-court"],
			["R33w","R33e","N271:side"],["-N271:side","-LN081"],["-N271:side","R39","R39:screen"],
			["LN081","-R33e","-R33w"],["R33w","-LN127","-ridge-link","LN011:0"],
			["LN141","LN075","-LN082"],["LN140","LN075","LN105"],["LN140","-LN141"],
			["LN121","LN141"],["LN135","LN141"],["LN121","-LN135"],
			["LN036","LN023","LN114"],["LN120","LN023","-LN074-outer"],
			["road14","F110:parking"],["-road14:hotel","F110:parking"],["road14","road14:hotel"],
			["F061:yard","-F060:toe","-F066:entry","F066:east","-F066:east-end","F066:view"],
			["F061:yard","-F060:toe","-F066:entry","F066:west","-F066:west-end","F066:view"],
			["F066:east","-F066:east-end","F066:west-end","-F066:west"],
			["F061:yard","-F060:toe","-F066:entry","F066:stair","F066:deck"],
			["-F066:view","F066:west-end","-F066:west","F066:stair","F066:deck"],
			["gate","-w680493171-0"],
			["-school-stair","LN051","LN051:lower","LN059"],
			["LN051","N110:door"],["-LN051:lower","N110:door"],
			["osm_679824251.0","osm_679824250.0","osm_307662526.0"],
			["-F047:limit","-F060:drive","F060:rock"],
			["-road14:north","-F060:drive","-F060:rise","-F066:entry"],
			["F061:yard","-F060:toe","F060:rise","F060:rock"],
			["-F060:rock","-F060:rise","-F066:entry","F066:stair","F066:deck"],
			["-F047:limit","road14:north","F061:yard"],["road14:north","F061:yard"],["-road14","F061:yard"],["road14:north","road14"],
			["-LN119","LN143"],["-LN119","bank171:steps","LN134"],
			["LN036","-LN120"],["LN143","LN074","LN074-outer","LN114"],["LN143","N142","LN053"],
			["LN043","N072-bend","LN089"],["LN090-high","LN090","N072-bend","N085-turn"],
			["LN043","-LN090","-LN090-high"],["-LN078","needle","LN090"],["-LN078","needle","-LN090-high"],["-LN089","N085-turn"],
			["LN146:1","LN111","LN064"],["-LN124","LN111","-LN012"],
			["LN146:1","LN124"],["LN012","LN064"],
			["bath_path","bath_steps","R44out","road45:0"],
			["R44e","bath-lower","bath-exit","R44out","road42"],
			["-N202-door","bath-lower","bath-exit","R44out","road45:0","road45:1"],["-road42","road45:0","road45:1"],
			["tile31:east","tile31:door"],["tile31:east","tile31:end"],
			["-tile31:west","tile31:east"],["LN025","tile31:walk"],
			["-LN025","LN057"],["-LN083","LN057"],
			["-park:gate","LN133","LN029"],["-LN139","-park:west","LN133","LN098"],
			["park:west","park:stone"],["-LN139","park:stone"],
			["-LN029","-park:rise","park:walk","park:lawn","park:clearing","park:exit-east"],
			["park:walk","park:rail","park:shore","park:lower","park:exit-east"],
			["park:rail","park:gap","park:lamp","park:lower"],["-park:clearing","park:head","park:lamp","-park:shore"],
			["-park:lawn","park:rail","park:gap","-park:head","park:clearing"],["LN057","park:rise","LN098"],
			["osm_389515938.0:0","osm_389515938.0:1","osm_887936494.0","osm_887936498.0:0","osm_887936498.0:1"],
			["-osm_465895939.0:3","-osm_887936501.0","osm_887936496.0","osm_887936500.0:0","osm_887936500.0:1"],
			["osm_389515938.0:1","ferry:shore","osm_887936495.0","osm_887936499.0"],
			["-osm_887936496.0","-join85","ferry:shore","osm_887936495.0"],
			["-osm_887936499.0","join89","-osm_887936498.0:0","join88","-osm_887936500.0:0","join90"],
			["osm_62102346.0:5","-osm_62102346.0:6"],["osm_465895939.0:0","osm_465895939.0:1","osm_465895939.0:2","osm_465895939.0:3"],
			["osm_890077583.0:1","osm_890077583.0:2","osm_890077582.0:3","osm_890077595.0","osm_890077587.0:6","osm_890077596.0:1"],
			["osm_890077582.0:2","osm_890077582.0:3","osm_890077582.0:4","osm_890077582.0:5","osm_890077584.0","osm_890077583.0:2"],
			["-osm_890077587.0:0","-osm_890077587.0:1","-osm_890077587.0:2","-osm_890077587.0:3",
				"osm_890077587.0:4","osm_890077587.0:5","osm_890077587.0:6","osm_890077596.0:1"],
			["osm_890077587.0:5","osm_890077587.0:6","-osm_890077596.0:0","-osm_890077582.0:4"],
			["-osm_890077611.0","osm_890077613.0:0","osm_890077596.0:2","osm_890077596.0:3","osm_890077615.0","osm_890077616.0"],
			["-osm_890077613.0:1","-osm_890077596.0:1","-osm_890077596.0:0"],
			["osm_123166385.0","osm_465927337.0:3","-osm_1463673881.0"],
			["osm_308674457.0:1","osm_480657394.0:0","osm_480657394.0:1","osm_480657394.0:2"],
			["osm_123167321.0:1","osm_123167321.0:2"],
			["-osm_307858878.0:1","osm_680062782.0"],["-osm_307858878.0:0","osm_680062782.0"],
			["osm_599997426.1:2","osm_403822728.0:1"],
			["osm_599997424.0","-osm_123167321.0:1"],
			["osm_599997424.0","osm_123167321.0:2"],
			["hill626:hollow","hill626:shoulder","osm_665815456.0:1","osm_665815456.0:2","hill626:tail"],
			["osm_973877530.0","hill626:shoulder","-ridge:north"],
			["ridge:north","osm_665815456.0:1","osm_683812575.0"],
			["osm_599997417.0:2","hill626:climb","osm_599997417.0:3"],
			["osm_665815456.0:2","hill626:tail","-hill626:climb","hill626:porch"],
			["-hill626:path","hill626:tail","osm_599997417.0:3"],
			["osm_665815456.0:2","hill626:path"],
			["osm_425895874.0","cross502:lane","cross502:track","cross502:exit","osm_123166858.0:0"],
			["-cross502:gate","cross502:lane","-gsi_rdcl_79.0:3"],
			["-cross502:yard","cross502:track","osm_679798395.0","-osm_307662549.0"],
			["-osm_679798395.0","osm_680062761.0:0"],
			["gsi_rdcl_79.0:3","cross502:track","cross502:exit","osm_123166858.0:1"],
			["osm_403822728.0:0","osm_403822728.0:1","osm_403822728.0:2"],
			["osm_599997426.1:2","osm_403822728.0:1","LN066"],
			["-lane413:upper","LN066"],
			["osm_403822728.0:1","lane413:upper"],
			["osm_123167254.0:3","osm_123167254.0:4","osm_123167254.0:5"],
			["osm_403817510.0:1","osm_680068777.0","osm_123167254.0:4","osm_680068776.0"],
			["osm_403817510.0:1","osm_680068777.0","-osm_123167254.0:3"],
			["-osm_123167254.0:5","osm_680068776.0"],
			["osm_680068777.0","osm_123167254.0:4","osm_123167254.0:5"],
			["osm_123167254.0:3","osm_123167254.0:4","osm_680068776.0"],
			["osm_123167254.0:6","-osm_123167254.0:5"],
			["osm_123167254.0:5","osm_683812576.0"],
			["osm_123167254.0:6","osm_683812576.0"],
			["osm_679798406.0:0","osm_679798406.0:1","osm_679798404.0"],
			["-osm_680495524.0","osm_679798406.0:1","osm_679798406.0:2"],
			["-osm_679798404.0","osm_679798406.0:2"],
			["osm_123166752.0:0","osm_123166752.0:1"],
			["gsi_rdcl_211.0:1","join106","osm_123166752.0:1"],
			["gsi_rdcl_211.0:1","join106","-osm_123166752.0:0"],
			["osm_123167464.0:1","-osm_123167464.0:2","-osm_123167464.0:3"],
			["osm_403816087.0:2","-osm_123167464.0:2","-osm_307663053.0:1"],
			["-F058:yard","-osm_307662546.0","-osm_123167464.0:2","-osm_123167464.0:3"],
			["osm_123167464.0:1","-osm_403816087.0:2"],
			["osm_307663053.0:1","-osm_123167464.0:3"],
			["osm_307663053.0:0","house461:east","osm_307663053.0:fork","osm_307663053.0:1"],
			["-hill503:blind","osm_307663053.0:fork","osm_403817510.0:0","osm_403817510.0:1"],
			["-osm_307663053.0:1","osm_403817510.0:0","-osm_683812576.0:lower","-osm_683812576.0"],
			["osm_307663053.0:0","house461:east","hill503:blind"],
			["osm_683812576.0","osm_683812576.0:lower","osm_403817510.0:1"],
			["osm_683812576.0","ridge530:spur"],
			["-osm_683812576.0:lower","ridge530:spur"],
			["osm_403817511.0:2","osm_403817511.0:3","osm_403817511.0:4","osm_403817511.0:5","osm_403817511.0:6"],
			["osm_307858878.0:1","rail:stone","rail:yard"],
			["-rail:alley","rail:stone","rail:yard"],
			["osm_307858878.0:1","rail:alley","-osm_307858878.0:2"],
			["-bank:lane","bank:lower"],
			["-osm_123167464.0:3","bank:lower"],
			["-osm_403817512.0","bank:lower"],
			["osm_403817512.0","osm_403817511.0:5","osm_683812140.0:0"],
			["-court568:blind","osm_403817511.0:3","osm_403822730.0"],
			["osm_403817512.0","-osm_403817511.0:4","osm_403822730.0"],
			["-gsi_rdcl_79.0:3","court568:blind"],
			["osm_123166823.0:0","osm_123166823.0:1"],
			["osm_123166823.0:0","osm_1151227577.0:0","osm_1151227577.0:1"],
			["-osm_123166823.0:1","osm_1151227577.0:0","osm_1151227576.0:0"],
			["osm_683812140.0:3","osm_683812140.0:4","osm_123167254.0:3"],
			["osm_683812142.0","osm_683812140.0:4","-osm_123167254.0:2b","gate593:east"],
			["osm_123167254.0:2","osm_123167254.0:2b","osm_123167254.0:3"],
			["osm_123167254.0:2","gate593:east"],["osm_683812142.0","-osm_683812140.0:3"],
			["osm_683812140.0:1","island542:west","island542:north","osm_683812140.0:2","osm_683812140.0:3"],
			["osm_683812140.0:1","island542:inner","island542:north","osm_683812144.0","osm_683812144.0:north","osm_683812140.0:3"],
			["osm_683812144.0","hill572:west"],["-osm_683812144.0:north","hill572:west"],
			["osm_123167195.0:0","osm_123167195.0:1","osm_308674453.0","return:289","-gsi_rdcl_289.0"],
			["gsi_rdcl_289.0","gsi_rdcl_289.0:east"],
			["osm_308674460.0:2","osm_308674460.0:3","osm_480657394.0:1","-osm_308674472.0"],
			["osm_123167195.0:1","osm_123167195.0:2"],
			["osm_465927337.0:2","osm_465927337.0:3","osm_465927337.0:4","osm_465927337.0:5","-osm_465927337.0:6","-osm_123167195.0:4"],
			["osm_465927338.0:0","osm_465927337.0:6","osm_663081894.0:0","osm_663081894.0:1"],
			["osm_465927337.0:5","osm_663081894.0:0","osm_664567546.0"],
			["osm_683812137.0","osm_123167464.0:0","osm_123167464.0:0b","osm_123167464.0:1"],
			["osm_403822728.0:2","osm_307662554.0","osm_307662550.0"],
			["osm_307662546.0","F058:steps"],
			["-F058:steps","F058:yard"],
			["osm_307662546.0","F058:yard","osm_307662554.0","osm_307662550.0"],
			["-osm_307662550.0","-osm_307662554.0","F072:hall"],
			["osm_403822728.0:2","F072:hall"],
			["osm_683812137.0","ridge427:north","osm_307663053.0:0"],
			["-osm_123167464.0:0","ridge427:west","ridge427:end"],
			["-ridge427:slot","-ridge427:west","ridge427:north","-bend444:out","-grove418:east","-osm_307858897.0","-F012:link","-F012:approach","-F012:slope"],
			["-F012:gate","F012:approach","F012:link"],
			["F012:slope","F012:gate"],
			["-F012:garden","F012:link","F012:grove"],
			["F012:approach","F012:garden"],
			["-osm_307858897.0","F012:grove"],
			["grove418:east","bend444:cap"],
			["-bend444:out","bend444:cap"],
			["osm_123167178.0:5","slot796:cap"],
			["-slot796:out","slot796:cap"],
			["osm_307858897.0","grove418:cap"],
			["-bend444:out","-grove418:east","grove418:cap"],
			["osm_307663053.0:0","house461:cap"],
			["-house461:east","house461:cap"],
			["gsi_rdcl_156.0","steps633:yard"],
			["join107","gsi_rdcl_227.0"],
			["-gsi_rdcl_73.0","steps633:yard"],
			["-ridge427:end","ridge427:slot"],
			["osm_123167464.0:0","F032:entry"],
			["-F032:entry","osm_123167464.0:0b","-osm_683812138.0"],
			["osm_683812138.0","osm_123167464.0:1"],
			["gsi_rdcl_80.0","join96","osm_683812140.0:1","island542:west","island542:north"],
			["gsi_rdcl_80.0","join96","-osm_683812140.0:0"],
			["osm_683812140.0:0","osm_683812140.0:1","island542:west","island542:north"],
			["osm_679798425.0","osm_123167254.0:0","osm_123167254.0:1","osm_123167254.0:2"],
			["osm_123167254.0:0","-join95","-gsi_rdcl_73.0"],
			["gsi_rdcl_73.0","join95","osm_123167254.0:1","-osm_403822730.0"],
			["osm_403822730.0","osm_123167254.0:2"],
			["osm_403817511.0:6","osm_403817511.0:7"],
			["osm_403817511.0:6","osm_683812142.0"],
			["-osm_403817511.0:7","osm_683812142.0"],
			["osm_890077586.0:1","osm_890077586.0:2"],
			["osm_890077581.0:0","osm_890077586.0:2"],
			["osm_890077581.0:0","-osm_890077586.0:1","-osm_890077586.0:0"],
			["osm_890077586.0:0","osm_890077586.0:1"],
			["gsi_rdcl_48.0:0","gsi_rdcl_48.0:1","-osm_1463673888.0:0"],
			["osm_1463673888.0:2","osm_1463673888.0:shelf","osm_1463673888.0:3"],
			["osm_1463673888.0:2","osm_1463673888.0:shelf","osm_234829113.0:0"],
			["-osm_1463673888.0:3","osm_234829113.0:0"],
			["osm_1463673888.0:shelf","ridge390:spur"],
			["-ridge390:spur","osm_234829113.0:0"],
			["osm_234829113.0:0","ridge390:lower"],
			["osm_234829113.0:0","ridge390:upper"],
			["osm_234829113.0:0","ridge390:east","osm_234829113.0:1"],
			["-ridge390:upper","ridge390:lower"],
			["-ridge390:upper","ridge390:east"],
			["-ridge390:lower","ridge390:east"],
			["-osm_1463673888.0:2","gsi_rdcl_48.0:1","gsi_rdcl_48.0:2"],
			["osm_160609401.0:0","osm_160609401.0:west","osm_160609401.0:bay","osm_160609401.0:1","osm_160609401.0:2","-osm_454313735.0:west","-osm_454313735.0"],
			["-ridge29:west","osm_160609401.0:west","ridge29:upper"],
			["-ridge29:upper","osm_160609401.0:bay","-join93","gsi_rdcl_29.0:0","gsi_rdcl_29.0:1","gsi_rdcl_38.0","gsi_rdcl_115.0"],
			["osm_234829112.0:1","-osm_234829112.0:2","osm_234829114.0","-ridge29:cross","osm_454313735.0:west"],
			["osm_454313735.0","ridge29:cross","osm_234829114.0:west"],
			["gsi_rdcl_92.0:0","join97","-gsi_rdcl_29.0:1","osm_160609401.0:2","-osm_234829114.0:west","-osm_234829114.0"],
			["osm_485587686.0:0","osm_485587686.0:1","osm_485587686.0:2","osm_485587686.0:3"],
			["gsi_rdcl_241.0:0","gsi_rdcl_241.0:1","gsi_rdcl_141.0","join104"],
			["-gsi_rdcl_241.0:1","osm_485587686.0:1","osm_485587686.0:2","-join108","gsi_rdcl_228.0"],
			["-gsi_rdcl_228.0","join108","osm_485587686.0:3"],
			["osm_123166874.0","osm_123166675.0:0"],
			["osm_123167178.0:4","osm_123167178.0:5","slot796:out","osm_123167178.0:6"],
			["osm_123166815.0","osm_123166543.0","osm_123166752.0:0"],
			["osm_123166691.0","osm_123166543.0","-slot796:out","-osm_123167178.0:5","-osm_123166874.0"],
			["-osm_123166675.0:0","osm_123167178.0:5","slot796:out","-osm_123166543.0","-osm_123166815.0"],
			["osm_62102346.0:8","osm_62102346.0:9","osm_62102346.0:10"],
			["osm_62102346.0:10","osm_62102346.0:11","osm_62102346.0:12","osm_62102346.0:13","osm_62102346.0:14","osm_62102346.0:15","osm_62102346.0:16"],
			["osm_890077579.0:2","market:kerb","osm_890077579.0:3","osm_890077579.0:4","osm_890077579.0:5","osm_890077579.0:6"],
			["osm_890077582.0:5","osm_890077582.0:6","osm_890077582.0:7","-osm_62102346.0:13","osm_123167058.0","osm_485587686.0:0"],
			["osm_308674483.0:2","osm_62102346.0:11","-join101","gsi_rdcl_131.0","osm_123166874.0"],
			["gsi_rdcl_141.0","join104","osm_62102346.0:15","-osm_706001188.0:1","-osm_706001188.0:0"],
			["osm_890077596.0:4","-osm_890077579.0:4","osm_890077598.0"],
			["-osm_890077584.0","osm_890077582.0:6","-market:kerb"],
			["osm_62102346.0:0","osm_62102346.0:1","osm_62102346.0:2","harbour555:shore","osm_62102346.0:3","osm_62102346.0:4"],
			["osm_308674460.0:0","harbour555:row"],
			["gsi_rdcl_282.0:1","harbour555:shops"],
			["osm_308674460.0:0","harbour555:north","harbour555:south","harbour555:shore"],
			["-harbour555:row","harbour555:north","-gsi_rdcl_282.0:1"],
			["-harbour555:shops","harbour555:south","-osm_62102346.0:2"],
			["osm_123166858.0:0","osm_123166595.0:0","osm_123166595.0:1","osm_123166595.0:2","osm_123166595.0:3","osm_62102346.0:2"],
			["osm_123167195.0:2","osm_123167195.0:3","osm_123167195.0:4"],
			["osm_465895939.0:4"],["gsi_rdcl_283.0","join112","osm_62102346.0:3"],
			["road33","garden:lane","R33w"],["road33","garden:hill"],["road33","garden:door"],
			["-garden:door","garden:hill"],["-garden:hill","garden:lane","R33w"],["-garden:door","garden:lane","R33w"],
			["LN026","LN091"],["LN026","-LN045"],["LN045","LN091"],
			["-LN117","LN021","LN044"],["-LN026","LN021","-LN105"],
			["-LN117","LN026"],["LN105","LN044"],
			["-road31","-road32:1","-join12","-LN011:1"],
			["road29:0","-road32:1","-road32:0","road33"],
			["LN011:1","join12","-road32:0","road33"]]:
		for side in [.2,.8]:
			var trace := PackedVector3Array()
			for name in pair:
				var rev: bool = name.begins_with("-")
				var part: Dictionary = by_id[name.trim_prefix("-")]
				for i in range(part.rows.size()):
					var idx: int = part.rows.size()-1-i if rev else i
					var pos := tread_point(part,idx,1.0-side if rev else side)
					if trace.is_empty() or trace[-1].distance_to(pos)>.001:
						trace.append(pos)
			for direction in 2:
				turns += 1
				if not walk_path(trace):
					fails += 1
					print("STAIR ROUTE BLOCK ",pair," ",side," ",direction)
				trace.reverse()
	# Follow the house-side frontage through the two quay junctions,
	# half a metre inside the mapped limit, away from the node guides.
	var quay_edge := PackedVector3Array()
	for suffix in [8,9,10]:
		var avenue: Array = by_id["osm_62102346.0:"+str(suffix)].rows
		for i in range(1,avenue.size()-1):
			var kerb_point := across(avenue[i],0.)
			quay_edge.append(kerb_point.move_toward(across(avenue[i],1.),.5))
	for direction in 2:
		turns += 1
		if not walk_path(quay_edge):
			fails += 1
			print("QUAY FRONTAGE BLOCK ",direction)
		quay_edge.reverse()
	# Include the newly restored seaward edge at the two ends of EPB_1040.
	var shore_edge := PackedVector3Array()
	for cut in by_id["osm_465895939.0:4"].rows:
		shore_edge.append(across(cut,0.).move_toward(across(cut,1.),.25))
	for direction in 2:
		turns += 1
		if not walk_path(shore_edge):
			fails += 1
			print("HARBOUR EDGE BLOCK ",direction)
		shore_edge.reverse()
	# The centre route misses the slip corner and the inset on the quay.
	var waterline := PackedVector3Array([
		Vector3(725.9,2.20,-206.44),Vector3(727.9,2.25,-205.65),
		Vector3(729.5,2.34,-202.45),Vector3(746.9,2.42,-211.50),
		Vector3(758.2,2.43,-217.55),Vector3(777.8,2.45,-228.08),
		Vector3(789.32,2.45,-234.23),Vector3(788.68,2.45,-235.76),
		Vector3(794.43,2.45,-238.93),Vector3(795.54,2.45,-237.27),
		Vector3(804.7,2.44,-242.14),Vector3(821.5,2.46,-251.04),
		Vector3(839.7,2.45,-260.70),Vector3(846.65,2.43,-264.53)])
	for direction in 2:
		turns += 1
		if not walk_path(waterline):
			fails += 1
			print("WATERLINE BLOCK ",direction)
		waterline.reverse()
	# N288 porch: turn right to approach the recessed door.
	var red_approach := PackedVector3Array()
	var red_steps: Dictionary = by_id["garden:door"]
	for i in range(1,red_steps.rows.size()-1):
		red_approach.append(tread_point(red_steps,i,.5))
	red_approach.append(Vector3(94.77,30.96,-75.57))
	for direction in 2:
		turns += 1
		if not walk_path(red_approach):
			fails += 1
			print("N288 DOOR BLOCK ",direction)
		red_approach.reverse()
	# Cross both halves of the square, including the former roof site.
	var arcade: Dictionary = by_id["osm_465927337.0:5"]
	var square: Dictionary = by_id["osm_663081894.0:0"]
	var rear: Dictionary = by_id["osm_664567546.0"]
	for branch in [[arcade,2,4],[square,4,2]]:
		var plaza_route := PackedVector3Array([lab.point(arcade.rows[branch[1]]),
				lab.point(branch[0].paving_center),lab.point(rear.rows[branch[2]])])
		for direction in 2:
			turns += 1
			if not walk_path(plaza_route):
				fails += 1
				print("SQUARE BLOCK ",branch[1]," ",direction)
			plaza_route.reverse()
	# Leave the south doors, cross the plaza off the guide and walk
	# both towards the bus bay and along the outer edge of the forecourt.
	var hill_park: Dictionary = by_id["F060:drive"]
	for index in [8,10,12]:
		var hill_path := PackedVector3Array([lab.point(hill_park.rows[index]),
				lab.point(hill_park.paving_center),Vector3(101,112.45,-325.5),
				lab.point(hill_park.rows[7])])
		for direction in 2:
			turns += 1
			if not walk_path(hill_path):
				fails += 1
				print("F047 PARKING BLOCK ",index," ",direction)
			hill_path.reverse()
	# F079 shows the ground pocket from above. Approach it from both
	# the tower and the uphill lane, crossing each shared seam.
	var turnout := PackedVector3Array([lab.point(by_id["F066:entry"].rows[2]),
			Vector3(89.0,109.18,-298.0),Vector3(92.14,109.22,-299.21),
			Vector3(94.0,109.254,-297.0),Vector3(96.2,109.312,-300.35),
			Vector3(97.5,109.342,-301.95),Vector3(92.7,109.404,-302.4),
			Vector3(91.56,109.671,-305.3),lab.point(by_id["F060:rise"].rows[3])])
	for direction in 2:
		turns += 1
		if not walk_path(turnout):
			fails += 1
			print("F079 TURNOUT BLOCK ",direction)
		turnout.reverse()
	# F059/F060. Follow the turn behind the parked car and cross the
	# widened gravel at both camera positions, away from the guide.
	for rock_path in [
			PackedVector3Array([lab.point(hill_park.rows[0]),Vector3(98.55,111.72,-316.9),
				Vector3(97.94,111.735,-315.92)]),
			PackedVector3Array([Vector3(94.85,113.16,-309.60),Vector3(97.10,113.16,-309.32),
				Vector3(97.31,113.16,-308.96),Vector3(98.91,113.13,-310.30),
				Vector3(97.75,113.02,-313.06)])]:
		for direction in 2:
			turns += 1
			if not walk_path(rock_path):
				fails += 1
				print("F059 ROCK BLOCK ",direction)
			rock_path.reverse()
	var parking_path := PackedVector3Array([Vector3(215,2.319,55.75),
			Vector3(222.7,2.308,51.6),Vector3(227.3,2.274,43.9),Vector3(232,2.24,36.1)])
	for direction in 2:
		turns += 1
		if not walk_path(parking_path):
			fails += 1
			print("PARKING KERB BLOCK ",direction)
		parking_path.reverse()
	var forecourt: Dictionary = by_id["station:plaza"]
	# N459 shows two levels along the chain. Approach both ends from
	# the upper entrance and walk the lower sidewalk independently.
	var bus_return: Dictionary = by_id["park:exit"]
	var upper_start: int = forecourt.paving.size()-bus_return.rows.size()-3
	var upper_edge := PackedVector3Array()
	for i in bus_return.rows.size():
		var bays_upper := lab.point(forecourt.paving[upper_start+i])
		var bays_lower := across(bus_return.rows[i],1.0)
		var bays_toward_road := (lab.point(bus_return.rows[i])-bays_lower).normalized()
		var bays_high_hit := lab.ray(bays_upper-bays_toward_road*.1+Vector3.UP,bays_upper-bays_toward_road*.1-Vector3.UP,1)
		var bays_low_hit := lab.ray(bays_lower+bays_toward_road*.1+Vector3.UP,bays_lower+bays_toward_road*.1-Vector3.UP,1)
		if bays_high_hit.is_empty() or bays_low_hit.is_empty() or absf(bays_high_hit.position.y-bays_upper.y)>.02 or absf(bays_low_hit.position.y-bays_lower.y)>.02:
			fails += 1
			print("STATION LEVELS ",i)
		upper_edge.append(bays_upper.move_toward(lab.point(forecourt.paving_center),.85))
	for target in [upper_edge[0],upper_edge[-1]]:
		var south_path := PackedVector3Array([lab.point(by_id["station-s"].rows[-4]),
				lab.point(forecourt.rows[0]),lab.point(forecourt.rows[3]),
				lab.point(forecourt.paving_center),target])
		for direction in 2:
			turns += 1
			if not walk_path(south_path):
				fails += 1
				print("STATION SOUTH BLOCK ",direction)
			south_path.reverse()
	for direction in 2:
		turns += 1
		if not walk_path(upper_edge):
			fails += 1
			print("STATION UPPER BLOCK ",direction)
		upper_edge.reverse()
	var south_exit: Dictionary = by_id["osm_663081894.0:1"]
	var through_square := PackedVector3Array([lab.point(arcade.rows[2]),lab.point(arcade.paving_center),
			lab.point(rear.rows[4]),lab.point(rear.paving_center),lab.point(south_exit.rows[10])])
	for direction in 2:
		turns += 1
		if not walk_path(through_square):
			fails += 1
			print("SQUARE SOUTH BLOCK ",direction)
		through_square.reverse()
	var across_square := PackedVector3Array([lab.point(rear.rows[7]),
			lab.point(arcade.paving_center),lab.point(square.paving_center),lab.point(square.rows[3])])
	for direction in 2:
		turns += 1
		if not walk_path(across_square):
			fails += 1
			print("SQUARE CROSS BLOCK ",direction)
		across_square.reverse()
	# Cross the LN121/LN135 seam on each L-shaped tread without
	# descending to the lower landing, including the upper approach.
	for level in [[-.18,37.095],[.16,36.905],[.48,36.715],[.73,36.53]]:
		var dd: float = level[0]
		var ss := dd-.96
		var cross_path := PackedVector3Array()
		for uv in [Vector2(dd,1.1),Vector2(dd,ss),Vector2(1.3,ss)]:
			var p: Vector2 = Vector2(192.62,244.15)+uv.x*Vector2(.8,.6)+uv.y*Vector2(.6,-.8)
			cross_path.append(Vector3(p.x,level[1],-p.y))
		for direction in 2:
			turns += 1
			if not walk_path(cross_path):
				fails += 1
				print("SCHOOL ROOF TURN BLOCK ",level," ",direction)
			cross_path.reverse()
	# N131: walk both sides from the upper-lane landing onto the ramp
	# and turn into each exit. Include the school-to-alley turn too.
	for pair in [["LN073:2","LN051:lower"],["LN073:2","LN059"],["LN051:lower","LN059"]]:
		for side in [.2,.8]:
			var trace := PackedVector3Array()
			var approach: Dictionary = by_id[pair[0]]
			var exit_arm: Dictionary = by_id[pair[1]]
			for i in range(1,approach.rows.size()-1):
				trace.append(tread_point(approach,i,side))
			trace.append(lab.point(approach.rows[-1]))
			for i in range(1,exit_arm.rows.size()-1):
				var outward: bool = pair[1]=="LN059"
				var idx: int = i if outward else exit_arm.rows.size()-1-i
				trace.append(tread_point(exit_arm,idx,side if outward else 1.0-side))
			for direction in 2:
				turns += 1
				if not walk_path(trace):
					fails += 1
					print("SHRINE TOP BLOCK ",pair," ",side," ",direction)
				trace.reverse()
	# Both sides of the upper fork, including the former 16 cm overlap.
	for key in ["LN036","LN087:1"]:
		var flight: Dictionary = by_id[key]
		var climb: Dictionary = by_id["LN134-outer"]
		for side in [.2,.8]:
			var path := PackedVector3Array()
			for i in range(climb.rows.size()-8,climb.rows.size()-1):
				path.append(tread_point(climb,i,side))
			path.append(lab.point(climb.rows[-1]))
			for j in range(1,8):
				var index: int = j if key=="LN036" else flight.rows.size()-1-j
				path.append(tread_point(flight,index,side if key=="LN036" else 1.0-side))
			for direction in 2:
				turns += 1
				if not walk_path(path):
					fails += 1
					print("HILL FORK BLOCK ",key," ",side," ",direction)
				path.reverse()
	# Cross the arcade below the bridge to the narrow south lane.
	for side in [.2,.8]:
		var path := PackedVector3Array()
		var south: Dictionary = by_id["road83"]
		for i in range(south.rows.size()-16,south.rows.size()):
			path.append(across(south.rows[i],side))
		path.append(across(by_id["arcade-bridge"].rows[-1],1.0-side))
		path.append(across(by_id["bridge-s"].rows[-1],1.0-side))
		for direction in 2:
			turns += 1
			if not walk_path(path):
				fails += 1
				print("ARCADE CROSSING BLOCK ",side," ",direction)
			path.reverse()
	# N112. Enter the porch both from the upper stairs and downhill.
	for key in ["LN087:0","LN087:lamp"]:
		var edge: Dictionary = by_id[key]
		var porch: Dictionary = by_id["side0"]
		for side in [.2,.8]:
			var trace := PackedVector3Array()
			for i in [5,4,3,2,1]:
				var station: int = edge.rows.size()-i if key=="LN087:0" else i
				trace.append(tread_point(edge,station,side))
			trace.append(lab.point(porch.rows[0]))
			for i in range(1,porch.rows.size()):
				trace.append(tread_point(porch,i,side))
			for direction in 2:
				turns += 1
				if not walk_path(trace):
					fails += 1
					print("N112 BLOCK ",key," ",side," ",direction)
				trace.reverse()
	# N009. Reach each doorstep from both directions on the row lane.
	for pair in [["LN065:west","LN065:front"],["LN065:1","LN065:front"],["LN065:0","side5"],["LN065:1","side5"]]:
		var lane: Dictionary = by_id[pair[0]]
		var branch: Dictionary = by_id[pair[1]]
		for side in [.2,.8]:
			var trace := PackedVector3Array()
			for i in [3,2,1]:
				var station: int = lane.rows.size()-i if lane.nodes[1]==branch.nodes[0] else i
				trace.append(tread_point(lane,station,side))
			trace.append(lab.point(branch.rows[0]))
			for i in range(1,branch.rows.size()):
				trace.append(tread_point(branch,i,side))
			for direction in 2:
				turns += 1
				if not walk_path(trace):
					fails += 1
					print("N009 BLOCK ",pair," ",side," ",direction)
				trace.reverse()
	# B2098: leave the centreline on the last landing to face the door.
	var approach_door := PackedVector3Array()
	var side_stair: Dictionary = by_id["side5"]
	for i in range(side_stair.rows.size()-11,side_stair.rows.size()):
		approach_door.append(tread_point(side_stair,i,.5))
	approach_door.append(Vector3(319.754,26.65,-278.581))
	for direction in 2:
		turns += 1
		if not walk_path(approach_door):
			fails += 1
			print("N009 DOOR BLOCK ",direction)
		approach_door.reverse()
	# Follow the narrow mapped return to the closed end west of F037.
	var return_lane: Dictionary = by_id["osm_683812138.0"]
	for side in [.2,.8]:
		var trace := PackedVector3Array()
		for i in range(return_lane.rows.size()-1):
			trace.append(tread_point(return_lane,i,side))
		for direction in 2:
			turns += 1
			if not walk_path(trace):
				fails += 1
				print("WEST RETURN BLOCK ",side," ",direction)
			trace.reverse()
	# Enter the lane between EPB_0269 and EPB_0270 from either flight.
	for key in ["osm_403822729.0:0","osm_403822729.0:bank"]:
		var approach_edge: Dictionary = by_id[key]
		var lane729: Dictionary = by_id["stone:yard"]
		for side in [.2,.8]:
			var trace := PackedVector3Array()
			for j in range(7,0,-1):
				var k: int = approach_edge.rows.size()-1-j if key.ends_with(":0") else j
				trace.append(tread_point(approach_edge,k,side))
			trace.append(across(lane729.rows[0],.5))
			for i in range(1,lane729.rows.size()):
				trace.append(tread_point(lane729,i,side))
			for direction in 2:
				turns += 1
				if not walk_path(trace):
					fails += 1
					print("STONE YARD BLOCK ",key," ",side," ",direction)
				trace.reverse()
	# N012: follow the narrow steps onto the upper tread from both lanes.
	for key in ["LN028","LN126"]:
		for side in [.2,.8]:
			var trace := PackedVector3Array()
			var lane: Dictionary = by_id[key]
			var first12: int = 2 if key == "LN028" else lane.rows.size()-5
			for i in range(first12,lane.rows.size()):
				trace.append(tread_point(lane,i,side))
			var spur: Dictionary = by_id["LN041"]
			for i in range(spur.rows.size()-2,spur.rows.size()-8,-1):
				trace.append(tread_point(spur,i,side))
			for direction in 2:
				turns += 1
				if not walk_path(trace):
					fails += 1
					print("N012 BLOCK ",key," ",side," ",direction)
				trace.reverse()
	# N010 and N012 show direct side access to the last two worn steps.
	var apron12: Dictionary = by_id["LN126"]
	var upper12: Dictionary = by_id["LN041"]
	for offset in [2,3]:
		var k12: int = apron12.rows.size()-offset
		var route12 := PackedVector3Array([
			tread_point(apron12,k12,.42).lerp(tread_point(apron12,k12+1,.42),.5),
			tread_point(upper12,upper12.rows.size()-offset-1,.55)])
		for direction in 2:
			turns += 1
			if not walk_path(route12):
				fails += 1
				print("N012 SIDE BLOCK ",offset," ",direction)
			route12.reverse()
	# Inspect the actual inclined treads at F098 and F125.
	for edge in lab.edges:
		if not edge.has("riser_m"):
			continue
		for side in [.2,.8]:
			var route := PackedVector3Array()
			for i in range(1,edge.rows.size()):
				route.append(tread_point(edge,i,side))
			for direction in 2:
				turns += 1
				if not walk_path(route):
					fails += 1
					print("TREAD BLOCK ",edge.id," ",direction," ",side)
				route.reverse()
	# Stay on each margin across the survey boundary without steering to
	# graph nodes. Consecutive arms meet on the same reversed section.
	for corridor in [
			["road80:west","road80:front","road80:gate","road92","osm_465916998.0","osm_465927337.0:2"],
			["road73:rail","road88","road88:east","road90","osm_1033108545.0:11","rail:front",
			 "rail:approach","rail:carriageway","rail:cross","osm_1033108545.0:10"]]:
		for side in [.10,.5,.90]:
			var straight := PackedVector3Array()
			for index in corridor.size():
				var rows: Array = by_id[corridor[index]].rows
				if index % 2 == 0:
					for j in range(rows.size()-1,0,-1):
						if j == rows.size()-1 and not straight.is_empty():
							continue
						straight.append(tread_point(by_id[corridor[index]],j,1.0-side))
				else:
					for j in range(1,rows.size()):
						straight.append(tread_point(by_id[corridor[index]],j,side))
			for direction in 2:
				turns += 1
				if not walk_path(straight):
					fails += 1
					print("EDGE BLOCK ",corridor[0]," ",side," ",direction)
				straight.reverse()
	# N009. From the front walk around both margins of the drain
	# junction and take each arm before turning back.
	for side009 in [.19,.48,.81]:
		for leg009 in ["LN106","LN139:toe"]:
			var path009 := PackedVector3Array()
			var walk009: Dictionary = by_id["LN065:west"]
			var fork009: Dictionary = by_id[leg009]
			for j009 in range(walk009.rows.size()-2,0,-1):
				path009.append(tread_point(walk009,j009,side009))
			path009.append(lab.point(fork009.rows[0]))
			for j009 in range(1,fork009.rows.size()-1):
				path009.append(tread_point(fork009,j009,side009))
			for dir009 in 2:
				turns += 1
				if not walk_path(path009):
					fails += 1
					print("ROW 009 BLOCK ",leg009," ",side009," ",dir009)
				path009.reverse()
	# N022. Cross the red cover from either side of the two short
	# lips. Include the drain-side curve in both walking directions.
	for edge022 in ["LN106:rise","N022:return"]:
		var spur022: Dictionary = by_id[edge022]
		for side022 in [.22,.50,.80]:
			var route022 := PackedVector3Array()
			for j022 in range(14,0,-1):
				route022.append(tread_point(by_id["LN004"],j022,side022))
			route022.append(Vector3(297.64,28.49,-260.9))
			for j022 in range(1,spur022.rows.size()-2):
				route022.append(tread_point(spur022,j022,side022))
			for dir022 in 2:
				turns += 1
				if not walk_path(route022):
					fails += 1
					print("TURN 022 BLOCK ",edge022," ",side022," ",dir022)
				route022.reverse()
	# N012/N010. Walk the outer parts of the patched six stones, then
	# turn from the foot to either the wall path or the railing descent.
	var high012: Dictionary = by_id["LN041"]
	var rail012: Dictionary = by_id["LN028"]
	var bypass012: Dictionary = by_id["LN126"]
	for side012 in [.11,.41,.73,.91]:
		var stone012 := PackedVector3Array()
		for j012 in range(46,65):
			stone012.append(tread_point(high012,j012,side012))
		var entry012 := stone012.duplicate()
		entry012.append(Vector3(284.02,36.39,-268.46))
		entry012.append(Vector3(283.8,36.39,-267.86))
		var path012 := entry012.duplicate()
		for j012 in range(bypass012.rows.size()-2,47,-1):
			path012.append(tread_point(bypass012,j012,.46))
		for j012 in range(33,18,-1):
			entry012.append(tread_point(rail012,j012,.55))
		for route012 in [path012,entry012]:
			for direction in 2:
				turns += 1
				if not walk_path(route012):
					fails += 1
					print("RIDGE 012 BLOCK ",side012," ",direction)
				route012.reverse()
	# East end of the coast street. Cross both thresholds and the
	# three setbacks. The upper private flight is outside the walk.
	var block316: Dictionary = by_id["road93"]
	var door316: Dictionary = block316.first_bank.stairs.lobby
	var tests316 := []
	for t316 in [.09,.51,.91]:
		var lower316: Vector3 = lab.point(door316.fronts[0][0]).lerp(lab.point(door316.fronts[0][1]),t316)
		var higher316: Vector3 = lab.point(door316.fronts[1][0]).lerp(lab.point(door316.fronts[1][1]),t316)
		var end316: Vector3 = lab.point(door316.fronts[2][0]).lerp(lab.point(door316.fronts[2][1]),t316)
		var step316 := lower316.lerp(higher316,.48)
		step316.y = lower316.y
		var start316 := lower316+(lower316-end316).normalized()*.77
		start316.y = door316.grade-.032
		tests316.append(PackedVector3Array([start316,step316,higher316.lerp(end316,.62)]))
	for j316 in [16,21,24,29,35,39,47,51]:
		tests316.append(PackedVector3Array([tread_point(block316,j316,.21),tread_point(block316,j316,.98)]))
	for j316 in [17,26,46,49,52]:
		tests316.append(PackedVector3Array([tread_point(block316,j316,.79),tread_point(block316,j316,.018)]))
	for path316 in tests316:
		for direction in 2:
			turns += 1
			if not walk_path(path316):
				fails += 1
				print("LANDING 316 BLOCK ",path316[0]," ",direction)
			path316.reverse()
	# Coastal court. Walk up the right passage and fan out across the
	# parking surface. The far-left corner stops at the planter.
	var lot330: Dictionary = by_id["road81:coast"]
	var waterfront330: Dictionary = by_id["road93"]
	var tests330 := []
	for f330 in [.05,.46,.925]:
		var path330 := PackedVector3Array()
		var entrance330 := tread_point(lot330,1,f330)
		path330.append(entrance330.lerp(lab.point(lot330.rows[0]),.8))
		for j330 in range(1,39):
			path330.append(tread_point(lot330,j330,f330))
		path330.append(tread_point(lot330,38,.85))
		for j330 in range(39,lot330.rows.size()):
			path330.append(tread_point(lot330,j330,f330))
		tests330.append(path330)
	for j330 in [3,12,27,37]:
		tests330.append(PackedVector3Array([tread_point(lot330,j330,.06),tread_point(lot330,j330,.93)]))
	var door340: Array = waterfront330.door_steps.fronts
	for t340 in [.09,.5,.91]:
		var bottom340: Vector3 = lab.point(door340[0][0]).lerp(lab.point(door340[0][1]),t340*.735)
		var next340: Vector3 = lab.point(door340[1][0]).lerp(lab.point(door340[1][1]),t340)
		var rear340: Vector3 = lab.point(door340[2][0]).lerp(lab.point(door340[2][1]),t340)
		var tread340 := bottom340.lerp(next340,.48)
		tread340.y = bottom340.y
		tests330.append(PackedVector3Array([tread_point(waterfront330,7,.81),tread340,next340.lerp(rear340,.74)]))
		var bay340: Array = waterfront330.apron
		tests330.append(PackedVector3Array([tread_point(waterfront330,4,.85),
				lab.point(bay340[-1]).lerp(lab.point(bay340[11]),t340*.56+.05),
				lab.point(bay340[-2]).lerp(lab.point(bay340[-3]),t340).lerp(lab.point(bay340[-1]),.08)]))
	for path330 in tests330:
		for direction in 2:
			turns += 1
			if not walk_path(path330):
				fails += 1
				print("COAST 330 BLOCK ",path330[0]," ",direction)
			path330.reverse()
	# N242. Approach the mouth from the shop across the street. The lip
	# runs down one edge of the lane only. Check both faces and the top.
	var shop242: Dictionary = by_id["road77:screen"]
	var lane242: Dictionary = by_id["road81"]
	var tests242 := []
	for side in [.08,.5,.92]:
		for key in ["road81","road76:market"]:
			var near242: Dictionary = by_id[key]
			var far242: Dictionary = by_id["road81:coast" if key=="road81" else "road76:2"]
			var route242 := PackedVector3Array()
			var p242 := tread_point(near242,1,side)
			var start242 := p242 - (tread_point(near242,2,side)-p242).normalized()*4.0
			start242.y = p242.y
			route242.append(start242)
			for j in range(1,near242.rows.size()):
				route242.append(tread_point(near242,j,side))
			for j in range(far242.rows.size()-2,0,-1):
				route242.append(tread_point(far242,j,1.0-side))
			tests242.append(route242)
	for j in [2,3]:
		var curb242 := corner166(shop242,5,5-j)
		var floor242 := tread_point(lane242,j,.5)
		var offset242 := Vector3(curb242.x-floor242.x,0,curb242.z-floor242.z).normalized()
		var across242 := PackedVector3Array([floor242,curb242+offset242*.138,
				Vector3(curb242.x,floor242.y,curb242.z)+offset242*.66])
		tests242.append(across242)
	var bike252: Array = by_id["road79:alley"].apron
	for t252 in [.08,.5,.92]:
		var front252: Vector3 = lab.point(bike252[1]).lerp(lab.point(bike252[4]),t252)
		var back252: Vector3 = lab.point(bike252[2]).lerp(lab.point(bike252[3]),t252)
		tests242.append(PackedVector3Array([front252*2.0-back252,front252,front252.lerp(back252,.87)]))
	for route242 in tests242:
		for direction in 2:
			turns += 1
			if not walk_path(route242):
				fails += 1
				print("ALCOVE 242 BLOCK ",route242[0]," ",direction)
			route242.reverse()
	# Stop inside the blind aisle and verify that a further input cannot
	# continue through the back or onto the parallel lane.
	var aisle: Array = by_id["cycle-aisle"].rows
	for side in [.2,.8]:
		var end := across(aisle[-1],side)
		var path := PackedVector3Array([across(aisle[1],side),across(aisle[2],side),
				end.move_toward(across(aisle[2],side),.025)])
		for direction in 2:
			turns += 1
			if not walk_path(path):
				fails += 1
				print("AISLE BLOCK ",side," ",direction)
			if direction == 0:
				lab.face(end)
				Input.action_press("ui_up")
				# The mesh has a 25 mm end cap for shared-edge ray precision.
				# Step to the edge in 1 cm increments and stop on that cap.
				for tick in 10:
					if not lab.walk(.01/1.65):
						break
				if lab.foot.distance_to(end)>.027:
					fails += 1
					print("AISLE OVERRUN ",side," ",lab.foot)
				Input.action_release("ui_up")
			path.reverse()
	# Turn behind each stone pier and reach the outer slab before
	# climbing the inner flight. Keep the opening clear in reverse too.
	for sign63 in [-1.0,1.0]:
		var route63 := PackedVector3Array()
		for mark63 in [[.82,.35,24.525],[.82,1.12,24.728],[.82,1.50,24.54],
				[1.36,1.72,24.54],[2.36,1.80,24.54],[2.36,3.1,24.514],
				[2.36,4.06,24.655],[2.36,5.45,25.37]]:
			var a63: float = sign63*mark63[0]
			var b63: float = mark63[1]
			route63.append(Vector3(274.202+.9375*a63-.3481*b63,mark63[2],-195.8375-.3481*a63-.9375*b63))
		for dir63 in 2:
			turns += 1
			if not walk_path(route63):
				fails += 1
				print("GATE RETURN BLOCK ",sign63," ",dir63)
			route63.reverse()
	# Cross both margins of each stair landing without snapping to a node.
	for pair in [["door-foot","east-door"],["court","gym-steps"],["court-s","school-stair"],["w680493171-0","gate"]]:
		var link: Array = by_id[pair[0]].rows
		var flight: Array = by_id[pair[1]].rows
		for side in [.2,.8]:
			var end := across(link[-1],side)
			var path := PackedVector3Array([across(link[1],side),end,
					end.lerp(across(flight[-2],1.0-side),.7)])
			for direction in 2:
				turns += 1
				if not walk_path(path):
					fails += 1
					print("GATE BLOCK ",pair," ",direction," ",side)
				path.reverse()
	# Walk the new hillside loop without resetting at either staircase.
	var circuit := PackedVector3Array()
	for key in ["back:lower","back:garden","back:top","osm_403817509.0","osm_123167321.0:4","back:drop","back:stone"]:
		var edge: Dictionary = by_id[key]
		var legs := PackedVector3Array([lab.point(edge.rows[0])])
		for i in range(1,edge.rows.size()-1):
			legs.append(tread_point(edge,i,.5))
		legs.append(lab.point(edge.rows[-1]))
		if not circuit.is_empty():
			if legs[0].distance_to(circuit[-1]) > .002:
				legs.reverse()
			if legs[0].distance_to(circuit[-1]) > .002:
				fails += 1
				print("LOOP GAP ",key)
			legs.remove_at(0)
		circuit.append_array(legs)
	for direction in 2:
		turns += 1
		if not walk_path(circuit) or lab.foot.distance_to(circuit[0]) > .06:
			fails += 1
			print("LOOP BLOCK ",direction)
		circuit.reverse()
	for side in [.24,.76]:
		var passage := PackedVector3Array()
		for key in ["osm_1306592139.0:1","osm_1306592138.0","osm_403822731.0:0"]:
			var edge: Dictionary = by_id[key]
			var count: int = edge.rows.size()
			for i in range(count-3 if key.ends_with(":1") else 1,3 if key.ends_with(":0") else count):
				passage.append(tread_point(edge,i,side))
		for direction in 2:
			turns += 1
			if not walk_path(passage):
				fails += 1
				print("PASSAGE BLOCK ",direction," ",side)
			passage.reverse()
	# N058/059 cross the sand on both sides without cutting through the bed.
	# The old end points fell inside the shrubs in N059 315°.
	# Keep the diagonal approach and walk right up to the top landing.
	var hall: Dictionary = by_id["w680493170-0:0"]
	var hall_approach := PackedVector3Array([Vector3(271.2,25.29,-205.2),Vector3(263,25.29,-205.7),
		Vector3(265,25.29,-208.2)])
	for i in range(1,hall.rows.size()):
		hall_approach.append(tread_point(hall,i,.5))
	for yard in [
		hall_approach,
		PackedVector3Array([Vector3(272,25.29,-207),Vector3(275.9,25.29,-207.8),
			Vector3(276.1,25.29,-205.3),Vector3(271.2,25.29,-205.2)])
	]:
		for direction in 2:
			turns += 1
			if not walk_path(yard):
				fails += 1
				print("SHRINE YARD BLOCK ",yard[0])
			yard.reverse()
	# F103 turns from both the temple stairs and the south terrace.
	for from_above in [false,true]:
		var path_edge: Dictionary = by_id["osm_307662550.0" if from_above else "osm_307662526.0"]
		var alley: Dictionary = by_id["osm_403816087.0:0"]
		for side in [.21,.79]:
			var trace := PackedVector3Array()
			for i in range(path_edge.rows.size()-5,path_edge.rows.size()-(0 if from_above else 2)):
				trace.append(tread_point(path_edge,i,.5))
			for i in range(1,10):
				trace.append(tread_point(alley,i,side))
			for direction in 2:
				turns += 1
				if not walk_path(trace):
					fails += 1
					print("F103 BLOCK ",from_above," ",side," ",direction)
				trace.reverse()
	print("CROSSING DIRECTIONS ",turns," TOTAL FAILURES ",fails)
	quit(1 if fails else 0)

func margin_path(edge: Dictionary,side: float,by_id: Dictionary) -> PackedVector3Array:
	var path := PackedVector3Array()
	var rows: Array = edge.rows
	for i in rows.size():
		if edge.has("end_mouth"):
			path.append(tread_point(edge,i,side))
		elif i == 0 and edge.get("shared_start",false):
			# A guide at a shared node has no physical width. Follow the
			# centre of the apron, then the actual edge from its mouth.
			path.append(lab.point(rows[0]))
			if edge.id == "LN020:pier":
				# The pier wraps around a concave notch.
				path.append(lab.point(rows[0]).lerp(lab.point(rows[1]),.67))
		elif (edge.id == "north-steps" and i == rows.size()-1) or (i == 0 and edge.id in ["north-left","north-right"]):
			# The 17th riser is also the split. Cross onto the actual
			# tread, where the two wing panels still share one point.
			var upper: Array = by_id["north-left"].rows
			var t := side if edge.id != "north-right" else .97
			var p := across(upper[0],t).lerp(across(upper[1],t),.4)
			p.y = upper[0][2]
			path.append(p)
		else:
			if i == 2 and edge.has("mouth") and rows[i][7]:
				# Pass the lip before heading to the middle of the tread.
				path.append(approach(edge,side))
			path.append(tread_point(edge,i,side))
	return path

# Intersect the path fraction with the surveyed polyline. A broken
# stone can run behind the end-to-end chord by more than the 2 cm
# clearance at a junction. Keep the same clearance from the real lip.
func contour(edge: Dictionary,index: int,side: float) -> Vector3:
	var row: Array = edge.rows[index]
	var strip: Dictionary = edge.get("paved_strip",{})
	if strip.has("raised_m") and index >= strip.first-1 and index <= strip.last:
		if side <= Lab.strip_fraction(strip,index):
			var pos := across(row,side)
			if index == strip.first-1:
				pos = pos.move_toward(across(edge.rows[index+1],side),.02)
			pos.y += float(strip.raised_m[index-int(strip.first)+1])
			return pos
	var cuts: Array = edge.get("nose_cuts",{}).get(str(index),[])
	if strip.get("continuous_right",false) and strip.nose_cuts.has(str(index)):
		var left_tip := across(row,Lab.strip_fraction(strip,index))
		var right_tip := across(row,1.0).move_toward(left_tip,strip.short_right[str(index)])
		cuts = [[left_tip.x,-left_tip.z]]
		cuts.append_array(strip.nose_cuts[str(index)])
		cuts.append([right_tip.x,-right_tip.z])
	if cuts.is_empty():
		return across(row,side)
	var start := across(row,0.0)
	var axis := across(row,1.0)-start
	var from := start
	var t := 0.0
	for xy in cuts:
		var to := Vector3(xy[0],start.y,-xy[1])
		var u := axis.dot(to-start)/axis.length_squared()
		if side <= u:
			return from.lerp(to,(side-t)/(u-t))
		from = to
		t = u
	return from.lerp(start+axis,(side-t)/(1.0-t))

func lateral_height(edge: Dictionary,index: int,side: float) -> float:
	# At the station elbow the lip doubles back through the row.
	# Compute the design height independently of the physics query.
	if edge.has("first_bank") and index >= edge.first_bank.start and index <= edge.first_bank.end:
		var spot := across(edge.rows[index],side)
		for panel in edge.first_bank.panels:
			var vertices: Array = panel[1]
			for corner in range(1,vertices.size()-1):
				var a := lab.point(vertices[0])
				var b := lab.point(vertices[corner])
				var c := lab.point(vertices[corner+1])
				var u := Vector2(b.x-a.x,b.z-a.z)
				var v := Vector2(c.x-a.x,c.z-a.z)
				var p := Vector2(spot.x-a.x,spot.z-a.z)
				if absf(u.cross(v)) < .0000001:
					continue
				var s := p.cross(v)/u.cross(v)
				var t := u.cross(p)/u.cross(v)
				if s >= 0 and t >= 0 and s+t <= 1:
					return a.y+s*(b.y-a.y)+t*(c.y-a.y)
	# Only the iron plate climbs. Test the flat road beyond its toe at
	# road level, and the threshold at the height of the tile.
	var pair: Array = edge.side_heights[index]
	var x := 0.0
	var z := float(pair[0])
	var j: int = index if index >= 0 else edge.rows.size()+index
	var profile: Array = []
	if edge.has("park_sections") and j >= edge.park_sections.start and j < edge.park_sections.start+edge.park_sections.rows.size():
		profile = edge.park_sections.rows[j-int(edge.park_sections.start)]
	elif edge.has("bank_levels") and edge.bank_levels[index] != null:
		profile = [edge.bank_cuts[index],edge.bank_levels[index]]
	if not profile.is_empty():
		for i in profile[1].size():
			var tip := float(profile[0][i])
			var height := float(profile[1][i])
			if side <= tip:
				return lerpf(z,height,(side-x)/(tip-x))
			x = tip
			z = height
	return lerpf(z,pair[1],(side-x)/(1.0-x))

func tread_point(edge: Dictionary,index: int,side: float) -> Vector3:
	var rows: Array = edge.rows
	var spot := contour(edge,index,side)
	if edge.has("side_heights"):
		spot.y = lateral_height(edge,index,side)
	if not rows[index][7] or index == rows.size()-1:
		return spot
	# The riser has two valid heights. Inspect the middle of the next
	# surface, which can be either a flat tread or the parallel slope.
	var next := contour(edge,index+1,side)
	if edge.has("side_heights"):
		next.y = lateral_height(edge,index+1,side)
	spot = spot.lerp(next,.5)
	# A fixed side sample can cross the narrow ramp as the stair fans
	# out. Interpolate the expected height on its two design triangles
	# independently of the collision query, keeping the same tolerance.
	var strip: Dictionary = edge.get("paved_strip",{})
	var ramps := []
	if strip.get("continuous_right",false) and index >= strip.first and index < strip.last:
		var band := PackedVector3Array()
		for j in [index,index+1]:
			var outer := across(rows[j],1.0)
			var inset := float(strip.short_right.get(str(j),0.0))
			band.append(outer.move_toward(across(rows[j],0.0),inset))
			band.append(outer)
		ramps.append(band)
	for track in edge.get("tracks",[]):
		if index+1 < track[0] or index+1 > track[1]:
			continue
		var corners := PackedVector3Array()
		for j in [index,index+1]:
			var u := Lab.track_position(track,j)
			var half_span := Lab.track_half_width(track,j)
			corners.append(contour(edge,j,u-half_span))
			corners.append(contour(edge,j,u+half_span))
		ramps.append(corners)
	for corners: PackedVector3Array in ramps:
		for tri in [[0,1,3],[0,3,2]]:
			var a := corners[tri[0]]
			var b := corners[tri[1]]
			var c := corners[tri[2]]
			var ab := Vector2(b.x-a.x,b.z-a.z)
			var ac := Vector2(c.x-a.x,c.z-a.z)
			var ap := Vector2(spot.x-a.x,spot.z-a.z)
			var area := ab.cross(ac)
			if absf(area)<.0000001:
				continue
			var v := ap.cross(ac)/area
			var w := ab.cross(ap)/area
			if v>=0 and w>=0 and v+w<=1:
				spot.y = a.y+v*(b.y-a.y)+w*(c.y-a.y)
				return spot
	if not strip.is_empty() and index >= strip.first and index < strip.last:
		var fraction := (Lab.strip_fraction(strip,index)+Lab.strip_fraction(strip,index+1))*.5
		if strip.side != "right" and side < fraction:
			return spot
		if strip.side != "left" and 1.0-side < fraction:
			return spot
	if rows[index+1][7]:
		spot.y = rows[index][2]
		if edge.has("riser_m"):
			var lip := move_toward(float(rows[index+1][2]),spot.y,float(edge.riser_m[index+1]))
			spot.y = (spot.y+lip)*.5
		elif strip.has("riser") and index+1 >= strip.first and index+1 <= strip.last:
			var lip := move_toward(float(rows[index+1][2]),spot.y,float(strip.riser))
			spot.y = (spot.y+lip)*.5
	return spot

func bank_point(arm: Dictionary,index: int,side: float) -> Vector3:
	var p := contour(arm,index,side)
	var edge: Dictionary = arm.get("reverse_link",arm)
	if edge.has("side_heights"):
		var backwards := arm.has("reverse_link")
		p.y = lateral_height(edge,-1-index if backwards else index,1.0-side if backwards else side)
	return p

func approach(arm: Dictionary,side: float) -> Vector3:
	var p := bank_point(arm,2,side)
	if arm.rows[2][7]:
		# Test the top of the step, 2 cm beyond the vertical lip.
		var d := contour(arm,3,side)-p
		d.y = 0
		p += d.normalized()*.02
	return p

func across(row: Array,t: float) -> Vector3:
	return Vector3(row[3],row[2],-row[4]).lerp(Vector3(row[5],row[2],-row[6]),t)

func check_strip(edge: Dictionary,reverse: bool,side: String) -> bool:
	var strip: Dictionary = edge.paved_strip
	var path := PackedVector3Array()
	if edge.id == "school-stair":
		# N103: approach from the school fence, round the post and
		# enter the concrete plane without spawning at its edge.
		path.append(Vector3(279.66,18.85,-179.40))
		path.append(Vector3(278.45,18.85,-180.62))
		path.append(Vector3(277.79,18.85,-180.67))
		path.append(Vector3(277.12,18.85,-180.51))
	for i in range(int(strip.first)-1,int(strip.last)+1):
		var t := Lab.strip_fraction(strip,i)*.5
		if side == "right":
			t = 1.0-t
		var row: Array = edge.rows[i]
		path.append(contour(edge,i,t) if strip.has("raised_m") else across(row,t))
	if reverse:
		path.reverse()
	return walk_path(path)

func corner166(e: Dictionary,i: int,j: int) -> Vector3:
	var xy: Array = e.junction_parts[i][j]
	return Vector3(xy[0],e.rows[0][2]+e.junction_rises[i][j],-xy[1])


func walk_path(path: PackedVector3Array) -> bool:
	lab.foot = path[0]
	Input.action_press("ui_up")
	for i in range(1,path.size()):
		var delta := path[i]-lab.foot
		delta.y = 0
		var count := ceili(delta.length()/.04)
		lab.face(path[i])
		for j in count:
			if not lab.walk(delta.length()/count/1.65):
				print("PATH STOP ",lab.foot," target ",path[i])
				Input.action_release("ui_up")
				return false
		if absf(lab.foot.y-path[i].y)>.06:
			print("PATH HEIGHT ",lab.foot," target ",path[i])
			Input.action_release("ui_up")
			return false
	Input.action_release("ui_up")
	return true

func fan_point(e: Dictionary,j: int,panel: int,t: float) -> Vector3:
	var p := Vector3.ZERO
	for i in [j,j+1]:
		var mid := Vector3(e.elbows[i][0],e.rows[j][2],-e.elbows[i][1])
		var edge := across(e.rows[i],float(panel-1))
		edge.y = mid.y
		p += edge.lerp(mid,t if panel==1 else 1.0-t)*.5
	return p
