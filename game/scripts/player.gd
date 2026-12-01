class_name Player
extends Node2D
## 조작 캐릭터. 상태에 따라 목표 자세를 정하고 뼈대(rig)에 넘긴다.

const SPEED := 660.0
const JUMP := 1280.0
const GRAV := 3300.0
const DASH := 1900.0
const VISUAL_SCALE := 0.56
const COLOR := Color("ff4f8b")

var main: Node
var inp: GameInput
var rig: NobleRig
var vel := Vector2.ZERO
var facing := 1.0
var ground := true
var jumps := 1
var state := "idle"
var st := 0.0
var move_name := ""
var move: Dictionary = {}
var mt := 0.0
var done := {}
var chain_i := 0
var buf := 0.0
var dash_cd := 0.0
var skill_cd := 0.0
var run_phase := 0.0
var land_t := 0.0
var ghost_t := 0.0
var t := 0.0
var hover := 0.8
var ground_y := 880.0


func _ready() -> void:
	rig = NobleRig.new()
	rig.scale = Vector2(VISUAL_SCALE, VISUAL_SCALE)
	var holder := Node2D.new()
	holder.scale = Vector2(VISUAL_SCALE, VISUAL_SCALE)
	add_child(holder)
	holder.add_child(rig)


func start_move(name: String, ci: int) -> void:
	state = "atk"
	move_name = name
	move = Anims.MOVES[name]
	mt = 0.0
	done = {}
	chain_i = ci
	buf = 0.0
	if move.has("rise"):
		vel.y = -move["rise"]
		ground = false
	if move.has("pierce"):
		main.say(global_position + Vector2(0, -330), "로즈 피어스", Color("ffc2d6"), 40)


