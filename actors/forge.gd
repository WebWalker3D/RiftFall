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
const TAR := Color(0.024, 0.028, 0.041, 0)
const STEEL := Color(0.123, 0.151, 0.181, 0)
const EDGE := Color(0.41, 0.43, 0.45, 0)
const PAINT := Color(0.48, 0.042, 0.019, 0)
const BRASS := Color(0.51, 0.24, 0.074, 0)
const BONE := Color(0.78, 0.62, 0.40, 0)
const GLASS := Color(0.016, 0.104, 0.13, 0)
const FIRE := Color(1, 0.035, 0.002, 1)
const CORE := Color(1, 0.32, 0.028, 1)
const ICE := Color(0.008, 0.75, 1.0, 1)

static var library := {}
static var shader: ShaderMaterial
var surface: SurfaceTool


func part(key: String, side: int = 0) -> MeshInstance3D:
	var id := key + str(side)
	var result := MeshInstance3D.new()
	if not library.has(id):
		if not shader:
			shader = ShaderMaterial.new()
			shader.shader = IRON
		surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(shader)
		call("_" + key, side)
		surface.index()
		library[id] = surface.commit()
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
	var rim := color.lerp(EDGE, 0.12) if color.a < 0.5 else color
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
			_join(rows[j - 1], row, color if j == 2 else rim)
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


func eye(p: Vector3, r: float, c: Color) -> void:
	for i in 4:
		var d := r * (1.0 - i * 0.225)
		var z := p.z - r * 0.11 * i
		rod(Vector3(p.x, p.y, z), Vector3(p.x, p.y, z - r * 0.13), d, d * 0.88, [BRASS, TAR, c, CORE][i], 12)


func tusk(a: Vector3, b: Vector3, tip: Vector3, r: float) -> void:
	rod(a, b, r, r * 0.64, BRASS)
	rod(a.lerp(b, 0.21), a.lerp(b, 0.33), r, r * 0.98, FIRE)
	rod(b, tip, r * 0.66, 0.004, BONE)


func _wolf(_side: int) -> void:
	plate(Vector3(0, 0.04, 0), Vector3(0.68, 0.69, 1.48), TAR, Vector3(0.16, 0, 0), 1.2)
	for i in 5:
		var z := i * 0.24 - 0.42
		var y := 0.34 - i * 0.039
		plate(Vector3(0, y, z), Vector3(0.7 - i * 0.06, 0.32, 0.39), PAINT, Vector3(-0.34, 0, 0))
		rod(Vector3(0, y + 0.1, z), Vector3(0, y + 0.43, z + 0.29), 0.105, 0.009, STEEL)
		for s in [-1, 1]:
			plate(
				Vector3(s * (0.379 - i * 0.009), y - 0.2, z),
				Vector3(0.06, 0.29, 0.103),
				FIRE,
				Vector3(-0.52, 0, 0)
			)
	rod(Vector3(0, 0.02, 0.54), Vector3(0, 0.17, 1.18), 0.16, 0.07, STEEL)
	rod(Vector3(0, 0.17, 1.18), Vector3(0, 0.62, 1.5), 0.08, 0.003, FIRE)


