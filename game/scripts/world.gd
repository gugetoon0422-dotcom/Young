class_name World
extends Node2D
## 전투 화면(640×360 도트). 스테이지 진행, 판정, 이펙트가 여기서 돈다.

const WORLD_W := 1300.0
const GROUND_Y := 290.0
const GATE_X := 96.0

var main: Node
var inp := GameInput.new()
var fx: Fx
var player: Player
var cam: Camera2D
var enemies: Array = []
var enemy_layer: Node2D
var ghosts: Array = []
var ghost_layer: Node2D
var stop_t := 0.0
var shake_t := 0.0
var shake_mag := 0.0
var combo := 0
var combo_t := 0.0
var t := 0.0
var args := {}
var demo: Array = []

# 스테이지 진행
var stage_id := "1-1"
var stage: Dictionary
var wave_count := 3
var wave_i := 0
var wave_t := 0.0
var spawn_q: Array = []
var phase := "intro"     # intro → fight → (다음 웨이브) → win / lose
var phase_t := 0.0
var gate_hp := 1.0
var gate_max := 1.0
var gate_flash := 0.0
var banner := ""
var banner_t := 0.0
var kills := 0


func setup() -> void:
	stage = Stages.LIST[stage_id]
	wave_count = stage["waves"].size()
	gate_max = stage["gate_hp"]
	gate_hp = gate_max
	if args.has("sheet"):
		_build_sheet()
		return
	enemy_layer = Node2D.new()
	add_child(enemy_layer)
	ghost_layer = Node2D.new()
	add_child(ghost_layer)
	player = Player.new()
	player.world = self
	player.inp = inp
	player.position = Vector2(GATE_X + 90.0, GROUND_Y)
	add_child(player)
	fx = Fx.new()
	add_child(fx)
	cam = Camera2D.new()
	cam.position = Vector2(320, 180)
	add_child(cam)
	cam.make_current()
	_start_wave(0)


func _start_wave(i: int) -> void:
	wave_i = i
	wave_t = 0.0
	spawn_q = []
	for g in stage["waves"][i]:
		for n in range(g[2]):
			spawn_q.append([g[0] + n * g[3], g[1]])
	spawn_q.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	phase = "intro"
	phase_t = 1.6
	_banner("%s  제 %d 파" % [stage_id, i + 1], 1.6)


func _banner(text: String, time: float) -> void:
	banner = text
	banner_t = time


func remaining() -> int:
	return enemies.size() + spawn_q.size()


func _process(delta: float) -> void:
	if args.has("sheet"):
		return
	t += delta
	if Input.is_physical_key_pressed(KEY_R):
		get_tree().reload_current_scene()
		return
	if args.has("auto"):
		_auto_play()
	inp.poll()
	banner_t -= delta
	gate_flash -= delta

	var dt := delta
	if stop_t > 0.0:  # 히트스톱: 타격 순간 세계를 잠깐 멈춘다
		stop_t -= delta
		dt = 0.0
	if phase == "win" or phase == "lose":
		dt *= 0.35

	# 스테이지 진행
	if phase == "intro":
		phase_t -= dt
		if phase_t <= 0.0:
			phase = "fight"
	elif phase == "fight":
		wave_t += dt
		while spawn_q.size() > 0 and spawn_q[0][0] <= wave_t:
			var e := Enemy.new()
			e.setup(self, spawn_q.pop_front()[1], WORLD_W + randf_range(20.0, 60.0))
			enemy_layer.add_child(e)
			enemies.append(e)
		if enemies.is_empty() and spawn_q.size() > 0 and spawn_q[0][0] > wave_t + 1.0:
			wave_t = spawn_q[0][0] - 1.0  # 적이 없으면 다음 무리를 앞당긴다
		if gate_hp <= 0.0:
			phase = "lose"
			_banner("성문 함락……", 99.0)
			shake(6.0, 0.8)
		elif enemies.is_empty() and spawn_q.is_empty():
			if wave_i + 1 < wave_count:
				_start_wave(wave_i + 1)
			else:
				phase = "win"
				_banner("%s 방어 성공" % stage_id, 99.0)

	player.tick(dt)
	for e in enemies:
		e.tick(dt)
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].dead:
			enemies[i].queue_free()
			enemies.remove_at(i)
	fx.tick(delta if dt > 0.0 else delta * 0.08)
	for i in range(ghosts.size() - 1, -1, -1):
		var g: Dictionary = ghosts[i]
		g["life"] -= delta
		if g["life"] <= 0.0:
			g["node"].queue_free()
			ghosts.remove_at(i)
		else:
			var k: float = g["life"] / g["max"]
			g["node"].modulate = Color(fx.main_col, 0.75) if k > 0.5 else Color(fx.sub_col, 0.55)
	combo_t -= delta
	if combo_t <= 0.0:
		combo = 0

	var target_x := clampf(player.position.x + player.facing * 50.0, 320.0, WORLD_W - 320.0)
	cam.position.x = lerpf(cam.position.x, target_x, 1.0 - exp(-6.0 * delta))
	if shake_t > 0.0:
		shake_t -= delta
		cam.offset = Vector2(randi_range(-1, 1), randi_range(-1, 1)) * shake_mag
	else:
		cam.offset = Vector2.ZERO
	queue_redraw()


