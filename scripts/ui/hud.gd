extends CanvasLayer

var match_ref: Node3D
var root: Control
var crosshair: Control
var hp_label: Label
var hp_bar: ColorRect
var armor_label: Label
var armor_bar: ColorRect
var armor_extra: Label
var ammo_label: Label
var weapon_label: Label
var reload_bar: ColorRect
var reload_holder: Control
var skill_boxes: Array = []
var top_label: Label
var spike_label: Label
var enemies_label: Label
var killfeed_box: VBoxContainer
var message_label: Label
var banner_label: Label
var banner_sub: Label
var banner_box: Control
var damage_flash: ColorRect
var purple_vignette: ColorRect
var smoke_overlay: ColorRect
var death_overlay: Control
var scope_draw: Control
var progress_bar: ColorRect
var progress_holder: Control
var spread_cur := 0.0
var hitmark_timer := 0.0
var hitmark_head := false
var dmg_dir := -1.0
var dmg_dir_timer := 0.0
var ads_overlay: Control

func _ready() -> void:
	layer = 10
	_build()
	_connect_signals()

func _build() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	crosshair = Control.new()
	crosshair.set_anchors_preset(Control.PRESET_FULL_RECT)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.draw.connect(_draw_crosshair)
	root.add_child(crosshair)
	scope_draw = Control.new()
	scope_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	scope_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope_draw.draw.connect(_draw_scope)
	scope_draw.visible = false
	root.add_child(scope_draw)
	damage_flash = ColorRect.new()
	damage_flash.color = Color(0.8, 0, 0, 0.0)
	damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(damage_flash)
	purple_vignette = ColorRect.new()
	purple_vignette.color = Color(0.4, 0.1, 0.6, 0.0)
	purple_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	purple_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(purple_vignette)
	smoke_overlay = ColorRect.new()
	smoke_overlay.color = Color(0.25, 0.3, 0.35, 0.0)
	smoke_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	smoke_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(smoke_overlay)
	_build_top_bar()
	_build_bottom_left()
	_build_bottom_right()
	_build_skill_bar()
	_build_feed_and_banners()

func _connect_signals() -> void:
	Bus.round_started.connect(_on_round_started)
	Bus.round_ended.connect(_on_round_ended)
	Bus.match_ended.connect(_on_match_ended)
	Bus.health_changed.connect(_on_health)
	Bus.armor_changed.connect(_on_armor)
	Bus.ammo_changed.connect(_on_ammo)
	Bus.skills_changed.connect(_on_skills)
	Bus.spike_changed.connect(_on_spike)
	Bus.killfeed.connect(_on_killfeed)
	Bus.hit_marker.connect(_on_hitmark)
	Bus.damage_direction.connect(_on_damage_dir)
	Bus.player_died.connect(_on_player_died)
	Bus.player_respawned.connect(_on_respawned)
	Bus.enemies_left.connect(_on_enemies_left)
	Bus.effect_message.connect(_on_message)
	Bus.crosshair_tick.connect(_on_crosshair_tick)
	Bus.equipped_changed.connect(_refresh_equipped)
	Settings.settings_changed.connect(_refresh_equipped)

func _build_top_bar() -> void:
	top_label = Label.new()
	top_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_label.add_theme_font_size_override("font_size", 26)
	top_label.modulate = Color(1, 1, 1)
	top_label.position = Vector2(0, 8)
	top_label.size = Vector2(1280, 40)
	top_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_label.offset_left = 0
	top_label.offset_right = 0
	root.add_child(top_label)
	spike_label = Label.new()
	spike_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spike_label.add_theme_font_size_override("font_size", 20)
	spike_label.position = Vector2(0, 42)
	spike_label.size = Vector2(1280, 30)
	root.add_child(spike_label)
	enemies_label = Label.new()
	enemies_label.add_theme_font_size_override("font_size", 22)
	enemies_label.position = Vector2(1180, 12)
	enemies_label.size = Vector2(90, 30)
	enemies_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	enemies_label.modulate = Color(1, 0.4, 0.3)
	root.add_child(enemies_label)

