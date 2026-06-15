## Top-level game flow for Return to Honour.
##
## Title screen  ->  choose one of the six playable Turkic states  ->  the
## Bad Beginning campaign map. Each screen is a CanvasLayer this script builds,
## shows and frees in turn.
extends Node2D

const PLAYABLE_PATH := "res://data/playable.json"
const SCENARIO_PATH := "res://data/bad_beginning.json"
const FLAG_DIR := "res://assets/flags/"

const GOLD := Color("#d8b24a")
const INK := Color("#15110c")

var _playable: Array = []
var _scenario: Dictionary = {}
var _current_screen: CanvasLayer
var _map: MapView

func _ready() -> void:
	_playable = _load_json(PLAYABLE_PATH).get("nations", [])
	_scenario = _load_json(SCENARIO_PATH)
	if "--rth-test-map" in OS.get_cmdline_user_args():
		_start_campaign(_playable[0])
		return
	_show_title()

func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Cannot open " + path)
		return {}
	return JSON.parse_string(f.get_as_text())

func _swap_screen(screen: CanvasLayer) -> void:
	if _current_screen and is_instance_valid(_current_screen):
		_current_screen.queue_free()
	if _map and is_instance_valid(_map):
		_map.queue_free()
		_map = null
	_current_screen = screen
	add_child(screen)

# ---------------------------------------------------------------------------
# Title screen
# ---------------------------------------------------------------------------
func _show_title() -> void:
	var layer := CanvasLayer.new()
	layer.add_child(_full_rect_bg(INK))

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	center.add_child(vbox)

	var title := Label.new()
	title.text = "RETURN TO HONOUR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", GOLD)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "Lead the Turkic peoples from occupation to glory."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	vbox.add_child(sub)

	vbox.add_child(_spacer(20))

	var start := _menu_button("Begin")
	start.pressed.connect(_show_nation_select)
	vbox.add_child(start)

	_swap_screen(layer)

# ---------------------------------------------------------------------------
# Nation selection
# ---------------------------------------------------------------------------
func _show_nation_select() -> void:
	var layer := CanvasLayer.new()
	layer.add_child(_full_rect_bg(INK))

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 48)
	layer.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)

	var heading := Label.new()
	heading.text = "Choose your nation"
	heading.add_theme_font_size_override("font_size", 40)
	heading.add_theme_color_override("font_color", GOLD)
	root.add_child(heading)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(columns)

	# Left: list of nations. Right: objective for the highlighted nation.
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.custom_minimum_size = Vector2(320, 0)
	columns.add_child(list)

	var detail := RichTextLabel.new()
	detail.bbcode_enabled = true
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_font_size_override("normal_font_size", 20)
	detail.text = "[i]Select a nation to read its objective.[/i]"
	columns.add_child(detail)

	for nation in _playable:
		var btn := _menu_button(nation["name"])
		btn.mouse_entered.connect(func (): _show_objective(detail, nation))
		btn.focus_entered.connect(func (): _show_objective(detail, nation))
		btn.pressed.connect(func (): _start_campaign(nation))
		list.add_child(btn)

	var back := _menu_button("Back")
	back.pressed.connect(_show_title)
	list.add_child(back)

	_swap_screen(layer)

func _show_objective(detail: RichTextLabel, nation: Dictionary) -> void:
	var txt := "[b][font_size=28][color=#d8b24a]%s[/color][/font_size][/b]\n\n%s" % [
		nation["name"], nation["objective"]]
	detail.text = txt

# ---------------------------------------------------------------------------
# Launch campaign
# ---------------------------------------------------------------------------
func _start_campaign(player: Dictionary) -> void:
	var nations: Array = _scenario.get("nations", []).duplicate(true)
	# Give the player's matching nation entry their flag so clicking it shows it.
	for n in nations:
		if n["name"] == player["name"] and player.get("flag", "") != "":
			n["flag"] = player["flag"]

	if _current_screen and is_instance_valid(_current_screen):
		_current_screen.queue_free()
		_current_screen = null

	_map = MapView.new()
	_map.configure(_scenario["map"], nations, player)
	_map.change_nation_requested.connect(_show_nation_select)
	add_child(_map)

# ---------------------------------------------------------------------------
# Small UI helpers
# ---------------------------------------------------------------------------
func _full_rect_bg(color: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = color
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	return bg

func _spacer(h: int) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(0, h)
	return s

func _menu_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(280, 48)
	b.add_theme_font_size_override("font_size", 22)
	return b
