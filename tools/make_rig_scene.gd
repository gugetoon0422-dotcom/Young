extends SceneTree
## 캐릭터의 부위 그림을 뼈대에 붙여 둔 작업용 장면을 만든다. 디렉터가 Godot 편집기에서 열어 동작(애니메이션)을 직접 잡는 데 쓴다.
## 실행: godot --headless --path game -s ../tools/make_rig_scene.gd -- <캐릭터 키>
## 출력: game/rigs/<키>.tscn (뼈대와 그림. 이미 있으면 덮어쓰지 않는다. 카린은 디렉터가 직접 리깅하므로 다시 만들지 않는다)
##       game/rigs/<키>_anims.tres (동작 모음. 이미 있으면 건드리지 않는다 → 디렉터가 잡은 동작은 장면을 다시 만들어도 남는다)
## 사용법은 docs/RIG_GUIDE.md

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var key: String = args[0] if args.size() > 0 else "karin"
	var out := "res://rigs/%s.tscn" % key
	# 디렉터가 편집기에서 직접 손본 장면을 덮어쓰지 않도록, 이미 있으면 --force 없이는 만들지 않는다
	if FileAccess.file_exists(out) and not args.has("--force"):
		print("이미 있음(덮어쓰지 않음). 정말 다시 만들려면 --force: ", out)
		quit()
		return
	var dir := "res://art/%s/1080/" % key
	var def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "parts.json"))
	var root := Node2D.new()
	root.name = key
	var skel := Skeleton2D.new()
	skel.name = "Skeleton"
	root.add_child(skel)
	skel.owner = root
	# 뼈: 부모가 먼저 만들어지도록 순서를 잡는다
	var bones: Dictionary = def["bones"]
	var nodes := {}
	var left: Array = bones.keys()
	while left.size() > 0:
		for b in left.duplicate():
			var parent: String = bones[b][0]
			if parent != "" and not nodes.has(parent):
				continue
			var bone := Bone2D.new()
			bone.name = b
			bone.position = Vector2(bones[b][1][0], bones[b][1][1])
			bone.set_autocalculate_length_and_angle(false)
			var tips: Dictionary = def.get("bone_tips", {})
			if tips.has(b):  # 뼈 모양이 팔·다리를 따라가도록 끝점을 parts.json 에서 읽는다 (편집기에서 고르기 쉽게)
				var tip := Vector2(tips[b][0], tips[b][1])
				bone.set_length(maxf(tip.length(), 4.0))
				bone.set_bone_angle(tip.angle())
			else:
				bone.set_length(24.0)
				bone.set_bone_angle(PI / 2.0 if bones[b][2] != "up" and bones[b][2] != "root" else -PI / 2.0)
			(nodes[parent] if parent != "" else skel).add_child(bone)
			bone.owner = root
			bone.rest = bone.transform
			nodes[b] = bone
			left.erase(b)
	# 부위 그림: 그리는 순서는 z_index 로 고정한다(뼈의 부모-자식 순서와 무관하게)
	var order: Array = def["draw_order"]
	for i in range(order.size()):
		var d: Array = order[i]
		var part: Dictionary = def["parts"][d[1]]
		var spr := Sprite2D.new()
		spr.name = "img"
		spr.texture = load(dir + d[1] + ".png")
		spr.centered = false
		spr.offset = -Vector2(part["pivot"][0], part["pivot"][1])
		spr.self_modulate = Color(d[2], d[2], d[2])
		spr.z_as_relative = false
		spr.z_index = i
		nodes[d[0]].add_child(spr)
		spr.owner = root
	# 참고 그림: 달리기 통짜 그림을 반투명하게 깔아 두고 따라 잡을 수 있게 한다 (게임에서는 숨겨진다)
	var ref := Node2D.new()
	ref.name = "Ref"
	ref.modulate = Color(1, 1, 1, 0.45)
	ref.visible = false
	root.add_child(ref)
	ref.owner = root
	for n in range(10):
		var fname := "frame_run_%d" % n
		if not def["parts"].has(fname):
			continue
		var s := Sprite2D.new()
		s.name = fname
		s.texture = load(dir + fname + ".png")
		s.centered = false
		s.offset = -Vector2(def["parts"][fname]["pivot"][0], def["parts"][fname]["pivot"][1])
		s.visible = n == 0
		ref.add_child(s)
		s.owner = root
	# 애니메이션: RESET(기본 자세)만 넣어 둔다. 모든 뼈의 회전과 골반 위치가 기록돼 있어, 복제해서 새 동작을 만들기 쉽다
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	root.add_child(ap)
	ap.owner = root
	var reset := Animation.new()
	reset.length = 0.001
	for b in nodes.keys():
		var path := String(root.get_path_to(nodes[b]))
		var t := reset.add_track(Animation.TYPE_VALUE)
		reset.track_set_path(t, path + ":rotation")
		reset.track_insert_key(t, 0.0, 0.0)
		if bones[b][0] == "":
			var tp := reset.add_track(Animation.TYPE_VALUE)
			reset.track_set_path(tp, path + ":position")
			reset.track_insert_key(tp, 0.0, nodes[b].position)
	var lib_path := "res://rigs/%s_anims.tres" % key
	DirAccess.make_dir_recursive_absolute("res://rigs")
	if not ResourceLoader.exists(lib_path):
		var fresh := AnimationLibrary.new()
		fresh.add_animation("RESET", reset)
		ResourceSaver.save(fresh, lib_path)
	# 기본 자세(RESET)만은 새 뼈 위치에 맞게 매번 새로 넣는다. 다른 동작은 건드리지 않는다
	var lib: AnimationLibrary = load(lib_path)
	if lib.has_animation("RESET"):
		lib.remove_animation("RESET")
	lib.add_animation("RESET", reset)
	ResourceSaver.save(lib, lib_path)
	ap.add_animation_library("", lib)
	var packed := PackedScene.new()
	packed.pack(root)
	print("저장: ", out, " → ", ResourceSaver.save(packed, out))
	quit()
