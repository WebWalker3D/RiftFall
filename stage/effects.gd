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

extends RefCounted

const Forge = preload("res://actors/forge.gd")
const HOT := Color(0, 0, 0, 1)
const DIM := Color(0, 0, 0, .29)
const Z := Vector3.BACK
var glyphs := {}
var bases := {}
var beam := QuadMesh.new()
var spark := BoxMesh.new()
var fade := Gradient.new()


func _init():
	var plasma := ShaderMaterial.new()
	plasma.shader = preload("res://stage/effect_trail.gdshader")
	beam.material = plasma
	beam.size = Vector2.ONE
	var ember := StandardMaterial3D.new()
	ember.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember.vertex_color_use_as_albedo = true
	ember.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ember.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark.size = Vector3(.022, .176, .022)
	spark.material = ember
	fade.offsets = PackedFloat32Array([0., .34, 1.])
	fade.colors = PackedColorArray([Color(4, 4, 4), Color(1.6, 1.6, 1.6), Color(1, .42, .22, 0)])


func _instance(mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func streak(a: Vector3, b: Vector3, eye: Vector3, color: Color, mode: int) -> MeshInstance3D:
	var trail := _instance(beam)
	var span := a.distance_to(b)
	var dir := a.direction_to(b)
	var across := dir.cross(eye - a)
	if across.length_squared() < .000001:
		across = dir.cross(Vector3.UP if absf(dir.y) < .9 else Vector3.RIGHT)
	across = across.normalized()
	var width: float = [.148, .073, .48][mode]
	trail.basis = Basis(across * width, dir * span, across.cross(dir))
	trail.position = a.lerp(b, .5)
	trail.set_instance_shader_parameter("span", span)
	trail.set_instance_shader_parameter("tint", color)
	return trail


func sparks(at: Vector3, normal: Vector3, color: Color, mode: int) -> CPUParticles3D:
	var arc := CPUParticles3D.new()
	arc.position = at + normal * .03
	arc.mesh = spark
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arc.amount = [13, 5, 24][mode]
	arc.one_shot = true
	arc.explosiveness = 1.
	arc.lifetime = .33
	arc.lifetime_randomness = .43
	arc.particle_flag_align_y = true
	arc.color = color
	arc.color_ramp = fade
	arc.direction = normal
	arc.spread = 78.
	arc.initial_velocity_min = 1.7
	arc.initial_velocity_max = 7.2
	arc.gravity = Vector3.DOWN * 12.
	arc.scale_amount_min = .35
	arc.finished.connect(arc.queue_free)
	return arc


func _glyph(f: Forge, kind: int):
	# A broken hexagon leaves clear negative space around each icon.
	for i in 6:
		var d := Vector3.UP.rotated(Z, TAU * i / 6.)
		var e := d.rotated(Z, TAU / 6.)
		f.rod(d * .434, e * .434, .032, .032, Forge.STEEL)
		f.rod(d * .434 + Z * .025, d.lerp(e, .52) * .434 + Z * .025, .013, .011, DIM)
		f.rod(d * .434, d * .434 + Z * .044, .049, .025, Forge.BRASS)
	match kind:
		0:
			for i in 2:
				var rot := Vector3(0, 0, i * PI / 2)
				f.plate(Vector3.ZERO, Vector3(.576, .185, .113), Forge.STEEL, rot)
				f.plate(Z * .057, Vector3(.537, .136, .043), HOT, rot)
		1:
			# Shield with an inset spine.
			for s in [-1, 1]:
				var corner := Vector3(.218 * s, .208, 0)
				var base := Vector3(.166 * s, -.09, 0)
				f.rod(Vector3.UP * .235, corner, .041, .044, HOT)
				f.rod(corner, base, .045, .043, HOT)
				f.rod(base, Vector3.DOWN * .279, .043, .039, HOT)
			f.plate(Vector3.ZERO, Vector3(.102, .279, .073), HOT, Vector3.ZERO, 1.5)
		2:
			for i in range(-1, 2):
				var p := Vector3(i * .146, 0, 0)
				f.plate(p, Vector3(.115, .459, .118), Forge.STEEL, Vector3(0, 0, .274))
				f.plate(p + Z * .064, Vector3(.082, .399, .041), HOT, Vector3(0, 0, .274))


func _plinth(f: Forge):
	f.band(Vector3.UP * .059, Vector3.UP, .542, .291, .084, Forge.STEEL, 24)
	f.band(Vector3.UP * .067, Vector3.UP, .546, .525, .023, HOT, 24)
	f.band(Vector3.UP * .124, Vector3.UP, .385, .345, .032, HOT, 24)
	for i in 8:
		var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.)
		var root := d * .387 + Vector3.UP * .123
		var peak := d.rotated(Vector3.UP, .39) * .216 + Vector3.UP * .345
		f.rod(root, peak, .018, .009, DIM)
		f.rod(peak, root.rotated(Vector3.UP, PI / 4), .01, .018, DIM)
		f.rod(d * .49 + Vector3.UP * .083, root, .043, .041, Forge.BRASS)


func pickup(kind: int, tint: Color) -> MeshInstance3D:
	if not glyphs.has(kind):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://stage/effect_pickup.gdshader")
		mat.set_shader_parameter("tint", tint)
		var f := Forge.new()
		f.begin()
		f.surface.set_material(mat)
		_glyph(f, kind)
		glyphs[kind] = f.bake()
		f.begin()
		f.surface.set_material(mat)
		_plinth(f)
		bases[kind] = f.bake()
	var glyph := _instance(glyphs[kind])
	var pedestal := _instance(bases[kind])
	glyph.add_child(pedestal)
	pedestal.position.y = -.88
	glyph.visibility_range_end = 72
	pedestal.visibility_range_end = 54
	return glyph
