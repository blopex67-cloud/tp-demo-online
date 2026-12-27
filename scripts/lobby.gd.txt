extends Node3D

@export var lobby_camera_path: NodePath
@export var preview_camera_path: NodePath
@export var skin_names: Array[String] = ["OPERADOR INVERNAL", "OPERADOR NOCTURNO"]
@export var head_textures: Array[Texture] = []
@export var torso_textures: Array[Texture] = []
@export var pants_textures: Array[Texture] = []

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const PROFILE_PATH := "user://perfil.cfg"
const SKIN_PATH := "user://skin.cfg"
const CONFIG_PATH := "user://config.cfg"
const PREVIEW_DIR := "user://skins_preview"
const SIGNATURE_VERSION := "v2"
const SECTION_SLOTS := {"cabeza": 1, "torso": 2, "pantalon": 3}
const SECTION_NAMES := ["cabeza", "torso", "pantalon"]
const QUALITY_NAMES := ["BAJA", "MEDIA", "ALTA"]
const FPS_STEPS := [30, 60, 120]
const SCALE_STEPS := [0.5, 0.75, 1.0]

var _lobby_camera: Camera3D
var _preview_camera: Camera3D
var _bodies: Array = []
var _equipped: int = 0
var _selected: int = 0
var _busy: bool = false
var _profile_name: String = ""
var _profile_created: String = ""
var _photos: Array = []
var _fr: Font
var _fb: Font

var _quality: int = 1
var _fps: int = 60
var _scale3d: float = 1.0
var _vsync: bool = true
var _optimize: bool = false

var _ui: CanvasLayer
var _intro_layer: CanvasLayer
var _intro_black: ColorRect
var _sections: Dictionary = {}
var _current: String = ""
var _menu_items: Array = []
var _menu_index: int = 0
var _settings_items: Array = []
var _menu_photo_card: SkinCard
var _menu_name_label: Label
var _menu_skin_label: Label
var _grid: GridContainer
var _card: SkinCard
var _skin_counter_label: Label
var _profile_title: Label
var _profile_input: LineEdit
var _profile_info: Label
var _profile_status: Label
var _profile_action: Item
var _profile_back: Item
var _net_code_label: Label
var _net_status_label: Label
var _net_roster_label: Label
var _net_code_input: LineEdit
var _net_create: Item
var _net_join: Item
var _net_start: Item
var _net_leave: Item
var _net_back: Item
var _net_busy: bool = false
var _loading_bar: ProgressBar
var _loading_label: Label
var _loading_phase: Label
var _loading_active: bool = false


func _ready() -> void:
	_fr = _font(false)
	_fb = _font(true)
	set_process(false)
	_load_settings()
	_apply_graphics()
	_find_cameras()
	_find_body()
	_build_ui()
	_intro_layer = CanvasLayer.new()
	_intro_layer.layer = 128
	add_child(_intro_layer)
	_intro_black = ColorRect.new()
	_intro_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro_black.color = Color.BLACK
	_intro_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_layer.add_child(_intro_black)
	_load_profile()
	_equipped = _load_equipped()
	_apply_skin_to_character(_equipped)
	_show("menu")
	call_deferred("_warm_up")


func _unhandled_input(event: InputEvent) -> void:
	if _current == "menu":
		if event.is_action_pressed("ui_down"):
			_menu_select(posmod(_menu_index + 1, _menu_items.size()))
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_up"):
			_menu_select(posmod(_menu_index - 1, _menu_items.size()))
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_accept"):
			_menu_activate(_menu_index)
			get_viewport().set_input_as_handled()
	elif _current == "online":
		if event.is_action_pressed("ui_cancel"):
			_show("menu")
	elif _current == "skins":
		if event.is_action_pressed("ui_left"):
			_on_prev()
		elif event.is_action_pressed("ui_right"):
			_on_next()
		elif event.is_action_pressed("ui_cancel"):
			_on_skins_back()
	elif _current == "settings" or _current == "profile":
		if event.is_action_pressed("ui_cancel") and (_current == "settings" or _profile_exists()):
			_show("menu")


func _process(_delta: float) -> void:
	if not _loading_active:
		return
	var prog: Array = []
	var st := ResourceLoader.load_threaded_get_status(MAIN_SCENE_PATH, prog)
	var p := float(prog[0]) * 100.0 if prog.size() > 0 else 0.0
	_set_loading(p)
	if st == ResourceLoader.THREAD_LOAD_LOADED:
		_loading_active = false
		set_process(false)
		_go_to_game(ResourceLoader.load_threaded_get(MAIN_SCENE_PATH) as PackedScene)
	elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_loading_active = false
		set_process(false)
		push_warning("Winter Operations: no se pudo cargar %s" % MAIN_SCENE_PATH)
		_show("menu")


