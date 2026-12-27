// 볼풀에 공을 쌓아 game/story/resort/balls.bin 을 만든다. 치수는 Playroom.gd 의 PIT, SHELF, EGG_* 와 BallPit.gd 의 R 과 같아야 한다.
// g++ -O2 -o /tmp/pile tools/story/ball_pile.cpp && /tmp/pile game/story/resort/balls.bin
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <random>
#include <vector>
struct V { float x, y, z; };
const float R = .048f, X0 = 2.4f, X1 = 7.2f, Z0 = .07f, Z1 = 3.72f, SHELF = .2f, LEVEL = .57f;
const float EGG = 5.4f, HALF = .475f, LIP = .54f, FOOT = -.95f;

// 그릇 안쪽으로 밀어 넣는다.
void keep(V &p) {
	bool duct = p.z < Z0 + R && std::fabs(p.x - EGG) < HALF + .02f && p.y < LIP;
	if (duct) {
		if (p.z < Z0) p.x = std::clamp(p.x, EGG - HALF + R, EGG + HALF - R);
		if (p.z < 0 && p.z > -.2f) p.y = std::min(p.y, LIP - R + .03f);
	} else p.z = std::max(p.z, Z0 + R);
	p.x = std::clamp(p.x, X0 + .08f + R, X1 - .08f - R);
	p.z = std::min(p.z, Z1 - .08f - R);
	float ground = p.z < .9f ? .03f : .03f + (SHELF - .03f) * std::min(1.f, (p.z - .9f) / .8f);
	p.y = std::max(p.y, ground + R);
	// 뒤쪽 45도 비탈
	float d = (p.y + p.z - FOOT) * .70711f;
	if (d < R) { p.y += (R - d) * .70711f; p.z += (R - d) * .70711f; }
}

int main(int argc, char **argv) {
	std::mt19937 dice(8);
	std::uniform_real_distribution<float> any(0, 1);
	std::vector<V> p;
	float volume = (X1 - X0 - .16f) * ((Z1 - .08f - 1.7f) * (LEVEL - SHELF) + .8f * (LEVEL - .115f) + (.9f - Z0) * (LEVEL - .03f)) + HALF * 2 * (.95f * LIP + .12f);
	int count = volume * .565f / (4.18879f * R * R * R);
	for (int i = 0; i < count; i++) {
		bool back = any(dice) < .062f;
		if (back) p.push_back({EGG + (any(dice) - .5f) * .8f, .1f + any(dice) * .4f, -.9f * any(dice)});
		else p.push_back({X0 + .1f + any(dice) * (X1 - X0 - .2f), .1f + any(dice) * 1.1f, Z0 + .06f + any(dice) * (Z1 - Z0 - .2f)});
	}
	std::vector<V> old = p;
	const float cell = R * 2.02f;
	const int nx = 5.2f / cell + 2, ny = 2.f / cell + 2, nz = 5.6f / cell + 2;
	std::vector<int> head(nx * ny * nz), next(count);
	auto at = [&](const V &q, int &i, int &j, int &k) {
		i = std::clamp(int((q.x - X0) / cell), 0, nx - 1);
		j = std::clamp(int(q.y / cell), 0, ny - 1);
		k = std::clamp(int((q.z + 1.6f) / cell), 0, nz - 1);
	};
	const int steps = 900;
	for (int s = 0; s < steps; s++) {
		for (int i = 0; i < count; i++) {
			V v{(p[i].x - old[i].x) * .97f, (p[i].y - old[i].y) * .97f - .0012f, (p[i].z - old[i].z) * .97f};
			float n = std::sqrt(v.x * v.x + v.y * v.y + v.z * v.z), top = .02f;
			if (n > top) v = {v.x * top / n, v.y * top / n, v.z * top / n};
			old[i] = p[i];
			p[i] = {p[i].x + v.x, p[i].y + v.y, p[i].z + v.z};
		}
		for (int turn = 0; turn < 6; turn++) {
			std::fill(head.begin(), head.end(), -1);
			for (int i = 0; i < count; i++) {
				int a, b, c; at(p[i], a, b, c);
				int &h = head[(a * ny + b) * nz + c];
				next[i] = h; h = i;
			}
			for (int i = 0; i < count; i++) {
				int a, b, c; at(p[i], a, b, c);
				for (int x = std::max(a - 1, 0); x <= std::min(a + 1, nx - 1); x++)
					for (int y = std::max(b - 1, 0); y <= std::min(b + 1, ny - 1); y++)
						for (int z = std::max(c - 1, 0); z <= std::min(c + 1, nz - 1); z++)
							for (int j = head[(x * ny + y) * nz + z]; j >= 0; j = next[j]) {
								if (j <= i) continue;
								V g{p[i].x - p[j].x, p[i].y - p[j].y, p[i].z - p[j].z};
								float d2 = g.x * g.x + g.y * g.y + g.z * g.z;
								if (d2 >= 4 * R * R || d2 < 1e-10f) continue;
								float d = std::sqrt(d2), f = (2 * R - d) / d * .5f;
								p[i].x += g.x * f; p[i].y += g.y * f; p[i].z += g.z * f;
								p[j].x -= g.x * f; p[j].y -= g.y * f; p[j].z -= g.z * f;
							}
				keep(p[i]);
			}
		}
	}
	FILE *out = std::fopen(argv[1], "wb");
	float top = 0, low = 9; int inside = 0;
	for (auto &q : p) {
		int16_t w[3] = {int16_t(std::lround(q.x / .0004f)), int16_t(std::lround(q.y / .0004f)), int16_t(std::lround(q.z / .0004f))};
		std::fwrite(w, 2, 3, out);
		top = std::max(top, q.y); low = std::min(low, q.y); inside += q.z < 0;
	}
	std::fclose(out);
	std::printf("공 %d개, 가장 높은 공 %.3f, 구멍 안 %d개\n", count, top, inside);
}
