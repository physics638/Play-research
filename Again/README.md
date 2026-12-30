# AGAIN v4.3 — 침묵의 공명기

[씬 구성과 개발 가이드](DEVELOPMENT.md) · [시작 씬](rooms/room.tscn)

거대한 성소의 **24구역 봉인벽을 열기 위해 등불 본체(Master)가 아래 지하 공명기로 내려보낸 ‘단 하나의 파동(잔향)’이 바로 플레이어였다** — 0구역 첫 걸음부터 24구역 결말까지 모든 조작·건축·호흡(정적의 회랑)이 하나의 프랙탈 서사로 맞물리는 **25구역 연속 2.5D 타임루프 퍼즐**입니다.

## 마우스 조작과 물리 조정

| 동작 | 조작 |
| --- | --- |
| 물체·잔향 들기, 레버 작동 | 대상 가까이에서 좌클릭. 설정의 **들기 / 레버**를 누르면 E로 전환 |
| 던지기 | 들고 있는 상태에서 금색 점선을 마우스로 조준하고 좌클릭. 같은 방향으로 달리면 더 멀리 날아감 |
| 내려놓기 | 우클릭 |
| 되감기 | Shift를 누르고 있으면 0.4초에 걸쳐 1.10배에서 1.60배까지 가속 |
| 반발 | 되감는 중 금색 화살표를 마우스로 돌리고 Space 또는 좌클릭. 설정의 **되감기 반발**에서 둘 다, Space만, 좌클릭만 순으로 전환 |

들기를 E로 바꿔도 던지기는 좌클릭입니다. 되감는 중에는 반발이 투척보다 우선합니다. 공중에서 Shift를 놓아도 조건을 만족하면 0.22초 동안 반발할 수 있습니다. 설정은 자동으로 저장됩니다.

### 조준 표시 조정

타이틀이나 Esc 메뉴에서 **설정**을 엽니다. **반발 화살표 불투명도**와 **던지기 점선 불투명도**는 각각 조절할 수 있습니다. 막대를 클릭해 값을 정하거나 − / + 버튼으로 1%p씩 바꾸세요. 0%면 해당 표시가 사라지고, 100%면 가장 진해집니다. 변경 즉시 저장됩니다.

기본값은 화살촉 34%, 점선 시작점 60%입니다. 화살표는 꼬리 쪽으로 갈수록 17%까지, 점선은 멀어질수록 약 33%까지 옅어집니다. **표시 기본값 복원**은 두 표시만 초기화합니다.

### 코드를 보면서 값 바꾸기

Godot에서 아래 파일을 열고 상수 이름을 검색하세요. 상수 바로 위 한국어 주석에 단위와 변경 예시가 있습니다. 한 번에 한 값씩 변경하고 게임을 다시 실행하면 차이를 비교하기 쉽습니다.

| 파일 | 찾을 이름 | 조정할 내용 |
| --- | --- | --- |
| `room.gd` | `REWIND_START`, `REWIND_MAX`, `REWIND_RAMP_SECONDS` | 시작 배속, 최고 배속, 가속 시간 |
| `room.gd` | `SNAP_WINDOW`, `SNAP_SLOWMO`, `AIM_DEADZONE` | Shift 해제 후 입력 유예 시간, 그동안의 물리 진행 비율, 조준 제외 반경 |
| `world.gd` | `PROP_THROW_SPEED`, `ECHO_THROW_SPEED`, `RUN_TRANSFER`, `throw_scale` | 물체와 잔향의 초기 속력, 달리기 보너스, 물체별 배율 |
| `world.gd` | `SNAP_MIN_SPEED`, `REPEAT_SNAP_DRAG`, `MAX_AIR_SNAPS` | 반발 최소 속력, 두 번째부터 적용하는 상승 저항, 착지 전 사용 횟수 |
| `world.gd` | `PATH_INTERVAL`, `PATH_TICKS` | 궤적을 찍는 틱 간격과 최대 예측 시간 |
| `paint.gd` | `DOT_RADIUS`, `AIM_GOLD`, `ARROW_START`, `ARROW_END`, `ARROW_STROKE`, `ARROW_TAIL_RATIO`, `ARROW_OUTLINE_RATIO` | 점과 화살표 크기, 공통 금색, 꼬리와 외곽선의 농도 |
| `save_data.gd` | `AIM_DEFAULTS` | 두 표시의 초기 불투명도(0~100%) |

