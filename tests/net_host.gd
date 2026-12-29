extends SceneTree
## Online test, host side. Run together with net_client.gd (see
## tests/run_net_test.sh): hosts a game with one bot, waits for the client on
## the island, readies both up, plays three frames (a bot takes over when
## the client leaves) and checks everyone goes back to the island.
## With "-- steam" it plays over a stand-in for Steam (tests/fake_steam.gd):
## a Steam lobby, a friend invite, rich presence and achievements.
## With "-- replay" it knocks every pin down for the host in frame 1, so the
## strike replay plays online (the client checks it watches it too).
## With "-- island" it stays on the island instead of playing a match: the
## friend flies the biplane and clears the SKY RINGS, and sets a TIME TRIAL
## run that becomes everyone's ghost and goes up on the RUN RECORDS board,
## then rolls a perfect 300 at SKEE-JUMP that goes up on the HIGH SCORES
## board (the client checks it sees all that on its own screen).

var game: Node
var _fails := 0
var _ticks := 0
var _started := false
var _frames := 0
var _client_picked_early := false
var _left_seen := false
var _ready_at := -1
var _guest_start := Vector3.ZERO
var _back_at := -1
var _steam_mode := OS.get_cmdline_user_args().has("steam")
var _replay_mode := OS.get_cmdline_user_args().has("replay")
var _island_mode := OS.get_cmdline_user_args().has("island")
var _island_at := -1
var _best_back := false
var _board_ok := false
var _skee_back := false
var _skee_board_ok := false
var _knocked := false
var _haunted := false
var _replay_seen := false
var fake: Object


func _initialize() -> void:
	TimeTrial.ghost_path = "user://test_ghost_net_host.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TimeTrial.ghost_path))
	game = load("res://scenes/main.tscn").instantiate()
	if _steam_mode:
		fake = load("res://tests/fake_steam.gd").new()
		fake.my_id = fake.HOST_ID
		fake.nick = "Hosty"
		game.steam_backend = fake
	Achievements.save_path = "user://test_achievements_host.cfg"
	Achievements.reset()
	root.add_child(game)
	game.draft_time = 8.0
	game.build_time = 12.0


