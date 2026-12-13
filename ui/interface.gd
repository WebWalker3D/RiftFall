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

extends Control
const DISPLAY = preload("res://fonts/barlowcondensed-BarlowCondensed-Bold.ttf")
const BODY = preload("res://fonts/chakrapetch-ChakraPetch-SemiBold.ttf")
const ART = preload("res://art/cover.png")
const PLAN = preload("res://world/atlas.webp")
const WHITE := Color("faf5e9")
const GREY := Color("b4c2c4")
const INK := Color("0a1015")
const ORANGE := Color("ff5724")
const GOLD := Color("ffac40")
const TEAL := Color("51e6ea")
const DUSK := Color("080f16ed")
const MAP_CENTER := Vector2(557, 450)
const SCALE := 1.58
const SETTINGS := [
	"MASTER VOLUME", "MUSIC", "MOUSE SENSITIVITY", "FIELD OF VIEW", "GRAPHICS", "FULLSCREEN", "BACK"
]
const KEYS := ["volume", "music", "sensitivity", "fov", "quality", "fullscreen"]
const LO := [0, 0, 1, 60, 0]
const HI := [100, 100, 24, 100, 2]
const STEP := [5, 5, 1, 2, 1]
const CITIES := ["CATHEDRAL", "FOUNDRY", "LOWTOWN", "PORT ZERO"]
var app
var selected := 0
var clock := 0.0
var focus := 0.0
var origin := Vector2.ZERO
var cursor := Vector2.ZERO
var rows := []
var bg_gradient := GradientTexture2D.new()
var lens := GradientTexture2D.new()
var rush := 0.
var g
var center := Vector2(800, 450)


func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0, .28, .62, 1.])
	grad.colors = PackedColorArray(
		[Color("020509a8"), Color("02050862"), Color("02050900"), Color("02050900")]
	)
	bg_gradient.gradient = grad
	bg_gradient.width = 1024
	bg_gradient.fill_to = Vector2(1., 0.)
	# A soft radial falloff behind the instruments. Also used for hit feedback.
	var radial := Gradient.new()
	radial.offsets = PackedFloat32Array([0., .44, .78, 1.])
	radial.colors = PackedColorArray([Color("ffffff00"), Color("ffffff00"), Color("ffffff5e"), Color.WHITE])
	lens.gradient = radial
	lens.fill = GradientTexture2D.FILL_RADIAL
	lens.fill_from = Vector2(.5, .5)
	lens.fill_to = Vector2(1., 1.)
	lens.width = 512
	lens.height = 512


func reset():
	selected = 0
	focus = 0
	rows.clear()
	cursor = Vector2(-500, -500)


func _process(dt):
	clock += dt
	var playing: bool = app.state == "play" and app.game != null
	var sprint: bool = (
		playing and (app.game.player.dash_time > 0 or (app.game.driving() and app.game.traffic.boosting))
	)
	rush = move_toward(rush, 1. if sprint else 0., dt * (10. if sprint else 3.))
	focus = minf(1, focus + dt * 9)
	queue_redraw()


func item_list() -> Array:
	match app.state:
		"title":
			return ["FREEMODE", "ARENA", "SETTINGS", "CONTROLS", "QUIT"]
		"settings":
			return SETTINGS
		"controls":
			return ["BACK"]
		"pause":
			return ["RESUME", "SETTINGS", "CONTROLS", "MAIN MENU"]
		"dead":
			return ["RETRY" if g.arena else "RESPAWN", "MAIN MENU"]
	return []