반발 순간에는 속력을 유지하고 방향만 바꿉니다. 그 뒤 중력과 연속 반발 저항이 적용됩니다. 착지 전 최대 3회까지 가능합니다. 점선은 발사 직후의 예상 경로입니다. 수중 부력, 특수 기류, 움직이는 물체와의 충돌, 잔향의 후속 입력으로 실제 경로가 달라질 수 있습니다.

### 검증

`Again` 폴더에서 처음 한 번 `godot --headless --import`를 실행한 뒤 `godot --headless --script tests/verify_all.gd`를 실행합니다. 테스트는 기본값 기준으로 작성됐습니다. 배속을 변경하면 예상 이동 틱 수, 반발 횟수를 변경하면 연속 발동 검증값도 함께 검토하세요.

## v18.0 파일럿 핵심 변화 (0·1구역 비실사 다크 동화풍 회화 전면 교체 + 어린 아이 주인공)
- **비실사 수채·잉크풍 아트워크 12종 (`assets/textures/pilot/`, `art/process_pilot_art.py`, `art/fix_pilot_pockets.py`)**:
  - **역전된 명암·원근 계층**: 먼 원경(`bg_far_sanctuary.png`, 평균 휘도 `0.53`)은 밝은 푸른 안개·달빛 줄기·거대 시계 고리가 감싸는 성소로 두고, 중경 고딕 폐허(`bg_mid_ruins.png`)를 지나 플레이어가 밟는 전경 지형(`terrain_rock_body.png`, 평균 휘도 `0.15`)을 무거운 유기적 화산암 실루엣으로 낮춰 직각 벽돌 격자를 완전히 제거했습니다.
  - **지형 가장자리 림 킷 & 소품 (`terrain_rim_caps.png`, `props_arch_pilot.png`, `props_mech_pilot.png`)**: 이끼 낀 석판 상단 캡, 절벽 어깨 코너, 깨진 천장 종유석, 경사 잔해 더미 / 숯불 철제 화로(실시간 불티·연기), 부러진 석주, **종을 안은 어린 아이 석상**, 낡은 깃발 / 오크·철제 유물 상자, 거석 격자문, 녹슨 철제 가시, 청동 발판으로 0·1구역을 통일했습니다.
  - **전경 프레임(`fg_silhouette.png`)**: 뿌리·종유석·암석 실루엣이 화면 외곽을 감싸며 좌측 절벽 위 등불 본체의 가시성을 유지합니다.
- **비실사 어린 아이 주인공·등불 본체·잔향·`Husk` (`assets/textures/pilot/child_pilgrim_a.png`)**:
  - 성인 비율을 폐기하고, **커다란 뾰족 두건 비옷을 걸친 작고 여린 아이**(작은 상아빛 눈, `3×2 = 6`포즈: 서기, 졸린 눈으로 깨어나는 무릎 꿇기, 웅크리기, 달리기 A/통과/B)로 전 구역 캐릭터를 교체했습니다.
  - *(참고: 점프/낙하/착지/되감기/운반/등불 본체 전용 시트 B는 이미지 생성 429 쿼터 제한으로 대기 중이며, 현재는 시트 A의 자연스러운 기울기·스쿼시, 실제 유물 상자 소품 결합, 기존 등불 파츠+실시간 광원으로 깔끔하게 동작합니다.)*
