class_name Growth
## 성장: 경험치, 레벨, 스테이터스 분배, 스테이지 보상.
## 수치는 조정하기 쉽게 여기 한곳에 모아 둔다.

const MAX_LV := 20
const POINTS_PER_LV := 3

## 스테이터스: 포인트 1당 효과
const STATS := [
	{"id": "hp", "name": "체력", "desc": "최대 체력 +5%"},
	{"id": "atk", "name": "공격", "desc": "공격력 +3%"},
	{"id": "tec", "name": "기술", "desc": "스킬 대기 -2%, 오의 게이지 획득 +3%"},
	{"id": "sup", "name": "지원", "desc": "버프 출전 시 효과 +6%, 대기 중 회복 +10%"},
]


## 그 레벨에서 다음 레벨까지 필요한 경험치
static func need(lv: int) -> int:
	return 50 + 30 * (lv - 1)


## 스테이지 보상 [경험치, 금화]. 뒤 스테이지일수록 많다
static func stage_reward(id: String) -> Array:
	var i := Stages.ORDER.find(id)
	return [40 + 25 * i, 100 + 50 * i]


## 스테이터스가 전투에 주는 배율
static func bonus(key: String) -> Dictionary:
	var p: Dictionary = Save.char_data(key)["pts"]
	var e := Equip.total(key)  # 찬 장비의 효과를 더한다
	var bl := Bond.STAT_PER_LV * Bond.lv(key)  # 유대 단계만큼 체력·공격력이 오른다
	return {
		"hp": 1.0 + 0.05 * p["hp"] + e["hp"] + bl,
		"atk": 1.0 + 0.03 * p["atk"] + e["atk"] + bl,
		"cd": maxf(0.4, 1.0 - 0.02 * p["tec"] - e["cd"]),
		"ult": 1.0 + 0.03 * p["tec"] + e["ult"],
		"sup": 1.0 + 0.06 * p["sup"] + e["sup"],
		"regen": 1.0 + 0.10 * p["sup"] + e["sup"],
	}


static func spent(key: String) -> int:
	var n := 0
	for v in Save.char_data(key)["pts"].values():
		n += int(v)
	return n


static func free_points(key: String) -> int:
	return (int(Save.char_data(key)["lv"]) - 1) * POINTS_PER_LV - spent(key)


## 포인트를 하나 넣거나(+1) 뺀다(-1). 바뀌었으면 true
static func add_point(key: String, stat: String, d: int) -> bool:
	var p: Dictionary = Save.char_data(key)["pts"]
	if d > 0 and free_points(key) <= 0:
		return false
	if d < 0 and int(p[stat]) <= 0:
		return false
	p[stat] = int(p[stat]) + d
	Save.save_file()
	return true


## 경험치를 주고 오른 레벨 수를 돌려준다
static func add_exp(key: String, amount: int) -> int:
	var c: Dictionary = Save.char_data(key)
	var ups := 0
	c["exp"] = int(c["exp"]) + amount
	while int(c["lv"]) < MAX_LV and int(c["exp"]) >= need(int(c["lv"])):
		c["exp"] = int(c["exp"]) - need(int(c["lv"]))
		c["lv"] = int(c["lv"]) + 1
		ups += 1
	if int(c["lv"]) >= MAX_LV:
		c["exp"] = 0
	return ups


## 스테이지를 막았을 때의 보상. 출전한 다섯 명 모두 경험치를 받고, 처음 막은 스테이지는 보상이 1.5배다
static func grant(id: String, roster: Dictionary, first: bool) -> Dictionary:
	var r := stage_reward(id)
	var mult := 1.5 if first else 1.0
	var gained_exp := int(r[0] * mult)
	var gold := int(r[1] * mult)
	var ups: Array = []
	for k in roster["party"] + [roster["buff"], roster["auto"]]:
		var n := add_exp(k, gained_exp)
		if n > 0:
			ups.append("%s  Lv.%d" % [Chars.LIST[k]["name"], int(Save.char_data(k)["lv"])])
	Save.data["gold"] = int(Save.data["gold"]) + gold
	var got := Equip.drop(id, first)
	var joiners: Array = Chars.joining_at(id) if first else []
	var closer := Bond.after_battle(roster)
	Save.save_file()
	return {"exp": gained_exp, "gold": gold, "ups": ups, "first": first, "item": Equip.label(got) if not got.is_empty() else "", "bond": Bond.PER_BATTLE, "closer": closer, "join": joiners}
