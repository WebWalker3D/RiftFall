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

# Each articulated segment gets one batched mesh shared by the whole pack.
const IRON := preload("res://actors/iron.gdshader")
const TAR := Color(0.009, 0.012, 0.021, 0)
const STEEL := Color(0.073, 0.105, 0.146, 0)
const EDGE := Color(0.36, 0.39, 0.43, 0)
const PAINT := Color(0.38, 0.028, 0.012, 0)
const BRASS := Color(0.41, 0.17, 0.043, 0)
const BONE := Color(0.64, 0.48, 0.28, 0)
const GLASS := Color(0.012, 0.072, 0.11, 0)
const FIRE := Color(1, 0.035, 0.002, 1)
const CORE := Color(1, 0.32, 0.028, 1)
const ICE := Color(0.008, 0.75, 1.0, 1)

static var library := {}
static var shader: ShaderMaterial
static var _grain: Texture2D
var surface: SurfaceTool


# One seamless, mipmapped detail texture for every local projection.
static func grain() -> Texture2D:
	if not _grain:
		var noise := FastNoiseLite.new()
		noise.frequency = .107
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		var image := noise.get_seamless_image(256, 256, false, false, .18)
		image.generate_mipmaps()
		_grain = ImageTexture.create_from_image(image)
	return _grain


func begin() -> void:
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_uv(Vector2.ZERO)


func bake() -> ArrayMesh:
	surface.index()
	return surface.commit()


func part(key: String, side: int = 0) -> MeshInstance3D:
	var id := key + str(side)
	var result := MeshInstance3D.new()
	if not library.has(id):
		if not shader:
			shader = ShaderMaterial.new()
			shader.shader = IRON
			shader.set_shader_parameter("patina", grain())
		begin()
		surface.set_material(shader)
		call("_" + key, side)
		library[id] = bake()
	result.mesh = library[id]
	return result


func _tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	surface.set_normal((c - a).cross(b - a).normalized())
	surface.set_color(color)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


func _join(a: PackedVector3Array, b: PackedVector3Array, color: Color) -> void:
	for i in a.size():
		_tri(a[i - 1], a[i], b[i], color)
		_tri(a[i - 1], b[i], b[i - 1], color)


func _caps(a: PackedVector3Array, b: PackedVector3Array, color: Color) -> void:
	for i in range(2, a.size()):
		_tri(a[0], a[i], a[i - 1], color)
		_tri(b[0], b[i - 1], b[i], color)


# Chamfer the silhouette in two axes, with a brighter worn metal edge.
func plate(p: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, taper := 1.0) -> void:
	var basis := Basis.from_euler(rot)
	var rim := color.lerp(EDGE, 0.07) if color.a < 0.5 else color
	var rows: Array[PackedVector3Array] = []
	for j in 4:
		var y: float = [-1.0, -0.73, 0.73, 1.0][j]
		var w := lerpf(1.0, taper, (y + 1.0) * 0.5) * (0.79 if absf(y) == 1.0 else 1.0)
		var row := PackedVector3Array()
		for d in [
			Vector2(1, 0.55),
			Vector2(0.55, 1),
			Vector2(-0.55, 1),
			Vector2(-1, 0.55),
			Vector2(-1, -0.55),
			Vector2(-0.55, -1),
			Vector2(0.55, -1),
			Vector2(1, -0.55)
		]:
			row.append(p + basis * (Vector3(d.x * w, y, d.y * w) * size * 0.5))
		rows.append(row)
		if j > 0:
			surface.set_uv(Vector2.ZERO if j == 2 else Vector2.RIGHT)
			_join(rows[j - 1], row, color if j == 2 else rim)
	surface.set_uv(Vector2.ZERO)
	_caps(rows[0], rows[3], color)


func rod(a: Vector3, b: Vector3, r: float, end: float, c: Color, steps := 7) -> void:
	var axis := (b - a).normalized()
	var basis := Basis(Quaternion(Vector3.UP, axis))
	var foot := PackedVector3Array()
	var top := PackedVector3Array()
	for i in steps:
		var angle := TAU * i / steps
		var d := basis * Vector3(cos(angle), 0, sin(angle))
		foot.append(a + r * d)
		top.append(b + end * d)
	_join(foot, top, c)
	_caps(foot, top, c)


