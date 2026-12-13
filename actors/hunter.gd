# Copyright (c) 2026 Blaine Bouvier
# SPDX-License-Identifier: CPAL-1.0
#
# The contents of this file are subject to the Common Public Attribution License Version 1.0
# (the "License"); you may not use this file except in compliance with the License. You may
# obtain a copy of the License at https://opensource.org/license/CPAL-1.0. The License is
# based on the Mozilla Public License Version 1.1 but Sections 14 and 15 have been added to
# cover use of software over a computer network and provide for limited attribution for the
# Original Developer. In addition, Exhibit A has been modified to be consistent with Exhibit
# B.
# Software distributed under the License is distributed on an "AS IS" basis, WITHOUT WARRANTY
# OF ANY KIND, either express or implied. See the License for the specific language governing
# rights and limitations under the License.
# The Original Code is Riftfall.
# The Original Developer is the Initial Developer.
# The Initial Developer of the Original Code is Blaine Bouvier. All portions of the code
# written by Blaine Bouvier are Copyright (c) 2026 Blaine Bouvier. All Rights Reserved.

extends CharacterBody3D

signal struck(amount: float, origin: Vector3)
signal died(pos: Vector3, kind: int)
signal audio(event: String, pos: Vector3)

enum { HOUND, SENTINEL, CHAMPION }
enum { CHASE, WIND_UP, LUNGE, RECOVER }
const Forge := preload("res://actors/forge.gd")
const HP := [60.0, 78.0, 210.0]
const HEIGHT := [1.74, 1.80, 3.30]
const RADIUS := [0.61, 0.82, 1.03]
const SPEED := [7.9, 5.1, 4.9]
const EMBER := Color(1.0, 0.118, 0.022)
const FLUX := Color(0.038, 0.83, 1.0)

var health: float
var max_health: float
var kind: int
var _difficulty: float
var _target: CharacterBody3D
var _center: float
var _body: Node3D
var _face: Node3D
var _jaw: Node3D
var _limbs: Array[Node3D] = []
var _ring: Node3D
var _parts: Array[MeshInstance3D] = []
var _phase := randf() * TAU
var _age := 0.0
var _step := 0.0
var _hurt := 0.0
var _push := Vector3.ZERO
var _state := CHASE
var _clock := 0.0
var _cooldown := 0.0
var _melee := false
var _intent := Vector3.ZERO
var _steer := Vector3.ZERO
var _sight := false
var _sense_time := 0.0
var _turn := 1.0 if randf() < 0.5 else -1.0
var _strafe := randf_range(2.0, 4.5)
var _move_speed: float
var _pulse: OmniLight3D
var _tint: Color
var _leap_cd := 0.0
var _detour := Vector3.ZERO
var _detour_time := 0.0
var _next_probe := 0.0
var _vault := 0.0


func setup(target: CharacterBody3D, archetype: int, scale_difficulty: float) -> void:
	_target = target
	kind = archetype
	_difficulty = maxf(scale_difficulty, 0.25)
	max_health = HP[kind] * _difficulty
	health = max_health
	_center = HEIGHT[kind] * 0.5
	_move_speed = SPEED[kind] * clampf(sqrt(_difficulty), 0.8, 1.35)
	_cooldown = randf_range(0.6, 1.35)
	_tint = FLUX if kind == SENTINEL else EMBER
	var facing := target.global_position - global_position
	if Vector2(facing.x, facing.z).length() > 0.01:
		rotation.y = atan2(-facing.x, -facing.z)
	add_to_group("foe")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	floor_snap_length = 0.29
	var shape := CapsuleShape3D.new()
	shape.radius = RADIUS[kind]
	shape.height = HEIGHT[kind]
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = _center
	add_child(collider)
	var forge := Forge.new()
	match kind:
		HOUND:
			_body = _attach(forge.part("wolf"), self, Vector3.UP)
			_face = _attach(forge.part("skull"), _body, Vector3(0, 0.064, -0.731))
			_jaw = _attach(forge.part("jaw"), _face, Vector3(0, -.176, -.083))
			for s in [-1, 1]:
				_limbs.append(_attach(forge.part("claw", 1), self, Vector3(s * 0.422, 1, -0.393)))
				_limbs.append(_attach(forge.part("claw", -1), self, Vector3(s * 0.36, 1, 0.489)))
		SENTINEL:
			_body = _attach(forge.part("orb"), self, Vector3(0, 0.9, 0))
			_ring = _attach(forge.part("halo"), _body, Vector3(0, 0, 0.46))
			for s in [-1, 1]:
				_limbs.append(_attach(forge.part("wing", s), _body, Vector3(s * 0.774, 0, 0.03)))
		CHAMPION:
			_body = _attach(forge.part("titan"), self, Vector3(0, 2.213, 0))
			_face = _attach(forge.part("crown"), _body, Vector3(0, 0.686, -0.312))
			for s in [-1, 1]:
				_limbs.append(_attach(forge.part("boot", s), self, Vector3(s * 0.451, 1.555, 0)))
				_limbs.append(_attach(forge.part("fist", s), _body, Vector3(s * 1.14, 0.28, 0)))
	_pulse = OmniLight3D.new()
	_pulse.light_color = _tint
	_pulse.omni_range = 4
	_pulse.light_energy = 0
	_pulse.visible = false
	_pulse.position = Vector3(0, _center, -1.25)
	add_child(_pulse)