func key(code):
	var items := item_list()
	if items.is_empty():
		return
	match code:
		KEY_UP, KEY_W:
			select((selected - 1 + items.size()) % items.size())
		KEY_DOWN, KEY_S:
			select((selected + 1) % items.size())
		KEY_LEFT, KEY_A:
			adjust(-1)
		KEY_RIGHT, KEY_D:
			adjust(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			activate(items[selected])


func select(index: int):
	if selected == index:
		return
	selected = index
	focus = .0
	app.sound("select", -14)


func mouse(event):
	cursor = event.position - origin
	var click: bool = event is InputEventMouseButton and event.pressed
	if app.state == "map":
		if click:
			var p: Vector2 = (cursor - MAP_CENTER) / SCALE
			if event.button_index == MOUSE_BUTTON_RIGHT:
				g.waypoint = Vector2.INF
			elif event.button_index == MOUSE_BUTTON_LEFT:
				if maxf(absf(p.x), absf(p.y)) < 220:
					for point in g.JOB_POS + g.DEPOTS:
						if p.distance_to(point) < 13:
							p = point
					g.waypoint = p
					app.sound("confirm", -5)
				elif cursor.x > 990 and cursor.x < 1480 and cursor.y >= 220 and cursor.y < 548:
					g.waypoint = g.JOB_POS[int((cursor.y - 220) / 82)]
					app.sound("confirm", -5)
				elif cursor.y > 777:
					app.menu("play")
		g.route()
		return
	for i in rows.size():
		if not rows[i].has_point(cursor):
			continue
		select(i)
		if click and event.button_index == MOUSE_BUTTON_LEFT:
			if app.state == "settings" and selected < 6:
				adjust(-1 if cursor.x < rows[i].end.x - 138 else 1)
			else:
				activate(item_list()[i])
		break


func adjust(delta: int):
	if app.state != "settings" or selected > 5:
		return
	var k: String = KEYS[selected]
	if k == "fullscreen":
		app.prefs[k] = not app.prefs[k]
	else:
		var v: int = app.prefs[k] + delta * STEP[selected]
		app.prefs[k] = wrapi(v, 0, 3) if selected == 4 else clampi(v, LO[selected], HI[selected])
	app.apply_prefs()
	app.save_data()
	app.sound("select", -9)


func activate(id: String):
	app.sound("confirm", -5)
	match id:
		"FREEMODE":
			app.launch(false)
		"ARENA", "RETRY":
			app.launch(true)
		"RESPAWN":
			g.respawn()
			app.menu("play")
		"QUIT":
			app.shutdown()
		"BACK":
			app.menu(app.return_state)
		"SETTINGS":
			app.menu("settings")
		"CONTROLS":
			app.menu("controls")
		"RESUME":
			app.menu("play")
		"MAIN MENU":
			app.menu("title")
		_:
			adjust(1)


func txt(
	s: String, x: float, y: float, fs := 21, color := WHITE, display := false, align := 0, outline := false
):
	var font: Font = DISPLAY if display else BODY
	var pos := Vector2(x, y)
	if align:
		pos.x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * align * .5
	if outline:
		draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color("05080ca6"))
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)


func line(a: Vector2, b: Vector2, c: Color, w := 2.):
	draw_line(a, b, c, w, true)


func rect(x: float, y: float, w: float, h: float, c: Color):
	draw_rect(Rect2(x, y, w, h), c)


func poly(points: Array, c: Color):
	draw_colored_polygon(PackedVector2Array(points), c)


func slash(x: float, y: float, w: float, h: float, c: Color, lean := 10.):
	if w <= 0:
		return
	poly([Vector2(x + lean, y), Vector2(x + w + lean, y), Vector2(x + w, y + h), Vector2(x, y + h)], c)


func diamond(p: Vector2, r: float, c: Color):
	poly([p + Vector2.UP * r, p + Vector2.RIGHT * r, p + Vector2.DOWN * r, p + Vector2.LEFT * r], c)


