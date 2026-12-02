@tool
extends RefCounted
## "그림은 그대로 두고 뼈만 옮기기" 도우미. 편집기 도구 1_뼈만옮기기_시작.gd / 2_뼈만옮기기_끝.gd 가 쓴다 (docs/RIG_GUIDE.md).
## 시작할 때 장면 안 모든 뼈·그림의 화면 위치를 기억해 두고, 끝낼 때
##   - 직접 옮긴 뼈(부모 기준 위치가 바뀐 뼈)는 새 자리에 두고
##   - 나머지 뼈와 그림은 기억해 둔 화면 위치로 되돌린다(부모가 움직여도 제자리)
##   - 모든 뼈의 기본 자세(rest)를 지금 자리로 맞춘다(Polygon2D 가중치 그림이 비틀리지 않게)

const EPS := 0.01


## 편집기 한가운데에 알림 창을 띄운다(출력 창이 닫혀 있어도 보이게). 출력 창에도 같은 글을 남긴다
static func tell(text: String) -> void:
	print("[뼈만 옮기기] " + text)
	var d := AcceptDialog.new()
	d.title = "뼈만 옮기기"
	d.dialog_text = text
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)
	EditorInterface.popup_dialog_centered(d)


static func snapshot(root: Node) -> Dictionary:
	var snap := {}
	for n in _all(root):
		snap[root.get_path_to(n)] = {"local": n.transform, "global": n.global_transform}
	return snap


## 되돌릴 목록: [노드, 속성, 지금 값, 새 값]
static func plan(root: Node, snap: Dictionary) -> Array:
	var out: Array = []
	var final := {}   # 노드 → 끝난 뒤의 화면 변환
	for n in _all(root):   # 부모가 먼저 나오는 순서
		var p: Node = n.get_parent()
		var parent_g: Transform2D = final[p] if final.has(p) else (p.global_transform if p is Node2D else Transform2D.IDENTITY)
		var s = snap.get(root.get_path_to(n))
		var new_local: Transform2D = n.transform
		if s == null:
			final[n] = parent_g * new_local
		elif n is Bone2D and not _same(n.transform, s["local"]):
			final[n] = parent_g * new_local       # 직접 옮긴 뼈: 새 자리 그대로
		else:
			final[n] = s["global"]                # 나머지: 화면 위치 그대로
			new_local = parent_g.affine_inverse() * s["global"]
		if not _same(new_local, n.transform):
			out.append([n, "transform", n.transform, new_local])
		if n is Bone2D:
			var rest := Transform2D(n.rest.get_rotation(), new_local.origin)
			if not _same(rest, n.rest):
				out.append([n, "rest", n.rest, rest])
	return out


static func moved_bones(root: Node, snap: Dictionary) -> Array:
	var names: Array = []
	for n in _all(root):
		var s = snap.get(root.get_path_to(n))
		if n is Bone2D and s != null and not _same(n.transform, s["local"]):
			names.append(String(n.name))
	return names


static func _all(root: Node) -> Array:
	var out: Array = []
	var stack: Array = [root]
	while stack.size() > 0:
		var n: Node = stack.pop_front()
		for c in n.get_children():
			if c is Node2D:
				out.append(c)
			stack.append(c)
	return out


static func _same(a: Transform2D, b: Transform2D) -> bool:
	return a.origin.distance_to(b.origin) < EPS and a.x.distance_to(b.x) < EPS * 0.01 and a.y.distance_to(b.y) < EPS * 0.01
