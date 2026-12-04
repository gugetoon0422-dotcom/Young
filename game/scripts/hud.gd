class_name Hud
extends Node2D
## 전투 UI. 도트 화면 위에 고해상도(1920×1080)로 그린다.

var show_keys := false       # 일시 정지 중에 조작 안내를 펼쳤는지
var world: World
var font: Font
var illust := {}   # 컷인에 쓰는 일러스트 (캐릭터 키 → 그림)


# 게이지 규칙(docs/UI_V2.md 4장): 칸으로 나누고, 맞으면 진짜 값이 먼저 내려가고 잔상이 한 박자 늦게 따라온다
const TRAIL_DELAY := 0.40    # 잔상이 움직이기 전에 기다리는 시간
const TRAIL_TIME := 0.45     # 잔상이 내려오는 시간(처음 빠르고 끝에 느리게)
const HEAL_TIME := 0.35      # 회복할 때 차오르는 시간
const FLASH := 0.12          # 잃은 부분이 하얗게 번쩍이는 시간
const HP_TOP := Color("ec5466")
const HP_BOT := Color("961222")
const HP_TRAIL := Color("f6e2a6")
const GAUGE_EMPTY := Color(0.078, 0.039, 0.055, 0.75)

var gauges := {}   # 게이지 이름 → 지금 보이는 값·잔상 상태
var dt := 0.0
var flow_t := 0.0  # 게이지 무늬가 흐른 시간(일시 정지 중엔 멈춘다)
var flows := {}


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _flow(name: String) -> Texture2D:
	if not flows.has(name):
		var path := "res://art/ui/kit/%s.png" % name
		flows[name] = load(path) if ResourceLoader.exists(path) else null
	return flows[name]


func _process(delta: float) -> void:
	dt = 0.0 if world != null and world.paused else delta
	flow_t += dt
	queue_redraw()


## 칸으로 나눈 게이지. id 마다 잔상 상태를 따로 기억한다. k 는 0~1
func _gauge(id: String, rect: Rect2, k: float, top: Color, bot: Color, trail_col: Color, segs := 10, framed := true, flow := "") -> void:
	k = clampf(k, 0.0, 1.0)
	if not gauges.has(id):
		gauges[id] = {"real": k, "show": k, "trail": k, "from": k, "wait": 0.0, "drop": -1.0, "flash": 0.0, "flash_to": k}
	var g: Dictionary = gauges[id]
	if k < g["real"] - 0.0005:  # 맞았다: 진짜 값은 바로 내려가고, 잔상은 그 자리에서 한 박자 기다린다
		g["trail"] = maxf(g["trail"], g["show"])
		g["from"] = g["trail"]
		g["wait"] = TRAIL_DELAY
		g["drop"] = -1.0
		g["flash"] = FLASH
		g["flash_to"] = g["show"]
		g["show"] = k
	elif k > g["show"] + 0.0005:  # 회복: 서서히 차오른다
		g["show"] = minf(k, g["show"] + dt / HEAL_TIME * maxf(0.1, k - g["show"] + 0.1))
	g["real"] = k
	if g["flash"] > 0.0:
		g["flash"] -= dt
	if g["trail"] > g["show"]:
		if g["wait"] > 0.0:
			g["wait"] -= dt
			if g["wait"] <= 0.0:
				g["drop"] = 0.0
				g["from"] = g["trail"]
		elif g["drop"] >= 0.0:
			g["drop"] += dt
			var u := clampf(g["drop"] / TRAIL_TIME, 0.0, 1.0)
			g["trail"] = lerpf(g["from"], g["show"], 1.0 - pow(1.0 - u, 3.0))
			if u >= 1.0:
				g["drop"] = -1.0
		else:
			g["drop"] = 0.0
			g["from"] = g["trail"]
	else:
		g["trail"] = g["show"]
	# 그리기
	if framed:
		draw_rect(rect.grow(4), Color(0.07, 0.03, 0.045, 0.92))
		draw_rect(rect.grow(4), Ui.GOLD, false, 2.0)
		for cx in [rect.position.x - 4.0, rect.end.x + 4.0]:  # 양 끝의 작은 마름모
			Ui.diamond(self, Vector2(cx, rect.position.y + rect.size.y * 0.5), 6.0, Ui.GOLD_HI)
	var gap := 3.0 if rect.size.y >= 8.0 else 2.0
	var sw := (rect.size.x - gap * (segs - 1)) / segs
	var ftex := _flow(flow) if flow != "" else null   # 채움 안에서 흐르는 무늬(없으면 단색)
	var tw := 2048.0 * rect.size.y / 72.0
	var head_x := -1.0
	for i in range(segs):
		var x := rect.position.x + i * (sw + gap)
		var a := float(i) / segs          # 이 칸이 맡은 구간
		var b := float(i + 1) / segs
		draw_rect(Rect2(x, rect.position.y, sw, rect.size.y), GAUGE_EMPTY)
		var tr := clampf((g["trail"] - a) / (b - a), 0.0, 1.0)
		if tr > 0.0:
			draw_rect(Rect2(x, rect.position.y, sw * tr, rect.size.y), trail_col)
		if g["flash"] > 0.0:
			var fl := clampf((g["flash_to"] - a) / (b - a), 0.0, 1.0)
			if fl > 0.0:
				draw_rect(Rect2(x, rect.position.y, sw * fl, rect.size.y), Color(1, 1, 1, g["flash"] / FLASH))
		var f := clampf((g["show"] - a) / (b - a), 0.0, 1.0)
		if f > 0.0:
			var r := Rect2(x, rect.position.y, sw * f, rect.size.y)
			var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
			if ftex != null:  # 무늬는 게이지 전체에서 이어지며 오른쪽으로 초당 64px 흐른다
				var u0 := (r.position.x - rect.position.x - flow_t * 64.0) / tw
				var u1 := (r.end.x - rect.position.x - flow_t * 64.0) / tw
				draw_polygon(pts, PackedColorArray([Color.WHITE, Color.WHITE, Color(0.72, 0.72, 0.72), Color(0.72, 0.72, 0.72)]), PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]), ftex)
			else:
				draw_polygon(pts, PackedColorArray([top, top, bot, bot]))
			draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.25)), Color(1, 1, 1, 0.22))
			head_x = r.end.x
	var head := _flow("bar_head")
	if head != null and head_x >= 0.0 and rect.size.y >= 16.0 and g["show"] > 0.0:  # 차오른 끝의 빛(큰 게이지만)
		var hs := rect.size.y * 3.0
		draw_texture_rect(head, Rect2(head_x - hs * 0.5, rect.position.y + rect.size.y * 0.5 - hs * 0.5, hs, hs), false, Color(1, 1, 1, 0.75 + 0.2 * sin(5.0 * flow_t)))


