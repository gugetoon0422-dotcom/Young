class_name World
extends Node2D
## 전투 화면. 스테이지 진행, 판정, 이펙트가 여기서 돈다.
##
## 단위: 전투 화면은 1920×1080 도트이고, 이 안의 위치·속도·판정 수치는 모두 그 화면의 도트 단위다.
## 배율을 바꾸는 코드는 두지 않는다(좌우 뒤집기만 허용). 규격: docs/ART_RULES.md

const WORLD_W := 3900.0
const GROUND_Y := 870.0
const GATE_X := 288.0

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
var paused := false
var rewards := {}             # 이겼을 때 받은 보상 (결과 화면에 표시)

# 전투 명단: 조종 3명(교대) + 버프 1명 + 오토 1명
var roster: Dictionary = Chars.DEFAULT_ROSTER
var buff := {}               # 버프 캐릭터가 팀에 주는 효과
var boon := {}               # 가호 카드로 얻은 효과(이 스테이지 동안만)
var picked: Array = []       # 고른 가호 카드들
var cards: Array = []        # 지금 내놓은 세 장(고르는 중일 때만)
var card_sel := 1
var card_t := 0.0            # 카드가 나타난 뒤 흐른 시간
var card_out := -1.0         # 고른 뒤 사라지는 시간(0 이상이면 사라지는 중)
var party: Array = []        # 조종 가능한 1~3명
var active_i := 0
var auto: Player             # 필드에서 자동으로 싸우는 1명. 오토 자리가 비었으면 null
var assists: Array = []      # 연계 교대로 마무리 일격을 치는 중인 인원
var tag_cd := 0.0
var tag_max := 6.0
var archer_t := 1.0          # 궁수대의 다음 화살까지 남은 시간
var tip := ""                 # 화면 아래에 떠 있는 도움말
var tip_t := 0.0
var tip_wait := 0.0          # 다음 도움말까지 두는 틈
var guest_used := false      # 손님(후드의 인물)이 이미 다녀갔는지. 한 전투에 한 번만 온다
var guest_t := 0.0           # 손님이 머무는 남은 시간
var save_used := false       # 버프의 "한 번 버팀"을 이미 썼는지
var darts: Array = []        # 날아가는 아군의 화살 {pos, dir, h, from, pierce, life, hit(이미 맞힌 적들)}
var shots: Array = []        # 날아가는 적의 화살 {pos, dir, dmg, gate, life}
var chain_t := 0.0           # 연계 교대 버프 남은 시간
var platforms: Array = []    # 올라설 수 있는 발판들 (Rect2: 윗면이 position.y). 스테이지의 platforms 에서 만든다
var map := {}                # 맵 그림(game/maps/<장면>/): {back: [[그림, scroll]], front: [...], gate, plat_l, plat_m, plat_r, post}. 없으면 임시 배경
var front: Node2D            # 인물보다 앞에 그리는 층(전경)
var cutin := {}              # 오의 컷인: {t, dur, p}


func setup() -> void:
	stage = Stages.LIST[stage_id]
	if args.has("spawn"):  # 검증용: 적은 종류의 적만 한 웨이브로 내보낸다 (--spawn=archer,shield,bomber,brute)
		stage = stage.duplicate(true)
		var one: Array = []
		var names: PackedStringArray = args["spawn"].split(",")
		for i in range(names.size()):
			one.append([0.5 + i * 1.5, names[i], 1, 1.0])
		stage["waves"] = [one]
	wave_count = stage["waves"].size()
	if args.has("lead") and Chars.LIST.has(args["lead"]):  # 검증용: 선두 캐릭터를 바꿔서 시작 (--lead=karin)
		var keys: Array = ["adel", "karin", "lia", "elli", "rosetta", "bella", "ersia"]
		keys.erase(args["lead"])
		roster = {"party": [args["lead"], keys[0], keys[1]], "buff": keys[2], "auto": keys[3]}
	if args.has("solo"):  # 검증용: 조종 한 명만, 버프와 오토 없이 (--solo)
		roster = {"party": [roster["party"][0]], "buff": "", "auto": ""}
	buff = {}  # 버프 캐릭터의 "지원" 스테이터스만큼 효과가 커진다
	if roster["buff"] != "":  # 버프 자리는 비어 있을 수 있다
		var sup: float = Growth.bonus(roster["buff"])["sup"]
		for k in Chars.LIST[roster["buff"]]["buff"].keys():
			buff[k] = Chars.LIST[roster["buff"]]["buff"][k] * sup
	gate_max = roundf(stage["gate_hp"] * (1.0 + buff.get("gate", 0.0)) * (1.0 + Domain.GATE_PER_LV * Domain.lv("gate")))
	gate_hp = gate_max
	_build_platforms()
	_load_map()
	if args.has("sheet"):
		_build_sheet()
		return
	enemy_layer = Node2D.new()
	add_child(enemy_layer)
	ghost_layer = Node2D.new()
	add_child(ghost_layer)
	var hp_mult: float = 1.0 + buff.get("hp", 0.0)
	if roster["auto"] != "":  # 오토 자리는 비어 있을 수 있다(그때 auto 는 null)
		auto = Player.new()
		auto.setup(self, roster["auto"], hp_mult)
		auto.inp = GameInput.new()
		auto.inp.use_keys = false
		auto.mode = "auto"
		auto.position = Vector2(GATE_X + 150.0, GROUND_Y)
		add_child(auto)
	for i in range(roster["party"].size()):
		var m := Player.new()
		m.setup(self, roster["party"][i], hp_mult)
		m.inp = inp
		m.position = Vector2(GATE_X + 300.0, GROUND_Y)
		m.mode = "active" if i == 0 else "bench"
		m.visible = i == 0
		add_child(m)
		party.append(m)
	player = party[0]
	if args.has("fullult"):  # 검증용: 오의 게이지를 채우고 시작
		for m in party:
			m.ult = 100.0
	fx = Fx.new()
	add_child(fx)
	if map.has("front") and not map["front"].is_empty():  # 전경은 인물과 이펙트보다 앞에
		front = Node2D.new()
		front.draw.connect(func() -> void: _draw_layers(front, map["front"]))
		add_child(front)
	cam = Camera2D.new()
	cam.position = Vector2(960, 540)
	add_child(cam)
	cam.make_current()
	_start_wave(0)
	if args.has("cards"):  # 검증용: 바로 가호 카드 고르기
		_offer_cards()


