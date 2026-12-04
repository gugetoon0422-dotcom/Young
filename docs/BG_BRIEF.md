# 배경 그림 작업 지시서 (이미지 생성 담당용)

대화 화면(비주얼노벨 파트)에 쓰는 배경 그림을 만드는 일이다. Codex 같은 이미지 생성 도구가 이 문서만 읽고 작업할 수 있게 적었다.
전투 화면의 도트 배경은 이 문서의 대상이 아니다(규칙이 다르다: `docs/ART_RULES.md`).

## 만들 것

- 아래 표의 배경을 한 장씩 만든다. **가로 16:9, 1920×1080 이상**(권장 2560×1440 또는 3840×2160), PNG 또는 WebP.
- 저장 위치와 파일 이름: `game/bg/<이름>.png` (또는 `.webp`, `.jpg`). 이름은 표의 "이름" 그대로. 이 파일이 있으면 게임이 자동으로 쓴다.
- 이미 파일이 있는 이름은 덮어쓰지 않는다. 다시 만들 때는 `<이름>_v2.png` 처럼 따로 저장하고 알린다.

## 공통 그림체

- 일본 라이트노벨·비주얼노벨 풍의 **배경 일러스트**. 인물 일러스트(`game/illust/*.webp`)와 한 화면에 놓이므로 그 화풍(선이 깔끔한 애니메이션풍 채색, 부드러운 빛)에 맞춘다.
- **사람·동물·글자·로고·워터마크를 넣지 않는다.** 빈 무대만 그린다.
- 화면 아래 1/3 은 대사창이 덮는다. 중요한 볼거리는 위쪽 2/3 에 둔다.
- 인물이 화면 좌·중·우에 서므로, 가운데가 너무 복잡하거나 밝지 않게 한다. 채도와 대비는 인물보다 한 단계 낮춘다.
- 세계: 중세풍 판타지. 다섯 나라가 있는 대륙. 영주의 영지는 하르트발 왕국 서쪽 끝의 새 개척 영지다(자세히는 `docs/story/world.md`, `docs/story/countries.md`).

공통 프롬프트(영문, 각 장면 설명 앞에 붙인다):

> Anime visual novel background illustration, light-novel style, clean painterly rendering, soft cinematic lighting, medieval high-fantasy world, highly detailed environment, wide 16:9 composition, empty scene with no people, no animals, no text, no logo, no watermark, slightly muted saturation so that character sprites stand out, main points of interest in the upper two thirds of the frame.

## 장면 목록

| 이름 | 쓰이는 곳 | 장면 설명 (프롬프트에 덧붙일 영문) |
| --- | --- | --- |
| `mansion` | 영주의 저택 집무실 (프롤로그, 저택 대화) | The study of a young lord in a modest frontier manor: tall arched windows with warm evening light, a wooden desk with maps and letters, bookshelves, a banner on the wall, polished wooden floor. |
| `yard` | 저택 훈련장 (교류 이야기) | A small training yard behind a frontier manor on a clear afternoon: wooden practice dummies, a weapon rack, stone wall with ivy, blue sky. |
| `town` | 영지 전경 | View from a manor balcony over a newly settled frontier town: timber houses, fields, a river, a stone wall in the distance, wilderness beyond, morning light. |
| `gate` | 성문 앞, 해 질 녘 (1장 전투 전후) | Outside the stone gate and rampart of a frontier domain at dusk: a dirt road leading away into wild plains, purple and orange sky, long shadows, banners on the wall. |
| `night` | 성문 앞, 밤 | The same frontier gate and rampart at night: torches on the wall, a large pale moon, dark plains, cold blue tones. |
| `forest` | 숲길 (1-2) | A forest road at dawn with drifting mist, tall old trees, shafts of light, a narrow wagon track. |
| `rift` | 첫 대균열이 열린 하늘 (1-5 뒤) | The plains before a frontier rampart under a sky torn open by a huge glowing violet crack, a dimensional rift, with faint light leaking down, ominous clouds swirling around it. |
| `camp` | 원정대 야영지 (2장) | A large expedition camp at night: rows of tents, campfires, banners of several different kingdoms, supply wagons, starry sky. |
| `pass` | 안개 낀 고갯길 (2-2) | A foggy mountain pass: a stone-paved road winding between cliffs, a broken watchtower, pale daylight through the mist. |
| `sabria` | 카자린의 수도 사브리아 (3장) | A southern port capital called "the city of a hundred harbors": countless piers and sailing ships, white and sand-colored buildings with colorful awnings, windmills and wind banners, bright sea, warm sunlight. |
| `eladion` | 루미에르의 수도 엘라디온 (4장) | A radiant capital city of magic with floating islands above it, white spires and a great mage tower, a faint shimmering dome-like barrier in the sky, golden light. |
| `aelind` | 거목 속의 도시 아엘린드 | A city built inside and around a colossal ancient tree: wooden walkways and houses along giant branches, lanterns, green filtered light. |
| `bond_salon` | 영지 내부 귀족 교류실 (2026-12-05 요청) | An intimate noble salon with a calm burgundy damask center wall, two tall gilded arched windows, ivory climbing roses, a warm manor garden outside, and softly blurred flowers in the foreground. Leave the center empty for separately placed mirror and seated lord sprites; no characters or furniture baked into the background. |

장면이 더 필요해지면 스토리 스레드가 이 표에 줄을 더한다.

### 교류실 분리 배경

`game/bg/bond_salon.png`는 2560×1440 합본이다. 깊이 효과용으로 정원·실내·창가 장미·햇살·전경 장미를 각각 분리한 2880×1620 PNG와 배치값을 [`game/bg/bond_salon_layers/`](../game/bg/bond_salon_layers/README.md)에 두었다. 영주와 의자는 그리지 않았다. **기존 교류방에 자동 연결되지는 않는다.** 개발 스레드에서 manifest의 이동량·공통 원점에 맞춰 연결한다. 원본, 실제 층을 합친 미리보기, 움직임 영상도 같은 폴더에 있다.

## 끝나면

- 만든 파일 목록과, 그림체가 서로 어긋나 보이는 장이 있으면 그 이름을 알려 준다.
- 저장소에 올릴 때는 브랜치 `claude/ecstatic-cori-vi3q6b` 에 커밋한다. 이 폴더(`game/bg/`)와 이 문서 말고는 건드리지 않는다.
- 확인: `godot --path game -- --scene=prologue` 로 대화 화면에서 `mansion` 배경이 바뀌었는지 볼 수 있다.
