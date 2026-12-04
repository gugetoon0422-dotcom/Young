class_name BondHall
## 교류 화면: 초상화 복도. 영주가 복도를 걸어다니며 귀족들의 초상화를 본다. 설명은 docs/BOND_SCREEN.md
## 그림은 art/ui/bond/ (일러스트 스레드). 화면에 그리는 일은 Menus 가 이 물건의 draw() 를 불러서 한다.

const DIR := "res://art/ui/bond/"
const FRAME_Y := 160.0       # 액자 위 끝
const FOOT_Y := 1074.0       # 영주 발바닥
const STOP_OFF := 260.0      # 초상화 앞에 멈출 때 초상화 가운데에서 이만큼 왼쪽에 선다
const EDGE := 700.0          # 첫·마지막 초상화 바깥으로 걸을 수 있는 거리
const DIM := 0.72            # 고르지 않은 초상화의 밝기

var hall := {}               # hall.json
var info := {}               # bond.json
var lord := {}               # lord.json
var keys: Array = []         # 복도에 걸린 귀족들
var x := 0.0                 # 영주의 복도 위치
var cam := 0.0               # 화면 가운데에 오는 복도 위치
var face := 1.0              # 영주가 보는 쪽(1 오른쪽)
var walking := false
var walk_t := 0.0
var goal := -1               # 마우스로 고른, 걸어갈 초상화. 없으면 -1
var sel := 0                 # 고른(가장 가까운) 초상화
var faded := {}              # 빛바랜 초상화 그림: "키_단계" → 그림
var glow: Texture2D          # 둥근 빛
var tex := {}                # 투명 정보가 필요한 부품 그림


func _init() -> void:
	hall = JSON.parse_string(FileAccess.get_file_as_string(DIR + "hall.json"))
	info = JSON.parse_string(FileAccess.get_file_as_string(DIR + "bond.json"))
	lord = JSON.parse_string(FileAccess.get_file_as_string(DIR + "lord.json"))
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.45))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	glow = gt


func slot_x(i: int) -> float:
	var sx: Array = hall["slots_x"]
	return float(i / 2) * float(hall["repeat"]) + float(sx[i % 2])


## 화면에 들어올 때: i 번째 초상화 앞에 서서 시작한다
func enter(i: int) -> void:
	keys = Chars.keys()
	sel = clampi(i, 0, keys.size() - 1)
	x = slot_x(sel) - STOP_OFF
	cam = x + STOP_OFF * 0.5
	walking = false
	goal = -1


func _nearest(px: float) -> int:
	var best := 0
	for i in range(keys.size()):
		if absf(slot_x(i) - px) < absf(slot_x(best) - px):
			best = i
	return best


func update(delta: float) -> void:
	if keys.is_empty():
		enter(0)
	var dir := 0.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		dir += 1.0
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		dir -= 1.0
	var speed: float = lord["speed"]
	if dir != 0.0:  # 누르고 있는 동안 걷는다
		goal = -1
		face = dir
		x += dir * speed * delta
		walking = true
	else:  # 손을 떼면 가장 가까운(또는 마우스로 고른) 초상화의 왼쪽까지 걸어가 멈춘다
		var to := slot_x(goal if goal >= 0 else _nearest(x + (0.0 if walking else STOP_OFF))) - STOP_OFF
		if absf(to - x) > speed * delta:
			face = signf(to - x)
			x += face * speed * delta
			walking = true
		else:
			x = to
			walking = false
			goal = -1
	x = clampf(x, slot_x(0) - EDGE, slot_x(keys.size() - 1) + EDGE)
	walk_t = walk_t + delta if walking else 0.0
	sel = _nearest(x + (0.0 if walking else STOP_OFF))
	var want := x if walking else x + STOP_OFF * 0.5   # 멈추면 영주와 초상화 사이를 가운데에
	cam = lerpf(cam, want, 1.0 - exp(-(6.0 if walking else 5.0) * delta))


func _part(name: String) -> Texture2D:
	if not tex.has(name):
		tex[name] = ImageTexture.create_from_image(load(DIR + name + ".png").get_image())
	return tex[name]