func _build_bottom_left() -> void:
	var panel := VBoxContainer.new()
	panel.position = Vector2(24, 560)
	panel.size = Vector2(320, 140)
	panel.add_theme_constant_override("separation", 4)
	root.add_child(panel)
	var char_label := Label.new()
	char_label.text = "Jett 捷风"
	char_label.add_theme_font_size_override("font_size", 18)
	panel.add_child(char_label)
	panel.set_meta("char_label", char_label)
	hp_label = Label.new()
	hp_label.text = "HP 100"
	hp_label.add_theme_font_size_override("font_size", 20)
	panel.add_child(hp_label)
	hp_bar = ColorRect.new()
	hp_bar.color = Color(0.2, 1, 0.3)
	hp_bar.size = Vector2(220, 14)
	panel.add_child(hp_bar)
	armor_label = Label.new()
	armor_label.text = "ARMOR 50"
	armor_label.add_theme_font_size_override("font_size", 16)
	panel.add_child(armor_label)
	armor_bar = ColorRect.new()
	armor_bar.color = Color(0.3, 0.6, 1)
	armor_bar.size = Vector2(220, 10)
	panel.add_child(armor_bar)
	armor_extra = Label.new()
	armor_extra.text = ""
	armor_extra.add_theme_font_size_override("font_size", 14)
	armor_extra.modulate = Color(0.7, 1, 0.8)
	panel.add_child(armor_extra)

func _build_bottom_right() -> void:
	var panel := VBoxContainer.new()
	panel.position = Vector2(960, 560)
	panel.size = Vector2(300, 120)
	panel.add_theme_constant_override("separation", 4)
	root.add_child(panel)
	weapon_label = Label.new()
	weapon_label.text = "VANDAL"
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weapon_label.add_theme_font_size_override("font_size", 22)
	panel.add_child(weapon_label)
	ammo_label = Label.new()
	ammo_label.text = "25 / 50"
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ammo_label.add_theme_font_size_override("font_size", 30)
	ammo_label.modulate = Color(1, 1, 1)
	panel.add_child(ammo_label)
	reload_holder = Control.new()
	reload_holder.custom_minimum_size = Vector2(220, 12)
	panel.add_child(reload_holder)
	reload_bar = ColorRect.new()
	reload_bar.color = Color(0.9, 0.8, 0.2)
	reload_bar.size = Vector2(0, 12)
	reload_bar.position = Vector2(80, 0)
	reload_holder.add_child(reload_bar)
	reload_holder.visible = false

func _build_skill_bar() -> void:
	var hbox := HBoxContainer.new()
	hbox.position = Vector2(0, 640)
	hbox.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hbox.offset_left = -220
	hbox.offset_top = -72
	hbox.offset_right = 220
	hbox.offset_bottom = -12
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 12)
	root.add_child(hbox)
	for i in 4:
		var box := Panel.new()
		box.custom_minimum_size = Vector2(96, 58)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0.55)
		style.border_color = Color(1, 1, 1, 0.25)
		style.set_border_width_all(1)
		style.set_corner_radius_all(6)
		box.add_theme_stylebox_override("panel", style)
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 4
		v.offset_top = 4
		v.offset_right = -4
		v.offset_bottom = -4
		box.add_child(v)
		var key_label := Label.new()
		key_label.text = "Q"
		key_label.add_theme_font_size_override("font_size", 15)
		key_label.modulate = Color(0.7, 0.9, 1)
		v.add_child(key_label)
		var name_label := Label.new()
		name_label.text = "Skill"
		name_label.add_theme_font_size_override("font_size", 11)
		name_label.modulate = Color(0.9, 0.9, 0.9)
		v.add_child(name_label)
		var charges_label := Label.new()
		charges_label.text = ""
		charges_label.add_theme_font_size_override("font_size", 13)
		charges_label.modulate = Color(1, 0.85, 0.3)
		v.add_child(charges_label)
		hbox.add_child(box)
		skill_boxes.append({"box": box, "key": key_label, "name": name_label, "charges": charges_label})

