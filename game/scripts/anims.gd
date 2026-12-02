class_name Anims
## 동작 데이터. 자세(관절 각도)와 기술(자세를 시간순으로 이은 것)을 값으로 적는다.
## 각도 단위는 도(°)이며, 캐릭터가 바라보는 쪽으로 움직이는 방향이 +다.
##   torso/head : 앞으로 숙이면 +
##   afu/afl    : 앞팔(무기 든 팔) 위/아래. abu/abl 은 뒤팔 (아래쪽은 위쪽에 대한 상대 각도)
##   lfu/lfl    : 앞다리 위/아래. lbu/lbl 은 뒷다리 (무릎이 굽으면 -)
##   wp         : 손목 기준 무기 각도
##   px/py      : 골반 위치 이동, 1920×1080 화면의 도트 단위 (py + 는 몸을 낮춤)
##
## 연출 규칙: 예비 동작은 짧게, 베는 순간은 중간 과정 없이 한 번에("snap"), 그 뒤는 길게 멈춘다.

const BASE := {
	"px": 0.0, "py": 0.0, "torso": 2.0, "head": 0.0,
	"afu": 14.0, "afl": 34.0, "wp": 14.0, "abu": -12.0, "abl": 20.0,
	"lfu": 12.0, "lfl": -8.0, "lbu": -14.0, "lbl": -6.0,
}

