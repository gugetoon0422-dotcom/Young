extends Node2D
## 게임의 뼈대. 화면 흐름: 타이틀 → 영주의 저택 → (출정) 스테이지 선택 → 편성 → 전투 → 결과 → 스테이지 선택 또는 저택
## 전투 화면은 1920×1080 도트로 그리고, 글자 같은 UI 와 대화 화면은 그 위에 고해상도로 얹는다.
##
## 실행 옵션(-- 뒤에, 검증용):
##   --screen=settings|keys|mansion|nobles|codex|equip|domain|bond|record|stages|formation  그 화면에서 시작      --stage=1-1  바로 전투 시작
##   --solo 조종 한 명만(버프·오토 없이)   --auto 자동 플레이   --fullult 오의 게이지를 채우고 시작   --lead=<키> 선두 캐릭터 지정
##   --flow 타이틀부터 1-1 클리어까지 자동으로 진행해 본다 (--auto 와 함께)
##   --scene=<대본 이름> 그 대화 장면부터 시작 (예: --scene=prologue)   --press=60:enter,120:down 그 프레임에 키 입력   --click=60:300:420 그 프레임에 그 자리를 클릭
##   --mapdir=<폴더> 그 폴더의 맵 그림(map.json)으로 전투   --bgtest=gate 채색 배경(game/bg/) 위 전투 시험   --sheet=scale 크기 기준표(인물 키·적·발판 단)   --sheet=enemies 적 종류 모음   --spawn=archer,shield 그 적들만 내보냄
##   --hurt=<프레임> 그때 체력·성문을 깎음(게이지 확인)   --cards 시작하자마자 가호 카드 고르기를 띄움   --sheet 자세 모음   --shot=<파일> --shot-frame=<n> 화면 저장 후 종료

var vp: SubViewport
var hud_layer: CanvasLayer
var world: World
var hud: Hud
var menus: Menus
var dialogue: Dialogue
var font: Font
var illust := {}
var blur: ShaderMaterial
var card_pick: CardPick
var args := {}
var frames := 0
var stage_id := ""
var flow_t := 0.0
var flow: Array = [[1.0, KEY_ENTER], [1.5, KEY_ENTER], [2.0, KEY_ENTER], [2.6, KEY_RIGHT], [3.2, KEY_DOWN], [3.4, KEY_DOWN], [3.6, KEY_DOWN], [3.8, KEY_RIGHT], [4.4, KEY_ENTER], [5.0, KEY_ENTER]]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	font = load("res://fonts/NexonLv1Gothic-Bold.otf")
	for k in Chars.LIST.keys() + ["greg"]:
		var path := "res://illust/%s.webp" % k
		if ResourceLoader.exists(path):
			illust[k] = load(path)
	Save.load_file()
	Opt.apply()
	Sfx.setup(self)
	Music.setup(self)
	Music.log = args.has("musiclog")

	var box := SubViewportContainer.new()
	box.size = Vector2(1920, 1080)
	box.stretch = true
	box.stretch_shrink = 1
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(box)
	vp = SubViewport.new()
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.snap_2d_transforms_to_pixel = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	box.add_child(vp)
	blur = ShaderMaterial.new()  # 카드 고르기 등에서 전투 화면을 흐리게 한다
	blur.shader = load("res://scripts/blur.gdshader")
	blur.set_shader_parameter("amount", 0.0)
	box.material = blur
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	menus = Menus.new()
	menus.main = self
	menus.font = font
	menus.illust = illust
	hud_layer.add_child(menus)
	dialogue = Dialogue.new()
	dialogue.main = self
	dialogue.font = font
	dialogue.font_light = load("res://fonts/NexonLv1Gothic-Regular.otf")
	dialogue.illust = illust
	dialogue.visible = false
	hud_layer.add_child(dialogue)

	if args.has("scene"):
		play_scene(args["scene"], func() -> void: to_menu("mansion"), true)
	elif args.has("sheet") or args.has("stage"):
		start_battle(args.get("stage", "1-1"))
	else:
		menus.open(args.get("screen", "title"))


