class_name ConsoleUI
extends Control
const FONT := preload("res://assets/fonts/oxanium.ttf")
const PAPER := Color("#e5ece4")
const DIM := Color("#a9b7b6")
const ACCENT := Color("#a5edcc")
const AMBER := Color("#edbb86")
const INK := Color("#101c24")

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func clear() -> void:
	for node in get_children():
		remove_child(node)
		node.queue_free()

func box(x: float,y: float,w: float,h: float,col: Color) -> ColorRect:
	var rect:=ColorRect.new()
	rect.position=Vector2(x,y)
	rect.size=Vector2(w,h)
	rect.color=col
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect

func label(text: String,x: float,y: float,w: float,h: float,px: int=12,col: Color=PAPER,wrap: bool=false) -> Label:
	var l:=Label.new()
	l.position=Vector2(x,y)
	l.size=Vector2(w,h)
	l.text=text
	l.add_theme_font_override("font",preload("res://assets/fonts/oxanium-bold.ttf") if px>=18 else FONT)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",col)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if wrap: l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_child(l)
	return l

func style(bg: Color,border: Color) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=border
	s.set_border_width_all(1)
	s.content_margin_left=8
	s.content_margin_right=8
	s.content_margin_top=0
	s.content_margin_bottom=0
	return s

func button(title: String,x: float,y: float,w: float,h: float,fn: Callable,primary: bool=false,locked: bool=false) -> Button:
	var b:=Button.new()
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.text=title
	b.disabled=locked
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",12)
	b.add_theme_stylebox_override("normal",style(ACCENT if primary else Color("#15272ef5"),ACCENT if primary else Color("#3b5257")))
	b.add_theme_stylebox_override("hover",style(Color("#a5edcc"),Color.WHITE))
	b.add_theme_stylebox_override("pressed",style(AMBER,AMBER))
	b.add_theme_stylebox_override("disabled",style(Color("#162228e8"),Color("#334348")))
	var ring:=style(Color.TRANSPARENT,AMBER)
	ring.draw_center=false
	ring.set_border_width_all(2)
	b.add_theme_stylebox_override("focus",ring)
	b.add_theme_color_override("font_color",INK if primary else PAPER)
	b.add_theme_color_override("font_focus_color",INK if primary else PAPER)
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_pressed_color",INK)
	b.add_theme_color_override("font_disabled_color",Color("#7e8b8f"))
	b.pressed.connect(func(): Sound.cue("confirm"); fn.call())
	add_child(b)
	return b

func header(kicker: String,title: String) -> void:
	box(0,0,640,64,Color("#0d1b24"))
	box(20,15,18,2,ACCENT)
	label(kicker,44,6,540,20,10,ACCENT)
	label(title,19,23,570,35,25)
	box(20,61,600,1,Color("#3b5154"))

func image(tex: Texture2D,rect: Rect2,col: Color=Color.WHITE) -> TextureRect:
	var view:=TextureRect.new()
	view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode=TextureRect.STRETCH_SCALE
	view.texture=tex
	view.modulate=col
	view.position=rect.position
	view.size=rect.size
	view.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(view)
	return view

func bar(x: int,y: int,w: int,col: Color) -> ColorRect:
	box(x,y,w,4,Color("#35474e"))
	return box(x,y,w,4,col)

func focus_first() -> void:
	for child in get_children():
		if child is Button and not child.disabled:
			child.grab_focus()
			return