- **실시간 Godot 4 `PointLight2D` 노멀맵 조명 (`paint.gd`, `chiaroscuro.gdshader`)**:
  - Sobel 탄젠트 노멀맵 4종(`*_n.png`)을 `CanvasTexture`로 바인딩하고 8슬롯 `PointLight2D` 풀(등불 본체, 숯불 화로, 달빛 줄기, 플레이어 림)로 표면을 실시간 조명했습니다.
  - 파일럿 구역(0·1) 진입 시 인접 구역(2+)의 어두운 구버전 배경 패널이 겹치지 않도록 자동 페이드/숨김 처리했고, `world.gd`·`campaigns.gd`·`audio.gd`·`save_data.gd` 물리·규칙·음향은 일절 변경하지 않았습니다.

*(검증 결과: `tests/verify_all.gd` **31/31 PASS**, 되감기 `158ms`, `EXIT=0`, OpenGL 파일럿 스크린샷 4장 직접 검수 완료 — 2~24구역 확장은 사용자 검토 후 진행)*

## v17.0 핵심 변화 (지형 ② · 탐험 ③ · 암시 오프닝 · 물성 ④ · 키아로스쿠로 ⑤ 전면 개편)
- **② 직각 박스 완전 탈피 — GPU 텍스처 유기적 화산암 폴리곤 (`paint.gd`)**:
  - `draw_rect` 직사각형 지형을 걷어내고, 물리 판정은 그대로 유지한 채 **`_ensure_rock_poly_cache()`**로 생성한 유기적 암벽 폴리곤(`draw_polygon` + 반복 매핑 `assets/textures/ledge_tile.png`)으로 전 구역을 다시 그렸습니다.
  - 굴곡진 상단 림라이트, 모따기된 절벽 어깨, 들쭉날쭉한 수직 암벽, 부서진 종유/하단 턱으로 진짜 지하 화산암 동굴 실루엣을 구현했습니다.
- **③ 탐험 어드벤처 호흡 확장 — 대형 정적의 회랑 3곳 & 셋피스 (`campaigns.gd`, `world.gd`, `audio.gd`, `room.gd`, `paint.gd`)**:
  - **6구역 `침묵의 회랑` (`4280px`)**: 계단식 테라스, `S`로 지나가는 **58px 저층 아치**, 얕은 거울 물웅덩이, 멀리 안개 속 고가교를 걸어가는 **등불 본체 실루엣**.
  - **12구역 `수몰된 잔향의 묘지` (`3920px`)**: 전 구간 거울처럼 비치는 얕은 물웅덩이(플레이어·`Husk` 반전 반사 + 은빛 발자국 파문)와 석상·화로의 전망대(`overlook`).
  - **19구역 `거대 진자의 심장부` (`3140px`)**: 복층 네이브를 가로지르는 **760px 실시간 청동 진자**와 볼류메트릭 빛줄기.
  - **총 64구의 침묵 `Husk`**(기존 포함 **65구**) 배치, 정적의 회랑 파노라마 줌(`0.62`, 전망대 `0.56` + `-110px` 상승 시야), 회랑 내 BGM 멜로디/잔향 성부 자동 덕킹(`quiet_hall := true`, 드론·환경음 강조; 일반 구역 볼륨·버스·리미터 변경 없음).
- **0구역 비스포일러 도입 (`room.gd`, `paint.gd`)**:
  - 초반 반전을 미리 노출하던 파동 소환 연출과 소환음을 제거하고, 화로 곁에서 **무릎 꿇고 조용히 깨어나는 짧은 정적 도입**(2.0초 자동 해제, 0.8초 이후 `A/D/Space` 즉시 해제)으로 교체했습니다.
