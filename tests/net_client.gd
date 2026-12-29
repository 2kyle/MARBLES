extends SceneTree
## Online test, client side (see net_host.gd). Joins 127.0.0.1, steers the
## draft pointer onto a card with fake key presses, and after two frames
## checks this copy of the game matches what the host printed.
## With "-- replay" (the host makes a strike in frame 1) it checks it
## watches the host's strike replay: bars on, pins moving, then the scores.
## With "-- island" (see net_host.gd) it flies the host's biplane and checks
## it sees the plane, the LAP! coins, its run, the ghost and the run board,
## and its SKEE-JUMP game: pop-ups, coins, the achievement and HIGH SCORES.

var game: Node
var _fails := 0
var _ticks := 0
var _draft_ticks := 0
var _result_frames := {}
var _quit_at := -1
var _hub_seen := false
var _lean_on := false
var _steam_mode := OS.get_cmdline_user_args().has("steam")
var _replay_mode := OS.get_cmdline_user_args().has("replay")
var _haunt_seen := false
var _replay_ticks := 0
var _replay_progress := 0.0
var _pin_path := 0.0
var _pin_last := Vector3.ZERO
var _left_replay_to := -1
var _island_mode := OS.get_cmdline_user_args().has("island")
var _seen := {}
var _coins_before := -1
var _best_before := 0.0
var _skee_before := 0
var fake: Object