func hit_box(center: Vector2, size: Vector2, h: Dictionary, dir: float, from: Player) -> void:
	for e in enemies:
		if e.dead:
			continue
		var c: Vector2 = e.position + Vector2(0, -e.def["h"] * 0.5)
		if absf(c.x - center.x) < (size.x + e.def["w"]) * 0.5 and absf(c.y - center.y) < (size.y + e.def["h"]) * 0.5:
			var heavy: bool = h.get("heavy", false)
			e.hurt(h["dmg"], dir, h["kb"], h["lift"])
			fx.burst(c, 16 if heavy else 7, 300.0 if heavy else 190.0)
			fx.ring(c, 44.0 if heavy else 24.0, false)
			say(c + Vector2(randf_range(-10, 10), -30), str(h["dmg"]), Color.WHITE, 66 if heavy else 44)
			combo += 1
			combo_t = 2.4
			stop_t = maxf(stop_t, h.get("stop", 0.0))
			if h.has("shake"):
				shake(h["shake"], 0.22)
			if not from.ground:
				from.hover = minf(0.9, from.hover + 0.2)
				if from.vel.y > 0.0 and not from.move.has("rise"):
					from.vel.y = 0.0


func enemy_died(e: Enemy) -> void:
	kills += 1
	var c: Vector2 = e.position + Vector2(0, -e.def["h"] * 0.5)
	fx.burst(c, 22, 260.0)
	fx.ring(c, 50.0, false)


func hurt_gate(dmg: float) -> void:
	if phase != "fight":
		return
	gate_hp = maxf(0.0, gate_hp - dmg)
	gate_flash = 0.2
	shake(2.0, 0.12)
	fx.burst(Vector2(GATE_X + 6.0, GROUND_Y - 40.0), 6, 140.0)


func player_hurt(p: Player, dmg: float) -> void:
	combo = 0
	shake(3.0, 0.18)
	fx.burst(p.position + Vector2(0, -40), 10, 220.0)
	say(p.position + Vector2(0, -84), str(int(dmg)), Color("ff8a8a"), 48)


func shake(mag: float, time: float) -> void:
	shake_mag = mag
	shake_t = time


func ghost(p: Player) -> void:
	var r := NobleRig.new()
	r.position = p.position
	ghost_layer.add_child(r)
	r.restore(p.rig.snapshot())
	ghosts.append({"node": r, "life": 0.24, "max": 0.24})


func say(world_pos: Vector2, text: String, color: Color, size: int) -> void:
	main.say(get_viewport().get_canvas_transform() * world_pos * 3.0, text, color, size)


