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

extends SceneTree
var failures := 0


func check(success: bool, message: String):
	if not success:
		push_error(message)
		failures += 1


func _initialize():
	run.call_deferred()


func frames(n: int):
	for i in n:
		await physics_frame


func run():
	if not "--verify" in OS.get_cmdline_user_args():
		push_error("Pass -- --verify to isolate this test from the player profile.")
		quit(1)
		return
	seed(232)
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await app.launch(true)
	var g = app.game
	var p = g.player
	await frames(85)
	check(g.wave == 1 and get_node_count_in_group("foe") == 1, "First wave did not spawn")
	var first: Node3D = get_first_node_in_group("foe")
	var saved := first.position
	app.menu("pause")
	await frames(10)
	check(first.position == saved, "Enemy moved while paused")
	app.menu("play")
	p.camera.look_at(first.position + Vector3.UP * .9, Vector3.UP)
	p.held = true
	await frames(29)
	p.held = false
	check(g.kills == 1 and p.ammo[0] == 0 and g.score == 100, "Pulse damage or score failed")
	g.next_spawn = 10
	p.camera.rotation = Vector3.ZERO
	g.summon(Vector3(0, .01, 11), 0, 1)
	await frames(2)
	p.switch(1)
	p.camera.rotation.x = -.124
	await frames(11)
	p.want_cast = true
	await frames(3)
	check(g.kills == 2 and p.ammo[1] == 23, "Scatter damage or ammo failed")
	for i in 3:
		g.summon(Vector3(0, .01, 2. - i * 3), 0, .9)
	p.switch(2)
	await frames(45)
	p.camera.rotation.x = -.05
	p.want_cast = true
	await frames(3)
	check(g.kills == 5 and p.ammo[2] == 13 and g.fury > 0, "Lance pierce or overdrive failed")
	g.remaining = 0
	await frames(3)
	check(g.waiting and app.bank.best == g.score, "Wave completion or high score failed")
	p.want_jump = true
	await frames(21)
	p.want_jump = true
	await frames(3)
	check(p.position.y > 2 and p.velocity.y > 8 and p.jumps == 2, "Double jump failed")
	var pos: Vector3 = p.position
	p.want_dash = true
	await frames(7)
	check(p.position.distance_to(pos) > 2.5 and p.dash_cd > 0, "Dash failed")
	p.position = get_first_node_in_group("pad").position + Vector3.UP * .18
	p.velocity = Vector3.ZERO
	await frames(4)
	check(p.velocity.y > 23, "Pad boost failed")
	p.invincible = 0
	p.dash_time = 0
	g.damage(500, p.position)
	check(app.state == "dead" and paused, "Death did not pause the arena")
	app.menu("title")
	await frames(3)
	check(get_node_count_in_group("foe") == 0, "Enemies not removed")
	app.queue_free()
	for j in 10:
		OS.delay_msec(12)
		await process_frame
	await frames(12)
	if failures == 0:
		print("Arena movement, combat, scoring, death and cleanup passed.")
	quit(int(failures > 0))
