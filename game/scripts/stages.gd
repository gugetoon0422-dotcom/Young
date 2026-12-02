class_name Stages
## 스테이지 데이터. 한 판은 기본 3웨이브.
## 웨이브: [등장 시각(초), 적 종류, 수, 간격(초)] 의 목록

const ORDER := ["1-1", "1-2", "1-3"]

const LIST := {
	"1-1": {
		"name": "새벽의 선봉",
		"desc": "성문으로 향하는 첫 무리. 수는 적지만 성문에 닿게 두어서는 안 된다.",
		"gate_hp": 300,
		"waves": [
			[[0.5, "grunt", 3, 1.6]],
			[[0.5, "grunt", 3, 1.2], [3.0, "runner", 3, 0.9]],
			[[0.5, "runner", 4, 0.7], [2.0, "grunt", 5, 1.0], [8.0, "runner", 3, 0.6]],
		],
	},
	"1-2": {
		"name": "숲길의 추격",
		"desc": "발 빠른 이리 떼가 앞서 달려온다. 놓치면 곧장 성문이다.",
		"gate_hp": 300,
		"waves": [
			[[0.5, "runner", 5, 0.8], [5.0, "grunt", 3, 1.2]],
			[[0.5, "grunt", 4, 1.0], [2.0, "runner", 6, 0.6], [8.0, "grunt", 3, 0.9]],
			[[0.5, "runner", 6, 0.5], [4.0, "grunt", 6, 0.8], [9.0, "runner", 6, 0.45]],
		],
	},
	"1-3": {
		"name": "노을의 문",
		"desc": "해가 기울 무렵, 지금까지보다 훨씬 큰 무리가 몰려온다.",
		"gate_hp": 320,
		"waves": [
			[[0.5, "grunt", 6, 0.9], [4.0, "runner", 5, 0.6]],
			[[0.5, "runner", 6, 0.5], [3.0, "grunt", 8, 0.8], [9.0, "runner", 6, 0.5]],
			[[0.5, "grunt", 8, 0.7], [3.0, "runner", 8, 0.45], [8.0, "grunt", 8, 0.6], [13.0, "runner", 8, 0.4]],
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
