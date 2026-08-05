extends Node3D

var floor_mats: Dictionary = {}
var wall_mat: StandardMaterial3D
var wall_mat_dark: StandardMaterial3D
var accent_mat: StandardMaterial3D
var nav_region: NavigationRegion3D
var static_root: Node3D

const WALL_H := 4.2
const WALL_T := 0.5
const GROUND := 0.0

func _ready() -> void:
	build()
	_bake_navmesh()

func build() -> void:
	_make_materials()
	static_root = Node3D.new()
	static_root.name = "MapStatics"
	add_child(static_root)
	_build_floors()
	_build_walls()
	_build_covers()
	_build_decor()
	_build_env()

func _bake_navmesh() -> void:
	nav_region = NavigationRegion3D.new()
	nav_region.name = "NavRegion"
	add_child(nav_region)
	var mesh := NavigationMesh.new()
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	mesh.agent_radius = 0.35
	mesh.agent_height = 1.7
	mesh.agent_max_climb = 0.4
	mesh.agent_max_slope = 45.0
	mesh.region_min_size = 2.0
	mesh.region_merge_size = 20.0
	mesh.edge_max_length = 5.0
	mesh.edge_max_error = 1.0
	mesh.vertices_per_polygon = 6
	_build_manual_navmesh(mesh)
	nav_region.navigation_mesh = mesh

func _build_manual_navmesh(mesh: NavigationMesh) -> void:
	var vertices := PackedVector3Array()
	var polygons: Array = []
	var index := {}
	var add_vertex := func(px: float, pz: float, py: float) -> int:
		var key := "%d_%d_%d" % [int(round(px * 2)), int(round(pz * 2)), int(round(py * 2))]
		if index.has(key):
			return index[key]
		var vidx := vertices.size()
		vertices.append(Vector3(px, py, pz))
		index[key] = vidx
		return vidx
	var obstacles := []
	for o in _cover_obstacles():
		obstacles.append(o)
	for o in _wall_rects():
		obstacles.append(o)
	for f in _floors():
		var x1: float = f[0][0]
		var z1: float = f[0][1]
		var x2: float = f[0][2]
		var z2: float = f[0][3]
		var py := 0.0
		if f.size() > 2:
			py = f[2]
		for gx in range(int(ceil(x1)), int(ceil(x2))):
			for gz in range(int(ceil(z1)), int(ceil(z2))):
				var blocked := false
				for o in obstacles:
					if absf(py - o[4]) >= 1.0:
						continue
					if float(gx) < o[2] and float(gx + 1) > o[0] and float(gz) < o[3] and float(gz + 1) > o[1]:
						blocked = true
						break
				if blocked:
					continue
				var i0: int = add_vertex.call(float(gx), float(gz), py)
				var i1: int = add_vertex.call(float(gx + 1), float(gz), py)
				var i2: int = add_vertex.call(float(gx + 1), float(gz + 1), py)
				var i3: int = add_vertex.call(float(gx), float(gz + 1), py)
				polygons.append([i0, i2, i1])
				polygons.append([i0, i3, i2])
	mesh.vertices = vertices
	mesh.polygons = polygons

func _make_materials() -> void:
	wall_mat = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.86, 0.84, 0.78)
	wall_mat.roughness = 0.9
	wall_mat_dark = StandardMaterial3D.new()
	wall_mat_dark.albedo_color = Color(0.32, 0.42, 0.5)
	wall_mat_dark.roughness = 0.9
	accent_mat = StandardMaterial3D.new()
	accent_mat.albedo_color = Color(0.13, 0.55, 0.72)
	accent_mat.roughness = 0.6
	var floor_light := StandardMaterial3D.new()
	floor_light.albedo_color = Color(0.75, 0.79, 0.8)
	floor_light.roughness = 0.95
	var floor_dark := StandardMaterial3D.new()
	floor_dark.albedo_color = Color(0.45, 0.58, 0.62)
	floor_dark.roughness = 0.95
	var floor_sand := StandardMaterial3D.new()
	floor_sand.albedo_color = Color(0.8, 0.75, 0.6)
	floor_sand.roughness = 1.0
	floor_mats["light"] = floor_light
	floor_mats["dark"] = floor_dark
	floor_mats["sand"] = floor_sand