# 그 단계에 걸 초상화 그림. 단계별 새 그림(portrait_<키>_<단계>.webp)이 있으면 그것을, 없으면 기본 그림을 준다. [그림, 새 그림인지]
func _portrait(key: String, lv: int) -> Array:
	for l in range(lv, 0, -1):
		var p := Ui.picture(DIR + "portrait_%s_%d.webp" % [key, l])
		if p != null:
			return [p, true]
	return [Ui.picture(DIR + "portrait_%s.webp" % key), false]


# 아는 사이(세피아)·믿는 사이(바랜 색)의 초상화를 구멍 크기로 만들어 둔다
func _faded(key: String, lv: int, src: Texture2D, region: Rect2, size: Vector2i) -> Texture2D:
	var id := "%s_%d" % [key, lv]
	if not faded.has(id):
		var im := src.get_image()
		if im.is_compressed():
			im.decompress()
		im = im.get_region(Rect2i(region))
		im.convert(Image.FORMAT_RGBA8)
		im.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		for py in range(size.y):
			for px in range(size.x):
				var c := im.get_pixel(px, py)
				var grey := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
				if lv <= 1:
					c = Color(grey * 0.82, grey * 0.86 * 0.82, grey * 0.66 * 0.82)
				else:
					c = Color(lerpf(grey, c.r, 0.55) * 0.9, lerpf(grey, c.g, 0.55) * 0.9, lerpf(grey, c.b, 0.55) * 0.9)
				im.set_pixel(px, py, c)
		faded[id] = ImageTexture.create_from_image(im)
	return faded[id]


func _light(ci: CanvasItem, center: Vector2, radius: Vector2, col: Color) -> void:
	ci.draw_texture_rect(glow, Rect2(center - radius, radius * 2.0), false, col)


