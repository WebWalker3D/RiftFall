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

extends Node3D

var footprints := []
var groups := {}
var solids := StaticBody3D.new()
var grain := NoiseTexture2D.new()
var wall := ShaderMaterial.new()
var deck := ShaderMaterial.new()
var kiln := ShaderMaterial.new()
var banners := ShaderMaterial.new()
var amber := ShaderMaterial.new()
var blue := ShaderMaterial.new()
var iron := StandardMaterial3D.new()
var copper := StandardMaterial3D.new()
var silhouette := ShaderMaterial.new()
var needle := ShaderMaterial.new()
var steam := ShaderMaterial.new()
var hot := StandardMaterial3D.new()
var cold := StandardMaterial3D.new()
var rims: Array[Node3D] = []
var ember := StandardMaterial3D.new()


func finishes():
	var noise := FastNoiseLite.new()
	noise.frequency = .067
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	grain.noise = noise
	grain.seamless = true
	wall.shader = preload("res://stage/plates.gdshader")
	deck.shader = wall.shader
	silhouette.shader = preload("res://stage/steeple.gdshader")
	needle.shader = silhouette.shader
	needle.set_shader_parameter("spire", true)
	steam.shader = preload("res://stage/steam.gdshader")
	for panel in [wall, deck, silhouette, needle]:
		panel.set_shader_parameter("cladding", preload("res://art/cladding.png"))
	deck.set_shader_parameter("floor_plate", true)
	kiln.shader = preload("res://stage/furnace.gdshader")
	banners.shader = preload("res://stage/banner.gdshader")
	amber.shader = preload("res://stage/oculus.gdshader")
	blue.shader = amber.shader
	blue.set_shader_parameter("glass", Color("16ceff"))
	for m in [wall, deck, kiln, banners, amber, blue, steam]:
		m.set_shader_parameter("grain", grain)
	iron.albedo_color = Color("223141")
	iron.metallic = .68
	iron.roughness = .37
	copper.albedo_color = Color("a96035")
	copper.metallic = .64
	copper.roughness = .39
	hot.emission = Color("ff571e")
	cold.emission = Color("1be9ff")
	ember.emission = Color("ff9d4d")
	ember.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ember.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ember.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for m in [hot, cold, ember]:
		m.albedo_color = m.emission
		m.emission_enabled = true
		m.emission_energy_multiplier = 1.95 if m == cold else 3.3


func block(p: Vector3, s: Vector3, m: Material, solid := false, yaw := 0.0):
	var b := Basis(Vector3.UP, yaw)
	if not groups.has(m):
		groups[m] = []
	groups[m].append(Transform3D(b.scaled_local(s), p))
	if solid:
		var shape := CollisionShape3D.new()
		var cube := BoxShape3D.new()
		cube.size = s
		shape.shape = cube
		shape.transform = Transform3D(b, p)
		solids.add_child(shape)


# Each material has one batch. The backdrop is far outside the play area
# and deliberately omitted from shadow maps to keep the sunlit floor clear.
func flush(backdrop := false):
	for m in groups:
		var instance := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		if m == needle:
			var cone := CylinderMesh.new()
			cone.radial_segments = 6
			cone.rings = 0
			cone.height = 1.
			cone.top_radius = .008
			cone.bottom_radius = .5
			cone.cap_top = false
			cone.cap_bottom = false
			mm.mesh = cone
		elif m in [amber, blue, steam]:
			mm.mesh = QuadMesh.new()
		elif m == banners:
			var flag := QuadMesh.new()
			flag.subdivide_width = 16
			flag.subdivide_depth = 9
			mm.mesh = flag
		else:
			mm.mesh = BoxMesh.new()
		mm.mesh.material = m
		mm.instance_count = groups[m].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, groups[m][i])
		instance.multimesh = mm
		if backdrop or m in [hot, cold, kiln, amber, blue, banners, copper]:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
	groups.clear()


