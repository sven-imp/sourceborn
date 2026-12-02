extends CharacterBody3D

signal defeated

const ParticleFX = preload("res://scripts/particle_fx.gd")
const ARMOR_SHADER = preload("res://shaders/enemy_armor.gdshader")
const MAX_HEALTH := 100
const MOVE_SPEED := 3.8
const ATTACK_RANGE := 1.65
const ATTACK_DAMAGE := 12
const GRAVITY := 22.0

var health := MAX_HEALTH
var attack_cooldown := 0.6
var hurt_cooldown := 0.0
var defeated_state := false
var gravity_held := false
var is_thrown := false
var throw_damage_cooldown := 0.0
var burn_remaining := 0.0
var burn_damage_timer := 0.0
var burn_particles: GPUParticles3D
var burn_light: OmniLight3D
var armor_material: ShaderMaterial
var base_color := Color("b34c37")
var damage_flash_remaining := 0.0
var pose_phase := 0.0
var left_arm_pivot: Node3D
var right_arm_pivot: Node3D
var left_leg_pivot: Node3D
var right_leg_pivot: Node3D

func _ready() -> void:
	add_to_group("enemies")
	_build_bot()

func _build_bot() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.43
	capsule.height = 2.2
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 1.1
	add_child(collision)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("202a33")
	dark.metallic = 0.72
	dark.roughness = 0.39
	armor_material = ShaderMaterial.new()
	armor_material.shader = ARMOR_SHADER
	armor_material.set_shader_parameter("base_color", base_color)
	armor_material.set_shader_parameter("wear_color", Color("252d34"))
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color("c47742")
	trim.metallic = 0.62
	trim.roughness = 0.36
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("ffd17a")
	glow.emission_enabled = true
	glow.emission = Color("ff622d")
	glow.emission_energy_multiplier = 2.8
	var torso := CapsuleMesh.new()
	torso.radius = 0.36
	torso.height = 1.25
	_add_mesh(torso, Vector3(0, 1.02, 0), dark)
	_add_box(Vector3(0.58, 0.28, 0.42), Vector3(0, 0.78, 0), armor_material)
	_add_box(Vector3(0.68, 0.53, 0.34), Vector3(0, 1.25, -0.015), armor_material)
	_add_box(Vector3(0.48, 0.34, 0.12), Vector3(0, 1.25, -0.215), armor_material)
	_add_box(Vector3(0.12, 0.31, 0.035), Vector3(0, 1.24, -0.29), trim)
	_add_box(Vector3(0.065, 0.22, 0.055), Vector3(0, 1.24, -0.325), glow)
	# Three inset chest vents and armored shoulder caps break up the torso silhouette.
	for vent in [-0.16, 0.0, 0.16]:
		_add_box(Vector3(0.075, 0.035, 0.02), Vector3(vent, 1.05, -0.29), dark)
	var backpack := _add_box(Vector3(0.48, 0.66, 0.28), Vector3(0, 1.2, 0.25), dark)
	backpack.rotation.x = -0.08
	_add_box(Vector3(0.32, 0.17, 0.035), Vector3(0, 1.49, 0.405), trim)
	for side in [-1.0, 1.0]:
		_add_box(Vector3(0.1, 0.38, 0.07), Vector3(side * 0.31, 1.19, 0.414), glow)
		var shoulder := _add_box(Vector3(0.37, 0.31, 0.4), Vector3(side * 0.5, 1.42, 0), armor_material)
		shoulder.rotation.z = -side * 0.16
		_add_box(Vector3(0.24, 0.08, 0.415), Vector3(side * 0.5, 1.44, -0.014), trim)
	var head := SphereMesh.new()
	head.radius = 0.29
	head.height = 0.55
	_add_mesh(head, Vector3(0, 1.83, 0), dark)
	_add_box(Vector3(0.42, 0.15, 0.31), Vector3(0, 2.0, 0.015), armor_material)
	_add_box(Vector3(0.48, 0.14, 0.09), Vector3(0, 1.82, -0.265), trim)
	_add_box(Vector3(0.4, 0.075, 0.045), Vector3(0, 1.82, -0.318), glow)
	for eye_x in [-0.13, 0.13]:
		_add_box(Vector3(0.055, 0.035, 0.025), Vector3(eye_x, 1.82, -0.346), glow)
	# Armored, animated limbs use their own pivots so the bot has a readable gait.
	left_arm_pivot = _make_limb_pivot(Vector3(-0.54, 1.3, -0.015))
	right_arm_pivot = _make_limb_pivot(Vector3(0.54, 1.3, -0.015))
	for side in [-1.0, 1.0]:
		var arm := left_arm_pivot if side < 0.0 else right_arm_pivot
		_add_box(Vector3(0.24, 0.37, 0.27), Vector3(side * 0.035, -0.19, 0), dark, arm)
		_add_box(Vector3(0.27, 0.22, 0.31), Vector3(side * 0.045, -0.43, -0.035), armor_material, arm)
		_add_box(Vector3(0.22, 0.18, 0.25), Vector3(side * 0.045, -0.62, -0.055), dark, arm)
		var leg := _make_limb_pivot(Vector3(side * 0.22, 0.72, 0))
		if side < 0.0:
			left_leg_pivot = leg
		else:
			right_leg_pivot = leg
		_add_box(Vector3(0.24, 0.29, 0.29), Vector3(0, -0.15, 0), dark, leg)
		_add_box(Vector3(0.3, 0.16, 0.32), Vector3(0, -0.31, -0.04), armor_material, leg)
		_add_box(Vector3(0.22, 0.34, 0.25), Vector3(0, -0.49, 0), dark, leg)
		_add_box(Vector3(0.31, 0.14, 0.43), Vector3(0, -0.61, -0.075), dark, leg)