# ---------------------------------------------------------------- graphics

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	_quality = clampi(int(cfg.get_value("graficos", "calidad", 1)), 0, 2)
	_fps = int(cfg.get_value("graficos", "fps", 60))
	_scale3d = float(cfg.get_value("graficos", "escala", 1.0))
	_vsync = bool(cfg.get_value("graficos", "vsync", true))
	_optimize = bool(cfg.get_value("graficos", "optimizar", false))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graficos", "calidad", _quality)
	cfg.set_value("graficos", "fps", _fps)
	cfg.set_value("graficos", "escala", _scale3d)
	cfg.set_value("graficos", "vsync", _vsync)
	cfg.set_value("graficos", "optimizar", _optimize)
	cfg.save(CONFIG_PATH)


func _apply_graphics() -> void:
	var vp := get_viewport()
	var q := 0 if _optimize else _quality
	var scale3d := 0.5 if _optimize else _scale3d
	var fps := 30 if _optimize else _fps
	var vs := _vsync and not _optimize
	vp.scaling_3d_scale = scale3d
	vp.msaa_3d = [0, 0, 2][q]
	vp.screen_space_aa = [0, 0, 1][q]
	vp.positional_shadow_atlas_size = [0, 1024, 2048][q]
	Engine.max_fps = fps
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vs else DisplayServer.VSYNC_DISABLED)


func _build_settings() -> Control:
	var root := _full_root()
	var shade := Shade.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel := Frame.new()
	panel.fill = Color(0, 0, 0, 0.9)
	panel.edge = Color(1, 1, 1, 0.3)
	panel.edge_w = 1.0
	panel.cut = 22
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)
	var m := _margin(30)
	panel.add_child(m)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	m.add_child(box)
	box.add_child(_label("AJUSTES", 30, Color.WHITE, true))
	for i in 6:
		var it := _make_item("", false, 0, 52)
		it.size_px = 18
		it.activated.connect(_settings_activate.bind(i))
		box.add_child(it)
		_settings_items.append(it)
	_refresh_settings_items()
	return root


func _refresh_settings_items() -> void:
	var texts := [
		"CALIDAD   " + QUALITY_NAMES[_quality],
		"LÍMITE FPS   %d" % _fps,
		"ESCALA 3D   %d%%" % int(_scale3d * 100.0),
		"VSYNC   " + ("ACTIVO" if _vsync else "APAGADO"),
		"OPTIMIZACIÓN   " + ("ACTIVA" if _optimize else "APAGADA"),
		"VOLVER",
	]
	for i in _settings_items.size():
		var it: Item = _settings_items[i]
		it.text = texts[i]
		it.queue_redraw()


func _settings_activate(i: int) -> void:
	match i:
		0:
			_quality = (_quality + 1) % 3
		1:
			_fps = FPS_STEPS[(FPS_STEPS.find(_fps) + 1) % FPS_STEPS.size()]
		2:
			var idx := SCALE_STEPS.find(_scale3d)
			_scale3d = SCALE_STEPS[(idx + 1) % SCALE_STEPS.size()]
		3:
			_vsync = not _vsync
		4:
			_optimize = not _optimize
		5:
			_show("menu")
			return
	_apply_graphics()
	_save_settings()
	_refresh_settings_items()


# ---------------------------------------------------------------- skin data

func _skin_count() -> int:
	var n := skin_names.size()
	n = maxi(n, head_textures.size())
	n = maxi(n, torso_textures.size())
	n = maxi(n, pants_textures.size())
	return n


func _skin_name(index: int) -> String:
	if index >= 0 and index < skin_names.size() and skin_names[index].strip_edges() != "":
		return skin_names[index].strip_edges()
	return "SKIN %d" % (index + 1)


func _tex_list(slot: int) -> Array:
	match slot:
		1:
			return head_textures
		2:
			return torso_textures
	return pants_textures


func _as_texture(value) -> Texture2D:
	if value is Texture2D:
		return value
	return null


func _slot_texture(index: int, slot: int) -> Texture2D:
	var arr: Array = _tex_list(slot)
	if index < 0 or index >= arr.size():
		return null
	return _as_texture(arr[index])


func _tex_path(index: int, slot: int) -> String:
	var t := _slot_texture(index, slot)
	if t == null:
		return ""
	return t.resource_path


func _photo_at(index: int) -> Texture2D:
	if index >= 0 and index < _photos.size():
		return _photos[index]
	return null


# ---------------------------------------------------------------- 3D bodies

func _find_cameras() -> void:
	_lobby_camera = get_node_or_null(lobby_camera_path) as Camera3D
	_preview_camera = get_node_or_null(preview_camera_path) as Camera3D
	if _lobby_camera == null:
		push_warning("Winter Operations: lobby_camera_path no apunta a una Camera3D.")
	if _preview_camera == null:
		push_warning("Winter Operations: falta SelecCam en preview_camera_path.")


func _find_body() -> void:
	_bodies.clear()
	var candidates: Array = []
	for node in get_tree().get_nodes_in_group("Body"):
		if node is MeshInstance3D and is_ancestor_of(node):
			candidates.append(node)
	if candidates.is_empty():
		push_warning("Winter Operations: ningún MeshInstance3D de esta escena está en el grupo 'Body'.")
		candidates = _all_meshes(self)
	for c in candidates:
		var b := _bind_body(c)
		if not b.is_empty():
			_bodies.append(b)
	if _bodies.is_empty():
		push_warning("Winter Operations: no encontré un mesh con surfaces cabeza, torso o pantalon.")


