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

extends Node3D

signal incident(points: int)
signal crash(amount: float)

const Coachwork = preload("res://traffic/coachwork.gd")
const PAINT := [
	Color("e90a22"), Color("e2ddcb"), Color("197799"), Color("c58d27"), Color("60556f"), Color("667689")
]
const COATS := [Color("e4a739"), Color("3693a1"), Color("ca4829"), Color("8d8198")]


class Vehicle:
	extends CharacterBody3D
	var coach: MeshInstance3D
	var wheels: Array[MeshInstance3D] = []
	var tall := false
	var automatic := false
	var claimed := false
	var cruise := 0.0
	var speed := 0.0
	var blocked := 0.0
	var alarm := 0.0
	var wheel_angle := 0.0
	var lights := Vector3.ZERO
	var nitro := 1.0
	var lamps: MeshInstance3D
	var road: Curve3D
	var progress := 0.0
	var next_heading: Vector3

	func take_hit(_amount: float, _direction: Vector3) -> void:
		if alarm <= 0.0 and get_parent().current != self:
			alarm = 2.5
			get_parent()._shower(global_position + Vector3.UP)
			get_parent().incident.emit(4)


class Courier:
	extends CharacterBody3D
	var legs: Array[MeshInstance3D] = []
	var arms: Array[MeshInstance3D] = []
	var torso: MeshInstance3D
	var anchor: Vector3
	var pace: float
	var heading: Vector3
	var step := 0.0
	var panic := 0.0
	var offline := 0.0

	func take_hit(_amount: float, _direction: Vector3) -> void:
		if offline > 0.0:
			return
		offline = 24.0
		collision_layer = 0
		visible = false
		get_parent()._shower(global_position + Vector3.UP)
		get_parent().incident.emit(8)


var driving := false
var active_model := ""
var speed_kmh := 0.0
var boosting := false
var boost := 1.0
var current: Vehicle
var cars: Array[Vehicle] = []
var couriers: Array[Courier] = []
var _player: CharacterBody3D
var _fps: Camera3D
var _chase: Camera3D
var _beams: SpotLight3D
var _burn: OmniLight3D
var _jets: Array[CPUParticles3D] = []
var _sprays: Array[CPUParticles3D] = []
var _sparks: CPUParticles3D
var _boom := SphereShape3D.new()
var _player_layer: int
var _player_mask: int
var _player_visible: bool
var _models := Coachwork.new()
var _rng := RandomNumberGenerator.new()
var _steer := 0.0
var _drift := Vector3.ZERO
var _camera_yaw := 0.0
var _orbit := 0.0
var _pitch := .265
var _look_timer := 0.0
var _shake := 0.0
var _elapsed := 0.0
var _impact_timer := 0.0
var _road_glow := PlaneMesh.new()
var _braking := false


