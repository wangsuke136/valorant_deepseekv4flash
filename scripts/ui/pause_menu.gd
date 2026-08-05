extends CanvasLayer

var match_ref: Node3D
var root: Control
var open := false

func _ready() -> void:
	layer = 30
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := PanelContainer.new()
	panel.position = Vector2(390, 90)
	panel.size = Vector2(500, 540)
	root.add_child(panel)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.12, 0.16, 0.97)
	style.border_color = Color(0.8, 0.4, 0.2, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", style)
	var v := VBoxContainer.new()
	v.position = Vector2(24, 20)
	v.size = Vector2(450, 500)
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var title := Label.new()
	title.text = "PAUSED"
	title.add_theme_font_size_override("font_size", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var resume := Button.new()
	resume.text = "Resume"
	resume.custom_minimum_size = Vector2(0, 42)
	resume.pressed.connect(close)
	v.add_child(resume)
	var restart := Button.new()
	restart.text = "Restart Match"
	restart.custom_minimum_size = Vector2(0, 42)
	restart.pressed.connect(_restart)
	v.add_child(restart)
	var menu := Button.new()
	menu.text = "Main Menu"
	menu.custom_minimum_size = Vector2(0, 42)
	menu.pressed.connect(_to_menu)
	v.add_child(menu)
	v.add_child(_label("SENSITIVITY"))
	var sens_slider := HSlider.new()
	sens_slider.min_value = 0.2
	sens_slider.max_value = 3.0
	sens_slider.step = 0.1
	sens_slider.value = Settings.sensitivity
	sens_slider.value_changed.connect(Settings.set_sensitivity)
	v.add_child(sens_slider)
	v.add_child(_label("MASTER VOLUME"))
	var vol_slider := HSlider.new()
	vol_slider.min_value = 0.0
	vol_slider.max_value = 1.0
	vol_slider.step = 0.05
	vol_slider.value = Settings.master_volume
	vol_slider.value_changed.connect(Settings.set_volume)
	v.add_child(vol_slider)
	var ch_btn := Button.new()
	ch_btn.text = "Crosshair: dynamic"
	ch_btn.custom_minimum_size = Vector2(0, 40)
	var refresh := func():
		ch_btn.text = "Crosshair: " + ("Dynamic" if Settings.crosshair_mode == "dynamic" else "Static")
	refresh.call()
	ch_btn.pressed.connect(func():
		Settings.crosshair_mode = "static" if Settings.crosshair_mode == "dynamic" else "dynamic"
		refresh.call())
	v.add_child(ch_btn)
	var quit := Button.new()
	quit.text = "Quit Game"
	quit.custom_minimum_size = Vector2(0, 42)
	quit.pressed.connect(func(): get_tree().quit())
	v.add_child(quit)

func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 14)
	l.modulate = Color(0.7, 0.8, 0.9)
	return l

func _restart() -> void:
	close()
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	match_ref.start_round(1)

func _to_menu() -> void:
	close()
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://main.tscn")

func open_menu() -> void:
	open = true
	root.visible = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func close() -> void:
	open = false
	root.visible = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and match_ref != null and not match_ref.match_over:
		if open:
			close()
		else:
			open_menu()
