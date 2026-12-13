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

# godot --headless --fixed-fps 60 --script tools/test_input.gd -- --verify
extends SceneTree

# Exercise the engine's input queue, including physical key polling, without
# assigning the player's movement, camera rotation or action flags directly.
var app
var failed := 0
var checks := 0


func _initialize() -> void:
	if "--verify" not in OS.get_cmdline_user_args():
		push_error("Pass -- --verify to isolate this test from the player profile.")
		quit(2)
		return
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(message)


func _frames(count := 2) -> void:
	Input.flush_buffered_events()
	for i in count:
		await physics_frame


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _look(delta: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = delta
	event.screen_relative = delta
	Input.parse_input_event(event)


func _fire(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	Input.parse_input_event(event)


func _on_foot() -> void:
	await app.launch(true)
	await _frames(8)
	var p = app.game.player
	var start: Vector3 = p.position
	var yaw: float = p.rotation.y
	var pitch: float = p.camera.rotation.x
	# Keys first, with a mouse burst interleaved around another held key.
	_key(KEY_W, true)
	await _frames()
	for burst in 6:
		for i in 32:
			_look(Vector2(1, .5))
			if burst == 0 and i == 15:
				_key(KEY_D, true)
				_fire(true)
		await _frames(1)
	await _frames(4)
	_check(p.position.z < start.z - .4 and p.position.x > start.x + .2, "Mouse blocked diagonal movement")
	_check(p.rotation.y < yaw - .32, "W+D lost horizontal mouse motion")
	_check(p.camera.rotation.x < pitch - .15, "W+D lost vertical mouse motion")
	_check(p.recovery > 0, "Firing did not repeat while looking and moving")

	# Release the mouse first. Both movement and turning should continue.
	_fire(false)
	_key(KEY_D, false)
	start = p.position
	yaw = p.rotation.y
	_look(Vector2(-96, -10))
	await _frames(10)
	_check(p.recovery == 0, "Fire remained active after release")
	_check(p.position.z < start.z - 1.0, "Releasing fire interrupted W")
	_check(p.rotation.y > yaw + .13, "Strafe release interrupted mouse look")
	_key(KEY_W, false)
	await _frames(12)

	# Mouse first. Release the keys while fire stays down, then keep looking.
	_look(Vector2(-42, 0))
	_fire(true)
	await _frames()
	start = p.position
	yaw = p.rotation.y
	_key(KEY_A, true)
	_look(Vector2(-64, 0))
	await _frames(7)
	_check(p.position.x < start.x - .2, "Holding fire blocked strafe")
	_check(p.rotation.y > yaw + .09, "Strafe blocked mouse look")
	_key(KEY_A, false)
	await _frames(10)
	_check(p.velocity.length() < .1, "Strafe remained active after release")
	_check(p.recovery > 0, "Releasing the keyboard interrupted fire")
	_fire(false)
	start = p.position
	pitch = p.camera.rotation.x
	_look(Vector2(5, -30))
	_tap(KEY_SPACE)
	_look(Vector2(5, -30))
	await _frames(4)
	_check(p.position.y > start.y + .35, "Mouse blocked jump")
	_check(p.camera.rotation.x > pitch + .08, "Jump blocked mouse look")

	# Queue movement, then pause within the same tick. Neither that delta
	# nor motion over the pause menu may turn the camera on resume.
	yaw = p.rotation.y
	_look(Vector2(101, 0))
	_tap(KEY_ESCAPE)
	await _frames()
	_check(app.state == "pause", "Could not pause from gameplay")
	_check(is_equal_approx(p.rotation.y, yaw), "Pending look applied after pause began")
	_look(Vector2(174, 0))
	await _frames()
	_tap(KEY_ESCAPE)
	await _frames()
	_check(app.state == "play" and is_equal_approx(p.rotation.y, yaw), "Paused look leaked into gameplay")


func _in_vehicle() -> void:
	await app.launch(false)
	var game = app.game
	var p = game.player
	p.position = Vector3(3, .1, 7)
	await _frames(4)
	_tap(KEY_E)
	await _frames()
	if not game.driving():
		_check(false, "Could not enter the parked car")
		return
	var camera := root.get_camera_3d()
	var start: Vector3 = p.position
	var pitch := camera.rotation.x
	var yaw := camera.rotation.y
	_key(KEY_W, true)
	_key(KEY_SHIFT, true)
	for i in 10:
		_look(Vector2(12, 8))
		await _frames(1)
	await _frames(2)
	_check(game.traffic.boosting and p.position.z < start.z - .3, "Mouse blocked boost and throttle")
	_check(absf(camera.rotation.x - pitch) > .08, "Throttle blocked camera tilt")
	_check(absf(camera.rotation.y - yaw) > .18, "Throttle blocked camera orbit")
	_key(KEY_SHIFT, false)
	var heading: float = p.rotation.y
	pitch = camera.rotation.x
	_look(Vector2(-15, -31))
	_key(KEY_A, true)
	_look(Vector2(-15, -31))
	await _frames(10)
	_check(not game.traffic.boosting and p.rotation.y > heading + .05, "Mouse blocked steering or boost release")
	_check(absf(camera.rotation.x - pitch) > .06, "Steering blocked camera tilt")
	_key(KEY_W, false)
	_key(KEY_A, false)
	_tap(KEY_E)
	await _frames(4)
	_check(not game.driving() and p.camera.current, "Exit did not restore first-person controls")
	yaw = p.rotation.y
	_key(KEY_S, true)
	_look(Vector2(-76, 0))
	await _frames(5)
	_check(p.rotation.y > yaw + .1 and p.velocity.length() > 1, "Combined controls failed after exit")
	_key(KEY_S, false)
	await _frames()


func _run() -> void:
	seed(132)
	app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await _on_foot()
	await _in_vehicle()
	app.queue_free()
	# Give real-time audio a chance to stop under --fixed-fps.
	for i in 10:
		OS.delay_msec(12)
		await process_frame
	print("Simultaneous input checks: %d run, %d failed" % [checks, failed])
	quit(int(failed > 0))
