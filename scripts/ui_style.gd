## The look of every screen: fonts, colours, panels, buttons, chips and bars (matches the web game).
class_name UIS

const PANEL := Color(0.05, 0.1, 0.075, 0.86)
const PANEL_SOLID := Color(0.06, 0.12, 0.09, 0.97)
const CARD := Color(0.09, 0.17, 0.12, 0.92)
const EDGE := Color(1, 1, 1, 0.1)
const LIME := Color("b8f24c")
const GOLD := Color("ffc83a")
const ORANGE := Color("ffa23a")
const TEXT := Color("eef5e8")
const MUTED := Color(0.72, 0.8, 0.72)
const DARK_TEXT := Color("16240c")

static var _body: FontFile
static var _title: FontFile
static var _theme: Theme

static func body_font() -> FontFile:
	if _body == null:
		var emoji: FontFile = load("res://assets/fonts/emoji.woff2")
		_body = load("res://assets/fonts/nunito900.woff2")
		_body.fallbacks = [emoji]
		_title = load("res://assets/fonts/bungee.woff2")
		_title.fallbacks = [_body, emoji]
	return _body

static func title_font() -> FontFile:
	body_font()
	return _title

static func theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font = body_font()
		_theme.default_font_size = 17
		_theme.set_color("font_color", "Label", TEXT)
		_theme.set_stylebox("panel", "PanelContainer", box(PANEL, EDGE, 1, 18))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.12)
		sb.set_corner_radius_all(4)
		_theme.set_stylebox("scroll", "VScrollBar", sb)
		var gb := StyleBoxFlat.new()
		gb.bg_color = Color(1, 1, 1, 0.35)
		gb.set_corner_radius_all(4)
		_theme.set_stylebox("grabber", "VScrollBar", gb)
		_theme.set_stylebox("grabber_highlight", "VScrollBar", gb)
		_theme.set_stylebox("grabber_pressed", "VScrollBar", gb)
	return _theme

static func box(bg: Color, edge: Color = Color(0, 0, 0, 0), bw := 0, radius := 14, pad := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad + 2
	sb.content_margin_right = pad + 2
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	sb.anti_aliasing = true
	return sb

static func glow(bg: Color, edge: Color, bw := 2, radius := 16, pad := 10) -> StyleBoxFlat:
	var sb := box(bg, edge, bw, radius, pad)
	sb.shadow_color = Color(edge.r, edge.g, edge.b, 0.35)
	sb.shadow_size = 8
	return sb

static func label(t: String, size := 17, col := TEXT, title := false) -> Label:
	var l := Label.new()
	l.text = t
	if title:
		l.add_theme_font_override("font", title_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## A small heading like "1  Pick a creature" or "SKIN".
static func heading(t: String, col := ORANGE, size := 15) -> Label:
	var l := label(t.to_upper(), size, col)
	l.add_theme_constant_override("shadow_offset_y", 0)
	return l

## kind: primary (lime), dark (glass), gold, or a colour of your own.
## A chunky game button: a coloured face sitting on a darker lip, which sinks when pressed.
static func lip(face: Color, lipc: Color, edge: Color, radius := 16, lip_h := 5, pressed := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = face
	sb.border_color = lipc
	sb.set_border_width_all(0)
	sb.border_width_bottom = 1 if pressed else lip_h
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8 + (lip_h - 1 if pressed else 0)
	sb.content_margin_bottom = 8
	sb.anti_aliasing = true
	sb.expand_margin_top = 0
	# a thin highlight round the top edge
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 0 if pressed else 6
	sb.shadow_offset = Vector2(0, 3)
	return sb

static func button(t: String, kind = "dark", size := 17) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	var bg: Color
	var fg := TEXT
	var edge := Color(1, 1, 1, 0.14)
	if kind is Color:
		bg = kind
		fg = DARK_TEXT
	elif kind == "primary":
		bg = LIME
		fg = DARK_TEXT
	elif kind == "gold":
		bg = GOLD
		fg = DARK_TEXT
	else:
		bg = Color(0.13, 0.24, 0.17, 0.96)
	var lipc := bg.darkened(0.45) if fg == DARK_TEXT else Color(0.03, 0.07, 0.05, 0.95)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.45))
	b.add_theme_stylebox_override("normal", lip(bg, lipc, edge, 16, 5))
	b.add_theme_stylebox_override("hover", lip(bg.lightened(0.06), lipc, edge, 16, 5))
	b.add_theme_stylebox_override("pressed", lip(bg.darkened(0.06), lipc, edge, 16, 5, true))
	b.add_theme_stylebox_override("disabled", lip(bg.darkened(0.35), lipc.darkened(0.2), edge, 16, 5))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

## A rounded tag, like a skill chip under the creature's name.
static func chip(t: String, col := GOLD) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(col.r, col.g, col.b, 0.14), Color(col.r, col.g, col.b, 0.75), 1, 12, 4))
	var l := label(t, 13, TEXT)
	l.add_theme_constant_override("shadow_offset_y", 0)
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func bar(value: float, col := LIME, h := 8.0) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, h)
	pb.value = value
	pb.add_theme_stylebox_override("background", box(Color(1, 1, 1, 0.1), Color(0, 0, 0, 0), 0, int(h / 2), 0))
	pb.add_theme_stylebox_override("fill", box(col, Color(0, 0, 0, 0), 0, int(h / 2), 0))
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pb

static func panel(bg := PANEL, radius := 18, pad := 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", glass(bg, radius, pad))
	return p

## Premium glass: deep green, a fine light rim, and a soft shadow under it.
static func glass(bg := PANEL, radius := 22, pad := 14) -> StyleBoxFlat:
	var sb := box(Color(bg.r * 0.9, bg.g * 0.95, bg.b * 0.92, maxf(bg.a, 0.9)), Color(0.75, 1.0, 0.75, 0.13), 1, radius, pad)
	sb.shadow_color = Color(0, 0, 0, 0.38)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 8)
	return sb

static func vbox(sep := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


## A rounded gradient card (ColorRect with the ui_grad shader). Keeps its size in step with the shader.
static func grad(c1: Color, c2: Color, radius := 24.0, edge := Color(1, 1, 1, 0.12), edge_w := 2.0, glow := Color(1, 1, 1, 0.0)) -> ColorRect:
	var r := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/ui_grad.gdshader")
	m.set_shader_parameter("c1", c1)
	m.set_shader_parameter("c2", c2)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("edge", edge)
	m.set_shader_parameter("edge_w", edge_w)
	m.set_shader_parameter("glow", glow)
	r.material = m
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.resized.connect(func(): m.set_shader_parameter("size", r.size))
	return r
