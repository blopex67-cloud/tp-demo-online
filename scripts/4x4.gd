extends VehicleBody3D
signal entered_vehicle
signal exited_vehicle
signal gear_changed(gear: String)
signal view_changed(first_person: bool)

# =====================================================================
#  VEHÍCULO AAA — pulido sobre tu script (mismo Inspector y métodos).
#  Conserva: enter/handbrake/car_gas/car_brake/car_reverse/car_view,
#  car_lock / car_place / car_show_body en el jugador, (sin IK de brazos),
#  rastros de llanta y puerta. Solo cambia: HUD por capas (velocímetro
#  con ticks y aguja, RPM, pedales GAS/FRENO, marchas en pastilla,
#  botones con brillo e icono dibujado, joystick FIJO local),
#  puerta de copiloto por lado, subir/bajar estilo GTA 5 (car_park / car_unpark opcionales en el jugador (si no existen, el script
#  inmoviliza al jugador él mismo)), capó que se dobla al
#  chocar de frente, mirada FP recortada y suavizada, brazos y cuerpo
#  (sin manos/IK: el esqueleto no se toca),
#  FOV que sube con la velocidad, curva de giro/gas, freno motor,
#  ayuda contextual y señales entered/exited/gear_changed/view_changed.
# =====================================================================

# ============ REFERENCIAS (arrástralas en el Inspector) ============
@export var driver_camera: Camera3D            # cámara de tercera persona
@export var fp_camera: Camera3D                # TU cámara de primera persona
@export var seat_point: Node3D
@export var exit_point: Node3D
@export var door_node: Node3D                  # bisagra puerta conductor
@export var passenger_door_node: Node3D        # bisagra puerta copiloto (tu Door2)
@export var passenger_exit_point: Node3D       # opcional: salida por copiloto
@export var hood_node: Node3D                  # tu nodo "capo" (bisagra del cofre)
@export var driver_model: Node3D               # modelo del conductor

# ============ SUBIR Y PUERTA ============
@export var enter_range := 4.5
@export var door_open_deg := -65.0             # negativo abre hacia afuera. Si sigue al revés, pon 65
@export var passenger_door_open_deg := 65.0    # copiloto: espejo del conductor. Si abre al revés, pon -65
@export var door_swing_time := 0.32   # rápido: abrir/cerrar en un instante
@export var door_hold_time := 0.05   # casi sin pausa
@export var seq_timeout := 8.0
@export var exit_max_speed := 2.0

# ============ VOLANTE Y MANOS ============

# ============ CÁMARA TERCERA PERSONA ============
@export var cam_pivot_height := 1.0
@export var cam_orbit_sens := 0.006
@export var cam_pitch_min := -0.6
@export var cam_pitch_max := 0.8
@export var cam_follow_smooth := 14.0
@export var cam_wall_margin := 0.3
@export var cam_floor_clear := 0.4
@export var cam_min_dist := 1.5
@export var cam_dist_recover := 3.0

# ============ CÁMARA PRIMERA PERSONA ============
@export var fp_sens := 0.005
@export var fp_yaw_limit := 1.05   # ~60° por lado (antes 2.4 = casi voltear atrás)
@export var fp_pitch_min := -0.9
@export var fp_pitch_max := 0.75
@export var fp_pan_range := Vector2(0.25, 0.2)
@export var pan_sens := 0.002

# ============ CONTROLES ============
@export var keyboard_control := true
@export var joy_radius_frac := 0.12

# ============ RASTROS DE LLANTA ============
@export var tire_mark_texture: Texture2D
@export var tire_mark_size := Vector2(0.35, 0.7)
@export var tire_mark_life := 12.0
@export var tire_mark_pool := 220
@export var tire_mark_spacing := 0.6
@export var tire_mark_slip := 0.35

# ============ SONIDO DEL MOTOR ============
@export var engine_sound: AudioStream
@export var engine_volume_idle := -20.0
@export var engine_volume_full := -7.0
@export var engine_pitch_idle := 0.7
@export var engine_pitch_full := 2.2

# ============ MOTOR Y FRENOS ============
@export var engine_per_kg := 1.6
@export var engine_top_speed := 42.0
@export var reverse_speed := 14.0
@export var reverse_force_mult := 0.9   # reversa empuja de verdad
@export var max_brake := 60.0
@export var engine_smooth := 5.0
@export var brake_smooth := 7.0

# ============ FÍSICA DEL CUERPO ============
@export var linear_damp_value := 0.0
@export var angular_damp_value := 0.4
@export var com_height := -0.45

# ============ DIRECCIÓN ============
@export var max_steer := 0.5
@export var steer_speed := 3.0
@export var steer_return_mult := 1.5
@export var steer_falloff := 0.4

# ============ ESTABILIDAD ============
@export var anti_roll := 6.0
@export var anti_roll_damp := 2.0

# ============ DEPURACIÓN ============
@export var debug := true
@export var debug_every := 1.0

# ============ CAPÓ CON DAÑO (nuevo) ============
@export_group("Capó dañable")
@export var hood_min_impact := 6.0     # solo choques FUERTES      # m/s para empezar a doblarlo
@export var hood_max_bend_deg := 42.0   # tope del daño
@export var hood_bend_sign := -1.0      # 1 o -1 según cómo esté tu bisagra "capo"
@export var hood_hit_cooldown := 0.4
@export var hood_debug := true   # imprime cada impacto ([CAPO]...)

# ============ HUD AAA / SENSACIÓN (nuevo) ============
@export_group("HUD AAA")
@export var hud_accent := Color(0.35, 0.95, 0.75)
@export var hud_show_rpm := true
@export var hud_show_bars := true
@export var hud_show_hints := false  # sin textos de relleno
@export var fov_kick := 7.0                # grados extra a velocidad máxima
@export var cam_shake := 0.0  # 0 = sin vibración
@export var enter_walk_wait := 0.05  # exprés    # tiempo para caminar a la puerta (sin car_walk_to)
@export var enter_sit_wait := 0.15    # tiempo de sentarse antes de cerrar
@export var exit_stand_wait := 0.1    # tiempo parado junto al auto antes de soltar             # vibración sutil a alta velocidad
@export var steer_curve := 1.25            # >1 = giro fino al centro, rápido a los extremos
@export var throttle_curve := 1.15
@export var engine_brake_per_kg := 0.35    # freno motor al soltar el gas
@export var drift_steer_mult := 1.25       # autoridad extra con freno de mano
@export var hint_pulse_speed := 3.0

const JOY_DEADZONE := 0.12
const ENGINE_HZ := 30.0
const ACC_GAS := Color(0.45, 0.95, 0.6)
const ACC_BRAKE := Color(1.0, 0.6, 0.25)
const ACC_REV := Color(0.95, 0.8, 0.4)
const ACC_HB := Color(1.0, 0.4, 0.4)
const ACC_EXIT := Color(0.6, 0.78, 1.0)
const ACC_ENTER := Color(0.6, 0.92, 1.0)
const ACC_VIEW := Color(0.8, 0.7, 1.0)

