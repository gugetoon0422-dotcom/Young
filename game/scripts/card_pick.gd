class_name CardPick
extends Node2D
## 가호 카드 고르기 화면. 전투가 멈추고 배경이 흐려진 위에, 빛기둥이 하나씩 내려와 카드가 된다.
## 색은 나라 색과 겹치지 않는 달빛 은색·상아색. 카드 틀·문양 그림이 art/ui/cards/ 에 있으면 그것을 쓰고, 없으면 임시 모양으로 그린다.

const CW := 330.0        # 카드 너비
const CH := 600.0        # 카드 높이(뾰족한 아래 끝까지)
const GAP := 110.0
const TOP := 190.0
const STAGGER := 0.14    # 카드가 하나씩 나타나는 간격

var world: World
var main
var tex := {}
var hover := -1
var light: Node2D            # 빛만 그리는 층: 더하기 섞기라 겹칠수록 밝아진다(빛기둥·달무리·먼지·반짝임)
var back: Node2D             # 카드 뒤 달무리 층
var veil_node: Node2D        # 화면을 어둡게 덮는 막(맨 뒤)
var soft: Texture2D          # 부드러운 둥근 빛(그림이 없을 때 쓰는 기본)
var motes: Array = []        # 떠오르는 빛 먼지 [x, y, 빠르기, 크기, 어긋남]


func _ready() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 256
	soft = gt
	light = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = m
	light.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	light.draw.connect(_draw_light)
	add_child(light)
	var vnode := Node2D.new()
	vnode.show_behind_parent = true
	vnode.draw.connect(func():
		if world != null and world.phase == "cards":
			var o := clampf(world.card_out / 0.6, 0.0, 1.0) if world.card_out >= 0.0 else 0.0
			vnode.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.03, 0.035, 0.05, 0.62 * clampf(world.card_t / 0.4, 0.0, 1.0) * (1.0 - o))))
	add_child(vnode)
	veil_node = vnode
	back = Node2D.new()
	back.material = m
	back.show_behind_parent = true
	back.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	back.draw.connect(_draw_back)
	add_child(back)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in range(46):
		motes.append([randf_range(120.0, 1800.0), randf_range(0.0, 1080.0), randf_range(14.0, 46.0), randf_range(5.0, 16.0), randf() * TAU])


func _process(_d: float) -> void:
	visible = world != null and world.phase == "cards"
	if visible:
		queue_redraw()
		light.queue_redraw()
		back.queue_redraw()
		veil_node.queue_redraw()


func card_x(i: int) -> float:
	var n := world.cards.size()
	return 960.0 - ((n - 1) * (CW + GAP)) * 0.5 + i * (CW + GAP)


func card_rect(i: int) -> Rect2:
	return Rect2(card_x(i) - CW * 0.5, TOP, CW, CH + 110.0)


func key(code: int) -> void:
	if not world.cards_ready():
		return
	var n := world.cards.size()
	if code == KEY_LEFT or code == KEY_A:
		world.card_sel = (world.card_sel + n - 1) % n
		Sfx.play("ui_move")
	elif code == KEY_RIGHT or code == KEY_D:
		world.card_sel = (world.card_sel + 1) % n
		Sfx.play("ui_move")
	elif code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE or code == KEY_J:
		world.pick_card(world.card_sel)
	elif code >= KEY_1 and code < KEY_1 + n:
		world.pick_card(code - KEY_1)


func mouse(pos: Vector2, left: bool) -> void:
	if not world.cards_ready():
		return
	for i in range(world.cards.size()):
		if card_rect(i).has_point(pos):
			if world.card_sel != i:
				world.card_sel = i
				Sfx.play("ui_move")
			if left:
				world.pick_card(i)


func _tex(name: String) -> Texture2D:
	if not tex.has(name):
		var path := "res://art/ui/cards/%s.png" % name
		tex[name] = ImageTexture.create_from_image(load(path).get_image()) if ResourceLoader.exists(path) else null
	return tex[name]


## 카드 모양: 위는 반듯하고 아래는 뾰족한 깃발 꼴
func _shape(cx: float, top: float, w: float, h: float) -> PackedVector2Array:
	var l := cx - w * 0.5
	var r := cx + w * 0.5
	return PackedVector2Array([Vector2(l + 14, top), Vector2(r - 14, top), Vector2(r, top + 14), Vector2(r, top + h - 96), Vector2(cx, top + h), Vector2(l, top + h - 96), Vector2(l, top + 14)])


