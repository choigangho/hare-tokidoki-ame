# ambientCG(CC0) 재질 받기: 1K-JPG 압축을 받아 쓰는 맵만 assets/textures/cc0/<이름>/ 에 풂.
#   python3 tools/style/fetch_cc0.py            # 목록 전부(이미 있는 것은 건너뜀)
# 받은 재질은 용량 때문에 git에 넣지 않음(.gitignore). 새 기계에서는 이 스크립트를 다시 돌리면 같은 것이 받아짐.
import io, os, sys, zipfile, urllib.request, concurrent.futures as cf

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/textures/cc0")
KEEP = ("_Color.", "_NormalGL.", "_Roughness.", "_AmbientOcclusion.", "_Metalness.", "_Opacity.")

# 쓰임별(마을 전체: 길·골목·상점가·집·학교·신사·역·물가·안쪽 방)
SETS = """
Asphalt031 Asphalt026C Asphalt025C Asphalt010 Asphalt019 Asphalt015 Road007 Road006 Road001
PavingStones070 PavingStones128 PavingStones138 PavingStones081 PavingStones036 PavingStones053 PavingStones125A
PavingStones111 PavingStones054 PavingStones127 PavingStones037 PavingStones046
Tiles107 Tiles040 Tiles036 Tiles078 Tiles052 Tiles002 Tiles105 Tiles093 Tiles032 Tiles020 Tiles043
Bricks075A Bricks060 Bricks066 Bricks059 Bricks051 Bricks085 Bricks097 Bricks084 PaintedBricks004
Ground054 Ground048 Ground068 Ground003 Ground023 Ground036 Grass004 Grass001 Grass005
Gravel023 Gravel022 Gravel026 Gravel024 Gravel041 Rock030 Rock020 Rock029 Rocks011 Rocks022 Rocks006 Moss002 Moss001
Concrete031 Concrete030 Concrete042A Concrete036 Concrete032 Concrete046 Concrete008 Concrete024 Concrete016
Plaster002 Plaster003 Plaster004 Plaster006 PaintedPlaster017 PaintedPlaster016 PaintedPlaster006 PaintedPlaster015 PaintedPlaster010
Wood051 Wood049 Wood066 Wood026 Wood058 Wood027 WoodFloor051 WoodFloor043 WoodFloor040 WoodFloor007 WoodFloor041
Planks037A Planks023A Planks021 Planks020 Planks012 WoodSiding008 WoodSiding005 WoodSiding007 WoodSiding006 WoodSiding001
PaintedWood005 PaintedWood008C PaintedWood009C PaintedWood003 PaintedWood007C Bark001 Bark014 Bark012 Bamboo001C
Tatami001 Tatami004 Tatami003 Paper001 Paper003 Paper006
RoofingTiles006 RoofingTiles003 RoofingTiles014A RoofingTiles001 RoofingTiles012A RoofingTiles002 RoofingTiles008
CorrugatedSteel007A CorrugatedSteel009 CorrugatedSteel002 CorrugatedSteel003 CorrugatedSteel007B SheetMetal001 SheetMetal002
Metal032 Metal009 Metal046B Metal011 Metal027 PaintedMetal004 PaintedMetal006 PaintedMetal001 PaintedMetal002 PaintedMetal013
Rust004 Rust006 Rust003 MetalPlates006 MetalPlates013 DiamondPlate008C DiamondPlate001 Fence003 Net004A
Fabric030 Fabric019 Fabric036 Fabric061 Fabric066 Plastic010 Plastic006 Plastic013A Terrazzo005 Terrazzo004
TactilePaving003 TactilePaving002 ScatteredLeaves001 ScatteredLeaves008 Rubber004 Cardboard002 Wicker004 Granite002A
OfficeCeiling001 Wallpaper001A
""".split()


def get(name):
    d = os.path.join(OUT, name)
    if os.path.isdir(d) and any(f.endswith("_Color.jpg") for f in os.listdir(d)):
        return name, "있음"
    url = f"https://ambientcg.com/get?file={name}_1K-JPG.zip"
    req = urllib.request.Request(url, headers={"User-Agent": "texture-fetch/1.0"})
    for t in range(4):   # 연결이 끊기면 다시
        try:
            data = urllib.request.urlopen(req, timeout=120).read(); break
        except Exception as ex:
            if t == 3: return name, f"실패 {ex}"
    z = zipfile.ZipFile(io.BytesIO(data))
    os.makedirs(d, exist_ok=True)
    n = 0
    for m in z.namelist():
        base = os.path.basename(m)
        if base.endswith(".jpg") and any(k in base for k in KEEP) and ".." not in m:
            open(os.path.join(d, base), "wb").write(z.read(m)); n += 1
    return name, f"{len(data) // 1000000} MB, 맵 {n}"


if __name__ == "__main__":
    names = sys.argv[1:] or SETS
    with cf.ThreadPoolExecutor(3) as ex:
        for name, msg in ex.map(get, names):
            print(name, msg)