func tick(delta: float) -> void:
	t += delta
	dash_cd -= delta
	skill_cd -= delta
	buf -= delta
	land_t -= delta
	var dir := (1.0 if inp.down("right") else 0.0) - (1.0 if inp.down("left") else 0.0)
	var target: Dictionary

	if state == "dash":
		st -= delta
		vel.y = 0.0
		ghost_t -= delta
		if ghost_t <= 0.0:
			ghost_t = 0.03
			main.ghost(self, COLOR)
		if st <= 0.0:
			state = "idle"
			vel.x *= 0.35
		target = Anims.pose("dash")
		if inp.hit("attack"):
			start_move("g1" if ground else "a1", 0)
	elif state == "atk":
		var prev := mt
		mt += delta
		if move.has("pierce"):
			vel.x = facing * move["pierce"] if mt > 0.04 and mt < 0.24 else vel.x * 0.75
			vel.y = 0.0
			ghost_t -= delta
			if ghost_t <= 0.0:
				ghost_t = 0.02
				main.ghost(self, COLOR)
		elif ground:
			vel.x = facing * move["lunge"] * maxf(0.0, 1.0 - mt / (move["len"] * 0.6))
		else:
			vel.x = dir * SPEED * 0.55
			if hover > 0.0 and vel.y > 80.0 and not move.has("rise"):
				vel.y = 80.0
				hover -= delta
		var chest := global_position + Vector2(facing * 20.0, -150.0)
		for i in range(move.get("arcs", []).size()):
			var a: Dictionary = move["arcs"][i]
			if prev <= a["t"] and mt > a["t"] and not done.has("a%d" % i):
				done["a%d" % i] = true
				main.fx.arc(chest, facing, a["a0"], a["a1"], a["r"], COLOR, a.get("big", false))
				main.sfx_swing()
				if a.get("big", false):
					main.ghost(self, COLOR)
		for i in range(move.get("thrusts", []).size()):
			var tt: float = move["thrusts"][i]
			if prev <= tt and mt > tt and not done.has("t%d" % i):
				done["t%d" % i] = true
				main.fx.thrust(chest + Vector2(facing * 40.0, randf_range(-14.0, 14.0)), facing, 560.0 if move.has("pierce") else 330.0, COLOR)
		for i in range(move["hits"].size()):
			var h: Dictionary = move["hits"][i]
			if prev <= h["t"] and mt > h["t"] and not done.has("h%d" % i):
				done["h%d" % i] = true
				main.hit_box(global_position + Vector2(facing * h["x"], h["y"]), Vector2(h["w"], h["h"]), h, facing, self)
		# 다음 동작으로 잇기
		if inp.hit("attack"):
			buf = 0.28
		if mt >= move["cancel"]:
			if inp.hit("dash") and dash_cd <= 0.0:
				state = "idle"
			elif inp.hit("jump") and (ground or jumps > 0):
				state = "idle"
			elif buf > 0.0 and move_name != "skill":
				var list: Array = ["g1", "g2", "g3", "g4"] if ground else ["a1", "a2"]
				var ni := chain_i + 1 if list.has(move_name) else 0
				if ni < list.size():
					if dir != 0.0:
						facing = dir
					start_move(list[ni], ni)
		if state == "atk" and mt >= move["len"]:
			state = "idle"
		target = Anims.sample(move, mt)

	if state == "idle":
		if dir != 0.0:
			facing = dir
		vel.x = dir * SPEED
		if inp.hit("jump") and (ground or jumps > 0):
			if not ground:
				jumps -= 1
			vel.y = -JUMP
			ground = false
			main.fx.ring(global_position, Color.WHITE, 90.0, true)
		if inp.hit("dash") and dash_cd <= 0.0:
			state = "dash"
			st = 0.2
			vel.x = facing * DASH
			dash_cd = 0.5
			ghost_t = 0.0
		elif inp.hit("skill") and skill_cd <= 0.0:
			skill_cd = 2.0
			start_move("skill", 0)
		elif inp.hit("attack"):
			if ground and inp.down("up"):
				start_move("up", 0)
			elif ground:
				start_move("g1", 0)
			else:
				start_move("a1", 0)
		if state == "idle":
			if not ground:
				target = Anims.pose("jump" if vel.y < 0.0 else "fall")
			elif land_t > 0.0:
				target = Anims.pose("land")
			elif absf(vel.x) > 30.0:
				run_phase += delta * 15.0
				target = _run_pose(run_phase)
			else:
				target = Anims.pose("idle")
				target["py"] += sin(t * 2.6) * 3.0
				target["torso"] += sin(t * 2.6 + 0.6) * 1.5
				target["afu"] += sin(t * 2.6) * 2.0
		else:
			target = Anims.sample(move, mt) if state == "atk" else Anims.pose("dash")

	# 물리
	if state != "dash" and not (state == "atk" and move.has("pierce")):
		vel.y += GRAV * delta
	position += vel * delta
	if position.y >= ground_y:
		if not ground and vel.y > 600.0:
			land_t = 0.09
			main.fx.ring(global_position, Color.WHITE, 70.0, true)
		position.y = ground_y
		vel.y = 0.0
		ground = true
		jumps = 1
		hover = 0.8
	else:
		ground = false
	position.x = clampf(position.x, 120.0, main.WORLD_W - 120.0)

	# 자세: 공격은 데이터 그대로(번쩍 지나가야 하므로), 그 밖은 부드럽게 따라간다
	if state == "atk":
		rig.pose = Anims.blend(rig.pose, target, minf(1.0, delta * 60.0))
	else:
		rig.pose = Anims.blend(rig.pose, target, 1.0 - exp(-delta * 26.0))
	rig.facing = facing
	rig.update_sway(delta, vel)
	rig.apply()


func _run_pose(ph: float) -> Dictionary:
	var p := Anims.pose("idle")
	p["torso"] = 17.0
	p["head"] = -8.0
	p["py"] = 4.0 - absf(sin(ph)) * 10.0
	p["lfu"] = sin(ph) * 44.0
	p["lfl"] = -(14.0 + 64.0 * maxf(0.0, cos(ph)))
	p["lbu"] = sin(ph + PI) * 44.0
	p["lbl"] = -(14.0 + 64.0 * maxf(0.0, cos(ph + PI)))
	p["abu"] = sin(ph) * 48.0
	p["abl"] = 48.0
	p["afu"] = -14.0 - sin(ph) * 20.0
	p["afl"] = 38.0
	p["wp"] = 34.0
	return p
