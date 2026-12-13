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

const HUNTER = preload("res://actors/hunter.gd")
const JOB_NAMES := ["NIGHT RUN", "RIFT HUNT", "BLACKOUT", "HOT CARGO"]
const JOB_POS := [Vector2(0, -60), Vector2(-120, -60), Vector2(-60, 120), Vector2(120, 60)]
const JOB_INFO := [
	"Drive through 6 gates", "Destroy 8 hunters", "Survive maximum heat", "Deliver the core by car"
]
const ROUTE := [
	Vector2(0, -180),
	Vector2(120, -180),
	Vector2(120, 0),
	Vector2(-60, 0),
	Vector2(-60, -120),
	Vector2(-180, -120)
]
const CASH := [1400, 1800, 1600, 1200]
const DEPOTS := [Vector2(-60, -5), Vector2(60, 125)]
const NONE := Vector2.INF
const CITY_SPAWN := Vector3(0, .12, 14)
const PIT_SPAWN := Vector3(0, .12, 17)
const TINT := [Color("4afdd7"), Color("fe8547"), Color("aa7dff")]
var app
var arena := false
var climate := preload("res://stage/climate.gd").new()
var player := preload("res://stage/runner.gd").new()
var traffic
var level
var engine: AudioStreamPlayer
var heat := 0.0
var cooldown := 0.0
var kills := 0
var combo := 0
var combo_time := 0.0
var fury := 0.0
var time := 0.0
var score := 0
var wave := 0
var waiting := true
var remaining := 0
var next_spawn := 1.3
var target := NONE
var waypoint := NONE
var itinerary := PackedVector2Array()
var active := -1
var nearby := -1
var progress := 0
var deadline := 0.0
var near_depot := false
var drops := []
var alert := ""
var alert_time := 0.0
var gate: MeshInstance3D
var trails := []
var trigger_car := false
var trigger_job := false
var pending_look := Vector2.ZERO


func start(controller, is_arena: bool):
	process_mode = Node.PROCESS_MODE_PAUSABLE
	app = controller
	arena = is_arena
	add_child(climate)
	climate.build(app.prefs.quality)
	level = preload("res://stage/arena.gd").new() if arena else preload("res://world/city.gd").new()
	add_child(level)
	level.build()
	player.game = self
	add_child(player)
	player.reset(PIT_SPAWN if arena else CITY_SPAWN)
	player.camera.fov = app.prefs.fov
	if arena:
		next_spawn = 1.3
		for j in 8:
			add_drop(Vector3(0, 0, 18.5).rotated(Vector3.UP, TAU * (j + .5) / 8), j % 3, true)
		for j in 4:
			add_drop(Vector3(26, 5.5, 0).rotated(Vector3.UP, TAU * j / 4), j % 2, true)
	else:
		traffic = preload("res://traffic/traffic.gd").new()
		add_child(traffic)
		traffic.build(player, player.camera)
		traffic.incident.connect(raise_heat)
		traffic.crash.connect(func(amount): damage(amount, player.global_position))
		engine = AudioStreamPlayer.new()
		add_child(engine)
		engine.stream = preload("res://audio/engine.ogg")
		engine.stream.loop = true
		engine.volume_db = -19
		for x in [-180, -120, -60, 0, 60, 120, 180]:
			for z in [-150, -30, 90, 150]:
				add_drop(Vector3(x - 5, 0, z), randi() % 3, true)
		for i in JOB_POS.size():
			create_beacon(JOB_POS[i], Color("ffab40"))
		for p in DEPOTS:
			create_beacon(p, Color("50ffbf"))
		gate = ring(4, Color("52efed"))
		gate.visible = false


func sfx(id: String, volume := 0.0):
	app.sound(id, volume)


func clear_controls():
	pending_look = Vector2.ZERO
	trigger_car = false
	trigger_job = false
	player.clear_inputs()
	player.held = false


func _input(event: InputEvent):
	# Keep bursts of mouse reports cheap. Keys and buttons never have to wait
	# for the last motion event, and camera transforms happen once per tick.
	if event is InputEventMouseMotion:
		pending_look += event.screen_relative if event.screen_relative != Vector2.ZERO else event.relative
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E:
			trigger_car = true
		if event.physical_keycode == KEY_F:
			trigger_job = true


func driving() -> bool:
	return traffic != null and traffic.driving


func position_2d() -> Vector2:
	return Vector2(player.position.x, player.position.z)


func district() -> String:
	if arena:
		return "THE CRUCIBLE"
	if player.position.x < 0:
		return "CATHEDRAL" if player.position.z < 0 else "LOWTOWN"
	return "FOUNDRY" if player.position.z < 0 else "PORT ZERO"


