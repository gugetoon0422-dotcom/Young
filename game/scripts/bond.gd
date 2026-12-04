class_name Bond
## 교류(유대): 영주와 귀족 사이의 유대. 함께 출전하거나 저택에서 교류하면 쌓이고, 단계가 오르면 그 귀족의 이야기가 열린다.
## 수치는 조정하기 쉽게 여기 한곳에 모아 둔다.
##
## 저장: Save.data["bond"] = {귀족 키: 유대 점수},  Save.data["talks"] = 남은 교류 기회

const MAX_LV := 5
const NEED := [0, 30, 80, 150, 240, 350]   # 그 단계가 되는 데 필요한 누적 점수
const LV_NAMES := ["낯선 사이", "아는 사이", "믿는 사이", "가까운 사이", "깊은 사이", "둘도 없는 사이"]
const PER_BATTLE := 8            # 스테이지를 막을 때 출전한 귀족이 얻는 유대
const PER_TALK := 25             # 저택에서 한 번 교류할 때 얻는 유대
const TALKS_PER_CLEAR := 1       # 스테이지를 막을 때마다 생기는 교류 기회
const TALKS_MAX := 5
const STAT_PER_LV := 0.02        # 유대 단계마다 그 귀족의 체력·공격력 +2%


static func pts(key: String) -> int:
	return int(Save.data["bond"].get(key, 0))


static func lv(key: String) -> int:
	var p := pts(key)
	var l := 0
	for i in range(1, NEED.size()):
		if p >= NEED[i]:
			l = i
	return l


## 다음 단계까지의 진행 [지금 단계에서 쌓은 점수, 다음 단계에 필요한 점수]. 최대 단계면 [1, 1]
static func progress(key: String) -> Array:
	var l := lv(key)
	if l >= MAX_LV:
		return [1, 1]
	return [pts(key) - NEED[l], NEED[l + 1] - NEED[l]]


## 유대를 더하고, 단계가 올랐으면 새 단계를(아니면 0을) 돌려준다
static func add(key: String, amount: int) -> int:
	if not Chars.LIST.has(key):
		return 0
	var before := lv(key)
	Save.data["bond"][key] = mini(NEED[MAX_LV], pts(key) + amount)
	var after := lv(key)
	return after if after > before else 0


static func talks() -> int:
	return int(Save.data.get("talks", 1))


## 그 단계에서 열리는 이야기의 대본 이름 (res://story/bond_<키>_<단계>.txt)
static func scene_id(key: String, level: int) -> String:
	return "bond_%s_%d" % [key, level]


## 아직 보지 않은, 지금 볼 수 있는 이야기. 없으면 ""
static func pending_scene(key: String) -> String:
	for l in range(1, lv(key) + 1):
		var id := scene_id(key, l)
		if FileAccess.file_exists("res://story/%s.txt" % id) and not Save.data["seen"].has(id):
			return id
	return ""


## 저택에서 교류한다(기회 1 소모). 결과 문구를 돌려준다. 기회가 없으면 ""
static func talk(key: String) -> String:
	if talks() <= 0:
		return ""
	Save.data["talks"] = talks() - 1
	var up := add(key, PER_TALK)
	Save.save_file()
	var name: String = Chars.LIST[key]["name"]
	if up > 0:
		return "%s%s 이야기를 나눴습니다.  유대 +%d  →  %s" % [name, MirrorRoom.josa(name), PER_TALK, LV_NAMES[up]]
	return "%s%s 이야기를 나눴습니다.  유대 +%d" % [name, MirrorRoom.josa(name), PER_TALK]


## 스테이지를 막았을 때: 출전한 귀족의 유대가 오르고 교류 기회가 생긴다. 단계가 오른 귀족의 이름들을 돌려준다
static func after_battle(roster: Dictionary) -> Array:
	var ups: Array = []
	for k in Chars.members(roster):
		if add(k, PER_BATTLE) > 0:
			ups.append(Chars.LIST[k]["name"])
	Save.data["talks"] = mini(TALKS_MAX, talks() + TALKS_PER_CLEAR)
	return ups
