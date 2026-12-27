extends CanvasLayer
## LobbyPanel — panel ONLINE para tu escena main.tscn (tp-demo)
##
## Ya trae:
##   - Tu nombre (LineEdit, se guarda en user://perfil_net.cfg)
##   - CREAR SALA
##   - Código (LineEdit, 6 caracteres) + UNIRSE CON CÓDIGO
##   - Código grande cuando creas la sala
##   - Lista de jugadores en la sala
##   - Estado de conexión
##   - Chat corto (opcional)
##
## Instalación: deja este CanvasLayer como hijo de la raíz de main.tscn
## y asígnale este script. No necesitas crear nodos a mano: el panel
## se construye solo en _ready().

const NET_PATH := "user://perfil_net.cfg"
const SECTION := "perfil"

var _name_input: LineEdit
var _code_input: LineEdit
var _big_code: Label
var _status: Label
var _roster: Label
var _chat_input: LineEdit
var _panel: PanelContainer
var _toggle_btn: Button
var _panel_visible: bool = true


func _ready() -> void:
	layer = 64
	_build()
	_load_name()
	NetManager.status_changed.connect(_on_status)
	NetManager.players_changed.connect(_on_players_changed)
	NetManager.room_ready.connect(_on_room_ready)


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -240
	_panel.offset_right = 240
	_panel.offset_top = -210
	_panel.offset_bottom = 210
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)

	var title := Label.new()
	title.text = "SALA ONLINE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)

	var hint := Label.new()
	hint.text = "Crea una sala y comparte el código de 6 caracteres,\no únete con el código de un amigo."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)

	_name_input = LineEdit.new()
	_name_input.placeholder_text = "Tu nombre"
	_name_input.custom_minimum_size = Vector2(0, 44)
	box.add_child(_name_input)
	_name_input.text_submitted.connect(func(_t: String) -> void: _save_name())

	var create_btn := Button.new()
	create_btn.text = "CREAR SALA"
	create_btn.custom_minimum_size = Vector2(0, 52)
	create_btn.add_theme_font_size_override("font_size", 20)
	create_btn.pressed.connect(_on_create_pressed)
	box.add_child(create_btn)

	_code_input = LineEdit.new()
	_code_input.placeholder_text = "Código de 6 caracteres"
	_code_input.custom_minimum_size = Vector2(0, 44)
	box.add_child(_code_input)

	var join_btn := Button.new()
	join_btn.text = "UNIRSE CON CÓDIGO"
	join_btn.custom_minimum_size = Vector2(0, 52)
	join_btn.add_theme_font_size_override("font_size", 20)
	join_btn.pressed.connect(_on_join_pressed)
	box.add_child(join_btn)

	_big_code = Label.new()
	_big_code.text = ""
	_big_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big_code.add_theme_font_size_override("font_size", 44)
	box.add_child(_big_code)

	_roster = Label.new()
	_roster.text = "Aún no hay sala."
	_roster.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_roster)

	_chat_input = LineEdit.new()
	_chat_input.placeholder_text = "Mensaje para la sala + Enter"
	_chat_input.custom_minimum_size = Vector2(0, 40)
	_chat_input.text_submitted.connect(_on_chat_submitted)
	box.add_child(_chat_input)

	var leave_btn := Button.new()
	leave_btn.text = "SALIR DE LA SALA"
	leave_btn.custom_minimum_size = Vector2(0, 44)
	leave_btn.pressed.connect(_on_leave_pressed)
	box.add_child(leave_btn)

	_status = Label.new()
	_status.text = "● SIN CONEXIÓN"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)

	_toggle_btn = Button.new()
	_toggle_btn.text = "SALA"
	_toggle_btn.custom_minimum_size = Vector2(110, 56)
	_toggle_btn.add_theme_font_size_override("font_size", 20)
	_toggle_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_toggle_btn.position = Vector2(18, -70)
	_toggle_btn.pressed.connect(func() -> void: _set_panel_visible(not _panel_visible))
	root.add_child(_toggle_btn)

	for button in box.get_children():
		if button is Button:
			(button as Button).focus_mode = Control.FOCUS_NONE


func _load_name() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(NET_PATH) == OK:
		var saved: String = str(cfg.get_value(SECTION, "nombre", ""))
		if saved != "":
			_name_input.text = saved
			NetManager.player_name = saved


func _save_name() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "nombre", _name_input.text.strip_edges())
	cfg.save(NET_PATH)
	NetManager.player_name = _name_input.text.strip_edges()


func _on_create_pressed() -> void:
	_save_name()
	NetManager.create_room(_name_input.text.strip_edges())


func _on_join_pressed() -> void:
	_save_name()
	NetManager.join_room(_code_input.text, _name_input.text.strip_edges())


func _on_leave_pressed() -> void:
	NetManager.leave_room()
	_big_code.text = ""


func _on_chat_submitted(text: String) -> void:
	NetManager.send_chat(text)
	_chat_input.clear()


func _on_status(message: String) -> void:
	_status.text = "● " + message.to_upper()


func _on_room_ready(code: String, _my_id: int) -> void:
	_big_code.text = code


func _on_players_changed(players: Array) -> void:
	if players.is_empty():
		_roster.text = "Aún no hay sala."
		return
	var lines: Array[String] = []
	for entry in players:
		var pid: int = int(entry.get("id", 0))
		var who: String = str(entry.get("name", "Jugador"))
		var label: String = "ANFITRIÓN" if pid == 1 else "JUGADOR"
		if pid == NetManager.my_id():
			who = "Tú (" + who + ")"
		lines.append("● %s %d — %s" % [label, pid, who])
	_roster.text = "\n".join(lines)


func _set_panel_visible(on: bool) -> void:
	_panel_visible = on
	if _panel != null:
		_panel.visible = on