func _draw():
	g = app.game
	origin = (size - Vector2(1600, 900)) * .5
	draw_set_transform(origin)
	rows.clear()
	if app.state == "play":
		hud()
		return
	if g == null or app.state == "loading":
		var extent := Vector2(1600, 900) * maxf(size.x / 1600, size.y / 900)
		var drift := Vector2(5. * sin(clock * .21), 3. * cos(clock * .31))
		draw_texture_rect(ART, Rect2(center - extent * .5 + drift, extent).grow(7.), false)
		for i in 136:
			var px := fposmod(78.71 * i + 24. * clock, size.x) - origin.x
			var py := fposmod(193.4 * i + clock * (280. + 34. * (i % 8)), size.y) - origin.y
			var delta := Vector2(1., 12. + i % 13)
			line(Vector2(px, py), Vector2(px, py) + delta, Color(.69, .86, 1., .044 + (i % 4) * .019), 1.1)
		draw_texture_rect(bg_gradient, Rect2(-origin, size), false)
		for i in 52:
			var x := fmod(i * 134.25 + clock * 12 + i * sin(.72 * clock + i), size.x) - origin.x
			var y := size.y - fposmod(i * 72.62 + clock * (15 + i % 21), size.y) - origin.y
			draw_circle(
				Vector2(x, y), .8 + .44 * (i % 4), Color(1, .35, .09, .55 + .43 * sin(clock * 2.3 + i))
			)
	elif app.state != "map":
		rect(-origin.x, -origin.y, size.x, size.y, Color("071017bf"))
	if app.state == "map":
		map_screen()
		return
	if app.state == "loading":
		rect(-origin.x, -origin.y, size.x, size.y, Color("060b1170"))
		txt("ENTERING", 110, 620, 22, ORANGE)
		txt(app.status, 108, 713, 97, WHITE, true)
		for i in 15:
			slash(110 + i * 27, 750, 21, 8, ORANGE if int(clock * 25) % 15 >= i else GREY)
		return
	if app.state == "title":
		title()
		return
	rect(-origin.x, -origin.y, size.x, size.y, Color("030b137a"))
	rect(84, 75, 785, 741, DUSK)
	rect(84, 75, 6, 741, ORANGE)
	var nameplate: String = {
		"settings": "SETTINGS", "controls": "CONTROLS", "pause": "PAUSED", "dead": "SIGNAL LOST"
	}[app.state]
	txt(nameplate, 138, 198, 93, WHITE, true)
	rect(140, 225, 671, 2, Color("7995a547"))
	if app.state == "controls":
		var bindings := [
			["W A S D  /  Mouse", "Move, steer  /  Look"],
			["Space ×2", "Jump, then double jump"],
			["Shift  /  Right mouse", "Dash in movement direction"],
			["Left mouse", "Fire  ·  Hold for automatic fire"],
			["1  2  3  /  Wheel", "Pulse, Scatter, Lance"],
			["E", "Enter or exit a vehicle"],
			["Shift  /  Space", "Boost  /  Handbrake in vehicle"],
			["F", "Start or cancel job  /  Refit"],
			["M", "City map and waypoints"],
			["Esc  /  F11", "Pause  /  Toggle fullscreen"]
		]
		for i in bindings.size():
			txt(bindings[i][0], 141, 275 + 42 * i, 22, TEAL)
			txt(bindings[i][1], 430, 275 + 42 * i, 22)
		menu_row("BACK", 0, 710, 665)
	elif app.state == "settings":
		for i in SETTINGS.size():
			menu_row(SETTINGS[i], i, 254 + i * 72, 665)
			if i > 5:
				continue
			var value = app.prefs[KEYS[i]]
			var label := str(value) + ("%" if i < 2 else "")
			if i == 4:
				label = ["LOW", "HIGH", "ULTRA"][value]
			if i == 5:
				label = "ON" if value else "OFF"
			txt("<     " + label + "     >", 672, 296 + i * 72, 23, INK if i == selected else TEAL, false, 1)
	else:
		txt(g.district(), 142, 296, 37, TEAL, true)
		var summary := (
			"WAVE %02d      /      %d KILLS      /      %d PTS" % [g.wave, g.kills, g.score]
			if g.arena
			else (
				"$%d      /      %d JOBS COMPLETE      /      %d KILLS"
				% [app.bank.cash, app.bank.jobs, g.kills]
			)
		)
		txt(summary, 142, 340, 22)
		if g.arena:
			txt("BEST    " + str(app.bank.best), 142, 379, 21, GREY)
		var list := item_list()
		for i in list.size():
			menu_row(list[i], i, 422 + i * 79, 665)


func menu_row(s: String, i: int, y: float, w: float):
	rows.append(Rect2(137, y, w + 12, 63))
	slash(137, y, w, 63, ORANGE if selected == i else Color("1b293399"))
	txt(s, 167, y + 44, 35, INK if selected == i else WHITE, true)


func title():
	logo(Vector2(111, 160), 1.)
	var items := item_list()
	for i in items.size():
		var y: float = 355 + i * 70 + (16 if i > 1 else 0)
		var x := 111.
		var active := i == selected
		rows.append(Rect2(x, y, 470, 64))
		if active:
			slash(x, y, 442, 64, ORANGE)
			slash(x + 449, y, 6, 64, ORANGE)
			slash(x + 461, y, 3, 64, ORANGE)
			var tip := Vector2(x + 405 + 8 * focus, y + 32)
			line(tip + Vector2(-9, -10), tip, INK, 4)
			line(tip + Vector2(-9, 10), tip, INK, 4)
		else:
			slash(x, y, 442, 64, Color("080e14a6"))
			slash(x, y, 3, 64, Color("9aacae77"))
		var tint := INK if active else WHITE
		icon(Vector2(x + 44, y + 32), i, tint)
		txt(items[i], x + 84, y + 46, 39, tint, true)
	txt(
		[
			"Explore the city, steal cars and take contracts.",
			"Fight endless waves in the Crucible.",
			"Adjust audio, graphics and controls.",
			"View movement, combat and driving inputs.",
			"Exit to desktop."
		][selected],
		112,
		777,
		21,
		WHITE,
		false,
		0,
		true
	)
	txt("© 2026 Blaine Bouvier", 110, 854, 18, GREY, false, 0, true)
	txt(
		"V " + str(ProjectSettings.get_setting("application/config/version")),
		1490,
		854,
		17,
		GREY,
		false,
		2,
		true
	)


