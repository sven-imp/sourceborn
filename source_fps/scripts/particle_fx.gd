extends RefCounted

static func burst(parent: Node, at: Vector3, tint: Color, count: int, lifetime: float, direction: Vector3, spread: float, speed_min: float, speed_max: float, gravity: Vector3, particle_size: float, radius := 0.0) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.amount = count
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.visibility_aabb = AABB(Vector3(-16, -16, -16), Vector3(32, 32, 32))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = radius
	process.direction = direction.normalized()
	process.spread = spread
	process.initial_velocity_min = speed_min
	process.initial_velocity_max = speed_max
	process.gravity = gravity
	process.scale_min = 0.55
	process.scale_max = 1.5
	process.color = tint
	var fade := Gradient.new()
	fade.set_color(0, tint)
	var mid := tint
	mid.a = 0.68
	fade.add_point(0.58, mid)
	var end_color := tint
	end_color.a = 0.0
	fade.add_point(1.0, end_color)
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	particles.process_material = process
	var sphere := SphereMesh.new()
	sphere.radius = particle_size
	sphere.height = particle_size * 2.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color.WHITE
	material.vertex_color_use_as_albedo = true
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 1.8
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sphere.material = material
	particles.draw_pass_1 = sphere
	if parent == null:
		var tree := Engine.get_main_loop() as SceneTree
		parent = tree.current_scene if tree.current_scene != null else tree.root
	parent.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	var cleanup := Timer.new()
	cleanup.one_shot = true
	cleanup.wait_time = lifetime + 0.6
	cleanup.timeout.connect(particles.queue_free)
	particles.add_child(cleanup)
	cleanup.start()
	return particles
