class_name Railway
extends Node3D
## Builds the 朝霧線 infrastructure (rigid-frame concrete viaduct, ballast, sleepers, rails, catenary,
## abutments, tunnel portals, level crossing) and runs the trains on a compressed timetable.

signal crossing_changed(active: bool)
signal train_arriving(dir: int)        # a train begins braking for 朝霧駅
signal train_passing(x: float, dir: int)

const SPAN := 12.0
const RAIL_H := 0.17          # rail height above sleeper
const BALLAST_TOP := 0.38     # ballast surface below rail top
const SLAB_TOP := 0.75        # deck slab top below rail top
const SLAB_T := 0.6
const BEAM_D := 0.9
const PARAPET_H := 1.25
const CRUISE := 16.0          # m/s
const ACC := 0.75
const DEC := 0.85
const DWELL := 24.0
const HEADWAY := 210.0        # seconds between trains in one direction (compressed timetable)

var trains: Array[Train] = []
var _runs: Array = []          # [{train, dir, side, t0, x_start, x_stop, x_end}]
var t := 0.0
var crossing_active := false
var _xing_lamps: Array[MeshInstance3D] = []
var _xing_arms: Array[Node3D] = []
var _lamp_on: StandardMaterial3D
var _lamp_off: StandardMaterial3D
var _arm_k := 0.0             # 0 up, 1 down
var _lamp_phase := 0.0
var _passing_sent := {}
var _spawned := {}             # "dir:slot" already scheduled

func _ready() -> void:
	RailLine.ensure()
	print("rail: portal W %.0f, abut W %.0f, crossing %.0f, abut E %.0f, portal E %.0f" % [RailLine.x_pw, RailLine.x_aw, RailLine.x_lc, RailLine.x_ae, RailLine.x_pe])
	var t0 := Time.get_ticks_msec()
	_build_viaduct()
	_build_track()
	_build_catenary()
	_build_portals()
	_build_crossing()
	print("railway built in %d ms" % (Time.get_ticks_msec() - t0))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rail_t="): t = float(a.substr(9))
	Game.scene_changed.connect(func(_s): _apply_light())

# ================================================================== structure
func _deck_hw(x: float) -> float:
	return RailLine.off(x) + 2.9