func _build_feed_and_banners() -> void:
	killfeed_box = VBoxContainer.new()
	killfeed_box.position = Vector2(980, 70)
	killfeed_box.size = Vector2(290, 300)
	killfeed_box.add_theme_constant_override("separation", 4)
	root.add_child(killfeed_box)
	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 24)
	message_label.position = Vector2(0, 580)
	message_label.size = Vector2(1280, 40)
	message_label.modulate = Color(1, 1, 1, 0)
	root.add_child(message_label)
	banner_box = Control.new()
	banner_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner_box)
	banner_label = Label.new()
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.add_theme_font_size_override("font_size", 64)
	banner_label.position = Vector2(0, 240)
	banner_label.size = Vector2(1280, 80)
	banner_box.add_child(banner_label)
	banner_sub = Label.new()
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_sub.add_theme_font_size_override("font_size", 26)
	banner_sub.position = Vector2(0, 320)
	banner_sub.size = Vector2(1280, 40)
	banner_box.add_child(banner_sub)
	banner_box.visible = false
	progress_holder = Control.new()
	progress_holder.set_anchors_preset(Control.PRESET_CENTER)
	progress_holder.offset_left = -200
	progress_holder.offset_top = -10
	progress_holder.offset_right = 200
	progress_holder.offset_bottom = 10
	progress_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(progress_holder)
	progress_bar = ColorRect.new()
	progress_bar.color = Color(0.2, 1, 0.4)
	progress_bar.size = Vector2(400, 20)
	progress_holder.add_child(progress_bar)
	var progress_bg := ColorRect.new()
	progress_bg.color = Color(0, 0, 0, 0.6)
	progress_bg.size = Vector2(400, 20)
	progress_holder.add_child(progress_bg)
	
	progress_bar.move_to_front()
	progress_holder.visible = false
	death_overlay = Control.new()
	death_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(death_overlay)
	var death_rect := ColorRect.new()
	death_rect.color = Color(0.4, 0, 0, 0.45)
	death_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_overlay.add_child(death_rect)
	var death_label := Label.new()
	death_label.text = "YOU DIED"
	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_label.add_theme_font_size_override("font_size", 48)
	death_label.position = Vector2(0, 300)
	death_label.size = Vector2(1280, 70)
	death_label.modulate = Color(1, 0.2, 0.2)
	death_overlay.add_child(death_label)
	death_overlay.visible = false
	ads_overlay = ColorRect.new()
	ads_overlay.color = Color(0, 0, 0, 0.35)
	ads_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	ads_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ads_overlay.visible = false
	root.add_child(ads_overlay)

func _process(delta: float) -> void:
	if match_ref == null or not is_instance_valid(match_ref):
		return
	var m := match_ref
	if m.phase == "live":
		var mins := int(m.timer) / 60
		var secs := int(m.timer) % 60
		var side_text := "ATTACK" if m.player_side == "atk" else "DEFEND"
		var color := Color(1, 0.6, 0.4) if m.player_side == "atk" else Color(0.4, 0.8, 1)
		top_label.text = "ROUND %d    [%s]    %d : %d    %02d:%02d" % [m.round, side_text, m.player_score, m.bot_score, mins, secs]
		top_label.modulate = color
		top_label.add_theme_color_override("font_color", color)
		if m.timer < 15.0:
			top_label.modulate = Color(1, 0.3, 0.3)
	else:
		top_label.text = "ROUND %d    %d : %d" % [m.round, m.player_score, m.bot_score]
	if m.phase == "intro":
		top_label.text += "    starting..."
	if hitmark_timer > 0.0:
		hitmark_timer -= delta
	if dmg_dir_timer > 0.0:
		dmg_dir_timer -= delta
	crosshair.queue_redraw()
	scope_draw.queue_redraw()
	var player = m.player
	if player != null and is_instance_valid(player):
		var in_smoke: bool = m.player_in_smoke()
		smoke_overlay.color.a = move_toward(smoke_overlay.color.a, 0.55 if in_smoke else 0.0, delta * 4.0)
		if player.char_id == "reyna":
			var pv: float = 0.22
			if player.dismiss_state:
				pv = 0.4
			if player.skills != null and player.skills.has_method("get_empress_time") and player.skills.empress_active:
				pv = 0.35
			purple_vignette.color.a = move_toward(purple_vignette.color.a, pv, delta * 4.0)
		else:
			purple_vignette.color.a = move_toward(purple_vignette.color.a, 0.0, delta * 4.0)
		var scoped: bool = player.weapon_sys.ads and player.weapon_sys.current == "operator"
		scope_draw.visible = scoped
		ads_overlay.visible = player.weapon_sys.ads and not scoped and player.weapon_sys.current == "vandal"
	damage_flash.color.a = maxf(0.0, damage_flash.color.a - delta * 1.4)