func _attach(part: MeshInstance3D, anchor: Node3D, pos: Vector3) -> MeshInstance3D:
	anchor.add_child(part)
	part.position = pos
	_parts.append(part)
	return part


func take_hit(amount: float, direction: Vector3) -> void:
	if health <= 0:
		return
	health = maxf(0, health - amount)
	_hurt = 0.115
	_push += direction.normalized() * minf(amount * 0.17, 12.0) * (0.42 if kind == CHAMPION else 1.0)
	if health > 0:
		return
	remove_from_group("foe")
	set_physics_process(false)
	collision_layer = 0
	var p := global_position + Vector3.UP * _center
	_burst(p, 38, 9.0)
	if is_instance_valid(_target) and p.distance_squared_to(_target.global_position) < 42.0 * 42.0:
		_shatter(p, direction)
	audio.emit("shatter", p)
	died.emit(global_position, kind)
	queue_free()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_target) or health <= 0:
		return
	_age += delta
	_cooldown -= delta
	_clock -= delta
	_sense_time -= delta
	_strafe -= delta
	_leap_cd -= delta
	_detour_time -= delta
	_next_probe -= delta
	_vault -= delta
	var src := global_position + Vector3.UP * _center
	var dst := _target.global_position + Vector3.UP * 1.03
	var delta_pos := dst - src
	var rise := _target.global_position.y - global_position.y
	var flat := Vector3(delta_pos.x, 0, delta_pos.z)
	var range_xz := flat.length()
	var direction := flat.normalized()
	if _sense_time <= 0.0:
		_sense_time = randf_range(0.10, 0.17)
		_sight = _clear(src, dst)
		if _sight and _strafe <= 0:
			_turn = -_turn
			_strafe = randf_range(2.1, 4.7)
		_steer = _route(src, direction, range_xz)
		if _sight or absf(rise) < 2.15:
			_detour_time = 0.0
		elif range_xz < 13.0 and _next_probe <= 0 and _detour_time <= 0 and _vault <= 0:
			_find_ledge(src, rise)
	if _detour_time > 0:
		var edge := _detour - src
		edge.y = 0
		_steer = edge.normalized()
		if edge.length() < 0.46:
			_detour_time = 0.0
			_sense_time = 0.0
	if _state != LUNGE and range_xz > 0.01:
		var facing := direction if _sight else _steer
		rotation.y = lerp_angle(rotation.y, atan2(-facing.x, -facing.z), 1.0 - exp(-delta * 13.0))
	var drive := Vector3.ZERO
	match _state:
		CHASE:
			var reach := 5.9 if kind == HOUND else 4.8
			_melee = kind != SENTINEL and range_xz < reach and absf(delta_pos.y) < 2.0
			var shoot := kind != HOUND and range_xz < (36.0 if kind == SENTINEL else 27.0)
			if _sight and _cooldown <= 0 and (_melee or shoot):
				_state = WIND_UP
				_clock = _windup()
				_intent = direction
				audio.emit("charge", src)
			elif kind == SENTINEL and _sight and range_xz < 21.0:
				var orbit := direction.rotated(Vector3.UP, _turn * PI * 0.5)
				drive = (
					(orbit * 0.72 + direction * clampf((range_xz - 16.0) / 5.0, -1, 1)).limit_length() * _move_speed
				)
			elif range_xz > 1.5 or _detour_time > 0:
				drive = _steer * _move_speed
		WIND_UP:
			if _clock <= 0.0:
				if _melee:
					_state = LUNGE
					_clock = 0.32
					if is_on_floor() and range_xz > 2.5:
						velocity.y = 3.6
				else:
					_fire(src, dst)
					_recover()
		LUNGE:
			drive = _intent * (17.0 if kind == HOUND else 12.0)
			if range_xz < (2.1 if kind == HOUND else 2.85) and absf(delta_pos.y) < 1.73 and _clear(src, dst):
				struck.emit((11.0 if kind == HOUND else 21.0) * _damage_scale(), src)
				audio.emit("claw", src)
				_recover()
			elif _clock <= 0.0:
				_recover()
		RECOVER:
			if _clock <= 0.0:
				_state = CHASE
	var accel := 118.0 if _state == LUNGE else 34.0
	velocity.x = move_toward(velocity.x, drive.x, accel * delta)
	velocity.z = move_toward(velocity.z, drive.z, accel * delta)
	if kind == SENTINEL:
		var y := _target.global_position.y + 1.52 + sin(_age * 1.74 + _phase) * 0.54
		velocity.y = clampf((y - global_position.y) * 2.7, -4.0, 5.0)
	else:
		if is_on_floor() and _state == CHASE and _leap_cd <= 0 and _detour_time <= 0:
			if rise > 2.3 and rise < 8.2 and range_xz < 10.5 and _clear(src, src + Vector3.UP * 10.0):
				velocity.y = sqrt(48.0 * (rise + 2.68))
				_leap_cd = 2.36
				_vault = 1.7
			elif is_on_wall() and drive.length() > 2.0:
				velocity.y = 7.1
				_leap_cd = 0.74
		velocity.y = maxf(velocity.y - 24.0 * delta, -44)
	# Clear the lip before crossing. This also keeps a falling enemy from
	# steering back onto a catwalk while the target is underneath it.
	if _detour_time <= 0 and absf(rise) > 0.3 and range_xz < 10.5 and _state == CHASE:
		var up := rise > 0.0 and (_vault > 0 or kind == SENTINEL)
		var down := rise < -2.0 and (not is_on_floor() or kind == SENTINEL)
		if up or down:
			var probe: Vector3 = src + direction * (RADIUS[kind] + 0.46)
			if not _clear(probe, probe + Vector3.UP * rise):
				velocity.x = 0
				velocity.z = 0
	var motion := velocity
	velocity += _push
	move_and_slide()
	if _push.length_squared() > 0.0001:
		velocity.x = motion.x
		velocity.z = motion.z
		_push = _push.move_toward(Vector3.ZERO, delta * 46)
	_animate(delta, drive.length() / _move_speed, delta_pos)
	if global_position.y < -22:
		take_hit(max_health, Vector3.ZERO)


