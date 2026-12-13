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
const LACQUER := Color("dc0920")
const REVERSE := Color("ecffff")
const GLASS := Color("122333")
const TAIL := Color("ff371a")
const ICE := Color("57efff")
const LAMP := Color("b2eeff")
const AMBER := Color("ff580c")
const BRASS := Color("c48041")
var mat := ShaderMaterial.new()
var cache := {}
var tool := SurfaceTool.new()

var coupe := false


func _init() -> void:
	mat.shader = preload("res://traffic/bodywork.gdshader")


func _start() -> void:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(mat)


func _end(key: String) -> ArrayMesh:
	tool.index()
	var mesh := tool.commit()
	cache[key] = mesh
	return mesh


# Attach a second index buffer so Godot chooses road-distance detail from
# projected size, without duplicate nodes or distance checks in physics.
func _vehicle_mesh(key: String) -> ArrayMesh:
	tool.index()
	var arrays := tool.commit_to_arrays()
	_start()
	if key == "wheel":
		_lathe(
			[Vector2(0., -.151), Vector2(.377, -.151), Vector2(.377, .164), Vector2(0., .164)],
			RUBBER,
			.65,
			14
		)
		_lathe([Vector2(.283, .17), Vector2(.196, .17)], FRAME, .29, 12)
		_lathe([Vector2(.112, .175), Vector2(0., .175)], BRASS, .25, 8)
	else:
		_distant_body(key == "bastion")
	tool.index()
	var far := tool.commit_to_arrays()
	var offset: int = arrays[Mesh.ARRAY_VERTEX].size()
	for slot in Mesh.ARRAY_INDEX:
		if arrays[slot] != null:
			var values = arrays[slot]
			values.append_array(far[slot])
			arrays[slot] = values
	var indices: PackedInt32Array = far[Mesh.ARRAY_INDEX]
	for i in indices.size():
		indices[i] += offset
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {0.068: indices})
	mesh.surface_set_material(0, mat)
	cache[key] = mesh
	return mesh


func _distant_body(tall: bool) -> void:
	var h := .219 if tall else 0.
	_loft(
		[
			_section(-2.292, .928, .184, .66 + h),
			_section(-1.48, 1.071, .16, .931 + h),
			_section(.038, 1.01, .189, .912 + h),
			_section(1.48, 1.082, .157, 1.034 + h),
			_section(2.26, .979, .216, .952 + h)
		],
		LACQUER
	)
	var width := .933 if tall else .859
	_loft(
		[
			_section(-1.2, width, .81 + h, .87 + h, .062, .019),
			_section(-.145 - h * 1.68, width, .842 + h, 1.39 + h * 1.91, .154, .075),
			_section(.591, width, .849 + h, 1.4 + h * 1.76, .142, .09),
			_section(1.74, width, .929 + h, 1.032 + h * 2.81, .051, .041)
		],
		GLASS
	)
	if tall:
		_loft([_section(.304, .952, 1.091, 1.851), _section(2.19, .97, 1.079, 1.761)], LACQUER)
		_box(Vector3(0, 1.414, 2.204), Vector3(1.56, .438, .057), GLASS)
		_box(Vector3(0, 1.843, -.427), Vector3(1.478, .074, .164), LAMP, 2.)
	else:
		_box(Vector3(0, 1.212, 2.122), Vector3(2.191, .064, .299), CARBON)
		for i in 3:
			_box(Vector3(0, 1.344 - i * .092, .88 + i * .287), Vector3(1.371, .065, .163), CARBON)
	_box(Vector3(0, 1.388 + h * 1.91, .176), Vector3(1.47, .071, .722), LACQUER)
	_box(Vector3(0, .744 + h, 2.254), Vector3(1.819, .227, .08), RUBBER)
	_box(Vector3(0, .824 + h, 2.301), Vector3(1.77, .024, .021), TAIL, 3.4)
	_box(Vector3(0, .371, 2.274), Vector3(1.821, .304, .063), CARBON)
	_box(Vector3(0, .449, -2.3), Vector3(1.643, .24, .054), CARBON)
	for s in [-1., 1.]:
		_box(Vector3(s * .632, .74 + h, 2.303), Vector3(.489, .067, .038), TAIL, 2.1)
		_box(Vector3(s * .652, .637 + h, -2.345), Vector3(.472, .062, .036), LAMP, 5.)
		_box(Vector3(s * 1.089, .228, 0), Vector3(.048, .038, 1.88), ICE, 2.)
		_box(Vector3(s * 1.021, 1.003 + h, -.61), Vector3(.393, .101, .172), CARBON)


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
	var kind := 0
	if color == LACQUER:
		kind = 1
		rough = minf(rough, .22)
	elif color == GLASS:
		kind = 2
		rough = .125
	elif color == RUBBER:
		kind = 3 if rough > .6 else 0
		rough = .684
	elif color == TAIL:
		kind = 4
	elif color == REVERSE:
		kind = 5
	tool.set_uv(Vector2(rough, glow))
	tool.set_uv2(Vector2(kind, 1. if coupe else 0.))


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
		for i in 12:
			var a := i * TAU / 12
			ring.append(center + Vector3(cos(a) * radius, sin(a) * radius, half * side))
		rings.append(ring)
	_loft(rings, col, glow, rough)


