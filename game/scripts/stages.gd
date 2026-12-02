class_name Stages
## 스테이지 데이터. 한 판은 기본 3웨이브.
## 웨이브: [등장 시각(초), 적 종류, 수, 간격(초)] 의 목록

const ORDER := ["1-1", "1-2", "1-3", "1-4", "1-5"]

const LIST := {
	"1-1": {
		"name": "새벽의 선봉",
		"desc": "성문으로 향하는 첫 무리. 수는 적지만 성문에 닿게 두어서는 안 된다.",
		"gate_hp": 300,
		"intro": "s1_1_intro",   # 전투 전·후 대화 장면(res://story/<이름>.txt). 없으면 적지 않는다
		"outro": "s1_1_outro",
		"waves": [
			[[0.5, "grunt", 3, 1.6]],
			[[0.5, "grunt", 3, 1.2], [3.0, "runner", 3, 0.9]],
			[[0.5, "runner", 4, 0.7], [2.0, "grunt", 5, 1.0], [8.0, "runner", 3, 0.6]],
		],
	},
	"1-2": {
		"name": "숲길의 추격",
		"desc": "발 빠른 이리 떼가 앞서 달려오고, 뒤에서는 궁수가 활을 겨눈다.",
		"gate_hp": 300,
		"waves": [
			[[0.5, "runner", 5, 0.8], [5.0, "grunt", 3, 1.2]],
			[[0.5, "grunt", 4, 1.0], [2.0, "archer", 2, 2.0], [6.0, "runner", 6, 0.6]],
			[[0.5, "runner", 6, 0.5], [3.0, "archer", 3, 1.5], [5.0, "grunt", 6, 0.8], [10.0, "runner", 6, 0.45]],
		],
	},
	"1-3": {
		"name": "노을의 문",
		"desc": "방패를 앞세운 본대가 밀려온다. 가벼운 공격은 방패에 막힌다.",
		"gate_hp": 320,
		"waves": [
			[[0.5, "grunt", 5, 0.9], [3.0, "shield", 2, 2.0], [6.0, "runner", 5, 0.6]],
			[[0.5, "shield", 3, 1.5], [2.0, "archer", 3, 1.2], [7.0, "grunt", 6, 0.8]],
			[[0.5, "grunt", 6, 0.7], [3.0, "shield", 4, 1.2], [6.0, "archer", 4, 1.0], [11.0, "runner", 8, 0.45]],
		],
	},
	"1-4": {
		"name": "불씨의 밤",
		"desc": "폭탄을 멘 도깨비들이 성문으로 내달린다. 닿기 전에 쓰러뜨려라.",
		"gate_hp": 340,
		"waves": [
			[[0.5, "grunt", 5, 0.9], [4.0, "bomber", 3, 1.5]],
			[[0.5, "shield", 3, 1.2], [2.0, "bomber", 4, 1.2], [6.0, "archer", 3, 1.2], [9.0, "runner", 6, 0.5]],
			[[0.5, "bomber", 3, 0.9], [3.0, "grunt", 8, 0.6], [6.0, "shield", 3, 1.2], [10.0, "bomber", 5, 0.8], [13.0, "archer", 4, 1.0]],
		],
	},
	"1-5": {
		"name": "거인의 걸음",
		"desc": "성문을 부수러 공성 거인이 온다. 밀리지도 뜨지도 않는다.",
		"gate_hp": 380,
		"waves": [
			[[0.5, "grunt", 6, 0.8], [3.0, "archer", 3, 1.2], [6.0, "bomber", 3, 1.0]],
			[[0.5, "brute", 1, 1.0], [2.0, "shield", 4, 1.2], [7.0, "runner", 8, 0.45]],
			[[0.5, "shield", 4, 1.0], [3.0, "brute", 2, 6.0], [5.0, "archer", 4, 1.0], [9.0, "bomber", 5, 0.8], [13.0, "grunt", 8, 0.6]],
		],
	},
}


## 그 스테이지에 나오는 적 종류의 이름들
static func enemy_names(id: String) -> Array:
	var names: Array = []
	for wave in LIST[id]["waves"]:
		for g in wave:
			var n: String = Enemy.TYPES[g[1]]["name"]
			if not names.has(n):
				names.append(n)
	return names


static func enemy_count(id: String) -> int:
	var n := 0
	for wave in LIST[id]["waves"]:
		for g in wave:
			n += g[2]
	return n
