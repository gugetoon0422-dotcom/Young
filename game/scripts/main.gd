extends Node2D
## 전투 캐릭터 제작 방식 시험 장면.
## 조작: A/D 이동, Space 점프(2단), J 공격(4연타), W+J 띄우기, K 스킬, Shift 대시
## 실행 옵션(-- 뒤에): --demo 자동 시연, --sheet 자세 모음, --shot=<파일> --shot-frame=<n> 화면 저장 후 종료

const WORLD_W := 3200.0
const GROUND_Y := 880.0

var inp := GameInput.new()
var fx: Fx
var player: Player
var cam: Camera2D
var dummies: Array = []
var ghosts: Array = []
var ghost_layer: Node2D
var text_layer: Node2D
var font: Font
var stop_t := 0.0
var shake_t := 0.0
var shake_mag := 0.0
var combo := 0
var combo_t := 0.0
var combo_label: Label
var t := 0.0
var frames := 0
var args := {}
var demo: Array = []
var sheet_mode := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	font = load("res://fonts/NexonLv1Gothic-Bold.otf")
	sheet_mode = args.has("sheet")

	if sheet_mode:
		_build_sheet()
		return

	for x in [1150.0, 1310.0, 1470.0]:
		var d := Dummy.new()
		d.position = Vector2(x, GROUND_Y)
		d.home_x = x
		add_child(d)
		dummies.append(d)
	ghost_layer = Node2D.new()
	add_child(ghost_layer)
	player = Player.new()
	player.main = self
	player.inp = inp
	player.position = Vector2(520.0, GROUND_Y)
	add_child(player)
	fx = Fx.new()  # 밝은 하늘 위에서도 색이 살도록 일반 합성으로 그린다
	add_child(fx)
	text_layer = Node2D.new()
	add_child(text_layer)
	cam = Camera2D.new()
	cam.position = Vector2(960, 540)
	add_child(cam)
	cam.make_current()

	var hud := CanvasLayer.new()
	add_child(hud)
	var help := _label("전투 캐릭터 제작 방식 시험  —  부위별 그림 + 뼈대\nA/D 이동   Space 점프   J 공격   W+J 띄우기   K 스킬   Shift 대시", 30, Color.WHITE)
	help.position = Vector2(40, 30)
	hud.add_child(help)
	combo_label = _label("", 96, Color("ffe45c"))
	combo_label.position = Vector2(1500, 250)
	hud.add_child(combo_label)

	if args.has("demo"):
		demo = _demo_script()


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	var s := LabelSettings.new()
	s.font = font
	s.font_size = size
	s.font_color = color
	s.outline_size = maxi(6, size / 6)
	s.outline_color = Color(0.12, 0.04, 0.2, 0.95)
	l.label_settings = s
	l.text = text
	return l


func _process(delta: float) -> void:
	frames += 1
	if args.has("shot") and frames == int(args.get("shot-frame", "20")):
		get_viewport().get_texture().get_image().save_png(args["shot"])
		get_tree().quit()
		return
	if sheet_mode:
		return
	t += delta
	_run_demo()
	inp.poll()

	var dt := delta
	if stop_t > 0.0:  # 히트스톱: 타격 순간 세계를 잠깐 멈춘다
		stop_t -= delta
		dt = 0.0
	player.tick(dt)
	for d in dummies:
		d.tick(dt, GROUND_Y)
	fx.tick(delta if dt > 0.0 else delta * 0.1)
	for i in range(ghosts.size() - 1, -1, -1):
		var g: Dictionary = ghosts[i]
		g["life"] -= delta
		if g["life"] <= 0.0:
			g["node"].queue_free()
			ghosts.remove_at(i)
		else:
			g["node"].modulate.a = g["life"] / g["max"] * 0.6
	combo_t -= delta
	if combo_t <= 0.0:
		combo = 0
	combo_label.text = "%d HIT" % combo if combo >= 2 else ""

	var target_x := clampf(player.position.x + player.facing * 140.0, 960.0, WORLD_W - 960.0)
	cam.position.x = lerpf(cam.position.x, target_x, 1.0 - exp(-6.0 * delta))
	if shake_t > 0.0:
		shake_t -= delta
		cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_mag
	else:
		cam.offset = Vector2.ZERO
	queue_redraw()

	if args.has("demo") and t > 7.4:
		get_tree().quit()


func hit_box(center: Vector2, size: Vector2, h: Dictionary, dir: float, from: Player) -> void:
	for d in dummies:
		var c: Vector2 = d.position + Vector2(0, -110)
		if absf(c.x - center.x) < (size.x + 90.0) * 0.5 and absf(c.y - center.y) < (size.y + 220.0) * 0.5:
			d.hurt(dir, h["kb"], h["lift"])
			fx.burst(c, Player.COLOR, 14 if h.get("heavy", false) else 7, 900.0 if h.get("heavy", false) else 620.0)
			fx.ring(c, Player.COLOR, 130.0 if h.get("heavy", false) else 80.0, false)
			say(c + Vector2(randf_range(-30, 30), -90), str(h["dmg"]), Color.WHITE, 62 if h.get("heavy", false) else 42)
			combo += 1
			combo_t = 2.4
			stop_t = maxf(stop_t, h.get("stop", 0.0))
			if h.has("shake"):
				shake_mag = h["shake"]
				shake_t = 0.2
			if not from.ground:  # 공중에서 맞히면 떠 있는 시간이 이어진다
				from.hover = minf(0.9, from.hover + 0.2)
				if from.vel.y > 0.0 and not from.move.has("rise"):
					from.vel.y = 0.0


