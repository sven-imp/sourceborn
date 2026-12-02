extends Control

const MENU_SCENE := "res://Menu.tscn"
const BACKDROP_SHADER = preload("res://shaders/menu_backdrop.gdshader")

var emblem: TextureRect
var title: Label
var subtitle: Label
var status: Label
var progress: ProgressBar
var skip_hint: Label
var finished := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_intro()
	_play_sequence()

func _build_intro() -> void:
	var background := ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := ShaderMaterial.new()
	backdrop.shader = BACKDROP_SHADER
	background.material = backdrop
	add_child(background)
	var center := VBoxContainer.new()
	center.anchor_left = 0.5
	center.anchor_right = 0.5
	center.anchor_top = 0.5
	center.anchor_bottom = 0.5
	center.offset_left = -230
	center.offset_right = 230
	center.offset_top = -235
	center.offset_bottom = 235
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 10)
	add_child(center)
	emblem = TextureRect.new()
	emblem.texture = load("res://icon.svg")
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(176, 176)
	emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	emblem.modulate.a = 0.0
	center.add_child(emblem)
	title = Label.new()
	title.text = "SOURCEBORN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color("effafa"))
	title.modulate.a = 0.0
	center.add_child(title)
	subtitle = Label.new()
	subtitle.text = "GRAVITY / MOMENTUM / COMBAT"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color("69d7df"))
	subtitle.modulate.a = 0.0
	center.add_child(subtitle)
	var gap := Control.new()
	gap.custom_minimum_size.y = 22
	center.add_child(gap)
	status = Label.new()
	status.text = "INITIALIZING ARENA SYSTEMS"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 12)
	status.add_theme_color_override("font_color", Color("a9bbc4"))
	center.add_child(status)
	progress = ProgressBar.new()
	progress.min_value = 0
	progress.max_value = 100
	progress.value = 0
	progress.show_percentage = false
	progress.custom_minimum_size = Vector2(350, 7)
	progress.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var track := StyleBoxFlat.new()
	track.bg_color = Color("1a2933")
	track.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("36d5e0")
	fill.set_corner_radius_all(4)
	progress.add_theme_stylebox_override("background", track)
	progress.add_theme_stylebox_override("fill", fill)
	center.add_child(progress)
	skip_hint = Label.new()
	skip_hint.text = "PRESS ANY KEY OR CLICK TO SKIP"
	skip_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip_hint.position.y = -38
	skip_hint.add_theme_font_size_override("font_size", 12)
	skip_hint.add_theme_color_override("font_color", Color("78909d"))
	skip_hint.modulate.a = 0.0
	add_child(skip_hint)

func _play_sequence() -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(emblem, "modulate:a", 1.0, 0.75)
	tween.tween_property(title, "modulate:a", 1.0, 0.65).set_delay(0.25)
	tween.tween_property(subtitle, "modulate:a", 1.0, 0.55).set_delay(0.7)
	tween.tween_property(skip_hint, "modulate:a", 1.0, 0.35).set_delay(1.1)
	tween.tween_property(progress, "value", 100.0, 3.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(0.8).timeout
	if finished:
		return
	status.text = "GRAVITY ARRAY  //  ONLINE"
	await get_tree().create_timer(0.75).timeout
	if finished:
		return
	status.text = "MOVEMENT SIMULATION  //  READY"
	await get_tree().create_timer(0.75).timeout
	if finished:
		return
	status.text = "COMBAT RANGE  //  OPEN"
	await get_tree().create_timer(0.75).timeout
	if not finished:
		_open_menu()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_open_menu()
	elif event is InputEventMouseButton and event.pressed:
		_open_menu()

func _open_menu() -> void:
	if finished:
		return
	finished = true
	get_tree().change_scene_to_file(MENU_SCENE)
