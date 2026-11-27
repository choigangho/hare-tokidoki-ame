class_name TownPlan
## Shared town layout: ground levels and terrain flatten pads used by Terrain.h() and the town builders.
## Coordinates: x east, z south, origin in front of the station gates.

const ROAD_Y := 0.55        # asphalt top
const WALK_Y := 0.67        # sidewalk / plaza top (= station concourse floor)
const PAD_Y := 0.38         # terrain under built areas (hidden under slabs)

## [x0, x1, z0, z1, blend]
const PADS := [
	[-50.0, 50.0, -31.0, 24.0, 8.0],     # station plaza
	[-19.0, 19.0, 14.0, 126.0, 6.0],     # あさぎり通り arcade + service lanes
	[-125.0, 165.0, 110.0, 152.0, 6.0],   # 県道 (old prefectural road) + studio corner
	[-156.0, 126.0, -18.0, 26.0, 6.0],    # 駅前通り shop rows
	[18.0, 62.0, 20.0, 133.0, 5.0],      # 裏通り back lane + のれん横丁
	[-64.0, -18.0, 20.0, 133.0, 5.0],    # 西小路 + ほたる横丁 + park
	[-75.0, 75.0, 147.0, 232.0, 6.0],    # 南通り + first residential blocks
	[28.0, 158.0, -56.0, -24.0, 5.0],    # あさぎり高架下 (shops in the viaduct bays)
]

## 旧街道 centre line (x, z), west → east
const KYUKAIDO := [
	Vector2(-215.0, 212.0), Vector2(-160.0, 223.0), Vector2(-105.0, 236.0), Vector2(-48.0, 242.5),
	Vector2(6.0, 240.0), Vector2(52.0, 245.0), Vector2(98.0, 254.0), Vector2(142.0, 258.0),
]

## Flattened corridors along curved streets: [points (x,z), half width incl. lots, blend]
const CORRIDORS := [
	[KYUKAIDO, 22.0, 8.0],
	[[Vector2(122.0, 4.0), Vector2(168.0, 4.0)], 20.0, 6.0],      # 駅前通り east extension
	[[Vector2(158.0, 8.0), Vector2(104.0, 128.0)], 24.0, 8.0],    # 県道 朝霧停車場線 (diagonal)
]

static func dist_polyline(pts: Array, x: float, z: float) -> float:
	var q := Vector2(x, z)
	var best := INF
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ab := b - a
		var t := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		best = minf(best, q.distance_to(a + ab * t))
	return best

static func pad(x: float, z: float, y: float) -> float:
	for c: Array in CORRIDORS:
		var d0 := dist_polyline(c[0], x, z) - float(c[1])
		if d0 < float(c[2]):
			var t0 := clampf(d0 / float(c[2]), 0.0, 1.0)
			t0 = t0 * t0 * (3.0 - 2.0 * t0)
			y = lerpf(PAD_Y, y, t0)
	for p: Array in PADS:
		var b: float = p[4]
		var dx := maxf(maxf(p[0] - x, x - p[1]), 0.0)
		var dz := maxf(maxf(p[2] - z, z - p[3]), 0.0)
		var d := sqrt(dx * dx + dz * dz)
		if d < b:
			var t := d / b
			t = t * t * (3.0 - 2.0 * t)
			y = lerpf(PAD_Y, y, t)
	return y
