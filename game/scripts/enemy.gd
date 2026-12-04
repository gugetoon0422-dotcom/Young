class_name Enemy
extends Node2D
## 적. 성문을 향해 걸어오고, 가까운 플레이어를 노린다. 수치는 1920×1080 화면의 도트 단위. 그림은 임시라서 작게 그린 것을 3배로 키워 보여 준다.

const TYPES := {
	# speed 도트/초, range 공격 거리, aggro 플레이어를 쫓는 거리(0 이면 성문만 노림), wind 공격 예고 시간
	"grunt": {"name": "황혼병", "hp": 60.0, "speed": 132.0, "w": 60.0, "h": 180.0, "dmg": 8.0, "gate_dmg": 6.0, "range": 90.0, "aggro": 330.0, "wind": 0.5},
	"runner": {"name": "그림자 이리", "hp": 34.0, "speed": 312.0, "w": 102.0, "h": 90.0, "dmg": 0.0, "gate_dmg": 5.0, "range": 78.0, "aggro": 0.0, "wind": 0.35},
	# 궁수: 멀리서 멈춰 화살을 쏜다(대시나 점프로 피한다). 귀족이 안 보이면 성문을 쏜다. ranged = 쏘는 거리에서 멈춤
	"archer": {"name": "황혼 궁수", "hp": 40.0, "speed": 120.0, "w": 60.0, "h": 180.0, "dmg": 7.0, "gate_dmg": 4.0, "range": 780.0, "aggro": 960.0, "wind": 0.8, "ranged": true},
	# 방패병: 앞에서 오는 가벼운 공격을 막는다(guard = 막았을 때 받는 피해 비율). 강한 일격·띄우기·등 뒤 공격은 막지 못하고, 세 번 막으면 방패가 잠시 열린다
	"shield": {"name": "방패병", "hp": 130.0, "speed": 96.0, "w": 72.0, "h": 192.0, "dmg": 10.0, "gate_dmg": 9.0, "range": 96.0, "aggro": 330.0, "wind": 0.6, "guard": 0.3},
	# 폭탄 도깨비: 성문에 닿으면 터져 큰 피해를 준다. 그 전에 쓰러뜨리면 그 자리에서 터져 주변의 적이 휘말린다
	"bomber": {"name": "폭탄 도깨비", "hp": 30.0, "speed": 228.0, "w": 66.0, "h": 108.0, "dmg": 0.0, "gate_dmg": 28.0, "range": 60.0, "aggro": 0.0, "wind": 0.5, "bomb": true},
	# 공성 거인(대형): 밀리지도 뜨지도 않는다(armor). 강한 일격에만 잠깐 멈춘다. 성문을 크게 부순다
	# 어둠의 술사: 뒤에 머물며 다친 적을 고친다(heal 한 번에 고치는 양, 그 주기는 wind 의 4배). 먼저 쓰러뜨려야 한다
	"healer": {"name": "어둠의 술사", "hp": 50.0, "speed": 108.0, "w": 60.0, "h": 186.0, "dmg": 0.0, "gate_dmg": 3.0, "range": 90.0, "aggro": 0.0, "wind": 0.7, "heal": 24.0},
	# 균열의 기사(보스): 밀리지 않는다. 땅을 내리쳐 충격파를 보내고(점프로 피한다), 체력이 줄면 이리 떼를 부른다
	"boss": {"name": "균열의 기사", "hp": 1500.0, "speed": 84.0, "w": 270.0, "h": 480.0, "dmg": 22.0, "gate_dmg": 30.0, "range": 260.0, "aggro": 520.0, "wind": 1.1, "armor": true, "boss": true},
	# ── 야생 몬스터 (1-1~1-4. 균열의 괴물은 1-5 부터). 움직임은 위의 종류와 같고 모습과 이름만 짐승이다. 이름은 임시 ──
	# look = 임시 그림의 종류, tip = 처음 만났을 때 띄우는 도움말
	"boar": {"name": "성난 멧돼지", "hp": 60.0, "speed": 132.0, "w": 132.0, "h": 108.0, "dmg": 8.0, "gate_dmg": 6.0, "range": 96.0, "aggro": 330.0, "wind": 0.5, "look": "beast"},
	"quill": {"name": "가시 고슴도치", "hp": 40.0, "speed": 120.0, "w": 114.0, "h": 96.0, "dmg": 7.0, "gate_dmg": 4.0, "range": 780.0, "aggro": 960.0, "wind": 0.8, "ranged": true, "look": "beast"},
	"turtle": {"name": "바위등 거북", "hp": 130.0, "speed": 96.0, "w": 150.0, "h": 114.0, "dmg": 10.0, "gate_dmg": 9.0, "range": 102.0, "aggro": 330.0, "wind": 0.6, "guard": 0.3, "look": "beast"},
	"toad": {"name": "불씨 두꺼비", "hp": 30.0, "speed": 228.0, "w": 84.0, "h": 96.0, "dmg": 0.0, "gate_dmg": 28.0, "range": 60.0, "aggro": 0.0, "wind": 0.5, "bomb": true, "look": "bomber"},
	"brute": {"name": "공성 거인", "hp": 420.0, "speed": 66.0, "w": 180.0, "h": 330.0, "dmg": 18.0, "gate_dmg": 22.0, "range": 190.0, "aggro": 380.0, "wind": 1.0, "armor": true},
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
var blocks := 0               # 방패병이 연달아 막은 횟수
var open_t := 0.0            # 방패가 열려 있는 남은 시간
var at_gate := false         # 폭탄 도깨비가 성문에서 터졌는지
var skill_t := 3.0           # 치유·충격파 같은 특수 행동까지 남은 시간
var calls := 0               # 보스가 부하를 부른 횟수
var cast_t := 0.0            # 치유 동작 중인 시간
var slam_t := 0.0            # 보스가 내려치기를 준비하는 시간


func setup(w: Node, type_name: String, x: float) -> void:
	world = w
	kind = type_name
	def = TYPES[type_name]
	hp = def["hp"]
	max_hp = hp
	position = Vector2(x, w.GROUND_Y)
	t = randf() * 9.0


## 맞는다. 실제로 들어간 피해를 돌려준다(막았으면 줄어든 값)
func hurt(dmg: float, dir: float, kb: float, lift: float, heavy := false) -> float:
	if dead:
		return 0.0
	var guarded := false
	if def.has("guard") and open_t <= 0.0 and stun <= 0.0 and position.y >= world.GROUND_Y:
		if dir == -face and not heavy and lift <= 0.0:  # 앞에서 온 가벼운 공격만 막는다
			guarded = true
			blocks += 1
			if blocks >= 3:  # 세 번 막으면 방패가 열린다
				blocks = 0
				open_t = 2.5
				stun = 0.6
		else:
			blocks = 0
			open_t = 2.5
	if guarded:
		dmg = maxf(1.0, roundf(dmg * def["guard"]))
		kb *= 0.2
	elif def.has("armor"):  # 대형: 밀리지도 뜨지도 않는다
		kb *= 0.1
		lift = 0.0
	hp -= dmg
	flash = 0.09
	if guarded:
		stun = maxf(stun, 0.08)
	elif def.has("armor"):
		stun = maxf(stun, 0.3 if heavy else 0.06)
	else:
		stun = 0.5 if lift > 0.0 else 0.3
	vel.x = dir * kb
	if lift > 0.0:
		vel.y = -lift
	if state == "wind" and not guarded and (heavy or not def.has("armor")):
		state = "move"
	if hp <= 0.0:
		dead = true
		world.enemy_died(self)
	return dmg


func tick(delta: float) -> void:
	t += delta
	flash -= delta
	open_t -= delta
	var ground_y: float = world.GROUND_Y
	var on_ground := position.y >= ground_y
	if stun > 0.0:
		stun -= delta
		vel.x *= exp(-4.0 * delta)
	elif on_ground and _special(delta):
		vel.x = 0.0
	elif on_ground:
		var p: Player = world.nearest_target(position)
		var pdx := (p.position.x - position.x) if p != null else 9999.0
		var gate_x: float = world.GATE_X + 48.0 + def["w"] * 0.5
		match state:
			"move":
				face = -1.0
				if def.has("ranged") and (p == null or absf(pdx) >= def["aggro"]) and position.x <= world.GATE_X + def["range"] * 0.8:
					vel.x = 0.0  # 귀족이 안 보이면 멀찍이서 성문을 쏜다
					_wind("gate")
				elif def["aggro"] > 0.0 and p != null and absf(pdx) < def["aggro"] and p.position.y > ground_y - 240.0 and position.x > gate_x + 120.0:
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


## 종류별 특수 행동. 이번 프레임에 그 행동을 했으면 true (그동안은 걷지 않는다)
func _special(delta: float) -> bool:
	if not def.has("heal") and not def.has("boss"):
		return false
	skill_t -= delta
	if def.has("heal"):
		# 앞선 무리 뒤를 따라가다가, 다친 적이 가까이 있으면 멈춰서 고친다
		if skill_t <= 0.0:
			var worst: Enemy = null
			for o in world.enemies:
				if o != self and not o.dead and o.hp < o.max_hp and absf(o.position.x - position.x) < 700.0 and (worst == null or o.hp / o.max_hp < worst.hp / worst.max_hp):
					worst = o
			skill_t = def["wind"] * 4.0
			if worst != null:
				worst.hp = minf(worst.max_hp, worst.hp + def["heal"])
				world.fx.main_col = Color("7ad06a")
				world.fx.sub_col = Color("c8ffb0")
				world.fx.ring(worst.position + Vector2(0, -worst.def["h"] * 0.5), 110.0, false)
				world.fx.ring(position + Vector2(0, -150.0), 70.0, false)
				world.say(worst.position + Vector2(0, -worst.def["h"] - 40.0), "+%d" % int(def["heal"]), Color("9be37a"), 36)
				cast_t = 0.5
		cast_t -= delta
		return cast_t > 0.0
	# 보스: 체력이 2/3, 1/3 아래로 내려갈 때마다 이리 떼를 부른다
	if calls < 2 and hp < max_hp * (0.66 - 0.33 * calls):
		calls += 1
		world.call_enemies("runner", 4, position.x + 500.0)
		world.say(position + Vector2(0, -def["h"] - 60.0), "이리 떼를 부른다!", Color("ff8a8a"), 44)
	# 보스: 몇 초마다 땅을 내리쳐 충격파를 보낸다
	if skill_t <= 0.0 and state == "move":
		skill_t = 6.0
		slam_t = 1.0
		face = -1.0 if world.player.position.x < position.x else 1.0
	if slam_t > 0.0:
		slam_t -= delta
		if slam_t <= 0.0:
			world.shake(6.0, 0.35)
			world.fx.main_col = Color("ff3fa4")
			world.fx.sub_col = Color("6a4fd0")
			world.fx.ring(position + Vector2(face * 120.0, 0.0), 260.0, true)
			world.shoot(position + Vector2(face * 140.0, -36.0), face, def["dmg"] * 0.7, def["gate_dmg"] * 0.5, true)
		return true
	return false


func _wind(tg: String) -> void:
	state = "wind"
	target = tg
	st = def["wind"]


func _strike() -> void:
	var p := target_p
	state = "recover"
	st = 0.7
	if def.has("bomb"):  # 성문에 닿아 터진다
		world.hurt_gate(def["gate_dmg"])
		world.shake(5.0, 0.3)
		at_gate = true
		dead = true
		world.enemy_died(self)
	elif def.has("ranged"):
		var dir := -1.0 if target == "gate" else face
		world.shoot(position + Vector2(dir * 40.0, -def["h"] * 0.7), dir, def["dmg"], def["gate_dmg"])
		st = 1.4
	elif target == "gate":
		world.hurt_gate(def["gate_dmg"])
		if def.has("armor"):
			world.shake(4.0, 0.25)
			st = 1.1
	elif p != null:
		world.fx.main_col = Color("ff3fa4")
		world.fx.sub_col = Color("6a4fd0")
		world.fx.arc(position + Vector2(0, -def["h"] * 0.55), face, -70.0, 50.0, def["range"] + 36.0, def.has("armor"))
		if absf(p.position.x - (position.x + face * def["range"] * 0.6)) < def["range"] * 0.8 + 24.0 and p.position.y > position.y - def["h"] - 30.0:
			p.hurt(def["dmg"], face)
		if def.has("armor"):
			world.shake(4.0, 0.2)
			st = 1.1


## 야생 몬스터의 임시 그림: 네 발 짐승의 몸통에 종류마다 엄니·가시·등딱지를 얹는다
func _draw_beast(white: bool) -> void:
	var fur := {"boar": ["5a3a2a", "3a2418", "8a5a3a"], "quill": ["4a4658", "2c2a38", "8a86a0"], "turtle": ["3f5a3a", "263a24", "7a9a5a"]}
	var c: Array = fur.get(kind, fur["boar"])
	var body := Color.WHITE if white else Color(c[0])
	var dark := Color.WHITE if white else Color(c[1])
	var rim := Color.WHITE if white else Color(c[2])
	var bone := Color.WHITE if white else Color("e8e0c8")
	var eye := Color.WHITE if white else Color("ffb040")
	var g := sin(t * 11.0) * (1.0 if state == "move" else 0.0)
	var back := 5.0 if state == "wind" else 0.0     # 예고: 몸을 뒤로 뺀다
	var out := 5.0 if state == "recover" else 0.0   # 들이받은 뒤
	var ox := out - back
	var low := kind == "turtle"
	var by := -22.0 if low else -28.0               # 몸통 윗선
	draw_rect(Rect2(-16 + g * 2.0 + ox, -9, 5, 9), dark)
	draw_rect(Rect2(10 - g * 2.0 + ox, -9, 5, 9), dark)
	draw_rect(Rect2(-9 - g * 2.0 + ox, -9, 4, 9), dark)
	draw_rect(Rect2(4 + g * 2.0 + ox, -9, 4, 9), dark)
	draw_rect(Rect2(-20 + ox, by - 1, 38, -by - 7), rim)
	draw_rect(Rect2(-19 + ox, by, 36, -by - 9), body)
	draw_rect(Rect2(14 + ox, by + 5, 12, 13), rim)   # 머리
	draw_rect(Rect2(15 + ox, by + 6, 10, 11), dark)
	draw_rect(Rect2(21 + ox, by + 9, 2, 2), eye)
	if kind == "boar":
		draw_colored_polygon(PackedVector2Array([Vector2(22 + ox, by + 16), Vector2(30 + ox, by + 8), Vector2(26 + ox, by + 17)]), bone)
		for i in range(5):  # 등의 갈기
			draw_colored_polygon(PackedVector2Array([Vector2(-14 + i * 6 + ox, by), Vector2(-12 + i * 6 + ox, by - 5), Vector2(-9 + i * 6 + ox, by)]), dark)
	elif kind == "quill":
		var up := 4.0 if state == "wind" else 0.0  # 쏘기 전에 가시를 세운다
		for i in range(7):
			draw_colored_polygon(PackedVector2Array([Vector2(-18 + i * 5 + ox, by + 1), Vector2(-19 + i * 5 + ox - up * 0.3, by - 8 - up), Vector2(-14 + i * 5 + ox, by + 1)]), bone)
		if state == "wind":
			draw_rect(Rect2(24 + ox, by + 10, 12, 2), eye)
	elif kind == "turtle":
		# 등딱지: 막을 때는 머리 앞까지 덮고, 세 번 막아 열리면 뒤로 젖혀진다
		var sx := 0.0 if open_t <= 0.0 else -10.0
		draw_rect(Rect2(-18 + sx + ox, by - 9, 40, 12), Color.WHITE if white else Color("8a8f7a"))
		draw_rect(Rect2(-16 + sx + ox, by - 8, 36, 9), Color.WHITE if white else Color("5c6352"))
		draw_rect(Rect2(-8 + sx + ox, by - 12, 20, 4), Color.WHITE if white else Color("8a8f7a"))
		if open_t <= 0.0:
			draw_rect(Rect2(22 + ox, by - 2, 5, 16), Color.WHITE if white else Color("8a8f7a"))


func _draw() -> void:
	var white := flash > 0.0
	var body := Color.WHITE if white else Color("26203f")
	var dark := Color.WHITE if white else Color("15112a")
	var rim := Color.WHITE if white else Color("5a4fb0")
	var eye := Color.WHITE if white else Color("ff3fa4")
	draw_set_transform(Vector2.ZERO, (0.22 * -face) if stun > 0.0 else 0.0, Vector2(face * DRAW_K, DRAW_K))
	var look: String = def.get("look", kind)
	if look == "beast":
		_draw_beast(white)
	elif kind == "runner":
		var g := sin(t * 18.0) * (1.0 if state == "move" else 0.0)
		draw_rect(Rect2(-14 + g * 3.0, -12, 4, 12), dark)
		draw_rect(Rect2(8 - g * 3.0, -12, 4, 12), dark)
		draw_rect(Rect2(-17, -25, 32, 15), rim)
		draw_rect(Rect2(-16, -24, 30, 13), body)
		draw_colored_polygon(PackedVector2Array([Vector2(10, -30), Vector2(26, -20), Vector2(12, -12)]), dark)
		draw_colored_polygon(PackedVector2Array([Vector2(12, -30), Vector2(15, -37), Vector2(18, -29)]), rim)
		draw_rect(Rect2(18, -23, 2, 2), eye)
		draw_colored_polygon(PackedVector2Array([Vector2(-16, -22), Vector2(-28, -28 + g * 3.0), Vector2(-16, -16)]), rim)
	elif look == "bomber":
		var hop := absf(sin(t * 14.0)) * (3.0 if state == "move" else 0.0)
		var hot := state == "wind" and int(t * 24.0) % 2 == 0
		draw_rect(Rect2(-7, -8 - hop * 0.3, 4, 8), dark)
		draw_rect(Rect2(3, -8 - hop * 0.3, 4, 8), dark)
		if kind == "toad" and not white:  # 불씨 두꺼비: 이끼빛 몸
			rim = Color("9ab85a")
			body = Color("4a6a2e")
		draw_circle(Vector2(0, -20 - hop), 13.0, rim)
		draw_circle(Vector2(0, -20 - hop), 12.0, Color("ff3f5a") if hot else body)
		draw_rect(Rect2(3, -24 - hop, 3, 3), eye)
		draw_rect(Rect2(8, -24 - hop, 3, 3), eye)
		draw_rect(Rect2(-1, -37 - hop, 2, 6), Color("8a7ad8") if not white else Color.WHITE)
		draw_rect(Rect2(-2, -40 - hop, 4, 4), Color("ffd766") if int(t * 12.0) % 2 == 0 else Color("ff8a3a"))
	elif kind == "brute" or kind == "boss":
		if kind == "boss":  # 보스: 거인 그림을 더 크게, 내려치기 준비 때는 망치를 높이 든다
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(face * DRAW_K * 1.45, DRAW_K * 1.45))
		var step := sin(t * 5.0) * (2.0 if state == "move" else 0.0)
		var raise := 14.0 if state == "wind" or slam_t > 0.0 else 0.0
		draw_rect(Rect2(-22 + step, -40, 16, 40), dark)
		draw_rect(Rect2(6 - step, -40, 16, 40), dark)
		draw_rect(Rect2(-30, -92, 60, 56), rim)
		draw_rect(Rect2(-28, -90, 56, 52), body)
		draw_rect(Rect2(-12, -110, 26, 22), rim)
		draw_rect(Rect2(-10, -108, 22, 18), dark)
		draw_rect(Rect2(4, -102, 4, 4), eye)
		draw_colored_polygon(PackedVector2Array([Vector2(-12, -108), Vector2(-20, -122), Vector2(-4, -110)]), rim)
		draw_colored_polygon(PackedVector2Array([Vector2(14, -108), Vector2(22, -122), Vector2(8, -110)]), rim)
		# 큰 망치: 예고 때 머리 위로 들었다가 내리친다
		draw_rect(Rect2(20, -84 - raise, 6, 60), Color("8a7ad8") if not white else Color.WHITE)
		draw_rect(Rect2(10, -100 - raise, 30, 20), rim)
		draw_rect(Rect2(12, -98 - raise, 26, 16), dark)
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
		if kind == "healer":  # 로브 두건과 지팡이
			draw_rect(Rect2(-7, -65, 19, 6), Color("3a6a4a") if not white else Color.WHITE)
			draw_rect(Rect2(14, -66, 2, 44), Color("c9a86a") if not white else Color.WHITE)
			draw_circle(Vector2(15, -70), 5.0 if cast_t > 0.0 else 3.5, Color("9be37a") if not white else Color.WHITE)
		elif kind == "archer":  # 두건과 활
			draw_rect(Rect2(-6, -64, 17, 5), Color("8a3a6a") if not white else Color.WHITE)
			var pull := 4.0 if state == "wind" else 0.0
			draw_arc(Vector2(12, -40), 13.0, -1.2, 1.2, 8, Color("c9a86a") if not white else Color.WHITE, 2.0)
			draw_line(Vector2(17, -52), Vector2(17 - pull, -40), Color.WHITE, 1.0)
			draw_line(Vector2(17 - pull, -40), Vector2(17, -28), Color.WHITE, 1.0)
			if state == "wind":
				draw_rect(Rect2(13 - pull, -41, 16, 2), eye)
		elif kind == "shield":  # 큰 방패: 열렸을 때는 옆으로 치워진다
			var sx := 9.0 if open_t <= 0.0 else -16.0
			draw_rect(Rect2(sx, -52, 9, 40), Color("b8b0d8") if not white else Color.WHITE)
			draw_rect(Rect2(sx + 1, -51, 7, 38), Color("6a5fb0") if not white else Color.WHITE)
			draw_rect(Rect2(sx + 3, -36, 3, 8), Color("ffd766") if not white else Color.WHITE)
		# 창: 공격 예고 때 뒤로 당겼다가 내지른다
		var back := 10.0 if state == "wind" else 0.0
		var out := 8.0 if state == "recover" else 0.0
		if kind != "archer" and kind != "healer":
			draw_rect(Rect2(-6 - back + out, -40, 34, 2), Color("8a7ad8") if not white else Color.WHITE)
			draw_colored_polygon(PackedVector2Array([Vector2(28 - back + out, -43), Vector2(36 - back + out, -39), Vector2(28 - back + out, -35)]), eye)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(DRAW_K, DRAW_K))
	var top: float = -def["h"] / DRAW_K
	if state == "wind" or slam_t > 0.0:  # 공격 예고
		if int(t * 16.0) % 2 == 0:
			draw_rect(Rect2(-1, top - 18.0, 3, 8), Color("ff3f5a"))
			draw_rect(Rect2(-1, top - 8.0, 3, 3), Color("ff3f5a"))
	if hp < max_hp and not dead and not def.has("boss"):  # 보스의 체력은 화면 위에 따로 보여 준다
		var bw := 46.0 if def.has("armor") else 22.0  # 대형은 체력 막대도 길다
		draw_rect(Rect2(-bw * 0.5 - 1.0, top - 6.0, bw + 2.0, 3), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-bw * 0.5, top - 5.0, bw * clampf(hp / max_hp, 0.0, 1.0), 1), Color("ff5a8a"))
