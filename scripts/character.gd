extends CharacterBody3D

# ============ ARMA Y CINTURA (solo para granadas) ============
@export var holster_marker: Node3D
@export var weapon_path: NodePath
@export var holster_speed := 4.0
@export var rearm_speed := 7.0
@export var grenade_return_delay := 0.12

# ============ MARKER DE LA BOCA ============
@export var muzzle_path: NodePath
@export var muzzle_axis := Vector3(0, 0, 1)
@export var shot_from_arrow := false

# ============ SALTO ============
@export var jump_velocity := 4.6
@export var air_frame := 0.2

# ============ MUNICIÓN ============
@export var mag_size := 60
@export var reserve_start := 9999
@export var reload_blend := 6.0

# ============ DISPARO SEGURO ============
@export var fire_ready_raise := 0.95
@export var min_barrel_pitch_deg := -28.0
@export var ground_check_len := 1.6
@export var debug_ready := false

# ============ ARMA ============
@export var fire_rate := 0.1
@export var max_range := 300.0
@export var min_convergence := 0.5
@export var aim_speed := 10.0
@export var move_blend_speed := 8.0

# ============ GRANADAS ============
@export var grenade_count := 3
@export var grenade_release := 0.42
@export var grenade_speed := 13.0
@export var grenade_fuse := 2.2
@export var grenade_cooldown := 1.5
@export var blast_radius := 12.0
@export var grenade_trauma := 0.7

# ============ ATURDIMIENTO ============
@export var stun_radius := 5.5
@export var stun_max := 3.0
@export var blur_max := 1.0

# ============ MOVIMIENTO ============
const WALK_SPEED := 2.5
const RUN_SPEED := 5.0
const RUN_THRESHOLD := 0.75
const MOVE_TURN_SPEED := 12.0
const JOY_DEADZONE := 0.15
@export var ads_move_mult := 0.55
@export var body_aim_turn := 6.0

# ============ VISTA Y GIROSCOPIO ============
const LOOK_SENS := 0.006
const MAX_PITCH := 1.22
const GYRO_DEADZONE := 0.03
@export var ads_look_mult := 0.5
@export var use_gyro := true
@export var gyro_sens := 0.8
@export var gyro_yaw_sign := -1.0
@export var gyro_pitch_sign := -1.0

# ============ CÁMARA (solo FOV y temblor; la posición NO se toca) ============
@export var game_camera: Camera3D
@export var hip_fov := 75.0
@export var ads_fov := 55.0
@export var sprint_fov_add := 4.0
@export var fov_speed := 12.0
@export var shot_trauma := 0.18
@export var shake_angle := 0.035
@export var shake_decay := 1.8
@export var fov_kick := 3.0

# ============ RETROCESO Y DISPERSIÓN ============
@export var recoil_up := 0.02
@export var ads_recoil_mult := 0.6
@export var recoil_recover := 6.0
@export var spread_hip := 0.04
@export var spread_ads := 0.004
@export var spread_move := 0.025
@export var spread_run := 0.05
@export var spread_per_shot := 0.006
@export var spread_max := 0.09
@export var spread_recover := 1.8

# ============ COLUMNA ============
@export var auto_waist := true
@export var waist_pitch_share := 0.5
@export var waist_pitch_sign := 1.0
@export var waist_max_deg := 30.0

# ============ SONIDO Y FX ============
@export var shot_sound: AudioStream
@export var reload_sound: AudioStream
@export var shot_volume_db := -2.0
@export var sound_pool_size := 6
@export var flash_time := 0.045
@export var tracer_time := 0.05
@export var tracer_color := Color(1.0, 0.9, 0.6, 0.8)
@export var impact_color := Color(1.0, 0.75, 0.35)
@export var spark_amount := 28
@export var spark_size := Vector2(0.035, 0.16)
@export var spark_speed := 6.5
@export var smoke_enabled := true
@export var smoke_every_n := 3
@export var smoke_pool_size := 8
@export var smoke_life := 1.6
@export var smoke_density := 0.9

# ============ ROOT ============
@export var lock_root_bone := true

# ============ HUD ============
# Opcional: texturas PNG por icono. Claves: bullet, rifle, jump, sprint, reload, grenade
@export var icon_textures: Dictionary = {}

# ============ POSES ============
const FIRE_FRAME := 0.38
@export var upper_twist_quat := Quaternion(-0.5, 0.0, 0.0, 1.0)
@export var spine_lift_quat := Quaternion(0.0, 0.0, -0.1, 1.0)

# ============ ANIMACIONES DEL GLB ============
const ANIM_IDLE := &"IDLE_armed"
const ANIM_WALK := &"WALK_armed"
const ANIM_RUN := &"run_armed"
const ANIM_FIRE := &"RIFLE_fire"
const ANIM_RELOAD := &"RIFLE_load"
const ANIM_JUMP_LAUNCH := &"JUMP_launch"
const ANIM_JUMP_AIR := &"JUMP_glide"
const ANIM_JUMP_LAND := &"JUMP_land"
const ANIM_GRENADE := &"WEAPON_throw"
const ANIM_CAR_OPEN := &"CAR_open_LHS"
const ANIM_CAR_CLOSE := &"CAR_closedoor_LHS"
const ANIM_CAR_SIT := &"CAR_sit"
const POSE_HOLD := &"AimHold"
const POSE_AIR := &"AirPose"
const BLEND_TIME := 0.15
const JUMP_XFADE := 0.08

const ROOT_BONE := "Root"
const TWIST_BONE := "Spine"
const WAIST_BONE := "Spine"
const UPPER_BONES := [
	"Spine", "Spine1", "Neck", "Head", "Jaw", "L Brow", "R Brow",
	"Bip01 L Clavicle", "L UpperArm", "L ForeArm", "L Hand", "L Finger", "L Finger01",
	"Bip01 R Clavicle", "R UpperArm", "R ForeArm", "R Hand", "R Finger", "R Finger01",
]

# Fases del salto
const J_NONE := 0
const J_LAUNCH := 1
const J_AIR := 2
const J_LAND := 3

# Fases de la granada
const G_IDLE := 0
const G_HOLSTER := 1
const G_THROW := 2
const G_RETURN := 3

