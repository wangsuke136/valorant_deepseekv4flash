extends Node3D

const ROUND_TIME := 100.0
const INTRO_TIME := 3.0
const ROUND_END_TIME := 4.0

var map: Node3D
var player: CharacterBody3D
var enemies: Array = []
var spike: Node3D
var hud: CanvasLayer
var phase := "intro"
var phase_timer := 0.0
var round := 0
var round_side_idx := 0
var player_side := "atk"
var player_score := 0
var bot_score := 0
var timer := 0.0
var attack_target := "A"
var carrier_bot: Node3D
var defusing_bot: Node3D = null
var plant_progress := 0.0
var defuse_progress := 0.0
var player_fired_recently := false
var result_text := ""
var result_color := Color.WHITE
var match_over := false
var player_dead_this_round := false
var round_started_emit := false

const BOT_WEAPONS := ["vandal", "vandal", "sheriff", "operator", "classic"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_world()

func _build_world() -> void:
	map = preload("res://scripts/world/map_builder.gd").new()
	map.name = "Map"
	add_child(map)
	player = preload("res://scripts/player/player.gd").new()
	player.name = "Player"
	add_child(player)
	player.set_match(self)
	for i in 5:
		var enemy := preload("res://scripts/enemy/enemy.gd").new()
		enemy.name = "Bot" + str(i + 1)
		add_child(enemy)
		enemies.append(enemy)
	spike = preload("res://scripts/world/spike.gd").new()
	spike.name = "Spike"
	add_child(spike)
	spike.match_ref = self
	hud = preload("res://scripts/ui/hud.gd").new()
	hud.name = "HUD"
	hud.match_ref = self
	add_child(hud)
	var equip: CanvasLayer = preload("res://scripts/ui/equip_panel.gd").new()
	equip.name = "EquipPanel"
	equip.match_ref = self
	add_child(equip)
	var pause: CanvasLayer = preload("res://scripts/ui/pause_menu.gd").new()
	pause.name = "PauseMenu"
	pause.match_ref = self
	add_child(pause)
	start_round(1)

func get_enemies() -> Array:
	return enemies

func get_soul_orbs() -> Array:
	return get_tree().get_nodes_in_group("soul_orbs")

func start_round(n: int) -> void:
	round = n
	round_side_idx = (n - 1) % 8 + 1
	player_side = "atk" if n <= 4 else "def"
	phase = "intro"
	phase_timer = INTRO_TIME
	timer = ROUND_TIME
	plant_progress = 0.0
	defuse_progress = 0.0
	defusing_bot = null
	player_dead_this_round = false
	match_over = false
	_clear_effects()
	var player_spawn: Vector3 = map.attack_spawns()[0] if player_side == "atk" else map.defend_spawns()[0]
	player.reset_round(player_side, player_spawn)
	spike.reset_round(player if player_side == "atk" else null)
	var spawns: Array = map.defend_spawns() if player_side == "atk" else map.attack_spawns()
	var wp: Dictionary = map.defend_waypoints()
	var def_wps: Array = [wp[0], wp[1], wp[2], wp[3], wp[4]]
	for i in 5:
		var enemy: Node3D = enemies[i]
		enemy.cfg = preload("res://data/weapons.gd").WEAPONS[BOT_WEAPONS[i]]
		enemy.setup(self, i, player_side == "atk", BOT_WEAPONS[i], spawns[i], def_wps[i] if player_side == "atk" else [])
		enemy.reset_round(spawns[i])
	carrier_bot = null
	if player_side == "def":
		attack_target = "A" if randf() < 0.5 else "B"
		var idx := randi_range(0, 4)
		carrier_bot = enemies[idx]
		carrier_bot.set_carrier(true)
		carrier_bot.set_goal("carrier", site_pos(attack_target))
		spike.carrier_ref = carrier_bot
		for i in 5:
			if i != idx:
				enemies[i].set_goal("escort")
	update_spike_carrier_visual()
	Bus.round_started.emit(round, player_side)
	Bus.enemies_left.emit(5)
	Bus.spike_changed.emit("carried", -1.0, 0.0, 0.0)
	AudioFX.round_start()

func _clear_effects() -> void:
	for node in get_tree().get_nodes_in_group("round_effect"):
		if is_instance_valid(node) and node != spike:
			node.queue_free()

func _process(delta: float) -> void:
	player_fired_recently = player.weapon_sys.flash_time > 0.0 or Time.get_ticks_msec() - player.weapon_sys.last_fire_ms < 1200
	match phase:
		"intro":
			phase_timer -= delta
			if phase_timer <= 0.0:
				phase = "live"
				timer = ROUND_TIME
		"live":
			_handle_round_live(delta)
		"round_end":
			phase_timer -= delta
			if phase_timer <= 0.0:
				if player_score >= 5 or bot_score >= 5 or round >= 9:
					_end_match()
				else:
					start_round(round + 1)
		"match_end":
			pass

func _handle_round_live(delta: float) -> void:
	timer -= delta
	if player.disarm_state:
		_update_interact_progress(delta)
	_check_round_end()

func _check_round_end() -> void:
	var spike_planted: bool = spike.planted
	if spike_planted:
		return
	if timer <= 0.0:
		_round_end(false, "Time ran out - defense wins")
		return
	var attackers_alive := false
	var defenders_alive := false
	if player_side == "atk":
		attackers_alive = not player.dead
	else:
		defenders_alive = not player.dead
	for enemy in enemies:
		if enemy.alive:
			if enemy.is_defender:
				defenders_alive = true
			else:
				attackers_alive = true
	if not attackers_alive:
		_round_end(false, "All attackers eliminated")
	elif not defenders_alive:
		_round_end(true, "All defenders eliminated")

func _round_end(attacker_won: bool, reason: String) -> void:
	if phase != "live":
		return
	phase = "round_end"
	phase_timer = ROUND_END_TIME
	var player_won := attacker_won if player_side == "atk" else not attacker_won
	if player_won:
		player_score += 1
	else:
		bot_score += 1
	Bus.round_ended.emit(attacker_won, reason)
	if player_won:
		AudioFX.victory()
	else:
		AudioFX.defeat()
	Bus.enemies_left.emit(0)

func _end_match() -> void:
	phase = "match_end"
	match_over = true
	var player_won := player_score >= 5
	Bus.match_ended.emit(player_won, player_score, bot_score)

func on_enemy_died(enemy: Node3D, killer: Node3D, headshot: bool) -> void:
	if phase != "live":
		return
	var alive_count := 0
	for e in enemies:
		if e.alive:
			alive_count += 1
	Bus.enemies_left.emit(alive_count)
	if killer == player:
		var name_label: String = player.char_id
		var head_text := " (HEADSHOT)" if headshot else ""
		Bus.killfeed.emit("You killed Bot " + str(enemy.id + 1) + head_text)
		AudioFX.kill_sound()
		player.on_kill(enemy)
		if player.char_id == "reyna":
			spawn_soul_orb(enemy.global_position)
		elif player.char_id == "jett":
			pass
		if enemy.carrier:
			_transfer_carrier()
	elif enemy.is_defender:
		Bus.killfeed.emit("Bot " + str(enemy.id + 1) + " killed Bot ?")
	if spike.planted:
		if carrier_bot != null and not carrier_bot.alive:
			_transfer_carrier()
		_check_round_end()
	else:
		_check_round_end()

func spawn_soul_orb(pos: Vector3) -> void:
	var orb := preload("res://scripts/world/soul_orb.gd").new()
	add_child(orb)
	orb.global_position = pos

func _transfer_carrier() -> void:
	if player_side != "def" or spike.planted:
		return
	var best: Node3D = null
	var best_dist := INF
	for e in enemies:
		if e.alive and not e.is_defender:
			var d: float = e.global_position.distance_to(spike.global_position)
			if d < best_dist:
				best_dist = d
				best = e
	if best != null:
		if carrier_bot != null and is_instance_valid(carrier_bot):
			carrier_bot.set_carrier(false)
		carrier_bot = best
		carrier_bot.set_carrier(true)
		carrier_bot.set_goal("carrier", site_pos(attack_target))
		spike.carrier_ref = best
		Bus.killfeed.emit("Bot " + str(best.id + 1) + " picked up the spike")
	else:
		carrier_bot = null
		spike.carrier_ref = null

func update_spike_carrier_visual() -> void:
	pass

func spike_exploded(_spike: Node3D) -> void:
	if phase != "live":
		return
	spike.destroy_visual()
	player.take_explosion_damage(500.0, spike.global_position)
	for enemy in enemies:
		enemy._receive_damage(500.0, false, player, enemy.global_position)
	_round_end(true, "Spike detonated")

func defuse_completed_by_bot(_bot: Node3D) -> void:
	spike.set_defused()
	_round_end(false, "Spike defused by bots")

func player_defuse_completed() -> void:
	spike.set_defused()
	_round_end(false, "Spike defused")

func player_interact(p: CharacterBody3D) -> void:
	if phase != "live" or p.dead:
		return
	if p.dismiss_state:
		return
	if player_side == "atk" and not spike.planted:
		var site := get_site_name(p.global_position)
		if site != "":
			p.disarm_state = true
			plant_progress = 0.0
			AudioFX.plant_start()
			Bus.effect_message.emit("Planting at " + site + "...", Color(1, 0.8, 0.3))
	elif spike.planted and player_side == "def" and p.global_position.distance_to(spike.global_position) < 3.5:
		p.disarm_state = true
		defuse_progress = 0.0
		AudioFX.plant_start()
		Bus.effect_message.emit("Defusing...", Color(0.4, 1, 0.6))

func cancel_interact() -> void:
	if player == null or is_instance_valid(player) == false:
		return
	if player.disarm_state:
		player.disarm_state = false
		plant_progress = 0.0
		defuse_progress = 0.0
		Bus.spike_changed.emit(spike.planted if spike.planted else "carried", -1.0, 0.0, 0.0)

func _update_interact_progress(delta: float) -> void:
	var p := player
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if p.dead or input.length() > 0.1 or p.weapon_sys.reloading:
		cancel_interact()
		return
	if not Input.is_action_pressed("interact"):
		cancel_interact()
		return
	if player_side == "atk" and not spike.planted:
		var site := get_site_name(p.global_position)
		if site == "":
			cancel_interact()
			return
		plant_progress += delta
		Bus.spike_changed.emit("planting", -1.0, plant_progress / 3.0, 0.0)
		if plant_progress >= 3.0:
			p.disarm_state = false
			spike.plant_at(site, p.global_position)
			Bus.effect_message.emit("SPIKE PLANTED at " + site, Color(1, 0.4, 0.2))
	else:
		if spike.planted and p.global_position.distance_to(spike.global_position) < 3.5:
			defuse_progress += delta
			Bus.spike_changed.emit("defusing", -1.0, 0.0, defuse_progress / 4.0)
			if defuse_progress >= 4.0:
				p.disarm_state = false
				player_defuse_completed()
		else:
			cancel_interact()

func player_has_spike() -> bool:
	return player_side == "atk" and not spike.planted

func get_site_name(pos: Vector3) -> String:
	if Vector2(pos.x, pos.z).distance_to(Vector2(-31, -22)) < 10.0:
		return "A"
	if Vector2(pos.x, pos.z).distance_to(Vector2(31, -23)) < 10.0:
		return "B"
	return ""

func site_pos(site: String) -> Vector3:
	return Vector3(-31, 0.1, -22) if site == "A" else Vector3(31, 0.1, -23)

func line_of_sight_clear(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 3)
	q.collide_with_areas = true
	q.exclude = []
	for enemy in enemies:
		if is_instance_valid(enemy):
			q.exclude.append(enemy.get_rid())
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return true
	var target = hit.collider
	if target == player or target is Area3D:
		return true
	return false

func damage_player_from_bot(bot: Node3D, dmg: float, head: bool, hit_pos: Vector3) -> void:
	if phase != "live":
		return
	if player.dead or player.dismiss_state:
		return
	player.take_damage(dmg, bot.get_eye_pos())
	if player.dead:
		player_dead_this_round = true
		var head_text := " (HEADSHOT)" if head else ""
		Bus.killfeed.emit("Bot " + str(bot.id + 1) + " killed you" + head_text)
		_check_round_end()

func get_defusing_bot() -> Node3D:
	return defusing_bot

func set_defusing_bot(b: Node3D) -> void:
	defusing_bot = b

func player_in_smoke() -> bool:
	for smoke in get_tree().get_nodes_in_group("smokes"):
		if is_instance_valid(smoke) and smoke.contains_point(player.global_position + Vector3(0, 1.0, 0)):
			return true
	return false