func _start_wave(i: int) -> void:
	wave_i = i
	wave_t = 0.0
	spawn_q = []
	for g in stage["waves"][i]:
		for n in range(g[2]):
			spawn_q.append([g[0] + n * g[3], g[1]])
	spawn_q.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if i > 0 and Domain.lv("repair") > 0 and gate_hp < gate_max:  # 영지의 수리소: 웨이브 사이에 성문을 고친다
		var fixed := minf(gate_max - gate_hp, gate_max * Domain.REPAIR_PER_LV * Domain.lv("repair"))
		gate_hp += fixed
		say(Vector2(GATE_X + 40.0, GROUND_Y - 420.0), "성문 수리 +%d" % int(fixed), Color("9be37a"), 40)
	if auto != null and auto.state == "down":  # 쓰러진 오토는 다음 웨이브에 다시 일어선다
		auto.revive(0.5)
	phase = "intro"
	phase_t = 1.6
	_banner("%s  제 %d 파" % [stage_id, i + 1], 1.6)
	Sfx.play("wave_start")


## 웨이브를 막으면 가호 카드 세 장을 내놓는다. 고를 때까지 전투는 멈춘다
func _offer_cards() -> void:
	cards = Cards.draw3(self)
	if cards.is_empty():
		_start_wave(wave_i + 1)
		return
	card_sel = mini(1, cards.size() - 1)
	card_t = 0.0
	card_out = -1.0
	phase = "cards"
	Sfx.play("ult", 0.5, 1.3)


func _tick_cards(delta: float) -> void:
	card_t += delta
	if card_out >= 0.0:
		card_out += delta
		if card_out >= 0.7:
			cards = []
			_start_wave(wave_i + 1)
	elif args.has("auto") and card_t > 1.0:
		pick_card(card_sel)


## 카드가 다 나타난 뒤에만 고를 수 있다
func cards_ready() -> bool:
	return phase == "cards" and card_out < 0.0 and card_t >= CardPick.STAGGER * cards.size() + 0.4


func pick_card(i: int) -> void:
	if not cards_ready() or i < 0 or i >= cards.size():
		return
	card_sel = i
	Cards.apply(self, cards[i])
	card_out = 0.0
	Sfx.play("ui_ok", 1.0, 0.8)


func _banner(text: String, time: float) -> void:
	banner = text
	banner_t = time


func remaining() -> int:
	return enemies.size() + spawn_q.size()


func _process(delta: float) -> void:
	if args.has("sheet"):
		return
	if paused:
		return
	if phase == "cards":  # 가호 카드를 고르는 동안 전투는 멈춘다
		_tick_cards(delta)
		return
	t += delta
	if args.has("auto"):
		_auto_play()
	inp.poll()
	banner_t -= delta
	gate_flash -= delta

	if not cutin.is_empty():  # 컷인 동안 전투는 멈춘다
		cutin["t"] += delta
		fx.tick(delta * 0.08)
		if cutin["t"] >= cutin["dur"]:
			cutin = {}
		return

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
			e.setup(self, spawn_q.pop_front()[1], WORLD_W + randf_range(60.0, 180.0))
			enemy_layer.add_child(e)
			enemies.append(e)
		_archers(dt)
		_tick_shots(dt)
		_guest(dt)
		_tips(delta)
		if enemies.is_empty() and spawn_q.size() > 0 and spawn_q[0][0] > wave_t + 1.0:
			wave_t = spawn_q[0][0] - 1.0  # 적이 없으면 다음 무리를 앞당긴다
		if gate_hp <= 0.0:
			phase = "lose"
			_banner("성문 함락……", 99.0)
			Sfx.play("lose")
			if args.has("auto"):
				print("RESULT lose %s wave %d gate 0" % [stage_id, wave_i + 1])
			shake(6.0, 0.8)
		elif enemies.is_empty() and spawn_q.is_empty():
			if wave_i + 1 < wave_count:
				_offer_cards()
			else:
				phase = "win"
				rewards = main.on_win()
				_banner("%s 방어 성공" % stage_id, 99.0)
				Sfx.play("win")
				if args.has("auto"):
					print("RESULT win %s gate %d/%d" % [stage_id, int(gate_hp), int(gate_max)])

	_update_roster(dt)
	player.tick(dt)
	for a in assists.duplicate():
		a.tick(dt)
	_drive_auto()
	if auto != null:
		auto.tick(dt)
	for e in enemies:
		e.tick(dt)
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].dead:
			enemies[i].queue_free()
			enemies.remove_at(i)
	fx.bolts = shots
	fx.darts = darts
	_tick_darts(dt)
	fx.tick(delta if dt > 0.0 else delta * 0.08)
	for i in range(ghosts.size() - 1, -1, -1):
		var g: Dictionary = ghosts[i]
		g["life"] -= delta
		if g["life"] <= 0.0:
			g["node"].queue_free()
			ghosts.remove_at(i)
		else:
			var k: float = g["life"] / g["max"]
			g["node"].modulate = Color(g["m"], 0.75) if k > 0.5 else Color(g["s"], 0.55)
	combo_t -= delta
	if combo_t <= 0.0:
		combo = 0

	var target_x := clampf(player.position.x + player.facing * 150.0, 960.0, WORLD_W - 960.0)
	cam.position.x = lerpf(cam.position.x, target_x, 1.0 - exp(-6.0 * delta))
	if shake_t > 0.0:
		shake_t -= delta
		cam.offset = Vector2(randi_range(-1, 1), randi_range(-1, 1)) * shake_mag * 3.0
	else:
		cam.offset = Vector2.ZERO
	queue_redraw()
	if front != null:
		front.queue_redraw()


func hit_box(center: Vector2, size: Vector2, h: Dictionary, dir: float, from: Player) -> void:
	for e in enemies:
		if e.dead:
			continue
		var c: Vector2 = e.position + Vector2(0, -e.def["h"] * 0.5)
		if absf(c.x - center.x) < (size.x + e.def["w"]) * 0.5 and absf(c.y - center.y) < (size.y + e.def["h"]) * 0.5:
			_apply_hit(e, h, dir, from)


