extends CharacterBody3D

const WALK_SPEED := 8.0
const SPRINT_SPEED := 11.5
const GROUND_ACCEL := 48.0
const AIR_ACCEL := 18.0
const AIR_SPEED_CAP := 12.0
const FRICTION := 8.0
const JUMP_VELOCITY := 8.2
const GRAVITY := 22.0
const MOUSE_SENSITIVITY := 0.0018
const STANDING_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.08
const ExplosiveScript = preload("res://scripts/explosive.gd")
const ParticleFX = preload("res://scripts/particle_fx.gd")
const PauseMenuScript = preload("res://scripts/pause_menu.gd")
const WEAPON_SHADER = preload("res://shaders/weapon_finish.gdshader")
const VIEWMODEL_CORE_SHADER = preload("res://shaders/viewmodel_core.gdshader")
const VIEWMODEL_BEAM_SHADER = preload("res://shaders/viewmodel_beam.gdshader")

var pitch := 0.0
var shots := 0
var hits := 0
var shot_cooldown := 0.0
var hud_label: Label
var speed_label: Label
var health_label: Label
var damage_overlay: ColorRect
var camera: Camera3D
var player_collision: CollisionShape3D
var player_capsule: CapsuleShape3D
var standing_capsule: CapsuleShape3D
var viewmodel_viewport: SubViewport
var viewmodel_camera: Camera3D
var throw_cooldown := 0.0
var held_prop: RigidBody3D
var held_enemy: CharacterBody3D
var gravity_beam: MeshInstance3D
var beam_geometry: ImmediateMesh
var beam_material: ShaderMaterial
var weapon_pivot: Node3D
var muzzle_particles: GPUParticles3D
var sway_phase := 0.0
var weapon_recoil := 0.0
var look_sway := Vector2.ZERO
var health := 100
var kills := 0
var respawning := false
var spawn_position := Vector3.ZERO
var damage_cooldown := 0.0
const FLIGHT_FUEL_MAX := 3.0
var flight_fuel := FLIGHT_FUEL_MAX
var footstep_timer := 0.0
var is_crouching := false

func _ready() -> void:
	add_to_group("player")
	spawn_position = global_position
	_build_player()
	_build_hud()
	var pause_menu := CanvasLayer.new()
	pause_menu.name = "PauseMenu"
	pause_menu.set_script(PauseMenuScript)
	pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pause_menu)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_player() -> void:
	player_capsule = CapsuleShape3D.new()
	player_capsule.radius = 0.42
	player_capsule.height = STANDING_HEIGHT
	standing_capsule = CapsuleShape3D.new()
	standing_capsule.radius = player_capsule.radius
	standing_capsule.height = STANDING_HEIGHT
	player_collision = CollisionShape3D.new()
	player_collision.shape = player_capsule
	player_collision.position.y = STANDING_HEIGHT * 0.5
	add_child(player_collision)
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.58, 0)
	camera.current = true
	camera.fov = 90
	camera.near = 0.04
	camera.cull_mask = 1
	add_child(camera)
	_build_viewmodel_viewport()
	# Simple first-person weapon silhouette.
	_build_gravity_gun_model()
	_build_muzzle_particles()
	_set_viewmodel_layers(weapon_pivot)
	beam_geometry = ImmediateMesh.new()
	gravity_beam = MeshInstance3D.new()
	gravity_beam.mesh = beam_geometry
	beam_material = ShaderMaterial.new()
	beam_material.shader = VIEWMODEL_BEAM_SHADER
	beam_material.set_shader_parameter("beam_color", Color("42dfff"))
	beam_material.set_shader_parameter("hot_color", Color("b9f7ff"))
	gravity_beam.material_override = beam_material
	gravity_beam.visible = false
	viewmodel_camera.add_child(gravity_beam)