# A beveled open ring. The bore and the lips receive different weathering.
func band(p: Vector3, axis: Vector3, r: float, bore: float, depth: float, c: Color, steps := 24) -> void:
	var basis := Basis(Quaternion(Vector3.UP, axis.normalized()))
	var lip := minf((r - bore) * .36, depth * .28)
	var rows: Array[PackedVector3Array] = []
	var half := depth * .5
	for q in [
		Vector2(bore, -half),
		Vector2(r - lip, -half),
		Vector2(r, -half + lip),
		Vector2(r, half - lip),
		Vector2(r - lip, half),
		Vector2(bore, half),
	]:
		var row := PackedVector3Array()
		for j in steps:
			var t := TAU * j / steps
			row.append(p + basis * Vector3(cos(t) * q.x, q.y, sin(t) * q.x))
		if rows.size() > 0:
			surface.set_uv(Vector2.RIGHT if rows.size() in [2, 4] else Vector2.ZERO)
			_join(rows[-1], row, c)
		rows.append(row)
	_join(rows[-1], rows[0], c)


# A curved, pointed crest. Elliptical sections follow the centerline.
func crest(a: Vector3, mid: Vector3, tip: Vector3, w: float, h: float, c: Color) -> void:
	var basis := Basis(Quaternion(Vector3.UP, (tip - a).normalized()))
	var last := PackedVector3Array()
	for t in [0., .42, .75, 1.]:
		var p := a.lerp(mid, t).lerp(mid.lerp(tip, t), t)
		var row := PackedVector3Array()
		for i in 6:
			var ang := TAU * i / 6
			var taper: float = 1. - .98 * t * t
			row.append(p + basis * Vector3(cos(ang) * w * taper, 0, sin(ang) * h * taper))
		if not last.is_empty():
			_join(last, row, c)
		last = row


func eye(p: Vector3, r: float, c: Color) -> void:
	var z := Vector3.FORWARD * r
	rod(p - z * .2, p + z * .29, r * .97, r * .9, TAR, 20)
	band(p + z * .18, z, r * 1.08, r * .876, r * .36, BRASS)
	band(p + z * .34, z, r * .82, r * .706, r * .153, c)
	band(p + z * .34, z, r * .66, r * .55, r * .28, STEEL)
	rod(p + z * .25, p + z * .49, r * .52, r * .354, c, 16)
	rod(p + z * .48, p + z * .51, r * .26, r * .242, CORE if c == FIRE else ICE, 16)
	for i in 10:
		var ang := TAU * i / 10
		var mount := p + Vector3(cos(ang), sin(ang), -.36) * r
		rod(mount, mount + z * .07, r * .096, r * .059, TAR, 6)


func tusk(a: Vector3, b: Vector3, tip: Vector3, r: float) -> void:
	rod(a, b, r, r * 0.64, BRASS)
	rod(a.lerp(b, 0.21), a.lerp(b, 0.33), r, r * 0.98, FIRE)
	for t in [.45, .67, .9]:
		var size: float = r * (1.03 - t * .34)
		rod(a.lerp(b, t), a.lerp(b, t + .11), size, size * .94, STEEL, 9)
	crest(a.lerp(b, .93), b + (b - a) * .39, tip, r * .68, r * .74, BONE)