func _draw_crosshair() -> void:
	var size := crosshair.size
	var center := size / 2.0
	var color := Settings.crosshair_color
	var gap := 8.0 * Settings.crosshair_size
	if Settings.crosshair_mode == "dynamic":
		gap = (8.0 + spread_cur * 900.0) * Settings.crosshair_size
	var len := 9.0 * Settings.crosshair_size
	var thick := 2.0
	var draw := crosshair
	draw.draw_line(center + Vector2(-gap - len, 0), center + Vector2(-gap, 0), color, thick)
	draw.draw_line(center + Vector2(gap, 0), center + Vector2(gap + len, 0), color, thick)
	draw.draw_line(center + Vector2(0, -gap - len), center + Vector2(0, -gap), color, thick)
	draw.draw_line(center + Vector2(0, gap), center + Vector2(0, gap + len), color, thick)
	draw.draw_rect(Rect2(center - Vector2(0.75, 0.75), Vector2(1.5, 1.5)), color)
	if hitmark_timer > 0.0:
		var hc := Color(1, 0.2, 0.2) if not hitmark_head else Color(1, 1, 0)
		var hl := 7.0 + (1.0 - hitmark_timer) * 3.0
		draw.draw_line(center - Vector2(hl, hl), center - Vector2(3, 3), hc, 2.5)
		draw.draw_line(center + Vector2(hl, -hl), center + Vector2(3, -3), hc, 2.5)
		draw.draw_line(center - Vector2(hl, -hl), center - Vector2(3, -3), hc, 2.5)
		draw.draw_line(center + Vector2(hl, hl), center + Vector2(3, 3), hc, 2.5)
	if dmg_dir_timer > 0.0:
		var ang := deg_to_rad(dmg_dir)
		var draw_center := center
		var r_in := 260.0
		var r_out := 300.0
		var p1 := draw_center + Vector2(cos(ang - 0.35), sin(ang - 0.35)) * r_in
		var p2 := draw_center + Vector2(cos(ang + 0.35), sin(ang + 0.35)) * r_in
		var p3 := draw_center + Vector2(cos(ang + 0.35), sin(ang + 0.35)) * r_out
		var p4 := draw_center + Vector2(cos(ang - 0.35), sin(ang - 0.35)) * r_out
		draw.draw_colored_polygon(PackedVector2Array([p1, p2, p3, p4]), Color(1, 0.2, 0.2, 0.9))

func _draw_scope() -> void:
	var size := scope_draw.size
	var center := size / 2.0
	var radius := 240.0
	var black := Color(0, 0, 0, 0.98)
	scope_draw.draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, center.y - radius)), black)
	scope_draw.draw_rect(Rect2(Vector2(0, center.y + radius), Vector2(size.x, size.y - center.y - radius)), black)
	scope_draw.draw_rect(Rect2(Vector2(0, center.y - radius), Vector2(center.x - radius, radius * 2)), black)
	scope_draw.draw_rect(Rect2(Vector2(center.x + radius, center.y - radius), Vector2(center.x - radius, radius * 2)), black)
	scope_draw.draw_circle(center, radius, Color(0, 0, 0, 0.0))
	var line_color := Color(0, 0, 0, 1)
	scope_draw.draw_line(Vector2(center.x - radius, center.y), Vector2(center.x + radius, center.y), line_color, 1.0)
	scope_draw.draw_line(Vector2(center.x, center.y - radius), Vector2(center.x, center.y + radius), line_color, 1.0)
	var tick := 6.0
	for i in range(1, 6):
		scope_draw.draw_line(Vector2(center.x - radius + i * (radius / 6.0), center.y), Vector2(center.x - radius + i * (radius / 6.0), center.y + 3.0), line_color, 1.0)
		scope_draw.draw_line(Vector2(center.x - radius + i * (radius / 6.0), center.y), Vector2(center.x - radius + i * (radius / 6.0), center.y - 3.0), line_color, 1.0)
		scope_draw.draw_line(Vector2(center.x, center.y - radius + i * (radius / 6.0)), Vector2(center.x + 3.0, center.y - radius + i * (radius / 6.0)), line_color, 1.0)
		scope_draw.draw_line(Vector2(center.x, center.y - radius + i * (radius / 6.0)), Vector2(center.x - 3.0, center.y - radius + i * (radius / 6.0)), line_color, 1.0)

