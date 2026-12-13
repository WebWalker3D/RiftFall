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

# Run after import with godot --headless --script world/check_access.gd
extends SceneTree

var world: PhysicsDirectSpaceState3D
var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_test")


func _test() -> void:
	var city := preload("res://world/city.gd").new()
	root.add_child(city)
	city.build()
	await physics_frame
	await physics_frame
	world = city.get_world_3d().direct_space_state
	var pads := get_nodes_in_group("pad")
	if pads.is_empty() or city.footprints.is_empty():
		push_error("City has no pads or building footprints")
		quit(1)
		return

	# Check a 3 x 3 patch around the launch point and include headroom.
	for pad: Node3D in pads:
		for x in range(-1, 2):
			for z in range(-1, 2):
				var p := pad.global_position + Vector3(1.65 * x, .21, 1.65 * z)
				_clear("Launch pad", p, p + Vector3.UP * 15.)

	# Both curbs and centerline of all fourteen streets.
	for i in range(-3, 4):
		for offset: float in [-7.69, 0., 7.69]:
			var p := Vector3(i * 60. + offset, 1.2, 0)
			for turn in 2:
				var axis := Vector3.FORWARD.rotated(Vector3.UP, turn * PI * .5)
				var center := p.rotated(Vector3.UP, turn * PI * .5)
				_clear("Lane", center - axis * 187., center + axis * 187.)

	print(
		"%d city clearance tests, %d failures across %d pads and 14 streets" % [checks, failures, pads.size()]
	)
	quit(1 if failures else 0)


func _clear(kind: String, from: Vector3, to: Vector3) -> void:
	checks += 1
	var result := world.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	if not result.is_empty():
		failures += 1
		push_error("%s blocked at %s" % [kind, result.position])
