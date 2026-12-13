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
const Gauntlet = preload("res://stage/gauntlet.gd")
const MODES := ["PULSE", "SCATTER", "LANCE"]
var game
var camera := Camera3D.new()
var hand := Gauntlet.new()
var mode := 0
var ammo := [0, 24, 14]
var recovery := 0.0
var dash_time := 0.0
var dash_cd := 0.0
var jumps := 0
var cycle := 0.0
var step := 0
var hurt := 0.0
var hit := 0.0
var confirmed := false
var hp := 100.0
var shield := 50.0
var invincible := 0.0
var direction_hit := Vector3.ZERO
var airborne := 0.0
var want_jump := false
var want_dash := false
var want_cast := false
var held := false


func _ready():
	collision_layer = 2
	collision_mask = 1 | 8 | 4
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .4
	capsule.height = 1.86
	collider.shape = capsule
	collider.position.y = .93
	add_child(collider)
	add_child(camera)
	camera.position.y = 1.65
	camera.near = .036
	camera.far = 610
	camera.current = true
	camera.add_child(hand)


func reset(pos: Vector3):
	global_position = pos
	rotation = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	camera.position.y = 1.65
	velocity = Vector3.ZERO
	shield = 50
	hp = 100
	invincible = 2
	dash_cd = 0
	hurt = 0
	jumps = 0
	airborne = 0
	hit = 0
	held = false
	dash_time = 0
	recovery = 0
	ammo = [0, 24, 14]
	hand.swap(0)
	mode = 0
	clear_inputs()


func clear_inputs():
	want_jump = false
	want_dash = false
	want_cast = false


func look(offset: Vector2) -> void:
	rotate_y(-offset.x)
	camera.rotation.x = clampf(camera.rotation.x - offset.y, -1.45, 1.45)
	hand.drift = (hand.drift + offset * .12).limit_length(.045)


func _input(event: InputEvent):
	# The session is paused for menus and focus loss. Pointer capture is
	# independent of key presses and releases, including during transitions.
	if game.driving():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE:
				want_jump = true
			KEY_SHIFT:
				want_dash = true
			KEY_1, KEY_2, KEY_3:
				switch(event.physical_keycode - KEY_1)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		held = event.pressed
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				want_cast = true
			MOUSE_BUTTON_RIGHT:
				want_dash = true
			MOUSE_BUTTON_WHEEL_UP:
				switch((mode + 2) % 3)
			MOUSE_BUTTON_WHEEL_DOWN:
				switch((mode + 1) % 3)


func switch(index: int):
	if index == mode:
		return
	mode = index
	hand.swap(index)
	recovery = maxf(.15, recovery)
	game.sfx("switch", -9)


func _physics_process(dt):
	dash_cd = maxf(0, dash_cd - dt)
	recovery = maxf(0, recovery - dt)
	invincible -= dt
	dash_time -= dt
	hurt = maxf(0, hurt - dt * 2.2)
	hit = maxf(0, hit - dt)
	if game.driving():
		held = false
		clear_inputs()
		return
	var ax := int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
	var az := int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	var wish := basis * Vector3(ax, 0, az).normalized()
	var grounded := is_on_floor()
	if grounded:
		jumps = 0
		if airborne > .38:
			game.sfx("land", -12)
		airborne = 0
	else:
		airborne += dt
		if airborne > .14:
			jumps = maxi(jumps, 1)
	var flat := Vector3(velocity.x, 0, velocity.z)
	if want_dash and dash_cd <= 0:
		flat = (wish if wish != Vector3.ZERO else -basis.z) * 32
		velocity.y = maxf(0, velocity.y)
		dash_time = .14
		dash_cd = 1.24
		game.sfx("dash", -4)
	elif dash_time <= 0:
		if grounded:
			flat = flat.move_toward(wish * 11.8, dt * (80 if wish == Vector3.ZERO else 68))
		elif wish != Vector3.ZERO:
			flat += wish * clampf(12.6 - flat.dot(wish), 0, dt * 26)
			flat = flat.limit_length(18)
		else:
			flat = flat.move_toward(Vector3.ZERO, dt * 7.5)
	velocity.x = flat.x
	velocity.z = flat.z
	velocity.y -= dt * 26
	if want_jump and jumps < 2:
		velocity.y = 10.5
		jumps += 1
		game.sfx("dash", -13)
	if velocity.y < 2.0:
		for pad in get_tree().get_nodes_in_group("pad"):
			var diff: Vector3 = global_position - pad.global_position
			if absf(diff.y) < .6 and diff.length() < 1.95:
				velocity.y = 26
				jumps = 1
				game.sfx("dash", 0)
				break
	move_and_slide()
	var pace := clampf(flat.length() / 12., 0, 1) if grounded else .0
	cycle += dt * (pace * 10 + 1)
	if floori(cycle / PI) > step:
		step = floori(cycle / PI)
		if pace > .3:
			game.sfx("step", -18)
	var base_fov: float = game.app.prefs.fov
	camera.fov = lerpf(camera.fov, base_fov + (8.0 if dash_time > 0 else pace * 1.6), dt * 12)
	camera.position.y = 1.65 + sin(cycle * 2) * .018 * pace + randf_range(-1, 1) * hurt * .06
	camera.rotation.z = lerpf(camera.rotation.z, -ax * .017 + hurt * .04, dt * 10)
	hand.animate(dt, cycle, pace, velocity.y)
	if recovery <= 0 and (want_cast or held):
		cast()
	clear_inputs()


func cast():
	if mode and ammo[mode] <= 0:
		switch(0)
		return
	if mode:
		ammo[mode] -= 1
	recovery = [.119, .67, .87][mode]
	game.sfx("cast" + str(mode), -5)
	hand.pulse()
	game.raise_heat(0.85 if mode == 0 else 3)
	var space := get_world_3d().direct_space_state
	var start := camera.global_position
	var impacted := false
	var was_kill: int = game.kills
	for i in 10 if mode == 1 else 1:
		var dir: Vector3 = -camera.global_basis.z
		if i > 0:
			var radius := .129 * sqrt(float(i) / 10)
			dir = (
				(dir + camera.global_basis * Vector3(cos(i * 2.4) * radius, sin(i * 2.4) * radius, 0))
				. normalized()
			)
		var end := start + dir * 196
		var pierce := 3 if mode == 2 else 1
		var skip: Array[RID] = []
		for j in pierce:
			var query := PhysicsRayQueryParameters3D.create(start, end, 1 | 4 | 8 | 16, skip)
			var result := space.intersect_ray(query)
			if not result:
				break
			var obj: Node = result.collider
			var was_foe := obj.is_in_group("foe")
			var point: Vector3 = result.position
			if obj.has_method("take_hit"):
				var damage: float = [19., 14., 132.][mode]
				if game.fury > 0:
					damage *= 1.75
				obj.take_hit(damage, dir)
				impacted = true
			if was_foe and j + 1 < pierce:
				skip.append(result.rid)
			else:
				end = point
				break
		game.trail(hand.tip.global_position, end, Gauntlet.COLORS[mode], mode)
	if impacted:
		hit = .15
		confirmed = game.kills > was_kill
		game.sfx("hit", -12)