func _build_viewmodel_viewport() -> void:
	var overlay := CanvasLayer.new()
	overlay.name = "ViewmodelOverlay"
	overlay.layer = 1
	add_child(overlay)
	var container := SubViewportContainer.new()
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewmodel_viewport = SubViewport.new()
	viewmodel_viewport.size = Vector2i(get_viewport().get_visible_rect().size)
	viewmodel_viewport.transparent_bg = true
	viewmodel_viewport.handle_input_locally = false
	viewmodel_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewmodel_viewport.world_3d = World3D.new()
	var viewmodel_environment := Environment.new()
	viewmodel_environment.background_mode = Environment.BG_COLOR
	viewmodel_environment.background_color = Color(0, 0, 0, 0)
	viewmodel_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	viewmodel_environment.ambient_light_color = Color("7f91a8")
	viewmodel_environment.ambient_light_energy = 0.28
	viewmodel_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	viewmodel_environment.tonemap_white = 6.0
	viewmodel_viewport.world_3d.environment = viewmodel_environment
	container.add_child(viewmodel_viewport)
	overlay.add_child(container)
	viewmodel_camera = Camera3D.new()
	viewmodel_camera.name = "ViewmodelCamera"
	viewmodel_camera.current = true
	viewmodel_camera.cull_mask = 2
	viewmodel_camera.near = 0.01
	viewmodel_camera.far = 20.0
	viewmodel_camera.fov = camera.fov
	viewmodel_viewport.add_child(viewmodel_camera)
	var viewmodel_fill := OmniLight3D.new()
	viewmodel_fill.name = "ViewmodelFillLight"
	viewmodel_fill.position = Vector3(0.32, -0.12, -0.75)
	viewmodel_fill.light_color = Color("a8e9ff")
	viewmodel_fill.light_energy = 1.8
	viewmodel_fill.omni_range = 5.0
	viewmodel_fill.omni_attenuation = 1.25
	viewmodel_fill.light_cull_mask = 2
	viewmodel_camera.add_child(viewmodel_fill)
	var viewmodel_key := OmniLight3D.new()
	viewmodel_key.name = "ViewmodelKeyLight"
	viewmodel_key.position = Vector3(-0.65, 0.72, -0.9)
	viewmodel_key.light_color = Color("d8f3ff")
	viewmodel_key.light_energy = 2.6
	viewmodel_key.omni_range = 5.5
	viewmodel_key.omni_attenuation = 1.1
	viewmodel_key.light_cull_mask = 2
	viewmodel_camera.add_child(viewmodel_key)
	var viewmodel_rim := OmniLight3D.new()
	viewmodel_rim.name = "ViewmodelRimLight"
	viewmodel_rim.position = Vector3(0.75, -0.35, 0.15)
	viewmodel_rim.light_color = Color("ff9a64")
	viewmodel_rim.light_energy = 1.9
	viewmodel_rim.omni_range = 4.0
	viewmodel_rim.omni_attenuation = 1.35
	viewmodel_rim.light_cull_mask = 2
	viewmodel_camera.add_child(viewmodel_rim)

func _set_viewmodel_layers(node: Node) -> void:
	if node is VisualInstance3D:
		node.layers = 2
	for child in node.get_children():
		_set_viewmodel_layers(child)

