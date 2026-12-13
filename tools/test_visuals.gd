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
		quit(2)
		return
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	for arena in [false, true]:
		await app.launch(arena)
		var world = app.game
		var weather = world.climate
		for quality in [2, 0, 1]:
			app.prefs.quality = quality
			app.apply_prefs()
			await frames(2)
			check(weather.environment.ssr_enabled == (quality == 2), "Reflection preset")
			check(weather.environment.ssao_enabled == (quality > 0), "Ambient occlusion preset")
			check(weather.sun.shadow_enabled == (quality > 0), "Shadow preset")
			if arena:
				check(weather.rain == null, "Rain leaked into the Crucible")
			else:
				check(weather.rain.visible == (quality > 0), "Rain preset")
				check(
					weather.rain.multimesh.visible_instance_count == [0, 2300, 4400][quality], "Rain density"
				)
		if not arena:
			app.menu("map")
			await frames(2)
			check(app.ui.PLAN.get_width() == app.ui.PLAN.get_height(), "Square atlas required")
			app.menu("play")
		# Track the actual new nodes, since traffic and wave counts may change.
		var origin: Vector3 = world.player.camera.global_position
		var initial: int = world.get_child_count()
		world.trail(origin, origin, Color.WHITE, 0)
		check(world.get_child_count() == initial, "Degenerate trail allocated nodes")
		for i in 15:
			world.trail(origin, origin + Vector3(0., 0., -8.), Color.CYAN, i % 3)
		var effects: Array = world.get_children().slice(initial)
		check(effects.size() == 30, "Expected one trail and one particle burst per nearby cast")
		await frames(75)
		for effect in effects:
			check(not is_instance_valid(effect), "Transient effect survived past its lifetime")
		var climate_ref: WeakRef = weakref(weather)
		app.menu("title")
		await frames(6)
		check(climate_ref.get_ref() == null, "Weather remained in memory after returning to title")
	app.queue_free()
	await frames(2)
	# The audio thread drains in wall time even with --fixed-fps.
	OS.delay_msec(180)
	await frames(4)
	print("Graphics presets, weather, atlas and effect cleanup: ", failures, " failures")
	quit(int(failures > 0))