func _draw() -> void:
	# 임시 배경. 캐릭터와 이펙트가 돋보이도록 채도와 대비를 낮춘 저녁 성벽.
	var x0 := -40.0
	var w := WORLD_W + 80.0
	var bands := [Color("4a4a78"), Color("5a5488"), Color("70609a"), Color("8c6ea6"), Color("a87fa8"), Color("c394a6")]
	for i in range(bands.size()):
		draw_rect(Rect2(x0, i * 36.0, w, 37.0), bands[i])
	var cx := cam.position.x if cam else 320.0
	draw_circle(Vector2(cx + 150.0 - (cx - 320.0) * 0.06, 150.0), 46.0, Color("f2c4b0"))
	var far := Color("5c4f86")
	for i in range(9):
		var bx := float(i) * 170.0 - 60.0 + (cx - 320.0) * 0.55
		draw_rect(Rect2(bx, 150.0 + (i % 3) * 18.0, 54.0, 150.0), far)
		draw_colored_polygon(PackedVector2Array([Vector2(bx - 4, 150.0 + (i % 3) * 18.0), Vector2(bx + 27, 104.0 + (i % 3) * 18.0), Vector2(bx + 58, 150.0 + (i % 3) * 18.0)]), far)
	draw_rect(Rect2(x0, 214.0, w, 80.0), Color("4b416f"))
	for i in range(int(w / 26.0)):
		draw_rect(Rect2(x0 + i * 26.0, 204.0, 14.0, 10.0), Color("4b416f"))
	# 바닥
	draw_rect(Rect2(x0, GROUND_Y, w, 80.0), Color("2e2a4a"))
	draw_rect(Rect2(x0, GROUND_Y, w, 2.0), Color("6a5f98"))
	for i in range(int(w / 64.0)):
		draw_rect(Rect2(x0 + i * 64.0 + 10.0, GROUND_Y + 18.0 + (i % 3) * 14.0, 40.0, 1.0), Color("3b3660"))
	# 성문 (지켜야 할 것)
	var stone := Color("c9bcd6")
	var stone_d := Color("9c8fb4")
	draw_rect(Rect2(x0, 120.0, GATE_X - x0 - 30.0, GROUND_Y - 120.0), stone_d)
	draw_rect(Rect2(GATE_X - 44.0, 96.0, 56.0, GROUND_Y - 96.0), stone)
	draw_rect(Rect2(GATE_X - 44.0, 96.0, 8.0, GROUND_Y - 96.0), stone_d)
	for i in range(4):
		draw_rect(Rect2(GATE_X - 46.0 + i * 16.0, 86.0, 10.0, 10.0), stone)
	draw_colored_polygon(PackedVector2Array([Vector2(GATE_X - 50.0, 86.0), Vector2(GATE_X - 16.0, 40.0), Vector2(GATE_X + 18.0, 86.0)]), Color("5a6fc8"))
	draw_rect(Rect2(GATE_X - 30.0, GROUND_Y - 70.0, 36.0, 70.0), Color("5a3a2a"))
	draw_rect(Rect2(GATE_X - 30.0, GROUND_Y - 70.0, 36.0, 3.0), Color("e8c36a"))
	draw_rect(Rect2(GATE_X - 30.0, GROUND_Y - 40.0, 36.0, 3.0), Color("e8c36a"))
	draw_rect(Rect2(GATE_X - 13.0, GROUND_Y - 70.0, 2.0, 70.0), Color("3a2418"))
	if gate_flash > 0.0:
		draw_rect(Rect2(GATE_X - 44.0, 96.0, 56.0, GROUND_Y - 96.0), Color(1.0, 0.25, 0.35, minf(0.6, gate_flash * 3.0)))


# ── 자세 모음 ──
func _build_sheet() -> void:
	var names := ["idle", "run", "jump", "fall", "dash", "hurt", "g1w", "g1h", "g2h", "g3h", "g4w", "g4h"]
	for i in range(names.size()):
		var r := NobleRig.new()
		r.position = Vector2(60.0 + (i % 6) * 104.0, 150.0 + (i / 6) * 150.0)
		add_child(r)
		if names[i] == "run":
			var p := Player.new()
			r.pose = p._run_pose(0.9)
			p.free()
		else:
			r.pose = Anims.pose(names[i])
		r.apply()
		main.label_at(r.position * 3.0 + Vector2(-40, 20), names[i])


# ── 자동 플레이(검증용): 가장 가까운 적에게 다가가 공격한다 ──
func _auto_play() -> void:
	for k in inp.virtual.keys():
		inp.virtual[k] = false
	if enemies.is_empty() or not player.alive():
		return
	var best: Enemy = enemies[0]
	for e in enemies:
		if e.position.x < best.position.x:
			best = e
	var dx := best.position.x - player.position.x
	if absf(dx) > 46.0:
		inp.virtual["right" if dx > 0.0 else "left"] = true
	else:
		if (dx > 0.0) != (player.facing > 0.0) and player.state == "idle":
			inp.virtual["right" if dx > 0.0 else "left"] = true
		var f := Engine.get_process_frames()
		inp.virtual["attack"] = f % 8 < 3
		inp.virtual["skill"] = f % 240 < 3
		inp.virtual["dash"] = best.state == "wind" and best.st < 0.15 and f % 4 < 2
