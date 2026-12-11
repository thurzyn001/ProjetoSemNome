class_name NowPlayingToast
extends PanelContainer
## Compact bottom-right cozy "Now Playing" mini-toast whose lifetime matches the progress bar 1:1.

const IN_SECONDS := 0.25
const HOLD_SECONDS := 5.5
const OUT_SECONDS := 0.35

enum State { HIDDEN, FADE_IN, HOLD, FADE_OUT }

var _note_label: Label
var _title_label: Label
var _mode_label: Label
var _bar_bg: ColorRect
var _bar_fill: ColorRect

var _state: State = State.HIDDEN
var _timer: float = 0.0
var _target_top: float = 0.0
var _target_bottom: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_build_visuals()

	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	modulate.a = 0.0
	visible = false

	AudioManager.track_started.connect(_on_track_started)
	AudioManager.music_pause_toggled.connect(_on_music_pause_toggled)
	if AudioManager.get_current_track_index() >= 0:
		call_deferred("show_track", AudioManager.get_current_track_name())


func _exit_tree() -> void:
	if AudioManager.track_started.is_connected(_on_track_started):
		AudioManager.track_started.disconnect(_on_track_started)
	if AudioManager.music_pause_toggled.is_connected(_on_music_pause_toggled):
		AudioManager.music_pause_toggled.disconnect(_on_music_pause_toggled)


func _process(delta: float) -> void:
	if _state == State.HIDDEN:
		return

	_timer += delta
	var full_bar_w := maxf(1.0, _bar_bg.size.x)

	match _state:
		State.FADE_IN:
			var t := clampf(_timer / IN_SECONDS, 0.0, 1.0)
			var ease_t := 1.0 - pow(1.0 - t, 3.0)
			modulate.a = ease_t
			var slide := (1.0 - ease_t) * 10.0
			offset_top = _target_top + slide
			offset_bottom = _target_bottom + slide
			_bar_fill.size.x = 0.0
			if t >= 1.0:
				_state = State.HOLD
				_timer = 0.0

		State.HOLD:
			var t := clampf(_timer / HOLD_SECONDS, 0.0, 1.0)
			modulate.a = 1.0
			offset_top = _target_top
			offset_bottom = _target_bottom
			_bar_fill.size.x = full_bar_w * t
			if t >= 1.0:
				_state = State.FADE_OUT
				_timer = 0.0

		State.FADE_OUT:
			var t := clampf(_timer / OUT_SECONDS, 0.0, 1.0)
			var ease_t := t * t
			modulate.a = 1.0 - ease_t
			var slide := ease_t * 8.0
			offset_top = _target_top + slide
			offset_bottom = _target_bottom + slide
			_bar_fill.size.x = full_bar_w
			if t >= 1.0:
				_state = State.HIDDEN
				visible = false


func _build_visuals() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.19, 0.13, 0.17, 0.94)
	sb.border_color = Color(0.84, 0.69, 0.56, 1.0)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(4)
	add_theme_stylebox_override("panel", sb)

	var outer := VBoxContainer.new()
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_theme_constant_override("separation", 2)
	add_child(outer)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	outer.add_child(row)

	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(13, 13)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_sb := StyleBoxFlat.new()
	badge_sb.bg_color = Color(1.0, 0.85, 0.45, 1.0)
	badge_sb.set_corner_radius_all(3)
	badge.add_theme_stylebox_override("panel", badge_sb)
	row.add_child(badge)

	_note_label = Label.new()
	_note_label.text = "♪"
	_note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_note_label.add_theme_font_size_override("font_size", 8)
	_note_label.add_theme_color_override("font_color", Color(0.22, 0.14, 0.18, 1.0))
	badge.add_child(_note_label)

	var text_col := VBoxContainer.new()
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_theme_constant_override("separation", 0)
	row.add_child(text_col)

	_mode_label = Label.new()
	_mode_label.text = "Tocando agora:"
	_mode_label.add_theme_font_size_override("font_size", 5)
	_mode_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.48, 1.0))
	text_col.add_child(_mode_label)

	_title_label = Label.new()
	_title_label.custom_minimum_size = Vector2(72, 0)
	_title_label.add_theme_font_size_override("font_size", 7)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.97, 0.90, 1.0))
	text_col.add_child(_title_label)

	_bar_bg = ColorRect.new()
	_bar_bg.custom_minimum_size = Vector2(88, 2)
	_bar_bg.color = Color(0.32, 0.23, 0.26, 1.0)
	_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(_bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.position = Vector2.ZERO
	_bar_fill.size = Vector2(0, 2)
	_bar_fill.color = Color(1.0, 0.85, 0.45, 1.0)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_bg.add_child(_bar_fill)


func _on_track_started(_track_index: int, track_title: String) -> void:
	show_track(track_title)


func _on_music_pause_toggled(_is_paused: bool) -> void:
	show_track(AudioManager.get_current_track_name())


func show_track(track_title: String) -> void:
	var paused := AudioManager.is_music_paused()
	_note_label.text = "||" if paused else "♪"
	if paused:
		_mode_label.text = "Em pausa:"
	elif AudioManager.is_channel_muted("music") or AudioManager.get_channel_volume("music") <= 0.001:
		_mode_label.text = "Tocando agora (mutado):"
	else:
		_mode_label.text = "Tocando agora:"
	_title_label.text = track_title

	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	_target_top = offset_top
	_target_bottom = offset_bottom

	visible = true
	modulate.a = 0.0
	offset_top = _target_top + 10.0
	offset_bottom = _target_bottom + 10.0
	_bar_fill.size.x = 0.0
	_timer = 0.0
	_state = State.FADE_IN