func build(player: CharacterBody3D, camera: Camera3D) -> void:
	_player = player
	_fps = camera
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rng.seed = 1771
	_chase = Camera3D.new()
	_beams = SpotLight3D.new()
	_burn = OmniLight3D.new()
	_boom.radius = .16
	for side: int in [-1, 1]:
		_sprays.append(_mist(side))
		for pipe in 2:
			var jet := _particles(Color("65eaff"), .136, 14)
			jet.local_coords = true
			jet.spread = 6.3
			jet.direction = Vector3.BACK
			jet.position = Vector3(side * (.636 + pipe * .213), .401, 2.38)
			_jets.append(jet)
	_sparks = _particles(Color("ff9142"), .48, 40)
	_sparks.one_shot = true
	_sparks.explosiveness = .98
	_sparks.direction = Vector3.UP
	_sparks.gravity = Vector3.DOWN * 17.0
	_sparks.spread = 80
	_sparks.particle_flag_align_y = true
	add_child(_chase)
	_chase.near = .074
	_chase.far = camera.far
	_chase.cull_mask = camera.cull_mask
	_chase.current = false
	_beams.light_color = Color("b0dfff")
	_beams.light_energy = 8.0
	_beams.spot_range = 21.0
	_beams.spot_angle = 34.0
	_beams.spot_attenuation = 1.6
	_beams.visible = false
	add_child(_beams)
	_burn.light_color = Color("1ca9ff")
	_burn.light_energy = 4.0
	_burn.omni_range = 3.3
	_burn.visible = false
	add_child(_burn)
	_road_glow.size = Vector2(4.1, 10.0)
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never;
instance uniform vec3 signals = vec3(0.);
void fragment(){
	vec2 p = vec2(abs(UV.x - .5),UV.y-.5);
	float ao = (1.-smoothstep(.19,.35,p.x))*(1.-smoothstep(.185,.285,abs(p.y)));
	float side = exp(-40.*abs(p.x-.25))*(1.-smoothstep(.03,.17,abs(p.y)));
	float beam = exp(-21.*abs(p.x-.157));
	float rear = beam * exp(-12.*abs(p.y-.257));
	float head = beam * exp(-6.*abs(p.y+.295));
	float edge = 1.-smoothstep(.37,.495,abs(p.y));
	float gleam = 1.-smoothstep(.01,.09,abs(p.x-.17));
	vec3 tail = mix(vec3(3.7,.089,.038),vec3(1.9,1.42,1.57),signals.y);
	tail *= 1.+1.25*signals.x+1.7*signals.z;
	ALBEDO = vec3(.01,.64,.89)*side + tail*rear + vec3(.64,1.52,2.01)*head;
	ALPHA = clamp(.89*ao+(.53+.37*gleam)*rear+.47*head+.37*side,0.,.96)*edge;
}
"""
	_road_glow.material = material
	_car(Vector3(4.45, 0, 7), Vector3.FORWARD, 0, false, false)
	_car(Vector3(-5.2, 0, -19), Vector3.BACK, 1, true, false)
	for i in range(-3, 4):
		for side: int in [-1, 1]:
			var lane := 60.0 * i + side * 1.8
			var z := _rng.randf_range(-158.0, 158.0)
			var x := _rng.randf_range(-158.0, 158.0)
			if i == 0:
				z = -45.0 if side == -1 else 58.0
				x = -38.0 if side == 1 else 80.0
			_auto(Vector3(lane, 0, z), Vector3.FORWARD * side)
			_auto(Vector3(x, 0, lane), Vector3.RIGHT * side)
			if i != 0:
				var kerb := 60.0 * i + side * 5.17
				_car(Vector3(kerb, 0, side * 42), Vector3.FORWARD * side, _rng.randi() % 6, i % 2 == 0, false)
				_car(Vector3(-side * 87, 0, kerb), Vector3.RIGHT * side, _rng.randi() % 6, i % 3 == 0, false)
			for agent in 2:
				var edge := 60.0 * i + side * 7.21
				var offset := -98.0 if agent == 0 else 68.0
				_courier(Vector3(edge, 0, offset + _rng.randf_range(-78, 78)), Vector3.FORWARD * side)
				_courier(Vector3(offset + _rng.randf_range(-78, 78), 0, edge), Vector3.RIGHT * side)
	_courier(Vector3(-7.21, 0, 5), Vector3.FORWARD)
	_courier(Vector3(7.21, 0, -15), Vector3.BACK)


# World-space droplets pass through the tail lights and drift over the
# wet road. Only the occupied vehicle emits spray.
func _mist(side: int) -> CPUParticles3D:
	var spray := CPUParticles3D.new()
	spray.emitting = false
	spray.amount = 29
	spray.lifetime = .37
	spray.local_coords = false
	spray.direction = Vector3(.24 * side, .23, .61)
	spray.spread = 25.
	spray.initial_velocity_min = 2.6
	spray.initial_velocity_max = 5.6
	spray.gravity = Vector3.DOWN * 5.
	spray.randomness = .45
	spray.scale_amount_min = .34
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(.74, .36)
	var mist := ShaderMaterial.new()
	mist.shader = preload("res://traffic/mist.gdshader")
	quad.material = mist
	spray.mesh = quad
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1., .127, .042, .48), Color(.23, .43, .62, 0.)])
	spray.color_ramp = gradient
	var size := Curve.new()
	size.add_point(Vector2(0, .18))
	size.add_point(Vector2(1, 1))
	spray.scale_amount_curve = size
	add_child(spray)
	return spray


func _particles(color: Color, duration: float, count: int) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.emitting = false
	particles.lifetime = duration
	particles.amount = count
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := BoxMesh.new()
	mesh.size = Vector3(.048, .048, .29) if duration < .2 else Vector3(.027, .16, .027)
	var shader := StandardMaterial3D.new()
	shader.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shader.albedo_color = color * 5.0
	mesh.material = shader
	particles.mesh = mesh
	particles.initial_velocity_min = 4.5
	particles.initial_velocity_max = 11.0
	particles.gravity = Vector3.ZERO
	var size := Curve.new()
	size.add_point(Vector2(0, 1))
	size.add_point(Vector2(1, 0))
	particles.scale_amount_curve = size
	add_child(particles)
	return particles


func _shower(point: Vector3) -> void:
	_sparks.global_position = point
	_sparks.restart()
	_sparks.emitting = true


func _auto(at: Vector3, facing: Vector3) -> void:
	for car in cars:
		if car.position.distance_to(at) < 5.0:
			at -= facing * 10.0
	_car(at, facing, _rng.randi() % 6, _rng.randf() < .32, true)


func _mesh(parent: Node3D, shape: Mesh, offset: Vector3, distance: float) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.mesh = shape
	inst.position = offset
	inst.visibility_range_end = distance
	inst.visibility_range_end_margin = 7.0
	parent.add_child(inst)
	return inst


func _collider(parent: CharacterBody3D, shape: Shape3D, y: float, layer: int) -> void:
	var solid := CollisionShape3D.new()
	solid.position.y = y
	solid.shape = shape
	parent.add_child(solid)
	parent.collision_layer = layer
	parent.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING


func _car(at: Vector3, facing: Vector3, paint: int, tall: bool, automatic: bool) -> void:
	var car := Vehicle.new()
	cars.append(car)
	add_child(car)
	car.position = at
	car.rotation.y = atan2(-facing.x, -facing.z)
	car.tall = tall
	car.automatic = automatic
	if automatic:
		_route(car, facing)
	car.cruise = _rng.randf_range(9.0, 14.4)
	var hull := BoxShape3D.new()
	hull.size = Vector3(2.182, 1.58 if tall else 1.178, 4.652)
	_collider(car, hull, hull.size.y * .5 + .16, 8)
	car.collision_mask = 1 | 2 | 4 | 8 | 16
	car.coach = _mesh(car, _models.body(tall), Vector3.ZERO, 167)
	var enamel: Color = PAINT[paint].srgb_to_linear()
	car.coach.set_instance_shader_parameter(&"enamel", Vector3(enamel.r, enamel.g, enamel.b))
	for z in [-1.48, 1.48]:
		for x in [-.94, .94]:
			var wheel := _mesh(car, _models.wheel(), Vector3(x, .378, z), 94)
			wheel.rotation.y = PI / 2 if x > 0 else -PI / 2
			wheel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			car.wheels.append(wheel)
	car.lamps = _mesh(car, _road_glow, Vector3(0, .032, 0), 75)
	car.lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _courier(at: Vector3, heading: Vector3) -> void:
	var bot := Courier.new()
	couriers.append(bot)
	add_child(bot)
	bot.anchor = at
	bot.position = at
	bot.pace = _rng.randf_range(1.23, 1.95)
	bot.heading = heading
	var hull := CapsuleShape3D.new()
	hull.radius = .315
	hull.height = 1.62
	_collider(bot, hull, .855, 16)
	bot.collision_mask = 1 | 2 | 4 | 8
	var coat: Color = COATS[_rng.randi() % 4]
	bot.torso = _mesh(bot, _models.courier(coat), Vector3.ZERO, 90)
	for side: int in [-1, 1]:
		var leg := _mesh(bot, _models.leg(), Vector3(side * .111, .752, 0), 80)
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bot.legs.append(leg)
		var arm := _mesh(bot.torso, _models.arm(coat), Vector3(side * .275, 1.262, 0), 80)
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bot.arms.append(arm)


func _closest() -> Vehicle:
	var best: Vehicle
	var nearest := 3.7
	for car in cars:
		var d := _player.global_position.distance_to(car.global_position)
		if d < nearest:
			best = car
			nearest = d
	return best


func can_enter() -> bool:
	return not driving and _closest() != null


func toggle_vehicle() -> bool:
	if driving:
		reset()
		return true
	current = _closest()
	if current == null:
		return false
	driving = true
	current.add_to_group("occupied")
	current.automatic = false
	boost = current.nitro
	active_model = "Bastion U6" if current.tall else "Vesper GT"
	_player_layer = _player.collision_layer
	_player_mask = _player.collision_mask
	_player_visible = _player.visible
	_player.collision_layer = 0
	_player.collision_mask = 0
	_player.visible = false
	_player.velocity = Vector3.ZERO
	_player.global_position = current.global_position
	_chase.current = true
	for jet in _jets:
		jet.reparent(current.coach, false)
	_camera_yaw = current.rotation.y
	_steer = 0.0
	_player.rotation.y = current.rotation.y
	_drift = -current.basis.z * current.speed
	_orbit = 0.0
	_pitch = .265
	_shake = 0.0
	_look_timer = 0.0
	_update_view(0)
	if not current.claimed:
		current.claimed = true
		incident.emit(12)
	return true


func _exit_point() -> Vector3:
	var probe := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.82
	shape.radius = .49
	probe.shape = shape
	probe.collision_mask = 1 | 4 | 8 | 16
	for side in [Vector3.LEFT * 2.16, Vector3.RIGHT * 2.16, Vector3.BACK * 3.37, Vector3.FORWARD * 3.37]:
		var next: Vector3 = current.global_transform * side
		probe.transform.origin = next + Vector3.UP * 1.0
		if get_world_3d().direct_space_state.intersect_shape(probe, 1).is_empty():
			return next + Vector3.UP * .06
	return current.global_position + Vector3.UP * 2.1


func reset() -> void:
	if not driving:
		return
	_player.global_position = _exit_point()
	_player.rotation.y = current.rotation.y
	_player.collision_layer = _player_layer
	_player.collision_mask = _player_mask
	_player.visible = _player_visible
	_player.velocity = Vector3.ZERO
	_fps.current = true
	_beams.visible = false
	_burn.visible = false
	for jet in _jets:
		jet.emitting = false
	for spray in _sprays:
		spray.emitting = false
	driving = false
	current.remove_from_group("occupied")
	boosting = false
	speed_kmh = 0.0
	current.coach.rotation = Vector3.ZERO
	current.speed = 0.0
	current = null


func look(offset: Vector2) -> void:
	_orbit = wrapf(_orbit - offset.x * 1.5, -PI, PI)
	_pitch = clampf(_pitch + offset.y, .029, .95)
	_look_timer = 1.55


func _boom_length(focus: Vector3, arm: Vector3, length: float) -> float:
	var cast := PhysicsShapeQueryParameters3D.new()
	cast.shape = _boom
	cast.transform.origin = focus
	cast.motion = arm * length
	cast.exclude = [current.get_rid()]
	cast.collision_mask = 1 | 8
	var safe := get_world_3d().direct_space_state.cast_motion(cast)
	return maxf(.37, length * safe[0] - .07)


func _update_view(dt: float) -> void:
	_camera_yaw = lerp_angle(_camera_yaw, current.rotation.y, 1.0 - exp(-8.2 * dt))
	_look_timer -= dt
	if _look_timer < 0.0:
		_orbit = lerp_angle(_orbit, 0.0, 1.0 - exp(-4.5 * dt))
		_pitch = lerpf(_pitch, .265, 1.0 - exp(-4.5 * dt))
	var focus := current.global_position + Vector3.UP * (1.56 if current.tall else 1.23)
	var arm := Vector3(0, sin(_pitch), cos(_pitch)).rotated(Vector3.UP, _camera_yaw + _orbit)
	var speed := absf(current.speed)
	var length := 6.78 + .037 * speed
	length = _boom_length(focus, arm, length)
	# Raise the camera above the chassis in tight spaces.
	if length < 3.4:
		arm = Vector3(0, .964, .266).rotated(Vector3.UP, _camera_yaw + _orbit)
		length = _boom_length(focus, arm, 5.5)
	_shake = maxf(0.0, _shake - 1.4 * dt)
	_chase.global_position = focus + arm * length + Vector3.UP * _shake * sin(_elapsed * 89)
	_chase.look_at(focus)
	_chase.rotate_object_local(Vector3.BACK, _steer * .014)
	_chase.fov = 69.0 + minf(14.0, speed * .34) + (3.0 if boosting else 0.0)
	_beams.visible = true
	_beams.global_transform = (
		current.global_transform * Transform3D(Basis(Vector3.RIGHT, -.13), Vector3(0, .86, -2.39))
	)
	for jet in _jets:
		jet.emitting = boosting
	for i in _sprays.size():
		var spray := _sprays[i]
		var side := -1. if i == 0 else 1.
		spray.global_transform = (
			current.global_transform * Transform3D(Basis.IDENTITY, Vector3(.977 * side, .11, 1.689))
		)
		spray.emitting = current.speed > 7.
		spray.scale_amount_max = clampf(.44 + speed * .019, .69, 1.46)
	_burn.visible = boosting
	_burn.global_position = current.global_transform * Vector3(0, .58, 2.56)


func _spin(car: Vehicle, dt: float, steer := 0.0) -> void:
	car.wheel_angle = wrapf(car.wheel_angle - car.speed * dt / .378, -PI, PI)
	for i in 4:
		var turn := Basis(Vector3.UP, PI / 2 if i % 2 else -PI / 2)
		if i == 2:
			steer = 0.0
		car.wheels[i].basis = Basis(Vector3.UP, steer * .47) * Basis(Vector3.RIGHT, car.wheel_angle) * turn


func _drive(dt: float) -> void:
	var throttle := float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	var turn := float(Input.is_physical_key_pressed(KEY_A)) - float(Input.is_physical_key_pressed(KEY_D))
	var brake := Input.is_physical_key_pressed(KEY_SPACE)
	_braking = brake or current.speed * throttle < 0.
	boosting = (
		throttle > 0.0
		and Input.is_physical_key_pressed(KEY_SHIFT)
		and not brake
		and boost > (0.0 if boosting else .21)
	)
	boost = clampf(boost + dt * (-.31 if boosting else .124), 0, 1)
	current.nitro = boost
	var cap := 28.0 if current.tall else 34.0
	var max_speed := (cap * 1.51 if boosting else cap) if throttle > 0 else 12.5
	var acceleration := 12.0 if current.tall else 16.0
	if boosting:
		acceleration *= 1.75
	if current.speed * throttle < 0.0:
		acceleration = 30.0
	elif throttle == 0:
		acceleration = 5.3
	if brake:
		throttle = 0.0
		acceleration = 26.0
	# Ramp the body speed separately from momentum, so hard turns transfer
	# lateral velocity smoothly. The handbrake reduces tire grip.
	var previous_speed := current.speed
	current.speed = move_toward(current.speed, throttle * max_speed, acceleration * dt)
	var speed := absf(current.speed)
	_steer = move_toward(_steer, turn, dt * 7.0)
	var yaw := minf(speed * .28, 2.22) * _steer * signf(current.speed)
	yaw *= (1.28 if brake else 1.0) / (1.0 + speed * .019)
	var old_basis := current.basis
	current.rotate_y(yaw * dt)
	if current.test_move(current.global_transform, Vector3.ZERO, null, .001, true):
		current.basis = old_basis
	var forward := -current.basis.z
	_drift = _drift.lerp(forward * current.speed, 1.0 - exp(-dt * (3.1 if brake else 11.2)))
	var displacement := _drift * dt
	var collision := current.move_and_collide(displacement)
	if collision:
		var other := collision.get_collider()
		if (
			other is CollisionObject3D
			and other.collision_layer & (4 | 16)
			and other.has_method("take_hit")
			and speed > 5
		):
			other.take_hit(speed * 10.0, _drift.normalized())
			current.speed *= .92
			_shake = .14
		else:
			var normal := collision.get_normal()
			var impact := -_drift.dot(normal)
			_drift = _drift.slide(normal)
			current.speed = _drift.dot(forward)
			current.move_and_collide(collision.get_remainder().slide(normal))
			if impact > 9.0 and _impact_timer <= 0.0:
				_impact_timer = .74
				_shake = .23
				_shower(collision.get_position())
				crash.emit((impact - 8.0) * (.32 if current.tall else .59))
				if not driving:
					return
	var at := current.position
	at.x = clampf(at.x, -213, 213)
	at.z = clampf(at.z, -213, 213)
	at.y = 0
	current.position = at
	current.coach.rotation.z = lerpf(current.coach.rotation.z, -yaw * .029, dt * 8.0)
	current.coach.rotation.x = lerpf(
		current.coach.rotation.x, (current.speed - previous_speed) * .061, dt * 6.0
	)
	_spin(current, dt, _steer)
	speed_kmh = absf(current.speed) * 3.6
	_player.global_position = current.global_position
	_player.rotation.y = current.rotation.y
	_update_view(dt)


# Route to a random intersection and draw a quarter-circle turn into the
# outbound lane. The next route starts at the tangent of the previous bend.
func _route(car: Vehicle, heading: Vector3) -> void:
	var right := heading.cross(Vector3.UP)
	var avenue := snappedf(car.position.dot(right), 60.0)
	var crossing := ceilf((car.position.dot(heading) + 12.0) / 60.0) * 60.0
	crossing = minf(crossing + 60.0 * _rng.randi_range(0, 3), 180.0)
	var turn := -1.0 if _rng.randf() < .5 else 1.0
	if absf(avenue) >= 180.0:
		turn = -signf(avenue)
	car.next_heading = right * turn
	var radius := 4.38 if turn > 0.0 else 7.32
	var corner := heading * (crossing - 1.8 * turn) + right * (avenue + 1.8)
	var handle := radius * .552285
	car.progress = 0.0
	car.road = Curve3D.new()
	car.road.bake_interval = .75
	car.road.add_point(car.position)
	car.road.add_point(corner - heading * radius, Vector3.ZERO, heading * handle)
	car.road.add_point(corner + car.next_heading * radius, -car.next_heading * handle)


func _autopilot(car: Vehicle, dt: float) -> void:
	var heading := -car.basis.z
	var along := heading.dot(car.position)
	# Alternate intersection priority every six seconds.
	var to_crossing := fposmod(-along, 60.0)
	var red := (fmod(_elapsed, 12.0) < 6.0) == (absf(heading.x) > .5)
	var length := car.road.get_baked_length()
	var remaining := length - car.progress
	var target := car.cruise
	if remaining < 16.0:
		target = minf(target, 7.4)
	elif red and to_crossing > 11.45 and to_crossing < 21.0:
		target = minf(target, (to_crossing - 11.45) * 1.85)
	car.speed = move_toward(car.speed, target, dt * (5.0 if target > car.speed else 14.0))
	var proposed := minf(length, car.progress + car.speed * dt)
	var destination := car.road.sample_baked(proposed)
	var tangent := car.next_heading
	if proposed < length - .1:
		tangent = (car.road.sample_baked(minf(length, proposed + .65)) - destination).normalized()
	var yaw := atan2(-tangent.x, -tangent.z)
	var facing := Transform3D(Basis(Vector3.UP, yaw), car.position)
	if car.test_move(facing, tangent * (.58 + car.speed * .21), null, .002, true):
		car.speed = 0.0
		car.blocked += dt
		# Only recycle a stranded route beyond the visual horizon.
		if car.blocked > 7.0 and car.position.distance_to(_player.global_position) > 174.0:
			_recycle(car)
		return
	car.blocked = 0.0
	car.progress = proposed
	car.position = destination
	car.rotation.y = yaw
	if proposed >= length:
		_route(car, car.next_heading)
	if car.position.distance_to(_player.global_position) < 54.0:
		_spin(car, dt)


func _recycle(car: Vehicle) -> void:
	var heading := Vector3.FORWARD if _rng.randf() < .5 else Vector3.RIGHT
	if _rng.randf() < .5:
		heading = -heading
	var slot := heading.cross(Vector3.UP) * (60.0 * _rng.randi_range(-3, 3) + 1.8) - heading * 151.0
	var start := Transform3D(Basis(Vector3.UP, atan2(-heading.x, -heading.z)), slot)
	if (
		slot.distance_to(_player.global_position) > 174.0
		and not car.test_move(start, heading * 5.0, null, .002, true)
	):
		car.transform = start
		car.blocked = 0.0
		_route(car, heading)


func _walk(bot: Courier, dt: float) -> void:
	if bot.offline > 0:
		bot.offline -= dt
		if bot.offline <= 0:
			if bot.anchor.distance_to(_player.global_position) < 19:
				bot.offline = 5.0
			else:
				bot.position = bot.anchor
				bot.collision_layer = 16
				bot.visible = true
		return
	var away := bot.position - _player.global_position
	if away.length_squared() > 110.0 * 110.0:
		return
	if (
		(driving and speed_kmh > 17.0 and away.length() < 12)
		or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and away.length() < 23)
	):
		bot.panic = 3.75
		if away.dot(bot.heading) < 0:
			bot.heading *= -1
	bot.panic -= dt
	var speed := bot.pace * (3.7 if bot.panic > 0 else 1.0)
	if bot.position.dot(bot.heading) >= 185 or bot.move_and_collide(bot.heading * speed * dt):
		bot.heading *= -1
	bot.rotation.y = atan2(-bot.heading.x, -bot.heading.z)
	bot.step += dt * speed * 4.66
	bot.legs[0].rotation.x = sin(bot.step) * .449
	bot.legs[1].rotation.x = -bot.legs[0].rotation.x
	bot.torso.position.y = .017 * cos(2. * bot.step)
	bot.torso.rotation.y = .104 * sin(bot.step)
	bot.torso.rotation.x = -.106 if bot.panic > 0 else -.021
	bot.arms[0].rotation.x = -bot.legs[0].rotation.x * (.98 if bot.panic > 0 else .617)
	bot.arms[1].rotation.x = -bot.arms[0].rotation.x


func _lights(car: Vehicle, previous_speed: float) -> void:
	var braking := (
		_braking if current == car else previous_speed > car.speed or (car.automatic and car.speed < .12)
	)
	var alarm := car.alarm > 0. and fmod(car.alarm, .42) < .21
	var state := Vector3(float(braking), float(car.speed < -.15), float(alarm))
	if state != car.lights:
		car.lights = state
		car.coach.set_instance_shader_parameter(&"signals", state)
		car.lamps.set_instance_shader_parameter(&"signals", state)


func _physics_process(dt: float) -> void:
	if _player == null:
		return
	_elapsed += dt
	_impact_timer -= dt
	if driving:
		_drive(dt)
	for car in cars:
		car.alarm -= dt
		var previous_speed := car.speed
		if car.automatic:
			_autopilot(car, dt)
		_lights(car, previous_speed)
	for bot in couriers:
		_walk(bot, dt)