func check(what: String, ok: bool) -> void:
	print("HOST " + ("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _process(_delta: float) -> bool:
	_ticks += 1
	if _ticks == 2:
		game.settings.bot_count = 1
		game.settings.frames_per_match = 3
		# A closet name for this test only: the game copies it when hosting,
		# then this computer's own name goes straight back.
		var saved_name: String = game.profiles.raw_name(0)
		game.profiles.set_player_name(0, "HOSTY")
		if _steam_mode:
			game._on_steam_host_requested()
		else:
			game._on_host_requested()
		game.profiles.set_player_name(0, saved_name)
	if _ticks == 10:
		check("hosting", game.net.is_host())
		if _steam_mode:
			check("Steam lobby made and friends can join from the friends list",
					fake.presence.get("connect", "").begins_with("+connect_lobby"))
			game.menu.invite_requested.emit()
			check("INVITE STEAM FRIENDS opens Steam's invite list", fake.invite_dialogs == 1)
	if _ticks > 120 * 240:
		print("HOST timed out in state %d" % game.state)
		return _finish()
	if _island_mode:
		return _island_step()
	if not _started:
		if _ready_at < 0 and game.net.humans() == 2 and game.net.lobby.size() == 3:
			check("lobby: host, player, bot " + str(game.net.lobby.map(func(s): return s.kind)),
					game.net.lobby.map(func(s): return s.kind) == ["host", "player", "bot"])
			if _steam_mode:
				check("Steam names in the lobby " + str(game.net.lobby.map(func(s): return s.get("nick", ""))),
						game.net.lobby[0].nick == "Hosty" and game.net.lobby[1].nick == "Guesty")
			if not _steam_mode:
				# (The friend may have already renamed to PAL, see below.)
				check("closet names in the lobby " + str(game.net.lobby.map(func(s): return s.get("pname", ""))),
						game.net.lobby[0].pname == "HOSTY" and game.net.lobby[1].pname in ["GUESTY", "PAL"])
			check("hosting puts us on the island", game.state == game.State.HUB)
			check("the friend's marble appeared on the island", game.hub.marbles.size() == 2)
			_guest_start = game.hub.marbles[1].global_position
			_ready_at = _ticks + 240
		elif _ready_at > 0 and _ticks == _ready_at:
			if not _steam_mode:
				check("the friend renamed in their closet and the lobby has it", game.net.lobby[1].pname == "PAL")
				check("island name tags show closet names " + str(game._hub_names()),
						game._hub_names()[0].begins_with("HOSTY") and game._hub_names()[1].begins_with("PAL"))
			var moved: float = game.hub.marbles[1].global_position.distance_to(_guest_start)
			check("the friend rolls their own marble around the island (%.1f m)" % moved, moved > 1.0)
			game._on_hub_play(0)
			check("one ready isn't enough", game._ready_countdown < 0.0 and game.state == game.State.HUB)
			game._on_hub_play(1)
			check("everyone ready starts the countdown", game._ready_countdown > 0.0)
		elif _ready_at > 0 and _ticks > _ready_at and game.state != game.State.HUB:
			_started = true
			if _steam_mode:
				check("nobody can join the Steam lobby mid-match", not fake.joinable)
			check("3 seats: me, remote, bot", game.player_count == 3 and game.seat_kinds == [0, 2, 1, 0])
			if not _steam_mode:
				check("match names are closet names " + str([game.seat_name(0), game.seat_name(1), game.seat_name(2)]),
						[game.seat_name(0), game.seat_name(1), game.seat_name(2)] == ["HOSTY", "PAL", "BOT"])
		return false
	if _back_at > 0:
		if _ticks == _back_at:
			check("after the match everyone goes back to the island", game.state == game.State.HUB)
			if _steam_mode:
				check("friends can join again on the island", fake.joinable)
			return _finish()
		return false
	match game.state:
		game.State.ROLLING:
			if not _haunted and game.frame == 1 and game._roll_time > 1.0:
				_haunted = true
				game._haunt(0)   # HAUNT: the client checks it hears about it
			if _replay_mode and not _knocked and game.frame == 1 and game._roll_time > 1.0:
				_knocked = true
				for pin in game.rack.pins:
					pin.credited_to = 0
					var t: Transform3D = pin.global_transform
					pin.global_transform = Transform3D(t.basis.rotated(Vector3.RIGHT, PI / 2), t.origin + Vector3(0, -0.3, 0))
					pin.linear_velocity = Vector3(0, 0, -1)
		game.State.REPLAY:
			_replay_seen = true
		game.State.DRAFT:
			if game.draft_build.picks[1] != "" and game._phase_left > 1.0:
				_client_picked_early = true
		game.State.WAITING, game.State.RESULTS, game.State.MATCH_OVER:
			if _ticks % 90 == 0:
				if game.state != game.State.WAITING:
					_frames += 1
					print("HOST frame %d totals %s pieces %d gold %d double %s crown %d" % [game.frame, game.totals, game.builder.placed.size(), game.rack.golden, game.last_result.has("double"), game.crown_player])
					if _frames == 3:
						check("played all 3 frames to the end", game.state == game.State.MATCH_OVER)
						_back_at = _ticks + 60
						game.request_next()
						return false
				game.request_next()
	if not _left_seen and game.net.lobby.size() == 3 and game.net.lobby[1].get("left", false):
		_left_seen = true
		check("client's seat handed to a bot", game.is_bot(1))
	return false


## "-- island": the friend flies the plane and sets a run, all on the island.
func _island_step() -> bool:
	var hub: Hub = game.hub
	if _island_at < 0:
		if game.state == game.State.HUB and game.net.humans() == 2 and hub.marbles.size() == 2:
			_island_at = _ticks
		return false
	var t := _ticks - _island_at
	if t > 840:
		if t in [960, 1000, 1040] and hub.marbles.size() > 1:
			# The friend's SKEE-JUMP game: three balls in the 100 strip.
			hub.sports.skee._score(hub.marbles[1], 3.6)
		if game.net.lobby.size() > 1 and game.net.lobby[1].get("skee", 0) == 300:
			_skee_back = true
		if hub.sports.skee.scores_text().contains("300"):
			_skee_board_ok = true
		# The friend's computer sends their best back; they leave once
		# they've seen everything.
		if is_equal_approx(game.net.lobby[1].get("best", 0.0) if game.net.lobby.size() > 1 else 0.0, 8.5):
			_best_back = true
		if hub.trial._board.text.contains("8.50"):
			_board_ok = true
		if game.net.humans() < 2 or t > 120 * 60:
			check("the friend's best run came back from their computer", _best_back)
			check("the RUN RECORDS board shows it", _board_ok)
			check("the friend's SKEE-JUMP 300 came back from their computer", _skee_back)
			check("the HIGH SCORES board shows it", _skee_board_ok)
			print("HOST " + ("all passed" if _fails == 0 else "%d FAILED" % _fails))
			quit(1 if _fails > 0 else 0)
			return true
		return false
	if hub.marbles.size() < 2:
		check("the friend stayed on the island", false)
		quit(1)
		return true
	var guest: Marble = hub.marbles[1]
	if t == 120:
		# Roll the friend's marble into the cockpit.
		guest.global_position = hub.plane.global_transform * Vector3(0, 0.7, 0.4)
	elif t == 240:
		check("the friend's marble climbed into the biplane", hub.plane.pilot == guest)
	elif t == 720:
		check("the friend steers the plane with their stick (%.2f)" % hub.plane.steer.x, hub.plane.steer.x > 0.5)
		check("the plane took off", hub.to_local(hub.plane.global_position).y > 5.0)
		# A lap of the rings (flying all eight takes a minute; see sim_plane.gd).
		hub.plane.show_lap(21.5)
		hub.plane.rings_finished.emit(guest, 21.5)
	elif t == 840:
		hub.plane.bail()
		# The friend's TIME TRIAL run, down the middle of the practice run.
		var trial := hub.trial
		var samples := PackedVector3Array()
		var len := trial.course.length()
		var steps := int(8.5 / TimeTrial.GHOST_STEP)
		for k in steps + 1:
			samples.append(trial._to_course(trial.course.world_frame_at(len * k / steps).origin + Vector3.UP * 0.3))
		trial.set_ghost(samples, 8.5, "P2")
		trial._last[1] = 8.5   # the clock shows FINISH for a moment
		trial._last_age[1] = 0.0
		game._on_run_finished(1, 8.5)
		trial._ghost_t = 0.0   # the ghost sets off, as when the next run starts
	return false


func _finish() -> bool:
	check("the client's stick and button picked a card in time", _client_picked_early)
	check("finished 3 frames", _frames == 3)
	check("a bot took over when the client left", _left_seen)
	if _replay_mode:
		check("the strike replay played in the online match", _replay_seen)
	var got := Achievements.unlocked_ids()
	check("achievements for a finished online match " + str(got),
			got.has("FIRST_FRAME") and got.has("FIRST_MATCH") and got.has("ONLINE_MATCH"))
	if _steam_mode:
		check("achievements sent to Steam " + str(fake.achievements.keys()),
				fake.achievements.has("FIRST_MATCH") and fake.achievements.has("ONLINE_MATCH"))
		check("rich presence says we are back on the island", fake.presence.get("status", "") == "On the island with friends")
	print("HOST " + ("all passed" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
	return true
