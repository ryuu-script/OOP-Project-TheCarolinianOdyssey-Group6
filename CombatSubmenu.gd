@tool
class_name CombatSubmenu
extends Control
## Slides out when you confirm on the attack slot of the CombatSymbol.
## Every setting in the Inspector updates live:
##  - in the editor: tick "Preview Open" (Editor Preview group) to see the box
##  - while the game runs: change values in the Remote tab

signal option_chosen(slot: int, item: int)   # slot = wheel index, item = submenu index (-1 if that slot has no submenu)
signal opened
signal closed
signal item_selected(index: int)


# ---------------------------------------------------------------- Links
@export_group("Links")
@export var symbol: CombatSymbol            # drag your CombatSymbol node here
@export var attack_slot := 0                # symbol index that opens the menu


# ---------------------------------------------------------------- Items
@export_group("Items")
@export var items: Array[String] = ["Item 1", "Item 2", "Item 3"]:
	set(v):
		items = v
		_rebuild_labels()
## Text shown in front of the highlighted item.
@export var selected_marker := "> ":
	set(v):
		selected_marker = v
		_refresh()
## Text shown in front of the other items (spaces keep them lined up).
@export var idle_marker := "   ":
	set(v):
		idle_marker = v
		_refresh()
## Extra gap between items, in pixels.
@export_range(0, 64, 1, "or_greater") var item_spacing := 0:
	set(v):
		item_spacing = v
		_apply_style()
## Left / Center / Right text.
@export var text_alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT:
	set(v):
		text_alignment = v
		_apply_style()
## On: going down from the last item jumps to the first. Off: it stops.
@export var wrap_selection := true
## On: the menu reopens on the item you picked last time. Off: always item 1.
@export var remember_selection := false


# ---------------------------------------------------------------- Size / Position
@export_group("Size / Position (adjust here)")
@export_range(0.05, 1.0, 0.01) var width_percent := 0.325:
	set(v):
		width_percent = v
		_layout()
@export_range(0.05, 1.0, 0.01) var height_percent := 0.25:
	set(v):
		height_percent = v
		_layout()
## Gap between the box and the bottom of the screen.
@export_range(0.0, 400.0, 1.0, "or_greater") var bottom_margin := 40.0:
	set(v):
		bottom_margin = v
		_layout()
## Gap between the box and the right edge of the screen when it is open.
@export_range(0.0, 400.0, 1.0, "or_greater") var side_margin := 0.0:
	set(v):
		side_margin = v
		_layout()


# ---------------------------------------------------------------- Input
@export_group("Input")
@export var action_confirm := &"ui_accept"  # Enter
@export var action_up := &"ui_up"
@export var action_down := &"ui_down"
@export var back_key := KEY_SHIFT           # closes the menu without selecting
@export var input_enabled := true


# ---------------------------------------------------------------- Animation
@export_group("Animation")
@export_range(0.0, 2.0, 0.01, "suffix:s") var slide_time := 0.3
## Curve shape of the slide (Cubic = original).
@export var slide_transition: Tween.TransitionType = Tween.TRANS_CUBIC
## Which end of the slide is smooth (Out = original).
@export var slide_ease: Tween.EaseType = Tween.EASE_OUT


# ---------------------------------------------------------------- Box style
@export_group("Box Style")
@export var fill_color := Color(0.08, 0.08, 0.1, 0.95):   # INNER BOX color
	set(v):
		fill_color = v
		_apply_style()
@export var outline_color := Color(1, 1, 1, 1):           # OUTLINE color
	set(v):
		outline_color = v
		_apply_style()
@export_range(0, 20, 1, "or_greater") var outline_width := 4:
	set(v):
		outline_width = v
		_apply_style()
@export_range(0, 64, 1, "or_greater") var corner_radius := 6:
	set(v):
		corner_radius = v
		_apply_style()
## Space between the outline and the text.
@export_range(0, 64, 1, "or_greater") var padding := 16:
	set(v):
		padding = v
		_apply_style()
@export var shadow_color := Color(0, 0, 0, 0.5):
	set(v):
		shadow_color = v
		_apply_style()
## 0 = no shadow.
@export_range(0, 40, 1) var shadow_size := 0:
	set(v):
		shadow_size = v
		_apply_style()
@export var shadow_offset := Vector2(4, 4):
	set(v):
		shadow_offset = v
		_apply_style()


# ---------------------------------------------------------------- Text style
@export_group("Text Style")
@export var font: Font:                                   # drag a .ttf / .otf here
	set(v):
		font = v
		_apply_style()
@export_range(8, 128, 1, "or_greater") var font_size := 32:
	set(v):
		font_size = v
		_apply_style()
@export var text_color_selected := Color.WHITE:
	set(v):
		text_color_selected = v
		_refresh()
@export var text_color_idle := Color(1, 1, 1, 0.5):
	set(v):
		text_color_idle = v
		_refresh()
## Dark edge around the letters. 0 = off.
@export_range(0, 16, 1) var text_outline_size := 0:
	set(v):
		text_outline_size = v
		_apply_style()
