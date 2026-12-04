class_name MirrorRoom
extends RefCounted
## 교류 화면 「거울과 액자의 방」. 규격은 docs/MIRROR_ROOM.md, 자리 값은 art/ui/mirror/mirror.json.
## 서랍함을 누르면 왼쪽에서 서랍이 열리고, 서랍 속 물건을 고르면 거울이 일렁이며 그 귀족이 비치고, 교류할지 묻는다.
## Menus 가 방과 거울 면을 그리고, 그 위에 초상화(셰이더)와 앞쪽 층(틀·영주·탁자·장미·서랍·물건·글자)을 자식 그림판으로 얹는다.

const DIR := "res://art/ui/mirror/"
const RISE_WAIT := 0.1
const RISE_TIME := 0.9
const RIPPLE_TIME := 1.4
const FADE_TIME := 0.4
const SWAP_TIME := 0.25       # 다른 물건을 골랐을 때 지금 초상이 사라지는 시간
const SLIDE_TIME := 0.35      # 서랍이 열리고 닫히는 시간
const IVORY := Color("f4ead6")
const EDGE := Color(0.05, 0.02, 0.03, 0.9)

var info := {}
var tex := {}
var order: Array = []  # 서랍 칸 순서(합류 순서)
var cells: Array = []  # 서랍 그림 안의 물건 자리 [가운데 x, 가운데 y, 크기, 기울기(도)]
var sel := 0          # 고른 칸
var is_open := false  # 서랍이 열려 있는지(목표)
var slide := 0.0      # 서랍이 나온 정도 0~1
var pick := ""        # 거울에 비친 귀족. 없으면 ""
var next_pick := ""   # 지금 초상이 사라진 뒤 비칠 귀족
var pick_t := 0.0     # 고른 뒤 흐른 시간
var fade := -1.0      # 사라지는 중이면 0~
var fade_len := FADE_TIME
var ask_i := 0        # 물음 창: 0 예, 1 아니오
var t := 0.0
var table_glow := 0.0 # 탁자 윤곽의 금빛 0~1
var glass_node: ColorRect
var video: VideoStreamPlayer  # 방 전체 영상(있을 때만)
var front: Node2D
var mat: ShaderMaterial
var menus: Menus
var msg := ""
var shadow: GradientTexture2D
var gold := {}        # 그림 이름 → 금빛 윤곽 그림


func _init() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string(DIR + "mirror.json"))
	order = info["drawer"]["order"]
	cells = info["drawer"]["spots"]


func _tex(name: String) -> Texture2D:
	if not tex.has(name):
		var path := name if name.begins_with("res://") else DIR + name
		tex[name] = ImageTexture.create_from_image(load(path).get_image()) if ResourceLoader.exists(path) else null
	return tex[name]


## 그 칸의 귀족과 인연이 닿았는지(명단에 있고 함께하고 있는지)
func open_slot(i: int) -> bool:
	if i < 0 or i >= order.size():
		return false
	var k: String = order[i]
	return Chars.LIST.has(k) and Chars.joined(k)


func key_at(i: int) -> String:
	return order[clampi(i, 0, order.size() - 1)]


## 화면에 들어올 때. want = 먼저 고를 귀족 키
func enter(m: Menus, want: String) -> void:
	menus = m
	pick = ""
	next_pick = ""
	fade = -1.0
	msg = ""
	is_open = false
	slide = 0.0
	var i := order.find(want)
	sel = i if i >= 0 and open_slot(i) else 0
	if glass_node == null:
		var f: Array = info["mirror"]["frame"]
		var g: Array = info["mirror"]["glass"]
		var mask_name := "mirror_mask.png"
		var vd: Dictionary = info.get("video", {})
		if not vd.is_empty() and ResourceLoader.exists(vd["file"]):  # 방 전체가 움직이는 영상
			video = VideoStreamPlayer.new()
			video.stream = load(vd["file"])
			video.loop = true
			video.expand = true
			video.size = Vector2(1920, 1080)
			video.mouse_filter = Control.MOUSE_FILTER_IGNORE
			video.volume_db = -80.0
			m.add_child(video)
			f = vd["mask_rect"]
			g = vd["glass"]
			mask_name = vd["mask"]
		mat = ShaderMaterial.new()
		mat.shader = load("res://scripts/mirror.gdshader")
		mat.set_shader_parameter("mask", _tex(mask_name))
		mat.set_shader_parameter("glass", _tex("mirror_glass.png"))
		mat.set_shader_parameter("glass_mix", 0.0 if video != null else 0.18)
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
	if video != null:
		video.visible = on
		if on and not video.is_playing():
			video.play()
		elif not on and video.is_playing():
			video.stop()