# A rail can sweep out in all three dimensions. Its cross-section stays
# perpendicular to the endpoints, including on steep pillars and fins.
func _rail(a: Vector3, b: Vector3, w: float, h: float, col: Color, glow := 0.) -> void:
	var z := (b - a).normalized()
	var up := Vector3.UP if abs(z.y) < .99 else Vector3.BACK
	var x := up.cross(z).normalized() * (w * .5)
	var y := z.cross(x.normalized()) * (h * .5)
	_loft(
		[
			[a - x - y, a + x - y, a + x + y, a - x + y],
			[b - x - y, b + x - y, b + x + y, b - x + y],
		],
		col,
		glow
	)


# Sweep a profile of (radius, axial offset) around the axle. Only the outward
# rim needs detailing; both wheels on the left face outwards via a half-turn.
func _lathe(profile: Array, color: Color, roughness: float, count := 24) -> void:
	_paint(color, 0, roughness)
	var prev: Array = []
	for i in count + 1:
		var angle := TAU * i / count
		var ring: Array = []
		for point: Vector2 in profile:
			ring.append(Vector3(point.x * cos(angle), point.x * sin(angle), point.y))
		if i != 0:
			for j in range(1, profile.size()):
				_quad(prev[j - 1], prev[j], ring[j], ring[j - 1])
		prev = ring


func wheel() -> ArrayMesh:
	if cache.has("wheel"):
		return cache.wheel
	_start()
	_lathe(
		[
			Vector2(0, -.153),
			Vector2(.339, -.153),
			Vector2(.375, -.125),
			Vector2(.378, .118),
			Vector2(.367, .156),
			Vector2(.339, .174),
			Vector2(.311, .177),
			Vector2(.291, .167)
		],
		RUBBER,
		.65,
		32
	)
	_lathe([Vector2(.296, .166), Vector2(.286, .18), Vector2(.272, .18)], CHROME, .22)
	_lathe([Vector2(.273, .18), Vector2(.26, .164), Vector2(.26, .088), Vector2(0, .088)], CARBON, .41)
	_lathe([Vector2(.231, .089), Vector2(.222, .118), Vector2(.096, .118)], FRAME, .36)
	_lathe([Vector2(.084, .121), Vector2(.076, .184), Vector2(.056, .19)], BRASS, .26, 16)
	_lathe([Vector2(.057, .19), Vector2(0., .19)], CARBON, .4, 16)
	for i in 6:
		var a := i * TAU / 6
		var neck := Vector3(.05, 0, .147).rotated(Vector3.BACK, a)
		for s in [-1., 1.]:
			var edge := Vector3(.273, 0, .163).rotated(Vector3.BACK, a + .13 + s * .16)
			_rail(neck, edge, .031, .024, BRASS if s < 0 else CHROME)
		_box(Vector3(.046, 0, .191).rotated(Vector3.BACK, a), Vector3(.013, .013, .011), CHROME)
	_box(Vector3(0, 0, .194), Vector3(.038, .038, .007), AMBER, 1.8, Vector3(0, 0, PI / 4))
	return _vehicle_mesh("wheel")


