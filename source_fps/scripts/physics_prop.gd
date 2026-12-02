extends RigidBody3D

const ExplosiveScript = preload("res://scripts/explosive.gd")
const CRATE_SHADER = preload("res://shaders/crate_wood.gdshader")
const BARREL_SHADER = preload("res://shaders/source_barrel.gdshader")
@export_enum("crate", "barrel") var prop_kind := "crate"
var impact_cooldown := 0.0
var crate_health := 3
var destroyed := false
var prop_material: StandardMaterial3D
var crate_material: ShaderMaterial
var previous_linear_velocity := Vector3.ZERO
var damage_cooldown := 0.0

func _ready() -> void:
	add_to_group("physics_props")
	if prop_kind == "barrel":
		add_to_group("explosive_barrels")
	mass = 2.2 if prop_kind == "crate" else 1.4
	linear_damp = 0.18
	angular_damp = 0.22
	contact_monitor = true
	max_contacts_reported = 4
	if prop_kind == "crate":
		prop_material = StandardMaterial3D.new()
		prop_material.albedo_color = Color("a86543")
		prop_material.roughness = 0.67
		crate_material = ShaderMaterial.new()
		crate_material.shader = CRATE_SHADER
		crate_material.set_shader_parameter("base_color", Color("a86543"))
		prop_material = StandardMaterial3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.25, 1.25, 1.25)
		var mesh := MeshInstance3D.new()
		mesh.mesh = box
		mesh.material_override = crate_material
		add_child(mesh)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box.size
		collision.shape = shape
		add_child(collision)
		_add_crate_bands()
	else:
		var barrel_material := ShaderMaterial.new()
		barrel_material.shader = BARREL_SHADER
		prop_material = StandardMaterial3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.46
		cylinder.bottom_radius = 0.46
		cylinder.height = 1.5
		var mesh := MeshInstance3D.new()
		mesh.mesh = cylinder
		mesh.material_override = barrel_material
		add_child(mesh)
		_add_barrel_ribs()
		_add_barrel_label()
		var collision := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.46
		shape.height = 1.5
		collision.shape = shape
		add_child(collision)
	body_entered.connect(_on_body_entered)

func _add_crate_bands() -> void:
	for y in [-0.42, 0.42]:
		var band := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.27, 0.08, 1.27)
		band.mesh = mesh
		band.position.y = y
		var band_material := StandardMaterial3D.new()
		band_material.albedo_color = Color("d09a5d")
		band.material_override = band_material
		add_child(band)

func _add_barrel_ribs() -> void:
	var rib_material := StandardMaterial3D.new()
	rib_material.albedo_color = Color("423a34")
	rib_material.metallic = 0.72
	rib_material.roughness = 0.42
	for y in [-0.48, -0.16, 0.16, 0.48]:
		var rib := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.435
		torus.outer_radius = 0.475
		rib.mesh = torus
		rib.position.y = y
		rib.rotation.x = PI * 0.5
		rib.material_override = rib_material
		add_child(rib)

func _add_barrel_label() -> void:
	var label := Label3D.new()
	label.text = "DANGER\nFUEL 17"
	label.font_size = 36
	label.pixel_size = 0.004
	label.modulate = Color("f2d39a")
	label.outline_size = 5
	label.outline_modulate = Color("36221b")
	label.position = Vector3(0, 0.03, -0.468)
	label.rotation.y = PI
	label.no_depth_test = false
	add_child(label)

func _physics_process(delta: float) -> void:
	impact_cooldown = maxf(0.0, impact_cooldown - delta)
	damage_cooldown = maxf(0.0, damage_cooldown - delta)
	previous_linear_velocity = linear_velocity

