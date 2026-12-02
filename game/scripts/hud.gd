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
	# 좌상단: 조작 캐릭터
	_text(Vector2(40, 62), "아델하이트", 34, Color.WHITE)
	_bar(Rect2(40, 78, 420, 22), p.hp / p.max_hp, Color("ff4f7e"), Color("ffb0c4"))
	_text(Vector2(40, 96), "%d / %d" % [ceili(p.hp), int(p.max_hp)], 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 420.0)
	# 상단 중앙: 스테이지와 성문
	_text(Vector2(0, 58), "%s  %s   —   제 %d 파 / %d" % [world.stage_id, world.stage["name"], mini(world.wave_i + 1, world.wave_count), world.wave_count], 30, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	var gk: float = world.gate_hp / world.gate_max
	_bar(Rect2(660, 78, 600, 22), gk, Color("ff3f5a") if gk < 0.3 else Color("3aa0ff"), Color("ffd0a0") if gk < 0.3 else Color("b8f0ff"))
	_text(Vector2(660, 96), "성문  %d / %d" % [ceili(world.gate_hp), int(world.gate_max)], 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 600.0)
	# 우상단: 남은 적, 콤보
	_text(Vector2(0, 62), "남은 적  %d" % world.remaining(), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 1880.0)
	if world.combo >= 2:
		_text(Vector2(0, 300), "%d HIT" % world.combo, 96, Color("ffe45c"), HORIZONTAL_ALIGNMENT_RIGHT, 1860.0)
	# 조작 안내
	_text(Vector2(40, 1050), "A/D 이동   Space 점프   J 공격   W+J 띄우기   K 스킬   Shift 대시   R 다시 시작", 24, Color(1, 1, 1, 0.85))
	# 알림 띠
	if world.banner_t > 0.0:
		var a := minf(1.0, world.banner_t * 3.0)
		draw_rect(Rect2(0, 400, 1920, 150), Color(0.1, 0.05, 0.22, 0.72 * a))
		draw_rect(Rect2(0, 400, 1920, 5), Color(1.0, 0.84, 0.4, a))
		draw_rect(Rect2(0, 545, 1920, 5), Color(1.0, 0.84, 0.4, a))
		_text(Vector2(0, 505), world.banner, 84, Color(1.0, 0.9, 0.55, a), HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
	if world.phase == "win" or world.phase == "lose":
		_text(Vector2(0, 640), "R 키로 다시 시작", 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 1920.0)