func _all_meshes(parent: Node) -> Array:
	var out: Array = []
	for child in parent.get_children():
		if child is MeshInstance3D:
			out.append(child)
		out.append_array(_all_meshes(child))
	return out


func _bind_body(node: MeshInstance3D) -> Dictionary:
	var empty := {}
	if node.mesh == null:
		return empty
	var sections: Array = []
	var overrides: Array = []
	var bases: Array = []
	for s in node.mesh.get_surface_count():
		var override_mat: Material = node.get_surface_override_material(s)
		var base_mat: Material = node.mesh.surface_get_material(s)
		var source: Material = base_mat if base_mat != null else override_mat
		overrides.append(override_mat)
		bases.append(source)
		sections.append(_surface_section(node.mesh, s, source))
	var found := false
	for sec in sections:
		if sec != "":
			found = true
	if not found:
		return empty
	return {"node": node, "overrides": overrides, "bases": bases, "sections": sections}


func _surface_section(mesh: Mesh, s: int, mat: Material) -> String:
	var names: Array = []
	if mesh.has_method("surface_get_name"):
		names.append(str(mesh.call("surface_get_name", s)))
	if mat != null:
		names.append(mat.resource_name)
	for n in names:
		var key := str(n).strip_edges().to_lower().replace("ó", "o")
		if SECTION_SLOTS.has(key):
			return key
	return ""


func _apply_skin_to_character(index: int) -> void:
	if _skin_count() == 0:
		return
	var idx := clampi(index, 0, _skin_count() - 1)
	for b in _bodies:
		var node: MeshInstance3D = b["node"]
		var overrides: Array = b["overrides"]
		var bases: Array = b["bases"]
		var sections: Array = b["sections"]
		for s in sections.size():
			var section: String = sections[s]
			if section == "":
				continue
			var tex := _slot_texture(idx, SECTION_SLOTS[section])
			if tex == null:
				node.set_surface_override_material(s, overrides[s])
				continue
			var source: Material = bases[s]
			if source is BaseMaterial3D:
				var mat := source.duplicate() as BaseMaterial3D
				mat.albedo_texture = tex
				node.set_surface_override_material(s, mat)


func _activate_lobby_camera() -> void:
	if _lobby_camera != null:
		_lobby_camera.make_current()


# ---------------------------------------------------------------- saves

func _load_equipped() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(SKIN_PATH) != OK:
		return 0
	return clampi(int(cfg.get_value("skin", "index", 0)), 0, maxi(_skin_count() - 1, 0))


func _save_equipped() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("skin", "index", _equipped)
	cfg.set_value("skin", "name", _skin_name(_equipped))
	cfg.set_value("skin", "head", _tex_path(_equipped, 1))
	cfg.set_value("skin", "torso", _tex_path(_equipped, 2))
	cfg.set_value("skin", "pants", _tex_path(_equipped, 3))
	cfg.save(SKIN_PATH)


func _load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PROFILE_PATH) != OK:
		return
	_profile_name = str(cfg.get_value("perfil", "nombre", ""))
	_profile_created = str(cfg.get_value("perfil", "creado", ""))


func _profile_exists() -> bool:
	return _profile_name != ""


func _on_profile_create() -> void:
	if _profile_exists():
		_profile_status.text = "EL PERFIL YA EXISTE"
		return
	var clean := _profile_input.text.strip_edges()
	if clean.length() < 3 or clean.length() > 16:
		_profile_status.text = "ENTRE 3 Y 16 CARACTERES"
		return
	var cfg := ConfigFile.new()
	var stamp := Time.get_datetime_string_from_system()
	cfg.set_value("perfil", "nombre", clean)
	cfg.set_value("perfil", "creado", stamp)
	if cfg.save(PROFILE_PATH) != OK:
		_profile_status.text = "NO SE PUDO GUARDAR"
		return
	_profile_name = clean
	_profile_created = stamp
	_refresh_menu_labels()
	_show("menu")


func _open_profile() -> void:
	var exists := _profile_exists()
	_profile_title.text = "PERFIL" if exists else "CREAR PERFIL"
	_profile_input.visible = not exists
	_profile_action.visible = not exists
	_profile_back.visible = exists
	if exists:
		_profile_info.text = "OPERADOR  %s\nCREADO  %s" % [_profile_name, _profile_created]
	else:
		_profile_info.text = "Se crea una sola vez."
	_profile_status.text = ""
	_show("profile")


func _refresh_menu_labels() -> void:
	_menu_name_label.text = _profile_name.to_upper() if _profile_exists() else "SIN PERFIL"
	_menu_skin_label.text = _skin_name(_equipped).to_upper()
	_set_card(_menu_photo_card, _photo_at(_equipped), _skin_name(_equipped).to_upper(), "EQUIPADA")


# ---------------------------------------------------------------- photos (precalculadas)