## 주변의 적 전체를 때린다 (오의 등)
func hit_all(x: float, radius: float, h: Dictionary, from: Player) -> void:
	for e in enemies:
		if not e.dead and absf(e.position.x - x) < radius:
			_apply_hit(e, h, 1.0 if e.position.x >= x else -1.0, from)


func _apply_hit(e: Enemy, h: Dictionary, dir: float, from: Player) -> void:
	var c: Vector2 = e.position + Vector2(0, -e.def["h"] * 0.5)
	var heavy: bool = h.get("heavy", false)
	Sfx.play("hit_heavy" if heavy else "hit", 1.0 if heavy else 0.8)
	var full := roundf(h["dmg"] * atk_mult(from))
	var dmg: float = e.hurt(full, dir, h["kb"], h["lift"], heavy)
	if dmg < full:  # 방패에 막혔다
		say(c + Vector2(0, -150), "막음", Color("b8b0d8"), 34)
		Sfx.play("block")
	fx.burst(c, 16 if heavy else 7, 900.0 if heavy else 570.0)
	fx.ring(c, 132.0 if heavy else 72.0, false)
	say(c + Vector2(randf_range(-30, 30), -90), str(int(dmg)), Color.WHITE, 66 if heavy else 44)
	combo += 1
	combo_t = 2.4
	stop_t = maxf(stop_t, h.get("stop", 0.0))
	if h.has("shake"):
		shake(h["shake"], 0.22)
	# 오의 게이지: 오의 중에는 차지 않는다. 오토는 오의를 쓰지 않는다
	if from.mode != "auto" and not (from.state == "atk" and from.move.has("ult")):
		from.ult = minf(100.0, from.ult + dmg * 0.45 * from.g["ult"] * (1.0 + boon.get("ult", 0.0)))
	if not from.ground:
		from.hover = minf(0.9, from.hover + 0.2)
		if from.vel.y > 0.0 and not from.move.has("rise"):
			from.vel.y = 0.0


func random_enemy_near(x: float, radius: float) -> Enemy:
	var near: Array = []
	for e in enemies:
		if not e.dead and absf(e.position.x - x) < radius:
			near.append(e)
	return near[randi() % near.size()] if near.size() > 0 else null


func start_cutin(p: Player) -> void:
	cutin = {"t": 0.0, "dur": 0.95, "p": p}
	Sfx.play("ult")
	if args.has("auto"):
		print("CUTIN %.2f %s" % [t, p.key])


## 성문 수리와 아군 회복 (수비형 오의)
func heal_team(gate: float, hp_ratio: float) -> void:
	gate_hp = minf(gate_max, gate_hp + gate)
	for m in party + fielders().slice(1):
		if m.hp > 0.0:
			m.hp = minf(m.max_hp, m.hp + m.max_hp * hp_ratio)
	say(player.position + Vector2(0, -330), "성문 수리 +%d · 아군 회복" % int(gate), Color("9be37a"), 40)
	fx.ring(Vector2(GATE_X, GROUND_Y - 180.0), 360.0, false)


func enemy_died(e: Enemy) -> void:
	Sfx.play("explode" if e.def.has("bomb") else "enemy_die", 0.9)
	kills += 1
	var c: Vector2 = e.position + Vector2(0, -e.def["h"] * 0.5)
	fx.burst(c, 22, 780.0)
	fx.ring(c, 150.0, false)
	if e.def.has("bomb"):  # 폭탄 도깨비: 터진다. 성문에 닿기 전에 쓰러졌다면 주변의 적이 휘말린다
		fx.main_col = Color("ff8a3a")
		fx.sub_col = Color("ffd766")
		fx.burst(c, 40, 1300.0)
		fx.ring(c, 330.0, false)
		shake(4.0, 0.25)
		if not e.at_gate:
			for o in enemies:
				if o != e and not o.dead and absf(o.position.x - e.position.x) < 260.0:
					var d: float = o.hurt(22.0, 1.0 if o.position.x >= e.position.x else -1.0, 300.0, 400.0, true)
					say(o.position + Vector2(0, -o.def["h"] - 30.0), str(int(d)), Color("ffb060"), 44)


## 영지의 성벽 궁수대: 성문 가까이 온 적 가운데 가장 앞선 적을 쏜다
func _archers(dt: float) -> void:
	var l := Domain.lv("archers")
	if l <= 0:
		return
	archer_t -= dt
	if archer_t > 0.0:
		return
	var best: Enemy = null
	for e in enemies:
		if not e.dead and e.position.x < GATE_X + Domain.ARCHER_RANGE and (best == null or e.position.x < best.position.x):
			best = e
	if best == null:
		archer_t = 0.2
		return
	archer_t = Domain.ARCHER_EVERY[l]
	var from := Vector2(GATE_X - 40.0, GROUND_Y - 600.0)
	var to: Vector2 = best.position + Vector2(0, -best.def["h"] * 0.5)
	fx.sub_col = Color("ffe9a8")
	fx.shot(from, to)
	Sfx.play("arrow", 0.6)
	say(to + Vector2(0, -60), str(int(Domain.ARCHER_DMG[l])), Color("ffe9a8"), 34)
	best.hurt(Domain.ARCHER_DMG[l], -1.0, 40.0, 0.0)


## 손님: 오토 자리가 비어 있고 아직 정식 동료가 아닐 때, 성문이 절반 아래로 깎이거나 조종 중인 귀족이 쓰러지면
## 후드를 쓴 인물이 나타나 잠시 함께 싸우고 떠난다 (스토리: 고백 전의 아르시아)
func _guest(dt: float) -> void:
	if guest_t > 0.0:
		guest_t -= dt
		if guest_t <= 0.0 and auto != null:
			say(auto.position + Vector2(0, -330), "……", Color("ffc04a"), 40)
			fx.use(auto.cdef)
			fx.ring(auto.position + Vector2(0, -120), 240.0, false)
			auto.queue_free()
			auto = null
		return
	if guest_used or auto != null or Chars.joined(Chars.GUEST) or args.has("solo"):
		return
	if Stages.ORDER.find(stage_id) < Stages.ORDER.find(Chars.GUEST_FROM):  # 첫 균열(1-5) 전에는 나타나지 않는다
		return
	if gate_hp > gate_max * 0.5 and player.alive():
		return
	guest_used = true
	guest_t = 30.0
	auto = Player.new()
	auto.setup(self, Chars.GUEST, 1.0)
	auto.cdef = auto.cdef.duplicate()
	auto.cdef["name"] = Chars.GUEST_NAME
	auto.inp = GameInput.new()
	auto.inp.use_keys = false
	auto.mode = "auto"
	auto.position = Vector2(clampf(player.position.x - 200.0, GATE_X + 120.0, WORLD_W - 200.0), GROUND_Y)
	add_child(auto)
	fx.use(auto.cdef)
	fx.beam(auto.position + Vector2(0, 12), 1.0, 1080.0, 27.0, 0.3, true)
	fx.ring(auto.position + Vector2(0, -120), 260.0, false)
	_banner("%s 이(가) 나타났다" % Chars.GUEST_NAME, 1.8)


