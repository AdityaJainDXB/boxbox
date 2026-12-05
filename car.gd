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
var chase = false
var throw_vx = 0.0
var last_dx = 0.0
var falling = true
var fall_vy = 0.0
var lap_time = 0.0
var best_lap = 0.0
var bubble_timer = 0.0
var radio_timer = 8.0
var livery_hue = 0.0
var tts_voice = ""
var rival_win = null
var rival_sprite = null
var rival_dir = -1.0
var radio_lines = ["Box box!", "Push now!", "Copy that.", "Tyres are gone!", "Great pace!"]

var bubble = Label.new()
var hud = Label.new()
var smoke = CPUParticles2D.new()
var engine = AudioStreamPlayer.new()
var screech = AudioStreamPlayer.new()
var boxbox_sfx = AudioStreamPlayer.new()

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
	menu.add_item("Chase Mode", 3)
	menu.add_item("Change Livery", 4)
	menu.add_item("Rival Car", 5)
	menu.add_item("F1 Live Timing", 6)
	menu.add_item("Copy Best Lap", 7)
	menu.add_item("QUIT", 2)
	add_child(menu)
	menu.id_pressed.connect(_on_menu_pressed)
	get_viewport().gui_embed_subwindows = false
	setup_extras()
	load_game()
	var k = window_size / 200.0
	DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(4, 56) * k, Vector2(196, 56) * k, Vector2(196, 144) * k, Vector2(4, 144) * k]))
	
func _physics_process(delta: float) -> void:
	update_extras(delta)

	if is_dragging:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			var mouse_pos = Vector2(DisplayServer.mouse_get_position())
			var new_pos = mouse_pos - drag_offset
			var dx = new_pos.x - pos.x
			last_dx = dx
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
		throw_vx = last_dx * 60
		falling = true
		fall_vy = 0.0
		
		var release_pos = Vector2(DisplayServer.mouse_get_position())
		if release_pos.distance_to(press_pos) < 5:
			hop()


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

	if falling:
		var ground = screen_rect.end.y - window_size.y
		fall_vy += 1500 * delta
		pos.y += fall_vy * delta
		if pos.y >= ground:
			pos.y = ground
			falling = false
			hop()

	var current_speed = speed
	if drs_timer > 0:
		drs_timer -= delta
		current_speed = speed * 2
		if drs_timer <= 0:
			sprite.modulate = Color(1,1,1)
	if hovering:
		current_speed = current_speed * 0.3
	if chase:
		var target_x = mouse.x - window_size.x / 2
		if abs(target_x - pos.x) > 10:
			direction.x = sign(target_x - pos.x)
		else:
			current_speed = 0
	if abs(throw_vx) > 20:
		pos.x += throw_vx * delta
		throw_vx *= 0.95
	else:
		throw_vx = 0
		pos += direction * current_speed * delta

	var min_x = screen_rect.position.x
	var max_x = screen_rect.end.x - window_size.x
	var min_y = screen_rect.position.y
	var max_y = screen_rect.end.y - window_size.y

	if pos.x <= min_x or pos.x >= max_x:
		direction.x *= -1
		maybe_pit_stop()
		throw_vx *= -1
		screech.play()
		if direction.x > 0:
			finish_lap()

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
		menu.popup(Rect2i(DisplayServer.mouse_get_position(), Vector2i(0, 0)))

func maybe_pit_stop():
	if randf() < 0.3:
		is_idling = true
		idle_timer = randf_range(1.0, 3.0)
		sprite.play("idle")
		say("Box box!")

func hop():
	var tween = create_tween()
	tween.tween_property(sprite, "position:y", 75.0, 0.12)
	tween.tween_property(sprite, "position:y", 100.0, 0.12)

func start_drs():
	drs_timer = 3.0
	sprite.modulate = Color(0.6, 0.8, 1.6)
	say("DRS enabled!")

func pit_stop():
	is_idling = true
	idle_timer = 3.0
	sprite.play("idle")
	say("Box box!")


func _on_menu_pressed(id):
	if id == 0:
		pit_stop()
	elif id == 1:
		start_drs()
	elif id == 2:
		save_game()
		get_tree().quit()
	elif id == 3:
		chase = not chase
		say("Chase on" if chase else "Chase off")
	elif id == 4:
		livery_hue = fmod(livery_hue + 0.15, 1.0)
		sprite.material.set_shader_parameter("hue", livery_hue)
		save_game()
	elif id == 5:
		toggle_rival()
	elif id == 6:
		OS.shell_open("https://www.formula1.com/en/timing/f1-live")
	elif id == 7:
		DisplayServer.clipboard_set("My Boxbox best lap: %.2f s" % best_lap)
		say("Lap copied!")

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
		elif event.keycode == KEY_M:
			AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))

