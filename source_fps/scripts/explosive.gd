extends RigidBody3D

const ParticleFX = preload("res://scripts/particle_fx.gd")

const BLAST_RADIUS := 9.0
const BLAST_FORCE := 48.0
const FirePatchScript = preload("res://scripts/fire_patch.gd")
var fuse := 2.4
var exploded := false
var shell_material: StandardMaterial3D
var leave_fire := false

func _ready() -> void:
	add_to_group("explosives")
	mass = 0.7
	linear_damp = 0.12
	angular_damp = 0.2
	continuous_cd = true
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	var mesh := MeshInstance3D.new()
	mesh.mesh = sphere
	shell_material = StandardMaterial3D.new()
	shell_material.albedo_color = Color("d97442")
	shell_material.emission_enabled = true
	shell_material.emission = Color("ff431c")
	shell_material.emission_energy_multiplier = 0.65
	mesh.material_override = shell_material
	add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.22
	collision.shape = shape
	add_child(collision)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff4b20")
	glow.light_energy = 0.8
	glow.omni_range = 3.0
	add_child(glow)

func _physics_process(delta: float) -> void:
	if exploded:
		return
	fuse -= delta
	shell_material.emission_energy_multiplier = 0.35 + (1.0 - clampf(fuse / 2.4, 0.0, 1.0)) * 2.8
	if fuse <= 0.0:
		_explode()

func _explode() -> void:
	if exploded:
		return
	exploded = true
	var blast_position := global_position
	var sound_manager: Variant = get_tree().get_first_node_in_group("sound_manager")
	if sound_manager:
		sound_manager.play_3d("blast", blast_position, 1.0)
		sound_manager.play_3d("flame", blast_position, -9.0)
	for prop: Variant in get_tree().get_nodes_in_group("physics_props"):
		var distance := blast_position.distance_to(prop.global_position)
		if distance < BLAST_RADIUS:
			prop.blast_push(blast_position, BLAST_FORCE * (1.0 - distance / BLAST_RADIUS))
	for target: Variant in get_tree().get_nodes_in_group("targets"):
		if blast_position.distance_to(target.global_position) < BLAST_RADIUS:
			target.hit()
	for enemy: Variant in get_tree().get_nodes_in_group("enemies"):
		var distance := blast_position.distance_to(enemy.global_position)
		if distance < BLAST_RADIUS:
			enemy.take_damage(roundi(100.0 * (1.0 - distance / BLAST_RADIUS)), blast_position, (enemy.global_position - blast_position).normalized())
	var player: Variant = get_tree().get_first_node_in_group("player")
	if player:
		var distance := blast_position.distance_to(player.global_position)
		if distance < BLAST_RADIUS:
			var push: Vector3 = (player.global_position - blast_position).normalized() + Vector3.UP * 0.45
			player.velocity += push * (BLAST_RADIUS - distance) * 1.35
	_spawn_blast_visual(blast_position)
	if leave_fire:
		_spawn_fire_patch(blast_position)
	queue_free()

func detonate_now() -> void:
	_explode()

func _spawn_fire_patch(at: Vector3) -> void:
	var parent: Node = get_tree().current_scene
	if parent == null:
		parent = get_tree().root
	var fire: Node3D = Node3D.new()
	fire.set_script(FirePatchScript)
	fire.position = at
	parent.add_child(fire)

func _spawn_blast_visual(at: Vector3) -> void:
	var effect_parent: Node = get_tree().current_scene
	if effect_parent == null:
		effect_parent = get_tree().root
	ParticleFX.burst(effect_parent, at, Color("ff762c"), 72, 0.72, Vector3.UP, 180.0, 2.2, 9.0, Vector3(0, -7.5, 0), 0.055, 0.16)
	ParticleFX.burst(effect_parent, at, Color("8b8580"), 32, 1.15, Vector3.UP, 180.0, 0.6, 2.4, Vector3(0, 1.1, 0), 0.16, 0.22)
	var flash := OmniLight3D.new()
	flash.light_color = Color("ff6b27")
	flash.light_energy = 10.0
	flash.omni_range = 12.0
	flash.light_cull_mask = 3
	effect_parent.add_child(flash)
	flash.global_position = at
	var light_tween := flash.create_tween()
	light_tween.tween_property(flash, "light_energy", 0.0, 0.42)
	light_tween.parallel().tween_property(flash, "omni_range", 1.0, 0.42)
	light_tween.tween_callback(flash.queue_free)
	var effect := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	effect.mesh = sphere
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.34, 0.08, 0.78)
	material.emission_enabled = true
	material.emission = Color("ff611e")
	material.emission_energy_multiplier = 3.0
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	effect.material_override = material
	effect_parent.add_child(effect)
	effect.global_position = at
	var tween := effect.create_tween()
	tween.set_parallel(true)
	tween.tween_property(effect, "scale", Vector3.ONE * 5.4, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color", Color(1.0, 0.34, 0.08, 0.0), 0.34)
	tween.tween_property(material, "emission_energy_multiplier", 0.0, 0.34)
	tween.chain().tween_callback(effect.queue_free)