## 대화 장면을 보여 주고, 끝나면 done 을 부른다. 이미 본 장면은 건너뛴다(again 이면 다시 본다)
func play_scene(id: String, done: Callable, again := false) -> void:
	var seen: Array = Save.data["seen"]
	if id == "" or (seen.has(id) and not again) or args.has("flow"):
		done.call()
		return
	menus.visible = false
	dialogue.rewards_on = not seen.has(id)  # 이미 본 장면을 다시 볼 때는 유대 같은 보상을 다시 주지 않는다
	var after := func() -> void:
		if not seen.has(id):
			seen.append(id)
			Save.save_file()
		done.call()
	if not dialogue.start(id, after):
		done.call()  # 대본 파일이 아직 없으면 그냥 넘어간다


## 타이틀에서 저택으로: 처음이면 프롤로그를 먼저 본다
func enter_mansion() -> void:
	play_scene("prologue", func() -> void: to_menu("mansion"))


## 편성을 마치고 출전: 스테이지의 전투 전 대화가 있으면 먼저 본다
func go_battle(id: String) -> void:
	play_scene(Stages.LIST[id].get("intro", ""), func() -> void: start_battle(id))


func start_battle(id: String) -> void:
	end_battle()
	stage_id = id
	menus.visible = false
	world = World.new()
	world.main = self
	world.args = args
	world.stage_id = id
	world.roster = Save.data["roster"].duplicate(true)
	vp.add_child(world)
	world.setup()
	if not args.has("sheet"):
		hud = Hud.new()
		hud.world = world
		hud.font = font
		hud.illust = illust
		hud_layer.add_child(hud)
		card_pick = CardPick.new()
		card_pick.world = world
		card_pick.main = self
		hud_layer.add_child(card_pick)


## 스테이지를 막았을 때: 클리어를 기록하고 보상을 준다
func on_win() -> Dictionary:
	var first := not Save.is_cleared(stage_id)
	Save.mark_cleared(stage_id)
	return Growth.grant(stage_id, Save.data["roster"], first)


func end_battle() -> void:
	if world != null:
		world.queue_free()
		world = null
	if hud != null:
		hud.queue_free()
		hud = null
	if card_pick != null:
		card_pick.queue_free()
		card_pick = null
	if blur != null:
		blur.set_shader_parameter("amount", 0.0)
	for c in hud_layer.get_children():  # 남아 있는 피해 숫자 등을 치운다
		if c is Label:
			c.queue_free()


func to_menu(screen: String) -> void:
	end_battle()
	menus.visible = true
	menus.open(screen)


## 지금 틀어야 할 배경음악. 대본이 @bgm 으로 정했으면 그것을 따른다
func _music_want() -> String:
	if dialogue != null and dialogue.active:
		if dialogue.bgm != "":
			return "" if dialogue.bgm == "off" else dialogue.bgm
		return "bond" if dialogue.scene_id.begins_with("bond") else "story"
	if world != null:
		return "boss" if world.boss() != null else "battle"
	if menus != null and menus.visible:
		if menus.screen == "title":
			return "title"
		return "bond" if menus.screen == "bond" else "mansion"
	return ""


