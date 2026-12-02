extends SceneTree
## 디렉터가 직접 영역을 나누고 리깅해 보는 연습용 장면을 만든다 (Polygon2D + 뼈 가중치 방식).
## 실행: godot --headless --path game -s ../tools/make_diy_scene.gd -- [--force]
## 먼저 python3 tools/make_diy_parts.py 로 안 자른 부위 그림(game/rigs/karin_diy/)을 만든다.
## 출력: game/rigs/karin_diy.tscn (이미 있으면 --force 없이는 덮어쓰지 않는다 — 디렉터가 손본 장면을 지키기 위해)
## 게임은 이 장면을 쓰지 않는다(게임은 rigs/<캐릭터 키>.tscn 만 읽는다). 사용법은 docs/RIG_GUIDE.md 의 "직접 나누고 리깅하기".

const DIR := "res://rigs/karin_diy/"
const OUT := "res://rigs/karin_diy.tscn"
# 그리는 순서(뒤 → 앞). 머리카락은 얼굴 자리가 비어 있어 민머리 위에 덮는다
const ORDER := ["head", "hair", "drape", "arm_a", "leg_a", "leg_b", "body", "sword", "arm_b"]
const NAMES := {"hair": "머리카락", "head": "민머리", "body": "몸통+치마", "arm_a": "팔A(먼 팔, 브로치)", "arm_b": "팔B(무기 든 팔)",
	"drape": "긴 치마", "leg_a": "다리A(먼 다리)", "leg_b": "다리B(가까운 다리)", "sword": "검"}


func _init() -> void:
	if FileAccess.file_exists(OUT) and not OS.get_cmdline_user_args().has("--force"):
		print("이미 있음(덮어쓰지 않음). 정말 다시 만들려면 --force: ", OUT)
		quit()
		return
	var place: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "place.json"))
	var def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/karin/1080/parts.json"))
	var root := Node2D.new()
	root.name = "karin_diy"
	# 뼈대: 게임 뼈대와 같은 이름·위치로 미리 놓아 둔다. 그림은 붙이지 않는다(그림은 가중치로 뼈를 따라간다)
	var skel := Skeleton2D.new()
	skel.name = "Skeleton"
	root.add_child(skel)
	skel.owner = root
	var bones: Dictionary = def["bones"]
	var tips: Dictionary = def.get("bone_tips", {})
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
			var tip := Vector2(tips[b][0], tips[b][1]) if tips.has(b) else Vector2(0, 24)
			bone.set_length(maxf(tip.length(), 4.0))
			bone.set_bone_angle(tip.angle())
			(nodes[parent] if parent != "" else skel).add_child(bone)
			bone.owner = root
			bone.rest = bone.transform
			nodes[b] = bone
			left.erase(b)
	# 부위 그림: 자르지 않은 한 장을 Polygon2D 로. 처음엔 그림 전체를 덮는 네모 하나이고, 디렉터가 UV 편집기에서 영역을 나눈다
	var parts := Node2D.new()
	parts.name = "Parts"
	root.add_child(parts)
	parts.owner = root
	for n in ORDER:
		var p: Dictionary = place[n]
		var w: float = p["size"][0]
		var h: float = p["size"][1]
		var poly := Polygon2D.new()
		poly.name = n
		poly.editor_description = NAMES[n]
		poly.texture = load(DIR + n + ".png")
		poly.position = Vector2(p["pos"][0], p["pos"][1])
		var rect := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
		poly.polygon = rect
		poly.uv = rect
		poly.skeleton = NodePath("../../Skeleton")
		parts.add_child(poly)
		poly.owner = root
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	root.add_child(ap)
	ap.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	print("저장: ", OUT, " → ", ResourceSaver.save(packed, OUT))
	quit()