# Smooth a curved cross section in both directions while retaining hard panel
# creases. Caps are independently shaded, which keeps the light bar surround flat.
func _surfaced(rings: Array, col: Color, rough: float) -> void:
	_paint(col, 0, rough)
	var width: int = rings[0].size()
	var normals := []
	for i in rings.size():
		var section: Array = rings[i]
		var normal := []
		for j in width:
			var u: Vector3 = section[(j + 1) % width] - section[j - 1]
			var v: Vector3 = rings[mini(rings.size() - 1, i + 1)][j] - rings[maxi(i - 1, 0)][j]
			normal.append(u.cross(v).normalized())
		normals.append(normal)
	for i in range(1, rings.size()):
		for j in width:
			var k := (j + 1) % width
			for corner: Vector2i in [
				Vector2i(i - 1, j),
				Vector2i(i, j),
				Vector2i(i, k),
				Vector2i(i - 1, j),
				Vector2i(i, k),
				Vector2i(i - 1, k)
			]:
				tool.set_normal(normals[corner.x][corner.y])
				tool.add_vertex(rings[corner.x][corner.y])
	for j in range(2, width):
		_tri(rings[0][0], rings[0][j - 1], rings[0][j])
		_tri(rings[-1][0], rings[-1][j], rings[-1][j - 1])


func _mirror(half: Array) -> Array:
	var result := half.duplicate()
	for i in range(half.size() - 1, -1, -1):
		var p: Vector3 = half[i]
		result.append(Vector3(-p.x, p.y, p.z))
	return result