func setup_extras():
	bubble.position = Vector2(0, 20)
	bubble.size = Vector2(200, 30)
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.add_theme_font_size_override("font_size", 14)
	bubble.add_theme_color_override("font_outline_color", Color.BLACK)
	bubble.add_theme_constant_override("outline_size", 4)
	bubble.visible = false
	add_child(bubble)

	hud.position = Vector2(0, 160)
	hud.size = Vector2(200, 40)
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_theme_font_size_override("font_size", 11)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 3)
	add_child(hud)

	smoke.position = Vector2(30, 135)
	smoke.amount = 24
	smoke.lifetime = 0.6
	smoke.direction = Vector2(-1, 0)
	smoke.spread = 25
	smoke.initial_velocity_min = 30
	smoke.initial_velocity_max = 70
	smoke.gravity = Vector2(0, -40)
	smoke.scale_amount_min = 3
	smoke.scale_amount_max = 7
	smoke.color = Color(0.85, 0.85, 0.85, 0.6)
	smoke.emitting = false
	add_child(smoke)

	engine.stream = load("res://engine.wav")
	engine.volume_db = -18
	engine.finished.connect(engine.play)
	add_child(engine)
	engine.play()
	screech.stream = load("res://screech.wav")
	screech.volume_db = -10
	add_child(screech)
	boxbox_sfx.stream = load("res://boxbox_radio.wav")
	add_child(boxbox_sfx)

	var shader = Shader.new()
	shader.code = "shader_type canvas_item;\nuniform float hue = 0.0;\nvoid fragment() {\n\tvec3 k = vec3(0.57735);\n\tfloat a = hue * 6.28318;\n\tvec3 c = COLOR.rgb;\n\tCOLOR.rgb = c * cos(a) + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cos(a));\n}"
	var mat = ShaderMaterial.new()
	mat.shader = shader
	sprite.material = mat

	var best_score = -1
	for v in DisplayServer.tts_get_voices():
		if not v["language"].begins_with("en"):
			continue
		var vid = String(v["id"]).to_lower()
		var score = 0
		if "premium" in vid:
			score = 3
		elif "enhanced" in vid:
			score = 2
		elif "en_gb" in String(v["language"]).to_lower() or "en-gb" in String(v["language"]).to_lower():
			score = 1
		if score > best_score:
			best_score = score
			tts_voice = v["id"]

func update_extras(delta):
	lap_time += delta
	if bubble_timer > 0:
		bubble_timer -= delta
		if bubble_timer <= 0:
			bubble.visible = false
	radio_timer -= delta
	if radio_timer <= 0:
		radio_timer = randf_range(8.0, 15.0)
		say(radio_lines.pick_random())
	smoke.emitting = drs_timer > 0 or abs(throw_vx) > 20
	smoke.position.x = 170 if sprite.flip_h else 30
	smoke.direction.x = 1 if sprite.flip_h else -1
	engine.pitch_scale = 0.6 + speed / 600.0
	var shown_best = "--" if best_lap == 0 else "%.1f" % best_lap
	hud.text = "%s  %s\nLAP %.1f  BEST %s" % [Time.get_time_string_from_system().substr(0, 5), get_state(), lap_time, shown_best]
	if rival_win:
		var rp = Vector2(rival_win.position)
		rp.x += rival_dir * 180 * delta
		if rp.x <= screen_rect.position.x or rp.x >= screen_rect.end.x - window_size.x:
			rival_dir *= -1
		rival_sprite.flip_h = rival_dir < 0
		rival_win.position = Vector2i(rp)

func get_state():
	if is_dragging:
		return "DRAGGED"
	if falling:
		return "FALLING"
	if is_idling:
		return "PIT"
	if abs(throw_vx) > 20:
		return "THROWN"
	if drs_timer > 0:
		return "DRS"
	if chase:
		return "CHASE"
	return "DRIVE"

func say(text):
	bubble.text = text
	bubble.visible = true
	bubble_timer = 2.0
	if text == "Box box!":
		boxbox_sfx.play()
	elif tts_voice != "":
		DisplayServer.tts_speak(text, tts_voice, 80, 0.9, 1.1)

func finish_lap():
	if lap_time > 1.0 and (best_lap == 0 or lap_time < best_lap):
		best_lap = lap_time
		say("Fastest lap!")
		save_game()
	lap_time = 0.0

func save_game():
	var f = FileAccess.open("user://boxbox.save", FileAccess.WRITE)
	f.store_var({"best_lap": best_lap, "speed": speed, "hue": livery_hue})

func load_game():
	if FileAccess.file_exists("user://boxbox.save"):
		var f = FileAccess.open("user://boxbox.save", FileAccess.READ)
		var data = f.get_var()
		best_lap = data.get("best_lap", 0.0)
		speed = data.get("speed", 250)
		livery_hue = data.get("hue", 0.0)
		sprite.material.set_shader_parameter("hue", livery_hue)

func toggle_rival():
	if rival_win:
		rival_win.queue_free()
		rival_win = null
		return
	rival_win = Window.new()
	rival_win.size = Vector2i(window_size)
	rival_win.content_scale_size = Vector2i(200, 200)
	rival_win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	rival_win.borderless = true
	rival_win.transparent = true
	rival_win.transparent_bg = true
	rival_win.always_on_top = true
	rival_win.unfocusable = true
	rival_sprite = sprite.duplicate()
	rival_sprite.material = null
	rival_sprite.modulate = Color(0.5, 0.7, 1.0)
	rival_win.add_child(rival_sprite)
	add_child(rival_win)
	rival_sprite.play("drive")
	rival_win.position = Vector2i(int(screen_rect.end.x - window_size.x), int(screen_rect.end.y - window_size.y))
	say("Rival on track!")
