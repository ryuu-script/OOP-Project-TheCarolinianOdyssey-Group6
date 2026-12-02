class_name BuffBar
extends HBoxContainer
## A row of small buff/debuff icons for one fighter. Green = buff, red = debuff.
## It listens to the fighter's effects_changed signal, so it never needs polling.
## Hover an icon to read what it does.
##
## Effects with an icon_path (the cafeteria food) show that picture next to the text.

const BUFF_COLOR := Color(0.12, 0.45, 0.2)
const DEBUFF_COLOR := Color(0.6, 0.15, 0.15)

var _fighter: Character


func _init() -> void:
	add_theme_constant_override("separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func bind(fighter: Character) -> void:
	_fighter = fighter
	fighter.effects_changed.connect(_rebuild)
	_rebuild()


func _exit_tree() -> void:
	if _fighter != null and _fighter.effects_changed.is_connected(_rebuild):
		_fighter.effects_changed.disconnect(_rebuild)


func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for effect in _fighter.get_effects():
		add_child(_make_icon(effect))


func _make_icon(effect: StatusEffect) -> Control:
	var style := StyleBoxFlat.new()
	style.bg_color = BUFF_COLOR if effect.is_buff() else DEBUFF_COLOR
	style.set_corner_radius_all(4)
	style.content_margin_left = 5
	style.content_margin_right = 5
	style.content_margin_top = 1
	style.content_margin_bottom = 1

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.tooltip_text = effect.describe()

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	panel.add_child(row)

	if effect.icon_path != "" and ResourceLoader.exists(effect.icon_path):
		var picture := TextureRect.new()
		picture.texture = load(effect.icon_path)
		picture.custom_minimum_size = Vector2(18, 18)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(picture)

	var text := Label.new()
	text.text = "%s  %s" % [effect.short_text(), effect.duration_text()]
	text.add_theme_font_size_override("font_size", 11)
	row.add_child(text)
	return panel
