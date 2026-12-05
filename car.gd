extends Node2D

var speed = 250
var direction = Vector2(1, 0)
var screen_rect = Rect2i()
var window_size = Vector2()
var pos = Vector2()

func _ready():
	screen_rect = DisplayServer.screen_get_usable_rect()
	window_size = Vector2(DisplayServer.window_get_size())
	pos = Vector2(DisplayServer.window_get_position())
	$AnimatedSprite2D.play("drive")
func _physics_process(delta: float) -> void:
	pos += direction * speed * delta

	var min_x = screen_rect.position.x
	var max_x = screen_rect.end.x - window_size.x
	var min_y = screen_rect.position.y
	var max_y = screen_rect.end.y - window_size.y

	if pos.x <= min_x or pos.x >= max_x:
		direction.x *= -1
	if pos.y <= min_y or pos.y >= max_y:
		direction.y *= -1

	pos.x = clamp(pos.x, min_x, max_x)
	pos.y = clamp(pos.y, min_y, max_y)
	DisplayServer.window_set_position(Vector2i(pos))

	$AnimatedSprite2D.flip_h = direction.x < 0
