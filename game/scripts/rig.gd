class_name NobleRig
extends Node2D
## 부위별 그림을 뼈대에 붙여 움직이는 캐릭터.
## 뼈대의 위치는 자세(Anims 의 관절 각도)로부터 매 프레임 계산하고,
## 머리카락과 치마는 몸의 움직임을 한 박자 늦게 따라오도록 따로 흔든다.

const ART := "res://art/adel/"

# 뼈대: 이름 → [부모, 부모 기준 위치, 방향(+1 위로 선 뼈 / -1 아래로 늘어진 뼈)]
const BONES := {
	"pelvis": ["", Vector2(0, -152), 1.0],
	"torso": ["pelvis", Vector2(0, -6), 1.0],
	"head": ["torso", Vector2(2, -100), 1.0],
	"hair_back": ["head", Vector2(-10, -84), -1.0],
	"lock_f": ["head", Vector2(-34, -62), -1.0],
	"lock_b": ["head", Vector2(-70, -58), -1.0],
	"afu": ["torso", Vector2(14, -86), -1.0],
	"afl": ["afu", Vector2(0, 58), -1.0],
	"wp": ["afl", Vector2(0, 54), -1.0],
	"abu": ["torso", Vector2(-12, -86), -1.0],
	"abl": ["abu", Vector2(0, 58), -1.0],
	"lfu": ["pelvis", Vector2(12, 0), -1.0],
	"lfl": ["lfu", Vector2(0, 74), -1.0],
	"lbu": ["pelvis", Vector2(-12, 0), -1.0],
	"lbl": ["lbu", Vector2(0, 74), -1.0],
	"skirt": ["pelvis", Vector2(0, -24), -1.0],
}
const ORDER := ["pelvis", "torso", "head", "hair_back", "lock_f", "lock_b", "afu", "afl", "wp", "abu", "abl", "lfu", "lfl", "lbu", "lbl", "skirt"]

# 그리는 순서대로: [뼈, 그림 파일, 그림 안의 관절 위치, 밝기]
const SPRITES := [
	["hair_back", "hair_back", Vector2(130, 40), 1.0],
	["abu", "arm_upper", Vector2(26, 10), 0.82],
	["abl", "arm_lower", Vector2(17, 6), 0.82],
	["lbu", "leg_upper", Vector2(18, 6), 0.84],
	["lbl", "leg_lower", Vector2(18, 6), 0.84],
	["lfu", "leg_upper", Vector2(18, 6), 1.0],
	["lfl", "leg_lower", Vector2(18, 6), 1.0],
	["torso", "torso", Vector2(50, 112), 1.0],
	["skirt", "skirt", Vector2(120, 10), 1.0],
	["lock_b", "hair_lock", Vector2(30, 8), 0.9],
	["head", "head", Vector2(95, 178), 1.0],
	["head", "hair_front", Vector2(95, 178), 1.0],
	["lock_f", "hair_lock", Vector2(30, 8), 1.0],
	["wp", "rapier", Vector2(15, 20), 1.0],
	["afu", "arm_upper", Vector2(26, 10), 1.0],
	["afl", "arm_lower", Vector2(17, 6), 1.0],
]

var pose: Dictionary = Anims.pose("idle")
var facing := 1.0
var sprites: Array = []
var xf := {}                 # 뼈 이름 → 계산된 위치·회전
var sway := {"hair_back": 0.0, "lock_f": 0.0, "lock_b": 0.0, "skirt": 0.0}
var sway_v := {"hair_back": 0.0, "lock_f": 0.0, "lock_b": 0.0, "skirt": 0.0}
var frozen := false          # 잔상용: 흔들림을 멈춘다


func _ready() -> void:
	for s in SPRITES:
		var spr := Sprite2D.new()
		spr.texture = load(ART + s[1] + ".png")
		spr.centered = false
		spr.offset = -s[2]
		spr.self_modulate = Color(s[3], s[3], s[3])
		add_child(spr)
		sprites.append(spr)
	apply()


## 몸의 움직임(속도)을 받아 머리카락·치마를 늦게 따라오게 한다
func update_sway(delta: float, vel: Vector2) -> void:
	if frozen:
		return
	var local_vx := vel.x * facing
	var targets := {
		"hair_back": clampf(-local_vx * 0.035 - vel.y * 0.012, -55.0, 40.0),
		"lock_f": clampf(-local_vx * 0.03 - vel.y * 0.01, -50.0, 40.0),
		"lock_b": clampf(-local_vx * 0.04 - vel.y * 0.014, -60.0, 40.0),
		"skirt": clampf(-local_vx * 0.012, -16.0, 12.0),
	}
	var stiff := {"hair_back": 70.0, "lock_f": 110.0, "lock_b": 90.0, "skirt": 150.0}
	for k in sway.keys():
		var acc: float = (targets[k] - sway[k]) * stiff[k] - sway_v[k] * 9.0
		sway_v[k] += acc * delta
		sway[k] += sway_v[k] * delta


func apply() -> void:
	scale = Vector2(facing * pose["sx"], pose["sy"])
	for b in ORDER:
		var def: Array = BONES[b]
		var deg := 0.0
		if sway.has(b):
			deg = sway[b]
			if b != "skirt":
				deg += pose["torso"] + pose["head"]  # 머리가 숙여져도 머리카락은 아래로 늘어진다
		elif pose.has(b):
			deg = pose[b]
		var pos: Vector2 = def[1]
		if b == "pelvis":
			pos += Vector2(pose["px"], pose["py"])
			deg = 0.0
		var local := Transform2D(deg_to_rad(deg) * def[2], pos)
		xf[b] = local if def[0] == "" else xf[def[0]] * local
	for i in range(SPRITES.size()):
		sprites[i].transform = xf[SPRITES[i][0]]


## 무기 끝의 위치 (캐릭터 기준). 참격 이펙트의 기준점으로 쓴다
func weapon_tip() -> Vector2:
	return (xf["wp"] * Vector2(0, 200)) * Vector2(facing, 1.0)


func snapshot() -> Dictionary:
	return {"pose": pose.duplicate(), "sway": sway.duplicate(), "facing": facing}


func restore(s: Dictionary) -> void:
	pose = s["pose"]
	sway = s["sway"]
	facing = s["facing"]
	frozen = true
	apply()
