extends Node3D

const DURATION := 6.0
const DAMAGE_RADIUS := 3.2
const DAMAGE_TICK := 0.7

var remaining := DURATION
var damage_timer := 0.0
var fire_light: OmniLight3D
var fire_audio: AudioStreamPlayer3D

func _ready() -> void:
	add_to_group("fire_patches")
	_make_flames()
	_make_smoke()
	fire_light = OmniLight3D.new()
	fire_light.light_color = Color("ff6a22")
	fire_light.light_energy = 3.0
	fire_light.omni_range = 7.0
	fire_light.light_cull_mask = 3
	fire_light.position.y = 0.9
	add_child(fire_light)
	var sound_manager: Variant = get_tree().get_first_node_in_group("sound_manager")
	if sound_manager:
		fire_audio = sound_manager.play_loop_3d("fire_loop", global_position, -11.0)

func _process(delta: float) -> void:
	remaining -= delta
	damage_timer -= delta
	if fire_light:
		fire_light.light_energy = randf_range(2.1, 3.8)
		fire_light.omni_range = randf_range(6.0, 8.0)
	if damage_timer <= 0.0:
		damage_timer = DAMAGE_TICK
		_damage_nearby()
	if remaining <= 0.0:
		queue_free()

func _make_flames() -> void:
	var flame := GPUParticles3D.new()
	flame.amount = 52
	flame.lifetime = 0.62
	flame.explosiveness = 0.08
	flame.randomness = 0.55
	flame.visibility_aabb = AABB(Vector3(-5, -1, -5), Vector3(10, 9, 10))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 1.25
	process.direction = Vector3.UP
	process.spread = 28.0
	process.initial_velocity_min = 0.7
	process.initial_velocity_max = 2.6
	process.gravity = Vector3(0, -1.1, 0)
	process.scale_min = 0.45
	process.scale_max = 1.5
	process.color_ramp = _make_ramp([Color(1.0, 0.88, 0.36, 1), Color(1.0, 0.34, 0.055, 0.92), Color(0.45, 0.055, 0.015, 0.0)])
	flame.process_material = process
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	mesh.material = _particle_material(Color("ff681e"), 2.0)
	flame.draw_pass_1 = mesh
	flame.position.y = 0.15
	add_child(flame)

func _make_smoke() -> void:
	var smoke := GPUParticles3D.new()
	smoke.amount = 30
	smoke.lifetime = 1.5
	smoke.explosiveness = 0.0
	smoke.randomness = 0.5
	smoke.visibility_aabb = AABB(Vector3(-5, -1, -5), Vector3(10, 12, 10))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 1.0
	process.direction = Vector3.UP
	process.spread = 22.0
	process.initial_velocity_min = 0.35
	process.initial_velocity_max = 1.2
	process.gravity = Vector3(0, -0.12, 0)
	process.scale_min = 0.8
	process.scale_max = 1.9
	process.color_ramp = _make_ramp([Color(0.34, 0.31, 0.28, 0.28), Color(0.23, 0.23, 0.22, 0.17), Color(0.18, 0.19, 0.2, 0.0)])
	smoke.process_material = process
	var mesh := SphereMesh.new()
	mesh.radius = 0.2
	mesh.height = 0.4
	mesh.material = _particle_material(Color("8e8980"), 0.0)
	smoke.draw_pass_1 = mesh
	smoke.position.y = 0.35
	add_child(smoke)

func _make_ramp(colors: Array[Color]) -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.set_color(0, colors[0])
	gradient.add_point(0.55, colors[1])
	gradient.set_color(1, colors[2])
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	return texture

func _particle_material(tint: Color, emission_energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color.WHITE
	material.emission_enabled = emission_energy > 0.0
	material.emission = tint
	material.emission_energy_multiplier = emission_energy
	return material

func _damage_nearby() -> void:
	for enemy: Variant in get_tree().get_nodes_in_group("enemies"):
		if _is_in_fire(enemy.global_position):
			enemy.ignite(4.0)
	var player: Variant = get_tree().get_first_node_in_group("player")
	if player and _is_in_fire(player.global_position):
		player.take_damage(7, global_position)

func _is_in_fire(at: Vector3) -> bool:
	var planar_distance := Vector2(at.x - global_position.x, at.z - global_position.z).length()
	return planar_distance <= DAMAGE_RADIUS and absf(at.y - global_position.y) <= 2.5

func _exit_tree() -> void:
	if is_instance_valid(fire_audio):
		fire_audio.stop()
		fire_audio.queue_free()
