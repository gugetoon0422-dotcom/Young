class_name Player
extends Node2D
## 귀족 한 명. 상태에 따라 목표 자세를 정하고 뼈대(rig)에 넘긴다. 단위는 도트.
## mode: active 조종 중 / bench 대기 / auto 필드에서 자동 전투 / assist 연계 교대의 마무리 일격

const JUMP := 430.0
const GRAV := 1150.0
const DASH := 640.0
const POSE_STEP := 1.0 / 20.0   # 몸의 자세는 초당 20번만 바뀐다(손으로 그린 그림처럼 끊어서)

var world: Node
var inp: GameInput
var key := "adel"
var cdef: Dictionary
var mode := "active"
var rig: NobleRig
var mirror: NobleRig          # 바닥에 비친 모습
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
var ground_y := 290.0
var pose_acc := 0.0
var target: Dictionary = Anims.pose("idle")
var max_hp := 100.0
var hp := 100.0
var inv := 0.0
var bench_t := 0.0            # 쓰러져 대기석에서 회복 중인 시간


func setup(w: Node, char_key: String, hp_mult: float) -> void:
	world = w
	key = char_key
	cdef = Chars.LIST[char_key]
	max_hp = roundf(cdef["hp"] * hp_mult)
	hp = max_hp


func _ready() -> void:
	mirror = NobleRig.new()
	mirror.key = key
	mirror.scale.y = -1.0
	mirror.modulate = Color(0.7, 0.6, 0.9, 0.22)
	add_child(mirror)
	rig = NobleRig.new()
	rig.key = key
	add_child(rig)
	mirror.sway = rig.sway


func alive() -> bool:
	return state != "down" and hp > 0.0


## 피격. 대시 중이거나 무적 시간이면 맞지 않는다
func hurt(dmg: float, dir: float) -> void:
	if inv > 0.0 or state == "down" or state == "dash" or mode == "bench" or mode == "assist":
		return
	hp -= dmg
	inv = 0.7
	state = "hurt"
	st = 0.3
	vel = Vector2(dir * 150.0, -130.0)
	ground = false
	pose_acc = POSE_STEP
	world.on_hurt(self, dmg)
	if hp <= 0.0:
		hp = 0.0
		if world.on_down(self):
			return  # 대기 인원과 긴급 교대됐다
		state = "down"
		st = 3.0 if mode == "active" else 9999.0  # 오토는 다음 웨이브까지 쓰러져 있다
		inv = 0.0


func start_move(name: String, ci: int) -> void:
	state = "atk"
	move_name = name
	move = Anims.MOVES[name]
	mt = 0.0
	done = {}
	chain_i = ci
	buf = 0.0
	pose_acc = POSE_STEP  # 새 동작의 첫 자세는 바로 보인다
	if move.has("rise"):
		vel.y = -move["rise"]
		ground = false
	if move.has("pierce"):
		world.say(global_position + Vector2(0, -92), "스킬", Color(cdef["main"]).lightened(0.5), 36)


