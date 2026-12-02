extends Control

const ARENA_SCENE := "res://Main.tscn"
const BACKDROP_SHADER = preload("res://shaders/menu_backdrop.gdshader")

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_screen()

func _build_screen() -> void:
	var background := ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader_material := ShaderMaterial.new()
	shader_material.shader = BACKDROP_SHADER
	background.material = shader_material
	add_child(background)

	var accent := ColorRect.new()
	accent.anchor_left = 0.0
	accent.anchor_right = 1.0
	accent.anchor_top = 0.0
	accent.anchor_bottom = 0.0
	accent.offset_top = 0.0
	accent.offset_bottom = 4.0
	var accent_style := StyleBoxFlat.new()
	accent.color = Color("36d5e0")
	add_child(accent)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -245.0
	panel.offset_right = 245.0
	panel.offset_top = -258.0
	panel.offset_bottom = 258.0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.045, 0.07, 0.91)
	panel_style.border_color = Color("277384")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 34
	panel_style.content_margin_right = 34
	panel_style.content_margin_top = 30
	panel_style.content_margin_bottom = 28
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 15)
	panel.add_child(layout)
	var eyebrow := Label.new()
	eyebrow.text = "MOVEMENT / COMBAT TEST RANGE"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 14)
	eyebrow.add_theme_color_override("font_color", Color("66d6df"))
	layout.add_child(eyebrow)
	var title := Label.new()
	title.text = "SOURCEBORN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color("eef7f7"))
	layout.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Keep your momentum. Make the arena yours."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", Color("a9bac7"))
	layout.add_child(subtitle)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 14
	layout.add_child(spacer)
	var start := _make_button("ENTER THE ARENA", true)
	start.pressed.connect(_start_game)
	layout.add_child(start)
	var quit := _make_button("QUIT", false)
	quit.pressed.connect(get_tree().quit)
	layout.add_child(quit)
	var divider := ColorRect.new()
	divider.color = Color("31515c")
	divider.custom_minimum_size.y = 1
	layout.add_child(divider)
	var controls := Label.new()
	controls.text = "WASD  MOVE     CTRL  CROUCH / JUMP     SPACE  HOP / LIFT\nSHIFT  SPRINT     LMB  FIRE     Q  GRAVITY GUN     G  EXPLOSIVE"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 13)
	controls.add_theme_color_override("font_color", Color("b6c6d0"))
	controls.add_theme_constant_override("line_spacing", 6)
	layout.add_child(controls)
	var version := Label.new()
	version.text = "SOURCEBORN  //  BUILD 01"
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.add_theme_font_size_override("font_size", 11)
	version.add_theme_color_override("font_color", Color("66838e"))
	layout.add_child(version)

func _make_button(caption: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_size_override("font_size", 16)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("166b78") if primary else Color(0.07, 0.12, 0.17, 0.8)
	normal.border_color = Color("43d6df") if primary else Color("49616e")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(4)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("228b98") if primary else Color("172d39")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_color_override("font_color", Color("f2fbfb"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	return button

func _start_game() -> void:
	get_tree().change_scene_to_file(ARENA_SCENE)