## 전투 UI 의 글자. 큰 글자는 명조, 작은 글자는 고딕. 도트 화면 위라 얇은 어두운 테두리로 읽히게 한다
func _text(pos: Vector2, text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	Ui.load_fonts()
	var f: Font = Ui.title_font if size >= 30 else Ui.bold_font
	if color == Color("ffd766") or color == Color("ffe45c"):
		color = Ui.GOLD_HI
	elif color == Color("ffe9a8"):
		color = Ui.GOLD
	draw_string_outline(f, pos, text, align, width, size, maxi(4, size / 7), Color(0.05, 0.02, 0.03, 0.9))
	draw_string(f, pos, text, align, width, size, color)


## 작은 판: 검붉은 바탕에 가는 금선. 전투 화면을 가리지 않게 장식은 선 하나뿐이다
func _chip(rect: Rect2, alpha := 0.84) -> void:
	draw_rect(rect, Color(0.07, 0.03, 0.045, alpha))
	draw_rect(rect, Color(Ui.GOLD_DIM, 0.9), false, 1.5)


func _bar(rect: Rect2, k: float, c1: Color, c2: Color) -> void:
	draw_rect(rect.grow(4), Color(0.07, 0.03, 0.045, 0.92))
	draw_rect(rect.grow(4), Ui.GOLD, false, 2.0)
	for cx in [rect.position.x - 4.0, rect.end.x + 4.0]:  # 양 끝의 작은 마름모
		Ui.diamond(self, Vector2(cx, rect.position.y + rect.size.y * 0.5), 6.0, Ui.GOLD_HI)
	draw_rect(rect, Color(0, 0, 0, 0.5))
	var fill := Rect2(rect.position, Vector2(rect.size.x * clampf(k, 0.0, 1.0), rect.size.y))
	draw_rect(fill, c1)
	draw_rect(Rect2(fill.position, Vector2(fill.size.x, fill.size.y * 0.35)), c2)


const IVORY := Color("f4ead6")
const WINE_EDGE := Color(0.3, 0.04, 0.07, 0.95)
const DARK_EDGE := Color(0.05, 0.02, 0.03, 0.9)
const RINGS := ["medallion_lily", "medallion_moon", "medallion_rose", "medallion_wing"]
var blade_bold: Font
var nations := {}


## 테두리 두른 글자. ew = 테두리 두께
func _out(f: Font, pos: Vector2, s: String, size: int, col: Color, edge := DARK_EDGE, ew := 2, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string_outline(f, pos, s, align, width, size, ew * 2, edge)
	draw_string(f, pos, s, align, width, size, col)


## 금장 틀을 두른 게이지: 칸·잔상·무늬를 먼저 그리고 틀을 얹는다. pos = 틀의 왼쪽 위, w = 틀의 폭
func _framed(id: String, pos: Vector2, w: float, k: float, top: Color, bot: Color, trail: Color, segs: int, flow: String) -> void:
	var inner: Array = Ui.kit_info["gauge_frame"]["inner"]
	_gauge(id, Rect2(pos.x + 30.0, pos.y + inner[0], w - 60.0, inner[1] - inner[0]), k, top, bot, trail, segs, false, flow)
	Ui.frame(self, "gauge_frame", Rect2(pos.x, pos.y, w, 56))


func _nation_col(key: String) -> Color:
	var n: Dictionary = nations.get(Chars.LIST[key].get("nation", ""), {})
	return Color(n["top"]) if not n.is_empty() else Color("3a1a22")


func _face(key: String) -> Texture2D:
	return Ui.face(key, illust.get(key), Chars.LIST[key]["face"]) if illust.has(key) and Chars.LIST[key].has("face") else null


## 원의 일부를 위(12시)에서 시계 방향으로 k 만큼 덮는 부채꼴
func _pie(c: Vector2, r: float, k: float, col: Color) -> void:
	if k <= 0.0:
		return
	if k >= 0.999:
		draw_circle(c, r, col)
		return
	var pts := PackedVector2Array([c])
	var n := maxi(3, int(40.0 * k))
	for i in range(n + 1):
		var a := -PI * 0.5 + TAU * k * i / n
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, col)


## 구슬 안에 아래에서 k 만큼 차오른 물. 위는 밝고 아래는 짙으며, 수면에 밝은 선이 살짝 출렁인다
func _orb_fill(c: Vector2, r: float, k: float, glow: float) -> void:
	if k <= 0.0:
		return
	var top := Color("f6c070").lerp(Color("fff0c8"), glow)
	var bot := Color("b8641e").lerp(Color("e6963c"), glow)
	var wave := sin(world.t * 2.4) * 1.5 if k < 0.999 else 0.0
	var level := c.y + r - 2.0 * r * minf(k, 1.0) + wave   # 수면의 높이
	var a0 := asin(clampf((level - c.y) / r, -1.0, 1.0))
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in range(33):
		var a := a0 + (PI - 2.0 * a0) * i / 32.0
		var pt := c + Vector2(cos(a), sin(a)) * r
		pts.append(pt)
		var col := top.lerp(bot, clampf((pt.y - (c.y - r)) / (2.0 * r), 0.0, 1.0))
		cols.append(col.lightened(0.12 * (1.0 - absf(pt.x - c.x) / r)))
	if pts.size() >= 3 and absf(pts[0].x - pts[32].x) > 1.0:
		draw_polygon(pts, cols)
		draw_circle(c + Vector2(0, r * 0.25), r * 0.45, Color(1.0, 0.9, 0.7, 0.10 if level < c.y + r * 0.2 else 0.0))  # 구슬 가운데의 둥근 빛
		if k < 0.999:
			var x0 := pts[32].x + 1.0
			var x1 := pts[0].x - 1.0
			draw_line(Vector2(x0, level), Vector2(x1, level), Color(1.0, 0.906, 0.69, 0.35), 6.0)
			draw_line(Vector2(x0, level), Vector2(x1, level), Color("ffe7b0"), 2.0)


## 전투 화면의 표시(2차 디자인, docs/UI_V2.md 3장). 장식은 위쪽 띠에만 모은다
func _draw_v2() -> void:
	Ui.load_fonts()
	if blade_bold == null:
		blade_bold = load("res://fonts/DNFForgedBlade-Bold.otf")
		nations = JSON.parse_string(FileAccess.get_file_as_string("res://art/ui/nations.json"))
		Ui.frame(self, "", Rect2())  # 부품 값(kit.json)을 읽어 둔다
	var p := world.player
	var tf := Ui.title_font
	var bf := Ui.bold_font
	# ── 왼쪽 위: 조종 귀족 ──
	Ui.medallion(self, "portrait_ring_big", Rect2(18, 12, 156, 156), _nation_col(p.key), _face(p.key))
	_out(tf, Vector2(176, 52), p.cdef["name"], 32, IVORY, DARK_EDGE, 3)
	var nw := tf.get_string_size(p.cdef["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	_out(tf, Vector2(176 + nw + 14.0, 52), "Lv.%d" % int(Save.data["chars"].get(p.key, {}).get("lv", 1)), 20, Ui.GOLD_HI, DARK_EDGE, 2)
	_framed("hp_" + p.key, Vector2(168, 50), 400.0, p.hp / p.max_hp, HP_TOP, HP_BOT, HP_TRAIL, 10, "flow_crimson")
	var keys := ["K", "L"]
	var icons := ["icon_atk", "icon_tempo"]
	for i in range(2):
		var r := Rect2(176 + i * 88, 104, 78, 78)
		var c := r.get_center()
		var cd: float = p.skill_cds[i]
		var total: float = Anims.MOVES[p.cdef["skills"][i]]["cd"] * world.skill_cd_mult()
		Ui.medallion(self, "medallion_plain", r, Color("4a0c14"), Ui.kit(icons[i]), 0.58, Color.WHITE if cd <= 0.0 else Color(0.8, 0.8, 0.8))
		if cd > 0.0:
			_pie(c, 35.0, clampf(cd / total, 0.0, 1.0), Color(0, 0, 0, 0.63))
			_out(tf, Vector2(r.position.x, c.y + 7.0), ("%.1f" % cd) if cd < 10.0 else str(ceili(cd)), 20, IVORY, DARK_EDGE, 2, HORIZONTAL_ALIGNMENT_CENTER, 78)
		_out(tf, Vector2(r.position.x, r.end.y + 2.0), keys[i], 20, Ui.GOLD_HI, DARK_EDGE, 3, HORIZONTAL_ALIGNMENT_CENTER, 78)
	# 오의 구슬
	var full := p.ult >= 100.0
	var oc := Vector2(356 + 56, 90 + 56)
	var orad := 66.7 * 0.56 - 1.0
	draw_circle(oc, orad, Color(0.227, 0.039, 0.071, 0.55))
	_orb_fill(oc, orad, clampf(p.ult / 100.0, 0.0, 1.0), 0.5 + 0.5 * sin(world.t * 3.0) if full else 0.0)
	draw_set_transform(oc + Vector2(-orad * 0.3, -orad * 0.45), -0.5, Vector2(1.0, 0.5))  # 유리알의 작은 하이라이트
	draw_circle(Vector2.ZERO, orad * 0.32, Color(1, 1, 1, 0.18))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Ui.medallion(self, "orb_frame", Rect2(356, 90, 112, 112), Color(0, 0, 0, 0))
	_out(tf, Vector2(356, 155), "O", 24, IVORY if full else Color(IVORY, 0.75), DARK_EDGE, 3, HORIZONTAL_ALIGNMENT_CENTER, 112)
	_out(bf, Vector2(312, 222), p.cdef["ult_name"], 17, Ui.GOLD_HI if full else Color(Ui.GOLD, 0.8), DARK_EDGE, 2, HORIZONTAL_ALIGNMENT_CENTER, 200)
	# ── 대기 귀족, 오토, 버프: 둥근 테두리를 가로로 ──
	var slot := 0
	var sx := 22.0
	var sy := 236.0
	for i in range(world.party.size()):
		var m: Player = world.party[i]
		if m == p:
			continue
		var out := m.bench_t > 0.0 or m.hp <= 0.0
		var dim := Color(0.55, 0.55, 0.55) if out else Color.WHITE
		Ui.medallion(self, RINGS[slot % RINGS.size()], Rect2(sx, sy, 96, 96), _nation_col(m.key), _face(m.key), 1.0, dim)
		_out(tf, Vector2(sx + 2.0, sy + 24.0), str(i + 1), 24, Ui.GOLD_HI, DARK_EDGE, 3)
		_gauge("hp_" + m.key, Rect2(sx + 13.0, sy + 100.0, 70, 7), m.hp / m.max_hp, HP_TOP, HP_BOT, HP_TRAIL, 5, false, "flow_crimson")
		draw_rect(Rect2(sx + 13.0, sy + 109.0, 70.0 * clampf(m.ult / 100.0, 0.0, 1.0), 3), Color("ffb400"))
		var note := "휴식 %d초" % ceili(m.bench_t) if m.bench_t > 0.0 else ("마무리" if m.mode == "assist" else "대기")
		_out(bf, Vector2(sx - 12.0, sy + 132.0), note, 17, Color("ff9a9a") if out else IVORY, DARK_EDGE, 2, HORIZONTAL_ALIGNMENT_CENTER, 120)
		sx += 110.0
		slot += 1
	var a := world.auto
	if a != null:
		Ui.medallion(self, RINGS[slot % RINGS.size()], Rect2(sx, sy, 96, 96), _nation_col(a.key), _face(a.key), 1.0, Color.WHITE if a.alive() else Color(0.45, 0.45, 0.45))
		if Ui.kit("icon_role_auto") != null:
			draw_texture_rect(Ui.kit("icon_role_auto"), Rect2(sx - 4.0, sy - 2.0, 36, 36), false)
		_gauge("hp_auto", Rect2(sx + 13.0, sy + 100.0, 70, 7), a.hp / a.max_hp, HP_TOP, HP_BOT, HP_TRAIL, 5, false, "flow_crimson")
		_out(bf, Vector2(sx - 12.0, sy + 132.0), "오토" if a.alive() else "쓰러짐", 17, IVORY if a.alive() else Color("ff9a9a"), DARK_EDGE, 2, HORIZONTAL_ALIGNMENT_CENTER, 120)
		sx += 110.0
		slot += 1
	if world.roster["buff"] != "":
		var bk: String = world.roster["buff"]
		Ui.medallion(self, RINGS[slot % RINGS.size()], Rect2(sx, sy, 96, 96), _nation_col(bk), _face(bk))
		if Ui.kit("icon_role_buff") != null:
			draw_texture_rect(Ui.kit("icon_role_buff"), Rect2(sx - 4.0, sy - 2.0, 36, 36), false)
		var bt: String = Chars.LIST[bk]["buff_text"]
		_out(bf, Vector2(sx - 32.0, sy + 132.0), bt, Ui.fit(bf, bt, 17, 156.0, 12), Ui.GOLD_HI, DARK_EDGE, 2, HORIZONTAL_ALIGNMENT_CENTER, 160)
	if world.party.size() > 1:
		Ui.diamond(self, Vector2(30, sy + 152.0), 5.0, Ui.GOLD_HI)
		if world.tag_cd > 0.0:
			_out(tf, Vector2(44, sy + 160.0), "I  교대 대기 %d초" % ceili(world.tag_cd), 20, Color(IVORY, 0.8), DARK_EDGE, 2)
			draw_rect(Rect2(44, sy + 168.0, 200, 5), Color(0, 0, 0, 0.5))
			draw_rect(Rect2(44, sy + 168.0, 200.0 * clampf(1.0 - world.tag_cd / world.tag_max, 0.0, 1.0), 5), Ui.GOLD_HI)
		else:
			_out(tf, Vector2(44, sy + 160.0), "I  교대 가능", 20, Ui.GOLD_HI, DARK_EDGE, 2)
	# ── 위 가운데: 스테이지와 성문 ──
	var title := "%s  %s" % [world.stage_id, world.stage["name"]]
	var wave := "제 %d 파 / %d" % [mini(world.wave_i + 1, world.wave_count), world.wave_count]
	var tw := tf.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var ww := tf.get_string_size(wave, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var tx := 980.0 - (tw + 18.0 + ww) * 0.5 + 30.0
	if Ui.kit("emblem_compass") != null:
		draw_texture_rect(Ui.kit("emblem_compass"), Rect2(tx - 104.0, 16, 150 * 0.62, 83 * 0.62), false)
	_out(tf, Vector2(tx, 52), title, 30, Ui.GOLD_HI, WINE_EDGE, 3)
	_out(tf, Vector2(tx + tw + 18.0, 52), wave, 22, IVORY, WINE_EDGE, 3)
	var gk: float = world.gate_hp / world.gate_max
	if Ui.kit("icon_defense") != null:
		draw_texture_rect(Ui.kit("icon_defense"), Rect2(650, 54, 52, 52), false)
	_framed("gate", Vector2(700, 52), 560.0, gk, Color("ff6a4a") if gk < 0.3 else Color("f2d27a"), Color("a81e1e") if gk < 0.3 else Color("a8782a"), Color("e6963c"), 10, "flow_crimson" if gk < 0.3 else "flow_gold")
	var bs: Enemy = world.boss()
	if bs != null:  # 보스의 체력
		_framed("boss", Vector2(560, 104), 800.0, bs.hp / bs.max_hp, Color("c98cf0"), Ui.RIFT.darkened(0.25), Color("f4efe2"), 20, "flow_rift")
		_out(tf, Vector2(560, 172), bs.def["name"], 22, IVORY, DARK_EDGE, 3, HORIZONTAL_ALIGNMENT_CENTER, 800.0)
	# ── 오른쪽 위: 남은 적, 콤보, 연계 ──
	Ui.frame(self, "btn_dark", Rect2(1670, 22, 220, 64))
	_out(tf, Vector2(1670, 64), "남은 적  %d" % world.remaining(), 26, IVORY, DARK_EDGE, 2, HORIZONTAL_ALIGNMENT_CENTER, 220)
	if world.combo >= 2:
		_out(blade_bold, Vector2(1460, 290), str(world.combo), 110, Ui.GOLD_HI, WINE_EDGE, 5, HORIZONTAL_ALIGNMENT_RIGHT, 400)
		_out(tf, Vector2(1460, 336), "HIT", 40, IVORY, WINE_EDGE, 5, HORIZONTAL_ALIGNMENT_RIGHT, 400)
	if world.chain_t > 0.0:
		_out(tf, Vector2(1260, 384), "연계 교대  공격력 +25%%  %.1f" % world.chain_t, 26, Color("ffc2ee"), DARK_EDGE, 3, HORIZONTAL_ALIGNMENT_RIGHT, 600)
	# ── 아래: 조작 안내 ──
	Ui.shade(self, Rect2(0, 1010, 1920, 70), 0.0, 0.67)
	var helps := [["A/D", "이동"], ["Space", "점프"], ["J", "공격"], ["W+J", "띄우기"], ["K·L", "기술"], ["O", "오의"], ["Shift", "대시"], ["I", "교대"], ["Esc", "일시 정지"]]
	var hx := 40.0
	var kb := StyleBoxFlat.new()
	kb.bg_color = Color(0.29, 0.05, 0.08, 0.7)
	kb.border_color = Ui.GOLD
	kb.set_border_width_all(1)
	kb.set_corner_radius_all(6)
	for h in helps:
		var kw: float = bf.get_string_size(h[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 22.0
		draw_style_box(kb, Rect2(hx, 1034, kw, 30))
		draw_string(bf, Vector2(hx, 1056), h[0], HORIZONTAL_ALIGNMENT_CENTER, kw, 18, Ui.GOLD_HI)
		_out(Ui.body_font, Vector2(hx + kw + 8.0, 1056), h[1], 19, IVORY, DARK_EDGE, 1)
		hx += kw + 8.0 + Ui.body_font.get_string_size(h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 26.0


func _draw() -> void:
	if world == null or world.player == null:
		return
	if world.phase == "cards" and not world.paused:  # 가호 카드를 고르는 동안은 전투 표시를 치운다
		return
	_draw_v2()
	# 알림 띠
	if world.banner_t > 0.0:
		var al := minf(1.0, world.banner_t * 3.0)
		var ca := Color(0.05, 0.02, 0.03, 0.0)
		var cb := Color(0.3, 0.05, 0.08, 0.82 * al)
		draw_polygon(PackedVector2Array([Vector2(0, 400), Vector2(1920, 400), Vector2(1920, 550), Vector2(0, 550)]), PackedColorArray([cb, cb, cb, cb]))
		draw_polygon(PackedVector2Array([Vector2(0, 400), Vector2(500, 400), Vector2(500, 550), Vector2(0, 550)]), PackedColorArray([Color(0.05, 0.02, 0.03, 0.8 * al), ca, ca, Color(0.05, 0.02, 0.03, 0.8 * al)]))
		draw_polygon(PackedVector2Array([Vector2(1420, 400), Vector2(1920, 400), Vector2(1920, 550), Vector2(1420, 550)]), PackedColorArray([ca, Color(0.05, 0.02, 0.03, 0.8 * al), Color(0.05, 0.02, 0.03, 0.8 * al), ca]))
		for ly in [400.0, 406.0, 544.0, 550.0]:
			draw_line(Vector2(0, ly), Vector2(1920, ly), Color(Ui.GOLD, al * (1.0 if ly == 400.0 or ly == 550.0 else 0.5)), 2.0 if ly == 400.0 or ly == 550.0 else 1.0)
		var dv := Ui.kit("divider_simple")
		if not Ui.frame(self, "divider_simple", Rect2(660, 513, 600, 52), Color(1, 1, 1, al)) and dv != null:
			draw_texture_rect(dv, Rect2(660, 520, 600, 38), false, Color(1, 1, 1, al))
		_text(Vector2(0, 500), world.banner, 78, Color(Ui.GOLD_HI, al), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	if world.phase == "win":
		var rw: Dictionary = world.rewards
		if not rw.is_empty():
			draw_rect(Rect2(580, 596, 760, 240), Color(0.07, 0.03, 0.045, 0.9))
			if not Ui.frame(self, "panel_frame", Rect2(520, 556, 880, 320)):
				draw_rect(Rect2(560, 580, 800, 270), Ui.GOLD, false, 3.0)
			_text(Vector2(560, 634), "보상" + ("  (첫 방어 1.5배)" if rw["first"] else ""), 30, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_CENTER, 800.0)
			var rl := "귀족 전원  경험치 +%d · 유대 +%d      금화 +%d      교류 기회 +1" % [rw["exp"], rw.get("bond", 0), rw["gold"]]
			_text(Vector2(560, 686), rl, Ui.fit(font, rl, 24, 660.0), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 800.0)
			if rw.get("join", []).size() > 0:
				_text(Vector2(0, 560), "새 동료 합류:  " + "  ·  ".join(rw["join"]), 40, Color("9be37a"), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
			if rw.get("item", "") != "":
				_text(Vector2(560, 728), "장비 획득:  " + rw["item"], 30, Color("ffd766"), HORIZONTAL_ALIGNMENT_CENTER, 800.0)
			var ups: Array = rw["ups"]
			if ups.size() > 0:
				_text(Vector2(560, 768), "레벨 업!", 28, Color("9be37a"), HORIZONTAL_ALIGNMENT_CENTER, 800.0)
				_text(Vector2(560, 796), "   ".join(ups), 20, Color("9be37a"), HORIZONTAL_ALIGNMENT_CENTER, 800.0)
			if ups.size() > 0:
				_text(Vector2(560, 830), "저택의 귀족 관리에서 포인트를 나눌 수 있습니다", 24, Color(0.85, 0.83, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 800.0)
		_text(Vector2(0, 910), "Enter  스테이지 선택      H  저택으로 복귀", 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	elif world.phase == "lose":
		_text(Vector2(0, 640), "Enter  다시 도전      Esc  스테이지 선택      H  저택으로 복귀", 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	if world.tip_t > 0.0 and world.phase == "fight" and not world.paused:  # 전투 도움말
		var al := clampf(minf(world.tip_t, 7.0 - world.tip_t) * 3.0, 0.0, 1.0)
		draw_rect(Rect2(260, 930, 1400, 78), Color(0.07, 0.03, 0.045, 0.9 * al))
		draw_rect(Rect2(260, 930, 1400, 78), Color(Ui.GOLD, al), false, 2.0)
		Ui.diamond(self, Vector2(260, 969), 8.0, Color(Ui.GOLD_HI, al))
		Ui.diamond(self, Vector2(1660, 969), 8.0, Color(Ui.GOLD_HI, al))
		draw_multiline_string(Ui.bold_font, Vector2(292, 962), world.tip, HORIZONTAL_ALIGNMENT_LEFT, 1340.0, 24, 2, Color(Ui.TEXT, al))
	if world.paused and show_keys:  # 일시 정지 중의 조작 안내
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0.05, 0.02, 0.03, 0.94))
		_text(Vector2(0, 150), "조작 안내", 72, Color("ffd766"), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
		for i in range(Opt.KEYS.size()):
			_text(Vector2(460, 250.0 + i * 62.0), Opt.KEYS[i][0], 34, Color.WHITE)
			_text(Vector2(460, 250.0 + i * 62.0), Opt.KEYS[i][1], 34, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_RIGHT, 1000.0)
		_text(Vector2(0, 1000), "C 또는 Esc  닫기", 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	elif world.paused:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0.05, 0.02, 0.03, 0.82))
		if Ui.frame(self, "title_plate", Rect2(690, 250, 540, 111)):
			Ui.text(self, Ui.title_font, Vector2(690, 320), "일시 정지", 40, Ui.GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER, 540.0)
		else:
			_text(Vector2(0, 330), "일시 정지", 96, Color("ffd766"), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
		var rows := [["Esc · Enter", "계속"], ["R", "이 스테이지 다시 시작"], ["Q", "스테이지 선택으로"], ["H", "저택으로 복귀"], ["C", "조작 안내"], ["O", "설정"]]
		for i in range(rows.size()):
			var br := Rect2(700, 400.0 + i * 82.0, 520, 67)
			if not Ui.frame(self, "button", br):
				_chip(br)
			Ui.text(self, Ui.bold_font, Vector2(br.position.x + 70.0, br.position.y + 43.0), rows[i][0], 22, Ui.GOLD)
			Ui.text(self, Ui.title_font, Vector2(br.position.x, br.position.y + 45.0), rows[i][1], 28, Ui.TEXT, HORIZONTAL_ALIGNMENT_CENTER, br.size.x + 90.0)
	if not world.cutin.is_empty():
		_cutin()


## 오의 컷인: 화면이 어두워지고, 기울어진 띠에 일러스트 얼굴과 오의 이름이 지나간다
func _cutin() -> void:
	var ci: Dictionary = world.cutin
	var c: Player = ci["p"]
	var k: float = ci["t"] / ci["dur"]
	var inn := 1.0 - pow(1.0 - minf(1.0, k * 3.5), 3.0)
	var out := clampf((k - 0.86) / 0.14, 0.0, 1.0)
	var al := 1.0 - out
	var mc := Color(c.cdef["main"])
	var sc := Color(c.cdef["sub"])
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.04, 0.02, 0.12, 0.74 * al))
	draw_set_transform(Vector2(960, 540), -0.07, Vector2.ONE)
	var h := 190.0 * inn
	draw_polygon(PackedVector2Array([Vector2(-1100, -h), Vector2(1100, -h), Vector2(1100, h), Vector2(-1100, h)]),
		PackedColorArray([Color(mc, al), Color(Color.WHITE, al), Color(Color.WHITE, al), Color(sc, al)]))
	draw_rect(Rect2(-1100, -h - 12.0, 2200, 8), Color(1, 1, 1, al))
	draw_rect(Rect2(-1100, h + 4.0, 2200, 8), Color(1, 1, 1, al))
	# 속도선
	for i in range(22):
		var ly := -h + fmod(i * 37.0, maxf(1.0, h * 2.0))
		var lx := fmod(i * 331.0 - ci["t"] * 5200.0 * (0.5 + fmod(i * 0.37, 1.0)), 2600.0)
		if lx < 0.0:
			lx += 2600.0
		draw_rect(Rect2(lx - 1300.0, ly, 160.0 + fmod(i * 53.0, 240.0), 3.0 + fmod(i * 7.0, 5.0)), Color(1, 1, 1, 0.5 * al))
	# 일러스트 얼굴: 띠 높이만큼만 잘라서 보여 준다
	if illust.has(c.key) and c.cdef.has("face") and h > 4.0:
		var f: Array = c.cdef["face"]
		var zoom := 1.7                       # 화면 1픽셀 = 원본 1/zoom 픽셀
		var cx := -1300.0 + inn * 760.0 + k * 60.0
		var src := Rect2(f[0] - 300.0 / zoom, f[1] - h / zoom + 20.0, 600.0 / zoom, h * 2.0 / zoom)
		draw_texture_rect_region(illust[c.key], Rect2(cx - 300.0, -h, 600.0, h * 2.0), src, Color(1, 1, 1, al))
	var tx := 1500.0 - inn * 1100.0 - k * 50.0
	draw_string_outline(font, Vector2(tx - 500.0, 34.0), c.cdef["ult_name"], HORIZONTAL_ALIGNMENT_CENTER, 1000.0, 150, 26, Color(0.16, 0.04, 0.24, al))
	draw_string(font, Vector2(tx - 500.0, 34.0), c.cdef["ult_name"], HORIZONTAL_ALIGNMENT_CENTER, 1000.0, 150, Color(1, 1, 1, al))
	draw_string_outline(font, Vector2(tx - 500.0, 100.0), "%s  —  %s" % [c.cdef["ult_sub"], c.cdef["name"]], HORIZONTAL_ALIGNMENT_CENTER, 1000.0, 36, 10, Color(0.16, 0.04, 0.24, al))
	draw_string(font, Vector2(tx - 500.0, 100.0), "%s  —  %s" % [c.cdef["ult_sub"], c.cdef["name"]], HORIZONTAL_ALIGNMENT_CENTER, 1000.0, 36, Color(1, 1, 1, al))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