@export var text_outline_color := Color.BLACK:
	set(v):
		text_outline_color = v
		_apply_style()


# ---------------------------------------------------------------- Highlight bar
@export_group("Selected Highlight")
## Draws a colored bar behind the selected item.
@export var show_highlight := false:
	set(v):
		show_highlight = v
		_refresh()
@export var highlight_color := Color(1, 1, 1, 0.15):
	set(v):
		highlight_color = v
		_apply_style()
@export_range(0, 32, 1) var highlight_corner_radius := 3:
	set(v):
		highlight_corner_radius = v
		_apply_style()


# ---------------------------------------------------------------- Sounds
@export_group("Sounds")
## Drag a sound file here (.wav / .ogg / .mp3). Plays when the selection moves.
@export var select_sound: AudioStream
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var select_volume_db := 0.0
## Small random pitch change so repeated presses don't sound robotic. 0 = off.
@export_range(0.0, 0.5, 0.01) var select_pitch_variation := 0.05
## Play the sound when moving up/down in this menu.
@export var sound_on_submenu := true
## Play the sound when the selector wheel turns.
@export var sound_on_wheel := true
## Play a sound when you pick an item in this menu.
@export var sound_on_confirm := true
## Optional different sound for picking an item. Empty = uses Select Sound.
@export var confirm_sound: AudioStream
## Play the confirm sound when you press Enter on the wheel
## (opening this menu, or picking another wheel slot).
@export var sound_on_wheel_confirm := true
## Play a sound when you back out of this menu (back key).
@export var sound_on_back := true
## Optional different sound for backing out. Empty = uses Select Sound.
@export var back_sound: AudioStream
## How many sounds can play on top of each other when pressing fast.
@export_range(1, 16, 1) var max_overlapping_sounds := 6


# ---------------------------------------------------------------- Pixel look
@export_group("Pixel Style")
## On: hard pixel edges on the box and text (no smoothing / blur).
@export var pixel_mode := true:
	set(v):
		pixel_mode = v
		_font_cache = null
		_apply_style()
## Only used when Corner Radius is above 0 and Pixel Mode is on.
## 1 = cut-off diagonal corner, higher = stair-step curve made of pixels.
@export_range(1, 8, 1) var pixel_corner_steps := 3:
	set(v):
		pixel_corner_steps = v
		_apply_style()


# ---------------------------------------------------------------- Editor preview
@export_group("Editor Preview")
## Shows the box slid open in the editor so you can see your changes.
## Only affects the editor, not the game.
@export var preview_open := false:
	set(v):
		preview_open = v
		_layout()


var panel: PanelContainer
var content: VBoxContainer
var is_open := false
var selected := 0

var _labels: Array[Label] = []
var _tween: Tween
var _box_style := StyleBoxFlat.new()
var _hl_style := StyleBoxFlat.new()
var _no_hl_style := StyleBoxEmpty.new()
var _font_cache: Font
var _font_cache_src: Font
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_next := 0


func _ready() -> void:
	if not Engine.is_editor_hint():
		if symbol == null:
			for n in get_parent().get_children():
				if n is CombatSymbol:
					symbol = n
					break
		if symbol == null:
			push_warning("CombatSubmenu: no CombatSymbol found, menu won't open")

		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

		for i in max_overlapping_sounds:
			var p := AudioStreamPlayer.new()
			add_child(p)
			_sfx_pool.append(p)
		if symbol:
			symbol.selection_changed.connect(_on_wheel_turned)

	# remove an old preview box (happens when the editor reloads the script)
	var old := get_node_or_null("SubmenuPanel")
	if old:
		remove_child(old)
		old.queue_free()

	panel = PanelContainer.new()
	panel.name = "SubmenuPanel"
	panel.add_theme_stylebox_override("panel", _box_style)
	add_child(panel)

	content = VBoxContainer.new()
	panel.add_child(content)

	_rebuild_labels()
	_apply_style()
	_layout()

	if not Engine.is_editor_hint():
		get_viewport().size_changed.connect(_layout)


# ---------------------------------------------------------------- building / styling

func _rebuild_labels() -> void:
	if content == null:
		return
	for lbl in _labels:
		lbl.queue_free()
	_labels.clear()
	for i in items.size():
		var lbl := Label.new()
		content.add_child(lbl)
		_labels.append(lbl)
	selected = clampi(selected, 0, maxi(items.size() - 1, 0))
	_apply_style()