## 서랍함 그림 이름과 자리(영상을 쓸 때는 영상용 그림)
func chest_name() -> String:
	return info["video"]["chest"] if video != null else "chest.png"


func chest_arr() -> Array:
	return info["video"]["chest_rect"] if video != null else chest_arr()


func asking() -> bool:
	return pick != "" and fade < 0.0 and pick_t >= RISE_WAIT + RISE_TIME


func drawer_x() -> float:
	var d: Dictionary = info["drawer"]
	var e := 1.0 - pow(1.0 - slide, 3.0)
	return lerpf(float(d["closed_x"]), float(d["open_x"]), e)


func update(delta: float) -> void:
	t += delta
	slide = move_toward(slide, 1.0 if is_open else 0.0, delta / SLIDE_TIME)
	var over_table := not is_open and menus != null and table_hit(menus.mouse_pos)
	table_glow = move_toward(table_glow, 1.0 if over_table else 0.0, delta / 0.25)
	if pick != "":
		pick_t += delta
		if fade >= 0.0:
			fade += delta
			if fade >= fade_len:
				pick = ""
				fade = -1.0
				if next_pick != "":
					_show(next_pick)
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
			amount *= 1.0 - fade / fade_len
	if mat != null:
		mat.set_shader_parameter("amount", amount)
		mat.set_shader_parameter("ripple", ripple)
		mat.set_shader_parameter("rise", rise)
	if front != null:
		front.queue_redraw()


func _show(k: String) -> void:
	pick = k
	next_pick = ""
	pick_t = 0.0
	fade = -1.0
	ask_i = 0
	msg = ""
	var p := _tex("res://art/ui/bond/portrait_%s.webp" % k)
	mat.set_shader_parameter("portrait", p)
	if p != null:
		mat.set_shader_parameter("aspect", float(p.get_width()) / p.get_height())


## 고른 칸의 물건을 거울에 비춘다. 이미 다른 초상이 떠 있으면 그것부터 빠르게 지운다
func choose() -> void:
	if not open_slot(sel) or order[sel] == pick and fade < 0.0:
		return
	Sfx.play("ui_ok", 0.8)
	if pick != "":
		next_pick = order[sel]
		if fade < 0.0:
			fade = 0.0
			fade_len = SWAP_TIME
	else:
		_show(order[sel])


## 물음 창을 닫고 초상을 지운다(서랍은 그대로)
func cancel() -> void:
	next_pick = ""
	if pick != "" and fade < 0.0:
		fade = 0.0
		fade_len = FADE_TIME


func open_drawer() -> void:
	is_open = true
	if not open_slot(sel):
		for i in range(order.size()):
			if open_slot(i):
				sel = i
				break
	Sfx.play("ui_ok", 0.7)


func close_drawer() -> void:
	is_open = false
	cancel()


## 그 방향으로 가장 가까운 (인연이 닿은) 물건으로 옮긴다
func _move(dx: int, dy: int) -> void:
	var dir := Vector2(dx, dy)
	var from := Vector2(cells[sel][0], cells[sel][1])
	var best := -1
	var best_d := 1e9
	for i in range(mini(cells.size(), order.size())):
		if i == sel or not open_slot(i):
			continue
		var v := Vector2(cells[i][0], cells[i][1]) - from
		var along := v.dot(dir)
		if along < 12.0:
			continue
		var d: float = along + absf(v.dot(Vector2(-dir.y, dir.x))) * 2.0  # 옆으로 벗어난 것은 멀게 친다
		if d < best_d:
			best_d = d
			best = i
	if best >= 0:
		sel = best