# A strut in the local XY plane of a given wall. Length and bevel overlap
# follow the span so that joints stay closed at every arch radius.
func strut(b: Basis, start: Vector3, end: Vector3, width: float, depth: float, m: Material):
	var edge := end - start
	var frame := b * Basis(Vector3.BACK, atan2(-edge.x, edge.y))
	var size := Vector3(width, edge.length() + width * .36, depth)
	if not groups.has(m):
		groups[m] = []
	groups[m].append(Transform3D(frame.scaled_local(size), b * ((start + end) * .5)))


func arch(b: Basis, p: Vector3, span: float, rise: float, width: float, depth: float, m: Material):
	for side: float in [-1., 1.]:
		var prev := p + Vector3(side * span, 0, 0)
		for j in range(1, 6):
			var t := j / 5.
			var next := p + Vector3(side * span * (1. - t * t), rise * t, 0)
			strut(b, prev, next, width, depth, m)
			prev = next


func build():
	add_child(solids)
	finishes()
	block(Vector3(0, -1, 0), Vector3(76, 2, 76), deck, true)
	for i in 4:
		var angle := i * PI * .5
		var b := Basis(Vector3.UP, angle)
		var accent := hot if i % 2 == 0 else cold
		block(b * Vector3(0, 5, -37), Vector3(76, 12, 2), wall, true, angle)
		gallery(b, angle, accent)
		altar(b * Vector3(12, 0, -12), accent)
		jump_pad(b * Vector3(-12, 0, -21))
		channel(b, angle)
		light_at(b * Vector3(0, 3, -22), accent.emission, 4.5, 14.)
		for x: float in [-6., 6.]:
			# Recessed raceway lights are interrupted at expansion joints.
			block(b * Vector3(x, .006, -20), Vector3(.34, .01, 30), iron, false, angle)
			for k in 10:
				block(
					b * Vector3(x, .013, -33.5 + k * 3.),
					Vector3(.082, .01, 2.84),
					accent,
					false,
					angle
				)
	seal()
	flush()
	for i in 4:
		var angle := i * PI * .5
		var b := Basis(Vector3.UP, angle)
		var accent := hot if i % 2 == 0 else cold
		clerestory(b, angle, accent)
		skyline(b, angle, accent)
	flush(true)
	orrery()


func gallery(b: Basis, a: float, lamp: Material):
	# The upper ring, supports and narrow bridges retain their collision dimensions.
	block(b * Vector3(0, 5, -26), Vector3(58, 1, 6), deck, true, a)
	block(b * Vector3(12, 5.84, -18.75), Vector3(4, .5, 8.5), deck, true, a)
	for x in [-26, 0, 26]:
		block(b * Vector3(x, 2.4, -27), Vector3(2, 4.8, 3), wall, true, a)
		for h in [.32, 3.98, 4.41]:
			block(b * Vector3(x, h, -27), Vector3(2.17, .16, 3.21), copper, false, a)
		for s: float in [-1., 1.]:
			block(b * Vector3(x + s * .68, 2.1, -25.42), Vector3(.115, 3., .07), lamp, false, a)
	for z in [-23., -29.]:
		block(b * Vector3(0, 5.38, z), Vector3(58, .18, .18), iron, false, a)
		block(b * Vector3(0, 4.7, z), Vector3(58, .33, .19), iron, false, a)
		block(b * Vector3(0, 4.99, z), Vector3(58, .078, .23), lamp, false, a)
		for x in range(-23, 24, 2):
			block(b * Vector3(x, 5., z), Vector3(.18, .89, .38), copper, false, a)
	for s: float in [-1., 1.]:
		block(b * Vector3(12 + s * 2., 5.84, -18.75), Vector3(.12, .35, 8.51), iron, false, a)
		block(b * Vector3(12 + s * 2., 5.91, -18.75), Vector3(.136, .058, 8.52), lamp, false, a)


