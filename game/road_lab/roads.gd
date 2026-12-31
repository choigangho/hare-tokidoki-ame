extends Node3D

# A row records left/right XY in map metres. Riser rows jump AFTER the tread.
var edges: Array
var nodes: Array
var foot: Vector3
var eye := Camera3D.new()
var yaw := 0.0
var pitch := -0.20
var faces := PackedVector3Array()
var shades := PackedColorArray()
var query := PhysicsRayQueryParameters3D.new()
var testing := false
var last_edge := 0

var grid: Dictionary

func ground_point(i: int, j: int) -> Vector3:
	return Vector3(grid.origin[0]+i*grid.spacing,grid.cm[j][i]*.01,-grid.origin[1]-j*grid.spacing)

func make_ground() -> void:
	for j in grid.cm.size()-1:
		for i in grid.cm[j].size()-1:
			var a := ground_point(i,j)
			if (a.x<370 and a.z< -340) or (a.x>=380 and a.z> -100):
				continue
			var b := ground_point(i+1,j)
			var c := ground_point(i+1,j+1)
			var d := ground_point(i,j+1)
			quad(a,b,c,d,clampf(.32+.035*(c.y-a.y),.22,.38))
	flush_mesh(0)

func base(p: Vector3) -> Vector3:
	var i := clampi(floori((p.x-grid.origin[0])/grid.spacing),0,grid.cm[0].size()-2)
	var j := clampi(floori((-p.z-grid.origin[1])/grid.spacing),0,grid.cm.size()-2)
	var low := minf(minf(grid.cm[j][i],grid.cm[j][i+1]),minf(grid.cm[j+1][i],grid.cm[j+1][i+1]))
	return Vector3(p.x,minf(p.y-.24,low*.01-.24),p.z)

func triangle(a: Vector3, b: Vector3, c: Vector3, value: float) -> void:
	if (b-a).cross(c-a).length_squared() < 0.000000001:
		return
	faces.append_array(PackedVector3Array([a,b,c]))
	var shade := Color(value,value,value)
	for n in 3:
		shades.append(shade)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, v: float) -> void:
	triangle(a,b,c,v)
	triangle(a,c,d,v)

func flush_mesh(layer: int) -> void:
	if faces.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = faces
	arrays[Mesh.ARRAY_COLOR] = shades
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var gray := StandardMaterial3D.new()
	gray.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gray.vertex_color_use_as_albedo = true
	gray.cull_mode = BaseMaterial3D.CULL_DISABLED
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = gray
	add_child(visual)
	if layer==0:
		faces = PackedVector3Array()
		shades = PackedColorArray()
		return
	var body := StaticBody3D.new()
	body.collision_layer = layer
	var collision := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	faces = PackedVector3Array()
	shades = PackedColorArray()

func point(row: Array) -> Vector3:
	return Vector3(row[0],row[2],-row[1])

static func strip_fraction(strip: Dictionary, row: int) -> float:
	if strip.has("fractions"):
		return strip.fractions[row-int(strip.first)+1]
	return strip.fraction

