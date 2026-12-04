class_name CodexList
## 귀족 도감의 카드 목록(도감에 들어가면 먼저 보이는 화면). 규격은 docs/UI_V2.md 1장.
## Menus 가 그림판이고, 여기서는 그 위에 그린다. 고른 카드에서 Enter → 상세(codex).

const MENU := [["귀족", "NOBLES", ""], ["장비", "ARMOURY", "equip"], ["교류", "BONDS", "bond"], ["기록", "RECORDS", "record"]]
const SORTS := ["나라 순", "역할"]
const CARD_W := 211.0
const CARD_H := 374.0
const COLS := 5
const INK := Color("2a2226")
const INK_SUB := Color("6a5c5e")
const IVORY := Color("f4ead6")
const GOLD := Color("d8c08c")
const WINE := Color("5c0e16")

static var sel := 0            # 고른 카드
static var menu_i := -1        # 왼쪽 메뉴를 고르는 중이면 그 칸(0~), 아니면 -1
static var sort := -1          # -1 = 합류 순, 0 = 나라 순, 1 = 역할
static var scroll := 0.0
static var cards := {}         # 귀족 키 → [카드 모양으로 자른 초상, 흐린 것]
static var serif: Font
static var blade_bold: Font
static var glow: GradientTexture2D


## 보여 줄 귀족 순서: 함께하는 귀족이 먼저, 그 안에서 고른 정렬대로
static func order() -> Array:
	var all: Array = Chars.LIST.keys()
	var nat_order := ["hartwal", "lumiere", "silvanen", "kazarin", "yeti", ""]
	var role_order := ["control", "buff", "auto"]
	var rank := func(k: String) -> int:
		var r := 0 if Chars.joined(k) else 1000
		if sort == 0:
			r += nat_order.find(Chars.LIST[k]["nation"]) * 20
		elif sort == 1:
			r += role_order.find(Chars.LIST[k]["role"]) * 20
		return r + all.find(k)
	var out := all.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool: return rank.call(a) < rank.call(b))
	return out


static func _card(k: String) -> Array:
	if not cards.has(k):
		var out: Array = [null, null]
		var path := "res://art/ui/bond/portrait_%s.webp" % k
		var mask_tex := Ui.kit("card_mask")
		if ResourceLoader.exists(path) and mask_tex != null:
			var mask := mask_tex.get_image()
			mask.convert(Image.FORMAT_RGBA8)
			var src: Image = load(path).get_image()
			src.convert(Image.FORMAT_RGBA8)
			var w := mask.get_width()
			var h := mask.get_height()
			var ph := int(src.get_height() * float(w) / src.get_width())
			src.resize(w, ph, Image.INTERPOLATE_LANCZOS)
			var canvas := Image.create(w, h, false, Image.FORMAT_RGBA8)
			canvas.fill(Color(0.06, 0.03, 0.04, 1.0))
			canvas.blit_rect(src, Rect2i(0, 0, w, mini(ph, h - 40)), Vector2i(0, 40))
			for blur in [false, true]:
				var c := canvas.duplicate()
				if blur:  # 합류 전: 흐리게
					c.resize(w / 5, h / 5, Image.INTERPOLATE_LANCZOS)
					c.resize(w, h, Image.INTERPOLATE_BILINEAR)
				var cut := Image.create(w, h, false, Image.FORMAT_RGBA8)
				cut.blit_rect_mask(c, mask, Rect2i(0, 0, w, h), Vector2i.ZERO)
				out[1 if blur else 0] = ImageTexture.create_from_image(cut)
		cards[k] = out
	return cards[k]


