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
var rain: MultiMeshInstance3D
var outdoors := true


func build(quality: int, arena := false):
	outdoors = not arena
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
	env.ambient_light_color = Color("92bce1")
	env.ambient_light_energy = 0.68
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 7.2
	env.tonemap_exposure = 1.09
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity = 0.61
	env.glow_strength = 1.05
	env.glow_hdr_threshold = 1.22
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 5.
	env.fog_depth_end = 435.
	env.fog_depth_curve = 1.05
	env.fog_density = .8
	env.fog_light_color = Color("668aa3")
	env.fog_light_energy = .46
	env.fog_sun_scatter = .029
	env.fog_sky_affect = 0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.0
	add_child(sun)
	sun.rotation_degrees = Vector3(-17, 178, 0)
	sun.light_color = Color("ff9c63")
	sun.light_energy = 3.3
	sun.light_specular = .113
	sun.light_angular_distance = .0
	sun.directional_shadow_max_distance = 86
	sun.shadow_bias = .052
	sun.shadow_normal_bias = 1.35
	# A cool skylight grazes the unlit side of steel and moving figures.
	var skylight := DirectionalLight3D.new()
	skylight.rotation_degrees = Vector3(-46., 63., 0.)
	skylight.light_color = Color("8ad9ff")
	skylight.light_energy = .71
	skylight.light_specular = .74
	add_child(skylight)
	add_child(sparks)
	sparks.amount = 320 if outdoors else 680
	sparks.preprocess = 2.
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
	ember.size = Vector3(.048, .016, .014)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(3, .45, .11)
	glow.emission_enabled = true
	glow.emission = Color("ff762e")
	glow.emission_energy_multiplier = 4
	ember.material = glow
	sparks.draw_pass_1 = ember
	if outdoors:
		_rain()
	apply(quality)


func apply(q: int):
	environment.ssao_enabled = q >= 1
	environment.ssao_radius = 1.1
	environment.ssao_intensity = 2.35
	environment.ssao_light_affect = .43
	environment.ssao_ao_channel_affect = .35
	environment.ssr_enabled = q == 2
	environment.ssr_max_steps = 54
	environment.ssr_depth_tolerance = .18
	sun.shadow_enabled = q > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 125 if q == 2 else 78
	sparks.emitting = q != 0
	if rain:
		rain.visible = q > 0
		rain.multimesh.visible_instance_count = [0, 2300, 4400][q]


func _process(_delta):
	var eye := get_viewport().get_camera_3d()
	if eye:
		sparks.global_position = eye.global_position
		if rain and rain.visible:
			rain.global_position = eye.global_position


# The same field wraps in world space while the player drives. One transparent
# draw call, with the streak drift and perspective handled in the vertex shader.
func _rain():
	var streak := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://stage/rain.gdshader")
	streak.material = mat
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = streak
	field.instance_count = 4400
	field.custom_aabb = AABB(Vector3(-14, -8, -14), Vector3(28, 16, 28))
	for i in field.instance_count:
		field.set_instance_transform(i, Transform3D.IDENTITY)
	rain = MultiMeshInstance3D.new()
	rain.multimesh = field
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