func _shell(tall: bool, paint: Color, h: float) -> void:
	# The center tub stops short of the axles. Raise the bottom of the
	# outer shell to form an actual wheel opening, instead of covering the tires.
	_loft(
		[
			_section(-2.37, .93, .149, .26, .071, .046),
			_section(-2.14, 1.02, .13, .34),
			_section(-1.902, .746, .16, .58),
			_section(1.886, .746, .16, .58),
			_section(2.1, 1.009, .14, .48),
			_section(2.306, .931, .212, .45)
		],
		CARBON
	)
	var shell := []
	# Densely sample the wheel arcs, with fewer sections on the doors.
	var cuts := [-2.3, -2.19, -2.02]
	var arch_cuts := [-.45, -.436, -.39, -.32, -.21, -.07, 0., .07, .21, .32, .39, .436, .45]
	for offset in arch_cuts:
		cuts.append(-1.48 + offset)
	cuts.append_array([-.74, -.28, .17, .68, .89])
	for offset in arch_cuts:
		cuts.append(1.48 + offset)
	cuts.append_array([2.083, 2.25])
	for z: float in cuts:
		var d := absf(absf(z) - 1.48)
		var arch := 1.0 - smoothstep(.08, .77, d)
		var nose := 1.0 - smoothstep(-2.4, -1.49, z)
		var tail := smoothstep(1.72, 2.3, z)
		var back := smoothstep(-1., 1.4, z)
		var width := 1.008 + arch * .093 + back * .017 - nose * .092 - tail * .046
		var top := .891 + h + back * .103 - nose * .232 - tail * .04 + arch * .047
		var low := .217 + .083 * tail
		if d < .449:
			low = .39 + sqrt(.45 * .45 - d * d)
		var span := top - low
		var half := [
			Vector3(width - .204, low, z),
			Vector3(width - .067, low + span * .081, z),
			Vector3(width - .04, low + span * .36, z),
			Vector3(width - .022, low + span * .68, z),
			Vector3(width, low + span * .804, z),
			Vector3(width - .023, low + span * .913, z),
			Vector3(width - .094, top - .014, z),
			Vector3(width - .189, top, z),
			Vector3(width - .343, top - .022, z),
			Vector3(.15, top - .031, z),
		]
		shell.append(_mirror(half))
	_surfaced(shell, paint, .22)
	# Satin cladding follows the cutouts and peels away into the sills.
	for s in [-1., 1.]:
		for axle in [-1.48, 1.48]:
			var rings := []
			for i in 17:
				var angle := lerpf(-.31, PI + .31, i / 16.0)
				var radial := Vector3(0, sin(angle), cos(angle))
				var center := Vector3((1.119 if axle > 0 else 1.107) * s, .385, axle)
				var outer := center - Vector3(s * .013 * abs(cos(angle)), 0, 0)
				var inside := outer - Vector3(.114 * s, 0, 0)
				var lip := .51 if tall else .489
				rings.append(
					[
						inside + radial * .427,
						outer + radial * .427,
						outer + radial * .459,
						outer + radial * lip - Vector3(.027 * s, 0, 0),
						inside + radial * lip
					]
				)
			_loft(rings, CARBON if tall else paint)
		var sill := [
			_section(-1.104, .074, .16, .361, .03, .048),
			_section(.61, .065, .145, .262, .029, .032),
			_section(1.063, .087, .165, .405, .03, .052)
		]
		for ring in sill:
			for j in ring.size():
				ring[j].x += s * 1.01
		_loft(sill, CARBON)
		_rail(Vector3(1.089 * s, .228, -1.), Vector3(1.086 * s, .205, .89), .021, .021, ICE, 2.3)
		# Deep intake slots, flush handles, articulated mirrors with LED repeaters.
		_box(Vector3(1.024 * s, .57, .746), Vector3(.053, .376, .338), RUBBER, 0, Vector3(.43, 0, 0))
		for i in 4:
			_box(
				Vector3(1.057 * s, .45 + i * .073, .69 + i * .036),
				Vector3(.034, .022, .298),
				FRAME,
				0,
				Vector3(.19, 0, 0)
			)
		_box(Vector3(1.013 * s, .756 + h, .268), Vector3(.036, .05, .163), CARBON)
		_box(Vector3(1.035 * s, .769 + h, .269), Vector3(.007, .009, .105), CHROME)
		_rail(Vector3(.875 * s, .883 + h, -.629), Vector3(1.102 * s, 1.011 + h, -.606), .078, .053, CARBON)
		_box(Vector3(1.09 * s, 1.02 + h, -.611), Vector3(.248, .091, .148), paint, 0, Vector3(0, .23 * s, 0))
		_box(Vector3(1.103 * s, 1.02 + h, -.548), Vector3(.201, .072, .023), GLASS, 0, Vector3(0, .23 * s, 0))
		_box(
			Vector3(1.126 * s, 1.014 + h, -.70), Vector3(.137, .013, .02), AMBER, 2.7, Vector3(0, .23 * s, 0)
		)