func _add_static_box(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float, mat: Material, col: bool = true) -> MeshInstance3D:
	var body := StaticBody3D.new()
	body.position = Vector3(cx, cy, cz)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(sx, sy, sz)
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	body.add_child(mi)
	if col:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(sx, sy, sz)
		shape.shape = box
		body.add_child(shape)
	static_root.add_child(body)
	return mi

func _floor(rect: Array, mat_key: String, height: float = 0.0) -> void:
	var x1: float = rect[0]
	var z1: float = rect[1]
	var x2: float = rect[2]
	var z2: float = rect[3]
	var cx := (x1 + x2) * 0.5
	var cz := (z1 + z2) * 0.5
	var cy := height - 0.25 if height != 0.0 else -0.25
	_add_static_box(cx, cy, cz, x2 - x1, 0.5, z2 - z1, floor_mats.get(mat_key, floor_mats["light"]))

func _wall_x(cx: float, z1: float, z2: float) -> void:
	_add_static_box(cx, WALL_H * 0.5, (z1 + z2) * 0.5, WALL_T, WALL_H, z2 - z1, wall_mat)

func _wall_z(x1: float, x2: float, cz: float) -> void:
	_add_static_box((x1 + x2) * 0.5, WALL_H * 0.5, cz, x2 - x1, WALL_H, WALL_T, wall_mat)

func _crate(x: float, z: float, mat_key: String = "crate") -> void:
	var mat := StandardMaterial3D.new()
	match mat_key:
		"crate":
			mat.albedo_color = Color(0.55, 0.42, 0.25)
		"barrel":
			mat.albedo_color = Color(0.8, 0.55, 0.1)
		"shield":
			mat.albedo_color = Color(0.2, 0.3, 0.35)
		_:
			mat.albedo_color = Color(0.55, 0.42, 0.25)
	mat.roughness = 0.8
	_add_static_box(x, 0.75, z, 1.4, 1.5, 1.4, mat)

func _floors() -> Array:
	return [
		[[-10, 34, 10, 46], "sand"],
		[[-28, 26, 28, 34], "sand"],
		[[-28, 10, -16, 26], "dark"],
		[[16, 10, 28, 26], "dark"],
		[[28, 10, 42, 26], "dark"],
		[[-5, -28, 5, 26], "light"],
		[[-16, 10, -5, 26], "light"],
		[[5, 10, 16, 26], "light"],
		[[-28, -12, -16, 10], "dark"],
		[[16, -12, 28, 10], "dark"],
		[[28, -12, 42, 10], "dark"],
		[[-22, -28, -5, -12], "dark"],
		[[5, -28, 22, -12], "dark"],
		[[-40, -34, -22, -12], "light"],
		[[22, -34, 40, -12], "light"],
		[[-40, -38, -18, -34], "light"],
		[[18, -38, 40, -34], "light"],
		[[-18, -46, 18, -34], "sand"],
		[[-23.5, -7.5, -20.5, -4.5], "platform", 3.5],
		[[-1.5, -21.5, 1.5, -18.5], "platform", 3.5],
	]

func _cover_obstacles() -> Array:
	return [
		[-32, -18, -31, -17, 0.0],
		[-26, -26, -25, -25, 0.0],
		[-36, -28, -35, -27, 0.0],
		[-29, -14, -28, -13, 0.0],
		[-24, -30, -23, -29, 0.0],
		[28, -18, 29, -17, 0.0],
		[34, -26, 35, -25, 0.0],
		[36, -14, 37, -13, 0.0],
		[31, -22, 32, -21, 0.0],
		[26, -28, 27, -27, 0.0],
		[4, -18, 5, -17, 0.0],
		[-4, -22, -3, -21, 0.0],
		[4, 6, 5, 7, 0.0],
		[-4, 16, -3, 17, 0.0],
		[0, -6, 1, -5, 0.0],
		[-18, 18, -17, 19, 0.0],
		[20, 18, 21, 19, 0.0],
		[-20, 2, -19, 3, 0.0],
		[20, 2, 21, 3, 0.0],
	]