var driving := false
var _busy := false
var _busy_t := 0.0
var _seq_id := 0
var _locked := false
var _door_closed_y := 0.0
var _door_tw: Tween
var _door_cols: Array = []
var _steer := 0.0
var _gear := "N"
var _eng_cur := 0.0
var _brake_cur := 0.0
var _driver_on := false
var _fp := false
var _fp_yaw := 0.0
var _fp_pitch := 0.0
var _fp_pan := Vector2.ZERO
var _fp_base := Transform3D.IDENTITY
var _fp_ref_local := Transform3D.IDENTITY
var _touch := {}
var _joy_base := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _joy_r := 60.0
var _scr := Vector2(1280, 720)
var _wheels: Array = []
var _drive_ap: AnimationPlayer
var _hud: Control
var _engine_snd: AudioStreamPlayer
var _yaw_off := 0.0
var _pitch_off := 0.0
var _home_dist := 5.0
var _home_yaw := 0.0
var _home_pitch := 0.2
var _cam_dist := 5.0
var _cam_pos := Vector3.ZERO
var _cam_inited := false
var _last_good_xf := Transform3D.IDENTITY
var _dbg_t := 0.0
var _mark_root: Node3D
var _mark_pool: Array = []
var _mark_idx := 0
var _last_mark: Array = []
var _disp_speed := 0.0
var _rpm01 := 0.0
var _throttle01 := 0.0
var _brake01 := 0.0
var _speed_frac := 0.0
var _time := 0.0
var _exit_warn_t := -10.0
var _home_fov := 70.0
var _fp_home_fov := 70.0
var _gear_shown := "N"
var _cam_yaw_s := 0.0
var _cam_pitch_s := 0.0
var _cam_dist_s := 0.0
var _pass_door_closed_y := 0.0
var _pass_door_cols: Array = []
var _pass_door_tw: Tween
var _active_side := "driver"
var _hood_base_basis := Basis.IDENTITY
var _hood_base_pos := Vector3.ZERO
var _hood_bend := 0.0
var _hood_target := 0.0
var _hood_vel := 0.0
var _hood_cool := 0.0
var _fp_yaw_s := 0.0
var _fp_pitch_s := 0.0
var _hand_l_s := Vector3.INF
var _hood_found := false
var _hood_test_t := 0.0
var _parked_player: Node3D
var _hand_r_s := Vector3.INF


func _ready() -> void:
	_ensure_action("enter", [KEY_E])
	_ensure_action("handbrake", [KEY_SPACE])
	_ensure_action("car_gas", [KEY_W, KEY_UP])
	_ensure_action("car_brake", [KEY_S, KEY_DOWN])
	_ensure_action("car_reverse", [KEY_X])
	_ensure_action("car_view", [KEY_V])

	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = linear_damp_value
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = angular_damp_value
	can_sleep = true
	# para detectar choques y doblar el capó
	contact_monitor = true
	max_contacts_reported = 8
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, com_height, 0)

	for w in find_children("*", "VehicleWheel3D", true, false):
		# SOLO se leen (contacto/rastros). NUNCA se modifica la rueda
		# derecha ni ninguna: el giro lo manda VehicleBody3D.steering.
		_wheels.append(w)
		_last_mark.append(null)

	# --- nodos por nombre si no están asignados (tu escena: door / Door2 / capo) ---
	if door_node == null:
		door_node = _find_named(["door", "door_l", "puerta", "puerta_conductor"]) as Node3D
	if passenger_door_node == null:
		passenger_door_node = _find_named(["door2", "door_r", "door_passenger", "copiloto", "puerta_copiloto"]) as Node3D
	if hood_node == null:
		hood_node = get_node_or_null("capo") as Node3D
	if hood_node == null:
		hood_node = _find_named(["capo", "capot", "hood", "cofre"]) as Node3D

	if door_node != null:
		_door_closed_y = door_node.rotation.y
		for c in door_node.find_children("*", "CollisionShape3D", true, false):
			_door_cols.append(c)
	if passenger_door_node != null:
		_pass_door_closed_y = passenger_door_node.rotation.y
		for c in passenger_door_node.find_children("*", "CollisionShape3D", true, false):
			_pass_door_cols.append(c)
	if hood_node != null:
		_hood_base_basis = hood_node.transform.basis
		_hood_base_pos = hood_node.transform.origin
		# si el capó es hijo de otra bisagra o comparte el nombre, avisar
		_hood_found = true
		_log("capo encontrado: %s (hijo de %s)" % [hood_node.name, str(hood_node.get_parent().name) if hood_node.get_parent() else "-"])
	else:
		_log("OJO: no encontré el nodo 'capo' — renómbralo a capo o asígnalo en el Inspector (hood_node)")


	if driver_camera != null:
		driver_camera.near = 0.05
		_home_fov = driver_camera.fov
		var cam_local := global_transform.affine_inverse() * driver_camera.global_transform
		var off := cam_local.origin - Vector3(0, cam_pivot_height, 0)
		_home_dist = maxf(off.length(), cam_min_dist)
		_home_yaw = atan2(off.x, off.z)
		_home_pitch = asin(clampf(off.y / _home_dist, -1.0, 1.0))
		_cam_dist = _home_dist
		_log("cámara inicial: distancia %.2f" % _home_dist)

	if fp_camera != null:
		fp_camera.near = 0.05
		_fp_home_fov = fp_camera.fov
		var ref_w := seat_point.global_transform if seat_point != null else global_transform
		_fp_ref_local = global_transform.affine_inverse() * ref_w
		_fp_base = ref_w.affine_inverse() * fp_camera.global_transform
	else:
		_log("falta asignar fp_camera")

	if driver_model != null:
		driver_model.visible = false
		var sk := driver_model.find_child("Skeleton3D", true, false) as Skeleton3D
		if sk != null:
			# SIN IK de manos (pedido):_extremo ya no se crea ni se mueve nada
			pass
		_drive_ap = driver_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	else:
		_log("falta asignar driver_model")

	_last_good_xf = global_transform
	_scr = get_viewport().get_visible_rect().size

	_engine_snd = AudioStreamPlayer.new()
	_engine_snd.stream = engine_sound if engine_sound != null else _make_engine_stream()
	_engine_snd.volume_db = engine_volume_idle
	_engine_snd.pitch_scale = engine_pitch_idle
	add_child(_engine_snd)

	_build_tire_marks()

	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	_hud = Control.new()
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	layer.add_child(_hud)


