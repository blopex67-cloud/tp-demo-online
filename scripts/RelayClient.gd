class_name RelayClient
extends Node
## Cliente Godot 4 para el micro servidor de salas (carpeta server/).
##
## Uso rápido:
##   var net := RelayClient.new()
##   net.server_url = "wss://godot-micro-server.onrender.com"
##   add_child(net)
##   net.room_created.connect(func(code, _id): print("Código: ", code))
##   net.data_received.connect(_on_data)
##   net.create_room("Brayan")        # o net.join_room("K7P2QX", "Ana")
##   net.broadcast("hola".to_utf8_buffer())
##   net.send_to(1, PackedByteArray([1, 2, 3]))
##
## El anfitrión siempre tiene peer_id = 1. Los demás reciben 2, 3, 4...

signal connected_to_relay
signal disconnected_from_relay
signal room_created(code: String, peer_id: int)
signal room_joined(code: String, peer_id: int, players: Array)
signal player_joined(peer_id: int, player_name: String, players: Array)
signal player_left(peer_id: int, players: Array)
signal room_closed
signal relay_error(message: String)
signal data_received(from_peer_id: int, is_broadcast: bool, data: PackedByteArray)

@export var server_url: String = "wss://godot-micro-server.onrender.com"
## Segundos sin recibir nada antes de dar la conexión por perdida (0 = no vigilar).
@export var heartbeat_timeout: float = 45.0

var peer_id: int = 0
var room_code: String = ""
var is_host: bool = false
var players: Array = []  # [{id:int, name:String}, ...] incluye al anfitrión

var _socket := WebSocketPeer.new()
var _was_open: bool = false
var _pending_control: Dictionary = {}
var _last_received_msec: int = 0
var _failed: bool = false


func _process(_delta: float) -> void:
	var state := _socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN and not _was_open:
		_was_open = true
		_failed = false
		_last_received_msec = Time.get_ticks_msec()
		connected_to_relay.emit()
		if not _pending_control.is_empty():
			_send_control(_pending_control)
			_pending_control = {}
	while _socket.get_ready_state() == WebSocketPeer.STATE_OPEN and _socket.get_available_packet_count() > 0:
		_last_received_msec = Time.get_ticks_msec()
		_receive_packet(_socket.get_packet(), _socket.was_string_packet())
	if _socket.get_ready_state() == WebSocketPeer.STATE_CONNECTING \
			or _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_socket.poll()
	if _was_open and _socket.get_ready_state() in [WebSocketPeer.STATE_CLOSED, WebSocketPeer.STATE_CLOSING]:
		_was_open = false
		socket_state_reset()
		disconnected_from_relay.emit()
		return
	if heartbeat_timeout > 0.0 and _was_open \
			and Time.get_ticks_msec() - _last_received_msec > int(heartbeat_timeout * 1000.0):
		_failed = true
		relay_error.emit("Sin señal del servidor (heartbeat).")
		leave()


func socket_state_reset() -> void:
	peer_id = 0
	room_code = ""
	is_host = false
	players = []


## Crea una sala. El código único llega por la señal room_created.
func create_room(player_name: String = "Anfitrión") -> void:
	_connect_if_needed()
	_queue_control({"t": "create", "name": player_name})


## Entra a una sala existente con su código de 6 letras/números.
func join_room(code: String, player_name: String = "Jugador") -> void:
	_connect_if_needed()
	_queue_control({"t": "join", "code": code.strip_edges().to_upper(), "name": player_name})


## Envía datos binarios a un jugador de la sala (peer_id del destino).
func send_to(target_peer_id: int, data: PackedByteArray) -> bool:
	if _socket.get_ready_state() != WebSocketPeer.STATE_OPEN or room_code.is_empty():
		return false
	var frame := PackedByteArray()
	frame.resize(5)
	frame[0] = 1
	frame.encode_u32(1, target_peer_id)
	frame.append_array(data)
	return _socket.send(frame) == OK


## Envía datos a todos los demás jugadores de la sala.
func broadcast(data: PackedByteArray) -> bool:
	if _socket.get_ready_state() != WebSocketPeer.STATE_OPEN or room_code.is_empty():
		return false
	var frame := PackedByteArray()
	frame.append(2)
	frame.append_array(data)
	return _socket.send(frame) == OK


## Atajo: envía texto a un jugador.
func send_text_to(target_peer_id: int, text: String) -> bool:
	return send_to(target_peer_id, text.to_utf8_buffer())


## Atajo: envía texto a todos.
func broadcast_text(text: String) -> bool:
	return broadcast(text.to_utf8_buffer())


## Sale de la sala y cierra la conexión.
func leave() -> void:
	if _socket.get_ready_state() == WebSocketPeer.STATE_OPEN \
			or _socket.get_ready_state() == WebSocketPeer.STATE_CONNECTING:
		_socket.close()
	socket_state_reset()


func is_connected_to_room() -> bool:
	return _socket.get_ready_state() == WebSocketPeer.STATE_OPEN and not room_code.is_empty()


func _connect_if_needed() -> void:
	if _socket.get_ready_state() in [WebSocketPeer.STATE_CONNECTING, WebSocketPeer.STATE_OPEN]:
		return
	_was_open = false
	var err := _socket.connect_to_url(server_url)
	if err != OK:
		relay_error.emit("No se pudo conectar a %s (error %d)" % [server_url, err])


func _queue_control(control: Dictionary) -> void:
	if _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_send_control(control)
	else:
		_pending_control = control


func _send_control(control: Dictionary) -> void:
	_socket.send_text(JSON.stringify(control))


func _receive_packet(packet: PackedByteArray, was_string: bool) -> void:
	if was_string:
		_handle_text(packet.get_string_from_utf8())
		return
	if packet.size() < 6 or packet[0] != 1:
		return
	var from_id := packet.decode_u32(1)
	var is_broadcast := packet[5] == 1
	data_received.emit(from_id, is_broadcast, packet.slice(6))


func _handle_text(text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var msg: Dictionary = parsed
	match str(msg.get("t", "")):
		"created":
			room_code = str(msg.get("code", ""))
			peer_id = int(msg.get("peer_id", 0))
			is_host = bool(msg.get("is_host", false))
			players = [{"id": peer_id, "name": str(msg.get("name", "Tú"))}]
			room_created.emit(room_code, peer_id)
		"joined":
			room_code = str(msg.get("code", ""))
			peer_id = int(msg.get("peer_id", 0))
			is_host = peer_id == 1
			players = msg.get("players", [])
			room_joined.emit(room_code, peer_id, players)
		"player_joined":
			players = msg.get("players", players)
			player_joined.emit(int(msg.get("peer_id", 0)), str(msg.get("name", "")), players)
		"player_left":
			players = msg.get("players", players)
			player_left.emit(int(msg.get("peer_id", 0)), players)
		"room_closed":
			socket_state_reset()
			room_closed.emit()
		"error":
			relay_error.emit(str(msg.get("message", "Error del servidor")))
		"pong":
			pass  # el heartbeat ya se actualizó al recibir el paquete


# Congelado a propósito en los ejemplos (no es símbolo flotante):
# la señal heartbeat se maneja con _last_received_msec en _process.
