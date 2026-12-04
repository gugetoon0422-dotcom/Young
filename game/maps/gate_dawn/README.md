# gate_dawn — 1-1 채색 무대

8개 배경 층과 성문·발판 부품입니다. 지면은 y870, 성문 공격면 기준은 x288입니다.

- 최신 거리감 개정·장면 미리보기: [`gate_dawn_depth`](../../../handoff/map/받은그림/gate_dawn_depth/README.md)
- 시네마틱 성문 원본: [`gate_dawn_cinematic_gate`](../../../handoff/map/받은그림/gate_dawn_cinematic_gate/README.md)
- 배경 6층의 생성 원본: [`gate_dawn_painted`](../../../handoff/map/받은그림/gate_dawn_painted/README.md)
- `stages.gd`의 1-1에 `"map": "gate_dawn"`이 연결되어 있습니다. 1-1에는 발판을 배치하지 않습니다.
- 실행: `--stage=1-1`. 외부 폴더 검수에는 `--mapdir=<폴더의 절대 경로>`를 사용할 수 있습니다.

이 파일들은 채색 일러스트이며 부드러운 알파를 유지합니다. 도트화나 색 수 축소를 하지 않습니다.

하늘0 / 산0.25 / 안개0.34 / 먼 숲0.42 / 들판0.6 / 지면1 / 낮은 전경1.15 / 흐린 맨 앞1.4입니다. 안개는 별도 PNG이며 카메라 이동에만 반응합니다. 기존 로더의 `file`·`scroll`만 사용합니다.
