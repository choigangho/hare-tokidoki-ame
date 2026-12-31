// 사람 몸을 이어진 한 덩이로 빚어 찍는다. figure.py 가 덩이 목록을 넘기면 점마다 깊이·면의 방향·덩이 번호·그늘을 돌려준다.
#include <cmath>
#include <algorithm>
#include <vector>
#include <cstdint>
struct V { double x, y, z; };
static inline V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static inline V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
static inline V operator*(V a, double k) { return {a.x * k, a.y * k, a.z * k}; }
static inline double dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline double len(V a) { return std::sqrt(dot(a, a)); }
static double hash(int x, int y) { uint32_t h = x * 374761393u + y * 668265263u; h = (h ^ (h >> 13)) * 1274126177u; return ((h ^ (h >> 16)) & 0xffffff) / double(0xffffff); }
static double noise(double x, double y) {
	int i = (int)std::floor(x), j = (int)std::floor(y); double u = x - i, v = y - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v);
	return (hash(i, j) * (1 - u) + hash(i + 1, j) * u) * (1 - v) + (hash(i, j + 1) * (1 - u) + hash(i + 1, j + 1) * u) * v;
}
// 한 덩이: 0 끝이 둥근 막대, 1 가로로 자르면 타원인 몸통(껍데기일 수도 있다)
struct P { double kind, group, k, mat, cut, amp, freq, seed, ax, ay, az, bx, by, bz, ra, rb, rx, ry, rz, ux, uy, uz, fx, fy, fz, first, count, thick, open0, open1, sx, sy, sz, flat, pleat, bcx, bcy, bcz, br; };
struct Job { const P* p; int n; const double* prof; double c, s; };
// 나기의 머리. 정해진 나기 그림(공유 폴더 x_profile/how/nagi/fig2.js 의 넷째 얼굴)의 모양 식을 그대로 옮겼다. young 은 0 이 그림 그대로, 1 이 턱과 코를 다듬은 것
static double el(V p, V r) { double a = len({p.x / r.x, p.y / r.y, p.z / r.z}), b = len({p.x / r.x / r.x, p.y / r.y / r.y, p.z / r.z / r.z}); return a * (a - 1) / std::max(b, 1e-4); }
static double smin(double a, double b, double k) { double h = std::max(k - std::fabs(a - b), 0.) / k; return std::min(a, b) - h * h * k * .25; }
static double smax(double a, double b, double k) { return -smin(-a, -b, k); }
static double cap_(V p, V a, V b, double r1, double r2) { V pa = p - a, ba = b - a; double t = std::clamp(dot(pa, ba) / dot(ba, ba), 0., 1.); return len(pa - ba * t) - (r1 + (r2 - r1) * t); }
// cut 은 그림보다 턱을 짧게 한 길이(m). 턱이 길고 뭉툭하다는 말씀(2026-12-31)에 아랫얼굴을 새로 잡았다: 귀 밑에서 턱 끝까지 한 번에 모이고 광대가 없다
static double nagi_skin(V q, double cut) {
	V s{std::fabs(q.x), q.y, q.z}; double tip = -.0955 + cut, mid = (tip - .008) * .5;
	double d = el(q - V{0, .028, -.014}, {.0735, .083, .093});
	d = smin(d, el(q - V{0, mid * .62, .012}, {.0580, -mid * 1.28 + .012, .070}), .035);
	d = smin(d, cap_(s, {.0275, mid * .80, .010}, {.0015, tip + .0115, .052}, .0275, .0118), .030);
	d = smax(d, (q.y - (tip - .0095)) * -.885 + (q.z - .056) * -.466, .016);      // 턱 끝에서 귀 밑으로 올라가는 턱선
	V o = s - V{.0325, -.001, .110}; d = smax(d, -(len({o.x / 1.5, o.y, o.z}) - .0190), .030);
	double n = cap_(q, {0, .002, .082}, {0, -.0195, .0965}, .0036, .0050); n = smin(n, len(s - V{.0055, -.0225, .0895}) - .0042, .006); d = smin(d, n, .012);
	double e = el(s - V{.0805, -.006, -.006}, {.0085, .0265, .0180}); e = smax(e, -el(s - V{.0890, -.004, 0}, {.007, .017, .010}), .005); return smin(d, e, .006);
}
static double nagi_hair(V q, double young) {
	static struct Curls { V c[84]; double r[84], bare[84]; Curls() { for (int i = 0; i < 84; i++) { double f = i + .5, y = 1 - 1.25 * f / 84, r_ = std::sqrt(std::max(0., 1 - y * y)), a = f * 2.39996; V n{std::sin(a) * r_, y, std::cos(a) * r_}; c[i] = V{0, .034, -.018} + V{n.x * .083, n.y * .090, n.z * .102}; r[i] = .0165 + .007 * (f * .618 - std::floor(f * .618)); bare[i] = n.z > .52 ? n.y : 9; } } } cu;
	double line = .50 - .13 * young, front = .064 - .010 * young;
	double h = el(q - V{0, .034, -.018}, {.0815, .0885, .101}); h = smin(h, el(q - V{0, -.02, -.05}, {.070, .064, .059}), .03);
	double t = std::clamp((q.z - .055) / -.085, 0., 1.); t = t * t * (3 - 2 * t); h = smax(h, front + (-.05 - front) * t - q.y, .006);
	for (int i = 0; i < 84; i++) if (cu.bare[i] >= line) { double d = len(q - cu.c[i]) - cu.r[i]; if (d < h + .0035) h = smin(h, d, .0035); }
	if (young > .5) { static const double lock[5][3] = {{-.92, .054, .0165}, {-.46, .061, .0185}, {-.02, .056, .0200}, {.42, .064, .0175}, {.88, .055, .0170}};      // 이마로 내려온 굵은 곱슬 다섯
		for (auto& w : lock) { double d = len(q - V{std::sin(w[0]) * .079, w[1], std::cos(w[0]) * .092 - .012}) - w[2]; if (d < h + .004) h = smin(h, d, .004); } }
	return h * .9;
}
static double nagi_wire(V q) {
	V s{std::fabs(q.x), q.y, q.z}; double d = cap_(s, {0, .0015, .1035}, {.0135, 0, .100}, .0012, .0012);
	d = std::min(d, cap_(s, {.0555, .0035, .0915}, {.0735, .0045, .074}, .0014, .0013)); d = std::min(d, cap_(s, {.0735, .0045, .074}, {.0800, .003, -.004}, .0013, .0013)); return std::min(d, len(s - V{.0535, .0035, .0945}) - .0019);
}
static double nagi_lens(V q) {
	V s{std::fabs(q.x), q.y, q.z}; double cx = std::fabs(s.x - .0345) - .0140, cy = std::fabs(s.y + .0035) - .0050, cz = s.z - (.0985 - .20 * std::max(0., s.x - .02));
	double o = std::hypot(std::max(cx, 0.), std::max(cy, 0.)) + std::min(std::max(cx, cy), 0.) - .0075; return std::max(o, std::fabs(cz) - .0010);
}
static double one(const P& p, const double* prof, V q) {
	if (p.kind > 1.5) {
		V r = (q - V{p.ax, p.ay, p.az}) * (1 / p.ra); V l{dot(r, V{p.rx, p.ry, p.rz}), dot(r, V{p.ux, p.uy, p.uz}), dot(r, V{p.fx, p.fy, p.fz})};
		return p.ra * (p.kind < 2.5 ? nagi_skin(l, p.freq) : p.kind < 3.5 ? nagi_hair(l, p.seed) : p.kind < 4.5 ? nagi_wire(l) : nagi_lens(l));
	}
	V a{p.ax, p.ay, p.az}, b{p.bx, p.by, p.bz}; double d;
	if (p.kind < .5) {
		double shrink = 1;
		if (p.flat != 1) { V s{p.sx, p.sy, p.sz}; V r = q - a; q = q + s * (dot(r, s) * (1 / p.flat - 1)); V ab = b - a; b = b + s * (dot(ab, s) * (1 / p.flat - 1)); shrink = std::min(1., p.flat); }
		V ab = b - a, r = q - a; double l2 = dot(ab, ab), t = l2 > 1e-9 ? std::clamp(dot(r, ab) / l2, 0., 1.) : 0;
		V off = r - ab * t; d = (len(off) - (p.ra + (p.rb - p.ra) * t)) * shrink;
		if (p.amp && d < .05) {
			V R{p.rx, p.ry, p.rz}, F{p.fx, p.fy, p.fz}; double ang = std::atan2(dot(off, R), dot(off, F)), L = std::sqrt(l2);
			double w = noise(t * L * p.freq + std::cos(ang) * 1.3 + p.seed, ang * 1.1 + 9 + p.seed * 3.1) - .5; d -= p.amp * w * 2;
		}
		return d;
	}
	V R{p.rx, p.ry, p.rz}, U{p.ux, p.uy, p.uz}, F{p.fx, p.fy, p.fz}; V ab = b - a, r = q - a; double h = dot(ab, U), y = dot(r, U), t = std::clamp(y / h, 0., 1.);
	V c = r - ab * t; double x = dot(c, R), z = dot(c, F);
	const double* f = prof + (int)p.first * 4; int n = (int)p.count, i = 0; while (i < n - 2 && t > f[(i + 1) * 4]) i++;
	double u = std::clamp((t - f[i * 4]) / std::max(1e-6, f[(i + 1) * 4] - f[i * 4]), 0., 1.); if (p.thick == 0) u = u * u * (3 - 2 * u) * .5 + u * .5;
	double rx = f[i * 4 + 1] + (f[i * 4 + 5] - f[i * 4 + 1]) * u, rz = f[i * 4 + 2] + (f[i * 4 + 6] - f[i * 4 + 2]) * u; z -= f[i * 4 + 3] + (f[i * 4 + 7] - f[i * 4 + 3]) * u;
	double ang = std::atan2(x, z), m = std::sqrt(x * x / rx / rx + z * z / rz / rz), g = std::sqrt(x * x / rx / rx / rx / rx + z * z / rz / rz / rz / rz);
	d = g > 1e-6 ? m * (m - 1) / g : -std::min(rx, rz);
	if (p.amp && std::fabs(d) < .06) {
		double w = p.pleat ? (std::sin(ang * p.freq + p.seed + 2.2 * noise(ang * 2 + p.seed, t * 2)) * .5 + noise(ang * 3 + 7, t * 3 + p.seed) - .5) * (p.pleat > 0 ? std::max(0., 1 - t * p.pleat) : 1)
			: (noise(t * p.freq + std::cos(ang * 2) * .9 + p.seed, ang * 1.6 + p.seed * 3) - .5) * 2;
		d -= p.amp * w;
	}
	double cap = std::max(-y, y - h);
	if (p.thick) {
		d = std::fabs(d) - p.thick;
		double o = p.open0 + (p.open1 - p.open0) * t;      // 앞(양수) 또는 뒤(음수)를 이만큼 연다
		if (p.open0 || p.open1) { double e = o >= 0 ? (z > 0 ? o - std::fabs(x) : -1.) : (z < 0 ? -o - std::fabs(x) : -1.); d = std::max(d, e); }
	}
	return cap > 0 ? (d > 0 ? std::sqrt(d * d + cap * cap) : cap) : std::max(d, cap);
}
static double all(const Job& j, V q, int* mat) {
	double best = 1e3, cur = 1e3; int bm = 0, cm = 0, group = -1;
	for (int i = 0; i < j.n; i++) {
		const P& p = j.p[i];
		if ((int)p.group != group) { if (cur < best) { best = cur; bm = cm; } cur = 1e3; group = (int)p.group; }
		double far = len(q - V{p.bcx, p.bcy, p.bcz}) - p.br;
		if (p.cut) { if (far > .03) continue; double d = -one(p, j.prof, q); double h = std::max(p.k - std::fabs(d - cur), 0.) / p.k; if (d > cur) cm = i; cur = std::max(cur, d) + h * h * p.k * .25; continue; }
		if (far > std::min(cur + p.k, best)) { if (far < cur) { cur = std::max(far, .012); cm = i; } continue; }
		double d = one(p, j.prof, q);
		if (p.k > 0 && cur < 900) { double h = std::max(p.k - std::fabs(d - cur), 0.) / p.k; if (d < cur) cm = i; cur = std::min(cur, d) - h * h * p.k * .25; }
		else if (d < cur) { cur = d; cm = i; }
	}
	if (cur < best) { best = cur; bm = cm; }
	if (mat) *mat = bm;
	return best;
}
extern "C" void shoot(const double* prims, int n, const double* prof, double yaw, int W, int H, int FOOT, double PPM, const double* sun, double* oz, double* on, int32_t* om, double* os) {
	Job j{(const P*)prims, n, prof, std::cos(yaw), std::sin(yaw)}; double c = j.c, s = j.s;
	auto back = [&](double X, double Y, double Z) { return V{X * c - Z * s, Y, X * s + Z * c}; };
	V L = back(sun[0], sun[1], sun[2]);
	std::vector<P> near_; std::vector<int> id; near_.reserve(n); id.reserve(n);      // 이 점의 시선 곁에 있는 덩이만
	for (int v = 0; v < H; v++) for (int u = 0; u < W; u++) {
		int o = v * W + u; om[o] = -1; oz[o] = -9; double X = (u + .5 - W / 2.) / PPM, Y = (H - FOOT - v - .5) / PPM;
		near_.clear(); id.clear();
		bool any = false; double top = -9, low = 9;
		for (int i = 0; i < n; i++) { const P& p = j.p[i]; double cx = p.bcx * c + p.bcz * s, cz = -p.bcx * s + p.bcz * c, dd = (X - cx) * (X - cx) + (Y - p.bcy) * (Y - p.bcy), r2 = p.br * p.br - dd, wide = p.br + .05; if (dd < wide * wide) { near_.push_back(p); id.push_back(i); } if (p.cut) continue; if (r2 > 0) { any = true; double r = std::sqrt(r2); top = std::max(top, cz + r); low = std::min(low, cz - r); } }
		if (!any) continue;
		Job jn{near_.data(), (int)near_.size(), prof, c, s}; double z = top + .001; int m = 0; bool hit = false;
		for (int k = 0; k < 90 && z > low; k++) { double d = all(jn, back(X, Y, z), &m); if (d < .0012) { hit = true; m = id[m]; break; } z -= std::max(d * .62, .0008); }
		if (!hit) continue;
		V q = back(X, Y, z); double e = .0035; V g{0, 0, 0}; V k4[4] = {{1, -1, -1}, {-1, -1, 1}, {-1, 1, -1}, {1, 1, 1}};
		for (V k : k4) g = g + k * all(jn, q + k * e, nullptr);
		double l = len(g) + 1e-9; g = g * (1 / l);
		double ao = 0; for (int i = 1; i <= 4; i++) { double h = i * .016; ao += std::max(0., h - all(j, q + g * h, nullptr)) / h * (.5 - i * .08); }
		double sh = 1, t = .02; for (int i = 0; i < 14 && t < .45; i++) { double d = all(j, q + g * .006 + L * t, nullptr); sh = std::min(sh, 9 * d / t); if (sh < 0) break; t += std::clamp(d, .012, .06); }
		oz[o] = z; om[o] = m; on[o * 3] = g.x * c + g.z * s; on[o * 3 + 1] = g.y; on[o * 3 + 2] = -g.x * s + g.z * c; os[o] = -.42 * ao - .20 * (1 - std::clamp(sh, 0., 1.));
	}
}
