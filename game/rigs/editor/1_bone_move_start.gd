@tool
extends EditorScript
## 뼈만 옮기기 ① 시작: 지금 그림·뼈 위치를 기억한다.
## 이 파일을 스크립트 편집기에서 열고 파일 → 실행(Ctrl+Shift+X). 그다음 뼈를 마음대로 옮기고 ② 끝을 실행한다.

const BoneOnly := preload("res://rigs/editor/bone_only.gd")


func _run() -> void:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		push_warning("열려 있는 장면이 없습니다.")
		return
	Engine.set_meta("bone_only_scene", root.scene_file_path)
	Engine.set_meta("bone_only_snap", BoneOnly.snapshot(root))
	print("[뼈만 옮기기] 시작: %s 의 위치를 기억했습니다. 이제 뼈를 옮기고 2_bone_move_finish.gd 를 실행하세요." % root.scene_file_path)
