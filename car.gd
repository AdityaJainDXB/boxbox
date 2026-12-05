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
var press_pos = Vector2()
var drs_timer = 0.0
var menu = PopupMenu.new()
var hovering = false

@onready var sprite = $AnimatedSprite2D
@onready var area = $Area2D

func _ready():
	screen_rect = DisplayServer.screen_get_usable_rect()
	window_size = Vector2(DisplayServer.window_get_size())
	pos = Vector2(DisplayServer.window_get_position())
	sprite.play("drive")
	area.input_event.connect(_on_area_input)
	menu.add_item("Pit Stop", 0)
	menu.add_item("DRS Boost", 1)
	menu.add_item("QUIT", 2)
	add_child(menu)
	menu.id_pressed.connect(_on_menu_pressed)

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
		
		var release_pos = Vector2(DisplayServer.mouse_get_position())
		if release_pos.distance_to(press_pos) < 5:
			hop()

	# Pit stop: stand still until the timer runs out
	if is_idling:
		idle_timer -= delta
		if idle_timer <= 0:
			is_idling = false
			sprite.play("drive")
		return

	var mouse = Vector2(DisplayServer.mouse_get_position())
	var k = window_size / 200.0
	var car_rect = Rect2(pos + Vector2(4, 56) * k, Vector2(192, 88) * k)
	hovering = car_rect.has_point(mouse)

	var current_speed = speed
	if drs_timer > 0:
		drs_timer -= delta
		current_speed = speed * 2
		if drs_timer <= 0:
			sprite.modulate = Color(1,1,1)
	if hovering:
		current_speed = current_speed * 0.3
	pos += direction * current_speed * delta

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
		press_pos = mouse_pos
		if event.double_click:
			start_drs()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		menu.popup(Rect2i(Vector2i(get_viewport().get_mouse_position()), Vector2i(0, 0)))

func maybe_pit_stop():
	if randf() < 0.3:
		is_idling = true
		idle_timer = randf_range(1.0, 3.0)
		sprite.play("idle")

# Feature 1: click the car to make it hop
func hop():
	var tween = create_tween()
	tween.tween_property(sprite, "position:y", 75.0, 0.12)
	tween.tween_property(sprite, "position:y", 100.0, 0.12)

func start_drs():
	drs_timer = 3.0
	sprite.modulate = Color(0.6, 0.8, 1.6)

func pit_stop():
	is_idling = true
	idle_timer = 3.0
	sprite.play("idle")

func _on_menu_pressed(id):
	if id == 0:
		pit_stop()
	elif id == 1:
		start_drs()
	elif id == 2:
		get_tree().quit()

func _input(event):
	if hovering and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			speed = min(speed + 25, 600)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			speed = max(speed - 25, 50)
	if hovering and event is InputEventPanGesture:
		speed = clamp(speed + event.delta.y * 10, 50, 600)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			start_drs()
		elif event.keycode == KEY_P:
			pit_stop()