func _build_gravity_gun_model() -> void:
	weapon_pivot = Node3D.new()
	weapon_pivot.name = "WeaponSwayPivot"
	viewmodel_camera.add_child(weapon_pivot)
	var body_material := ShaderMaterial.new()
	body_material.shader = WEAPON_SHADER
	body_material.set_shader_parameter("base_color", Color("263344"))
	body_material.set_shader_parameter("edge_color", Color("6a777a"))
	var grip_material := StandardMaterial3D.new()
	grip_material.albedo_color = Color("171d22")
	grip_material.roughness = 0.88
	var steel_material := StandardMaterial3D.new()
	steel_material.albedo_color = Color("69777c")
	steel_material.metallic = 0.83
	steel_material.roughness = 0.27
	var core_material := ShaderMaterial.new()
	core_material.shader = VIEWMODEL_CORE_SHADER
	core_material.set_shader_parameter("core_color", Color("37dbff"))
	core_material.set_shader_parameter("hot_color", Color("d9fbff"))
	var body := _gun_box(Vector3(0.24, 0.2, 0.55), Vector3(0.32, -0.29, -0.58), body_material)
	var receiver := _gun_box(Vector3(0.28, 0.24, 0.32), Vector3(0.32, -0.24, -0.91), body_material)
	var grip := _gun_box(Vector3(0.17, 0.31, 0.2), Vector3(0.32, -0.51, -0.46), grip_material)
	grip.rotation.x = -0.18
	var trigger_guard := _gun_box(Vector3(0.15, 0.035, 0.15), Vector3(0.32, -0.43, -0.67), steel_material)
	var left_prong := _gun_box(Vector3(0.055, 0.055, 0.42), Vector3(0.18, -0.16, -1.13), steel_material)
	var right_prong := _gun_box(Vector3(0.055, 0.055, 0.42), Vector3(0.46, -0.16, -1.13), steel_material)
	var upper_rail := _gun_box(Vector3(0.08, 0.065, 0.36), Vector3(0.32, -0.105, -1.02), body_material)
	var rear_coil := _gun_cylinder(0.105, 0.17, Vector3(0.32, -0.22, -0.73), steel_material)
	rear_coil.rotation.x = PI * 0.5
	var emitter_core := _gun_cylinder(0.105, 0.42, Vector3(0.32, -0.21, -1.03), core_material)
	emitter_core.rotation.x = PI * 0.5
	var outer_ring := _gun_torus(0.145, 0.105, Vector3(0.32, -0.21, -1.23), steel_material)
	var inner_ring := _gun_torus(0.105, 0.075, Vector3(0.32, -0.21, -1.245), core_material)
	var side_panel := _gun_box(Vector3(0.035, 0.12, 0.27), Vector3(0.475, -0.29, -0.72), steel_material)
	var rear_panel := _gun_box(Vector3(0.035, 0.12, 0.27), Vector3(0.165, -0.29, -0.72), steel_material)
	var core := MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 0.09
	orb.height = 0.18
	core.mesh = orb
	core.material_override = core_material
	core.position = Vector3(0.32, -0.21, -1.27)
	weapon_pivot.add_child(body)
	weapon_pivot.add_child(receiver)
	weapon_pivot.add_child(grip)
	weapon_pivot.add_child(trigger_guard)
	weapon_pivot.add_child(left_prong)
	weapon_pivot.add_child(right_prong)
	weapon_pivot.add_child(upper_rail)
	weapon_pivot.add_child(rear_coil)
	weapon_pivot.add_child(emitter_core)
	weapon_pivot.add_child(outer_ring)
	weapon_pivot.add_child(inner_ring)
	weapon_pivot.add_child(side_panel)
	weapon_pivot.add_child(rear_panel)
	weapon_pivot.add_child(core)
	for z_offset in [-0.85, -0.94, -1.03]:
		var coil := _gun_torus(0.115, 0.095, Vector3(0.32, -0.21, z_offset), core_material)
		weapon_pivot.add_child(coil)
	for rail_y in [-0.13, -0.19]:
		var rail_glow := _gun_box(Vector3(0.018, 0.018, 0.27), Vector3(0.32, rail_y, -0.97), core_material)
		weapon_pivot.add_child(rail_glow)

