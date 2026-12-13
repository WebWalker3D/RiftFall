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

## Port city made from street blocks, with near-field details batched separately
## from long-range silhouettes. Local +Z is the front of a block.
var footprints: Array[Rect2] = []

const STEEL = Color(.123, .162, .206)
const BASALT = Color(.065, .089, .125)
const IRON = Color(.18, .16, .145)
const DARK = Color(.026, .036, .055)
const FIRE = Color(1., .075, .012)
const AMBER = Color(1., .37, .035)
const ICE = Color(.035, .78, 1.)
const WHITE = Color(.73, .83, .94)
const PLATE = 0
const GLASS = 1
const VENT = 2
const LED = 3
const STRIPE = 4
const RIB = 5
const SIGN = 10
const ADVERTS = [4, 5, 6, 7, 8, 9, 10, 14, 15]

var _cube: BoxMesh
var _grain: ImageTexture
var _smoke: QuadMesh
var _mist: Array[Vector4] = []
var _mist_tint: Array[Color] = []
var _roofs: Dictionary[Vector2i, Rect2] = {}
var _insulators: Dictionary[Vector2i, Vector3] = {}
var _rng := RandomNumberGenerator.new()
var _basis := Transform3D.IDENTITY
var _solids: StaticBody3D
var _batches := {}
var _detail := false
var _trim := RandomNumberGenerator.new()


func build(for_map := false) -> void:
	_rng.seed = 55093
	_trim.seed = 90312
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = .047
	noise.fractal_octaves = 5
	var img := noise.get_seamless_image(512, 512, false, false, .2)
	img.generate_mipmaps()
	_grain = ImageTexture.create_from_image(img)
	var skin := _paint(preload("res://world/facade.gdshader"))
	skin.set_shader_parameter("alloy", preload("res://art/cladding.png"))
	skin.set_shader_parameter("signs", preload("res://world/signs.png"))
	_cube = BoxMesh.new()
	_cube.material = skin
	_smoke = QuadMesh.new()
	_smoke.size = Vector2(26., 39.)
	_smoke.material = _paint(preload("res://world/plume.gdshader"))
	_chunk(Vector3.ZERO, 0.)
	_plane(440., 0., preload("res://world/street.gdshader"))
	_plane(1480., -5., preload("res://world/sea.gdshader"), 158)
	_wall(Vector3(0, -2, 0), Vector3(440, 4, 440), false)
	_finish()
	for ix in range(-3, 3):
		for iz in range(-3, 3):
			var x := ix * 60 + 30
			var z := iz * 60 + 30
			var district := (0 if x < 0 else 1) + (0 if z < 0 else 2)
			var angle := PI * .5 * _rng.randi_range(0, 3)
			# A launch plaza must never be directly beneath a skywalk.
			if absi(x) > 30 and cos(angle) * (snappedf(z, 120.) - z) > 1.:
				angle += PI * .5
			if absi(x) == 30 and absi(z) == 30:
				angle = 0. if z < 0 else PI
			_chunk(Vector3(x, 0, z), angle)
			_block(district, absi(x) == 30 and absi(z) == 30, (ix + iz) % 3 == 0)
			_finish()
	if not for_map:
		_mist_batch()
		_viaducts()
	_bridges()
	_powerlines()
	for i in 4:
		_chunk(Vector3.ZERO, i * PI * .5)
		_quay(i)
		_finish()
		_chunk(Vector3.ZERO, i * PI * .5)
		_horizon()
		_finish()


