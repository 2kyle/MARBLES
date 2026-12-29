extends SceneTree
## Screenshot helper (not part of the game). Usage:
##   godot --script res://tests/shot.gd -- <out.png> <mode> [arg]
## Modes include title, draft, build, roll, podium, awards, wild, howto,
## hub, daily (the DAILY CHALLENGE page), dailyready (its ready screen)
## flags (placed pieces with their owners' flags) and trap (a TRAPPED BY P2!
## pop as P1's marble falls off P2's piece) and firstpick (LAST PICKS FIRST:
## the draft opening with P2's FIRST PICK badge), giant (the GIANT PINS
## rack, from the pin camera) and fog (a roll under the FOG rule), and
## skee (SKEE-JUMP: a perfect 300 and the HIGH SCORES board), tooeasy
## (every marble at the pins, every pin down: the TOO EASY! stamp), bars
## (the scoreboard after frame 3 with the POINTS BREAKDOWN BARS grown in)
## and chaos (a CHAOS CRATE bursting open, with another one still falling),
## and reactions (QUICK REACTIONS: all four players' picture bubbles over
## their marbles at the start gate), pieces (the PIECE GUIDE page) and
## picker (PLAY > PIECES, with a few pieces switched off) and history
## (CAREER STATS > RECENT MATCHES, with a made-up list, not saved) and
## gold (the GOLDEN PIN in the rack, close up) and finish (the BIG FINISH
## splash as the last frame's draft starts) and crown (CROWN BOUNTY: the
## leader at the start gate with the crown floating over them) and
## haunt (HAUNT: P1 is out and
## the ghosts pop out of their pieces; arg "tip" = the prompt just before).
var game: Node
var _t := 0
var out := "user://shot.png"
var mode := "match"
var arg := ""
var arg2 := ""
## Frame to take the picture on (later for screens that animate in).
var shot_at := 90

func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if a.size() > 1: mode = a[1]
	if a.size() > 2: arg = a[2]
	if a.size() > 3: arg2 = a[3]
	if mode == "awards": shot_at = 360
	if mode in ["wild", "finish"]: shot_at = 12
	if mode == "trap": shot_at = 40
	if mode == "haunt": shot_at = 48
	if mode == "firstpick": shot_at = 50
	if mode == "skee": shot_at = 75
	if mode == "tooeasy": shot_at = 11
	if mode == "bars": shot_at = 260
	if mode == "chaos": shot_at = 400
	if mode == "reactions": shot_at = 150
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.settings.graphics_auto = false   # software drawing is slow; keep the look fixed

func _process(_d: float) -> bool:
	_t += 1
	if _t == 3:
		_setup()
	if _t > 3 and _t < shot_at:
		_tick()
	if _t == shot_at:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out)
		print("saved ", out)
		return true
	return false

