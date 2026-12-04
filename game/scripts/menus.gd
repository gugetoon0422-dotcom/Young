class_name Menus
extends Node2D
## 전투 밖의 화면: 타이틀, 영주의 저택, 스테이지 선택, 편성. 고해상도(1920×1080)로 그린다.

const SLOT_NAMES := ["조종 1", "조종 2", "조종 3", "버프", "오토"]
const SLOT_HELP := [
	"조종: 직접 조작하는 귀족. 전투 중 교대하며 싸운다. 처음 나서는 귀족이다.",
	"조종: 직접 조작하는 귀족. 전투 중 교대하며 싸운다. 비워 둘 수 있다.",
	"조종: 직접 조작하는 귀족. 전투 중 교대하며 싸운다. 비워 둘 수 있다.",
	"버프: 전투에 나서지 않고, 고유한 효과를 팀 전체에 준다. 비워 둘 수 있다.",
	"오토: 필드에서 스스로 싸운다. 기본 공격과 첫 번째 스킬만 쓰고, 쓰러질 수 있다. 비워 둘 수 있다.",
]

# 저택에서 할 수 있는 일: [이름, 설명, 열려 있는지]
const MANSION := [
	["출정", "스테이지를 골라 전장으로 나선다.", true],
	["귀족 관리", "레벨과 스테이터스를 살핀다.", true],
	["영지", "성문과 방어 시설을 강화한다.", true],
	["교류", "귀족들과 이야기를 나눈다.", true],
	["기록", "지나간 이야기를 다시 본다.", true],
	["타이틀로", "", true],
]

var main: Node
var font: Font
var illust := {}
var screen := "title"
var t := 0.0
var stage_sel := 0
var stage_scroll := 0.0      # 스테이지 선택 화면의 가로 위치(부드럽게 따라간다)
var mansion_sel := 0
var noble_i := 0             # 귀족 관리에서 보고 있는 귀족
var stat_i := 0              # 고른 스테이터스 줄
var domain_i := 0            # 영지에서 고른 시설
var record_i := 0            # 기록에서 고른 장면
var crests := {}             # 도감의 깃발 띠 그림
var hot: Array = []          # 이번 화면에서 누를 수 있는 자리 [자리, 올렸을 때 할 일, 눌렀을 때 할 일]
var mouse_pos := Vector2(-1, -1)
var nations := {}            # 도감의 나라 깃발 색과 이름 (game/art/ui/nations.json)
var title_i := 0             # 타이틀에서 고른 항목
var opt_i := 0               # 설정에서 고른 항목
var opt_msg_t := 0.0
const TITLE := ["시작", "설정", "조작 안내", "끝내기"]
var bond_i := 0              # 교류에서 고른 귀족
var hall := BondHall.new()
var codex_set := {}                  # illust/codex/codex.json
var codex_pick := {}                 # 귀족 키 → 지금 고른 대표 그림 번호   # 교류 화면의 초상화 복도
var bond_msg := ""
var bond_msg_t := 0.0
var slot_i := 0              # 장비 화면에서 고른 자리
var item_i := 0              # 장비 화면에서 고른 장비
var in_list := false         # 장비 화면: 자리를 고르는 중(false)인지 장비를 고르는 중(true)인지
var equip_msg := ""
var equip_msg_t := 0.0
var domain_msg := ""         # 영지 화면 아래에 잠깐 보이는 알림
var domain_msg_t := 0.0
var slots: Array = []       # [조종1, 조종2, 조종3, 버프, 오토] 의 캐릭터 키
var row := 0                # 편성 화면에서 고른 줄 (5 = 출전)


func open(name: String) -> void:
	screen = name
	t = 0.0
	if name == "formation":
		var r: Dictionary = Save.data["roster"]
		var pty: Array = r["party"].duplicate()
		while pty.size() < 3:  # 비어 있는 조종 자리는 "" 로 채워 다섯 칸을 맞춘다
			pty.append("")
		slots = pty + [r["buff"], r["auto"]]
		row = 0
	elif name == "mansion":
		mansion_sel = 0
	elif name == "bond":
		hall.enter(bond_i)
		bond_msg_t = 0.0
	elif name == "stages":
		stage_sel = clampi(stage_sel, 0, Stages.ORDER.size() - 1)


func _process(delta: float) -> void:
	t += delta
	if screen == "bond":
		hall.update(delta)
	queue_redraw()


func key(code: int) -> void:
	var left := code == KEY_A or code == KEY_LEFT
	var right := code == KEY_D or code == KEY_RIGHT
	var up := code == KEY_W or code == KEY_UP
	var down := code == KEY_S or code == KEY_DOWN
	var ok := code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_J or code == KEY_SPACE
	var back := code == KEY_ESCAPE
	if up or down or left or right:
		Sfx.play("ui_move", 0.6)
	elif ok:
		Sfx.play("ui_ok", 0.8)
	elif back:
		Sfx.play("ui_back", 0.7)
	match screen:
		"title":
			if up:
				title_i = (title_i + TITLE.size() - 1) % TITLE.size()
			elif down:
				title_i = (title_i + 1) % TITLE.size()
			elif ok:
				match title_i:
					0:
						main.enter_mansion()
					1:
						open("settings")
					2:
						open("keys")
					3:
						get_tree().quit()
		"settings":
			var it: Dictionary = Opt.ITEMS[opt_i]
			if up:
				opt_i = (opt_i + Opt.ITEMS.size() - 1) % Opt.ITEMS.size()
			elif down:
				opt_i = (opt_i + 1) % Opt.ITEMS.size()
			elif (left or right or ok) and it["choices"].size() > 0:
				Opt.step(it["id"], -1 if left else 1)
			elif ok and it["id"] == "reset_tips":
				Save.data["tips_seen"] = []
				Save.save_file()
				opt_msg_t = 2.4
			elif back:
				if main.world != null:  # 전투의 일시 정지에서 열었으면 그리로 돌아간다
					visible = false
				else:
					open("title")
		"keys":
			if back or ok:
				open("title")
		"mansion":
			if up:
				mansion_sel = (mansion_sel + MANSION.size() - 1) % MANSION.size()
			elif down:
				mansion_sel = (mansion_sel + 1) % MANSION.size()
			elif ok and MANSION[mansion_sel][2]:
				open(["stages", "cards", "domain", "bond", "record", "title"][mansion_sel])
			elif back:
				open("title")
		"nobles":
			var keys: Array = Chars.keys()
			if left:
				noble_i = (noble_i + keys.size() - 1) % keys.size()
			elif right:
				noble_i = (noble_i + 1) % keys.size()
			elif up:
				stat_i = (stat_i + Growth.STATS.size() - 1) % Growth.STATS.size()
			elif down:
				stat_i = (stat_i + 1) % Growth.STATS.size()
			elif ok:
				Growth.add_point(keys[noble_i], Growth.STATS[stat_i]["id"], 1)
			elif code == KEY_BACKSPACE or code == KEY_K or code == KEY_X:
				Growth.add_point(keys[noble_i], Growth.STATS[stat_i]["id"], -1)
			elif code == KEY_E:
				slot_i = 0
				in_list = false
				open("equip")
			elif back or code == KEY_TAB:
				open("codex")
		"cards":
			CodexList.key(self, code)
		"codex":
			var ckeys: Array = Chars.keys()
			var pics: Array = _codex_pics(ckeys[noble_i])
			if (left or right) and pics.size() > 1:  # 그림이 여러 장인 귀족은 ← → 로 대표 그림을 바꿔 본다
				codex_pick[ckeys[noble_i]] = (_codex_pick(ckeys[noble_i]) + (1 if right else pics.size() - 1)) % pics.size()
			elif left or up:
				noble_i = (noble_i + ckeys.size() - 1) % ckeys.size()
			elif right or down:
				noble_i = (noble_i + 1) % ckeys.size()
			elif ok or code == KEY_TAB:  # 스테이터스(포인트 나누기)
				open("nobles")
			elif code == KEY_E:
				slot_i = 0
				in_list = false
				open("equip")
			elif back:
				open("cards")
		"equip":
			var ekeys: Array = Chars.keys()
			var ek: String = ekeys[noble_i]
			var slot: String = Equip.SLOTS[slot_i][0]
			var list := Equip.owned(slot)
			if not in_list:
				if left:
					noble_i = (noble_i + ekeys.size() - 1) % ekeys.size()
				elif right:
					noble_i = (noble_i + 1) % ekeys.size()
				elif up:
					slot_i = (slot_i + Equip.SLOTS.size() - 1) % Equip.SLOTS.size()
				elif down:
					slot_i = (slot_i + 1) % Equip.SLOTS.size()
				elif ok and list.size() > 0:
					in_list = true
					item_i = 0
				elif ok:
					_equip_say("이 자리에 쓸 장비가 아직 없습니다. 스테이지를 막으면 얻습니다.")
				elif code == KEY_BACKSPACE:
					Equip.take_off(ek, slot)
				elif back:
					open("codex")
			else:
				item_i = clampi(item_i, 0, maxi(0, list.size() - 1))
				if up:
					item_i = (item_i + list.size() - 1) % list.size()
				elif down:
					item_i = (item_i + 1) % list.size()
				elif ok:
					Equip.put_on(ek, int(list[item_i]["uid"]))
					_equip_say("%s 에게 %s 을(를) 채웠습니다." % [Chars.LIST[ek]["name"], Equip.label(list[item_i])])
					in_list = false
				elif code == KEY_R:
					var c := Equip.upgrade_cost(list[item_i])
					if c < 0:
						_equip_say("이미 최대 단계입니다.")
					elif Equip.upgrade(int(list[item_i]["uid"])):
						_equip_say("%s 이(가) 되었습니다." % Equip.label(list[item_i]))
					else:
						_equip_say("금화가 %d 모자랍니다." % (c - int(Save.data["gold"])))
				elif back or left:
					in_list = false
		"bond":  # 걷기는 누르고 있는 동안 BondHall 이 직접 읽는다
			if ok:
				_bond_talk()
			elif back:
				open("mansion")
		"record":
			var scenes := Dialogue.scene_list()
			if up and scenes.size() > 0:
				record_i = (record_i + scenes.size() - 1) % scenes.size()
			elif down and scenes.size() > 0:
				record_i = (record_i + 1) % scenes.size()
			elif ok and scenes.size() > 0 and Save.data["seen"].has(scenes[record_i]):
				main.play_scene(scenes[record_i], func() -> void: main.to_menu("record"), true)
			elif back:
				open("mansion")
		"domain":
			if up:
				domain_i = (domain_i + Domain.LIST.size() - 1) % Domain.LIST.size()
			elif down:
				domain_i = (domain_i + 1) % Domain.LIST.size()
			elif ok:
				var f: Dictionary = Domain.LIST[domain_i]
				var c := Domain.cost(f["id"])
				if c < 0:
					domain_msg = "이미 최대 단계입니다."
				elif Domain.upgrade(f["id"]):
					domain_msg = "%s  %d단계가 되었습니다." % [f["name"], Domain.lv(f["id"])]
				else:
					domain_msg = "금화가 %d 모자랍니다." % (c - int(Save.data["gold"]))
				domain_msg_t = 2.2
			elif back:
				open("mansion")
		"stages":
			if left:
				stage_sel = maxi(0, stage_sel - 1)
			elif right:
				stage_sel = mini(Stages.ORDER.size() - 1, stage_sel + 1)
			elif ok and Save.unlocked(Stages.ORDER[stage_sel]):
				open("formation")
			elif back:
				open("mansion")
		"formation":
			if up:
				row = (row + 5) % 6
			elif down:
				row = (row + 1) % 6
			elif (left or right) and row < 5:
				_cycle(row, -1 if left else 1)
			elif ok and row == 5:
				Save.data["roster"] = {"party": [slots[0], slots[1], slots[2]].filter(func(k: String) -> bool: return k != ""), "buff": slots[3], "auto": slots[4]}
				Save.save_file()
				main.go_battle(Stages.ORDER[stage_sel])
			elif ok:
				row = 5
			elif back:
				open("stages")


