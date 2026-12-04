# 효과음

게임 코드는 "무슨 일이 일어났는지"(사건 이름)만 알리고, 그 이름의 파일이 `game/sfx/` 에 있으면 소리가 난다.
소리를 고르고 만들어 넣는 일은 **효과음 스레드**가 맡는다. 코드에 새 사건을 넣는 일은 개발 스레드에 요청한다.

## 넣는 법

- 파일: `game/sfx/<사건 이름>.ogg` (또는 `.wav`). 48 kHz, 모노 권장.
- 같은 사건에 `<이름>_0.ogg` ~ `<이름>_3.ogg` 처럼 여러 벌을 두면 돌아가며 골라, 같은 소리가 되풀이되지 않는다.
- 파일이 없는 사건은 조용히 넘어간다. 하나씩 채워 넣으면 된다.
- 같은 사건이 0.03초 안에 또 오면 건너뛰고, 동시에 12개까지만 낸다(`game/scripts/sfx.gd`).
- 음량은 설정의 "효과음"을 따른다.

## 소리 재료: plinkfx

[plinkfx](https://github.com/maximilianfeix/plinkfx) — 코드로 만든 게임 효과음 274종. **소리는 CC0(공개 저작물), 도구는 MIT.** 상업 이용 가능, 표기 불필요.

```bash
npx plinkfx render coin -o coin.wav        # 소리 하나
npx plinkfx export out/ --variants          # 전부, 네 벌씩 (OGG 는 --format both, ffmpeg 필요)
```

소리마다 숫자 몇 개(파형·주파수·길이 등)로 되어 있어 고쳐서 우리 게임에 맞는 소리를 만들 수 있다.
고친 소리의 정의는 `tools/sfx/` 에 두어 다시 만들 수 있게 한다.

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

## 지금 들어 있는 소리 (첫 묶음, 3판)

디렉터의 평에 따라 두 번 다시 만들었다. 지금까지 정해진 원칙:

- 1판 평 "싸구려, 플래시 게임 같다" → **마른 소리를 그대로 쓰지 않는다.** `tools/sfx/post.py` 가 돌로 지은 방의 울림(잔향)을 입힌다. 삐 소리·튕기는 현 소리는 쓰지 않는다.
- 2판 평 "피격·클릭이 별로, 북소리 같은 게 싫다" → **"둥" 하는 낮은 음을 쓰지 않는다.** 음이 떨어지는 사인파(`sine` 의 `to`)와 낮은 `modal`(나무·북 울림)은 북처럼 들리므로 타격·UI 에 넣지 않는다. 무게는 잡음(pink·brown)과 쇠 울림으로 낸다.
- UI 는 작고 짧게. 낮은 "톡"이 아니라 가는 "틱"과 맑은 종.

사건마다 네 벌(`_0`~`_3`), 48 kHz 모노 OGG. 정의는 `tools/sfx/defs/<사건>.json`, 목표 음량과 방 종류는 `tools/sfx/events.tsv`.
다시 만들기: `bash tools/sfx/build.sh` (전부) 또는 `bash tools/sfx/build.sh hit jump` (고른 것만). `PREVIEW=파일.mp3` 를 앞에 붙이면 이어 붙인 미리듣기도 나온다. node, ffmpeg, python3 + numpy 가 필요하다.

| 사건 | 바탕 (plinkfx) | 3판의 소리 | 길이 | 피크 |
| --- | --- | --- | --- | --- |
| `ui_move` | `click`, `tick` | 가는 "틱" (작은 걸쇠 느낌) | 0.3초 | -20 dB |
| `ui_ok` | `gem` | 맑은 종 두 음(도→솔), 짧게 | 1.1초 | -16 dB |
| `ui_back` | `gem` | 부드럽게 내려가는 종 두 음(솔→도) | 1.0초 | -17 dB |
| `text_next` | `tick` | 아주 작은 틱 | 0.3초 | -23 dB |
| `swing` | `swing` | 좁은 대역의 바람이 빠르게 올라갔다 내려옴 + 칼날의 휘파람 소리 | 0.5초 | -9 dB |
| `swing_big` | `whoosh` | 위를 더 길고 낮게, 큰 방 울림 | 1.1초 | -6 dB |
| `hit` | `stab`, `sword-hit` | 베는 날 소리 "촥" + 찢기는 소리 + 칼날 여운 | 0.6초 | -5.5 dB |
| `hit_heavy` | `stab`, `sword-hit` | 위를 더 길게, 두 번 갈라짐, 긴 칼 울림 | 1.2초 | -4 dB |
| `hurt` | `punch`, `block`, `chains-rattle` | 둔한 충격 + 갑옷이 덜그럭거림 | 0.7초 | -4.5 dB |
| `jump` | `toss` | 옷자락 스치는 소리 | 0.6초 | -12 dB |
| `dash` | `dash` | 낮고 빠른 바람 | 0.6초 | -8 dB |

길이는 울림 꼬리까지 포함한 값이다(본 소리는 훨씬 짧다).

## 남은 사건의 후보 (아직 넣지 않음)

| 사건 | plinkfx 후보 | 메모 |
| --- | --- | --- |
| `block` | `block`, `sword-clash`, `sword-hit` | `block` 이 둔한 쇠 소리라 잘 맞음 |
| `skill` | `spell-cast`, `sword-draw`, `charge-up` | `charge-up` 은 전자음이 강해 고쳐야 함 |
| `ult` | `summon`, `level-up`, `lightning` | 여러 겹을 섞어 새로 만들 예정 |
| `tag` | `summon`, `harp`, `teleport` | 하프 + 솟는 바람 |
| `enemy_die` | `body-fall`, `creature-die`, `debris` | 원래 `enemy-die` 는 8비트라 쓰지 않음 |
| `explode` | `explosion-small`, `explosion` | crunch 겹만 빼면 됨 |
| `enemy_shot` | `bow-twang`, `toss` | |
| `arrow` | `bow-twang`(높게), `arrow-hit` | 여러 발이 겹치므로 짧고 작게 |
| `shockwave` | `shockwave`, `explosion-distant`, `rock-crumble` | 톱니파 겹을 빼고 땅 울림 위주로 |
| `gate_hit` | `door-heavy`(쾅 부분), `crate-break`, `arrow-hit` | 나무 + 쇠 |
| `wave_start` | `boss-intro`, `round-start` | 낮은 금관 느낌으로 뿔나팔 두 음 |
| `win` | `victory`, `level-complete`, `harp` | 네모파를 현·금관 느낌으로 바꿈 |
| `lose` | `game-over`, `boss-intro` | 낮게 내려가는 세 음 |

## 아직 없는 것

배경 음악, 캐릭터 목소리, 걸음 소리, 환경음. 필요해지면 개발 스레드에 사건 추가를 요청한다.