## 전투 도움말: 그 상황이 처음 왔을 때 한 번씩 띄운다(설정에서 끌 수 있다)
func _tips(delta: float) -> void:
	tip_t -= delta
	tip_wait -= delta
	if tip_t > 0.0 or tip_wait > 0.0 or args.has("auto") or args.has("sheet"):
		return
	var want := ""
	if wave_t > 1.0:
		want = "move"
	for e in enemies:
		if not e.dead and Opt.TIPS.has(e.kind) and not Save.data["tips_seen"].has(e.kind) and absf(e.position.x - player.position.x) < 1500.0:
			want = e.kind
		if e.state == "wind" and absf(e.position.x - player.position.x) < 500.0 and Save.data["tips_seen"].has("move"):
			want = "dash" if not Save.data["tips_seen"].has("dash") else want
	var seen: Array = Save.data["tips_seen"]
	if seen.has("move") and seen.has("dash") and not seen.has("skill") and wave_i >= 1:
		want = "skill"
	if seen.has("skill") and not seen.has("tag") and party.size() > 1 and tag_cd <= 0.0 and combo >= 3:
		want = "tag"
	if player.ult >= 100.0 and not seen.has("ult"):
		want = "ult"
	if guest_t > 0.0 and not seen.has("guest"):
		want = "guest"
	if want == "":
		return
	var text := Opt.tip(want)
	if text != "":
		tip = text
		tip_t = 7.0
		tip_wait = 10.0


## 아군의 화살. 닿은 적을 맞히고, pierce 만큼 더 꿰뚫은 뒤 사라진다
func fire(from_pos: Vector2, dir: float, h: Dictionary, from: Player, pierce: int) -> void:
	Sfx.play("bow", 0.7)
	darts.append({"pos": from_pos, "dir": dir, "h": h, "from": from, "pierce": pierce, "life": 0.9, "hit": [], "col": Color(from.cdef["main"])})


func _tick_darts(dt: float) -> void:
	for i in range(darts.size() - 1, -1, -1):
		var d: Dictionary = darts[i]
		var step: float = d["dir"] * 2600.0 * dt
		d["life"] -= dt
		var gone: bool = d["life"] <= 0.0
		for e in enemies:
			if gone or e.dead or d["hit"].has(e):
				continue
			var ex: float = e.position.x
			var lo: float = minf(d["pos"].x, d["pos"].x + step) - e.def["w"] * 0.5
			var hi: float = maxf(d["pos"].x, d["pos"].x + step) + e.def["w"] * 0.5
			if ex >= lo and ex <= hi and d["pos"].y > e.position.y - e.def["h"] - 40.0 and d["pos"].y < e.position.y + 10.0:
				d["hit"].append(e)
				fx.use(d["from"].cdef)
				_apply_hit(e, d["h"], d["dir"], d["from"])
				d["pierce"] -= 1
				if d["pierce"] < 0:
					gone = true
		d["pos"].x += step
		if gone or d["pos"].x < -100.0 or d["pos"].x > WORLD_W + 300.0:
			darts.remove_at(i)


## 적의 화살. 귀족에게 맞거나 성문에 닿으면 사라진다
## wave 가 true 면 땅을 타고 가는 충격파다: 땅에 서 있는 귀족만 맞는다(점프로 피한다)
func shoot(from: Vector2, dir: float, dmg: float, gate_dmg: float, wave := false) -> void:
	Sfx.play("shockwave" if wave else "enemy_shot", 0.8)
	shots.append({"pos": from, "dir": dir, "dmg": dmg, "gate": gate_dmg, "life": 3.0, "wave": wave})


## 적이 부하를 부른다
func call_enemies(kind: String, count: int, x: float) -> void:
	for i in range(count):
		var e := Enemy.new()
		e.setup(self, kind, minf(WORLD_W + 120.0, x + i * 110.0))
		enemy_layer.add_child(e)
		enemies.append(e)


## 살아 있는 보스. 없으면 null
func boss() -> Enemy:
	for e in enemies:
		if not e.dead and e.def.has("boss"):
			return e
	return null


func _tick_shots(dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]
		s["pos"].x += s["dir"] * (780.0 if s["wave"] else 1080.0) * dt
		s["life"] -= dt
		var gone: bool = s["life"] <= 0.0
		for c in fielders():
			var reach: bool = c.ground if s["wave"] else (s["pos"].y > c.position.y - 230.0 and s["pos"].y < c.position.y)
			if not gone and c.alive() and c.mode != "bench" and absf(c.position.x - s["pos"].x) < (70.0 if s["wave"] else 42.0) and reach:
				if c.inv <= 0.0 and c.state != "dash":
					c.hurt(s["dmg"], s["dir"])
					gone = true
		if not gone and s["pos"].x <= GATE_X + 30.0:
			hurt_gate(s["gate"])
			gone = true
		if gone:
			shots.remove_at(i)


func hurt_gate(dmg: float) -> void:
	if phase != "fight":
		return
	gate_hp = maxf(0.0, gate_hp - dmg)
	Sfx.play("gate_hit")
	gate_flash = 0.2
	shake(2.0, 0.12)
	fx.burst(Vector2(GATE_X + 18.0, GROUND_Y - 120.0), 6, 420.0)


func on_hurt(p: Player, dmg: float) -> void:
	if p == player:
		combo = 0
		shake(3.0, 0.18)
	fx.burst(p.position + Vector2(0, -120), 10, 660.0)
	say(p.position + Vector2(0, -252), str(int(dmg)), Color("ff8a8a"), 48)


# ── 전투 명단 ──

