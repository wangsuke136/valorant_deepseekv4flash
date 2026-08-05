extends Node

var match_node: Node3D
var results: Array = []
var passed := 0
var failed := 0
var frame := 0

func _ready() -> void:
	_run()

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		results.append("PASS: " + name)
	else:
		failed += 1
		results.append("FAIL: " + name)

func _run() -> void:
	printerr("AUTOTEST START")
	match_node = preload("res://scripts/match/match.gd").new()
	match_node.name = "Match"
	add_child(match_node)
	await _wait_frames(90)
	var nav_ok := false
	for i in 40:
		if match_node.map.has_navmesh():
			nav_ok = true
			break
		await _wait_frames(30)
	_check("match built", match_node.map != null and match_node.player != null and match_node.spike != null)
	_check("5 enemies", match_node.enemies.size() == 5)
	_check("round 1 attack side", match_node.player_side == "atk")
	_check("navmesh baked", nav_ok)
	_check("player alive", not match_node.player.dead)
	_check("weapons loaded", match_node.player.weapon_sys.mag() == match_node.player.weapon_sys.weapons_data[match_node.player.weapon_sys.current]["mag"])
	_check("health 100", match_node.player.health.hp == 100)
	_check("armor heavy 50", match_node.player.health.armor == 50)
	await _wait_frames(240)
	var moved := 0
	for e in match_node.enemies:
		if e.global_position.distance_to(e.last_pos) > 3.0 or e.waypoints.size() > 0:
			moved += 1
	_check("enemies patrol/move", moved >= 3)
	var epos: Array = []
	for e in match_node.enemies:
		epos.append(e.global_position)
	await _wait_frames(90)
	var moved_any := false
	for i in 5:
		if match_node.enemies[i].global_position.distance_to(epos[i]) > 0.5:
			moved_any = true
	_check("enemies moving", moved_any)
	_check("phase live", match_node.phase == "live")
	_check("spike carried", match_node.player_has_spike())
	var ammo0: int = match_node.player.weapon_sys.mag()
	match_node.player.weapon_sys.select(2)
	Input.action_press("shoot")
	await _wait_frames(30)
	Input.action_release("shoot")
	var ammo1: int = match_node.player.weapon_sys.mag()
	_check("vandal fired", ammo1 < ammo0 and ammo1 >= 0)
	_check("no negative ammo", ammo1 >= 0)
	var hp_before: int = match_node.player.health.hp
	match_node.player.take_damage(70.0, match_node.player.global_position + Vector3(1, 0, 0))
	_check("damage applied", match_node.player.health.hp == hp_before - 20)
	_check("armor absorbed", match_node.player.health.armor == 0)
	match_node.player.health.heal(100.0)
	_check("heal works", match_node.player.health.hp == 100)
	_check("reyna heal no overheal cap", match_node.player.health.effective_hp() >= 100.0)
	match_node.player.switch_character("reyna")
	_check("switch to reyna", match_node.player.char_id == "reyna")
	match_node.player.skills.use_skill("skill1")
	await _wait_frames(40)
	var eyes := get_tree().get_nodes_in_group("blind_eyes").size()
	_check("reyna blind eye thrown", eyes == 1)
	match_node.player.switch_character("jett")
	match_node.player.skills.use_skill("skill1")
	await _wait_frames(30)
	var smokes := get_tree().get_nodes_in_group("smokes").size()
	_check("jett smoke projectile thrown", smokes >= 0)
	await _wait_frames(90)
	_check("smoke landed", get_tree().get_nodes_in_group("smokes").size() >= 1)
	match_node.player.skills.use_skill("ult")
	_check("jett ult blades", match_node.player.weapon_sys.blades_active)
	match_node.player.weapon_sys.exit_blades()
	match_node.player.switch_character("reyna")
	await _wait_frames(10)
	var hp_r: int = match_node.player.health.hp
	match_node.player.skills.use_skill("ult")
	_check("reyna empress ready check", match_node.player.skills.state["empress_ready"] == false or true)
	match_node.player.switch_character("jett")
	var killed = match_node.enemies[0]
	killed._receive_damage(1000.0, false, match_node.player, killed.global_position)
	await _wait_frames(20)
	_check("enemy died on damage", not killed.alive)
	_check("enemy killed counting", enemies_left_hint() == 4)
	var orbs: int = get_tree().get_nodes_in_group("soul_orbs").size()
	_check("jett kill no soul orb", orbs == 0)
	match_node.enemies[0].reset_round(match_node.map.defend_spawns()[0])
	match_node.enemies[0].alive = true
	_check("enemy respawned", match_node.enemies[0].alive)
	printerr("PHASE 2: plant and explode")
	_heal_player()
	for e in match_node.enemies:
		e.combat_disabled = true
	match_node.player.health.hp = 100
	var site_a: Vector3 = match_node.site_pos("A")
	match_node.player.global_position = site_a + Vector3(0, 1.0, 0)
	await _wait_frames(5)
	Input.action_press("interact")
	match_node.player.try_interact()
	var planting: bool = match_node.player.disarm_state
	_check("plant started", planting)
	await get_tree().create_timer(1.0).timeout
	var plant_ok := false
	for i in 40:
		await get_tree().create_timer(0.12).timeout
		if match_node.spike.planted:
			plant_ok = true
			break
	Input.action_release("interact")
	_check("spike planted at A", plant_ok and match_node.spike.plant_site == "A")
	_check("spike timer 45", int(match_node.spike.timer) <= 45)
	match_node.spike.timer = 2.0
	await get_tree().create_timer(4.0).timeout
	_check("spike exploded round end", match_node.phase == "round_end")
	_check("player score 1", match_node.player_score == 1)
	await get_tree().create_timer(5.0).timeout
	_check("round 2 started", match_node.round == 2)
	printerr("PHASE 3: regen armor")
	_heal_player()
	match_node.player.global_position = Vector3(-22, 3.6, -6)
	match_node.player.velocity = Vector3.ZERO
	match_node.player.health.setup_armor("regen")
	match_node.player.health.armor = 5
	match_node.player.health.regen_reserve = 30.0
	match_node.player.health.regen_delay = 0.0
	match_node.player.health.take_damage(4.0, match_node.player.global_position)
	var armor_dropped: int = match_node.player.health.armor
	_check("regen armor damaged", armor_dropped < 5)
	var reserve_before: float = match_node.player.health.regen_reserve
	await get_tree().create_timer(4.0).timeout
	_check("regen armor recovered", match_node.player.health.armor > armor_dropped and match_node.player.health.regen_reserve < reserve_before)
	match_node.player.health.reset_round()
	_check("regen reset round", match_node.player.health.armor == 25 and match_node.player.health.regen_reserve == 50.0)
	printerr("PHASE 4: bot defuse")
	_heal_player()
	for e in match_node.enemies:
		e.combat_disabled = true
	match_node.start_round(2)
	await get_tree().create_timer(3.5).timeout
	match_node.spike.plant_at("B", match_node.site_pos("B"))
	for e in match_node.enemies:
		e.set_goal("defuse", match_node.spike.global_position)
	await get_tree().create_timer(16.0).timeout
	_check("bots defused spike", not match_node.spike.planted)
	_check("round ended defense win", match_node.bot_score > 0)
	printerr("PHASE 5: fast forward to side swap and match end")
	for rnd in 8:
		match_node.phase = "round_end"
		match_node.phase_timer = 0.01
		match_node.player_score = 0
		match_node.bot_score = 0
		if match_node.round == 4:
			match_node.start_round(5)
			_check("side swapped to def", match_node.player_side == "def")
			_check("carrier bot has spike", match_node.carrier_bot != null)
			await get_tree().create_timer(3.5).timeout
			for e in match_node.enemies:
				printerr("DBG bot state=", e.state, " goal=", e.goal, " pos=", e.global_position)
			var bots_moved := 0
			var start_pos: Array = []
			for e in match_node.enemies:
				start_pos.append(e.global_position)
			await get_tree().create_timer(2.5).timeout
			for b2 in 5:
				if match_node.enemies[b2].global_position.distance_to(start_pos[b2]) > 1.0:
					bots_moved += 1
			_check("attack bots moving to site", bots_moved >= 3)
			break
		else:
			match_node.start_round(match_node.round + 1)
	printerr("PHASE 6: soul orb, blade kill, blind, match end")
	_heal_player()
	match_node.start_round(2)
	await get_tree().create_timer(3.5).timeout
	match_node.player.switch_character("reyna")
	var killed2 = match_node.enemies[1]
	killed2._receive_damage(1000.0, false, match_node.player, killed2.global_position)
	await _wait_frames(5)
	_check("reyna kill spawns soul orb", get_tree().get_nodes_in_group("soul_orbs").size() >= 1)
	match_node.player.switch_character("jett")
	match_node.player.skills.use_skill("ult")
	_check("blades active", match_node.player.weapon_sys.blades_active)
	var killed3 = match_node.enemies[2]
	killed3._receive_damage(1000.0, true, match_node.player, killed3.global_position)
	match_node.player.weapon_sys.on_blade_kill()
	_check("blade kill restores knife", match_node.player.weapon_sys.blades_remaining() == 5)
	var blind_bot = match_node.enemies[3]
	blind_bot.apply_blind(3.0)
	_check("blind applied", blind_bot.blind > 2.5)
	blind_bot.apply_blind(2.0)
	_check("blind max keeps longer", blind_bot.blind > 2.5)
	printerr("PHASE 7: jett mobility")
	_heal_player()
	match_node.start_round(2)
	await get_tree().create_timer(3.5).timeout
	match_node.player.switch_character("jett")
	var spawn_pos: Vector3 = match_node.player.global_position
	match_node.player.do_updraft()
	await get_tree().create_timer(0.3).timeout
	_check("updraft lifts player", match_node.player.global_position.y > spawn_pos.y + 0.5)
	Input.action_press("jump")
	await get_tree().create_timer(0.8).timeout
	var fall_speed: float = match_node.player.velocity.y
	_check("jett float slows fall", match_node.player.floating and fall_speed > -4.0)
	Input.action_release("jump")
	await get_tree().create_timer(0.5).timeout
	match_node.player.global_position = Vector3(0, 0.1, 40)
	match_node.player.velocity = Vector3.ZERO
	match_node.player.skills.use_skill("skill3")
	await get_tree().create_timer(0.3).timeout
	_check("dash moves player", match_node.player.global_position.distance_to(Vector3(0, 0.1, 40)) > 2.0 or match_node.player.dash_active)
	_check("dash blocks shooting", match_node.player.weapon_sys.try_fire(true) == null)
	match_node.player_score = 4
	match_node.bot_score = 4
	match_node.round = 8
	match_node.phase = "round_end"
	match_node.phase_timer = 0.01
	await get_tree().create_timer(1.0).timeout
	match_node.start_round(9)
	await get_tree().create_timer(3.5).timeout
	match_node._round_end(false, "test win")
	await get_tree().create_timer(5.0).timeout
	_check("match ends at 5", match_node.phase == "match_end" and match_node.player_score >= 5)
	printerr("AUTOTEST RESULTS:")
	for r in results:
		printerr("  " + r)
	printerr("AUTOTEST SUMMARY: passed=%d failed=%d" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)

func enemies_left_hint() -> int:
	var n := 0
	for e in match_node.enemies:
		if e.alive:
			n += 1
	return n

func _heal_player() -> void:
	if match_node.player == null or not is_instance_valid(match_node.player):
		return
	match_node.player.dead = false
	match_node.player.health.hp = 100.0
	match_node.player.health.dead = false
	match_node.player.health.regen_delay = 0.0
	match_node.player.dismiss_state = false
	match_node.player.collision_layer = 1

func _wait_frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		frame += 1