# Keep the original diagonal and both collision planes. The paving joint
# stops where the photographic trace ends, independently of the stone tips.
func left_strip(strip: Dictionary, row: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var i: int = row - int(strip.first) + 1
	if strip.has("raised_m"):
		# N318 has a short doorstep that tapers into the lane on one side.
		var near_up := Vector3.UP * float(strip.raised_m[i-1])
		var far_up := Vector3.UP * float(strip.raised_m[i])
		quad(a+near_up,b+near_up,c+far_up,d+far_up,.68)
		quad(b,c,c+far_up,b+near_up,.38)
		quad(a,a+near_up,d+far_up,d,.38)
		if i == 1:
			quad(a,b,b+near_up,a+near_up,.38)
		return
	if not strip.has("seam_m") or i >= strip.seam_m.size():
		quad(a,b,c,d,.58)
		return
	var s := 1.0 - float(strip.seam_m[i-1]) / a.distance_to(b)
	var t := 1.0 - float(strip.seam_m[i]) / d.distance_to(c)
	var near_cut := a.lerp(b,s)
	var far_cut := d.lerp(c,t)
	var cross_cut := a.lerp(c,s/(1.0+s-t))
	triangle(a,near_cut,cross_cut,.58)
	quad(near_cut,b,c,cross_cut,.65)
	quad(a,cross_cut,far_cut,d,.58)
	triangle(cross_cut,c,far_cut,.65)

static func track_position(track: Array, row: int) -> float:
	if track.size()>5:
		return track[5][row-int(track[0])+1][0]
	var t := float(row-int(track[0])+1)/(int(track[1])-int(track[0])+1)
	return lerpf(track[2],track[3],t)

static func track_half_width(track: Array, row: int) -> float:
	if track.size()>5:
		return float(track[5][row-int(track[0])+1][1])*.5
	return float(track[4])*.5

# Each measured lip is shared by the riser and the panels above and
# below it. Triangulate the outline once for both display and collision.
func cut_section(row: Array, cuts: Array, height: float) -> PackedVector3Array:
	var section := PackedVector3Array([Vector3(row[3],height,-row[4])])
	for p in cuts:
		section.append(Vector3(p[0],height,-p[1]))
	section.append(Vector3(row[5],height,-row[6]))
	return section

func cut_base(e: Dictionary, i: int) -> PackedVector3Array:
	var row: Array = e.rows[i]
	var edge := cut_section(row,e.nose_cuts.get(str(i),[]),row[2])
	if e.has("side_heights"):
		# The lower pavement can bury one end of a descending lip.
		var sides: Array = e.side_heights[i]
		var origin := edge[0]
		var span := edge[-1]-origin
		for j in edge.size():
			var ratio := (edge[j]-origin).dot(span)/span.length_squared()
			edge[j].y = lerpf(sides[0],sides[1],ratio)
	return edge

func cut_tread(e: Dictionary, i: int) -> void:
	var a: Array = e.rows[i-1]
	var b: Array = e.rows[i]
	var rim := cut_base(e,i-1)
	var toe := float(a[2] if b[7] else b[2])
	if e.has("riser_m"):
		toe = move_toward(b[2],a[2],e.riser_m[i])
	var lower := cut_base(e,i)
	var front := cut_section(b,e.nose_cuts.get(str(i),[]),toe) if b[7] else lower
	var shade := .64
	# At the rock stair the two stones turn independently on either
	# side of the grooved strip. The middle panel has no riser.
	for track in e.get("tracks",[]):
		if i < track[0] or i > track[1]:
			continue
		if i == track[0]:
			var t := track_position(track,i-1)
			var half_span := track_half_width(track,i-1)
			rim = PackedVector3Array([rim[0],rim[0].lerp(rim[1],t-half_span),
				rim[0].lerp(rim[1],t+half_span),rim[1]])
		assert(front.size()==4 and rim.size()==4)
		for j in [0,2]:
			quad(rim[j],rim[j+1],front[j+1],front[j],.69 if i%2 else .63)
			quad(front[j],front[j+1],lower[j+1],lower[j],.39 if i%2 else .34)
		triangle(rim[1],lower[1],front[1],.39)
		quad(rim[1],rim[2],lower[2],lower[1],.55)
		triangle(rim[2],front[2],lower[2],.39)
		for j in [0,3]:
			quad(rim[j],front[j],base(front[j]),base(rim[j]),.38)
		return
	if b[7]:
		shade = .69 if i%2 else .63
		for j in range(1,front.size()):
			var u := front[j-1]
			var v := front[j]
			quad(u,v,lower[j],lower[j-1],.39 if i%2 else .34)
	for j in [0,-1]:
		quad(rim[j],front[j],base(front[j]),base(rim[j]),.38)
	span_tread(e,i,rim,front,shade)

# On a split flight the image measurements belong only to the stones.
# Leave the neighbouring ramp and the short triangular apron intact.
func split_tread(e: Dictionary, i: int, l: Vector3, r: Vector3, left: Vector3, right: Vector3, toe: float) -> void:
	var strip: Dictionary = e.paved_strip
	var cuts: Dictionary = strip.nose_cuts
	var rim := PackedVector3Array([l])
	for p in cuts.get(str(i-1),[]):
		rim.append(Vector3(p[0],l.y,-p[1]))
	var inset := float(strip.get("short_right",{}).get(str(i-1),0.0))
	if inset > 0 and not strip.get("continuous_right",false):
		rim.append(r.move_toward(l,inset))
	rim.append(r)
	var front := PackedVector3Array([Vector3(left.x,toe,left.z)])
	for p in cuts.get(str(i),[]):
		front.append(Vector3(p[0],toe,-p[1]))
	front.append(Vector3(right.x,toe,right.z))
	var rise := Vector3.UP*(left.y-toe)
	for j in range(1,front.size()):
		var a := front[j-1]
		var b := front[j]
		quad(a,b,b+rise,a+rise,.39 if i%2 else .34)
	span_tread(e,i,rim,front,.69 if i%2 else .63)

func span_tread(e: Dictionary, i: int, rim: PackedVector3Array, front: PackedVector3Array, shade: float) -> void:
	# A polygon ear on just one rim makes a horizontal shelf in a sloped
	# tread. Span both contours with every triangle. Minimize total squared
	# diagonal length among strips that never fold at a chipped corner.
	var n := front.size()
	var cost := PackedFloat64Array()
	var previous := PackedInt32Array()
	cost.resize(n*rim.size())
	cost.fill(INF)
	cost[0] = 0.0
	previous.resize(cost.size())
	for u in rim.size():
		for v in n:
			var k := u*n+v
			var across := front[v]-rim[u]
			if u and (rim[u]-rim[u-1]).cross(across).y > 0.0:
				cost[k] = cost[k-n]
				previous[k] = n
			if v and (front[v]-front[v-1]).cross(across).y > 0.0 and cost[k-1] < cost[k]:
				cost[k] = cost[k-1]
				previous[k] = 1
			cost[k] += across.length_squared()
	var k := cost.size()-1
	if not is_finite(cost[k]):
		push_error("Folded stair front %s row %d" % [e.id,i])
		return
	while k > 0:
		@warning_ignore("integer_division")
		var u := k/n
		var v := k%n
		if previous[k] == n:
			triangle(rim[u-1],rim[u],front[v],shade)
		else:
			triangle(rim[u],front[v],front[v-1],shade)
		k -= previous[k]

func make_panels(panels: Array) -> void:
	for panel in panels:
		var corners: Array = panel[1]
		for j in range(1,corners.size()-1):
			triangle(point(corners[0]),point(corners[j]),point(corners[j+1]),panel[0])

func make_road(e: Dictionary) -> void:
	# Turns and pedestrian routes may share one paved surface.
	# Keep each route for the walking tour without stacking collision.
	if e.has("paving"):
		var polygon := PackedVector2Array()
		for p in e.paving:
			polygon.append(Vector2(p[0],-p[1]))
		if e.has("paving_panels"):
			make_panels(e.paving_panels)
		elif e.has("paving_center"):
			var hub := point(e.paving_center)
			for i in polygon.size():
				triangle(hub,point(e.paving[i]),point(e.paving[(i+1)%polygon.size()]),.64)
		else:
			var indices := Geometry2D.triangulate_polygon(polygon)
			assert(indices.size() == (polygon.size()-2)*3)
			for i in indices:
				faces.append(point(e.paving[i]))
				shades.append(Color(.64,.64,.64))
		for side in e.get("paving_sides",[]):
			var start := point(e.paving[side])
			var end := point(e.paving[(int(side)+1)%polygon.size()])
			quad(start,end,base(end),base(start),.38)
	if e.has("on_paving"):
		return
	var rows: Array = e.rows
	if e.has("junction"):
		var outline := PackedVector2Array()
		for xy in e.junction:
			outline.append(Vector2(xy[0],-xy[1]))
		for i in outline.size():
			if e.layer > 0 or i in e.open_sides:
				continue
			var a := outline[i]
			var b := outline[(i+1)%outline.size()]
			var start := Vector3(a.x,rows[0][2],a.y)
			var end := Vector3(b.x,rows[0][2],b.y)
			quad(start,end,base(end),base(start),.38)
		var parts: Array = e.get("junction_parts",[e.junction])
		for k in parts.size():
			var piece := PackedVector2Array()
			for xy in parts[k]:
				piece.append(Vector2(xy[0],-xy[1]))
			var indices := Geometry2D.triangulate_polygon(piece)
			assert(indices.size() == (piece.size()-2)*3)
			var offsets: Array = e.get("lip_offsets",[]) if k==0 else []
			var rises: Array = e.junction_rises[k] if e.has("junction_rises") else offsets
			var gray := .42 if parts.size()>1 and k==0 and offsets.is_empty() else .64
			if e.has("junction_grays"):
				gray = e.junction_grays[k]
			for index in indices:
				var p := piece[index]
				var level: float = rows[0][2] + (0.0 if rises.is_empty() else rises[index])
				faces.append(Vector3(p.x,level,p.y))
				shades.append(Color(gray,gray,gray))
			for i in range(1,offsets.size()):
				var a := Vector3(piece[i-1].x,rows[0][2],piece[i-1].y)
				var b := Vector3(piece[i].x,rows[0][2],piece[i].y)
				quad(a,b,b+Vector3.UP*offsets[i],a+Vector3.UP*offsets[i-1],.39)
		for edge in e.get("junction_skirt",[]):
			var a := Vector3(edge[0][0],rows[0][2],-edge[0][1])
			var b := Vector3(edge[1][0],rows[0][2],-edge[1][1])
			quad(a,b,b+Vector3.UP*edge[1][2],a+Vector3.UP*edge[0][2],.38)
	if e.has("apron"):
		var boundary: Array = e.apron
		if e.has("apron_panels"):
			make_panels(e.apron_panels)
		else:
			for i in range(2,boundary.size()):
				triangle(point(boundary[0]),point(boundary[i-1]),point(boundary[i]),.64)
		for i in e.get("apron_sides",[]):
			var start := point(boundary[i])
			var end := point(boundary[(int(i)+1)%boundary.size()])
			quad(start,end,base(end),base(start),.38)
	for i in range(1,rows.size()):
		# The route starts on an existing lane. Only mesh beyond its lip.
		if i==rows.size()-1 and e.get("shared_end",false):
			continue
		if i==1 and e.get("shared_start",false):
			continue
		var a: Array = rows[i-1]
		var b: Array = rows[i]
		var l := Vector3(a[3],a[2],-a[4])
		var r := Vector3(a[5],a[2],-a[6])
		var left := Vector3(b[3],b[2],-b[4])
		var right := Vector3(b[5],b[2],-b[6])
		if e.has("side_heights"):
			l.y = e.side_heights[i-1][0]
			r.y = e.side_heights[i-1][1]
			left.y = e.side_heights[i][0]
			right.y = e.side_heights[i][1]
		var tangent := Vector3(b[0]-a[0],0,a[1]-b[1]).normalized()*.025
		if i == rows.size()-1 and not e.get("flush_end",false) and not e.get("pedestrian_strip",false):
			quad(left,right,right+tangent,left+tangent,.64)
		if e.has("nose_cuts") and (e.nose_cuts.has(str(i)) or e.nose_cuts.has(str(i-1))):
			cut_tread(e,i)
			continue
		if e.has("elbows"):
			# A winding nose has a real corner. Both panels of each
			# tread meet the straight flight at the same elevation.
			var mid := Vector3(e.elbows[i-1][0],l.y,-e.elbows[i-1][1])
			var elbow := Vector3(e.elbows[i][0],l.y,-e.elbows[i][1])
			var inner := Vector3(left.x,l.y,left.z)
			var outer := Vector3(right.x,r.y,right.z)
			var shade := .69 if i%2 else .63
			quad(l,mid,elbow,inner,shade)
			quad(mid,r,outer,elbow,shade)
			if b[7]:
				var lip := Vector3(elbow.x,left.y,elbow.z)
				quad(inner,elbow,lip,left,.39)
				quad(elbow,outer,right,lip,.39)
			if not b[7] or e.get("exposed_left",false):
				quad(l,inner,base(inner),base(l),.38)
			quad(r,outer,base(outer),base(r),.38)
			continue
		if i == 1 and not e.get("flush_start",false) and not e.get("pedestrian_strip",false):
			quad(l-tangent,r-tangent,r,l,.64)
		var value := 0.56 if e.get("pedestrian_strip",false) else 0.64
		# Separate the elevated walk from the street in overhead views.
		if e.layer > 0 and e.kind == "육교":
			value = .47
		var edge_l := left
		var edge_r := right
		var strip: Dictionary = e.get("paved_strip", {})
		var split := not strip.is_empty() and i >= int(strip.first) and i <= int(strip.last)
		var tread_y := l.y
		if e.has("riser_m"):
			# Long sloped treads share the grade with the vertical face.
			# The landing may cut diagonally through a horizontal lip.
			tread_y = move_toward(b[2],a[2],float(e.riser_m[i]))
		elif split and strip.has("riser"):
			tread_y = move_toward(left.y,l.y,float(strip.riser)) if b[7] else left.y
		var on_left: bool = split and strip.side != "right"
		var on_right: bool = split and strip.side != "left"
		var shoulder: bool = split and strip.get("continuous_right",false)
		if split:
			# The ramp shares its inner edge with the stepped portion.
			var t0 := strip_fraction(strip,i-1)
			var t1 := strip_fraction(strip,i)
			var original_l := l
			if on_left:
				var start := l.lerp(r,t0)
				var end := left.lerp(right,t1)
				left_strip(strip,i,l,start,end,left)
				if not strip.has("raised_m"):
					triangle(start,end,Vector3(end.x,tread_y,end.z),.39)
				l = start
				left = end
			if on_right:
				var start := r.lerp(original_l,t0)
				var end := right.lerp(edge_l,t1)
				quad(start,r,right,end,.58)
				triangle(start,Vector3(end.x,tread_y,end.z),end,.39)
				r = start
				right = end
			var inset := float(strip.get("short_right",{}).get(str(i),0.0))
			if shoulder:
				# The concrete beside F118 joins successive short tips.
				# Keep the road edge separate even where a tread fans out.
				var near_tip := r.move_toward(l,float(strip.short_right.get(str(i-1),0.0)))
				var far_tip := right.move_toward(left,inset)
				quad(near_tip,r,right,far_tip,.58)
				if inset > 0 or near_tip != r:
					triangle(near_tip,Vector3(far_tip.x,tread_y,far_tip.z),far_tip,.39)
				r = near_tip
				right = far_tip
			elif inset > 0:
				# A short nose ends in the pavement. Its side tapers
				# down to the preceding corner instead of crossing the drain.
				var tip := right.move_toward(left,inset)
				triangle(r,right,tip,.58)
				triangle(r,tip,Vector3(tip.x,tread_y,tip.z),.39)
				right = tip
		for track in e.get("tracks",[]):
			if i < track[0] or i > track[1]:
				continue
			var u := track_position(track,i-1)
			var v := track_position(track,i)
			var near_half := track_half_width(track,i-1)
			var far_half := track_half_width(track,i)
			var a0 := l.lerp(r,u-near_half)
			var a1 := l.lerp(r,u+near_half)
			var b0 := left.lerp(right,v-far_half)
			var b1 := left.lerp(right,v+far_half)
			var bottom := Vector3(b0.x,a0.y,b0.z)
			quad(l,a0,bottom,Vector3(left.x,l.y,left.z),.69 if i%2 else .63)
			quad(Vector3(left.x,l.y,left.z),bottom,b0,left,.39 if i%2 else .34)
			triangle(a0,b0,bottom,.39)
			quad(a0,a1,b1,b0,.55)
			triangle(a1,Vector3(b1.x,a1.y,b1.z),b1,.39)
			l = a1
			left = b1
		var curved: Dictionary = strip.get("nose_cuts",{})
		if curved.has(str(i)) or curved.has(str(i-1)):
			split_tread(e,i,l,r,left,right,tread_y)
			right.y = tread_y
		else:
			if b[7]:
				var low := Vector3(left.x,tread_y,left.z)
				var high := Vector3(right.x,tread_y if e.has("riser_m") or strip.has("riser") else r.y,right.z)
				# Above eye level, only risers are visible in the gray lab.
				quad(low,high,right,left,.39 if i%2 else .34)
				left = low
				right = high
				value = 0.69 if i%2 else 0.63
			if e.has("park_sections") and i > e.park_sections.start and i < e.park_sections.start+e.park_sections.rows.size():
				# Both curbs and the wider bus-side pavement turn
				# independently. End on the nose of the corner patch.
				var course: Dictionary = e.park_sections
				var prev: Array = course.rows[i-1-int(course.start)]
				var curr: Array = course.rows[i-int(course.start)]
				var a0 := l
				var b0 := left
				for k in curr[0].size():
					var a1 := l.lerp(r,prev[0][k])
					var b1 := left.lerp(right,curr[0][k])
					a1.y = prev[1][k]
					b1.y = curr[1][k]
					# Share the pavement triangles' exact float32 coordinates.
					if course.has("start_points") and i == course.start+1:
						a1 = point(course.start_points[k])
					if course.has("end_points") and i == course.start+course.rows.size()-1:
						b1 = point(course.end_points[k])
					quad(a0,a1,b1,b0,course.shades[k])
					a0 = a1
					b0 = b1
				quad(a0,r,right,b0,course.shades[-1])
			elif (e.has("bank_cuts") and i<e.bank_cuts.size()
					and e.bank_cuts[i] != null and e.bank_cuts[i-1] != null):
				# The flat entrance aprons and drains are part of the same
				# floor. Split the surface without stacking extra collision.
				var near_bank := l
				var far_bank := left
				var colors: Array = e.get("bank_shades",[.42,.64,.42] if e.bank_cuts[i].size()==2 else [.52,.42,.64,.42,.52])
				# Keep individual noses readable on the shaded margins too.
				if b[7] and i % 2 and e.has("odd_tread_shades"):
					colors = e.odd_tread_shades
				if e.has("cross_drains") and float(i) in e.cross_drains:
					colors = colors.duplicate()
					colors[1] = e.get("cross_shade",.39)
				for k in e.bank_cuts[i].size():
					var next_a := l.lerp(r,e.bank_cuts[i-1][k])
					var next_b := left.lerp(right,e.bank_cuts[i][k])
					if e.has("bank_levels"):
						# A local ramp may finish before the flat carriageway.
						next_a.y = e.bank_levels[i-1][k]
						next_b.y = e.bank_levels[i][k]
					# A turning curb may cross a section twice. Replace
					# the strip as one patch including the vertical lip.
					if k == 0 and e.has("first_bank") and i > e.first_bank.start and i <= e.first_bank.end:
						if i == e.first_bank.end:
							make_panels(e.first_bank.panels)
					else:
						quad(near_bank,next_a,next_b,far_bank,colors[k])
					near_bank = next_a
					far_bank = next_b
				quad(near_bank,r,right,far_bank,colors[-1])
			else:
				quad(l,r,right,left,value)
		if split:
			if on_left:
				l = Vector3(a[3],a[2],-a[4])
				left = edge_l
			if on_right or shoulder:
				r = Vector3(a[5],a[2],-a[6])
			if on_right or shoulder or strip.get("short_right",{}).has(str(i)):
				right = edge_r
		if e.has("tracks"):
			l = Vector3(a[3],a[2],-a[4])
			left = edge_l
		var over_cut: bool = e.id=="osm_680062761.0:2" and absf(a[0]-645.0)<4.0
		if e.kind!="육교" and e.layer<=0 and not over_cut:
			quad(l,left,base(left),base(l),.38)
			if i > e.get("open_right_until",0):
				quad(r,right,base(right),base(r),.38)

# Undersides obstruct the body but must never be selected as a floor.
func make_bore(edge: Dictionary) -> void:
	var a: Array = edge.rows[0]
	var b: Array = edge.rows[-1]
	var l := Vector3(a[3],a[2],-a[4])
	var r := Vector3(a[5],a[2],-a[6])
	var end_l := Vector3(b[3],b[2],-b[4])
	var end_r := Vector3(b[5],b[2],-b[6])
	var h := Vector3.UP * float(edge.bore_height)
	quad(l,l+h,end_l+h,end_l,.46)
	quad(r,r+h,end_r+h,end_r,.42)
	quad(l+h,r+h,end_r+h,end_l+h,.35)

func make_slab(edge: Dictionary) -> void:
	var rows: Array = edge.rows
	var drop := Vector3.DOWN * float(edge.slab_depth)
	var first := 2 if edge.get("shared_start",false) else 1
	var prev_l: Vector3
	var prev_r: Vector3
	for i in range(first,rows.size()):
		var a: Array = rows[i-1]
		var b: Array = rows[i]
		var l := Vector3(a[3],a[2],-a[4])
		var r := Vector3(a[5],a[2],-a[6])
		var far_l := Vector3(b[3],a[2],-b[4])
		var far_r := Vector3(b[5],a[2],-b[6])
		if i == first:
			prev_l = l+drop
			prev_r = r+drop
			quad(l,r,prev_r,prev_l,.43)
		quad(l,prev_l,far_l+drop,far_l,.44)
		quad(r,prev_r,far_r+drop,far_r,.39)
		quad(prev_l,prev_r,far_r+drop,far_l+drop,.34)
		prev_l = far_l+drop
		prev_r = far_r+drop
		if i == rows.size()-1:
			quad(far_l,far_r,prev_r,prev_l,.42)

func make_block(record: Array) -> void:
	var pts := PackedVector2Array()
	for p in record[2]:
		pts.append(Vector2(p[0],-p[1]))
	if pts[0].is_equal_approx(pts[-1]):
		pts.resize(pts.size()-1)
	var roof := PackedVector3Array()
	for i in pts.size():
		var a := Vector3(pts[i-1].x,record[1]+5,pts[i-1].y)
		var b := Vector3(pts[i].x,record[1]+5,pts[i].y)
		var down := Vector3.DOWN*12
		if record.size()>3 and record[3]!=null:
			a.y = maxf(record[3]+2,a.y)
			b.y = a.y
			down = Vector3.DOWN*(a.y-record[3])
		roof.append(b)
		quad(a,b,b+down,a+down,.43+.10*absf((a-b).normalized().x))
	var indices := Geometry2D.triangulate_polygon(pts)
	for k in range(0,indices.size(),3):
		triangle(roof[indices[k]],roof[indices[k+1]],roof[indices[k+2]],.56)
		if record[0] in ["EPB_1047","EPB_0010","B1937","B2583"] and record[3] != null:
			var drop: Vector3 = Vector3.DOWN*(roof[0].y-record[3])
			triangle(roof[indices[k+2]]+drop,roof[indices[k+1]]+drop,roof[indices[k]]+drop,.38)

func _ready() -> void:
	var file := ProjectSettings.globalize_path("res://").path_join("../tools/roads/roads.json")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	grid = data.ground
	make_ground()
	edges = data.edges
	nodes = data.nodes
	for edge in edges:
		make_road(edge)
	flush_mesh(1)
	for edge in edges:
		if edge.has("slab_depth"):
			make_slab(edge)
		if edge.has("bore_height"):
			make_bore(edge)
	for house in data.houses:
		make_block(house)
	flush_mesh(2)
	add_child(eye)
	eye.fov = 71
	eye.current = true
	query.hit_back_faces = true
	start_at(4)

func start_at(i: int) -> void:
	last_edge = i
	var rows: Array = edges[i].rows
	foot = point(rows[0])
	face(point(rows[mini(3,rows.size()-1)]))
	eye.position = foot+Vector3.UP*1.57
	eye.rotation = Vector3(pitch,yaw,0)

func face(dest: Vector3) -> void:
	var d := dest-foot
	yaw = atan2(-d.x,-d.z)

func ray(a: Vector3, b: Vector3, mask: int) -> Dictionary:
	query.from = a
	query.to = b
	query.collision_mask = mask
	return get_world_3d().direct_space_state.intersect_ray(query)

func walk(dt: float) -> bool:
	var step := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if step.is_zero_approx():
		return true
	var dest := foot+Vector3(step.x,0,step.y).rotated(Vector3.UP,yaw)*dt*1.65
	var up := Vector3.UP
	if not ray(foot+up*.8,dest+up*.8,3).is_empty() or not ray(foot+up*1.57,dest+up*1.57,3).is_empty():
		return false
	var hit := ray(dest+up*.30,dest-up*.30,1)
	if hit.is_empty():
		# An exact shared triangle edge can miss in float32. Probe 1 mm ahead.
		var probe := dest+(dest-foot).normalized()*.001
		hit = ray(probe+up*.30,probe-up*.30,1)
		if hit.is_empty():
			return false
		hit.position = Vector3(dest.x,hit.position.y,dest.z)
	foot = hit.position
	return true

func _physics_process(delta: float) -> void:
	if testing:
		return
	walk(minf(.04,delta))
	eye.position = Vector3(foot.x,lerpf(eye.position.y,foot.y+1.57,1-exp(-16*delta)),foot.z)
	eye.rotation = Vector3(pitch,yaw,0)

func _unhandled_input(event: InputEvent) -> void:
	if testing:
		return
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x*.003
		pitch = clampf(pitch-event.relative.y*.003,-1.45,1.45)
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if event.keycode == KEY_TAB:
			start_at((last_edge+1)%edges.size())
			print(edges[last_edge].id)
