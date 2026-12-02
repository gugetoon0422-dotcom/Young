class_name Hud
extends Node2D
## 전투 UI. 도트 화면 위에 고해상도(1920×1080)로 그린다.

var world: World
var font: Font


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
	# 대기 인원 (숫자 키로 지명 교대)
	var y := 128.0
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
	var ac := Color(a.cdef["main"])
	draw_rect(Rect2(40, y, 330, 46), Color(0.1, 0.04, 0.18, 0.82))
	draw_rect(Rect2(40, y, 6, 46), ac)
	_text(Vector2(58, y + 22), "오토  " + a.cdef["name"], 22, Color.WHITE)
	if not a.alive():
		_text(Vector2(40, y + 22), "쓰러짐", 18, Color("ff8a8a"), HORIZONTAL_ALIGNMENT_RIGHT, 318.0)
	draw_rect(Rect2(58, y + 30, 300, 8), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(58, y + 30, 300.0 * clampf(a.hp / a.max_hp, 0.0, 1.0), 8), ac)
	y += 54.0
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
	# 우상단: 남은 적, 콤보, 연계 버프
	_text(Vector2(0, 62), "남은 적  %d" % world.remaining(), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 1880.0)
	if world.combo >= 2:
		_text(Vector2(0, 300), "%d HIT" % world.combo, 96, Color("ffe45c"), HORIZONTAL_ALIGNMENT_RIGHT, 1860.0)
	if world.chain_t > 0.0:
		_text(Vector2(0, 350), "연계 교대  공격력 +25%%  %.1f" % world.chain_t, 28, Color("ffc2ee"), HORIZONTAL_ALIGNMENT_RIGHT, 1860.0)
	# 조작 안내
	_text(Vector2(40, 1050), "A/D 이동   Space 점프   J 공격   W+J 띄우기   K 스킬   Shift 대시   I 교대 (1·2·3 지명)   R 다시 시작", 24, Color(1, 1, 1, 0.85))
	# 알림 띠
	if world.banner_t > 0.0:
		var al := minf(1.0, world.banner_t * 3.0)
		draw_rect(Rect2(0, 400, 1920, 150), Color(0.1, 0.05, 0.22, 0.72 * al))
		draw_rect(Rect2(0, 400, 1920, 5), Color(1.0, 0.84, 0.4, al))
		draw_rect(Rect2(0, 545, 1920, 5), Color(1.0, 0.84, 0.4, al))
		_text(Vector2(0, 505), world.banner, 84, Color(1.0, 0.9, 0.55, al), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	if world.phase == "win" or world.phase == "lose":
		_text(Vector2(0, 640), "R 키로 다시 시작", 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
