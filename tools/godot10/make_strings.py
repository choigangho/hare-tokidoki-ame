"""화면에 나오는 한국어 원문을 모아 번역 표 game10/i18n/strings.csv(keys, ko, ja, en)를 만듦/갱신.

    python3 tools/godot10/make_strings.py

- 키 = "S_" + md5(원문) 앞 8자 → 게임은 U.L(원문) 으로 찾음(원문이 그대로면 단계를 넣고 빼도 번역이 안 깨짐).
- 원문: 장면표(ue/Asagiri/Story/story.json)의 대사·누가·문자·카드·목표·안내·자리 이름·노트·장 제목,
  game10/ 아래 .gd 의 한글 문자열(로그·주석 줄은 뺌).
- 이미 있는 표의 ja·en 은 그대로 둠. 원문이 바뀌어 안 쓰는 줄은 _unused 칸에 표시만(지우지 않음).
- 번역가에게 줄 땐 이 csv 를 그대로(스프레드시트로 열림). _where 칸은 어디서 나오는지(게임은 _ 칸을 무시).
"""
import csv, hashlib, io, json, os, re, glob

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "game10/i18n/strings.csv")
STORY = os.path.join(ROOT, "ue/Asagiri/Story/story.json")
HANGUL = re.compile(r"[가-힣]")

# 코드 쪽 짧은 글은 여기서 바로 옮겨 둠(장면표 대사는 번역가 몫으로 비워 둠)
CODE_TR = {
    "노트": ("ノート", "Notebook"),
    "Tab  닫기": ("Tab  閉じる", "Tab  Close"),
    "현상 중": ("現像中", "Developing"),
    "— 끝 —": ("— 終 —", "— The End —"),
    "Esc  나가기": ("Esc  終了", "Esc  Quit"),
    "F  찍기": ("F  撮る", "F  Take photo"),
    "노트의 구도를 찾아 보기": ("ノートの構図を探す", "Find the framing from the notebook"),
    "노트의 구도와 다르다": ("ノートの構図と違う", "That's not the framing in the notebook"),
    "화질: %s   (F5 가벼움 · F6 보통 · F7 높음)": ("画質: %s   (F5 軽め · F6 標準 · F7 高)", "Quality: %s   (F5 Low · F6 Medium · F7 High)"),
    "가벼움": ("軽め", "Low"), "보통": ("標準", "Medium"), "높음": ("高", "High"),
    "R  막혔으면 길 앞으로 건너뛰기": ("R  詰まったら少し先へ", "R  Stuck? Skip ahead"),
}


def key(ko):
    return "S_" + hashlib.md5(ko.encode("utf-8")).hexdigest()[:8]


def story_strings():
    out = []
    if not os.path.exists(STORY):
        return out
    d = json.load(open(STORY, encoding="utf-8"))
    def add(s, where):
        if isinstance(s, str) and s.strip() and HANGUL.search(s): out.append((s, where))
    for c in d.get("chapters", []):
        cid = c.get("id", "")
        add(c.get("title"), cid + " 제목"); add(c.get("sub"), cid + " 부제")
        for i, st in enumerate(c.get("steps", [])):
            w = "%s.%d %s" % (cid, i, st.get("t", ""))
            for k in ("who", "text", "obj", "prompt", "caption", "note"):
                add(st.get(k), w)
            for ln in st.get("lines", []) or []:
                add(ln, w)
        for wp in c.get("warps", []) or []:
            for ln in wp.get("lines", []) or []:
                add(ln[0], cid + " 넘김"); add(ln[1], cid + " 넘김")
    return out


def code_strings():
    out = []
    for f in sorted(glob.glob(os.path.join(ROOT, "game10/**/*.gd"), recursive=True)):
        if "/data/" in f: continue
        rel = os.path.relpath(f, ROOT)
        for n, line in enumerate(open(f, encoding="utf-8"), 1):
            t = line.strip()
            if t.startswith("#") or "print(" in t or "push_warning(" in t or "push_error(" in t or "[asa]" in t:
                continue
            for m in re.finditer(r'"((?:[^"\\]|\\.)*)"', line.split(" #")[0]):
                s = m.group(1)
                if HANGUL.search(s) and not s.startswith("장 %d"):
                    out.append((s, "%s:%d" % (rel, n)))
    return out


def main():
    old = {}
    if os.path.exists(OUT):
        for r in csv.DictReader(open(OUT, encoding="utf-8")):
            old[r["keys"]] = r
    rows = {}
    for s, where in code_strings() + story_strings():
        k = key(s)
        if k in rows:
            continue
        o = old.get(k, {})
        ja, en = CODE_TR.get(s, ("", ""))
        rows[k] = {"keys": k, "ko": s, "ja": o.get("ja") or ja, "en": o.get("en") or en, "_where": where, "_unused": ""}
    for k, o in old.items():
        if k not in rows:
            o = dict(o); o["_unused"] = "1"; rows[k] = o
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    buf = io.StringIO()
    w = csv.DictWriter(buf, fieldnames=["keys", "ko", "ja", "en", "_where", "_unused"], lineterminator="\n")
    w.writeheader()
    for r in rows.values():
        w.writerow({k: r.get(k, "") for k in w.fieldnames})
    open(OUT, "w", encoding="utf-8").write(buf.getvalue())
    n = len(rows); ja = sum(1 for r in rows.values() if r.get("ja")); en = sum(1 for r in rows.values() if r.get("en"))
    print("[strings] %d 줄 (ja %d, en %d) → %s" % (n, ja, en, os.path.relpath(OUT, ROOT)))


if __name__ == "__main__":
    main()