## 키 입력. 돌려주는 값: "" 아무 일 없음, "back" 저택으로, "talk" 비친 귀족과 교류
func key(code: int) -> String:
	var left := code == KEY_A or code == KEY_LEFT
	var right := code == KEY_D or code == KEY_RIGHT
	var up := code == KEY_W or code == KEY_UP
	var down := code == KEY_S or code == KEY_DOWN
	var ok := code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_J or code == KEY_SPACE
	if asking():
		if code == KEY_ESCAPE:
			cancel()
		elif left or right:
			ask_i = 1 - ask_i
		elif ok:
			if ask_i == 0:
				return "talk"
			cancel()
		return ""
	if not is_open:
		if code == KEY_ESCAPE:
			return "back"
		if ok:
			open_drawer()
		return ""
	if code == KEY_ESCAPE:
		close_drawer()
	elif left:
		_move(-1, 0)
	elif right:
		_move(1, 0)
	elif up:
		_move(0, -1)
	elif down:
		_move(0, 1)
	elif ok:
		choose()
	return ""


## 탁자 그림의 불투명한 곳인지
func table_hit(pos: Vector2) -> bool:
	var r: Array = chest_arr()
	var rect := Rect2(r[0], r[1], r[2], r[3])
	var tt := _tex(chest_name())
	if tt == null or not rect.has_point(pos):
		return false
	if not tex.has("table_img"):
		tex["table_img"] = tt.get_image()
	var img: Image = tex["table_img"]
	var px := Vector2i(int((pos.x - rect.position.x) / rect.size.x * img.get_width()), int((pos.y - rect.position.y) / rect.size.y * img.get_height()))
	return px.x >= 0 and px.y >= 0 and px.x < img.get_width() and px.y < img.get_height() and img.get_pixel(px.x, px.y).a > 0.3


## 그 물건이 놓이는 자리(화면 기준, 돌리기 전의 네모)
func slot_rect(i: int) -> Rect2:
	var c: Array = cells[i]
	var size: float = c[2]
	var mid := Vector2(drawer_x() + c[0], float(info["drawer"]["y"]) + c[1])
	return Rect2(mid - Vector2(size, size) * 0.5, Vector2(size, size))


func cell_rect(i: int) -> Rect2:
	return slot_rect(i)


func drawer_rect() -> Rect2:
	var d: Dictionary = info["drawer"]
	return Rect2(drawer_x(), d["y"], d["size"][0], d["size"][1])


func ask_rect() -> Rect2:
	var a: Array = info.get("ask", [1300, 430, 540, 210])
	return Rect2(a[0], a[1], a[2], a[3])


func ask_button(i: int) -> Rect2:
	var q := ask_rect()
	return Rect2(q.position.x + q.size.x * 0.5 - 236.0 + i * 248.0, q.position.y + 122.0, 224, 64)


## 누를 수 있는 자리를 Menus 에 알린다(뒤에 적은 것이 먼저 잡힌다)
func hots(m: Menus) -> void:
	if not is_open:
		var r: Array = chest_arr()
		m._hot(Rect2(r[0], r[1], r[2], r[3]), func() -> void: pass, func() -> void:
			if table_hit(m.mouse_pos):
				open_drawer())
		return
	m._hot(Rect2(0, 0, 1920, 1080), func() -> void: pass, func() -> void:  # 서랍 밖을 누르면 닫는다(물음 창이 있으면 그것부터)
		if asking():
			cancel()
		else:
			close_drawer())
	m._hot(drawer_rect(), func() -> void: pass, func() -> void: pass)
	if not asking():
		for i in range(mini(cells.size(), order.size())):
			if open_slot(i):
				m._hot(cell_rect(i), func() -> void: sel = i, func() -> void:
					sel = i
					choose())
	else:
		m._hot(ask_rect(), func() -> void: pass, func() -> void: pass)
		m._hot(ask_button(0), func() -> void: ask_i = 0, func() -> void: m._bond_talk())
		m._hot(ask_button(1), func() -> void: ask_i = 1, func() -> void: cancel())


## 뒤쪽 층: 방과 거울 면 (Menus 의 그림판에 그린다)
func draw_back(m: Menus) -> void:
	if video != null:
		return
	var room := Ui.picture(DIR + "room.webp")
	if room != null:
		m.draw_texture_rect(room, Rect2(0, 0, 1920, 1080), false)
	var f: Array = info["mirror"]["frame"]
	if _tex("mirror_glass.png") != null:
		m.draw_texture_rect(_tex("mirror_glass.png"), Rect2(f[0], f[1], f[2], f[3]), false)