func _ensure_action(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.keycode = k
		InputMap.action_add_event(action, ev)


func _find_named(names: Array) -> Node:
	for ch in get_children():
		if ch.name.to_lower() in names:
			return ch
	for w in find_children("*", "Node3D", true, false):
		if (w as Node).name.to_lower() in names:
			return w
	return null


func _player_side() -> String:
	# Regla: se entra por el lado donde estás parado.
	# Se decide por cercanía a tus puertas REALES (door = conductor,
	# Door2 = pasajero), no por ejes estimados.
	var pl := _player() as Node3D
	if pl == null:
		return "driver"
	if door_node != null and passenger_door_node != null:
		var dd := pl.global_position.distance_to(door_node.global_position)
		var dp := pl.global_position.distance_to(passenger_door_node.global_position)
		return "passenger" if dp < dd else "driver"
	# respaldo: salida de cada lado
	var dd2 := pl.global_position.distance_to(_side_exit_pos("driver"))
	var dp2 := pl.global_position.distance_to(_side_exit_pos("passenger"))
	return "passenger" if dp2 < dd2 else "driver"


func _log(msg: String) -> void:
	if debug:
		print("[TROCA] ", msg)


# ============ UTILIDADES NUMÉRICAS ============

func _fin(v: Vector3) -> bool:
	return is_finite(v.x) and is_finite(v.y) and is_finite(v.z)


func _xf_ok(xf: Transform3D) -> bool:
	return _fin(xf.origin) and _fin(xf.basis.x) and _fin(xf.basis.y) and _fin(xf.basis.z)


func _look_basis(from: Vector3, to: Vector3) -> Basis:
	var f := to - from
	if f.length_squared() < 0.000001:
		return Basis.IDENTITY
	f = f.normalized()
	var up := Vector3.UP
	if absf(f.dot(up)) > 0.98:
		up = Vector3.FORWARD
	return Basis.looking_at(f, up)


# ============ RASTROS DE LLANTA ============

func _build_tire_marks() -> void:
	if tire_mark_texture == null:
		return
	_mark_root = Node3D.new()
	_mark_root.name = "TireMarks"
	_mark_root.top_level = true
	add_child(_mark_root)
	for i in tire_mark_pool:
		var mi := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = tire_mark_size
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tire_mark_texture
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mat.albedo_color = Color(1, 1, 1, 0.0)
		mi.mesh = quad
		mi.material_override = mat
		mi.visible = false
		_mark_root.add_child(mi)
		_mark_pool.append({"node": mi, "mat": mat, "age": 0.0, "on": false})


func _spawn_mark(p: Vector3, n: Vector3) -> void:
	if not _fin(p) or not _fin(n):
		return
	var m: Dictionary = _mark_pool[_mark_idx]
	_mark_idx = (_mark_idx + 1) % _mark_pool.size()
	var up := n.normalized()
	if up.length() < 0.1:
		up = Vector3.UP
	var right := global_basis.x - up * global_basis.x.dot(up)
	if right.length() < 0.01:
		right = Vector3.RIGHT
	right = right.normalized()
	var fwd := -global_basis.z - up * (-global_basis.z).dot(up)
	if fwd.length() < 0.01:
		fwd = Vector3.FORWARD
	fwd = fwd.normalized()
	var node: MeshInstance3D = m["node"]
	node.global_transform = Transform3D(Basis(right, fwd, up), p + up * 0.03)
	node.visible = true
	m["age"] = 0.0
	m["on"] = true


func _update_tire_marks(spd: float, brk: bool, rev: bool, hb: bool) -> void:
	if _mark_pool.is_empty():
		return
	for i in _wheels.size():
		var w := _wheels[i] as VehicleWheel3D
		if not w.is_in_contact():
			_last_mark[i] = null
			continue
		var slip := 1.0 - w.get_skidinfo()
		var trig := slip > tire_mark_slip or (hb and spd > 2.0) or ((brk or rev) and spd > 3.0)
		if not trig:
			_last_mark[i] = null
			continue
		var p := w.get_contact_point()
		var last = _last_mark[i]
		if last == null or (last as Vector3).distance_to(p) > tire_mark_spacing:
			_spawn_mark(p, w.get_contact_normal())
			_last_mark[i] = p


func _fade_tire_marks(delta: float) -> void:
	for m in _mark_pool:
		if not m["on"]:
			continue
		m["age"] = float(m["age"]) + delta
		var a := 1.0 - float(m["age"]) / tire_mark_life
		var node: MeshInstance3D = m["node"]
		if a <= 0.0:
			m["on"] = false
			node.visible = false
			continue
		var mat: StandardMaterial3D = m["mat"]
		mat.albedo_color = Color(1, 1, 1, a * 0.85)


# ============ SONIDO DEL MOTOR ============

func _make_engine_stream() -> AudioStreamWAV:
	var rate := 22050
	var secs := 2.0
	var n := int(secs * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := 0.0
		for k in range(1, 13):
			var amp := 1.0 / pow(float(k), 0.9)
			if k % 2 == 1:
				amp *= 1.4
			s += sin(TAU * ENGINE_HZ * k * t) * amp
		s = clampf(s * 0.18, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	w.data = data
	return w


func _update_engine(spd: float, throttle_on: bool) -> void:
	if _engine_snd == null:
		return
	var load01 := clampf(spd / engine_top_speed * 0.9 + (0.35 if throttle_on else 0.0) + 0.15, 0.0, 1.0)
	_engine_snd.pitch_scale = lerpf(engine_pitch_idle, engine_pitch_full, load01)
	_engine_snd.volume_db = lerpf(engine_volume_idle, engine_volume_full, load01)


func _engine_on(on: bool) -> void:
	if _engine_snd == null:
		return
	if on and not _engine_snd.playing:
		_engine_snd.play()
	elif not on and _engine_snd.playing:
		_engine_snd.stop()


# ============ LLAMADAS AL PERSONAJE (seguras) ============

func _player() -> Node:
	return get_tree().get_first_node_in_group("player")


func _pcall(method: String, args: Array = []) -> Variant:
	var p := _player()
	if p == null:
		_log("no encontré al personaje (grupo 'player')")
		return null
	if not p.has_method(method):
		_log("el personaje no tiene el método '%s'" % method)
		return null
	return p.callv(method, args)


func _player_cam() -> Camera3D:
	var p := _player()
	if p == null:
		return null
	return p.get("camera") as Camera3D


func _lock_player(on: bool) -> void:
	_pcall("car_lock", [on])


func _player_set_visible(on: bool) -> void:
	var pl := _player()
	if pl == null:
		return
	if pl.has_method("car_show_body"):
		_pcall("car_show_body", [on])
	else:
		if pl is Node3D:
			(pl as Node3D).visible = on


func _player_set_no_collision(on: bool) -> void:
	var pl := _player()
	if pl == null:
		return
	if pl.has_method("car_set_collision"):
		_pcall("car_set_collision", [on])
		return
	# respaldo: desactivar sus CollisionShape3D (sin chocar con la troca)
	for c in pl.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).disabled = on


func _park_player_at(pos: Vector3, yaw: float) -> void:
	# se queda AL LADO de la troca, en el punto de bajarse: invisible,
	# quieto y sin colisión -> no vibra ni empuja el auto
	_pcall("car_park", [pos, yaw])
	var pl := _player() as Node3D
	if pl == null:
		return
	_parked_player = pl
	if pl.has_method("car_park"):
		return  # tu personaje ya lo hace en su método
	pl.global_position = pos
	pl.global_rotation.y = yaw
	if pl is CharacterBody3D:
		(pl as CharacterBody3D).velocity = Vector3.ZERO
	if pl is RigidBody3D:
		(pl as RigidBody3D).linear_velocity = Vector3.ZERO
		(pl as RigidBody3D).angular_velocity = Vector3.ZERO
		(pl as RigidBody3D).freeze = true
		(pl as RigidBody3D).sleeping = true


# ============ POSICIONES ============

func _seat_pos() -> Vector3:
	return seat_point.global_position if seat_point != null else global_position + Vector3.UP * 0.7


func _seat_yaw() -> float:
	return seat_point.global_rotation.y if seat_point != null else global_rotation.y


func _exit_pos() -> Vector3:
	if exit_point != null:
		return exit_point.global_position
	return global_position + global_basis.x * -2.2 + Vector3.UP * 0.4


func _exit_yaw() -> float:
	return exit_point.global_rotation.y if exit_point != null else global_rotation.y


func _distance_to_player() -> float:
	var p := _player() as Node3D
	if p == null:
		return INF
	var d := p.global_position - global_position
	d.y = 0.0
	return d.length()


func _can_enter() -> bool:
	return _distance_to_player() <= enter_range


# ============ CONGELAR Y PUERTA ============

func _freeze_car(on: bool) -> void:
	if on:
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		engine_force = 0.0
		brake = max_brake
		_eng_cur = 0.0
		_brake_cur = max_brake
		sleeping = true
	else:
		sleeping = false


func _door_entry(side: String) -> Dictionary:
	# Cada lado usa SU nodo. Si falta el del pasajero, no abre nada
	# (nunca abre la del conductor por error).
	if side == "passenger":
		return {"node": passenger_door_node, "closed": _pass_door_closed_y, "deg": passenger_door_open_deg, "cols": _pass_door_cols, "exit": passenger_exit_point}
	return {"node": door_node, "closed": _door_closed_y, "deg": door_open_deg, "cols": _door_cols, "exit": exit_point}


func _door_colliders(on: bool, cols: Array = []) -> void:
	var arr: Array = cols if not cols.is_empty() else _door_cols
	for c in arr:
		if is_instance_valid(c):
			(c as CollisionShape3D).disabled = not on


func _set_door_side(side: String, open: bool) -> void:
	var e := _door_entry(side)
	var node: Node3D = e["node"]
	if node == null:
		_log("sin puerta asignada para lado %s" % side)
		return
	var cols: Array = e["cols"]
	if _door_tw != null and _door_tw.is_valid():
		_door_tw.kill()
	_door_colliders(false, cols)
	get_tree().create_timer(door_swing_time + 0.05).timeout.connect(_door_colliders.bind(true, cols))
	var target := float(e["closed"]) + (deg_to_rad(float(e["deg"])) if open else 0.0)
	_door_tw = create_tween()
	_door_tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if open else Tween.EASE_IN_OUT)
	_door_tw.tween_property(node, "rotation:y", target, door_swing_time)


func _set_door(open: bool) -> void:
	_set_door_side(_active_side, open)


func _side_exit_pos(side: String) -> Vector3:
	var e := _door_entry(side)
	if e["exit"] != null:
		return (e["exit"] as Node3D).global_position
	var dir := 1.0 if side == "driver" else -1.0
	return global_position + global_basis.x * (2.2 * dir) + Vector3.UP * 0.4


func _side_exit_yaw(side: String) -> float:
	var e := _door_entry(side)
	if e["exit"] != null:
		return (e["exit"] as Node3D).global_rotation.y
	return global_rotation.y + (0.0 if side == "driver" else PI)


# ============ SUBIR ============

func _on_enter_pressed() -> void:
	if _busy:
		return
	if driving:
		_exit_seq()
		return
	if _player() == null:
		_log("no encontré al personaje: revisa que esté en el grupo 'player'")
		return
	if not _can_enter():
		_log("estás lejos: %.1f m" % _distance_to_player())
		return
	_enter_seq()


func _enter_seq() -> void:
	_seq_id += 1
	var id := _seq_id
	_busy = true
	_busy_t = 0.0
	# SUBIR: abre la puerta del lado donde estás (conductor o pasajero).
	# Queda fija en 'side' durante toda la secuencia.
	var side := _player_side()
	_active_side = side
	_log("[PUERTA] subir por %s" % side)

	_freeze_car(true)
	_lock_player(true)
	_set_door_side(side, true)
	# RÁPIDO: sin caminata. El jugador se queda junto a la troca, invisible
	# e inmóvil (sin colisión) mientras dura la secuencia.
	_player_set_visible(false)
	_player_set_no_collision(true)
	_park_player_at(_side_exit_pos(side), _side_exit_yaw(side))
	await get_tree().create_timer(door_swing_time + 0.05).timeout
	if id != _seq_id:
		return
	# ...luego se sienta y mete las piernas
	_pcall("car_place", [_seat_pos(), _seat_yaw()])
	_parked_player = null  # ya está en el asiento: dejar de pegarlo a la puerta
	_player_set_visible(false)
	_show_driver(true)

	await get_tree().create_timer(enter_sit_wait).timeout
	if id != _seq_id:
		return
	_set_door_side(side, false)  # cerrar la misma por la que entraste
	await get_tree().create_timer(door_swing_time).timeout
	if id != _seq_id:
		return

	driving = true
	_busy = false
	_fp = false
	_yaw_off = 0.0
	_pitch_off = 0.0
	_fp_yaw = 0.0
	_fp_pitch = 0.0
	_fp_yaw_s = 0.0
	_fp_pitch_s = 0.0
	_fp_pan = Vector2.ZERO
	_cam_inited = false
	_cam_dist = _home_dist
	_freeze_car(false)
	_engine_on(true)
	if driver_camera != null:
		driver_camera.make_current()
	# chorrito de prueba: el capó se dobla un pelo al subir para que
	# veas que está conectado (si está reparado); si ya venía mal, no se toca
	if _hood_found and _hood_target < 0.05:
		_hood_target = 0.35
		get_tree().create_timer(1.2).timeout.connect(_repair_hood)
	entered_vehicle.emit()
	_log("ya estás dentro")


# ============ BAJAR ============

func _exit_seq() -> void:
	if linear_velocity.length() > exit_max_speed:
		_exit_warn_t = _time
		_log("frena antes de bajar")
		return
	_seq_id += 1
	var id := _seq_id
	# BAJAR: SIEMPRE puerta del CONDUCTOR (door), sin importar por dónde
	# entraste. Si entraste por el pasajero, igual bajas por el conductor.
	var side := "driver"
	_log("[PUERTA] bajar por conductor")
	_active_side = side
	_busy = true
	_busy_t = 0.0
	driving = false
	_fp = false
	_freeze_car(true)
	_gear = "N"
	_engine_on(false)
	_show_driver(false)

	_set_door_side(side, true)
	await get_tree().create_timer(door_swing_time).timeout
	if id != _seq_id:
		return

	# se levanta junto a la puerta (como GTA 5) y recién ahí recupero el control
	_pcall("car_place", [_side_exit_pos(side), _side_exit_yaw(side)])
	_player_set_visible(true)
	_player_set_no_collision(false)
	_pcall("car_unpark", [_side_exit_pos(side), _side_exit_yaw(side)])
	if _parked_player != null and is_instance_valid(_parked_player) and _parked_player is RigidBody3D:
		(_parked_player as RigidBody3D).freeze = false
		(_parked_player as RigidBody3D).sleeping = false
	_parked_player = null
	await get_tree().create_timer(exit_stand_wait).timeout
	if id != _seq_id:
		return

	_set_door_side(side, false)
	await get_tree().create_timer(door_swing_time).timeout
	if id != _seq_id:
		return

	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	steering = 0.0
	_steer = 0.0
	_touch.clear()
	_freeze_car(false)
	_lock_player(false)
	var pc := _player_cam()
	if pc != null:
		pc.make_current()
	_busy = false
	exited_vehicle.emit()
	_log("bajaste")


# ============ REINICIO SI SE TRABA ============

func _force_reset() -> void:
	_log("reinicio forzado")
	_seq_id += 1
	if _door_tw != null and _door_tw.is_valid():
		_door_tw.kill()
	_door_colliders(true)
	_door_colliders(true, _pass_door_cols)
	_busy = false
	_busy_t = 0.0
	driving = false
	_fp = false
	_freeze_car(false)
	_gear = "N"
	_engine_on(false)
	_show_driver(false)
	_repair_hood()
	_lock_player(false)
	var cam := _player_cam()
	if cam != null:
		cam.make_current()


# ============ CONDUCTOR Y VISTA ============

func _show_driver(on: bool) -> void:
	_driver_on = on
	_refresh_driver_vis()
	if _drive_ap != null:
		_drive_ap.stop()


# El conductor siempre se ve, también en primera persona
func _refresh_driver_vis() -> void:
	if driver_model != null:
		driver_model.visible = _driver_on


func _toggle_view() -> void:
	if not driving or _busy:
		return
	if not _fp and fp_camera == null:
		_log("no hay fp_camera asignada")
		return
	_fp = not _fp
	_fp_yaw = 0.0
	_fp_pitch = 0.0
	_fp_yaw_s = 0.0
	_fp_pitch_s = 0.0
	_fp_pan = Vector2.ZERO
	_yaw_off = 0.0
	_pitch_off = 0.0
	_cam_inited = false
	if _fp:
		fp_camera.make_current()
	elif driver_camera != null:
		driver_camera.make_current()
	view_changed.emit(_fp)
	_log("vista: %s" % ("primera persona" if _fp else "tercera persona"))


# ============ RAYOS ============

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	var excl: Array = [get_rid()]
	var p := _player()
	if p is CollisionObject3D:
		excl.append((p as CollisionObject3D).get_rid())
	q.exclude = excl
	return get_world_3d().direct_space_state.intersect_ray(q)


# ============ ENTRADA DE CÁMARA ============

func _orbit(rel: Vector2) -> void:
	if _fp:
		_fp_yaw = clampf(_fp_yaw - rel.x * fp_sens, -fp_yaw_limit, fp_yaw_limit)
		_fp_pitch = clampf(_fp_pitch - rel.y * fp_sens, fp_pitch_min, fp_pitch_max)
		# al centro suavemente al soltar mucho rato: se maneja en _process
		return
	_yaw_off -= rel.x * cam_orbit_sens
	_pitch_off = clampf(_pitch_off - rel.y * cam_orbit_sens, cam_pitch_min - _home_pitch, cam_pitch_max - _home_pitch)


func _pan(rel: Vector2) -> void:
	if not _fp:
		return
	_fp_pan.x = clampf(_fp_pan.x + rel.x * pan_sens, -fp_pan_range.x, fp_pan_range.x)
	_fp_pan.y = clampf(_fp_pan.y - rel.y * pan_sens, -fp_pan_range.y, fp_pan_range.y)


# ============ CÁMARA TERCERA PERSONA ============

func _update_camera(delta: float) -> void:
	if driver_camera == null:
		return
	var gt := get_global_transform_interpolated()
	var pl := Vector3(0, cam_pivot_height, 0)
	var yaw_t := _home_yaw + _yaw_off
	var pitch_t := clampf(_home_pitch + _pitch_off, cam_pitch_min, cam_pitch_max)
	if not _cam_inited:
		_cam_yaw_s = yaw_t
		_cam_pitch_s = pitch_t
		_cam_dist_s = _home_dist
		_cam_inited = true
	else:
		var k_yaw := 1.0 - exp(-12.0 * delta)
		_cam_yaw_s += wrapf(yaw_t - _cam_yaw_s, -PI, PI) * k_yaw
		_cam_pitch_s = lerpf(_cam_pitch_s, pitch_t, 1.0 - exp(-12.0 * delta))
	var dir_l := Vector3(sin(_cam_yaw_s) * cos(_cam_pitch_s), sin(_cam_pitch_s), cos(_cam_yaw_s) * cos(_cam_pitch_s))
	var pivot_w := gt * pl
	var dir_w := (gt.basis * dir_l).normalized()
	if not _fin(pivot_w) or not _fin(dir_w):
		return
	var dist_t := _home_dist
	var hit := _ray(pivot_w, pivot_w + dir_w * (_home_dist + cam_wall_margin))
	if not hit.is_empty():
		dist_t = maxf(pivot_w.distance_to(hit.position) - cam_wall_margin, cam_min_dist)
	var k_dist := 1.0 - exp(-(18.0 if dist_t < _cam_dist_s else cam_dist_recover) * delta)
	_cam_dist_s = lerpf(_cam_dist_s, dist_t, k_dist)
	_cam_dist = _cam_dist_s
	var target := pivot_w + dir_w * _cam_dist_s
	var down := _ray(target + Vector3.UP * 0.3, target + Vector3.DOWN * 30.0)
	if not down.is_empty():
		target.y = maxf(target.y, down.position.y + cam_floor_clear)
	if not _fin(target):
		return
	_cam_pos = target
	var target_fov := _home_fov + fov_kick * _speed_frac * _speed_frac
	driver_camera.fov = lerpf(driver_camera.fov, target_fov, 1.0 - exp(-3.0 * delta))
	var shake_pos := _cam_pos
	if cam_shake > 0.0005 and _speed_frac > 0.3:
		var sh := cam_shake * _speed_frac * _speed_frac
		shake_pos += Vector3(sin(_time * 9.0), sin(_time * 11.0 + 1.7), cos(_time * 8.0)) * sh
	driver_camera.global_transform = Transform3D(_look_basis(shake_pos, pivot_w), shake_pos)


# ============ CÁMARA PRIMERA PERSONA ============
# Usa tu cámara tal como está en la escena (relativa al asiento) y solo añade mirada y desplazamiento.

func _update_fp_camera() -> void:
	if fp_camera == null:
		return
	var gt := get_global_transform_interpolated()
	var seat_w := gt * _fp_ref_local
	var eye_local := _fp_base.origin + Vector3(_fp_pan.x, _fp_pan.y, 0.0)
	_fp_yaw_s = lerpf(_fp_yaw_s, _fp_yaw, 0.35)
	_fp_pitch_s = lerpf(_fp_pitch_s, _fp_pitch, 0.35)
	var look := Basis(Vector3.UP, _fp_yaw_s) * Basis(Vector3.RIGHT, _fp_pitch_s)
	var b := (seat_w.basis * _fp_base.basis * look).orthonormalized()
	var origin := seat_w * eye_local
	if not _fin(origin):
		return
	fp_camera.global_transform = Transform3D(b, origin)
	var ff := clampf(absf(linear_velocity.dot(-global_basis.z)) / maxf(engine_top_speed, 1.0), 0.0, 1.0)
	fp_camera.fov = lerpf(fp_camera.fov, _fp_home_fov + fov_kick * 0.35 * ff * ff, 0.08)


# ============ VOLANTE Y MANOS ============

# ============ PROCESO ============

func _on_body_entered(body: Node) -> void:
	if hood_node == null or _hood_cool > 0.0:
		return
	# solo choques frontales fuerzan el capó
	var fwd := -global_basis.z
	var vel := linear_velocity
	var frontal := clampf(vel.dot(fwd) / maxf(vel.length(), 0.001), 0.0, 1.0)
	var impact := clampf(vel.dot(fwd), 0.0, 99.0) * frontal
	if hood_debug:
		_log("[CAPO] impacto=%.2f frontal=%.2f vel=%.2f" % [impact, frontal, vel.length()])
	if impact < hood_min_impact:
		return
	var extra := 0.45 + (impact - hood_min_impact) / 7.0
	_hood_target = clampf(_hood_target + extra, 0.0, 1.0)
	_hood_cool = hood_hit_cooldown
	_log("choque frontal %.1f m/s: capó dañado %.0f%%" % [impact, _hood_target * 100.0])


func _update_hood(delta: float) -> void:
	if hood_node == null:
		return
	_hood_cool = maxf(_hood_cool - delta, 0.0)
	if absf(_hood_target - _hood_bend) < 0.0005 and absf(_hood_vel) < 0.001:
		return
	# resorte amortiguado: el capó rebota un poco y queda doblado (no regresa solo)
	var stiffness := 38.0
	var damping := 4.5
	var accel := (_hood_target - _hood_bend) * stiffness - _hood_vel * damping
	_hood_vel += accel * delta
	_hood_bend = clampf(_hood_bend + _hood_vel * delta, -0.06, 1.08)
	var ang := deg_to_rad(hood_max_bend_deg) * _hood_bend * hood_bend_sign
	var bend_basis := Basis(Vector3.RIGHT, ang)
	hood_node.transform = Transform3D(_hood_base_basis * bend_basis, _hood_base_pos)


func _repair_hood() -> void:
	_hood_target = 0.0
	_hood_vel = 0.0


func _process(delta: float) -> void:
	_time += delta
	_scr = get_viewport().get_visible_rect().size
	_joy_r = _joy_r_health()
	_joy_base = _joy_center()
	var raw_spd := absf(linear_velocity.dot(-global_basis.z)) if is_finite(linear_velocity.x) else 0.0
	_disp_speed = lerpf(_disp_speed, raw_spd, 1.0 - exp(-10.0 * delta))
	_speed_frac = clampf(_disp_speed / maxf(engine_top_speed, 1.0), 0.0, 1.0)
	if _busy:
		_busy_t += delta
		if _busy_t > seq_timeout:
			_force_reset()
		elif _parked_player != null and is_instance_valid(_parked_player) and not _parked_player.has_method("car_park"):
			# pegado al punto de bajarse, quieto: nada de vibraciones
			_parked_player.global_position = _side_exit_pos(_active_side)
			_parked_player.global_rotation.y = _side_exit_yaw(_active_side)
	if driving:
		if _fp:
			_update_fp_camera()
		else:
			_update_camera(delta)
		# (sin manos ni IK: no se toca el esqueleto)
	_fade_tire_marks(delta)
	_update_hood(delta)
	if _hud != null:
		_hud.queue_redraw()


# ============ ENTRADAS DE CONDUCCIÓN ============

func _touch_has(role: String) -> bool:
	return _touch.values().has(role)


func _gas_pressed() -> bool:
	return _touch_has("gas") or (keyboard_control and Input.is_action_pressed("car_gas"))


func _brake_pressed() -> bool:
	return _touch_has("brake") or (keyboard_control and Input.is_action_pressed("car_brake"))


func _reverse_pressed() -> bool:
	return _touch_has("rev") or (keyboard_control and Input.is_action_pressed("car_reverse"))


func _handbrake_pressed() -> bool:
	return _touch_has("hb") or Input.is_action_pressed("handbrake")


func _joy_r_health() -> float:
	# radio fijo del joystick (clásico, sin salirse del eje)
	return clampf(minf(_scr.x, _scr.y) * joy_radius_frac, 52.0, 88.0)


func _joy_center() -> Vector2:
	# Fijo en pantalla, abajo-izquierda. Nunca sigue al dedo ni cambia de lugar.
	return Vector2(_joy_r_health() + 40.0, _scr.y - _joy_r_health() - 40.0)


func _read_steer() -> float:
	var x := 0.0
	if _touch_has("joy"):
		var off := (_joy_pos - _joy_center()).limit_length(_joy_r_health())
		x = clampf(off.x / maxf(_joy_r_health(), 1.0), -1.0, 1.0)
		if absf(x) < JOY_DEADZONE:
			x = 0.0
	if keyboard_control:
		var kx := Input.get_axis("ui_left", "ui_right")
		if absf(kx) > absf(x):
			x = kx
	return x


# ============ FÍSICA ============

func _wheels_in_contact() -> int:
	var n := 0
	for w in _wheels:
		if (w as VehicleWheel3D).is_in_contact():
			n += 1
	return n


func _apply_stabilizers() -> void:
	if _wheels_in_contact() < 2:
		return
	var roll := asin(clampf(global_basis.x.y, -1.0, 1.0))
	var roll_rate := angular_velocity.dot(global_basis.z)
	var tq := (-roll * anti_roll - roll_rate * anti_roll_damp) * mass
	tq = clampf(tq, -mass * 4.0, mass * 4.0)
	apply_torque(global_basis.z * tq)


func _recover_if_broken() -> bool:
	if _fin(linear_velocity) and _fin(angular_velocity) and _xf_ok(global_transform):
		_last_good_xf = global_transform
		return false
	_log("física inválida: regresando a la última posición válida")
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_force = 0.0
	brake = max_brake
	_eng_cur = 0.0
	_brake_cur = max_brake
	if _xf_ok(_last_good_xf):
		global_transform = _last_good_xf
	return true


func _gas_amount() -> float:
	# analógico si existe (gatillo/eje), 1.0 si es botón/teclado
	if keyboard_control and InputMap.has_action("car_gas"):
		var a := Input.get_action_strength("car_gas")
		if a > 0.001:
			return a
	return 1.0 if _gas_pressed() else 0.0


func _physics_process(delta: float) -> void:
	if _recover_if_broken():
		return
	if _busy:
		return

	if not driving:
		# Estacionado: freno completo siempre. Antes iba al 50% y el carro
		# retrocedía temblando. Zona muerta + dormir = quieto de verdad.
		_eng_cur = 0.0
		engine_force = 0.0
		_brake_cur = max_brake
		brake = max_brake
		steering = 0.0
		_steer = 0.0
		if linear_velocity.length() < 0.45:
			linear_velocity = Vector3.ZERO
		if angular_velocity.length() < 0.25:
			angular_velocity = Vector3.ZERO
		if linear_velocity.length_squared() < 0.0004 and angular_velocity.length_squared() < 0.0004:
			sleeping = true
		return

	_apply_stabilizers()

	var steer_in := _read_steer()
	var gas := _gas_pressed()
	var brk := _brake_pressed()
	var rev := _reverse_pressed()
	var hb := _handbrake_pressed()

	# Prioridades: freno de mano > freno > acelerador > reversa
	if hb or brk:
		gas = false
		rev = false

	var fwd := linear_velocity.dot(-global_basis.z)
	var spd := absf(fwd)

	steer_in = signf(steer_in) * pow(absf(steer_in), steer_curve)
	var sf := lerpf(1.0, steer_falloff, clampf(spd / 25.0, 0.0, 1.0))
	if hb:
		sf *= drift_steer_mult
	var target_steer := -steer_in * max_steer * sf
	var rate := steer_speed * (steer_return_mult if absf(steer_in) < 0.05 else 1.0)
	_steer = lerpf(_steer, target_steer, minf(rate * delta, 1.0))
	steering = _steer

	var force := mass * engine_per_kg
	var eng_t := 0.0
	var brake_t := 0.0

	if hb or brk:
		brake_t = max_brake
	elif gas:
		eng_t = force * pow(clampf(absf(_gas_amount()), 0.0, 1.0), throttle_curve) * clampf(1.0 - spd / engine_top_speed, 0.15, 1.0)
	elif rev:
		# REVERSA: empuja hacia atrás siempre (nunca frena). Si vas hacia
		# adelante, la fuerza contraria lo detiene y luego retrocede.
		var back_spd := absf(minf(fwd, 0.0))
		eng_t = -force * reverse_force_mult * clampf(1.0 - back_spd / reverse_speed, 0.25, 1.0)
	else:
		# freno motor: al soltar todo, el auto se arrastra suave (nada de patinar infinito)
		if fwd > 0.8:
			eng_t = -mass * engine_brake_per_kg
		elif fwd < -0.8:
			eng_t = mass * engine_brake_per_kg * 0.6

	if hb:
		eng_t = 0.0

	_eng_cur = lerpf(_eng_cur, eng_t, 1.0 - exp(-engine_smooth * delta))
	_brake_cur = lerpf(_brake_cur, brake_t, 1.0 - exp(-brake_smooth * delta))
	_throttle01 = clampf(absf(_eng_cur) / maxf(mass * engine_per_kg, 1.0), 0.0, 1.0) if eng_t >= 0.0 else 0.0
	_brake01 = clampf(_brake_cur / maxf(max_brake, 1.0), 0.0, 1.0)
	var _load := clampf(spd / maxf(engine_top_speed, 1.0) * 0.75 + _throttle01 * 0.35, 0.0, 1.0)
	_rpm01 = lerpf(_rpm01, _load, 1.0 - exp(-6.0 * delta))
	engine_force = _eng_cur
	brake = _brake_cur

	# la marcha se decide por tu INTENCIÓN (botones), no por la fuerza
	# resultante: antes, al pisar REVERSA yendo hacia adelante el script
	# frenaba... y el HUD marcaba Neutral aunque ibas a reversa.
	if hb:
		_gear = "P"
	elif rev:
		_gear = "R"
	elif gas:
		_gear = "D"
	elif brk and fwd > 0.5:
		_gear = "D"
	elif brk and fwd < -0.5:
		_gear = "R"
	else:
		_gear = "N"

	if _gear != _gear_shown:
		_gear_shown = _gear
		gear_changed.emit(_gear)

	_update_engine(spd, gas or rev)
	_update_tire_marks(spd, brk, rev, hb)

	if debug:
		_dbg_t += delta
		if _dbg_t >= debug_every:
			_dbg_t = 0.0
			print("[AUTO] motor=%.0f freno=%.1f fwd=%.2f vel=%.1f km/h marcha=%s contacto=%d/%d" % [
				_eng_cur, _brake_cur, fwd, spd * 3.6, _gear, _wheels_in_contact(), _wheels.size()])


# ============ ENTRADA ============

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("enter"):
		_on_enter_pressed()
		return
	if event.is_action_pressed("car_view"):
		_toggle_view()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H:
		# prueba visual del capó (tecla H): dóblalo / repáralo al instante
		_hood_target = 1.0 if _hood_target < 0.5 else 0.0
		_log("[CAPO] prueba H -> daño %.0f%%" % (_hood_target * 100.0))
		return
	if event is InputEventMouseMotion and driving and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rel := (event as InputEventMouseMotion).relative
		if _fp and Input.is_key_pressed(KEY_SHIFT):
			_pan(rel)
		else:
			_orbit(rel)
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			var role := _hit_role(e.position)
			if role == "":
				return
			if role == "view":
				_toggle_view()
				return
			if role == "enter":
				_on_enter_pressed()
				return
			if role == "cam" and _fp and _touch_has("cam"):
				role = "pan"
			_touch[e.index] = role
			if role == "joy":
				_joy_base = _joy_center()
				_joy_pos = e.position
		else:
			_touch.erase(e.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		var role: String = _touch.get(d.index, "")
		if role == "joy":
			_joy_pos = d.position
		elif role == "cam":
			_orbit(d.relative)
		elif role == "pan":
			_pan(d.relative)


func _hit_role(pos: Vector2) -> String:
	for b in _buttons():
		if pos.distance_to(b.c) <= b.r:
			return b.id
	if not driving:
		return ""
	if not _touch_has("joy") and pos.distance_to(_joy_center()) <= _joy_r_health() * 1.45:
		return "joy"
	return "cam"


func _buttons() -> Array:
	var s := _scr
	var out := []
	if driving:
		out.append({"id": "gas", "c": Vector2(s.x - 120, s.y - 150), "r": 70.0, "label": "GAS", "accent": ACC_GAS})
		out.append({"id": "brake", "c": Vector2(s.x - 290, s.y - 150), "r": 62.0, "label": "FRENO", "accent": ACC_BRAKE})
		out.append({"id": "rev", "c": Vector2(s.x - 440, s.y - 150), "r": 56.0, "label": "REVERSA", "accent": ACC_REV})
		out.append({"id": "hb", "c": Vector2(s.x - 120, s.y - 300), "r": 44.0, "label": "P", "accent": ACC_HB})
		out.append({"id": "view", "c": Vector2(s.x - 290, s.y - 300), "r": 44.0,
			"label": "1RA" if _fp else "3RA", "accent": ACC_VIEW})
		out.append({"id": "enter", "c": Vector2(s.x - 440, s.y - 300), "r": 44.0, "label": "BAJAR", "accent": ACC_EXIT})
	elif not _busy and _can_enter():
		out.append({"id": "enter", "c": Vector2(s.x * 0.5, s.y - 150), "r": 62.0, "label": "SUBIR", "accent": ACC_ENTER})
	return out


# ============ DIBUJO ============

func _draw_hud() -> void:
	# HUD CLÁSICO Y NATURAL: negro cálido + crema/ámbar, líneas finas,
	# aguja simple, nada de neones ni degradados llamativos.
	var font := ThemeDB.fallback_font
	var touch := DisplayServer.is_touchscreen_available()
	if driving:
		_draw_classic_cluster(font)
		_draw_joystick_classic()
		if touch:
			for btn in _buttons():
				_draw_btn_classic(btn.c, btn.r, btn.label, _touch_has(btn.id))
	elif touch and not _busy and _can_enter():
		for btn in _buttons():
			_draw_btn_classic(btn.c, btn.r, btn.label, false)


const HUD_INK := Color(0.10, 0.09, 0.08, 0.82)
const HUD_CREAM := Color(0.96, 0.91, 0.80, 0.96)
const HUD_DIM := Color(0.96, 0.91, 0.80, 0.45)
const HUD_AMBER := Color(0.92, 0.62, 0.20, 0.95)
const HUD_RED := Color(0.85, 0.25, 0.20, 0.95)


func _draw_classic_cluster(font: Font) -> void:
	var c := Vector2(_scr.x - 112, 108)
	var r := 66.0
	# carcasa del cluster
	_hud.draw_circle(c + Vector2(0, 4), r + 16.0, Color(0, 0, 0, 0.28))
	_hud.draw_circle(c, r + 16.0, HUD_INK)
	_hud.draw_arc(c, r + 15.0, 0.0, TAU, 72, Color(0.96, 0.91, 0.80, 0.22), 1.5, true)
	# velocímetro clásico: marcas cada 20 km/h con números cada 60
	var a0 := PI * 0.75
	var a1 := PI * 2.25
	var vmax := maxf(engine_top_speed * 3.6, 1.0)
	for kmh in range(0, int(vmax) + 1, 20):
		var tf := float(kmh) / vmax
		var aa := a0 + (a1 - a0) * tf
		var big: bool = kmh % 60 == 0
		var ir := r - (10.0 if big else 6.0)
		_hud.draw_line(c + Vector2(cos(aa), sin(aa)) * ir, c + Vector2(cos(aa), sin(aa)) * r, HUD_CREAM if big else HUD_DIM, 2.0 if big else 1.0, true)
		if big:
			var np := c + Vector2(cos(aa), sin(aa)) * (r - 22.0)
			_hud.draw_string(font, np + Vector2(-14, 5), "%d" % kmh, HORIZONTAL_ALIGNMENT_CENTER, 28, 11, HUD_DIM)
	# aguja (terracota clásica) + centro
	var na := a0 + (a1 - a0) * _speed_frac
	_hud.draw_line(c, c + Vector2(cos(na), sin(na)) * (r - 6.0), HUD_AMBER, 3.0, true)
	_hud.draw_circle(c, 6.0, HUD_CREAM)
	_hud.draw_circle(c, 3.0, HUD_INK)
	# digital discreto abajo del centro
	_hud.draw_string(font, c + Vector2(-40, 34), "%d" % int(_disp_speed * 3.6), HORIZONTAL_ALIGNMENT_CENTER, 80, 16, HUD_CREAM)
	_hud.draw_string(font, c + Vector2(-40, 46), "km/h", HORIZONTAL_ALIGNMENT_CENTER, 80, 9, HUD_DIM)
	# marchas: letras clásicas, activa cálida
	var names := ["R", "N", "D", "P"]
	var gw := 118.0
	var grect := Rect2(c.x - gw * 0.5, c.y + r + 26.0, gw, 24.0)
	_hud.draw_rect(grect, HUD_INK)
	_hud.draw_rect(grect, Color(0.96, 0.91, 0.80, 0.20), false, 1.0)
	var cw := gw / 4.0
	for i in names.size():
		var g: String = names[i]
		var on := _gear == g
		var cell := Rect2(grect.position.x + i * cw, grect.position.y + 3.0, cw, grect.size.y - 6.0)
		if on:
			var col := HUD_RED if g == "P" else (HUD_AMBER if g != "R" else Color(0.95, 0.80, 0.45, 0.95))
			_hud.draw_string(font, cell.position + Vector2(0, 14), g, HORIZONTAL_ALIGNMENT_CENTER, cell.size.x, 13, col)
		else:
			_hud.draw_string(font, cell.position + Vector2(0, 14), g, HORIZONTAL_ALIGNMENT_CENTER, cell.size.x, 13, HUD_DIM)
	# tacómetro fino bajo el velocímetro (sin texto)
	if hud_show_rpm:
		var rr2 := Rect2(c.x - 52.0, c.y + r + 58.0, 104.0, 6.0)
		_hud.draw_rect(rr2, Color(0.10, 0.09, 0.08, 0.55))
		var fw := rr2.size.x * clampf(_rpm01, 0.0, 1.0)
		if fw > 1.0:
			_hud.draw_rect(Rect2(rr2.position, Vector2(fw, rr2.size.y)), HUD_AMBER if _rpm01 < 0.75 else HUD_RED)
		for i2 in range(1, 6):
			var lx := rr2.position.x + rr2.size.x * float(i2) / 6.0
			_hud.draw_line(Vector2(lx, rr2.position.y), Vector2(lx, rr2.position.y + rr2.size.y), Color(0, 0, 0, 0.35), 1.0, true)
	# pedales laterales clásicos (barras finas crema/ámbar)
	if hud_show_bars:
		_draw_vbar_classic(Vector2(c.x - r - 52.0, c.y - 40.0), 92.0, _throttle01, HUD_AMBER)
		_draw_vbar_classic(Vector2(c.x - r - 24.0, c.y - 40.0), 92.0, _brake01, HUD_RED)


func _draw_vbar_classic(pos: Vector2, h: float, frac: float, col: Color) -> void:
	var rect := Rect2(pos, Vector2(14.0, h))
	_hud.draw_rect(rect, Color(0.10, 0.09, 0.08, 0.60))
	_hud.draw_rect(rect, Color(0.96, 0.91, 0.80, 0.18), false, 1.0)
	var fh := rect.size.y * clampf(frac, 0.0, 1.0)
	if fh > 1.0:
		_hud.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - fh), Vector2(rect.size.x, fh)), col)


