"""시오리 VRoid 치마(Bottoms) 그림을 JK 교복 체크 무늬로 새로 만듦(2026-12-12 사용자: VRoid 옷 + JK 무늬).
무늬 출처: Sketchfab "Jk School Uniform"(Style3D CG, CC BY 4.0) 그림의 큰 체크 칸 한 주기(616 px 정사각).

    python3 tools/chars/make_jk_skirt.py <JK uniform_1001_baseColor.png> <나갈 png> [체크 한 칸 m]

VRoid 치마 UV: u = 허리 둘레 한 바퀴, v = 위→아래. 주름 쪽은 u 1 칸 ≈ 1.1 m, v 1 칸 ≈ 0.6 m(tools 로 잰 값).
"""
import sys
import numpy as np
from PIL import Image

src, out = sys.argv[1:3]
C = float(sys.argv[3]) if len(sys.argv) > 3 else 0.10          # 체크 한 칸(m)
W, H = 2048, 1024
A = np.asarray(Image.open(src).convert("RGB")).astype(np.float32)
T = A[40:656, 40:656]                                            # 체크 한 주기
Ru = round(1.1 / C); Rv = 0.6 / C                                # 둘레는 정수 번 반복(이음매 없게)
u = (np.arange(W) + 0.5) / W; v = (np.arange(H) + 0.5) / H
tx = ((u * Ru * 616).astype(int) % 616)[None, :].repeat(H, 0)
ty = ((v * Rv * 616).astype(int) % 616)[:, None].repeat(W, 1)
img = T[ty, tx]
Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(out, optimize=True)
print("→", out, "둘레 %d 칸, 길이 1 v 당 %.1f 칸" % (Ru, Rv))