func _apply_style() -> void:
	if panel == null:
		return
	# --- box ---
	_box_style.bg_color = fill_color            # inner box
	_box_style.border_color = outline_color     # outline
	_box_style.set_border_width_all(outline_width)
	_box_style.set_corner_radius_all(corner_radius)
	_box_style.anti_aliasing = not pixel_mode
	_box_style.corner_detail = pixel_corner_steps if pixel_mode else 8
	_box_style.set_content_margin_all(padding)
	_box_style.shadow_color = shadow_color
	_box_style.shadow_size = shadow_size
	_box_style.shadow_offset = shadow_offset

	# --- highlight bar ---
	_hl_style.bg_color = highlight_color
	_hl_style.set_corner_radius_all(highlight_corner_radius)
	_hl_style.anti_aliasing = not pixel_mode
	_hl_style.corner_detail = pixel_corner_steps if pixel_mode else 8
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if pixel_mode \
			else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	var use_font := _get_font()

	content.add_theme_constant_override("separation", item_spacing)

	# --- labels ---
	for lbl in _labels:
		lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL   # equal spacing
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.horizontal_alignment = text_alignment
		if use_font:
			lbl.add_theme_font_override("font", use_font)
		else:
			lbl.remove_theme_font_override("font")
		lbl.add_theme_font_size_override("font_size", font_size)
		lbl.add_theme_constant_override("outline_size", text_outline_size)
		lbl.add_theme_color_override("font_outline_color", text_outline_color)
	_refresh()


## In Pixel Mode, makes a copy of the font with smoothing turned off.
func _get_font() -> Font:
	var src: Font = font
	if not pixel_mode:
		return src
	if src == null:
		src = ThemeDB.fallback_font
	if _font_cache and _font_cache_src == src:
		return _font_cache
	_font_cache_src = src
	if src is FontFile:
		var f: FontFile = src.duplicate()
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.hinting = TextServer.HINTING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_font_cache = f
	else:
		_font_cache = src
	return _font_cache


func _layout() -> void:
	if panel == null or not is_inside_tree():
		return
	var vp := _vp_size()
	panel.size = Vector2(vp.x * width_percent, vp.y * height_percent).round()
	panel.position = Vector2(_target_x(), vp.y - panel.size.y - bottom_margin).round()


func _vp_size() -> Vector2:
	if Engine.is_editor_hint():   # in the editor, use the game window size
		return Vector2(
			ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height"))
	return get_viewport_rect().size


func _target_x() -> float:
	var vp := _vp_size()
	var showing := is_open or (Engine.is_editor_hint() and preview_open)
	return roundf(vp.x - panel.size.x - side_margin) if showing else vp.x


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not input_enabled:
		return

	if is_open:
		if event.is_action_pressed(action_up):
			_move(-1)
		elif event.is_action_pressed(action_down):
			_move(1)
		elif event.is_action_pressed(action_confirm):
			if sound_on_confirm:
				_play_sound(confirm_sound)
			item_selected.emit(selected)
			option_chosen.emit(attack_slot, selected)   # submenu item picked
			close()
		elif event is InputEventKey and event.pressed and not event.echo \
				and event.keycode == back_key:
			if sound_on_back:
				_play_sound(back_sound)
			close()
		else:
			return
		get_viewport().set_input_as_handled()

	elif event.is_action_pressed(action_confirm):
		if symbol == null or not symbol.visible:
			return
		if sound_on_wheel_confirm:
			_play_sound(confirm_sound)
		if symbol.index == attack_slot:
			open()
		else:
			option_chosen.emit(symbol.index, -1)        # other wheel slot picked
		get_viewport().set_input_as_handled()


func _move(dir: int) -> void:
	if items.is_empty():
		return
	var before := selected
	if wrap_selection:
		selected = posmod(selected + dir, items.size())
	else:
		selected = clampi(selected + dir, 0, items.size() - 1)
	_refresh()
	if selected != before and sound_on_submenu:
		_play_select()


func _on_wheel_turned(_index: int) -> void:
	if sound_on_wheel:
		_play_select()


func _play_select() -> void:
	_play_sound(select_sound)


## Plays on the next free player, so quick presses overlap instead of cutting off.
func _play_sound(stream: AudioStream) -> void:
	if stream == null:
		stream = select_sound
	if stream == null or _sfx_pool.is_empty():
		return
	var p := _sfx_pool[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_pool.size()
	p.stream = stream
	p.volume_db = select_volume_db
	p.pitch_scale = 1.0 + randf_range(-select_pitch_variation, select_pitch_variation)
	p.play()


func _refresh() -> void:
	for i in _labels.size():
		if i >= items.size():
			break
		var is_sel := i == selected
		_labels[i].text = (selected_marker if is_sel else idle_marker) + items[i]
		_labels[i].modulate = text_color_selected if is_sel else text_color_idle
		var bar: StyleBox = _no_hl_style
		if is_sel and show_highlight:
			bar = _hl_style
		_labels[i].add_theme_stylebox_override("normal", bar)


# ---------------------------------------------------------------- open / close

func open() -> void:
	is_open = true
	if not remember_selection:
		selected = 0
	_refresh()
	if symbol:
		symbol.input_enabled = false   # lock the wheel
	_slide()
	opened.emit()


func close() -> void:
	is_open = false
	if symbol:
		symbol.input_enabled = true    # wheel is back
	_slide()
	closed.emit()


func _slide() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(panel, "position:x", _target_x(), slide_time) \
		.set_trans(slide_transition).set_ease(slide_ease)