func _draw_joystick_classic() -> void:
	# fijo local, estilo clásico: aro fino crema, knob discreto.
	var base := _joy_center()
	var r: float = _joy_r_health()
	var active := _touch_has("joy")
	var knob := base
	if active:
		knob = base + (_joy_pos - base).limit_length(r)
	_hud.draw_circle(base + Vector2(0, 4), r, Color(0, 0, 0, 0.25))
	_hud.draw_circle(base, r, Color(0.10, 0.09, 0.08, 0.55))
	_hud.draw_arc(base, r, 0.0, TAU, 64, Color(0.96, 0.91, 0.80, 0.30 if active else 0.18), 1.5, true)
	_hud.draw_line(base + Vector2(-r + 10.0, 0), base + Vector2(-r * 0.5, 0), HUD_DIM, 2.0, true)
	_hud.draw_line(base + Vector2(r - 10.0, 0), base + Vector2(r * 0.5, 0), HUD_DIM, 2.0, true)
	if active:
		_hud.draw_line(base, knob, Color(0.96, 0.91, 0.80, 0.35), 2.0, true)
	_hud.draw_circle(knob + Vector2(0, 3), r * 0.34, Color(0, 0, 0, 0.30))
	_hud.draw_circle(knob, r * 0.34, Color(0.96, 0.91, 0.80, 0.16))
	_hud.draw_arc(knob, r * 0.34, 0.0, TAU, 44, Color(0.96, 0.91, 0.80, 0.60), 1.5, true)


