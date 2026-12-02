extends CanvasLayer

const MENU_SCENE := "res://Menu.tscn"
const ARENA_SCENE := "res://Main.tscn"

var camera: Camera3D
var overlay: Control
var fov_slider: HSlider
var fov_value: Label
var config := ConfigFile.new()
var fov := 90.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_unhandled_input(true)
	camera = get_viewport().get_camera_3d()
	config.load("user://settings.cfg")
	fov = clampf(float(config.get_value("video", "fov", 90.0)), 65.0, 120.0)
	if camera:
		camera.fov = fov
	_build_ui()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if get_tree().paused:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()

func _build_ui() -> void:
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	add_child(overlay)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.008, 0.016, 0.028, 0.78)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(shade)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -235.0
	panel.offset_right = 235.0
	panel.offset_top = -245.0
	panel.offset_bottom = 245.0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.045, 0.07, 0.98)
	panel_style.border_color = Color("277384")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 30
	panel_style.content_margin_right = 30
	panel_style.content_margin_top = 28
	panel_style.content_margin_bottom = 28
	panel.add_theme_stylebox_override("panel", panel_style)
	overlay.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	panel.add_child(layout)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color("eef7f7"))
	layout.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "VIDEO SETTINGS"
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color("66d6df"))
	layout.add_child(subtitle)
	var fov_row := HBoxContainer.new()
	fov_row.add_theme_constant_override("separation", 12)
	layout.add_child(fov_row)
	var fov_name := Label.new()
	fov_name.text = "Field of view"
	fov_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fov_name.add_theme_color_override("font_color", Color("cad7df"))
	fov_row.add_child(fov_name)
	fov_value = Label.new()
	fov_value.custom_minimum_size.x = 48
	fov_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fov_value.add_theme_color_override("font_color", Color("79e0e5"))
	fov_row.add_child(fov_value)
	fov_slider = HSlider.new()
	fov_slider.min_value = 65.0
	fov_slider.max_value = 120.0
	fov_slider.step = 1.0
	fov_slider.value = fov
	fov_slider.custom_minimum_size.y = 28
	fov_slider.value_changed.connect(_on_fov_changed)
	layout.add_child(fov_slider)
	var hint := Label.new()
	hint.text = "Wider view can help with fast movement."
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("8297a5"))
	layout.add_child(hint)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 8
	layout.add_child(spacer)
	var resume := _make_button("RESUME", true)
	resume.pressed.connect(_resume)
	layout.add_child(resume)
	var restart := _make_button("RESTART ARENA", false)
	restart.pressed.connect(_restart)
	layout.add_child(restart)
	var main_menu := _make_button("MAIN MENU", false)
	main_menu.pressed.connect(_main_menu)
	layout.add_child(main_menu)
	var footer := Label.new()
	footer.text = "ESC  RESUME"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color("66838e"))
	layout.add_child(footer)
	_update_fov_label()

func _make_button(caption: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 44
	button.add_theme_font_size_override("font_size", 14)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("166b78") if primary else Color(0.07, 0.12, 0.17, 0.9)
	normal.border_color = Color("43d6df") if primary else Color("49616e")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(4)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("228b98") if primary else Color("172d39")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_color_override("font_color", Color("f2fbfb"))
	return button

func _on_fov_changed(value: float) -> void:
	fov = value
	if camera:
		camera.fov = fov
	config.set_value("video", "fov", fov)
	config.save("user://settings.cfg")
	_update_fov_label()

func _update_fov_label() -> void:
	if fov_value:
		fov_value.text = "%d°" % roundi(fov)

func _pause() -> void:
	overlay.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if fov_slider:
		fov_slider.grab_focus()

func _resume() -> void:
	get_tree().paused = false
	overlay.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _restart() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(ARENA_SCENE)

func _main_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(MENU_SCENE)
