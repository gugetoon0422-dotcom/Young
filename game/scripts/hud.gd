class_name Hud
extends Node2D
## 전투 UI. 도트 화면 위에 고해상도(1920×1080)로 그린다.

var show_keys := false       # 일시 정지 중에 조작 안내를 펼쳤는지
var world: World
var font: Font
var illust := {}   # 컷인에 쓰는 일러스트 (캐릭터 키 → 그림)


func _process(_delta: float) -> void:
	queue_redraw()


func _text(pos: Vector2, text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string_outline(font, pos, text, align, width, size, maxi(6, size / 5), Color(0.1, 0.04, 0.18, 0.95))
	draw_string(font, pos, text, align, width, size, color)


func _bar(rect: Rect2, k: float, c1: Color, c2: Color) -> void:
	draw_rect(rect.grow(4), Color(0.1, 0.04, 0.18, 0.9))
	draw_rect(rect, Color(0, 0, 0, 0.5))
	var fill := Rect2(rect.position, Vector2(rect.size.x * clampf(k, 0.0, 1.0), rect.size.y))
	draw_rect(fill, c1)
	draw_rect(Rect2(fill.position, Vector2(fill.size.x, fill.size.y * 0.35)), c2)


func _draw() -> void:
	if world == null or world.player == null:
		return
	var p := world.player
	var pc := Color(p.cdef["main"])
	# 좌상단: 조종 중인 귀족
	_text(Vector2(40, 62), p.cdef["name"], 34, Color.WHITE)
	_bar(Rect2(40, 78, 420, 22), p.hp / p.max_hp, pc, pc.lightened(0.5))
	_text(Vector2(40, 96), "%d / %d" % [ceili(p.hp), int(p.max_hp)], 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 420.0)
	# 오의 게이지와 스킬
	var full := p.ult >= 100.0
	_bar(Rect2(40, 112, 300, 12), p.ult / 100.0, Color("ffb400"), Color.WHITE if full and int(world.t * 6.0) % 2 == 0 else Color("ffe45c"))
	_text(Vector2(352, 126), "[O] %s" % p.cdef["ult_name"] if full else "오의", 20, Color("ffe45c") if full else Color(0.8, 0.78, 0.95))
	var keys := ["K", "L"]
	for i in range(2):
		var x := 40.0 + i * 218.0
		var cd: float = p.skill_cds[i]
		var total: float = Anims.MOVES[p.cdef["skills"][i]]["cd"] * world.skill_cd_mult()
		draw_rect(Rect2(x, 136, 210, 36), Color(0.1, 0.04, 0.18, 0.86))
		draw_rect(Rect2(x, 136, 210.0 * (1.0 - clampf(cd / total, 0.0, 1.0)), 36), Color(pc, 0.5) if cd <= 0.0 else Color(0.4, 0.4, 0.5, 0.5))
		_text(Vector2(x + 8, 162), "[%s] %s" % [keys[i], p.cdef["skill_names"][i]], 20, Color.WHITE if cd <= 0.0 else Color(0.7, 0.7, 0.75))
		if cd > 0.0:
			_text(Vector2(x, 162), "%d" % ceili(cd), 20, Color("ffd766"), HORIZONTAL_ALIGNMENT_RIGHT, 202.0)
	# 대기 인원 (숫자 키로 지명 교대)
	var y := 186.0
	for i in range(world.party.size()):
		var m: Player = world.party[i]
		if m == p:
			continue
		var mc := Color(m.cdef["main"])
		var out := m.bench_t > 0.0 or m.hp <= 0.0
		var busy := m.mode == "assist"
		draw_rect(Rect2(40, y, 330, 46), Color(0.1, 0.04, 0.18, 0.82))
		draw_rect(Rect2(40, y, 6, 46), mc if not out else Color(0.4, 0.4, 0.45))
		_text(Vector2(58, y + 22), "[%d] %s" % [i + 1, m.cdef["name"]], 22, Color.WHITE if not out else Color(0.6, 0.6, 0.65))
		var note := "회복 중 %d초" % ceili(m.bench_t) if m.bench_t > 0.0 else ("마무리 일격" if busy else "대기")
		_text(Vector2(40, y + 22), note, 18, Color("ff8a8a") if out else Color(0.8, 0.78, 0.95), HORIZONTAL_ALIGNMENT_RIGHT, 318.0)
		draw_rect(Rect2(58, y + 30, 300, 8), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(58, y + 30, 300.0 * clampf(m.hp / m.max_hp, 0.0, 1.0), 8), mc)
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
		draw_rect(Rect2(40, y, 330, 46), Color(0.1, 0.04, 0.18, 0.82))
		draw_rect(Rect2(40, y, 6, 46), ac)
		_text(Vector2(58, y + 22), "오토  " + a.cdef["name"], 22, Color.WHITE)
		if not a.alive():
			_text(Vector2(40, y + 22), "쓰러짐", 18, Color("ff8a8a"), HORIZONTAL_ALIGNMENT_RIGHT, 318.0)
		draw_rect(Rect2(58, y + 30, 300, 8), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(58, y + 30, 300.0 * clampf(a.hp / a.max_hp, 0.0, 1.0), 8), ac)
		y += 54.0
	if world.roster["buff"] != "":  # 버프 자리가 비어 있으면 그리지 않는다
		var b: Dictionary = Chars.LIST[world.roster["buff"]]
		draw_rect(Rect2(40, y, 330, 46), Color(0.1, 0.04, 0.18, 0.82))
		draw_rect(Rect2(40, y, 6, 46), Color(b["main"]))
		_text(Vector2(58, y + 22), "버프  " + b["name"], 22, Color.WHITE)
		_text(Vector2(58, y + 42), b["buff_text"], 18, Color("ffe9a8"))
	# 상단 중앙: 스테이지와 성문
	_text(Vector2(0, 58), "%s  %s   —   제 %d 파 / %d" % [world.stage_id, world.stage["name"], mini(world.wave_i + 1, world.wave_count), world.wave_count], 30, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	var gk: float = world.gate_hp / world.gate_max
	_bar(Rect2(660, 78, 600, 22), gk, Color("ff3f5a") if gk < 0.3 else Color("3aa0ff"), Color("ffd0a0") if gk < 0.3 else Color("b8f0ff"))
	_text(Vector2(660, 96), "성문  %d / %d" % [ceili(world.gate_hp), int(world.gate_max)], 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 600.0)
	var bs: Enemy = world.boss()
	if bs != null:  # 보스의 체력
		draw_rect(Rect2(560, 126, 800, 30), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(564, 130, 792.0 * clampf(bs.hp / bs.max_hp, 0.0, 1.0), 22), Color("ff3fa4"))
		draw_rect(Rect2(560, 126, 800, 30), Color("ffd766"), false, 3.0)
		_text(Vector2(560, 150), bs.def["name"], 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 800.0)
	# 우상단: 남은 적, 콤보, 연계 버프
	_text(Vector2(0, 62), "남은 적  %d" % world.remaining(), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 1880.0)
	if world.combo >= 2:
		_text(Vector2(0, 300), "%d HIT" % world.combo, 96, Color("ffe45c"), HORIZONTAL_ALIGNMENT_RIGHT, 1860.0)
	if world.chain_t > 0.0:
		_text(Vector2(0, 350), "연계 교대  공격력 +25%%  %.1f" % world.chain_t, 28, Color("ffc2ee"), HORIZONTAL_ALIGNMENT_RIGHT, 1860.0)
	# 조작 안내
	_text(Vector2(40, 1050), "A/D 이동   Space 점프   J 공격   W+J 띄우기   K ·L 스킬   O 오의   Shift 대시   I 교대 (1·2·3 지명)   Esc 일시 정지", 24, Color(1, 1, 1, 0.85))
	# 알림 띠
	if world.banner_t > 0.0:
		var al := minf(1.0, world.banner_t * 3.0)
		draw_rect(Rect2(0, 400, 1920, 150), Color(0.1, 0.05, 0.22, 0.72 * al))
		draw_rect(Rect2(0, 400, 1920, 5), Color(1.0, 0.84, 0.4, al))
		draw_rect(Rect2(0, 545, 1920, 5), Color(1.0, 0.84, 0.4, al))
		_text(Vector2(0, 505), world.banner, 84, Color(1.0, 0.9, 0.55, al), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	if world.phase == "win":
		var rw: Dictionary = world.rewards
		if not rw.is_empty():
			draw_rect(Rect2(560, 580, 800, 270), Color(0.1, 0.05, 0.22, 0.86))
			draw_rect(Rect2(560, 580, 800, 270), Color("ffd766"), false, 4.0)
			_text(Vector2(560, 634), "보상" + ("  (첫 방어 1.5배)" if rw["first"] else ""), 30, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_CENTER, 800.0)
			_text(Vector2(560, 686), "귀족 전원  경험치 +%d · 유대 +%d      금화 +%d      교류 기회 +1" % [rw["exp"], rw.get("bond", 0), rw["gold"]], 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 800.0)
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
		draw_rect(Rect2(260, 930, 1400, 78), Color(0.08, 0.04, 0.2, 0.88 * al))
		draw_rect(Rect2(260, 930, 1400, 78), Color(1.0, 0.84, 0.4, al), false, 3.0)
		draw_rect(Rect2(260, 930, 10, 78), Color(1.0, 0.84, 0.4, al))
		draw_multiline_string(font, Vector2(292, 962), world.tip, HORIZONTAL_ALIGNMENT_LEFT, 1340.0, 24, 2, Color(1, 1, 1, al))
	if world.paused and show_keys:  # 일시 정지 중의 조작 안내
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0.04, 0.02, 0.12, 0.92))
		_text(Vector2(0, 150), "조작 안내", 72, Color("ffd766"), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
		for i in range(Opt.KEYS.size()):
			_text(Vector2(460, 250.0 + i * 62.0), Opt.KEYS[i][0], 34, Color.WHITE)
			_text(Vector2(460, 250.0 + i * 62.0), Opt.KEYS[i][1], 34, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_RIGHT, 1000.0)
		_text(Vector2(0, 1000), "C 또는 Esc  닫기", 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	elif world.paused:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0.04, 0.02, 0.12, 0.78))
		_text(Vector2(0, 430), "일시 정지", 96, Color("ffd766"), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
		_text(Vector2(0, 540), "Esc / Enter  계속", 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
		_text(Vector2(0, 600), "R  이 스테이지 다시 시작", 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
		_text(Vector2(0, 660), "Q  스테이지 선택으로      H  저택으로 복귀", 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
		_text(Vector2(0, 720), "C  조작 안내      O  설정", 38, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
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
