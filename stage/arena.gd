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
var wall := ShaderMaterial.new()
var iron := StandardMaterial3D.new()
var rust := StandardMaterial3D.new()
var hot := StandardMaterial3D.new()
var cold := StandardMaterial3D.new()
var kiln := StandardMaterial3D.new()
var rims: Array[Node3D] = []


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


func build():
	add_child(solids)
	wall.shader = preload("res://stage/plates.gdshader")
	var cloud := NoiseTexture2D.new()
	var noise := FastNoiseLite.new()
	noise.frequency = .067
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	cloud.noise = noise
	cloud.seamless = true
	wall.set_shader_parameter("grain", cloud)
	iron.albedo_color = Color("263443")
	iron.metallic = .63
	rust.albedo_color = Color("91321b")
	rust.metallic = .57
	hot.emission_enabled = true
	hot.emission = Color("ff591d")
	hot.emission_energy_multiplier = 4.2
	cold.emission_enabled = true
	cold.emission = Color("20ecff")
	cold.emission_energy_multiplier = 3.1
	kiln.albedo_color = Color("ff5107")
	kiln.emission_enabled = true
	kiln.emission = Color("ff3506")
	kiln.emission_energy_multiplier = 4.5
	block(Vector3(0, -1, 0), Vector3(76, 2, 76), wall, true)
	groups[iron] = []
	for i in 4:
		var angle := i * PI * .5
		var b := Basis(Vector3.UP, angle)
		var accent := hot if i % 2 == 0 else cold
		ornament(b, angle, accent)
		block(b * Vector3(0, 5, -37), Vector3(76, 12, 2), wall, true, angle)
		for j in range(-4, 5):
			var p := b * Vector3(j * 8, 0, -36)
			var h := 14.0 + absf(j) * 3.0 + sin(j * 4.36) * 4
			block(p + b * Vector3(0, h * .5, -2), Vector3(5, h, 4), iron, false, angle)
			block(p + b * Vector3(0, 5, .01), Vector3(3.4, 9, .4), rust, false, angle)
			for s in [-1, 1]:
				block(p + b * Vector3(s * 1.28, 5, .23), Vector3(.12, 8, .1), accent, false, angle)
				block(p + b * Vector3(s * 1.9, h * .55, -1), Vector3(.32, h * 1.34, .5), wall, false, angle)
				block(p + b * Vector3(s * 2.8, 6, 0), Vector3(.6, 13, 2), iron, false, angle)
			for k in 7:
				block(p + b * Vector3(0, 1 + k * 1.32, .19), Vector3(3, .22, .21), iron, false, angle)
			# The industrial skyline continues beyond the perimeter.
			if abs(j) > 1 or i != 0:
				var peak := h * 2.7
				var far := b * Vector3(j * 17, peak / 2, -68 - absf(j) * 3)
				block(far, Vector3(15, peak, 12), wall, false, angle)
				for k in 5:
					block(
						far + b * Vector3(k * 2.8 - 6, peak * .16, 6.2),
						Vector3(.32, peak * .9, .48),
						accent if k % 2 else iron,
						false,
						angle
					)
		# Alternating catwalks form a second combat level.
		block(b * Vector3(0, 5, -26), Vector3(58, 1, 6), wall, true, angle)
		block(b * Vector3(0, 4.85, -22.95), Vector3(58, .19, .17), accent, false, angle)
		for x in [-26, 0, 26]:
			block(b * Vector3(x, 2.4, -27), Vector3(2, 4.8, 3), iron, true, angle)
		var pillar := b * Vector3(12, 0, -12)
		block(pillar + Vector3.UP * 3.25, Vector3(5, 6.5, 5), wall, true, angle)
		block(pillar + Vector3.UP * 6.3, Vector3(5.25, .12, 5.25), accent)
		for j in 4:
			var beam := Basis(Vector3.UP, j * PI / 2)
			block(pillar + beam * Vector3(0, 2.8, 2.51), Vector3(1.65, 5.6, .21), rust, false, j * PI / 2)
			block(pillar + beam * Vector3(0, 3.4, 2.65), Vector3(.17, 4.2, .2), hot, false, j * PI / 2)
		block(b * Vector3(12, 5.84, -18.75), Vector3(4, .5, 8.5), iron, true, angle)
		for x in [-6, 6]:
			block(b * Vector3(x, .012, -20), Vector3(.12, .018, 30), accent, false, angle)
			for k in 10:
				block(
					b * Vector3(x * 1.08, .015, -26 + k * .65), Vector3(.63, .02, .23), rust, false, angle + .4
				)
		var pad := Node3D.new()
		add_child(pad)
		pad.position = b * Vector3(-12, 0, -21)
		pad.add_to_group("pad")
		block(pad.position, Vector3(3.6, .1, 3.6), iron)
		for k in 3:
			var size := 3.4 - k * .92
			for j in 4:
				block(
					pad.position + Vector3(0, .065, size * .5).rotated(Vector3.UP, j * PI / 2),
					Vector3(size + .1, .035, .14),
					cold,
					false,
					j * PI / 2
				)
		var light := OmniLight3D.new()
		add_child(light)
		light.position = b * Vector3(0, 3, -22)
		light.light_color = accent.emission
		light.light_energy = 4.5
		light.omni_range = 14
	for j in 64:
		var a := TAU * j / 64
		for r in [4.5, 5.2, 19.0]:
			block(
				Vector3(0, .02, r).rotated(Vector3.UP, a),
				Vector3(.089 * r, .02, .12),
				hot if r < 5 else iron,
				false,
				a
			)
	for i in 3:
		var band := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.outer_radius = 8. - i * .55
		torus.inner_radius = torus.outer_radius - [.42, .16, .055][i]
		torus.rings = 72
		torus.ring_segments = 6
		torus.material = iron if i == 0 else hot
		band.mesh = torus
		band.position.y = 23.
		add_child(band)
		rims.append(band)
	for m in groups:
		var instance := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = BoxMesh.new()
		mm.mesh.material = m
		mm.instance_count = groups[m].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, groups[m][i])
		instance.multimesh = mm
		add_child(instance)


