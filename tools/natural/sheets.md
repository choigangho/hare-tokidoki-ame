# 모델링 시트로 정적 동물 만들기

저장소 루트에서 실행한다. Python 3에 NumPy, SciPy, Pillow가 필요하다. `blender` 명령은 Blender 4.3.2에서 확인했다. 새 생성기는 Blender 안의 NumPy를 사용하며, 합본 이미지를 만들 때는 Blender 안에서도 Pillow를 불러올 수 있어야 한다.

`refs`에는 원래 배치와 해상도(1536×1024)를 유지한 PNG 6장을 둔다. 입력 시트와 생성 파일은 저장소에서 제외한다. 출력 폴더의 기존 동명 파일은 덮어쓴다.

```sh
refs="$PWD/refs"
out="$PWD/sheet3d"
python3 tools/natural/sheet_dog.py "$refs/shiba.png" "$out"
python3 tools/natural/sheet_cat.py "$refs/cat.png" "$out"
blender -b -t 3 --python-exit-code 1 -P tools/natural/sheet_birds.py -- \
  --refs "$refs" --out "$out" --preview
```

| 도구 | 입력 | 생성물 |
| --- | --- | --- |
| sheet_dog.py | shiba.png | dog.glb, dog.blend, dog.jpg |
| sheet_cat.py | cat.png | cat.glb, cat.blend, cat.jpg |
| sheet_birds.py | sparrow.png, pigeon_crow.png, gull_swallow.png, kite_falcon.png | pigeon, crow, sparrow, gull, swallow, kite, falcon의 개별 GLB와 birds.blend, birds.jpg |

시바견은 `--mesh-only`로 GLB만 만든다. 새는 `--preview`를 생략하면 Cycles 렌더를 건너뛴다. `birds.blend`에는 종별 컬렉션과 텍스처가 들어 있다. 뷰포트에서 무늬가 안 보이면 `Z` 메뉴의 Material Preview(재질 미리 보기)를 선택한다.

세 도구는 이 시트의 윤곽과 기준점에 맞춘다. 모델은 미터 단위의 가상 비율을 쓴다. 시점 사이에서 일치하지 않는 부분과 가려진 면의 두께는 추정했다. 새는 날개를 편 자세에서 등과 배, 옆얼굴을 각각 투영하므로 경계에 색 차이가 있을 수 있다. 리그와 애니메이션은 포함하지 않는다.