func _skull(_side: int) -> void:
	plate(Vector3.ZERO, Vector3(0.74, 0.6, 0.71), TAR, Vector3.ZERO, 1.2)
	plate(Vector3(0, 0.19, -0.16), Vector3(0.57, 0.31, 0.63), PAINT, Vector3(-0.35, 0, 0))
	plate(Vector3(0, -0.045, -0.383), Vector3(0.33, 0.24, 0.36), STEEL, Vector3(-0.45, 0, 0))
	plate(Vector3(0, -0.205, -0.357), Vector3(0.47, 0.1, 0.3), FIRE)
	plate(Vector3(0, -0.322, -0.26), Vector3(0.48, 0.14, 0.53), STEEL, Vector3(0.16, 0, 0))
	eye(Vector3(0, 0.19, -0.495), 0.092, FIRE)
	for s in [-1, 1]:
		var x := float(s)
		tusk(Vector3(0.27 * x, 0.15, 0), Vector3(0.51 * x, 0.36, 0.01), Vector3(0.63 * x, 0.67, 0.36), 0.15)
		plate(
			Vector3(0.23 * x, 0.048, -0.37), Vector3(0.32, 0.082, 0.125), CORE, Vector3(0, -0.37 * x, 0.32 * x)
		)
		plate(
			Vector3(0.26 * x, 0.143, -0.321), Vector3(0.40, 0.105, 0.22), BONE, Vector3(0, -0.43 * x, 0.37 * x)
		)
		plate(Vector3(0.33 * x, -0.116, -0.18), Vector3(0.18, 0.31, 0.46), PAINT, Vector3(-0.21, 0, 0.18 * x))
		rod(Vector3(0.32 * x, -0.1, -0.319), Vector3(0.28 * x, -0.50, -0.525), 0.072, 0.007, BONE)
		for i in 3:
			rod(
				Vector3(x * (0.044 + i * 0.07), -0.15, -0.53),
				Vector3(x * (0.044 + i * 0.07), -0.25, -0.54),
				0.036,
				0.003,
				BONE
			)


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
			Vector3(0.367 * s, 0.17, 0),
			Vector3(0.642 * s, 0.299, -0.14),
			Vector3(0.598 * s, 0.914, -0.239),
			0.178
		)
		plate(
			Vector3(0.234 * s, 0.026, -0.39),
			Vector3(0.466, 0.075, 0.157),
			CORE,
			Vector3(0, -s * 0.39, s * 0.26)
		)
		plate(
			Vector3(0.253 * s, 0.142, -0.403),
			Vector3(0.5, 0.127, 0.178),
			PAINT,
			Vector3(0, -s * 0.39, s * 0.27)
		)
		plate(Vector3(0.35 * s, -0.183, -0.246), Vector3(0.24, 0.48, 0.409), STEEL, Vector3(0.32, 0, s * -0.32))
		rod(Vector3(0.32 * s, -0.271, -0.348), Vector3(0.174 * s, -0.035, -0.612), 0.109, 0.006, BONE)
		rod(Vector3(0.19 * s, 0.298, -0.06), Vector3(0.251 * s, 0.659, 0.034), 0.103, 0.003, BRASS)
	eye(Vector3(0, 0.253, -0.538), 0.112, FIRE)


func _claw(side: int) -> void:
	plate(Vector3(0, -0.064, 0), Vector3(0.378, 0.546, 0.529), PAINT, Vector3(-0.35, 0, 0), 1.33)
	rod(Vector3(0, 0.094, 0), Vector3(side * 0.238, 0.41, 0.29), 0.128, 0.006, BRASS)
	rod(Vector3.ZERO, Vector3(0, -0.497, side * 0.16), 0.145, 0.093, TAR)
	rod(Vector3(0, -0.49, side * 0.16), Vector3(0, -0.831, 0), 0.088, 0.105, EDGE)
	plate(Vector3(0, -0.6, side * 0.11), Vector3(0.26, 0.32, 0.26), STEEL, Vector3(0.4 * side, 0, 0), 1.22)
	plate(Vector3(0, -0.77, side * 0.027), Vector3(0.235, 0.07, 0.23), FIRE)
	plate(Vector3(0, -0.897, -0.075), Vector3(0.29, 0.19, 0.37), TAR)
	for i in [-1, 0, 1]:
		rod(Vector3(i * 0.083, -0.864, -0.13), Vector3(i * 0.099, -0.989, -0.387), 0.059, 0.007, BONE)


func _orb(_side: int) -> void:
	plate(Vector3.ZERO, Vector3(1.16, 1.19, 1.13), GLASS, Vector3.ZERO, 1.2)
	eye(Vector3(0, 0.04, -0.5), 0.5, ICE)
	rod(Vector3(0, 0.04, -0.737), Vector3(0, 0.04, -0.81), 0.169, 0.145, TAR, 10)
	plate(Vector3(0, 0.04, -0.82), Vector3(0.053, 0.208, 0.026), FIRE)
	for i in 12:
		var angle := TAU / 12 * i
		var d := Vector3(cos(angle), sin(angle), 0)
		plate(
			d * 0.58 + Vector3(0, 0, -0.39), Vector3(0.3, 0.32, 0.54), STEEL, Vector3(0, 0, angle - PI / 2), 1.2
		)
		plate(
			d * 0.594 + Vector3(0, 0, -0.655), Vector3(0.038, 0.11, 0.045), ICE, Vector3(0, 0, angle - PI / 2)
		)
		plate(
			d * 0.72 + Vector3(0, 0, 0.048),
			Vector3(0.264, 0.29, 0.62),
			BONE if i % 3 == 0 else GLASS,
			Vector3(0, 0, angle - PI / 2)
		)
	rod(Vector3(0, -0.41, 0), Vector3(0, -1.08, 0.15), 0.282, 0.01, STEEL)
	for s in [-1, 1]:
		rod(Vector3(0.22 * s, -0.48, 0), Vector3(0.31 * s, -1.34, 0.11), 0.13, 0.008, ICE)


