class_name RailLine
## Geometry of the 朝霧線 (fictional local line): one double-track alignment running east-west
## through the town at z ≈ -40, straight through the station and bending gently south at both ends
## (S-curves: the line is parallel again at the tunnel portals). Elevated (rail top y 8.5) through the middle, descends to grade in the
## west (level crossing), and enters tunnels in the rim hills at both ends.
## Pure static functions so Terrain can carve cuttings/embankments and builders can place things.

const Z := -40.0
const DECK := 8.5          # rail-top height on the viaduct
const GROUND := 1.4        # rail-top height at grade (west)
const W_DESC0 := -200.0    # west descent starts
const W_DESC1 := -470.0    # west descent ends
const GAUGE := 1.067

static var _init_done := false
static var x_aw := -400.0  # west end of viaduct (abutment)
static var x_pw := -560.0  # west tunnel portal
static var x_ae := 500.0   # east abutment
static var x_pe := 580.0   # east tunnel portal
static var x_lc := -480.0  # level crossing

## 0..1 how much the tracks are spread apart for the island platform at the station (x -60..60)
static func station_k(x: float) -> float:
	return 1.0 - smoothstep(62.0, 150.0, absf(x))

const BEND := 40.0         # southward shift of both ends
const BEND_X0 := 170.0     # straight within |x| < BEND_X0
const BEND_X1 := 430.0     # parallel again beyond

## alignment centre z at x
static func cz(x: float) -> float:
	return Z + BEND * smoothstep(BEND_X0, BEND_X1, absf(x))

## dz/dx of the alignment
static func slope_z(x: float) -> float:
	var a := absf(x)
	if a <= BEND_X0 or a >= BEND_X1: return 0.0
	var t := (a - BEND_X0) / (BEND_X1 - BEND_X0)
	return signf(x) * BEND * 6.0 * t * (1.0 - t) / (BEND_X1 - BEND_X0)

## yaw basis turning +x onto the alignment tangent
static func yaw_basis(x: float) -> Basis:
	return Basis(Vector3.UP, -atan(slope_z(x)))

## half the distance between the two track centres
static func off(x: float) -> float:
	return 2.0 + 3.7 * station_k(x)

## side -1 = north track (eastbound, keep left), +1 = south track (westbound)
static func track_z(x: float, side: int) -> float:
	return cz(x) + side * off(x) * sqrt(1.0 + slope_z(x) * slope_z(x))

static func rail_y(x: float) -> float:
	if x >= W_DESC0: return DECK
	var t := clampf((x - W_DESC1) / (W_DESC0 - W_DESC1), 0.0, 1.0)
	return lerpf(GROUND, DECK, t * t * (3.0 - 2.0 * t))

static func ensure() -> void:
	if _init_done: return
	_init_done = true
	var x := W_DESC0
	while x > -690.0 and rail_y(x) - Terrain.h_raw(x, cz(x)) > 3.5: x -= 1.0
	x_aw = x
	while x > -690.0 and Terrain.h_raw(x, cz(x)) - rail_y(x) < 7.0: x -= 1.0
	x_pw = x
	x = 150.0
	while x < 690.0 and DECK - Terrain.h_raw(x, cz(x)) > 3.5: x += 1.0
	x_ae = x
	while x < 690.0 and Terrain.h_raw(x, cz(x)) - DECK < 7.0: x += 1.0
	x_pe = x
	var best := 1e9
	var xi := x_pw + 18.0
	while xi < x_aw - 6.0:
		var d := absf(rail_y(xi) - 0.75 - Terrain.h_raw(xi, cz(xi)))
		if d < best:
			best = d; x_lc = xi
		xi += 1.0

const SPAN := 12.0
const STATION_HALF := 62.0

## viaduct bent grid: x of bent k is span_x0() + k * span_len()
static func span_x0() -> float:
	ensure()
	return x_aw

static func span_count() -> int:
	ensure()
	return int(ceil((x_ae - x_aw) / SPAN))

static func span_len() -> float:
	return (x_ae - x_aw) / span_count()

## station extent snapped outward to the bent grid
static func station_x0() -> float:
	var k := floorf((-STATION_HALF - span_x0()) / span_len())
	return span_x0() + k * span_len()

static func station_x1() -> float:
	var k := ceilf((STATION_HALF - span_x0()) / span_len())
	return span_x0() + k * span_len()

## platform: island between the tracks at the station
const PLAT_Y := DECK + 1.1          # platform surface
const PLAT_EDGE := 4.0              # coping edge distance from Z
const PLAT_WALL := 3.4              # platform side wall distance from Z

## is x on the viaduct (deck + piers) rather than on earthworks?
static func elevated(x: float) -> bool:
	ensure()
	return x > x_aw and x < x_ae

## Terrain modification for the rail corridor (cuttings and embankments outside the viaduct).
static func carve(x: float, z: float, y: float) -> float:
	ensure()
	var inside := (x >= x_pw - 2.0 and x <= x_aw) or (x >= x_ae and x <= x_pe + 2.0)
	if not inside: return y
	var W := off(x) + 3.4
	var d := absf(z - cz(x))
	if d > W + 45.0: return y
	var bed := rail_y(x) - 0.8
	var e := maxf(0.0, d - W)
	if y > bed:
		return minf(y, bed + e * 0.62)      # cutting, 1:1.6 grassed slopes
	return maxf(y, bed - e / 1.6)           # embankment, 1:1.6 slopes