func _cabin(tall: bool, paint: Color) -> void:
	var glass := []
	var roof := []
	# z, half width at belt, half width at roofline, belt and roof heights.
	var stations := (
		[
			[-1.32, .884, .79, .987, 1.08],
			[-1.04, .913, .81, 1.018, 1.386],
			[-.615, .93, .793, 1.032, 1.739],
			[-.47, .937, .802, 1.057, 1.787],
			[.17, .918, .803, 1.065, 1.795],
			[.49, .918, .803, 1.075, 1.789]
		]
		if tall
		else [
			[-1.214, .854, .78, .78, .862],
			[-.796, .87, .752, .808, 1.09],
			[-.265, .893, .699, .815, 1.334],
			[-.123, .898, .695, .831, 1.374],
			[.224, .901, .698, .857, 1.402],
			[.518, .907, .703, .878, 1.393],
			[.731, .899, .712, .889, 1.361],
			[1.112, .883, .726, .91, 1.235],
			[1.583, .829, .763, .934, 1.055],
			[1.781, .82, .77, .944, .982],
		]
	)
	for station in stations:
		var z: float = station[0]
		var w: float = station[1]
		var crown: float = station[2]
		var base: float = station[3]
		var top: float = station[4]
		glass.append(
			_mirror(
				[
					Vector3(w - .046, base, z),
					Vector3(w, base + .027, z),
					Vector3(crown + .037, top - .053, z),
					Vector3(crown, top - .022, z),
					Vector3(crown - .149, top - .008, z),
					Vector3(.132, top, z)
				]
			)
		)
		if (tall and z >= -.615) or (not tall and z >= -.265 and z <= .731):
			roof.append(
				_mirror(
					[
						Vector3(crown - .09, top - .024, z),
						Vector3(crown + .063, top - .063, z),
						Vector3(crown + .071, top - .018, z),
						Vector3(crown - .011, top + .013, z),
						Vector3(.32, top + .042, z),
						Vector3(.067, top + .046, z)
					]
				)
			)
	_surfaced(glass, GLASS, .125)
	_surfaced(roof, paint, .186)
	for s in [-1., 1.]:
		if tall:
			_rail(Vector3(.883 * s, 1.054, -1.33), Vector3(.84 * s, 1.748, -.575), .073, .069, paint)
			_rail(Vector3(.94 * s, 1.077, .29), Vector3(.838 * s, 1.762, .215), .16, .098, CARBON)
		else:
			_rail(Vector3(.875 * s, .883, -1.163), Vector3(.747 * s, 1.279, -.24), .058, .055, paint)
			_rail(Vector3(.866 * s, .948, .51), Vector3(.752 * s, 1.338, .397), .094, .082, CARBON)
			_rail(Vector3(.747 * s, 1.327, .655), Vector3(.86 * s, 1.009, 1.65), .115, .111, paint)
			_rail(Vector3(.776 * s, 1.321, .67), Vector3(.951 * s, .923, 1.074), .132, .12, paint)
	if tall:
		_bastion(paint)
	else:
		_vesper(paint)


func _bastion(paint: Color) -> void:
	_loft(
		[
			_section(.31, .949, 1.071, 1.846, .109, .115),
			_section(1.812, .977, 1.063, 1.819, .129, .122),
			_section(2.19, .963, 1.082, 1.721, .113, .11)
		],
		paint
	)
	_box(Vector3(0, 1.422, 2.202), Vector3(1.571, .443, .062), GLASS)
	for i in 4:
		_box(Vector3(0, 1.28 + i * .093, 2.241), Vector3(1.61, .017, .037), CARBON)
	for s in [-1., 1.]:
		_box(Vector3(.96 * s, 1.43, 1.305), Vector3(.054, .485, 1.486), GLASS)
		for i in 5:
			_box(
				Vector3(.998 * s, 1.43, .798 + i * .251),
				Vector3(.068, .456, .106),
				CARBON,
				0,
				Vector3(-.32, 0, 0)
			)
		_rail(Vector3(.727 * s, 1.854, -.35), Vector3(.727 * s, 1.892, 1.913), .072, .091, CARBON)
		_rail(Vector3(.855 * s, 1.207, 2.201), Vector3(.855 * s, 1.595, 2.201), .053, .082, TAIL, 2.4)
	for i in 6:
		_box(Vector3(0, 1.928, .377 + i * .282), Vector3(1.658, .043, .072), FRAME)
	_box(Vector3(0, 1.842, -.404), Vector3(1.4, .109, .215), RUBBER)
	for i in 12:
		_box(Vector3(-.614 + i * .111, 1.841, -.521), Vector3(.079, .047, .022), LAMP, 2.8)


func _vesper(paint: Color) -> void:
	# Louvered heat extractor, carbon swan-neck spoiler and red blade accents.
	for i in 6:
		var z := .846 + i * .155
		_box(Vector3(0, 1.361 - i * .052, z), Vector3(1.361, .036, .112), CARBON, 0, Vector3(.198, 0, 0))
		_box(Vector3(0, 1.36 - i * .052, z + .054), Vector3(1.326, .009, .019), FRAME)
	_loft(
		[
			_section(1.988, 1.026, 1.184, 1.213, .041, .012),
			_section(2.08, 1.102, 1.169, 1.219, .044, .018),
			_section(2.268, 1.073, 1.22, 1.251, .049, .011),
		],
		CARBON
	)
	for s in [-1., 1.]:
		_rail(Vector3(.628 * s, .947, 1.993), Vector3(.716 * s, 1.205, 2.082), .047, .123, FRAME)
		_rail(Vector3(.724 * s, 1.236, 2.278), Vector3(1.051 * s, 1.236, 2.278), .022, .017, TAIL, 2.6)
		_box(Vector3(1.087 * s, 1.208, 2.116), Vector3(.034, .125, .385), paint, 0, Vector3(-.164, 0, 0))
		_box(Vector3(.552 * s, 1.225, 2.127), Vector3(.031, .041, .182), FRAME, 0, Vector3(-.19, 0, 0))
	_box(Vector3(0, 1.013, 1.835), Vector3(.562, .027, .123), CARBON)
	_box(Vector3(0, 1.027, 1.89), Vector3(.494, .012, .023), TAIL, 2.1)