func icon(p: Vector2, i: int, c: Color):
	match i:
		0:
			for j in 3:
				var corner := p + Vector2(-14 + j * 10, 13)
				var a := corner - Vector2(0, [19, 29, 23][j])
				draw_polyline([corner, a, a + Vector2(7, 0), corner + Vector2(7, 0)], c, 2.4, true)
			line(p + Vector2(-17, 13), p + Vector2(16, 13), c, 2.5)
		1:
			draw_arc(p, 12, 0, TAU, 32, c, 2.5, true)
			draw_circle(p, 3, c)
			for j in 4:
				var d := Vector2.UP.rotated(j * PI / 2)
				line(p + d * 8, p + d * 17, c, 2.5)
		2:
			for j in 3:
				var v := p + Vector2(0, 10 * j - 10)
				line(v - Vector2(14, 0), v + Vector2(14, 0), c, 2)
				draw_circle(v + Vector2([5, -5, 2][j], 0), 4, c)
		3:
			draw_rect(Rect2(p - Vector2(16, 10), Vector2(32, 21)), c, false, 2.3, true)
			for j in 5:
				rect(p.x - 12 + j * 5.3, p.y - 4, 3, 3, c)
			rect(p.x - 8, p.y + 3, 16, 2, c)
		4:
			draw_arc(p, 13, -1.14, 4.28, 34, c, 2.8, true)
			line(p + Vector2(0, -16), p + Vector2(0, 1), c, 3)


# The wordmark uses hand-cut geometric glyphs.
func logo(offset: Vector2, factor: float):
	var shapes := {
		"R":
		[
			[0, 100, 0, 0, 58, 0, 70, 12, 70, 48, 55, 61, 72, 100, 46, 100, 29, 62, 23, 62, 23, 100],
			[23, 20, 23, 42, 45, 42, 47, 40, 47, 22, 45, 20]
		],
		"I": [[0, 100, 0, 0, 24, 0, 24, 100]],
		"F": [[0, 100, 0, 0, 64, 0, 64, 21, 24, 21, 24, 40, 55, 40, 55, 61, 24, 61, 24, 100]],
		"T": [[0, 21, 0, 0, 70, 0, 70, 21, 47, 21, 47, 100, 23, 100, 23, 21]],
		"A":
		[[0, 100, 19, 0, 57, 0, 76, 100, 51, 100, 48, 80, 27, 80, 24, 100], [29, 61, 46, 61, 39, 20, 36, 20]],
		"L": [[0, 100, 0, 0, 24, 0, 24, 79, 61, 79, 61, 100]]
	}
	var x := 0.
	for letter in "RIFTFALL":
		var width := 0.
		for j in shapes[letter].size():
			var path: Array = shapes[letter][j]
			var vertices := []
			for k in range(0, path.size(), 2):
				var a: float = path[k]
				var b: float = path[k + 1]
				width = maxf(width, a)
				vertices.append(offset + Vector2(x + a + (100 - b) * .155, b) * factor * 1.16)
			poly(vertices, WHITE if j == 0 else INK)
		x += width + 6
	slash(offset.x, offset.y + 138, 125, 5, ORANGE, 2.)
	slash(offset.x + 132, offset.y + 138, 8, 5, ORANGE, 2.)
	slash(offset.x + 147, offset.y + 138, 8, 5, ORANGE, 2.)