func _wolf(_side: int) -> void:
	plate(Vector3(0, 0.04, 0), Vector3(0.68, 0.69, 1.48), TAR, Vector3(0.16, 0, 0), 1.2)
	for i in 5:
		var z := i * 0.24 - 0.42
		var y := 0.34 - i * 0.039
		plate(Vector3(0, y, z), Vector3(0.7 - i * 0.06, 0.32, 0.39), PAINT, Vector3(-0.34, 0, 0))

		var spine := Vector3(0, y + .12, z)
		crest(spine, spine + Vector3(0, .34, .14), spine + Vector3(0, .38, .51), .094, .146, STEEL)
		plate(spine, Vector3(.44, .155, .28), BRASS, Vector3(-.34, 0, 0))
		for s in [-1, 1]:
			plate(
				Vector3(s * (0.379 - i * 0.009), y - 0.2, z), Vector3(0.06, 0.29, 0.103), FIRE, Vector3(-0.52, 0, 0)
			)

			var flank := Vector3(.275 * s, y, z)
			crest(flank, flank + Vector3(.22 * s, .155, .05), flank + Vector3(.3 * s, .23, .51), .102, .18, STEEL)
	rod(Vector3(0, .02, .54), Vector3(0, .17, 1.18), .16, .07, STEEL)
	crest(Vector3(0, .17, 1.18), Vector3(0, .24, 1.52), Vector3(0, .62, 1.7), .08, .103, FIRE)


# Deep sockets under the long brow and falcate cheek armour frame a
# separately hinged jaw. The fire is visible through the teeth as it opens.
func _skull(_side: int) -> void:
	plate(Vector3(0, .065, .034), Vector3(.745, .51, .71), TAR, Vector3.ZERO, 1.2)
	plate(Vector3(0, .191, -.149), Vector3(.57, .32, .64), PAINT, Vector3(-.35, 0, 0))
	plate(Vector3(0, .025, -.454), Vector3(.38, .242, .48), STEEL, Vector3(-.45, 0, 0))
	plate(Vector3(0, -.122, -.631), Vector3(.339, .116, .181), TAR)
	plate(Vector3(0, -.146, -.316), Vector3(.45, .234, .226), FIRE)
	eye(Vector3(0, .213, -.478), .086, FIRE)
	for x in [-1., 1.]:
		tusk(Vector3(.25 * x, .15, 0), Vector3(.51 * x, .36, .01), Vector3(.625 * x, .84, .51), .153)
		var tilt := Vector3(0, -.47 * x, .39 * x)
		plate(Vector3(.236 * x, .05, -.413), Vector3(.315, .062, .124), CORE, tilt)
		plate(Vector3(.268 * x, .14, -.387), Vector3(.42, .092, .171), BRASS, tilt)
		plate(Vector3(.268 * x, .202, -.359), Vector3(.43, .104, .2), PAINT, tilt)
		plate(Vector3(.348 * x, -.11, -.187), Vector3(.18, .336, .493), STEEL, Vector3(-.21, 0, .18 * x))
		for j in 3:
			var p := Vector3(.36 * x, .1 - .104 * j, -.325)
			crest(
				p,
				p + Vector3(.202 * x, .03, .17),
				p + Vector3(.253 * x, .2, .534),
				.073,
				.118,
				PAINT if j == 0 else STEEL
			)
			var vent := Vector3((.189 - j * .009) * x, .043 - j * .045, -.596)
			rod(vent, vent + Vector3(.101 * x, -.033, .176), .017, .02, BRASS)
		plate(Vector3(.093 * x, -.102, -.714), Vector3(.086, .052, .024), STEEL, tilt)
		crest(
			Vector3(.29 * x, -.055, -.395),
			Vector3(.297 * x, -.47, -.52),
			Vector3(.209 * x, -.564, -.696),
			.074,
			.076,
			BONE
		)
		for i in 4:
			var tooth := Vector3(x * (.027 + i * .053), -.15, -.675 + .03 * i)
			rod(tooth, tooth + Vector3(.005 * x, -.116 - i * .009, -.028), .033, .002, BONE)


func _jaw(_side: int) -> void:
	plate(Vector3(0, -.137, -.267), Vector3(.45, .145, .61), STEEL, Vector3(.15, 0, 0))
	plate(Vector3(0, -.234, -.298), Vector3(.39, .069, .431), PAINT, Vector3(.15, 0, 0))
	for x in [-1., 1.]:
		var hinge := Vector3(.242 * x, .009, 0)
		rod(hinge, hinge + Vector3(.188 * x, 0, 0), .115, .109, BRASS, 12)
		rod(hinge + Vector3(.188 * x, 0, 0), hinge + Vector3(.204 * x, 0, 0), .069, .048, TAR, 8)
		rod(hinge, Vector3(.162 * x, -.136, -.391), .083, .072, STEEL)
		for i in 3:
			var tooth := Vector3(x * (.052 + i * .055), -.131, -.519 + .027 * i)
			rod(tooth, tooth + Vector3(.014 * x, .119, -.014), .033, .002, BONE)


