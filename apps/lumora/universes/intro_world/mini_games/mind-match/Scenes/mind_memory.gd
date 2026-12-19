extends Control
## Mind Match memory card mini-game with responsive portrait layout and overworld return flow.

const CARD_BACK_PATH: String = "res://universes/intro_world/mini_games/mind-match/Assets/cards/card_back.png"
const BACKGROUND_PATH: String = "res://universes/intro_world/mini_games/mind-match/Assets/background/game background.jpeg"
const CARDS_DIR: String = "res://universes/intro_world/mini_games/mind-match/Assets/cards/"

const PAIR_IMAGES: Array[String] = [
	"card_01_star.png",
	"card_03_heart.png",
	"card_05_clover.png",
	"card_07_gamepad.png",
	"card_09_sleepy_cat.png",
	"card_11_coffee.png",
	"card_13_book.png",
	"card_15_treasure_chest.png",
	"card_17_lantern.png",
	"card_19_crystal.png",
]

@export var return_scene: String = "overworld"
@export var return_spawn_tag: StringName = &"mind_match_return"
@export var completion_return_delay: float = 2.0
@export var activity_id: StringName = &"mind_match"

var _cards: Array[Dictionary] = []
var _card_textures: Array[Texture2D] = []
var _buttons: Array[Button] = []
var _matched: Array[bool] = []

var _first_card: int = -1
var _second_card: int = -1
var _matched_pairs: int = 0
var _moves: int = 0
var _locked: bool = false
var _completed: bool = false
var _returning: bool = false

var _back_texture: Texture2D
var _matched_style: StyleBoxFlat

var _info_label: Label
var _score_label: Label
var _completion_overlay: ColorRect


func _ready() -> void:
	randomize()
	create_game()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_return_to_overworld()
		get_viewport().set_input_as_handled()


func create_game() -> void:
	_back_texture = load(CARD_BACK_PATH) as Texture2D
	if _back_texture == null:
		push_error("Mind Match: Card back image not found at '%s'." % CARD_BACK_PATH)
		return

	_card_textures.clear()
	for image_name: String in PAIR_IMAGES:
		var tex: Texture2D = load(CARDS_DIR + image_name) as Texture2D
		if tex == null:
			push_error("Mind Match: Card texture not found: '%s'." % (CARDS_DIR + image_name))
			return
		_card_textures.append(tex)

	_build_background()
	_build_ui()
	_build_completion_overlay()
	update_score()