const BLUR_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * (2.0 + 9.0 * strength);
	vec3 c = texture(screen_tex, SCREEN_UV).rgb * 0.2;
	c += texture(screen_tex, SCREEN_UV + vec2(px.x, 0.0)).rgb * 0.2;
	c += texture(screen_tex, SCREEN_UV - vec2(px.x, 0.0)).rgb * 0.2;
	c += texture(screen_tex, SCREEN_UV + vec2(0.0, px.y)).rgb * 0.2;
	c += texture(screen_tex, SCREEN_UV - vec2(0.0, px.y)).rgb * 0.2;
	vec3 base = texture(screen_tex, SCREEN_UV).rgb;
	float vig = smoothstep(0.2, 0.75, length(SCREEN_UV - vec2(0.5))) * strength;
	COLOR = vec4(mix(base, c, strength) * (1.0 - vig * 0.7), 1.0);
}
"""

# HUD sobrio
const HUD_FILL := Color(0.06, 0.07, 0.09, 0.45)
const HUD_FILL_ON := Color(1, 1, 1, 0.22)
const HUD_RIM := Color(1, 1, 1, 0.20)
const HUD_INK := Color(1, 1, 1, 0.92)
const HUD_DIM := Color(1, 1, 1, 0.45)
const HUD_OK := Color(0.55, 0.95, 0.65, 0.95)
const HUD_BAD := Color(1.0, 0.42, 0.38, 0.95)

@onready var view_y: Node3D = $view_y
@onready var view_x: Node3D = $view_y/view_x
@onready var body: Node3D = $body

var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var anim_tree: AnimationTree
var _playback: AnimationNodeStateMachinePlayback
var _root_lock: RootLock
var _freeze: SpineFreeze
var _twist: UpperTwist
var _waist: WaistAim
var _muzzle: Node3D
var _muzzle_ok := false
var camera: Camera3D
var _cam_base_rot := Vector3.ZERO
var _cam_base_set := false
var _names := {}
var _ready_ok := false
var _car_lock := false
var _saved_layer := 1
var _saved_mask := 1

var _spine_rot := Quaternion.IDENTITY
var _spine_pos := Vector3.ZERO
var _has_spine_pos := false

var _req := {"reload": false, "grenade": false, "jump": false}
var _held := {"fire": false, "aim": false, "sprint": false}
var _touch := {}
var _joy_pos := Vector2.ZERO

var _target_yaw := 0.0
var _target_pitch := 0.0
var _recoil_debt := 0.0
var _aiming_now := false

var _jump := J_NONE
var _jump_t := 0.0
var _air_t := 0.0
var _raise := 0.0
var _ads_w := 0.0
var _move_w := 0.0
var _sprint_w := 0.0

# Arma y granada
var _weapon: Node3D
var _weapon_home: Node3D
var _weapon_home_local := Transform3D.IDENTITY
var _gstate := G_IDLE
var _w_t := 0.0
var _w_from := Transform3D.IDENTITY
var _throw_t := 0.0
var _return_at := 0.0
var _grenade_released := false
var _grenade_cd := 0.0

# Disparo
var _cooldown := 0.0
var _spread_heat := 0.0
var _fire_ready := false
var _last_reason := ""
var _smoke_shots := 0

# Cámara y aturdimiento
var _trauma := 0.0
var _shake_t := 0.0
var _fov_kick_now := 0.0
var _stun_t := 0.0
var _stun_strength := 0.0
var _blur_cur := 0.0
var _blur_layer: CanvasLayer
var _blur_rect: ColorRect
var _blur_mat: ShaderMaterial

# Munición
var mag := 0
var reserve := 0
var grenades_left := 0
var _reloading := false
var _reload_t := 0.0
var _reload_w := 0.0

# FX
var _fx_root: Node3D
var _flash_mesh: MeshInstance3D
var _flash_light: OmniLight3D
var _flash_t := 0.0
var _shot_pool: Array = []
var _shot_idx := 0
var _reload_sfx: AudioStreamPlayer
var _boom_sfx: AudioStreamPlayer
var _impact: CPUParticles3D
var _dust: CPUParticles3D
var _streak_quad: QuadMesh
var _dot_quad: QuadMesh
var _tracer_mesh: ImmediateMesh
var _tracer_node: MeshInstance3D
var _tracer_t := 0.0
var _smoke_root: Node3D
var _smoke: Array = []
var _smoke_idx := 0

var _hud: Control


func _ready() -> void:
	skeleton = find_child("Skeleton3D", true, false) as Skeleton3D
	anim_player = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if skeleton == null or anim_player == null:
		push_error("Dentro de Character debe haber un Skeleton3D y un AnimationPlayer")
		return

	add_to_group("player")
	_clean_leftovers()
	_muzzle = _find_muzzle()
	_muzzle_ok = _muzzle != null
	_find_weapon()

	_add_mouse_action("fire", MOUSE_BUTTON_LEFT)
	_add_mouse_action("aim", MOUSE_BUTTON_RIGHT)
	_add_key_action("reload", KEY_R)
	_add_key_action("grenade", KEY_G)

	_resolve_names()
	_prepare_poses()
	if not _build_animation_tree():
		return

	if lock_root_bone:
		_root_lock = RootLock.new()
		_root_lock.bone_name = ROOT_BONE
		skeleton.add_child(_root_lock)

	_freeze = SpineFreeze.new()
	_freeze.bone_name = TWIST_BONE
	skeleton.add_child(_freeze)

	_twist = UpperTwist.new()
	_twist.bone_name = TWIST_BONE
	skeleton.add_child(_twist)

	_waist = WaistAim.new()
	_waist.bone_name = WAIST_BONE
	skeleton.add_child(_waist)

	_opaque_materials()
	_ensure_camera()
	_build_fx()
	_build_smoke_pool()
	_build_blur_overlay()
	_build_hud()

	mag = mag_size
	reserve = reserve_start
	grenades_left = grenade_count
	_target_yaw = view_y.rotation.y
	_target_pitch = view_x.rotation.x

	_ready_ok = true
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ============ API PARA LA TROCA ============

func car_lock(on: bool) -> void:
	_car_lock = on
	velocity = Vector3.ZERO
	_jump = J_NONE
	_raise = 0.0
	_stun_t = 0.0
	if on:
		_saved_layer = collision_layer
		_saved_mask = collision_mask
		collision_layer = 0
		collision_mask = 0
	else:
		collision_layer = _saved_layer
		collision_mask = _saved_mask
	if _hud != null:
		_hud.visible = not on


func car_play(state: String) -> void:
	_play_state(state)


func car_show_body(on: bool) -> void:
	body.visible = on


func car_place(pos: Vector3, yaw: float) -> void:
	global_position = pos
	body.rotation.y = yaw


# ============ RIG ============

class RootLock extends SkeletonModifier3D:
	var bone_name := "Root"
	var _bone := -1

	func _process_modification_with_delta(_delta: float) -> void:
		var skel := get_skeleton()
		if skel == null:
			return
		if _bone == -1:
			_bone = skel.find_bone(bone_name)
			if _bone == -1:
				return
		var rest := skel.get_bone_rest(_bone)
		skel.set_bone_pose_position(_bone, rest.origin)
		skel.set_bone_pose_rotation(_bone, rest.basis.get_rotation_quaternion())
		skel.set_bone_pose_scale(_bone, rest.basis.get_scale())


# ============ CÁMARA ============

func _ensure_camera() -> void:
	if game_camera != null:
		camera = game_camera
	elif camera == null:
		camera = get_viewport().get_camera_3d()
	if camera != null and not _cam_base_set:
		_cam_base_rot = camera.rotation
		_cam_base_set = true


# Solo cambia FOV y un temblor de rotación. La posición de la cámara la defines tú.
func _update_camera_fx(delta: float) -> void:
	if camera == null:
		return
	var fov_target := lerpf(hip_fov, ads_fov, _ads_w) + sprint_fov_add * _sprint_w + _fov_kick_now
	camera.fov = lerpf(camera.fov, fov_target, minf(fov_speed * delta, 1.0))
	camera.rotation = _cam_base_rot + _shake_euler()


func _shake_euler() -> Vector3:
	var amount := _trauma * _trauma
	if amount <= 0.0001:
		return Vector3.ZERO
	return Vector3(
		sin(_shake_t * 1.3 + 0.4) * 0.8 + sin(_shake_t * 3.1) * 0.2,
		sin(_shake_t * 1.7) * 0.6 + sin(_shake_t * 2.9 + 1.2) * 0.4,
		sin(_shake_t * 2.3 + 2.0) * 0.8) * shake_angle * amount


func _update_camera_shake(delta: float) -> void:
	_trauma = maxf(_trauma - shake_decay * delta, 0.0)
	_fov_kick_now = lerpf(_fov_kick_now, 0.0, minf(10.0 * delta, 1.0))
	_shake_t += delta * 45.0


func _add_trauma(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)
	_fov_kick_now = minf(_fov_kick_now + fov_kick, fov_kick * 2.0)


func _cam_basis() -> Basis:
	return camera.global_basis if camera != null else view_x.global_basis


func _cam_origin() -> Vector3:
	return camera.global_position if camera != null else view_x.global_position


func _cam_forward() -> Vector3:
	return -_cam_basis().z


func _opaque_materials() -> void:
	for n in body.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var bm := mi.get_active_material(i) as BaseMaterial3D
			if bm != null:
				bm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED


# ============ MARKER Y ARMA ============

func _find_muzzle() -> Node3D:
	if not muzzle_path.is_empty():
		var n := get_node_or_null(muzzle_path) as Node3D
		if n != null:
			return n
	for m in find_children("*", "Marker3D", true, false):
		var lname := String(m.name).to_lower()
		if "muzzle" in lname or "marker" in lname or "cañ" in lname or "boca" in lname:
			return m as Node3D
	push_warning("No encontré el Marker3D de la boca del cañón.")
	return null


func _muzzle_pos() -> Vector3:
	return _muzzle.global_position if _muzzle_ok else _cam_origin()


func _barrel_dir() -> Vector3:
	if not _muzzle_ok:
		return _cam_forward()
	return (_muzzle.global_basis * muzzle_axis).normalized()


func _find_weapon() -> void:
	if not weapon_path.is_empty():
		_weapon = get_node_or_null(weapon_path) as Node3D
	if _weapon == null:
		_weapon = find_child("m4", true, false) as Node3D
	if _weapon != null and _weapon.get_parent() is Node3D:
		_weapon_home = _weapon.get_parent() as Node3D
		_weapon_home_local = _weapon.transform
	else:
		_weapon = null
		push_warning("No encontré el arma. Asigna weapon_path.")


func _clean_leftovers() -> void:
	for t in find_children("*", "AnimationTree", true, false):
		t.active = false
		t.queue_free()
	for c in skeleton.get_children():
		if c is SkeletonModifier3D:
			c.queue_free()


func _add_mouse_action(action: StringName, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _add_key_action(action: StringName, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.keycode = key
	InputMap.action_add_event(action, ev)


# ============ ANIMACIONES ============

func _resolve_names() -> void:
	var list := [ANIM_IDLE, ANIM_WALK, ANIM_RUN, ANIM_FIRE, ANIM_RELOAD,
		ANIM_JUMP_LAUNCH, ANIM_JUMP_AIR, ANIM_JUMP_LAND, ANIM_GRENADE,
		ANIM_CAR_OPEN, ANIM_CAR_CLOSE, ANIM_CAR_SIT]
	var loops := [ANIM_IDLE, ANIM_WALK, ANIM_RUN, ANIM_CAR_SIT]
	for key in list:
		var real := _resolve(key)
		_names[key] = real
		if anim_player.has_animation(real):
			var a := anim_player.get_animation(real)
			a.loop_mode = Animation.LOOP_LINEAR if key in loops else Animation.LOOP_NONE
		else:
			push_error("No existe la animación: " + String(key))


func _resolve(short_name: StringName) -> StringName:
	if anim_player.has_animation(short_name):
		return short_name
	for full in anim_player.get_animation_list():
		if String(full).ends_with("/" + String(short_name)):
			return full
	return short_name


func _src(key: StringName) -> Animation:
	var real: StringName = _names.get(key, key)
	if anim_player.has_animation(real):
		return anim_player.get_animation(real)
	return null


func _anim_len(key: StringName) -> float:
	var a := _src(key)
	return a.length if a != null else 0.3


func _get_or_create_library() -> AnimationLibrary:
	var lib := anim_player.get_animation_library(&"")
	if lib == null:
		lib = AnimationLibrary.new()
		anim_player.add_animation_library(&"", lib)
	return lib


func _store_anim(key: StringName, anim: Animation) -> void:
	var lib := _get_or_create_library()
	if lib.has_animation(key):
		lib.remove_animation(key)
	lib.add_animation(key, anim)


# Pose de UN cuadro. Con bones vacío copia todos los huesos.
func _pose_anim(src: Animation, t: float, bones: Array, capture := false) -> Animation:
	var out := Animation.new()
	out.length = 0.1
	out.loop_mode = Animation.LOOP_NONE
	for i in src.get_track_count():
		var path := src.track_get_path(i)
		if path.get_subname_count() == 0:
			continue
		var bone := String(path.get_subname(0))
		if not bones.is_empty() and not (bone in bones):
			continue
		var ty := src.track_get_type(i)
		var ni := out.add_track(ty)
		out.track_set_path(ni, path)
		match ty:
			Animation.TYPE_ROTATION_3D:
				var q := src.rotation_track_interpolate(i, t).normalized()
				out.rotation_track_insert_key(ni, 0.0, q)
				if capture and bone == TWIST_BONE:
					_spine_rot = q
			Animation.TYPE_POSITION_3D:
				var p := src.position_track_interpolate(i, t)
				out.position_track_insert_key(ni, 0.0, p)
				if capture and bone == TWIST_BONE:
					_spine_pos = p
					_has_spine_pos = true
			Animation.TYPE_SCALE_3D:
				out.scale_track_insert_key(ni, 0.0, src.scale_track_interpolate(i, t))
	return out


func _prepare_poses() -> void:
	var fire := _src(ANIM_FIRE)
	if fire != null:
		_store_anim(POSE_HOLD, _pose_anim(fire, FIRE_FRAME, UPPER_BONES, true))
	var jump_air := _src(ANIM_JUMP_AIR)
	if jump_air != null:
		_store_anim(POSE_AIR, _pose_anim(jump_air, air_frame, []))


func _add_filter_bones(node, anim_name: StringName, bones: Array) -> void:
	if not anim_player.has_animation(anim_name):
		return
	var anim := anim_player.get_animation(anim_name)
	for i in anim.get_track_count():
		var path := anim.track_get_path(i)
		if path.get_subname_count() > 0 and String(path.get_subname(0)) in bones:
			node.set_filter_path(path, true)


# Locomoción (idle, walk, run, salto, puerta del auto) -> apuntar (torso)
#   -> recarga (torso) -> granada (torso)

func _build_animation_tree() -> bool:
	var sm := AnimationNodeStateMachine.new()
	var anims := {
		"idle": _names[ANIM_IDLE],
		"walk": _names[ANIM_WALK],
		"run": _names[ANIM_RUN],
		"jump_launch": _names[ANIM_JUMP_LAUNCH],
		"jump_air": POSE_AIR,
		"jump_land": _names[ANIM_JUMP_LAND],
		"car_open": _names[ANIM_CAR_OPEN],
		"car_close": _names[ANIM_CAR_CLOSE],
		"car_sit": _names[ANIM_CAR_SIT],
	}
	for st in anims:
		var n := AnimationNodeAnimation.new()
		n.animation = anims[st]
		sm.add_node(String(st), n)

	var keys := anims.keys()
	for a in keys:
		for b in keys:
			if a == b:
				continue
			var t := AnimationNodeStateMachineTransition.new()
			t.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
			var is_jump := String(a).begins_with("jump") or String(b).begins_with("jump")
			t.xfade_time = JUMP_XFADE if is_jump else BLEND_TIME
			sm.add_transition(String(a), String(b), t)

	var hold := AnimationNodeAnimation.new()
	hold.animation = POSE_HOLD
	var aim := AnimationNodeBlend2.new()
	aim.filter_enabled = true
	_add_filter_bones(aim, POSE_HOLD, UPPER_BONES)

	var reload_anim := AnimationNodeAnimation.new()
	reload_anim.animation = _names[ANIM_RELOAD]
	var reload := AnimationNodeOneShot.new()
	reload.filter_enabled = true
	reload.fadein_time = 0.08
	reload.fadeout_time = 0.12
	_add_filter_bones(reload, _names[ANIM_RELOAD], UPPER_BONES)

	var grenade_anim := AnimationNodeAnimation.new()
	grenade_anim.animation = _names[ANIM_GRENADE]
	var grenade := AnimationNodeOneShot.new()
	grenade.filter_enabled = true
	grenade.fadein_time = 0.06
	grenade.fadeout_time = 0.15
	_add_filter_bones(grenade, _names[ANIM_GRENADE], UPPER_BONES)

	var root := AnimationNodeBlendTree.new()
	root.add_node("Locomotion", sm)
	root.add_node("Hold", hold)
	root.add_node("Aim", aim)
	root.add_node("ReloadAnim", reload_anim)
	root.add_node("Reload", reload)
	root.add_node("GrenadeAnim", grenade_anim)
	root.add_node("Grenade", grenade)
	root.connect_node("Aim", 0, "Locomotion")
	root.connect_node("Aim", 1, "Hold")
	root.connect_node("Reload", 0, "Aim")
	root.connect_node("Reload", 1, "ReloadAnim")
	root.connect_node("Grenade", 0, "Reload")
	root.connect_node("Grenade", 1, "GrenadeAnim")
	root.connect_node("output", 0, "Grenade")

	anim_tree = AnimationTree.new()
	anim_tree.name = "AnimTreeScript"
	anim_tree.tree_root = root
	body.add_child(anim_tree)
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	anim_tree.active = true

	_playback = anim_tree.get("parameters/Locomotion/playback")
	if _playback == null:
		push_error("No se pudo obtener el playback de la locomoción")
		return false
	_playback.start("idle")
	return true


func _get_playback() -> void:
	if _playback == null and anim_tree != null:
		var pb = anim_tree.get("parameters/Locomotion/playback")
		if pb is AnimationNodeStateMachinePlayback:
			_playback = pb
			_playback.start("idle")


func _play_state(state: String) -> void:
	if _playback != null:
		_playback.travel(state)


# ============ SALTO ============

func _set_jump(phase: int) -> void:
	_jump = phase
	_air_t = 0.0
	match phase:
		J_LAUNCH:
			_jump_t = _anim_len(ANIM_JUMP_LAUNCH)
			_play_state("jump_launch")
		J_AIR:
			_play_state("jump_air")
		J_LAND:
			_jump_t = _anim_len(ANIM_JUMP_LAND)
			_play_state("jump_land")


func _update_jump(delta: float, grounded: bool) -> void:
	match _jump:
		J_LAUNCH:
			_jump_t -= delta
			if _jump_t <= 0.0:
				_set_jump(J_AIR)
		J_AIR:
			_air_t += delta
			if grounded and velocity.y <= 0.0 and _air_t > 0.15:
				_set_jump(J_LAND)
		J_LAND:
			_jump_t -= delta
			if _jump_t <= 0.0:
				_set_jump(J_NONE)


# ============ ENTRADA ============

func _input(event: InputEvent) -> void:
	if _car_lock:
		return
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_drag(event)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.relative)


func _on_touch(e: InputEventScreenTouch) -> void:
	var s := get_viewport().get_visible_rect().size
	if e.pressed:
		var role := ""
		for b in _buttons(s):
			if e.position.distance_to(b.c) <= b.r:
				role = b.id
				break
		if role == "":
			var g := _joy_geom(s)
			if not _touch_has("joy") and e.position.distance_to(g[0]) <= g[1] * 1.6:
				role = "joy"
				_joy_pos = e.position
			elif e.position.x > s.x * 0.5 and not _touch_has("look"):
				role = "look"
			else:
				return
		_touch[e.index] = role
		if _req.has(role):
			_req[role] = true
		elif _held.has(role):
			_held[role] = true
	else:
		var role: String = _touch.get(e.index, "")
		_touch.erase(e.index)
		if _held.has(role):
			_held[role] = false


func _on_drag(e: InputEventScreenDrag) -> void:
	var role: String = _touch.get(e.index, "")
	if role == "look":
		_look(e.relative)
	elif role == "joy":
		_joy_pos = e.position


func _look(rel: Vector2) -> void:
	var k := LOOK_SENS * (ads_look_mult if _aiming_now else 1.0)
	_target_yaw -= rel.x * k
	_target_pitch = clampf(_target_pitch - rel.y * k, -MAX_PITCH, MAX_PITCH)


func _apply_gyro(delta: float) -> void:
	if not use_gyro or not _aiming_now or not DisplayServer.is_touchscreen_available():
		return
	var g := Input.get_gyroscope()
	if Vector2(g.x, g.y).length() < GYRO_DEADZONE:
		return
	_target_yaw += g.y * gyro_yaw_sign * gyro_sens * delta
	_target_pitch = clampf(_target_pitch + g.x * gyro_pitch_sign * gyro_sens * delta, -MAX_PITCH, MAX_PITCH)


func _touch_has(role: String) -> bool:
	return _touch.values().has(role)


func _joy_geom(s: Vector2) -> Array:
	var r := minf(s.x, s.y) * 0.12
	return [Vector2(r * 1.4, s.y - r * 1.4), r]


func _read_stick() -> Vector2:
	if _touch_has("joy"):
		var s := get_viewport().get_visible_rect().size
		var g := _joy_geom(s)
		var v: Vector2 = ((_joy_pos - g[0]) / g[1]).limit_length(1.0)
		return v if v.length() > JOY_DEADZONE else Vector2.ZERO
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")


# ============ MOVIMIENTO PRINCIPAL ============

func _physics_process(delta: float) -> void:
	if not _ready_ok or _car_lock:
		return
	_get_playback()
	_ensure_camera()

	var grounded := is_on_floor()
	var live := _stun_t <= 0.0
	if not live:
		_stun_t = maxf(_stun_t - delta, 0.0)
	_update_blur(delta)

	var stick := _read_stick() if live else Vector2.ZERO
	var moving := stick.length() > 0.01

	var jump_req: bool = live and (_req.jump or Input.is_action_just_pressed("ui_accept"))
	var reload_req: bool = live and (_req.reload or Input.is_action_just_pressed("reload"))
	var grenade_req: bool = live and (_req.grenade or Input.is_action_just_pressed("grenade"))
	_req.jump = false
	_req.reload = false
	_req.grenade = false

	var sprint_in: bool = live and (_held.sprint or stick.length() > RUN_THRESHOLD) and moving
	var aim_in: bool = live and (_held.aim or Input.is_action_pressed("aim"))
	var fire_in: bool = live and (_held.fire or Input.is_action_pressed("fire"))

	if jump_req and grounded and _jump == J_NONE and not _grenade_busy():
		velocity.y = jump_velocity
		_set_jump(J_LAUNCH)

	if not grounded:
		velocity += get_gravity() * delta
		if _jump == J_NONE or _jump == J_LAND:
			_set_jump(J_AIR)

	var airborne := _jump != J_NONE or not grounded
	var sprinting := sprint_in and not airborne

	var direction: Vector3 = (view_y.global_basis * Vector3(stick.x, 0, stick.y)).normalized()
	var speed := RUN_SPEED if sprinting else WALK_SPEED
	if aim_in and not sprinting:
		speed *= ads_move_mult
	var target_v := direction * speed if moving else Vector3.ZERO
	var k := 3.0 if airborne else 18.0
	var blend := 1.0 - exp(-k * delta)
	velocity.x = lerpf(velocity.x, target_v.x, blend)
	velocity.z = lerpf(velocity.z, target_v.z, blend)

	if (aim_in or fire_in) and not sprinting:
		body.rotation.y = lerp_angle(body.rotation.y, _camera_yaw(), body_aim_turn * delta)
	elif moving:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(-direction.x, -direction.z), MOVE_TURN_SPEED * delta)

	move_and_slide()
	_update_jump(delta, is_on_floor())

	if _jump == J_NONE:
		var st := "idle"
		if moving:
			st = "run" if sprinting else "walk"
		_play_state(st)

	# Granada: única acción que mueve el arma
	_grenade_cd = maxf(_grenade_cd - delta, 0.0)
	if grenade_req and _can_grenade(sprinting, airborne):
		_begin_grenade()
	_update_grenade_flow(delta)

	# Recarga
	if sprinting and _reloading:
		_cancel_reload()
	if reload_req and not sprinting and not _reloading and not _grenade_busy():
		_start_reload()
	if fire_in and mag == 0 and not sprinting and not _grenade_busy():
		_start_reload()
	_update_reload(delta)

	var weapon_up := (aim_in or fire_in) and not sprinting
	_raise = move_toward(_raise, 1.0 if weapon_up else 0.0, aim_speed * delta)
	_ads_w = move_toward(_ads_w, 1.0 if (aim_in and not sprinting) else 0.0, aim_speed * delta)
	_move_w = move_toward(_move_w, 1.0 if moving else 0.0, move_blend_speed * delta)
	_sprint_w = move_toward(_sprint_w, 1.0 if sprinting else 0.0, move_blend_speed * delta)
	anim_tree.set("parameters/Aim/blend_amount", _raise)

	var keep := 1.0 - _reload_w
	_freeze.freeze_w = _raise * keep
	_freeze.lift_w = _raise * _move_w * keep
	_freeze.lift_q = spine_lift_quat.normalized()
	_freeze.frozen_q = _spine_rot
	_freeze.frozen_pos = _spine_pos
	_freeze.use_pos = _has_spine_pos
	_twist.strength = _raise * keep
	_twist.rotation_q = upper_twist_quat.normalized()

	_update_view(delta)

	var max_w := deg_to_rad(waist_max_deg)
	_waist.strength = _raise * keep * (1.0 - _sprint_w) if auto_waist else 0.0
	_waist.yaw = 0.0
	_waist.pitch = clampf(view_x.rotation.x * waist_pitch_share, -max_w, max_w) * waist_pitch_sign

	_spread_heat = maxf(_spread_heat - spread_recover * delta, 0.0)

	var fire_active := fire_in and not sprinting and not _grenade_busy()
	_compute_fire_ready()
	_cooldown = maxf(_cooldown - delta, 0.0)
	if fire_active and _fire_ready and not _reloading and mag > 0 and _cooldown <= 0.0:
		_shoot(moving, sprinting)
		_cooldown = fire_rate

	_update_fx(delta)
	_update_camera_shake(delta)
	_update_camera_fx(delta)


# ============ ARMA: SOLO SE MUEVE PARA LANZAR GRANADA ============

func _grenade_busy() -> bool:
	return _gstate != G_IDLE


func _can_grenade(sprinting: bool, airborne: bool) -> bool:
	return grenades_left > 0 and not sprinting and not airborne and not _reloading and not _grenade_busy() and _grenade_cd <= 0.0


func _reparent(node: Node3D, new_parent: Node3D) -> void:
	var gt := node.global_transform
	var old := node.get_parent()
	if old != null:
		old.remove_child(node)
	new_parent.add_child(node)
	node.global_transform = gt


func _begin_grenade() -> void:
	grenades_left -= 1
	_grenade_cd = grenade_cooldown
	if _weapon != null and holster_marker != null:
		_w_from = _weapon.global_transform
		_reparent(_weapon, holster_marker)
		_w_t = 0.0
		_gstate = G_HOLSTER
	else:
		_start_throw_anim()


func _start_throw_anim() -> void:
	_gstate = G_THROW
	_throw_t = 0.0
	_grenade_released = false
	_return_at = INF
	anim_tree.set("parameters/Grenade/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func _update_grenade_flow(delta: float) -> void:
	match _gstate:
		G_HOLSTER:
			_w_t = minf(_w_t + delta * holster_speed, 1.0)
			_weapon.global_transform = _w_from.interpolate_with(holster_marker.global_transform, smoothstep(0.0, 1.0, _w_t))
			if _w_t >= 1.0:
				_start_throw_anim()
		G_THROW:
			_throw_t += delta
			if not _grenade_released and _throw_t >= grenade_release:
				_grenade_released = true
				_release_grenade()
				_return_at = _throw_t + grenade_return_delay
			if _grenade_released and _throw_t >= _return_at:
				_begin_return()
			elif _throw_t >= _anim_len(ANIM_GRENADE):
				_begin_return()
		G_RETURN:
			_w_t = minf(_w_t + delta * rearm_speed, 1.0)
			var tgt := _weapon_home.global_transform * _weapon_home_local
			_weapon.global_transform = _w_from.interpolate_with(tgt, smoothstep(0.0, 1.0, _w_t))
			if _w_t >= 1.0:
				_weapon.transform = _weapon_home_local
				_gstate = G_IDLE


func _begin_return() -> void:
	if _weapon != null and _weapon_home != null:
		_w_from = _weapon.global_transform
		_reparent(_weapon, _weapon_home)
		_weapon.global_transform = _w_from
		_w_t = 0.0
		_gstate = G_RETURN
	else:
		_gstate = G_IDLE


func _hand_pos() -> Vector3:
	var idx := skeleton.find_bone("R Hand")
	if idx == -1:
		return global_position + Vector3.UP * 1.3
	return skeleton.global_transform * skeleton.get_bone_global_pose(idx).origin


func _scene_parent() -> Node:
	var root := get_tree().current_scene
	return root if root != null else get_parent()


func _release_grenade() -> void:
	var fwd := _cam_forward()
	var start := _hand_pos() + fwd * 0.6 + Vector3.UP * 0.15
	var g := GrenadeProj.new()
	g.fuse = grenade_fuse
	g.on_explode = Callable(self, "_on_grenade_explode")
	_scene_parent().add_child(g)
	g.add_collision_exception_with(self)
	g.global_position = start
	g.linear_velocity = (fwd + Vector3.UP * 0.35).normalized() * grenade_speed


# ============ RECARGA ============

func _start_reload() -> void:
	if _reloading or mag >= mag_size or reserve <= 0:
		return
	_reloading = true
	_reload_t = _anim_len(ANIM_RELOAD)
	anim_tree.set("parameters/Reload/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	_reload_sfx.play()


func _cancel_reload() -> void:
	_reloading = false
	anim_tree.set("parameters/Reload/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func _update_reload(delta: float) -> void:
	_reload_w = move_toward(_reload_w, 1.0 if _reloading else 0.0, reload_blend * delta)
	if not _reloading:
		return
	_reload_t -= delta
	if _reload_t <= 0.0:
		var take := mini(mag_size - mag, reserve)
		mag += take
		reserve -= take
		_reloading = false


# ============ EXPLOSIÓN ============

func _on_grenade_explode(pos: Vector3) -> void:
	var parent := _scene_parent()

	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.6, 0.25)
	light.omni_range = blast_radius * 0.9
	light.light_energy = 22.0
	parent.add_child(light)
	light.global_position = pos + Vector3.UP * 0.4
	var tw := create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.5)
	tw.tween_callback(light.queue_free)

	_shock_ring(parent, pos)
	_burst(parent, pos, Vector3.UP, spark_amount * 3, 0.9, spark_speed * 1.8, _streak_quad)
	_burst(parent, pos, Vector3.UP, 24, 1.3, 2.5, _dot_quad)
	_spawn_smoke(pos, Vector3.UP, 1.6)

	_boom_sfx.pitch_scale = randf_range(0.85, 1.0)
	_boom_sfx.play()

	var d := pos.distance_to(_cam_origin())
	_add_trauma(grenade_trauma * clampf(1.0 - d / blast_radius, 0.0, 1.0))
	_apply_blast(pos)


func _shock_ring(parent: Node, pos: Vector3) -> void:
	var m := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.0
	cy.bottom_radius = 1.0
	cy.height = 0.02
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 0.8, 0.5, 0.6)
	cy.material = mat
	m.mesh = cy
	parent.add_child(m)
	m.global_position = pos + Vector3.UP * 0.05
	m.scale = Vector3(0.5, 1.0, 0.5)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3(blast_radius * 0.35, 1.0, blast_radius * 0.35), 0.4)
	tw.tween_property(mat, "albedo_color", Color(1, 0.8, 0.5, 0.0), 0.4)
	tw.chain().tween_callback(m.queue_free)


func _burst(parent: Node, pos: Vector3, dir: Vector3, amount: int, life: float, speed: float, quad: QuadMesh) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = life
	p.lifetime_randomness = 0.4
	p.spread = 120.0
	p.direction = dir
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.8, 0)
	p.damping_min = 0.6
	p.damping_max = 1.4
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	p.particle_flag_align_y = true
	p.color_ramp = _spark_gradient()
	p.mesh = quad
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	var tw := create_tween()
	tw.tween_interval(life + 0.2)
	tw.tween_callback(p.queue_free)


func _apply_blast(pos: Vector3) -> void:
	var pc := global_position + Vector3.UP * 1.0
	var d := pc.distance_to(pos)
	if d >= stun_radius:
		return
	var k := clampf(1.0 - d / stun_radius, 0.0, 1.0)
	_stun_t = maxf(_stun_t, maxf(stun_max * k, 0.6))
	_stun_strength = maxf(_stun_strength, k)


func _build_blur_overlay() -> void:
	_blur_layer = CanvasLayer.new()
	_blur_layer.layer = 20
	add_child(_blur_layer)
	_blur_rect = ColorRect.new()
	_blur_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blur_rect.color = Color.WHITE
	var sh := Shader.new()
	sh.code = BLUR_SHADER
	_blur_mat = ShaderMaterial.new()
	_blur_mat.shader = sh
	_blur_mat.set_shader_parameter("strength", 0.0)
	_blur_rect.material = _blur_mat
	_blur_rect.visible = false
	_blur_layer.add_child(_blur_rect)


func _update_blur(delta: float) -> void:
	if _blur_mat == null:
		return
	var target := clampf(_stun_t / maxf(stun_max, 0.01), 0.0, 1.0) * blur_max
	_blur_cur = lerpf(_blur_cur, target, minf(delta * 6.0, 1.0))
	if _stun_t <= 0.0 and _blur_cur < 0.01:
		_stun_strength = 0.0
	_blur_mat.set_shader_parameter("strength", _blur_cur)
	_blur_rect.visible = _blur_cur > 0.01


# ============ VISTA (solo rotación de view_x / view_y) ============

func _update_view(delta: float) -> void:
	_apply_gyro(delta)

	if _stun_t > 0.0:
		var tt := Time.get_ticks_msec() * 0.001
		_target_yaw += sin(tt * 9.0) * 0.6 * _stun_strength * delta
		_target_pitch = clampf(_target_pitch + cos(tt * 7.0) * 0.4 * _stun_strength * delta, -MAX_PITCH, MAX_PITCH)

	var back := _recoil_debt * minf(recoil_recover * delta, 1.0)
	_target_pitch = clampf(_target_pitch - back, -MAX_PITCH, MAX_PITCH)
	_recoil_debt -= back

	var s := 1.0 - exp(-14.0 * delta)
	view_y.rotation.y = lerp_angle(view_y.rotation.y, _target_yaw, s)
	view_x.rotation.x = lerpf(view_x.rotation.x, _target_pitch, s)


func _apply_recoil() -> void:
	var mult := lerpf(1.0, ads_recoil_mult, _ads_w)
	var up := recoil_up * mult * randf_range(0.85, 1.15)
	_target_pitch = clampf(_target_pitch + up, -MAX_PITCH, MAX_PITCH)
	_recoil_debt += up


func _camera_yaw() -> float:
	return _yaw_of(-view_y.global_basis.z)


func _yaw_of(v: Vector3) -> float:
	return atan2(-v.x, -v.z)


# ============ MIRA, BALA Y DISPERSIÓN ============

func _compute_aim_target() -> Vector3:
	var from := _cam_origin()
	var far := from + _cam_forward() * max_range
	var hit := _raycast(from, far)
	return hit.position if hit else far


func _bullet_dir(origin: Vector3) -> Vector3:
	if shot_from_arrow:
		return _barrel_dir()
	var to := _compute_aim_target() - origin
	if to.length() < min_convergence:
		return _cam_forward()
	return to.normalized()


func _current_spread(moving: bool, sprinting: bool) -> float:
	var base := lerpf(spread_hip, spread_ads, _ads_w)
	if moving:
		base += spread_move
	if sprinting:
		base += spread_run
	return base + _spread_heat


func _spread_dir(forward: Vector3, spread: float) -> Vector3:
	var up := Vector3.UP if absf(forward.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var b := Basis.looking_at(forward, up)
	var rad := sqrt(randf()) * spread
	var ang := randf() * TAU
	var offset := (b.x * cos(ang) + b.y * sin(ang)) * tan(rad)
	return (forward + offset).normalized()


func _compute_fire_ready() -> void:
	var reason := ""
	var bd := _barrel_dir()
	var origin := _muzzle_pos()

	if _grenade_busy():
		reason = "granada"
	elif _raise < fire_ready_raise or _reload_w > 0.05:
		reason = "pose"
	elif asin(clampf(bd.y, -1.0, 1.0)) < deg_to_rad(min_barrel_pitch_deg):
		reason = "abajo"
	elif bd.dot(_cam_forward()) < 0.2:
		reason = "atras"
	else:
		var hit := _raycast(origin, origin + bd * ground_check_len)
		if hit and hit.normal.y > 0.6:
			reason = "suelo"

	_fire_ready = reason == ""
	if debug_ready and reason != _last_reason:
		print("[FIRE] ", ("LISTO" if _fire_ready else "BLOQUEADO: " + reason))
	_last_reason = reason


func _shoot(moving: bool, sprinting: bool) -> void:
	mag -= 1
	_smoke_shots += 1
	var origin := _muzzle_pos()
	var dir := _spread_dir(_bullet_dir(origin), _current_spread(moving, sprinting))
	var far := origin + dir * max_range
	var hit := _raycast(origin, far)
	var end: Vector3 = hit.position if hit else far

	_apply_recoil()
	_add_trauma(shot_trauma)
	_spread_heat = minf(_spread_heat + spread_per_shot, spread_max)
	_fire_fx()
	_show_tracer(origin, end)

	if smoke_enabled and _smoke_shots % smoke_every_n == 0:
		_spawn_smoke(origin + dir * 0.12, dir, smoke_density)
	if hit:
		_spawn_impact(hit.position, hit.normal)
		if smoke_enabled and _smoke_shots % (smoke_every_n * 2) == 0:
			_spawn_smoke(hit.position + hit.normal * 0.15, hit.normal, smoke_density * 0.6)


func _raycast(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


# ============ SONIDO SINTETIZADO ============

func _make_shot_stream() -> AudioStreamWAV:
	var rate := 44100
	var n := int(0.6 * rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var lp_crack := 0.0
	var room := 0.0
	var phase := 0.0
	var a_crack := 1.0 - exp(-TAU * 3000.0 / rate)
	var a_room := 1.0 - exp(-TAU * 700.0 / rate)
	for i in n:
		var t := float(i) / rate
		var noise := rng.randf() * 2.0 - 1.0
		lp_crack += a_crack * (noise - lp_crack)
		var crack := (noise - lp_crack) * exp(-t * 190.0)
		var f := 55.0 + 150.0 * exp(-t * 26.0)
		phase += TAU * f / rate
		var body_s := sin(phase) * exp(-t * 15.0)
		room += a_room * (noise - room)
		var tail := room * exp(-t * 4.5)
		buf[i] = crack * 0.75 + body_s * 0.95 + tail * 0.55
	var d1 := int(0.09 * rate)
	var d2 := int(0.19 * rate)
	for i in range(d1, n):
		buf[i] += buf[i - d1] * 0.22
	for i in range(d2, n):
		buf[i] += buf[i - d2] * 0.10
	var peak := 0.0
	for i in n:
		peak = maxf(peak, absf(buf[i]))
	var gain := 0.85 / maxf(peak, 0.0001)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var s := buf[i] * gain
		var s2 := s * s
		s = s * (27.0 + s2) / (27.0 + 9.0 * s2)
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


func _make_click_stream() -> AudioStreamWAV:
	var rate := 44100
	var n := int(0.35 * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in n:
		var t := float(i) / rate
		var s := 0.0
		if t < 0.12:
			s = (rng.randf() * 2.0 - 1.0) * exp(-t * 140.0) * 0.6 + sin(TAU * 2400.0 * t) * exp(-t * 90.0) * 0.3
		elif t > 0.22 and t < 0.32:
			s = (rng.randf() * 2.0 - 1.0) * exp(-(t - 0.22) * 120.0) * 0.7
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


func _make_boom_stream() -> AudioStreamWAV:
	var rate := 44100
	var n := int(1.2 * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var lp := 0.0
	var a := 1.0 - exp(-TAU * 400.0 / rate)
	var phase := 0.0
	for i in n:
		var t := float(i) / rate
		var noise := rng.randf() * 2.0 - 1.0
		lp += a * (noise - lp)
		var f := 38.0 + 30.0 * exp(-t * 8.0)
		phase += TAU * f / rate
		var s := lp * 0.9 * exp(-t * 3.5) + sin(phase) * 0.9 * exp(-t * 4.0)
		s = clampf(s * 0.9, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


# ============ EFECTOS VISUALES ============

func _build_fx() -> void:
	_fx_root = Node3D.new()
	_fx_root.name = "FX"
	_fx_root.top_level = true
	add_child(_fx_root)

	var quad := QuadMesh.new()
	quad.size = Vector2(0.28, 0.28)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = _flash_texture()
	mat.albedo_color = Color(1, 0.85, 0.5, 1)
	quad.material = mat

	_flash_mesh = MeshInstance3D.new()
	_flash_mesh.mesh = quad
	_flash_mesh.visible = false
	_fx_root.add_child(_flash_mesh)

	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1, 0.7, 0.35)
	_flash_light.omni_range = 4.0
	_flash_light.light_energy = 0.0
	_fx_root.add_child(_flash_light)

	var shot: AudioStream = shot_sound if shot_sound != null else _make_shot_stream()
	for i in sound_pool_size:
		var p := AudioStreamPlayer.new()
		p.stream = shot
		p.volume_db = shot_volume_db
		add_child(p)
		_shot_pool.append(p)

	_reload_sfx = AudioStreamPlayer.new()
	_reload_sfx.stream = reload_sound if reload_sound != null else _make_click_stream()
	_reload_sfx.volume_db = shot_volume_db - 3.0
	add_child(_reload_sfx)

	_boom_sfx = AudioStreamPlayer.new()
	_boom_sfx.stream = _make_boom_stream()
	_boom_sfx.volume_db = shot_volume_db + 2.0
	add_child(_boom_sfx)

	_tracer_mesh = ImmediateMesh.new()
	_tracer_node = MeshInstance3D.new()
	_tracer_node.mesh = _tracer_mesh
	_tracer_node.top_level = true
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.albedo_color = tracer_color
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_node.material_override = tm
	_tracer_node.visible = false
	add_child(_tracer_node)

	_streak_quad = _make_streak_quad()
	_dot_quad = _make_dot_quad()

	_impact = CPUParticles3D.new()
	_impact.top_level = true
	_impact.one_shot = true
	_impact.explosiveness = 1.0
	_impact.amount = spark_amount
	_impact.lifetime = 0.55
	_impact.lifetime_randomness = 0.4
	_impact.spread = 55.0
	_impact.direction = Vector3.UP
	_impact.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_impact.emission_sphere_radius = 0.03
	_impact.initial_velocity_min = spark_speed * 0.5
	_impact.initial_velocity_max = spark_speed
	_impact.gravity = Vector3(0, -9.8, 0)
	_impact.damping_min = 0.8
	_impact.damping_max = 1.6
	_impact.scale_amount_min = 0.5
	_impact.scale_amount_max = 1.4
	_impact.particle_flag_align_y = true
	_impact.color_ramp = _spark_gradient()
	_impact.mesh = _streak_quad
	_impact.emitting = false
	add_child(_impact)

	_dust = CPUParticles3D.new()
	_dust.top_level = true
	_dust.one_shot = true
	_dust.explosiveness = 1.0
	_dust.amount = 14
	_dust.lifetime = 0.9
	_dust.spread = 70.0
	_dust.direction = Vector3.UP
	_dust.initial_velocity_min = 0.6
	_dust.initial_velocity_max = 2.0
	_dust.gravity = Vector3(0, -1.2, 0)
	_dust.damping_min = 2.0
	_dust.damping_max = 3.0
	_dust.scale_amount_min = 0.6
	_dust.scale_amount_max = 1.8
	_dust.color_ramp = _spark_gradient()
	_dust.mesh = _dot_quad
	_dust.emitting = false
	add_child(_dust)


func _make_streak_quad() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = spark_size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	q.material = m
	return q


func _make_dot_quad() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.03)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	q.material = m
	return q


func _spark_gradient() -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray([
		Color(1.0, 0.98, 0.85, 1.0),
		impact_color,
		Color(0.8, 0.25, 0.05, 0.8),
		Color(0.3, 0.05, 0.0, 0.0),
	])
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.65, 1.0])
	return g


func _flash_texture() -> ImageTexture:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x, y).distance_to(c) / c.x
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


func _fire_fx() -> void:
	_flash_t = flash_time
	_flash_mesh.visible = true
	_flash_mesh.scale = Vector3.ONE * randf_range(0.8, 1.2)
	var p: AudioStreamPlayer = _shot_pool[_shot_idx]
	_shot_idx = (_shot_idx + 1) % _shot_pool.size()
	p.pitch_scale = randf_range(0.97, 1.03)
	p.play()


func _show_tracer(a: Vector3, b: Vector3) -> void:
	_tracer_mesh.clear_surfaces()
	_tracer_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	_tracer_mesh.surface_add_vertex(a)
	_tracer_mesh.surface_add_vertex(b)
	_tracer_mesh.surface_end()
	_tracer_node.visible = true
	_tracer_t = tracer_time


func _spawn_impact(pos: Vector3, normal: Vector3) -> void:
	var p := pos + normal * 0.02
	_impact.global_position = p
	_impact.direction = normal
	_impact.emitting = false
	_impact.emitting = true
	_dust.global_position = p
	_dust.direction = normal
	_dust.emitting = false
	_dust.emitting = true


func _update_fx(delta: float) -> void:
	_fx_root.global_position = _muzzle_pos()
	if _flash_t > 0.0:
		_flash_t -= delta
		var k := clampf(_flash_t / flash_time, 0.0, 1.0)
		_flash_light.light_energy = 3.0 * k
		_flash_mesh.visible = _flash_t > 0.0
	else:
		_flash_light.light_energy = 0.0
		_flash_mesh.visible = false
	if _tracer_t > 0.0:
		_tracer_t -= delta
		if _tracer_t <= 0.0:
			_tracer_node.visible = false
	_update_smoke(delta)


# ============ HUMO VOLUMÉTRICO ============
# Requiere Volumetric Fog activado en el Environment del WorldEnvironment.

func _build_smoke_pool() -> void:
	if not smoke_enabled:
		return
	_smoke_root = Node3D.new()
	_smoke_root.name = "SmokePool"
	_smoke_root.top_level = true
	add_child(_smoke_root)
	for i in smoke_pool_size:
		var mat := FogMaterial.new()
		mat.albedo = Color(0.78, 0.78, 0.8)
		mat.density = 0.0
		var fv := FogVolume.new()
		fv.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		fv.size = Vector3(0.9, 0.9, 0.9)
		fv.material = mat
		fv.visible = false
		_smoke_root.add_child(fv)
		_smoke.append({"node": fv, "mat": mat, "age": 0.0, "on": false, "vel": Vector3.ZERO, "peak": 0.0})


func _spawn_smoke(pos: Vector3, dir: Vector3, peak: float) -> void:
	if not smoke_enabled or _smoke.is_empty():
		return
	var s: Dictionary = _smoke[_smoke_idx]
	_smoke_idx = (_smoke_idx + 1) % _smoke.size()
	var node: FogVolume = s["node"]
	node.global_position = pos
	node.scale = Vector3.ONE
	node.visible = true
	s["on"] = true
	s["age"] = 0.0
	s["peak"] = peak
	s["vel"] = dir * 0.5 + Vector3(0, 0.3, 0)


func _update_smoke(delta: float) -> void:
	for s in _smoke:
		if not s["on"]:
			continue
		s["age"] = float(s["age"]) + delta
		var t: float = float(s["age"]) / smoke_life
		var node: FogVolume = s["node"]
		if t >= 1.0:
			s["on"] = false
			node.visible = false
			continue
		var mat: FogMaterial = s["mat"]
		mat.density = float(s["peak"]) * sin(minf(t * PI * 1.1, PI)) * smoke_density
		node.scale = Vector3.ONE * (0.8 + t * 1.8)
		node.global_position += s["vel"] * delta


# ============ HUD ============

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_hud = Control.new()
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	layer.add_child(_hud)


func _process(_delta: float) -> void:
	if _hud != null and _hud.visible:
		_hud.queue_redraw()


func _buttons(s: Vector2) -> Array:
	return [
		{"id": "fire", "icon": "bullet", "c": Vector2(s.x - 130, s.y - 150), "r": 78.0},
		{"id": "aim", "icon": "rifle", "c": Vector2(s.x - 285, s.y - 150), "r": 60.0},
		{"id": "jump", "icon": "jump", "c": Vector2(s.x - 420, s.y - 150), "r": 50.0},
		{"id": "sprint", "icon": "sprint", "c": Vector2(s.x - 130, s.y - 300), "r": 52.0},
		{"id": "reload", "icon": "reload", "c": Vector2(s.x - 285, s.y - 285), "r": 48.0},
		{"id": "grenade", "icon": "grenade", "c": Vector2(s.x - 420, s.y - 285), "r": 48.0},
	]


func _draw_hud() -> void:
	var s := get_viewport().get_visible_rect().size
	if DisplayServer.is_touchscreen_available():
		_draw_joystick(s)
		for b in _buttons(s):
			_draw_button(b, _held.get(b.id, false))
	_draw_status(s, ThemeDB.fallback_font)


func _draw_joystick(s: Vector2) -> void:
	var g := _joy_geom(s)
	var base: Vector2 = g[0]
	var r: float = g[1]
	_hud.draw_circle(base, r, HUD_FILL)
	_hud.draw_arc(base, r, 0.0, TAU, 64, HUD_RIM, 1.5, true)
	var knob := base
	if _touch_has("joy"):
		knob = base + (_joy_pos - base).limit_length(r)
	_hud.draw_circle(knob, r * 0.36, Color(1, 1, 1, 0.55))


func _draw_button(b: Dictionary, on: bool) -> void:
	var c: Vector2 = b.c
	var r: float = b.r
	_hud.draw_circle(c, r, HUD_FILL_ON if on else HUD_FILL)
	_hud.draw_arc(c, r, 0.0, TAU, 64, HUD_RIM, 1.5, true)
	if icon_textures.has(b.icon):
		var tex: Texture2D = icon_textures[b.icon]
		var sz := r * 1.05
		_hud.draw_texture_rect(tex, Rect2(c - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, HUD_INK)
	else:
		_draw_icon(b.icon, c, r * 0.4, HUD_INK)
	if b.id == "fire":
		_hud.draw_circle(c + Vector2(0, r + 10.0), 2.5, HUD_OK if _fire_ready else HUD_BAD)


func _draw_icon(kind: String, c: Vector2, s: float, col: Color) -> void:
	match kind:
		"bullet":
			_hud.draw_colored_polygon(_tf(PackedVector2Array([
				Vector2(-0.2, -0.05), Vector2(0.2, -0.05), Vector2(0.2, 0.55), Vector2(-0.2, 0.55)]), c, s), col)
			_hud.draw_colored_polygon(_tf(PackedVector2Array([
				Vector2(-0.2, -0.05), Vector2(0.2, -0.05), Vector2(0.0, -0.7)]), c, s), col)
		"rifle":
			var parts := [
				PackedVector2Array([Vector2(-0.9, -0.08), Vector2(0.55, -0.08), Vector2(0.55, 0.08), Vector2(-0.9, 0.08)]),
				PackedVector2Array([Vector2(-0.9, -0.08), Vector2(-1.2, 0.3), Vector2(-1.2, 0.42), Vector2(-0.85, 0.08)]),
				PackedVector2Array([Vector2(-0.1, 0.08), Vector2(-0.02, 0.5), Vector2(0.12, 0.5), Vector2(0.2, 0.08)]),
			]
			for part in parts:
				_hud.draw_colored_polygon(_tf(part, c, s), col)
		"jump":
			_hud.draw_colored_polygon(_tf(PackedVector2Array([
				Vector2(0.0, -0.75), Vector2(0.45, -0.1), Vector2(-0.45, -0.1)]), c, s), col)
			_hud.draw_colored_polygon(_tf(PackedVector2Array([
				Vector2(-0.15, -0.1), Vector2(0.15, -0.1), Vector2(0.15, 0.45), Vector2(-0.15, 0.45)]), c, s), col)
			_hud.draw_polyline(_tf(PackedVector2Array([Vector2(-0.5, 0.7), Vector2(0.5, 0.7)]), c, s), col, 2.0, true)
		"sprint":
			for ox in [-0.2, 0.2]:
				_hud.draw_polyline(_tf(PackedVector2Array([
					Vector2(ox - 0.14, -0.5), Vector2(ox + 0.14, 0.0), Vector2(ox - 0.14, 0.5)]), c, s), col, 2.0, true)
		"reload":
			var rv := s * 0.75
			_hud.draw_arc(c, rv, -PI * 0.35, PI * 1.05, 32, col, 2.0, true)
			var a := PI * 1.05
			var p := c + Vector2(cos(a), sin(a)) * rv
			var tg := Vector2(-sin(a), cos(a))
			var rd := Vector2(cos(a), sin(a))
			_hud.draw_colored_polygon(PackedVector2Array([p + tg * s * 0.35, p + rd * s * 0.3, p - rd * s * 0.3]), col)
		"grenade":
			_hud.draw_arc(c, s * 0.55, 0.0, TAU, 32, col, 2.0, true)
			_hud.draw_line(c + Vector2(0, -s * 0.55), c + Vector2(0, -s * 0.9), col, 2.0, true)


func _tf(pts: PackedVector2Array, c: Vector2, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + p * s)
	return out


func _draw_status(s: Vector2, font: Font) -> void:
	var x := s.x - 252.0
	var y := 24.0
	_hud.draw_rect(Rect2(x, y, 232.0, 86.0), HUD_FILL)
	_hud.draw_string(font, Vector2(x + 16, y + 20), "MUNICIÓN",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, HUD_DIM)
	var mag_txt := str(mag)
	_hud.draw_string(font, Vector2(x + 16, y + 60), mag_txt,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 40, HUD_INK)
	_hud.draw_string(font, Vector2(x + 22 + mag_txt.length() * 22, y + 60), "/ " + str(reserve),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, HUD_DIM)
	for i in grenade_count:
		var filled := i < grenades_left
		_hud.draw_circle(Vector2(x + 150 + i * 18, y + 54), 4.5, HUD_INK if filled else Color(1, 1, 1, 0.18))
	_hud.draw_string(font, Vector2(x + 16, y + 78), _state_text(),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, HUD_DIM)


func _state_text() -> String:
	if _reloading:
		return "RECARGANDO"
	if _grenade_busy():
		return "GRANADA"
	if _jump != J_NONE:
		return "EN EL AIRE"
	return "LISTO" if _fire_ready else "BLOQUEADO"


# ============ MODIFICADORES DEL ESQUELETO ============

class SpineFreeze extends SkeletonModifier3D:
	var bone_name := "Spine"
	var freeze_w := 0.0
	var lift_w := 0.0
	var lift_q := Quaternion.IDENTITY
	var frozen_q := Quaternion.IDENTITY
	var frozen_pos := Vector3.ZERO
	var use_pos := false
	var _bone := -1

	func _process_modification_with_delta(_delta: float) -> void:
		var skel := get_skeleton()
		if skel == null or freeze_w <= 0.001:
			return
		if _bone == -1:
			_bone = skel.find_bone(bone_name)
			if _bone == -1:
				return
		var target_q := frozen_q * Quaternion.IDENTITY.slerp(lift_q, lift_w)
		var cur_q := skel.get_bone_pose_rotation(_bone)
		skel.set_bone_pose_rotation(_bone, cur_q.slerp(target_q, freeze_w))
		if use_pos:
			var cur_p := skel.get_bone_pose_position(_bone)
			skel.set_bone_pose_position(_bone, cur_p.lerp(frozen_pos, freeze_w))


class UpperTwist extends SkeletonModifier3D:
	var bone_name := "Spine"
	var strength := 0.0
	var rotation_q := Quaternion.IDENTITY
	var _bone := -1

	func _process_modification_with_delta(_delta: float) -> void:
		var skel := get_skeleton()
		if skel == null or strength <= 0.001:
			return
		if _bone == -1:
			_bone = skel.find_bone(bone_name)
			if _bone == -1:
				return
		var q := Quaternion.IDENTITY.slerp(rotation_q, strength)
		skel.set_bone_pose_rotation(_bone, skel.get_bone_pose_rotation(_bone) * q)


class WaistAim extends SkeletonModifier3D:
	var bone_name := "Spine"
	var strength := 0.0
	var yaw := 0.0
	var pitch := 0.0
	var _bone := -1

	func _process_modification_with_delta(_delta: float) -> void:
		var skel := get_skeleton()
		if skel == null or strength <= 0.001:
			return
		if absf(yaw) < 0.0001 and absf(pitch) < 0.0001:
			return
		if _bone == -1:
			_bone = skel.find_bone(bone_name)
			if _bone == -1:
				return
		var g := skel.get_bone_global_pose(_bone)
		var rot := Basis(Vector3.RIGHT, pitch * strength) * Basis(Vector3.UP, yaw * strength)
		var new_basis := rot * g.basis.orthonormalized()
		var parent_basis := Basis.IDENTITY
		var pid := skel.get_bone_parent(_bone)
		if pid >= 0:
			parent_basis = skel.get_bone_global_pose(pid).basis.orthonormalized()
		var rest_basis := skel.get_bone_rest(_bone).basis.orthonormalized()
		var pose_basis := (parent_basis * rest_basis).inverse() * new_basis
		skel.set_bone_pose_rotation(_bone, Quaternion(pose_basis.orthonormalized()))


# ============ GRANADA ============

class GrenadeProj extends RigidBody3D:
	var fuse := 2.2
	var radius := 0.07
	var on_explode: Callable
	var _t := 0.0

	func _ready() -> void:
		mass = 0.4
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = radius
		cs.shape = sh
		add_child(cs)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = radius
		sm.height = radius * 2.0
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 0.25, 0.2)
		mat.metallic = 0.6
		mat.roughness = 0.4
		sm.material = mat
		mi.mesh = sm
		add_child(mi)

	func _physics_process(delta: float) -> void:
		_t += delta
		if _t >= fuse:
			if on_explode.is_valid():
				on_explode.call(global_position)
			queue_free()