## 공격력 배율: 캐릭터 고유 × 버프 캐릭터 × 연계 교대
func atk_mult(from: Player) -> float:
	return from.cdef["atk"] * from.g["atk"] * (1.0 + buff.get("atk", 0.0)) * (1.0 + buff.get("vuln", 0.0)) * (1.0 + Domain.BANNER_PER_LV * Domain.lv("banner")) * (1.25 if chain_t > 0.0 else 1.0) * (1.0 + boon.get("atk", 0.0))


func skill_cd_mult() -> float:
	return (1.0 - buff.get("cd", 0.0)) * (1.0 - minf(0.5, boon.get("cd", 0.0)))


## 적이 노릴 수 있는 가장 가까운 아군 (조종 중인 귀족과 오토)
## 지금 필드에 나와 있는 귀족들: 조종 중인 한 명과, 있으면 오토
func fielders() -> Array:
	return [player, auto] if auto != null else [player]


func nearest_target(pos: Vector2) -> Player:
	var best: Player = null
	for c in fielders():
		if c.alive() and (best == null or absf(c.position.x - pos.x) < absf(best.position.x - pos.x)):
			best = c
	return best


func _update_roster(dt: float) -> void:
	tag_cd -= dt
	chain_t -= dt
	# 대기 인원: 숨을 고르며 회복, 쓰러졌다면 일정 시간 뒤 복귀
	for m in party:
		if m.mode != "bench":
			continue
		m.skill_cds[0] -= dt
		m.skill_cds[1] -= dt
		if m.bench_t > 0.0:
			m.bench_t -= dt
			if m.bench_t <= 0.0:
				m.hp = m.max_hp * 0.5
				say(player.position + Vector2(0, -300), m.cdef["name"] + " 복귀", Color(m.cdef["main"]).lightened(0.4), 34)
		else:
			m.hp = minf(m.max_hp, m.hp + m.max_hp * 0.025 * m.g["regen"] * dt)
	var regen: float = buff.get("regen", 0.0) + boon.get("regen", 0.0)
	if regen > 0.0 and phase == "fight":  # 버프·가호: 전투 중 아군 체력을 서서히 회복
		for c in fielders():
			if c.alive():
				c.hp = minf(c.max_hp, c.hp + c.max_hp * regen * dt)
	if phase != "fight" and phase != "intro":
		return
	var want := -1
	if inp.hit("tag"):
		want = _next_ready(active_i)
	for i in range(party.size()):
		if inp.hit("slot%d" % (i + 1)):
			want = i
	if want < 0 or want == active_i:
		return
	var q: Player = party[want]
	if player.state == "down" or player.state == "hurt":
		return
	if tag_cd > 0.0:
		say(player.position + Vector2(0, -276), "교대 대기 %d초" % ceili(tag_cd), Color("ff8a8a"), 30)
	elif q.hp <= 0.0 or q.bench_t > 0.0 or q.mode != "bench":
		say(player.position + Vector2(0, -276), q.cdef["name"] + " 회복 중", Color("ff8a8a"), 30)
	else:
		_tag(want, false)


func _next_ready(from_i: int) -> int:
	for k in range(1, party.size()):
		var i := (from_i + k) % party.size()
		if party[i].mode == "bench" and party[i].hp > 0.0 and party[i].bench_t <= 0.0:
			return i
	return -1


## 교대: 대기 중인 귀족이 태그 어택과 함께 등장해 조작을 이어받는다
func _tag(i: int, emergency: bool) -> void:
	var p := player
	var q: Player = party[i]
	# 연계 교대: 공격 중이거나 콤보를 잇던 중이면, 물러나는 쪽이 마무리 일격을 남긴다
	var chain := not emergency and (p.state == "atk" or combo >= 5)
	if chain:
		p.mode = "assist"
		p.start_move("g4", 0)
		assists.append(p)
		chain_t = 5.0
	else:
		ghost(p)
		p.mode = "bench"
		p.visible = false
		if emergency:
			p.hp = 0.0
			p.bench_t = 10.0
			p.state = "idle"
	q.position = p.position
	q.facing = p.facing
	q.vel = Vector2.ZERO
	q.ground = p.ground
	q.state = "idle"
	q.inv = 0.7
	q.jumps = 1
	q.mode = "active"
	q.visible = true
	player = q
	active_i = i
	tag_max = 6.0 * (1.0 - buff.get("tag", 0.0)) * (1.0 - minf(0.5, boon.get("tag", 0.0))) * (0.7 if chain else 1.0)
	tag_cd = tag_max
	fx.use(q.cdef)
	fx.beam(q.position + Vector2(0, 12), 1.0, 1080.0, 27.0, 0.3, true)
	fx.ring(q.position + Vector2(0, -120), 210.0, false)
	fx.burst(q.position + Vector2(0, -120), 18, 780.0)
	stop_t = maxf(stop_t, 0.07)
	Sfx.play("tag")
	var label := "긴급 교대 — " if emergency else ("연계 교대 — " if chain else "교대 — ")
	say(q.position + Vector2(0, -312), label + q.cdef["name"], Color(q.cdef["main"]).lightened(0.5), 48 if chain else 40)
	q.start_move("tag", 0)


func assist_done(p: Player) -> void:
	ghost(p)
	assists.erase(p)
	p.mode = "bench"
	p.visible = false


## 쓰러졌을 때. 조종 중인 귀족이면 대기 인원과 긴급 교대한다 (교대했으면 true)
func on_down(p: Player) -> bool:
	if buff.get("save", 0.0) > 0.0 and not save_used:  # 버프: 쓰러질 일격을 한 번 버틴다
		save_used = true
		p.hp = maxf(1.0, p.max_hp * 0.25)
		p.inv = 1.5
		p.state = "hurt"
		fx.main_col = Color("ffe9a8")
		fx.sub_col = Color("7fd8ff")
		fx.ring(p.position + Vector2(0, -120), 300.0, false)
		say(p.position + Vector2(0, -330), "%s 의 가호" % Chars.LIST[roster["buff"]]["name"], Color("ffe9a8"), 44)
		return true
	if p != player:
		return false
	var i := _next_ready(active_i)
	if i < 0:
		return false
	_tag(i, true)
	return true


