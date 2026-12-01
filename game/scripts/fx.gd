class_name Fx
extends Node2D
## 참격 궤적, 찌르기 섬광, 불꽃, 충격 고리. 프레임마다 직접 그린다.

var arcs: Array = []
var thrusts: Array = []
var sparks: Array = []
var rings: Array = []


func arc(pos: Vector2, face: float, a0: float, a1: float, r: float, color: Color, big: bool) -> void:
	var life := 0.26 if big else 0.2
	arcs.append({"pos": pos, "face": face, "a0": deg_to_rad(a0), "a1": deg_to_rad(a1), "r": r, "th": r * (0.34 if big else 0.24), "life": life, "max": life, "color": color})


func thrust(pos: Vector2, face: float, length: float, color: Color) -> void:
	thrusts.append({"pos": pos, "face": face, "len": length, "life": 0.14, "max": 0.14, "color": color})


func burst(pos: Vector2, color: Color, n: int, speed: float) -> void:
	for i in range(n):
		var a := randf() * TAU
		var sp := randf_range(speed * 0.3, speed)
		var life := randf_range(0.15, 0.4)
		sparks.append({"pos": pos, "vel": Vector2(cos(a), sin(a)) * sp, "life": life, "max": life, "color": Color.WHITE if randf() < 0.35 else color, "size": randf_range(3.0, 7.0)})


func ring(pos: Vector2, color: Color, r: float, flat: bool) -> void:
	rings.append({"pos": pos, "r": r, "life": 0.3, "max": 0.3, "color": color, "flat": flat})


func tick(delta: float) -> void:
	for list in [arcs, thrusts, rings]:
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
		s["vel"] = s["vel"] * exp(-3.0 * delta) + Vector2(0, 1400.0 * delta)
		s["pos"] += s["vel"] * delta
	queue_redraw()


func _crescent(c: Vector2, face: float, r: float, a0: float, a1: float, th: float, col: Color) -> void:
	var n := 18
	for i in range(n):
		var k0 := float(i) / n
		var k1 := float(i + 1) / n
		var b0 := lerpf(a0, a1, k0)
		var b1 := lerpf(a0, a1, k1)
		var r0 := r - th * pow(sin(k0 * PI), 0.8)
		var r1 := r - th * pow(sin(k1 * PI), 0.8)
		var pts := PackedVector2Array([
			c + Vector2(cos(b0) * r * face, sin(b0) * r), c + Vector2(cos(b1) * r * face, sin(b1) * r),
			c + Vector2(cos(b1) * r1 * face, sin(b1) * r1), c + Vector2(cos(b0) * r0 * face, sin(b0) * r0)])
		var c0 := Color(col.r, col.g, col.b, col.a * (0.25 + 0.75 * k0))  # 궤적의 꼬리는 옅게
		var c1 := Color(col.r, col.g, col.b, col.a * (0.25 + 0.75 * k1))
		draw_polygon(pts, PackedColorArray([c0, c1, c1, c0]))


func _draw() -> void:
	for a in arcs:
		var k: float = a["life"] / a["max"]
		var prog := 1.0 - k
		var e := 1.0 - pow(1.0 - prog, 3.0)
		var start := lerpf(a["a0"], a["a1"], e * 0.7)
		var head := lerpf(a["a0"], a["a1"], minf(1.0, prog * 3.6))
		var col: Color = a["color"]
		col.a = minf(0.95, k * 1.5)
		_crescent(a["pos"], a["face"], a["r"], start, head, a["th"] * (0.5 + 0.5 * k), col)
		_crescent(a["pos"], a["face"], a["r"] * 0.99, lerpf(start, head, 0.3), head, a["th"] * 0.36 * k, Color(1, 1, 1, minf(1.0, k * 1.8)))
	for t in thrusts:
		var k: float = t["life"] / t["max"]
		var length: float = t["len"] * (0.55 + 0.45 * minf(1.0, (1.0 - k) * 3.0))
		var h := 26.0 * k
		var f: float = t["face"]
		var p: Vector2 = t["pos"]
		var col: Color = t["color"]
		draw_polygon(PackedVector2Array([p + Vector2(0, -h * 0.2), p + Vector2(length * 0.8 * f, -h), p + Vector2(length * f, 0), p + Vector2(length * 0.8 * f, h), p + Vector2(0, h * 0.2)]),
			PackedColorArray([Color(col.r, col.g, col.b, 0.0), col, Color.WHITE, col, Color(col.r, col.g, col.b, 0.0)]))
	for s in sparks:
		var k: float = s["life"] / s["max"]
		var v: Vector2 = s["vel"]
		var dir := v.normalized()
		draw_line(s["pos"], s["pos"] - dir * (minf(70.0, v.length() * 0.06) + s["size"]), Color(s["color"], minf(1.0, k * 1.6)), s["size"] * k, true)
	for r in rings:
		var k: float = r["life"] / r["max"]
		var rr: float = r["r"] * (1.0 - pow(k, 3.0))
		var col: Color = r["color"]
		col.a = k
		draw_set_transform(r["pos"], 0.0, Vector2(1.0, 0.22 if r["flat"] else 1.0))
		draw_arc(Vector2.ZERO, rr, 0.0, TAU, 48, col, maxf(1.5, 14.0 * k), true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