const P := {
	"idle": {},
	"jump": {"torso": 6.0, "lfu": 58.0, "lfl": -84.0, "lbu": -6.0, "lbl": -40.0, "afu": 40.0, "afl": 30.0, "abu": -44.0, "abl": 26.0},
	"fall": {"torso": -6.0, "head": 6.0, "lfu": 24.0, "lfl": -24.0, "lbu": -28.0, "lbl": -52.0, "afu": 68.0, "afl": 22.0, "wp": -16.0, "abu": -86.0, "abl": 16.0},
	"land": {"py": 21.0, "torso": 14.0, "lfu": 52.0, "lfl": -88.0, "lbu": 26.0, "lbl": -76.0, "abu": -30.0},
	"dash": {"torso": 46.0, "head": -30.0, "py": 15.0, "lfu": 64.0, "lfl": -70.0, "lbu": -62.0, "lbl": -14.0, "afu": -52.0, "afl": 14.0, "wp": -16.0, "abu": -76.0, "abl": 10.0},
	"hurt": {"torso": -22.0, "head": -10.0, "px": -9.0, "lfu": 30.0, "lfl": -22.0, "lbu": -4.0, "lbl": -32.0, "afu": -16.0, "afl": 30.0, "abu": -54.0, "abl": 40.0},
	"down": {"py": 42.0, "torso": 58.0, "head": 20.0, "lfu": 80.0, "lfl": -150.0, "lbu": 30.0, "lbl": -110.0, "afu": 60.0, "afl": 40.0, "wp": 40.0, "abu": 20.0, "abl": 50.0},
	# 1타: 위에서 비스듬히 내려 벤다
	"g1w": {"torso": -12.0, "head": 6.0, "afu": 200.0, "afl": 24.0, "wp": 26.0, "abu": 24.0, "abl": 36.0, "px": -6.0, "lfu": 4.0, "lbu": -6.0},
	"g1h": {"torso": 24.0, "head": -12.0, "afu": 42.0, "afl": 6.0, "wp": 12.0, "abu": -66.0, "abl": 16.0, "px": 18.0, "py": 9.0, "lfu": 46.0, "lfl": -30.0, "lbu": -38.0, "lbl": -6.0},
	"g1e": {"torso": 20.0, "head": -10.0, "afu": 30.0, "afl": 6.0, "wp": 18.0, "abu": -58.0, "abl": 18.0, "px": 18.0, "py": 9.0, "lfu": 44.0, "lfl": -30.0, "lbu": -36.0, "lbl": -6.0},
	# 2타: 아래에서 위로 올려 벤다
	"g2w": {"torso": 24.0, "head": -10.0, "afu": -30.0, "afl": 10.0, "wp": 8.0, "abu": 34.0, "abl": 46.0, "py": 12.0, "lfu": 40.0, "lfl": -40.0, "lbu": -26.0, "lbl": -20.0},
	"g2h": {"torso": -10.0, "head": 6.0, "afu": 172.0, "afl": 8.0, "wp": 4.0, "abu": -74.0, "abl": 12.0, "px": 21.0, "py": -3.0, "lfu": 42.0, "lfl": -16.0, "lbu": -40.0, "lbl": -4.0},
	"g2e": {"torso": -6.0, "head": 4.0, "afu": 150.0, "afl": 14.0, "wp": 8.0, "abu": -64.0, "abl": 14.0, "px": 21.0, "lfu": 38.0, "lfl": -16.0, "lbu": -36.0, "lbl": -4.0},
	# 가로 베기: 등을 보일 만큼 틀었다가(hsw) → 검이 화면 앞쪽을 스치고(hsm) → 가슴을 연 채 앞으로 뻗어 멈춘다(hsh)
	# 몸통·무기·팔은 그 장면용 그림으로 바꿔 끼운다 ("parts"). 그림이 없는 캐릭터는 기본 그림으로 보인다.
	"hsw": {"torso": -10.0, "head": 8.0, "afu": -80.0, "afl": -25.0, "wp": -5.0, "abu": 40.0, "abl": 30.0, "px": -6.0, "py": 9.0, "lfu": 30.0, "lfl": -35.0, "lbu": -20.0, "lbl": -15.0,
		"parts": {"torso": "torso_back"}},
	"hsm": {"torso": 6.0, "head": -2.0, "afu": 16.0, "afl": 10.0, "wp": 10.0, "abu": -10.0, "abl": 30.0, "px": 6.0, "py": 12.0, "lfu": 42.0, "lfl": -44.0, "lbu": -32.0, "lbl": -8.0,
		"parts": {"wp": "weapon_fore", "afl": "arm_lower_fore"}},
	"hsh": {"torso": 16.0, "head": -10.0, "afu": 96.0, "afl": 15.0, "wp": 5.0, "abu": -44.0, "abl": 20.0, "px": 18.0, "py": 12.0, "lfu": 50.0, "lfl": -45.0, "lbu": -42.0, "lbl": -4.0,
		"parts": {"torso": "torso_front"}},
	"hse": {"torso": 12.0, "head": -8.0, "afu": 86.0, "afl": 15.0, "wp": 8.0, "abu": -40.0, "abl": 22.0, "px": 18.0, "py": 10.0, "lfu": 48.0, "lfl": -45.0, "lbu": -40.0, "lbl": -4.0,
		"parts": {"torso": "torso_front"}},
	# 3타: 찌르기 (당김 → 뻗음)
	"g3w": {"torso": 12.0, "head": -4.0, "afu": 16.0, "afl": 124.0, "wp": -50.0, "abu": 34.0, "abl": 56.0, "px": -6.0, "py": 12.0, "lfu": 34.0, "lfl": -42.0, "lbu": -22.0, "lbl": -26.0},
	"g3h": {"torso": 34.0, "head": -26.0, "afu": 122.0, "afl": 2.0, "wp": 0.0, "abu": -84.0, "abl": 6.0, "px": 39.0, "py": 18.0, "lfu": 66.0, "lfl": -52.0, "lbu": -58.0, "lbl": -2.0},
	"g3m": {"torso": 28.0, "head": -20.0, "afu": 70.0, "afl": 96.0, "wp": -48.0, "abu": -62.0, "abl": 18.0, "px": 30.0, "py": 18.0, "lfu": 62.0, "lfl": -52.0, "lbu": -54.0, "lbl": -4.0},
	# 4타: 등을 보일 만큼 틀었다가, 몸을 길게 눕히며 크게 휩쓴다
	"g4w": {"torso": -24.0, "head": 10.0, "afu": -70.0, "afl": 24.0, "wp": -30.0, "abu": 120.0, "abl": 40.0, "px": -12.0, "py": 9.0, "lfu": 20.0, "lfl": -30.0, "lbu": -10.0, "lbl": -24.0},
	"g4h": {"torso": 52.0, "head": -40.0, "afu": 150.0, "afl": 0.0, "wp": 0.0, "abu": -96.0, "abl": 4.0, "px": 54.0, "py": 33.0, "lfu": 76.0, "lfl": -66.0, "lbu": -70.0, "lbl": 0.0},
	"g4e": {"torso": 46.0, "head": -36.0, "afu": 122.0, "afl": 4.0, "wp": 6.0, "abu": -88.0, "abl": 8.0, "px": 54.0, "py": 33.0, "lfu": 74.0, "lfl": -66.0, "lbu": -68.0, "lbl": 0.0},
	# 띄우기: 몸을 낮췄다가 솟구치며 올려 벤다
	"upw": {"torso": 30.0, "py": 24.0, "afu": -36.0, "afl": 8.0, "wp": 16.0, "lfu": 56.0, "lfl": -92.0, "lbu": 14.0, "lbl": -70.0, "abu": 20.0, "abl": 40.0},
	"uph": {"torso": -16.0, "head": 14.0, "py": -9.0, "afu": 188.0, "afl": 4.0, "wp": 0.0, "abu": -62.0, "abl": 8.0, "lfu": 34.0, "lfl": -56.0, "lbu": -32.0, "lbl": -18.0},
	# 공중 베기
	"aw": {"torso": -12.0, "afu": 196.0, "afl": 18.0, "wp": 26.0, "lfu": 54.0, "lfl": -76.0, "lbu": -8.0, "lbl": -52.0, "abu": 14.0},
	"ah": {"torso": 28.0, "head": -14.0, "afu": 34.0, "afl": 4.0, "wp": 16.0, "lfu": 18.0, "lfl": -28.0, "lbu": -54.0, "lbl": -30.0, "abu": -74.0},
}

