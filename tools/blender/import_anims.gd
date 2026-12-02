extends SceneTree
## Blender 에서 뽑은 동작 값(export_anims.py 의 json)을 게임의 동작 파일에 넣는다.
## 실행: godot --headless --path game -s ../tools/blender/import_anims.gd -- [캐릭터 키=karin] [json=res://rigs/<키>_blender.json]
## 넣는 곳: game/rigs/<키>_anims.tres (rigs/<키>.tscn 의 Anim 이 쓰는 동작 모음). 같은 이름의 동작은 바꾸고, 다른 동작은 그대로 둔다.
## 키 사이는 '최근접'(한 프레임씩 끊어서) — Blender 에서 본 그대로 나온다.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var key: String = args[0] if args.size() > 0 else "karin"
	var src: String = args[1] if args.size() > 1 else "res://rigs/%s_blender.json" % key
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src))
	var scene: Node = load("res://rigs/%s.tscn" % key).instantiate()
	var lib_path := "res://rigs/%s_anims.tres" % key
	var lib: AnimationLibrary = load(lib_path)
	var fps: float = data["fps"]
	var paths := {}
	for b in scene.find_children("*", "Bone2D", true, false):
		paths[String(b.name)] = String(scene.get_path_to(b))
	for name in data["anims"]:
		var a: Dictionary = data["anims"][name]
		var frames: Array = a["frames"]
		var anim := Animation.new()
		anim.length = frames.size() / fps
		anim.loop_mode = Animation.LOOP_LINEAR if a["loop"] else Animation.LOOP_NONE
		anim.step = 1.0 / fps
		var root := ""
		for b in frames[0]["rot"]:
			if not paths.has(b):
				push_warning("장면에 없는 뼈: " + b)
				continue
			var t := anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(t, paths[b] + ":rotation")
			anim.track_set_interpolation_type(t, Animation.INTERPOLATION_NEAREST)
			anim.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE)
			for i in range(frames.size()):
				anim.track_insert_key(t, i / fps, float(frames[i]["rot"][b]))
			if scene.get_node(paths[b]).get_parent() is Skeleton2D:
				root = b
		if root != "":
			var rb: Bone2D = scene.get_node(paths[root])
			var t := anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(t, paths[root] + ":position")
			anim.track_set_interpolation_type(t, Animation.INTERPOLATION_NEAREST)
			anim.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE)
			for i in range(frames.size()):
				var m: Array = frames[i]["move"]
				# 도트 단위로 반올림해 골반이 도트 칸 사이에 서지 않게 한다
				anim.track_insert_key(t, i / fps, rb.rest.origin + Vector2(roundf(m[0]), roundf(m[1])))
		if lib.has_animation(name):
			lib.remove_animation(name)
		lib.add_animation(name, anim)
		print("  %s: %d프레임 %.2f초%s" % [name, frames.size(), anim.length, " 반복" if a["loop"] else ""])
	print("저장: ", lib_path, " → ", ResourceSaver.save(lib, lib_path))
	scene.free()
	quit()
