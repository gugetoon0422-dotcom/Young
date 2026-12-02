class_name Fx
extends Node2D
## 전투 이펙트. 단위는 도트. 색은 주색·보조색·흰 심 세 가지만 쓴다.
## 참격 궤적은 옅어지지 않고 조각으로 부서지며 사라진다.

var main_col := Color("ff2f6e")
var sub_col := Color("8a4dff")
var arcs: Array = []
var lines: Array = []
var beams: Array = []
var sparks: Array = []
var rings: Array = []


func arc(pos: Vector2, face: float, a0: float, a1: float, r: float, big: bool) -> void:
	var life := 0.42 if big else 0.3
	arcs.append({"pos": pos, "face": face, "a0": deg_to_rad(a0), "a1": deg_to_rad(a1), "r": r, "th": r * (0.3 if big else 0.22), "life": life, "max": life, "seed": randi()})


## 한 박자 늦게 그어지는 직선 참격
func cut_line(center: Vector2, angle_deg: float, length: float, delay: float) -> void:
	var d := Vector2.from_angle(deg_to_rad(angle_deg)) * length * 0.5
	lines.append({"a": center - d, "b": center + d, "delay": delay, "life": 0.3, "max": 0.3})


## 찌르기 섬광 / 관통 광선
func beam(pos: Vector2, face: float, length: float, thick: float, life: float) -> void:
	beams.append({"pos": pos, "face": face, "len": length, "th": thick, "life": life, "max": life})


func burst(pos: Vector2, n: int, speed: float) -> void:
	for i in range(n):
		var a := randf() * TAU
		var sp := randf_range(speed * 0.3, speed)
		var life := randf_range(0.15, 0.45)
		var col: Color = [main_col, sub_col, Color.WHITE][randi() % 3]
		sparks.append({"pos": pos, "vel": Vector2(cos(a), sin(a)) * sp, "life": life, "max": life, "color": col})


func ring(pos: Vector2, r: float, flat: bool) -> void:
	rings.append({"pos": pos, "r": r, "life": 0.28, "max": 0.28, "flat": flat})


func tick(delta: float) -> void:
	for list in [arcs, beams, rings]:
		for i in range(list.size() - 1, -1, -1):
			list[i]["life"] -= delta
			if list[i]["life"] <= 0.0:
				list.remove_at(i)
	for i in range(lines.size() - 1, -1, -1):
		var l: Dictionary = lines[i]
		if l["delay"] > 0.0:
			l["delay"] -= delta
			continue
		l["life"] -= delta
		if l["life"] <= 0.0:
			lines.remove_at(i)
	for i in range(sparks.size() - 1, -1, -1):
		var s: Dictionary = sparks[i]
		s["life"] -= delta
		if s["life"] <= 0.0:
			sparks.remove_at(i)
			continue
		s["vel"] = s["vel"] * exp(-3.0 * delta) + Vector2(0, 420.0 * delta)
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
		var dir := Vector2(cos(b) * face, sin(b))
		outer.append(c + dir * (r + push))
		inner.append(c + dir * (r + push - maxf(0.0, w)))
	inner.reverse()
	var pts := outer + inner
	if Geometry2D.triangulate_polygon(pts).size() > 0:
		draw_colored_polygon(pts, col)


func _draw() -> void:
	for a in arcs:
		var k: float = a["life"] / a["max"]
		var prog := 1.0 - k
		if prog < 0.4:
			# 번쩍: 주색 몸통 + 흰 심이 한 번에 나타난다
			var grow := minf(1.0, prog / 0.12)
			_crescent(a["pos"], a["face"], a["r"], a["a0"], a["a1"], a["th"], 0.0, grow, main_col, 0.0)
			_crescent(a["pos"], a["face"], a["r"] - 1.0, a["a0"], a["a1"], a["th"] * 0.45, 0.12, grow, Color.WHITE, 0.0)
		else:
			# 부서짐: 여러 조각으로 갈라져 바깥으로 밀려나며 보조색으로 식는다
			var q := (prog - 0.4) / 0.6
			var rng := RandomNumberGenerator.new()
			rng.seed = a["seed"]
			var pieces := 6
			for i in range(pieces):
				var s0 := float(i) / pieces + rng.randf_range(0.0, 0.04)
				var s1 := float(i + 1) / pieces - rng.randf_range(0.02, 0.07) - q * 0.09
				if s1 <= s0:
					continue
				var col := main_col if (i + int(q * 3.0)) % 2 == 0 and q < 0.5 else sub_col
				_crescent(a["pos"], a["face"], a["r"], a["a0"], a["a1"], a["th"] * (1.0 - q * 0.75), s0, s1, col, q * rng.randf_range(4.0, 16.0))
	for l in lines:
		if l["delay"] > 0.0:
			continue
		var k: float = l["life"] / l["max"]
		var a: Vector2 = l["a"]
		var b: Vector2 = l["b"]
		if k > 0.6:
			draw_line(a, b, sub_col, 5.0)
			draw_line(a, b, Color.WHITE, 3.0)
		else:
			var mid := (a + b) * 0.5
			var half := (b - a) * 0.5 * (0.4 + k)
			draw_line(mid - half, mid + half, sub_col, maxf(1.0, 4.0 * k))
	for bm in beams:
		var k: float = bm["life"] / bm["max"]
		var p: Vector2 = bm["pos"]
		var f: float = bm["face"]
		var length: float = bm["len"]
		var th: float = bm["th"] * (k if k < 0.6 else 1.0)
		draw_rect(Rect2(minf(p.x, p.x + length * f), p.y - th, length, th * 2.0), main_col if k > 0.35 else sub_col)
		if k > 0.45:
			draw_rect(Rect2(minf(p.x, p.x + length * f), p.y - th * 0.4, length, maxf(1.0, th * 0.8)), Color.WHITE)
	for s in sparks:
		var k: float = s["life"] / s["max"]
		var sz := 2.0 if k > 0.4 else 1.0
		draw_rect(Rect2(s["pos"].floor(), Vector2(sz, sz)), s["color"])
	for r in rings:
		var k: float = r["life"] / r["max"]
		var rr: float = r["r"] * (1.0 - pow(k, 3.0))
		draw_set_transform(r["pos"], 0.0, Vector2(1.0, 0.25 if r["flat"] else 1.0))
		draw_arc(Vector2.ZERO, rr, 0.0, TAU, 40, Color.WHITE if k > 0.5 else sub_col, 2.0 if k > 0.4 else 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