func _gun_cylinder(radius: float, height: float, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	return instance

func _gun_torus(inner: float, outer: float, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.rotation.x = PI * 0.5
	return instance

func _build_muzzle_particles() -> void:
	muzzle_particles = GPUParticles3D.new()
	muzzle_particles.name = "MuzzleFlashParticles"
	muzzle_particles.position = Vector3(0.32, -0.21, -1.36)
	muzzle_particles.amount = 24
	muzzle_particles.lifetime = 0.16
	muzzle_particles.one_shot = true
	muzzle_particles.explosiveness = 0.98
	muzzle_particles.emitting = false
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.035
	process.direction = Vector3(0, 0, -1)
	process.spread = 24.0
	process.initial_velocity_min = 1.6
	process.initial_velocity_max = 5.5
	process.gravity = Vector3(0, -0.6, 0)
	process.scale_min = 0.35
	process.scale_max = 1.35
	process.color = Color("ffb43d")
	muzzle_particles.process_material = process
	var particle_mesh := SphereMesh.new()
	particle_mesh.radius = 0.035
	particle_mesh.height = 0.07
	var particle_material := StandardMaterial3D.new()
	particle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	particle_material.albedo_color = Color("ffca50")
	particle_material.emission_enabled = true
	particle_material.emission = Color("ff6528")
	particle_material.emission_energy_multiplier = 3.0
	particle_mesh.material = particle_material
	muzzle_particles.draw_pass_1 = particle_mesh
	weapon_pivot.add_child(muzzle_particles)

func _gun_box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	return instance

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	damage_overlay = ColorRect.new()
	damage_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	damage_overlay.color = Color(0.6, 0.03, 0.02, 0.0)
	damage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(damage_overlay)
	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.add_theme_font_size_override("font_size", 30)
	crosshair.add_theme_color_override("font_color", Color("f4f4ef"))
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-8, -20)
	layer.add_child(crosshair)
	hud_label = Label.new()
	hud_label.position = Vector2(24, 20)
	hud_label.add_theme_font_size_override("font_size", 18)
	hud_label.add_theme_color_override("font_color", Color("eaf1f5"))
	layer.add_child(hud_label)
	health_label = Label.new()
	health_label.position = Vector2(24, 52)
	health_label.add_theme_font_size_override("font_size", 17)
	health_label.add_theme_color_override("font_color", Color("80e6c4"))
	layer.add_child(health_label)
	speed_label = Label.new()
	speed_label.position = Vector2(24, 86)
	speed_label.add_theme_font_size_override("font_size", 16)
	speed_label.add_theme_color_override("font_color", Color("90dce1"))
	layer.add_child(speed_label)
	var help := Label.new()
	help.text = "WASD move   CTRL crouch/jump   SPACE hop/lift   SHIFT sprint   LMB fire   Q gravity   G explosive"
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	help.position = Vector2(24, -34)
	help.add_theme_font_size_override("font_size", 15)
	help.add_theme_color_override("font_color", Color("d3dbe2"))
	layer.add_child(help)
	_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if respawning:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look_sway += event.relative * 0.065
		look_sway = look_sway.clamp(Vector2(-5.0, -5.0), Vector2(5.0, 5.0))
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		pitch = clamp(pitch - event.relative.y * MOUSE_SENSITIVITY, -1.48, 1.48)
		camera.rotation.x = pitch
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			_fire()
	if event.is_action_pressed("throw_explosive") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_throw_explosive()
	if event.is_action_pressed("gravity_gun") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_gravity_gun_action()

func _physics_process(delta: float) -> void:
	damage_cooldown = maxf(0.0, damage_cooldown - delta)
	if respawning:
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_fire()
	shot_cooldown = maxf(0.0, shot_cooldown - delta)
	throw_cooldown = maxf(0.0, throw_cooldown - delta)
	var input_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish_dir := (global_transform.basis * Vector3(input_2d.x, 0, input_2d.y)).normalized()
	var wants_crouch := Input.is_action_pressed("crouch")
	if not wants_crouch and is_crouching and not _can_stand_up():
		wants_crouch = true
	_update_crouch(wants_crouch, delta)
	var wish_speed := 3.6 if is_crouching else (SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED)
	var prop_flight := _has_held_object() and Input.is_action_pressed("jump") and flight_fuel > 0.0
	if is_on_floor():
		flight_fuel = minf(FLIGHT_FUEL_MAX, flight_fuel + delta * 1.25)
	if prop_flight:
		flight_fuel = maxf(0.0, flight_fuel - delta)
		velocity.y = move_toward(velocity.y, 5.7, 18.0 * delta)
		_accelerate(wish_dir, minf(wish_speed, AIR_SPEED_CAP), AIR_ACCEL, delta)
	elif is_on_floor():
		_apply_friction(delta)
		_accelerate(wish_dir, wish_speed, GROUND_ACCEL, delta)
		if Input.is_action_pressed("jump"):
			velocity.y = JUMP_VELOCITY + (1.0 if is_crouching else 0.0)
	else:
		velocity.y -= GRAVITY * delta
		_accelerate(wish_dir, minf(wish_speed, AIR_SPEED_CAP), AIR_ACCEL, delta)
	move_and_slide()
	_update_footsteps(delta)
	_update_held_prop(delta)
	_update_hud()

func _process(delta: float) -> void:
	if weapon_pivot == null:
		return
	viewmodel_camera.global_transform = camera.global_transform
	viewmodel_camera.fov = camera.fov
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var movement_amount := clampf(horizontal_speed / SPRINT_SPEED, 0.0, 1.0)
	sway_phase += delta * (5.0 + horizontal_speed * 0.72)
	weapon_recoil = move_toward(weapon_recoil, 0.0, delta * 6.5)
	look_sway = look_sway.lerp(Vector2.ZERO, 1.0 - exp(-delta * 9.0))
	var strafe := Input.get_axis("move_left", "move_right")
	var bob_x := sin(sway_phase * 0.5) * 0.018 * movement_amount
	var bob_y := absf(sin(sway_phase)) * 0.022 * movement_amount
	var target_position := Vector3(strafe * 0.018 + bob_x - look_sway.x * 0.0014, bob_y + look_sway.y * 0.0014, weapon_recoil * 0.075)
	weapon_pivot.position = weapon_pivot.position.lerp(target_position, 1.0 - exp(-delta * 8.0))
	var target_rotation := Vector3(weapon_recoil * 0.055 + look_sway.y * 0.0018, -strafe * 0.035 + look_sway.x * 0.0018, -strafe * 0.045 - sin(sway_phase * 0.5) * 0.018 * movement_amount)
	weapon_pivot.rotation = weapon_pivot.rotation.lerp(target_rotation, 1.0 - exp(-delta * 8.0))

func _update_footsteps(delta: float) -> void:
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or horizontal_speed < 2.0:
		footstep_timer = minf(footstep_timer, 0.08)
		return
	footstep_timer -= delta
	if footstep_timer > 0.0:
		return
	var sound_manager: Variant = get_tree().get_first_node_in_group("sound_manager")
	if sound_manager:
		sound_manager.play_footstep(global_position, horizontal_speed)
	footstep_timer = lerpf(0.5, 0.27, clampf(horizontal_speed / SPRINT_SPEED, 0.0, 1.0))

func _update_crouch(wants_crouch: bool, delta: float) -> void:
	var target_height := CROUCH_HEIGHT if wants_crouch else STANDING_HEIGHT
	player_capsule.height = move_toward(player_capsule.height, target_height, 4.8 * delta)
	player_collision.position.y = player_capsule.height * 0.5
	var camera_height := 1.05 if wants_crouch else 1.58
	camera.position.y = move_toward(camera.position.y, camera_height, 2.8 * delta)
	is_crouching = wants_crouch or player_capsule.height < STANDING_HEIGHT - 0.03

func _can_stand_up() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = standing_capsule
	query.transform = global_transform * Transform3D(Basis.IDENTITY, Vector3(0, STANDING_HEIGHT * 0.5, 0))
	query.exclude = [get_rid()]
	query.collision_mask = collision_mask
	query.margin = 0.005
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _apply_friction(delta: float) -> void:
	var horizontal := Vector3(velocity.x, 0, velocity.z)
	var speed := horizontal.length()
	if speed < 0.05:
		velocity.x = 0
		velocity.z = 0
		return
	var drop := maxf(speed, 4.0) * FRICTION * delta
	var new_speed := maxf(0.0, speed - drop) / speed
	velocity.x *= new_speed
	velocity.z *= new_speed

func _accelerate(wish_dir: Vector3, wish_speed: float, accel: float, delta: float) -> void:
	if wish_dir == Vector3.ZERO:
		return
	var current_speed := velocity.dot(wish_dir)
	var add_speed := wish_speed - current_speed
	if add_speed <= 0:
		return
	var accel_speed := minf(accel * wish_speed * delta, add_speed)
	velocity += wish_dir * accel_speed

func _fire() -> void:
	if shot_cooldown > 0:
		return
	shot_cooldown = 0.14
	shots += 1
	weapon_recoil = 1.0
	muzzle_particles.restart()
	muzzle_particles.emitting = true
	var sound_manager: Variant = get_tree().get_first_node_in_group("sound_manager")
	if sound_manager:
		sound_manager.play_3d("fire", global_position, -2.0)
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_transform.basis.z * 120.0)
	query.exclude = [get_rid()]
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		var collider: Object = result.collider
		if collider.is_in_group("enemies"):
			hits += 1
			collider.take_damage(34, result.position, result.normal)
		elif collider.is_in_group("targets"):
			hits += 1
			collider.hit()
			ParticleFX.burst(get_tree().current_scene, result.position, Color("ffd37a"), 16, 0.28, result.normal, 42.0, 1.4, 4.5, Vector3(0, -3.0, 0), 0.028, 0.025)
		elif collider.is_in_group("explosive_barrels"):
			collider.hit_by_bullet(-camera.global_transform.basis.z)
		elif collider.is_in_group("physics_props"):
			collider.hit_by_bullet(-camera.global_transform.basis.z)
			ParticleFX.burst(get_tree().current_scene, result.position, Color("d39a58"), 12, 0.22, result.normal, 48.0, 1.0, 3.3, Vector3(0, -4.0, 0), 0.025, 0.02)
			if sound_manager:
				sound_manager.play_3d("impact", result.position, -9.0)
		elif sound_manager:
			ParticleFX.burst(get_tree().current_scene, result.position, Color("ffd37a"), 16, 0.28, result.normal, 42.0, 1.4, 4.5, Vector3(0, -3.0, 0), 0.028, 0.025)
			sound_manager.play_3d("impact", result.position, -9.0)
	_update_hud()

