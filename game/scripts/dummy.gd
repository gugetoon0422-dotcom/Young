class_name Dummy
extends Node2D
## 맞는 반응을 보기 위한 훈련용 허수아비 병사. 그림은 임시.

var home_x := 0.0
var vel := Vector2.ZERO
var flash := 0.0
var stun := 0.0
var idle_t := 0.0
var t := 0.0


func hurt(dir: float, kb: float, lift: float) -> void:
	flash = 0.1
	stun = 0.5 if lift > 0.0 else 0.32
	vel.x = dir * kb
	if lift > 0.0:
		vel.y = -lift
	idle_t = 0.0


func tick(delta: float, ground_y: float) -> void:
	t += delta
	flash -= delta
	stun -= delta
	idle_t += delta
	if position.y < ground_y or vel.y < 0.0:
		vel.y += 2600.0 * delta
	vel.x *= exp(-4.0 * delta)
	position += vel * delta
	if position.y >= ground_y:
		position.y = ground_y
		vel.y = 0.0
	if idle_t > 2.2 and position.y >= ground_y:  # 한동안 안 맞으면 제자리로
		position.x = move_toward(position.x, home_x, 240.0 * delta)
	queue_redraw()


func _draw() -> void:
	var body := Color.WHITE if flash > 0.0 else Color("2b2350")
	var dark := Color.WHITE if flash > 0.0 else Color("17122e")
	var rim := Color.WHITE if flash > 0.0 else Color("6f5fd8")
	var lean := -0.25 if stun > 0.0 else 0.0
	draw_set_transform(Vector2.ZERO, lean, Vector2.ONE)
	draw_line(Vector2(-12, -80), Vector2(-16, 0), dark, 18.0, true)
	draw_line(Vector2(12, -80), Vector2(16, 0), dark, 18.0, true)
	draw_circle(Vector2(-6, -120), 46.0, rim)
	draw_circle(Vector2(-6, -120), 41.0, body)
	draw_circle(Vector2(-30, -182), 34.0, rim)
	draw_circle(Vector2(-30, -182), 29.0, dark)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, -206), Vector2(-8, -246), Vector2(-40, -212)]), rim)
	draw_circle(Vector2(-42, -186), 8.0, Color("ff3fa4"))
	draw_circle(Vector2(-42, -186), 3.5, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