func _build_floors() -> void:
	for f in _floors():
		if f[1] == "platform":
			_floor(f[0], "dark", f[2])
		else:
			_floor(f[0], f[1])

func _walls() -> Array:
	var walls := []
	for w in [[-46.0, -46.0, 46.0, "x"], [46.0, -46.0, 46.0, "x"], [-46.0, 46.0, -46.0, "z"], [-46.0, 46.0, 46.0, "z"]]:
		walls.append(w)
	for w in [[-46.0, -4.0, 34.0, "z"], [4.0, 46.0, 34.0, "z"]]:
		walls.append(w)
	for w in [[-28.0, 26.0, 34.0, "x"], [28.0, 26.0, 34.0, "x"]]:
		walls.append(w)
	for w in [[-16.0, 10.0, 26.0, "x"], [28.0, 10.0, 26.0, "x"]]:
		walls.append(w)
	for w in [[-16.0, -12.0, 10.0, "x"], [28.0, -12.0, 10.0, "x"]]:
		walls.append(w)
	for w in [[-40.0, -34.0, -12.0, "x"], [40.0, -34.0, -12.0, "x"]]:
		walls.append(w)
	for w in [[-46.0, -36.0, -34.0, "z"], [-24.0, -18.0, -34.0, "z"], [18.0, 24.0, -34.0, "z"], [36.0, 46.0, -34.0, "z"]]:
		walls.append(w)
	for w in [[-22.0, -28.0, -12.0, "x"], [22.0, -28.0, -12.0, "x"]]:
		walls.append(w)
	return walls

func _wall_rects() -> Array:
	var rects := []
	for w in _walls():
		if w[3] == "x":
			rects.append([w[0] - 0.25, w[1], w[0] + 0.25, w[2], 0.0])
		else:
			rects.append([w[0], w[2] - 0.25, w[1], w[2] + 0.25, 0.0])
	return rects

func _build_walls() -> void:
	for w in _walls():
		if w[3] == "x":
			_wall_x(w[0], w[1], w[2])
		else:
			_wall_z(w[0], w[1], w[2])

func _build_covers() -> void:
	for c in [[-32, -18], [-26, -26], [-36, -28]]:
		_crate(c[0], c[1], "crate")
	_crate(-29, -14, "barrel")
	_crate(-24, -30, "shield")
	for c in [[28, -18], [34, -26], [36, -14]]:
		_crate(c[0], c[1], "crate")
	_crate(31, -22, "barrel")
	_crate(26, -28, "shield")
	_crate(4, -18, "crate")
	_crate(-4, -22, "crate")
	_crate(4, 6, "crate")
	_crate(-4, 16, "crate")
	_crate(0, -6, "barrel")
	_crate(-18, 18, "crate")
	_crate(20, 18, "crate")
	_crate(-20, 2, "barrel")
	_crate(20, 2, "barrel")
	_add_static_box(-36.0, 0.6, -16.0, 3.0, 1.2, 1.0, accent_mat)
	_add_static_box(37.0, 0.6, -16.0, 3.0, 1.2, 1.0, accent_mat)
	_add_static_box(0.0, 0.6, 14.0, 3.0, 1.2, 1.0, accent_mat)
	_add_static_box(-22.0, 3.75, -6.0, 0.4, 0.4, 0.4, accent_mat)
	_add_static_box(0.0, 3.75, -20.0, 0.4, 0.4, 0.4, accent_mat)