func _build_background() -> void:
	var bg := TextureRect.new()
	bg.name = "Background"
	bg.texture = load(BACKGROUND_PATH) as Texture2D
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)

	var scrim := ColorRect.new()
	scrim.name = "BackdropScrim"
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.08, 0.05, 0.16, 0.42)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	var stars_layer := Control.new()
	stars_layer.name = "StarsLayer"
	stars_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stars_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stars_layer)

	for i: int in 30:
		var star := Label.new()
		star.text = "✦"
		star.anchor_left = randf_range(0.03, 0.94)
		star.anchor_top = randf_range(0.03, 0.94)
		star.anchor_right = star.anchor_left
		star.anchor_bottom = star.anchor_top
		star.add_theme_font_size_override("font_size", 18)
		star.add_theme_color_override("font_color", Color("#9B84E8", 0.55))
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars_layer.add_child(star)


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.name = "MainMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 38)
	margin.add_theme_constant_override("margin_bottom", 32)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.name = "Layout"
	root_vbox.add_theme_constant_override("separation", 12)
	margin.add_child(root_vbox)

	var top_bar := HBoxContainer.new()
	top_bar.name = "TopBar"
	root_vbox.add_child(top_bar)

	var back_btn := Button.new()
	back_btn.name = "BackButton"
	back_btn.text = "← Overworld"
	back_btn.custom_minimum_size = Vector2(148, 44)
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back_btn.add_theme_font_size_override("font_size", 16)
	back_btn.add_theme_color_override("font_color", Color("#FFE19A"))
	back_btn.add_theme_color_override("font_hover_color", Color("#FFF3CC"))
	back_btn.add_theme_color_override("font_pressed_color", Color("#FFFFFF"))
	back_btn.add_theme_stylebox_override("normal", _make_card_style(Color("#30245D", 0.92), Color("#C49BFF"), 2, 12))
	back_btn.add_theme_stylebox_override("hover", _make_card_style(Color("#59418C", 0.95), Color("#FFE19A"), 2, 12))
	back_btn.add_theme_stylebox_override("pressed", _make_card_style(Color("#7957A8"), Color("#FFE19A"), 2, 12))
	back_btn.pressed.connect(_return_to_overworld)
	top_bar.add_child(back_btn)

	var title := Label.new()
	title.name = "TitleLabel"
	title.text = "✦ LUMORA - MIND MATCH ✦"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#FFE19A"))
	root_vbox.add_child(title)

	_info_label = Label.new()
	_info_label.name = "InfoLabel"
	_info_label.text = "Find all %d magical matching pairs!" % PAIR_IMAGES.size()
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.add_theme_font_size_override("font_size", 19)
	_info_label.add_theme_color_override("font_color", Color("#E4D9FF"))
	root_vbox.add_child(_info_label)

	_score_label = Label.new()
	_score_label.name = "ScoreLabel"
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_label.add_theme_font_size_override("font_size", 18)
	_score_label.add_theme_color_override("font_color", Color("#FFE19A"))
	root_vbox.add_child(_score_label)

	_cards.clear()
	for i: int in PAIR_IMAGES.size():
		for _copy: int in 2:
			_cards.append({"id": i, "texture": _card_textures[i]})
	_cards.shuffle()

	var grid_center := CenterContainer.new()
	grid_center.name = "GridCenter"
	grid_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(grid_center)

	var grid := GridContainer.new()
	grid.name = "CardGrid"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid_center.add_child(grid)

	var normal_style: StyleBoxFlat = _make_card_style(Color("#30245D"), Color("#C49BFF"), 3, 16, 5, Color("#8060CC"), 8)
	var hover_style: StyleBoxFlat = _make_card_style(Color("#59418C"), Color("#FFE19A"), 3, 16, 4, Color("#8060CC"), 8)
	var pressed_style: StyleBoxFlat = _make_card_style(Color("#7957A8"), Color("#FFE19A"), 3, 16, 2, Color("#8060CC"), 8)
	_matched_style = _make_card_style(Color("#244F53"), Color("#8CFFD0"), 3, 16, 4, Color("#49B69A"), 8)

	_matched.clear()
	_buttons.clear()
	for i: int in _cards.size():
		_matched.append(false)

		var card := Button.new()
		card.text = ""
		card.icon = _back_texture
		card.expand_icon = true
		card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		card.custom_minimum_size = Vector2(144, 168)
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

		card.add_theme_stylebox_override("normal", normal_style)
		card.add_theme_stylebox_override("hover", hover_style)
		card.add_theme_stylebox_override("pressed", pressed_style)
		card.add_theme_stylebox_override("disabled", _matched_style)

		grid.add_child(card)
		_buttons.append(card)
		card.pressed.connect(_on_card_pressed.bind(i))


func _build_completion_overlay() -> void:
	_completion_overlay = ColorRect.new()
	_completion_overlay.name = "CompletionOverlay"
	_completion_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_completion_overlay.color = Color(0.05, 0.03, 0.12, 0.68)
	_completion_overlay.visible = false
	add_child(_completion_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_completion_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 0)
	panel.add_theme_stylebox_override("panel", _make_card_style(Color("#241B4B", 0.98), Color("#FFE19A"), 3, 22, 10, Color("#000000", 0.45), 28))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var win_title := Label.new()
	win_title.text = "✦ Puzzle Completed! ✦"
	win_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_title.add_theme_font_size_override("font_size", 28)
	win_title.add_theme_color_override("font_color", Color("#FFE19A"))
	vbox.add_child(win_title)

	var win_desc := Label.new()
	win_desc.text = "All %d pairs matched! Returning to the Overworld..." % PAIR_IMAGES.size()
	win_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	win_desc.add_theme_font_size_override("font_size", 18)
	win_desc.add_theme_color_override("font_color", Color("#E4D9FF"))
	vbox.add_child(win_desc)

	var btn_center := CenterContainer.new()
	vbox.add_child(btn_center)

	var return_btn := Button.new()
	return_btn.text = "Return to Overworld"
	return_btn.custom_minimum_size = Vector2(260, 52)
	return_btn.focus_mode = Control.FOCUS_NONE
	return_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return_btn.add_theme_font_size_override("font_size", 18)
	return_btn.add_theme_color_override("font_color", Color("#241B4B"))
	return_btn.add_theme_color_override("font_hover_color", Color("#241B4B"))
	return_btn.add_theme_color_override("font_pressed_color", Color("#241B4B"))
	return_btn.add_theme_stylebox_override("normal", _make_card_style(Color("#FFE19A"), Color("#FFF3CC"), 2, 14))
	return_btn.add_theme_stylebox_override("hover", _make_card_style(Color("#FFF0C2"), Color("#FFFFFF"), 2, 14))
	return_btn.add_theme_stylebox_override("pressed", _make_card_style(Color("#E6C473"), Color("#FFE19A"), 2, 14))
	return_btn.pressed.connect(_return_to_overworld)
	btn_center.add_child(return_btn)