func _wing(s: int) -> void:
	for i in 3:
		var end := Vector3(s * (1.02 - i * 0.13), 1.27 - i * 0.81, 0.43)
		var base := Vector3(0, 0.23 - i * 0.23, 0.08)
		rod(base, end, 0.158, 0.015, GLASS)
		rod(base.lerp(end, 0.15) - Vector3(0, 0, 0.11), end - Vector3(0, 0, 0.04), 0.056, 0.005, ICE)
		rod(base.lerp(end, 0.53), end + Vector3(0, 0.15, 0.22), 0.107, 0.009, EDGE)
	plate(Vector3.ZERO, Vector3(0.37, 1.0, 0.57), TAR, Vector3(0, 0, -s * 0.33))
	plate(Vector3(s * 0.025, 0, -0.29), Vector3(0.15, 0.54, 0.055), ICE, Vector3(0, 0, -s * 0.33))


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
		rod(Vector3(s * 0.64, 0, 0.5), Vector3(s * 0.74, 1.06, 0.57), 0.206, 0.17, TAR)
		rod(Vector3(s * 0.74, 1.06, 0.57), Vector3(s * 0.74, 1.13, 0.57), 0.169, 0.155, FIRE)


func _fist(s: int) -> void:
	plate(Vector3(0, -0.415, 0.146), Vector3(0.594, 0.876, 0.538), TAR, Vector3(-0.19, 0, 0))
	plate(Vector3.ZERO, Vector3(0.91, 0.856, 1.11), PAINT, Vector3(0, 0, s * 0.33), 1.13)
	plate(Vector3(0, -0.183, 0), Vector3(1.016, 0.16, 1.22), BRASS, Vector3(0, 0, s * 0.33))
	for i in 3:
		rod(
			Vector3(0.12 * s, 0.24, i * 0.295 - 0.28),
			Vector3(s * (0.42 + 0.07 * i), 0.79 - i * 0.074, i * 0.422 - 0.25),
			0.128,
			0.01,
			BONE
		)
		plate(
			Vector3(s * (0.18 - i * 0.15), 0.06, -0.535),
			Vector3(0.061, 0.259, 0.075),
			FIRE,
			Vector3(0, 0, -0.38 * s)
		)
	plate(Vector3(0, -1.03, -0.105), Vector3(0.72, 0.88, 0.78), STEEL, Vector3(0.62, 0, 0), 1.13)
	for i in 3:
		plate(
			Vector3(0, -0.856 - i * 0.178, -0.063 - i * 0.115),
			Vector3(0.817, 0.12, 0.831),
			FIRE if i == 1 else TAR,
			Vector3(0.62, 0, 0)
		)
	plate(Vector3(0, -1.46, -0.465), Vector3(0.618, 0.56, 0.683), TAR, Vector3(0.62, 0, 0))
	for i in 4:
		rod(
			Vector3(i * 0.141 - 0.21, -1.31, -0.719),
			Vector3(i * 0.141 - 0.21, -1.76, -0.94),
			0.096,
			0.006,
			BRASS
		)


func _boot(s: int) -> void:
	plate(Vector3(0, -0.32, 0), Vector3(0.674, 0.781, 0.67), TAR, Vector3(0.29, 0, 0))
	plate(Vector3(s * 0.116, -0.26, 0), Vector3(0.65, 0.516, 0.81), PAINT, Vector3(0.29, 0, s * 0.22))
	plate(Vector3(0, -0.951, 0), Vector3(0.638, 0.89, 0.73), STEEL, Vector3(-0.211, 0, 0), 1.22)
	plate(Vector3(0, -0.68, -0.27), Vector3(0.62, 0.524, 0.41), BRASS, Vector3(-0.21, 0, 0))
	plate(Vector3(0, -0.72, -0.476), Vector3(0.321, 0.077, 0.049), CORE)
	plate(Vector3(0, -1.376, -0.139), Vector3(0.749, 0.372, 1.086), TAR)