func _paint(shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain", _grain)
	return mat


func _plane(side: float, height: float, shader: Shader, splits := 0) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * side
	mesh.subdivide_depth = splits
	mesh.subdivide_width = splits
	var material := _paint(shader)
	if height == 0.:
		material.set_shader_parameter("asphalt", preload("res://art/asphalt.png"))
	mesh.material = material
	var surface := MeshInstance3D.new()
	surface.mesh = mesh
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.position.y = height
	add_child(surface)


func _chunk(origin: Vector3, yaw: float) -> void:
	_basis = Transform3D(Basis(Vector3.UP, yaw), origin)
	_solids = StaticBody3D.new()
	_solids.collision_layer = 1
	_solids.collision_mask = 0
	_solids.position = origin
	_solids.name = "Block"
	add_child(_solids)
	_detail = false
	_batches = {false: [], true: []}


func _finish(parent: Node3D = self) -> void:
	if _solids.get_child_count() == 0:
		_solids.queue_free()
	for near: bool in _batches:
		var pieces: Array = _batches[near]
		if pieces.is_empty():
			continue
		var buffer := MultiMesh.new()
		buffer.transform_format = MultiMesh.TRANSFORM_3D
		buffer.use_custom_data = true
		buffer.mesh = _cube
		buffer.instance_count = pieces.size() / 2
		for i in buffer.instance_count:
			buffer.set_instance_transform(i, pieces[i * 2])
			buffer.set_instance_custom_data(i, pieces[i * 2 + 1])
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = buffer
		batch.position = _basis.origin
		if near:
			batch.visibility_range_end = 103.
			batch.visibility_range_end_margin = 8.
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(batch)
	_batches.clear()


func _wall(p: Vector3, size: Vector3, map := true, angles := Vector3.ZERO) -> void:
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	collider.transform = Transform3D(_basis.basis * Basis.from_euler(angles), _basis.basis * p)
	_solids.add_child(collider)
	if map:
		var center := _basis * p
		var extent := (_basis.basis * size).abs()
		var rect := Vector2(extent.x, extent.z)
		footprints.append(Rect2(Vector2(center.x, center.z) - rect * .5, rect))


func _box(p: Vector3, size: Vector3, tint: Color, style := PLATE, angles := Vector3.ZERO) -> void:
	var rot := _basis.basis * Basis.from_euler(angles)
	var pieces: Array = _batches[_detail]
	pieces.append(Transform3D(rot.scaled_local(size), _basis.basis * p))
	pieces.append(Color(tint.r, tint.g, tint.b, style))


func _solid(p: Vector3, size: Vector3, tint: Color, style := PLATE, map := true) -> void:
	_box(p, size, tint, style)
	_wall(p, size, map)


func _light(p: Vector3, tint: Color, radius: float, power: float) -> void:
	var light := OmniLight3D.new()
	light.position = _basis * p
	light.light_color = tint
	light.light_energy = power
	light.omni_range = radius
	light.distance_fade_enabled = true
	light.distance_fade_begin = 28.
	light.distance_fade_length = 19.
	light.light_specular = 1.8
	add_child(light)


func _block(district: int, center: bool, market: bool) -> void:
	var accent: Color = [ICE, FIRE, AMBER, ICE][district]
	var second: Color = [FIRE, AMBER, ICE, FIRE][district]
	var base: Color = [BASALT, IRON, STEEL, BASALT][district]
	var plaza := market or (center and district in [1, 2])
	if not center and _trim.randf() < .37:
		accent = [Color(.32, .18, .97), AMBER, Color(1., .066, .28), Color(.1, .85, .52)][district]
	var width := 27. if plaza else 32.
	var front := 1. if plaza else 9.
	if not center:
		width += _trim.randf_range(-1.6, 1.2)
		front += _trim.randf_range(-1.1, 1.65)
	var depth := 18. + front
	var c := Vector3(0., 0., (front - 18.) * .5)
	var bounds := (_basis.basis * Vector3(width + 2.2, .5, depth + 2.2)).abs()
	var centerpoint := _basis * c - bounds * .5
	_roofs[Vector2i(roundi(_basis.origin.x), roundi(_basis.origin.z))] = Rect2(
		centerpoint.x, centerpoint.z, bounds.x, bounds.z
	)
	_box(c + Vector3.UP * 3.65, Vector3(width, 7.3, depth), base, RIB)
	_wall(c + Vector3.UP * 3.65, Vector3(width + .87, 7.3, depth + .45))
	_solid(c + Vector3.UP * 7.35, Vector3(width + 2.2, .5, depth + 2.2), STEEL, PLATE, false)
	_box(c + Vector3.UP * 6.98, Vector3(width + 1.9, .17, depth + 1.9), accent, LED)
	_box(c + Vector3.UP * .68, Vector3(width + .12, 1.36, depth + .12), DARK)
	var h := _rng.randf_range(21., 54.)
	if center:
		h = [59., 37., 19., 28.][district]
	if not center and _trim.randf() < .24:
		_tower(c, h * 1.15, accent, base)
	elif district == 0:
		_cathedral(c, h, accent)
	elif district == 1:
		_foundry(c, h, accent)
	elif district == 2:
		_tower(c, h * .74, accent, base)
	else:
		_docks(c, h * .71, accent)
	var terminal := c + Vector3(0., minf(19.6, h * .57 + 7.6), 0.)
	_insulators[Vector2i(roundi(_basis.origin.x), roundi(_basis.origin.z))] = _basis * terminal
	# Side service galleries flank a reinforced central freight door.
	for s in [-1., 1.]:
		_box(Vector3(s * width * .316, 3.78, front + .14), Vector3(width * .275, 4.45, .25), DARK, GLASS)
		_box(Vector3(s * width * .316, 5.96, front + .3), Vector3(width * .275, .12, .21), second, LED)
		_box(Vector3(s * (width * .5 + .08), 4., c.z), Vector3(.2, 3., depth * .86), STEEL, GLASS)
		_box(Vector3(s * (width * .5 + .2), 5.68, c.z), Vector3(.14, .17, depth * .95), accent, LED)
		_solid(Vector3(s * 5.45, 3.42, front + .55), Vector3(1., 6.84, 1.3), STEEL, PLATE, false)
		_box(Vector3(s * 5.45, 3.9, front + 1.24), Vector3(.17, 4.2, .1), accent, LED)
		_solid(Vector3(s * (width * .5 - .65), 3.4, front + .2), Vector3(1.6, 6.8, 1.55), STEEL, PLATE, false)
		_box(Vector3(s * (width * .5 - .65), 1.1, front + 1.), Vector3(1.62, .53, .11), AMBER, STRIPE)
	_box(Vector3(0, 2.65, front + .13), Vector3(9.86, 5.3, .28), DARK, VENT)
	_box(Vector3(0, 5.51, front + .25), Vector3(9.95, .22, .28), AMBER, STRIPE)
	_box(Vector3(0, 5.83, front + .36), Vector3(7., .17, .28), WHITE, LED)
	_box(Vector3(0, 3.82, -18.15), Vector3(width - 1., 4.46, .28), STEEL, GLASS)
	_box(Vector3(0, 1.51, -18.28), Vector3(width - 1., .13, .14), accent, LED)
	# Projecting street signs, legible along both principal approaches.
	var board: int = district if center else _ad(_rng)
	_billboard(Vector3(0, 10.74, c.z + 8.67), 17., board, accent)
	for side in [-1., 1.]:
		_billboard(Vector3(side * 11.51, 9.6, c.z), 13., _ad(_rng), second, side * PI * .5)
	if plaza:
		for side in [-1., 1.]:
			_container(Vector3(side * 8., 0., 7.1), second, side < 0)
			_container(Vector3(side * 14., 0., 15.1), accent, false)
		_solid(Vector3(0., 1.1, 12.), Vector3(6., 2.2, 4.2), base, VENT)
		_box(Vector3(0., 1.98, 12.), Vector3(6.1, .11, 4.3), accent, LED)
		_pad(Vector3(-6.8, 0., 14.8))
		_pad(Vector3(6.8, 0., 14.8))
	else:
		_container(Vector3(-10., 0., 15.5), accent, false)
		_container(Vector3(10., 0., 15.5), second, true)
		_pad(Vector3(0., 0., 14.3))
	for side in [-1., 1.]:
		_lamp(Vector3(side * 19.95, 0, 18.8), side, accent)
		_light(Vector3(side * (width * .5 + 1.3), 3., front + 1.6), accent, 9., 4.35)
	_light(Vector3(0., 4.4, front + 2.), second, 9.5, 3.25)
	_detail = true
	_services(front, c.z, width, accent, second, district)
	_galleries(front, c.z, width, depth, accent, district)
	for side in [-1., 1.]:
		for j in 6:
			_box(Vector3(side * 8.8, 2.2 + j * .5, front + .345), Vector3(7.45, .075, .16), DARK)
		for j in 4:
			_box(Vector3(side * 3.95, 1.35 + j * .38, front + .303), Vector3(.52, .17, .08), second, LED)
		for j in 3:
			_box(
				Vector3(side * (width * .5 + .48), 2.4 + j * .43, c.z - 2.),
				Vector3(.62, .24, depth * .72),
				STEEL if j != 1 else IRON
			)
		for j in 6:
			_box(
				Vector3(side * (width * .5 + .38), 3., c.z + depth * (j * .166 - .42)),
				Vector3(.48, 5.8, .21),
				DARK
			)
		# Light rail along the curb
		for j in 4:
			_box(Vector3(side * 21.78, .08, -15. + 10. * j), Vector3(.14, .14, 7.65), accent, LED)
	_detail = false


func _ad(random: RandomNumberGenerator) -> int:
	return ADVERTS[random.randi_range(0, ADVERTS.size() - 1)]


func _services(front: float, cz: float, width: float, accent: Color, second: Color, district: int) -> void:
	# Freight door lintel, piston guards, control station and hand-height details
	for s in [-1., 1.]:
		_box(
			Vector3(3.91 * s, 4.62, front + .46),
			Vector3(2.75, .47, .46),
			STEEL,
			PLATE,
			Vector3(0, 0, -.7 * s)
		)
		_box(
			Vector3(3.91 * s, 4.62, front + .72),
			Vector3(1.89, .13, .082),
			second,
			LED,
			Vector3(0, 0, -.7 * s)
		)
		_box(Vector3(2.51 * s, 5.18, front + .55), Vector3(2.85, .75, .6), STEEL, VENT)
		_box(Vector3(.32 * s, 2.47, front + .34), Vector3(.23, 4.92, .14), STEEL)
		_solid(Vector3(4.47 * s, 1.24, front + 1.1), Vector3(.34, 2.48, .37), BASALT, PLATE, false)
		for j in 3:
			_box(Vector3(4.47 * s, 1.3 + .41 * j, front + 1.1), Vector3(.38, .12, .41), AMBER, LED)
		_box(Vector3(5.45 * s, 1.5, front + 1.27), Vector3(.75, .94, .35), DARK)
		_box(Vector3(5.45 * s, 1.65, front + 1.45), Vector3(.51, .27, .04), accent, LED)
		_box(Vector3(5.45 * s, 1.28, front + 1.45), Vector3(.45, .26, .04), STEEL, VENT)
		# Projecting awning, triangular brackets and overhead conduit
		var x: float = width * .317 * s
		_box(
			Vector3(x, 5.75, front + .92), Vector3(width * .242, .27, 1.62), STEEL, RIB, Vector3(.19, 0., 0.)
		)
		_box(Vector3(x, 5.49, front + 1.72), Vector3(width * .24, .13, .15), accent, LED)
		_box(Vector3(x, 4.85, front + .396), Vector3(4.9, 1.22, .14), second, SIGN + _ad(_trim))
		for t in [-1., 1.]:
			_box(
				Vector3(x + 2.76 * t, 5.03, front + .88),
				Vector3(.15, 1.68, .16),
				DARK,
				PLATE,
				Vector3(.81, 0., 0.)
			)
			_box(Vector3(x + 2.76 * t, 2.68, front + .38), Vector3(.27, 4.78, .28), STEEL)
			_box(Vector3(x + 2.76 * t, 1.41, front + .7), Vector3(.48, 2.37, .96), BASALT, VENT)
		# Transformer cabinets on the rear elevation, recessed dock lights
		var back := Vector3(s * 5., 2.42, -18.41)
		_solid(back, Vector3(4.75, 4.58, .82), BASALT, VENT, false)
		_box(back + Vector3(0., 1.71, -.47), Vector3(3.91, .31, .14), AMBER, STRIPE)
		_box(back + Vector3(0., 2.09, -.48), Vector3(4.71, .23, .23), second, LED)
		_box(back + Vector3(s * 3.2, 0., .15), Vector3(.43, 5.18, .45), STEEL)
		# Scale cues at the edge of the road
		for j in 3:
			var rail := Vector3(s * 20.64, .54, 13.5 - j * 2.27)
			_solid(rail, Vector3(.36, 1.08, .36), BASALT, PLATE, false)
			_box(rail + Vector3.UP * .32, Vector3(.37, .125, .37), second, LED)
			_box(rail - Vector3.UP * .31, Vector3(.53, .45, .53), STEEL)
		if district == 2:
			# Lowtown has rows of hanging light boxes over the pavement.
			for j in 3:
				var card := Vector3(s * (width * .5 + .95), 4.8, cz + j * 3.1)
				_box(card, Vector3(1.7, 3.8, .44), DARK)
				_box(
					card + Vector3(0., 0., .23),
					Vector3(3.5, .87, .075),
					accent,
					SIGN + _ad(_trim),
					Vector3(0., 0., PI * .5)
				)
				_box(
					card + Vector3(0., 0., -.23),
					Vector3(3.5, .87, .075),
					second,
					SIGN + _ad(_trim),
					Vector3(0., 0., PI * .5)
				)
		if district == 3:
			for j in 3:
				var locker := Vector3(s * (width * .5 + .12), 1.05, cz - 2. + j * 3.9)
				_box(locker, Vector3(.68, 2., 3.36), IRON, VENT)
				_box(locker + Vector3(0., .61, 0.), Vector3(.75, .27, 3.16), AMBER, STRIPE)
	_box(Vector3(0., 1.14, front + .39), Vector3(7.78, .23, .16), AMBER, STRIPE)
	_box(Vector3(0., 4.04, front + .43), Vector3(2.87, .82, .22), DARK)
	_box(Vector3(0., 4.04, front + .55), Vector3(2.68, .68, .08), WHITE, SIGN + 11)


func _billboard(p: Vector3, w: float, index: int, tint: Color, yaw := 0.) -> void:
	var rot := Vector3(0., yaw, 0.)
	var mat := Basis.from_euler(rot)
	_box(p, Vector3(w + .46, w * .25 + .51, .51), DARK, PLATE, rot)
	_wall(p, Vector3(w + .46, w * .25 + .51, .59), false, rot)
	_box(p + mat * Vector3(0, 0, .29), Vector3(w, w * .25, .084), tint, SIGN + index, rot)
	for s in [-1., 1.]:
		_box(p + mat * Vector3(s * w * .51, 0., .21), Vector3(.098, w * .245, .19), tint, LED, rot)
		_box(p + mat * Vector3(s * w * .36, -w * .125, -.24), Vector3(.42, 2.85, .68), STEEL, PLATE, rot)


func _container(p: Vector3, tint: Color, tall: bool) -> void:
	var h := 2.66 if tall else 1.47
	_solid(p + Vector3.UP * h * .5, Vector3(5.46, h, 2.64), tint * .32, RIB)
	for s in [-1., 1.]:
		_box(p + Vector3(s * 2.58, h * .5, 0.), Vector3(.26, h + .13, 2.73), STEEL)
		_box(p + Vector3(0., h * .81, s * 1.34), Vector3(4.9, .2, .07), AMBER, STRIPE)
		_box(p + Vector3(s * 2.71, h * .5, 0.), Vector3(.11, h * .42, 1.81), DARK, VENT)
		_box(p + Vector3(s * 2.72, h * .82, 0.), Vector3(.11, .1, 1.84), tint, LED)


func _lamp(p: Vector3, side: float, tint: Color) -> void:
	_solid(p + Vector3.UP * .59, Vector3(.9, 1.18, .9), STEEL, PLATE, false)
	_solid(p + Vector3.UP * 3.63, Vector3(.34, 6.32, .38), DARK, PLATE, false)
	_box(p + Vector3(.91 * side, 7.25, 0.), Vector3(.41, 2.6, .42), STEEL, PLATE, Vector3(0, 0, -side * .95))
	_box(p + Vector3(2.99 * side, 7.98, 0.), Vector3(2.9, .32, .68), DARK)
	_box(p + Vector3(3.11 * side, 7.77, 0.), Vector3(2.62, .14, .62), WHITE, LED)
	_box(p + Vector3(0, 3.41, .2), Vector3(.121, 3.75, .08), tint, LED)
	_box(p + Vector3(0, .89, 0), Vector3(.935, .34, .935), AMBER, STRIPE)
	_light(p + Vector3(3. * side, 6.87, 0.), WHITE, 11., 4.15)
	var lamp := _basis * (p + Vector3(3.1 * side, 3.83, 0.))
	_mist.append(Vector4(lamp.x, lamp.y, lamp.z, 7.7))
	_mist_tint.append(Color(.68, .85, 1., 1.))
	var vent := _basis * (p + Vector3(-3.2 * side, 1.58, .6))
	_mist.append(Vector4(vent.x, vent.y, vent.z, 3.15))
	var mist := tint.lerp(WHITE, .28)
	mist.a = 0.
	_mist_tint.append(mist)
	# Intersection signal housing with overhanging visors
	var signal_pos := p + Vector3(side * .54, 4.46, .35)
	_box(signal_pos, Vector3(1.12, .17, .22), STEEL)
	_box(signal_pos, Vector3(.68, 1.86, .38), DARK)
	for j in 3:
		var lamp_pos := signal_pos + Vector3(0., .54 - j * .54, .21)
		_box(
			lamp_pos,
			Vector3(.36, .36, .12),
			FIRE if j == 0 else STEEL,
			LED if j == 0 else PLATE,
			Vector3(0., 0., PI * .25)
		)
		_box(lamp_pos + Vector3(0., .22, .12), Vector3(.58, .09, .32), BASALT)


func _pad(p: Vector3) -> void:
	var marker := Marker3D.new()
	marker.position = _basis * p
	add_child(marker)
	marker.add_to_group("pad")
	_box(p + Vector3.UP * .052, Vector3(3.88, .104, 3.88), DARK)
	for i in 16:
		var angle := i * TAU / 16.
		_box(
			p + Vector3(0., .09, 2.28).rotated(Vector3.UP, angle),
			Vector3(.64, .18, .19),
			STEEL,
			RIB,
			Vector3(0., angle, 0.)
		)
	for s in [-1., 1.]:
		_box(p + Vector3(s * 1.81, .12, 0), Vector3(.17, .12, 3.81), ICE, LED)
		_box(p + Vector3(0, .12, s * 1.81), Vector3(3.81, .12, .17), ICE, LED)
		for j in 3:
			_box(
				p + Vector3(s * .65, .126, -.78 + j * .77),
				Vector3(1.55, .06, .29),
				ICE,
				LED,
				Vector3(0., -s * .43, 0.)
			)
	_light(p + Vector3.UP * .83, ICE, 4.9, 1.72)


func _tower(c: Vector3, h: float, tint: Color, base: Color) -> void:
	_solid(c + Vector3.UP * (h * .5 + 7.6), Vector3(17., h, 13.), base, GLASS, false)
	_box(c + Vector3.UP * (h + 7.66), Vector3(18.6, .65, 14.6), STEEL)
	_box(c + Vector3.UP * (h + 7.23), Vector3(18.27, .18, 14.27), tint, LED)
	for s in [-1., 1.]:
		_solid(c + Vector3(8.4 * s, h * .44 + 7.6, 0), Vector3(3.4, h * .88, 14.), BASALT, RIB, false)
		_box(c + Vector3(8.4 * s, h * .48 + 7.6, 7.04), Vector3(.31, h * .73, .15), tint, LED)
		_box(c + Vector3(8.4 * s, h * .49 + 7.6, -7.04), Vector3(.51, h * .66, .15), tint, LED)
		_box(c + Vector3(8.4 * s, h * .88 + 7.6, 0), Vector3(3.65, .54, 14.55), STEEL)
	for level in range(1, int(h / 10.) + 1):
		_box(c + Vector3.UP * (level * 9.8 + 7.6), Vector3(17.8, .588, 13.9), BASALT)
	_solid(c + Vector3.UP * (h + 9.), Vector3(11., 3.8, 7.6), STEEL, VENT, false)
	_mast(c + Vector3(3.5, h + 10.6, 1.4), 10.)


func _mast(p: Vector3, h: float) -> void:
	_box(p + Vector3.UP * (h * .5), Vector3(.24, h, .24), DARK)
	_box(p + Vector3.UP * h, Vector3(.42, .65, .42), FIRE, LED)
	_box(p + Vector3.UP * (h * .22), Vector3(1., h * .44, 1.), STEEL, RIB)


func _cathedral(c: Vector3, h: float, tint: Color) -> void:
	_tower(c, h * .76, tint, BASALT)
	for side in [-1., 1.]:
		var p := c + Vector3(5.12 * side, 7.6, 0.)
		# Broad buttresses frame a recess above the nave.
		for j in 3:
			var offset := h * (.29 + .051 * j)
			var arm := Vector3(side * (2.5 + .84 * j), offset, 8.5)
			_box(
				c + arm + Vector3.UP * 6., Vector3(.42, 8. + j, .84), STEEL, PLATE, Vector3(0, 0, side * .64)
			)
			_box(
				c + arm + Vector3(0., 6., .46),
				Vector3(.13, 7.8 + j, .12),
				tint,
				LED,
				Vector3(0, 0, side * .64)
			)
		for j in 4:
			var ledge := p + Vector3.UP * (.18 * h + j * .173 * h)
			_box(ledge, Vector3(5.75, 1., 11.96), BASALT)
			_box(ledge + Vector3.UP * .6, Vector3(5.61, .19, 11.79), STEEL)
			_box(ledge + Vector3(0, 0., 6.39), Vector3(3.92, 1.68, .64), STEEL, VENT)
		_solid(p + Vector3.UP * h * .47, Vector3(5.5, h * .94, 10.8), STEEL, RIB, false)
		for s in [-1., 1.]:
			var q := p + Vector3(0, 0, 7. * s)
			_box(q + Vector3.UP * h * .325, Vector3(2.73, h * .65, 1.86), DARK)
			_box(q + Vector3.UP * h * .335, Vector3(.6, h * .584, 2.21), tint, LED)
			_box(
				q + Vector3(0, h * .728, -1.15 * s),
				Vector3(2.73, h * .177, 1.78),
				STEEL,
				PLATE,
				Vector3(-s * .3, 0, 0)
			)
			_box(q + Vector3(-side * 2.4, h * .46, 0.), Vector3(.84, h * .92, 1.68), STEEL, RIB)
			_box(
				p + Vector3(6.2 * side, h * .44, 4.5 * s),
				Vector3(1.75, h * .66, 2.),
				BASALT,
				RIB,
				Vector3(0, 0, side * .18)
			)
			_box(
				p + Vector3(6.3 * side, h * .44, 4.5 * s),
				Vector3(1.1, h * .59, 2.13),
				FIRE,
				LED,
				Vector3(0, 0, side * .18)
			)
		_box(p + Vector3.UP * h * .976, Vector3(3.96, h * .135, 7.6), BASALT, VENT)
		_box(p + Vector3.UP * h * 1.07, Vector3(2.17, h * .102, 5.5), DARK, RIB)
		_mast(p + Vector3.UP * h * 1.1, 15.)


func _foundry(c: Vector3, h: float, tint: Color) -> void:
	_solid(c + Vector3.UP * 14., Vector3(22., 13., 14.), IRON, VENT, false)
	_box(c + Vector3.UP * 19.8, Vector3(22.6, .46, 14.6), AMBER, STRIPE)
	_box(c + Vector3.UP * 14.2, Vector3(22.4, .47, 14.4), FIRE, LED)
	for side in [-1., 1.]:
		var p := c + Vector3(8. * side, 20.2, -1.51)
		for s in [-1., 1.]:
			var height := h * (.65 if s > 0 else 1.)
			var stack := p + Vector3(0., 0., s * 3.48)
			# Heat shields, steam returns and maintenance platforms
			for level in range(1, ceili(height / 8.)):
				var platform := stack + Vector3.UP * level * 7.45
				_box(platform, Vector3(5.22, .54, 5.22), DARK)
				_box(platform + Vector3.UP * .55, Vector3(5.14, .15, 5.14), STEEL)
				_box(platform + Vector3(2.57 * side, 0., 2.6 * s), Vector3(.26, .45, .26), AMBER, LED)
			for j in 3:
				var pipe := stack + Vector3(.67 * (j - 1), height * .36, 2.59 * s)
				_box(pipe, Vector3(.37, height * .72, .42), STEEL)
				_box(pipe + Vector3.UP * (height * .358), Vector3(.49, .32, .88), BASALT)
			_box(stack + Vector3(2.48 * side, height * .42, 0.), Vector3(.61, height * .84, .88), DARK, VENT)
			if side == s:
				var exhaust := MeshInstance3D.new()
				exhaust.mesh = _smoke
				exhaust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				exhaust.position = _basis * (stack + Vector3.UP * (height + 19.4))
				exhaust.extra_cull_margin = 9.0
				add_child(exhaust)
			for rot in [0., PI * .25]:
				var yaw := Vector3(0., rot, 0.)
				_box(stack + Vector3.UP * height * .5, Vector3(4.45, height, 4.45), IRON, RIB, yaw)
				_box(stack + Vector3.UP * (height - .49), Vector3(4.86, 1.28, 4.86), STEEL, PLATE, yaw)
				_box(stack + Vector3.UP * (height + .2), Vector3(4.65, .35, 4.65), tint, LED, yaw)
				for j in 3:
					_box(
						stack + Vector3.UP * (height - j * 1.24 - 2.46),
						Vector3(4.58, .39, 4.58),
						FIRE,
						LED,
						yaw
					)
			_wall(stack + Vector3.UP * height * .5, Vector3(4.45, height, 4.45), false)
		_box(c + Vector3(8.7 * side, 13.43, 7.29), Vector3(1.6, 10.3, 1.15), STEEL)
		_box(c + Vector3(8.7 * side, 13.43, 7.92), Vector3(.4, 8.7, .18), tint, LED)
	# Each stack vents through a suspended rotor with stepped heat shields.
	_box(c + Vector3(0., 20.5, 7.54), Vector3(8.7, 8.7, .38), FIRE, 6)
	_box(c + Vector3(0., 20.5, 7.48), Vector3(6.52, 6.52, .38), FIRE, 6, Vector3(0., 0., PI / 4.))
	_light(c + Vector3(0., 20.5, 9.12), FIRE, 10., 8.)
	# Suspended reactor collar.
	var origin := c + Vector3(0, 20.5, 7.4)
	for j in 24:
		var theta := j * TAU / 24.
		var radial := Vector3(cos(theta), sin(theta), 0.)
		_box(origin + radial * 6.12, Vector3(1.64, 1.49, 2.36), STEEL, PLATE, Vector3(0., 0., theta))
		_box(origin + radial * 5.23, Vector3(.39, 1.42, 2.3), tint, LED, Vector3(0., 0., theta))
		_box(origin + radial * 4.1, Vector3(.15, 1.1, .82), AMBER, LED, Vector3(0., 0., theta))
		if j % 3 == 0:
			_box(origin + radial * 3.55, Vector3(1.57, .43, 1.2), STEEL, PLATE, Vector3(0., 0., theta))
			_box(origin + radial * 6.52, Vector3(2., .86, 2.72), BASALT, VENT, Vector3(0., 0., theta))


func _docks(c: Vector3, h: float, tint: Color) -> void:
	_solid(c + Vector3.UP * (7.6 + h * .5), Vector3(9., h, 10.), STEEL, GLASS, false)
	_box(c + Vector3.UP * (7.6 + h), Vector3(12.2, 4., 13.), IRON, VENT)
	_box(c + Vector3.UP * (9.6 + h), Vector3(12.3, .24, 13.1), FIRE, LED)
	_crane(c + Vector3.UP * (9.6 + h), tint)


func _crane(c: Vector3, tint: Color) -> void:
	_box(c + Vector3.UP * 3., Vector3(3., 6., 3.), IRON, RIB)
	for side in [-1., 1.]:
		var p := c + Vector3(5., 6.8, side * 1.44)
		_box(p, Vector3(36., .71, .54), IRON)
		_box(p + Vector3.UP * 2.7, Vector3(36., .46, .54), STEEL)
		_box(p - Vector3.UP * .46, Vector3(35., .14, .24), tint, LED)
		for j in 12:
			_box(
				p + Vector3(j * 3. - 16.5, 1.37, 0.),
				Vector3(.35, 4.1, .31),
				IRON,
				PLATE,
				Vector3(0., 0., .85 if j % 2 == 0 else -.85)
			)
	_box(c + Vector3(-9., 6., 0.), Vector3(6., 4.16, 4.), STEEL, STRIPE)
	_box(c + Vector3(16., .7, 0.), Vector3(.12, 12., .15), DARK)
	_box(c + Vector3(16., -5.3, 0.), Vector3(1.14, 1., .84), AMBER, STRIPE)
	_mast(c + Vector3(0., 9.45, 0.), 6.4)


func _powerlines() -> void:
	# Running north and east in staggered bundles. Keep the central sightline
	# clear and omit distant detail via the block's range-culling batch.
	for x in range(-150, 151, 60):
		_chunk(Vector3(x, 0., 0.), 0.)
		_detail = true
		for z in range(-150, 151, 60):
			for direction in [Vector2i(0, 60), Vector2i(60, 0)]:
				var start := Vector2i(x, z)
				var end: Vector2i = start + direction
				if not _insulators.has(end) or (x == -30 and end.x == 30 and z < 0):
					continue
				if _trim.randf() < .36:
					continue
				var a := _insulators[start] - _basis.origin
				var b := _insulators[end] - _basis.origin
				var crossline := (b - a).normalized().cross(Vector3.UP)
				for k in 3:
					var shift := crossline * (k - 1) * .71
					var sag := 3.72 + _trim.randf_range(-.86, 1.97)
					var from := a + shift
					for j in range(1, 15):
						var t := j / 14.
						var to := a.lerp(b, t) + shift - Vector3.UP * 4. * t * (1. - t) * sag
						var span := to - from
						var width := .106 if k == 0 else .061
						_box(
							(to + from) * .5,
							Vector3(width, width, span.length() + .08),
							DARK,
							PLATE,
							Basis.looking_at(span).get_euler()
						)
						if k == 0 and j % 4 == 0:
							_box(to, Vector3(.31, .18, .31), AMBER, LED)
						from = to
		_finish()


func _bridges() -> void:
	for x in [-150, -90, 90, 150]:
		for z in [-120, 0, 120]:
			var north: float = _roofs[Vector2i(x, z - 30)].end.y - z
			var south: float = _roofs[Vector2i(x, z + 30)].position.y - z
			var length: float = south - north + .1
			var mid: float = (north + south) * .5
			_chunk(Vector3(x, 0, z), 0.)
			_solid(Vector3(0., 7.31, mid), Vector3(5., .56, length), BASALT, PLATE, false)
			for s in [-1., 1.]:
				_box(Vector3(2.4 * s, 6.84, mid), Vector3(.46, .37, length), STEEL)
				_box(Vector3(2.43 * s, 6.61, mid), Vector3(.45, .14, length), ICE if x < 0 else AMBER, LED)
				_box(Vector3(2.4 * s, 7.98, mid), Vector3(.19, .21, length), AMBER, STRIPE)
				_wall(Vector3(2.4 * s, 7.83, mid), Vector3(.19, .46, length), false)
				for j in range(ceili(length / 3.)):
					_box(Vector3(2.4 * s, 7.83, north + 3. * j), Vector3(.16, .46, .16), STEEL)
				_billboard(Vector3(2.41 * s, 5.95, 0.), 7.4, 12 if z <= 0 else 13, WHITE, s * PI * .5)
				for i in [-1., 1.]:
					var pillar := Vector3(1.88 * s, 3.43, i * 9.34)
					_solid(pillar, Vector3(.88, 6.86, 1.22), STEEL)
					_box(pillar, Vector3(.92, .46, 1.26), AMBER, STRIPE)
					_box(
						pillar + Vector3(0., 2.17, -i * 1.5),
						Vector3(.7, 4.23, .77),
						BASALT,
						PLATE,
						Vector3(-i * .86, 0., 0.)
					)
			_light(Vector3(0., 5.55, 0.), ICE if x < 0 else AMBER, 9., 4.12)
			_finish()


func _quay(index: int) -> void:
	_solid(Vector3(0., -1.76, 218.), Vector3(440., 6.2, 4.), BASALT, PLATE, false)
	_wall(Vector3(0., 30., 219.4), Vector3(440., 65., .8), false)
	_box(Vector3(0., 1.42, 217.94), Vector3(440., .17, 4.11), STEEL)
	_box(Vector3(0., 1.08, 215.97), Vector3(440., .24, .1), AMBER, STRIPE)
	for x in range(-210, 211, 30):
		_box(Vector3(x, 1.05, 217.7), Vector3(1.4, 2.14, 4.3), STEEL)
		_box(Vector3(x, 1.83, 217.7), Vector3(1.52, .28, 4.42), AMBER, LED)
	for x in [-150, -90, -30, 30, 90, 150]:
		_container(Vector3(x + 10., 0., 197.), ICE, false)
		_container(Vector3(x - 10., 0., 208.), FIRE, true)
		if (x == -90 or x == 90) and index in [0, 1]:
			_solid(Vector3(x, 4.4, 204.), Vector3(9., 8.8, 12.), STEEL, VENT)
			_crane(Vector3(x, 8.8, 204.), AMBER)
		elif absi(x) == 150:
			_solid(Vector3(x, 3.7, 202.), Vector3(23., 7.4, 15.), STEEL, RIB)
			_tower(Vector3(x, 0., 202.), 27., ICE, STEEL)
		else:
			_container(Vector3(x, 0., 202.), AMBER, false)


func _horizon() -> void:
	for j in range(-13, 14):
		var p := Vector3(j * 25. + _rng.randf_range(-7., 7.), -8., _rng.randf_range(286., 358.))
		var h := _rng.randf_range(28., 117.)
		if absf(p.x) < 55.:
			h *= .35
		var w := _rng.randf_range(17., 31.)
		_box(p + Vector3.UP * h * .5, Vector3(w, h, w), STEEL, GLASS)
		_box(p + Vector3.UP * h, Vector3(w * .68, h * .31, w * .71), BASALT, RIB)
		_box(p + Vector3.UP * h * 1.14, Vector3(w * .7, .84, w * .72), FIRE if j % 2 else ICE, LED)
		_mast(p + Vector3.UP * h * 1.15, h * .24)


func _mist_batch() -> void:
	var billboard := QuadMesh.new()
	billboard.material = _paint(preload("res://world/haze.gdshader"))
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.use_custom_data = true
	field.mesh = billboard
	field.instance_count = _mist.size()
	for i in _mist.size():
		var v := _mist[i]
		var shape := Vector3(5.8 if _mist_tint[i].a else 5.3, v.w, 1.)
		field.set_instance_transform(i, Transform3D(Basis.from_scale(shape), Vector3(v.x, v.y, v.z)))
		field.set_instance_custom_data(i, _mist_tint[i])
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = field
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)


