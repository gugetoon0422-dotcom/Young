class_name Opt
## 설정과 조작 안내. 설정은 저장 파일의 "opt" 에 들어간다.

## 설정 항목: id, 이름, 고를 수 있는 값들 [값, 보이는 말], 기본값의 순서
const ITEMS := [
	{"id": "screen", "name": "화면", "choices": [["window", "창 모드"], ["full", "전체 화면"]], "base": 0,
		"desc": "전체 화면에서는 모니터 크기에 맞춰 정수 배율로 키웁니다."},
	{"id": "shake", "name": "화면 흔들림", "choices": [[0.0, "끔"], [0.5, "약하게"], [1.0, "보통"]], "base": 2,
		"desc": "강한 일격과 피격 때 화면이 흔들리는 정도입니다."},
	{"id": "text", "name": "대사 속도", "choices": [[0.6, "느리게"], [1.0, "보통"], [1.8, "빠르게"], [99.0, "한 번에"]], "base": 1,
		"desc": "대화 화면에서 글자가 나오는 빠르기입니다."},
	{"id": "sfx", "name": "효과음", "choices": [[0.0, "끔"], [0.35, "작게"], [0.7, "보통"], [1.0, "크게"]], "base": 2,
		"desc": "효과음의 크기입니다."},
	{"id": "music", "name": "배경음악", "choices": [[0.0, "끔"], [0.35, "작게"], [0.7, "보통"], [1.0, "크게"]], "base": 2,
		"desc": "배경음악의 크기입니다."},
	{"id": "tips", "name": "전투 도움말", "choices": [[true, "켬"], [false, "끔"]], "base": 0,
		"desc": "새 조작이나 새 적이 나올 때 화면 아래에 짧은 안내를 띄웁니다."},
	{"id": "reset_tips", "name": "도움말 다시 보기", "choices": [], "base": 0,
		"desc": "이미 본 도움말을 처음부터 다시 띄웁니다. Enter 로 실행합니다."},
]

## 조작 안내 [하는 일, 키]
const KEYS := [
	["이동", "A / D  또는  ← / →"],
	["점프 (공중에서 한 번 더)", "Space"],
	["발판에서 내려가기", "S + Space  또는  ↓ + Space"],
	["기본 공격 (연달아 4타)", "J  또는  Z"],
	["띄우기", "W + J"],
	["공중 공격", "점프 중 J"],
	["스킬 1 / 스킬 2", "K / L   또는   X / C"],
	["오의 (게이지가 가득 찼을 때)", "O  또는  V"],
	["대시 (지나가는 동안 무적)", "Shift"],
	["교대 (다음 귀족)", "I  또는  U"],
	["교대 (지명)", "1 / 2 / 3"],
	["일시 정지", "Esc"],
]

## 전투 도움말: id 는 한 번 본 것을 기억하는 이름
const TIPS := {
	"move": "A·D 로 움직이고 J 를 연달아 눌러 4연타를 넣습니다. 적이 성문에 닿지 않게 막으십시오.",
	"dash": "적 머리 위에 빨간 느낌표가 뜨면 곧 공격합니다. Shift 대시로 지나가면 맞지 않습니다.",
	"skill": "K 와 L 은 스킬입니다. 쓰고 나면 다시 찰 때까지 기다려야 합니다.",
	"tag": "I 를 누르면 다음 귀족과 교대합니다. 공격하는 도중에 교대하면 물러나는 귀족이 마무리 일격을 넣습니다.",
	"ult": "오의 게이지가 가득 찼습니다. O 를 눌러 오의를 쓰십시오.",
	"quill": "가시 고슴도치: 멀리서 가시를 쏩니다. 대시나 점프로 피하고 다가가서 먼저 쓰러뜨리십시오.",
	"turtle": "바위등 거북: 앞에서 오는 가벼운 공격을 등딱지로 막습니다. 4타째, 띄우기(W+J), 스킬은 막지 못하고 세 번 막으면 등딱지가 열립니다.",
	"toad": "불씨 두꺼비: 성문에 닿으면 터집니다. 그 전에 쓰러뜨리면 주변의 적까지 휘말립니다.",
	"archer": "황혼 궁수: 멀리서 화살을 쏩니다. 대시나 점프로 피하고 다가가서 먼저 쓰러뜨리십시오.",
	"shield": "방패병: 앞에서 오는 가벼운 공격을 막습니다. 4타째, 띄우기(W+J), 스킬은 막지 못하고 세 번 막으면 방패가 열립니다.",
	"bomber": "폭탄 도깨비: 성문에 닿으면 터집니다. 그 전에 쓰러뜨리면 주변의 적까지 휘말립니다.",
	"brute": "공성 거인: 밀리지도 뜨지도 않습니다. 강한 일격에만 잠깐 멈추니 4타째와 스킬을 맞히십시오.",
	"healer": "어둠의 술사: 다친 적을 고칩니다. 뒤에 숨어 있어도 먼저 쓰러뜨리십시오.",
	"boss": "균열의 기사: 망치를 들어 올리면 충격파가 옵니다. 점프로 넘으십시오.",
	"guest": "위기에 처하면 후드를 쓴 누군가가 잠시 함께 싸워 줍니다.",
}


static func has(id: String) -> bool:
	for it in ITEMS:
		if it["id"] == id:
			return true
	return false


static func index(id: String) -> int:
	for it in ITEMS:
		if it["id"] == id:
			return clampi(int(Save.data["opt"].get(id, it["base"])), 0, maxi(0, it["choices"].size() - 1))
	return 0


## 그 설정의 지금 값
static func value(id: String):
	for it in ITEMS:
		if it["id"] == id:
			return it["choices"][index(id)][0]
	return null


## 설정을 한 칸 옮긴다
static func step(id: String, d: int) -> void:
	for it in ITEMS:
		if it["id"] == id and it["choices"].size() > 0:
			Save.data["opt"][id] = (index(id) + d + it["choices"].size()) % it["choices"].size()
			Save.save_file()
	apply()


## 화면 설정을 실제 창에 적용한다
static func apply() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if value("screen") == "full" else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


## 그 도움말을 아직 안 봤고 도움말이 켜져 있으면 본 것으로 적고 문장을 돌려준다. 아니면 ""
static func tip(id: String) -> String:
	if not value("tips") or Save.data["tips_seen"].has(id) or not TIPS.has(id):
		return ""
	Save.data["tips_seen"].append(id)
	Save.save_file()
	return TIPS[id]