func _signature(index: int) -> String:
	return "%s|%s|%s|%s|%s" % [SIGNATURE_VERSION, _skin_name(index), _tex_path(index, 1), _tex_path(index, 2), _tex_path(index, 3)]


func _load_cached(index: int) -> Texture2D:
	var base := "%s/preview_%d" % [PREVIEW_DIR, index]
	if not FileAccess.file_exists(base + ".png") or not FileAccess.file_exists(base + ".ok"):
		return null
	var marker := FileAccess.open(base + ".ok", FileAccess.READ)
	if marker == null:
		return null
	var saved := marker.get_as_text()
	marker.close()
	if saved != _signature(index):
		return null
	var img := Image.load_from_file(base + ".png")
	if not _image_is_valid(img):
		return null
	return ImageTexture.create_from_image(img)


func _warm_up() -> void:
	_busy = true
	_photos.clear()
	var need_capture := false
	for i in _skin_count():
		if _load_cached(i) == null:
			need_capture = true
	if need_capture:
		_intro_layer.visible = false
	for i in _skin_count():
		var tex: Texture2D = _load_cached(i)
		if tex == null:
			tex = await _capture_skin(i)
		_photos.append(tex)
	_intro_layer.visible = true
	_busy = false
	_activate_lobby_camera()
	_refresh_menu_labels()
	_fade_intro()


func _fade_intro() -> void:
	var tw := _intro_black.create_tween()
	tw.tween_property(_intro_black, "color:a", 0.0, 0.35)
	tw.tween_callback(_intro_layer.queue_free)


func _capture_skin(index: int) -> Texture2D:
	if _preview_camera == null:
		push_warning("Winter Operations: falta SelecCam. No se puede tomar la foto de la skin.")
		return null
	var previous := _equipped
	_apply_skin_to_character(index)
	_preview_camera.make_current()
	_ui.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_ui.visible = true
	_apply_skin_to_character(previous)
	_activate_lobby_camera()
	if not _image_is_valid(img):
		push_warning("Winter Operations: la foto de '%s' salió negra o vacía." % _skin_name(index))
		return null
	DirAccess.make_dir_recursive_absolute(PREVIEW_DIR)
	var base := "%s/preview_%d" % [PREVIEW_DIR, index]
	img.save_png(base + ".png")
	var marker := FileAccess.open(base + ".ok", FileAccess.WRITE)
	if marker != null:
		marker.store_string(_signature(index))
		marker.close()
	return ImageTexture.create_from_image(img)


func _image_is_valid(img: Image) -> bool:
	if img == null or img.is_empty():
		return false
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var total := 0.0
	var samples := 0
	for gy in 12:
		for gx in 12:
			var px := img.get_pixel(int((gx + 0.5) * w / 12.0), int((gy + 0.5) * h / 12.0))
			total += (px.r + px.g + px.b) / 3.0
			samples += 1
	return total / samples > 0.02


# ---------------------------------------------------------------- navigation

func _show(section: String) -> void:
	_current = section
	for key in _sections.keys():
		var root: Control = _sections[key]
		root.visible = key == section
	if section == "menu":
		_menu_select(_menu_index)


func _menu_select(i: int) -> void:
	_menu_index = i
	for k in _menu_items.size():
		var it: Item = _menu_items[k]
		it.selected = k == i
		it.queue_redraw()


func _menu_activate(i: int) -> void:
	match i:
		0:
			_on_play()
		1:
			_open_online()
		2:
			_on_open_skins()
		3:
			_show("settings")
		4:
			_open_profile()
		5:
			get_tree().quit()


func _on_play() -> void:
	if _busy or _loading_active:
		return
	if not _profile_exists():
		_open_profile()
		return
	if not ResourceLoader.exists(MAIN_SCENE_PATH):
		push_warning("Winter Operations: no existe la escena %s" % MAIN_SCENE_PATH)
		return
	_show("loading")
	_loading_bar.value = 0
	ResourceLoader.load_threaded_request(MAIN_SCENE_PATH)
	_loading_active = true
	set_process(true)


func _set_loading(v: float) -> void:
	_loading_bar.value = v
	_loading_label.text = "%d%%" % int(v)
	_loading_phase.text = "CARGANDO" if v < 100.0 else "LISTO"


# ---------------------------------------------------------------- transitions

func _make_fade(alpha: float) -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = 128
	var black := ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0, 0, 0, alpha)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	get_tree().root.add_child(layer)
	return black


func _go_to_game(packed: PackedScene) -> void:
	if packed == null:
		push_warning("Winter Operations: la escena principal no es un PackedScene válido.")
		_show("menu")
		return
	var tree := get_tree()
	var black := _make_fade(0.0)
	var layer := black.get_parent()
	var tw := layer.create_tween()
	tw.tween_property(black, "color:a", 1.0, 0.25)
	tw.tween_callback(func() -> void: tree.change_scene_to_packed(packed))
	tw.tween_interval(0.15)
	tw.tween_property(black, "color:a", 0.0, 0.4)
	tw.tween_callback(layer.queue_free)