## 기술: len 길이(초), cancel 다음 입력을 받는 시점, lunge 전진 속도(도트/초)
## keys  [시각, 자세, "snap" 이면 그 시각에 한 번에 넘어감]
## hits  타격 판정(도트). arcs 참격 궤적(각도는 화면 기준: 0 정면, -90 위, 90 아래)
## lines 한 박자 늦게 그어지는 직선 [시각, 각도, 길이]. thrusts 찌르기 섬광 시각
const MOVES := {
	"g1": {"len": 0.34, "cancel": 0.17, "lunge": 270.0, "keys": [[0.0, "g1w"], [0.08, "g1h", "snap"], [0.34, "g1e"]],
		"hits": [{"t": 0.08, "x": 138.0, "y": -132.0, "w": 258.0, "h": 210.0, "dmg": 8, "kb": 180.0, "lift": 0.0, "stop": 0.04}],
		"arcs": [{"t": 0.08, "a0": -120.0, "a1": 56.0, "r": 222.0}]},
	# 2타: 가로 베기 (시험). flat 은 참격 궤적을 눕히는 정도(1 = 세로 원, 작을수록 납작한 가로 타원)
	"g2": {"len": 0.38, "cancel": 0.2, "lunge": 240.0, "keys": [[0.0, "hsw"], [0.07, "hsm", "snap"], [0.12, "hsh", "snap"], [0.38, "hse"]],
		"hits": [{"t": 0.09, "x": 150.0, "y": -126.0, "w": 330.0, "h": 150.0, "dmg": 8, "kb": 150.0, "lift": 0.0, "stop": 0.04}],
		"arcs": [{"t": 0.07, "a0": 178.0, "a1": -18.0, "r": 250.0, "flat": 0.3, "big": true}]},
	"g3": {"len": 0.46, "cancel": 0.30, "lunge": 450.0, "keys": [[0.0, "g3w"], [0.07, "g3h", "snap"], [0.12, "g3m", "snap"], [0.16, "g3h", "snap"], [0.21, "g3m", "snap"], [0.25, "g3h", "snap"], [0.46, "g3h"]],
		"hits": [{"t": 0.07, "x": 180.0, "y": -144.0, "w": 330.0, "h": 102.0, "dmg": 5, "kb": 72.0, "lift": 0.0, "stop": 0.03},
			{"t": 0.16, "x": 180.0, "y": -144.0, "w": 330.0, "h": 102.0, "dmg": 5, "kb": 72.0, "lift": 0.0, "stop": 0.03},
			{"t": 0.25, "x": 180.0, "y": -144.0, "w": 330.0, "h": 102.0, "dmg": 6, "kb": 240.0, "lift": 0.0, "stop": 0.05}],
		"thrusts": [0.07, 0.16, 0.25]},
	"g4": {"len": 0.74, "cancel": 0.52, "lunge": 570.0, "keys": [[0.0, "g3h"], [0.14, "g4w"], [0.20, "g4h", "snap"], [0.74, "g4e"]],
		"hits": [{"t": 0.20, "x": 162.0, "y": -120.0, "w": 450.0, "h": 288.0, "dmg": 20, "kb": 660.0, "lift": 570.0, "stop": 0.13, "shake": 5.0, "heavy": true}],
		"arcs": [{"t": 0.20, "a0": -168.0, "a1": 28.0, "r": 336.0, "big": true}],
		"lines": [[0.30, -38.0, 1260.0], [0.36, 38.0, 1260.0]]},
	"up": {"len": 0.5, "cancel": 0.26, "lunge": 60.0, "rise": 1200.0, "keys": [[0.0, "upw"], [0.08, "uph", "snap"], [0.5, "fall"]],
		"hits": [{"t": 0.08, "x": 108.0, "y": -192.0, "w": 240.0, "h": 360.0, "dmg": 10, "kb": 42.0, "lift": 1230.0, "stop": 0.07}],
		"arcs": [{"t": 0.08, "a0": 80.0, "a1": -126.0, "r": 276.0, "big": true}]},
	"a1": {"len": 0.32, "cancel": 0.15, "lunge": 0.0, "air": true, "keys": [[0.0, "aw"], [0.07, "ah", "snap"], [0.32, "fall"]],
		"hits": [{"t": 0.07, "x": 126.0, "y": -132.0, "w": 258.0, "h": 252.0, "dmg": 8, "kb": 90.0, "lift": 330.0, "stop": 0.04}],
		"arcs": [{"t": 0.07, "a0": -120.0, "a1": 62.0, "r": 228.0}]},
	"a2": {"len": 0.32, "cancel": 0.15, "lunge": 0.0, "air": true, "keys": [[0.0, "g2w"], [0.07, "g2h", "snap"], [0.32, "fall"]],
		"hits": [{"t": 0.07, "x": 126.0, "y": -156.0, "w": 258.0, "h": 252.0, "dmg": 8, "kb": 90.0, "lift": 360.0, "stop": 0.04}],
		"arcs": [{"t": 0.07, "a0": 74.0, "a1": -112.0, "r": 234.0}]},
	# 태그 어택: 교대해 들어오며 바로 내리긋는다
	"tag": {"len": 0.6, "cancel": 0.34, "lunge": 630.0, "keys": [[0.0, "g4w"], [0.05, "g4h", "snap"], [0.6, "g4e"]],
		"hits": [{"t": 0.05, "x": 150.0, "y": -120.0, "w": 450.0, "h": 300.0, "dmg": 18, "kb": 600.0, "lift": 510.0, "stop": 0.1, "shake": 4.0, "heavy": true}],
		"arcs": [{"t": 0.05, "a0": -150.0, "a1": 40.0, "r": 312.0, "big": true}],
		"lines": [[0.16, -30.0, 1140.0]]},
	"pierce": {"cd": 3.0, "len": 0.56, "cancel": 0.56, "lunge": 0.0, "pierce": 2640.0, "keys": [[0.0, "g3w"], [0.07, "g3h", "snap"], [0.56, "g3h"]],
		"hits": [{"t": 0.09, "x": 0.0, "y": -144.0, "w": 390.0, "h": 180.0, "dmg": 13, "kb": 78.0, "lift": 0.0, "stop": 0.0},
			{"t": 0.15, "x": 0.0, "y": -144.0, "w": 390.0, "h": 180.0, "dmg": 13, "kb": 78.0, "lift": 0.0, "stop": 0.0},
			{"t": 0.21, "x": 0.0, "y": -144.0, "w": 390.0, "h": 180.0, "dmg": 16, "kb": 330.0, "lift": 450.0, "stop": 0.1, "shake": 4.0, "heavy": true}],
		"beam": 0.07, "lines": [[0.34, -24.0, 1380.0], [0.40, 18.0, 1380.0], [0.46, -60.0, 900.0]]},
	# ── 스킬 ──  cd 재사용 대기(초), gen 은 아래 events() 가 만드는 추가 연출
	"flurry": {"cd": 4.0, "len": 0.74, "cancel": 0.54, "lunge": 180.0,
		"keys": [[0.0, "g1w"], [0.06, "g1h", "snap"], [0.16, "g2h", "snap"], [0.26, "g1h", "snap"], [0.36, "g2h", "snap"], [0.46, "g4h", "snap"], [0.74, "g4e"]],
		"hits": [{"t": 0.06, "x": 144.0, "y": -138.0, "w": 300.0, "h": 258.0, "dmg": 7, "kb": 60.0, "lift": 0.0, "stop": 0.03},
			{"t": 0.16, "x": 144.0, "y": -138.0, "w": 300.0, "h": 258.0, "dmg": 7, "kb": 60.0, "lift": 0.0, "stop": 0.03},
			{"t": 0.26, "x": 144.0, "y": -138.0, "w": 300.0, "h": 258.0, "dmg": 7, "kb": 60.0, "lift": 0.0, "stop": 0.03},
			{"t": 0.36, "x": 144.0, "y": -138.0, "w": 300.0, "h": 258.0, "dmg": 7, "kb": 60.0, "lift": 0.0, "stop": 0.03},
			{"t": 0.46, "x": 162.0, "y": -132.0, "w": 450.0, "h": 300.0, "dmg": 16, "kb": 600.0, "lift": 570.0, "stop": 0.12, "shake": 5.0, "heavy": true}],
		"arcs": [{"t": 0.06, "a0": -120.0, "a1": 56.0, "r": 228.0}, {"t": 0.16, "a0": 74.0, "a1": -112.0, "r": 240.0}, {"t": 0.26, "a0": -140.0, "a1": 40.0, "r": 252.0},
			{"t": 0.36, "a0": 60.0, "a1": -130.0, "r": 264.0}, {"t": 0.46, "a0": -168.0, "a1": 28.0, "r": 348.0, "big": true}],
		"lines": [[0.54, -34.0, 1200.0], [0.6, 34.0, 1200.0]]},
	"pillars": {"cd": 4.0, "len": 0.72, "cancel": 0.5, "lunge": 90.0, "keys": [[0.0, "g4w"], [0.12, "g4h", "snap"], [0.72, "g4e"]],
		"hits": [{"t": 0.12, "x": 120.0, "y": -120.0, "w": 330.0, "h": 288.0, "dmg": 12, "kb": 360.0, "lift": 360.0, "stop": 0.08, "shake": 4.0, "heavy": true}],
		"arcs": [{"t": 0.12, "a0": -150.0, "a1": 60.0, "r": 288.0, "big": true}], "gen": "pillars"},
	"nova": {"cd": 5.0, "len": 0.62, "cancel": 0.42, "lunge": 0.0, "keys": [[0.0, "upw"], [0.1, "uph", "snap"], [0.62, "uph"]],
		"hits": [{"t": 0.1, "x": 0.0, "y": -120.0, "w": 690.0, "h": 450.0, "dmg": 16, "kb": 390.0, "lift": 630.0, "stop": 0.09, "shake": 4.0, "heavy": true}],
		"gen": "nova"},
	# ── 오의 ──  ult: 발동 중 무적, 입력을 받지 않는다
	"ult_flurry": {"ult": true, "len": 1.6, "cancel": 9.0, "lunge": 0.0, "keys": [[0.0, "g4w"], [0.14, "uph", "snap"], [1.22, "g4w", "snap"], [1.32, "g4h", "snap"], [1.6, "g4e"]], "hits": [], "gen": "ult_flurry"},
	"ult_pillars": {"ult": true, "len": 1.5, "cancel": 9.0, "lunge": 0.0, "keys": [[0.0, "g4w"], [0.2, "g4h", "snap"], [1.5, "g4e"]], "hits": [],
		"arcs": [{"t": 0.2, "a0": -160.0, "a1": 60.0, "r": 360.0, "big": true}], "gen": "ult_pillars"},
	"ult_rain": {"ult": true, "len": 1.6, "cancel": 9.0, "lunge": 0.0, "keys": [[0.0, "upw"], [0.14, "uph", "snap"], [1.6, "uph"]], "hits": [], "gen": "ult_rain"},
	"ult_bloom": {"ult": true, "len": 1.6, "cancel": 9.0, "lunge": 0.0, "keys": [[0.0, "upw"], [0.14, "uph", "snap"], [1.6, "uph"]], "hits": [], "gen": "ult_bloom"},
}