func _throw_explosive() -> void:
	if throw_cooldown > 0.0:
		return
	throw_cooldown = 0.75
	var explosive := RigidBody3D.new()
	explosive.set_script(ExplosiveScript)
	var throw_direction := -camera.global_transform.basis.z
	explosive.position = camera.global_position + throw_direction * 0.8
	get_tree().current_scene.add_child(explosive)
	explosive.linear_velocity = velocity * 0.35
	explosive.apply_central_impulse(throw_direction * 11.5 + Vector3.UP * 2.5)
	var sound_manager: Variant = get_tree().get_first_node_in_group("sound_manager")
	if sound_manager:
		sound_manager.play_2d("throw")

func _gravity_gun_action() -> void:
	if _has_held_object():
		var launch_direction := -camera.global_transform.basis.z
		if is_instance_valid(held_enemy):
			var enemy := held_enemy
			held_enemy = null
			enemy.launch_from_gravity_gun(launch_direction * 17.0 + velocity * 0.25)
			gravity_beam.visible = false
			var enemy_sound: Variant = get_tree().get_first_node_in_group("sound_manager")
			if enemy_sound:
				enemy_sound.play_2d("launch")
			return
		var prop := held_prop
		held_prop = null
		gravity_beam.visible = false
		prop.gravity_scale = 1.0
		prop.linear_damp = 0.18
		prop.angular_damp = 0.22
		prop.sleeping = false
		prop.apply_central_impulse(-camera.global_transform.basis.z * 18.0 + velocity * 0.25)
		var sound_manager: Variant = get_tree().get_first_node_in_group("sound_manager")
		if sound_manager:
			sound_manager.play_2d("launch")
		return
	var from := camera.global_position
	var direction := -camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * 18.0)
	query.exclude = [get_rid()]
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return
	var collider: Variant = result.collider
	if collider is RigidBody3D and collider.is_in_group("physics_props"):
		held_prop = collider
		held_prop.sleeping = false
		held_prop.gravity_scale = 0.0
		held_prop.linear_damp = 7.0
		held_prop.angular_damp = 8.0
		gravity_beam.visible = true
		var sound_manager: Variant = get_tree().get_first_node_in_group("sound_manager")
		if sound_manager:
			sound_manager.play_2d("grab")
	elif collider.is_in_group("enemies"):
		held_enemy = collider
		held_enemy.set_gravity_held(true)
		gravity_beam.visible = true
		var sound_manager: Variant = get_tree().get_first_node_in_group("sound_manager")
		if sound_manager:
			sound_manager.play_2d("grab")