static func out(m: Menus, font: Font, pos: Vector2, s: String, size: int, col: Color, edge: Color, ew: int, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	m.draw_string_outline(font, pos, s, align, width, size, ew * 2, edge)
	m.draw_string(font, pos, s, align, width, size, col)


## 글자 사이를 띄운 영문 작은 부제
static func spaced(m: Menus, pos: Vector2, s: String, size: int, col: Color, gap: float, center := false) -> void:
	if serif == null:
		serif = load("res://fonts/NanumMyeongjoBold.ttf")
	var w := 0.0
	for ch in s:
		w += serif.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + gap
	var x := pos.x - (w - gap) * 0.5 if center else pos.x
	for ch in s:
		m.draw_string(serif, Vector2(x, pos.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
		x += serif.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + gap


static func join_text(k: String) -> String:
	var j: String = Chars.LIST[k].get("join", "")
	if j.ends_with("장"):
		return j + "에 합류"
	if Stages.LIST.has(j):
		return j + (" 을" if j.right(1) in ["1", "3", "6", "7", "8", "0"] else " 를") + " 막으면 합류"
	return "이야기 진행 후 합류"


## 화면 제목과 왼쪽 세로 메뉴(목록과 상세가 함께 쓴다). items = [[한글, 영문], …], on = 고른 칸, focus = 그 칸을 고르는 중인지
static func side(m: Menus, items: Array, on: int, focus: int, first_y: float, pick: Callable) -> void:
	var comp := Ui.kit("emblem_compass")
	if comp != null:
		m.draw_texture_rect(comp, Rect2(40, 30, 150 * 0.9, 83 * 0.9), false)
	out(m, Ui.title_font, Vector2(190, 70), "귀족 도감", 44, IVORY, Color(0.1, 0.03, 0.04, 0.9), 3)
	spaced(m, Vector2(192, 98), "NOBLE CODEX", 15, GOLD, 4.0)
	m.draw_line(Vector2(70, first_y - 20.0), Vector2(70, first_y + 78.0 * (items.size() - 1) + 60.0), Color(GOLD, 0.6), 2.0)
	for i in range(items.size()):
		var y := first_y + i * 78.0
		var hot := Rect2(50, y - 8.0, 290, 64)
		if i == on:
			Ui.frame(m, "tab_active", hot, Color.WHITE if focus < 0 or focus == i else Color(0.85, 0.82, 0.8))
			m.draw_string(Ui.title_font, Vector2(50, y + 30.0), items[i][0], HORIZONTAL_ALIGNMENT_CENTER, 290, 26, IVORY)
			spaced(m, Vector2(195, y + 46.0), items[i][1], 11, GOLD, 3.0, true)
		else:
			var hi := focus == i
			Ui.diamond(m, Vector2(70, y + 24.0), 7.0, Color("f6e2a6") if hi else GOLD)
			m.draw_string(Ui.bold_font, Vector2(100, y + 32.0), items[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(IVORY, 1.0 if hi else 0.8))
			if hi:
				m.draw_line(Vector2(100, y + 40.0), Vector2(100 + Ui.bold_font.get_string_size(items[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, y + 40.0), Color("f6e2a6"), 2.0)
		m._hot(hot, func() -> void: pass, func() -> void: pick.call(i))


## 밝은 종이 바탕 + 왼쪽 비스듬한 색 면 + 천 질감
static func paper(m: Menus, top: Color, bot: Color, edge_top: float, edge_bot: float) -> void:
	var pa := Color("f1ede6")
	var pb := Color("dcd5cc")
	m.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)]), PackedColorArray([pa, pa, pb, pb]))
	m.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(edge_top, 0), Vector2(edge_bot, 1080), Vector2(0, 1080)]), PackedColorArray([top, top.lerp(bot, 0.35), bot, bot.lerp(top, 0.4)]))
	m.draw_line(Vector2(edge_top + 14.0, 0), Vector2(edge_bot + 14.0, 1080), Color(bot, 0.55), 3.0)
	m.draw_line(Vector2(edge_top + 26.0, 0), Vector2(edge_bot + 26.0, 1080), Color("b09260", 0.5), 1.0)
	if not m.crests.has("fabric"):
		m.crests["fabric"] = ImageTexture.create_from_image(load("res://ui/fabric_overlay.png").get_image())
	m.draw_texture_rect(m.crests["fabric"], Rect2(0, 0, 1920, 1080), false, Color(1, 1, 1, 0.3))