- **④ 어두운 공포 물성 — Blender 5.3.1 Cycles 신규 소품 12종 (`art/foundry_props_dark.py` → `assets/textures/props_dark.png`)**:
  - 철제 띠 석함(`crate`), 균열 청동 향로 구체(`orb`), 흑요석 정지석(`stillstone`), 그을린 와이어 부표(`drift`), 어두운 철제 자이로 튜닝포크(`hover`), 주철 주조 평형추(`anvil`), 3D 현무암 증기 분출구(`bounce_pad`), 균열 붕괴 석판(`crumble`), 은빛 끝 녹슨 가시(`spike`), 매립 철제 발판(`plate`), 철제 크랭크 대좌(`lever_base`), 거석 격자문(`gate`)으로 전 기믹 외형을 통일했습니다.
- **⑤ 실시간 키아로스쿠로 셰이더 & 24포즈 전환 모션 (`chiaroscuro.gdshader`, `art/foundry_pilgrim_anim.py` → `assets/textures/pilgrim_anim.png`)**:
  - **`chiaroscuro.gdshader`**(`CanvasLayer 4` 포스트 프로세스 + `CanvasLayer 8` 선명한 UI 레이어 분리)로 균형 잡힌 S-커브 명암 대비, 최대 8개의 로컬 동적 광원 풀, 비네팅, 35mm 필름 그레인을 적용했습니다. (첫 캡처에서 어두웠던 중조·원경·소품 노출도 균형 있게 보정)
  - 캐릭터 스프라이트를 **4×6 = 24포즈**로 확장해 `WAKE_KNEEL`, `CROUCH_TRANS`, `GRIP_REACH`, `HEAVY_LAND` 전환 포즈를 추가하고 무깜빡임 달리기·호흡 주기와 상향된 잔향/`Husk` 밝기를 유지했습니다.

*(검증 결과: `tests/verify_all.gd` **31/31 PASS** · 65구 `Husk` · 되감기 `181ms`, 이후 노출 전용 셰이더/틴트 보정 및 최종 OpenGL 6장 스크린샷 직접 검수 완료)*

## v16.0 핵심 변화 (지형 ② 직각 박스 탈피 전면 개편)
- **Blender 5.3.1 Cycles 신규 건축 에셋 2종 (`art/foundry_arch.py`)**:
  - **`assets/textures/ledge_tile.png` (512×512)**: 기존 구리 스트랩·황동 리벳 타일을 완전히 폐기하고, 불규칙한 현무암 이음매와 젖은 달빛 광택만 남은 고대 지하 석조 타일로 전면 교체했습니다.
  - **`assets/textures/arch_ruins.png` (1600×1200, 12종 RGBA 파츠)**: 무너진 경사 석재 더미(`R_RUBBLE_SLOPE`), 균열·이끼 외곽 모서리(`R_CORNER_SPALL`), 기울어진 부서진 돌기둥(`R_BROKEN_PILLAR`), 반쯤 묻힌 대형 톱니(`R_BURIED_GEAR`), 고딕 곡선 코벨(`R_CORBEL_ARCH`), 첨두 아치 교량(`R_VAULT_SPAN`), 철근 노출 붕괴 천장(`R_CEIL_FRACTURE`), 거대 사슬 기둥(`R_CHAIN_COL`), 주철 배수관·90° 엘보(`R_DRAIN_PIPE`/`R_PIPE_ELBOW`), 중경 버팀 기둥(`R_BUTTRESS_PIER`), 전경 암벽 실루엣(`R_FG_CRAG`)을 제작했습니다.
- **25개 전 구역 자동 건축 실루엣 시스템 (`paint.gd`)**:
  - 물리 판정(`world.gd`, `campaigns.gd`, `room.gd`, `audio.gd`, `save_data.gd`)을 **100% 그대로 유지**한 채, 모든 지형 모서리·계단·교량 하부·천장 끝단·깊은 바닥·배경 기둥에 Cycles 파츠를 자동 배치했습니다.
  - `_near_interactive()`로 발판·레버·문·가시·종·화로 주변 가독성을 보호하고, 전경 암벽(`1.04x` 패럴랙스)을 바닥 암반 안쪽에 고정했습니다.

*(검증 결과: `tests/verify_all.gd` **31/31 PASS**, 되감기 `176ms`, `EXIT=0`, OpenGL 6장 건축 스크린샷 직접 검수 완료)*