func _nose(tall: bool, paint: Color, h: float) -> void:
	_box(Vector3(0, .442, -2.304), Vector3(1.692, .298, .058), RUBBER)
	_box(Vector3(0, .621 + h, -2.302), Vector3(1.817, .128, .069), CARBON)
	for i in 15:
		_box(
			Vector3(-.658 + .094 * i, .441, -2.343), Vector3(.029, .227, .042), FRAME, 0, Vector3(0, 0, .278)
		)
	if tall:
		_box(Vector3(0, .696, -2.342), Vector3(1.193, .217, .067), RUBBER)
		for i in 4:
			_box(Vector3(0, .632 + i * .055, -2.382), Vector3(1.026, .024, .032), CHROME)
		_box(Vector3(0, .343, -2.369), Vector3(1.826, .092, .087), FRAME)
	for s in [-1., 1.]:
		_rail(Vector3(.341 * s, .627 + h, -2.341), Vector3(.88 * s, .656 + h, -2.341), .015, .024, LAMP, 6)
		_rail(Vector3(.781 * s, .498 + h, -2.361), Vector3(.883 * s, .656 + h, -2.361), .019, .026, ICE, 3.1)
		for i in 4:
			_box(Vector3((.471 + i * .082) * s, .593 + h, -2.344), Vector3(.057, .033, .042), LAMP, 3.8)
		_box(Vector3(.953 * s, .619 + h, -2.168), Vector3(.059, .032, .197), AMBER, 2.)
		_box(Vector3(s * .529, .926 + h, -1.432), Vector3(.24, .053, .445), RUBBER, 0, Vector3(-.021, 0, 0))
		for i in 4:
			_box(
				Vector3(s * .529, .949 + h + i * .003, -1.581 + i * .091),
				Vector3(.234, .021, .046),
				FRAME,
				0,
				Vector3(.155, 0, 0)
			)
		if tall:
			_rail(Vector3(.606 * s, .31, -2.402), Vector3(.606 * s, .813, -2.392), .065, .048, FRAME)
		else:
			_rail(Vector3(.918 * s, .287, -2.339), Vector3(.992 * s, .454, -2.128), .094, .021, paint)
			_rail(Vector3(.22 * s, .226, -2.377), Vector3(.891 * s, .252, -2.377), .028, .034, paint)


