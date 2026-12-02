class_name Equip
## 장비: 귀족마다 무기·방어구·장신구를 하나씩 찬다. 스테이지를 막으면 얻고, 금화로 강화한다.
## 수치는 조정하기 쉽게 여기 한곳에 모아 둔다.
##
## 저장: Save.data["items"] = [{uid 고유 번호, id 종류, lv 강화 단계}],  Save.data["equip"] = {귀족 키: {자리: uid}}

const MAX_LV := 5
const LV_BONUS := 0.2            # 강화 한 단계마다 효과 +20%
const SLOTS := [["weapon", "무기"], ["armor", "방어구"], ["trinket", "장신구"]]

## 효과: atk 공격력, hp 최대 체력, cd 스킬 대기 감소, ult 오의 게이지 획득, sup 버프·대기 회복 (모두 비율)
## tier 등급 1~3: 높을수록 뒤 스테이지에서 나온다
const ITEMS := {
	"w1": {"name": "연마된 칼날", "slot": "weapon", "tier": 1, "fx": {"atk": 0.06}},
	"w2": {"name": "기사의 문장검", "slot": "weapon", "tier": 2, "fx": {"atk": 0.10}},
	"w3": {"name": "황혼을 가르는 날", "slot": "weapon", "tier": 3, "fx": {"atk": 0.14, "ult": 0.06}},
	"a1": {"name": "가죽 흉갑", "slot": "armor", "tier": 1, "fx": {"hp": 0.08}},
	"a2": {"name": "기사단 흉갑", "slot": "armor", "tier": 2, "fx": {"hp": 0.14}},
	"a3": {"name": "성벽의 갑주", "slot": "armor", "tier": 3, "fx": {"hp": 0.20, "sup": 0.10}},
	"t1": {"name": "은 브로치", "slot": "trinket", "tier": 1, "fx": {"cd": 0.05}},
	"t2": {"name": "별빛 귀걸이", "slot": "trinket", "tier": 2, "fx": {"ult": 0.12}},
	"t3": {"name": "영주의 인장", "slot": "trinket", "tier": 3, "fx": {"atk": 0.05, "cd": 0.06, "sup": 0.15}},
}
const FX_NAMES := {"atk": "공격력", "hp": "체력", "cd": "스킬 대기", "ult": "오의 획득", "sup": "지원"}

## 스테이지에서 나오는 등급 [가장 낮은 등급, 가장 높은 등급]. 적혀 있지 않은 스테이지는 1등급만
const STAGE_TIERS := {"1-1": [1, 1], "1-2": [1, 1], "1-3": [1, 2], "1-4": [2, 2], "1-5": [2, 3],
	"2-1": [2, 2], "2-2": [2, 3], "2-3": [2, 3], "2-4": [3, 3], "2-5": [3, 3]}
const REPEAT_CHANCE := 0.35      # 이미 막은 스테이지를 다시 막았을 때 장비가 나올 확률 (첫 방어는 반드시 나온다)


static func item(uid: int) -> Dictionary:
	for it in Save.data["items"]:
		if int(it["uid"]) == uid:
			return it
	return {}


## 그 귀족이 그 자리에 찬 장비의 uid. 없으면 -1
static func worn(key: String, slot: String) -> int:
	var uid := int(Save.data["equip"].get(key, {}).get(slot, -1))
	return uid if not item(uid).is_empty() else -1


## 그 장비를 차고 있는 귀족의 키. 아무도 없으면 ""
static func wearer(uid: int) -> String:
	for k in Save.data["equip"].keys():
		for s in Save.data["equip"][k].keys():
			if int(Save.data["equip"][k][s]) == uid:
				return k
	return ""


## 그 자리에 쓸 수 있는, 가진 장비들
static func owned(slot: String) -> Array:
	var out: Array = []
	for it in Save.data["items"]:
		if ITEMS.has(it["id"]) and ITEMS[it["id"]]["slot"] == slot:
			out.append(it)
	return out


## 장비를 채운다. 다른 귀족이 차고 있던 것이면 그 귀족에게서 벗겨 온다
static func put_on(key: String, uid: int) -> void:
	var it := item(uid)
	if it.is_empty():
		return
	var slot: String = ITEMS[it["id"]]["slot"]
	var other := wearer(uid)
	if other != "":
		Save.data["equip"][other].erase(slot)
	if not Save.data["equip"].has(key):
		Save.data["equip"][key] = {}
	Save.data["equip"][key][slot] = uid
	Save.save_file()


static func take_off(key: String, slot: String) -> void:
	if Save.data["equip"].has(key):
		Save.data["equip"][key].erase(slot)
		Save.save_file()


## 장비 하나의 효과(강화 반영)
static func effects(it: Dictionary) -> Dictionary:
	var out := {}
	var base: Dictionary = ITEMS[it["id"]]["fx"]
	for f in base.keys():
		out[f] = base[f] * (1.0 + LV_BONUS * int(it["lv"]))
	return out


static func effect_text(it: Dictionary, next_lv := false) -> String:
	var copy := {"id": it["id"], "lv": int(it["lv"]) + (1 if next_lv else 0)}
	var fx := effects(copy)
	var parts: Array = []
	for f in fx.keys():
		parts.append("%s %s%.1f%%" % [FX_NAMES[f], "-" if f == "cd" else "+", fx[f] * 100.0])
	return "   ".join(parts)


static func label(it: Dictionary) -> String:
	var lv := int(it["lv"])
	return ITEMS[it["id"]]["name"] + ("  +%d" % lv if lv > 0 else "")


## 그 귀족이 찬 장비 전체의 효과 합 {atk, hp, cd, ult, sup}
static func total(key: String) -> Dictionary:
	var sum := {"atk": 0.0, "hp": 0.0, "cd": 0.0, "ult": 0.0, "sup": 0.0}
	for s in SLOTS:
		var uid := worn(key, s[0])
		if uid >= 0:
			var fx := effects(item(uid))
			for f in fx.keys():
				sum[f] += fx[f]
	return sum


## 강화 값. 이미 최대면 -1
static func upgrade_cost(it: Dictionary) -> int:
	var lv := int(it["lv"])
	if lv >= MAX_LV:
		return -1
	return (60 + 50 * lv) * int(ITEMS[it["id"]]["tier"])


static func upgrade(uid: int) -> bool:
	var it := item(uid)
	if it.is_empty():
		return false
	var c := upgrade_cost(it)
	if c < 0 or int(Save.data["gold"]) < c:
		return false
	Save.data["gold"] = int(Save.data["gold"]) - c
	it["lv"] = int(it["lv"]) + 1
	Save.save_file()
	return true


## 장비 하나를 가진 것에 더하고 돌려준다
static func give(id: String) -> Dictionary:
	var uid := int(Save.data.get("next_uid", 1))
	Save.data["next_uid"] = uid + 1
	var it := {"uid": uid, "id": id, "lv": 0}
	Save.data["items"].append(it)
	return it


## 스테이지를 막았을 때 나오는 장비. 안 나오면 빈 사전
static func drop(stage_id: String, first: bool) -> Dictionary:
	if not first and randf() > REPEAT_CHANCE:
		return {}
	var tiers: Array = STAGE_TIERS.get(stage_id, [1, 1])
	var pool: Array = []
	for id in ITEMS.keys():
		if ITEMS[id]["tier"] >= tiers[0] and ITEMS[id]["tier"] <= tiers[1]:
			pool.append(id)
	return give(pool[randi() % pool.size()])