func _crown(_side: int) -> void:
	plate(Vector3.ZERO, Vector3(0.742, 0.848, 0.78), TAR, Vector3.ZERO, 1.2)
	plate(Vector3(0, 0.22, -0.035), Vector3(0.944, 0.466, 0.883), STEEL, Vector3(-0.14, 0, 0), 0.79)
	plate(Vector3(0, 0.116, -0.257), Vector3(0.28, 0.756, 0.555), BRASS, Vector3(-0.28, 0, 0), 0.91)
	plate(Vector3(0, -0.228, -0.406), Vector3(0.425, 0.53, 0.314), TAR, Vector3(-0.18, 0, 0), 1.32)
	for i in range(-2, 3):
		plate(
			Vector3(0.069 * i, -0.296, -0.556),
			Vector3(0.033, 0.27 - absf(i) * 0.059, 0.06),
			FIRE,
			Vector3(-0.18, 0, 0)
		)
	for s in [-1, 1]:
		tusk(
			Vector3(0.367 * s, 0.17, 0), Vector3(0.642 * s, 0.299, -0.14), Vector3(0.598 * s, 0.914, -0.239), 0.178
		)
		plate(Vector3(0.234 * s, 0.026, -0.39), Vector3(0.466, 0.075, 0.157), CORE, Vector3(0, -s * 0.39, s * 0.26))
		plate(Vector3(0.253 * s, 0.142, -0.403), Vector3(0.5, 0.127, 0.178), PAINT, Vector3(0, -s * 0.39, s * 0.27))
		plate(Vector3(0.35 * s, -0.183, -0.246), Vector3(0.24, 0.48, 0.409), STEEL, Vector3(0.32, 0, s * -0.32))
		rod(Vector3(0.32 * s, -0.271, -0.348), Vector3(0.174 * s, -0.035, -0.612), 0.109, 0.006, BONE)

		for j in 3:
			var root := Vector3(s * (.104 + j * .102), .356 - .064 * j, -.411 + .087 * j)
			crest(
				root,
				root + Vector3(.154 * s, .34, .34),
				root + Vector3(.225 * s, .366, .912),
				.103,
				.118,
				BRASS if j == 0 else STEEL
			)
			var gill := Vector3(.266 * s, -.152 - j * .087, -.493)
			rod(gill, gill + Vector3(.154 * s, .072, .061), .025, .018, BRASS)
	eye(Vector3(0, 0.253, -0.538), 0.112, FIRE)


func _claw(side: int) -> void:
	plate(Vector3(0, -0.064, 0), Vector3(0.378, 0.546, 0.529), PAINT, Vector3(-0.35, 0, 0), 1.33)

	for j in 3:
		var p := Vector3(0, .128 - .093 * j, -.23)
		plate(p, Vector3(.433 - .04 * j, .091, .227), STEEL, Vector3(-.4, 0, 0))
		plate(p - Vector3(0, .026, .106), Vector3(.201, .027, .049), BRASS)
	crest(Vector3(0, .094, 0), Vector3(0, .35, -.033), Vector3(0, .44, .439), .109, .128, STEEL)
	rod(Vector3.ZERO, Vector3(0, -0.497, side * 0.16), 0.145, 0.093, TAR)
	rod(Vector3(0, -0.49, side * 0.16), Vector3(0, -0.831, 0), 0.088, 0.105, EDGE)
	plate(Vector3(0, -0.6, side * 0.11), Vector3(0.26, 0.32, 0.26), STEEL, Vector3(0.4 * side, 0, 0), 1.22)
	plate(Vector3(0, -0.77, side * 0.027), Vector3(0.235, 0.07, 0.23), FIRE)
	plate(Vector3(0, -0.897, -0.075), Vector3(0.29, 0.19, 0.37), TAR)
	for i in [-1, 0, 1]:
		var p := Vector3(i * .088, -.829, -.146)
		rod(p, p + Vector3(0, -.028, -.122), .062, .051, BRASS)
		crest(
			p + Vector3(0, -.02, -.101),
			p + Vector3(0, -.044, -.209),
			p + Vector3(i * .03, -.16, -.283),
			.049,
			.054,
			BONE
		)


