extends Node
## NetManager — autoload para tp-demo (Godot 4.5)
##
## Conecta tu juego a tu micro servidor: wss://godot-micro-server.onrender.com
## - CREAR SALA  -> código único de 6 caracteres (señal room_created)
## - UNIRSE      -> entra con el código de un amigo (señal room_joined)
## - En partida sincroniza posición/rotación/animación de los demás jugadores.
##
## Instalación (2 min, ver README_CONEXION.txt):
##   1) Copia RelayClient.gd y NetManager.gd a res://scripts/
##   2) Project > Project Settings > Autoload: agrega NetManager.gd como
##      autoload con nombre "NetManager", activa "Enabled", Apply.
##   3) En tu escena main.tscn agrega el panel del lobby (ver README).
##
## Tu character.gd NO se toca. Solo se le pone remote_mode a las copias.
##
## COMO ENTRA LA SALA (2 rutas):
##   a) Lobby principal: menu ONLINE en lobby.gd (CREAR/UNIRSE ahi, con tu
##      nombre de perfil). Al dar ENTRAR A LA PARTIDA se pasa a main.tscn
##      con la sala ya creada (NetManager es autoload, no se reinicia).
##   b) Panel SALA dentro de la partida (LobbyPanel.gd en main.tscn),
##      por si entras directo a JUGAR sin pasar por ONLINE.

signal status_changed(message: String)
signal players_changed(players: Array)
signal room_ready(code: String, my_id: int)

const SERVER_URL: String = "wss://godot-micro-server.onrender.com"
const CHARACTER_SCENE: String = "res://scenes/character.tscn"
const SYNC_INTERVAL: float = 0.05          # 20 veces/segundo
const INTERP_SPEED: float = 10.0           # suavizado de copias remotas
const MSG_SYNC: int = 1                    # sync de jugador (binario)
const MSG_HELLO: int = 2                   # chat / aviso (texto plano tras el byte)

var relay: RelayClient
var player_name: String = "Brayan"

var _local_player: Node3D = null           # tu Character en main.tscn
var _remotes: Dictionary = {}              # peer_id -> CharacterBody3D (copia)
var _sync_timer: float = 0.0
var _last_state: String = ""


func _ready() -> void:
	relay = RelayClient.new()
	relay.server_url = SERVER_URL
	add_child(relay)

	relay.connected_to_relay.connect(func() -> void: _status("Conectado al servidor."))
	relay.disconnected_from_relay.connect(func() -> void: _status("Servidor desconectado."))
	relay.room_created.connect(_on_room_created)
	relay.room_joined.connect(_on_room_joined)
	relay.player_joined.connect(_on_player_joined)
	relay.player_left.connect(_on_player_left)
	relay.room_closed.connect(func() -> void:
		_status("El anfitrión salió. La sala se cerró.")
		_clear_remotes())
	relay.relay_error.connect(func(m: String) -> void: _status("Error: " + m))
	relay.data_received.connect(_on_data)


func _process(delta: float) -> void:
	_update_local_ref()
	if relay.is_connected_to_room():
		# Al entrar a la partida (main.tscn) las copias deben aparecer
		# aunque la sala ya existia desde el lobby: revisar cada frame
		# es barato porque _spawn_missing_remotes sale rapido si las
		# copias ya existen o si aun estamos en el lobby.
		_spawn_missing_remotes()
	_update_remotes(delta)
	if not relay.is_connected_to_room():
		return
	_sync_timer += delta
	if _sync_timer >= SYNC_INTERVAL:
		_sync_timer = 0.0
		_send_my_state()


# ------------------------------------------------------------- API pública

func create_room(with_name: String = "") -> void:
	player_name = with_name if with_name.strip_edges() != "" else player_name
	relay.create_room(player_name)
	_status("Creando sala en el servidor…")


func join_room(code: String, with_name: String = "") -> void:
	player_name = with_name if with_name.strip_edges() != "" else player_name
	relay.join_room(code.strip_edges().to_upper(), player_name)
	_status("Uniéndose a la sala " + code.strip_edges().to_upper() + "…")