## 기술에 딸린 추가 연출의 시간표. 반복되는 것들이라 표로 적지 않고 여기서 만든다.
##   vbeam 앞쪽에 솟는 빛기둥 / ring 주변 충격 고리 / rline 주변에 무작위로 그어지는 사선(주변 전체 타격)
##   cross 마무리 X자 / rain 적 머리 위로 떨어지는 빛기둥 / wave 화면을 쓸고 가는 파동 / heal 성문 수리와 아군 회복
static func events(move: Dictionary) -> Array:
	var out: Array = []
	match move.get("gen", ""):
		"pillars":
			for i in range(4):
				out.append({"t": 0.2 + i * 0.07, "type": "vbeam", "x": 240.0 + i * 174.0, "dmg": 12, "lift": 570.0})
		"nova":
			out.append({"t": 0.1, "type": "ring", "r": 348.0})
		"ult_flurry":
			for i in range(13):
				out.append({"t": 0.2 + i * 0.075, "type": "rline", "dmg": 7})
			out.append({"t": 1.32, "type": "cross", "dmg": 42})
		"ult_pillars":
			for i in range(8):
				out.append({"t": 0.26 + i * 0.1, "type": "vbeam", "x": 180.0 + i * 198.0, "dmg": 40, "lift": 720.0, "big": true})
		"ult_rain":
			for i in range(15):
				out.append({"t": 0.2 + i * 0.085, "type": "rain", "dmg": 26})
		"ult_bloom":
			for i in range(3):
				out.append({"t": 0.3 + i * 0.36, "type": "wave", "r": 1560.0, "dmg": 22})
			out.append({"t": 1.3, "type": "heal", "gate": 60.0, "hp": 0.3})
	return out


