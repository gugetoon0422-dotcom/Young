class_name NobleRig
extends Node2D
## 부위별 도트 그림을 뼈대에 붙여 움직이는 캐릭터. 단위는 도트.
## 몸의 뼈대는 자세(Anims 의 관절 각도)로 정하고,
## 머리카락·치마·리본은 몸의 움직임을 한 박자 늦게 따라오도록 따로 흔든다.

const ART := "res://art/"

# 뼈대: 이름 → [부모, 부모 기준 위치, 종류]   종류: up 위로 선 뼈 / down 아래로 늘어진 뼈 / chain 흔들리는 사슬
const BONES := {
	"pelvis": ["", Vector2(0, -36), "root"],
	"torso": ["pelvis", Vector2(0, -1), "up"],
	"head": ["torso", Vector2(1, -19), "up"],
	"afu": ["torso", Vector2(4, -15), "down"],
	"afl": ["afu", Vector2(0, 8), "down"],
	"wp": ["afl", Vector2(0, 9), "down"],
	"abu": ["torso", Vector2(-3, -15), "down"],
	"abl": ["abu", Vector2(0, 8), "down"],
	"lfu": ["pelvis", Vector2(3, 0), "down"],
	"lfl": ["lfu", Vector2(0, 16), "down"],
	"lbu": ["pelvis", Vector2(-2, 0), "down"],
	"lbl": ["lbu", Vector2(0, 16), "down"],
	"skirt": ["pelvis", Vector2(0, -4), "chain"],
	"hair1": ["head", Vector2(-6, -8), "chain"],
	"hair2": ["hair1", Vector2(0, 10), "chain"],
	"hair3": ["hair2", Vector2(0, 10), "chain"],
	"rib1": ["pelvis", Vector2(-4, -5), "chain"],
	"rib2": ["rib1", Vector2(0, 7), "chain"],
	"rib3": ["rib2", Vector2(0, 7), "chain"],
	"ribb1": ["pelvis", Vector2(-6, -4), "chain"],
	"ribb2": ["ribb1", Vector2(0, 7), "chain"],
}
const ORDER := ["pelvis", "torso", "head", "afu", "afl", "wp", "abu", "abl", "lfu", "lfl", "lbu", "lbl", "skirt", "hair1", "hair2", "hair3", "rib1", "rib2", "rib3", "ribb1", "ribb2"]

# 흔들리는 뼈: [몸의 좌우 속도에 끌리는 정도, 상하 속도에 끌리는 정도, 되돌아오는 힘, 최대 각도]
const CHAIN := {
	"skirt": [0.05, 0.0, 190.0, 16.0],
	"hair1": [0.16, 0.06, 150.0, 70.0], "hair2": [0.26, 0.10, 90.0, 100.0], "hair3": [0.36, 0.14, 60.0, 130.0],
	"rib1": [0.20, 0.08, 120.0, 80.0], "rib2": [0.32, 0.14, 70.0, 110.0], "rib3": [0.44, 0.18, 46.0, 140.0],
	"ribb1": [0.16, 0.06, 100.0, 70.0], "ribb2": [0.30, 0.12, 56.0, 110.0],
}

# 그리는 순서대로: [뼈, 그림 파일, 그림 안의 관절 위치, 밝기]
const SPRITES := [
	["ribb1", "ribbon_seg", Vector2(2.5, 1), 0.8], ["ribb2", "ribbon_seg", Vector2(2.5, 1), 0.8],
	["hair1", "hair_seg", Vector2(5, 2), 0.86], ["hair2", "hair_seg", Vector2(5, 2), 0.86], ["hair3", "hair_seg", Vector2(5, 2), 0.86],
	["abu", "arm_upper", Vector2(4, 3), 0.8], ["abl", "arm_lower", Vector2(3, 2), 0.8],
	["lbu", "leg_upper", Vector2(3.5, 2), 0.8], ["lbl", "leg_lower", Vector2(3, 2), 0.8],
	["lfu", "leg_upper", Vector2(3.5, 2), 1.0], ["lfl", "leg_lower", Vector2(3, 2), 1.0],
	["torso", "torso", Vector2(7, 20), 1.0],
	["skirt", "skirt", Vector2(17, 2), 1.0],
	["rib1", "ribbon_seg", Vector2(2.5, 1), 1.0], ["rib2", "ribbon_seg", Vector2(2.5, 1), 1.0], ["rib3", "ribbon_seg", Vector2(2.5, 1), 1.0],
	["head", "head", Vector2(10, 17), 1.0],
	["wp", "weapon", Vector2(3, 3), 1.0],
	["afu", "arm_upper", Vector2(4, 3), 1.0], ["afl", "arm_lower", Vector2(3, 2), 1.0],
]

