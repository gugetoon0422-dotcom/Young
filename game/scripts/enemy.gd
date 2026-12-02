class_name Enemy
extends Node2D
## 적. 성문을 향해 걸어오고, 가까운 플레이어를 노린다. 수치는 1920×1080 화면의 도트 단위. 그림은 임시라서 작게 그린 것을 3배로 키워 보여 준다.

const TYPES := {
	# speed 도트/초, range 공격 거리, aggro 플레이어를 쫓는 거리(0 이면 성문만 노림), wind 공격 예고 시간
	"grunt": {"name": "황혼병", "hp": 60.0, "speed": 132.0, "w": 60.0, "h": 180.0, "dmg": 8.0, "gate_dmg": 6.0, "range": 90.0, "aggro": 330.0, "wind": 0.5},
	"runner": {"name": "그림자 이리", "hp": 34.0, "speed": 312.0, "w": 102.0, "h": 90.0, "dmg": 0.0, "gate_dmg": 5.0, "range": 78.0, "aggro": 0.0, "wind": 0.35},
}

const DRAW_K := 3.0   # 임시 그림을 키우는 배수 (실제 그림이 들어오면 없앤다)

var world: Node
var kind := "grunt"
var def: Dictionary
var hp := 1.0
var max_hp := 1.0
var vel := Vector2.ZERO
var face := -1.0
var state := "move"
var st := 0.0
var target := ""
var target_p: Player
var flash := 0.0
var stun := 0.0
var t := 0.0
var dead := false


func setup(w: Node, type_name: String, x: float) -> void:
	world = w
	kind = type_name
	def = TYPES[type_name]
	hp = def["hp"]
	max_hp = hp
	position = Vector2(x, w.GROUND_Y)
	t = randf() * 9.0


func hurt(dmg: float, dir: float, kb: float, lift: float) -> void:
	if dead:
		return
	hp -= dmg
	flash = 0.09
	stun = 0.5 if lift > 0.0 else 0.3
	vel.x = dir * kb
	if lift > 0.0:
		vel.y = -lift
	if state == "wind":
		state = "move"
	if hp <= 0.0:
		dead = true
		world.enemy_died(self)


func tick(delta: float) -> void:
	t += delta
	flash -= delta
	var ground_y: float = world.GROUND_Y
	var on_ground := position.y >= ground_y
	if stun > 0.0:
		stun -= delta
		vel.x *= exp(-4.0 * delta)
	elif on_ground:
		var p: Player = world.nearest_target(position)
		var pdx := (p.position.x - position.x) if p != null else 9999.0
		var gate_x: float = world.GATE_X + 48.0 + def["w"] * 0.5
		match state:
			"move":
				face = -1.0
				if def["aggro"] > 0.0 and p != null and absf(pdx) < def["aggro"] and p.position.y > ground_y - 240.0 and position.x > gate_x + 120.0:
					face = 1.0 if pdx > 0.0 else -1.0
					if absf(pdx) < def["range"]:
						vel.x = 0.0
						target_p = p
						_wind("player")
					else:
						vel.x = face * def["speed"]
				elif position.x <= gate_x:
					vel.x = 0.0
					_wind("gate")
				else:
					vel.x = -def["speed"]
			"wind":
				vel.x = 0.0
				st -= delta
				if st <= 0.0:
					_strike()
			"recover":
				vel.x = 0.0
				st -= delta
				if st <= 0.0:
					state = "move"
	if not on_ground or vel.y < 0.0:
		vel.y += 2700.0 * delta
	position += vel * delta
	if position.y >= ground_y:
		position.y = ground_y
		vel.y = 0.0
	position.x = maxf(position.x, world.GATE_X + 30.0)
	queue_redraw()


func _wind(tg: String) -> void:
	state = "wind"
	target = tg
	st = def["wind"]


func _strike() -> void:
	var p := target_p
	if target == "gate":
		world.hurt_gate(def["gate_dmg"])
	elif p != null:
		world.fx.main_col = Color("ff3fa4")
		world.fx.sub_col = Color("6a4fd0")
		world.fx.arc(position + Vector2(0, -102), face, -70.0, 50.0, def["range"] + 36.0, false)
		if absf(p.position.x - (position.x + face * def["range"] * 0.6)) < def["range"] * 0.8 + 24.0 and p.position.y > position.y - 210.0:
			p.hurt(def["dmg"], face)
	state = "recover"
	st = 0.7


func _draw() -> void:
	var white := flash > 0.0
	var body := Color.WHITE if white else Color("26203f")
	var dark := Color.WHITE if white else Color("15112a")
	var rim := Color.WHITE if white else Color("5a4fb0")
	var eye := Color.WHITE if white else Color("ff3fa4")
	draw_set_transform(Vector2.ZERO, (0.22 * -face) if stun > 0.0 else 0.0, Vector2(face * DRAW_K, DRAW_K))
	if kind == "runner":
		var g := sin(t * 18.0) * (1.0 if state == "move" else 0.0)
		draw_rect(Rect2(-14 + g * 3.0, -12, 4, 12), dark)
		draw_rect(Rect2(8 - g * 3.0, -12, 4, 12), dark)
		draw_rect(Rect2(-17, -25, 32, 15), rim)
		draw_rect(Rect2(-16, -24, 30, 13), body)
		draw_colored_polygon(PackedVector2Array([Vector2(10, -30), Vector2(26, -20), Vector2(12, -12)]), dark)
		draw_colored_polygon(PackedVector2Array([Vector2(12, -30), Vector2(15, -37), Vector2(18, -29)]), rim)
		draw_rect(Rect2(18, -23, 2, 2), eye)
		draw_colored_polygon(PackedVector2Array([Vector2(-16, -22), Vector2(-28, -28 + g * 3.0), Vector2(-16, -16)]), rim)
	else:
		var walk := sin(t * 9.0) * (2.0 if state == "move" else 0.0)
		draw_rect(Rect2(-6 + walk, -24, 5, 24), dark)
		draw_rect(Rect2(2 - walk, -24, 5, 24), dark)
		draw_rect(Rect2(-10, -48, 20, 26), rim)
		draw_rect(Rect2(-9, -47, 18, 24), body)
		draw_rect(Rect2(-5, -62, 15, 15), rim)
		draw_rect(Rect2(-4, -61, 13, 13), dark)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -62), Vector2(-3, -71), Vector2(5, -62)]), rim)
		draw_rect(Rect2(6, -57, 2, 3), eye)
		# 창: 공격 예고 때 뒤로 당겼다가 내지른다
		var back := 10.0 if state == "wind" else 0.0
		var out := 8.0 if state == "recover" else 0.0
		draw_rect(Rect2(-6 - back + out, -40, 34, 2), Color("8a7ad8") if not white else Color.WHITE)
		draw_colored_polygon(PackedVector2Array([Vector2(28 - back + out, -43), Vector2(36 - back + out, -39), Vector2(28 - back + out, -35)]), eye)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(DRAW_K, DRAW_K))
	var top: float = -def["h"] / DRAW_K
	if state == "wind":  # 공격 예고
		if int(t * 16.0) % 2 == 0:
			draw_rect(Rect2(-1, top - 18.0, 3, 8), Color("ff3f5a"))
			draw_rect(Rect2(-1, top - 8.0, 3, 3), Color("ff3f5a"))
	if hp < max_hp and not dead:
		draw_rect(Rect2(-12, top - 6.0, 24, 3), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-11, top - 5.0, 22.0 * clampf(hp / max_hp, 0.0, 1.0), 1), Color("ff5a8a"))
