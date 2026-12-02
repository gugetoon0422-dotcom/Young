class_name Save
## 진행 저장. 사용자 폴더의 save.json 한 파일에 적는다.
##   cleared 깬 스테이지 목록,  roster 마지막으로 쓴 전투 명단
##   gold 금화,  chars 귀족별 성장 {lv 레벨, exp 경험치, pts 스테이터스에 넣은 포인트}
##   domain 영지 시설의 단계 {시설 id: 단계},  seen 이미 본 대화 장면의 이름들
##   items 가진 장비,  equip 귀족이 찬 장비 (Equip 참고),  bond 귀족별 유대 점수,  talks 남은 교류 기회 (Bond 참고)
##   opt 설정,  tips_seen 이미 본 전투 도움말 (Opt 참고)

const PATH := "user://save.json"

static var data := {"cleared": [], "roster": {}, "gold": 0, "chars": {}, "domain": {}, "seen": [], "items": [], "equip": {}, "next_uid": 1, "bond": {}, "talks": 1, "opt": {}, "tips_seen": []}


static func load_file() -> void:
	data = {"cleared": [], "roster": {}, "gold": 0, "chars": {}, "domain": {}, "seen": [], "items": [], "equip": {}, "next_uid": 1, "bond": {}, "talks": 1, "opt": {}, "tips_seen": []}
	if FileAccess.file_exists(PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			data.merge(parsed, true)
	for k in data["equip"].keys():  # 없어진 인물이 차고 있던 장비는 벗겨 둔다
		if not Chars.LIST.has(k):
			data["equip"].erase(k)
	if not _roster_ok(data["roster"]):
		data["roster"] = Chars.DEFAULT_ROSTER.duplicate(true)


static func save_file() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))


## 저장된 명단이 지금의 캐릭터 목록과 맞는지 (캐릭터가 바뀌었으면 기본 명단으로 돌아간다)
static func _roster_ok(r) -> bool:
	if not (r is Dictionary) or not r.has("party") or not r.has("buff") or not r.has("auto"):
		return false
	# 조종은 1~3명, 버프와 오토는 비워 둘 수 있다("")
	if r["party"].size() < 1 or r["party"].size() > 3:
		return false
	var all: Array = r["party"].duplicate()
	for k in [r["buff"], r["auto"]]:
		if k != "":
			all.append(k)
	for k in all:
		if not Chars.LIST.has(k) or all.count(k) != 1 or not Chars.joined(k):
			return false
	return true


## 귀족 한 명의 성장 기록. 없으면 1레벨로 만든다
static func char_data(key: String) -> Dictionary:
	if not data["chars"].has(key):
		data["chars"][key] = {"lv": 1, "exp": 0, "pts": {}}
	var c: Dictionary = data["chars"][key]
	for s in Growth.STATS:
		if not c["pts"].has(s["id"]):
			c["pts"][s["id"]] = 0
	return c


static func is_cleared(id: String) -> bool:
	return data["cleared"].has(id)


static func mark_cleared(id: String) -> void:
	if not data["cleared"].has(id):
		data["cleared"].append(id)
	save_file()


## 첫 스테이지이거나 바로 앞 스테이지를 깼으면 열린다
static func unlocked(id: String) -> bool:
	var i := Stages.ORDER.find(id)
	return i <= 0 or is_cleared(Stages.ORDER[i - 1])