## v15.0 핵심 변화 (피드백 ①~⑤ 전면 반영)
- **① 서사 연출 시작·중간·결말 연결 완성 (`room.gd`, `paint.gd`, `campaigns.gd`)**:
  - **0구역 무언어 오프닝(5.6초)**: 좌측 빗빛 다리의 고대 3중 청동 봉인벽 앞에 선 **등불 본체**가 은빛 파동을 아래로 내려보내고(`1.80s` 도착음·입자 동기화), 카메라가 글라이드하며 등불 없는 플레이어가 서서히 실체화(`1.9~2.8s`)됩니다. (`1.6s` 이후 `A/D/Space`로 즉시 조작 가능)
  - **대종 3기(`5 · 11 · 18`) 거대 평형추 인양 연출**: 대종을 울릴 때마다 움직이는 청동 사슬 고리와 무거운 평형추 블록이 천장으로 끌어올려지고, `0.95s` 뒤 먼 위쪽 돌 빗장이 풀리는 지연 저음 충격(`stone` + `gate_open`)과 천장 낙진이 떨어지며 24구역 `Gate A+B` 상단의 3개 봉인 다이아몬드가 점등됩니다.
  - **24구역 재회·파단 결말**: 봉인문 너머에서 기다리는 등불 본체와 플레이어를 잇는 팽팽한 **은빛 실**이, 본체가 빗속으로 걸어 나가는 순간(`Shift` 되감기 불발 포함) 조각나 끊어지며 플레이어가 흐릿한 검은 껍데기(`Husk`)로 굳어 갑니다.
- **② 직각 지형(90° 박스) 탈피 — 고대 지하 건축 디테일 (`paint.gd`)**:
  - 넓은 발판 모서리의 **무너진 현무암 경사 잔해 쐐기**, 다리/천장 하부의 **리브형 고딕 아치 및 버팀 코벨**, 천장~바닥 **습기 맺힌 주철 배수관**, 지형 뒤쪽 레이어에 반쯤 묻힌 **부서진 대형 톱니바퀴**, 정적의 회랑 III·4막의 **거대 청동 오르간 파이프**를 배치했습니다.
- **③ 호흡(Pacing) — 퍼즐 없는 ‘정적과 풍경의 회랑’ 3곳 신설 (`campaigns.gd`, `world.gd`)**:
  - 기존 22개 구역에 퍼즐·장치·함정이 전혀 없는 **3개 파노라마 회랑(`6 정적의 공동`, `12 침수의 정적`, `19 메아리의 오르간실`)**을 비충돌 플러시 좌표로 삽입해 **총 25개 연속 구역**을 완성했습니다.
  - 정적의 회랑에서는 카메라가 `0.78` 파노라마 줌으로 열리고, 천장 틈새로 내려오는 달빛 빗줄기 아래 **총 40구의 침묵하는 `Husk` 군집**(기존 환경 포함 총 41구)을 지나갑니다.
- **④ 아케이드풍 기믹 → 어두운 공명 물성 치환 (`audio.gd`, `paint.gd`)**:
  - `audio.gd`는 **배경음·볼륨·리미터·레이어를 일절 건드리지 않고** 탄성 효과음 3종(`bounce`, `bounce_soft`, `bounce_pad`)만 낮고 무거운 공명/압력 증기 질감으로 치환했습니다.
  - 바닥 균열의 깊은 **고압 증기 공명 분출구**(차가운 증기 + 이중 음파 고리)와 금속/백골 톤의 **로마 숫자 회로 문양(`I`, `II`, `III`, 반전 `!` 사선)**을 적용했습니다.