func ghost(p: Player, color: Color) -> void:
	var holder := Node2D.new()
	holder.position = p.position
	holder.scale = Vector2(Player.VISUAL_SCALE, Player.VISUAL_SCALE)
	holder.modulate = Color(color.r * 1.6, color.g * 1.2, color.b * 1.4, 0.6)
	var r := NobleRig.new()
	holder.add_child(r)
	ghost_layer.add_child(holder)
	r.restore(p.rig.snapshot())
	ghosts.append({"node": holder, "life": 0.28, "max": 0.28})


func say(pos: Vector2, text: String, color: Color, size: int) -> void:
	var l := _label(text, size, color)
	l.position = pos - Vector2(size * 0.3 * text.length(), size)
	text_layer.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 90.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


func sfx_swing() -> void:
	pass  # 소리는 이번 시험 범위 밖


func _draw() -> void:
	# 임시 배경: 하늘, 먼 산, 땅
	var x0 := -200.0
	var x1 := WORLD_W + 200.0
	draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, 900), Vector2(x0, 900)]),
		PackedColorArray([Color("5f9dff"), Color("5f9dff"), Color("ffd9c0"), Color("ffd9c0")]))
	var cx := cam.position.x if cam else 960.0
	for layer in range(2):
		var par := 0.75 - layer * 0.3
		var pts := PackedVector2Array([Vector2(x0, 900)])
		var x := x0
		while x <= x1:
			var wx := (x - cx * par) * (0.0022 + layer * 0.0012) + layer * 7.0
			pts.append(Vector2(x, 700.0 - layer * -60.0 - (230.0 - layer * 90.0) * (0.55 + 0.45 * sin(wx * 1.3) * 0.5 + 0.3 * sin(wx * 2.7 + 1.3))))
			x += 40.0
		pts.append(Vector2(x1, 900))
		draw_colored_polygon(pts, Color("b9a6e8") if layer == 0 else Color("7fb48a"))
	draw_rect(Rect2(x0, GROUND_Y - 12.0, x1 - x0, 400.0), Color("7fd070"))
	draw_rect(Rect2(x0, GROUND_Y - 4.0, x1 - x0, 44.0), Color("f0d9a8"))
	for e in [player] + dummies:
		if e:
			draw_set_transform(Vector2(e.position.x, GROUND_Y + 14.0), 0.0, Vector2(1.0, 0.2))
			draw_circle(Vector2.ZERO, 62.0, Color(0.1, 0.04, 0.2, 0.28))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ── 자세 모음: 주요 자세를 한 화면에 늘어놓아 확인한다 ──
func _build_sheet() -> void:
	var bg := ColorRect.new()
	bg.color = Color("3a2f6a")
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	var names := ["idle", "run", "jump", "fall", "dash", "g1w", "g1h", "g2h", "g3h", "g4w", "g4h", "uph"]
	for i in range(names.size()):
		var holder := Node2D.new()
		holder.position = Vector2(170.0 + (i % 6) * 310.0, 480.0 + (i / 6) * 500.0)
		holder.scale = Vector2(0.72, 0.72)
		add_child(holder)
		var r := NobleRig.new()
		holder.add_child(r)
		if names[i] == "run":
			var p := Player.new()
			r.pose = p._run_pose(0.9)
			p.free()
		else:
			r.pose = Anims.pose(names[i])
		r.apply()
		var l := _label(names[i], 30, Color.WHITE)
		l.position = holder.position + Vector2(-40, 20)
		add_child(l)


# ── 자동 시연: 정해진 순서로 입력을 넣는다 ──
func _demo_script() -> Array:
	var s: Array = []
	var press := func(at: float, a: String, hold: float) -> void:
		s.append([at, a, true])
		s.append([at + hold, a, false])
	press.call(0.4, "right", 0.62)
	for at in [1.15, 1.37, 1.6, 1.95]:
		press.call(at, "attack", 0.06)
	press.call(2.9, "right", 0.22)
	press.call(3.25, "up", 0.2)
	press.call(3.3, "attack", 0.06)
	press.call(3.62, "attack", 0.06)
	press.call(3.86, "attack", 0.06)
	press.call(4.12, "jump", 0.06)
	press.call(4.3, "attack", 0.06)
	press.call(4.54, "attack", 0.06)
	press.call(5.5, "left", 0.3)
	press.call(5.56, "dash", 0.06)
	press.call(6.1, "right", 0.12)
	press.call(6.3, "skill", 0.06)
	s.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return s


func _run_demo() -> void:
	while demo.size() > 0 and demo[0][0] <= t:
		var e: Array = demo.pop_front()
		inp.virtual[e[1]] = e[2]