func _build_viaduct() -> void:
	var A := MeshAcc.new()
	var conc := M.concrete()
	var dark := M.concrete_dark()
	var body := StaticBody3D.new()
	body.name = "ViaductCollision"
	add_child(body)
	var x0 := RailLine.span_x0()
	var n := RailLine.span_count()
	var span := RailLine.span_len()
	var sx0 := RailLine.station_x0()
	var sx1 := RailLine.station_x1()
	for k in n + 1:
		var x := x0 + k * span
		var in_station := x > sx0 + 0.5 and x < sx1 - 0.5
		var ry := RailLine.rail_y(x)
		var deck_bot := ry - SLAB_TOP - SLAB_T
		var hw := _deck_hw(x)
		var zc := RailLine.cz(x)
		var yb := RailLine.yaw_basis(x)
		# columns (rigid frame), two per bent; three in the wide station section
		var cols := [-hw + 0.9, hw - 0.9]
		if hw > 6.0 and not in_station and absf(x - sx0) > 0.5 and absf(x - sx1) > 0.5: cols.append(0.0)
		if k > 0 and k < n:
			for cz: float in cols:
				var gz: float = zc + cz * yb.z.z
				var gx: float = x + cz * yb.z.x
				var gy := minf(Terrain.hg(gx - 0.5, gz), Terrain.hg(gx + 0.5, gz)) - 0.6
				var top := deck_bot - BEAM_D
				A.box(Vector3(gx, (gy + top) * 0.5, gz), Vector3(0.95, top - gy, 0.95), conc, yb)
				# haunch under the cross beam
				A.box(Vector3(gx, top - 0.18, gz), Vector3(1.35, 0.36, 1.35), conc, yb)
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = Vector3(0.95, top - gy, 0.95)
				cs.shape = bs
				cs.position = Vector3(gx, (gy + top) * 0.5, gz)
				body.add_child(cs)
				# downpipe on every third bent
				if k % 3 == 0 and cz < 0.0:
					A.cyl(Vector3(gx + 0.55, gy + 0.6, gz - 0.3), Vector3(gx + 0.55, top, gz - 0.3), 0.06, M.paint(Color(0.45, 0.45, 0.42)), 8, false)
			# cross beam
			A.box(Vector3(x, deck_bot - BEAM_D * 0.5, zc), Vector3(1.1, BEAM_D, hw * 2.0 - 0.4), conc, yb)
		else:
			# abutment: solid wall with wing walls holding the embankment
			var gy2 := Terrain.hg(x, zc) - 1.0
			var sgn := -1.0 if k == 0 else 1.0
			A.box(Vector3(x + sgn * 0.6, (gy2 + ry - SLAB_TOP) * 0.5, zc), Vector3(1.6, ry - SLAB_TOP - gy2, hw * 2.0 + 0.4), conc, yb)
			for wz: float in [-1.0, 1.0]:
				A.box(Vector3(x - sgn * 3.0, (gy2 + ry - SLAB_TOP) * 0.5, zc + wz * (hw + 0.1)), Vector3(6.0, ry - SLAB_TOP - gy2, 0.5), conc, yb)
		# spans
		if k < n:
			var xm := x + span * 0.5
			var hwm := maxf(_deck_hw(x), _deck_hw(x + span))
			var rym := RailLine.rail_y(xm)
			var chord := Vector3(span, RailLine.rail_y(x + span) - ry, RailLine.cz(x + span) - zc)
			var cl := chord.length()
			var fx := chord / cl
			var fz := fx.cross(Vector3.UP).normalized()
			var bas := Basis(fx, fz.cross(fx), fz)
			var zm := (zc + RailLine.cz(x + span)) * 0.5
			var yslab := rym - SLAB_TOP - SLAB_T * 0.5
			if xm > sx0 and xm < sx1:
				# station: the island platform (built by Station) replaces the centre strip
				var w := hwm - RailLine.PLAT_WALL
				for sg: float in [-1.0, 1.0]:
					A.box(Vector3(xm, yslab, zm) + fz * (sg * (RailLine.PLAT_WALL + w * 0.5)), Vector3(cl + 0.02, SLAB_T, w), conc, bas)
			else:
				A.box(Vector3(xm, yslab, zm), Vector3(cl + 0.02, SLAB_T, hwm * 2.0), conc, bas)
			# longitudinal edge beams (deep fascia that catches the light, with drip line)
			for sgn2: float in [-1.0, 1.0]:
				A.box(Vector3(xm, rym - SLAB_TOP - SLAB_T - BEAM_D * 0.5 + 0.3, zm) + fz * (sgn2 * (hwm - 0.35)), Vector3(cl + 0.02, BEAM_D + 0.6, 0.7), conc, bas)
				# parapet
				A.box(Vector3(xm, rym - SLAB_TOP + PARAPET_H * 0.5, zm) + fz * (sgn2 * (hwm - 0.12)), Vector3(cl + 0.02, PARAPET_H, 0.24), conc, bas)
				A.box(Vector3(xm, rym - SLAB_TOP + PARAPET_H + 0.04, zm) + fz * (sgn2 * (hwm - 0.12)), Vector3(cl + 0.02, 0.08, 0.34), dark, bas)
				# cable trough
				A.box(Vector3(xm, rym - SLAB_TOP + 0.2, zm) + fz * (sgn2 * (hwm - 0.6)), Vector3(cl, 0.4, 0.5), dark, bas)
	add_child(A.build("Viaduct"))

