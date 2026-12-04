class_name Fx
extends Node2D
## 전투 이펙트. 단위는 1920×1080 화면의 도트. 색은 캐릭터의 주색·보조색·흰 심 세 가지만 쓴다.
## 참격 궤적은 옅어지지 않고 조각으로 부서지며 사라진다.
## 이펙트를 내기 전에 main_col / sub_col 을 그 캐릭터의 색으로 맞춘다(만들 때의 색이 이펙트에 남는다).

var main_col := Color("ff2f6e")
var sub_col := Color("8a4dff")
var arcs: Array = []
var lines: Array = []
var beams: Array = []
var sparks: Array = []
var rings: Array = []
var darts: Array = []        # 날아가는 아군의 화살(전투 화면이 매 프레임 넘겨준다)
var bolts: Array = []        # 날아가는 적의 화살(전투 화면이 매 프레임 넘겨준다)
var cur_flat := 1.0   # 지금 그리는 참격 궤적의 납작한 정도


func use(cdef: Dictionary) -> void:
	main_col = Color(cdef["main"])
	sub_col = Color(cdef["sub"])


## flat: 1 이면 세로로 긋는 원호, 작을수록 납작한 가로 베기 궤적
func arc(pos: Vector2, face: float, a0: float, a1: float, r: float, big: bool, flat := 1.0) -> void:
	var life := 0.42 if big else 0.3
	arcs.append({"pos": pos, "face": face, "a0": deg_to_rad(a0), "a1": deg_to_rad(a1), "r": r, "th": r * (0.3 if big else 0.22), "life": life, "max": life, "seed": randi(), "m": main_col, "s": sub_col, "flat": flat})


## 한 박자 늦게 그어지는 직선 참격
func cut_line(center: Vector2, angle_deg: float, length: float) -> void:
	var d := Vector2.from_angle(deg_to_rad(angle_deg)) * length * 0.5
	lines.append({"a": center - d, "b": center + d, "life": 0.3, "max": 0.3, "s": sub_col})


## 화살: 쏜 곳에서 맞은 곳까지 짧게 남는 가는 선
func shot(from: Vector2, to: Vector2) -> void:
	lines.append({"a": from, "b": to, "life": 0.16, "max": 0.16, "s": sub_col, "thin": true})


## 찌르기 섬광 / 관통 광선 / 교대 빛기둥(vertical)
func beam(pos: Vector2, face: float, length: float, thick: float, life: float, vertical := false) -> void:
	beams.append({"pos": pos, "face": face, "len": length, "th": thick, "life": life, "max": life, "v": vertical, "m": main_col, "s": sub_col})


func burst(pos: Vector2, n: int, speed: float) -> void:
	for i in range(n):
		var a := randf() * TAU
		var sp := randf_range(speed * 0.3, speed)
		var life := randf_range(0.15, 0.45)
		var col: Color = [main_col, sub_col, Color.WHITE][randi() % 3]
		sparks.append({"pos": pos, "vel": Vector2(cos(a), sin(a)) * sp, "life": life, "max": life, "color": col})


func ring(pos: Vector2, r: float, flat: bool) -> void:
	rings.append({"pos": pos, "r": r, "life": 0.28, "max": 0.28, "flat": flat, "s": sub_col})


func tick(delta: float) -> void:
	for list in [arcs, beams, rings, lines]:
		for i in range(list.size() - 1, -1, -1):
			list[i]["life"] -= delta
			if list[i]["life"] <= 0.0:
				list.remove_at(i)
	for i in range(sparks.size() - 1, -1, -1):
		var s: Dictionary = sparks[i]
		s["life"] -= delta
		if s["life"] <= 0.0:
			sparks.remove_at(i)
			continue
		s["vel"] = s["vel"] * exp(-3.0 * delta) + Vector2(0, 1260.0 * delta)
		s["pos"] += s["vel"] * delta
	queue_redraw()


## 초승달 한 조각을 그린다 (k0~k1 구간)
func _crescent(c: Vector2, face: float, r: float, a0: float, a1: float, th: float, k0: float, k1: float, col: Color, push: float) -> void:
	var n := 14
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in range(n + 1):
		var k := lerpf(k0, k1, float(i) / n)
		var b := lerpf(a0, a1, k)
		var w := th * pow(sin(k * PI), 0.8) * sin(clampf((k - k0) / maxf(0.001, k1 - k0), 0.0, 1.0) * PI + 0.35)
		var rr := r + push
		var ww := maxf(0.0, w)
		# 납작한(가로) 궤적은 세로 반지름만 줄인다. 두께는 화면 앞쪽(아래)에서도 얇아지지 않게 덜 줄인다
		outer.append(c + Vector2(cos(b) * face * rr, sin(b) * rr * cur_flat))
		inner.append(c + Vector2(cos(b) * face * (rr - ww), sin(b) * (rr * cur_flat - ww * minf(1.0, cur_flat * 2.2))))
	var cols := PackedColorArray([col, col, col, col])
	for i in range(n):  # 조각마다 사각형으로 그린다(끝이 뾰족해도 빠짐없이 그려진다)
		draw_primitive(PackedVector2Array([outer[i], outer[i + 1], inner[i + 1], inner[i]]), cols, PackedVector2Array())


