# UI 부품 그림 작업 지시서 (이미지 생성 담당용)

게임 메뉴·대화창·도감 같은 화면에 붙일 **UI 장식 부품**을 만드는 일이다. Codex 같은 이미지 생성 도구가 이 문서만 읽고 작업할 수 있게 적었다.
디렉터가 고른 방향(2026-12-03): **귀족 게임에 어울리는 아주 고풍스러운 느낌.** 참고 그림은 `docs/ui_ref/ui_style_ref.jpg`.
참고 그림은 분위기만 따른다. 그대로 베끼지 말고, 같은 느낌의 새 부품을 그린다.

## 그림체와 색

- 어두운 바로크풍 장식. 오래된 청동·금빛 소용돌이 덩굴무늬(아칸서스 잎)와 깊은 와인빛 진홍 판. 판 안쪽에는 가는 금줄을 두른다.
- 포인트는 작은 붉은 장미와 상아색 백합. 많이 넣지 않는다(부품 하나에 한두 군데).
- 손으로 칠한 게임 UI 그림. 정면, **좌우 대칭**. 글자·숫자·로고·워터마크를 넣지 않는다.
- 색 (이 안에서 고른다)

  | 쓰임 | 색 |
  | --- | --- |
  | 바탕(거의 검정) | `#0E0A0C` |
  | 진홍 판 (어두움 → 밝음) | `#4A1014` → `#8E1E26` |
  | 청동 장식 | `#6E5A40` → `#A8906A` |
  | 금빛 밝은 곳 | `#D8C08C` |
  | 장미 | `#C8202A` |
  | 백합·상아 | `#EFE6D6` |

## 꼭 지킬 것

1. **배경은 투명** (PNG, 알파 채널). 부품 바깥에 검정이나 흰 바탕을 깔지 않는다.
2. **늘려 쓰는 부품은 가운데를 단순하게.** 게임에서 크기에 맞춰 가운데를 늘린다(9분할).
   그래서 장식은 네 귀퉁이·양 끝·가운데 위아래에만 두고, 그 사이 테두리는 곧은 줄과 같은 무늬가 이어지게만 그린다.
3. 부품마다 따로 한 장씩, 아래 표의 크기와 이름 그대로 저장한다. 크기는 정확히 맞추지 않아도 되지만 가로세로 비율은 지킨다.
4. 모든 부품의 장식 굵기·색·빛 방향(왼쪽 위에서 빛)이 같아야 한 세트로 보인다. 한 번에 여러 개를 그릴 수 있으면 같은 대화에서 이어서 그린다.

공통 프롬프트(영문, 각 부품 설명 앞에 붙인다):

> Ornate dark baroque game UI element for an aristocratic medieval fantasy game, antique bronze and gold filigree scrollwork with acanthus leaves, deep wine-crimson velvet panel with a thin inner gold line, small red rose and ivory lily accents used sparingly, elegant, noble and old-fashioned, hand-painted game UI asset, front view, perfectly symmetrical, light from the upper left, isolated on a transparent background, no text, no letters, no numbers, no logo, no watermark.

## 부품 목록

저장 위치: `game/art/ui/kit/raw/<이름>.png`

| 이름 | 크기(비율) | 쓰이는 곳 | 부품 설명 (프롬프트에 덧붙일 영문) |
| --- | --- | --- | --- |
| `panel_frame` | 1024×1024 (1:1) | 창·능력치 창 테두리 | A square ornate window frame: bronze scrollwork ornaments on the four corners and small crests at the middle of each edge, straight thin gold double lines between them, the inside of the frame left fully transparent. |
| `title_plate` | 1536×384 (4:1) | 화면 제목, 큰 이름판 | A long horizontal title plate: a dark crimson velvet bar with a thin inner gold line, large baroque scrollwork at both ends, a small crest ornament centered above and below, the long middle part of the bar plain and empty. |
| `name_plate` | 768×192 (4:1) | 대화창의 이름표 | A small horizontal name plate: a crimson bar with a thin gold border and small scroll curls at both ends, plain empty middle. |
| `dialog_frame` | 2048×512 (4:1) | 대화창 | A wide dialogue box frame: a dark near-black translucent-looking panel with a thin gold double border, baroque corner ornaments on all four corners and a small rose-and-lily ornament at the top center, long plain straight edges. |
| `divider_simple` | 1536×96 (16:1) | 짧은 구분선 | A thin horizontal gold divider line fading out at both ends, with one tiny ornate diamond-shaped ornament in the center. |
| `divider_floral` | 1536×256 (6:1) | 큰 구분 장식 | A horizontal ornamental divider: a cluster of red roses and ivory lilies with crimson leaves in the center, thin gold lines extending to both sides, small bronze scroll ornaments at both ends. |
| `corner` | 512×512 (1:1) | 화면 네 귀퉁이 장식 | A single top-left corner ornament: bronze baroque scrollwork curling along the top and left edges, one small red rose at the corner. (Only the top-left corner; it will be mirrored for the others.) |
| `button` | 768×192 (4:1) | 버튼 (보통) | A horizontal button: a dark crimson bar with a bronze border and small scroll ends, plain empty middle. |
| `button_hover` | 768×192 (4:1) | 버튼 (골랐을 때) | The same horizontal button in its selected state: brighter gold border, slightly brighter crimson with a soft warm glow, plain empty middle. |
| `medallion` | 512×512 (1:1) | 초상·아이콘 테두리 | A round medallion frame: bronze baroque oval frame with a small crest on top, small roses on both sides, the inside of the circle left fully transparent. |

## 끝나면

- 만든 파일 목록과, 세트로 어울리지 않아 보이는 부품이 있으면 그 이름을 알려 준다.
- 저장소에 올릴 때는 브랜치 `claude/ecstatic-cori-vi3q6b` 에 커밋한다. `game/art/ui/kit/raw/` 와 이 문서 말고는 건드리지 않는다.
- 이후 일러스트 스레드가 부품을 다듬어(가장자리 정리, 9분할 자리 표시) `game/art/ui/kit/` 에 넣고, 개발 스레드가 화면에 붙인다.
