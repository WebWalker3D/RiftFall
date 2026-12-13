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
## First-person phase caster. Local -Z points towards the rift.

# The arm, outer crown and floating spindle each render as one rigid batch.
const Forge := preload("res://actors/forge.gd")
const COLORS := [Color("47eeff"), Color("ff661f"), Color("b18cff")]
const GRAPHITE := Forge.TAR
const PLATE := Forge.STEEL
const SILVER := Forge.EDGE
const VERMILION := Forge.PAINT
const BRONZE := Forge.BRASS
const ARC := Color(0, 0, 0, 1)

var tip := Node3D.new()
var rotor := Node3D.new()
var core := Node3D.new()
var flare := OmniLight3D.new()
var finish := ShaderMaterial.new()
var kick := 0.0
var drop := 0.0
var drift := Vector2.ZERO
var current := 0


func _ready():
	finish.shader = preload("res://stage/metal.gdshader")
	finish.set_shader_parameter("patina", Forge.grain())
	add_child(tip)
	add_child(rotor)
	add_child(core)
	rotor.position.z = -.33
	tip.add_child(flare)
	flare.omni_range = 4
	flare.light_energy = 0
	var fill := OmniLight3D.new()
	add_child(fill)
	fill.position = Vector3(-.24, .21, -.21)
	fill.omni_range = .82
	fill.light_color = Color("c8e6ff")
	fill.light_energy = .18
	var forge := Forge.new()
	for section in [_vambrace, _crown, _spindle]:
		forge.begin()
		var anchor: Node3D = section.call(forge)
		var shell := MeshInstance3D.new()
		shell.mesh = forge.bake()
		shell.material_override = finish
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		anchor.add_child(shell)
	swap(0)


func _vambrace(f: Forge) -> Node3D:
	# Nested wrist scales and the recessed collar between the arm and flywheel.
	var z := Vector3.BACK
	f.rod(Vector3(0, -.074, .28), Vector3.ZERO, .102, .085, GRAPHITE, 24)
	for i in 5:
		var center := Vector3(0, -.083 - i * .011, .09 + i * .037)
		f.band(center, Vector3(0, -.25, 1), .108, .082, .037, PLATE if i % 2 else GRAPHITE)
		f.band(center, Vector3(0, -.25, 1), .109, .105, .006, BRONZE)
	f.rod(z * .048, z * -.35, .093, .067, GRAPHITE, 28)
	for i in 5:
		var center := z * (-.215 - i * .022)
		f.band(center, z, .094 - i * .003, .062, .015, PLATE)
		f.band(center - z * .009, z, .084 - i * .002, .068, .005, ARC if i < 4 else BRONZE)
	f.band(z * .052, z, .104, .082, .026, SILVER)
	f.band(z * .03, z, .11, .086, .019, GRAPHITE)
	f.band(z * -.001, z, .106, .088, .042, VERMILION)

	# Asymmetric cutouts between the raised shoulder scales reveal the arc.
	for side in [-1., 1.]:
		var dir := Vector3(side * .86, .5, 0)
		var tilt := Vector3(0, 0, -side * 1.04)
		f.plate(dir * .083 - z * .088, Vector3(.091, .059, .3), GRAPHITE, tilt)
		for j in 3:
			var pos := dir * (.107 - .005 * j) - z * (.008 + j * .089)
			f.plate(pos, Vector3(.089, .028, .106), VERMILION if j == 0 else PLATE, tilt, .83)
			f.plate(pos - z * .038, Vector3(.092, .0285, .009), BRONZE, tilt)
			for k in 3:
				var vent := pos + dir * .014 + z * (.023 - .014 * k)
				f.plate(vent, Vector3(.043, .002, .007), GRAPHITE, tilt)
			for s in [-1., 1.]:
				var bolt: Vector3 = pos + Vector3(.5, -.86 * side, 0) * s * .028 + z * .029
				f.rod(bolt, bolt + dir * .015, .005, .004, SILVER, 6)
				f.rod(bolt + dir * .015, bolt + dir * .016, .0027, .0027, GRAPHITE, 6)
		var cap := Vector3(.053 * side, .079, 0)
		f.rod(cap + z * .015, cap - z * .25, .016, .012, GRAPHITE, 12)
		f.rod(cap * 1.145, cap * 1.145 - z * .25, .0043, .003, ARC, 9)
		for j in 9:
			var stud := cap - z * (.024 * j)
			f.rod(stud, stud - z * .006, .018, .017, BRONZE if j % 3 == 0 else PLATE, 12)
		# Curved fins sweep back towards the wearer's elbow.
		for j in 3:
			var root := Vector3(side * .095, .025, -.245 + j * .083)
			f.crest(
				root,
				root + Vector3(side * .038, .006, .06),
				root + Vector3(side * .029, -.022, .16),
				.022,
				.03,
				PLATE
			)

	# Upper bridge and raised luminous chevrons.
	f.plate(Vector3(0, .087, -.082), Vector3(.097, .045, .301), PLATE)
	f.plate(Vector3(0, .108, -.093), Vector3(.07, .007, .202), GRAPHITE)
	for j in 6:
		for side in [-1., 1.]:
			var p := Vector3(side * .012, .112, -.034 - j * .027)
			f.plate(p, Vector3(.031, .005, .011), ARC if j < 3 else BRONZE, Vector3(0, -side * .46, 0))
	_dial(f)
	return self