# ---------------------------------------------------------------- skin selector

func _on_open_skins() -> void:
	if _busy or _skin_count() == 0:
		return
	_selected = _equipped
	_show("skins")
	_refresh_featured()
	_rebuild_grid()


func _on_skins_back() -> void:
	_show("menu")


func _select(i: int) -> void:
	var n := _skin_count()
	if n == 0:
		return
	_selected = posmod(i, n)
	_refresh_featured()
	_rebuild_grid()


func _on_prev() -> void:
	_select(_selected - 1)


func _on_next() -> void:
	_select(_selected + 1)


func _set_card(card: SkinCard, tex: Texture2D, title: String, sub: String) -> void:
	card.photo = tex
	card.title = title
	card.subtitle = sub
	card.queue_redraw()


func _refresh_featured() -> void:
	var n := _skin_count()
	if n == 0:
		return
	_skin_counter_label.text = "%d / %d" % [_selected + 1, n]
	var sub := "EQUIPADA" if _selected == _equipped else ""
	_card.selected = true
	_set_card(_card, _photo_at(_selected), _skin_name(_selected).to_upper(), sub)


func _grid_clear() -> void:
	for child in _grid.get_children():
		child.queue_free()


func _rebuild_grid() -> void:
	_grid_clear()
	for i in _skin_count():
		_grid.add_child(_make_card(i))


func _make_card(i: int) -> Control:
	var card := SkinCard.new()
	card.custom_minimum_size = Vector2(200, 250)
	card.font = _fb
	card.selected = i == _selected
	card.photo = _photo_at(i)
	card.title = _skin_name(i).to_upper()
	card.subtitle = "EQUIPADA" if i == _equipped else ""
	card.activated.connect(_select.bind(i))
	return card


func _on_equip() -> void:
	if _busy or _skin_count() == 0:
		return
	if _bodies.is_empty():
		_find_body()
	var missing: Array = []
	for slot in range(1, 4):
		if _slot_texture(_selected, slot) == null:
			missing.append(SECTION_NAMES[slot - 1])
	if not missing.is_empty():
		push_warning("Winter Operations: '%s' no tiene PNG en: %s. Arrástralo en el Inspector." % [_skin_name(_selected), ", ".join(missing)])
	_equipped = _selected
	_save_equipped()
	_apply_skin_to_character(_equipped)
	_activate_lobby_camera()
	_refresh_menu_labels()
	_show("menu")


# ---------------------------------------------------------------- UI construction

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 10
	add_child(_ui)
	_sections["menu"] = _build_menu()
	_sections["skins"] = _build_skins()
	_sections["settings"] = _build_settings()
	_sections["profile"] = _build_profile()
	_sections["loading"] = _build_loading()
	_sections["online"] = _build_online()
	_build_online_hooks()
	for key in _sections.keys():
		var root: Control = _sections[key]
		_ui.add_child(root)


func _font(bold: bool) -> Font:
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Bahnschrift", "Oswald", "Arial Narrow", "Arial"])
	sf.font_weight = 700 if bold else 500
	return sf


