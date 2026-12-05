extends Node2D

var speed = 250
var direction = Vector2(1, 0)
var screen_rect = Rect2i()
var window_size = Vector2()
var pos = Vector2()

var idle_timer = 0.0
var is_idling = false

var is_dragging = false
var drag_offset = Vector2()

@onready var sprite = $AnimatedSprite2D
@onready var area = $Area2D

func _ready():
	screen_rect = DisplayServer.screen_get_usable_rect()
	window_size = Vector2(DisplayServer.window_get_size())
	pos = Vector2(DisplayServer.window_get_position())
	sprite.play("drive")
	area.input_event.connect(_on_area_input)

func _physics_process(delta: float) -> void:
	# Dragging: follow the mouse until the button is released
	if is_dragging:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			var mouse_pos = Vector2(DisplayServer.mouse_get_position())
			var new_pos = mouse_pos - drag_offset
			var dx = new_pos.x - pos.x
			if dx < -1:
				direction.x = -1
			elif dx > 1:
				direction.x = 1
			sprite.flip_h = direction.x < 0
			pos = new_pos
			DisplayServer.window_set_position(Vector2i(pos))
			return
		is_dragging = false
		sprite.play("drive")

	# Pit stop: stand still until the timer runs out
	if is_idling:
		idle_timer -= delta
		if idle_timer <= 0:
			is_idling = false
			sprite.play("drive")
		return

	pos += direction * speed * delta

	var min_x = screen_rect.position.x
	var max_x = screen_rect.end.x - window_size.x
	var min_y = screen_rect.position.y
	var max_y = screen_rect.end.y - window_size.y

	if pos.x <= min_x or pos.x >= max_x:
		direction.x *= -1
		maybe_pit_stop()

	pos.x = clamp(pos.x, min_x, max_x)
	pos.y = clamp(pos.y, min_y, max_y)
	DisplayServer.window_set_position(Vector2i(pos))

	sprite.flip_h = direction.x < 0

func _on_area_input(_viewport, event, _shape_idx):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		is_dragging = true
		is_idling = false
		sprite.play("idle")
		var mouse_pos = Vector2(DisplayServer.mouse_get_position())
		drag_offset = mouse_pos - pos

func maybe_pit_stop():
	if randf() < 0.3:
		is_idling = true
		idle_timer = randf_range(1.0, 3.0)
		sprite.play("idle")
