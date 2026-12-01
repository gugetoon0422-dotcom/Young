# game — Godot 프로젝트 (4.7.2)

Godot에서 `project.godot`을 열고 F5로 실행한다.

지금 들어 있는 것은 **전투 캐릭터 제작 방식 시험판**이다: 부위별 그림을 뼈대에 붙여 움직이는 방식을 아델하이트 한 명으로 시험한다.

- 조작: `A` `D` 이동, `Space` 점프(2단), `J` 공격(4연타), `W`+`J` 띄우기, `K` 스킬, `Shift` 대시
- `scripts/anims.gd` — 자세와 기술 데이터. 동작을 고치려면 여기 숫자를 바꾼다.
- `scripts/rig.gd` — 뼈대와 부위 그림 조립, 머리카락·치마 흔들림.
- `scripts/player.gd` — 조작과 상태.
- `scripts/fx.gd` — 참격·불꽃 이펙트.
- `art/adel/` — 부위별 그림. 지금은 `tools/gen_parts_adel.py`로 만든 임시 그림이다.

실행 옵션 (`--` 뒤에 적는다): `--demo` 자동 시연, `--sheet` 자세 모음, `--shot=<파일>` 화면 저장 후 종료.