func _on_round_started(_r: int, _s: String) -> void:
	banner_box.visible = false
	death_overlay.visible = false
	progress_holder.visible = false
	hitmark_timer = 0.0
	for node in killfeed_box.get_children():
		node.queue_free()

func _on_round_ended(attacker_won: bool, reason: String) -> void:
	var player_won := attacker_won if match_ref.player_side == "atk" else not attacker_won
	banner_label.text = "ROUND WON" if player_won else "ROUND LOST"
	banner_label.add_theme_color_override("font_color", Color(0.3, 1, 0.5) if player_won else Color(1, 0.3, 0.3))
	banner_sub.text = reason
	banner_box.visible = true
	banner_box.scale = Vector2(0.6, 0.6)
	var tw := create_tween()
	tw.tween_property(banner_box, "scale", Vector2.ONE, 0.25)

func _on_match_ended(player_won: bool, ps: int, bs: int) -> void:
	banner_label.text = "MATCH WON" if player_won else "MATCH LOST"
	banner_label.add_theme_color_override("font_color", Color(0.3, 1, 0.5) if player_won else Color(1, 0.3, 0.3))
	banner_sub.text = "Final score %d : %d" % [ps, bs]
	banner_box.visible = true
	banner_box.scale = Vector2(0.5, 0.5)
	var tw := create_tween()
	tw.tween_property(banner_box, "scale", Vector2.ONE, 0.3)
	var resume := Button.new()
	resume.text = "Return to Menu"
	resume.position = Vector2(540, 420)
	resume.size = Vector2(200, 44)
	resume.pressed.connect(_back_to_menu)
	root.add_child(resume)

func _back_to_menu() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://main.tscn")

func _on_health(hp: int, max_hp: int) -> void:
	hp_label.text = "HP %d / %d" % [hp, max_hp]
	hp_bar.color = Color(0.2, 1, 0.3) if hp > 55 else (Color(1, 0.8, 0.2) if hp > 25 else Color(1, 0.25, 0.2))
	hp_bar.size.x = 220.0 * hp / max_hp

func _on_armor(armor: int, armor_max: int, reserve: float, waiting: bool, regen: bool) -> void:
	armor_label.text = "ARMOR %d / %d" % [armor, armor_max]
	armor_bar.color = Color(0.3, 0.6, 1)
	armor_bar.size.x = 220.0 * armor / maxf(armor_max, 1.0)
	var txt := ""
	if reserve > 0.0:
		txt = "REGEN RESERVE %d" % int(reserve)
		if waiting:
			txt += "  [WAITING]"
		if regen:
			txt += "  [RECOVERING]"
	armor_extra.text = txt

func _on_ammo(name: String, mag: int, reserve: int, reloading: bool) -> void:
	weapon_label.text = name
	ammo_label.text = "%d / %d" % [mag, reserve]
	ammo_label.modulate = Color(1, 0.4, 0.3) if mag == 0 else Color(1, 1, 1)
	reload_holder.visible = reloading
	if reloading:
		var cfg: Dictionary = match_ref.player.weapon_sys.weapons_data[match_ref.player.weapon_sys.current]
		var ratio: float = 1.0 - (match_ref.player.weapon_sys.reload_timer / cfg["reload_time"])
		reload_bar.size.x = 220.0 * clampf(ratio, 0, 1)

