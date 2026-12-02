extends Node2D
## 전투 캐릭터 시험 장면.
## 전투 화면은 640×360 도트로 그려 정수 배율(1080p 에서 3배)로 키우고, 글자 같은 UI 는 그 위에 고해상도로 얹는다.
## 조작: A/D 이동, Space 점프(2단), J 공격(4연타), W+J 띄우기, K 스킬, Shift 대시
## 실행 옵션(-- 뒤에): --demo 자동 시연, --sheet 자세 모음, --shot=<파일> --shot-frame=<n> 화면 저장 후 종료

var world: World
var font: Font
var hud: CanvasLayer
var combo_label: Label
var args := {}
var frames := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	font = load("res://fonts/NexonLv1Gothic-Bold.otf")

	var box := SubViewportContainer.new()
	box.size = Vector2(1920, 1080)
	box.stretch = true
	box.stretch_shrink = 3
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(box)
	var vp := SubViewport.new()
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.snap_2d_transforms_to_pixel = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	box.add_child(vp)

	hud = CanvasLayer.new()
	add_child(hud)
	if not args.has("sheet"):
		var help := _label("전투 캐릭터 시험  —  4등신 도트, 부위별 그림 + 뼈대 + 이펙트\nA/D 이동   Space 점프   J 공격   W+J 띄우기   K 스킬   Shift 대시", 28, Color.WHITE)
		help.position = Vector2(36, 26)
		hud.add_child(help)
		combo_label = _label("", 96, Color("ffe45c"))
		combo_label.position = Vector2(1520, 220)
		hud.add_child(combo_label)

	world = World.new()
	world.main = self
	world.args = args
	vp.add_child(world)
	world.setup()


func _process(_delta: float) -> void:
	frames += 1
	if args.has("shot") and frames == int(args.get("shot-frame", "20")):
		get_viewport().get_texture().get_image().save_png(args["shot"])
		get_tree().quit()


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	var s := LabelSettings.new()
	s.font = font
	s.font_size = size
	s.font_color = color
	s.outline_size = maxi(6, size / 6)
	s.outline_color = Color(0.1, 0.04, 0.18, 0.95)
	l.label_settings = s
	l.text = text
	return l


func set_combo(n: int) -> void:
	combo_label.text = "%d HIT" % n if n >= 2 else ""


func label_at(pos: Vector2, text: String) -> void:
	var l := _label(text, 28, Color.WHITE)
	l.position = pos
	hud.add_child(l)


func say(screen_pos: Vector2, text: String, color: Color, size: int) -> void:
	var l := _label(text, size, color)
	l.position = screen_pos - Vector2(size * 0.3 * text.length(), size)
	hud.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 80.0, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.55).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)