## 오토 캐릭터의 판단: 가까운 적에게 다가가 기본 공격과 스킬만 쓴다. 적이 없으면 조종 캐릭터 곁에 머문다
func _drive_auto() -> void:
	if auto == null:
		return
	var v: Dictionary = auto.inp.virtual
	for k in v.keys():
		v[k] = false
	if auto.alive() and phase == "fight":
		var best: Enemy = null
		for e in enemies:
			if not e.dead and (best == null or absf(e.position.x - auto.position.x) < absf(best.position.x - auto.position.x)):
				best = e
		var f := Engine.get_process_frames()
		if best != null and absf(best.position.x - auto.position.x) < 720.0:
			var dx := best.position.x - auto.position.x
			var side := "right" if dx > 0.0 else "left"
			if absf(dx) > 120.0 * auto.cdef["reach"]:
				v[side] = true
			else:
				if (dx > 0.0) != (auto.facing > 0.0) and auto.state == "idle":
					v[side] = true
				v["skill"] = auto.skill_cds[0] <= 0.0 and f % 12 < 3
				v["attack"] = f % 12 < 3
		else:
			var home := player.position.x - player.facing * 132.0
			if absf(home - auto.position.x) > 180.0:
				v["right" if home > auto.position.x else "left"] = true
	auto.inp.poll()


func shake(mag: float, time: float) -> void:
	shake_mag = mag * float(Opt.value("shake"))
	shake_t = time


func ghost(p: Player) -> void:
	var r := NobleRig.new()
	r.key = p.key
	r.position = p.position
	ghost_layer.add_child(r)
	r.restore(p.rig.snapshot())
	ghosts.append({"node": r, "life": 0.24, "max": 0.24, "m": Color(p.cdef["main"]), "s": Color(p.cdef["sub"])})


## 발 높이 feet_y 에서 아래로 가장 먼저 닿는 바닥의 y (발판이 없으면 지면)
func floor_under(x: float, feet_y: float) -> float:
	var best := GROUND_Y
	for pl in platforms:
		var r: Rect2 = pl
		if x >= r.position.x and x <= r.end.x and r.position.y >= feet_y - 0.5 and r.position.y < best:
			best = r.position.y
	return best


# 맵 그림 한 장을 읽는다. 게임 폴더(res://) 밖의 그림(검증용 --mapdir)은 파일에서 바로 읽는다
func _map_tex(dir: String, file: String) -> Texture2D:
	var path := dir.path_join(file)
	if path.begins_with("res://"):
		return Ui.picture(path)
	if not FileAccess.file_exists(path):
		return null
	var im := Image.load_from_file(path)
	return ImageTexture.create_from_image(im) if im != null else null


## 스테이지의 "map"(game/maps/<장면>/map.json, 규격은 docs/MAPS.md)을 읽는다. 없으면 임시 배경을 그대로 쓴다.
## 층은 뒤에서 앞 순서. scroll 이 1 보다 크거나 "front": true 인 층은 인물보다 앞에 그린다
func _load_map() -> void:
	map = {}
	var dir: String = args.get("mapdir", "")   # 검증용: --mapdir=<폴더> 로 아직 game/maps/ 에 넣지 않은 그림을 본다
	if dir == "" and stage.has("map"):
		dir = "res://maps/%s" % stage["map"]
	if dir == "" or not FileAccess.file_exists(dir.path_join("map.json")):
		return
	var info = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("map.json")))
	if not (info is Dictionary):
		return
	var back: Array = []
	var fore: Array = []
	for l in info.get("layers", []):
		var tex := _map_tex(dir, l["file"])
		if tex == null:
			continue
		var sc: float = l.get("scroll", 1.0)
		if l.get("front", sc > 1.0):
			fore.append([tex, sc])
		else:
			back.append([tex, sc])
	if back.is_empty():
		return
	map = {"back": back, "front": fore}
	for part in ["gate", "plat_l", "plat_m", "plat_r", "post"]:
		var pt := _map_tex(dir, part + ".png")
		if pt != null:
			map[part] = pt


# 층들을 그린다: 카메라가 1 움직일 때 scroll 만큼만 밀리게 하고, 빈 곳은 같은 그림을 이어 붙인다
func _draw_layers(ci: CanvasItem, layers: Array) -> void:
	var left := (cam.position.x if cam else 960.0) - 960.0
	for l in layers:
		var tex: Texture2D = l[0]
		var w := float(tex.get_width())
		var x := left - fposmod(left * float(l[1]), w)
		while x < left + 1920.0:
			ci.draw_texture(tex, Vector2(roundf(x), 0))
			x += w


# 발밑 그림자: 인물과 적이 배경에 붙어 보이게 한다. 가장자리에 선이 없이 가운데에서 바깥으로 흐려지고, 발이 닿는 선에 붙는다.
# 높이 뜰수록 작고 옅어진다
var shadow_tex: GradientTexture2D

func _shadow(pos: Vector2, width: float) -> void:
	if shadow_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(0.05, 0.03, 0.08, 1.0), Color(0.05, 0.03, 0.08, 0.62), Color(0.05, 0.03, 0.08, 0.18), Color(0.05, 0.03, 0.08, 0.0)])
		shadow_tex = GradientTexture2D.new()
		shadow_tex.gradient = g
		shadow_tex.fill = GradientTexture2D.FILL_RADIAL
		shadow_tex.fill_from = Vector2(0.5, 0.5)
		shadow_tex.fill_to = Vector2(1.0, 0.5)
		shadow_tex.width = 128
		shadow_tex.height = 128
	var fy := floor_under(pos.x, pos.y)
	var k := clampf(1.0 - (fy - pos.y) / 420.0, 0.35, 1.0)
	var w := width * 1.25 * k
	var h := w * 0.17
	draw_texture_rect(shadow_tex, Rect2(pos.x - w * 0.5, fy - h * 0.22, w, h), false, Color(1, 1, 1, 0.36 * k))