func stars() -> int:
	return clampi(ceili((heat - 5) / 19), 0, 5)


func notify(message: String, secs := 2.6):
	alert = message
	alert_time = secs


func raise_heat(points: float):
	if arena:
		return
	heat = minf(100, heat + points)
	cooldown = 7


func _physics_process(dt):
	# The session ticks before the player and traffic. Both movement controllers
	# poll held keys every tick, even if the mouse is stationary or very busy.
	if pending_look != Vector2.ZERO:
		var offset: Vector2 = pending_look * app.prefs.sensitivity * .00025
		pending_look = Vector2.ZERO
		if driving():
			traffic.look(offset)
		else:
			player.look(offset)
	time += dt
	alert_time -= dt
	fury = maxf(fury - dt, 0)
	combo_time -= dt
	if combo_time <= 0:
		combo = 0
	next_spawn -= dt
	if player.position.y < -8 or (arena and maxf(absf(player.position.x), absf(player.position.z)) > 37):
		player.position = PIT_SPAWN if arena else CITY_SPAWN
		player.velocity = Vector3.ZERO
		damage(15, player.position)
	if arena:
		run_wave()
	else:
		city_life(dt)
	trigger_job = false
	trigger_car = false
	update_drops(dt)
	for i in range(trails.size() - 1, -1, -1):
		var bolt: MeshInstance3D = trails[i]
		bolt.scale.x *= pow(.59, dt * 60)
		bolt.scale.y = bolt.scale.x
		if bolt.scale.x < .04:
			trails.remove_at(i)
			bolt.queue_free()


func run_wave():
	var live := get_tree().get_node_count_in_group("foe")
	if waiting and next_spawn <= 0:
		waiting = false
		wave += 1
		remaining = wave * 2 + 3
		next_spawn = 0
		if wave > 1:
			notify("BREACH DETECTED", 1.1)
		sfx("confirm")
	if not waiting and next_spawn <= 0 and remaining > 0 and live < 12:
		var pos := Vector3.ZERO
		for i in 8:
			pos = Vector3(randf_range(-19, 19), .15, -21).rotated(Vector3.UP, (randi() % 4) * PI / 2)
			if pos.distance_to(player.position) > 16:
				break
		if wave == 1 and remaining == 5:
			pos = Vector3(0, .15, -6)
		var kind := 0
		if wave > 1 and remaining == 1:
			kind = 2
		elif remaining % 3 == 0:
			kind = 1
		elif wave >= 4 and randf() < .19:
			kind = 2
		summon(pos, kind, minf(2.25, .83 + wave * .079))
		remaining -= 1
		next_spawn = maxf(.39, 1.04 - wave * .067)
	elif not waiting and remaining <= 0 and not live:
		waiting = true
		next_spawn = 4.2
		notify("WAVE CLEARED     +25 VITALITY", 3.1)
		player.hp = minf(100, player.hp + 25)
		player.ammo[1] += 8
		player.ammo[2] += 4
		app.bank.best = maxi(app.bank.best, score)
		app.save_data()
		sfx("pickup")