func hud():
	var p = g.player
	var cam := get_viewport().get_camera_3d()
	var edges := Rect2(-origin, size)
	draw_texture_rect(lens, edges, false, Color(.012, .026, .041, .48))
	if rush > 0.:
		for i in 60:
			var ray := Vector2.from_angle(i * 2.4)
			var age := fposmod(3.7 * clock + i * .753, 1.)
			var a := center + ray * size * (.40 + .21 * age)
			line(a, a + ray * size * .096, Color(.48, .88, 1., .15 * rush * sin(age * PI)), 1.7)
	if p.hurt > 0:
		draw_texture_rect(lens, edges, false, Color(1., .064, .018, p.hurt * .84))
		var rel: Vector3 = cam.global_basis.inverse() * (p.direction_hit - cam.global_position)
		var rad := atan2(rel.z, rel.x)
		draw_arc(center, 86, rad - .36, rad + .36, 16, ORANGE, 6, true)
	var left := 45. - origin.x
	var right := 1555. + origin.x
	var top := 42. - origin.y
	var bottom := 857. + origin.y
	slash(left, top, 228, 45, DUSK)
	slash(left, top, 5, 45, ORANGE)
	txt(g.district(), left + 24, top + 32, 28, WHITE, true)
	for i in 3:
		slash(left + 195 + i * 10, top + 13, 4, 19, Color(1., .38, .14, .28 + i * .27), 4)
	if g.arena:
		txt("WAVE  %02d" % g.wave, 800, top + 35, 39, WHITE, true, 1, true)
		txt(
			"%d  HOSTILES" % (g.remaining + get_tree().get_node_count_in_group("foe")),
			800,
			top + 63,
			18,
			ORANGE,
			false,
			1,
			true
		)
		txt("%07d" % g.score, right, top + 36, 44, WHITE, true, 2, true)
		txt("BEST    %07d" % app.bank.best, right, top + 65, 19, GREY, false, 2, true)
	else:
		txt("$%d" % app.bank.cash, right, top + 36, 42, WHITE, true, 2, true)
		slash(right - 275, top + 45, 266, 42, Color("061219bd"))
		for i in 5:
			var point := Vector2(right - 152 + i * 34, top + 64)
			for j in 2:
				var dir := point + Vector2(0, 8 * j)
				draw_polyline(
					[dir + Vector2(-12, 3), dir + Vector2(0, -4), dir + Vector2(12, 3)],
					ORANGE if i < g.stars() else Color("8b969aba"),
					4,
					true
				)
		txt("HEAT", right - 193, top + 74, 16, ORANGE if g.stars() else WHITE, false, 2)
		if g.active >= 0:
			slash(557, top - 6, 486, 81, DUSK)
			var prog: String = ["   %d / 6" % g.progress, "   %d / 8" % g.progress, "", ""][g.active]
			txt(
				g.JOB_NAMES[g.active] + prog + "    " + str(ceili(g.deadline)) + "s",
				800,
				top + 28,
				32,
				GOLD,
				true,
				1
			)
			txt(g.JOB_INFO[g.active] + "    ·    F  Cancel", 800, top + 58, 18, WHITE, false, 1)
		var aim: Vector2 = g.target if g.target != Vector2.INF else g.waypoint
		if aim != Vector2.INF:
			marker(aim, cam, TEAL, str(roundi(aim.distance_to(g.position_2d()))) + " m", true)
		for i in g.JOB_POS.size():
			var loc: Vector2 = g.JOB_POS[i]
			if loc.distance_to(g.position_2d()) < 110 and g.active < 0 and aim != loc and g.stars() < 2:
				marker(loc, cam, GOLD, str(i + 1), false)
		for loc in g.DEPOTS:
			if loc.distance_to(g.position_2d()) < 52:
				marker(loc, cam, TEAL, "+", false)
		radar(Vector2(left + 106, bottom - 208), 103.)
		txt("[M]   MAP", left + 20, top + 76, 18, WHITE, false, 0, true)
	var status_y := bottom - 70
	slash(left, status_y, 313, 73, DUSK)
	slash(left + 10, status_y, 143, 2, Color("fff9e695"), 1.)
	slash(left + 166, status_y, 156, 2, Color("62d9eaa8"), 1.)
	slash(left + 154, status_y + 15, 2, 39, Color("425763"), 5.)
	var tint := WHITE if p.hp > 25 else ORANGE
	rect(left + 26, status_y + 26, 26, 8, tint)
	rect(left + 35, status_y + 17, 8, 26, tint)
	txt("%03d" % ceili(p.hp), left + 67, status_y + 47, 48, tint, true)
	var shield := Vector2(left + 181, status_y + 29)
	var border: PackedVector2Array = [
		shield + Vector2(-12, -12),
		shield + Vector2(12, -12),
		shield + Vector2(10, 5),
		shield + Vector2(0, 14),
		shield + Vector2(-10, 5),
		shield + Vector2(-12, -12)
	]
	draw_polyline(border, TEAL, 3, true)
	txt("%03d" % ceili(p.shield), left + 212, status_y + 47, 48, TEAL, true)
	for i in 10:
		slash(left + 17 + i * 13.5, bottom - 13, 11, 6, tint if i < p.hp / 10 else Color("38464b"), 1.5)
		slash(left + 164 + i * 13.5, bottom - 13, 11, 6, TEAL if i < p.shield / 10 else Color("38464b"), 1.5)
	var prompt := ""
	if g.driving():
		slash(right - 290, status_y - 24, 274, 97, DUSK, 16)
		txt(g.traffic.active_model.to_upper(), right - 263, status_y + 2, 17, TEAL)
		for i in 15:
			var speed: float = g.traffic.speed_kmh / 180.
			var lit := TEAL if i < 11 else ORANGE
			slash(right - 149 + i * 9, status_y - 8, 6, 10, lit if speed * 15 > i else Color("41515c"), 2.)
		if g.traffic.boosting:
			txt("BOOST", right - 257, bottom - 33, 19, TEAL, true)
		txt("%03d" % roundi(g.traffic.speed_kmh), right - 99, bottom - 15, 64, WHITE, true, 2)
		txt("KM/H", right - 30, bottom - 20, 19, WHITE, false, 2)
		slash(right - 273, bottom - 9, 241 * g.traffic.boost, 6, TEAL, 2)
		prompt = "[E]  Exit     [Shift]  Boost     [Space]  Handbrake"
	else:
		var tint2: Color = p.hand.COLORS[p.mode]
		slash(right - 265, status_y, 255, 73, DUSK)
		slash(right - 255, status_y, 254, 2, Color(tint2, .69), .5)
		txt(p.MODES[p.mode], right - 235, bottom - 25, 34, WHITE, true)
		txt("∞" if p.mode == 0 else str(p.ammo[p.mode]), right - 34, bottom - 20, 51, tint2, true, 2)
		for j in 3:
			slash(right - 242 + 71 * j, bottom - 13, 65, 6, tint2 if p.mode == j else Color("465359"), 2)
		var gap: float = 9 + p.recovery * 13 + (8 if p.mode == 1 else 0)
		for i in 4:
			var d := Vector2.RIGHT.rotated(i * PI / 2)
			line(center + d * gap, center + d * (gap + 8), INK, 4)
			line(center + d * gap, center + d * (gap + 8), WHITE, 2)
			if p.hit > 0:
				var c := d.rotated(PI / 4)
				line(center + c * 9, center + c * 18, ORANGE if p.confirmed else TEAL, 3)
		draw_circle(center, 3, INK)
		draw_circle(center, 1.7, WHITE)
		slash(748, bottom - 4, 104, 6, DUSK, 2)
		slash(748, bottom - 4, 104 * (1 - p.dash_cd / 1.24), 6, TEAL if p.dash_cd <= 0 else GREY, 2)
		if not g.arena and g.traffic.can_enter():
			prompt = "[E]   Enter vehicle"
		elif g.time < 9:
			prompt = "[WASD]  Move     [Shift]  Dash     [Space]  Jump     [1–3]  Switch"
	if g.active < 0 and g.near_depot:
		prompt = "[F]   Refill health, shield and ammo    $500"
	elif g.active < 0 and g.nearby >= 0:
		prompt = "[F]   " + g.JOB_NAMES[g.nearby] + "    /    " + g.JOB_INFO[g.nearby]
	if prompt:
		var w := BODY.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 46
		slash(800 - w * .5, bottom - 86, w, 41, DUSK)
		txt(prompt, 805, bottom - 58, 19, WHITE, false, 1)
	if g.combo >= 2:
		txt("×%d    STREAK" % g.combo, right, top + 136, 32, ORANGE, true, 2, true)
	if g.fury > 0:
		txt("OVERDRIVE    %.1f" % g.fury, 800, bottom - 120, 29, GOLD, true, 1, true)
	if g.alert_time > 0:
		txt(g.alert, 800, top + 150, 32, WHITE, true, 1, true)