func tick(delta: float) -> void:
	t += delta
	dash_cd -= delta
	skill_cd -= delta
	buf -= delta
	land_t -= delta
	inv -= delta
	world.fx.use(cdef)
	var auto := mode == "auto"
	var assist := mode == "assist"
	var speed: float = cdef["speed"]
	var reach: float = cdef["reach"]
	var dir := 0.0 if assist else (1.0 if inp.down("right") else 0.0) - (1.0 if inp.down("left") else 0.0)
	var chest := global_position + Vector2(facing * 6.0, -44.0)

	if state == "hurt":
		st -= delta
		target = Anims.pose("hurt")
		if st <= 0.0:
			state = "idle"
	elif state == "down":
		st -= delta
		vel.x *= 0.9
		target = Anims.pose("down")
		if st <= 0.0:  # 성문 앞에서 다시 일어선다
			revive(0.6)
			position = Vector2(world.GATE_X + 60.0, ground_y)
	elif state == "dash":
		st -= delta
		vel.y = 0.0
		ghost_t -= delta
		if ghost_t <= 0.0:
			ghost_t = 0.035
			world.ghost(self)
		if st <= 0.0:
			state = "idle"
			vel.x *= 0.35
		target = Anims.pose("dash")
		if inp.hit("attack"):
			start_move("g1" if ground else "a1", 0)
	elif state == "atk":
		var prev := mt
		mt += delta / cdef["tempo"]
		if move.has("pierce"):
			vel.x = facing * move["pierce"] if mt > 0.07 and mt < 0.24 else vel.x * 0.7
			vel.y = 0.0
			ghost_t -= delta
			if ghost_t <= 0.0 and mt < 0.3:
				ghost_t = 0.025
				world.ghost(self)
		elif ground:
			var hit_t: float = move["hits"][0]["t"]
			vel.x = facing * move["lunge"] * (1.0 if mt >= hit_t - 0.02 and mt < hit_t + 0.1 else 0.0)
		else:
			vel.x = dir * speed * 0.55
			if hover > 0.0 and vel.y > 30.0 and not move.has("rise"):
				vel.y = 30.0
				hover -= delta
		for i in range(move.get("arcs", []).size()):
			var a: Dictionary = move["arcs"][i]
			if prev <= a["t"] and mt > a["t"] and not done.has("a%d" % i):
				done["a%d" % i] = true
				world.fx.arc(chest, facing, a["a0"], a["a1"], a["r"] * reach, a.get("big", false))
				if a.get("big", false):
					world.ghost(self)
		for i in range(move.get("thrusts", []).size()):
			var tt: float = move["thrusts"][i]
			if prev <= tt and mt > tt and not done.has("t%d" % i):
				done["t%d" % i] = true
				world.fx.beam(chest + Vector2(facing * 14.0, randf_range(-5.0, 5.0)), facing, 120.0 * reach, 3.0, 0.16)
		if move.has("beam") and prev <= move["beam"] and mt > move["beam"]:
			world.fx.beam(chest + Vector2(-facing * 40.0, -2.0), facing, 620.0, 5.0, 0.34)
			world.shake(4.0, 0.2)
		for i in range(move.get("lines", []).size()):
			var l: Array = move["lines"][i]
			if prev <= l[0] and mt > l[0] and not done.has("l%d" % i):
				done["l%d" % i] = true
				var c := global_position + Vector2(facing * (70.0 if not move.has("pierce") else -110.0), -46.0)
				world.fx.cut_line(c, l[1] * facing, l[2])
				world.hit_box(c, Vector2(200.0, 120.0), {"dmg": 6, "kb": 20.0, "lift": 60.0, "stop": 0.03}, facing, self)
		for i in range(move["hits"].size()):
			var h: Dictionary = move["hits"][i]
			if prev <= h["t"] and mt > h["t"] and not done.has("h%d" % i):
				done["h%d" % i] = true
				world.hit_box(global_position + Vector2(facing * h["x"] * reach, h["y"]), Vector2(h["w"] * reach, h["h"]), h, facing, self)
		if not assist:
			if inp.hit("attack"):
				buf = 0.3
			if mt >= move["cancel"]:
				if not auto and inp.hit("dash") and dash_cd <= 0.0:
					state = "idle"
				elif not auto and inp.hit("jump") and (ground or jumps > 0):
					state = "idle"
				elif buf > 0.0 and move_name != "skill":
					# 오토는 기본 공격 2타까지만 쓴다
					var list: Array = (["g1", "g2"] if auto else ["g1", "g2", "g3", "g4"]) if ground else ["a1", "a2"]
					var ni := chain_i + 1 if list.has(move_name) else 0
					if ni < list.size():
						if dir != 0.0:
							facing = dir
						start_move(list[ni], ni)
		if state == "atk" and mt >= move["len"]:
			state = "idle"
			if assist:
				world.assist_done(self)
				return
		if state == "atk":
			target = Anims.sample(move, mt)

	if state == "idle":
		if dir != 0.0:
			facing = dir
		vel.x = dir * speed
		if not auto and inp.hit("jump") and (ground or jumps > 0):
			if not ground:
				jumps -= 1
			vel.y = -JUMP
			ground = false
			world.fx.ring(global_position, 26.0, true)
		if not auto and inp.hit("dash") and dash_cd <= 0.0:
			state = "dash"
			st = 0.18
			vel.x = facing * DASH
			dash_cd = 0.5
			ghost_t = 0.0
			pose_acc = POSE_STEP
			target = Anims.pose("dash")
		elif inp.hit("skill") and skill_cd <= 0.0:
			skill_cd = 2.0 * world.skill_cd_mult()
			start_move("skill", 0)
		elif inp.hit("attack"):
			if ground and inp.down("up") and not auto:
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
			elif absf(vel.x) > 10.0:
				run_phase += delta * 16.0
				target = _run_pose(run_phase)
			else:
				target = Anims.pose("idle")
				target["py"] += 1.0 if sin(t * 2.6) > 0.3 else 0.0
				target["afu"] += sin(t * 2.6) * 3.0
		elif state == "atk":
			target = Anims.sample(move, mt)

	# 물리
	if state != "dash" and not (state == "atk" and move.has("pierce")):
		vel.y += GRAV * delta
	position += vel * delta
	if position.y >= ground_y:
		if not ground and vel.y > 200.0:
			land_t = 0.1
			pose_acc = POSE_STEP
			world.fx.ring(global_position, 22.0, true)
		position.y = ground_y
		vel.y = 0.0
		ground = true
		jumps = 1
		hover = 0.8
	else:
		ground = false
	position.x = clampf(position.x, world.GATE_X + 24.0, world.WORLD_W - 30.0)
	update_rig(delta)


func revive(ratio: float) -> void:
	state = "idle"
	hp = max_hp * ratio
	inv = 2.0
	vel = Vector2.ZERO
	pose_acc = POSE_STEP
	world.fx.use(cdef)
	world.fx.ring(position + Vector2(0, -40), 60.0, false)


## 몸의 자세는 끊어서, 천의 흔들림은 매 프레임 갱신한다
func update_rig(delta: float) -> void:
	pose_acc += delta
	if pose_acc >= POSE_STEP:
		pose_acc = fmod(pose_acc, POSE_STEP)
		rig.pose = target
	rig.facing = facing
	rig.update_sway(delta, vel)
	rig.apply()
	mirror.pose = rig.pose
	mirror.facing = facing
	mirror.apply()
	mirror.position.y = (ground_y - position.y) * 2.0 + 2.0
	mirror.visible = position.y > ground_y - 60.0
	rig.visible = not (inv > 0.0 and state != "hurt" and int(t * 20.0) % 2 == 0)  # 무적 시간에는 깜빡인다


func _run_pose(ph: float) -> Dictionary:
	var p := Anims.pose("idle")
	p["torso"] = 20.0
	p["head"] = -12.0
	p["py"] = 2.0 - absf(sin(ph)) * 3.0
	p["lfu"] = sin(ph) * 52.0
	p["lfl"] = -(12.0 + 72.0 * maxf(0.0, cos(ph)))
	p["lbu"] = sin(ph + PI) * 52.0
	p["lbl"] = -(12.0 + 72.0 * maxf(0.0, cos(ph + PI)))
	p["abu"] = sin(ph) * 50.0
	p["abl"] = 50.0
	p["afu"] = -40.0 - sin(ph) * 14.0
	p["afl"] = 24.0
	p["wp"] = -30.0
	return p