## 달리기: 한 걸음 5장, 한 바퀴 10장 (레퍼런스 분석: docs/STANDARDS.md 5장).
##   0 발이 막 떨어짐 → 1 체공(가장 크게 벌어짐) → 2 앞발 착지 → 3 몸이 발 위를 지남 → 4 박차기
## 각도는 화면 기준이다(0 = 아래로 늘어뜨림, + = 앞쪽). [위쪽 마디, 아래쪽 마디]
## lead = 이번 걸음에 앞으로 나가는 다리, trail = 뒤에 남는 다리. lift = 낮은 쪽 발이 지면에서 뜬 높이(도트).
## 머리 각도와 몸통 기울기는 한 바퀴 내내 고정한다. 몸의 높이는 발이 땅에 닿도록 뼈대가 맞춘다.
const RUN_LEAN := 55.0
const RUN := [
	{"lead": [50.0, -20.0], "trail": [-36.0, -36.0], "lift": 4.0, "skirt": "skirt_run_a"},
	{"lead": [48.0, 22.0], "trail": [-62.0, -92.0], "lift": 8.0, "skirt": "skirt_run_a"},
	{"lead": [36.0, 22.0], "trail": [-55.0, -115.0], "lift": 0.0, "skirt": "skirt_run_a"},
	{"lead": [32.0, -22.0], "trail": [-38.0, -128.0], "lift": 0.0, "skirt": "skirt_run_b"},
	{"lead": [-30.0, -36.0], "trail": [28.0, -80.0], "lift": 0.0, "skirt": "skirt_run_b"},
]
## 무기를 들지 않은 팔(뒤팔). 반대쪽 다리가 앞일 때 앞으로, 아니면 뒤로 간다.
## 팔꿈치는 한 바퀴 내내 조금 굽힌 채로 둔다(완전히 펴지 않는다). 끝 자세에서 3장 머물고 2장 만에 넘어간다.
const RUN_ARM := [
	[22.0, 95.0], [25.0, 98.0], [20.0, 92.0], [-10.0, 50.0], [-45.0, 0.0],
	[-68.0, -22.0], [-72.0, -27.0], [-66.0, -20.0], [-35.0, 15.0], [0.0, 65.0],
]
## 무기 든 팔(앞팔)은 팔꿈치를 굽히지 않고 뒤로 곧게 뻗어 검을 끌고 달린다. 걸음에 맞춰 조금만 흔들린다.
## 몸통이 거의 누워 있으므로 팔은 수평보다 조금 위로 들어 손이 허리보다 높게 온다.
const RUN_SWORD_ARM := [-102.0, -105.0, -106.0, -103.0, -99.0, -97.0, -99.0, -101.0, -102.0, -102.0]
## 깊이 숙이면 정면용 어깨 자리(몸통 앞뒤 끝)가 몸에서 빠져 보인다. 달릴 때만 두 어깨를 몸통 안쪽으로 모은다. 값은 몸통 기준 도트(1080 규격 크기에 맞춘 값).
const RUN_SHOULDER := {"afu": [-9.0, 3.0], "abu": [20.0, 5.0]}