func marker(loc: Vector2, cam: Camera3D, color: Color, s: String, edge: bool):
	var v := Vector3(loc.x, 2.65, loc.y)
	var behind := cam.to_local(v).z >= -cam.near
	if not edge and (behind or g.position_2d().distance_to(loc) < 7):
		return
	var screen := Vector2.ZERO
	if not behind:
		screen = cam.unproject_position(v) - origin
		screen.y -= 46
		if absf(screen.x - 800) < 70 and absf(screen.y - 450) < 57:
			screen.y = 393
	if behind:
		var side: float = (v - cam.global_position).dot(cam.global_basis.x)
		screen = Vector2(1510 if side >= 0 else 90, 450)
	if edge:
		screen = screen.clamp(Vector2(90, 185), Vector2(1510, 685))
		diamond(screen, 14, INK)
		diamond(screen, 10, color)
		txt(s, screen.x, screen.y - 23, 20, WHITE, false, 1, true)
	else:
		if not Rect2(-origin, size).has_point(screen):
			return
		diamond(screen, 19, color)
		diamond(screen, 15, INK)
		txt(s, screen.x, screen.y + 7, 19, color, true, 1)


func corners(box: Rect2, length: float, color: Color):
	for v in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2.ONE]:
		var q: Vector2 = box.get_center() + box.size * .5 * v
		draw_polyline([q - Vector2(length * v.x, 0.), q, q - Vector2(0., length * v.y)], color, 2.5, true)