## 그 자리의 귀족을 다음 사람으로 바꾼다. 그 사람이 다른 자리에 있었다면 서로 자리를 맞바꾼다
func _cycle(i: int, d: int) -> void:
	var keys: Array = Chars.keys()
	if i > 0:
		keys = [""] + keys  # 조종 1 을 뺀 자리는 비워 둘 수 있다
	var next: String = keys[(keys.find(slots[i]) + d + keys.size()) % keys.size()]
	var j := slots.find(next) if next != "" else -1
	if j == 0 and slots[i] == "":
		return  # 조종 1 의 귀족을 빈 자리와 맞바꿀 수는 없다
	if j >= 0:
		slots[j] = slots[i]
	slots[i] = next


## 누를 수 있는 자리를 적어 둔다. click 을 주지 않으면 "고르고 Enter" 와 같다
func _hot(rect: Rect2, hover: Callable, click := Callable()) -> void:
	hot.append([rect, hover, click])


## 마우스가 움직이거나 눌렸을 때. 왼쪽 버튼 = 결정, 오른쪽 버튼 = 돌아가기(Esc)
func mouse(pos: Vector2, left: bool, right: bool) -> void:
	mouse_pos = pos
	if right:
		key(KEY_ESCAPE)
		return
	for i in range(hot.size() - 1, -1, -1):
		var h: Array = hot[i]
		if h[0].has_point(pos):
			h[1].call()
			if left:
				if h[2].is_valid():
					h[2].call()
				else:
					key(KEY_ENTER)
			return


## 메뉴 화면의 글자. 큰 글자(이름·제목)는 명조, 나머지는 고딕. 굵은 테두리 대신 옅은 그림자를 둔다
func _text(pos: Vector2, text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	Ui.load_fonts()
	var f: Font = Ui.title_font if size >= 40 else Ui.bold_font
	if color == Color("ffd766") or color == Color("ffe45c"):
		color = Ui.GOLD_HI
	elif color == Color("ffe9a8"):
		color = Ui.GOLD
	draw_string_outline(f, pos + Vector2(0, 2), text, align, width, size, 4, Color(0.04, 0.01, 0.02, 0.6))
	draw_string(f, pos, text, align, width, size, color)


## 화면 제목: 장식 제목판 위에 명조 글자
func _title(text: String, center := false) -> void:
	Ui.load_fonts()
	var r := Rect2(730.0 if center else 96.0, 6.0, 460.0 if center else 400.0, 111.0)
	if Ui.frame(self, "title_plate", r):
		var ts := Ui.fit(Ui.title_font, text, 30, r.size.x - 190.0)  # 양쪽 장식 안쪽에만 글자를 둔다
		Ui.text(self, Ui.title_font, Vector2(r.position.x, 62.0 + ts * 0.36), text, ts, Ui.GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	else:
		Ui.text(self, Ui.title_font, Vector2(r.position.x, 100), text, 60, Ui.GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT, r.size.x)


## 판: 고른 것은 와인빛 진홍에 밝은 금선, 아닌 것은 검붉은 판에 청동선. 안쪽에 가는 금줄을 한 겹 더 두른다
## (fill·border 는 예전 색 지정이 남은 것이라 쓰지 않는다)
func _panel(rect: Rect2, _fill: Color, _border: Color, on: bool) -> void:
	var a := Color("7a1820") if on else Color("1e0f13")
	var b := Color("4a0e14") if on else Color("120a0c")
	var al := 0.96 if on else 0.9
	draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([Color(a, al), Color(a, al), Color(b, al), Color(b, al)]))
	draw_rect(rect, Ui.GOLD_HI if on else Ui.GOLD_DIM, false, 3.0 if on else 2.0)
	if rect.size.x > 24.0 and rect.size.y > 24.0:
		draw_rect(rect.grow(-6.0), Color(Ui.GOLD if on else Ui.GOLD_DIM, 0.45), false, 1.0)
	for c in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		Ui.diamond(self, c, 5.0 if on else 4.0, Ui.GOLD_HI if on else Ui.GOLD)


## 화면마다 깔리는 배경: 배경 그림을 어둡게 눌러 깔고 네 귀퉁이에 장식을 둔다
const SCREEN_BG := {"title": "gate", "domain": "town", "stages": "gate", "formation": "gate", "bond": "yard"}

func _backdrop() -> void:
	var bg := Ui.picture("res://bg/%s.png" % SCREEN_BG.get(screen, "mansion"))
	if bg != null:
		var k := maxf(1920.0 / bg.get_width(), 1080.0 / bg.get_height())
		var sz := Vector2(bg.get_width(), bg.get_height()) * k
		draw_texture_rect(bg, Rect2((Vector2(1920, 1080) - sz) * 0.5, sz), false)
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0.05, 0.02, 0.04, 0.5 if screen == "title" else 0.74))
	else:
		draw_rect(Rect2(0, 0, 1920, 1080), Ui.BASE)
	_corners()


