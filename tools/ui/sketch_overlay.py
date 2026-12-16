#!/usr/bin/env python3
"""노트 구도 스케치(파인더 겹침 그림) 만들기.

시오리 노트에는 칸마다 연필로 쓱쓱 그린 작은 구도 그림이 있다는 설정(2026 필름은 끝 장까지 현상 안 됨 →
겹쳐 볼 '옛 사진'은 없고, 대신 그녀가 그 자리에서 그린 연필 구도). 게임에선 파인더 안에 흐리게 겹쳐
플레이어가 같은 자리·높이·방향을 찾게 함.

손으로 그리지 않고 결정적으로: 그 구도로 찍은 장면 그림(맥 에디터에서 정답 자세로 한 장) → 큰 윤곽선만 골라
→ 선을 조금 떨리게·끊기게·두 번 긋게 → 투명 PNG(흰 연필선). 같은 입력이면 같은 출력.

  python3 tools/ui/sketch_overlay.py 장면.png 출력.png [--seed 24] [--keep 0.10]
  → game/modules/story/ui/textures/shots/overlay_<칸>.png 로 두고 story.json photo 단계에 "overlay": "shots/overlay_24.png"
"""
import argparse
import cv2
import numpy as np


def sketch(img_bgr, seed=0, keep=0.16, W=1393, H=929):
    rng = np.random.default_rng(seed)
    h, w = img_bgr.shape[:2]
    # SLR 파인더 창(화면 높이 86 %, 3:2, 가운데 — finder_pp.hlsl 과 같음) 안쪽만
    fh = 0.86 * h; fw = fh * 1.5
    x0, y0 = int((w - fw) / 2), int((h - fh) / 2)
    x1, y1 = int((w + fw) / 2), int((h + fh) / 2)
    crop = cv2.resize(img_bgr[y0:y1, x0:x1], (W, H), interpolation=cv2.INTER_AREA)
    g = cv2.cvtColor(crop, cv2.COLOR_BGR2GRAY)
    g = cv2.bilateralFilter(g, 9, 60, 9)
    g = cv2.GaussianBlur(g, (0, 0), 2.2)          # 잔무늬(이끼·나뭇결) 지움 → 큰 형태만
    e = cv2.Canny(g, 22, 70)
    # 짧은 선 버리고 긴 윤곽만
    cnts, _ = cv2.findContours(e, cv2.RETR_LIST, cv2.CHAIN_APPROX_NONE)
    cnts = [c for c in cnts if cv2.arcLength(c, False) > max(W, H) * keep]
    out = np.zeros((H, W), np.float32)
    for c in cnts:
        pts = c[:, 0, :].astype(np.float32)
        if len(pts) < 8:
            continue
        # 단순화(연필은 곧게 긋는다) 후 두 번 긋기
        ap = cv2.approxPolyDP(pts.reshape(-1, 1, 2), 3.5, False)[:, 0, :].astype(np.float32)
        for k in range(2):
            j = ap + rng.normal(0, 1.4 + k * 0.8, ap.shape).astype(np.float32)
            j += rng.normal(0, 2.0, (1, 2)).astype(np.float32)   # 획 전체 살짝 어긋남
            for a, b in zip(j[:-1], j[1:]):
                if rng.random() < 0.07:      # 군데군데 끊김
                    continue
                cv2.line(out, tuple(np.round(a).astype(int)), tuple(np.round(b).astype(int)),
                         float(0.55 if k == 0 else 0.35), 2 if k == 0 else 1, cv2.LINE_AA)
    # 흑연 결(종이 결 따라 끊기는 느낌)
    grain = rng.random((H, W)).astype(np.float32)
    grain = cv2.GaussianBlur(grain, (0, 0), 0.8)
    a = np.clip(out * (0.55 + 0.9 * grain), 0, 1)
    rgba = np.zeros((H, W, 4), np.uint8)
    rgba[..., :3] = (255, 246, 228)
    rgba[..., 3] = (a * 255).astype(np.uint8)
    return rgba


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src"); ap.add_argument("out")
    ap.add_argument("--seed", type=int, default=0)
    ap.add_argument("--keep", type=float, default=0.16)
    a = ap.parse_args()
    img = cv2.imread(a.src, cv2.IMREAD_COLOR)
    cv2.imwrite(a.out, sketch(img, a.seed, a.keep))
    print("WROTE", a.out)


if __name__ == "__main__":
    main()