func draw(ci: CanvasItem, msg: String) -> void:
	Ui.load_fonts()
	var W := 1920.0
	# 복도 벽: 한 칸을 가로로 이어 그린다. 방은 조금 어둡게
	var wall := Ui.picture(DIR + "hall.webp")
	var rep: float = hall["repeat"]
	var left := cam - W * 0.5
	var hx := -fposmod(left, rep)
	while hx < W:
		ci.draw_texture_rect(wall, Rect2(hx, 0, rep, 1080), false, Color(0.62, 0.58, 0.52))
		hx += rep
	var b0 := int(floor(left / rep))
	for b in range(b0, b0 + 2):  # 벽등 둘레의 빛
		_light(ci, Vector2(b * rep + float(hall["sconce_x"]) - left, 330), Vector2(300, 300), Color(1.0, 0.82, 0.55, 0.22))
	var fr := _part("frame")
	var fw := float(fr.get_width())
	var fh := float(fr.get_height())
	var op: Array = info["frame"]["opening"]
	for i in range(keys.size()):
		var cx := slot_x(i) - left
		if cx < -fw or cx > W + fw:
			continue
		var key: String = keys[i]
		var lv := Bond.lv(key)
		var on := i == sel
		var m := Color.WHITE if on else Color(DIM, DIM, DIM)
		var fx := cx - fw * 0.5
		_light(ci, Vector2(cx, FRAME_Y + fh * 0.45), Vector2(520, 640), Color(1.0, 0.84, 0.6, 0.26 if on else 0.10))
		ci.draw_texture(fr, Vector2(fx + 14, FRAME_Y + 18), Color(0, 0, 0, 0.4))  # 벽에 드리운 그림자
		if lv >= 5:  # 둘도 없는 사이: 액자 둘레에 금빛이 번진다
			if ResourceLoader.exists(DIR + "glow.png"):  # 금빛 그림: 액자 왼쪽 위에서 (-90, -90). 천천히 숨 쉬듯 밝아졌다 어두워진다
				ci.draw_texture(_part("glow"), Vector2(fx - 90.0, FRAME_Y - 90.0), Color(1, 1, 1, (0.925 + 0.075 * sin(Time.get_ticks_msec() * 0.0015)) * (1.0 if on else DIM)))
			else:
				_light(ci, Vector2(cx, FRAME_Y + fh * 0.5), Vector2(fw * 0.95, fh * 0.8), Color(1.0, 0.84, 0.55, 0.6))
		var hole := Rect2(fx + op[0], FRAME_Y + op[1], op[2], op[3])
		if lv == 0:
			ci.draw_rect(hole, Color("140e10"))
		else:
			var got := _portrait(key, lv)
			var pt: Texture2D = got[0]
			if pt != null:
				var s := maxf(hole.size.x / pt.get_width(), hole.size.y / pt.get_height())
				var rw := hole.size.x / s
				var rh := hole.size.y / s
				var region := Rect2((pt.get_width() - rw) * 0.5, (pt.get_height() - rh) * 0.25, rw, rh)
				if lv <= 2 and not got[1]:
					ci.draw_texture_rect(_faded(key, lv, pt, region, Vector2i(hole.size)), hole, false, m)
				else:
					ci.draw_texture_rect_region(pt, hole, region, m)
		ci.draw_texture(fr, Vector2(fx, FRAME_Y), m)
		if lv == 0:  # 낯선 사이: 천으로 가려 둔다
			var veil := _part("veil")
			ci.draw_texture(veil, Vector2(hole.position.x + (hole.size.x - veil.get_width()) * 0.5, hole.position.y - 6), m)
		if lv >= 4:  # 깊은 사이부터: 장미 장식
			var gar := _part("garland")
			ci.draw_texture(gar, Vector2(cx - gar.get_width() * 0.5, FRAME_Y - gar.get_height() * 0.45), m)
		var pl := _part("plaque")
		var ply := FRAME_Y + fh + 26.0
		var plw := float(pl.get_width())
		var plh := float(pl.get_height())
		ci.draw_texture(pl, Vector2(cx - plw * 0.5, ply), m)
		Ui.text(ci, Ui.title_font, Vector2(cx - plw * 0.5, ply + plh * 0.5 + 11), Chars.LIST[key]["name"], 30, Color("3a2610") if on else Color("2c1e0e"), HORIZONTAL_ALIGNMENT_CENTER, plw)
		if not on:
			continue
		for sx in [-1.0, 1.0]:  # 고른 초상화: 명패 양옆의 작은 금빛 표시
			var ax: float = cx + sx * (plw * 0.5 + 22.0)
			var ay := ply + plh * 0.5
			ci.draw_colored_polygon(PackedVector2Array([Vector2(ax, ay - 9), Vector2(ax + 9 * sx, ay), Vector2(ax, ay + 9)]), Color("f0d696"))
		var pr := Bond.progress(key)
		var lab: String = Bond.LV_NAMES[lv] + ("" if lv >= Bond.MAX_LV else "   %d / %d" % [pr[0], pr[1]])
		Ui.text(ci, Ui.body_font, Vector2(cx - 300 + 1, ply + plh + 41), lab, 22, Color.BLACK, HORIZONTAL_ALIGNMENT_CENTER, 600.0)
		Ui.text(ci, Ui.body_font, Vector2(cx - 300, ply + plh + 40), lab, 22, Color("f4e4be"), HORIZONTAL_ALIGNMENT_CENTER, 600.0)
		for q in range(Bond.MAX_LV):  # 마름모 다섯 개: 채운 만큼이 단계
			var dc := Vector2(cx + (q - 2) * 30.0, ply + plh + 68.0)
			var pts := PackedVector2Array([dc + Vector2(0, -11), dc + Vector2(11, 0), dc + Vector2(0, 11), dc + Vector2(-11, 0)])
			ci.draw_colored_polygon(pts, Color("d8c08c"))
			var inner := PackedVector2Array([dc + Vector2(0, -8), dc + Vector2(8, 0), dc + Vector2(0, 8), dc + Vector2(-8, 0)])
			ci.draw_colored_polygon(inner, Color("c8202c") if q < lv else Color("2a1c18"))
		if Bond.pending_scene(key) != "":
			Ui.text(ci, Ui.bold_font, Vector2(cx - 300, ply + plh + 116), "새 이야기", 24, Color("9be37a"), HORIZONTAL_ALIGNMENT_CENTER, 600.0)
	# 화면 가장자리는 더 어둡게
	Ui.shade(ci, Rect2(0, 0, W, 150), 0.55, 0.0)
	# 영주: 걷는 동안은 걷기 그림, 멈추면 뒷모습으로 초상화를 바라본다
	var lx := x - left
	var sp: Texture2D
	var pos: Vector2
	var flip := false
	if walking:
		var frames: Array = lord["frames"]
		sp = _part(String(frames[int(walk_t * float(lord["fps"])) % frames.size()]).trim_suffix(".png"))
		var ax: float = lord["anchor"][0]
		flip = face < 0.0
		if flip:
			ax = sp.get_width() - ax
		pos = Vector2(lx - ax, FOOT_Y - float(lord["anchor"][1]))
	else:
		sp = _part("lord_back")
		pos = Vector2(lx - sp.get_width() * 0.5, FOOT_Y - sp.get_height())
	var body_w := 190.0
	ci.draw_texture_rect(glow, Rect2(lx - body_w * 0.5 - 60.0, FOOT_Y - 24.0, body_w + 120.0, 44.0), false, Color(0, 0, 0, 0.6))
	if flip:
		ci.draw_texture_rect(sp, Rect2(pos.x + sp.get_width(), pos.y, -sp.get_width(), sp.get_height()), false)
	else:
		ci.draw_texture(sp, pos)
	# 위: 제목판과 교류 기회
	var tp := Ui.kit("title_plate")
	if tp != null:
		var th := 380.0 * tp.get_height() / tp.get_width()
		ci.draw_texture_rect(tp, Rect2(40, 8, 380, th), false)
		Ui.text(ci, Ui.title_font, Vector2(40, 8 + th * 0.5 + 12), "교류", 34, Color("f4e4be"), HORIZONTAL_ALIGNMENT_CENTER, 380.0)
	var chance := "교류 기회  %d / %d" % [Bond.talks(), Bond.TALKS_MAX]
	Ui.text(ci, Ui.body_font, Vector2(1262, 78), chance, 26, Color.BLACK, HORIZONTAL_ALIGNMENT_RIGHT, 600.0)
	Ui.text(ci, Ui.body_font, Vector2(1260, 76), chance, 26, Color("ffd6dc"), HORIZONTAL_ALIGNMENT_RIGHT, 600.0)
	# 아래: 복도에서 몇 번째 초상화 앞인지, 조작 안내
	Ui.shade(ci, Rect2(0, 970, W, 110), 0.0, 0.75)
	for i in range(keys.size()):
		var dx := W * 0.5 + (i - (keys.size() - 1) * 0.5) * 30.0
		var r := 8.0 if i == sel else 5.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(dx, 1022 - r), Vector2(dx + r, 1022), Vector2(dx, 1022 + r), Vector2(dx - r, 1022)]), Color("f0d696") if i == sel else Color("96846e"))
	var story := Bond.pending_scene(keys[sel]) != ""
	Ui.text(ci, Ui.body_font, Vector2(1060, 1052), "← →  걷기      Enter  %s      Esc  돌아가기" % ("이야기 보기" if story else ("유대 최대" if Bond.lv(keys[sel]) >= Bond.MAX_LV else "이야기 나누기 (기회 1)")), 22, Color("ece2d2"), HORIZONTAL_ALIGNMENT_RIGHT, 800.0)
	if msg != "":
		ci.draw_rect(Rect2(0, 900, W, 80), Color(0.06, 0.03, 0.05, 0.88))
		ci.draw_rect(Rect2(0, 900, W, 2), Ui.GOLD)
		ci.draw_rect(Rect2(0, 978, W, 2), Ui.GOLD)
		Ui.text(ci, Ui.title_font, Vector2(0, 952), msg, 34, Ui.GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, W)


## 화면에서 i 번째 액자가 차지하는 자리 (마우스로 누르는 범위)
func frame_rect(i: int) -> Rect2:
	var fr := _part("frame")
	return Rect2(slot_x(i) - (cam - 960.0) - fr.get_width() * 0.5, FRAME_Y, fr.get_width(), fr.get_height() + 110.0)