func city_life(dt: float):
	if trigger_car:
		if traffic.toggle_vehicle():
			sfx("confirm", -5)
			if driving():
				engine.play()
			else:
				engine.stop()
		elif not driving():
			notify("MOVE CLOSER TO A VEHICLE", 1.3)
	if driving():
		engine.pitch_scale = .87 + traffic.speed_kmh * .007 + fmod(traffic.speed_kmh, 50.) * .015
		engine.volume_db = -19 + minf(traffic.speed_kmh * .06, 7)
	var p := position_2d()
	if waypoint != NONE and waypoint.distance_to(p) < 6:
		waypoint = NONE
	nearby = -1
	near_depot = false
	for depot in DEPOTS:
		if p.distance_to(depot) < 5.5:
			near_depot = true
	for j in JOB_POS.size():
		if p.distance_to(JOB_POS[j]) < 7:
			nearby = j
	if trigger_job:
		if active >= 0:
			finish_job(false)
		elif near_depot:
			if app.bank.cash >= 500:
				app.bank.cash -= 500
				player.hp = 100
				player.shield = 100
				player.ammo = [0, maxi(40, player.ammo[1]), maxi(20, player.ammo[2])]
				app.save_data()
				notify("REFITTED    −$500")
				sfx("pickup")
			else:
				notify("REFIT REQUIRES $500")
		elif active < 0 and nearby >= 0:
			if (nearby == 0 or nearby == 3) and not driving():
				notify("BRING A VEHICLE TO START")
			else:
				begin_job(nearby)
	if active >= 0:
		deadline -= dt
		if active == 2:
			raise_heat(100)
			if deadline <= 0:
				finish_job(true)
		elif deadline <= 0:
			finish_job(false)
		elif active == 1:
			if progress >= 8:
				finish_job(true)
		elif driving() and p.distance_to(target) < 8:
			progress += 1
			if active == 3 or progress >= ROUTE.size():
				finish_job(true)
			else:
				target = ROUTE[progress]
				sfx("pickup")
	route()
	gate.visible = target != NONE
	if gate.visible:
		gate.position = Vector3(target.x, .22, target.y)
		gate.position.y += sin(time * 5) * .15
	cooldown -= dt
	if cooldown < 0:
		heat = maxf(0, heat - dt * (3.7 if driving() else 2.1))
	var count := 0
	for foe in get_tree().get_nodes_in_group("foe"):
		if (stars() == 0 and active != 1) or foe.position.distance_to(player.position) > 87:
			foe.queue_free()
		else:
			count += 1
	var limit := maxi(stars() * 2, 4 if active == 1 else 0)
	if next_spawn <= 0 and count < limit:
		var src := p
		for i in 10:
			src = p + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(20, 37)
			src = src.clamp(Vector2.ONE * -180, Vector2.ONE * 180)
			if randf() < .5:
				src.y = snappedf(src.y, 60.)
			else:
				src.x = snappedf(src.x, 60.)
			if src.distance_to(p) > 17:
				break
		var type := 0 if randf() < .46 else 1
		if stars() >= 3 and randf() < .28:
			type = 2
		summon(Vector3(src.x, .1, src.y), type, .85 + stars() * .067)
		next_spawn = 1.45 if active != 1 else .85


func begin_job(index: int):
	active = index
	progress = 0
	waypoint = NONE
	deadline = [65., 90., 35., 45.][active]
	match active:
		0:
			target = ROUTE[0]
		1:
			raise_heat(22)
		2:
			raise_heat(100)
		3:
			target = Vector2(-180, -180)
			raise_heat(60)
	notify(JOB_NAMES[active] + "    /    " + JOB_INFO[active].to_upper())
	sfx("confirm")


func finish_job(won: bool):
	if won:
		var pay: int = CASH[active]
		app.bank.cash += pay
		app.bank.jobs += 1
		app.save_data()
		notify("CONTRACT COMPLETE    +$%d" % pay)
		heat = 0
		sfx("pickup")
	else:
		notify("CONTRACT ENDED")
		sfx("hurt", -7)
	active = -1
	target = NONE


func summon(pos: Vector3, kind: int, difficulty: float):
	var unit := HUNTER.new()
	add_child(unit)
	unit.position = pos
	unit.setup(player, kind, difficulty)
	unit.struck.connect(damage)
	unit.died.connect(on_kill)
	unit.audio.connect(func(event, at): app.spatial(event, at, self))


func damage(amount: float, origin: Vector3):
	if player.invincible > 0 or player.dash_time > 0 or player.hp <= 0:
		return
	if driving():
		amount *= .55
	var soaked := minf(player.shield, amount * .65)
	player.shield -= soaked
	player.hp = maxf(0, player.hp - amount + soaked)
	player.hurt = .83
	player.direction_hit = origin
	sfx("hurt", -5)
	if player.hp <= 0:
		if arena:
			app.bank.best = maxi(app.bank.best, score)
		app.save_data()
		sfx("death")
		app.menu("dead")


func on_kill(pos: Vector3, kind: int):
	kills += 1
	combo += 1
	combo_time = 3.5
	if combo % 5 == 0:
		fury = 6
	score += (kind + 1) * 100 * mini(combo, 5)
	if arena:
		app.bank.best = maxi(app.bank.best, score)
	else:
		app.bank.cash += 50 * (kind + 1)
		if active == 1:
			progress += 1
		raise_heat(5)
	if pos.y > -.5:
		var ray := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * .4, pos + Vector3.DOWN * 50, 1)
		var ground := get_world_3d().direct_space_state.intersect_ray(ray)
		if ground:
			add_drop(ground.position, randi() % 3, false)


func respawn():
	combo = 0
	combo_time = 0
	fury = 0
	if driving():
		traffic.reset()
		engine.stop()
	for foe in get_tree().get_nodes_in_group("foe"):
		foe.queue_free()
	heat = 0
	active = -1
	target = NONE
	player.reset(CITY_SPAWN)
	notify("BACK IN PORT ZERO")


func light_material(color: Color, intensity: float):
	var material := StandardMaterial3D.new()
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = intensity
	material.albedo_color = color
	return material


