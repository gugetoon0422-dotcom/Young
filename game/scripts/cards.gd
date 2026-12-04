class_name Cards
## 가호 카드: 웨이브를 막을 때마다 세 장 중 하나를 골라, 그 스테이지가 끝날 때까지 강해진다.
## 나라 색과 겹치지 않게 달빛 은색·상아색(중립)으로 그린다. 그림은 art/ui/cards/ 에 있으면 그것을 쓴다.

const SILVER := Color("dfe6ee")      # 카드의 빛
const IVORY := Color("f4efe2")       # 카드 글자
const SLATE := Color("23262d")       # 카드 바탕
const SLATE_HI := Color("3d434e")

## 키 → 이름, 설명, 효과. 문양 그림은 art/ui/cards/<키>.png
const LIST := {
	"atk": {"name": "서슬", "desc": "아군 공격력 +15%", "add": {"atk": 0.15}},
	"cd": {"name": "기민", "desc": "스킬 대기 시간 -12%", "add": {"cd": 0.12}},
	"ult": {"name": "고양", "desc": "오의 게이지 획득 +30%", "add": {"ult": 0.30}},
	"speed": {"name": "질풍", "desc": "이동 속도 +10%", "add": {"speed": 0.10}},
	"guard": {"name": "철벽", "desc": "받는 피해 -15%", "add": {"guard": 0.15}},
	"regen": {"name": "생기", "desc": "체력이 서서히 회복", "add": {"regen": 0.006}},
	"tag": {"name": "호흡", "desc": "교대 대기 시간 -20%", "add": {"tag": 0.20}},
	"heal": {"name": "치유", "desc": "아군 체력 35% 회복\n(즉시)", "now": "heal"},
	"gate": {"name": "보수", "desc": "성문 25% 수리\n(즉시)", "now": "gate"},
}


## 세 장을 뽑는다. 지금 쓸모없는 것(성문·체력이 가득할 때의 수리·치유)은 빼고 뽑는다
static func draw3(world) -> Array:
	var pool: Array = LIST.keys()
	if world.gate_hp >= world.gate_max:
		pool.erase("gate")
	var hurt := false
	for p in world.party:
		if p.hp > 0.0 and p.hp < p.max_hp * 0.9:
			hurt = true
	if not hurt:
		pool.erase("heal")
	if world.party.size() < 2:
		pool.erase("tag")
	for k in ["cd", "tag"]:  # 줄이는 효과가 너무 쌓이지 않게
		if world.boon.get(k, 0.0) >= 0.4:
			pool.erase(k)
	pool.shuffle()
	return pool.slice(0, 3)


static func apply(world, key: String) -> void:
	var c: Dictionary = LIST[key]
	for k in c.get("add", {}).keys():
		world.boon[k] = world.boon.get(k, 0.0) + c["add"][k]
	match c.get("now", ""):
		"heal":
			for p in world.party:
				if p.hp > 0.0:
					p.hp = minf(p.max_hp, p.hp + p.max_hp * 0.35)
		"gate":
			world.gate_hp = minf(world.gate_max, world.gate_hp + world.gate_max * 0.25)
	world.picked.append(key)
