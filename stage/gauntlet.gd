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

var coal := StandardMaterial3D.new()
var plate := StandardMaterial3D.new()
var copper := StandardMaterial3D.new()
var silver := StandardMaterial3D.new()
var energy := StandardMaterial3D.new()
var tip := Node3D.new()
var rotor := Node3D.new()
var core := Node3D.new()
var flare := OmniLight3D.new()
var finishes := {}
var kick := 0.0
var drop := 0.0
var drift := Vector2.ZERO
var current := 0
const COLORS := [Color("47eeff"), Color("ff661f"), Color("b18cff")]


func _ready():
	coal.albedo_color = Color("1b2029")
	plate.albedo_color = Color("525e68")
	copper.albedo_color = Color("d64217")
	silver.albedo_color = Color("abb6bf")
	var noise := FastNoiseLite.new()
	noise.frequency = .18
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var img := noise.get_seamless_image(256, 256, false, false, .16)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	for m in [coal, plate, copper, silver, energy]:
		var metal := ShaderMaterial.new()
		metal.shader = preload("res://stage/metal.gdshader")
		metal.set_shader_parameter("tint", m.albedo_color)
		metal.set_shader_parameter("flux", Color.BLACK)
		metal.set_shader_parameter("patina", tex)
		finishes[m] = metal
	add_child(tip)
	add_child(rotor)
	add_child(core)
	rotor.position.z = -.33
	tip.position.z = -.61
	tip.add_child(flare)
	flare.omni_range = 4
	flare.light_energy = 0
	var fill := OmniLight3D.new()
	add_child(fill)
	fill.position = Vector3(-.24, .21, -.21)
	fill.omni_range = .82
	fill.light_color = Color("c8e6ff")
	fill.light_energy = .27
	# Interlocked forearm plates and beveled ceramic housing.
	chassis(self, 0, -.075, .21, .082, .088, .37, coal)
	for i in 6:
		chassis(self, 0, -.068, .15 - i * .038, .094, .086, .029, plate if i % 3 else copper)
	chassis(self, 0, 0, -.1, .084, .078, .46, coal)
	chassis(self, 0, .004, -.076, .094, .081, .24, plate)
	chassis(self, 0, .005, .036, .097, .084, .024, silver)
	chassis(self, 0, .004, -.082, .102, .087, .167, copper)
	chassis(self, 0, .064, -.116, .048, .034, .234, coal)
	for j in 7:
		chassis(self, 0, .097, -.034 - j * .027, .031, .006, .012, energy if j < 4 else plate)
	# Raised stamped spine and indicator grille.
	chassis(self, 0, .082, .024, .051, .018, .06, copper)
	for k in 4:
		chassis(self, 0, .1, .004 + k * .012, .035, .005, .006, coal)
	for s in [-1, 1]:
		chassis(self, s * .063, .069, -.068, .007, .011, .137, silver)
		for k in 7:
			chassis(self, s * .061, .082, -.009 - k * .019, .014, .009, .008, coal)
		chassis(self, s * .055, .082, -.151, .01, .013, .021, copper)
	for s in [-1, 1]:
		chassis(self, s * .082, .034, -.124, .022, .023, .33, coal)
		chassis(self, s * .082, .059, -.125, .011, .005, .29, silver)
		chassis(self, s * .082, .065, -.126, .006, .002, .2, energy)
		for j in 3:
			chassis(self, s * .099, .005, -.06 - j * .038, .007, .024, .023, coal)
		for j in 5:
			chassis(self, s * .058, .073, -.191 - j * .016, .009, .006, .006, silver)
	for j in 7:
		tube(self, Vector3(0, 0, -.224 - j * .016), .089 if j % 2 else .08, .015, plate if j % 2 else energy)
	tube(rotor, Vector3.ZERO, .09, .022, silver)
	tube(rotor, Vector3(0, 0, -.026), .086, .03, coal)
	tube(core, Vector3(0, 0, -.43), .042, .22, energy)
	for i in 6:
		var fin := Node3D.new()
		rotor.add_child(fin)
		fin.rotation.z = i * PI / 3
		chassis(fin, 0, .064, -.083, .03, .024, .173, plate)
		chassis(fin, 0, .086, -.076, .023, .007, .117, copper if i % 2 else coal)
		chassis(fin, 0, .094, -.078, .009, .002, .093, energy)
		chassis(fin, 0, .059, -.169, .017, .015, .059, silver)
	tube(core, Vector3(0, 0, -.52), .067, .038, coal)
	tube(core, Vector3(0, 0, -.543), .061, .01, energy)
	tube(core, Vector3(0, 0, -.56), .072, .023, plate)
	swap(0)


func finish(p: Node3D, mesh: Mesh, m: Material, pos: Vector3) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = finishes[m]
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.position = pos
	p.add_child(inst)
	return inst


func tube(p: Node3D, pos: Vector3, r: float, h: float, m: Material):
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.radial_segments = 12
	c.height = h
	finish(p, c, m, pos).rotation.x = PI / 2


func chassis(p: Node3D, x: float, y: float, z: float, w: float, h: float, l: float, m: Material):
	var c := CylinderMesh.new()
	c.top_radius = 1
	c.bottom_radius = 1
	c.radial_segments = 8
	c.height = 1
	var inst := finish(p, c, m, Vector3(x, y, z))
	inst.basis = Basis(Vector3.BACK, PI / 8) * Basis(Vector3.RIGHT, PI / 2)
	inst.basis = inst.basis.scaled(Vector3(w, h, l))


func swap(index: int):
	current = index
	drop = .2
	finishes[energy].set_shader_parameter("tint", COLORS[index])
	finishes[energy].set_shader_parameter("flux", COLORS[index])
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
	rotor.rotate_z(dt * (.43 + kick * 10))
	position = Vector3(
		.224 + sin(cycle) * pace * .018 + drift.x,
		-.226 - drop + abs(cos(cycle)) * pace * .012 + drift.y - .001 * fall,
		-.366 + kick * .08
	)
	rotation = Vector3(.048 + kick * .21 - drop, .125, -.085 - kick * .13)