func _draw_btn_classic(c: Vector2, r: float, label: String, on: bool) -> void:
	# botón clásico: disco negro cálido, aro crema fino, letra crema.
	# Al presionarlo, el aro se vuelve ámbar (no neón).
	var font := ThemeDB.fallback_font
	var rr := r * (1.0 + 0.03 * sin(_time * hint_pulse_speed) if not driving else 1.0)
	_hud.draw_circle(c + Vector2(0, 4), rr, Color(0, 0, 0, 0.28))
	_hud.draw_circle(c, rr, HUD_INK)
	var ring := HUD_AMBER if on else Color(0.96, 0.91, 0.80, 0.35)
	_hud.draw_arc(c, rr - 1.5, 0.0, TAU, 60, ring, 2.0, true)
	if _draw_btn_glyph(c, rr * 0.38, label):
		_hud.draw_string(font, Vector2(c.x - rr, c.y + rr * 0.55), label, HORIZONTAL_ALIGNMENT_CENTER, rr * 2, int(rr * 0.19), HUD_DIM)
	else:
		var fs := int(rr * 0.28) if label.length() <= 2 else int(rr * 0.21)
		_hud.draw_string(font, Vector2(c.x - rr, c.y + fs * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, rr * 2, fs, HUD_CREAM)


func _draw_btn_glyph(c: Vector2, sz: float, label: String) -> bool:
	var col := HUD_CREAM
	var o := c + Vector2(0, -sz * 0.30)
	match label:
		"GAS":
			_hud.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -sz * 0.6), o + Vector2(-sz * 0.7, sz * 0.45), o + Vector2(sz * 0.7, sz * 0.45)]), col)
		"FRENO":
			_hud.draw_colored_polygon(PackedVector2Array([o + Vector2(0, sz * 0.6), o + Vector2(-sz * 0.7, -sz * 0.45), o + Vector2(sz * 0.7, -sz * 0.45)]), col)
		"REVERSA":
			_hud.draw_colored_polygon(PackedVector2Array([o + Vector2(-sz * 0.6, 0), o + Vector2(sz * 0.55, -sz * 0.6), o + Vector2(sz * 0.55, sz * 0.6)]), col)
		"P":
			_hud.draw_circle(o, sz * 0.40, col)
		"SUBIR":
			_hud.draw_colored_polygon(PackedVector2Array([o + Vector2(sz * 0.7, 0), o + Vector2(-sz * 0.5, -sz * 0.55), o + Vector2(-sz * 0.5, sz * 0.55)]), col)
		"BAJAR":
			_hud.draw_colored_polygon(PackedVector2Array([o + Vector2(0, sz * 0.65), o + Vector2(-sz * 0.6, -sz * 0.3), o + Vector2(-sz * 0.22, -sz * 0.3), o + Vector2(-sz * 0.22, -sz * 0.65), o + Vector2(sz * 0.22, -sz * 0.65), o + Vector2(sz * 0.22, -sz * 0.3), o + Vector2(sz * 0.6, -sz * 0.3)]), col)
		_:
			return false
	return true