func _full_root() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _margin(px: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", px)
	m.add_theme_constant_override("margin_right", px)
	m.add_theme_constant_override("margin_top", px)
	m.add_theme_constant_override("margin_bottom", px)
	return m


func _label(text: String, px: int, color: Color, bold: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _fb if bold else _fr)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _rule(width: float, height: float, color: Color) -> Frame:
	var f := Frame.new()
	f.fill = color
	f.custom_minimum_size = Vector2(width, height)
	return f


func _make_item(text: String, primary: bool, w: float, h: float) -> Item:
	var it := Item.new()
	it.text = text
	it.primary = primary
	it.font = _fb
	it.custom_minimum_size = Vector2(w, h)
	return it


func _build_menu() -> Control:
	var root := _full_root()
	var shade := Shade.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	col.offset_left = 56
	col.offset_top = 110
	col.offset_right = 520
	col.offset_bottom = -56
	col.add_theme_constant_override("separation", 6)
	root.add_child(col)
	col.add_child(_label("WINTER", 22, Color("#8c8c8c"), true))
	col.add_child(_label("OPERATIONS", 60, Color.WHITE, true))
	col.add_child(_rule(160, 3, Color.WHITE))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	col.add_child(gap)

	var labels := ["JUGAR", "ONLINE", "SKINS", "AJUSTES", "PERFIL", "SALIR"]
	for i in labels.size():
		var it := _make_item(labels[i], false, 440, 58)
		it.size_px = 22
		it.activated.connect(_menu_activate.bind(i))
		it.mouse_entered.connect(_menu_select.bind(i))
		col.add_child(it)
		_menu_items.append(it)

	var info := Frame.new()
	info.fill = Color(0, 0, 0, 0.8)
	info.cut = 16
	info.custom_minimum_size = Vector2(380, 0)
	info.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	info.offset_left = -420
	info.offset_right = -40
	info.offset_top = 40
	root.add_child(info)
	var info_m := _margin(20)
	info.add_child(info_m)
	var info_col := VBoxContainer.new()
	info_col.add_theme_constant_override("separation", 4)
	info_m.add_child(info_col)
	_menu_name_label = _label("", 20, Color.WHITE, true)
	info_col.add_child(_menu_name_label)
	_menu_skin_label = _label("", 13, Color("#b3b3b3"), false)
	info_col.add_child(_menu_skin_label)

	_menu_photo_card = SkinCard.new()
	_menu_photo_card.big = true
	_menu_photo_card.font = _fb
	_menu_photo_card.selected = true
	_menu_photo_card.custom_minimum_size = Vector2(380, 290)
	_menu_photo_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_menu_photo_card.offset_left = -420
	_menu_photo_card.offset_right = -40
	_menu_photo_card.offset_top = -330
	_menu_photo_card.offset_bottom = -40
	root.add_child(_menu_photo_card)
	return root


func _build_skins() -> Control:
	var root := _full_root()
	var shade := Shade.new()
	shade.strength = 0.96
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var margin := _margin(40)
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	margin.add_child(col)

	var header := HBoxContainer.new()
	col.add_child(header)
	var title := _label("SKINS", 44, Color.WHITE, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_skin_counter_label = _label("", 18, Color("#b3b3b3"), true)
	header.add_child(_skin_counter_label)
	col.add_child(_rule(0, 1, Color(1, 1, 1, 0.3)))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 22)
	col.add_child(body)

	var prev_btn := _make_item("<", false, 56, 120)
	prev_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prev_btn.activated.connect(_on_prev)
	body.add_child(prev_btn)

	_card = SkinCard.new()
	_card.big = true
	_card.font = _fb
	_card.custom_minimum_size = Vector2(430, 0)
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_card)

	var next_btn := _make_item(">", false, 56, 120)
	next_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_btn.activated.connect(_on_next)
	body.add_child(next_btn)

	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	body.add_child(side)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 14)
	col.add_child(footer)
	var equip := _make_item("EQUIPAR", true, 280, 60)
	equip.size_px = 22
	equip.activated.connect(_on_equip)
	footer.add_child(equip)
	var back := _make_item("VOLVER", false, 200, 60)
	back.size_px = 22
	back.activated.connect(_on_skins_back)
	footer.add_child(back)
	return root


func _build_profile() -> Control:
	var root := _full_root()
	var shade := Shade.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel := Frame.new()
	panel.fill = Color(0, 0, 0, 0.9)
	panel.edge = Color(1, 1, 1, 0.3)
	panel.edge_w = 1.0
	panel.cut = 22
	panel.custom_minimum_size = Vector2(500, 0)
	center.add_child(panel)
	var m := _margin(30)
	panel.add_child(m)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	m.add_child(box)
	_profile_title = _label("CREAR PERFIL", 30, Color.WHITE, true)
	box.add_child(_profile_title)
	_profile_input = LineEdit.new()
	_profile_input.placeholder_text = "NOMBRE (3-16)"
	_profile_input.max_length = 16
	_profile_input.custom_minimum_size.y = 46
	_profile_input.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 1), Color(1, 1, 1, 0.4), 1))
	_profile_input.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 1), Color.WHITE, 2))
	_profile_input.add_theme_color_override("font_color", Color.WHITE)
	_profile_input.add_theme_font_override("font", _fb)
	box.add_child(_profile_input)
	_profile_info = _label("", 16, Color("#d9d9d9"), false)
	_profile_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_profile_info)
	_profile_status = _label("", 13, Color("#b3b3b3"), false)
	box.add_child(_profile_status)
	_profile_action = _make_item("CREAR", true, 0, 56)
	_profile_action.size_px = 20
	_profile_action.activated.connect(_on_profile_create)
	box.add_child(_profile_action)
	_profile_back = _make_item("VOLVER", false, 0, 56)
	_profile_back.size_px = 20
	_profile_back.activated.connect(_show.bind("menu"))
	box.add_child(_profile_back)
	return root


# ---------------------------------------------------------------- online (tu servidor)

