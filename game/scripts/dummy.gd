class_name Dummy
extends Node2D
## 맞는 반응을 보기 위한 훈련용 허수아비 병사. 그림은 임시(도트 단위).

var home_x := 0.0
var vel := Vector2.ZERO
var flash := 0.0
var stun := 0.0
var idle_t := 0.0


func hurt(dir: float, kb: float, lift: float) -> void:
	flash = 0.09
	stun = 0.5 if lift > 0.0 else 0.3
	vel.x = dir * kb
	if lift > 0.0:
		vel.y = -lift
	idle_t = 0.0


func tick(delta: float, ground_y: float) -> void:
	flash -= delta
	stun -= delta
	idle_t += delta
	if position.y < ground_y or vel.y < 0.0:
		vel.y += 900.0 * delta
	vel.x *= exp(-4.0 * delta)
	position += vel * delta
	if position.y >= ground_y:
		position.y = ground_y
		vel.y = 0.0
	if idle_t > 2.0 and position.y >= ground_y:
		position.x = move_toward(position.x, home_x, 80.0 * delta)
	queue_redraw()


func _draw() -> void:
	var white := flash > 0.0
	var body := Color.WHITE if white else Color("26203f")
	var dark := Color.WHITE if white else Color("15112a")
	var rim := Color.WHITE if white else Color("5a4fb0")
	draw_set_transform(Vector2.ZERO, -0.22 if stun > 0.0 else 0.0, Vector2.ONE)
	draw_rect(Rect2(-7, -30, 5, 30), dark)
	draw_rect(Rect2(3, -30, 5, 30), dark)
	draw_rect(Rect2(-12, -58, 24, 32), rim)
	draw_rect(Rect2(-11, -57, 22, 30), body)
	draw_rect(Rect2(-17, -74, 18, 18), rim)
	draw_rect(Rect2(-16, -73, 16, 16), dark)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -74), Vector2(-4, -84), Vector2(-14, -74)]), rim)
	draw_rect(Rect2(-14, -68, 3, 3), Color("ff3fa4"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