func _draw() -> void:
	for a in arcs:
		var k: float = a["life"] / a["max"]
		var prog := 1.0 - k
		cur_flat = a["flat"]
		if prog < 0.4:
			var grow := minf(1.0, prog / 0.12)
			_crescent(a["pos"], a["face"], a["r"], a["a0"], a["a1"], a["th"], 0.0, grow, a["m"], 0.0)
			_crescent(a["pos"], a["face"], a["r"] - 3.0, a["a0"], a["a1"], a["th"] * 0.45, 0.12, grow, Color.WHITE, 0.0)
		else:
			var q := (prog - 0.4) / 0.6
			var rng := RandomNumberGenerator.new()
			rng.seed = a["seed"]
			var pieces := 6
			for i in range(pieces):
				var s0 := float(i) / pieces + rng.randf_range(0.0, 0.04)
				var s1 := float(i + 1) / pieces - rng.randf_range(0.02, 0.07) - q * 0.09
				if s1 <= s0:
					continue
				var col: Color = a["m"] if (i + int(q * 3.0)) % 2 == 0 and q < 0.5 else a["s"]
				_crescent(a["pos"], a["face"], a["r"], a["a0"], a["a1"], a["th"] * (1.0 - q * 0.75), s0, s1, col, q * rng.randf_range(12.0, 48.0))
	for l in lines:
		var k: float = l["life"] / l["max"]
		var a: Vector2 = l["a"]
		var b: Vector2 = l["b"]
		if l.get("thin", false):  # 화살: 맞은 쪽 끝만 남기며 사라진다
			draw_line(a.lerp(b, 1.0 - k), b, l["s"], 6.0)
			draw_line(a.lerp(b, 1.0 - k * 0.5), b, Color.WHITE, 3.0)
			continue
		if k > 0.6:
			draw_line(a, b, l["s"], 15.0)
			draw_line(a, b, Color.WHITE, 9.0)
		else:
			var mid := (a + b) * 0.5
			var half := (b - a) * 0.5 * (0.4 + k)
			draw_line(mid - half, mid + half, l["s"], maxf(3.0, 12.0 * k))
	for bm in beams:
		var k: float = bm["life"] / bm["max"]
		var p: Vector2 = bm["pos"]
		var length: float = bm["len"]
		var th: float = bm["th"] * (k if k < 0.6 else 1.0)
		var col: Color = bm["m"] if k > 0.35 else bm["s"]
		if bm["v"]:
			draw_rect(Rect2(p.x - th, p.y - length, th * 2.0, length), col)
			if k > 0.45:
				draw_rect(Rect2(p.x - th * 0.4, p.y - length, maxf(3.0, th * 0.8), length), Color.WHITE)
		else:
			var x := minf(p.x, p.x + length * bm["face"])
			draw_rect(Rect2(x, p.y - th, length, th * 2.0), col)
			if k > 0.45:
				draw_rect(Rect2(x, p.y - th * 0.4, length, maxf(3.0, th * 0.8)), Color.WHITE)
	for da in darts:  # 아군의 화살: 길고 밝은 심에 캐릭터 색의 꼬리
		var dp: Vector2 = da["pos"].floor()
		var dd: float = da["dir"]
		draw_rect(Rect2(minf(dp.x, dp.x - dd * 150.0), dp.y - 3.0, 150.0, 6.0), Color(da["col"], 0.55))
		draw_rect(Rect2(minf(dp.x, dp.x - dd * 66.0), dp.y - 6.0, 66.0, 12.0), Color("2a1838"))
		draw_rect(Rect2(minf(dp.x, dp.x - dd * 60.0), dp.y - 3.0, 60.0, 6.0), Color.WHITE)
		draw_rect(Rect2(minf(dp.x + dd * 6.0, dp.x - dd * 6.0), dp.y - 6.0, 12.0, 12.0), da["col"])
	for bo in bolts:  # 화살: 어두운 외곽선 + 밝은 심 (이펙트와 구분되게 단색)
		var bp: Vector2 = bo["pos"].floor()
		if bo.get("wave", false):  # 충격파: 땅을 타고 가는 세로 물결
			draw_rect(Rect2(bp.x - 24.0, bp.y - 96.0, 48.0, 132.0), Color("2a1838"))
			draw_rect(Rect2(bp.x - 18.0, bp.y - 90.0, 36.0, 126.0), Color("ff3fa4"))
			draw_rect(Rect2(bp.x - 6.0, bp.y - 78.0, 12.0, 114.0), Color.WHITE)
			continue
		draw_rect(Rect2(bp.x - 21.0, bp.y - 6.0, 42.0, 12.0), Color("2a1838"))
		draw_rect(Rect2(bp.x - 18.0, bp.y - 3.0, 36.0, 6.0), Color("ff7ab8"))
		draw_rect(Rect2(bp.x + bo["dir"] * 12.0 - 6.0, bp.y - 3.0, 12.0, 6.0), Color.WHITE)
	for s in sparks:
		var k: float = s["life"] / s["max"]
		var sz := 6.0 if k > 0.4 else 3.0
		draw_rect(Rect2(s["pos"].floor(), Vector2(sz, sz)), s["color"])
	for r in rings:
		var k: float = r["life"] / r["max"]
		var rr: float = r["r"] * (1.0 - pow(k, 3.0))
		draw_set_transform(r["pos"], 0.0, Vector2(1.0, 0.25 if r["flat"] else 1.0))
		draw_arc(Vector2.ZERO, rr, 0.0, TAU, 40, Color.WHITE if k > 0.5 else r["s"], 6.0 if k > 0.4 else 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
