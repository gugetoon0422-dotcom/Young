class_name Dialogue
extends Node2D
## 대화 화면(비주얼노벨 파트). 대본 파일(res://story/<이름>.txt)을 읽어 한 줄씩 보여 준다.
## 대본 쓰는 법은 docs/SCRIPT_FORMAT.md. 화면은 고해상도(1920×1080)로 그린다.

const SPEED := 48.0          # 초당 나오는 글자 수
const SLOT_X := {"left": 470.0, "center": 960.0, "right": 1450.0}

var main: Node
var font: Font
var font_light: Font
var illust := {}
var scene_id := ""
var cmds: Array = []         # 읽어 둔 대본: [종류, 값…]
var labels := {}             # 표지 이름 → 줄 번호
var pc := 0
var cast := {}               # 화면에 서 있는 인물: 키 → 자리(left/center/right)
var names := {}              # 키 → 화면에 보이는 이름
var bg := "black"
var bgm := ""                # @bgm 으로 정한 배경음악. 비어 있으면 장면 기본 곡, "off" 면 음악 없음
var who := ""                # 지금 말하는 사람(키 또는 이름). 비어 있으면 해설
var text := ""
var shown := 0.0             # 지금까지 나온 글자 수
var choices: Array = []      # 고르는 중이면 [[문장, 표지], …]
var choice_i := 0
var history: Array = []      # 지난 대사 [이름, 문장]
var show_history := false
var skip_ask := 0.0          # Esc 를 한 번 누른 뒤 다시 누르기를 기다리는 시간
var on_done: Callable
var active := false
var rewards_on := true       # 유대 같은 보상을 주는지(다시 보기에서는 주지 않는다)
var bg_tex := {}              # 배경 이름 → 그림(없으면 null)
var toast := ""              # 화면 위에 잠깐 뜨는 알림
var toast_t := 0.0
var t := 0.0


## 대본을 읽어 시작한다. 파일이 없으면 false
func start(id: String, done: Callable) -> bool:
	var path := "res://story/%s.txt" % id
	if not FileAccess.file_exists(path):
		return false
	scene_id = id
	on_done = done
	cmds = []
	labels = {}
	cast = {}
	names = {"lord": "영주"}
	for k in Chars.LIST.keys():
		names[k] = Chars.LIST[k]["name"]
	bg = "black"
	bgm = ""
	history = []
	choices = []
	show_history = false
	for raw in FileAccess.get_file_as_string(path).split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if line.begins_with("@"):
			var parts := line.substr(1).split(" ", false)
			if parts[0] == "label":
				labels[parts[1]] = cmds.size()
			cmds.append(["cmd", parts])
		elif line.begins_with("- ") and line.contains("->"):
			var cut := line.substr(2).split("->")
			cmds.append(["option", cut[0].strip_edges(), cut[1].strip_edges()])
		else:
			var colon := line.find(":")
			var wide := line.find("：")
			if wide >= 0 and (colon < 0 or wide < colon):
				colon = wide
			if colon >= 0 and colon <= 14:
				cmds.append(["say", line.substr(0, colon).strip_edges(), line.substr(colon + 1).strip_edges()])
			else:
				cmds.append(["say", "", line])
	pc = 0
	active = true
	visible = true
	_run()
	return true


## 기록에 나오는 장면 이름들(순서대로). res://story/index.txt 에 적힌 것
static func scene_list() -> Array:
	var out: Array = []
	for raw in FileAccess.get_file_as_string("res://story/index.txt").split("\n"):
		var line := raw.strip_edges()
		if line != "" and not line.begins_with("#") and FileAccess.file_exists("res://story/%s.txt" % line):
			out.append(line)
	return out


## 장면의 제목(대본의 @title 줄). 없으면 장면 이름
static func title_of(id: String) -> String:
	for raw in FileAccess.get_file_as_string("res://story/%s.txt" % id).split("\n"):
		if raw.strip_edges().begins_with("@title "):
			return raw.strip_edges().substr(7).strip_edges()
	return id