var pose: Dictionary = Anims.pose("idle")
var facing := 1.0
var sprites: Array = []
var xf := {}        # 뼈 이름 → 계산된 위치·회전
var rot := {}       # 뼈 이름 → 화면 기준 회전(라디안)
var sway := {}      # 흔들리는 뼈의 각도(도, 아래로 늘어진 상태가 0, 뒤로 날리면 -)
var sway_v := {}
var frozen := false
var clock := 0.0
var key := "adel"   # 어느 캐릭터의 그림을 쓸지. 트리에 넣기 전에 정한다


func _init() -> void:
	for k in CHAIN.keys():
		sway[k] = 0.0
		sway_v[k] = 0.0


func _ready() -> void:
	for s in SPRITES:
		var spr := Sprite2D.new()
		spr.texture = load(ART + key + "/" + s[1] + ".png")
		spr.centered = false
		spr.offset = -s[2]
		if s[1] == "weapon":  # 무기는 그림 폭이 제각각이라 가로 가운데를 손잡이로 삼는다
			spr.offset = -Vector2(spr.texture.get_width() * 0.5, 3.0)
		spr.self_modulate = Color(s[3], s[3], s[3])
		add_child(spr)
		sprites.append(spr)
	apply()


## 몸의 속도를 받아 머리카락·치마·리본을 늦게 따라오게 한다
func update_sway(delta: float, vel: Vector2) -> void:
	if frozen or delta <= 0.0:
		return
	clock += delta
	var local_vx := vel.x * facing
	var i := 0
	for k in CHAIN.keys():
		var c: Array = CHAIN[k]
		var target := clampf(-local_vx * c[0] - vel.y * c[1], -c[3], c[3] * 0.6)
		target += sin(clock * 2.4 + i * 0.9) * (2.0 + i * 0.4)  # 가만히 있어도 살짝 일렁인다
		var acc: float = (target - sway[k]) * c[2] - sway_v[k] * 8.0
		sway_v[k] += acc * delta
		sway[k] += sway_v[k] * delta
		i += 1


func apply() -> void:
	scale.x = facing
	for b in ORDER:
		var def: Array = BONES[b]
		var parent: String = def[0]
		var parent_rot: float = rot[parent] if parent != "" else 0.0
		var world_rot := 0.0
		var pos: Vector2 = def[1]
		match def[2]:
			"root":
				pos += Vector2(pose["px"], pose["py"])
			"up":
				world_rot = parent_rot + deg_to_rad(pose[b])
			"down":
				world_rot = parent_rot - deg_to_rad(pose[b])
			"chain":
				world_rot = -deg_to_rad(sway[b])  # 부모가 어떻게 기울든 아래로 늘어지고, 흔들림만 더한다
		rot[b] = world_rot
		var local := Transform2D(world_rot - parent_rot, pos)
		xf[b] = local if parent == "" else xf[parent] * local
	for i in range(SPRITES.size()):
		sprites[i].transform = xf[SPRITES[i][0]]


func snapshot() -> Dictionary:
	return {"pose": pose.duplicate(), "sway": sway.duplicate(), "facing": facing}


func restore(s: Dictionary) -> void:
	pose = s["pose"]
	sway = s["sway"]
	facing = s["facing"]
	frozen = true
	apply()