func _update_held_prop(delta: float) -> void:
	var held_object := _current_held_object()
	if held_object == null:
		held_prop = null
		held_enemy = null
		gravity_beam.visible = false
		return
	var direction := -camera.global_transform.basis.z
	var target_point := camera.global_position + direction * 5.0
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, target_point)
	query.exclude = [get_rid(), (held_object as CollisionObject3D).get_rid()]
	var obstruction := get_world_3d().direct_space_state.intersect_ray(query)
	if not obstruction.is_empty():
		target_point = obstruction.position - direction * 0.7
	if is_instance_valid(held_prop):
		var offset := target_point - held_prop.global_position
		var spring_force := (offset * 45.0 - held_prop.linear_velocity * 9.0) * held_prop.mass
		if spring_force.length() > 140.0:
			spring_force = spring_force.normalized() * 140.0
		held_prop.apply_central_force(spring_force)
		held_prop.angular_velocity = held_prop.angular_velocity.move_toward(Vector3.ZERO, 8.0 * delta)
	else:
		held_enemy.global_position = held_enemy.global_position.move_toward(target_point, 10.0 * delta)
		held_enemy.velocity = Vector3.ZERO
	beam_geometry.clear_surfaces()
	beam_geometry.surface_begin(Mesh.PRIMITIVE_LINES, beam_material)
	beam_geometry.surface_add_vertex(gravity_beam.to_local(camera.global_position - direction * 0.7))
	beam_geometry.surface_add_vertex(gravity_beam.to_local(held_object.global_position))
	beam_geometry.surface_end()

