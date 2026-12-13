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

var app


func _initialize():
	run.call_deferred()


func snap(label: String, wait := 8):
	for i in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/rift-" + label + ".png")
	print(
		label,
		" viewport ",
		root.size,
		" fps ",
		Engine.get_frames_per_second(),
		" calls ",
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" tris ",
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	)


func run():
	if not "--verify" in OS.get_cmdline_user_args():
		quit(2)
		return
	app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await snap("menu")
	app.menu("settings")
	await snap("settings", 3)
	app.menu("title")
	await app.launch(false)
	var g = app.game
	await snap("street", 35)
	g.waypoint = Vector2(-120, -60)
	g.route()
	app.menu("map")
	await snap("map", 3)
	g.waypoint = Vector2.INF
	app.menu("play")
	g.player.position = Vector3(4, .2, 8.8)
	g.trigger_car = true
	await snap("driving", 15)
	g.trigger_car = true
	await snap("parked", 15)
	g.player.position = Vector3(0, .1, 14)
	g.player.rotation.y = 0
	g.summon(Vector3(-2, .1, 5), 0, 1.)
	g.summon(Vector3(3, .1, 4), 1, 1.)
	g.summon(Vector3(0, .1, .5), 2, 1.)
	g.raise_heat(49)
	await snap("hunt", 14)
	app.menu("pause")
	await snap("pause", 3)
	await app.launch(true)
	g = app.game
	await snap("arena", 188)
	g.damage(500, Vector3.ZERO)
	await snap("dead", 10)
	app.menu("title")
	await snap("back", 10)
	app.queue_free()
	for i in 10:
		await process_frame
	quit()
