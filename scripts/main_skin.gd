extends Node3D

# Adjunta este script al nodo raíz de res://scenes/main.tscn.
# Lee la skin equipada en el lobby (user://skin.cfg) y la aplica al mesh del grupo "Body".

const SKIN_PATH := "user://skin.cfg"
const SECTION_KEYS := {"cabeza": "head", "torso": "torso", "pantalon": "pants"}

var _body: MeshInstance3D
var _original: Array = []
var _bases: Array = []
var _sections: Array = []


func _ready() -> void:
	_find_body()
	_apply_saved_skin()


func _find_body() -> void:
	for node in get_tree().get_nodes_in_group("Body"):
		if node is MeshInstance3D and is_ancestor_of(node) and _bind(node):
			return
	push_warning("Main: ningún MeshInstance3D del grupo 'Body' tiene surfaces cabeza, torso o pantalon.")


func _bind(node: MeshInstance3D) -> bool:
	if node.mesh == null:
		return false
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
		return false
	_body = node
	_original = overrides
	_bases = bases
	_sections = sections
	return true


func _surface_section(mesh: Mesh, s: int, mat: Material) -> String:
	var names: Array = []
	if mesh.has_method("surface_get_name"):
		names.append(str(mesh.call("surface_get_name", s)))
	if mat != null:
		names.append(mat.resource_name)
	for n in names:
		var key := str(n).strip_edges().to_lower().replace("ó", "o")
		if SECTION_KEYS.has(key):
			return key
	return ""


func _apply_saved_skin() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SKIN_PATH) != OK or _body == null:
		return
	for s in _sections.size():
		var sec: String = _sections[s]
		if sec == "":
			continue
		var path := str(cfg.get_value("skin", SECTION_KEYS[sec], ""))
		var tex: Texture2D = null
		if path != "" and ResourceLoader.exists(path):
			tex = load(path) as Texture2D
		var source: Material = _bases[s]
		if tex != null and source is BaseMaterial3D:
			var mat := source.duplicate() as BaseMaterial3D
			mat.albedo_texture = tex
			_body.set_surface_override_material(s, mat)
		else:
			_body.set_surface_override_material(s, _original[s])