func _build_track() -> void:
	var A := MeshAcc.new()
	var ball := M.ballast()
	var railm := M.rail()
	var x0 := RailLine.x_pw - 60.0
	var x1 := RailLine.x_pe + 60.0
	var step := 6.0
	var sleepers: Array[Transform3D] = []
	for side: int in [-1, 1]:
		var x := x0
		while x < x1:
			var xa := x
			var xb := minf(x + step, x1)
			var ya := RailLine.rail_y(xa); var yb := RailLine.rail_y(xb)
			var za := RailLine.track_z(xa, side); var zb := RailLine.track_z(xb, side)
			# ballast shoulder (trapezoid), sunk into the formation at grade
			var depth := 0.55 if RailLine.elevated((xa + xb) * 0.5) else 1.2
			var pa := Vector3(xa, ya - BALLAST_TOP, za); var pb := Vector3(xb, yb - BALLAST_TOP, zb)
			var tw := 1.55; var bw := 2.4
			var dy := Vector3(0, -depth, 0)
			A.quad(pa + Vector3(0, 0, -tw), pb + Vector3(0, 0, -tw), pb + Vector3(0, 0, tw), pa + Vector3(0, 0, tw), ball)
			A.quad(pa + Vector3(0, 0, tw), pb + Vector3(0, 0, tw), pb + dy + Vector3(0, 0, bw), pa + dy + Vector3(0, 0, bw), ball)
			A.quad(pb + Vector3(0, 0, -tw), pa + Vector3(0, 0, -tw), pa + dy + Vector3(0, 0, -bw), pb + dy + Vector3(0, 0, -bw), ball)
			# rails
			for g: float in [-0.5, 0.5]:
				var gz: float = g * RailLine.GAUGE
				var ra := Vector3(xa, ya - RAIL_H * 0.5, za + gz)
				var rb := Vector3(xb, yb - RAIL_H * 0.5, zb + gz)
				A.beam(ra, rb, 0.07, RAIL_H, railm)
				A.beam(ra + Vector3(0, -RAIL_H * 0.42, 0), rb + Vector3(0, -RAIL_H * 0.42, 0), 0.14, 0.03, railm)
			x = xb
		# sleepers every 0.62 m
		var s := x0
		while s < x1:
			var y := RailLine.rail_y(s) - RAIL_H - 0.08
			var z := RailLine.track_z(s, side)
			sleepers.append(Transform3D(Basis.IDENTITY, Vector3(s, y, z)))
			s += 0.62
	add_child(A.build("Track"))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(0.24, 0.16, 2.1)
	bm.material = M.concrete_new()
	mm.mesh = bm
	mm.instance_count = sleepers.size()
	for i in sleepers.size(): mm.set_instance_transform(i, sleepers[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.name = "Sleepers"
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

func _build_catenary() -> void:
	var A := MeshAcc.new()
	var steel := M.steel()
	var wire := M.wire()
	var x0 := RailLine.x_pw - 30.0
	var x1 := RailLine.x_pe + 30.0
	var pole_dx := 48.0
	var poles: Array[float] = []
	var x := x0
	while x <= x1:
		poles.append(x)
		x += pole_dx
	for px in poles:
		var ry := RailLine.rail_y(px)
		var hw := _deck_hw(px) - 0.2 if RailLine.elevated(px) else RailLine.off(px) + 3.0
		var pzc := RailLine.cz(px)
		var base_y := ry - SLAB_TOP if RailLine.elevated(px) else Terrain.hg(px, pzc + hw) - 0.2
		var top := ry + 7.0
		for sgn: float in [-1.0, 1.0]:
			var pz: float = pzc + sgn * hw
			var by := base_y if RailLine.elevated(px) else Terrain.hg(px, pz) - 0.2
			A.box(Vector3(px, (by + top) * 0.5, pz), Vector3(0.26, top - by, 0.26), steel)
		# portal beam (simple truss)
		var zA := pzc - hw; var zB := pzc + hw
		A.beam(Vector3(px, top - 0.15, zA), Vector3(px, top - 0.15, zB), 0.14, 0.14, steel)
		A.beam(Vector3(px, top - 0.75, zA), Vector3(px, top - 0.75, zB), 0.12, 0.12, steel)
		var nseg := int((zB - zA) / 1.2)
		for k in nseg:
			var za := zA + (zB - zA) * k / nseg
			var zb := zA + (zB - zA) * (k + 1) / nseg
			A.beam(Vector3(px, top - 0.15, za), Vector3(px, top - 0.75, zb), 0.05, 0.05, steel)
		# hangers to each track
		for side: int in [-1, 1]:
			var tz := RailLine.track_z(px, side)
			A.beam(Vector3(px, top - 0.75, tz), Vector3(px, ry + 5.2, tz), 0.05, 0.05, steel)
			A.cyl(Vector3(px - 0.3, ry + 5.9, tz), Vector3(px + 0.3, ry + 5.9, tz), 0.07, M.paint(Color(0.55, 0.38, 0.28)), 8)
	# wires: messenger (sagging) + contact (straight) per track, with droppers
	for side: int in [-1, 1]:
		for i in poles.size() - 1:
			var xa := poles[i]; var xb := poles[i + 1]
			var nn := 8
			var prev_m := Vector3.ZERO
			var prev_c := Vector3.ZERO
			for k in nn + 1:
				var xx := lerpf(xa, xb, float(k) / nn)
				var ry := RailLine.rail_y(xx)
				var tz := RailLine.track_z(xx, side)
				var sag := 0.55 * (1.0 - pow(2.0 * float(k) / nn - 1.0, 2.0))
				var pm := Vector3(xx, ry + 6.0 - sag, tz)
				var pc := Vector3(xx, ry + 5.05, tz)
				if k > 0:
					A.beam(prev_m, pm, 0.022, 0.022, wire)
					A.beam(prev_c, pc, 0.02, 0.02, wire)
				if k > 0 and k < nn:
					A.beam(pm, pc, 0.008, 0.008, wire)
				prev_m = pm; prev_c = pc
	var mi := A.build("Catenary")
	add_child(mi)

func _build_portals() -> void:
	var A := MeshAcc.new()
	var conc := M.concrete()
	var dark := M.concrete_dark()
	for end: int in [-1, 1]:
		var px: float = RailLine.x_pw if end < 0 else RailLine.x_pe
		var ry := RailLine.rail_y(px)
		var base := ry - 1.0
		var zc := RailLine.cz(px)
		var hw := 5.2        # opening half width
		var spring := ry + 3.8
		var R := hw
		var face_hw := hw + 3.5
		var top := maxf(Terrain.h_raw(px, zc) + 1.0, spring + R + 2.0)
		var thick := 1.4
		var fx0 := px - (thick if end < 0 else 0.0)
		var fx1 := px + (0.0 if end < 0 else thick)
		# face: left and right piers + arch-cut top part
		A.box(Vector3((fx0 + fx1) * 0.5, (base + top) * 0.5, zc - hw - 1.75), Vector3(thick, top - base, 3.5), conc)
		A.box(Vector3((fx0 + fx1) * 0.5, (base + top) * 0.5, zc + hw + 1.75), Vector3(thick, top - base, 3.5), conc)
		var arch := PackedVector2Array()
		arch.append(Vector2(spring, zc + hw))
		arch.append(Vector2(top, zc + hw))
		arch.append(Vector2(top, zc - hw))
		arch.append(Vector2(spring, zc - hw))
		for k in range(1, 16):
			var a := PI * k / 16.0
			arch.append(Vector2(spring + sin(a) * R, zc - cos(a) * R))
		A.extrude_x(arch, fx0, fx1, conc)
		# coping band + date plate
		A.box(Vector3((fx0 + fx1) * 0.5 + end * -0.1, top + 0.12, zc), Vector3(thick + 0.4, 0.24, face_hw * 2.0 + 0.4), dark)
		# lining tube going into the hill, dark inside
		var depth := 70.0
		var tx0 := px if end > 0 else px - depth
		var tx1 := px + depth if end > 0 else px
		var ring := PackedVector2Array()
		for k in 17:
			var a := PI * k / 16.0
			ring.append(Vector2(spring + sin(a) * R, zc - cos(a) * R))
		for k in range(16, -1, -1):
			var a := PI * k / 16.0
			ring.append(Vector2(spring + sin(a) * (R + 0.6), zc - cos(a) * (R + 0.6)))
		A.extrude_x(ring, tx0, tx1, dark, false)
		for sgn: float in [-1.0, 1.0]:
			A.box(Vector3((tx0 + tx1) * 0.5, (base + spring) * 0.5, zc + sgn * (hw + 0.3)), Vector3(depth, spring - base, 0.6), dark)
		# far darkness
		var ex := px + end * (depth - 1.0)
		A.box(Vector3(ex, (base + spring + R) * 0.5, zc), Vector3(0.5, spring + R - base, hw * 2.0), M.black())
		# wing walls
		for sgn: float in [-1.0, 1.0]:
			var wz := zc + sgn * (face_hw + 0.3)
			A.box(Vector3(px - end * 6.0, (base + top - 2.0) * 0.5, wz), Vector3(12.0, top - 2.0 - base, 0.6), conc)
	add_child(A.build("Portals"))

func _build_crossing() -> void:
	var x := RailLine.x_lc
	var A := MeshAcc.new()
	var ry := RailLine.rail_y(x)
	var zc := RailLine.cz(x)
	var hw := RailLine.off(x) + 2.4
	# crossing deck between and beside the rails + road approach
	A.box(Vector3(x, ry - 0.06, zc), Vector3(6.0, 0.12, hw * 2.0), M.asphalt())
	for side: int in [-1, 1]:
		var tz := RailLine.track_z(x, side)
		for g: float in [-0.5, 0.5]:
			A.box(Vector3(x, ry - 0.02, tz + g * RailLine.GAUGE - g * 0.12), Vector3(6.0, 0.06, 0.06), M.black())
	var road_w := 5.5
	for sgn: float in [-1.0, 1.0]:
		var z0 := zc + sgn * hw
		var z1 := zc + sgn * (hw + 26.0)
		var y1 := Terrain.hg(x, z1)
		var steps := 13
		for k in steps:
			var za := lerpf(z0, z1, float(k) / steps)
			var zb := lerpf(z0, z1, float(k + 1) / steps)
			var ya := lerpf(ry - 0.06, y1 + 0.05, smoothstep(0.0, 1.0, float(k) / steps))
			var yb := lerpf(ry - 0.06, y1 + 0.05, smoothstep(0.0, 1.0, float(k + 1) / steps))
			A.quad(Vector3(x - road_w * 0.5, ya, za), Vector3(x + road_w * 0.5, ya, za), Vector3(x + road_w * 0.5, yb, zb), Vector3(x - road_w * 0.5, yb, zb), M.asphalt())
		# stop line
		A.box(Vector3(x, lerpf(ry, y1, 0.3) + 0.03, zc + sgn * (hw + 5.0)), Vector3(road_w * 0.5, 0.02, 0.3), M.paint(Color(0.9, 0.9, 0.88), 0.7))
	add_child(A.build("CrossingDeck"))
	_lamp_on = StandardMaterial3D.new()
	_lamp_on.albedo_color = Color(1.0, 0.15, 0.05)
	_lamp_on.emission_enabled = true
	_lamp_on.emission = Color(1.0, 0.12, 0.04)
	_lamp_on.emission_energy_multiplier = 4.0
	_lamp_off = StandardMaterial3D.new()
	_lamp_off.albedo_color = Color(0.25, 0.04, 0.03)
	_lamp_off.roughness = 0.3
	# two signal posts: north-west and south-east corners
	for c: Array in [[-1.0, -1.0], [1.0, 1.0]]:
		var sx: float = x + c[0] * 4.2
		var sz: float = zc + c[1] * (hw + 0.6)
		_build_signal(Vector3(sx, Terrain.hg(sx, sz), sz), c[1], -c[0])

func _build_signal(p: Vector3, facing: float, arm_dir: float) -> void:
	var root := Node3D.new()
	root.position = p
	add_child(root)
	var A := MeshAcc.new()
	var yb := M.paint(Color(0.95, 0.78, 0.1), 0.5)
	var blk := M.paint(Color(0.05, 0.05, 0.05), 0.5)
	var white := M.paint(Color(0.92, 0.92, 0.9), 0.5)
	# striped post
	for k in 8:
		A.cyl(Vector3(0, k * 0.4, 0), Vector3(0, (k + 1) * 0.4, 0), 0.07, yb if k % 2 == 0 else blk, 10, false)
	A.cyl(Vector3(0, 3.2, 0), Vector3(0, 4.2, 0), 0.06, white, 10)
	# crossbuck (X) facing the road
	var fz := facing * 0.09
	A.box(Vector3(0, 3.75, fz), Vector3(1.0, 0.18, 0.03), yb, Basis(Vector3(0, 0, 1), 0.62))
	A.box(Vector3(0, 3.75, fz), Vector3(1.0, 0.18, 0.03), yb, Basis(Vector3(0, 0, 1), -0.62))
	# lamp housing beam with two lamps + hoods
	A.box(Vector3(0, 2.95, fz * 0.5), Vector3(0.95, 0.12, 0.12), blk)
	root.add_child(A.build("SignalPost"))
	for lx: float in [-0.36, 0.36]:
		var lamp := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.14; cm.bottom_radius = 0.14; cm.height = 0.05
		lamp.mesh = cm
		lamp.rotation.x = PI * 0.5
		lamp.position = Vector3(lx, 2.75, facing * 0.14)
		lamp.material_override = _lamp_off
		root.add_child(lamp)
		_xing_lamps.append(lamp)
		var hood := MeshInstance3D.new()
		var hm := BoxMesh.new(); hm.size = Vector3(0.34, 0.03, 0.2)
		hood.mesh = hm
		hood.material_override = blk
		hood.position = Vector3(lx, 2.92, facing * 0.2)
		root.add_child(hood)
	# barrier arm on a pivot, spanning the road lane
	var pivot := Node3D.new()
	pivot.position = Vector3(0.0, 1.0, facing * 0.35)
	root.add_child(pivot)
	var arm := MeshAcc.new()
	var n := 8
	var dir := arm_dir     # arm extends across the lane toward the road centre
	for k in n:
		arm.box(Vector3(dir * (0.2 + k * 0.4 + 0.2), 0, 0), Vector3(0.4, 0.07, 0.07), yb if k % 2 == 0 else blk)
	pivot.add_child(arm.build("Arm", false))
	pivot.set_meta("dir", dir)
	_xing_arms.append(pivot)
	var wb := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.45, 0.9, 0.35)
	wb.mesh = bm
	wb.material_override = M.paint(Color(0.85, 0.85, 0.82))
	wb.position = Vector3(0, 0.55, facing * 0.35)
	root.add_child(wb)

# ================================================================== trains & timetable
func _make_run(dir: int, t0: float) -> Dictionary:
	var side := -1 if dir > 0 else 1
	var x_start := (RailLine.x_pw - 80.0) if dir > 0 else (RailLine.x_pe + 80.0)
	var x_end := (RailLine.x_pe + 130.0) if dir > 0 else (RailLine.x_pw - 130.0)
	var x_stop := 20.5 * dir     # centre the 41 m train on the island platform
	return {"dir": dir, "side": side, "t0": t0, "x_start": x_start, "x_stop": x_stop, "x_end": x_end, "train": null, "arr_sent": false}

## distance travelled at time τ after departure for a run that stops once at the station
func _dist(run: Dictionary, tau: float) -> float:
	var v := CRUISE
	var D1 := absf(run.x_stop - run.x_start)
	var b := v * v / (2.0 * DEC)
	var t1 := (D1 - b) / v
	var t2 := t1 + v / DEC
	var t3 := t2 + DWELL
	var t4 := t3 + v / ACC
	if tau <= 0.0: return 0.0
	if tau < t1: return v * tau
	if tau < t2:
		var u := tau - t1
		return (D1 - b) + v * u - 0.5 * DEC * u * u
	if tau < t3: return D1
	if tau < t4:
		var u := tau - t3
		return D1 + 0.5 * ACC * u * u
	return D1 + v * v / (2.0 * ACC) + v * (tau - t4)

func _phase_braking(run: Dictionary, tau: float) -> bool:
	var v := CRUISE
	var D1 := absf(run.x_stop - run.x_start)
	var t1 := (D1 - v * v / (2.0 * DEC)) / v
	return tau >= t1 and tau < t1 + v / DEC

func headway() -> float:
	return HEADWAY * (1.6 if Game.era() == "2036" else 1.0)

func _process(dt: float) -> void:
	t += dt
	var hw := headway()
	# keep one scheduled run per direction alive; eastbound at 0, westbound offset by half the headway
	for dir: int in [1, -1]:
		var slot := floorf((t - (0.0 if dir > 0 else hw * 0.5)) / hw)
		var t0 := slot * hw + (0.0 if dir > 0 else hw * 0.5)
		var key := "%d:%d" % [dir, int(slot)]
		if not _spawned.has(key):
			_spawned[key] = true
			_runs.append(_make_run(dir, t0))
	var keep: Array = []
	var night := _night()
	for r in _runs:
		var tau: float = t - r.t0
		var d := _dist(r, tau)
		var total := absf(r.x_end - r.x_start)
		if d >= total:
			if r.train: r.train.queue_free()
			continue
		if r.train == null:
			var tr := Train.new()
			tr.dir = r.dir
			tr.side = r.side
			add_child(tr)
			tr.set_lighting(night)
			r.train = tr
		var hx: float = r.x_start + r.dir * d
		r.train.set_head(hx)
		if not r.arr_sent and _phase_braking(r, tau):
			r.arr_sent = true
			train_arriving.emit(r.dir)
		keep.append(r)
	_runs = keep
	trains.clear()
	for r in _runs: if r.train: trains.append(r.train)
	_update_crossing(dt)

func _update_crossing(dt: float) -> void:
	var x := RailLine.x_lc
	var active := false
	for tr in trains:
		var ahead := (x - tr.head_x) * tr.dir
		var tail_left := (x - tr.tail_x()) * tr.dir
		if ahead < 260.0 and tail_left > -4.0:
			active = true
		if ahead < 0.0 and ahead > -2.0 and not _passing_sent.has(tr):
			_passing_sent[tr] = true
			train_passing.emit(x, tr.dir)
	if active != crossing_active:
		crossing_active = active
		crossing_changed.emit(active)
	_arm_k = move_toward(_arm_k, 1.0 if active else 0.0, dt / 5.5)
	for arm in _xing_arms:
		arm.rotation.z = float(arm.get_meta("dir")) * (1.0 - smoothstep(0.0, 1.0, _arm_k)) * deg_to_rad(84.0)
	_lamp_phase += dt
	var a := fmod(_lamp_phase, 1.1) < 0.55
	for i in _xing_lamps.size():
		var on := active and ((i % 2 == 0) == a)
		_xing_lamps[i].material_override = _lamp_on if on else _lamp_off

func _night() -> float:
	var h: float = Game.state.get("hour", 15.0)
	var n := 1.0 - smoothstep(6.0, 7.5, h) + smoothstep(16.3, 17.6, h)
	if Game.state.get("weather", "clear") in ["rain", "snow"]: n = maxf(n, 0.6)
	return clampf(n, 0.0, 1.0)

func _apply_light() -> void:
	var n := _night()
	for tr in trains: tr.set_lighting(n)