func _stern(h: float, paint: Color) -> void:
	_loft(
		[
			_section(2.201, .986, .597 + h, .887 + h, .047, .041),
			_section(2.277, .945, .61 + h, .89 + h, .086, .049),
			_section(2.295, .903, .63 + h, .862 + h, .061, .043),
		],
		RUBBER
	)
	# Recessed tail blade, illuminated V badge and banks of angled diodes.
	_box(Vector3(0, .823 + h, 2.302), Vector3(1.78, .022, .027), TAIL, 3.6)
	_box(Vector3(0, .514, 2.275), Vector3(1.821, .186, .089), CARBON)
	for s in [-1., 1.]:
		_rail(Vector3(0, .689 + h, 2.314), Vector3(.081 * s, .759 + h, 2.314), .018, .018, AMBER, 2.)
		_rail(Vector3(.236 * s, .659 + h, 2.304), Vector3(.836 * s, .708 + h, 2.304), .019, .014, TAIL, 2.35)
		_rail(Vector3(.845 * s, .827 + h, 2.306), Vector3(.995 * s, .871 + h, 2.091), .026, .031, TAIL, 2.7)
		_rail(Vector3(.828 * s, .709 + h, 2.306), Vector3(.891 * s, .823 + h, 2.306), .018, .021, TAIL, 2.4)
		for i in 6:
			_box(
				Vector3((.399 + i * .071) * s, .737 + h + i * .004, 2.303),
				Vector3(.038, .091 - i * .005, .024),
				TAIL,
				1.75,
				Vector3(0, 0, -s * .521)
			)
		_box(Vector3(.261 * s, .738 + h, 2.311), Vector3(.146, .019, .016), REVERSE, 4.0)
		_rail(Vector3(.898 * s, .601 + h, 2.272), Vector3(1.01 * s, .44, 2.038), .056, .038, paint)
		for i in 2:
			var p := Vector3(s * (.636 + .213 * i), .401, 2.29)
			_disc(p, .08, .108, FRAME)
			_disc(p, .087, .097, CHROME)
			_disc(p, .089, .084, RUBBER)
			_disc(p, .091, .038, AMBER, 1.2)
	for i in 8:
		_box(Vector3(-.463 + .132 * i, .305, 2.243), Vector3(.027, .219, .254), RUBBER, 0, Vector3(.29, 0, 0))
	_box(Vector3(0, .519, 2.332), Vector3(.413, .136, .043), CHROME)
	for i in 8:
		_box(Vector3(-.148 + i * .042, .52, 2.357), Vector3(.014 + (i % 3) * .007, .076, .011), RUBBER)


func body(tall: bool) -> ArrayMesh:
	var key := "bastion" if tall else "vesper"
	if cache.has(key):
		return cache[key]
	_start()
	var paint := LACQUER
	coupe = not tall
	var h := .219 if tall else 0.
	_shell(tall, paint, h)
	_cabin(tall, paint)
	_nose(tall, paint, h)
	_stern(h, paint)
	var mesh := _vehicle_mesh(key)
	coupe = false
	return mesh


func courier(tint: Color) -> ArrayMesh:
	var key := "bot" + tint.to_html()
	if cache.has(key):
		return cache[key]
	_start()
	# Independent hip and chest plates over a ribbed flexible spine.
	_loft(
		[
			_section(-.148, .163, .699, .853, .037, .027),
			_section(-.072, .191, .671, .89, .047, .034),
			_section(.128, .178, .701, .86, .036, .043)
		],
		FRAME
	)
	for i in 3:
		_box(Vector3(0, .892 + i * .052, 0), Vector3(.278, .042, .207), CARBON)
	_surfaced(
		[
			_section(-.201, .16, 1.065, 1.242, .034, .055),
			_section(-.146, .217, 1.012, 1.327, .039, .061),
			_section(-.065, .236, .99, 1.348, .049, .064),
			_section(.12, .214, 1.022, 1.324, .053, .061)
		],
		tint,
		.29
	)
	for side in [-1., 1.]:
		_rail(Vector3(side * .141, 1.227, -.212), Vector3(0, 1.136, -.215), .028, .042, CARBON)
		_rail(Vector3(side * .119, 1.216, -.231), Vector3(0, 1.138, -.233), .012, .014, ICE, 2.1)
		_box(Vector3(side * .177, .816, -.045), Vector3(.083, .14, .16), RUBBER)
		_box(Vector3(side * .177, .85, -.132), Vector3(.073, .061, .025), BRASS)
	# Smoked face shield, inlet, receiver and paired helmet transponders.
	_box(Vector3(0, 1.376, 0), Vector3(.176, .15, .147), RUBBER)
	_surfaced(
		[
			_section(-.203, .133, 1.47, 1.633, .034, .043),
			_section(-.124, .158, 1.434, 1.691, .048, .04),
			_section(.034, .171, 1.426, 1.731, .061, .047),
			_section(.149, .127, 1.477, 1.682, .026, .051),
		],
		FRAME,
		.32
	)
	_loft(
		[
			_section(-.224, .104, 1.527, 1.624, .023, .021),
			_section(-.155, .164, 1.518, 1.641, .024, .025),
			_section(-.068, .177, 1.524, 1.637, .036, .022)
		],
		GLASS
	)
	_box(Vector3(0, 1.58, -.228), Vector3(.185, .023, .012), ICE, 4.2)
	for i in 3:
		_box(Vector3(0, 1.462 + i * .02, -.213), Vector3(.092, .009, .019), RUBBER)
	for side in [-1., 1.]:
		_box(Vector3(side * .173, 1.564, .021), Vector3(.049, .154, .123), tint)
		_box(Vector3(side * .202, 1.565, .02), Vector3(.012, .056, .065), AMBER, 2.1)
		_rail(Vector3(side * .092, 1.582, -.228), Vector3(side * .166, 1.594, -.139), .011, .016, ICE, 2.8)
	_rail(Vector3(-.16, 1.542, .063), Vector3(-.197, 1.845, .133), .016, .019, CARBON)
	_box(Vector3(-.197, 1.852, .133), Vector3(.028, .054, .029), AMBER, 3.)
	# Sealed dispatch pack with shock rails and an illuminated destination badge.
	_loft(
		[
			_section(.092, .171, .867, 1.322, .057, .043),
			_section(.257, .211, .815, 1.415, .049, .059),
			_section(.365, .188, .834, 1.376, .046, .05)
		],
		CARBON
	)
	_box(Vector3(0, 1.121, .37), Vector3(.27, .425, .034), tint)
	_box(Vector3(0, 1.142, .398), Vector3(.207, .164, .024), RUBBER)
	_box(Vector3(0, 1.164, .414), Vector3(.165, .022, .012), AMBER, 4.)
	_box(Vector3(0, 1.107, .414), Vector3(.083, .016, .012), ICE, 1.7)
	for side in [-1., 1.]:
		_rail(Vector3(side * .172, .876, .356), Vector3(side * .172, 1.321, .356), .044, .06, FRAME)
		_box(Vector3(side * .19, 1.34, .286), Vector3(.04, .047, .134), AMBER, 2.)
		_box(Vector3(side * .218, 1.134, .278), Vector3(.018, .317, .067), tint)
	return _end(key)