func _process(delta: float) -> void:
	frames += 1
	Music.tick(delta, _music_want(), world != null and (world.phase == "win" or world.phase == "lose"))
	if args.has("hurt") and world != null and world.player != null and frames == int(args["hurt"]):  # 검증용: 그 프레임에 체력·성문을 깎는다
		world.player.hp -= world.player.max_hp * 0.27
		world.gate_hp -= world.gate_max * 0.18
	if blur != null:  # 카드 고르는 동안 전투 화면을 흐리게
		var want := 0.0
		if world != null and world.phase == "cards":
			want = clampf(world.card_t / 0.4, 0.0, 1.0) * (1.0 - clampf(world.card_out / 0.6, 0.0, 1.0) if world.card_out >= 0.0 else 1.0)
		blur.set_shader_parameter("amount", want)
	if args.has("flow"):
		flow_t += delta
		while flow.size() > 0 and flow[0][0] <= flow_t:
			handle_key(flow.pop_front()[1])
		if world != null and world.phase == "win" and world.banner_t < 97.0:
			handle_key(KEY_ENTER)
	if args.has("press"):  # 검증용: --press=60:enter,120:down  그 프레임에 그 키를 누른다
		for item in args["press"].split(","):
			var fk: PackedStringArray = item.split(":")
			if int(fk[0]) == frames:  # 실제 키 입력과 같은 길로 보낸다. 키 이름 앞에 - 를 붙이면 뗀다 (예: 100:right,160:-right)
				var up := fk[1].begins_with("-")
				fk[1] = fk[1].trim_prefix("-")
				var kev := InputEventKey.new()
				kev.physical_keycode = {"space": KEY_SPACE, "enter": KEY_ENTER, "up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "esc": KEY_ESCAPE, "b": KEY_B, "r": KEY_R, "e": KEY_E, "tab": KEY_TAB, "c": KEY_C, "o": KEY_O, "back": KEY_BACKSPACE}.get(fk[1], KEY_ENTER)
				kev.pressed = not up
				Input.parse_input_event(kev)
	if args.has("click"):  # 검증용: --click=60:300:420,90:500:600  그 프레임에 그 자리를 마우스 왼쪽으로 누른다
		for item in args["click"].split(","):
			var fc: PackedStringArray = item.split(":")
			if int(fc[0]) == frames:
				var pos := Vector2(float(fc[1]), float(fc[2]))
				get_viewport().warp_mouse(pos)
				var mev := InputEventMouseButton.new()
				mev.button_index = MOUSE_BUTTON_LEFT
				mev.pressed = true
				mev.position = pos
				mev.global_position = pos
				Input.parse_input_event(mev)
	if args.has("shot") and frames == int(args.get("shot-frame", "20")):
		get_viewport().get_texture().get_image().save_png(args["shot"])
		get_tree().quit()


## 입력을 가장 먼저 받는다(_input). Tab 처럼 엔진이 먼저 가져가는 키도 여기서는 온다
func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			handle_key(event.physical_keycode)
			if event.physical_keycode == KEY_TAB:
				get_viewport().set_input_as_handled()
		return
	var left := false
	var right := false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if not mb.pressed:
			return
		left = mb.button_index == MOUSE_BUTTON_LEFT
		right = mb.button_index == MOUSE_BUTTON_RIGHT
		if not left and not right:
			return
	elif not (event is InputEventMouseMotion):
		return
	if dialogue.active:  # 대화: 왼쪽 = 다음, 오른쪽 = 지난 대사
		if left:
			dialogue.key(KEY_ENTER)
		elif right:
			dialogue.key(KEY_B)
	elif world == null or (world.paused and menus.visible):
		menus.mouse(event.position, left, right)
	elif world.phase == "cards" and not world.paused:
		card_pick.mouse(event.position, left)
	elif left and (world.phase == "win" or world.phase == "lose"):
		handle_key(KEY_ENTER)


func handle_key(code: int) -> void:
	if dialogue.active:
		dialogue.key(code)
		return
	if world == null:
		menus.key(code)
		return
	var ok := code == KEY_ENTER or code == KEY_KP_ENTER
	if world.phase == "win":
		if ok or code == KEY_H:  # 전투 뒤 대화가 있으면 보고 나서 돌아간다
			var dest := "stages" if ok else "mansion"
			var outro: String = Stages.LIST[stage_id].get("outro", "")
			end_battle()
			play_scene(outro, func() -> void: to_menu(dest))
	elif world.phase == "lose":
		if ok:
			start_battle(stage_id)
		elif code == KEY_ESCAPE:
			to_menu("stages")
		elif code == KEY_H:
			to_menu("mansion")
	elif world.paused and menus.visible:  # 일시 정지 중에 연 설정 화면
		menus.key(code)
	elif world.paused and hud.show_keys:
		if code == KEY_C or code == KEY_ESCAPE or ok:
			hud.show_keys = false
	elif world.paused:
		if code == KEY_C:
			hud.show_keys = true
		elif code == KEY_O:
			menus.visible = true
			menus.open("settings")
		elif code == KEY_ESCAPE or ok:
			world.paused = false
		elif code == KEY_R:
			start_battle(stage_id)
		elif code == KEY_Q:
			to_menu("stages")
		elif code == KEY_H:
			to_menu("mansion")
	elif world.phase == "cards" and code != KEY_ESCAPE:
		card_pick.key(code)
	elif code == KEY_ESCAPE:
		world.paused = true


func label_at(pos: Vector2, text: String, size := 28, color := Color.WHITE) -> void:
	var l := _label(text, size, color)
	l.position = pos
	hud_layer.add_child(l)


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


func say(screen_pos: Vector2, text: String, color: Color, size: int) -> void:
	var l := _label(text, size, color)
	l.position = screen_pos - Vector2(size * 0.3 * text.length(), size)
	hud_layer.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 80.0, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.55).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)