func radar(p: Vector2, r: float):
	var view: Vector2 = g.position_2d()
	var zoom := 1.25 if g.driving() else 1.74
	var box := Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2)
	draw_rect(box.grow(4.), Color("070e17b2"))
	draw_rect(box, Color("08141dea"))
	var island := Rect2(p - (view + Vector2.ONE * 220.) * zoom, Vector2.ONE * 440. * zoom)
	var area := box.intersection(island)
	if area.has_area():
		var src := Rect2(
			(area.position - island.position) / island.size * PLAN.get_size(),
			area.size / island.size * PLAN.get_size()
		)
		draw_texture_rect_region(PLAN, area, src, Color(.82, .98, 1., .76))
	for j in range(-180, 181, 60):
		var q := p + (Vector2(j, j) - view) * zoom
		if absf(q.x - p.x) < r - 5:
			line(Vector2(q.x, p.y - r), Vector2(q.x, p.y + r), Color("98b5ba72"), 13)
		if absf(q.y - p.y) < r - 5:
			line(Vector2(p.x - r, q.y), Vector2(p.x + r, q.y), Color("98b5ba72"), 13)
	draw_rect(box, Color("82a7b972"), false, 1.5)
	corners(box, 17., Color("c2ebede0"))
	for i in 2:
		draw_arc(p, 40. + i * 39., 0, TAU, 52, Color("b2fbff42"), 1.3, true)
	var yaw := -get_viewport().get_camera_3d().global_rotation.y
	var cone := PackedVector2Array([p])
	for i in 17:
		cone.append(p + Vector2.UP.rotated(yaw + (i - 8) * .089) * 83.)
	draw_colored_polygon(cone, Color("76e9ff42"))
	for c in g.traffic.cars:
		var pin: Vector2 = p + (Vector2(c.position.x, c.position.z) - view) * zoom
		if box.has_point(pin) and not c.automatic:
			rect(pin.x - 2, pin.y - 3, 4, 7, GREY)
	for foe in get_tree().get_nodes_in_group("foe"):
		var pin: Vector2 = p + (Vector2(foe.position.x, foe.position.z) - view) * zoom
		if box.has_point(pin):
			draw_circle(pin, 4.4, ORANGE)
	for a in g.JOB_POS + g.DEPOTS:
		var pin: Vector2 = p + (a - view) * zoom
		if box.has_point(pin):
			diamond(pin, 7, GOLD if a in g.JOB_POS else TEAL)
	var dest: Vector2 = g.target if g.target != Vector2.INF else g.waypoint
	if dest != Vector2.INF:
		var offset: Vector2 = (dest - view) * zoom
		offset /= maxf(1., maxf(absf(offset.x), absf(offset.y)) / (r - 7))
		for i in range(1, g.itinerary.size()):
			var a: Vector2 = p + (g.itinerary[i - 1] - view) * zoom
			var b: Vector2 = p + (g.itinerary[i] - view) * zoom
			if box.has_point(a):
				if not box.has_point(b):
					var t := 1.
					for axis in 2:
						var h: float = b[axis] - a[axis]
						if h != 0:
							t = minf(t, (p[axis] + signf(h) * (r - 2) - a[axis]) / h)
					b = a.lerp(b, clampf(t, 0., 1.))
				line(a, b, INK, 5)
				line(a, b, TEAL, 3)
			if not box.has_point(b):
				break
		diamond(p + offset, 8, TEAL)
	txt("N", p.x + r - 17, p.y - r + 22, 19, WHITE, true, 1, true)
	player_pin(p)


func player_pin(p: Vector2):
	var heading: float = -g.player.rotation.y
	var arrow := []
	for v in [Vector2(0, -14), Vector2(9, 10), Vector2(0, 6), Vector2(-9, 10)]:
		arrow.append(p + v.rotated(heading))
	draw_circle(p, 13, Color("041018b7"))
	poly(arrow, WHITE)


