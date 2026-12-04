# 영상

게임 속 영상과 홍보 영상의 규격·목록. 영상 스레드가 관리한다. 기준은 `docs/STANDARDS.md`.

## 폴더

| 폴더 | 내용 |
| --- | --- |
| `assets/src/video/<이름>/` | 원본(생성 도구가 준 그대로)과 확인용 mp4 |
| `game/video/` | 게임에 넣는 파일. Godot 이 바로 재생하는 **Ogg Theora(`.ogv`)** 로 둔다 |

화면에 영상을 붙이는 코드는 개발 스레드가 넣는다.

## 규격

- 크기 1920×1080, 소리 없음(음악·효과음은 게임이 따로 튼다).
- 반복 영상은 끝 장면이 첫 장면으로 자연스럽게 이어져야 한다. 카메라는 고정(로고·메뉴 자리가 그림에 맞춰져 있기 때문).
- 게임용 변환: `ffmpeg -i <확인용>.mp4 -c:v libtheora -q:v 8 -an game/video/<이름>.ogv`

## 도구 (디렉터 결정, 2026-12-04)

- 영상 생성은 **Higgsfield** 를 쓴다. 크레딧이 드니 한 편씩 뽑고, 뽑기 전에 비용을 견준다.
- 그림 생성은 종전대로 Codex/GPT.

## 목록

| 이름 | 쓰는 곳 | 상태 | 파일 |
| --- | --- | --- | --- |
| `title_loop` | 타이틀 화면 배경(`game/art/ui/title/title.webp` 자리) | 시안 1 — 디렉터 승인(2026-12-04), 타이틀에 붙음(`menus.gd`). 실제 화면에서 반복 지점 확인은 남음 | `game/video/title_loop.ogv` (8.04초, 25fps, 201장) |
| `bond_loop` | 교류 화면의 방 배경(`docs/MIRROR_ROOM.md` "영상으로") | 디렉터가 직접 만든 영상을 일러스트 스레드가 반복용으로 다듬음(2026-12-04). 붙이는 일은 개발 스레드에 요청됨 | `game/video/bond_loop.ogv` (13.7초, 24fps, 329장) |

- `bond_loop` 원본: `assets/src/video/bond/bond_room_director.mp4` (3840×2160, 14.2초), 확인용 `bond_loop.mp4`. 끝 12장을 처음 12장과 섞어 반복시켰다.
- 반복 만들기 도구: `tools/video_loop.py` (끝과 처음을 섞어 잇는다. 크게 움직이는 것이 있으면 두 겹으로 비칠 수 있으니 결과를 꼭 눈으로 본다).

### title_loop 시안 1

- 원본 그림: `game/art/ui/title/title.webp` 를 첫 장면이자 끝 장면으로 넣었다.
- 모델: MAGI-2, 1080p, 8초, 소리 없음. 20 크레딧.
- 움직이는 것: 망토·리본·머리카락(바람), 나뭇잎, 구름, 골짜기 안개, 폭포, 햇살. 카메라와 도시·성은 고정.
- 요청 글(영어 그대로):
  > Living illustration, seamless loop. Locked-off static camera, no zoom, no pan, no cuts; composition stays exactly identical to the first frame. A steady breeze from the right: the long dark cape with red lining billows and ripples in slow waves, the thin ribbon flutters, the hair sways gently. The man holds his pose with arm extended, only subtle breathing; his face stays hidden under his hair. Green leaves drift across the frame on the wind. Clouds move slowly across the sky, mist flows slowly through the valley below, waterfalls flow, sunbeams and lens flare shimmer softly. The city, bridges and castle stay perfectly still and unchanged. Keep the anime painted style, colors and all details unchanged. No text. The final frame matches the first frame exactly.
- 다듬기: 마지막 한 장만 떼어 그대로 반복시켰다(끝 장면과 첫 장면의 차이가 이웃한 두 장의 차이와 같은 수준). 앞뒤를 겹쳐 잇는 방법은 망토가 두 겹으로 비쳐서 쓰지 않았다.
- 파일: `assets/src/video/title/title_magi2_raw.mp4`(원본), `title_loop.mp4`(확인용), `game/video/title_loop.ogv`(게임용).
- 붙일 때(개발 스레드): 타이틀에서 `title.webp` 대신 이 영상을 반복 재생하고 그 위에 로고와 메뉴를 그대로 그린다. 영상을 못 읽으면 `title.webp` 로 돌아간다. 영상의 색이 원본 그림과 아주 조금 다르므로 그림과 영상을 섞어 쓰지 않는다.