static func run_pose(frame: int) -> Dictionary:
	frame = frame % 10
	var k: Dictionary = RUN[frame % 5]
	var near_leads := frame < 5   # 앞 5장은 앞다리(화면 쪽 다리)가 나가는 걸음
	var p: Dictionary = BASE.duplicate()
	p["px"] = 0.0
	p["py"] = 0.0
	p["lift"] = k["lift"]
	p["torso"] = RUN_LEAN
	p["head"] = -RUN_LEAN + 4.0   # 머리는 몸통이 숙여도 정면을 본다
	var lf: Array = k["lead"] if near_leads else k["trail"]
	var lb: Array = k["trail"] if near_leads else k["lead"]
	p["lfu"] = lf[0]
	p["lfl"] = lf[1] - lf[0]
	p["lbu"] = lb[0]
	p["lbl"] = lb[1] - lb[0]
	var arm: Array = RUN_ARM[frame]
	p["abu"] = RUN_LEAN + arm[0]
	p["abl"] = arm[1] - arm[0]
	var sw: float = RUN_SWORD_ARM[frame]
	p["afu"] = RUN_LEAN + sw
	p["afl"] = 0.0
	p["wp"] = -84.0 - sw   # 검은 늘 뒤로 눕힌다
	p["offs"] = RUN_SHOULDER
	# 통짜 그림이 있는 캐릭터는 그 장면을 한 장 그림으로 보여 준다(한 바퀴 10장, 없으면 한 걸음 5장을 되풀이)
	p["frame"] = ["frame_run_%d" % frame, "frame_run_%d" % (frame % 5)]
	# 덧자락(망토)은 한 걸음 5장 동안 전체가 일렁이는 그림 5장을 차례로 쓴다. 없으면 예전 2장(a/b)으로 대신한다
	p["parts"] = {"skirt": k["skirt"], "drape": ["drape_run_%d" % (frame % 5), k["skirt"].replace("skirt", "drape")],
		"torso": "torso_run", "afu": "arm_run_back", "abu": "arm_upper_run", "abl": "arm_lower_run"}   # 이 자세에서 바꿔 끼우는 부위 그림 (그 캐릭터에 없으면 기본 그림을 쓴다)
	return p


