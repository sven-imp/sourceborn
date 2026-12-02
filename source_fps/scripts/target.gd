extends StaticBody3D

var spawn_position := Vector3.ZERO
var lit := false
var mesh_instance: MeshInstance3D
var material: StandardMaterial3D

func _ready() -> void:
	spawn_position = position
	add_to_group("targets")
	var sphere := SphereMesh.new()
	sphere.radius = 0.72
	sphere.height = 1.44
	mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = sphere
	material = StandardMaterial3D.new()
	material.albedo_color = Color("f07848")
	material.emission_enabled = true
	material.emission = Color("a83c23")
	material.emission_energy_multiplier = 0.8
	mesh_instance.material_override = material
	add_child(mesh_instance)
	var shape := CollisionShape3D.new()
	var collision_sphere := SphereShape3D.new()
	collision_sphere.radius = 0.76
	shape.shape = collision_sphere
	add_child(shape)

func hit() -> void:
	if lit:
		return
	lit = true
	var sound_manager: Variant = get_tree().get_first_node_in_group("sound_manager")
	if sound_manager:
		sound_manager.play_3d("target", global_position, -5.0)
	material.albedo_color = Color("f4d35e")
	material.emission = Color("f0a818")
	await get_tree().create_timer(0.42).timeout
	position = spawn_position
	material.albedo_color = Color("f07848")
	material.emission = Color("a83c23")
	lit = false