func leave_room() -> void:
	relay.leave()
	_clear_remotes()
	_status("Saliste de la sala.")


func my_code() -> String:
	return relay.room_code


func my_id() -> int:
	return relay.peer_id


func room_players() -> Array:
	return relay.players


func send_chat(text: String) -> void:
	if not relay.is_connected_to_room() or text.strip_edges() == "":
		return
	var bytes := PackedByteArray()
	bytes.append(MSG_HELLO)
	bytes.append_array(text.to_utf8_buffer())
	relay.broadcast(bytes)


# ------------------------------------------------------------- señales relay

func _on_room_created(code: String, peer_id: int) -> void:
	_status("Sala creada. Código único: " + code + "  (pásalo a tus amigos)")
	players_changed.emit(relay.players)
	room_ready.emit(code, peer_id)
	_spawn_missing_remotes()


func _on_room_joined(code: String, peer_id: int, _players: Array) -> void:
	_status("Entraste a la sala " + code)
	players_changed.emit(relay.players)
	room_ready.emit(code, peer_id)
	_spawn_missing_remotes()


func _on_player_joined(peer_id: int, player_name_in: String, _players: Array) -> void:
	_status("%s entró a la sala (id %d)" % [player_name_in, peer_id])
	players_changed.emit(relay.players)
	_spawn_missing_remotes()


func _on_player_left(peer_id: int, _players: Array) -> void:
	_status("Salió el jugador %d" % peer_id)
	players_changed.emit(relay.players)
	var remote: Node = _remotes.get(peer_id)
	if remote != null:
		_remotes.erase(peer_id)
		remote.queue_free()


func _clear_remotes() -> void:
	for _id in _remotes.keys():
		var remote: Node = _remotes[_id]
		if is_instance_valid(remote):
			remote.queue_free()
	_remotes.clear()


func _status(message: String) -> void:
	status_changed.emit(message)
	print("[NetManager] " + message)


# ------------------------------------------------------------- jugador local

func _update_local_ref() -> void:
	if is_instance_valid(_local_player):
		return
	var scene: Node = get_tree().current_scene
	if scene == null or scene.scene_file_path != "res://scenes/main.tscn":
		return
	var group: Array[Node] = get_tree().get_nodes_in_group("player")
	for node in group:
		if node is Node3D and (node as Node).get_script() == _local_character_script():
			if _is_in_current_scene(node):
				_local_player = node as Node3D
				return


func _is_in_current_scene(node: Node) -> bool:
	var scene: Node = get_tree().current_scene
	return scene != null and scene.is_ancestor_of(node)


func _local_character_script() -> Script:
	var packed: PackedScene = load(CHARACTER_SCENE) as PackedScene
	if packed == null:
		return null
	var probe: Node = packed.instantiate()
	var script: Script = probe.get_script() as Script
	probe.free()
	return script


func _my_state_name() -> String:
	if _local_player == null or not is_instance_valid(_local_player):
		return "idle"
	var playback: Variant = _local_player.get("_playback")
	if playback != null and playback.has_method("get_current_node"):
		var node_name: String = str(playback.call("get_current_node"))
		if node_name != "":
			return node_name
	return _last_state if _last_state != "" else "idle"


func _send_my_state() -> void:
	if _local_player == null or not is_instance_valid(_local_player):
		return
	var p: Vector3 = _local_player.global_position
	var yaw: float = _local_player.rotation.y
	var state: String = _my_state_name()
	_last_state = state
	var bytes := PackedByteArray()
	bytes.resize(1 + 12 + 4 + 1)
	bytes[0] = MSG_SYNC
	bytes.encode_half(1, p.x)
	bytes.encode_half(5, p.y)
	bytes.encode_half(9, p.z)
	bytes.encode_half(13, yaw)
	bytes[17] = _state_to_byte(state)
	relay.broadcast(bytes)


func _state_to_byte(state: String) -> int:
	match state:
		"walk": return 1
		"run": return 2
		"jump_launch": return 3
		"jump_air": return 4
		"jump_land": return 5
		_: return 0


