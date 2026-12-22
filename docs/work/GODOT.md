# Godot 4.8 본편

- **형을 적음**: `var a := 1.0`, `func f(x: float) -> Vector3`. 배열·사전에서 꺼낸 값은 `var n: String = d["k"]` 처럼 형을 밝힘(4.7 은 추론 못 하면 오류).
- 멤버 이름과 겹치는 매개변수 금지(Control 의 `size`, Node3D 의 `position` 등).
- 전역 클래스는 `class_name Hare이름`, 한 파일 한 클래스. 공유 상태는 `static var shared`.
- 다른 스레드 노드는 **그룹·메서드 있으면 부르기**로 느슨하게(`get_first_node_in_group("film_camera")`, `has_method`).
- 주석·로그는 한국어. 로그 머리 `[asa]`·`[town]`.
- `.import`·`.uid` 파일은 **커밋**(`.godot/` 만 제외). 공용 원본과 이식 후보는 .gdignore로 자동 가져오기에서 제외한다.

- 새 파일명에 버전 번호를 붙이지 않는다. 스크립트는 기능이나 구역에 따라 분리한다.
- 지도 좌표는 동쪽 x, 북쪽 y, 높이 z에서 Godot (x, z, −y)로 옮긴다. 과거 장면표의 언리얼 cm 좌표를 본편에 바로 쓰지 않는다.
- 새 전역 클래스는 먼저 Godot 4.8로 `--headless --path game --import`를 실행한 뒤 검사한다. 8GB 맥에서는 에디터 하나만 연다.
- 계단·난간은 이동 폭, 단차, 충돌을 함께 확인한다. 이끼·사다리 자동 생성은 기본이 꺼짐이며, 어울리는 곳에는 켜거나 직접 만든다. [기존 마감 수치](../history/FINISH.md)와 [집의 접지 기준](../history/HOUSES.md)을 참고한다.
- 클라우드 엔진 준비는 `tools/setup_godot.sh`를 사용한다. 공유 캐시가 없으면 다운로드 전에 허락을 받는다.