func _initialize() -> void:
	TimeTrial.ghost_path = "user://test_ghost_net_client.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TimeTrial.ghost_path))
	game = load("res://scenes/main.tscn").instantiate()
	if _steam_mode:
		fake = load("res://tests/fake_steam.gd").new()
		fake.nick = "Guesty"
		game.steam_backend = fake
	Achievements.save_path = "user://test_achievements_client.cfg"
	Achievements.reset()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print("CLIENT " + ("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _process(_delta: float) -> bool:
	_ticks += 1
	if _ticks == 30:
		if _steam_mode:
			# What Steam does when you accept a friend's invite.
			fake.join_requested.emit(fake.LOBBY_BASE + fake.PORT, fake.HOST_ID)
		else:
			# A closet name for this test only (see net_host.gd).
			var saved_name: String = game.profiles.raw_name(0)
			game.profiles.set_player_name(0, "GUESTY")
			game._on_join_requested("127.0.0.1")
			game.profiles.set_player_name(0, saved_name)
	if _ticks == 120 and _steam_mode:
		check("accepting the invite joined the game over Steam", game.net.is_client() and game.net.over_steam)
	if _ticks > 120 * 200:
		print("CLIENT timed out in state %d" % game.state)
		return _finish()
	if _quit_at > 0 and _ticks >= _quit_at:
		return _finish()
	if _island_mode:
		return _island_step()
	if game.state == game.State.HUB and not _hub_seen:
		_hub_seen = true
		check("joining puts me on the host's island", game.net.is_client())
		if not _steam_mode:
			# Pick a new name in the closet while on the island.
			game.net.send_pname("PAL")
		Input.action_press(Controls.action_name(0, "forward"))
		_lean_on = true
	if _lean_on and game.state != game.State.HUB:
		Input.action_release(Controls.action_name(0, "forward"))
		_lean_on = false
	if game.state == game.State.DRAFT:
		# Push the pointer up onto the cards, then grab.
		_draft_ticks += 1
		var up := Controls.action_name(0, "forward")
		var grab := Controls.action_name(0, "confirm")
		if _draft_ticks == 20:
			Input.action_press(up)
		elif _draft_ticks == 80:
			Input.action_release(up)
		elif _draft_ticks % 20 == 0 and _draft_ticks > 80:
			Input.action_press(grab)
		elif _draft_ticks % 20 == 2:
			Input.action_release(grab)
	else:
		_draft_ticks = 0
	if game.haunt._used.has(0):
		_haunt_seen = true
	if game.state == game.State.REPLAY:
		_replay_ticks += 1
		_replay_progress = maxf(_replay_progress, game.replay_progress())
		# The host moves the pins back through the strike; they move here too.
		var pin_at: Vector3 = game.rack.pins[0].global_position
		if _replay_ticks > 1:
			_pin_path += pin_at.distance_to(_pin_last)
		_pin_last = pin_at
		if _replay_ticks == 60:
			# A guest's key doesn't skip: only the host can.
			var key := InputEventKey.new()
			key.keycode = KEY_X
			key.pressed = true
			game._unhandled_input(key)
			check("a guest's key press doesn't skip the replay", game.state == game.State.REPLAY)
	elif _replay_ticks > 0 and _left_replay_to < 0:
		_left_replay_to = game.state
	if game.state == game.State.RESULTS and not _result_frames.has(game.frame):
		_result_frames[game.frame] = true
		print("CLIENT frame %d totals %s pieces %d gold %d double %s crown %d" % [game.frame, game.totals, game.builder.placed.size(), game.rack.golden, game.last_result.has("double"), game.crown_player])
		if game.frame == 1:
			check("I'm seat 2", game.net.my_seat == 1)
			check("3 seats, seat 3 shown as a bot", game.player_count == 3 and game.seat_name(2) == "BOT" and game.is_bot(2))
			if not _steam_mode:
				check("my screen shows everyone's closet names " + str([game.seat_name(0), game.seat_name(1)]),
						game.seat_name(0) == "HOSTY" and game.seat_name(1) == "PAL")
		if game.frame == 2:
			_quit_at = _ticks + 120
	return false


## "-- island": watch for everything the host's island test does.
func _island_step() -> bool:
	if game.state != game.State.HUB or not game.net.is_client():
		return false
	var hub: Hub = game.hub
	var me: int = game.net.my_seat
	if _coins_before < 0:
		_coins_before = game.profiles.coins(0)
		_best_before = game.profiles.best_run(0)
		game.profiles.seats[0].best_run = 0.0
		_skee_before = game.profiles.skee_best(0)
		game.profiles.seats[0].skee_best = 0
	var right := Controls.action_name(0, "right")
	if me < hub.marbles.size() and hub.plane.pilot == hub.marbles[me]:
		_seen["flying"] = true
		Input.action_press(right)
		if hub.to_local(hub.plane.global_position).y > 5.0 and not (hub.plane.get_node("Sign") as Node3D).visible:
			_seen["plane moves"] = true
		if hub.plane._pointer.visible and hub.plane.race_text().begins_with("SKY RINGS"):
			_seen["ring arrow"] = true
	else:
		Input.action_release(right)
	if game.profiles.coins(0) == _coins_before + Biplane.RING_COINS:
		_seen["lap coins"] = true
	if hub.plane.best_lap > 21.0:
		_seen["lap"] = true
	if hub.trial.just_finished(me) > 0.0:
		_seen["finish clock"] = true
	if is_equal_approx(game.profiles.best_run(0), 8.5):
		_seen["my best"] = true
	if hub.trial.ghost_racing() and hub.trial.ghost_name == "P2":
		_seen["ghost"] = true
	if hub.trial._board.text.contains("8.50"):
		_seen["board"] = true
	var skee := hub.sports.skee
	if skee._board.text.contains("SCORE 100") and skee._board.text.begins_with("P%d" % (me + 1)):
		_seen["skee ball"] = true
	if game.profiles.skee_best(0) == 300 and Achievements.has("PERFECT_300"):
		_seen["skee 300"] = true
	if game.profiles.coins(0) == _coins_before + Biplane.RING_COINS + 30:
		_seen["skee coins"] = true
	if skee.scores_text().contains("300"):
		_seen["skee board"] = true
	if _seen.size() >= 13 or _ticks > 120 * 90:
		return _finish()
	return false


func _finish() -> bool:
	if _island_mode:
		check("I fly the host's biplane", _seen.has("flying"))
		check("I see the plane take off with me in it", _seen.has("plane moves"))
		check("I see the arrow to the next ring and the SKY RINGS line", _seen.has("ring arrow"))
		check("I see the LAP!", _seen.has("lap"))
		check("a lap pays me %d coins on my computer" % Biplane.RING_COINS, _seen.has("lap coins"))
		check("my TIME TRIAL clock shows FINISH", _seen.has("finish clock"))
		check("the host's timing of my run is saved as my best", _seen.has("my best"))
		check("the host's ghost races on my screen", _seen.has("ghost"))
		check("my RUN RECORDS board shows my run", _seen.has("board"))
		check("I see my SKEE-JUMP balls land on the machine's scoreboard", _seen.has("skee ball"))
		check("my perfect 300 is saved and unlocks PERFECT 300", _seen.has("skee 300"))
		check("a 300 game pays me 30 coins on my computer", _seen.has("skee coins"))
		check("my HIGH SCORES board shows my 300", _seen.has("skee board"))
		check("the host's ghost isn't saved over mine",
				not FileAccess.file_exists(TimeTrial.ghost_path))
		# Leave this computer's save as it was.
		game.profiles.seats[0].best_run = _best_before
		game.profiles.seats[0].skee_best = _skee_before
		game.profiles.add_coins(0, _coins_before - game.profiles.coins(0))
		game.profiles.save_to_disk()
		print("CLIENT " + ("all passed" if _fails == 0 else "%d FAILED" % _fails))
		game.net.leave()
		quit(1 if _fails > 0 else 0)
		return true
	check("was on the island before the match", _hub_seen)
	check("saw two frames' results", _result_frames.size() >= 2)
	check("first-frame achievement on this computer too", Achievements.has("FIRST_FRAME"))
	check("saw the host's HAUNT", _haunt_seen)
	if _replay_mode:
		check("watched the host's strike replay (%.1fs)" % (_replay_ticks / 120.0), _replay_ticks > 120)
		check("the replay's red line moved along (%.2f)" % _replay_progress, _replay_progress > 0.5)
		check("the pins moved during the replay (%.2f m)" % _pin_path, _pin_path > 0.1)
		check("after the replay, on to the scores", _left_replay_to == game.State.RESULTS)
		check("the hint says only the host can skip", game.hud._replay_skip.text == "The host can skip")
	print("CLIENT " + ("all passed" if _fails == 0 else "%d FAILED" % _fails))
	game.net.leave()
	quit(1 if _fails > 0 else 0)
	return true