func _build_decor() -> void:
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(0.7, 0.75, 0.78)
	var arch_mat := StandardMaterial3D.new()
	arch_mat.albedo_color = Color(0.85, 0.83, 0.78)
	for door in [[0.0, 34.0, 4.0], [-22.0, 10.0, 4.0], [22.0, 10.0, 4.0], [-30.0, -12.0, 4.0], [30.0, -12.0, 4.0], [0.0, -34.0, 4.0]]:
		_add_static_box(door[0], WALL_H - 0.4, door[1], 6.0, 0.8, 0.6, arch_mat, false)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.1, 0.5, 0.62)
	water.metallic = 0.4
	water.roughness = 0.15
	for pool in [[-44.0, -44.0], [44.0, -44.0], [-44.0, 44.0], [44.0, 44.0]]:
		_add_static_box(pool[0], -0.2, pool[1], 14.0, 0.1, 14.0, water, false)
	var sand_dune := StandardMaterial3D.new()
	sand_dune.albedo_color = Color(0.85, 0.78, 0.58)
	_add_static_box(-44.0, -0.3, 0.0, 10.0, 0.5, 60.0, sand_dune, false)
	_add_static_box(44.0, -0.3, 0.0, 10.0, 0.5, 60.0, sand_dune, false)
	_add_static_box(-2.0, 0.05, -2.0, 4.0, 0.1, 4.0, accent_mat, false)
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.9, 0.5)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.9, 0.5)
	lamp_mat.emission_energy_multiplier = 2.0
	for l in [[-12.0, 30.0], [12.0, 30.0], [-12.0, -30.0], [12.0, -30.0], [-30.0, -5.0], [30.0, -5.0]]:
		_add_static_box(l[0], WALL_H - 0.3, l[1], 0.3, 0.3, 0.3, lamp_mat, false)
	_add_static_box(0.0, -0.2, 0.0, 1.4, 0.15, 1.4, StandardMaterial3D.new(), false)

func _build_env() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.35, 0.7, 0.9)
	sky.sky_horizon_color = Color(0.85, 0.9, 0.85)
	sky.ground_bottom_color = Color(0.4, 0.55, 0.6)
	sky.sun_angle_max = 20.0
	var sky_mesh := Sky.new()
	sky_mesh.sky_material = sky
	env.sky = sky_mesh
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.82, 0.9)
	env.fog_density = 0.006
	var world := get_tree().current_scene as Node3D
	if world:
		var we := world.get_node_or_null("WorldEnvironment")
		if we == null:
			we = WorldEnvironment.new()
			we.name = "WorldEnvironment"
			world.add_child(we)
		we.environment = env
	else:
		var we := WorldEnvironment.new()
		we.environment = env
		we.name = "WorldEnvironment"
		add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.4
	add_child(sun)
	var ambient := DirectionalLight3D.new()
	ambient.rotation_degrees = Vector3(-60, 120, 0)
	ambient.light_color = Color(0.5, 0.7, 0.9)
	ambient.light_energy = 0.35
	add_child(ambient)

func _make_sign(text: String, color: Color, pos: Vector3, rot_deg: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 160
	label.pixel_size = 0.008
	label.modulate = color
	label.outline_size = 24
	label.outline_modulate = Color(0, 0, 0, 0.8)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = pos
	label.rotation_degrees = Vector3(0, rot_deg, 0)
	add_child(label)

func has_navmesh() -> bool:
	return nav_region != null and nav_region.navigation_mesh != null and nav_region.navigation_mesh.get_polygon_count() > 0

func polygon_count() -> int:
	if nav_region == null or nav_region.navigation_mesh == null:
		return 0
	return nav_region.navigation_mesh.get_polygon_count()

func attack_spawns() -> Array:
	return [Vector3(-6, 0.1, 40), Vector3(6, 0.1, 40), Vector3(-6, 0.1, 44), Vector3(6, 0.1, 44), Vector3(0, 0.1, 44)]

func defend_spawns() -> Array:
	return [Vector3(-6, 0.1, -40), Vector3(6, 0.1, -40), Vector3(-6, 0.1, -44), Vector3(6, 0.1, -44), Vector3(0, 0.1, -44)]

func defend_waypoints() -> Dictionary:
	return {
		0: [Vector3(-30, 0.1, -20), Vector3(-22, 0.1, -2), Vector3(-22, 0.1, 18)],
		1: [Vector3(-24, 0.1, -30), Vector3(-20, 0.1, -16), Vector3(-22, 0.1, 0)],
		2: [Vector3(0, 0.1, -10), Vector3(0, 0.1, 8), Vector3(0, 0.1, 20)],
		3: [Vector3(30, 0.1, -20), Vector3(22, 0.1, -2), Vector3(22, 0.1, 18)],
		4: [Vector3(36, 0.1, -22), Vector3(36, 0.1, 8), Vector3(20, 0.1, 14)],
	}
