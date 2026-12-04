class_name MirrorRoom
extends RefCounted
## 교류 화면 「거울과 액자의 방」. 규격은 docs/MIRROR_ROOM.md, 자리 값은 art/ui/mirror/mirror.json.
## 테이블 위 물건을 고르면 거울이 일렁이며 그 귀족이 비치고, 교류할지 묻는다.
## Menus 가 방과 거울 면을 그리고, 그 위에 초상화(셰이더)와 앞쪽 층(틀·영주·쟁반·물건·글자)을 자식 그림판으로 얹는다.

const DIR := "res://art/ui/mirror/"
const ORDER := ["adel", "bruno", "karin", "lia", "rosetta", "cassian", "ersia", "selena", "bella", "luna", "maribel", "tia", "elli", "irene", "neiris", "hilda", "arcia"]  # 합류 순서(자리 고정)
const PER_PAGE := 9
const RISE_WAIT := 0.1
const RISE_TIME := 0.9
const RIPPLE_TIME := 1.4
const FADE_TIME := 0.4
const IVORY := Color("f4ead6")
const EDGE := Color(0.05, 0.02, 0.03, 0.9)

var info := {}
var tex := {}
var sel := 0          # 고른 자리(ORDER 의 번호)
var page := 0
var pick := ""        # 거울에 비친 귀족. 없으면 ""
var pick_t := 0.0     # 고른 뒤 흐른 시간
var fade := -1.0      # 사라지는 중이면 0~FADE_TIME
var ask_i := 0        # 물음 창: 0 예, 1 아니오
var t := 0.0
var glass_node: ColorRect
var front: Node2D
var mat: ShaderMaterial
var menus: Menus
var msg := ""
var shadow: GradientTexture2D
var gold := {}        # 물건 키 → 금빛 윤곽 그림


func _init() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string(DIR + "mirror.json"))


func _tex(name: String) -> Texture2D:
	if not tex.has(name):
		var path := name if name.begins_with("res://") else DIR + name
		tex[name] = ImageTexture.create_from_image(load(path).get_image()) if ResourceLoader.exists(path) else null
	return tex[name]


## 그 자리의 귀족과 인연이 닿았는지(명단에 있고 함께하고 있는지)
func open_slot(i: int) -> bool:
	var k: String = ORDER[i]
	return Chars.LIST.has(k) and Chars.joined(k)


func key_at(i: int) -> String:
	return ORDER[i]


## 화면에 들어올 때. want = 먼저 고를 귀족 키
func enter(m: Menus, want: String) -> void:
	menus = m
	pick = ""
	fade = -1.0
	msg = ""
	var i := ORDER.find(want)
	sel = i if i >= 0 and open_slot(i) else 0
	page = sel / PER_PAGE
	if glass_node == null:
		var f: Array = info["mirror"]["frame"]
		mat = ShaderMaterial.new()
		mat.shader = load("res://scripts/mirror.gdshader")
		mat.set_shader_parameter("mask", _tex("mirror_mask.png"))
		mat.set_shader_parameter("glass", _tex("mirror_glass.png"))
		var g: Array = info["mirror"]["glass"]
		mat.set_shader_parameter("size", Vector2(f[2], f[3]))
		mat.set_shader_parameter("glass_rect", Vector4(g[0] - f[0], g[1] - f[1], g[2], g[3]))
		glass_node = ColorRect.new()
		glass_node.position = Vector2(f[0], f[1])
		glass_node.size = Vector2(f[2], f[3])
		glass_node.material = mat
		glass_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glass_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		m.add_child(glass_node)
		front = Node2D.new()
		front.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		front.draw.connect(_draw_front)
		m.add_child(front)
	show(true)


func show(on: bool) -> void:
	if glass_node != null:
		glass_node.visible = on
		front.visible = on


func asking() -> bool:
	return pick != "" and fade < 0.0 and pick_t >= RISE_WAIT + RISE_TIME


