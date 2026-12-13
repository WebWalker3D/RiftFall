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

extends SceneTree
const Hunter = preload("res://actors/hunter.gd")
var world: Node3D
var player := CharacterBody3D.new()
var connected := false
var time_elapsed := 0.0
var passed := 0
var total := 0
const SCENARIOS = {
	"pit": [Vector3(0, 0.15, -6), Vector3(0, 0, 18)],
	"pillar": [Vector3(12, 0.15, -21), Vector3(12, 0, 0)],
	"cross": [Vector3(-16, 0.15, -21), Vector3(16, 0, 21)],
	"above": [Vector3(0, 0.15, 21), Vector3(0, 5.51, -26)],
	"corner": [Vector3(-16, 0.15, 21), Vector3(26, 5.51, 26)],
	"front": [Vector3(0, 0.15, 0), Vector3(-12, 5.51, 26)],
	"bridge": [Vector3(0, 0.15, -21), Vector3(12, 6.11, -19)],
	"pillar_top": [Vector3(12, 0.15, 21), Vector3(12, 6.51, -12)],
	"under": [Vector3(4, 0.15, -26), Vector3(4, 5.51, -26)],
	"below": [Vector3(4, 5.51, -26), Vector3(4, 0.05, -26)],
	"behind": [Vector3(-18, 0.15, -21), Vector3(22, 0.05, -34)],
}


func _initialize() -> void:
	build.call_deferred()


func build() -> void:
	var requested := OS.get_cmdline_user_args()
	seed(818)
	world = Node3D.new()
	root.add_child(world)
	var arena := preload("res://stage/arena.gd").new()
	world.add_child(arena)
	arena.build()
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.86
	collider.shape = capsule
	collider.position.y = 0.93
	player.collision_layer = 2
	player.collision_mask = 1 | 4
	player.add_child(collider)
	world.add_child(player)
	for key in SCENARIOS:
		if not requested.is_empty() and not requested.has(key):
			continue
		for k in 3:
			var cfg := SCENARIOS[key] as Array
			player.position = cfg[1]
			var h := Hunter.new()
			h.position = cfg[0]
			world.add_child(h)
			h.setup(player, k, 1.0)
			h.struck.connect(func(n, pos): connected = true)
			connected = false
			time_elapsed = 0
			for i in 30:
				await create_timer(0.5).timeout
				time_elapsed += 0.5
				if not requested.is_empty():
					print(k, " ", i * 0.5, " ", h.global_position, " ", h._steer, " sight ", h._sight)
				if connected:
					passed += 1
					break
			print("OK " if connected else "FAIL ", key, " ", k, " @ ", time_elapsed, " ", h.global_position)
			h.queue_free()
			total += 1
			await process_frame
	print(passed, " / ", total)
	quit(int(passed != total))
