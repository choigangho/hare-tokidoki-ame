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
// 나기의 머리. 정해진 나기 그림(공유 폴더 x_profile/how/nagi/fig2.js 의 넷째 얼굴)의 모양 식을 그대로 옮겼다.
static double el(V p, V r) { double a = len({p.x / r.x, p.y / r.y, p.z / r.z}), b = len({p.x / r.x / r.x, p.y / r.y / r.y, p.z / r.z / r.z}); return a * (a - 1) / std::max(b, 1e-4); }
static double smin(double a, double b, double k) { double h = std::max(k - std::fabs(a - b), 0.) / k; return std::min(a, b) - h * h * k * .25; }
static double smax(double a, double b, double k) { return -smin(-a, -b, k); }
static double cap_(V p, V a, V b, double r1, double r2) { V pa = p - a, ba = b - a; double t = std::clamp(dot(pa, ba) / dot(ba, ba), 0., 1.); return len(pa - ba * t) - (r1 + (r2 - r1) * t); }
static double face_light = -.725;
extern "C" void nagi_light(double a) { face_light = a; }
static double slim = 1;      // 얼굴이 갸름한 정도. 0 이면 처음 그림, 2 면 가장 마름
extern "C" void nagi_slim(double a) { slim = a; }
static double nagi_skin(V q) {
	V s{std::fabs(q.x), q.y, q.z}; const double k = slim, jw = .96 - .085 * k, lo = -.002 - .0035 * k, ch = 1.1, ck = 1.15 - .15 * k, nl = -.002, nz = .003, nr = 1.42 - .10 * k, ear = 1.25 - .10 * k;
	double d = el(q - V{0, .028, -.014}, {.074, .083, .093}); d = smin(d, el(q - V{0, -.028 - lo * .5, .020}, {.058 * jw, .068 + lo * .5, .062}), .04);
	d = smin(d, cap_(s, {.046 * jw, -.046, .002}, {.0035 * ch, -.092 - lo, .056}, .018 - .0014 * k, .0165 - .0014 * k), .04);
	d = smin(d, el(s - V{.038 - .002 * k, -.024 + .004 * k, .050}, V{.026, .026, .024} * ck), .03);
	V o = s - V{.0315, 0, .108}; d = smax(d, -(len({o.x / 1.35, o.y, o.z}) - .0190), .025);
	double n = cap_(q, {0, .004, .083}, {0, -.024 - nl, .0985 + nz}, .0046, .0066 * nr); n = smin(n, len(s - V{.0072 * nr, -.027 - nl, .090}) - .0056 * nr, .007); d = smin(d, n, .010);
	double e = el(s - V{.076 + .006 * ear, -.002, -.006}, {.0085, .030 * (.6 + .4 * ear), .0195}); e = smax(e, -el(s - V{.0845 + .006 * ear, 0, 0}, {.007, .019 * ear, .011}), .005); return smin(d, e, .006);
}
// 정수리에서 내려오는 곱슬 84 개는 그 그림 그대로. 그 아래 목덜미는 곱슬 없이 짧고 가지런한 머리(결은 figure.py 가 칠한다). 귀 뒤를 꽉 채우고 내려가며 얇아져 목 살 속으로 들어간다(끝이 떠 보이지 않게)
struct Curl { V c, n; double r, id; };
static V nape(double y) {      // 높이마다 목덜미 머리의 반너비, 뒤끝, 앞 머리선
	static const double t[7][4] = {{.030, .0755, -.110, -.022}, {.004, .0730, -.1060, -.024}, {-.018, .0665, -.0960, -.027}, {-.036, .0585, -.0840, -.031}, {-.052, .0520, -.0725, -.037}, {-.066, .0455, -.0610, -.043}, {-.085, .0350, -.0480, -.046}};
	int i = 0; while (i < 5 && y < t[i + 1][0]) i++; double u = std::clamp((t[i][0] - y) / (t[i][0] - t[i + 1][0]), 0., 1.); auto m = [&](int k) { return t[i][k] + (t[i + 1][k] - t[i][k]) * u; }; return {m(1), m(2), m(3)};
}
static const std::vector<Curl>& curls() {
	static const std::vector<Curl> all = [] { std::vector<Curl> o;
		auto put = [&](V n, double r, double id) { V c = V{0, .034, -.018} + V{n.x * .083, n.y * .090, n.z * .102}; double ax = std::fabs(c.x);
			if (n.z > .52 && n.y < .50) return; if (ax > .052 && c.y - r < .012 && c.z > -.046 && c.z < .040) return; o.push_back({c, n, r, id}); };
		for (int i = 0; i < 84; i++) { double f = i + .5, y = 1 - 1.25 * f / 84, r = std::sqrt(std::max(0., 1 - y * y)), a = f * 2.39996; put({std::sin(a) * r, y, std::cos(a) * r}, .0165 + .007 * (f * .618 - std::floor(f * .618)), f); }
		const double bang[9][4] = {{-.049, .076, .057, .0165}, {-.034, .069, .0745, .0190}, {-.0135, .083, .083, .0165}, {.004, .0705, .0850, .0195}, {.0245, .083, .0795, .0160}, {.039, .070, .0700, .0185}, {.055, .076, .050, .0150}, {.013, .100, .0720, .0175}, {-.019, .101, .0700, .0175}};      // 이마로 내려온 앞머리 곱슬
		for (int i = 0; i < 9; i++) { V c{bang[i][0], bang[i][1], bang[i][2]}, n = c - V{0, .050, -.018}; n = n * (1 / len(n)); o.push_back({c, n, bang[i][3], 90. + i * 1.7}); }
		return o; }(); return all;
}
static double nagi_hair(V q) {
	const double front = .070;
	double h = el(q - V{0, .034, -.018}, {.0815, .0885, .101});
	double t = std::clamp((q.z - .055) / -.085, 0., 1.); t = t * t * (3 - 2 * t); h = smax(h, front + (.012 - front) * t - q.y, .012);
	if (q.y < .06 && q.z < .02) { V e = nape(q.y); double a = q.x / e.x, rz = -.030 - e.y, b = (q.z + .030) / rz, m = std::hypot(a, b), g = std::hypot(a / e.x, b / rz); double d = (g > 1e-6 ? m * (m - 1) / g : -.05) * .85; d = std::max(std::max(d, q.y - .034), -.112 - q.y); d -= .0005 * std::sin(std::atan2(q.x, -.030 - q.z) * 34 + 2.2 * std::sin(q.y * 70)); d = smax(d, -.066 + .45 * std::max(0., std::fabs(q.x) - .020) - q.y, .006); d = smax(d, q.z - e.z, .008); h = smin(h, d, .012); }
	for (const Curl& k : curls()) { double d = len(q - k.c) - k.r; if (d < h + .0035) h = smin(h, d, .0035); }
	return h * .9;
}
extern "C" int nagi_curls(double* out) { int n = 0; for (const Curl& k : curls()) { double v[8] = {k.c.x, k.c.y, k.c.z, k.n.x, k.n.y, k.n.z, k.r, k.id}; std::copy(v, v + 8, out + 8 * n++); } return n; }
static double nagi_wire(V q) {
	V s{std::fabs(q.x), q.y, q.z}; double d = cap_(s, {0, .0015, .1005}, {.0135, 0, .096}, .0012, .0012);
	d = std::min(d, cap_(s, {.0555, .0035, .0875}, {.0735, .0045, .072}, .0014, .0013)); d = std::min(d, cap_(s, {.0735, .0045, .072}, {.0800, .003, -.004}, .0013, .0013)); return std::min(d, len(s - V{.0535, .0035, .0905}) - .0019);
}
static double nagi_lens(V q) {
	V s{std::fabs(q.x), q.y, q.z}; double cx = std::fabs(s.x - .0345) - .0140, cy = std::fabs(s.y + .0035) - .0050, cz = s.z - (.0945 - .20 * std::max(0., s.x - .02));
	double o = std::hypot(std::max(cx, 0.), std::max(cy, 0.)) + std::min(std::max(cx, cy), 0.) - .0075; return std::max(o, std::fabs(cz) - .0010);
}
static double one(const P& p, const double* prof, V q) {
	if (p.kind > 1.5) {
		V r = (q - V{p.ax, p.ay, p.az}) * (1 / p.ra); V l{dot(r, V{p.rx, p.ry, p.rz}), dot(r, V{p.ux, p.uy, p.uz}), dot(r, V{p.fx, p.fy, p.fz})};
		return p.ra * (p.kind < 2.5 ? nagi_skin(l) : p.kind < 3.5 ? nagi_hair(l) : p.kind < 4.5 ? nagi_wire(l) : nagi_lens(l));
	}
	V a{p.ax, p.ay, p.az}, b{p.bx, p.by, p.bz}; double d;
	if (p.kind < .5) {
		double shrink = 1;
		if (p.flat != 1) { V s{p.sx, p.sy, p.sz}; V r = q - a; q = q + s * (dot(r, s) * (1 / p.flat - 1)); V ab = b - a; b = b + s * (dot(ab, s) * (1 / p.flat - 1)); shrink = std::min(1., p.flat); }
		V ab = b - a, r = q - a; double l2 = dot(ab, ab), t = l2 > 1e-9 ? std::clamp(dot(r, ab) / l2, 0., 1.) : 0;
		V off = r - ab * t; d = (len(off) - (p.ra + (p.rb - p.ra) * t)) * shrink;
		if (p.amp && d < .05) {
			V R{p.rx, p.ry, p.rz}, F{p.fx, p.fy, p.fz}; double ang = std::atan2(dot(off, R), dot(off, F)), L = std::sqrt(l2);
			double w = noise(t * L * p.freq + std::cos(ang) * 1.3 + p.seed, std::sin(ang) * 1.5 + 9 + p.seed * 3.1) - .5; d -= p.amp * w * 2;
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
		double w = p.pleat ? (std::sin(ang * p.freq + p.seed + 2.2 * noise(std::cos(ang) * 2 + p.seed, std::sin(ang) * 2 + t * 2)) * .5 + noise(std::cos(ang) * 3 + 7, std::sin(ang) * 3 + t * 3 + p.seed) - .5) * (p.pleat > 0 ? std::max(0., 1 - t * p.pleat) : 1)
			: (noise(t * p.freq + std::cos(ang) * 1.6 + p.seed, std::sin(ang) * 1.8 + p.seed * 3) - .5) * 2;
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
static const char* shown = nullptr;      // 몸, 머리, 팔을 따로 찍을 때 보일 덩이. 가려진 덩이도 그늘은 드리운다
extern "C" void only(const char* a) { shown = a; }
extern "C" void shoot(const double* prims, int n, const double* prof, double yaw, int W, int H, int FOOT, double PPM, const double* sun, double* oz, double* on, int32_t* om, double* os) {
	Job j{(const P*)prims, n, prof, std::cos(yaw), std::sin(yaw)}; double c = j.c, s = j.s;
	auto back = [&](double X, double Y, double Z) { return V{X * c - Z * s, Y, X * s + Z * c}; };
	V L = back(sun[0], sun[1], sun[2]);
	std::vector<P> bare_; for (int i = 0; i < n; i++) if (j.p[i].kind < 3.5) bare_.push_back(j.p[i]);      // 안경이 얼굴에 드리우는 그늘은 뺀다
	Job jbare{bare_.data(), (int)bare_.size(), prof, j.c, j.s};
	std::vector<P> near_; std::vector<int> id; near_.reserve(n); id.reserve(n);      // 이 점의 시선 곁에 있는 덩이만
	for (int v = 0; v < H; v++) for (int u = 0; u < W; u++) {
		int o = v * W + u; om[o] = -1; oz[o] = -9; double X = (u + .5 - W / 2.) / PPM, Y = (H - FOOT - v - .5) / PPM;
		near_.clear(); id.clear();
		bool any = false; double top = -9, low = 9;
		for (int i = 0; i < n; i++) { if (shown && !shown[i]) continue; const P& p = j.p[i]; double cx = p.bcx * c + p.bcz * s, cz = -p.bcx * s + p.bcz * c, dd = (X - cx) * (X - cx) + (Y - p.bcy) * (Y - p.bcy), r2 = p.br * p.br - dd, wide = p.br + .05; if (dd < wide * wide) { near_.push_back(p); id.push_back(i); } if (p.cut) continue; if (r2 > 0) { any = true; double r = std::sqrt(r2); top = std::max(top, cz + r); low = std::min(low, cz - r); } }
		if (!any) continue;
		Job jn{near_.data(), (int)near_.size(), prof, c, s}; double z = top + .001; int m = 0; bool hit = false;
		for (int k = 0; k < 90 && z > low; k++) { double d = all(jn, back(X, Y, z), &m); if (d < .0012) { hit = true; m = id[m]; break; } z -= std::max(d * .62, .0008); }
		if (!hit) continue;
		V q = back(X, Y, z); double e = .0035; V g{0, 0, 0}; V k4[4] = {{1, -1, -1}, {-1, -1, 1}, {-1, 1, -1}, {1, 1, 1}};
		for (V k : k4) g = g + k * all(jn, q + k * e, nullptr);
		double l = len(g) + 1e-9; g = g * (1 / l);
		double ao = 0; for (int i = 1; i <= 4; i++) { double h = i * .016; ao += std::max(0., h - all(j, q + g * h, nullptr)) / h * (.5 - i * .08); }
		double sh = 1, t = .02; for (int i = 0; i < 14 && t < .45; i++) { double d = all(j, q + g * .006 + L * t, nullptr); sh = std::min(sh, 9 * d / t); if (sh < 0) break; t += std::clamp(d, .012, .06); }
		if (((const P*)prims)[m].kind > 1.5 || ((const P*)prims)[m].seed == 77) {      // 나기의 머리는 그늘을 셈하는 식도 그 그림(gl.js)의 것. 10 을 더해 따로 알린다
			const Job& jg = jbare; V l0 = back(std::sin(face_light) * .801, .599, std::cos(face_light) * .801); double dif = dot(g, l0), s1 = 1, tt = .015; for (int i = 0; i < 34 && tt < 1; i++) { double h = all(jg, q + g * .004 + l0 * tt, nullptr); s1 = std::min(s1, 9 * h / tt); tt += std::clamp(h, .006, .06); if (h < .0005) break; }
			s1 = std::clamp(s1, 0., 1.); double a1 = 0; for (int i = 1; i <= 4; i++) { double h = .0096 * i * i; a1 += std::max(0., h - all(jg, q + g * h, nullptr)) / h * .3; } a1 = std::clamp(1 - a1, 0., 1.);
			double w = std::clamp(dif * .62 + .38, 0., 1.); oz[o] = z; om[o] = m; on[o * 3] = g.x * c + g.z * s; on[o * 3 + 1] = g.y; on[o * 3 + 2] = -g.x * s + g.z * c; os[o] = 10 + (.16 + .84 * w * (.52 + .48 * s1)) * (.55 + .45 * a1); continue;
		}
		oz[o] = z; om[o] = m; on[o * 3] = g.x * c + g.z * s; on[o * 3 + 1] = g.y; on[o * 3 + 2] = -g.x * s + g.z * c; os[o] = -.42 * ao - .20 * (1 - std::clamp(sh, 0., 1.));
	}
}