# Human-scale access stairs, galleries and maintenance rails share the
# street furniture batch, leaving the existing paths and jump pads clear.
func _galleries(front: float, cz: float, width: float, depth: float, tint: Color, district: int) -> void:
	for s in [-1., 1.]:
		var corner := Vector3(s * (width * .5 - .72), 0., front)
		for i in 3:
			var foot := corner + Vector3(s * (.15 + i * .33), 3.71, .96)
			_box(foot, Vector3(.18, 4.91, .27), DARK if i == 1 else STEEL)
			_box(foot + Vector3(0., 2.42, .24), Vector3(.26, .36, .77), AMBER, STRIPE)
		var edge: float = s * (width * .5 + .86)
		var rail := Vector3(edge, 5.26, cz)
		_box(rail, Vector3(1.95, .28, depth), STEEL, VENT)
		_box(rail + Vector3(.96 * s, .96, 0.), Vector3(.09, .09, depth), IRON)
		_box(rail + Vector3(.96 * s, .5, 0.), Vector3(.07, .07, depth), STEEL)
		for j in 10:
			var point := rail + Vector3(.9 * s, .53, (j / 9. - .5) * depth)
			_box(point, Vector3(.092, .91, .094), IRON)
			if j % 3 == 0:
				_box(point + Vector3(0., -.82, 0.), Vector3(.26, .28, .64), tint, LED)
				_box(
					point + Vector3(-s * .71, -1.4, 0.),
					Vector3(.28, 2.14, .22),
					STEEL,
					PLATE,
					Vector3(0., 0., -.74 * s)
				)
		# Narrow illuminated reveal in the pavement ventilation grate.
		var cover := Vector3(s * 16.75, .009, 19.4)
		_box(cover, Vector3(2.85, .017, 1.28), DARK)
		for k in 12:
			_box(cover + Vector3(k * .23 - 1.27, .027, 0.), Vector3(.111, .044, 1.14), STEEL, PLATE)
		_box(cover + Vector3(0., .027, .611), Vector3(2.86, .033, .056), tint, LED)
		# Staggered flag signs suspended from the outer corners.
		var arm := Vector3(s * (width * .5 + .23), 10.8, front - .13)
		_box(arm, Vector3(.36, 7.27, .45), BASALT)
		for level in [2.88, -2.66]:
			_box(arm + Vector3(s * .86, level, .29), Vector3(2.04, .18, .26), STEEL)
		var flag := arm + Vector3(1.41 * s, .11, .38)
		_box(flag, Vector3(1.68, 5.97, .44), DARK)
		for dir in [-1., 1.]:
			var face := Vector3(0., 0. if dir > 0 else PI, PI * .5)
			_box(
				flag + Vector3(0., 0., dir * .244),
				Vector3(5.65, 1.42, .07),
				tint,
				SIGN + ADVERTS[(district + (4 if s < 0 else 0)) % ADVERTS.size()],
				face
			)
		if district == 0:
			# Cathedral's tall tracery frames the nave in two nested lancets.
			for k in 2:
				var jamb := Vector3(s * (1.47 + k * .57), 18.42, cz + 8.38)
				_box(jamb, Vector3(.25, 10.3, .38), STEEL)
				_box(jamb + Vector3(-s * .19, 0., .21), Vector3(.079, 10.3, .08), tint, LED)
				var arch := jamb + Vector3(-s * (.77 + k * .27), 6.53, .0)
				_box(
					arch,
					Vector3(.26, 3.49 + .27 * k, .41),
					STEEL,
					PLATE,
					Vector3(0., 0., s * (.49 + k * .09))
				)