func altar(p: Vector3, lamp: Material):
	block(p + Vector3.UP * 3.25, Vector3(5, 6.5, 5), wall, true)
	for h in [.21, .49, 5.88, 6.37]:
		block(p + Vector3.UP * h, Vector3(5.22, .16, 5.22), iron)
	block(p + Vector3.UP * 6.21, Vector3(5.19, .082, 5.19), lamp)
	for j in 4:
		var a := j * PI / 2.
		var b := Basis(Vector3.UP, a)
		var center := b.inverse() * p
		block(p + b * Vector3(0, 3., 2.51), Vector3(2.46, 5.3, .1), iron, false, a)
		block(p + b * Vector3(0, 3., 2.58), Vector3(.86, 4.2, .09), kiln, false, a)
		for y in range(7):
			block(p + b * Vector3(0, 1.25 + y * .47, 2.65), Vector3(1.08, .2, .12), iron, false, a)
		for s: float in [-1., 1.]:
			block(p + b * Vector3(s * 1.96, 3., 2.52), Vector3(.36, 5.7, .27), iron, false, a)
			block(p + b * Vector3(s * 1.96, 3., 2.67), Vector3(.088, 4.55, .06), copper, false, a)
			block(p + b * Vector3(s * .67, 3., 2.62), Vector3(.082, 3.7, .096), lamp, false, a)
			for y in [1.45, 4.56]:
				block(p + b * Vector3(s * 1.96, y, 2.65), Vector3(.53, .22, .21), copper, false, a)
			strut(
				b,
				center + Vector3(s * 1.11, 4.36, 2.65),
				center + Vector3(0, 5.51, 2.65),
				.225,
				.18,
				copper
			)
			strut(
				b,
				center + Vector3(s * 1.11, 1.72, 2.65),
				center + Vector3(0, .6, 2.65),
				.18,
				.18,
				copper
			)


func jump_pad(p: Vector3):
	var pad := Node3D.new()
	add_child(pad)
	pad.position = p
	pad.add_to_group("pad")
	block(p, Vector3(3.6, .1, 3.6), iron)
	for j in 4:
		var a := j * PI / 2.
		var b := Basis(Vector3.UP, a)
		block(p + b * Vector3(0, .064, 1.64), Vector3(3.34, .027, .12), cold, false, a)
		for k in 3:
			for s: float in [-1., 1.]:
				var point := p + b * Vector3(s * .25, .072, .48 + k * .32)
				block(point, Vector3(.65, .031, .12), cold, false, a - s * .53)
		block(p + b * Vector3(1.52, .072, 1.52), Vector3(.52, .044, .52), copper, false, a)


func seal():
	for j in 72:
		var a := TAU * j / 72
		for r: float in [4.5, 5.2, 19.]:
			var p := Vector3(0, .019, r).rotated(Vector3.UP, a)
			block(p, Vector3(.084 * r, .024, .105), hot if r < 5 else iron, false, a)
		var tick := Vector3(0, .023, 18.74).rotated(Vector3.UP, a)
		block(tick, Vector3(.093, .029, .43), copper if j % 3 else hot, false, a)


func light_at(p: Vector3, tint: Color, energy: float, radius: float):
	var light := OmniLight3D.new()
	add_child(light)
	light.position = p
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = radius


func channel(b: Basis, a: float):
	var p := b * Vector3(0, .016, -31.2)
	block(p, Vector3(62, .03, .83), kiln, false, a)
	for x in range(-31, 32):
		block(p + b * Vector3(x, .044, 0), Vector3(.42, .075, 1.17), iron, false, a + .21)
	for s: float in [-1., 1.]:
		light_at(b * Vector3(s * 16, 2., -31.3), Color("ff530c"), 8.4, 14.)
	# Short-lived sparks rise out of the grate and drift into the gallery.
	var plume := GPUParticles3D.new()
	plume.amount = 480
	plume.lifetime = 2.6
	plume.preprocess = 1.1
	plume.visibility_aabb = AABB(Vector3(-33, -1, -4), Vector3(66, 14, 8))
	plume.transform = Transform3D(b, p)
	var dust := ParticleProcessMaterial.new()
	dust.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(30., .03, .36)
	dust.direction = Vector3.UP
	dust.spread = 21.
	dust.gravity = Vector3(.51, -1.08, .53)
	dust.initial_velocity_min = 1.45
	dust.initial_velocity_max = 5.27
	dust.scale_min = .32
	dust.scale_max = 1.2
	plume.process_material = dust
	var spark := QuadMesh.new()
	spark.size = Vector2(.041, .108)
	spark.material = ember
	plume.draw_pass_1 = spark
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plume)