func _damage_scale() -> float:
	return clampf(sqrt(_difficulty), 0.65, 1.6)


func _clear(src: Vector3, dst: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(src, dst, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _find_ledge(src: Vector3, rise: float) -> void:
	# Find a clear vertical lane outside the balcony, either to jump up
	# onto it or to step off and drop underneath. Cache the chosen exit.
	_next_probe = 0.58
	var level := Vector3.UP * rise
	if _clear(src, src + level):
		return
	for distance in [2.5, 4.7, 7.2, 10.5]:
		for i in [0, 2, 4, 6, 1, 3, 5, 7]:
			var axis := Vector3.FORWARD.rotated(Vector3.UP, i * PI * 0.25)
			var p: Vector3 = src + axis * distance
			var inside: Vector3 = p - axis * (RADIUS[kind] + 0.55)
			if not _clear(p, p + level) or not _clear(inside, inside + level):
				continue
			var edge: Vector3 = axis.cross(Vector3.UP) * RADIUS[kind]
			if not _clear(src - edge, p - edge) or not _clear(src + edge, p + edge):
				continue
			_detour = p
			_detour_time = distance / _move_speed + 0.45
			return


func _route(src: Vector3, heading: Vector3, distance: float) -> Vector3:
	# Probe both shoulders before turning. Preserve a chosen side along a wall.
	if distance < 1.0:
		return heading
	var look := minf(distance, 2.6)
	for angle in [0.0, 0.66, 1.24, 1.67, 2.15, 2.66, -0.66, -1.24, -1.67]:
		var next := heading.rotated(Vector3.UP, _turn * angle)
		var edge: Vector3 = next.cross(Vector3.UP) * RADIUS[kind]
		if _clear(src + edge, src + edge + next * look) and _clear(src - edge, src - edge + next * look):
			if angle < 0.0:
				_turn *= -1
			return next
	return -heading


func _windup() -> float:
	return 0.36 if kind == HOUND else 0.58


func _recover() -> void:
	_state = RECOVER
	_clock = 0.52 if kind == HOUND else 0.66
	_cooldown = 1.11 if _melee else randf_range(1.9, 2.63)


func _animate(delta: float, moving: float, relative: Vector3) -> void:
	var charge := 1.0 - clampf(_clock / _windup(), 0, 1) if _state == WIND_UP else 0.0
	var flash := minf(1.0, _hurt * 13.0)
	if _hurt > 0 or _state == WIND_UP or _pulse.visible:
		if _hurt <= delta:
			flash = 0.0
		for part in _parts:
			part.set_instance_shader_parameter("scorch", flash)
			part.set_instance_shader_parameter("surge", charge)
		_pulse.light_energy = charge * 3.8 + flash * 2.0
		_pulse.visible = _pulse.light_energy > 0.01
	_hurt = maxf(0.0, _hurt - delta)
	_step += delta * (15.4 if kind == HOUND else 8.3) * minf(1.3, moving)
	var stride := sin(_step) * minf(1.0, moving)
	var idle := sin(_age * 3.48 + _phase)
	var tilt := clampf(atan2(relative.y, Vector2(relative.x, relative.z).length()), -0.64, 0.64)
	_body.rotation.z = flash * 0.13
	match kind:
		HOUND:
			_body.position.y = 1.0 + idle * 0.038 + absf(stride) * 0.11 - charge * 0.26
			_body.rotation.x = 0.137 * stride + flash * 0.187
			_face.rotation.x = tilt - stride * 0.146 - charge * 0.36
			_face.rotation.z = -.074 * stride
			var gape := .8 if _state == LUNGE else charge * .72
			_jaw.rotation.x = lerpf(_jaw.rotation.x, -.13 - .08 * idle - gape, 1. - exp(-delta * 22.))
			for i in 4:
				var amount := stride if i == 1 or i == 2 else -stride
				_limbs[i].rotation.x = 0.61 * amount - charge * 0.41
				_limbs[i].position.y = 1.0 - charge * 0.116
		SENTINEL:
			_body.rotation.x = tilt + 0.08 * idle
			_ring.rotation.z += delta * (1.3 + charge * 9)
			_limbs[0].rotation.z = idle * 0.172 + charge * 0.68
			_limbs[1].rotation.z = -_limbs[0].rotation.z
			_limbs[0].rotation.y = .24 * cos(_age * 3.48 + _phase) + .61 * charge
			_limbs[1].rotation.y = -_limbs[0].rotation.y
			_ring.scale = Vector3.ONE * (1. + .047 * idle + .22 * charge)
		CHAMPION:
			_body.position.y = 2.213 + idle * 0.034 + absf(stride) * 0.16
			_body.rotation.y = 0.168 * stride
			_face.rotation.x = tilt - 0.21
			_limbs[0].rotation.x = 0.462 * stride
			_limbs[2].rotation.x = -0.462 * stride
			_limbs[1].rotation.x = -0.21 * stride + charge * 0.94
			_limbs[3].rotation.x = 0.21 * stride + charge * 0.94
			if _state == LUNGE:
				_limbs[3].rotation.x = 1.1


func _fire(source: Vector3, destination: Vector3) -> void:
	audio.emit("plasma", source)
	var aim := (destination - source).normalized()
	if kind == CHAMPION:
		aim = (destination + Vector3.UP * 0.08 - source).normalized()
		for side in [-1, 1]:
			_bolt(source, aim.rotated(Vector3.UP, side * 0.146))
	_bolt(source, aim)


func _bolt(source: Vector3, direction: Vector3) -> void:
	var bolt := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radial_segments = 10
	ball.rings = 5
	ball.radius = 0.23
	ball.height = 0.46
	ball.material = _hot(_tint, 6.7)
	bolt.mesh = ball
	bolt.top_level = true
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bolt)
	bolt.global_position = source
	var tail := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.01
	cone.bottom_radius = 0.186
	cone.height = 1.36
	cone.radial_segments = 8
	cone.material = _hot(_tint, 1.2)
	tail.mesh = cone
	tail.basis = Basis(Quaternion(Vector3.UP, -direction))
	tail.position = -direction * 0.68
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt.add_child(tail)
	var light := OmniLight3D.new()
	light.light_color = _tint
	light.light_energy = 1.65
	light.omni_range = 3.8
	bolt.add_child(light)
	var speed := (15.0 if kind == SENTINEL else 18.0) * clampf(_damage_scale(), 0.85, 1.25)
	var tween := bolt.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(_advance.bind(bolt, source, direction * speed), 0.0, 3.1, 3.1)
	tween.tween_callback(bolt.queue_free)


func _advance(t: float, bolt: MeshInstance3D, source: Vector3, motion: Vector3) -> void:
	if not is_instance_valid(_target) or bolt.is_queued_for_deletion():
		return
	var p := bolt.global_position
	var end := source + t * motion
	if p.is_equal_approx(end):
		return
	var query := PhysicsRayQueryParameters3D.create(p, end, 1 | 8)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		end = hit.position
	var target := _target.global_position + Vector3.UP * 0.99
	var closest := Geometry3D.get_closest_point_to_segment(target, p, end)
	var diff := target - closest
	var hit_car: bool = not hit.is_empty() and hit.collider.is_in_group("occupied")
	if hit_car or (Vector2(diff.x, diff.z).length() <= 0.62 and absf(diff.y) <= 1.02):
		struck.emit((9.0 if kind == SENTINEL else 13.0) * _damage_scale(), source)
		_burst(closest, 9, 3.3)
		bolt.queue_free()
	elif hit:
		_burst(end, 12, 4.9)
		bolt.queue_free()
	else:
		bolt.global_position = end


func _hot(color: Color, strength: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = strength
	mat.albedo_color = color
	return mat


func _shatter(center: Vector3, direction: Vector3) -> void:
	# Keep the cached mesh and the final pose, then fling each plate away
	# under its own short animation. No dead geometry enters the physics world.
	for part in _parts:
		var fragment := MeshInstance3D.new()
		fragment.mesh = part.mesh
		fragment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(fragment)
		fragment.global_transform = part.global_transform
		var away := (part.global_position - center).normalized()
		var drift := (direction.normalized() + away * 0.96) * randf_range(0.68, 1.24)
		var tip := fragment.position + drift * 0.4 + Vector3.UP * randf_range(0.42, 1.08)
		var end := fragment.position + drift - Vector3.UP * 0.32
		var spin := Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3))
		var life := randf_range(0.27, 0.46)
		var tumble := fragment.create_tween().set_parallel(true)
		tumble.tween_property(fragment, "position", tip, life * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(
			Tween.EASE_OUT
		)
		tumble.tween_property(fragment, "rotation", spin, life).as_relative()
		tumble.tween_property(fragment, "scale", Vector3.ONE * 0.01, life)
		(
			tumble
			. tween_property(fragment, "position", end, life * 0.6)
			. from(tip)
			. set_delay(life * 0.4)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_IN)
		)
		tumble.chain().tween_callback(fragment.queue_free)


func _burst(p: Vector3, count: int, speed: float) -> void:
	var particles := CPUParticles3D.new()
	var shard := BoxMesh.new()
	shard.size = Vector3(0.043, 0.068, 0.212)
	shard.material = _hot(_tint, 3.6)
	particles.mesh = shard
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.amount = count
	particles.one_shot = true
	particles.explosiveness = 1
	particles.lifetime = 0.48
	particles.direction = Vector3.UP
	particles.spread = 126
	particles.initial_velocity_min = speed * 0.33
	particles.initial_velocity_max = speed
	particles.gravity = Vector3.DOWN * 13
	particles.angular_velocity_min = -420
	particles.angular_velocity_max = 420
	particles.scale_amount_min = 0.46
	particles.scale_amount_max = 1.36
	particles.finished.connect(particles.queue_free)
	get_parent().add_child(particles)
	particles.global_position = p
	particles.restart()
