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


# Bake an orthographic street plan directly from the generated city. Runtime
# map and radar share this texture, so neither needs a second viewport.
func _initialize():
	bake.call_deferred()


func bake():
	if not "--bake" in OS.get_cmdline_user_args():
		quit(2)
		return
	var plan := SubViewport.new()
	plan.size = Vector2i(1792, 1792)
	plan.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(plan)
	var city := preload("res://world/city.gd").new()
	plan.add_child(city)
	city.build(true)
	var weather := preload("res://stage/climate.gd").new()
	plan.add_child(weather)
	weather.build(0)
	var env := weather.environment
	env.fog_enabled = false
	env.glow_enabled = false
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_energy = 1.2
	weather.sun.rotation_degrees = Vector3(-63, 35, 0)
	weather.sun.shadow_enabled = true
	weather.sun.directional_shadow_max_distance = 220.
	weather.sun.light_color = Color("fff0df")
	weather.sun.light_energy = 1.3
	for light in weather.get_children():
		if light is Light3D:
			light.light_specular = 0.
	var eye := Camera3D.new()
	plan.add_child(eye)
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 440.
	eye.position.y = 180.
	eye.rotation_degrees.x = -90.
	eye.current = true
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var frame := plan.get_texture().get_image()
	var err := frame.save_webp("res://world/atlas.webp", true, .91)
	quit(err)
