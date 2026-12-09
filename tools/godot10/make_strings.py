"""화면에 나오는 글을 모아 번역 표 game10/i18n/strings.csv(keys, ko, ja, en)를 만듦/갱신.

    python3 tools/godot10/make_strings.py

- 키는 **고정 id**(원문을 고쳐도 번역이 안 날아감):
  - 장면표(game10/data/story/story.json = tools/ue/make_story.py 가 docs/story/scenes_v10.json 에서 만듦, make_story.py 가 붙인 "k"): STORY_<k>_<칸>(text·obj·prompt·caption·note),
    카드 줄 STORY_<k>_lines_<n>, 장 STORY_<장 id>_title/_sub/_date, 말하는 이 WHO_<wk>.
  - 코드: game10/ 아래 .gd 의 U.T("HUD_…", "한국어") 를 그대로 읽음.
- 이미 있는 표의 ja·en 은 키로 이어 받음. 원문(ko)이 바뀐 줄은 _changed=1(번역 다시 볼 것), 안 쓰는 키는 _unused=1(지우지 않음).
- 대사 번역(ja·en)은 아직 비워 둠. 코드 짧은 글(HUD_*)만 CODE_TR 로 채움.
- _where 칸은 어디서 나오는지(게임은 _ 로 시작하는 칸을 무시).
"""
import csv, io, json, os, re, glob

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "game10/i18n/strings.csv")
STORY = os.path.join(ROOT, "game10/data/story/story.json")
FIELDS = ("text", "obj", "prompt", "caption", "note")

CODE_TR = {
    "HUD_NOTE": ("ノート", "Notebook"),
    "HUD_NOTE_CLOSE": ("Tab  閉じる", "Tab  Close"),
    "HUD_DEVELOPING": ("現像中", "Developing"),
    "HUD_END": ("— 終 —", "— The End —"),
    "HUD_END_QUIT": ("Esc  終了", "Esc  Quit"),
    "HUD_SHOOT": ("F  撮る", "F  Take photo"),
    "HUD_FIND_FRAME": ("ノートの構図を探す", "Find the framing from the notebook"),
    "HUD_WRONG_FRAME": ("ノートの構図と違う", "That's not the framing in the notebook"),
    "HUD_QUALITY": ("画質: %s   (F5 軽め · F6 標準 · F7 高)", "Quality: %s   (F5 Low · F6 Medium · F7 High)"),
    "HUD_Q_LOW": ("軽め", "Low"), "HUD_Q_MID": ("標準", "Medium"), "HUD_Q_HIGH": ("高", "High"),
    "HUD_STUCK": ("R  詰まったら少し先へ", "R  Stuck? Skip ahead"),
}


def code_rows():
    out = []
    pat = re.compile(r'U\.T\("([A-Za-z0-9_]+)",\s*"((?:[^"\\]|\\.)*)"\)')
    for f in sorted(glob.glob(os.path.join(ROOT, "game10/**/*.gd"), recursive=True)):
        if "/data/" in f: continue
        rel = os.path.relpath(f, ROOT)
        for n, line in enumerate(open(f, encoding="utf-8"), 1):
            for m in pat.finditer(line):
                out.append((m.group(1), m.group(2).encode().decode("unicode_escape").encode("latin-1").decode("utf-8"), "%s:%d" % (rel, n)))
    return out


def story_rows():
    out = []
    if not os.path.exists(STORY):
        return out
    d = json.load(open(STORY, encoding="utf-8"))
    def add(k, s, where):
        if isinstance(s, str) and s.strip(): out.append((k, s, where))
    for c in d.get("chapters", []):
        cid = c.get("id", "")
        for f in ("title", "sub", "date"):
            add("STORY_%s_%s" % (cid, f), c.get(f), cid)
        for i, st in enumerate(c.get("steps", [])):
            w = "%s.%d %s" % (cid, i, st.get("t", ""))
            if st.get("wk"):
                add("WHO_" + st["wk"], st.get("who"), w)
            if not st.get("k"):
                continue
            for f in FIELDS:
                add("STORY_%s_%s" % (st["k"], f), st.get(f), w)
            for j, ln in enumerate(st.get("lines", []) or []):
                add("STORY_%s_lines_%d" % (st["k"], j), ln, w)
    return out


def main():
    old = {}
    if os.path.exists(OUT):
        for r in csv.DictReader(open(OUT, encoding="utf-8")):
            old[r["keys"]] = r
    rows, clash = {}, []
    for k, s, where in code_rows() + story_rows():
        if k in rows:
            if rows[k]["ko"] != s: clash.append(k)
            continue
        o = old.get(k, {})
        ja, en = CODE_TR.get(k, ("", ""))
        if o and o.get("ko") != s:
            changed = "1" if (o.get("ja") or o.get("en")) else ""
        else:
            changed = o.get("_changed", "")
        rows[k] = {"keys": k, "ko": s, "ja": o.get("ja") or ja, "en": o.get("en") or en, "_where": where, "_changed": changed, "_unused": ""}
    for k, o in old.items():
        if k not in rows and not k.startswith("S_"):        # 옛 해시 키(S_…)는 버림
            o = dict(o); o["_unused"] = "1"; rows[k] = o
    buf = io.StringIO()
    w = csv.DictWriter(buf, fieldnames=["keys", "ko", "ja", "en", "_where", "_changed", "_unused"], lineterminator="\n")
    w.writeheader()
    for r in rows.values():
        w.writerow({k: r.get(k, "") for k in w.fieldnames})
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, "w", encoding="utf-8").write(buf.getvalue())
    n = len(rows); ja = sum(1 for r in rows.values() if r.get("ja")); en = sum(1 for r in rows.values() if r.get("en"))
    print("[strings] %d 줄 (ja %d, en %d) → %s" % (n, ja, en, os.path.relpath(OUT, ROOT)))
    if clash:
        print("[strings] 같은 키에 다른 글:", ", ".join(sorted(set(clash))))


if __name__ == "__main__":
    main()