# A rose window over the main portal, flanked by lancet windows, hanging
# standards and molten iron glowing through breaks in the outer wall.
func clerestory(b: Basis, a: float, lamp: Material):
	var glass := amber if lamp == hot else blue
	for j in range(-4, 5):
		var x := j * 8.
		var high := 13.4 + absf(j) * 1.8 + (3.7 if abs(j) == 2 else 0.)
		var radius := 3.04 if j == 0 else 2.26
		block(b * Vector3(x, high * .5, -38.1), Vector3(6.6, high, 4.26), silhouette, false, a)
		block(b * Vector3(x, high - .43, -38.1), Vector3(6.77, .57, 4.65), iron, false, a)
		block(b * Vector3(x, high - .27, -35.7), Vector3(6.78, .095, .19), copper, false, a)
		if j % 2 == 0:
			var y := high - radius - .77
			block(b * Vector3(x, y, -35.8), Vector3(radius * 2., radius * 2., .19), glass, false, a)
			arch(b, Vector3(x, y, -35.53), radius, radius + .96, .32, .58, iron)
			for k in range(-2, 3):
				var h := y - radius - 1.5 - absf(k) * .54
				block(b * Vector3(x + k * .81, h * .5, -35.5), Vector3(.57, h, .13), iron, false, a)
				block(
					b * Vector3(x + k * .81, h * .5, -35.39),
					Vector3(.087, h - .23, .12),
					lamp,
					false,
					a
				)
			arch(b, Vector3(x, 2.4, -35.13), 1.96, 3.0, .24, .31, copper)
		else:
			block(b * Vector3(x, high - 2., -35.18), Vector3(4.91, .3, .64), copper, false, a)
			block(b * Vector3(x, high - 7., -35.12), Vector3(3.1, 10., 1.), banners, false, a)
			arch(b, Vector3(x, high - 4., -35.42), 2.19, 4.32, .23, .34, iron)
			for k in 5:
				block(
					b * Vector3(x, 1. + k * 1.14, -35.84), Vector3(3.8, .35, .5), copper, false, a
				)
		for s: float in [-1., 1.]:
			var column := x + s * 2.65
			var top := high + .95
			block(b * Vector3(column, top * .5, -35.83), Vector3(.89, top, 1.34), wall, false, a)
			block(b * Vector3(column, high * .5, -35.08), Vector3(.22, high, .37), iron, false, a)
			block(
				b * Vector3(column, high * .5, -34.85),
				Vector3(.067, high - 2., .11),
				lamp,
				false,
				a
			)
			for k in 4:
				block(
					b * Vector3(column, 1. + k * 3.7, -35.29),
					Vector3(1.05, .39, 1.12),
					copper,
					false,
					a
				)
			block(b * Vector3(column, top + 1.64, -35.8), Vector3(.91, 3.38, .91), needle, false, a)
		if j == 4:
			continue
		var sluice := x + 4.
		block(b * Vector3(sluice, 5.4, -35.85), Vector3(1.98, 10.8, .4), kiln, false, a)
		block(b * Vector3(sluice, 4.57, -33.07), Vector3(6., 9., 1.), steam, false, a)
		block(b * Vector3(sluice, 10.98, -35.72), Vector3(2.22, .49, .95), iron, false, a)
		for k in 8:
			block(
				b * Vector3(sluice, .67 + k * .72, -35.46), Vector3(2.3, .27, .32), iron, false, a
			)
		for s: float in [-1., 1.]:
			strut(
				b,
				Vector3(sluice + s * .95, 7.05, -35.41),
				Vector3(sluice + s * .12, 10.76, -35.41),
				.17,
				.31,
				iron
			)
			block(b * Vector3(sluice + s * .49, 2.6, -35.23), Vector3(.19, 5.2, .2), iron, false, a)