func arm(tint: Color) -> ArrayMesh:
	var key := "arm" + tint.to_html()
	if cache.has(key):
		return cache[key]
	_start()
	_loft(
		[
			_section(-.144, .073, -.074, .041, .026, .034),
			_section(-.044, .106, -.107, .101, .031, .044),
			_section(.11, .081, -.109, .067, .033, .057)
		],
		tint
	)
	_box(Vector3(0, -.183, 0), Vector3(.099, .238, .121), CARBON)
	_box(Vector3(0, -.247, 0), Vector3(.109, .065, .134), BRASS)
	_rail(Vector3(0, -.245, 0), Vector3(0, -.439, -.114), .132, .127, FRAME)
	_box(Vector3(0, -.431, -.118), Vector3(.125, .044, .141), tint)
	_box(Vector3(0, -.49, -.164), Vector3(.096, .128, .115), RUBBER, 0, Vector3(.33, 0, 0))
	return _end(key)


func leg() -> ArrayMesh:
	if cache.has("leg"):
		return cache.leg
	_start()
	_loft(
		[
			_section(-.107, .059, -.283, -.104, .024, .036),
			_section(.014, .082, -.345, -.008, .029, .059),
			_section(.103, .067, -.27, -.062, .017, .032)
		],
		CARBON
	)
	_box(Vector3(0, -.33, 0), Vector3(.124, .107, .158), RUBBER)
	_box(Vector3(0, -.349, -.093), Vector3(.122, .137, .059), FRAME)
	_box(Vector3(0, -.336, -.132), Vector3(.091, .016, .016), ICE, 1.5)
	_box(Vector3(0, -.506, .027), Vector3(.093, .275, .117), FRAME)
	_box(Vector3(0, -.57, .027), Vector3(.122, .045, .139), BRASS)
	_loft(
		[
			_section(-.209, .075, -.748, -.689, .029, .019),
			_section(-.034, .082, -.748, -.61, .031, .033),
			_section(.093, .07, -.748, -.607, .028, .039)
		],
		RUBBER
	)
	return _end("leg")