func _draw_map() -> void:
	_draw_layers(self, map["back"])
	if map.has("gate"):
		draw_texture(map["gate"], Vector2.ZERO)
		if gate_flash > 0.0:
			draw_texture(map["gate"], Vector2.ZERO, Color(1.0, 0.25, 0.35, minf(0.6, gate_flash * 3.0)))
	for pl in platforms:
		var r: Rect2 = pl
		if map.has("post"):
			var post: Texture2D = map["post"]
			for px in [r.position.x + 36.0, r.end.x - 36.0 - post.get_width()]:
				var py := GROUND_Y - post.get_height()
				while py + post.get_height() > r.position.y + r.size.y:
					var cut := maxf(0.0, r.position.y + r.size.y - py)   # 발판 아랫면 위로 나온 부분은 잘라 낸다
					draw_texture_rect_region(post, Rect2(px, py + cut, post.get_width(), post.get_height() - cut), Rect2(0, cut, post.get_width(), post.get_height() - cut))
					py -= post.get_height()
		if map.has("plat_l") and map.has("plat_m") and map.has("plat_r"):
			var n := int(r.size.x / 60.0)
			for i in range(n):
				var part: Texture2D = map["plat_l"] if i == 0 else (map["plat_r"] if i == n - 1 else map["plat_m"])
				draw_texture(part, Vector2(r.position.x + i * 60.0, r.position.y))
		else:
			draw_rect(r, Color("9c8fb4"))
			draw_rect(Rect2(r.position, Vector2(r.size.x, 6)), Color("c9bcd6"))
	for e in enemies:
		if is_instance_valid(e):
			_shadow(e.position, float(e.def["w"]) * 1.3)
	for p in fielders():
		if is_instance_valid(p) and p.visible:
			_shadow(p.position, 150.0)


func _build_platforms() -> void:
	platforms.clear()
	for d in stage.get("platforms", []):
		platforms.append(Rect2(float(d[0]), GROUND_Y - Scale.tier(int(d[1])), float(d[2]), Scale.PLAT_THICK))


func say(world_pos: Vector2, text: String, color: Color, size: int) -> void:
	main.say(get_viewport().get_canvas_transform() * to_global(world_pos), text, color, size)


func _draw() -> void:
	# 임시 배경. 캐릭터와 이펙트가 돋보이도록 채도와 대비를 낮춘 저녁 성벽.
	# 작게(1/3 크기로) 그린 것을 3배로 키워 보여 준다. 실제 배경 그림이 들어오면 이 함수째로 바꾼다.
	if not map.is_empty():
		_draw_map()
		return
	if args.has("bgtest"):  # 검증용: 채색 배경 위에 도트 인물이 어떻게 보이는지 (--bgtest=gate : game/bg/gate.png 를 화면에 고정해 깐다)
		var bt := Ui.picture("res://bg/%s.png" % args["bgtest"])
		if bt != null:
			var bx0 := (cam.position.x if cam else 960.0) - 960.0
			draw_texture_rect(bt, Rect2(bx0, 0, 1920, 1080), false, Color(0.80, 0.78, 0.82))
			draw_rect(Rect2(bx0, GROUND_Y, 1920, 1080 - GROUND_Y), Color(0.10, 0.08, 0.12, 0.55))
			draw_rect(Rect2(bx0, GROUND_Y, 1920, 3), Color(0.9, 0.85, 0.75, 0.5))
			return
	var k := 3.0
	var ww := WORLD_W / k
	var gy := GROUND_Y / k
	var gx := GATE_X / k
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var x0 := -40.0
	var w := ww + 80.0
	var bands := [Color("4a4a78"), Color("5a5488"), Color("70609a"), Color("8c6ea6"), Color("a87fa8"), Color("c394a6")]
	for i in range(bands.size()):
		draw_rect(Rect2(x0, i * 36.0, w, 37.0), bands[i])
	var cx := cam.position.x / k if cam else 320.0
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
	draw_rect(Rect2(x0, gy, w, 80.0), Color("2e2a4a"))
	draw_rect(Rect2(x0, gy, w, 2.0), Color("6a5f98"))
	for i in range(int(w / 64.0)):
		draw_rect(Rect2(x0 + i * 64.0 + 10.0, gy + 18.0 + (i % 3) * 14.0, 40.0, 1.0), Color("3b3660"))
	var stone := Color("c9bcd6")
	var stone_d := Color("9c8fb4")
	# 발판 (임시 그림: 돌판과 받침)
	for pl in platforms:
		var r: Rect2 = pl
		var px := r.position.x / k
		var py := r.position.y / k
		var pw := r.size.x / k
		draw_rect(Rect2(px + 6.0, py + 8.0, 6.0, gy - py - 8.0), Color("3f3862"))
		draw_rect(Rect2(px + pw - 12.0, py + 8.0, 6.0, gy - py - 8.0), Color("3f3862"))
		draw_rect(Rect2(px, py, pw, 8.0), stone_d)
		draw_rect(Rect2(px, py, pw, 2.0), stone)
		draw_rect(Rect2(px, py + 7.0, pw, 1.0), Color("5c4f86"))
	# 성문 (지켜야 할 것)
	draw_rect(Rect2(x0, 120.0, gx - x0 - 30.0, gy - 120.0), stone_d)
	draw_rect(Rect2(gx - 44.0, 96.0, 56.0, gy - 96.0), stone)
	draw_rect(Rect2(gx - 44.0, 96.0, 8.0, gy - 96.0), stone_d)
	for i in range(4):
		draw_rect(Rect2(gx - 46.0 + i * 16.0, 86.0, 10.0, 10.0), stone)
	draw_colored_polygon(PackedVector2Array([Vector2(gx - 50.0, 86.0), Vector2(gx - 16.0, 40.0), Vector2(gx + 18.0, 86.0)]), Color("5a6fc8"))
	draw_rect(Rect2(gx - 30.0, gy - 70.0, 36.0, 70.0), Color("5a3a2a"))
	draw_rect(Rect2(gx - 30.0, gy - 70.0, 36.0, 3.0), Color("e8c36a"))
	draw_rect(Rect2(gx - 30.0, gy - 40.0, 36.0, 3.0), Color("e8c36a"))
	draw_rect(Rect2(gx - 13.0, gy - 70.0, 2.0, 70.0), Color("3a2418"))
	if gate_flash > 0.0:
		draw_rect(Rect2(gx - 44.0, 96.0, 56.0, gy - 96.0), Color(1.0, 0.25, 0.35, minf(0.6, gate_flash * 3.0)))
	if args.get("sheet", "") == "scale":
		_draw_scale()