func _orb(_side: int) -> void:
	plate(Vector3.ZERO, Vector3(1.16, 1.19, 1.13), GLASS, Vector3.ZERO, 1.2)
	eye(Vector3(0, 0.04, -0.5), 0.5, ICE)
	rod(Vector3(0, 0.04, -0.737), Vector3(0, 0.04, -0.81), 0.169, 0.145, TAR, 10)
	plate(Vector3(0, 0.04, -0.82), Vector3(0.053, 0.208, 0.026), FIRE)
	for i in 12:
		var angle := TAU / 12 * i
		var d := Vector3(cos(angle), sin(angle), 0)
		plate(d * 0.58 + Vector3(0, 0, -0.39), Vector3(0.3, 0.32, 0.54), STEEL, Vector3(0, 0, angle - PI / 2), 1.2)
		plate(d * 0.594 + Vector3(0, 0, -0.655), Vector3(0.038, 0.11, 0.045), ICE, Vector3(0, 0, angle - PI / 2))
		plate(
			d * 0.72 + Vector3(0, 0, 0.048),
			Vector3(0.264, 0.29, 0.62),
			BONE if i % 3 == 0 else GLASS,
			Vector3(0, 0, angle - PI / 2)
		)

		# Crown petals sweep outwards, accenting the rotating ring behind.
		var d2 := d.rotated(Vector3.BACK, .22)
		crest(
			d * .614 - Vector3.BACK * .32,
			d * .884,
			d2 * .996 + Vector3.BACK * .35,
			.09,
			.133,
			BRASS if i % 3 == 0 else STEEL
		)
	rod(Vector3(0, -.41, 0), Vector3(0, -1.08, .15), .282, .01, STEEL)
	for s in [-1, 1]:
		crest(
			Vector3(.22 * s, -.48, 0), Vector3(.51 * s, -1.04, .03), Vector3(.24 * s, -1.38, .19), .085, .109, ICE
		)


func _wing(s: int) -> void:
	for i in 4:
		var tip := Vector3(s * (1.12 - i * .118), 1.442 - i * .615, .572)
		var base := Vector3(0, .289 - i * .198, .08)
		var arc := base.lerp(tip, .5) + Vector3(.178 * s, -.332, -.131)
		crest(base, arc, tip, .137, .212, GLASS)
		var inset := Vector3.FORWARD * .143
		crest(base + inset, arc + inset, tip, .042, .047, ICE)
		crest(
			base.lerp(arc, .71),
			arc + Vector3(0, .206, .103),
			tip - Vector3(.171 * s, .049, -.228),
			.112,
			.092,
			EDGE
		)
	plate(Vector3.ZERO, Vector3(.37, 1., .57), TAR, Vector3(0, 0, -s * .33))
	for i in 4:
		plate(
			Vector3(s * (.075 - .055 * i), .23 - i * .154, -.29),
			Vector3(.092, .125, .055),
			ICE,
			Vector3(0, 0, -s * .33)
		)


func _halo(_side: int) -> void:
	for i in 16:
		var angle := TAU * i / 16
		var d := Vector3(cos(angle), sin(angle), 0)
		plate(d * 1.07, Vector3(0.411, 0.058, 0.08), ICE, Vector3(0, 0, angle - PI / 2))
		if i % 2 == 0:
			plate(d * 1.07, Vector3(0.13, 0.32, 0.185), BRASS, Vector3(0, 0, angle - PI / 2), 0.59)


