# 3D 재질 텍스처 가져오기 설정을 바로잡음: VRAM 압축 + 밉맵(먼 거리용 작은 사본) + 법선 맵 표시.
# Godot은 첫 3D 사용 때에만 이걸 자동으로 바꾸는데, 머리 없는(--headless) 가져오기에서는 안 바뀌어 전부 무압축·밉맵 없음이었음.
#   python3 tools/style/fix_tex_import.py && godot --headless --import --path .
import glob, os, re
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets")
n = 0
for p in glob.glob(f"{ROOT}/textures/**/*.import", recursive=True) + glob.glob(f"{ROOT}/style/leaf.png.import"):
    s = open(p).read(); o = s
    s = re.sub(r"compress/mode=\d", "compress/mode=2", s)
    s = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=true", s)
    s = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", s)
    if "_NormalGL." in p: s = re.sub(r"compress/normal_map=\d", "compress/normal_map=1", s)
    if s != o: open(p, "w").write(s); n += 1
print("고친 .import", n)