func _setup() -> void:
	# SYMBOLS=1 in front of the command turns PLAYER SYMBOLS on for the picture.
	if OS.get_environment("SYMBOLS") == "1":
		game.settings.player_symbols = true
		PlayerSymbols.enabled = true
	match mode:
		"title":
			if arg != "":
				game.force_theme = arg
				game._new_match()
				game.show_title()
		"match", "roll", "end", "draft", "firstpick", "return", "build", "podium", "awards", "wild", "flags", "trap", "giant", "fog", "tooeasy", "bars", "chaos", "reactions", "gold", "finish", "crown", "haunt":
			game.force_theme = arg
			if mode == "chaos":
				game._rng.seed = 11   # the same track every time
			game.settings.player_count = 2
			game.settings.bot_count = 2
			game._setup_local_seats()
			game._new_match()
			game.menu.close()
		"daily":
			# The DAILY CHALLENGE page on the title screen.
			game.settings.player_count = 2
			game.menu._push("daily")
		"pieces":
			# The PIECE GUIDE page (title > HOW TO PLAY > PIECE GUIDE).
			game.menu._push("howto")
			game.menu._push("pieces")
		"picker":
			# The PIECES page (title > PLAY > PIECES), with a few switched
			# off for the picture (not saved).
			game.settings.pieces_off = ["spinner", "trapdoor", "bomb"]
			game.menu._push("play")
			game.menu._push("piece_picker")
			var box: Control = game.menu._pages["piece_picker"].get_child(0).get_child(0)
			for c in box.get_children():
				if c is MainMenu.Stepper and c.caption == "SPINNER":
					c.grab_focus.call_deferred()   # scroll down to the faded OFF rows
		"history":
			# RECENT MATCHES with some made-up matches (not saved).
			var cols := ["ff5ca8", "ffd23f", "a66bff", "8be04e"]
			var games := [
				[["KYLE", 64], ["SAM", 71], ["BOT", 40]],
				[["KYLE", 88], ["SAM", 52], ["JO", 88], ["BOT", 31]],
				[["KYLE", 39]],
				[["KYLE", 55], ["SAM", 49]],
				[["KYLE", 102], ["BOT", 77], ["BOT3", 90]],
				[["KYLE", 47], ["P2", 61]],
			]
			game.profiles.history = []
			var t := int(Time.get_unix_time_from_datetime_string("2026-12-21T22:40:00"))
			for g in games.size():
				var pl := []
				for i in games[g].size():
					var who: String = games[g][i][0]
					pl.append({"name": who, "score": games[g][i][1], "color": cols[i],
							"bot": who.begins_with("BOT"), "me": i == 0})
				var kind: String = ["local", "local", "daily", "online", "local", "online"][g]
				game.profiles.record_history(pl, 3 if kind == "daily" else 5, kind, t - (games.size() - g) * 2700)
			game.menu._push("achievements")
			game.menu._push("stats")
			game.menu._push("history")
		"dailyready":
			# The ready screen of today's DAILY CHALLENGE (pieces already down).
			game.settings.player_count = 1
			game.auto_how_to_play = false
			game._on_daily_requested()
		"howto":
			# The HOW TO PLAY pop-up over a match; arg = step (0, 1 or 2).
			game.settings.player_count = 2
			game.settings.bot_count = 2
			game._setup_local_seats()
			game._new_match()
			game.menu.open_how_to_play()
			for i in int(arg):
				game.menu._howto_go(1)
		"hub", "casino", "crate", "bar", "skee":
			game.settings.player_count = 2 if mode == "casino" or mode == "skee" else 1
			game._enter_hub()

## Drop a chaos crate with piece `id` near the players' build cursors (so
## the camera sees it), `ahead` metres further down the track.
func _chaos_drop(id: String, ahead: float, x: float) -> void:
	var b: CourseBuilder = game.builder
	var at: Vector2 = b.clamp_pos(Vector2(x, game.draft_build.cursor_pos[0].y - ahead))
	for k in 12:
		var spot = b.nearest_free(id, b.clamp_pos(at + Vector2(0, -1.0 * k)), 0.0)
		if spot != null:
			ChaosCrate.drop(b, id, spot, 0.0)
			return
	print("no room for a chaos crate")