func _out(f: Font, pos: Vector2, s: String, size: int, col: Color, ew := 2, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	front.draw_string_outline(f, pos, s, align, width, size, ew * 2, EDGE)
	front.draw_string(f, pos, s, align, width, size, col)


## 그림의 윤곽을 밝은 금색으로 칠한 그림(테두리와 금빛에 쓴다)
func _gold(name: String) -> Texture2D:
	if not gold.has(name):
		var src := _tex(name)
		gold[name] = null
		if src != null:
			var img := src.get_image()
			img.convert(Image.FORMAT_RGBA8)
			for y in range(img.get_height()):
				for x in range(img.get_width()):
					img.set_pixel(x, y, Color(0.965, 0.886, 0.651, img.get_pixel(x, y).a))
			gold[name] = ImageTexture.create_from_image(img)
	return gold[name]


## 윤곽 금 테두리(width px)와 바깥으로 번지는 금빛
func _outline(name: String, r: Rect2, width: float, alpha: float) -> void:
	var gt := _gold(name)
	if gt == null or alpha <= 0.0:
		return
	for j in range(12):
		var a := TAU * j / 12.0
		front.draw_texture_rect(gt, Rect2(r.position + Vector2(cos(a), sin(a)) * (width + 5.0), r.size), false, Color(1, 1, 1, 0.09 * alpha))
	for j in range(16):
		var a2 := TAU * j / 16.0
		front.draw_texture_rect(gt, Rect2(r.position + Vector2(cos(a2), sin(a2)) * width, r.size), false, Color(1, 1, 1, alpha))


static func josa(name: String) -> String:
	var c := name.unicode_at(name.length() - 1)
	return "과" if c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 != 0 else "와"


## 앞쪽 층: 거울 틀, 영주, 곁탁자, 장미, 서랍, 물건, 글자
func _draw_front() -> void:
	Ui.load_fonts()
	var ci := front
	if video == null:
		var f: Array = info["mirror"]["frame"]
		if _tex("mirror_frame.png") != null:
			ci.draw_texture_rect(_tex("mirror_frame.png"), Rect2(f[0], f[1], f[2], f[3]), false)
		if info.has("vines") and _tex("mirror_vines.png") != null:  # 거울 틀을 감은 넝쿨(영주보다 뒤)
			var v: Array = info["vines"]
			ci.draw_texture_rect(_tex("mirror_vines.png"), Rect2(v[0], v[1], v[2], v[3]), false)
		var l: Array = info["lord"]
		if _tex("lord.png") != null:
			ci.draw_texture_rect(_tex("lord.png"), Rect2(l[0], l[1], l[2], l[3]), false)
		for rn in info["roses"].keys():
			var rr: Array = info["roses"][rn]
			if _tex(rn + ".png") != null:
				ci.draw_texture_rect(_tex(rn + ".png"), Rect2(rr[0], rr[1], rr[2], rr[3]), false)
		# 제목(서랍이 열리면 서랍 밑으로 가려진다)
	var tb: Array = chest_arr()
	var tr := Rect2(tb[0], tb[1], tb[2], tb[3])
	if _tex(chest_name()) != null:
		_outline(chest_name(), tr, 3.0, table_glow)
		ci.draw_texture_rect(_tex(chest_name()), tr, false)
	# 위쪽 두 구석의 부드러운 그림자(밝은 창문 위에서도 제목과 안내가 읽히게)
	if shadow == null:
		var g := Gradient.new()
		var offs := PackedFloat32Array()
		var cols := PackedColorArray()
		for i in range(9):
			var d := i / 8.0
			offs.append(d)
			cols.append(Color(0.055, 0.039, 0.047, pow(1.0 - d, 1.4)))
		g.offsets = offs
		g.colors = cols
		shadow = GradientTexture2D.new()
		shadow.gradient = g
		shadow.fill = GradientTexture2D.FILL_RADIAL
		shadow.fill_from = Vector2(0.5, 0.5)
		shadow.fill_to = Vector2(1.0, 0.5)
	ci.draw_texture_rect(shadow, Rect2(150 - 470, 40 - 170, 940, 340), false, Color(1, 1, 1, 0.72))
	ci.draw_texture_rect(shadow, Rect2(1720 - 560, 30 - 140, 1120, 280), false, Color(1, 1, 1, 0.62))
	var ta := 1.0  # 서랍이 제목을 가리지 않는다
	if Ui.kit("emblem_compass") != null:
		ci.draw_texture_rect(Ui.kit("emblem_compass"), Rect2(34, 24, 150 * 0.8, 83 * 0.8), false, Color(1, 1, 1, ta))
	if ta > 0.5:
		_out(Ui.title_font, Vector2(164, 66), "교류", 44, IVORY, 3)
	if CodexList.serif == null:
		CodexList.serif = load("res://fonts/NanumMyeongjoBold.ttf")
	var sx := 168.0
	for ch in "BONDS":
		ci.draw_string_outline(CodexList.serif, Vector2(sx, 92), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, EDGE)
		ci.draw_string(CodexList.serif, Vector2(sx, 92), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f6e2a6"))
		sx += CodexList.serif.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 4.0
	# 서랍과 물건
	if slide > 0.0:
		var dr := drawer_rect()
		if _tex("drawer_open.png") != null:
			for i in range(10, 0, -1):  # 서랍 오른쪽 밖의 그림자: 서랍 모양대로, 서랍 쪽이 짙고 바깥으로 옅어진다
				ci.draw_texture_rect(_tex("drawer_open.png"), Rect2(dr.position + Vector2(i * 6.0, 0), dr.size), false, Color(0, 0, 0, 0.085))
			ci.draw_texture_rect(_tex("drawer_open.png"), dr, false)
		for i in range(mini(cells.size(), order.size())):
			if not open_slot(i):
				continue
			var k2: String = order[i]
			var name := "items/%s.png" % k2
			var item := _tex(name)
			if item == null:
				continue
			var r := slot_rect(i)
			var on := i == sel and is_open
			var mid := r.get_center() - (Vector2(0, 8) if on else Vector2.ZERO)
			var lr := Rect2(-r.size * 0.5, r.size)
			var sil := _gold(name)
			if sil != null:  # 물건 모양의 옅은 그림자
				ci.draw_set_transform(r.get_center() + Vector2(3, 5), deg_to_rad(cells[i][3]))
				for o in [Vector2.ZERO, Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
					ci.draw_texture_rect(sil, Rect2(lr.position + o, lr.size), false, Color(0, 0, 0, 0.11))
			ci.draw_set_transform(mid, deg_to_rad(cells[i][3]))
			if on:
				_outline(name, lr, 4.0, 1.0)
			ci.draw_texture_rect(item, lr, false, Color.WHITE if on or pick == "" or pick == k2 else Color(0.82, 0.82, 0.82))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if on:  # 이름표: 서랍 오른쪽 밖, 그 물건과 같은 높이
				var nm: String = Chars.LIST[k2]["full"]
				var lvn: String = Bond.LV_NAMES[Bond.lv(k2)]
				var nw := Ui.title_font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 110.0
				var np := Vector2(dr.end.x + 6.0, r.get_center().y - 25.0)
				ci.draw_set_transform(np, 0.0, Vector2(0.78, 0.78))
				Ui.frame(ci, "btn_dark", Rect2(0, 0, nw / 0.78, 64))
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				ci.draw_string(Ui.title_font, Vector2(np.x, np.y + 35.0), nm, HORIZONTAL_ALIGNMENT_CENTER, nw, 28, IVORY)
				_out(Ui.bold_font, Vector2(np.x + 30.0, np.y + 72.0), lvn, 17, Ui.GOLD_HI)
	# 안내
	var help := "서랍함을 눌러 서랍 열기 (Enter)      Esc  돌아가기"
	if asking():
		help = "Enter  예      Esc  아니오"
	elif is_open:
		help = "방향키  물건 고르기      Enter  고르기      Esc  서랍 닫기"
	_out(Ui.bold_font, Vector2(1080, 60), help, 21, IVORY, 2, HORIZONTAL_ALIGNMENT_RIGHT, 800)
	_out(Ui.bold_font, Vector2(1080, 94), "교류 기회  %d / %d" % [Bond.talks(), Bond.TALKS_MAX], 20, Ui.GOLD_HI, 2, HORIZONTAL_ALIGNMENT_RIGHT, 800)
	# 물음 창
	if asking():
		var q := ask_rect()
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.23, 0.04, 0.07, 0.88)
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
		Ui.frame(ci, "btn_dark", Rect2(1280.0 - mw * 0.5, 430, mw, 64))
		ci.draw_string(Ui.bold_font, Vector2(1280.0 - mw * 0.5, 471), msg, HORIZONTAL_ALIGNMENT_CENTER, mw, 24, IVORY)