func update(delta: float) -> void:
	t += delta
	if pick != "":
		pick_t += delta
		if fade >= 0.0:
			fade += delta
			if fade >= FADE_TIME:
				pick = ""
				fade = -1.0
	var amount := 0.0
	var ripple := 0.0
	var rise := 0.0
	if pick != "":
		var u := clampf((pick_t - RISE_WAIT) / RISE_TIME, 0.0, 1.0)
		var e := 1.0 - (1.0 - u) * (1.0 - u)
		amount = 0.88 * e
		rise = 40.0 * (1.0 - e)
		ripple = clampf(1.0 - pick_t / RIPPLE_TIME, 0.0, 1.0)
		if fade >= 0.0:
			amount *= 1.0 - fade / FADE_TIME
	if mat != null:
		mat.set_shader_parameter("amount", amount)
		mat.set_shader_parameter("ripple", ripple)
		mat.set_shader_parameter("rise", rise)
	if front != null:
		front.queue_redraw()


func choose() -> void:
	if not open_slot(sel) or (pick != "" and fade < 0.0):
		return
	pick = ORDER[sel]
	pick_t = 0.0
	fade = -1.0
	ask_i = 0
	msg = ""
	var p := _tex("res://art/ui/bond/portrait_%s.webp" % pick)
	mat.set_shader_parameter("portrait", p)
	if p != null:
		mat.set_shader_parameter("aspect", float(p.get_width()) / p.get_height())
	Sfx.play("ui_ok", 0.8)


func cancel() -> void:
	if pick != "" and fade < 0.0:
		fade = 0.0


func _move(d: int) -> void:
	var i := sel + d
	while i >= 0 and i < ORDER.size():
		if open_slot(i):
			sel = i
			page = sel / PER_PAGE
			return
		i += d


## 키 입력. 돌려주는 값: "" 아무 일 없음, "back" 저택으로, "talk" 고른 귀족과 교류
func key(code: int) -> String:
	var left := code == KEY_A or code == KEY_LEFT
	var right := code == KEY_D or code == KEY_RIGHT
	var ok := code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_J or code == KEY_SPACE
	if pick != "":
		if fade >= 0.0:
			return ""
		if code == KEY_ESCAPE:
			cancel()
		elif not asking():
			return ""
		elif left or right:
			ask_i = 1 - ask_i
		elif ok:
			if ask_i == 0:
				return "talk"
			cancel()
		return ""
	if code == KEY_ESCAPE:
		return "back"
	if left:
		_move(-1)
	elif right:
		_move(1)
	elif ok:
		choose()
	return ""


func slot_rect(i: int) -> Rect2:
	var s: Array = info["tray"]["surface"]
	var w: float = s[2] / PER_PAGE
	var size: float = minf(w, s[3]) * 0.86
	var c := Vector2(s[0] + w * (i % PER_PAGE + 0.5), s[1] + s[3] * 0.5 + 4.0)
	return Rect2(c - Vector2(size, size) * 0.5, Vector2(size, size))


func ask_rect() -> Rect2:
	return Rect2(1296, 560, 560, 210)


func ask_button(i: int) -> Rect2:
	return Rect2(1296 + 50 + i * 250, 560 + 122, 210, 64)


func arrow_rect(d: int) -> Rect2:
	return Rect2((1850 if d > 0 else 70) - 33, 958 - 18, 66, 36)


## 누를 수 있는 자리를 Menus 에 알린다
func hots(m: Menus) -> void:
	if pick != "":
		if asking():
			m._hot(ask_button(0), func() -> void: ask_i = 0, func() -> void: m._bond_talk())
			m._hot(ask_button(1), func() -> void: ask_i = 1, func() -> void: cancel())
		return
	for i in range(page * PER_PAGE, mini(ORDER.size(), (page + 1) * PER_PAGE)):
		if open_slot(i):
			m._hot(slot_rect(i), func() -> void: sel = i, func() -> void:
				sel = i
				choose())
	var pages := int(ceil(ORDER.size() / float(PER_PAGE)))
	if page > 0:
		m._hot(arrow_rect(-1), func() -> void: pass, func() -> void: page -= 1)
	if page < pages - 1:
		m._hot(arrow_rect(1), func() -> void: pass, func() -> void: page += 1)


## 뒤쪽 층: 방과 거울 면 (Menus 의 그림판에 그린다)
func draw_back(m: Menus) -> void:
	var room := Ui.picture(DIR + "room.webp")
	if room != null:
		m.draw_texture_rect(room, Rect2(0, 0, 1920, 1080), false)
	var f: Array = info["mirror"]["frame"]
	if _tex("mirror_glass.png") != null:
		m.draw_texture_rect(_tex("mirror_glass.png"), Rect2(f[0], f[1], f[2], f[3]), false)