## 오른쪽 위의 금화 판과 설정 단추
static func topbar(m: Menus) -> void:
	Ui.frame(m, "btn_dark", Rect2(1610, 22, 230, 64))
	if Ui.kit("icon_gold") != null:
		m.draw_texture_rect(Ui.kit("icon_gold"), Rect2(1622, 32, 44, 44), false)
	m.draw_string(Ui.bold_font, Vector2(1670, 64), _comma(int(Save.data["gold"])), HORIZONTAL_ALIGNMENT_RIGHT, 118, 26, IVORY)
	if Ui.kit("icon_settings") != null:
		var sr := Rect2(1856, 31, 46, 46)
		m.draw_texture_rect(Ui.kit("icon_settings"), sr, false)
		m._hot(sr, func() -> void: pass, func() -> void: m.open("settings"))


static func crest(m: Menus, nation: String) -> Texture2D:
	var path := "res://art/ui/nations/%s.png" % nation
	if nation == "" or not ResourceLoader.exists(path):
		return null
	if not m.crests.has(path):
		m.crests[path] = ImageTexture.create_from_image(load(path).get_image())
	return m.crests[path]


static func draw(m: Menus) -> void:
	Ui.load_fonts()
	if blade_bold == null:
		blade_bold = load("res://fonts/DNFForgedBlade-Bold.otf")
	if m.nations.is_empty():
		m.nations = JSON.parse_string(FileAccess.get_file_as_string("res://art/ui/nations.json"))
	if Ui.kit_info.is_empty():
		Ui.kit_info = JSON.parse_string(FileAccess.get_file_as_string("res://art/ui/kit/kit.json"))
	var info: Dictionary = Ui.kit_info["card_frame"]
	var list := order()
	sel = clampi(sel, 0, list.size() - 1)
	paper(m, WINE, Color("b02432"), 460.0, 300.0)
	side(m, MENU, 0, menu_i, 170.0, func(i: int) -> void: _menu(m, i))
	topbar(m)
	# 정렬 단추와 모은 수
	for i in range(SORTS.size()):
		var br := Rect2(1530 + i * 200, 116, 327 * 0.55, 64 * 0.8)
		Ui.frame(m, "btn_dark", br, Color.WHITE if sort == i else Color(0.78, 0.74, 0.72))
		m.draw_string(Ui.bold_font, Vector2(br.position.x + 10.0, br.position.y + 33.0), SORTS[i], HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 19, Color("f6e2a6") if sort == i else IVORY)
		var tw := Ui.bold_font.get_string_size(SORTS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var tc := Vector2(br.get_center().x - tw * 0.5 - 14.0, br.position.y + 26.0)
		var up := 1.0 if i == 0 else -1.0  # 나라 순 ▲, 역할 ▼
		m.draw_colored_polygon(PackedVector2Array([tc + Vector2(-6, 5 * up), tc + Vector2(6, 5 * up), tc + Vector2(0, -5 * up)]), Color("f6e2a6"))
		m._hot(br, func() -> void: pass, func() -> void: set_sort(i))
	var have := 0
	for k in list:
		if Chars.joined(k):
			have += 1
	m.draw_string(Ui.bold_font, Vector2(560, 146), "모은 귀족  %d / %d" % [have, list.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
	# 카드 격자
	var rows := int(ceil(list.size() / float(COLS)))
	var want := clampf(float(sel / COLS) - 1.0, 0.0, maxf(0.0, rows - 2.0)) * (CARD_H + 26.0)
	scroll = lerpf(scroll, want, 0.25) if absf(scroll - want) > 0.5 else want
	var k := CARD_W / 240.0
	for pass_i in range(2):  # 고른 카드를 맨 위에
		for i in range(list.size()):
			var on := i == sel and menu_i < 0
			if on != (pass_i == 1):
				continue
			var pos := Vector2(560.0 + (i % COLS) * (CARD_W + 30.0), 180.0 + (i / COLS) * (CARD_H + 26.0) - scroll - (10.0 if on else 0.0))
			if pos.y < 110.0 - CARD_H * 0.5 or pos.y > 1040.0:
				continue
			_draw_card(m, list[i], pos, k, on, info)
			m._hot(Rect2(pos, Vector2(CARD_W, CARD_H)), func() -> void: pass, func() -> void: click(m, i))
	m.draw_string(Ui.bold_font, Vector2(1060, 1040), "방향키  고르기      Enter  자세히 보기      Q  정렬      Esc  돌아가기", HORIZONTAL_ALIGNMENT_RIGHT, 800, 21, INK_SUB)


static func _draw_card(m: Menus, key: String, pos: Vector2, k: float, on: bool, info: Dictionary) -> void:
	var c: Dictionary = Chars.LIST[key]
	var joined := Chars.joined(key)
	var r := Rect2(pos, Vector2(CARD_W, CARD_H))
	var op: Array = info["opening"]
	if on:  # 둘레의 따뜻한 금빛
		if glow == null:
			var g := Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
			g.colors = PackedColorArray([Color(1.0, 0.82, 0.45, 0.75), Color(1.0, 0.8, 0.4, 0.4), Color(1.0, 0.8, 0.4, 0.0)])
			glow = GradientTexture2D.new()
			glow.gradient = g
			glow.fill = GradientTexture2D.FILL_RADIAL
			glow.fill_from = Vector2(0.5, 0.5)
			glow.fill_to = Vector2(1.0, 0.5)
		m.draw_texture_rect(glow, r.grow(46.0), false, Color(1, 1, 1, 0.75 + 0.15 * sin(m.t * 3.0)))
	var tex: Array = _card(key)
	if tex[0] != null:
		m.draw_texture_rect(tex[0] if joined else tex[1], r, false, Color.WHITE if joined else Color(0.32, 0.22, 0.24))
	# 아래쪽을 살짝 어둡게: 이름 띠가 읽히게
	var gy: float = pos.y + (op[1] + op[3] * 0.45) * k
	var gb: float = pos.y + (op[1] + op[3]) * k
	var gx: float = pos.x + op[0] * k
	var gw: float = op[2] * k
	m.draw_polygon(PackedVector2Array([Vector2(gx, gy), Vector2(gx + gw, gy), Vector2(gx + gw, gb), Vector2(gx, gb)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.55)]))
	var frame := Ui.kit("card_frame_selected" if on else "card_frame")
	if frame != null:
		m.draw_texture_rect(frame, r, false)
	# 문장
	var so: Array = info["socket"]
	var sc := pos + Vector2(so[0], so[1]) * k
	var sr: float = so[2] * k
	var crest := crest(m, c["nation"])
	var nat: Dictionary = m.nations.get(c["nation"], {})
	m.draw_circle(sc, sr, Color(nat["top"]) if not nat.is_empty() else Color("3a0c12"))
	if crest != null:
		m.draw_texture_rect(crest, Rect2(sc - Vector2(sr, sr) * 0.95, Vector2(sr, sr) * 1.9), false)
	# 이름 띠
	var bn: Array = info["banner"]
	var ny: float = pos.y + (bn[1] + bn[3] * 0.87) * k
	var nsize := Ui.fit(Ui.title_font, c["name"], 28, bn[2] * k - 50.0)
	out(m, Ui.title_font, Vector2(pos.x + bn[0] * k, ny), c["name"], nsize, IVORY if joined else Color(IVORY, 0.78), Color(0.3, 0.04, 0.07, 0.95), 2, HORIZONTAL_ALIGNMENT_CENTER, bn[2] * k)
	if not joined:
		out(m, blade_bold, Vector2(pos.x, pos.y + CARD_H * 0.5 + 6.0), "?", 70, Color(IVORY, 0.5), Color(0, 0, 0, 0.5), 2, HORIZONTAL_ALIGNMENT_CENTER, CARD_W)
		out(m, Ui.bold_font, Vector2(pos.x, pos.y + bn[1] * k - 18.0), join_text(key), 17, Color(IVORY, 0.85), Color(0, 0, 0, 0.7), 2, HORIZONTAL_ALIGNMENT_CENTER, CARD_W)
		return
	var lv := int(Save.data["chars"].get(key, {}).get("lv", 1))
	out(m, Ui.title_font, Vector2(pos.x + (op[0] + 26) * k, pos.y + (op[1] + 112) * k), "Lv.%d" % lv, 26, IVORY, Color(0.08, 0.03, 0.04, 0.9), 3)
	var icon := Ui.kit("icon_role_" + String(c["role"]))
	if icon != null:
		m.draw_texture_rect(icon, Rect2(pos.x + (op[0] + op[2]) * k - 52.0, pos.y + (op[1] + 62) * k, 40, 40), false)
	# 유대 단계 마름모 다섯
	var bl := Bond.lv(key)
	var dy: float = pos.y + bn[1] * k - 8.0
	for i in range(5):
		var dc := Vector2(pos.x + CARD_W * 0.5 + (i - 2) * 19.0, dy)
		Ui.diamond(m, dc, 8.0, Color("d8c08c"))
		Ui.diamond(m, dc, 5.5, Color("c8202c") if i < bl else Color("2a1a14"))


static func _comma(n: int) -> String:
	var s := str(n)
	var out := ""
	for i in range(s.length()):
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return out


static func set_sort(i: int) -> void:
	var cur: String = order()[sel]
	sort = -1 if sort == i else i
	sel = maxi(0, order().find(cur))


static func click(m: Menus, i: int) -> void:
	menu_i = -1
	if sel == i:
		enter(m)
	sel = i


## 고른 카드의 상세로 들어간다(합류 전이면 들어가지 않는다)
static func enter(m: Menus) -> void:
	var key: String = order()[sel]
	if not Chars.joined(key):
		return
	m.noble_i = maxi(0, Chars.keys().find(key))
	m.open("codex")


static func _menu(m: Menus, i: int) -> void:
	if MENU[i][2] == "":
		menu_i = -1
		return
	var key: String = order()[sel]
	if Chars.joined(key):
		m.noble_i = maxi(0, Chars.keys().find(key))
	if MENU[i][2] == "equip":
		m.slot_i = 0
		m.in_list = false
	m.open(MENU[i][2])


static func key(m: Menus, code: int) -> void:
	var n := order().size()
	var left := code == KEY_LEFT or code == KEY_A
	var right := code == KEY_RIGHT or code == KEY_D
	var up := code == KEY_UP or code == KEY_W
	var down := code == KEY_DOWN or code == KEY_S
	var ok := code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE or code == KEY_J or code == KEY_Z
	if code == KEY_ESCAPE:
		if menu_i >= 0:
			menu_i = -1
		else:
			m.open("mansion")
	elif code == KEY_Q:
		var cur: String = order()[sel]
		sort = sort + 1 if sort < SORTS.size() - 1 else -1
		sel = maxi(0, order().find(cur))
	elif menu_i >= 0:  # 왼쪽 메뉴를 고르는 중
		if up:
			menu_i = (menu_i + MENU.size() - 1) % MENU.size()
		elif down:
			menu_i = (menu_i + 1) % MENU.size()
		elif right:
			menu_i = -1
		elif ok:
			_menu(m, menu_i)
	elif left:
		if sel % COLS == 0:
			menu_i = 0
		else:
			sel -= 1
	elif right:
		sel = mini(n - 1, sel + 1)
	elif up and sel >= COLS:
		sel -= COLS
	elif down:
		sel = mini(n - 1, sel + COLS) if sel / COLS < (n - 1) / COLS else sel
	elif ok:
		enter(m)
	elif code == KEY_E:
		_menu(m, 1)
