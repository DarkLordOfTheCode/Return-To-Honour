## The interactive scenario map for a single campaign.
##
## Configured by [GameRoot] with a scenario map, the scenario's nation palette,
## and the player's chosen nation. Pan with right-drag, zoom with the wheel,
## left-click to identify the nation under the cursor. A top banner shows the
## player's nation and current objective.
##
## Nation identification is by pixel-colour lookup against the palette — see the
## limitation note in data/bad_beginning.json (puppets / SSRs share colours).
class_name MapView
extends Node2D

signal change_nation_requested

const FLAG_DIR := "res://assets/flags/"
const MATCH_TOLERANCE := 70.0

var _map_path: String
var _nations: Array = []
var _player_name: String
var _player_objective: String
var _player_flag: String

var _map_image: Image
var _camera: Camera2D
var _panning := false
var _marker: Node2D
var _info_label: RichTextLabel
var _flag_rect: TextureRect

## Called by GameRoot before the node enters the tree.
func configure(map_path: String, nations: Array, player: Dictionary) -> void:
	_map_path = map_path
	_nations = nations
	for n in _nations:
		n["_color"] = Color(n["color"])
	_player_name = player.get("name", "")
	_player_objective = player.get("objective", "")
	_player_flag = player.get("flag", "")

func _ready() -> void:
	# Build the texture from the raw image at runtime instead of using the
	# imported resource. The imported CompressedTexture2D renders black on the
	# Raspberry Pi's V3D GPU (mipmap/compression issue); a plain ImageTexture
	# with no mipmaps uploads correctly. It also gives us the image for picking.
	_map_image = Image.load_from_file(ProjectSettings.globalize_path(_map_path))
	var tex := ImageTexture.create_from_image(_map_image)
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = false
	add_child(sprite)

	_build_camera(tex.get_size())
	_build_marker()
	_build_hud()
	_set_panel(null, Color.BLACK)

func _build_camera(map_size: Vector2) -> void:
	_camera = Camera2D.new()
	# Frame Eurasia (right-of-centre) where the Turkic states sit.
	_camera.position = Vector2(map_size.x * 0.66, map_size.y * 0.36)
	var vp := get_viewport().get_visible_rect().size
	var fit := minf(vp.x / (map_size.x * 0.40), vp.y / (map_size.y * 0.45))
	_camera.zoom = Vector2(fit, fit)
	add_child(_camera)
	_camera.make_current()

func _build_marker() -> void:
	_marker = Node2D.new()
	_marker.z_index = 50
	_marker.visible = false
	add_child(_marker)
	_marker.draw.connect(func ():
		_marker.draw_circle(Vector2.ZERO, 14, Color(1, 1, 1, 0.95), false, 4.0)
		_marker.draw_circle(Vector2.ZERO, 3, Color(1, 1, 1, 0.95))
	)

# ---------------------------------------------------------------------------
# HUD
# ---------------------------------------------------------------------------
func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	# Top banner: who you are + your objective.
	var banner := PanelContainer.new()
	banner.anchor_right = 1.0
	banner.offset_left = 12
	banner.offset_right = -12
	banner.offset_top = 10
	layer.add_child(banner)
	var bmargin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		bmargin.add_theme_constant_override("margin_" + side, 12)
	banner.add_child(bmargin)
	var banner_label := RichTextLabel.new()
	banner_label.bbcode_enabled = true
	banner_label.fit_content = true
	banner_label.text = "[b][color=#d8b24a]Return to Honour[/color][/b]   —   Playing as [b]%s[/b]\n[color=#cccccc]%s[/color]" % [
		_player_name, _player_objective]
	bmargin.add_child(banner_label)

	# Bottom hint.
	var hint := Label.new()
	hint.text = "Left-click: identify nation    Right-drag: pan    Wheel: zoom"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 16
	hint.offset_top = -28
	hint.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1))
	layer.add_child(hint)

	# "Change nation" button, bottom-right.
	var back := Button.new()
	back.text = "Change nation"
	back.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	back.offset_left = -150
	back.offset_top = -40
	back.offset_right = -12
	back.offset_bottom = -10
	back.pressed.connect(func (): change_nation_requested.emit())
	layer.add_child(back)

	# Side panel for the clicked nation.
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -320
	panel.offset_right = -16
	panel.offset_top = 110
	layer.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	_flag_rect = TextureRect.new()
	_flag_rect.custom_minimum_size = Vector2(288, 144)
	_flag_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_flag_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(_flag_rect)

	_info_label = RichTextLabel.new()
	_info_label.bbcode_enabled = true
	_info_label.fit_content = true
	_info_label.custom_minimum_size = Vector2(288, 0)
	vbox.add_child(_info_label)

func _set_panel(nation, sampled: Color) -> void:
	if nation == null:
		_info_label.text = "[b]No nation selected[/b]\n\nClick a coloured territory."
		_flag_rect.texture = null
		return
	var txt := "[b][font_size=20]%s[/font_size][/b]" % nation["name"]
	if nation["name"] == _player_name:
		txt += "   [color=#d8b24a](you)[/color]"
	txt += "\n[color=#666666]matched colour %s[/color]" % nation["color"]
	_info_label.text = txt
	_flag_rect.texture = _load_flag(nation.get("flag", ""))

func _load_flag(filename: String) -> Texture2D:
	if filename == "":
		return null
	var path := FLAG_DIR + filename
	return load(path) if ResourceLoader.exists(path) else null

# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed: _pick()
			MOUSE_BUTTON_RIGHT:
				_panning = event.pressed
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed: _zoom(1.1)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed: _zoom(1.0 / 1.1)
	elif event is InputEventMouseMotion and _panning:
		_camera.position -= event.relative / _camera.zoom

func _zoom(factor: float) -> void:
	var z := clampf(_camera.zoom.x * factor, 0.08, 4.0)
	_camera.zoom = Vector2(z, z)

func _pick() -> void:
	var world := _camera.get_global_mouse_position()
	var ix := int(world.x)
	var iy := int(world.y)
	if ix < 0 or iy < 0 or ix >= _map_image.get_width() or iy >= _map_image.get_height():
		_set_panel(null, Color.BLACK)
		_marker.visible = false
		return
	var sampled := _map_image.get_pixel(ix, iy)
	_marker.position = world
	_marker.visible = true
	_marker.queue_redraw()

	var best = null
	var best_dist := MATCH_TOLERANCE
	for n in _nations:
		var d := _color_dist(sampled, n["_color"])
		if d < best_dist:
			best_dist = d
			best = n
	_set_panel(best, sampled)

func _color_dist(a: Color, b: Color) -> float:
	var dr := (a.r - b.r) * 255.0
	var dg := (a.g - b.g) * 255.0
	var db := (a.b - b.b) * 255.0
	return sqrt(dr * dr + dg * dg + db * db)
