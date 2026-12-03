class_name NobleRig
extends Node2D
## 부위별 도트 그림을 뼈대에 붙여 움직이는 캐릭터.
## 부위 크기·관절 위치·뼈 위치·그리는 순서는 캐릭터마다 다르며 `art/<키>/1080/parts.json` 에서 읽는다
## (규격: docs/ART_PARTS_1080.md). 몸의 뼈대는 자세(Anims 의 관절 각도)로 정하고,
## 머리카락·치마·리본·드레이프 같은 사슬 뼈는 몸의 움직임을 한 박자 늦게 따라오도록 따로 흔든다.

const ART := "res://art/"
const SIZE := "/1080/"       # 1920×1080 화면 규격의 그림 폴더. 그림은 늘이거나 줄이지 않고 도트 그대로 쓴다
const SWAY_VEL := 1.0 / 3.0  # 사슬 뼈의 흔들림 값은 예전(640 기준) 속도에 맞춰져 있어 속도를 1/3로 읽는다

# 사슬 뼈의 흔들림: [몸의 좌우 속도에 끌리는 정도, 상하 속도에 끌리는 정도, 되돌아오는 힘, 최대 각도]
const CHAIN := {
	"skirt": [0.05, 0.0, 190.0, 16.0],
	"drape": [0.10, 0.03, 130.0, 34.0],
	"hair1": [0.16, 0.06, 150.0, 70.0], "hair2": [0.26, 0.10, 90.0, 100.0], "hair3": [0.36, 0.14, 60.0, 130.0],
	"rib1": [0.20, 0.08, 120.0, 80.0], "rib2": [0.32, 0.14, 70.0, 110.0], "rib3": [0.44, 0.18, 46.0, 140.0],
	"ribb1": [0.16, 0.06, 100.0, 70.0], "ribb2": [0.30, 0.12, 56.0, 110.0],
}
const CHAIN_DEFAULT := [0.2, 0.08, 100.0, 80.0]

static var defs := {}        # 캐릭터 키 → 읽어 둔 parts.json

var key := "adel"            # 어느 캐릭터의 그림을 쓸지. 트리에 넣기 전에 정한다
var pose: Dictionary = Anims.pose("idle")
var facing := 1.0
var bones := {}              # 이름 → [부모, 위치, 종류]
var order: Array = []        # 부모가 먼저 오도록 늘어놓은 뼈 이름
var draw_list: Array = []    # [뼈, 부위, 밝기]
var sprites: Array = []
var shown: Array = []         # 지금 각 자리에 끼워져 있는 부위 이름
var tex := {}                # 부위 이름 → 그림
var baked: Array = []        # 각 자리의 그림이 이미 기울여 그려진 각도(라디안). 그만큼은 돌리지 않는다
var xf := {}                 # 뼈 이름 → 계산된 위치·회전
var rot := {}                # 뼈 이름 → 화면 기준 회전(라디안)
var sway := {}               # 사슬 뼈의 각도(도, 아래로 늘어진 상태가 0, 뒤로 날리면 -)
var sway_v := {}
var frozen := false
var full: Sprite2D            # 몸 전체를 한 장으로 그린 그림(통짜 그림)을 보여 주는 자리
var full_name := ""
# 디렉터가 Godot 편집기에서 직접 잡은 동작(rigs/<키>.tscn 의 애니메이션). 지금 상태의 이름과 같은 애니메이션이 있으면 그것을 최우선으로 보여 준다
var scene: Node2D
var ap: AnimationPlayer
var anim_name := ""          # 지금 상태의 동작 이름 (idle, run, g1 …  docs/RIG_GUIDE.md)
var anim_t := 0.0            # 그 동작이 시작된 뒤 흐른 시간(초)
var shin_len := 0.0          # 무릎에서 발바닥까지의 길이
var clock := 0.0


static func load_def(char_key: String) -> Dictionary:
	if not defs.has(char_key):
		var path := ART + char_key + SIZE + "parts.json"
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		assert(parsed is Dictionary, "부위 정보를 읽지 못했습니다: " + path)
		defs[char_key] = parsed
	return defs[char_key]