func map_screen():
	rect(-origin.x, -origin.y, size.x, size.y, Color("050c12f2"))
	const HALF := 220 * SCALE
	var start := MAP_CENTER - Vector2.ONE * HALF
	var box := Rect2(start, Vector2.ONE * (2. * HALF))
	draw_rect(box.grow(9), Color("08141a"))
	draw_texture_rect(PLAN, box, false, Color(.88, .95, .99))
	draw_rect(box.grow(9), Color("476671"), false, 1.)
	corners(box.grow(9), 26., Color("a8e5ee"))
	for tick in range(1, 22):
		var length := 7 if tick % 5 == 0 else 3
		for side in [0, 1]:
			var d: float = side * 2 * HALF
			rect(start.x + tick * 20 * SCALE, start.y + d - (length if side else 0), 1, length, WHITE)
			rect(start.x + d - (length if side else 0), start.y + tick * 20 * SCALE, length, 1, WHITE)
	for i in 4:
		var a := start + Vector2(i % 2, floori(i / 2.)) * HALF
		rect(
			a.x,
			a.y,
			HALF,
			HALF,
			[Color("00567357"), Color("761c0c54"), Color("46267e5e"), Color("074b365b")][i]
		)
	for j in range(-180, 181, 60):
		var q := MAP_CENTER + Vector2.ONE * j * SCALE
		for axis in [Vector2.RIGHT, Vector2.DOWN]:
			var a: Vector2 = q * axis + (start + Vector2.ONE * 34.) * (Vector2.ONE - axis)
			var b: Vector2 = a + (Vector2.ONE - axis) * (2. * HALF - 68.)
			line(a, b, Color("adc9d74c"), 17)
			line(a, b, Color("e8f3ff68"), 1.)
	for i in range(1, g.itinerary.size()):
		var a: Vector2 = MAP_CENTER + g.itinerary[i - 1] * SCALE
		var b: Vector2 = MAP_CENTER + g.itinerary[i] * SCALE
		line(a, b, INK, 8)
		line(a, b, TEAL, 4.5)
		draw_circle(a.lerp(b, fposmod(clock * .63, 1.)), 3., WHITE)
	for pad in g.level.get_tree().get_nodes_in_group("pad"):
		var q := MAP_CENTER + Vector2(pad.global_position.x, pad.global_position.z) * SCALE
		draw_polyline(
			[q + Vector2(-3., 1.), q + Vector2(0., -2.), q + Vector2(3., 1.)], Color("73f3ffaa"), 1.6, true
		)
	for i in 4:
		var a := MAP_CENTER + Vector2(-92 if i % 2 == 0 else 92, -90 if i < 2 else 90) * SCALE
		slash(a.x - 75, a.y - 27., 144, 37, Color("03111acd"), 6)
		txt(CITIES[i], a.x, a.y, 26, WHITE, true, 1, true)
	for item in g.traffic.cars:
		if not item.automatic:
			var q := MAP_CENTER + Vector2(item.position.x, item.position.z) * SCALE
			rect(q.x - 2, q.y - 4, 5, 9, GREY)
	for i in 4:
		var a: Vector2 = MAP_CENTER + g.JOB_POS[i] * SCALE
		diamond(a, 24, INK)
		diamond(a, 20, GOLD)
		txt(str(i + 1), a.x, a.y + 9, 24, INK, true, 1)
	for a in g.DEPOTS:
		var q: Vector2 = MAP_CENTER + a * SCALE
		draw_circle(q, 16, INK)
		draw_circle(q, 13, TEAL)
		txt("+", q.x, q.y + 8, 23, INK, true, 1)
	for foe in get_tree().get_nodes_in_group("foe"):
		draw_circle(MAP_CENTER + Vector2(foe.position.x, foe.position.z) * SCALE, 5, ORANGE)
	var pin: Vector2 = MAP_CENTER + g.position_2d() * SCALE
	for v in [g.waypoint, g.target]:
		if v != Vector2.INF:
			var q: Vector2 = MAP_CENTER + v * SCALE
			if v not in g.JOB_POS and v not in g.DEPOTS:
				diamond(q, 6, TEAL)
			draw_arc(q, 24, 0, TAU, 38, TEAL, 3, true)
	player_pin(pin)
	txt("N", MAP_CENTER.x, 75, 23, WHITE, true, 1)
	txt("0", start.x, 848, 15, GREY)
	rect(start.x + 19, 839, 50. * SCALE, 3, Color("bbe2e8"))
	txt("50 m", start.x + 110, 848, 15, GREY)
	var jump := Vector2(start.x + 2. * HALF - 105, 841)
	draw_polyline([jump + Vector2(-5., 2.), jump + Vector2(0., -3.), jump + Vector2(5., 2.)], TEAL, 2., true)
	txt("Jump pad", jump.x + 18, 848, 17, GREY)
	txt("CITY MAP", 990, 139, 74, WHITE, true)
	txt("CONTRACTS", 993, 197, 21, GOLD)
	rect(1141, 189, 325, 1, Color("8b6b405e"))
	for i in 4:
		var y := 220 + i * 82
		if Rect2(990, y, 490, 77).has_point(cursor) or g.waypoint == g.JOB_POS[i]:
			rect(981, y, 490, 77, Color("21333b"))
			rect(981, y, 3, 77, TEAL)
		diamond(Vector2(1014, y + 37), 17, GOLD)
		txt(str(i + 1), 1014, y + 44, 21, INK, true, 1)
		txt(g.JOB_NAMES[i], 1052, y + 31, 26, WHITE, true)
		txt("$%d" % g.CASH[i], 1448, y + 31, 22, GOLD, false, 2)
		txt(g.JOB_INFO[i], 1052, y + 58, 18, GREY)
	txt("+   Refit station    /    $500", 994, 603, 21, TEAL)
	txt("Click a destination to set a waypoint.", 994, 680, 20)
	txt("Right-click to clear it.", 994, 712, 20, GREY)
	txt("[M]    RETURN", 994, 812, 31, WHITE, true)
