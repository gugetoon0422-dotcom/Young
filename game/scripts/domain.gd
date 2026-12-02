class_name Domain
## 영지: 전투에서 번 금화로 성문과 방어 시설을 강화한다. 단계는 저장되고 모든 스테이지에 적용된다.
## 수치는 조정하기 쉽게 여기 한곳에 모아 둔다.

const MAX_LV := 5

## 시설: cost [첫 단계 값, 단계마다 더해지는 값]
const LIST := [
	{"id": "gate", "name": "성문 보강", "desc": "성문에 철판과 버팀목을 덧댄다.", "cost": [150, 100]},
	{"id": "archers", "name": "성벽 궁수대", "desc": "성벽 위의 궁수들이 성문 가까이 온 적을 쏜다.", "cost": [200, 150]},
	{"id": "repair", "name": "수리소", "desc": "웨이브 사이에 일꾼들이 성문을 고친다.", "cost": [150, 100]},
	{"id": "banner", "name": "출정 깃발", "desc": "영지의 깃발이 귀족들의 사기를 올린다.", "cost": [200, 150]},
]

const GATE_PER_LV := 0.15        # 성문 내구도 +15%
const REPAIR_PER_LV := 0.08      # 웨이브 사이에 최대 내구도의 8% 회복
const BANNER_PER_LV := 0.03      # 아군 공격력 +3%
const ARCHER_RANGE := 1500.0     # 성문에서 이 거리 안의 적을 쏜다(도트)
const ARCHER_DMG := [0.0, 5.0, 7.0, 9.0, 11.0, 14.0]       # 단계별 화살 한 발의 피해
const ARCHER_EVERY := [0.0, 2.4, 2.1, 1.8, 1.5, 1.2]       # 단계별 발사 간격(초)


static func lv(id: String) -> int:
	return clampi(int(Save.data["domain"].get(id, 0)), 0, MAX_LV)


## 다음 단계로 올리는 값. 이미 최대면 -1
static func cost(id: String) -> int:
	var l := lv(id)
	if l >= MAX_LV:
		return -1
	for f in LIST:
		if f["id"] == id:
			return f["cost"][0] + f["cost"][1] * l
	return -1


## 금화가 충분하면 한 단계 올린다. 올렸으면 true
static func upgrade(id: String) -> bool:
	var c := cost(id)
	if c < 0 or int(Save.data["gold"]) < c:
		return false
	Save.data["gold"] = int(Save.data["gold"]) - c
	Save.data["domain"][id] = lv(id) + 1
	Save.save_file()
	return true


## 그 단계의 효과를 한 줄로
static func effect_text(id: String, l: int) -> String:
	if l <= 0:
		return "없음"
	match id:
		"gate":
			return "성문 내구도 +%d%%" % roundi(GATE_PER_LV * l * 100.0)
		"archers":
			return "%.1f초마다 화살 (피해 %d)" % [ARCHER_EVERY[l], int(ARCHER_DMG[l])]
		"repair":
			return "웨이브마다 성문 %d%% 회복" % roundi(REPAIR_PER_LV * l * 100.0)
		"banner":
			return "아군 공격력 +%d%%" % roundi(BANNER_PER_LV * l * 100.0)
	return ""
