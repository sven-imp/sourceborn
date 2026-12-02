extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const TargetScript = preload("res://scripts/target.gd")
const SoundManagerScript = preload("res://scripts/sound_manager.gd")
const PropScript = preload("res://scripts/physics_prop.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const FLOOR_SHADER = preload("res://shaders/floor_grid.gdshader")
const RAMP_SHADER = preload("res://shaders/ramp_pulse.gdshader")
const CONCRETE_SHADER = preload("res://shaders/source_concrete.gdshader")

func _ready() -> void:
	_make_environment()
	_make_arena()
	_make_sound_manager()
	_make_player()
	_make_targets()
	_make_physics_props()
	_make_enemies()

func _make_sound_manager() -> void:
	var sound_manager := Node.new()
	sound_manager.name = "SoundManager"
	sound_manager.set_script(SoundManagerScript)
	sound_manager.add_to_group("sound_manager")
	add_child(sound_manager)

func _make_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("15243c")
	sky_material.sky_horizon_color = Color("d88b63")
	sky_material.ground_bottom_color = Color("101724")
	sky_material.ground_horizon_color = Color("543f48")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("91a7c7")
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.65
	environment.glow_bloom = 0.12
	environment.fog_enabled = true
	environment.fog_light_color = Color("819bb8")
	environment.fog_density = 0.006
	environment.fog_sun_scatter = 0.22
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("ffd2a1")
	sun.light_energy = 1.35
	sun.light_cull_mask = 3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)
	_add_accent_light(Vector3(-25, 4.5, -25), Color("28c9ff"), 5.0)
	_add_accent_light(Vector3(25, 4.5, -25), Color("ff875a"), 4.0)
	_add_accent_light(Vector3(-25, 4.5, 25), Color("ff875a"), 4.0)
	_add_accent_light(Vector3(25, 4.5, 25), Color("28c9ff"), 5.0)

func _add_accent_light(at: Vector3, tint: Color, energy: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = 22.0
	light.omni_attenuation = 1.5
	light.light_cull_mask = 3
	add_child(light)

func _make_arena() -> void:
	_box("Main floor", Vector3(0, -0.5, 0), Vector3(64, 1, 64), Color("343b49"))
	# Walls make a compact arena while leaving a skyline above them.
	_box("North wall", Vector3(0, 3, -32), Vector3(64, 6, 1), Color("4a5364"))
	_box("South wall", Vector3(0, 3, 32), Vector3(64, 6, 1), Color("4a5364"))
	_box("West wall", Vector3(-32, 3, 0), Vector3(1, 6, 64), Color("414b5c"))
	_box("East wall", Vector3(32, 3, 0), Vector3(1, 6, 64), Color("414b5c"))
	# Low cover and ramps create routes for momentum and air-strafing.
	_box("Center block", Vector3(0, 1.2, 0), Vector3(5, 2.4, 5), Color("626e7b"))
	_box("West ramp", Vector3(-12, 1.4, -4), Vector3(10, 0.7, 15), Color("6f7986"), Vector3(-12, 0, -22))
	_box("East ramp", Vector3(12, 1.4, 4), Vector3(10, 0.7, 15), Color("6f7986"), Vector3(12, 0, 158))
	_box("North platform", Vector3(0, 3.0, -19), Vector3(18, 0.7, 5), Color("535f70"))
	_box("South platform", Vector3(0, 3.0, 19), Vector3(18, 0.7, 5), Color("535f70"))
	# Bright floor strips help with speed and orientation.
	for x in [-24, -16, -8, 8, 16, 24]:
		_box("Lane marking", Vector3(x, 0.012, 0), Vector3(0.11, 0.006, 56), Color("41c8d2"), Vector3.ZERO, false)

func _box(label: String, position: Vector3, size: Vector3, color: Color, rotation := Vector3.ZERO, solid := true) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = position
	body.rotation_degrees = rotation
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	if label == "Main floor":
		var floor_material := ShaderMaterial.new()
		floor_material.shader = FLOOR_SHADER
		floor_material.set_shader_parameter("base_color", Color("202b3b"))
		floor_material.set_shader_parameter("grid_color", Color("29a7b7"))
		instance.material_override = floor_material
	elif label.contains("ramp"):
		var ramp_material := ShaderMaterial.new()
		ramp_material.shader = RAMP_SHADER
		ramp_material.set_shader_parameter("base_color", color)
		instance.material_override = ramp_material
	elif label.contains("wall") or label.contains("platform") or label == "Center block":
		var concrete_material := ShaderMaterial.new()
		concrete_material.shader = CONCRETE_SHADER
		concrete_material.set_shader_parameter("base_color", color)
		concrete_material.set_shader_parameter("stain_color", color.darkened(0.48))
		instance.material_override = concrete_material
	elif label == "Lane marking":
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.5
		instance.material_override = material
	else:
		instance.material_override = material
	body.add_child(instance)
	if solid:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
	add_child(body)

func _make_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerScript)
	player.position = Vector3(0, 1, 12)
	add_child(player)

func _make_targets() -> void:
	var spots := [Vector3(-20, 1.4, -20), Vector3(20, 1.4, -20), Vector3(-20, 1.4, 20), Vector3(20, 1.4, 20), Vector3(0, 4.2, -19), Vector3(0, 4.2, 19)]
	for i in spots.size():
		var target := StaticBody3D.new()
		target.name = "Target_%02d" % (i + 1)
		target.set_script(TargetScript)
		target.position = spots[i]
		add_child(target)

func _make_physics_props() -> void:
	var crate_spots := [Vector3(-6, 0.65, -10), Vector3(-8, 0.65, -10), Vector3(7, 0.65, -12), Vector3(18, 0.65, 2), Vector3(-18, 0.65, -2), Vector3(5, 0.65, 11), Vector3(-7, 0.65, 16), Vector3(15, 0.65, 15)]
	for i in crate_spots.size():
		var prop: Variant = RigidBody3D.new()
		prop.name = "Crate_%02d" % (i + 1)
		prop.set_script(PropScript)
		prop.position = crate_spots[i]
		prop.prop_kind = "crate"
		add_child(prop)
	for i in 4:
		var barrel: Variant = RigidBody3D.new()
		barrel.name = "Barrel_%02d" % (i + 1)
		barrel.set_script(PropScript)
		barrel.position = Vector3([-22, 22, -11, 11][i], 0.85, [8, -8, -23, 23][i])
		barrel.prop_kind = "barrel"
		add_child(barrel)

func _make_enemies() -> void:
	var spawn_points := [Vector3(-24, 1, -24), Vector3(24, 1, -24), Vector3(-24, 1, 24), Vector3(24, 1, 24), Vector3(-18, 1, 2), Vector3(18, 1, -2)]
	for spawn_point in spawn_points:
		_spawn_enemy(spawn_point)

func _spawn_enemy(at: Vector3) -> void:
	var enemy: Variant = CharacterBody3D.new()
	enemy.name = "ArenaBot"
	enemy.set_script(EnemyScript)
	enemy.position = at
	enemy.defeated.connect(_on_enemy_defeated.bind(at))
	add_child(enemy)

func _on_enemy_defeated(spawn_at: Vector3) -> void:
	var player: Variant = get_tree().get_first_node_in_group("player")
	if player:
		player.kills += 1
		player._update_hud()
	await get_tree().create_timer(3.5).timeout
	if is_inside_tree():
		_spawn_enemy(spawn_at)