func _titan(_side: int) -> void:
	plate(Vector3(0, -0.19, 0), Vector3(1.32, 1.67, 0.93), TAR, Vector3.ZERO, 1.46)
	plate(Vector3(0, -0.71, 0), Vector3(1.47, 0.315, 1.06), STEEL)
	plate(Vector3(0, 0.26, 0), Vector3(1.74, 0.82, 1.17), PAINT, Vector3.ZERO, 1.13)
	eye(Vector3(0, 0, -0.59), 0.364, FIRE)
	for j in 12:
		var theta := TAU * j / 12
		var radius := Vector3(cos(theta), sin(theta), 0)
		var socket := radius * .405 + Vector3(0, 0, -.643)
		plate(socket, Vector3(.133, .105, .156), STEEL, Vector3(0, 0, theta + .266))
		rod(socket, socket + Vector3.FORWARD * .091, .042, .025, BRASS, 6)
	for i in 4:
		plate(
			Vector3(0, -0.3 - i * 0.17, -0.471),
			Vector3(0.69 - i * 0.066, 0.193, 0.31),
			STEEL,
			Vector3(-0.228, 0, 0)
		)
		plate(Vector3(0, -0.33 - i * 0.17, -0.617), Vector3(0.24, 0.043, 0.04), FIRE)
	for s in [-1, 1]:
		for i in 4:
			plate(
				Vector3(s * (0.52 + i * 0.042), i * 0.2 - 0.25, -0.46),
				Vector3(0.52, 0.26, 0.322),
				BRASS if i == 3 else STEEL,
				Vector3(-0.26, 0, s * 0.36)
			)
			plate(
				Vector3(s * (0.47 + i * 0.042), i * 0.2 - 0.197, -0.618),
				Vector3(0.26, 0.046, 0.054),
				CORE,
				Vector3(0, 0, s * 0.36)
			)
		for j in 3:
			var mantle := Vector3(.453 * s, -.564 - j * .152, -.288)
			plate(mantle, Vector3(.486, .173, .411), PAINT if j == 0 else TAR, Vector3(.062, -.268 * s, .3 * s))
			crest(
				Vector3(.315 * s, .282, .32),
				Vector3(.571 * s, .737, .811),
				Vector3(s * (.482 + .175 * j), 1.293 - j * .155, 1.06 - j * .134),
				.128,
				.193,
				STEEL
			)
		rod(Vector3(s * 0.64, 0, 0.5), Vector3(s * 0.74, 1.06, 0.57), 0.206, 0.17, TAR)
		rod(Vector3(s * 0.74, 1.06, 0.57), Vector3(s * 0.74, 1.13, 0.57), 0.169, 0.155, FIRE)


# Shingled pauldrons have a low scalloped outer lip and a raised inner
# arch. A continuous bronze welt follows the profile of each layer.
func _mantle(s: int, layer: int) -> void:
	var n := 16
	var rows: Array[PackedVector3Array] = []
	var y := .35 - layer * .207
	var radius := .515 + layer * .024
	for q in [Vector2(.97, -.19), Vector2(1., -.14), Vector2(.92, -.074), Vector2(.64, .124), Vector2(.28, .18)]:
		var row := PackedVector3Array()
		for i in n:
			var theta := TAU * i / n
			var rib := 1.02 if i % 2 == 0 else .96
			var x: float = radius * q.x * cos(theta) * rib
			var z: float = radius * q.x * sin(theta) * 1.22 * rib
			var lip: float = (.5 + .5 * cos(6. * theta)) * .065 * q.x
			row.append(Vector3(x + layer * .047 * s, y + q.y - lip - s * x * .21, z))
		if not rows.is_empty():
			var color := PAINT if layer == 0 else STEEL
			if rows.size() == 1:
				color = BRASS
			elif rows.size() == 2:
				color = TAR
			surface.set_uv(Vector2.RIGHT if rows.size() == 1 else Vector2.ZERO)
			_join(rows[-1], row, color)
		rows.append(row)
	_caps(rows[0], rows[-1], STEEL)