func _on_card_pressed(index: int) -> void:
	if _locked or _completed or _returning or _matched[index]:
		return
	if index == _first_card:
		return

	_buttons[index].icon = _cards[index]["texture"] as Texture2D

	if _first_card == -1:
		_first_card = index
		return

	_second_card = index
	_moves += 1

	if _cards[_first_card]["id"] == _cards[_second_card]["id"]:
		_matched[_first_card] = true
		_matched[_second_card] = true
		_matched_pairs += 1

		for idx: int in [_first_card, _second_card]:
			_buttons[idx].add_theme_stylebox_override("normal", _matched_style)
			_buttons[idx].add_theme_stylebox_override("hover", _matched_style)
			_buttons[idx].add_theme_stylebox_override("pressed", _matched_style)
			_buttons[idx].mouse_default_cursor_shape = Control.CURSOR_ARROW

		_first_card = -1
		_second_card = -1
		update_score()

		if _matched_pairs == PAIR_IMAGES.size():
			_on_game_completed()
		else:
			_info_label.text = "Amazing! Correct Match!"
	else:
		update_score()
		_locked = true
		_info_label.text = "Not a match! Try again."

		await get_tree().create_timer(0.85).timeout
		if not is_inside_tree() or _returning:
			return

		_buttons[_first_card].icon = _back_texture
		_buttons[_second_card].icon = _back_texture
		_first_card = -1
		_second_card = -1
		_locked = false


func _on_game_completed() -> void:
	if _completed:
		return
	_completed = true
	_locked = true
	_info_label.text = "✦ Congratulations! Puzzle Completed! ✦"

	var game_state: Node = get_node_or_null("/root/GameStateManager")
	if game_state != null:
		if game_state.has_method(&"mark_activity_completed"):
			game_state.call(&"mark_activity_completed", activity_id)
		if game_state.has_method(&"set_flag"):
			game_state.call(&"set_flag", &"mind_match_completed", true)

	if _completion_overlay != null:
		_completion_overlay.visible = true

	if completion_return_delay > 0.0:
		await get_tree().create_timer(completion_return_delay).timeout
	if is_inside_tree() and not _returning:
		_return_to_overworld()


func _return_to_overworld() -> void:
	if _returning:
		return

	var scene_mgr: Node = get_node_or_null("/root/SceneManager")
	if scene_mgr != null and scene_mgr.has_method(&"is_transitioning") and bool(scene_mgr.call(&"is_transitioning")):
		if not _completed:
			return
		await scene_mgr.scene_changed
		if not is_inside_tree() or _returning:
			return

	_returning = true
	_locked = true

	if _completed:
		var hud_mgr: Node = get_node_or_null("/root/HudManager")
		if hud_mgr != null and hud_mgr.has_method(&"show_toast"):
			hud_mgr.call(&"show_toast", "Mind Match completed!", 2.5)

	if scene_mgr != null and scene_mgr.has_method(&"change_scene"):
		scene_mgr.call(&"change_scene", return_scene, return_spawn_tag)


func _make_card_style(
	bg_color: Color,
	border_color: Color,
	border_width: int = 3,
	corner_radius: int = 16,
	shadow_size: int = 0,
	shadow_color: Color = Color(0, 0, 0, 0.35),
	padding: int = 10
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(corner_radius)
	style.set_content_margin_all(padding)
	if shadow_size > 0:
		style.shadow_color = shadow_color
		style.shadow_size = shadow_size
	return style


func update_score() -> void:
	_score_label.text = "Pairs Matched: %d / %d  •  Moves: %d" % [_matched_pairs, PAIR_IMAGES.size(), _moves]