# 크기 기준표의 눈금: 60도트 격자, 발판 단(금색), 점프 꼭대기(하늘색), 인물별 목표 키(금색 짧은 선)
func _draw_scale() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(300.0, 0.0, 1620.0, GROUND_Y), Color(0.05, 0.03, 0.06, 0.55))
	var n := 1
	while GROUND_Y - n * Scale.UNIT > 0.0:
		draw_rect(Rect2(300.0, GROUND_Y - n * Scale.UNIT, 1620.0, 1.0), Color(1, 1, 1, 0.10))
		n += 1
	for i in range(1, Scale.MAX_TIER + 1):
		draw_rect(Rect2(300.0, GROUND_Y - Scale.tier(i), 1620.0, 3.0), Color("d9b25f"))
	for h in [241.0, 482.0]:
		for i in range(27):
			draw_rect(Rect2(300.0 + i * 60.0, GROUND_Y - h, 36.0, 2.0), Color("8fd8ff"))
	draw_rect(Rect2(300.0, 120.0, 1620.0, 2.0), Color("ff6a6a"))
	var order: Array = Chars.LIST.keys()
	order.sort_custom(func(a, b): return Chars.LIST[a]["height"] < Chars.LIST[b]["height"])
	for i in range(order.size()):
		var top: float = GROUND_Y - Scale.dots(Chars.LIST[order[i]]["height"])
		draw_rect(Rect2(400.0 + i * 118.0 - 44.0, top - 2.0, 88.0, 2.0), Color("f6e2a6"))


# ── 자세 모음 ──
func _build_sheet() -> void:
	var names := ["idle", "run", "jump", "fall", "dash", "hurt", "g1w", "g1h", "g2h", "g3h", "g4w", "g4h"]
	if args.get("sheet", "") == "enemies":  # --sheet=enemies : 적 종류를 한 줄로 세워 본다
		var kinds: Array = Enemy.TYPES.keys()
		var x := 360.0
		for i in range(kinds.size()):
			var w: float = Enemy.TYPES[kinds[i]]["w"]
			x += w * 0.5
			var e := Enemy.new()
			e.setup(self, kinds[i], x)
			add_child(e)
			if kinds[i] == "bomber" or kinds[i] == "brute" or kinds[i] == "quill":
				e.state = "wind"
			main.label_at(Vector2(x - 70.0, GROUND_Y + 40.0 + (i % 2) * 44.0), Enemy.TYPES[kinds[i]]["name"])
			x += w * 0.5 + 110.0
		return
	if args.get("sheet", "") == "scale":  # --sheet=scale : 크기 기준표. 인물(키 순), 적, 발판 단과 점프 높이를 한 화면에
		platforms.clear()
		var order: Array = Chars.LIST.keys()
		order.sort_custom(func(a, b): return Chars.LIST[a]["height"] < Chars.LIST[b]["height"])
		for i in range(order.size()):
			var c: Dictionary = Chars.LIST[order[i]]
			var r := NobleRig.new()
			r.key = order[i]
			r.position = Vector2(400.0 + i * 118.0, GROUND_Y)
			add_child(r)
			r.pose = Anims.pose("idle")
			r.apply()
			main.label_at(Vector2(r.position.x - 50.0, GROUND_Y + 14.0 + (i % 2) * 62.0), "%s\n%dcm · %d" % [c["name"], c["height"], Scale.dots(c["height"])], 22)
		var ex := [["grunt", 1400.0], ["brute", 1560.0], ["boss", 1780.0]]
		for i in range(ex.size()):
			var e := Enemy.new()
			e.setup(self, ex[i][0], ex[i][1])
			add_child(e)
			var d: Dictionary = Enemy.TYPES[ex[i][0]]
			main.label_at(Vector2(ex[i][1] - 60.0, GROUND_Y + 14.0 + (i % 2) * 62.0), "%s\n%d" % [d["name"], int(d["h"])], 22)
		for n in range(1, Scale.MAX_TIER + 1):
			main.label_at(Vector2(306.0, GROUND_Y - Scale.tier(n) - 34.0), "발판 %d단  %d" % [n, int(Scale.tier(n))], 24, Color("f6e2a6"))
		main.label_at(Vector2(1210.0, GROUND_Y - 241.0 - 30.0), "점프 꼭대기 241", 20, Color("8fd8ff"))
		main.label_at(Vector2(1210.0, GROUND_Y - 482.0 - 30.0), "2단 점프 꼭대기 482", 20, Color("8fd8ff"))
		main.label_at(Vector2(306.0, 124.0), "이 위는 HUD 자리 (지면 위 750)", 20, Color("ff9a9a"))
		main.label_at(Vector2(700.0, 60.0), "크기 기준표  —  눈금 1칸 = 60도트, 170cm = 236도트", 30, Color("f6e2a6"))
		return
	if args.get("sheet", "1").contains(","):  # --sheet=hsw,hsm,hsh : 적은 자세만
		names = Array(args["sheet"].split(","))
	if args.get("sheet", "") == "run":  # --sheet=run : 달리기 10장
		names = ["run0", "run1", "run2", "run3", "run4", "run5", "run6", "run7", "run8", "run9"]
	for i in range(names.size()):
		var r := NobleRig.new()
		r.key = args.get("lead", "adel")
		r.position = Vector2(180.0 + (i % 6) * 312.0, 450.0 + (i / 6) * 450.0)
		add_child(r)
		if names[i].begins_with("run"):
			r.pose = Anims.run_pose(int(names[i].substr(3)) if names[i].length() > 3 else 1)
		else:
			r.pose = Anims.pose(names[i])
		r.apply()
		main.label_at(r.position + Vector2(-40, 20), names[i])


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
	if absf(dx) > 138.0:
		inp.virtual["right" if dx > 0.0 else "left"] = true
	else:
		if (dx > 0.0) != (player.facing > 0.0) and player.state == "idle":
			inp.virtual["right" if dx > 0.0 else "left"] = true
		var f := Engine.get_process_frames()
		inp.virtual["attack"] = f % 8 < 3
		inp.virtual["skill"] = f % 240 < 3
		inp.virtual["skill2"] = f % 240 > 120 and f % 240 < 124
		inp.virtual["ult"] = player.ult >= 100.0 and f % 6 < 2
		inp.virtual["dash"] = best.state == "wind" and best.st < 0.15 and f % 4 < 2
		inp.virtual["tag"] = f % 300 < 3  # 가끔 교대해 본다
