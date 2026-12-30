# AGAIN v4.3 개발 가이드

이 소스는 GitHub의 `physics638/Play-research`에서 `again-v4.2` 커밋 `8d55fbd`를 기준으로 구조를 개편한 버전이다. 원격의 같은 번호 태그와 구분하기 위해 로컬 브랜치 이름을 `again-v4.3-structure`로 정했다. 조준 표시의 기본 불투명도는 화살표 34%, 점선 60%이며 각각 조절할 수 있다.

## 처음 열기

1. 압축을 풀어 Godot 프로젝트 관리자에서 `Again/project.godot`을 가져온다. 검증에 사용한 엔진은 Godot 4.7.2이다.
2. 최초 리소스 가져오기가 끝나면 `rooms/room.tscn`을 연다. F5로 시작한다. 저장 경로는 기존과 같은 `user://again_save.json`이다. 두 버전은 진행 상황과 설정을 공유한다. 실험 전에는 편집기의 사용자 데이터 폴더에서 저장 파일을 복사해 둔다.
3. 2D 편집기에서 원하는 마커를 선택하고 F를 눌러 위치로 이동한다. 지형 윤곽과 구역 번호는 편집기에만 표시된다. 후처리는 실행할 때 켜진다.

## 씬과 파일

| 씬 경로 | 수정 위치와 역할 |
| --- | --- |
| Room | `rooms/room.gd`에서 시작, 입력, 120Hz 진행 순서와 전환을 조율한다. |
| World | `rooms/layout.gd`가 에디터용 지도를 그리고 시작 시 캠페인 데이터를 복사해 씬 배치를 적용한다. |
| World/Environment | `rooms/environment/paint.gd`가 화면 좌표, 지형, 배경과 조명을 관리한다. Sky, Far, Mid, Backdrops, Lights, Sea, Foreground, PostProcessing으로 나뉜다. |
| World/Interactables | `interactables/mechanisms.gd`는 장치를 그린다. `mechanism_state.gd`에는 문, 발판, 레버 등의 상태가 있다. |
| World/Actors | `actors/actors.gd`가 인물과 소품을 그린다. `actor_state.gd`는 Body, Prop, Husk를 정의한다. |
| World/Architecture, Effects | 건축물과 잔상 위의 입자, 안개를 `rooms/environment/`에서 관리한다. 형제 노드 순서에 따라 그리는 순서가 달라진다. |
| World/SpawnPoints | Zone00부터 Zone24까지 각 구역의 시작 위치를 지정한다. |
| UI/Menu, UI/HUD | `ui/menu.gd`는 화면별 버튼을 초기화하고 메뉴를 그린다. `ui/hud.gd`는 플레이 중 조준 표시와 안내를 그린다. Menu를 HUD 앞에 유지한다. |
| Systems | `systems/audio.gd`, `camera_rig.gd`, `rewind.gd`에서 각각 음향, 카메라 추적, 되감기와 복원 캐시를 관리한다. |

물리 판정과 잔향 재생은 `systems/simulation/world.gd`의 단일 시간축을 사용한다. 플레이어와 잔향의 수, 배경 패널, 재생 중인 소리는 런타임에 변한다. 인물별 스프라이트나 물리 바디는 생성하지 않는다. 물리 상태는 디버거에서 Room의 room 변수를 펼쳐 확인한다. 저장과 설정은 `systems/save_data.gd`를 사용한다.

## 배치 수정 예시

- 첫 구역의 발판은 `World/Interactables/Zone00/Plate01`이다. 위치를 옮기고 저장한 뒤 재실행하면 그 위치에서 충돌을 판정한다. 움직이는 소품은 초기 배치를 지정하며 보존된 물체의 위치가 있다면 보존값이 우선한다.
- `World/SpawnPoints/Zone00`으로 첫 시작점을 조정한다. 중간 분리로 생긴 잔향은 분리 시점의 기록을 사용한다.
- 110개 장치와 소품 마커는 구역 번호와 종류, 배열 인덱스로 캠페인 항목을 찾는다. 마커 이름 끝의 01은 slot 0이다. 기존 항목의 위치는 마커가 우선하고 마커가 없으면 캠페인 좌표를 사용한다. 시작점 이름과 구역의 sector, 마커의 kind 및 slot 메타데이터를 유지한다.
- 장치를 추가할 때는 `data/campaigns.gd`의 해당 배열 끝에 데이터를 추가한다. 편집기에서 이동하려면 해당 구역 아래 Marker2D를 추가하고 kind에 배열 이름, slot에 0부터 시작하는 인덱스를 지정한다. 종은 kind가 bell이다. 마커 복제만으로 장치가 추가되지는 않는다.
- 지형, 도르래, 봉인문, 물, 바람, 채널과 퍼즐 규칙은 캠페인 데이터에서 편집한다. 구역 원점을 옮기면 해당 구역의 마커도 함께 이동한다. 원본과 달리 배치하면 아래 기본 배치 일치 검사의 예상값도 변경해야 한다.

## 리소스와 검사

텍스처는 `assets/textures/`, 셰이더는 `assets/shaders/`에 있다. 선택 음원은 실행 파일 옆 audio 폴더, 프로젝트의 assets/audio, 이전 res/audio 순으로 찾는다. `art/`는 Blender 제작 자료다. 파일럿 원본 JPG를 다시 가공할 경우 별도 원본이 필요하며 AGAIN_PILOT_SRC로 경로를 지정한다. 게임 실행에는 포함된 PNG를 사용한다.

아래 명령은 Again 폴더에서 실행한다. 기존 테스트와 캡처는 저장 파일을 잠시 변경한 후 복원하므로 게임과 동시에 실행하지 않는다.

```sh
godot --headless --import
godot --headless -s tests/verify_all.gd
godot --headless -s tests/verify_layout.gd
godot --fixed-fps 60 -s tests/capture.gd -- ./captures
```

마지막 명령은 그래픽 환경이 필요하다. 첫 검사는 퍼즐, 입력, 저장, 음향과 되감기를 다룬다. 두 번째 검사는 기본 배치와 마커 이동, UI 버튼 전환을 확인한다.