## 다음 대사나 선택지가 나올 때까지 지시문을 실행한다
func _run() -> void:
	text = ""
	while pc < cmds.size():
		var c: Array = cmds[pc]
		pc += 1
		if c[0] == "say":
			who = c[1]
			text = c[2]
			shown = 0.0
			history.append([_name(who), text])
			return
		if c[0] == "option":
			continue  # 선택지 줄은 @choice 가 모아서 읽는다
		var p: PackedStringArray = c[1]
		match p[0]:
			"bg":
				bg = p[1]
			"bgm":  # @bgm 이름 : 배경음악을 바꾼다(game/music/<이름>.ogg). @bgm off = 끔, @bgm 만 쓰면 장면 기본 곡으로
				bgm = p[1] if p.size() > 1 else ""
			"show":
				cast[p[1]] = p[2] if p.size() > 2 else "center"
			"hide":
				if p.size() > 1:
					cast.erase(p[1])
				else:
					cast = {}
			"name":
				names[p[1]] = " ".join(p.slice(2))
			"bond":  # @bond 키 점수 : 그 귀족과의 유대를 올린다
				if rewards_on and p.size() > 2 and Chars.LIST.has(p[1]):
					var up := Bond.add(p[1], int(p[2]))
					toast = "%s  유대 +%d" % [Chars.LIST[p[1]]["name"], int(p[2])] + ("  →  " + Bond.LV_NAMES[up] if up > 0 else "")
					toast_t = 2.6
					Save.save_file()
			"jump":
				pc = labels.get(p[1], cmds.size())
			"choice":
				choices = []
				while pc < cmds.size() and cmds[pc][0] == "option":
					choices.append([cmds[pc][1], cmds[pc][2]])
					pc += 1
				choice_i = 0
				return
			"end":
				pc = cmds.size()
	_finish()


func _finish() -> void:
	active = false
	visible = false
	if on_done.is_valid():
		on_done.call()


func _name(k: String) -> String:
	return names.get(k, k)


func _process(delta: float) -> void:
	if not active:
		return
	t += delta
	skip_ask -= delta
	toast_t -= delta
	shown += SPEED * float(Opt.value("text")) * delta
	# Ctrl 을 누르고 있으면 빨리 넘긴다(선택지에서는 멈춘다)
	if Input.is_key_pressed(KEY_CTRL) and choices.is_empty() and not show_history and int(t * 14.0) != int((t - delta) * 14.0):
		_run()
	queue_redraw()


func key(code: int) -> void:
	var ok := code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE or code == KEY_J
	var up := code == KEY_W or code == KEY_UP
	var down := code == KEY_S or code == KEY_DOWN
	if show_history:
		if code == KEY_B or code == KEY_ESCAPE or ok:
			show_history = false
		return
	if code == KEY_B:
		show_history = true
	elif code == KEY_ESCAPE:
		if skip_ask > 0.0:
			_finish()
		else:
			skip_ask = 2.5
	elif not choices.is_empty():
		if up:
			choice_i = (choice_i + choices.size() - 1) % choices.size()
		elif down:
			choice_i = (choice_i + 1) % choices.size()
		elif ok:
			history.append(["영주", "▶ " + choices[choice_i][0]])
			pc = labels.get(choices[choice_i][1], cmds.size())
			choices = []
			_run()
	elif ok:
		Sfx.play("text_next", 0.5)
		if shown < text.length():
			shown = float(text.length())  # 글자가 나오는 중이면 한 번에 다 보여 준다
		else:
			_run()