func _process(_dt):
	var t := Time.get_ticks_msec() * .00033
	for i in rims.size():
		rims[i].rotation = Vector3(.42 * cos(t + i * 1.3), t, .5 * sin(t + i * .73))
	kiln.emission_energy_multiplier = 3.2 + sin(t * 8) * .8 + cos(t * 34) * .57


func ornament(b: Basis, angle: float, accent: Material):
	for j in range(-4, 5):
		var foot := b * Vector3(j * 8, 0, -35)
		# Layered buttresses, brass collars and recessed glowing vents.
		var peak := 11. + absf(j) * 2.85 + cos(j * 1.65)
		for s in [-1, 1]:
			for k in 3:
				var top := peak - k * 1.4
				var pos := foot + b * Vector3(s * (1.48 + .41 * k), top * .5, .05 - k * .36)
				block(pos, Vector3(.33, top, .8), wall, false, angle)
				block(
					pos + b * Vector3(0, 1.9, .41),
					Vector3(.12, top * .68, .1),
					accent if k == 1 else rust,
					false,
					angle
				)
			for k in 4:
				block(
					foot + b * Vector3(s * 2.02, 2. + k * 2.9, .48), Vector3(1.75, .27, .3), iron, false, angle
				)
		if j < 4:
			var column := foot + b * Vector3(4, 0, -.72)
			block(column + Vector3.UP * 6, Vector3(2.24, 12, .27), kiln, false, angle)
			for k in 12:
				block(column + b * Vector3(0, .78 * k + .42, .2), Vector3(2.4, .32, .34), iron, false, angle)
			for k in 6:
				block(column + b * Vector3(-1 + k * .4, 5.5, .3), Vector3(.17, 11, .19), iron, false, angle)
		for k in 4:
			block(foot + b * Vector3(0, 10 + k * .74, -.3), Vector3(2.82 - k * .5, .4, .75), rust, false, angle)
	for x in [-26, 0, 26]:
		for k in range(4):
			block(b * Vector3(x, .65 + k, -27), Vector3(2.2, .18, 3.28), rust, false, angle)
	for x in range(-28, 29, 2):
		block(b * Vector3(x, 4.67, -22.9), Vector3(1.72, .34, .33), iron, false, angle)
		block(b * Vector3(x, 5.26, -22.9), Vector3(.14, .49, .39), rust, false, angle)
		if x % 4 == 0:
			block(b * Vector3(x, 5.28, -22.66), Vector3(.095, .24, .16), accent, false, angle)
	for s in [-1, 1]:
		for k in 8:
			block(b * Vector3(12 + s * 2.52, .45 + k * .79, -12), Vector3(.11, .28, 4.4), iron, false, angle)
		for x in range(9, 16):
			block(b * Vector3(x, .032, s * 19.7), Vector3(.24, .03, 1.21), rust, false, angle + .6 * s)
		# Canted pylons and chains behind the combat wall.
		var y := 16.
		for k in 21:
			var x := k * 2.25
			var new_height := 17. + .016 * (x - 18.) * (x - 18.)
			var p := b * Vector3(s * x, (new_height + y) * .5, -45.)
			if x > 6 or angle > 0:
				var basis := b * Basis(Vector3.BACK, s * atan2(new_height - y, 2.25))
				groups[iron].append(Transform3D(basis.scaled_local(Vector3(2.65, .26, .23)), p))
				block(p - Vector3.UP * .44, Vector3(.28, .9, .34), rust, false, angle)
			y = new_height
	# Molten orange channels around the outer edge of the upper deck.
	block(b * Vector3(0, .016, -31.2), Vector3(62, .03, .83), kiln, false, angle)
	for x in range(-31, 32):
		block(b * Vector3(x, .06, -31.2), Vector3(.42, .075, 1.17), iron, false, angle + .21)
	for s in [-1, 1]:
		var point := OmniLight3D.new()
		add_child(point)
		point.position = b * Vector3(s * 16, 2, -31.3)
		point.light_color = kiln.emission
		point.light_energy = 6.7
		point.omni_range = 12