func ring(radius: float, color: Color) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - .062
	torus.outer_radius = radius + .062
	torus.ring_segments = 6
	torus.rings = 36
	torus.material = light_material(color, 2.6)
	obj.mesh = torus
	add_child(obj)
	return obj


func create_beacon(p: Vector2, color: Color):
	ring(2.35, color).position = Vector3(p.x, .07, p.y)
	var light := OmniLight3D.new()
	add_child(light)
	light.position = Vector3(p.x, 1.25, p.y)
	light.light_color = color
	light.light_energy = 1.8
	light.omni_range = 5


func add_drop(pos: Vector3, type: int, permanent: bool):
	var root := Node3D.new()
	add_child(root)
	root.position = pos + Vector3.UP * .88
	var mat = light_material(TINT[type], 1.75)
	for i in 2 if type == 0 else 3:
		var inst := MeshInstance3D.new()
		var box := BoxMesh.new()
		if type == 0:
			box.size = Vector3(.54, .15, .16) if i == 0 else Vector3(.15, .56, .16)
		else:
			box.size = Vector3(.092, .43, .14)
			inst.position.x = (i - 1) * .165
			inst.rotation.z = -.27 if type == 1 else .35
		box.material = mat
		inst.mesh = box
		root.add_child(inst)
	var band := ring(.43, TINT[type])
	band.reparent(root, false)
	band.position.y = -.41
	drops.append(
		{"node": root, "type": type, "base": root.position.y, "timer": 0., "life": -1. if permanent else 17.}
	)


func update_drops(dt: float):
	for i in range(drops.size() - 1, -1, -1):
		var d = drops[i]
		var obj: Node3D = d.node
		if d.life > 0:
			d.life -= dt
			if d.life <= 0:
				obj.queue_free()
				drops.remove_at(i)
				continue
		d.timer -= dt
		obj.visible = d.timer <= 0
		if not obj.visible or player.position.distance_squared_to(obj.position) > 4500:
			continue
		obj.rotation.y += dt * 2.7
		obj.position.y = d.base + sin(time * 2.4 + i) * .13
		if player.position.distance_to(obj.position) > 2.25:
			continue
		match d.type:
			0:
				if player.hp >= 100:
					continue
				player.hp = minf(100, player.hp + 30)
			1:
				if player.shield >= 100:
					continue
				player.shield = minf(100, player.shield + 25)
			2:
				player.ammo[1] += 8
				player.ammo[2] += 4
		sfx("pickup", -6)
		d.timer = 23.
		obj.visible = false


func trail(a: Vector3, b: Vector3, color: Color, type: int):
	var bolt := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var radius: float = [.017, .011, .072][type]
	mesh.size = Vector3(radius, radius, b.distance_to(a))
	mesh.material = light_material(color, 4)
	bolt.mesh = mesh
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bolt)
	bolt.position = a.lerp(b, .5)
	if (a - b).cross(Vector3.UP).length() > .001:
		bolt.look_at(b)
	trails.append(bolt)


# The grid is unobstructed between junctions. Project the endpoints onto
# their nearest streets and compare both ways around the intervening blocks.
func route():
	var end := target if target != NONE else waypoint
	itinerary.clear()
	if end == NONE:
		return
	var start := position_2d()
	itinerary.append(start)
	if start.distance_to(end) > 20.0:
		var a := street_point(start)
		var b := street_point(end)
		itinerary.append(a)
		var vertical := is_equal_approx(a.x, snappedf(a.x, 60))
		var to_vertical := is_equal_approx(b.x, snappedf(b.x, 60))
		if vertical != to_vertical:
			itinerary.append(Vector2(a.x, b.y) if vertical else Vector2(b.x, a.y))
		elif vertical and a.x != b.x:
			var z := connecting_road(a.y, b.y)
			itinerary.append(Vector2(a.x, z))
			itinerary.append(Vector2(b.x, z))
		elif not vertical and a.y != b.y:
			var x := connecting_road(a.x, b.x)
			itinerary.append(Vector2(x, a.y))
			itinerary.append(Vector2(x, b.y))
		itinerary.append(b)
	itinerary.append(end)


func connecting_road(a: float, b: float) -> float:
	var s := snappedf(a, 60)
	var t := snappedf(b, 60)
	return s if absf(s - a) + absf(s - b) <= absf(t - a) + absf(t - b) else t


func street_point(pos: Vector2) -> Vector2:
	var p := pos.clamp(Vector2.ONE * -180, Vector2.ONE * 180)
	var offset := p.snapped(Vector2.ONE * 60) - p
	if absf(offset.x) < absf(offset.y):
		p.x += offset.x
	else:
		p.y += offset.y
	return p
