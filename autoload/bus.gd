extends Node

signal round_started(round_num: int, player_side: String)
signal round_ended(attacker_won: bool, reason: String)
signal match_ended(player_won: bool, player_score: int, bot_score: int)
signal health_changed(hp: int, max_hp: int)
signal armor_changed(armor: int, max_armor: int, reserve: int, waiting: bool, regenerating: bool)
signal ammo_changed(weapon_name: String, mag: int, reserve: int, reloading: bool)
signal skills_changed(skills: Array)
signal ult_changed(ready: bool)
signal spike_changed(status: String, time_left: float, plant_progress: float, defuse_progress: float)
signal killfeed(msg: String)
signal hit_marker(headshot: bool)
signal damage_direction(angle_deg: float)
signal player_died
signal player_respawned
signal enemies_left(n: int)
signal equipped_changed
signal effect_message(msg: String, color: Color)
signal crosshair_tick(spread_rad: float)