# Elevated electric freight lines span the offshore channel and the northern
# and southern avenues. The deck and supports are above the playable streets.
func _viaducts() -> void:
	for side in [-1., 1.]:
		for offshore in [false, true]:
			var y := 35. if not offshore else 46.
			var z: float = (120. if not offshore else 253.) * side
			_chunk(Vector3(0., y, z), PI if side > 0 else 0.)
			var tint := ICE if side > 0 else AMBER
			_box(Vector3.ZERO, Vector3(415., 1.62, 4.2), DARK, RIB)
			for face in [-1., 1.]:
				_box(Vector3(0., .81, 2.14 * face), Vector3(415., .26, .31), STEEL)
				_box(Vector3(0., -.42, 2.18 * face), Vector3(415., .126, .19), tint, LED)
			for bay in range(-3, 4):
				var mid := Vector3(60. * bay, 0., 0.)
				for s in [-1., 1.]:
					var pier := mid + Vector3(28.6 * s, 0., 0.)
					if offshore:
						_box(pier + Vector3.DOWN * 28., Vector3(2.75, 57., 6.2), STEEL, RIB)
					else:
						# Hang the deck off the adjacent high-rise, keeping the road clear.
						_box(pier + Vector3(0., -1., 0.), Vector3(3., 3.7, 63.), BASALT, RIB)
					for k in 4:
						var a := k * PI / 8.
						var girder := (
							mid + Vector3(s * (12. + 17. * sin(a + .196)), -14. + 12. * cos(a + .196), 0.)
						)
						_box(girder, Vector3(7.1, 1.45, 3.2), STEEL, PLATE, Vector3(0., 0., -a * s))
						_box(
							girder + Vector3(0., .51, 1.63),
							Vector3(6.8, .15, .13),
							tint,
							LED,
							Vector3(0., 0., -a * s)
						)
						var tall := -girder.y
						_box(girder + Vector3.UP * tall * .5, Vector3(.57, tall, 2.71), BASALT)
					_box(pier + Vector3.DOWN * 8., Vector3(2.39, 16., 3.73), STEEL, RIB)
					_box(pier + Vector3(0., -8., 1.97), Vector3(.26, 14., .17), tint, LED)
				_box(mid + Vector3(0., -1.31, 0.), Vector3(28., 1.32, 3.19), STEEL, VENT)
				for k in range(-5, 6):
					_box(mid + Vector3(k * 5., 1.1, 1.99), Vector3(.36, .47, .43), AMBER, LED)
			_finish()

			_train(y, z, tint, offshore)


