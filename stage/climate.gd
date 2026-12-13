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

extends WorldEnvironment

var sun := DirectionalLight3D.new()
var sparks := GPUParticles3D.new()


func build(quality: int):
	environment = Environment.new()
	var env := environment
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://stage/storm.gdshader")
	mat.set_shader_parameter("sky_texture", preload("res://art/sky.png"))
	env.sky.sky_material = mat
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9dbde1")
	env.ambient_light_energy = 0.78
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.5
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity = 0.75
	env.glow_strength = 1.1
	env.glow_hdr_threshold = 1.05
	env.fog_enabled = true
	env.fog_density = .005
	env.fog_light_color = Color("7b8799")
	env.fog_light_energy = .48
	env.fog_sun_scatter = .055
	env.fog_sky_affect = 0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.09
	add_child(sun)
	sun.rotation_degrees = Vector3(-21, 175, 0)
	sun.light_color = Color("ffae77")
	sun.light_energy = 2.65
	sun.light_specular = .16
	sun.directional_shadow_max_distance = 86
	sun.shadow_bias = .085
	add_child(sparks)
	sparks.amount = 430
	sparks.lifetime = 3.0
	sparks.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3.ONE * 60)
	var dust := ParticleProcessMaterial.new()
	dust.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(16, 7, 16)
	dust.direction = Vector3(1, .3, -.2)
	dust.spread = 37
	dust.gravity = Vector3(0, .24, 0)
	dust.initial_velocity_min = 1.0
	dust.initial_velocity_max = 3.0
	dust.scale_min = .24
	dust.scale_max = 1
	sparks.process_material = dust
	var ember := BoxMesh.new()
	ember.size = Vector3(.035, .018, .02)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(3, .45, .11)
	glow.emission_enabled = true
	glow.emission = Color("ff762e")
	glow.emission_energy_multiplier = 4
	ember.material = glow
	sparks.draw_pass_1 = ember
	apply(quality)


func apply(q: int):
	environment.ssao_enabled = q >= 1
	environment.ssao_radius = 1.45
	environment.ssao_intensity = 1.65
	environment.ssr_enabled = q == 2
	environment.ssr_max_steps = 48
	sun.shadow_enabled = q > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 125 if q == 2 else 78
	sparks.emitting = q != 0


func _process(_delta):
	var eye := get_viewport().get_camera_3d()
	if eye:
		sparks.global_position = eye.global_position
