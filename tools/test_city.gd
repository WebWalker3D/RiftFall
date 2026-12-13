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

# godot --headless --fixed-fps 60 --script tools/test_city.gd -- --verify
extends SceneTree

# Use the actual scene, viewport events, physics, and contract callbacks. Move
# directly between distant locations so navigation skill never affects the test.
var app
var game
var checks := 0
var failed := 0


func _initialize() -> void:
	if not "--verify" in OS.get_cmdline_user_args():
		push_error("Include -- --verify to keep the game in temporary mode.")
		quit(2)
		return
	_run.call_deferred()


func _check(condition: bool, reason: String) -> void:
	checks += 1
	if not condition:
		failed += 1
		push_error(reason)


func _wait(frames := 2) -> void:
	for i in frames:
		await process_frame


func _tap(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event, true)
	await _wait()


func _click(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point + app.ui.origin
		event.button_index = button
		event.pressed = down
		root.push_input(event, true)
	await _wait()


func _move(point: Vector2) -> void:
	var pos := Vector3(point.x, 0, point.y)
	if game.driving():
		game.traffic.current.position = pos
	game.player.position = pos
	game.player.velocity = Vector3.ZERO
	await _wait()


func _run() -> void:
	create_timer(45).timeout.connect(
		func():
			push_error("Freemode test timed out")
			quit(1)
	)
	seed(1977)
	app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await _wait()
	_check(app.temporary and app.state == "title" and paused, "Expected temporary title screen")
	await _tap(KEY_ENTER)
	await _wait(8)
	game = app.game
	if game == null or game.arena or app.state != "play":
		push_error("Could not start Freemode from the title screen")
		quit(1)
		return
	_check(not paused and game.district() == "PORT ZERO", "Incorrect Freemode spawn")
	_check(app.ui.g == game, "UI missing game reference")
	await _tap(KEY_E)
	_check(not game.driving() and "CLOSER" in game.alert, "Car acquired from out of range")
	await _wait(ceili(game.alert_time * 60) + 2)
	_check(game.alert_time <= 0, "Notification did not expire")
	await _map()
	await _driving_jobs()
	await _on_foot()
	await _respawn()
	await _tap(KEY_ESCAPE)
	_check(app.state == "pause" and paused, "Escape should pause the city")
	await _tap(KEY_UP)
	await _tap(KEY_ENTER)
	_check(app.state == "title" and app.game == null, "Could not return to the title")
	app.queue_free()
	# The audio thread runs on wall time even with a fixed simulation rate.
	for i in 10:
		OS.delay_msec(12)
		await process_frame
	print("Freemode checks: %d run, %d failed" % [checks, failed])
	quit(1 if failed else 0)


func _route_to(destination: Vector2) -> void:
	var path: PackedVector2Array = game.itinerary
	_check(path.size() >= 2, "Route is empty")
	if path.size() < 2:
		return
	_check(path[0].is_equal_approx(game.position_2d()), "Route should start at player")
	_check(path[-1].is_equal_approx(destination), "Wrong route destination")
	# Interior segments must follow an avenue. The first and last segments
	# may connect an off-street position to the nearest road.
	for i in range(1, path.size() - 2):
		var a := path[i]
		var b := path[i + 1]
		var ns := is_equal_approx(a.x, b.x) and is_equal_approx(a.x, snappedf(a.x, 60))
		var ew := is_equal_approx(a.y, b.y) and is_equal_approx(a.y, snappedf(a.y, 60))
		_check(ns or ew, "Route cuts through a city block from %s to %s" % [a, b])


func _map() -> void:
	await _tap(KEY_M)
	_check(app.state == "map" and paused, "M should pause the city for navigation")
	var before: float = game.time
	for point in [Vector2(-120, -60), Vector2(60, 125)]:
		await _click(app.ui.MAP_CENTER + (point + Vector2(3, 2)) * app.ui.SCALE)
		_check(game.waypoint == point, "Map failed to snap to a nearby service or job")
		_route_to(point)
	# Also cover horizontal roads, perpendicular roads and an unsnapped pin.
	await _move(Vector2(16, 0))
	for point in [Vector2(-92, 120), Vector2(0, -43), Vector2(137, 137)]:
		await _click(app.ui.MAP_CENTER + point * app.ui.SCALE)
		_route_to(point)
	await _click(app.ui.MAP_CENTER, MOUSE_BUTTON_RIGHT)
	_check(game.waypoint == game.NONE and game.itinerary.is_empty(), "Right-click did not clear the route")
	await _click(app.ui.MAP_CENTER + Vector2(235, 0) * app.ui.SCALE)
	_check(game.waypoint == game.NONE, "Out-of-bounds waypoint accepted")
	await _click(Vector2(1100, 250))
	_check(game.waypoint == game.JOB_POS[0], "Contract list failed to select Night Run")
	_check(game.time == before, "Simulation advanced under the map")
	await _tap(KEY_ESCAPE)
	_check(app.state == "play" and not paused, "Map did not resume Freemode")
	await _move(game.JOB_POS[0])
	_check(game.waypoint == game.NONE and game.itinerary.is_empty(), "Reached waypoint did not clear")
	await _tap(KEY_F)
	_check(
		game.active == -1 and "VEHICLE" in game.alert and game.alert_time > 0, "Night Run must require a car"
	)
	await _move(game.DEPOTS[0])
	await _tap(KEY_F)
	_check(app.bank.cash == 0 and "REQUIRES" in game.alert, "Refit should reject insufficient funds")


func _enter() -> void:
	var at: Vector3 = game.traffic.cars[0].position
	await _move(Vector2(at.x - 2.0, at.z))
	_check(game.traffic.can_enter(), "Cannot approach starting car")
	await _tap(KEY_E)
	_check(game.driving() and game.engine.playing, "E did not start driving")
	_check(not game.player.visible and not game.player.camera.current, "Vehicle camera not activated")


func _contract(index: int) -> void:
	await _move(game.JOB_POS[index])
	_check(game.nearby == index, "Wrong contract beacon")
	await _tap(KEY_F)
	_check(game.active == index and game.deadline > 0, "Contract did not start")
	_check(game.JOB_NAMES[index] in game.alert and game.alert_time > 0, "Contract instructions missing")


func _paid(jobs: int, expected: int) -> void:
	_check(app.bank.jobs == jobs and app.bank.cash == expected, "Incorrect payout for contract %d" % jobs)
	_check(game.active == -1 and "COMPLETE" in game.alert, "Missing job completion")
	_check(game.stars() == 0 and game.heat == 0, "Completing a job should remove heat")
	_check(game.target == game.NONE and not game.gate.visible, "Contract gate remained after completion")


func _driving_jobs() -> void:
	await _enter()
	_check(game.stars() == 1 and game.heat > 0, "Taking a car did not generate heat")
	var hot: float = game.heat
	await _wait(10)
	_check(game.heat == hot, "Heat started falling before cooldown elapsed")
	game.cooldown = .02
	await _wait(8)
	_check(game.heat < hot, "Heat failed to decay")
	await _contract(0)
	var deadline: float = game.deadline
	await _tap(KEY_M)
	await _click(app.ui.MAP_CENTER + game.DEPOTS[1] * app.ui.SCALE)
	_check(game.deadline == deadline, "Job timer advanced while reading the map")
	_route_to(game.target)
	await _tap(KEY_M)
	_check(app.state == "play", "M did not close map")
	for checkpoint in game.ROUTE:
		_check(game.target == checkpoint and game.gate.visible, "Checkpoint order or visibility is wrong")
		_route_to(checkpoint)
		await _move(checkpoint)
	_paid(1, game.CASH[0])
	await _contract(3)
	_check(game.stars() >= 3, "Hot Cargo did not trigger pursuit")
	await _tap(KEY_F)
	_check(game.active == -1 and not game.gate.visible and "ENDED" in game.alert, "Job cancellation failed")
	await _contract(3)
	game.deadline = .02
	await _wait(5)
	_check(
		game.active == -1 and app.bank.jobs == 1 and app.bank.cash == game.CASH[0],
		"Timed-out contract granted rewards"
	)
	await _contract(3)
	_route_to(game.target)
	await _move(game.target)
	_paid(2, game.CASH[0] + game.CASH[3])
	await _tap(KEY_E)
	_check(not game.driving() and not game.engine.playing, "Vehicle exit failed")
	_check(
		game.player.camera.current and game.player.visible and game.player.collision_layer == 2,
		"Exit failed to restore player"
	)


func _on_foot() -> void:
	await _move(game.DEPOTS[1])
	game.damage(40, Vector3.ZERO)
	_check(
		game.player.shield == 24 and game.player.hp == 86 and game.player.hurt > 0,
		"Health or shield absorption failed"
	)
	game.add_drop(game.player.position, 0, false)
	await _wait()
	_check(game.player.hp == 100 and not game.drops[-1].node.visible, "Health drop did not heal or retire")
	game.damage(20, Vector3.ZERO)
	var cash: int = app.bank.cash
	await _tap(KEY_F)
	cash -= 500
	_check(app.bank.cash == cash and "REFITTED" in game.alert, "Refit payment failed")
	_check(
		game.player.hp == 100 and game.player.shield == 100 and game.player.ammo[1] >= 40,
		"Depot did not resupply player"
	)
	await _contract(1)
	for i in 8:
		game.next_spawn = 0
		await _wait()
		var enemy := get_first_node_in_group("foe")
		_check(enemy != null, "Rift Hunt failed to spawn a hunter")
		if enemy == null:
			return
		cash += 50 * (enemy.kind + 1)
		enemy.take_hit(1000, Vector3.FORWARD)
		await _wait()
		_check(game.kills == i + 1, "Hunter death did not increase kill count")
	_paid(3, cash + game.CASH[1])
	_check(game.fury > 0, "Combo bonus missing")
	await _contract(2)
	_check(game.stars() == 5 and game.heat == 100, "Blackout must impose maximum heat")
	game.deadline = .2
	await _wait(5)
	_check(game.active == 2 and game.stars() == 5, "Blackout ended prematurely")
	await _wait(12)
	_paid(4, cash + game.CASH[1] + game.CASH[2])


func _respawn() -> void:
	var earned: int = app.bank.cash
	await _enter()
	await _contract(3)
	game.next_spawn = 0
	await _wait()
	_check(get_node_count_in_group("foe") > 0, "No pursuit at high heat")
	game.damage(1000, Vector3.ZERO)
	await _wait()
	_check(game.player.hp == 0 and app.state == "dead" and paused, "Lethal damage did not pause at death")
	await _tap(KEY_ENTER)
	_check(app.state == "play" and not paused and not game.driving(), "Respawn failed to restore Freemode")
	_check(
		game.player.hp == 100 and game.player.shield == 50 and game.player.invincible > 0,
		"Respawn health not reset"
	)
	_check(game.player.position.distance_to(game.CITY_SPAWN) < 1, "Wrong respawn point")
	_check(
		game.active == -1 and game.heat == 0 and get_node_count_in_group("foe") == 0,
		"Respawn retained job or pursuers"
	)
	_check(
		game.combo == 0 and game.fury == 0 and "PORT ZERO" in game.alert,
		"Respawn feedback or combo reset failed"
	)
	_check(app.bank.cash == earned and app.bank.jobs == 4, "Respawn lost earned rewards")
	game.damage(50, Vector3.ZERO)
	_check(game.player.hp == 100 and game.player.shield == 50, "Missing spawn protection")
