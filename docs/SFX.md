# 효과음

게임 코드는 "무슨 일이 일어났는지"(사건 이름)만 알리고, 그 이름의 파일이 `game/sfx/` 에 있으면 소리가 난다.
소리를 고르고 만들어 넣는 일은 **효과음 스레드**가 맡는다. 코드에 새 사건을 넣는 일은 개발 스레드에 요청한다.

## 넣는 법

- 파일: `game/sfx/<사건 이름>.ogg` (또는 `.wav`). 48 kHz, 모노 권장.
- 같은 사건에 `<이름>_0.ogg` ~ `<이름>_3.ogg` 처럼 여러 벌을 두면 돌아가며 골라, 같은 소리가 되풀이되지 않는다.
- 파일이 없는 사건은 조용히 넘어간다. 하나씩 채워 넣으면 된다.
- 같은 사건이 0.03초 안에 또 오면 건너뛰고, 동시에 12개까지만 낸다(`game/scripts/sfx.gd`).
- 음량은 설정의 "효과음"을 따른다.

## 소리 재료

둘 다 **CC0(공개 저작물)** 이라 상업 이용 가능, 표기 불필요.

- **Kenney 녹음 소리** ("RPG Audio", "Impact Sounds") — 실제 칼·천·갑옷·타격을 녹음한 것. 타격과 클릭의 중심 재료. 쓰는 파일만 `tools/sfx/src/kenney/` 에 둔다(받은 곳은 그 폴더의 README).
- **[plinkfx](https://github.com/maximilianfeix/plinkfx)** — 코드로 합성하는 효과음(도구는 MIT). 바람 소리와 종소리처럼 녹음 재료에 없는 것을 만든다. 정의는 `tools/sfx/defs/`.

만드는 법: `tools/sfx/recipes.json` 에 사건마다 "어떤 재료를 어떻게 겹칠지"를 적고, `python3 tools/sfx/build.py` 가 섞어서 방 울림(`post.py`)을 입히고 음량을 맞춰 `game/sfx/` 에 굽는다.

## 사건 이름 (지금 코드가 알리는 것)

| 이름 | 때 | 분위기 |
| --- | --- | --- |
| `ui_move` | 메뉴에서 항목을 옮길 때 | 짧고 가벼운 틱 |
| `ui_ok` | 결정 | 맑은 확인음 |
| `ui_back` | 돌아가기 | 낮은 한 음 |
| `text_next` | 대화에서 다음 대사 | 아주 작은 넘김 |
| `swing` / `swing_big` | 검을 휘두를 때 / 큰 참격 | 바람 가르는 소리 |
| `hit` / `hit_heavy` | 적을 맞혔을 때 / 강한 일격 | 묵직한 타격, 강한 것은 더 길고 낮게 |
| `block` | 방패병이 막았을 때 | 금속 부딪힘 |
| `hurt` | 귀족이 맞았을 때 | 둔한 충격 |
| `jump` / `dash` | 점프 / 대시 | 가볍게 / 빠르게 스침 |
| `skill` | 스킬 발동 | 기합 같은 상승음 |
| `ult` | 오의 컷인 | 크고 화려하게 |
| `tag` | 교대 | 빛기둥이 솟는 느낌 |
| `enemy_die` | 적이 쓰러질 때 | 흩어지는 소리 |
| `explode` | 폭탄 도깨비가 터질 때 | 폭발 |
| `enemy_shot` / `shockwave` | 적의 화살 / 보스의 충격파 | 시위 소리 / 땅 울림 |
| `bow` | 아군 궁수(에르시아)가 활을 쏠 때 | 시위를 놓는 소리 |
| `arrow` | 영지 궁수대의 화살 | 가는 화살 소리 |
| `gate_hit` | 성문이 맞을 때 | 나무와 쇠가 울림 |
| `wave_start` | 웨이브 시작 | 뿔나팔이나 북 |
| `win` / `lose` | 방어 성공 / 성문 함락 | 짧은 승리 가락 / 무거운 하강 |

분위기는 게임의 방향(귀족, 중세 판타지, 고풍스러움)에 맞춘다. 전자음 느낌이 강한 소리는 피하거나 낮게 다듬는다.

## 지금 들어 있는 소리 (첫 묶음, 4판)

디렉터의 평에 따라 정해진 원칙:

- 1판 "싸구려, 플래시 게임 같다" → 마른 소리를 그대로 쓰지 않는다. 방 울림을 입힌다. 삐 소리·튕기는 현 소리는 쓰지 않는다.
- 2판 "피격·클릭이 별로, 북소리 같은 게 싫다" → **"둥" 하는 낮은 음을 쓰지 않는다.** 합성에서는 음이 떨어지는 사인파와 낮은 `modal`, 녹음에서는 `impact_soft`·`impact_wood_heavy`·`impact_punch_heavy` 같은 낮은 쿵 소리를 피하고, 몸통 소리를 쓸 때도 낮은 음을 잘라(hp) 작게 깐다.
- 3판 뒤 "녹음 소리 써도 된다" → 타격과 클릭은 녹음 소리를 중심으로, 합성음은 받치는 겹으로만.

- 5판 뒤 "소리가 피크 뜬다, 너무 커서 터진다" → **전체를 8 dB 낮춰 굽는다**(`build.py` 의 `HEADROOM`). 게임에서는 타격·화살·폭발이 한꺼번에 겹쳐 합이 넘치기 때문이다. 소리를 눌러 두껍게 하던 처리(saturation)도 뺐다. 아래 표의 피크는 낮추기 전의 값이고, 실제 파일은 거기서 8 dB 낮다(가장 큰 소리가 약 -11.5 dBFS).

사건마다 네 벌(`_0`~`_3`), 48 kHz 모노 OGG.
다시 만들기: `python3 tools/sfx/build.py` (전부) 또는 `python3 tools/sfx/build.py hit jump` (고른 것만). `--preview 파일.mp3` 를 붙이면 이어 붙인 미리듣기도 나온다. node, ffmpeg, python3 + numpy 가 필요하다.

| 사건 | 재료 (K = Kenney 녹음, P = plinkfx 합성) | 소리 | 피크 |
| --- | --- | --- | --- |
| `ui_move` | K `metal_latch` (조금 낮춤) | 작은 쇠 걸쇠 "틱" | -20 dB |
| `ui_ok` | K `metal_click` + P 맑은 종 두 음(작게) | 쇠 "딸깍" 뒤에 종 여운 | -16 dB |
| `ui_back` | K `book_flip_3` + P 내려가는 종(아주 작게) | 책장 넘기는 소리 | -18 dB |
| `text_next` | K `book_flip_3` (짧고 작게) | 종이 넘김 | -22 dB |
| `swing` | P 바람 + K `draw_knife` | 바람 가르는 소리에 실제 칼날 스치는 소리 | -9 dB |
| `swing_big` | P 긴 바람 + K `draw_knife`(낮춤) + K `cloth_1` | 위를 더 길고 깊게, 옷자락 휘날림 | -6 dB |
| `hit` | K `knife_slice` + K `impact_plate_light` + K `impact_punch_medium`(낮은 음 자르고 작게) | 베는 소리 + 쇠판 부딪힘 | -5.5 dB |
| `hit_heavy` | K `knife_slice`(낮춤) + `chop` + `impact_plate_medium` + `impact_metal_light` + `impact_punch_medium` | 더 낮고 긴 베기 + 묵직한 쇠 충격 + 쇠 여운 | -4 dB |
| `hurt` | K `impact_plate_medium` + K `cloth` + K `impact_punch_medium`(작게) | 갑옷에 받는 충격 + 옷 쓸림 | -4.5 dB |
| `jump` | K `cloth` + K `handle_small_leather` | 옷자락과 가죽 소리 | -13 dB |
| `dash` | K `cloth_1`(빠르게) + P 바람 | 옷자락이 바람을 가름 | -8 dB |

## 둘째 묶음 (나머지 사건)

같은 원칙으로 만들었다. 가락이 있는 넷(`ult`, `wave_start`, `win`, `lose`)은 한 벌(`<이름>.ogg`), 나머지는 네 벌.

| 사건 | 재료 (K = Kenney 녹음, P = plinkfx 합성) | 소리 | 피크 |
| --- | --- | --- | --- |
| `block` | K `impact_metal_medium` + K `impact_metal_light` + P 쇠 울림 | 방패에 칼이 막히는 쇠 소리 | -6 dB |
| `enemy_die` | K `drop_leather`(낮은 음 자름) + K `cloth` + P 흩어지는 바람 | 털썩 쓰러지며 흩어짐 | -10 dB |
| `explode` | P 폭발(잡음으로만) + K `impact_mining` + K `impact_plank`·`door_close`(파편) | 폭발과 파편 | -4 dB |
| `shockwave` | P 땅 울림 + K `impact_mining`(낮춤) | 땅이 울리는 충격파 | -5 dB |
| `enemy_shot` | P 낮은 시위 + P 화살 바람 | 적의 활 | -12 dB |
| `bow` | P 높은 시위 + P 화살 바람 + K 가죽 | 아군 궁수의 활 | -10 dB |
| `arrow` | P 화살 바람(시위는 아주 작게) | 가는 화살 소리, 여러 발이 겹쳐도 시끄럽지 않게 | -14 dB |
| `gate_hit` | K `door_close`(낮춤) + K `impact_plank` + K `impact_metal_heavy` | 나무 문과 쇠 장식이 울림 | -5 dB |
| `skill` | P 솟는 바람 + K `draw_knife_3` + K `cloth` | 기를 모았다 칼을 뽑는 소리 | -8 dB |
| `tag` | P 솟는 바람 + 맑은 종 세 음 + K `cloth` | 빛이 솟는 느낌 | -10 dB |
| `ult` | P 긴 상승 → K `knife_slice`(아주 낮춤) + K `impact_plate_heavy` + K 종 + P 긴 칼 울림, 큰 홀 | 모았다가 크게 베는 한 방 | -3.5 dB |
| `wave_start` | K `impact_bell_heavy` + P 종 여운, 두 번 + P 뿔나팔(아주 작게) | 성의 경종 두 번. **북은 쓰지 않음** | -6 dB |
| `win` | P 종 네 음(솔·시·레·솔, 올라감) + K 종 타격음 | 승리의 종 | -6 dB |
| `lose` | K 종 + P 종 여운, 느리게 두 번(둘째가 더 낮음) + K 문 닫히는 소리(낮춤) | 무거운 조종 | -6 dB |

## 배경음악

디렉터가 준 일곱 곡. 원본(WAV)은 `tools/sfx/music_src/`, 게임용은 `game/music/<자리 이름>.ogg` (48 kHz 스테레오 OGG, 곡끼리 크기를 맞춤: -20 LUFS, 피크 약 -7 dBFS).
파일 이름이 곧 "쓰는 자리"라서, 곡을 바꾸고 싶으면 같은 이름으로 덮어쓰면 된다. 게임에서 트는 코드는 개발 스레드 담당.

| 파일 | 쓰는 자리 | 곡 (원본 이름) | 길이 | 고른 까닭 (수치 분석 + 제목. 귀로 듣지는 못함) |
| --- | --- | --- | --- | --- |
| `title.ogg` | 타이틀 화면 | The Royal Approach | 2:48 | 가장 느리고(약 81 bpm) 고른 세기. 위엄 있는 첫인상 |
| `mansion.ogg` | 저택(거점)과 메뉴 | The Noble Wistful Journey | 2:42 | 느긋하고(약 92 bpm) 세기 변화가 적어 오래 틀어도 덜 질림 |
| `story.ogg` | 대화(스토리) 장면 | A Vow in the Hall | 2:37 | 조용한 편이고 대사를 가리지 않을 음역 |
| `bond.ogg` | 인연(유대) 장면 | D major Duet | 3:28 | 가장 부드러운 음색. 두 악기의 이중주라 두 사람의 장면에 맞음 |
| `battle.ogg` | 일반 전투 | Gate of Valtoria | 2:04 | 가장 빠르고 밝고, 세기가 일정해 전투 내내 깔기 좋음. 제목도 성문 |
| `boss.ogg` | 보스 전투 | Crimson Rift | 2:03 | 낮은 음이 가장 많고 가장 무거움 |
| `vow.ogg` | 중요한 장면(맹세·결말 등) | The Knight's Vow | 2:52 | 세기 변화가 가장 크고 끝이 잦아듦. 평소에 깔기보다 특별한 장면용 |

게임에서 트는 방식 (`game/scripts/music.gd`, 개발 스레드 담당):

- 화면에 따라 자동으로 고른다: 타이틀 `title`, 저택·메뉴 `mansion`, 교류 홀과 `bond_*` 대본 `bond`, 그 밖의 대화 `story`, 전투 `battle`, 보스가 살아 있는 동안 `boss`.
- 곡이 바뀔 때 0.8초에 걸쳐 넘어가고, 같은 곡이면 끊지 않고 이어 튼다. 곡이 끝나면 1.5초 쉬고 처음부터.
- 음악은 효과음과 다른 버스("Music", 기본 -6 dB)로 나가고, 설정에 "배경음악"(끔/작게/보통/크게)이 있다. 승리·패배 화면에서는 30%로 줄인다.
- 대본에서 곡을 바꾸는 명령: `@bgm vow`(지정한 곡), `@bgm off`(끔), `@bgm`(그 화면의 기본 곡으로). `vow.ogg` 는 이 명령으로만 나온다.

## 아직 없는 것

캐릭터 목소리, 걸음 소리, 환경음. 필요해지면 개발 스레드에 사건 추가를 요청한다.