func _build_online() -> Control:
	var root := _full_root()
	var shade := Shade.new()
	shade.strength = 0.92
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var top := _label("WINTER OPERATIONS", 20, Color("#8c8c8c"), true)
	top.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top.position = Vector2(56, 36)
	root.add_child(top)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel := Frame.new()
	panel.fill = Color(0, 0, 0, 0.92)
	panel.edge = Color(1, 1, 1, 0.35)
	panel.edge_w = 1.0
	panel.cut = 22
	panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(panel)
	var m := _margin(30)
	panel.add_child(m)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	m.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)
	var dot := _label("●", 30, Color("#ffcc33"), true)
	head.add_child(dot)
	head.add_child(_label("SALA ONLINE", 32, Color.WHITE, true))
	box.add_child(_rule(220, 3, Color.WHITE))
	box.add_child(_label("Crea tu sala y comparte el codigo de 6 caracteres,\no unete con el codigo de un amigo.", 15, Color("#d9d9d9"), false))

	_net_status_label = _label("SIN CONEXION", 15, Color("#ffcc33"), true)
	_net_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_net_status_label)

	_net_code_label = _label("", 44, Color.WHITE, true)
	_net_code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_net_code_label)

	_net_roster_label = _label("Aun no hay sala.", 16, Color("#d9d9d9"), false)
	_net_roster_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_net_roster_label)

	_net_create = _make_item("CREAR SALA", true, 0, 56)
	_net_create.size_px = 20
	_net_create.activated.connect(_on_net_create)
	box.add_child(_net_create)

	_net_code_input = LineEdit.new()
	_net_code_input.placeholder_text = "CODIGO DE 6 CARACTERES"
	_net_code_input.max_length = 12
	_net_code_input.custom_minimum_size.y = 48
	_net_code_input.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 1), Color(1, 1, 1, 0.4), 1))
	_net_code_input.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 1), Color.WHITE, 2))
	_net_code_input.add_theme_color_override("font_color", Color.WHITE)
	_net_code_input.add_theme_font_override("font", _fb)
	box.add_child(_net_code_input)

	_net_join = _make_item("UNIRSE CON CODIGO", false, 0, 56)
	_net_join.size_px = 20
	_net_join.activated.connect(_on_net_join)
	box.add_child(_net_join)

	_net_start = _make_item("ENTRAR A LA PARTIDA", true, 0, 56)
	_net_start.size_px = 20
	_net_start.visible = false
	_net_start.activated.connect(_on_net_start)
	box.add_child(_net_start)

	_net_leave = _make_item("SALIR DE LA SALA", false, 0, 52)
	_net_leave.size_px = 18
	_net_leave.visible = false
	_net_leave.activated.connect(_on_net_leave)
	box.add_child(_net_leave)

	_net_back = _make_item("VOLVER", false, 0, 52)
	_net_back.size_px = 18
	_net_back.activated.connect(func() -> void: _show("menu"))
	box.add_child(_net_back)
	return root


func _build_online_hooks() -> void:
	if NetManager == null:
		return
	NetManager.status_changed.connect(_on_net_status)
	NetManager.players_changed.connect(_on_net_players)
	NetManager.room_ready.connect(_on_net_room_ready)


func _open_online() -> void:
	if not _profile_exists():
		_open_profile()
		return
	NetManager.player_name = _profile_name
	_show("online")
	_on_net_status("LISTO")
	_refresh_net_panel()


func _refresh_net_panel() -> void:
	if _net_code_label == null:
		return
	var code: String = ""
	var count := 0
	if NetManager != null:
		code = NetManager.my_code()
		count = NetManager.room_players().size()
	_net_create.visible = code == ""
	_net_code_input.visible = code == ""
	_net_join.visible = code == ""
	_net_start.visible = code != ""
	_net_leave.visible = code != ""
	_net_code_label.text = ("CODIGO  " + code) if code != "" else ""
	_on_net_players(NetManager.room_players() if NetManager != null else [])


func _on_net_status(message: String) -> void:
	if _net_status_label == null:
		return
	_net_status_label.text = message.to_upper()


func _on_net_players(players: Array) -> void:
	if _net_roster_label == null:
		return
	if players.is_empty():
		_roster_empty()
		return
	var lines: Array[String] = []
	for entry in players:
		var e: Dictionary = entry as Dictionary
		var pid: int = int(e.get("id", 0))
		var who: String = str(e.get("name", "Jugador"))
		var rol: String = "ANFITRION" if pid == 1 else "JUGADOR"
		if NetManager != null and pid == NetManager.my_id():
			who = "TU (" + who + ")"
		lines.append("● %s %d — %s" % [rol, pid, who])
	_net_roster_label.text = "\n".join(lines)
	_refresh_net_panel()


func _roster_empty() -> void:
	_net_roster_label.text = "Aun no hay sala."


func _on_net_room_ready(code: String, _my_id: int) -> void:
	_net_busy = false
	_refresh_net_panel()
	_on_net_status("SALA " + code + " LISTA")


func _on_net_create() -> void:
	if _net_busy:
		return
	if not _profile_exists():
		_open_profile()
		return
	_net_busy = true
	NetManager.player_name = _profile_name
	NetManager.create_room(_profile_name)
	_on_net_status("CREANDO SALA...")


func _on_net_join() -> void:
	if _net_busy:
		return
	if not _profile_exists():
		_open_profile()
		return
	var code: String = _net_code_input.text.strip_edges().to_upper()
	var clean := ""
	for ch in code:
		if ch.is_valid_identifier() or ch in "0123456789":
			clean += ch
	if clean.length() != 6:
		_on_net_status("EL CODIGO ES DE 6 CARACTERES")
		return
	_net_busy = true
	NetManager.player_name = _profile_name
	NetManager.join_room(clean, _profile_name)
	_on_net_status("UNIENDOSE A " + clean + "...")


func _on_net_start() -> void:
	if NetManager == null or NetManager.my_code() == "":
		_on_net_status("CREA O UNETE A UNA SALA PRIMERO")
		return
	_on_play()