var _second_crate := false
var _cam_done := false
func _tick() -> void:
	match mode:
		"roll":
			if _t == 4:
				game._start_countdown()
		"reactions":
			if _t == 4:
				game._start_countdown()
			game._countdown = 5.0   # hold the countdown: everyone at the gate
			if _t == shot_at - 6:
				for p in game.player_count:
					game.reactions.show_reaction(p, p, game.player_colors[p])
					game.reactions._live[p].age = 0.6
		"end":
			if _t == 4:
				game.state = game.State.ROLLING
				for m in game.marbles:
					m.arrived = true
					m.freeze = true
					m.global_position = game.deck.to_global(Vector3(0, -2.4, -14 - m.player_id))
			if _t == 5:
				game.camera.snap_to(game.camera.target)
		"draft":
			if _t == 4:
				game._start_draft()
		"bars":
			# Frame 3's scoreboard: P4 got a strike and the race, P2 trapped
			# two marbles, P1 knocked a marble out.
			if _t == 4:
				game.frame = 3
				game.arrival_order = [3, 0, 2]
				game.sweep_player = 3
				game.last_result = Scoring.score_frame(4, [3, 0, 2],
						[3, 3, 3, 3, 3, 3, 0, 0, 2, 3], 3, [0], [1, 1])
				game.frame_points = [[4, 2, 6, 3], [1, 5, 2, 7], game.last_result.points.duplicate()]
				game.totals = [0, 0, 0, 0]
				for f in game.frame_points:
					for p in 4:
						game.totals[p] += f[p]
				game.state = game.State.RESULTS
		"giant":
			# GIANT PINS: the big rack, with the marbles just arrived.
			if _t == 4:
				game.wild = "giant_pins"
				game.rack.giant = true
				game.rack.reset()
				game._release_marbles()
				for m in game.marbles:
					m.freeze = true
					if m.player_id > 0:
						m.arrived = true
						m.global_position = game.deck.to_global(Vector3(m.player_id * 0.8 - 1.6, -2.4, -9))
			# P1 is still up the track, so the roll goes on; the pin camera
			# stays on the rack as if someone just arrived.
			game._last_arrival_time = game._roll_time
			if _t == 5:
				game.camera.snap_to(game.camera.target)
		"gold":
			# GOLDEN PIN: the rack with its gold pin, marbles just arrived.
			if _t == 4:
				game._release_marbles()
				for m in game.marbles:
					m.freeze = true
					if m.player_id > 0:
						m.arrived = true
						m.global_position = game.deck.to_global(Vector3(m.player_id * 0.8 - 1.6, -2.4, -9))
			game._last_arrival_time = game._roll_time
			if _t == 5:
				game.camera.snap_to(game.camera.target)
			if _t >= 6:
				# A closer look than the pin camera's.
				game.camera.set_process(false)
				game.camera.set_physics_process(false)
				game.camera.global_position = game.rack.to_global(Vector3(-0.6, 2.4, 4.2))
				game.camera.look_at(game.rack.to_global(Vector3(0, 0.6, -2.4)))
		"fog":
			# FOG: the marbles rolling with thick fog down the lane.
			if _t == 4:
				game.wild = "fog"
				game._start_countdown()
			game._update_fog(5.0)
		"firstpick":
			# LAST PICKS FIRST: P2 is last, so the draft opens with their
			# FIRST PICK badge while everyone else waits.
			if _t == 4:
				game.frame = 2
				game.totals = [9, 2, 7, 5]
				game._start_draft()
		"crown":
			# CROWN BOUNTY: P2 leads, so the crown floats over them.
			if _t == 4:
				game.settings.wild_frames = false
				game.settings.crown_bounty = true
				game.frame = 2
				game.totals = [9, 14, 7, 5]
				game._prepare_roll()
				game._release_marbles()
				for m in game.marbles:
					m.freeze = true   # hold them at the gate
			if _t >= 6:
				var mid: Vector3 = (game.marbles[1].global_position + game.marbles[2].global_position) / 2.0
				var ahead: Vector3 = -game.track.world_frame_at(1.0).basis.z
				game.camera.set_process(false)
				game.camera.set_physics_process(false)
				game.camera.global_position = mid + ahead * 3.6 + Vector3.UP * 1.7
				game.camera.look_at(mid + Vector3.UP * 0.35)
		"finish":
			# BIG FINISH: the last frame's splash (points count double).
			if _t == 4:
				game.settings.big_finish = true
				game.settings.wild_frames = false
				game.frame = game.frames_per_match
				game._prepare_roll()
				game._start_draft()
		"wild":
			# A WILD FRAME's splash as its draft starts (arg2 = rule id).
			if _t == 4:
				game.frame = 3
				game._prepare_roll()
				if arg2 != "":
					game.wild = arg2
				game._start_draft()
		"podium":
			if _t == 4:
				game.frame = game.frames_per_match
				game.totals = [40, 12, 77, 3]
				game.match_pins = [30, 10, 60, 3]
				game.match_bonus = [10, 2, 17, 0]
				game.state = game.State.MATCH_OVER
				game.coin_breakdown = Scoring.match_coins(game.match_pins, game.match_bonus, game.totals)
				game._show_podium()
			if _t == 6:
				game.camera.snap_to(game.camera.target)
			# arg2: seconds into the podium to show ("" = everyone landed,
			# "coins" = the coins screen).
			if arg2 == "":
				game.podium.age = 4.0
			elif arg2 == "coins":
				game.podium.age = 10.0
		"awards":
			# The MATCH AWARDS screen at the end of a match.
			if _t == 4:
				game.frame = game.frames_per_match
				game.totals = [40, 12, 77, 3]
				var st: MatchAwards = game.match_stats
				st.record_frame([10, 3, 7, 1], 0, {0: 13.8, 2: 11.2})
				st.record_frame([10, 2, 9, 0], 0, {0: 12.9})
				st.record_frame([4, 1, 10, 0], 2, {2: 10.6})
				st.record_blast(1, 3)
				st.record_trap(3)
				st.record_trap(3)
				game.awards = st.results(game.player_count)
				game.state = game.State.MATCH_OVER
				game._start_awards()
				game.awards_left = 999.0   # hold it for the picture
		"tooeasy":
			# Every marble made it and every pin fell: TOO EASY! stamp.
			if _t == 4:
				game.settings.strike_replay = false
				game.settings.too_easy = true
				game._prepare_roll()
				game._release_marbles()
				game.state = game.State.ROLLING
				for m in game.marbles:
					m.arrived = true
					m.freeze = true
					m.global_position = game.deck.to_global(Vector3(m.player_id * 0.9 - 1.35, -2.4, -14))
					game.arrival_order.append(m.player_id)
				for i in game.rack.pins.size():
					var pin = game.rack.pins[i]
					pin.credited_to = i % game.marbles.size()
					pin.fallen = true
					var t: Transform3D = pin.global_transform
					pin.global_transform = Transform3D(t.basis.rotated(Vector3.RIGHT, PI / 2), t.origin + Vector3(0, -0.3, 0))
					pin.freeze = true
				game.sweep_player = 0
			if _t == 5:
				game.camera.snap_to(game.camera.target)
			if _t == 8:
				game._finish_frame()
		"trap":
			# P1's marble goes over the edge off P2's pop bumper: TRAPPED BY P2!
			if _t == 4:
				game.builder.place("pop_bumper", Vector2(0.4, -6.0), 0.0, 1)
				game._prepare_roll()
				game._release_marbles()
			if _t > 4 and _t < 36:
				var m: Marble = game.marbles[0]
				var k := clampf((_t - 20) / 14.0, 0.0, 1.0)
				m.global_position = game.builder.lane_xform(Vector2(-0.2 - 2.2 * k, -6.0), 0.0, 0.35 - 1.4 * k).origin
				m.linear_velocity = Vector3.ZERO
				for o in game.marbles:
					if o != m:
						o.global_position = game.builder.lane_xform(Vector2(0.6 * o.player_id - 0.9, -2.0), 0.0, 0.35).origin
						o.linear_velocity = Vector3.ZERO
				game.traps.touch(0, game._piece_owner_touching(m), game._roll_time)
			if _t == 36:
				var m: Marble = game.marbles[0]
				game._show_trap(m.global_position + Vector3.DOWN * 1.6, game.traps.fell(0, game._roll_time))
		"haunt":
			# P1 fell off, and haunts two pieces with rivals right by them.
			var spots := [Vector2(-0.9, -6.0), Vector2(0.9, -8.5)]
			if _t == 4:
				game.builder.clear()
				for s in spots:
					game.builder.place("bumper_post", s, 0.0, 0)
				game._prepare_roll()
				game._release_marbles()
			if _t > 4:
				game._roll_time = _t * 0.05
				for m in game.marbles:
					m.linear_velocity = Vector3.ZERO
					var s: Vector2 = [Vector2.ZERO, spots[0] + Vector2(1.0, 0.6), spots[1] + Vector2(-1.0, 0.3), Vector2(0.2, -3.5)][m.player_id]
					m.global_position = game.builder.lane_xform(s, 0.0, 0.35).origin
				game.marbles[0].out = true
				game.marbles[0].visible = false
			if _t == 45 and arg2 != "tip":
				game._haunt(0)
		"flags":
			# Four players' pieces, each with its owner's little flag.
			if _t == 4:
				game._start_draft()
			if _t == 6:
				game._start_build()
			if _t == 8:
				var ids := ["spinner", "pop_bumper", "pendulum", "magnet"]
				for p in 4:
					var at := Vector2(-1.1 + 0.75 * p, -7.0 - 3.2 * p)
					var free = game.builder.nearest_free(ids[p], at, 0.0)
					game.builder.place(ids[p], free if free != null else at, 0.0, p)
		"build":
			if _t == 4:
				game._start_draft()
			if _t == 6:
				game._start_build()
		"chaos":
			# CHAOS CRATE: one crate has burst open (CHAOS CRATE! and the
			# warning sign over its piece), and a second is still falling.
			if _t == 4:
				game._start_draft()
			if _t == 6:
				game._start_build()
			if _t == 8:
				_chaos_drop("pendulum", 3.0, 0.6)
			var c: Node = game.builder.get_node_or_null("ChaosCrate")
			if _t > 8 and c != null and c.get("_opened") and not _second_crate:
				_second_crate = true
				_chaos_drop("pop_bumper", 7.0, -0.8)
				shot_at = _t + 5
		"return":
			# Look along the bowling end: lane, gutters, pit and ball return.
			if _t == 4:
				game.state = game.State.ROLLING
				for m in game.marbles:
					m.freeze = false
					m.visible = true
					m.global_position = game.deck.to_global(Vector3(m.player_id - 0.5, 0.5, -15))
			if _t >= 4:
				game.camera.set_process(false)
				game.camera.set_physics_process(false)
				game.camera.global_position = game.deck.to_global(Vector3(-3.5, 4.5, 6.0))
				game.camera.look_at(game.deck.to_global(Vector3(1.0, 0.0, -9.0)))
		"casino", "bar":
			var hub: Hub = game.hub
			if _t == 5:
				var at: Vector3 = hub.casino._seat(1) if mode == "casino" else CasinoIsland.BAR_PLATE
				hub.marbles[0].global_position = hub.casino.to_global(at + Vector3(0, 0.4, 0))
				hub.marbles[0].linear_velocity = Vector3.ZERO
				if mode == "casino":
					hub.marbles[1].global_position = hub.casino.to_global(hub.casino._seat(2) + Vector3(0, 0.4, 0))
			if _t == 30:
				game.profiles.add_coins(0, 100)
				if mode == "casino":
					hub.casino.blackjack.request_confirm(0)
				else:
					hub.casino.request_drink(0, hub.marbles[0])
			if _t >= 6:
				game.camera.set_process(false)
				game.camera.set_physics_process(false)
				var look: Vector3 = hub.casino.to_global(CasinoIsland.TABLE_POS if mode == "casino" else CasinoIsland.BAR_PLATE)
				var eye: Vector3 = look + hub.casino.global_basis * ((Vector3(0, 3.0, 3.2) if arg == "zoom" else Vector3(0, 5.5, 8.5)) if mode == "casino" else Vector3(-7, 4.5, 6))
				game.camera.global_position = eye
				game.camera.look_at(look + Vector3(0, 1, 0))
		"skee":
			# Just the pictures (show_ball / show_scores), so no coins or
			# scores are saved.
			var skee: SkeeJump = game.hub.sports.skee
			if _t == 5:
				skee.show_scores([["P1", 300], ["P2", 180], ["P3", 90]])
				game.hub.marbles[0].global_position = skee.to_global(Vector3(-6.5, 0.4, 0.4))
				game.hub.marbles[1].global_position = skee.to_global(Vector3(3.2, 0.4, 0.0))
				for m in game.hub.marbles:
					m.linear_velocity = Vector3.ZERO
			for k in 3:
				if _t == 30 + k * 18:
					skee.show_ball(0, 100, k + 1, 100 * (k + 1), skee.to_global(Vector3(-8.9, 0.1, 0.4 - k * 0.5)))
			if _t >= 6:
				game.camera.set_process(false)
				game.camera.set_physics_process(false)
				game.camera.global_position = skee.to_global(Vector3(5.5, 3.4, 5.2))
				game.camera.look_at(skee.to_global(Vector3(-5.0, 1.3, 0.2)))
		"crate":
			var hub: Hub = game.hub
			if _t == 5:
				game.profiles.add_coins(0, 300)
				hub.marbles[0].global_position = hub.casino.to_global(CasinoIsland.CRATE_PLATE + Vector3(0, 0.4, 0))
				hub.marbles[0].linear_velocity = Vector3.ZERO
			if _t == 40 and game.crate_screen.is_open():
				game.crate_screen.request_confirm()