func _make_limb_pivot(at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	add_child(pivot)
	return pivot

func _add_box(size: Vector3, at: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add_mesh(mesh, at, material, parent)

func _add_mesh(mesh_resource: Mesh, at: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh_resource
	instance.position = at
	instance.material_override = material
	if parent == null:
		add_child(instance)
	else:
		parent.add_child(instance)
	return instance

func _process(delta: float) -> void:
	if armor_material:
		damage_flash_remaining = maxf(0.0, damage_flash_remaining - delta)
		armor_material.set_shader_parameter("damage_flash", damage_flash_remaining / 0.14)
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	pose_phase += delta * (3.5 + horizontal_speed * 1.1)
	var gait := clampf(horizontal_speed / MOVE_SPEED, 0.0, 1.0)
	if left_leg_pivot:
		left_leg_pivot.rotation.x = sin(pose_phase) * 0.3 * gait
	if right_leg_pivot:
		right_leg_pivot.rotation.x = -sin(pose_phase) * 0.3 * gait
	if left_arm_pivot:
		left_arm_pivot.rotation.x = -sin(pose_phase) * 0.2 * gait
	if right_arm_pivot:
		right_arm_pivot.rotation.x = sin(pose_phase) * 0.2 * gait

func _physics_process(delta: float) -> void:
	if defeated_state:
		return
	_update_burning(delta)
	if defeated_state:
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	throw_damage_cooldown = maxf(0.0, throw_damage_cooldown - delta)
	if gravity_held:
		velocity = Vector3.ZERO
		return
	if is_thrown:
		var was_on_floor := is_on_floor()
		var fall_speed := maxf(0.0, -velocity.y)
		velocity.y -= GRAVITY * delta
		var impact_speed := velocity.length()
		move_and_slide()
		_check_fall_damage(was_on_floor, fall_speed)
		_apply_throw_damage(impact_speed)
		if is_on_floor() and absf(velocity.y) < 1.0:
			is_thrown = false
		return
	var player: Variant = get_tree().get_first_node_in_group("player")
	if player == null or player.respawning:
		velocity.x = move_toward(velocity.x, 0.0, MOVE_SPEED * delta)
		velocity.z = move_toward(velocity.z, 0.0, MOVE_SPEED * delta)
		velocity.y -= GRAVITY * delta
		move_and_slide()
		return
	var offset: Vector3 = player.global_position - global_position
	var distance := Vector2(offset.x, offset.z).length()
	var toward := Vector3(offset.x, 0, offset.z).normalized()
	if toward.length_squared() > 0.01:
		look_at(global_position + toward, Vector3.UP)
	var was_on_floor := is_on_floor()
	var fall_speed := maxf(0.0, -velocity.y)
	if distance > ATTACK_RANGE:
		velocity.x = move_toward(velocity.x, toward.x * MOVE_SPEED, 12.0 * delta)
		velocity.z = move_toward(velocity.z, toward.z * MOVE_SPEED, 12.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
		if attack_cooldown <= 0.0:
			attack_cooldown = 1.15
			player.take_damage(ATTACK_DAMAGE, global_position)
	velocity.y -= GRAVITY * delta
	move_and_slide()
	_check_fall_damage(was_on_floor, fall_speed)

func _check_fall_damage(was_on_floor: bool, fall_speed: float) -> void:
	if was_on_floor or not is_on_floor() or fall_speed < 12.0:
		return
	var damage := roundi(clampf((fall_speed - 10.0) * 11.0, 12.0, 100.0))
	ParticleFX.burst(get_tree().current_scene, global_position, Color("a99b82"), 22, 0.38, Vector3.UP, 78.0, 0.8, 3.0, Vector3(0, -2.5, 0), 0.07, 0.14)
	take_damage(damage, global_position, Vector3.UP)

func set_gravity_held(held: bool) -> void:
	gravity_held = held
	is_thrown = false
	velocity = Vector3.ZERO

func ignite(duration: float = 4.0) -> void:
	if defeated_state:
		return
	burn_remaining = maxf(burn_remaining, duration)
	if burn_particles != null and is_instance_valid(burn_particles):
		return
	_make_burning_effect()

func _update_burning(delta: float) -> void:
	if burn_remaining <= 0.0:
		return
	burn_remaining = maxf(0.0, burn_remaining - delta)
	burn_damage_timer -= delta
	if burn_damage_timer <= 0.0:
		burn_damage_timer = 0.7
		take_damage(5, global_position + Vector3.UP * 0.7, Vector3.UP)
	if burn_light:
		burn_light.light_energy = randf_range(0.7, 1.5)
		burn_light.omni_range = randf_range(2.0, 3.2)
	if burn_remaining <= 0.0:
		if is_instance_valid(burn_particles):
			burn_particles.queue_free()
		burn_particles = null
		if is_instance_valid(burn_light):
			burn_light.queue_free()
		burn_light = null

func _make_burning_effect() -> void:
	burn_particles = GPUParticles3D.new()
	burn_particles.name = "BurningFlames"
	burn_particles.amount = 20
	burn_particles.lifetime = 0.48
	burn_particles.randomness = 0.5
	burn_particles.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.38
	process.direction = Vector3.UP
	process.spread = 35.0
	process.initial_velocity_min = 0.35
	process.initial_velocity_max = 1.6
	process.gravity = Vector3(0, -0.7, 0)
	process.scale_min = 0.4
	process.scale_max = 1.1
	process.color_ramp = _burn_color_ramp()
	burn_particles.process_material = process
	var sphere := SphereMesh.new()
	sphere.radius = 0.095
	sphere.height = 0.19
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color.WHITE
	material.emission_enabled = true
	material.emission = Color("ff4a12")
	material.emission_energy_multiplier = 1.7
	sphere.material = material
	burn_particles.draw_pass_1 = sphere
	burn_particles.position.y = 0.95
	add_child(burn_particles)
	burn_light = OmniLight3D.new()
	burn_light.light_color = Color("ff6124")
	burn_light.light_energy = 1.1
	burn_light.omni_range = 2.7
	burn_light.light_cull_mask = 3
	burn_light.position.y = 1.05
	add_child(burn_light)

func _burn_color_ramp() -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.88, 0.32, 1.0))
	gradient.add_point(0.5, Color(1.0, 0.28, 0.035, 0.9))
	gradient.set_color(1, Color(0.5, 0.045, 0.01, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	return ramp

func launch_from_gravity_gun(launch_velocity: Vector3) -> void:
	gravity_held = false
	is_thrown = true
	throw_damage_cooldown = 0.2
	velocity = launch_velocity

func _apply_throw_damage(impact_speed: float) -> void:
	if impact_speed < 3.0 or throw_damage_cooldown > 0.0:
		return
	for index in get_slide_collision_count():
		var collider: Variant = get_slide_collision(index).get_collider()
		if collider == self:
			continue
		var damage := roundi(clampf((impact_speed - 1.5) * 10.0, 15.0, 100.0))
		if collider.is_in_group("player"):
			collider.take_damage(maxi(8, int(damage * 0.6)), global_position)
		elif collider.is_in_group("enemies"):
			collider.take_damage(damage, global_position, (collider.global_position - global_position).normalized())
		elif collider is RigidBody3D and collider.is_in_group("physics_props"):
			collider.apply_central_impulse(velocity.normalized() * collider.mass * 3.0)
		else:
			continue
		throw_damage_cooldown = 0.35
		break

func take_damage(amount: int, impact_position: Vector3, impact_normal: Vector3) -> void:
	if defeated_state or hurt_cooldown > 0.0:
		return
	hurt_cooldown = 0.08
	health -= amount
	var effect_parent: Node = get_tree().current_scene
	if effect_parent == null:
		effect_parent = get_tree().root
	ParticleFX.burst(effect_parent, impact_position, Color("a70f20"), 22, 0.42, impact_normal, 58.0, 1.2, 4.2, Vector3(0, -10.0, 0), 0.027, 0.025)
	ParticleFX.burst(effect_parent, impact_position, Color("5f0711"), 10, 0.58, impact_normal, 72.0, 0.7, 2.4, Vector3(0, -12.0, 0), 0.043, 0.02)
	damage_flash_remaining = 0.14
	armor_material.set_shader_parameter("damage_flash", 1.0)
	if health <= 0:
		_die()

func _die() -> void:
	if defeated_state:
		return
	defeated_state = true
	remove_from_group("enemies")
	var effect_parent: Node = get_tree().current_scene
	if effect_parent == null:
		effect_parent = get_tree().root
	ParticleFX.burst(effect_parent, global_position + Vector3.UP, Color("a70f20"), 42, 0.72, Vector3.UP, 180.0, 1.7, 5.5, Vector3(0, -11.0, 0), 0.035, 0.12)
	ParticleFX.burst(effect_parent, global_position + Vector3.UP, Color("ff7543"), 34, 0.58, Vector3.UP, 180.0, 1.5, 5.0, Vector3(0, -5.0, 0), 0.045, 0.1)
	var sound_manager: Variant = get_tree().get_first_node_in_group("sound_manager")
	if sound_manager:
		sound_manager.play_3d("target", global_position, -2.0)
	defeated.emit()
	queue_free()
