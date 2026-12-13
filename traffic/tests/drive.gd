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

# Run with godot --headless --fixed-fps 60 --script traffic/tests/drive.gd
extends SceneTree

var traffic := preload("res://traffic/traffic.gd").new()
var player := CharacterBody3D.new()
var camera := Camera3D.new()
var heat := 0
var damage := 0.0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, reason: String) -> void:
	if not condition:
		push_error(reason)
		failures += 1


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _run() -> void:
	player.add_child(camera)
	root.add_child(player)
	camera.current = true
	player.position = Vector3(2, 0, 7)
	player.collision_layer = 2
	player.collision_mask = 9
	root.add_child(traffic)
	traffic.build(player, camera)
	traffic.incident.connect(func(n): heat += n)
	traffic.crash.connect(func(n): damage += n)
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(34, 14, 2)
	collider.shape = box
	wall.add_child(collider)
	wall.position = Vector3(0, 7, -70)
	root.add_child(wall)
	await physics_frame
	_check(traffic.can_enter(), "Parked car outside reach")
	if not traffic.toggle_vehicle():
		push_error("Could not enter car")
		quit(1)
		return
	_check(heat == 12 and not camera.current, "Missing heat or chase camera")
	for wheel in traffic.current.wheels:
		_check(wheel.basis.z.x * wheel.position.x > 0., "Wheel detail faces into chassis")
	traffic.couriers[0].position = Vector3(4.45, 0, -24.5)
	traffic.couriers[0].heading = Vector3.FORWARD
	_key(KEY_W, true)
	_key(KEY_SHIFT, true)
	for i in 120:
		await physics_frame
	_check(traffic.speed_kmh > 150 and traffic.boost < .5, "Boost did not accelerate")
	_check(heat == 20, "Courier impact failed")
	for spray in traffic._sprays:
		_check(spray.emitting, "Moving tires should spray water")
	for i in 60:
		await physics_frame
	_check(damage > 0 and player.position.z > -69, "Wall impact failed")
	_key(KEY_W, false)
	_key(KEY_SHIFT, false)
	_key(KEY_S, true)
	_key(KEY_D, true)
	for i in 100:
		await physics_frame
	_check(player.position.x > 10 and player.rotation.y > 1, "Reverse steering failed")
	_check(traffic.current.lights.y == 1., "Reverse lamps did not respond")
	_key(KEY_S, false)
	_key(KEY_D, false)
	_check(traffic.toggle_vehicle() and not traffic.driving, "Could not exit")
	_check(camera.current and player.visible, "Player visibility or camera not restored")
	for spray in traffic._sprays:
		_check(not spray.emitting, "Spray persisted after exiting")
	_check(player.collision_mask == 9 and player.collision_layer == 2, "Collision state lost")
	if failures == 0:
		print("Driving checks passed.")
	quit(0 if failures == 0 else 1)
