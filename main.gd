extends Node

var menu_root: Control
var settings_root: Control
var controls_root: Control
var autotest: Node

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(maxf(Settings.master_volume, 0.0001)))
	var args := OS.get_cmdline_user_args()
	if args.has("--autotest"):
		_run_autotest()
		return
	if args.has("--autostart"):
		_build_menu()
		_start_game()
		return
	_build_menu()

func _run_autotest() -> void:
	autotest = Node.new()
	autotest.name = "AutoTest"
	autotest.set_script(preload("res://autotest.gd"))
	add_child(autotest)

func _build_menu() -> void:
	menu_root = Control.new()
	menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu_root)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.1, 0.13)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_root.add_child(bg)
	var title := Label.new()
	title.text = "VAL TACTICAL DEMO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 60)
	title.modulate = Color(0.4, 0.8, 1)
	title.position = Vector2(0, 120)
	title.size = Vector2(1280, 80)
	menu_root.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "单机战术射击 Demo · 捷风 / 蕾娜 · 爆破模式 vs 5 人机"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.modulate = Color(0.7, 0.8, 0.9)
	subtitle.position = Vector2(0, 200)
	subtitle.size = Vector2(1280, 40)
	menu_root.add_child(subtitle)
	var v := VBoxContainer.new()
	v.position = Vector2(490, 300)
	v.size = Vector2(300, 320)
	v.add_theme_constant_override("separation", 12)
	menu_root.add_child(v)
	var start := _menu_button("START GAME")
	start.pressed.connect(_start_game)
	v.add_child(start)
	var controls := _menu_button("CONTROLS")
	controls.pressed.connect(_show_controls)
	v.add_child(controls)
	var settings := _menu_button("SETTINGS")
	settings.pressed.connect(_show_settings)
	v.add_child(settings)
	var quit := _menu_button("QUIT")
	quit.pressed.connect(func(): get_tree().quit())
	v.add_child(quit)
	var hint := Label.new()
	hint.text = "Tab 切换角色 (Jett/Reyna) · 鼠标灵敏度 / 音量在暂停菜单调整"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(0.5, 0.6, 0.7)
	hint.position = Vector2(0, 640)
	hint.size = Vector2(1280, 60)
	menu_root.add_child(hint)

func _menu_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 20)
	return b

func _start_game() -> void:
	AudioFX.click()
	var match_node := preload("res://scripts/match/match.gd").new()
	match_node.name = "Match"
	add_child(match_node)
	menu_root.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _show_controls() -> void:
	AudioFX.click()
	controls_root = Control.new()
	controls_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(controls_root)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.06, 0.09, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	controls_root.add_child(bg)
	var panel := PanelContainer.new()
	panel.position = Vector2(240, 80)
	panel.size = Vector2(800, 560)
	controls_root.add_child(panel)
	var v := VBoxContainer.new()
	v.position = Vector2(30, 20)
	v.size = Vector2(740, 520)
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var title := Label.new()
	title.text = "CONTROLS"
	title.add_theme_font_size_override("font_size", 32)
	v.add_child(title)
	for line in [
		"Mouse - aim   WASD - move   Shift - walk   Ctrl - crouch   Space - jump",
		"LMB - shoot   RMB - alt fire / scope   R - reload   1-4 - weapons",
		"Q - skill 1   E - skill 2   C - skill 3   X - ultimate   F5 - swap character",
		"F - plant / defuse spike   Tab - loadout panel   Esc - pause",
		"Jett:  Q smoke  E updraft  C dash  X blades (LMB throw, RMB fan)",
		"Reyna:  Q blind  E devour  C dismiss  X empress (soul orbs from kills)",
		"Match: first to 5 rounds wins, max 9 rounds, sides swap after round 4",
	]:
		var l := Label.new()
		l.text = line
		l.add_theme_font_size_override("font_size", 17)
		l.modulate = Color(0.85, 0.9, 0.95)
		v.add_child(l)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(0, 44)
	back.pressed.connect(func():
		controls_root.queue_free()
		AudioFX.click())
	v.add_child(back)

func _show_settings() -> void:
	AudioFX.click()
	settings_root = Control.new()
	settings_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(settings_root)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.06, 0.09, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_root.add_child(bg)
	var panel := PanelContainer.new()
	panel.position = Vector2(340, 100)
	panel.size = Vector2(600, 520)
	settings_root.add_child(panel)
	var v := VBoxContainer.new()
	v.position = Vector2(30, 24)
	v.size = Vector2(540, 470)
	v.add_theme_constant_override("separation", 16)
	panel.add_child(v)
	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", 30)
	v.add_child(title)
	v.add_child(_setting_label("Mouse sensitivity"))
	var sens := HSlider.new()
	sens.min_value = 0.2
	sens.max_value = 3.0
	sens.step = 0.1
	sens.value = Settings.sensitivity
	sens.value_changed.connect(Settings.set_sensitivity)
	v.add_child(sens)
	v.add_child(_setting_label("Master volume"))
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = Settings.master_volume
	vol.value_changed.connect(Settings.set_volume)
	v.add_child(vol)
	v.add_child(_setting_label("Crosshair"))
	var ch := Button.new()
	ch.custom_minimum_size = Vector2(0, 40)
	var refresh := func():
		ch.text = "Mode: " + ("Dynamic" if Settings.crosshair_mode == "dynamic" else "Static")
	refresh.call()
	ch.pressed.connect(func():
		Settings.crosshair_mode = "static" if Settings.crosshair_mode == "dynamic" else "dynamic"
		refresh.call())
	v.add_child(ch)
	var color_btn := Button.new()
	color_btn.custom_minimum_size = Vector2(0, 40)
	var refresh2 := func(): color_btn.text = "Color: current"
	refresh2.call()
	color_btn.pressed.connect(func():
		var colors := [Color(0, 1, 0.55), Color(1, 0.3, 0.3), Color(1, 1, 1), Color(0.4, 0.9, 1), Color(1, 0.8, 0.2)]
		var idx := colors.find(Settings.crosshair_color)
		Settings.crosshair_color = colors[(idx + 1) % colors.size()]
		refresh2.call())
	v.add_child(color_btn)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(0, 44)
	back.pressed.connect(func():
		settings_root.queue_free()
		AudioFX.click())
	v.add_child(back)

func _setting_label(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.modulate = Color(0.7, 0.8, 0.9)
	return l