func _on_net_leave() -> void:
	NetManager.leave_room()
	_net_busy = false
	_refresh_net_panel()
	_on_net_status("SALISTE DE LA SALA")


func _build_loading() -> Control:
	var root := _full_root()
	var black := ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(black)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(600, 0)
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	box.add_child(_label("WINTER OPERATIONS", 40, Color.WHITE, true))
	_loading_phase = _label("CARGANDO", 14, Color("#b3b3b3"), true)
	box.add_child(_loading_phase)
	_loading_bar = ProgressBar.new()
	_loading_bar.min_value = 0
	_loading_bar.max_value = 100
	_loading_bar.show_percentage = false
	_loading_bar.custom_minimum_size.y = 6
	_loading_bar.add_theme_stylebox_override("background", _style(Color(0.15, 0.15, 0.15), Color.BLACK, 0))
	_loading_bar.add_theme_stylebox_override("fill", _style(Color.WHITE, Color.WHITE, 0))
	box.add_child(_loading_bar)
	_loading_label = _label("0%", 13, Color("#b3b3b3"), false)
	box.add_child(_loading_label)
	return root


func _style(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_content_margin_all(10)
	return sb


# ================================================================ custom drawn controls

class Frame extends PanelContainer:
	var fill := Color(0, 0, 0, 0.8)
	var edge := Color(0, 0, 0, 0)
	var edge_w := 0.0
	var cut := 0.0

	func _ready() -> void:
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var pts := PackedVector2Array()
		if cut > 0.0:
			pts = PackedVector2Array([Vector2(cut, 0), Vector2(w, 0), Vector2(w, h - cut), Vector2(w - cut, h), Vector2(0, h), Vector2(0, cut)])
		else:
			pts = PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
		draw_colored_polygon(pts, fill)
		if edge_w > 0.0:
			var closed := pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, edge, edge_w)


class Shade extends Control:
	var strength := 0.92

	func _draw() -> void:
		var a := Color(0, 0, 0, strength)
		var b := Color(0, 0, 0, 0.0)
		var x := size.x * 0.8
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(x, 0), Vector2(x, size.y), Vector2(0, size.y)]), PackedColorArray([a, b, b, a]))


class Item extends Control:
	signal activated
	var text := ""
	var font: Font
	var size_px := 22
	var selected := false
	var primary := false
	var _hover := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(_on_enter)
		mouse_exited.connect(_on_exit)

	func _on_enter() -> void:
		_hover = true
		queue_redraw()

	func _on_exit() -> void:
		_hover = false
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			activated.emit()
			accept_event()

	func _draw() -> void:
		var on := selected or _hover or primary
		var w := size.x
		var h := size.y
		var cut := 12.0
		var pts := PackedVector2Array([Vector2(cut, 0), Vector2(w, 0), Vector2(w, h - cut), Vector2(w - cut, h), Vector2(0, h), Vector2(0, cut)])
		var fill := Color.WHITE if on else Color(0, 0, 0, 0.6)
		var ink := Color.BLACK if on else Color("#e6e6e6")
		draw_colored_polygon(pts, fill)
		if not on:
			var closed := pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, Color(1, 1, 1, 0.3), 1.0)
		if selected and not primary:
			draw_colored_polygon(PackedVector2Array([Vector2(16, h * 0.5 - 7), Vector2(26, h * 0.5), Vector2(16, h * 0.5 + 7)]), ink)
		var f: Font = font if font != null else ThemeDB.fallback_font
		draw_string(f, Vector2(0, h * 0.5 + size_px * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, w, size_px, ink)


class SkinCard extends Control:
	signal activated
	var photo: Texture2D
	var title := ""
	var subtitle := ""
	var font: Font
	var selected := false
	var big := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			activated.emit()
			accept_event()

	func _draw() -> void:
		var f: Font = font if font != null else ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		var bar_h := 84.0 if big else 60.0
		var photo_h := h - bar_h
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		if photo != null and photo_h > 1.0:
			var tw := float(photo.get_width())
			var th := float(photo.get_height())
			var sc := maxf(w / tw, photo_h / th)
			var src_w := w / sc
			var src_h := photo_h / sc
			var src := Rect2((tw - src_w) * 0.5, (th - src_h) * 0.5, src_w, src_h)
			draw_texture_rect_region(photo, Rect2(0, 0, w, photo_h), src)
		draw_rect(Rect2(0, h - bar_h, w, bar_h), Color(0, 0, 0, 0.85))
		var name_px := 28 if big else 16
		draw_string(f, Vector2(14, h - bar_h + 12 + name_px), title, HORIZONTAL_ALIGNMENT_LEFT, w - 28, name_px, Color.WHITE)
		if subtitle != "":
			draw_string(f, Vector2(14, h - 12), subtitle, HORIZONTAL_ALIGNMENT_LEFT, w - 28, 13 if big else 11, Color("#b3b3b3"))
		var border := Color.WHITE if selected else Color(1, 1, 1, 0.25)
		draw_rect(Rect2(Vector2.ZERO, size), border, false, 2.0 if selected else 1.0)