func _ready() -> void:
	var def := load_def(key)
	for b in def["bones"].keys():
		var v: Array = def["bones"][b]
		bones[b] = [v[0], Vector2(v[1][0], v[1][1]), v[2]]
		if v[2] == "chain" and not sway.has(b):
			sway[b] = 0.0
			sway_v[b] = 0.0
	# 부모가 먼저 계산되도록 순서를 잡는다
	var left: Array = bones.keys()
	while left.size() > 0:
		for b in left.duplicate():
			var parent: String = bones[b][0]
			if parent == "" or order.has(parent):
				order.append(b)
				left.erase(b)
	draw_list = def["draw_order"]
	var shin: Dictionary = def["parts"]["leg_lower"]
	shin_len = shin["size"][1] - shin["pivot"][1] - 1.0
	for d in draw_list:
		var spr := Sprite2D.new()
		spr.centered = false
		sprites.append(spr)
		shown.append("")
		baked.append(0.0)
		_put(sprites.size() - 1, d[1])
		spr.self_modulate = Color(d[2], d[2], d[2])
		add_child(spr)
	full = Sprite2D.new()
	full.centered = false
	full.visible = false
	add_child(full)
	var scene_path := "res://rigs/%s.tscn" % key
	if ResourceLoader.exists(scene_path):
		var packed = load(scene_path)  # 장면이 지워진 그림을 가리키는 등으로 읽히지 않으면 건너뛰고 코드 동작으로 보여 준다
		if packed is PackedScene:
			scene = packed.instantiate()
			scene.visible = false
			add_child(scene)
			ap = scene.get_node_or_null("Anim")
			var ref := scene.get_node_or_null("Ref")
			if ref:
				ref.visible = false  # 따라 그리기용 참고 그림은 게임에서 숨긴다
	apply()


## i 번째 자리에 부위 그림을 끼운다. 관절 위치는 그 부위의 pivot 을 따른다
func _put(i: int, part_name: String) -> void:
	if shown[i] == part_name:
		return
	var part: Dictionary = load_def(key)["parts"][part_name]
	if not tex.has(part_name):
		tex[part_name] = load(ART + key + SIZE + part_name + ".png")
	sprites[i].texture = tex[part_name]
	sprites[i].offset = -Vector2(part["pivot"][0], part["pivot"][1])
	shown[i] = part_name
	baked[i] = deg_to_rad(part.get("baked_deg", 0.0))


## 몸의 속도를 받아 사슬 뼈를 늦게 따라오게 한다
func update_sway(delta: float, vel: Vector2) -> void:
	if frozen or delta <= 0.0:
		return
	clock += delta
	vel *= SWAY_VEL
	var local_vx := vel.x * facing
	var i := 0
	for k in sway.keys():
		var c: Array = load_def(key).get("chain", {}).get(k, CHAIN.get(k, CHAIN_DEFAULT))  # 캐릭터의 parts.json 에 "chain" 값이 있으면 그것이 우선
		var target := clampf(-local_vx * c[0] - vel.y * c[1], -c[3], c[3] * 0.6)
		target += sin(clock * 2.4 + i * 0.9) * (2.0 + i * 0.4)  # 가만히 있어도 살짝 일렁인다
		var acc: float = (target - sway[k]) * c[2] - sway_v[k] * 8.0
		sway_v[k] += acc * delta
		sway[k] += sway_v[k] * delta
		i += 1


