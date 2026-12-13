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

extends Node

const Session = preload("res://game.gd")
var game
var ui
var state := "title"
var prefs := {"volume": 65, "music": 55, "sensitivity": 8, "fov": 76, "quality": 1, "fullscreen": false}
var bank := {"cash": 0, "jobs": 0, "best": 0}
var theme_track := AudioStreamPlayer.new()
var sounds := {}
var temporary := false
var pending := false
var return_state := "title"
var closing := false
var status := ""


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	temporary = "--verify" in OS.get_cmdline_user_args()
	if not temporary:
		var cfg := ConfigFile.new()
		if cfg.load("user://riftfall.cfg") == OK:
			for k in prefs:
				prefs[k] = cfg.get_value("options", k, prefs[k])
			for k in bank:
				bank[k] = cfg.get_value("records", k, bank[k])
	add_child(theme_track)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = preload("res://ui/interface.gd").new()
	ui.app = self
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	apply_prefs()
	for f in [
		"breach",
		"eclipse",
		"cast0",
		"cast1",
		"cast2",
		"charge",
		"claw",
		"confirm",
		"dash",
		"death",
		"hit",
		"hurt",
		"land",
		"pickup",
		"plasma",
		"select",
		"shatter",
		"step",
		"switch"
	]:
		sounds[f] = load("res://audio/" + f + ".ogg")
	menu("title")
	if temporary and "--smoke" in OS.get_cmdline_user_args():
		smoke_test.call_deferred()


func save_data():
	if temporary:
		return
	var cfg := ConfigFile.new()
	for k in prefs:
		cfg.set_value("options", k, prefs[k])
	for k in bank:
		cfg.set_value("records", k, bank[k])
	var error := cfg.save("user://riftfall.cfg")
	if error:
		push_warning("Couldn't save Riftfall settings and records.")


func apply_prefs():
	AudioServer.set_bus_volume_db(0, linear_to_db(prefs.volume * .01))
	theme_track.volume_db = linear_to_db(prefs.music * .01) - 10
	var view := get_viewport()
	view.scaling_3d_mode = (
		Viewport.SCALING_3D_MODE_FSR if prefs.quality == 1 else Viewport.SCALING_3D_MODE_BILINEAR
	)
	view.fsr_sharpness = .55
	view.scaling_3d_scale = [.69, .87, 1.][prefs.quality]
	if game:
		game.climate.apply(prefs.quality)
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full != prefs.fullscreen:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if prefs.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		)


func music(id: String):
	if theme_track.stream == sounds[id]:
		return
	theme_track.stream = sounds[id]
	theme_track.stream.loop = true
	theme_track.play()


func sound(id: String, db := 0.0):
	if not sounds.has(id):
		return
	var channel := AudioStreamPlayer.new()
	add_child(channel)
	channel.stream = sounds[id]
	channel.pitch_scale = randf_range(.94, 1.06)
	channel.volume_db = db
	channel.finished.connect(channel.queue_free)
	channel.play()


func spatial(id: String, pos: Vector3, parent: Node3D):
	if not sounds.has(id):
		return
	var channel := AudioStreamPlayer3D.new()
	parent.add_child(channel)
	channel.global_position = pos
	channel.stream = sounds[id]
	channel.unit_size = 8
	channel.max_distance = 58
	channel.pitch_scale = randf_range(.88, 1.18)
	channel.volume_db = -8
	channel.finished.connect(channel.queue_free)
	channel.play()


func menu(new_state: String):
	if new_state == "settings" or new_state == "controls":
		return_state = state
	state = new_state
	get_tree().paused = state != "play"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if state == "play" else Input.MOUSE_MODE_VISIBLE
	ui.reset()
	if game:
		game.clear_controls()
	if state == "title":
		if game:
			game.queue_free()
			game = null
		music("eclipse")
		save_data()
	if state == "play" and game:
		music("breach" if game.arena else "eclipse")


func launch(arena: bool):
	if pending:
		return
	pending = true
	status = "THE CRUCIBLE" if arena else "PORT ZERO"
	menu("loading")
	if game:
		game.queue_free()
		game = null
	await get_tree().process_frame
	await get_tree().process_frame
	game = Session.new()
	add_child(game)
	game.start(self, arena)
	# Let the renderer prepare the scene while the transition is still visible.
	await get_tree().process_frame
	await get_tree().process_frame
	pending = false
	menu("play")


func _input(event):
	if pending:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11:
			prefs.fullscreen = not prefs.fullscreen
			apply_prefs()
			save_data()
		elif event.keycode == KEY_ESCAPE:
			match state:
				"play":
					menu("pause")
				"pause", "map":
					menu("play")
				"settings", "controls":
					menu(return_state)
				"dead":
					menu("title")
		elif event.physical_keycode == KEY_M and state in ["play", "map"] and not game.arena:
			menu("map" if state == "play" else "play")
		elif state != "play":
			ui.key(event.keycode)
	elif state != "play" and event is InputEventMouse:
		ui.mouse(event)


func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == "play" and not temporary:
		menu("pause")
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()


func shutdown(result := 0):
	if closing:
		return
	closing = true
	save_data()
	pending = true
	get_tree().paused = true
	if game:
		game.queue_free()
		game = null
		state = "title"
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
	await get_tree().create_timer(.12, true).timeout
	get_tree().quit(result)


# End-to-end release sanity check, using the same imported assets and rendering
# pipeline as players. Enabled only by the explicit pair of command-line flags.
func smoke_test():
	for i in 12:
		await get_tree().process_frame
	for is_arena in [false, true]:
		await launch(is_arena)
		if not game or game.arena != is_arena or not game.player.camera.current:
			shutdown(2)
			return
		if not is_arena:
			game.player.position = Vector3(3, .1, 7)
			game.trigger_car = true
		for i in 124:
			await get_tree().physics_frame
		if (is_arena and game.wave < 1) or (not is_arena and not game.driving()):
			shutdown(3)
			return
		print("Riftfall loaded ", game.district(), " in ", state, ". FPS ", Engine.get_frames_per_second())
		menu("title")
		await get_tree().process_frame
	print("Riftfall smoke test passed.")
	shutdown()