func _fist(s: int) -> void:
	plate(Vector3(0, -.415, .146), Vector3(.594, .876, .538), TAR, Vector3(-.19, 0, 0))
	rod(Vector3(0, -.195, 0), Vector3(0, .306, 0), .479, .422, STEEL, 12)
	for j in 3:
		_mantle(s, j)
		var root := Vector3(s * (.085 + j * .091), .35 - j * .081, -.273 + j * .312)
		crest(
			root,
			root + Vector3(s * .296, .327, .04),
			root + Vector3(s * (.692 - .124 * j), .539 - .024 * j, .36),
			.152,
			.145,
			BRASS
		)
		var mark := Vector3(s * (.023 + j * .089), .174, -.585 + j * .039)
		rod(mark, mark + Vector3(.111 * s, .173, .099), .027, .016, FIRE)
	# Braced forearm, interleaved glowing links and inset elbow pivots.
	var tilt := Vector3(.62, 0, 0)
	plate(Vector3(0, -1.03, -.105), Vector3(.72, .88, .78), STEEL, tilt, 1.13)
	var elbow := Vector3(s * .30, -.794, .074)
	var outer := Vector3.RIGHT * s
	rod(elbow, elbow + outer * .167, .303, .249, TAR, 14)
	band(elbow + outer * .157, outer, .239, .149, .074, BRASS, 14)
	for i in 3:
		var p := Vector3(0, -.856 - i * .178, -.063 - i * .115)
		plate(p, Vector3(.817, .12, .831), FIRE if i == 1 else TAR, tilt)
		plate(p + Vector3(0, .193, -.342), Vector3(.615, .145, .215), PAINT, tilt)
	plate(Vector3(0, -1.46, -.465), Vector3(.618, .56, .683), TAR, tilt)
	for i in 4:
		var p := Vector3(i * .145 - .217, -1.37, -.775)
		plate(p, Vector3(.143, .225, .215), STEEL, tilt)
		rod(p, p + Vector3(0, -.204, -.116), .074, .066, BRASS)
		crest(
			p + Vector3(0, -.178, -.105),
			p + Vector3(0, -.318, -.186),
			p + Vector3(0, -.481, -.076),
			.063,
			.064,
			BONE
		)
	crest(
		Vector3(-.237 * s, -1.34, -.584),
		Vector3(-.449 * s, -1.51, -.574),
		Vector3(-.342 * s, -1.762, -.793),
		.115,
		.086,
		BRASS
	)


func _boot(s: int) -> void:
	plate(Vector3(0, -.32, 0), Vector3(.674, .781, .67), TAR, Vector3(.29, 0, 0))
	plate(Vector3(s * .116, -.26, 0), Vector3(.65, .516, .81), PAINT, Vector3(.29, 0, s * .22))
	plate(Vector3(0, -.951, 0), Vector3(.638, .89, .73), STEEL, Vector3(-.211, 0, 0), 1.22)
	plate(Vector3(0, -.68, -.27), Vector3(.62, .524, .41), BRASS, Vector3(-.21, 0, 0))
	plate(Vector3(0, -.677, -.476), Vector3(.36, .064, .049), CORE)
	for sign_x in [-1., 1.]:
		var horn := Vector3(.181 * sign_x, -.635, -.43)
		crest(
			horn,
			horn + Vector3(.151 * sign_x, .223, -.114),
			horn + Vector3(.161 * sign_x, .412, .017),
			.107,
			.118,
			STEEL
		)
		for i in 3:
			plate(
				Vector3(.146 * sign_x, -.83 - i * .134, -.394 + i * .043),
				Vector3(.371, .142, .197),
				TAR if i == 0 else STEEL,
				Vector3(-.24, 0, .294 * sign_x)
			)
	plate(Vector3(0, -1.376, -.139), Vector3(.749, .372, 1.086), TAR)
	plate(Vector3(0, -1.292, -.385), Vector3(.667, .188, .614), PAINT, Vector3(-.17, 0, 0))
	for i in 3:
		var p := Vector3(.183 * (i - 1), -1.39, -.621)
		plate(p, Vector3(.169, .227, .205), STEEL, Vector3(-.197, 0, 0))
		rod(p, p + Vector3(.028 * (i - 1), -.138, -.237), .091, .013, BRASS)