func _draw() -> void:
	if world == null or world.phase != "cards":
		return
	Ui.load_fonts()
	var t := world.card_t
	var out := clampf(world.card_out / 0.6, 0.0, 1.0) if world.card_out >= 0.0 else 0.0
	var veil := clampf(t / 0.4, 0.0, 1.0) * (1.0 - out)
	# 가운데를 가로지르는 옅은 안개 띠
	var fog := Color(Cards.SILVER, 0.07 * veil)
	var none := Color(Cards.SILVER, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, 380), Vector2(1920, 380), Vector2(1920, 620), Vector2(0, 620)]), PackedColorArray([none, none, fog, fog]))
	draw_polygon(PackedVector2Array([Vector2(0, 620), Vector2(1920, 620), Vector2(1920, 860), Vector2(0, 860)]), PackedColorArray([fog, fog, none, none]))
	Ui.text(self, Ui.title_font, Vector2(0, 96), "가호를 고르십시오", 44, Color(Cards.IVORY, veil), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	Ui.text(self, Ui.body_font, Vector2(0, 134), "이 스테이지가 끝날 때까지 이어집니다", 22, Color(Cards.SILVER, 0.75 * veil), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	for i in range(world.cards.size()):
		_card(i, t - 0.12 - i * STAGGER, out)
	if world.cards_ready():
		Ui.text(self, Ui.bold_font, Vector2(0, 1040), "← →  고르기      Enter  결정      1 · 2 · 3  바로 고르기", 24, Color(Cards.IVORY, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)


func _card(i: int, lt: float, out: float) -> void:
	if lt <= 0.0:
		return
	var c: Dictionary = Cards.LIST[world.cards[i]]
	var cx := card_x(i)
	var on := i == world.card_sel and world.cards_ready()
	var chosen := world.card_out >= 0.0 and i == world.card_sel
	# 2. 카드: 빛 속에서 하얗게 나타나 제 색으로 가라앉는다
	var show := clampf((lt - 0.22) / 0.35, 0.0, 1.0)
	if show <= 0.0:
		return
	var white := clampf(1.0 - (lt - 0.3) / 0.55, 0.0, 1.0)
	var al := show * ((1.0 - out) if not chosen else 1.0 - maxf(0.0, out - 0.6) / 0.4)
	var lift := (-18.0 if on else 0.0) + (-30.0 * out if chosen else 40.0 * out) + (1.0 - show) * -24.0
	var top := TOP + lift
	var dim := 1.0 if on or chosen or not world.cards_ready() else 0.72
	var frame := _tex("frame")
	if frame != null:
		draw_texture_rect(frame, Rect2(cx - CW * 0.5, top, CW, CH), false, Color(dim, dim, dim, al))
	else:  # 임시 모양(그림이 오면 바뀐다)
		var body := _shape(cx, top, CW, CH)
		draw_polygon(body, PackedColorArray([Color(Cards.SLATE_HI, 0.96 * al), Color(Cards.SLATE_HI, 0.96 * al), Color(Cards.SLATE_HI, 0.96 * al), Color(Cards.SLATE, 0.96 * al), Color(Cards.SLATE, 0.96 * al), Color(Cards.SLATE, 0.96 * al), Color(Cards.SLATE_HI, 0.96 * al)]))
		var line := body.duplicate()
		line.append(body[0])
		draw_polyline(line, Color(Cards.SILVER, (1.0 if on or chosen else 0.6) * al), 3.0 if on or chosen else 2.0, true)
		var inner := _shape(cx, top + 12.0, CW - 24.0, CH - 30.0)
		inner.append(inner[0])
		draw_polyline(inner, Color(Cards.SILVER, 0.28 * al), 1.0, true)
		Ui.diamond(self, Vector2(cx, top + CH - 62.0), 16.0, Color(Cards.SILVER, 0.9 * al))
		Ui.diamond(self, Vector2(cx, top + CH - 62.0), 8.0, Color(Cards.SLATE, al))
	# 문양
	var icon := _tex(world.cards[i])
	if icon != null:
		draw_texture_rect(icon, Rect2(cx - 110.0, top + 70.0, 220.0, 220.0), false, Color(dim, dim, dim, al))
	else:
		draw_arc(Vector2(cx, top + 180.0), 92.0, 0.0, TAU, 64, Color(Cards.SILVER, 0.5 * al), 2.0, true)
		draw_arc(Vector2(cx, top + 180.0), 80.0, 0.0, TAU, 64, Color(Cards.SILVER, 0.2 * al), 1.0, true)
		Ui.diamond(self, Vector2(cx, top + 180.0), 34.0, Color(Cards.IVORY, 0.9 * al * dim))
		Ui.diamond(self, Vector2(cx, top + 180.0), 20.0, Color(Cards.SLATE, al))
		Ui.diamond(self, Vector2(cx, top + 180.0), 8.0, Color(Cards.SILVER, al * dim))
	# 글: 틀 안쪽 너비에 맞춘다
	var inner_w := CW - 70.0
	draw_string(Ui.title_font, Vector2(cx - inner_w * 0.5, top + 352.0), c["name"], HORIZONTAL_ALIGNMENT_CENTER, inner_w, Ui.fit(Ui.title_font, c["name"], 40, inner_w), Color(Cards.IVORY, al * dim))
	draw_line(Vector2(cx - 70.0, top + 376.0), Vector2(cx + 70.0, top + 376.0), Color(Cards.SILVER, 0.5 * al), 1.0)
	draw_multiline_string(Ui.body_font, Vector2(cx - inner_w * 0.5, top + 420.0), c["desc"], HORIZONTAL_ALIGNMENT_CENTER, inner_w, 23, 3, Color(Cards.SILVER, 0.95 * al * dim))
	Ui.text(self, Ui.bold_font, Vector2(cx - 60.0, top + CH + 50.0), str(i + 1), 24, Color(Cards.SILVER, (0.9 if on else 0.45) * al), HORIZONTAL_ALIGNMENT_CENTER, 120.0)
	if white > 0.0:  # 나타나는 순간의 흰 빛
		draw_colored_polygon(_shape(cx, top, CW, CH), Color(1, 1, 1, 0.9 * white * show))


## 카드 뒤의 달무리(더하기 섞기, 카드보다 먼저 그린다): 고른 카드는 크고 숨 쉬듯, 나머지는 옅게
func _draw_back() -> void:
	if world == null or world.phase != "cards":
		return
	var t := world.card_t
	var out := clampf(world.card_out / 0.6, 0.0, 1.0) if world.card_out >= 0.0 else 0.0
	var glow: Texture2D = _tex("glow") if _tex("glow") != null else soft
	for i in range(world.cards.size()):
		var lt := t - 0.12 - i * STAGGER
		var show := clampf((lt - 0.22) / 0.35, 0.0, 1.0)
		if show <= 0.0:
			continue
		var cx := card_x(i)
		var on := i == world.card_sel and world.cards_ready()
		var chosen := world.card_out >= 0.0 and i == world.card_sel
		var lift := (-18.0 if on else 0.0) + (-30.0 * out if chosen else 40.0 * out)
		var top := TOP + lift
		var al := show * ((1.0 - out) if not chosen else 1.0 - maxf(0.0, out - 0.6) / 0.4)
		var breath := 0.5 + 0.5 * sin(t * 2.4 + i * 1.3)
		var halo := (0.4 + 0.16 * breath) if on or chosen else 0.1
		back.draw_texture_rect(glow, Rect2(cx - CW * 1.15, top - 120.0, CW * 2.3, CH + 240.0), false, Color(Cards.SILVER, halo * al))


## 빛 층(더하기 섞기, 카드 위). 그림이 art/ui/cards/ 에 있으면 그것을(beam·glow·flare·<키>_glow), 없으면 부드러운 둥근 빛으로 그린다
func _draw_light() -> void:
	if world == null or world.phase != "cards":
		return
	var t := world.card_t
	var out := clampf(world.card_out / 0.6, 0.0, 1.0) if world.card_out >= 0.0 else 0.0
	var veil := clampf(t / 0.5, 0.0, 1.0) * (1.0 - out)
	var glow: Texture2D = _tex("glow") if _tex("glow") != null else soft
	var flare: Texture2D = _tex("flare") if _tex("flare") != null else soft
	var beam_tex := _tex("beam")
	# 떠오르는 빛 먼지: 느리게 오르며 깜박인다
	for m in motes:
		var y := fposmod(m[1] - t * m[2], 1120.0) - 20.0
		var x: float = m[0] + sin(t * 0.6 + m[4]) * 18.0
		var tw := 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 2.2 + m[4] * 3.0))
		var sz: float = m[3]
		light.draw_texture_rect(soft, Rect2(x - sz, y - sz, sz * 2.0, sz * 2.0), false, Color(Cards.SILVER, 0.5 * tw * veil))
	for i in range(world.cards.size()):
		var lt := t - 0.12 - i * STAGGER
		if lt <= 0.0:
			continue
		var cx := card_x(i)
		var on := i == world.card_sel and world.cards_ready()
		var chosen := world.card_out >= 0.0 and i == world.card_sel
		# 빛기둥: 위에서 떨어져 내려와 잠깐 빛나고 가라앉는다
		var fall := clampf(lt / 0.28, 0.0, 1.0)
		var beam := clampf(1.0 - (lt - 0.28) / 0.75, 0.0, 1.0)
		if beam > 0.0:
			var flick := 0.88 + 0.12 * sin(lt * 46.0 + i * 2.0)
			var bh := (TOP + CH + 260.0) * fall
			if beam_tex != null:
				light.draw_texture_rect(beam_tex, Rect2(cx - CW * 0.75, -40.0, CW * 1.5, bh), false, Color(1, 1, 1, 0.6 * beam * flick))
			else:
				for k in range(3):  # 넓고 옅은 빛 + 좁고 밝은 심
					var bw: float = CW * [1.5, 0.8, 0.34][k]
					light.draw_texture_rect(soft, Rect2(cx - bw * 0.5, -bh * 0.35, bw, bh * 1.6), false, Color(Cards.SILVER, [0.28, 0.45, 0.8][k] * beam * flick))
			light.draw_texture_rect(glow, Rect2(cx - 300.0, TOP + CH - 380.0 * fall, 600.0, 420.0), false, Color(Cards.SILVER, 0.4 * beam * fall))  # 바닥에 닿은 빛
		var show := clampf((lt - 0.22) / 0.35, 0.0, 1.0)
		if show <= 0.0:
			continue
		var lift := (-18.0 if on else 0.0) + (-30.0 * out if chosen else 40.0 * out)
		var top := TOP + lift
		var al := show * ((1.0 - out) if not chosen else 1.0 - maxf(0.0, out - 0.6) / 0.4)
		var breath := 0.5 + 0.5 * sin(t * 2.4 + i * 1.3)
		# 문양이 스스로 빛난다: 같은 문양을 조금 키워 빛으로 한 겹 더
		var ig2 := (0.21 + 0.14 * breath) if on or chosen else 0.06
		var eg := _tex(world.cards[i] + "_glow")
		if eg != null:  # 문양 선을 따라 아래에서 위로 천천히 올라오는 빛 (2.8초마다), 가로 띠 28개로 나눠 그린다
			var yc := 1.15 - 1.3 * fposmod(t / 2.8 + i * 0.31, 1.0)
			for k in range(28):
				var v := (k + 0.5) / 28.0
				var band := 0.45 + 0.9 * exp(-pow((v - yc) / 0.16, 2.0))
				light.draw_texture_rect_region(eg, Rect2(cx - 140.0, top + 40.0 + k * 10.0, 280.0, 10.0), Rect2(0.0, k * 20.0, 560.0, 20.0), Color(Cards.SILVER, ig2 * band * al))
			eg = null
		if eg != null:
			light.draw_texture_rect(eg, Rect2(cx - 140.0, top + 40.0, 280.0, 280.0), false, Color(Cards.SILVER, ig2 * al))
		if on or chosen:  # 카드 위를 맴도는 반짝임
			for k in range(7):
				var ph := t * (0.5 + k * 0.07) + k * 1.7
				var px := cx + sin(ph * 1.3 + k) * CW * 0.52
				var py := top + CH * (0.08 + 0.84 * fposmod(k * 0.37 - t * 0.05 * (1.0 + k * 0.2), 1.0))
				var tw := pow(0.5 + 0.5 * sin(t * 5.0 + k * 2.1), 3.0)
				var fs := 10.0 + 26.0 * tw
				light.draw_texture_rect(flare, Rect2(px - fs, py - fs, fs * 2.0, fs * 2.0), false, Color(1, 1, 1, 0.85 * tw * al))
		if chosen:  # 고른 순간 퍼지는 빛
			var burst := clampf(1.0 - world.card_out / 0.5, 0.0, 1.0)
			var bs := 500.0 + 900.0 * (1.0 - burst)
			light.draw_texture_rect(glow, Rect2(cx - bs * 0.5, top + CH * 0.4 - bs * 0.5, bs, bs), false, Color(1, 1, 1, 0.8 * burst))
