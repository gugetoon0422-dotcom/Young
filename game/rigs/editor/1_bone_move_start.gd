@tool
extends EditorScript
## 뼈만 옮기기 ① 시작: 지금 그림·뼈 위치를 기억한다.
## 이 파일을 스크립트 편집기에서 열고 파일 → 실행(Ctrl+Shift+X). 그다음 뼈를 마음대로 옮기고 ② 끝을 실행한다.

const BoneOnly := preload("res://rigs/editor/bone_only.gd")


func _run() -> void:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		BoneOnly.tell("열려 있는 장면이 없습니다.\n2D 화면에서 장면(karin.tscn 등)을 연 뒤 다시 실행하세요.")
		return
	Engine.set_meta("bone_only_scene", root.scene_file_path)
	Engine.set_meta("bone_only_snap", BoneOnly.snapshot(root))
	BoneOnly.tell("시작: %s 의 위치를 기억했습니다.\n이제 2D 화면에서 뼈를 옮기고, 다 옮기면 2_bone_move_finish.gd 를 실행하세요." % root.scene_file_path)
