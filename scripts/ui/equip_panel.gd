extends CanvasLayer

var match_ref: Node3D
var root: Control
var open := false
var info_label: Label

func _ready() -> void:
	layer = 20
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := PanelContainer.new()
	panel.position = Vector2(340, 80)
	panel.size = Vector2(600, 560)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(panel)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.12, 0.16, 0.97)
	style.border_color = Color(0.3, 0.6, 0.8, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", style)
	var v := VBoxContainer.new()
	v.size = Vector2(560, 520)
	v.position = Vector2(20, 20)
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := Label.new()
	title.text = "LOADOUT & SETTINGS  (Tab to close)"
	title.add_theme_font_size_override("font_size", 26)
	title.modulate = Color(0.4, 0.8, 1)
	v.add_child(title)
	v.add_child(_section_label("CHARACTER"))
	var char_row := HBoxContainer.new()
	char_row.add_theme_constant_override("separation", 12)
	var jett_btn := _make_button("Jett 捷风")
	var reyna_btn := _make_button("Reyna 蕾娜")
	char_row.add_child(jett_btn)
	char_row.add_child(reyna_btn)
	v.add_child(char_row)
	jett_btn.pressed.connect(func(): Settings.selected_character = "jett"; match_ref.player.switch_character("jett"))
	reyna_btn.pressed.connect(func(): Settings.selected_character = "reyna"; match_ref.player.switch_character("reyna"))
	v.add_child(_section_label("WEAPON"))
	var weapon_row := HBoxContainer.new()
	weapon_row.add_theme_constant_override("separation", 8)
	var weapon_buttons := {}
	for key in ["classic", "sheriff", "vandal", "operator"]:
		var cfg: Dictionary = preload("res://data/weapons.gd").WEAPONS[key]
		var btn := _make_button(cfg["short"])
		btn.custom_minimum_size = Vector2(120, 40)
		weapon_row.add_child(btn)
		weapon_buttons[key] = btn
		btn.pressed.connect(_select_weapon.bind(key))
	v.add_child(weapon_row)
	info_label = Label.new()
	info_label.text = ""
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.custom_minimum_size = Vector2(520, 60)
	info_label.add_theme_font_size_override("font_size", 15)
	info_label.modulate = Color(0.85, 0.9, 0.95)
	v.add_child(info_label)
	for key in ["classic", "sheriff", "vandal", "operator"]:
		weapon_buttons[key].mouse_entered.connect(_show_weapon_info.bind(key))
	v.add_child(_section_label("ARMOR (applies next round)"))
	var armor_row := HBoxContainer.new()
	armor_row.add_theme_constant_override("separation", 8)
	var armor_names := {"none": "No armor", "light": "Light 25", "heavy": "Heavy 50", "regen": "Regenerating"}
	for key in ["none", "light", "heavy", "regen"]:
		var btn := _make_button(armor_names[key])
		armor_row.add_child(btn)
		btn.pressed.connect(_select_armor.bind(key))
	v.add_child(armor_row)
	v.add_child(_section_label("CROSSHAIR"))
	var ch_row := HBoxContainer.new()
	ch_row.add_theme_constant_override("separation", 8)
	var mode_btn := _make_button("")
	var color_btn := _make_button("")
	var size_btn := _make_button("")
	ch_row.add_child(mode_btn)
	ch_row.add_child(color_btn)
	ch_row.add_child(size_btn)
	v.add_child(ch_row)
	var refresh_ch := func():
		mode_btn.text = "Crosshair: " + ("Dynamic" if Settings.crosshair_mode == "dynamic" else "Static")
		color_btn.text = "Color: switch"
		size_btn.text = "Size: x%.1f" % Settings.crosshair_size
	refresh_ch.call()
	mode_btn.pressed.connect(func():
		Settings.crosshair_mode = "static" if Settings.crosshair_mode == "dynamic" else "dynamic"
		refresh_ch.call())
	color_btn.pressed.connect(func():
		var colors := [Color(0, 1, 0.55), Color(1, 0.3, 0.3), Color(1, 1, 1), Color(0.4, 0.9, 1), Color(1, 0.8, 0.2)]
		var idx := colors.find(Settings.crosshair_color)
		idx = (idx + 1) % colors.size()
		Settings.crosshair_color = colors[idx])
	size_btn.pressed.connect(func():
		Settings.crosshair_size = 1.5 if Settings.crosshair_size < 1.5 else 1.0
		refresh_ch.call())
	var hint := Label.new()
	hint.text = "HINT: 1-4 weapons  Q/E/C skills  X ult  F plant/defuse  Tab this panel  Esc pause"
	hint.add_theme_font_size_override("font_size", 13)
	hint.modulate = Color(0.6, 0.7, 0.8)
	v.add_child(hint)

func _select_weapon(key: String) -> void:
	Settings.selected_weapon = key
	match_ref.player.weapon_sys.select(preload("res://data/weapons.gd").WEAPONS.keys().find(key))

func _show_weapon_info(key: String) -> void:
	var cfg: Dictionary = preload("res://data/weapons.gd").WEAPONS[key]
	info_label.text = "%s - DMG %d/%d  MAG %d  %s" % [cfg["name"], cfg["body_dmg"], cfg["head_dmg"], cfg["mag"], _weapon_desc(key)]

func _select_armor(key: String) -> void:
	Settings.armor_type = key
	Bus.equipped_changed.emit()

func _section_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 17)
	l.modulate = Color(0.6, 0.8, 1)
	return l

func _make_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 38)
	return b

func _weapon_desc(key: String) -> String:
	match key:
		"classic":
			return "semi-auto, RMB: 3-round burst"
		"sheriff":
			return "heavy semi-auto, high recoil"
		"vandal":
			return "full-auto, RMB ADS zoom"
		"operator":
			return "bolt-action sniper, RMB scope"
	return ""

func toggle() -> void:
	open = not open
	root.visible = open
	if open:
		get_tree().paused = false
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("equip") and match_ref != null and not match_ref.match_over:
		toggle()
	if event.is_action_pressed("pause") and open:
		toggle()