func _out(f: Font, pos: Vector2, s: String, size: int, col: Color, ew := 2, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	front.draw_string_outline(f, pos, s, align, width, size, ew * 2, EDGE)
	front.draw_string(f, pos, s, align, width, size, col)


func _gold(k: String) -> Texture2D:
	if not gold.has(k):
		var src := _tex("items/%s.png" % k)
		gold[k] = null
		if src != null:
			var img := src.get_image()
			img.convert(Image.FORMAT_RGBA8)
			for y in range(img.get_height()):
				for x in range(img.get_width()):
					img.set_pixel(x, y, Color(0.965, 0.886, 0.651, img.get_pixel(x, y).a))
			gold[k] = ImageTexture.create_from_image(img)
	return gold[k]


static func josa(name: String) -> String:
	var c := name.unicode_at(name.length() - 1)
	return "과" if c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 != 0 else "와"


## 앞쪽 층: 거울 틀, 영주, 쟁반, 물건, 글자
func _draw_front() -> void:
	Ui.load_fonts()
	var ci := front
	var f: Array = info["mirror"]["frame"]
	if _tex("mirror_frame.png") != null:
		ci.draw_texture_rect(_tex("mirror_frame.png"), Rect2(f[0], f[1], f[2], f[3]), false)
	var l: Array = info["lord"]
	if _tex("lord.png") != null:
		ci.draw_texture_rect(_tex("lord.png"), Rect2(l[0], l[1], l[2], l[3]), false)
	var tr: Array = info["tray"]["rect"]
	if _tex("tray.png") != null:
		ci.draw_texture_rect(_tex("tray.png"), Rect2(tr[0], tr[1], tr[2], tr[3]), false)
	if shadow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
		g.colors = PackedColorArray([Color(0.1, 0.03, 0.04, 0.47), Color(0.1, 0.03, 0.04, 0.3), Color(0.1, 0.03, 0.04, 0.0)])
		shadow = GradientTexture2D.new()
		shadow.gradient = g
		shadow.fill = GradientTexture2D.FILL_RADIAL
		shadow.fill_from = Vector2(0.5, 0.5)
		shadow.fill_to = Vector2(1.0, 0.5)
	var picking := pick != ""
	for i in range(page * PER_PAGE, mini(ORDER.size(), (page + 1) * PER_PAGE)):
		var r := slot_rect(i)
		if not open_slot(i):
			if _tex("slot_empty.png") != null:
				ci.draw_texture_rect(_tex("slot_empty.png"), Rect2(r.get_center() - r.size * 0.41, r.size * 0.82), false)
			continue
		var k: String = ORDER[i]
		var on := i == sel
		var item := _tex("items/%s.png" % k)
		ci.draw_texture_rect(shadow, Rect2(r.position.x + r.size.x * 0.1, r.end.y - r.size.y * 0.2, r.size.x * 0.8, r.size.y * 0.24), false)
		if item == null:
			continue
		if on:
			r.position.y -= 12.0
			var gt := _gold(k)
			if gt != null:
				for j in range(12):  # 바깥으로 번지는 금빛
					var a := TAU * j / 12.0
					ci.draw_texture_rect(gt, Rect2(r.position + Vector2(cos(a), sin(a)) * 10.0, r.size), false, Color(1, 1, 1, 0.09))
				for j in range(16):  # 윤곽을 따라 밝은 금 테두리
					var a2 := TAU * j / 16.0
					ci.draw_texture_rect(gt, Rect2(r.position + Vector2(cos(a2), sin(a2)) * 5.0, r.size), false)
		ci.draw_texture_rect(item, r, false, Color.WHITE if on or not picking else Color(0.8, 0.8, 0.8))
		if on:  # 이름표
			var nm: String = Chars.LIST[k]["full"]
			var nw := Ui.title_font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 120.0
			var nx := clampf(r.get_center().x - nw * 0.5, 30.0, 1890.0 - nw)
			ci.draw_set_transform(Vector2(nx, r.position.y - 58.0), 0.0, Vector2(0.82, 0.82))
			Ui.frame(ci, "btn_dark", Rect2(0, 0, nw / 0.82, 64))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			ci.draw_string(Ui.title_font, Vector2(nx, r.position.y - 58.0 + 37.0), nm, HORIZONTAL_ALIGNMENT_CENTER, nw, 30, IVORY)
			if not picking:  # 유대 단계
				var lv := Bond.lv(k)
				_out(Ui.bold_font, Vector2(nx + nw + 14.0, r.position.y - 58.0 + 34.0), Bond.LV_NAMES[lv], 20, Ui.GOLD_HI)
	var arrow := Ui.kit("arrow_right")
	var pages := int(ceil(ORDER.size() / float(PER_PAGE)))
	if arrow != null and not picking:
		for d in [-1, 1]:
			if (d < 0 and page > 0) or (d > 0 and page < pages - 1):
				var ar := arrow_rect(d)
				ci.draw_set_transform(ar.get_center(), 0.0, Vector2(0.6 * d, 0.6))
				ci.draw_texture_rect(arrow, Rect2(-55, -30, 110, 59), false)
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 제목과 안내
	if Ui.kit("emblem_compass") != null:
		ci.draw_texture_rect(Ui.kit("emblem_compass"), Rect2(34, 24, 150 * 0.8, 83 * 0.8), false)
	_out(Ui.title_font, Vector2(164, 66), "교류", 44, IVORY, 3)
	if CodexList.serif == null:
		CodexList.serif = load("res://fonts/NanumMyeongjoBold.ttf")
	var sx := 168.0
	for ch in "BONDS":
		ci.draw_string(CodexList.serif, Vector2(sx, 92), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("d8c08c"))
		sx += CodexList.serif.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 4.0
	var help := "Enter  예      Esc  아니오" if picking else "← →  물건 고르기      Enter  고르기      Esc  돌아가기"
	_out(Ui.bold_font, Vector2(1080, 60), help, 21, IVORY, 2, HORIZONTAL_ALIGNMENT_RIGHT, 800)
	_out(Ui.bold_font, Vector2(1080, 94), "교류 기회  %d / %d" % [Bond.talks(), Bond.TALKS_MAX], 20, Ui.GOLD_HI, 2, HORIZONTAL_ALIGNMENT_RIGHT, 800)
	# 물음 창
	if asking():
		var q := ask_rect()
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.23, 0.04, 0.07, 0.9)
		box.border_color = Color("d8c08c")
		box.set_border_width_all(2)
		box.set_corner_radius_all(14)
		ci.draw_style_box(box, q)
		box.bg_color = Color(0, 0, 0, 0)
		box.border_color = Color("8a7440")
		box.set_border_width_all(1)
		box.set_corner_radius_all(10)
		ci.draw_style_box(box, q.grow(-6))
		var nm2: String = Chars.LIST[pick]["full"]
		var story := Bond.pending_scene(pick) != ""
		ci.draw_string(Ui.title_font, Vector2(q.position.x, q.position.y + 58.0), nm2 + josa(nm2), HORIZONTAL_ALIGNMENT_CENTER, q.size.x, 30, IVORY)
		ci.draw_string(Ui.title_font, Vector2(q.position.x, q.position.y + 100.0), "교류하시겠습니까?", HORIZONTAL_ALIGNMENT_CENTER, q.size.x, 30, IVORY)
		var labels := ["예", "아니오"]
		for i in range(2):
			var br := ask_button(i)
			var hi := ask_i == i
			Ui.frame(ci, "btn_gold" if i == 0 else "btn_crimson", br, Color(1.15, 1.15, 1.15) if hi else Color(0.72, 0.72, 0.72))
			ci.draw_string(Ui.title_font, Vector2(br.position.x, br.position.y + 42.0), labels[i], HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 26, Color("3a2410") if i == 0 else IVORY)
		var note := "새 이야기가 열려 있습니다 (기회를 쓰지 않습니다)" if story else ("이미 둘도 없는 사이입니다" if Bond.lv(pick) >= Bond.MAX_LV else "교류 기회를 1 씁니다")
		_out(Ui.bold_font, Vector2(q.position.x, q.end.y + 30.0), note, 19, IVORY, 2, HORIZONTAL_ALIGNMENT_CENTER, q.size.x)
	if msg != "":  # 교류 결과 알림
		var mw := Ui.bold_font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 140.0
		Ui.frame(ci, "btn_dark", Rect2(960.0 - mw * 0.5, 760, mw, 64))
		ci.draw_string(Ui.bold_font, Vector2(960.0 - mw * 0.5, 801), msg, HORIZONTAL_ALIGNMENT_CENTER, mw, 24, IVORY)