- **⑤ 키아로스쿠로 명암 대비 + 무깜빡임 전환 모션 + `Husk` 연기 물리 (`paint.gd`, `room.gd`)**:
  - 배경 심연은 더 깊게 누르고(`0.32/0.34/0.38`, `vignette = 0.80`), 밟는 발판 윗면의 젖은 달빛 림라이트(`0.62/0.70/0.76`)와 가시 끝 은빛 반사광을 더욱 또렷하게 세웠습니다.
  - 무깜빡임 달리기 주기(`0.46`)·단일 포즈 호흡(`±1.2%`)·잔향/껍데기 가시성 상향을 유지한 채, 웅크림/집기(`E`) 전환에 연속 보간 기울기/침강(`sin`)을 더하고 `Husk` 옆을 스칠 때 **실제 검은 재/연기 입자**가 진행 방향으로 흩어집니다.

*(검증 결과: `tests/verify_all.gd` **31/31 PASS**, `EXIT=0`, OpenGL 6장 스크린샷 직접 검수 완료)*

## 실행 및 외부 OST(`.ogg`) 교체
- `AGAIN-Build\AGAIN.exe`를 실행하세요.
- **외부 AI 음악 스템 자동 로드**: 아래 6개 파일명으로 루프 `.ogg` 음원을 만들어 `AGAIN-Build\audio\`(또는 프로젝트의 `res\audio\`) 폴더에 넣으면, 기존 절차적 합성음 대신 자동으로 로드되어 **3종 DSP 버스(되감기·수중 Low-Pass 머플링 + 0잔향 기본 BGM → 1/2/3잔향 성부 증강)**에 그대로 연결됩니다.

## 청동 현 · 공명기 전용 AI 음악 프롬프트 6종 (`D minor, 72 BPM, instrumental`)

1. **`bgm_upper_gallery.ogg` (상부 공명 회랑 — 1잔향 Voice 1)**
   > `Minimalist dark subterranean acoustic ambient, solo felt piano and faint bowed bronze singing bowl over vast cavernous basalt reverb, sparse resonant notes, lonely solemn atmosphere, D minor, 72 BPM, seamless loop, instrumental only, no drums`
2. **`bgm_chladni_cistern.ogg` (침수·결빙 클라드니 수조 — 1잔향 Voice 1)**
   > `Eerie flooded monolith soundscape, crystalline glass harp harmonics and distant bowed waterphone over slow subterranean water ripples, cold geometric stillness, D minor, 72 BPM, seamless loop, instrumental only, no percussion`
3. **`bgm_deep_mechanism.ogg` (심부 기관부 — 1잔향 Voice 1)**
   > `Dark acoustic industrial minimalism, deep resonant low cello drone paired with slow plucked taut bronze wire and faint metallic pendulum clicks, heavy ancient subterranean instrument, D minor, 72 BPM, seamless loop, instrumental only`
4. **`bgm_fundamental_core.ogg` (기저 공명핵 — 1잔향 Voice 1)**
   > `Sacred bleak dark ambient, immense bronze pipe organ sub-bass breathing softly with eerie distant bowed brass overtones and crystalline micro-shimmer, cosmic subterranean void, D minor, 72 BPM, seamless loop, instrumental only`
5. **`bgm_echo_canon_1.ogg` (잔향 캐논 성부 — 2잔향 Voice 2)**
   > `Solitary mournful cello counter-melody playing sparse long sustained phrases in canon style, intimate bow texture with cathedral decay, designed to layer softly over sparse ambient drones, D minor, 72 BPM, seamless loop, instrumental only, no percussion`
6. **`bgm_echo_canon_2.ogg` (잔향 배음 성부 — 3잔향 Voice 3)**
   > `Delicate high glass harmonica and muted bronze chime overtones descending slowly like vibrating standing waves, shimmering ethereal tension, very sparse airy arrangement meant as an upper harmonic layer, D minor, 72 BPM, seamless loop, instrumental only`

*(편집 팁: 생성된 곡에서 안정적인 8~16마디 구간을 잘라 끝 1.5초를 앞부분과 크로스페이드해 `.ogg`로 저장하면 이음새 없는 무한 루프가 됩니다.)*