# Tilt the glowing iris up and in, towards the player's eye.
func _dial(f: Forge) -> void:
	var center := Vector3(-.038, .086, .096)
	var n := Vector3(-.415, .394, .83).normalized()
	var x := Vector3.UP.cross(n).normalized()
	var y := n.cross(x)
	f.rod(center - n * .0555, center, .0555, .0509, GRAPHITE, 32)
	f.band(center - n * .0106, n, .0562, .0410, .0190, VERMILION, 32)
	f.band(center, n, .0494, .0426, .0099, BRONZE, 32)
	f.band(center, n, .0403, .0357, .0046, SILVER, 32)
	f.band(center, n, .0319, .0281, .0038, ARC, 40)
	f.band(center + n * .0030, n, .0251, .0182, .0076, PLATE, 32)
	f.rod(center, center + n * .0061, .0137, .0106, ARC, 6)
	f.rod(center + n * .0061, center + n * .0068, .0061, .0061, GRAPHITE, 6)
	for i in 24:
		var a := i * TAU / 24.
		var r := x * cos(a) + y * sin(a)
		var p := center + r * .0456
		if i % 4 == 0:
			f.rod(p, p + n * .0068, .0030, .0024, GRAPHITE, 6)
			f.rod(p + n * .0068, p + n * .0076, .0016, .0014, SILVER, 6)
		else:
			f.rod(p + n * .0050, p + n * .0057, .0011, .0011, ARC, 6)
		if i % 3 == 0:
			var edge := center + r * .0334
			f.rod(edge + n * .0038, edge + n * .0038 - r * .0076, .0023, .0015, GRAPHITE, 6)


func _crown(f: Forge) -> Node3D:
	var z := Vector3.BACK
	f.band(Vector3.ZERO, z, .103, .056, .029, PLATE, 32)
	f.band(z * .014, z, .098, .091, .005, BRONZE, 32)
	f.band(z * .014, z, .088, .082, .005, ARC, 32)
	for i in 8:
		var angle := i * TAU / 8.
		var out := Vector3.UP.rotated(z, angle)
		var across := out.cross(z)
		var rot := Vector3(0, 0, angle)
		f.plate(out * .077 - z * .088, Vector3(.053, .031, .193), GRAPHITE, rot, .77)
		f.plate(out * .096 - z * .064, Vector3(.045, .019, .14), VERMILION if i % 2 else PLATE, rot)
		f.plate(out * .105 - z * .075, Vector3(.028, .005, .094), GRAPHITE, rot)
		f.plate(out * .108 - z * .074, Vector3(.008, .003, .084), ARC, rot)
		f.crest(
			out * .089 - z * .093,
			out * .12 - z * .159 + across * .036,
			out * .074 - z * .241 + across * .052,
			.018,
			.032,
			SILVER if i % 2 else BRONZE
		)
		for j in 4:
			f.plate(out * .105 + z * (.007 - j * .009), Vector3(.037, .008, .005), PLATE, rot)
	return rotor


func _spindle(f: Forge) -> Node3D:
	var z := Vector3.BACK
	f.rod(z * -.275, z * -.555, .057, .03, ARC, 20)
	for i in 4:
		var p := z * (-.509 - i * .021)
		f.band(p, z, .075 - i * .005, .027, .016, GRAPHITE if i % 2 else BRONZE)
		f.band(p - z * .01, z, .065 - i * .005, .029, .005, ARC)
	return core


func swap(index: int):
	current = index
	drop = .2
	finish.set_shader_parameter("flux", COLORS[index])
	flare.light_color = COLORS[index]
	rotor.scale = Vector3.ONE * [1., 1.21, .83][index]
	core.scale.z = [1., .93, 1.19][index]
	tip.position.z = -.61 * core.scale.z


func pulse():
	kick = [.48, 1., .8][current]
	flare.light_energy = 4


func animate(dt: float, cycle: float, pace: float, fall: float):
	kick = move_toward(kick, 0, dt * 4.2)
	drop = move_toward(drop, 0, dt * 1.4)
	flare.light_energy = move_toward(flare.light_energy, 0, dt * 48)
	drift = drift.lerp(Vector2.ZERO, dt * 9)
	finish.set_shader_parameter("impulse", kick)
	core.rotate_z(-dt * (1. + kick * 9))
	rotor.rotate_z(dt * (.43 + kick * 10))
	position = Vector3(
		.217 + sin(cycle) * pace * .018 + drift.x,
		-.226 - drop + abs(cos(cycle)) * pace * .012 + drift.y - .001 * fall,
		-.397 + kick * .08
	)
	rotation = Vector3(.048 + kick * .21 - drop, .104, -.085 - kick * .13)
