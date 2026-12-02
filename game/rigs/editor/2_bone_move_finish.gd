@tool
extends EditorScript
## 뼈만 옮기기 ② 끝: 옮긴 뼈는 새 자리에 두고, 그림과 나머지 뼈는 ① 시작 때 자리로 되돌린다. 기본 자세(rest)도 새 자리로 맞춘다.
## 스크립트 편집기에서 파일 → 실행(Ctrl+Shift+X). 되돌리기(Ctrl+Z) 한 번으로 취소할 수 있다.

const BoneOnly := preload("res://rigs/editor/bone_only.gd")


func _run() -> void:
	var root := EditorInterface.get_edited_scene_root()
	if root == null or not Engine.has_meta("bone_only_snap") or Engine.get_meta("bone_only_scene") != root.scene_file_path:
		BoneOnly.tell("먼저 이 장면에서 1_bone_move_start.gd 를 실행하세요.")
		return
	var snap: Dictionary = Engine.get_meta("bone_only_snap")
	var moved := BoneOnly.moved_bones(root, snap)
	var todo := BoneOnly.plan(root, snap)
	var ur := EditorInterface.get_editor_undo_redo()
	ur.create_action("뼈만 옮기기")
	for t in todo:
		ur.add_do_property(t[0], t[1], t[3])
		ur.add_undo_property(t[0], t[1], t[2])
	ur.commit_action()
	Engine.remove_meta("bone_only_snap")
	BoneOnly.tell(("끝: 옮긴 뼈 %s.\n그림과 다른 뼈는 제자리로 되돌렸습니다. Ctrl+S 로 저장하세요." % [moved]) if moved.size() > 0 else "옮긴 뼈가 없습니다. 시작 뒤에 뼈를 옮기고 다시 실행하세요.")
