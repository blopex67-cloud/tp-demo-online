extends Node3D

func _ready():
	var canvas = CanvasLayer.new()
	canvas.layer = 10
	add_child(canvas)

	var root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(root)

	var top = ColorRect.new()
	top.color = Color(0,0,0,0.7)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.custom_minimum_size.y = 48
	root.add_child(top)

	_crear_label(top, "  KeepRunning  Lv.60", Vector2(10,14), 16)
	_crear_label(top, "Diamantes 0   Monedas 0", Vector2(320,14), 16)
	
	var ff = _crear_label(top, "FREE FIRE", Vector2(-170,6), 30)
	ff.set_anchors_preset(Control.PRESET_CENTER_RIGHT)

	var left = VBoxContainer.new()
	left.position = Vector2(0, 100)
	left.add_theme_constant_override("separation", 4)
	root.add_child(left)

	for item in ["STORE", "CHARACTER", "VAULT", "COLLECTION"]:
		var b = Button.new()
		b.text = "  " + item
		b.custom_minimum_size = Vector2(145, 58)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func(): print(item))
		left.add_child(b)

	var banner = ColorRect.new()
	banner.color = Color(0.9, 0.6, 0.1, 0.9)
	banner.custom_minimum_size = Vector2(145, 90)
	left.add_child(banner)
	_crear_label(banner, "BOOYAH!\nLUCKY DRAW", Vector2(10,10), 18)

	var mode = Button.new()
	mode.text = "CLASSIC\nBermuda  >"
	mode.custom_minimum_size = Vector2(230, 62)
	mode.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mode.position = Vector2(-240, 58)
	root.add_child(mode)

	var right = VBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	right.position = Vector2(-52, -110)
	right.add_theme_constant_override("separation", 8)
	root.add_child(right)

	for icon in ["Ajustes","Trofeo","Amigos","Correo","Regalo"]:
		var b = Button.new()
		b.text = icon
		b.custom_minimum_size = Vector2(70,46)
		right.add_child(b)

	var chat = Button.new()
	chat.text = "Chat"
	chat.custom_minimum_size = Vector2(60,50)
	chat.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chat.position = Vector2(18,-68)
	root.add_child(chat)

	var start = Button.new()
	start.text = "START"
	start.add_theme_font_size_override("font_size", 44)
	start.custom_minimum_size = Vector2(210, 72)
	start.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	start.position = Vector2(-222, -86)
	start.pivot_offset = Vector2(105, 36)
	start.rotation_degrees = -8
	start.pressed.connect(func(): print("Buscando partida..."))
	root.add_child(start)

func _crear_label(padre, texto, pos, tamano) -> Label:
	var l = Label.new()
	l.text = texto
	l.position = pos
	l.add_theme_font_size_override("font_size", tamano)
	padre.add_child(l)
	return l