func _on_body_entered(body: Node) -> void:
	if destroyed:
		return
	var impact_speed := maxf(linear_velocity.length(), previous_linear_velocity.length())
	if body is RigidBody3D:
		impact_speed = maxf(impact_speed, (previous_linear_velocity - body.linear_velocity).length())
	if impact_speed >= 3.0 and damage_cooldown <= 0.0:
		var damage := roundi(clampf((impact_speed - 1.8) * 13.0, 12.0, 100.0))
		if body.is_in_group("enemies"):
			body.take_damage(damage, global_position, (body.global_position - global_position).normalized())
			damage_cooldown = 0.35
		elif body.is_in_group("player"):
			body.take_damage(maxi(8, int(damage * 0.6)), global_position)
			damage_cooldown = 0.35
		elif body.is_in_group("targets"):
			body.hit()
			damage_cooldown = 0.35
	if impact_cooldown <= 0.0 and impact_speed >= 3.0:
		impact_cooldown = 0.22
		var sound_manager: Variant = get_tree().get_first_node_in_group("sound_manager")
		if sound_manager:
			sound_manager.play_3d("impact", global_position, -8.0)
	if prop_kind == "barrel" and impact_speed >= 2.5:
		_detonate_barrel()
	elif prop_kind == "crate" and impact_speed >= 8.0:
		apply_damage(1)

func blast_push(origin: Vector3, force: float) -> void:
	if destroyed:
		return
	var offset := global_position - origin
	var distance := maxf(offset.length(), 0.5)
	apply_central_impulse((offset.normalized() + Vector3.UP * 0.38) * force / distance)
	apply_damage(1)

func apply_damage(amount: int) -> void:
	if destroyed or amount <= 0:
		return
	if prop_kind == "barrel":
		_detonate_barrel()
		return
	crate_health -= amount
	crate_material.set_shader_parameter("damage", clampf(float(3 - max(0, crate_health)) * 0.2, 0.0, 0.6))
	if crate_health <= 0:
		_break_apart()

func _break_apart() -> void:
	if destroyed:
		return
	destroyed = true
	remove_from_group("physics_props")
	var sound_manager: Variant = get_tree().get_first_node_in_group("sound_manager")
	if sound_manager:
		sound_manager.play_3d("impact", global_position, -3.0)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 6:
		var shard := RigidBody3D.new()
		var shard_size := Vector3(rng.randf_range(0.22, 0.48), rng.randf_range(0.2, 0.42), rng.randf_range(0.22, 0.48))
		shard.position = global_position + Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.2, 0.45), rng.randf_range(-0.35, 0.35))
		shard.mass = 0.35
		shard.linear_damp = 0.12
		var shard_mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = shard_size
		shard_mesh.mesh = box
		shard_mesh.material_override = crate_material
		shard.add_child(shard_mesh)
		var shard_collision := CollisionShape3D.new()
		var shard_shape := BoxShape3D.new()
		shard_shape.size = shard_size
		shard_collision.shape = shard_shape
		shard.add_child(shard_collision)
		get_tree().current_scene.add_child(shard)
		shard.apply_central_impulse((Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.35, 1.2), rng.randf_range(-1.0, 1.0)).normalized()) * rng.randf_range(2.0, 5.5))
	queue_free()

func hit_by_bullet(direction: Vector3 = Vector3.ZERO) -> void:
	if prop_kind == "barrel":
		_detonate_barrel()
	else:
		apply_damage(1)
		if not destroyed:
			sleeping = false
			apply_central_impulse(direction.normalized() * mass * 4.5)
			apply_torque_impulse(Vector3(randf_range(-1.8, 1.8), randf_range(-1.2, 1.2), randf_range(-1.8, 1.8)))

func _detonate_barrel() -> void:
	if destroyed:
		return
	destroyed = true
	remove_from_group("physics_props")
	remove_from_group("explosive_barrels")
	var blast: Variant = RigidBody3D.new()
	blast.set_script(ExplosiveScript)
	blast.position = global_position
	blast.leave_fire = true
	get_tree().current_scene.add_child(blast)
	blast.detonate_now()
	queue_free()