func apply() -> void:
	scale.x = facing
	var offs: Dictionary = pose.get("offs", {})
	for b in order:
		var def: Array = bones[b]
		var parent: String = def[0]
		var parent_rot: float = rot[parent] if parent != "" else 0.0
		var world_rot := 0.0
		var pos: Vector2 = def[1]
		if offs.has(b):  # 이 자세에서만 관절 자리를 옮긴다(예: 깊이 숙였을 때 어깨를 몸통 안쪽으로)
			pos += Vector2(offs[b][0], offs[b][1])
		match def[2]:
			"root":
				pos += Vector2(pose["px"], pose["py"])
			"up":
				world_rot = parent_rot + deg_to_rad(pose[b])
			"down":
				world_rot = parent_rot - deg_to_rad(pose[b])
			"chain":
				world_rot = -deg_to_rad(sway.get(b, 0.0))  # 부모가 어떻게 기울든 아래로 늘어지고, 흔들림만 더한다
				var cc: Array = load_def(key).get("chain", {}).get(b, [])
				if cc.size() > 4 and cc[4] > 0.0:  # 다섯째 값이 1 이면 부모(예: 머리)의 기울기를 그대로 따라간다. 머리 전체를 덮는 한 장짜리 머리카락용
					world_rot += parent_rot
		rot[b] = world_rot
		var local := Transform2D(world_rot - parent_rot, pos)
		xf[b] = local if parent == "" else xf[parent] * local
	if pose.has("lift"):  # 낮은 쪽 발이 지면(0)에서 lift 만큼 뜨도록 몸 전체의 높이를 맞춘다
		var low: float = maxf((xf["lfl"] * Vector2(0, shin_len)).y, (xf["lbl"] * Vector2(0, shin_len)).y)
		var dy: float = roundf(-pose["lift"] - low)
		for b in order:
			xf[b].origin.y += dy
	# 손으로 잡은 동작이 있으면 그것을 보여 주고 나머지는 숨긴다
	var use_scene := ap != null and anim_name != "" and ap.has_animation(anim_name)
	if scene:
		scene.visible = use_scene
	if use_scene:
		var a := ap.get_animation(anim_name)
		if ap.assigned_animation != anim_name:
			ap.play(anim_name)
			ap.pause()
		ap.seek(fmod(anim_t, a.length) if a.loop_mode != Animation.LOOP_NONE else minf(anim_t, a.length), true)
		full.visible = false
		for spr in sprites:
			spr.visible = false
		return
	# 통짜 그림: 자세가 "frame" 으로 몸 전체를 그린 한 장을 지정했고 이 캐릭터에 그 그림이 있으면, 부위를 모두 숨기고 그 한 장만 보여 준다.
	# pivot 은 두 발 사이의 지면 지점. 후보가 여럿이면 가진 첫 그림을 쓴다
	var all_parts: Dictionary = load_def(key)["parts"]
	var frame_pick := ""
	var want_frame = pose.get("frame", "")
	for name in (want_frame if want_frame is Array else [want_frame]):
		if name != "" and all_parts.has(name):
			frame_pick = name
			break
	# 통짜 그림 동작: parts.json 의 "frame_anims" 에 지금 동작 이름이 있으면, 흐른 시간에 맞는 장을 보여 준다(자세의 "frame" 보다 우선).
	#   {"g1": {"keys": [[시각(초), 그림 이름], ...], "loop": 되풀이 길이(초, 0 이면 마지막 장에서 멈춤)}}
	var fa: Dictionary = load_def(key).get("frame_anims", {})
	if anim_name != "" and fa.has(anim_name):
		var keys: Array = fa[anim_name]["keys"]
		var loop: float = fa[anim_name].get("loop", 0.0)
		var at: float = fmod(anim_t, loop) if loop > 0.0 else anim_t
		for k in keys:
			if at >= k[0] and all_parts.has(k[1]):
				frame_pick = k[1]
	full.visible = frame_pick != ""
	if frame_pick != "":
		if full_name != frame_pick:
			full_name = frame_pick
			if not tex.has(frame_pick):
				tex[frame_pick] = load(ART + key + SIZE + frame_pick + ".png")
			full.texture = tex[frame_pick]
			full.offset = -Vector2(all_parts[frame_pick]["pivot"][0], all_parts[frame_pick]["pivot"][1])
		for spr in sprites:
			spr.visible = false
		return
	# 자세가 바꿔 끼울 그림을 정했으면 끼운다. 이 캐릭터에 그 그림이 없으면 기본 그림 그대로 둔다
	var swap: Dictionary = pose.get("parts", {})
	var parts: Dictionary = load_def(key)["parts"]
	for i in range(draw_list.size()):
		var want = swap.get(draw_list[i][0], draw_list[i][1])
		var pick: String = draw_list[i][1]
		for name in (want if want is Array else [want]):  # 후보가 여럿이면 이 캐릭터가 가진 첫 그림을 쓴다
			if parts.has(name):
				pick = name
				break
		_put(i, pick)
	# 끼운 그림이 다른 자리까지 포함해 그려진 경우(parts.json 의 "hides": [뼈 이름]) 그 자리는 숨긴다
	var hidden: Array = []
	for i in range(draw_list.size()):
		hidden.append_array(parts[shown[i]].get("hides", []))
	for i in range(draw_list.size()):
		sprites[i].visible = not hidden.has(draw_list[i][0])
	for i in range(draw_list.size()):
		# 그 자세의 기울기대로 미리 그려 둔 그림(baked_deg)은 그 각도만큼 덜 돌려서, 도트가 뭉개지지 않고 그린 그대로 나오게 한다
		sprites[i].transform = xf[draw_list[i][0]] * Transform2D(-baked[i], Vector2.ZERO)


func snapshot() -> Dictionary:
	return {"pose": pose.duplicate(), "sway": sway.duplicate(), "facing": facing, "anim": anim_name, "anim_t": anim_t}


func restore(s: Dictionary) -> void:
	pose = s["pose"]
	sway = s["sway"]
	facing = s["facing"]
	anim_name = s["anim"]
	anim_t = s["anim_t"]
	frozen = true
	apply()
