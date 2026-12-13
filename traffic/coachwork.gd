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

# Build a single surface for each rigid piece of a vehicle or courier.
# UV.x stores roughness and UV.y stores the strength of light-emitting trim.
const RUBBER := Color("16191e")
const CARBON := Color("262932")
const FRAME := Color("454955")
const CHROME := Color("989ea4")
const GLASS := Color("122333")
const TAIL := Color("ff2412")
const ICE := Color("57efff")
const LAMP := Color("b2eeff")
const AMBER := Color("ff580c")
const BRASS := Color("c48041")
var mat := ShaderMaterial.new()
var cache := {}
var tool := SurfaceTool.new()


func _init() -> void:
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode cull_disabled;
void fragment(){
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = base;
	ROUGHNESS = UV.x;
	METALLIC = UV.x < 0.5 ? 0.48 : 0.05;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0., 1.), 3.);
	EMISSION = base * (UV.y + 0.08) + rim * vec3(0.065,0.105,0.14) * (1.0-UV.x);
}
"""


func _start() -> void:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(mat)


func _end(key: String) -> ArrayMesh:
	var mesh := tool.commit()
	cache[key] = mesh
	return mesh


func _tri(a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 0.000000000001:
		return
	tool.set_normal(n.normalized())
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(a, b, c)
	_tri(a, c, d)


func _paint(color: Color, glow: float, rough: float) -> void:
	tool.set_color(color)
	tool.set_uv(Vector2(rough, glow))


func _loft(rings: Array, color: Color, glow := 0.0, rough := 0.34) -> void:
	_paint(color, glow, rough)
	for i in range(rings.size() - 1):
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		for j in a.size():
			var k := (j + 1) % a.size()
			_quad(a[j], b[j], b[k], a[k])
	var front: Array = rings.front()
	var back: Array = rings.back()
	for j in range(2, front.size()):
		_tri(front[0], front[j - 1], front[j])
		_tri(back[0], back[j], back[j - 1])


func _section(z: float, w: float, base: float, top: float, edge := 0.08, bevel := 0.08) -> Array:
	return [
		Vector3(-w + edge, base, z),
		Vector3(w - edge, base, z),
		Vector3(w, base + bevel, z),
		Vector3(w, top - bevel, z),
		Vector3(w - edge, top, z),
		Vector3(-w + edge, top, z),
		Vector3(-w, top - bevel, z),
		Vector3(-w, base + bevel, z)
	]


func _box(p: Vector3, size: Vector3, col: Color, glow := 0.0, rot := Vector3.ZERO) -> void:
	var r := size * 0.5
	var b := Basis.from_euler(rot).scaled_local(r)
	var rings := []
	for z in [-1, 1]:
		rings.append(
			[
				p + b * Vector3(-1, -1, z),
				p + b * Vector3(1, -1, z),
				p + b * Vector3(1, 1, z),
				p + b * Vector3(-1, 1, z)
			]
		)
	_loft(rings, col, glow)


func _disc(center: Vector3, half: float, radius: float, col: Color, glow := 0.0, rough := 0.34) -> void:
	var rings := []
	for side in [-1, 1]:
		var ring := []
		for i in 20:
			var a := i * TAU / 20
			ring.append(center + Vector3(cos(a) * radius, sin(a) * radius, half * side))
		rings.append(ring)
	_loft(rings, col, glow, rough)


func wheel() -> ArrayMesh:
	if cache.has("wheel"):
		return cache.wheel
	_start()
	_disc(Vector3.ZERO, .184, .378, RUBBER, 0, .78)
	_disc(Vector3.ZERO, .188, .305, FRAME)
	_disc(Vector3.ZERO, .191, .28, CARBON)
	_disc(Vector3.ZERO, .193, .22, FRAME)
	_disc(Vector3.ZERO, .214, .12, CHROME)
	_disc(Vector3.ZERO, .222, .085, RUBBER)
	_disc(Vector3.ZERO, .225, .048, AMBER, 2)
	for side in [-1, 1]:
		for i in 8:
			var a := i * TAU / 8
			_box(
				Vector3(cos(a) * .18, sin(a) * .18, side * .20),
				Vector3(.201, .034, .02),
				BRASS,
				0,
				Vector3(0, 0, a + .24)
			)
	return _end("wheel")


func body(tall: bool, paint: Color) -> ArrayMesh:
	var key := str(tall) + paint.to_html()
	if cache.has(key):
		return cache[key]
	_start()
	# Chassis, flared haunches, skirting and two separate cabin silhouettes.
	_loft(
		[
			_section(-2.35, .94, .15, .34),
			_section(-1.5, 1.06, .13, .5),
			_section(1.5, 1.06, .13, .5),
			_section(2.29, 1.02, .17, .49)
		],
		CARBON
	)
	var h := .22 if tall else 0.0
	_loft(
		[
			_section(-2.28, .93, .27, .66 + h),
			_section(-1.87, 1.03, .24, .84 + h),
			_section(-1.44, 1.04, .24, .876 + h),
			_section(-.74, 1, .23, .86 + h),
			_section(.78, 1.02, .23, .93 + h),
			_section(1.48, 1.075, .26, 1.01 + h),
			_section(2.24, 1, .33, .94 + h)
		],
		paint
	)
	if tall:
		_loft(
			[
				_section(-1.35, .918, .955, 1.13),
				_section(-.56, .904, 1, 1.794, .144, .105),
				_section(.36, .912, 1, 1.793, .14, .105),
				_section(1.72, .905, 1, 1.605)
			],
			GLASS,
			0,
			.15
		)
		_loft(
			[
				_section(-.64, .758, 1.738, 1.834, .05, .036),
				_section(.23, .77, 1.73, 1.834, .05, .036),
				_section(.47, .976, 1.024, 1.86),
				_section(2.2, .976, 1.03, 1.785)
			],
			paint
		)
		_box(Vector3(0, 1.437, 2.205), Vector3(1.63, .436, .031), GLASS)
		_box(Vector3(0, 1.84, 1.135), Vector3(1.56, .16, 1.21), FRAME)
		for i in 6:
			_box(Vector3(0, 1.937, .57 + .204 * i), Vector3(1.69, .059, .072), RUBBER)
			_box(Vector3(0, 1.298 + .053 * i, 2.235), Vector3(1.64, .018, .024), CARBON)
		_box(Vector3(0, 1.853, -.422), Vector3(1.4, .113, .22), RUBBER)
		for i in 12:
			_box(Vector3(-.613 + i * .111, 1.858, -.538), Vector3(.079, .061, .035), LAMP, 2)
	else:
		_loft(
			[
				_section(-1.1, .93, .813, .874, .06, .025),
				_section(-.136, .865, .83, 1.365, .161, .082),
				_section(.589, .879, .868, 1.382, .162, .093),
				_section(1.76, .862, .887, 1.012, .08, .055)
			],
			GLASS,
			0,
			.11
		)
		_loft(
			[
				_section(-.183, .71, 1.331, 1.39, .052, .022),
				_section(.61, .733, 1.337, 1.416, .044, .034),
				_section(1.805, .884, .96, 1.023, .044, .029)
			],
			paint
		)
		for i in 6:
			_box(
				Vector3(0, 1.361 - i * .049, .816 + i * .154),
				Vector3(1.32, .05, .108),
				CARBON,
				0,
				Vector3(.292, 0, 0)
			)
		_box(Vector3(0, 1.245, 2.112), Vector3(2.23, .064, .31), CARBON, 0, Vector3(-.084, 0, 0))
		_box(Vector3(0, 1.257, 2.271), Vector3(1.83, .022, .012), TAIL, 3.1)
		for s in [-1, 1]:
			_box(Vector3(.646 * s, 1.104, 2.07), Vector3(.055, .302, .145), FRAME, 0, Vector3(-.34, 0, 0))
			_box(Vector3(1.10 * s, 1.26, 2.095), Vector3(.034, .152, .43), paint, 0, Vector3(-.084, 0, 0))
	for s in [-1, 1]:
		# Inset intake, door runners, mirror, seam, luminous sill, flared mud guards.
		_box(Vector3(1.015 * s, .272, 0), Vector3(.116, .188, 2.04), CARBON)
		_box(Vector3(1.075 * s, .242, 0), Vector3(.018, .026, 1.834), ICE, 2.65)
		_box(Vector3(1.016 * s, .536, .723), Vector3(.029, .327, .489), RUBBER, 0, Vector3(.37, 0, 0))
		for i in 3:
			_box(
				Vector3(1.044 * s, .536, .60 + .106 * i), Vector3(.026, .34, .046), FRAME, 0, Vector3(.37, 0, 0)
			)
		_box(Vector3(1.011 * s, .782 + h, .215), Vector3(.022, .042, .207), CARBON)
		_box(Vector3(1.052 * s, .963 + h, -.664), Vector3(.285, .092, .145), CARBON)
		_box(Vector3(1.16 * s, .971 + h, -.739), Vector3(.068, .034, .013), AMBER, 2)
		for z in [-1.484, 1.484]:
			_box(Vector3(1.024 * s, .757, z), Vector3(.127, .111, .725), FRAME)
			for dir in [-1, 1]:
				_box(
					Vector3(1.024 * s, .616, z + .417 * dir),
					Vector3(.116, .102, .382),
					FRAME,
					0,
					Vector3(.931 * dir, 0, 0)
				)
		if tall:
			_box(Vector3(.944 * s, 1.454, 1.337), Vector3(.107, .468, 1.441), FRAME)
			for i in 5:
				_box(
					Vector3(1.005 * s, 1.454, .85 + .253 * i),
					Vector3(.033, .419, .128),
					CARBON,
					0,
					Vector3(-.32, 0, 0)
				)
		else:
			_box(Vector3(.853 * s, 1.122, .468), Vector3(.076, .49, .13), paint, 0, Vector3(-.32, 0, .128 * s))
	# Headlamp arrays and grille.
	_box(Vector3(0, .461, -2.288), Vector3(1.708, .263, .047), RUBBER)
	for i in 13:
		_box(Vector3(-.64 + .107 * i, .465, -2.319), Vector3(.047, .189, .034), FRAME, 0, Vector3(0, 0, .24))
	_box(Vector3(0, .59 + h, -2.286), Vector3(1.769, .143, .061), CARBON)
	for s in [-1, 1]:
		_box(Vector3(s * .61, .613 + h, -2.32), Vector3(.52, .061, .022), LAMP, 6)
		_box(Vector3(s * .818, .511 + h, -2.332), Vector3(.063, .138, .022), ICE, 4)
		_box(Vector3(s * .931, .607 + h, -2.143), Vector3(.081, .057, .19), AMBER, 3)
		_box(Vector3(s * .442, .864 + h, -1.506), Vector3(.297, .039, .513), CARBON, 0, Vector3(-.071, 0, 0))
		for i in 4:
			_box(Vector3(s * .442, .869 + h + i * .009, -1.675 + i * .104), Vector3(.292, .029, .045), FRAME)
	# Rear light bar, recessed diffuser, split fins, conduits.
	_box(Vector3(0, .783 + h, 2.242), Vector3(1.854, .232, .039), RUBBER)
	_box(Vector3(0, .857 + h, 2.272), Vector3(1.796, .034, .035), TAIL, 4)
	_box(Vector3(0, .501, 2.255), Vector3(1.873, .25, .073), CARBON)
	for i in 8:
		_box(Vector3(-.463 + .132 * i, .31, 2.241), Vector3(.043, .226, .197), RUBBER, 0, Vector3(.27, 0, 0))
	for s in [-1, 1]:
		for i in 5:
			_box(
				Vector3((.446 + i * .099) * s, .762 + h, 2.272),
				Vector3(.06, .106, .035),
				TAIL,
				3,
				Vector3(0, 0, -s * .331)
			)
		for i in 2:
			var p := Vector3(s * (.636 + .213 * i), .401, 2.29)
			_disc(p, .08, .105, FRAME)
			_disc(p, .082, .08, RUBBER)
			_disc(p, .084, .044, AMBER, 1.56)
	_box(Vector3(0, .697, 2.271), Vector3(.403, .184, .049), CHROME)
	for i in 8:
		_box(Vector3(-.147 + i * .042, .691, 2.3), Vector3(.009 + (i % 3) * .009, .093, .019), RUBBER)
	return _end(key)


func courier(tint: Color) -> ArrayMesh:
	var key := "bot" + tint.to_html()
	if cache.has(key):
		return cache[key]
	_start()
	_loft(
		[
			_section(-.21, .193, .925, 1.24),
			_section(-.136, .258, .671, 1.389),
			_section(.176, .251, .661, 1.38)
		],
		tint
	)
	_box(Vector3(0, 1.378, 0), Vector3(.183, .169, .16), CARBON)
	_loft(
		[
			_section(-.193, .164, 1.433, 1.656, .034, .046),
			_section(.066, .199, 1.408, 1.759),
			_section(.165, .158, 1.454, 1.68)
		],
		FRAME
	)
	_box(Vector3(0, 1.551, -.18), Vector3(.325, .144, .088), RUBBER)
	_box(Vector3(0, 1.562, -.231), Vector3(.276, .039, .021), ICE, 3)
	_box(Vector3(0, 1.044, .231), Vector3(.346, .566, .216), RUBBER)
	_box(Vector3(0, 1.04, .343), Vector3(.26, .322, .026), FRAME)
	_box(Vector3(0, 1.259, .353), Vector3(.231, .052, .024), AMBER, 3)
	for s in [-1, 1]:
		_box(Vector3(.272 * s, 1.269, 0), Vector3(.177, .223, .272), tint)
		_box(Vector3(.3 * s, 1.073, 0), Vector3(.126, .247, .14), CARBON)
		_box(Vector3(.3 * s, .927, -.08), Vector3(.14, .257, .154), FRAME, 0, Vector3(.52, 0, 0))
		_box(Vector3(.3 * s, .784, -.163), Vector3(.104, .161, .139), RUBBER)
	return _end(key)


func leg() -> ArrayMesh:
	if cache.has("leg"):
		return cache.leg
	_start()
	_box(Vector3(0, -.234, .013), Vector3(.161, .41, .205), CARBON)
	_box(Vector3(0, -.512, 0), Vector3(.131, .275, .148), FRAME)
	_box(Vector3(0, -.393, -.094), Vector3(.137, .142, .085), RUBBER)
	_box(Vector3(0, -.673, -.053), Vector3(.156, .155, .294), RUBBER)
	return _end("leg")