func _byte_to_state(b: int) -> String:
	match b:
		1: return "walk"
		2: return "run"
		3: return "jump_launch"
		4: return "jump_air"
		5: return "jump_land"
		_: return "idle"


# ------------------------------------------------------------- copias remotas

func _spawn_missing_remotes() -> void:
	# Solo spawnear DENTRO de la partida (main.tscn). En el lobby
	# (lobby.tscn) current_scene es el lobby: instanciar ahi el Character
	# podia expulsar/cerrar la sesion al crear la sala. En el lobby solo
	# se muestra la lista de jugadores; las copias aparecen al ENTRAR.
	if get_tree().current_scene == null:
		return
	if get_tree().current_scene.scene_file_path != "res://scenes/main.tscn":
		return
	var packed: PackedScene = load(CHARACTER_SCENE) as PackedScene
	if packed == null:
		push_warning("NetManager: no se pudo cargar " + CHARACTER_SCENE)
		return
	for entry in relay.players:
		var pid: int = int(entry.get("id", 0))
		if pid <= 0 or pid == relay.peer_id:
			continue
		if _remotes.has(pid):
			continue
		var remote: Node3D = packed.instantiate() as Node3D
		if remote == null:
			continue
		remote.name = "Remote%d" % pid
		_prepare_remote(remote, pid)
		get_tree().current_scene.add_child(remote)
		_remotes[pid] = remote

	# Borra copias que ya no están en la sala.
	for pid in _remotes.keys():
		var still_in: bool = false
		for entry in relay.players:
			if int(entry.get("id", 0)) == pid:
				still_in = true
				break
		if not still_in:
			var gone: Node = _remotes[pid]
			_remotes.erase(pid)
			if is_instance_valid(gone):
				gone.queue_free()


func _prepare_remote(remote: Node3D, pid: int) -> void:
	# Que la copia NO controle cámara, input ni física de tu jugador.
	remote.set_process(false)
	remote.set_physics_process(false)
	remote.set_meta("net_remote", true)
	remote.set_meta("net_peer_id", pid)
	remote.set_meta("net_target_pos", remote.global_position)
	remote.set_meta("net_target_yaw", remote.rotation.y)
	if remote.has_method("car_lock"):
		remote.call("car_lock", true)

	var cam_view_y: Node = remote.get_node_or_null("view_y")
	if cam_view_y != null:
		cam_view_y.visible = false
	var camera: Node = remote.get_node_or_null("view_y/view_x/Camera3D")
	if camera != null:
		camera.current = false
		camera.queue_free()


func _update_remotes(delta: float) -> void:
	var w: float = clampf(INTERP_SPEED * delta, 0.0, 1.0)
	for pid in _remotes.keys():
		var remote: Node3D = _remotes[pid] as Node3D
		if not is_instance_valid(remote):
			continue
		var target_pos: Vector3 = remote.get_meta("net_target_pos")
		var target_yaw: float = float(remote.get_meta("net_target_yaw"))
		remote.global_position = remote.global_position.lerp(target_pos, w)
		remote.rotation.y = lerp_angle(remote.rotation.y, target_yaw, w)


# ------------------------------------------------------------- datos entrantes

func _on_data(from_peer_id: int, _is_broadcast: bool, data: PackedByteArray) -> void:
	if data.size() < 1:
		return
	match data[0]:
		MSG_SYNC:
			_on_remote_sync(from_peer_id, data)
		MSG_HELLO:
			var text: String = data.slice(1).get_string_from_utf8()
			_status("Jugador %d dice: %s" % [from_peer_id, text])


func _on_remote_sync(from_peer_id: int, data: PackedByteArray) -> void:
	if data.size() < 18:
		return
	var remote: Node3D = _remotes.get(from_peer_id) as Node3D
	if remote == null or not is_instance_valid(remote):
		return
	var pos := Vector3(data.decode_half(1), data.decode_half(5), data.decode_half(9))
	var yaw: float = data.decode_half(13)
	remote.set_meta("net_target_pos", pos)
	remote.set_meta("net_target_yaw", yaw)
	var state: String = _byte_to_state(data[17])
	if remote.has_method("car_play"):
		remote.call("car_play", state)