func _draw() -> void:
	if not active:
		return
	Ui.load_fonts()
	_draw_bg()
	# 인물: 말하는 사람은 밝게, 나머지는 어둡게
	for k in cast.keys():
		if not illust.has(k):
			continue
		var tex: Texture2D = illust[k]
		var h := 1000.0
		var w := tex.get_width() * h / tex.get_height()
		var on: bool = who == k or who == "" and choices.is_empty()
		var x: float = SLOT_X.get(cast[k], 960.0)
		draw_texture_rect(tex, Rect2(x - w * 0.5, 90.0 if on else 104.0, w, h), false, Color.WHITE if on else Color(0.5, 0.48, 0.6))
	# 아래쪽 그늘과 대사창 (모양은 Ui: 문장과 금박)
	Ui.shade(self, Rect2(0, 620, 1920, 460), 0.0, 0.86)
	var box := Rect2(150, 800, 1620, 226)
	if not choices.is_empty():
		Ui.shade(self, Rect2(0, 0, 1920, 1080), 0.45, 0.45)
		Ui.text(self, Ui.title_font, Vector2(0, 250), "어떻게 하시겠습니까", 40, Ui.GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
		var dv := Ui.kit("divider_simple")
		if Ui.frame(self, "divider_simple", Rect2(560, 261, 800, 52)):  # 다듬은 부품(9분할)이 있으면 그것으로
			pass
		elif dv != null:
			draw_texture_rect(dv, Rect2(560, 262, 800, 50), false)
		else:
			Ui.rule(self, Vector2(710, 278), 500.0, Ui.GOLD)
		for i in range(choices.size()):
			var on := i == choice_i
			var y := 330.0 + i * 104.0
			Ui.ribbon(self, Rect2(470, y, 980, 76), on)
			Ui.text(self, Ui.body_font, Vector2(470, y + 50), choices[i][0], 34, Ui.GOLD_HI if on else Ui.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 980.0)
	else:
		# 대화창: 다듬은 부품(고풍스러운 틀, 꽃 장식 없음)을 9분할로 그린다. 없으면 코드로 그린 판
		var has_frame := Ui.frame(self, "dialog_frame", Rect2(120, 790, 1680, 250))
		if not has_frame:
			Ui.plate(self, box)
		if who != "":
			var nm := _name(who)
			var plate := Ui.kit("name_plate")
			if Ui.frame(self, "name_plate", Rect2(170, 725, 476, 69)):  # 다듬은 부품(9분할, 높이 69 고정)이 있으면 그것으로
				var ns := Ui.fit(Ui.title_font, nm, 30, 300.0)  # 양쪽 장식 안쪽에만
				Ui.text(self, Ui.title_font, Vector2(170, 760.0 + ns * 0.36), nm, ns, Ui.GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 476.0)
			elif plate != null:
				draw_texture_rect(plate, Rect2(170, 700, 476, 119), false)
				Ui.text(self, Ui.title_font, Vector2(170, 772), nm, 34, Ui.GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 476.0)
			else:
				var nw := maxf(280.0, Ui.title_font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x + 120.0)
				Ui.ribbon(self, Rect2(190, 768, nw, 60))
				Ui.text(self, Ui.title_font, Vector2(190, 811), nm, 38, Ui.GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, nw)
		var part := text.substr(0, int(shown))
		draw_multiline_string(Ui.body_font, Vector2(220 if has_frame else 214, 880 if has_frame else (884 if who != "" else 872)), part, HORIZONTAL_ALIGNMENT_LEFT, 1480.0 if has_frame else 1490.0, 36, 3, Ui.TEXT if who != "" else Ui.SUB)
		if shown >= text.length():
			Ui.diamond(self, Vector2(1716, 996 + sin(t * 5.0) * 4.0), 9.0, Ui.GOLD_HI)
	if toast_t > 0.0:
		Ui.ribbon(self, Rect2(660, 86, 600, 56))
		Ui.text(self, Ui.body_font, Vector2(660, 124), toast, 28, Color("ffb0cc"), HORIZONTAL_ALIGNMENT_CENTER, 600.0)
	if skip_ask > 0.0:
		Ui.text(self, Ui.body_font, Vector2(0, 60), "Esc 를 한 번 더 누르면 이 장면을 건너뜁니다", 28, Ui.GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	draw_rect(Rect2(1150, 14, 756, 44), Color(Ui.BASE, 0.62))  # 배경 그림에 글자가 묻히지 않게
	Ui.text(self, Ui.bold_font, Vector2(0, 44), "Enter·클릭 다음      Ctrl 빨리 넘기기      B 지난 대사      Esc 건너뛰기", 20, Ui.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 1888.0)
	if show_history:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(Ui.BASE, 0.94))
		Ui.text(self, Ui.title_font, Vector2(150, 110), "지난 대사", 54, Ui.GOLD_HI)
		Ui.rule(self, Vector2(150, 138), 1620.0, Ui.GOLD)
		var from := maxi(0, history.size() - 9)
		for i in range(from, history.size()):
			var y := 200.0 + (i - from) * 92.0
			Ui.text(self, Ui.title_font, Vector2(150, y), history[i][0], 28, Ui.GOLD)
			draw_multiline_string(Ui.body_font, Vector2(430, y), history[i][1], HORIZONTAL_ALIGNMENT_LEFT, 1340.0, 28, 2, Ui.TEXT)
		Ui.text(self, Ui.body_font, Vector2(150, 1050), "B 또는 Esc  닫기", 24, Ui.SUB)


## 임시 배경. 이름: mansion 저택 집무실 / gate 성문 앞 저녁 / night 밤 / black 검은 화면
func _draw_bg() -> void:
	# 그림 파일(res://bg/<이름>.png|webp|jpg)이 있으면 그것을 화면에 가득 차게 그린다. 없으면 아래의 임시 그림
	if not bg_tex.has(bg):
		bg_tex[bg] = null
		for ext in ["png", "webp", "jpg"]:
			var path := "res://bg/%s.%s" % [bg, ext]
			if ResourceLoader.exists(path):
				bg_tex[bg] = load(path)
				break
	if bg_tex[bg] != null:
		var tex: Texture2D = bg_tex[bg]
		var k := maxf(1920.0 / tex.get_width(), 1080.0 / tex.get_height())
		var sz := Vector2(tex.get_width(), tex.get_height()) * k
		draw_texture_rect(tex, Rect2((Vector2(1920, 1080) - sz) * 0.5, sz), false)
		draw_rect(Rect2(0, 0, 1920, 1080), Color(Ui.BASE, 0.18))
		return
	match bg:
		"mansion":
			draw_rect(Rect2(0, 0, 1920, 1080), Color("2c2148"))
			for i in range(4):
				var wx := 200.0 + i * 440.0
				draw_rect(Rect2(wx, 110, 220, 540), Color("f2c4a0"))
				draw_rect(Rect2(wx, 110, 220, 540), Color("e0b060"), false, 10.0)
				draw_rect(Rect2(wx + 105, 110, 10, 540), Color("e0b060"))
				draw_rect(Rect2(wx, 370, 220, 10), Color("e0b060"))
			draw_rect(Rect2(0, 820, 1920, 260), Color("3a2440"))
			draw_rect(Rect2(0, 820, 1920, 10), Color("e0b060"))
		"gate", "night":
			var bands := [Color("4a4a78"), Color("5a5488"), Color("70609a"), Color("8c6ea6"), Color("a87fa8"), Color("c394a6")]
			if bg == "night":
				bands = [Color("14122e"), Color("1a1838"), Color("221f46"), Color("2a2654"), Color("332d60"), Color("3c346a")]
			for i in range(bands.size()):
				draw_rect(Rect2(0, i * 120.0, 1920, 121), bands[i])
			draw_circle(Vector2(1500, 300), 130.0, Color("f2c4b0") if bg == "gate" else Color("e8ecff"))
			draw_rect(Rect2(0, 620, 1920, 460), Color("4b416f") if bg == "gate" else Color("241f44"))
			for i in range(22):
				draw_rect(Rect2(i * 90.0, 580, 50, 40), Color("4b416f") if bg == "gate" else Color("241f44"))
		_:
			draw_rect(Rect2(0, 0, 1920, 1080), Color("0c0818"))
	draw_rect(Rect2(0, 0, 1920, 1080), Color(Ui.BASE, 0.18))