func _current_held_object() -> Node3D:
	if is_instance_valid(held_prop):
		return held_prop
	if is_instance_valid(held_enemy):
		return held_enemy
	return null

func _has_held_object() -> bool:
	return _current_held_object() != null

func _update_hud() -> void:
	if hud_label == null:
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	hud_label.text = "SOURCEBORN  |  ENEMIES %02d  |  KILLS %02d  |  TARGETS %02d" % [get_tree().get_nodes_in_group("enemies").size(), kills, get_tree().get_nodes_in_group("targets").size()]
	health_label.text = "VITALS  %03d / 100  |  LIVE EXPLOSIVES %02d" % [health, get_tree().get_nodes_in_group("explosives").size()]
	var is_backhopping := Input.is_action_pressed("move_back") and Input.is_action_pressed("jump") and horizontal_speed > WALK_SPEED * 0.7
	if _has_held_object():
		var object_label := "BOT" if is_instance_valid(held_enemy) else "PROP"
		var flight_percent := int((flight_fuel / FLIGHT_FUEL_MAX) * 100.0)
		speed_label.text = "GRAVITY GUN  |  %s  |  LIFT %02d%%  |  %05.1f m/s" % [object_label, flight_percent, horizontal_speed]
	else:
		speed_label.text = ("BACKHOP  |  " if is_backhopping else "SPEED  |  ") + "%05.1f m/s" % horizontal_speed

func take_damage(amount: int, attacker_position: Vector3) -> void:
	if respawning or damage_cooldown > 0.0 or amount <= 0:
		return
	damage_cooldown = 0.65
	health = maxi(0, health - amount)
	var knockback := (global_position - attacker_position).normalized()
	velocity += knockback * 4.5 + Vector3.UP * 1.2
	damage_overlay.color = Color(0.8, 0.025, 0.015, 0.24)
	var fade := create_tween()
	fade.tween_property(damage_overlay, "color", Color(0.8, 0.025, 0.015, 0.0), 0.42)
	if health <= 0:
		respawning = true
		velocity = Vector3.ZERO
		await get_tree().create_timer(1.2).timeout
		if not is_inside_tree():
			return
		global_position = spawn_position
		velocity = Vector3.ZERO
		health = 100
		damage_cooldown = 1.6
		respawning = false
	_update_hud()