# Cab at each end. The same batched train reverses at the end of the line
# and pauses with the session. One mesh instance moves the whole consist.
func _train(deck: float, z: float, tint: Color, offshore: bool) -> void:
	var train := Node3D.new()
	add_child(train)
	_chunk(Vector3.ZERO, 0.)
	for car in range(-2, 3):
		var c := Vector3(9.21 * car, 1.56, 0.)
		_box(c, Vector3(8.94, 2.71, 3.), BASALT)
		_box(c + Vector3.UP * 1.5, Vector3(8.49, .47, 2.72), STEEL, VENT)
		_box(c + Vector3.DOWN * 1.4, Vector3(9.24, .31, 2.05), DARK)
		_box(c + Vector3.DOWN * .71, Vector3(8.85, .14, 3.16), tint, LED)
		for s in [-1., 1.]:
			_box(c + Vector3(s * 2.82, -1.37, 0.), Vector3(1.44, .53, 2.62), DARK, VENT)
			_box(c + Vector3(0., .51, 1.51 * s), Vector3(8.7, 1.1, .061), DARK, VENT)
			for k in range(-3, 4):
				var window := c + Vector3(k * 1.18, .51, 1.56 * s)
				_box(
					window,
					Vector3(.91, .69, .07),
					tint * .4 if (k + car) % 5 != 0 else STEEL,
					LED if (k + car) % 5 != 0 else PLATE
				)
		if absi(car) == 2:
			var nose := c + Vector3(sign(car) * 4.83, -.17, 0.)
			_box(nose, Vector3(1.25, 2.53, 2.92), STEEL, PLATE, Vector3(0., 0., sign(car) * .33))
			_box(nose + Vector3(sign(car) * .48, .0, 0.), Vector3(.38, .68, 2.76), DARK)
			_box(nose + Vector3(sign(car) * .84, -.74, 0.), Vector3(.26, .22, 2.6), WHITE, LED)
	_finish(train)
	var direction := signf(z) * (-1. if offshore else 1.)
	train.position = Vector3(direction * 182., deck + 1., z)
	var shuttle := train.create_tween().set_loops()
	shuttle.tween_property(train, "position:x", -direction * 182., 15.).set_trans(Tween.TRANS_SINE)
	shuttle.tween_interval(1.45)
	shuttle.tween_property(train, "position:x", direction * 182., 15.).set_trans(Tween.TRANS_SINE)
	shuttle.tween_interval(1.45)
	shuttle.custom_step((7.4 if not offshore else 14.7) + (6. if z > 0 else 0.))