# A cathedral beyond each corner. Tapered silhouettes, flying buttresses
# and tensile chains open up the skyline around the eclipse in the north.
func skyline(b: Basis, a: float, lamp: Material):
	for s: float in [-1., 1.]:
		for i in 3:
			var x := s * (21. + i * 16.)
			var z := -51. - i * 4.
			var h: float = [26., 32., 24.][i]
			block(b * Vector3(x, h * .5, z), Vector3(7.6, h, 7.6), silhouette, false, a)
			block(b * Vector3(x, h + 3.7, z), Vector3(5.38, 7.4, 5.38), iron, false, a)
			block(b * Vector3(x, h + 13.25, z), Vector3(5.42, 12., 5.42), needle, false, a)
			block(b * Vector3(x, h + 19.26, z), Vector3(.23, .57, .23), hot, false, a)
			for j in 4:
				var r := 5.57 - j * 1.21
				block(b * Vector3(x, h + 7.44 + j * 2.65, z), Vector3(r, .44, r), iron, false, a)
			for u: float in [-1., 1.]:
				block(
					b * Vector3(x + u * 3.32, h * .55, z + 3.55),
					Vector3(.96, h * 1.1, .96),
					iron,
					false,
					a
				)
				block(
					b * Vector3(x + u * 3.32, h * 1.1 + 4., z + 3.55),
					Vector3(1., 8.1, 1.),
					needle,
					false,
					a
				)
				block(
					b * Vector3(x + u * 2.29, h + 4.37, z + 2.71),
					Vector3(.38, 9.7, .49),
					iron,
					false,
					a
				)
				block(
					b * Vector3(x + u * 2.29, h + 11.46, z + 2.71),
					Vector3(.5, 4.5, .52),
					needle,
					false,
					a
				)
				strut(
					b,
					Vector3(x + u * 2.29, h + 8.11, z + 2.71),
					Vector3(x + u * .27, h + 18.5, z + 2.71),
					.17,
					.19,
					copper
				)
				for k in range(3):
					block(
						b * Vector3(x + u * (.42 + k * .81), h - 3. - k, z + 3.86),
						Vector3(.17, 5., .18),
						lamp,
						false,
						a
					)
					block(
						b * Vector3(x + u * (.41 + k * .71), h + 4.13 - k * .35, z + 2.71),
						Vector3(.104, 4.4, .14),
						copper,
						false,
						a
					)
			arch(b, Vector3(x, h - 2.6, z + 4.1), 2.91, 5.94, .58, .58, silhouette)
			if i < 2:
				var o := Vector3(x + s * 8., 13., z - 2.)
				arch(b, o, 8.3, 10.4, 1.19, 3.24, silhouette)
				arch(b, o + Vector3(0, -.51, 1.72), 8.3, 10.4, .24, .29, copper)
				block(b * (o + Vector3.UP * 11.), Vector3(16., 1.45, 3.14), iron, false, a)
				for k in range(-2, 3):
					block(
						b * (o + Vector3(2.5 * k, 12.45, 0)),
						Vector3(.36, 3.9, .36),
						needle,
						false,
						a
					)
		var prev := Vector3(s * 6., 14., -39.)
		for k in range(1, 15):
			var t := k / 14.
			var point := Vector3(s * (6. + t * 26.), 14. + t * (t * 26. - 14.), -39.)
			strut(b, prev, point, .195, .195, iron)
			block(b * point, Vector3(.29, .69, .28), copper, false, a)
			prev = point


func orrery():
	for i in 3:
		var band := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.outer_radius = 8. - i * .61
		torus.inner_radius = torus.outer_radius - [.51, .21, .107][i]
		torus.rings = 72
		torus.ring_segments = 8
		torus.material = [copper, hot, cold][i]
		band.mesh = torus
		band.position.y = 23.
		add_child(band)
		rims.append(band)
	# A suspended, dark core with a corona echoing the sky.
	var core := MeshInstance3D.new()
	var shell := SphereMesh.new()
	shell.radius = 3.66
	shell.height = 7.32
	shell.material = iron
	core.position.y = 23.
	core.mesh = shell
	add_child(core)


func _process(_dt):
	var t := Time.get_ticks_msec() * .00033
	for i in rims.size():
		rims[i].rotation = Vector3(.42 * cos(t + i * 1.3), t, .5 * sin(t + i * .73))