static func pose(name: String) -> Dictionary:
	var p: Dictionary = BASE.duplicate()
	p.merge(P[name], true)
	return p


static func blend(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out := {}
	for key in BASE.keys():
		out[key] = lerpf(a[key], b[key], k)
	if a.has("parts"):  # 바꿔 끼운 그림은 다음 자세로 넘어갈 때까지 유지한다
		out["parts"] = a["parts"]
	if a.has("frame"):
		out["frame"] = a["frame"]
	if a.has("offs"):
		out["offs"] = a["offs"]
	return out


## 기술의 t 시점에 몇 번째 자세 구간인지 (자세가 한 번에 넘어가는 순간을 놓치지 않으려고 쓴다)
static func key_index(move: Dictionary, t: float) -> int:
	var keys: Array = move["keys"]
	for i in range(keys.size() - 1, -1, -1):
		if t >= keys[i][0]:
			return i
	return 0


## 기술의 t 시점 자세
static func sample(move: Dictionary, t: float) -> Dictionary:
	var keys: Array = move["keys"]
	for i in range(keys.size() - 1, -1, -1):
		var key: Array = keys[i]
		if t >= key[0]:
			if i == keys.size() - 1:
				return pose(key[1])
			var nxt: Array = keys[i + 1]
			if nxt.size() > 2:  # 다음 자세가 snap 이면 그때까지 지금 자세로 버틴다(예비 동작은 살짝만 더 당긴다)
				return pose(key[1])
			var k: float = (t - key[0]) / (nxt[0] - key[0])
			k = 1.0 - pow(1.0 - k, 3.0)
			return blend(pose(key[1]), pose(nxt[1]), k)
	return pose(keys[0][1])
