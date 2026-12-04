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


func _draw() -> void:
	if world == null or world.player == null:
		return
	if world.phase == "cards" and not world.paused:  # 가호 카드를 고르는 동안은 전투 표시를 치운다
		return
	var p := world.player
	var pc := Color(p.cdef["main"])
	# 좌상단: 조종 중인 귀족
	_text(Vector2(40, 62), p.cdef["name"], 34, Color.WHITE)
	_gauge("hp_" + p.key, Rect2(40, 78, 420, 22), p.hp / p.max_hp, HP_TOP, HP_BOT, HP_TRAIL, 10, true, "flow_crimson")
	# 오의 게이지와 스킬
	var full := p.ult >= 100.0
	_bar(Rect2(40, 112, 300, 12), p.ult / 100.0, Color("ffb400"), Color.WHITE if full and int(world.t * 6.0) % 2 == 0 else Color("ffe45c"))
	_text(Vector2(352, 126), "[O] %s" % p.cdef["ult_name"] if full else "오의", 20, Color("ffe45c") if full else Color(0.8, 0.78, 0.95))
	var keys := ["K", "L"]
	for i in range(2):
		var x := 40.0 + i * 218.0
		var cd: float = p.skill_cds[i]
		var total: float = Anims.MOVES[p.cdef["skills"][i]]["cd"] * world.skill_cd_mult()
		_chip(Rect2(x, 136, 210, 36))
		draw_rect(Rect2(x, 136, 210.0 * (1.0 - clampf(cd / total, 0.0, 1.0)), 36), Color(pc, 0.5) if cd <= 0.0 else Color(0.4, 0.4, 0.5, 0.5))
		var sn := "[%s] %s" % [keys[i], p.cdef["skill_names"][i]]
		var ss := Ui.fit(font, sn, 18, 154.0 if cd > 0.0 else 186.0)
		_text(Vector2(x + 12, 154.0 + ss * 0.36), sn, ss, Color.WHITE if cd <= 0.0 else Color(0.7, 0.7, 0.75))
		if cd > 0.0:
			_text(Vector2(x, 160), "%d" % ceili(cd), 18, Color("ffd766"), HORIZONTAL_ALIGNMENT_RIGHT, 198.0)
	# 대기 인원 (숫자 키로 지명 교대)
	var y := 186.0
	for i in range(world.party.size()):
		var m: Player = world.party[i]
		if m == p:
			continue
		var mc := Color(m.cdef["main"])
		var out := m.bench_t > 0.0 or m.hp <= 0.0
		var busy := m.mode == "assist"
		_chip(Rect2(40, y, 330, 46))
		draw_rect(Rect2(40, y, 6, 46), mc if not out else Color(0.4, 0.4, 0.45))
		_text(Vector2(58, y + 22), "[%d] %s" % [i + 1, m.cdef["name"]], 22, Color.WHITE if not out else Color(0.6, 0.6, 0.65))
		var note := "회복 중 %d초" % ceili(m.bench_t) if m.bench_t > 0.0 else ("마무리 일격" if busy else "대기")
		_text(Vector2(40, y + 22), note, 18, Color("ff8a8a") if out else Color(0.8, 0.78, 0.95), HORIZONTAL_ALIGNMENT_RIGHT, 318.0)
		_gauge("hp_" + m.key, Rect2(58, y + 30, 300, 8), m.hp / m.max_hp, HP_TOP, HP_BOT, HP_TRAIL, 10, false, "flow_crimson")
		draw_rect(Rect2(58, y + 40, 300.0 * clampf(m.ult / 100.0, 0.0, 1.0), 3), Color("ffb400"))
		y += 54.0
	# 교대 대기
	if world.tag_cd > 0.0:
		draw_rect(Rect2(40, y, 330, 10), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(40, y, 330.0 * clampf(1.0 - world.tag_cd / world.tag_max, 0.0, 1.0), 10), Color("ffd766"))
		_text(Vector2(380, y + 12), "교대 대기 %d초" % ceili(world.tag_cd), 20, Color("ffd766"))
	else:
		_text(Vector2(40, y + 16), "[I] 교대 가능", 20, Color("ffd766"))
	y += 34.0
	# 오토와 버프
	var a := world.auto
	if a != null:  # 오토 자리가 비어 있으면 그리지 않는다
		var ac := Color(a.cdef["main"])
		_chip(Rect2(40, y, 330, 46))
		draw_rect(Rect2(40, y, 6, 46), ac)
		_text(Vector2(58, y + 22), "오토  " + a.cdef["name"], 22, Color.WHITE)
		if not a.alive():
			_text(Vector2(40, y + 22), "쓰러짐", 18, Color("ff8a8a"), HORIZONTAL_ALIGNMENT_RIGHT, 318.0)
		_gauge("hp_auto", Rect2(58, y + 30, 300, 8), a.hp / a.max_hp, HP_TOP, HP_BOT, HP_TRAIL, 10, false, "flow_crimson")
		y += 54.0
	if world.roster["buff"] != "":  # 버프 자리가 비어 있으면 그리지 않는다
		var b: Dictionary = Chars.LIST[world.roster["buff"]]
		_chip(Rect2(40, y, 330, 46))
		draw_rect(Rect2(40, y, 6, 46), Color(b["main"]))
		_text(Vector2(58, y + 22), "버프  " + b["name"], 22, Color.WHITE)
		_text(Vector2(58, y + 42), b["buff_text"], 18, Color("ffe9a8"))
	# 상단 중앙: 스테이지와 성문
	_text(Vector2(0, 58), "%s  %s   —   제 %d 파 / %d" % [world.stage_id, world.stage["name"], mini(world.wave_i + 1, world.wave_count), world.wave_count], 30, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	var gk: float = world.gate_hp / world.gate_max
	_gauge("gate", Rect2(660, 78, 600, 22), gk, Color("ff6a4a") if gk < 0.3 else Color("f2d27a"), Color("a81e1e") if gk < 0.3 else Color("a8782a"), Color("e6963c"), 10, true, "flow_crimson" if gk < 0.3 else "flow_gold")
	_text(Vector2(0, 97), "성문", 20, Ui.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 640.0)
	var bs: Enemy = world.boss()
	if bs != null:  # 보스의 체력
		_gauge("boss", Rect2(564, 130, 792, 22), bs.hp / bs.max_hp, Color("c98cf0"), Ui.RIFT.darkened(0.25), Color("f4efe2"), 20, true, "flow_rift")
		_text(Vector2(560, 150), bs.def["name"], 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 800.0)
	# 우상단: 남은 적, 콤보, 연계 버프
	_text(Vector2(0, 62), "남은 적  %d" % world.remaining(), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 1880.0)
	if world.combo >= 2:
		_text(Vector2(0, 300), "%d HIT" % world.combo, 96, Color("ffe45c"), HORIZONTAL_ALIGNMENT_RIGHT, 1860.0)
	if world.chain_t > 0.0:
		_text(Vector2(0, 350), "연계 교대  공격력 +25%%  %.1f" % world.chain_t, 28, Color("ffc2ee"), HORIZONTAL_ALIGNMENT_RIGHT, 1860.0)
	# 조작 안내
	Ui.shade(self, Rect2(0, 1000, 1920, 80), 0.0, 0.7)
	_text(Vector2(40, 1050), "A/D 이동   Space 점프   J 공격   W+J 띄우기   K ·L 스킬   O 오의   Shift 대시   I 교대 (1·2·3 지명)   Esc 일시 정지", 24, Color(1, 1, 1, 0.85))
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