func _corners() -> void:
	var corner := Ui.kit("corner")
	if corner == null:
		return
	# 위쪽 두 귀퉁이에만 둔다(아래에는 조작 안내 글자가 있다)
	for c in [[Vector2(10, 10), Vector2(1, 1)], [Vector2(1910, 10), Vector2(-1, 1)]]:
		draw_set_transform(c[0], 0.0, c[1])
		draw_texture_rect(corner, Rect2(0, 0, 110, 111), false, Color(1, 1, 1, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	hot = []
	if screen != "codex" and screen != "cards" and screen != "mansion" and screen != "bond":
		_backdrop()
	match screen:
		"title":
			_draw_title()
		"settings":
			_draw_settings()
		"keys":
			_draw_keys()
		"mansion":
			_draw_mansion()
		"nobles":
			_draw_nobles()
		"cards":
			CodexList.draw(self)
		"codex":
			_draw_codex()
		"equip":
			_draw_equip()
		"bond":
			_draw_bond()
		"record":
			_draw_record()
		"domain":
			_draw_domain()
		"stages":
			_draw_stages()
		"formation":
			_draw_formation()


func _draw_title() -> void:
	var keys: Array = ["adel", "karin", "elli", "lia", "rosetta"].filter(func(k: String) -> bool: return illust.has(k))
	for i in range(keys.size()):
		var tex: Texture2D = illust[keys[i]]
		var h := 900.0
		var w := tex.get_width() * h / tex.get_height()
		draw_texture_rect(tex, Rect2(180.0 + i * 420.0 - w * 0.5, 220.0, w, h), false, Color(1, 1, 1, 0.9))
	Ui.shade(self, Rect2(0, 0, 1920, 460), 0.85, 0.0)
	Ui.shade(self, Rect2(0, 480, 1920, 600), 0.0, 0.85)
	_text(Vector2(0, 200), "NOBLESSE RAMPART", 130, Color("ffd766"), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	_text(Vector2(0, 290), "성벽의 귀족들", 64, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	for i in range(TITLE.size()):
		var on := i == title_i
		var y := 600.0 + i * 88.0
		var br := Rect2(700.0 - (14.0 if on else 0.0), y, 520.0 + (28.0 if on else 0.0), 67.0)
		_hot(br, func() -> void: title_i = i)
		if not Ui.frame(self, "button_hover" if on else "button", br):
			_panel(br, Color.BLACK, Color.BLACK, on)
		Ui.text(self, Ui.title_font, Vector2(br.position.x, y + 46), TITLE[i], 34, Ui.GOLD_HI if on else Ui.TEXT, HORIZONTAL_ALIGNMENT_CENTER, br.size.x)
	_text(Vector2(0, 1040), "↑ ↓  선택      Enter  결정", 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)


func _draw_settings() -> void:
	_title("설정")
	for i in range(Opt.ITEMS.size()):
		var it: Dictionary = Opt.ITEMS[i]
		var on := i == opt_i
		var y := 170.0 + i * 122.0
		_hot(Rect2(80, y, 1760, 112), func() -> void: opt_i = i)
		_panel(Rect2(80, y, 1760, 112), Color(0.5, 0.16, 0.3, 0.96) if on else Color(0.14, 0.08, 0.3, 0.94), Color("ffd766") if on else Color("8a7ab8"), on)
		_text(Vector2(116, y + 54), it["name"], 40, Color.WHITE)
		_text(Vector2(116, y + 92), it["desc"], 24, Color(0.86, 0.84, 0.96))
		if it["choices"].size() > 0:
			var label: String = it["choices"][Opt.index(it["id"])][1]
			_text(Vector2(80, y + 70), ("◀   %s   ▶" % label) if on else label, 38, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_RIGHT, 1720.0)
		elif on:
			_text(Vector2(80, y + 70), "Enter 실행", 34, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_RIGHT, 1720.0)
	opt_msg_t -= get_process_delta_time()
	if opt_msg_t > 0.0:
		_text(Vector2(0, 900), "도움말이 처음부터 다시 나옵니다.", 34, Color("9be37a"), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	_text(Vector2(80, 1050), "↑ ↓  항목      ← →  바꾸기      Esc  돌아가기", 28, Color.WHITE)


func _draw_keys() -> void:
	_title("조작 안내")
	for i in range(Opt.KEYS.size()):
		var y := 180.0 + i * 70.0
		_panel(Rect2(80, y, 1300, 60), Color(0.14, 0.08, 0.3, 0.94), Color("8a7ab8"), false)
		_text(Vector2(110, y + 42), Opt.KEYS[i][0], 32, Color.WHITE)
		_text(Vector2(80, y + 42), Opt.KEYS[i][1], 32, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_RIGHT, 1270.0)
	_panel(Rect2(1420, 180, 420, 300), Color(0.14, 0.08, 0.3, 0.94), Color("8a7ab8"), false)
	draw_multiline_string(font, Vector2(1446, 226), "메뉴와 대화\n\n↑ ↓ ← →  고르기\nEnter  결정 · 다음 대사\nEsc  돌아가기\nCtrl  대사 빨리 넘기기\nB  지난 대사", HORIZONTAL_ALIGNMENT_LEFT, 380.0, 26, -1, Color.WHITE)
	_text(Vector2(80, 1050), "Esc  돌아가기", 28, Color.WHITE)


func _draw_mansion() -> void:
	Ui.load_fonts()
	# 배경: 저택 집무실 그림(game/bg/mansion.png). 없으면 짙은 바탕
	var bg := Ui.picture("res://bg/mansion.png")
	if bg != null:
		var k := maxf(1920.0 / bg.get_width(), 1080.0 / bg.get_height())
		var sz := Vector2(bg.get_width(), bg.get_height()) * k
		draw_texture_rect(bg, Rect2((Vector2(1920, 1080) - sz) * 0.5, sz), false)
	else:
		draw_rect(Rect2(0, 0, 1920, 1080), Ui.BASE)
	# 메뉴가 놓이는 왼쪽을 어둡게 눌러 글자가 읽히게 한다
	var dark := Color(0.05, 0.02, 0.04, 0.9)
	var clear := Color(0.05, 0.02, 0.04, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1000, 0), Vector2(1000, 1080), Vector2(0, 1080)]), PackedColorArray([dark, clear, clear, dark]))
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.05, 0.02, 0.04, 0.18))
	if illust.has("greg"):
		var tex: Texture2D = illust["greg"]
		var h := 1000.0
		var w := tex.get_width() * h / tex.get_height()
		draw_texture_rect(tex, Rect2(1380.0 - w * 0.5, 110.0, w, h), false)
	# 네 귀퉁이 장식 (왼쪽 위 그림을 뒤집어 쓴다)
	var corner := Ui.kit("corner")
	if corner != null:
		for c in [[Vector2(18, 18), Vector2(1, 1)], [Vector2(1902, 18), Vector2(-1, 1)], [Vector2(18, 1062), Vector2(1, -1)], [Vector2(1902, 1062), Vector2(-1, -1)]]:
			draw_set_transform(c[0], 0.0, c[1])
			draw_texture_rect(corner, Rect2(0, 0, 200, 202), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 제목판
	if Ui.frame(self, "title_plate", Rect2(130, 96, 600, 111)):
		Ui.text(self, Ui.title_font, Vector2(130, 164), "영주의 저택", 36, Ui.GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 600.0)
	else:
		_text(Vector2(100, 130), "영주의 저택", 72, Color("ffd766"))
	Ui.text(self, Ui.body_font, Vector2(130, 256), "어서 오십시오, 영주님. 오늘은 무엇을 하시겠습니까.", 26, Ui.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 600.0)
	# 메뉴 버튼
	for i in range(MANSION.size()):
		var item: Array = MANSION[i]
		var on := i == mansion_sel
		var y := 300.0 + i * 86.0
		var r := Rect2(150.0 - (14.0 if on else 0.0), y, 560.0 + (28.0 if on else 0.0), 67.0)
		_hot(r, func() -> void: mansion_sel = i)
		if not Ui.frame(self, "button_hover" if on else "button", r):
			_panel(r, Color(0.5, 0.16, 0.3, 0.96) if on else Color(0.14, 0.08, 0.3, 0.94), Color("ffd766") if on else Color("8a7ab8"), on)
		Ui.text(self, Ui.title_font, Vector2(r.position.x, y + 46), item[0], 34, (Ui.GOLD_HI if on else Ui.TEXT) if item[2] else Color(0.55, 0.55, 0.62), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	# 고른 항목의 설명과 금화
	var dv := Ui.kit("divider_simple")
	if not Ui.frame(self, "divider_simple", Rect2(130, 815, 600, 52)) and dv != null:
		draw_texture_rect(dv, Rect2(130, 822, 600, 38), false)
	Ui.text(self, Ui.body_font, Vector2(130, 900), MANSION[mansion_sel][1], 26, Ui.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 600.0)
	Ui.text(self, Ui.bold_font, Vector2(130, 950), "금화  %d" % int(Save.data["gold"]), 28, Ui.GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 600.0)
	Ui.text(self, Ui.body_font, Vector2(130, 1030), "↑ ↓  선택      Enter  결정      Esc  타이틀", 22, Ui.SUB, HORIZONTAL_ALIGNMENT_CENTER, 600.0)


func _draw_nobles() -> void:
	var keys: Array = Chars.keys()
	var k: String = keys[noble_i]
	var c: Dictionary = Chars.LIST[k]
	var d: Dictionary = Save.char_data(k)
	var lv := int(d["lv"])
	var b := Growth.bonus(k)
	if illust.has(k):
		var tex: Texture2D = illust[k]
		var h := 980.0
		var w := tex.get_width() * h / tex.get_height()
		draw_texture_rect(tex, Rect2(1440.0 - w * 0.5, 230.0, w * 0.86, h * 0.86), false)
	_title("귀족 관리")
	# 위쪽: 귀족 고르기
	for i in range(keys.size()):
		var kc: Dictionary = Chars.LIST[keys[i]]
		var on := i == noble_i
		var cw := minf(224.0, (1760.0 - 12.0 * (keys.size() - 1)) / keys.size())  # 인물 수에 맞춘 카드 폭
		var x := 80.0 + i * (cw + 12.0)
		_hot(Rect2(x, 130, cw, 84), func() -> void: pass, func() -> void: noble_i = i)
		_panel(Rect2(x, 130, cw, 84), Color(0.14, 0.08, 0.3, 0.94), Color("ffd766") if on else Color("8a7ab8"), on)
		draw_rect(Rect2(x, 130, cw, 8), Color(kc["main"]))
		_text(Vector2(x + 16, 170), kc["name"], Ui.fit(Ui.title_font, kc["name"], 24, cw - 32.0), Color.WHITE)
		_text(Vector2(x + 16, 198), "Lv.%d" % int(Save.char_data(keys[i])["lv"]), 18, Color("ffe9a8"))
		var fp := Growth.free_points(keys[i])
		if fp > 0:
			_text(Vector2(x, 198), "+%d" % fp, 18, Color("9be37a"), HORIZONTAL_ALIGNMENT_RIGHT, cw - 16.0)
	# 왼쪽: 레벨과 스테이터스
	_text(Vector2(80, 298), "%s   Lv.%d" % [c["full"], lv], 48, Color.WHITE)
	_text(Vector2(80, 250), "%s  ·  %s" % [Chars.ROLE_NAMES[c["role"]], c["note"]], 24, Color("ffe9a8"))
	if lv >= Growth.MAX_LV:
		_text(Vector2(80, 334), "최대 레벨", 26, Color("ffe9a8"))
	else:
		draw_rect(Rect2(80, 310, 620, 16), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(80, 310, 620.0 * clampf(float(d["exp"]) / Growth.need(lv), 0.0, 1.0), 16), Color("ffb400"))
		_text(Vector2(716, 326), "경험치  %d / %d" % [int(d["exp"]), Growth.need(lv)], 24, Color("ffe9a8"))
	var fpn := Growth.free_points(k)
	_text(Vector2(80, 390), "남은 포인트  %d" % fpn, 34, Color("9be37a") if fpn > 0 else Color(0.8, 0.78, 0.95))
	for i in range(Growth.STATS.size()):
		var st: Dictionary = Growth.STATS[i]
		var on := i == stat_i
		var y := 420.0 + i * 108.0
		var pts := int(d["pts"][st["id"]])
		_hot(Rect2(80, y, 900, 92), func() -> void: stat_i = i)
		_panel(Rect2(80, y, 900, 92), Color(0.14, 0.08, 0.3, 0.94), Color("ffd766") if on else Color("8a7ab8"), on)
		_text(Vector2(108, y + 44), st["name"], 36, Color.WHITE)
		_text(Vector2(108, y + 78), st["desc"], 22, Color(0.82, 0.8, 0.95))
		for q in range(12):
			draw_rect(Rect2(420.0 + q * 30.0, y + 26, 22, 22), Color(c["main"]) if q < pts else Color(1, 1, 1, 0.15))
		_text(Vector2(80, y + 50), "%d" % pts, 40, Color("ffe45c"), HORIZONTAL_ALIGNMENT_RIGHT, 870.0)
	# 지금 수치
	var y2 := 420.0 + Growth.STATS.size() * 108.0 + 30.0
	_text(Vector2(80, y2), "최대 체력  %d      공격력  ×%.2f      스킬 대기  ×%.2f      오의 획득  ×%.2f" % [roundi(c["hp"] * b["hp"]), c["atk"] * b["atk"], b["cd"], b["ult"]], 26, Color.WHITE)
	_text(Vector2(80, y2 + 40), "버프 출전 시:  %s  (효과 ×%.2f)" % [c["buff_text"], b["sup"]], 26, Color("ffe9a8"))
	_text(Vector2(80, 1050), "← →  귀족      ↑ ↓  스테이터스      Enter  포인트 넣기      Backspace  빼기      E  장비      Esc  귀족 도감", 28, Color.WHITE)


## 귀족 도감 (캐릭터 살펴보기).
## 구성(디렉터 방향, 2026-12-03): 왼쪽에 나라 색 면 + 아주 흐린 문장(자리 고정), 그 위에 귀족 목록, 인물은 색면과 밝은 면의 경계에 걸쳐 크게,
## 오른쪽 밝은 면에 이름과 정보. 그림 자료는 game/art/ui/
## 귀족 도감의 대표 그림 목록(illust/codex/codex.json). 없는 귀족은 빈 목록 — 그때는 대화 일러스트를 쓴다
func _codex_entry(k: String) -> Dictionary:
	if codex_set.is_empty():
		var path := "res://illust/codex/codex.json"
		codex_set = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {"_": 0}
	var e = codex_set.get(k, {})
	return e if e is Dictionary else {}


func _codex_pics(k: String) -> Array:
	return _codex_entry(k).get("images", [])


func _codex_pick(k: String) -> int:
	return clampi(int(codex_pick.get(k, _codex_entry(k).get("default", 0))), 0, maxi(0, _codex_pics(k).size() - 1))


func _codex_tex(k: String) -> Texture2D:
	var pics := _codex_pics(k)
	if pics.size() > 0:
		var path := "res://illust/codex/%s" % pics[_codex_pick(k)]
		if ResourceLoader.exists(path):
			if not crests.has(path):  # 가져온 그림이 투명 정보를 잃는 경우가 있어, 그림 데이터에서 다시 만든다
				crests[path] = ImageTexture.create_from_image(load(path).get_image())
			return crests[path]
	return illust.get(k)


func _draw_codex() -> void:
	Ui.load_fonts()
	if nations.is_empty():
		nations = JSON.parse_string(FileAccess.get_file_as_string("res://art/ui/nations.json"))
	var keys: Array = Chars.keys()
	noble_i = clampi(noble_i, 0, keys.size() - 1)
	var k: String = keys[noble_i]
	var c: Dictionary = Chars.LIST[k]
	var nat: Dictionary = nations.get(c["nation"], {})
	var has_nat := not nat.is_empty()
	var n_top := Color(nat["top"]) if has_nat else Color("3a3440")
	var n_bot := Color(nat["bottom"]) if has_nat else Color("7a7284")
	var ink := Color("2a2226")           # 밝은 면 위의 글자색
	var ink_sub := Color("6a5c5e")
	var gold := Color("b09260")
	# 1. 밝은 종이 바탕
	var pa := Color("f1ede6")
	var pb := Color("dcd5cc")
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]), PackedColorArray([pa, pa, pb, pb]))
	# 2. 왼쪽의 나라 색 면: 오른쪽 경계가 비스듬하다. 위는 짙고 아래는 밝은 나라 색
	var edge_top := 770.0
	var edge_bot := 520.0
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(edge_top, 0), Vector2(edge_bot, 1080), Vector2(0, 1080)]), PackedColorArray([n_top, n_top.lerp(n_bot, 0.35), n_bot, n_bot.lerp(n_top, 0.4)]))
	draw_line(Vector2(edge_top + 14.0, 0), Vector2(edge_bot + 14.0, 1080), Color(n_bot, 0.55), 3.0)
	draw_line(Vector2(edge_top + 26.0, 0), Vector2(edge_bot + 26.0, 1080), Color(gold, 0.5), 1.0)
	# 2-2. 천 질감을 배경 전체에 얇게 깐다 (색면과 밝은 면 모두)
	if not crests.has("fabric"):
		crests["fabric"] = ImageTexture.create_from_image(load("res://ui/fabric_overlay.png").get_image())
	draw_texture_rect(crests["fabric"], Rect2(0, 0, 1920, 1080), false, Color(1, 1, 1, 0.3))
	# 3. 아주 흐린 문장: 색면 위에 크게 하나, 밝은 면 오른쪽 아래에 더 흐리게 하나
	if has_nat:
		var crest_path := "res://art/ui/nations/%s.png" % c["nation"]
		if ResourceLoader.exists(crest_path):
			if not crests.has(crest_path):  # 가져온 그림이 투명 정보를 잃는 경우가 있어, 그림 데이터에서 다시 만든다
				crests[crest_path] = ImageTexture.create_from_image(load(crest_path).get_image())
			draw_texture_rect(crests[crest_path], Rect2(10, 260, 560, 560), false, Color(1, 1, 1, 0.13))  # 배경 문장의 자리는 고정(화면 세로 가운데)
			draw_texture_rect(crests[crest_path], Rect2(1500, 640, 460, 460), false, Color(1, 1, 1, 0.07))
	# 4. 왼쪽의 귀족 목록: 얼굴과 이름을 세로로 늘어놓는다. 고른 귀족은 밝은 판으로 튀어나온다
	draw_string(Ui.title_font, Vector2(44, 78), "귀족 도감", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1, 1, 1, 0.9))
	draw_line(Vector2(44, 98), Vector2(284, 98), Color(1, 1, 1, 0.35), 1.0)
	var row_h := minf(104.0, 880.0 / keys.size())
	var row_box := StyleBoxFlat.new()
	row_box.set_corner_radius_all(6)
	for i in range(keys.size()):
		var lk: String = keys[i]
		var lc: Dictionary = Chars.LIST[lk]
		var on := i == noble_i
		var ry := 124.0 + i * row_h
		var rw := 276.0 if on else 240.0
		row_box.bg_color = Color("f4ead6") if on else Color(0.08, 0.05, 0.1, 0.42)
		row_box.border_color = Color("d6ba82")
		row_box.set_border_width_all(2 if on else 0)
		draw_style_box(row_box, Rect2(36, ry, rw, row_h - 12.0))
		_hot(Rect2(36, ry, rw, row_h - 12.0), func() -> void: pass, func() -> void: noble_i = i)
		var ph := row_h - 24.0  # 얼굴 칸: 일러스트에서 얼굴 둘레만 잘라 보여 준다
		if illust.has(lk):
			var f: Array = lc["face"]
			var fr: float = f[2] * 1.15
			draw_texture_rect_region(illust[lk], Rect2(42, ry + 6.0, ph, ph), Rect2(f[0] - fr, f[1] - fr, fr * 2.0, fr * 2.0), Color.WHITE if on else Color(0.82, 0.8, 0.84))
		draw_rect(Rect2(42, ry + 6.0, ph, ph), Color("d6ba82") if on else Color(1, 1, 1, 0.3), false, 2.0)
		var ln: Dictionary = nations.get(lc["nation"], {})
		draw_rect(Rect2(42 + ph + 8.0, ry + 10.0, 5, ph - 8.0), Color(ln["bottom"]) if not ln.is_empty() else Color("7a7284"))
		draw_string(Ui.title_font, Vector2(42 + ph + 24.0, ry + row_h * 0.5 - 2.0), lc["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 28 if on else 24, Color("2a2226") if on else Color(1, 1, 1, 0.92))
		draw_string(Ui.bold_font, Vector2(42 + ph + 24.0, ry + row_h * 0.5 + 24.0), Chars.ROLE_NAMES[lc["role"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("6a5c5e") if on else Color(1, 1, 1, 0.6))
	# 5. 인물: 색면과 밝은 면의 경계에 걸쳐 크게. 뒤에 옅은 그림자
	var tex := _codex_tex(k)
	if tex != null:
		var h := 1380.0
		var w := tex.get_width() * h / tex.get_height()
		var body := Rect2(730.0 - w * 0.5, 60.0, w, h)
		draw_texture_rect(tex, Rect2(body.position + Vector2(20, 16), body.size), false, Color(0, 0, 0, 0.22))
		draw_texture_rect(tex, body, false)
	var labels: Array = _codex_entry(k).get("labels", [])
	if _codex_pics(k).size() > 1 and labels.size() == _codex_pics(k).size():  # 그림 이름표: 지금 보는 것을 밝게
		var line := "◀   " + "   ·   ".join(labels) + "   ▶"
		var lw: float = Ui.bold_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var pill := StyleBoxFlat.new()
		pill.bg_color = Color(0.1, 0.06, 0.08, 0.82)
		pill.border_color = Color("d6ba82")
		pill.set_border_width_all(1)
		pill.set_corner_radius_all(22)
		var px := 730.0 - lw * 0.5
		draw_style_box(pill, Rect2(px - 28.0, 1000, lw + 56.0, 46))
		var cx := px
		var parts: Array = ["◀   "]
		for i in range(labels.size()):
			parts.append(labels[i])
			parts.append("   ·   " if i < labels.size() - 1 else "   ▶")
		for i in range(parts.size()):
			var is_label := i % 2 == 1
			var cur := is_label and (i - 1) / 2 == _codex_pick(k)
			draw_string(Ui.bold_font, Vector2(cx, 1031), parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("ffe9a8") if cur else (Color(1, 1, 1, 0.5) if is_label else Color("d6ba82")))
			cx += Ui.bold_font.get_string_size(parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		_hot(Rect2(px - 28.0, 1000, lw + 56.0, 46), func() -> void: pass, func() -> void: codex_pick[k] = (_codex_pick(k) + 1) % labels.size())
	# 6. 오른쪽 밝은 면: 큰 이름, 한 줄 소개, 정보
	var x0 := 1150.0
	draw_string(Ui.bold_font, Vector2(x0, 150), "NOBLE  ◆  %s" % (nat["en"] if has_nat else "—"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink_sub)
	var name_size := 124  # 긴 이름은 오른쪽 면 안에 들어오도록 줄인다
	while name_size > 60 and Ui.title_font.get_string_size(c["full"], HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > 700.0:
		name_size -= 4
	draw_string(Ui.title_font, Vector2(x0 - 4.0, 280), c["full"], HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, n_top)
	var tag := StyleBoxFlat.new()
	tag.bg_color = ink
	tag.set_corner_radius_all(4)
	var nw: float = Ui.bold_font.get_string_size(c["note"], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 56.0
	draw_style_box(tag, Rect2(x0, 312, nw, 46))
	Ui.diamond(self, Vector2(x0 + 18.0, 335), 5.0, Color("d6ba82"))
	draw_string(Ui.bold_font, Vector2(x0 + 36.0, 344), c["note"], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f4ead6"))
	# 항목: 이름표(짙은 칸) + 값
	var facts := [["소속", c["org"]], ["무기", c["weapon"]], ["역할", Chars.ROLE_NAMES[c["role"]]], ["교대 효과", c["buff_text"]]]
	var chip := StyleBoxFlat.new()
	chip.bg_color = Color(ink, 0.9)
	chip.set_corner_radius_all(4)
	for i in range(facts.size()):
		var y := 410.0 + i * 48.0
		draw_string(Ui.bold_font, Vector2(x0, y + 26), facts[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink_sub)
		var vw: float = Ui.bold_font.get_string_size(facts[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 28.0
		draw_style_box(chip, Rect2(x0 + 120.0, y, vw, 36))
		draw_string(Ui.bold_font, Vector2(x0 + 134.0, y + 26), facts[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f4ead6"))
	# 능력치: 밝은 면 위에 바로 올린다
	draw_line(Vector2(x0, 622), Vector2(1840, 622), Color(gold, 0.8), 1.0)
	Ui.diamond(self, Vector2(x0, 622), 5.0, gold)
	draw_string(Ui.title_font, Vector2(x0 + 16.0, 664), "능력치", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)
	var stats := [["체력", c["hp"], 140.0, c["hp"]], ["공격력", c["atk"], 1.5, c["atk"] * 100.0], ["이동 속도", c["speed"], 700.0, c["speed"]],
		["공격 속도", c["tempo"], 1.3, c["tempo"] * 100.0], ["사거리", c["reach"], 1.4, c["reach"] * 100.0]]
	var bar := StyleBoxFlat.new()
	bar.set_corner_radius_all(5)
	for i in range(stats.size()):
		var col := i % 2
		var row := i / 2
		var sx := x0 + col * 350.0
		var sy := 706.0 + row * 44.0
		draw_string(Ui.bold_font, Vector2(sx, sy), stats[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink_sub)
		bar.bg_color = Color(ink, 0.14)
		draw_style_box(bar, Rect2(sx + 104.0, sy - 13.0, 150, 10))
		bar.bg_color = n_bot
		draw_style_box(bar, Rect2(sx + 104.0, sy - 13.0, 150.0 * clampf(float(stats[i][1]) / stats[i][2], 0.04, 1.0), 10))
		draw_string(Ui.bold_font, Vector2(sx + 266.0, sy), str(roundi(stats[i][3])), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
	# 기술
	draw_line(Vector2(x0, 840), Vector2(1840, 840), Color(gold, 0.8), 1.0)
	Ui.diamond(self, Vector2(x0, 840), 5.0, gold)
	draw_string(Ui.title_font, Vector2(x0 + 16.0, 882), "기술", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)
	var moves := [["K", c["skill_names"][0]], ["L", c["skill_names"][1]], ["오의", c["ult_name"]]]
	var keybox := StyleBoxFlat.new()
	keybox.bg_color = n_top
	keybox.set_corner_radius_all(5)
	var mx := x0
	for i in range(moves.size()):
		var kw := 54.0 if moves[i][0].length() > 1 else 34.0
		draw_style_box(keybox, Rect2(mx, 906, kw, 34))
		draw_string(Ui.bold_font, Vector2(mx, 930), moves[i][0], HORIZONTAL_ALIGNMENT_CENTER, kw, 18, Color.WHITE)
		draw_string(Ui.bold_font, Vector2(mx + kw + 10.0, 931), moves[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
		mx += kw + 10.0 + Ui.bold_font.get_string_size(moves[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 34.0
	# 화면 이름과 넘기기
	# 아래: 스테이터스·장비로 가는 버튼과 조작 안내
	var acts := [["스테이터스", KEY_ENTER, "Enter"], ["장비", KEY_E, "E"], ["저택으로", KEY_ESCAPE, "Esc"]]
	var act_box := StyleBoxFlat.new()
	act_box.set_corner_radius_all(5)
	for i in range(acts.size()):
		var ar := Rect2(x0 + i * 228.0, 990, 212, 50)
		var over := ar.has_point(mouse_pos)
		act_box.bg_color = n_top if over else ink
		draw_style_box(act_box, ar)
		draw_string(Ui.bold_font, Vector2(ar.position.x, 1023), "%s  %s" % [acts[i][2], acts[i][0]], HORIZONTAL_ALIGNMENT_CENTER, 212.0, 20, Color("f4ead6"))
		var kc: int = acts[i][1]
		_hot(ar, func() -> void: pass, func() -> void: key(kc))


func _equip_say(msg: String) -> void:
	equip_msg = msg
	equip_msg_t = 2.4


func _draw_equip() -> void:
	var keys: Array = Chars.keys()
	var k: String = keys[noble_i]
	var c: Dictionary = Chars.LIST[k]
	var b := Growth.bonus(k)
	_title("장비")
	_text(Vector2(80, 100), "금화  %d" % int(Save.data["gold"]), 44, Color("ffe45c"), HORIZONTAL_ALIGNMENT_RIGHT, 1760.0)
	_text(Vector2(540, 96), "◀  %s   Lv.%d  ▶" % [c["name"], int(Save.char_data(k)["lv"])], 40, Color.WHITE)
	draw_rect(Rect2(80, 124, 760, 8), Color(c["main"]))
	# 왼쪽: 세 자리
	for i in range(Equip.SLOTS.size()):
		var on := i == slot_i
		var y := 170.0 + i * 170.0
		var uid := Equip.worn(k, Equip.SLOTS[i][0])
		_hot(Rect2(80, y, 760, 150), func() -> void:
			if not in_list:
				slot_i = i)
		_panel(Rect2(80, y, 760, 150), Color(0.5, 0.16, 0.3, 0.96) if on and not in_list else Color(0.14, 0.08, 0.3, 0.94), Color("ffd766") if on else Color("8a7ab8"), on)
		_text(Vector2(110, y + 44), Equip.SLOTS[i][1], 26, Color("ffe9a8"))
		if uid >= 0:
			var it := Equip.item(uid)
			_text(Vector2(110, y + 92), Equip.label(it), 40, Color.WHITE)
			_text(Vector2(110, y + 130), Equip.effect_text(it), 24, Color("9be37a"))
		else:
			_text(Vector2(110, y + 96), "비어 있음", 36, Color(0.6, 0.6, 0.68))
	_text(Vector2(80, 720), "지금 수치", 26, Color("ffe9a8"))
	_text(Vector2(80, 762), "최대 체력  %d      공격력  ×%.2f" % [roundi(c["hp"] * b["hp"]), c["atk"] * b["atk"]], 28, Color.WHITE)
	_text(Vector2(80, 802), "스킬 대기  ×%.2f      오의 획득  ×%.2f      지원  ×%.2f" % [b["cd"], b["ult"], b["sup"]], 28, Color.WHITE)
	# 오른쪽: 그 자리에 쓸 수 있는 장비
	var list := Equip.owned(Equip.SLOTS[slot_i][0])
	_text(Vector2(900, 160), "가진 %s  (%d)" % [Equip.SLOTS[slot_i][1], list.size()], 30, Color("ffe9a8"))
	if list.is_empty():
		_text(Vector2(900, 240), "아직 없습니다. 스테이지를 막으면 얻습니다.", 28, Color(0.7, 0.7, 0.8))
	var first := clampi(item_i - 5, 0, maxi(0, list.size() - 7)) if in_list else 0
	for n in range(first, mini(list.size(), first + 7)):
		var it: Dictionary = list[n]
		var on := in_list and n == item_i
		var y := 180.0 + (n - first) * 108.0
		_hot(Rect2(900, y, 940, 96), func() -> void:
			if in_list:
				item_i = n, func() -> void:
			in_list = true
			item_i = n
			key(KEY_ENTER))
		_panel(Rect2(900, y, 940, 96), Color(0.5, 0.16, 0.3, 0.96) if on else Color(0.14, 0.08, 0.3, 0.94), Color("ffd766") if on else Color("8a7ab8"), on)
		_text(Vector2(926, y + 42), Equip.label(it), 32, Color.WHITE)
		_text(Vector2(926, y + 80), Equip.effect_text(it), 22, Color("9be37a"))
		var w := Equip.wearer(int(it["uid"]))
		if w != "":
			_text(Vector2(900, y + 42), Chars.LIST[w]["name"] + " 착용", 24, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_RIGHT, 916.0)
		var cost := Equip.upgrade_cost(it)
		_text(Vector2(900, y + 80), ("강화  금화 %d" % cost) if cost >= 0 else "최대 강화", 22, Color("ffe45c") if cost >= 0 and int(Save.data["gold"]) >= cost else Color(0.7, 0.7, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, 916.0)
	if in_list and list.size() > 0:
		var sel: Dictionary = list[clampi(item_i, 0, list.size() - 1)]
		if Equip.upgrade_cost(sel) >= 0:
			_text(Vector2(900, 980), "강화하면:  " + Equip.effect_text(sel, true), 26, Color("9be37a"))
	equip_msg_t -= get_process_delta_time()
	if equip_msg_t > 0.0:
		_text(Vector2(80, 900), equip_msg, 30, Color("ffe9a8"))
	if in_list:
		_text(Vector2(80, 1050), "↑ ↓  장비 선택      Enter  채우기      R  강화      Esc  자리 선택으로", 28, Color.WHITE)
	else:
		_text(Vector2(80, 1050), "← →  귀족      ↑ ↓  자리      Enter  장비 고르기      Backspace  벗기기      Esc  귀족 도감", 28, Color.WHITE)


func _draw_bond() -> void:
	bond_msg_t -= get_process_delta_time()
	hall.draw(self, bond_msg if bond_msg_t > 0.0 else "")
	bond_i = hall.sel
	for i in range(hall.keys.size()):  # 액자를 누르면 그 앞으로 걸어가고, 이미 그 앞에 서 있으면 이야기를 나눈다
		_hot(hall.frame_rect(i), func() -> void: pass, func() -> void:
			if i == hall.sel and not hall.walking:
				_bond_talk()
			else:
				hall.goal = i)


func _bond_talk() -> void:
	if hall.walking:
		return
	var bk: String = hall.keys[hall.sel]
	var story := Bond.pending_scene(bk)
	if story != "":  # 열린 이야기가 있으면 그것부터 본다(기회를 쓰지 않는다)
		main.play_scene(story, func() -> void: main.to_menu("bond"))
	elif Bond.lv(bk) >= Bond.MAX_LV:  # 유대가 이미 최대면 기회를 쓰지 않는다
		bond_msg = "%s 와(과)는 이미 둘도 없는 사이입니다." % Chars.LIST[bk]["name"]
		bond_msg_t = 3.0
	else:
		var msg := Bond.talk(bk)
		bond_msg = msg if msg != "" else "교류 기회가 없습니다. 스테이지를 막으면 생깁니다."
		bond_msg_t = 3.0


func _draw_record() -> void:
	var scenes := Dialogue.scene_list()
	var seen: Array = Save.data["seen"]
	record_i = clampi(record_i, 0, maxi(0, scenes.size() - 1))
	_title("기록")
	_text(Vector2(80, 150), "지나간 이야기를 다시 볼 수 있습니다. 아직 보지 못한 이야기는 가려져 있습니다.", 28, Color.WHITE)
	# 왼쪽: 이야기 목록 (고른 줄이 보이도록 9줄씩)
	var first := clampi(record_i - 4, 0, maxi(0, scenes.size() - 9))
	for n in range(first, mini(scenes.size(), first + 9)):
		var known: bool = seen.has(scenes[n])
		var on := n == record_i
		var y := 190.0 + (n - first) * 92.0
		_hot(Rect2(80, y, 1100, 80), func() -> void: record_i = n)
		_panel(Rect2(80, y, 1100, 80), Color(0.5, 0.16, 0.3, 0.96) if on and known else Color(0.14, 0.08, 0.3, 0.94), Color("ffd766") if on else Color("8a7ab8"), on)
		_text(Vector2(110, y + 52), "%02d" % (n + 1), 28, Color("ffe9a8") if known else Color(0.5, 0.5, 0.58))
		_text(Vector2(180, y + 54), Dialogue.title_of(scenes[n]) if known else "？？？", 34, Color.WHITE if known else Color(0.5, 0.5, 0.58))
		if on and known:
			_text(Vector2(80, y + 52), "Enter 다시 보기", 24, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_RIGHT, 1070.0)
	if scenes.is_empty():
		_text(Vector2(80, 260), "아직 기록된 이야기가 없습니다.", 30, Color(0.7, 0.7, 0.8))
	# 오른쪽: 지금까지의 발자취
	var known_n := 0
	for id in scenes:
		if seen.has(id):
			known_n += 1
	var cleared := 0
	for id in Stages.ORDER:
		if Save.is_cleared(id):
			cleared += 1
	var top_lv := 1
	for k in Chars.keys():
		top_lv = maxi(top_lv, int(Save.char_data(k)["lv"]))
	var built := 0
	for f in Domain.LIST:
		built += Domain.lv(f["id"])
	_panel(Rect2(1240, 190, 600, 440), Color(0.14, 0.08, 0.3, 0.94), Color("8a7ab8"), false)
	_text(Vector2(1270, 244), "발자취", 34, Color("ffd766"))
	var rows := [
		["본 이야기", "%d / %d" % [known_n, scenes.size()]],
		["막아 낸 스테이지", "%d / %d" % [cleared, Stages.ORDER.size()]],
		["가장 높은 레벨", "Lv.%d" % top_lv],
		["영지 강화", "%d / %d 단계" % [built, Domain.LIST.size() * Domain.MAX_LV]],
		["가진 장비", "%d 개" % Save.data["items"].size()],
		["금화", "%d" % int(Save.data["gold"])],
	]
	for i in range(rows.size()):
		_text(Vector2(1270, 304 + i * 54), rows[i][0], 28, Color(0.86, 0.84, 0.96))
		_text(Vector2(1240, 304 + i * 54), rows[i][1], 30, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 570.0)
	_text(Vector2(80, 1050), "↑ ↓  선택      Enter  다시 보기      Esc  저택", 28, Color.WHITE)


func _draw_domain() -> void:
	_title("영지")
	_text(Vector2(80, 150), "전투에서 번 금화로 성문과 방어 시설을 강화합니다. 강화는 모든 스테이지에 적용됩니다.", 28, Color.WHITE)
	_text(Vector2(80, 100), "금화  %d" % int(Save.data["gold"]), 44, Color("ffe45c"), HORIZONTAL_ALIGNMENT_RIGHT, 1760.0)
	for i in range(Domain.LIST.size()):
		var f: Dictionary = Domain.LIST[i]
		var l := Domain.lv(f["id"])
		var c := Domain.cost(f["id"])
		var on := i == domain_i
		var y := 200.0 + i * 190.0
		var can := c >= 0 and int(Save.data["gold"]) >= c
		_hot(Rect2(80, y, 1760, 170), func() -> void: domain_i = i)
		_panel(Rect2(80, y, 1760, 170), Color(0.5, 0.16, 0.3, 0.96) if on else Color(0.14, 0.08, 0.3, 0.94), Color("ffd766") if on else Color("8a7ab8"), on)
		_text(Vector2(116, y + 62), f["name"], 46, Color.WHITE)
		_text(Vector2(116, y + 104), f["desc"], 26, Color(0.86, 0.84, 0.96))
		for q in range(Domain.MAX_LV):
			draw_rect(Rect2(116.0 + q * 44.0, y + 124, 34, 22), Color("ffd766") if q < l else Color(1, 1, 1, 0.15))
		_text(Vector2(360, y + 144), "%d / %d 단계" % [l, Domain.MAX_LV], 24, Color("ffe9a8"))
		_text(Vector2(760, y + 62), "지금", 24, Color("ffe9a8"))
		_text(Vector2(840, y + 62), Domain.effect_text(f["id"], l), 32, Color.WHITE)
		if c >= 0:
			_text(Vector2(760, y + 116), "다음", 24, Color("ffe9a8"))
			_text(Vector2(840, y + 116), Domain.effect_text(f["id"], l + 1), 32, Color("9be37a"))
			_text(Vector2(80, y + 70), "금화  %d" % c, 40, Color("ffe45c") if can else Color("ff8a8a"), HORIZONTAL_ALIGNMENT_RIGHT, 1720.0)
			_text(Vector2(80, y + 120), "Enter 강화" if can else "금화 부족", 26, Color.WHITE if can else Color("ff8a8a"), HORIZONTAL_ALIGNMENT_RIGHT, 1720.0)
		else:
			_text(Vector2(80, y + 96), "최대 단계", 40, Color("9be37a"), HORIZONTAL_ALIGNMENT_RIGHT, 1720.0)
	domain_msg_t -= get_process_delta_time()
	if domain_msg_t > 0.0:
		_text(Vector2(0, 990), domain_msg, 36, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	_text(Vector2(80, 1050), "↑ ↓  시설 선택      Enter  강화      Esc  저택", 28, Color.WHITE)


func _draw_stages() -> void:
	var chap: String = Stages.ORDER[stage_sel].split("-")[0]
	_title("제 %s 장  %s" % [chap, Stages.CHAPTERS.get(chap, "")], true)
	_text(Vector2(0, 176), "출전할 스테이지를 고르십시오   (%d / %d)" % [stage_sel + 1, Stages.ORDER.size()], 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	var n := Stages.ORDER.size()
	stage_scroll = lerpf(stage_scroll, float(stage_sel), minf(1.0, get_process_delta_time() * 12.0))
	for i in range(n):
		var id: String = Stages.ORDER[i]
		var st: Dictionary = Stages.LIST[id]
		var open_ := Save.unlocked(id)
		var on := i == stage_sel
		var x := 960.0 + (i - stage_scroll) * 560.0 - 250.0  # 고른 스테이지가 가운데에 오도록 옆으로 민다
		var y := 280.0 - (16.0 if on else 0.0)
		var fill := Color(0.14, 0.08, 0.3, 0.94) if open_ else Color(0.1, 0.09, 0.14, 0.94)
		_hot(Rect2(x, y, 500, 560), func() -> void: pass, func() -> void:
			if stage_sel == i:
				key(KEY_ENTER)
			else:
				stage_sel = i)
		_panel(Rect2(x, y, 500, 560), fill, Color("ffd766") if on else Color("8a7ab8"), on)
		var dim := Color.WHITE if open_ else Color(0.55, 0.55, 0.6)
		_text(Vector2(x, y + 110), id, 96, Color("ffd766") if open_ else dim, HORIZONTAL_ALIGNMENT_CENTER, 500.0)
		_text(Vector2(x, y + 180), st["name"], 44, dim, HORIZONTAL_ALIGNMENT_CENTER, 500.0)
		draw_multiline_string(font, Vector2(x + 40, y + 250), st["desc"], HORIZONTAL_ALIGNMENT_LEFT, 420.0, 26, -1, dim)
		_text(Vector2(x + 40, y + 400), "웨이브  %d" % st["waves"].size(), 28, dim)
		_text(Vector2(x + 250, y + 400), "적  %d기" % Stages.enemy_count(id), 28, dim)
		draw_multiline_string(font, Vector2(x + 40, y + 440), ", ".join(Stages.enemy_names(id)), HORIZONTAL_ALIGNMENT_LEFT, 420.0, 24, 2, Color("ffe9a8") if open_ else dim)
		if Save.is_cleared(id):
			_text(Vector2(x, y + 520), "방어 성공", 36, Color("9be37a"), HORIZONTAL_ALIGNMENT_CENTER, 500.0)
		elif not open_:
			_text(Vector2(x, y + 520), "앞 스테이지를 먼저 막아야 합니다", 26, Color("ff8a8a"), HORIZONTAL_ALIGNMENT_CENTER, 500.0)
	_text(Vector2(0, 1010), "← →  선택      Enter  편성으로      Esc  저택으로", 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)


func _draw_formation() -> void:
	var id: String = Stages.ORDER[stage_sel]
	_title("출전 편성")
	_text(Vector2(80, 150), "%s  %s" % [id, Stages.LIST[id]["name"]], 32, Color.WHITE)
	for i in range(5):
		var on := i == row
		var y := 200.0 + i * 112.0 + (30.0 if i >= 3 else 0.0)
		_hot(Rect2(80, y, 760, 96), func() -> void: row = i, func() -> void:
			row = i
			_cycle(i, 1))
		_panel(Rect2(80, y, 760, 96), Color(0.14, 0.08, 0.3, 0.94), Color("ffd766") if on else Color("8a7ab8"), on)
		if slots[i] == "":  # 빈 자리
			_text(Vector2(112, y + 36), SLOT_NAMES[i], 22, Color("ffe9a8"))
			_text(Vector2(112, y + 74), "비워 둠", 30, Color(0.6, 0.6, 0.68))
			if on:
				_text(Vector2(80, y + 36), "◀  ▶", 24, Color("ffd766"), HORIZONTAL_ALIGNMENT_RIGHT, 724.0)
			continue
		var c: Dictionary = Chars.LIST[slots[i]]
		draw_rect(Rect2(80, y, 12, 96), Color(c["main"]))
		_text(Vector2(112, y + 36), SLOT_NAMES[i], 22, Color("ffe9a8"))
		_text(Vector2(112, y + 74), c["name"], 34, Color.WHITE)
		var fit: bool = c["role"] == ["control", "control", "control", "buff", "auto"][i]
		_text(Vector2(330, y + 36), Chars.ROLE_NAMES[c["role"]] + ("" if fit else "  (다른 자리에 더 어울림)"), 22, Color("9be37a") if fit else Color("ffb080"))
		var note: String = c["buff_text"] if i == 3 else "체력 %d   공격 %.1f   속도 %d" % [int(c["hp"]), c["atk"], int(c["speed"])]
		_text(Vector2(80, y + 74), note, 20 if i == 3 else 24, Color("ffe9a8") if i == 3 else Color(0.82, 0.8, 0.95), HORIZONTAL_ALIGNMENT_RIGHT, 724.0)
		if on:
			_text(Vector2(80, y + 36), "◀  ▶", 24, Color("ffd766"), HORIZONTAL_ALIGNMENT_RIGHT, 724.0)
	var go := row == 5
	_hot(Rect2(80, 820, 760, 90), func() -> void: row = 5)
	_panel(Rect2(80, 820, 760, 90), Color(0.5, 0.16, 0.3, 0.96) if go else Color(0.14, 0.08, 0.3, 0.94), Color("ffd766") if go else Color("8a7ab8"), go)
	_text(Vector2(80, 879), "출 전", 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 760.0)
	if row < 5:
		draw_multiline_string(font, Vector2(80, 960), SLOT_HELP[row], HORIZONTAL_ALIGNMENT_LEFT, 760.0, 26, -1, Color.WHITE)
		# 고른 자리의 귀족
		var k: String = slots[row]
		if k == "":
			_text(Vector2(900, 520), "이 자리는 비워 둡니다", 36, Color(0.7, 0.7, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 900.0)
			_text(Vector2(0, 1050), "↑ ↓  자리 선택      ← →  귀족 바꾸기      Enter  출전      Esc  스테이지 선택", 28, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 1860.0)
			return
		var c: Dictionary = Chars.LIST[k]
		if illust.has(k):
			var tex: Texture2D = illust[k]
			var h := 980.0
			var w := tex.get_width() * h / tex.get_height()
			draw_texture_rect(tex, Rect2(1180.0 - w * 0.5, 60.0, w, h), false)
		else:
			_text(Vector2(900, 520), "(일러스트 없음)", 36, Color(0.7, 0.7, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 560.0)
		_panel(Rect2(1500, 200, 360, 470), Color(0.14, 0.08, 0.3, 0.9), Color(c["main"]), false)
		_text(Vector2(1524, 256), c["name"], 44, Color.WHITE)
		_text(Vector2(1700, 250), Chars.ROLE_NAMES[c["role"]], 24, Color("ffe9a8"))
		_text(Vector2(1524, 310), "체력  %d" % int(c["hp"]), 28, Color.WHITE)
		_text(Vector2(1524, 350), "공격  %.1f" % c["atk"], 28, Color.WHITE)
		_text(Vector2(1524, 390), "속도  %d" % int(c["speed"]), 28, Color.WHITE)
		_text(Vector2(1524, 446), "스킬", 24, Color("ffe9a8"))
		_text(Vector2(1524, 482), "%s / %s" % [c["skill_names"][0], c["skill_names"][1]], 26, Color.WHITE)
		_text(Vector2(1524, 530), "오의", 24, Color("ffe9a8"))
		_text(Vector2(1524, 566), c["ult_name"], 26, Color.WHITE)
		draw_multiline_string(font, Vector2(1524, 600), "버프: " + c["buff_text"], HORIZONTAL_ALIGNMENT_LEFT, 320.0, 20, 3, Color("ffe9a8"))
	_text(Vector2(0, 1050), "↑ ↓  자리 선택      ← →  귀족 바꾸기      Enter  출전      Esc  스테이지 선택", 28, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 1860.0)