func _on_skills(skills: Array) -> void:
	for i in 4:
		var s: Dictionary = skills[i] if i < skills.size() else {}
		var data: Dictionary = skill_boxes[i]
		var box: Panel = data["box"]
		data["key"].text = s.get("key", "")
		data["name"].text = s.get("name", "")
		var charges: int = s.get("charges", 0)
		var ready: bool = s.get("ready", false)
		var is_ult: bool = s.get("ult", false)
		if is_ult:
			data["charges"].text = "READY" if ready else "CHARGING"
			data["charges"].modulate = Color(1, 0.7, 0.2) if ready else Color(0.5, 0.5, 0.5)
			var style := box.get_theme_stylebox("panel") as StyleBoxFlat
			style.border_color = Color(1, 0.6, 0.2, 1.0) if ready else Color(1, 1, 1, 0.25)
		else:
			data["charges"].text = "x%d" % charges if charges > 0 else "EMPTY"
			data["charges"].modulate = Color(1, 0.85, 0.3) if charges > 0 else Color(0.5, 0.5, 0.5)
			var style := box.get_theme_stylebox("panel") as StyleBoxFlat
			style.border_color = Color(0.3, 1, 0.5, 1.0) if charges > 0 else Color(1, 1, 1, 0.25)

func _on_spike(status: String, time_left: float, plant_prog: float, defuse_prog: float) -> void:
	var player = match_ref.player
	if status == "carried":
		spike_label.text = "SPIKE: carried by " + ("YOU" if match_ref.player_side == "atk" else "ENEMY")
		spike_label.modulate = Color(1, 0.85, 0.5)
	elif status == "planting":
		spike_label.text = "PLANTING..."
		progress_holder.visible = true
		progress_bar.color = Color(1, 0.6, 0.2)
		progress_bar.size.x = 400.0 * clampf(plant_prog, 0, 1)
	elif status == "defusing":
		spike_label.text = "DEFUSING..."
		progress_holder.visible = true
		progress_bar.color = Color(0.3, 1, 0.6)
		progress_bar.size.x = 400.0 * clampf(defuse_prog, 0, 1)
	elif status == "planted":
		progress_holder.visible = false
		var secs := int(time_left)
		spike_label.text = "SPIKE PLANTED at %s  -  %d" % [match_ref.spike.plant_site, secs]
		spike_label.modulate = Color(1, 0.3, 0.2) if time_left < 15.0 else Color(1, 0.7, 0.3)
		spike_label.add_theme_color_override("font_color", Color(1, 0.3, 0.2) if time_left < 15.0 else Color(1, 0.7, 0.3))

func _on_killfeed(msg: String) -> void:
	var label := Label.new()
	label.text = msg
	label.add_theme_font_size_override("font_size", 16)
	label.modulate = Color(1, 0.9, 0.9)
	killfeed_box.add_child(label)
	killfeed_box.move_child(label, 0)
	if killfeed_box.get_child_count() > 6:
		killfeed_box.get_child(killfeed_box.get_child_count() - 1).queue_free()
	var tw := create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(label, "modulate:a", 0.0, 0.5)
	tw.tween_callback(label.queue_free)

func _on_hitmark(head: bool) -> void:
	hitmark_timer = 0.22
	hitmark_head = head

func _on_damage_dir(angle: float) -> void:
	dmg_dir = angle
	dmg_dir_timer = 1.2
	damage_flash.color.a = 0.25

func _on_player_died() -> void:
	death_overlay.visible = true
	damage_flash.color.a = 0.5
	progress_holder.visible = false

func _on_respawned() -> void:
	death_overlay.visible = false

func _on_enemies_left(n: int) -> void:
	enemies_label.text = "ENEMIES: %d" % n

func _on_message(msg: String, color: Color) -> void:
	if msg == "":
		return
	message_label.text = msg
	message_label.add_theme_color_override("font_color", color)
	message_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(message_label, "modulate:a", 0.0, 0.4)

func _on_crosshair_tick(spread: float) -> void:
	spread_cur = spread

func _refresh_equipped() -> void:
	if match_ref == null or not is_instance_valid(match_ref):
		return
	var player = match_ref.player
	var panel := root.get_node_or_null("CharPanel")
	pass
