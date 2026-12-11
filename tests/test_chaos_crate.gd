extends SceneTree
## Checks the CHAOS CRATE: the dice (never frame 1, never with the setting
## off, the same answer for the same seed, about 1 in 4 frames), then in
## the game: with the chance forced to 100% the crate's piece lands at a
## spot the placement checks allow (no wall, no other piece), is owned by
## nobody (grey flag, a warning sign), gives no TRAPPED! points, and the
## frame still rolls to the end. With the setting off, no crate.
##   godot --headless --fixed-fps 120 --script res://tests/test_chaos_crate.gd

var game: Node
var _fails := 0
var _step := 0
var _ticks := 0
var _hold := 0
var _spot := Vector2.ZERO


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	_rules()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _rules() -> void:
	check("never on frame 1", ChaosCrate.roll(123, 1, true, 1.0).is_empty())
	check("never with the setting off", ChaosCrate.roll(123, 4, false, 1.0).is_empty())
	var a := ChaosCrate.roll(123, 4, true, 1.0)
	check("a forced crate holds a piece", not a.is_empty() and ChaosCrate.pieces().has(a.id))
	check("same seed, same crate", ChaosCrate.roll(123, 4, true, 1.0) == a)
	var hits := 0
	for s in 400:
		if not ChaosCrate.roll(s, 3, true).is_empty():
			hits += 1
	check("about 1 frame in 4 gets a crate (%d of 400)" % hits, hits > 60 and hits < 140)
	for id in ChaosCrate.pieces():
		if PieceCatalog.is_track(id) or PieceCatalog.is_bomb(id) or PieceCatalog.parts(id) != 1:
			check("crates only hold ordinary pieces (%s)" % id, false)


## Hold marble `p` right on top of the lane spot `pos`.
func hold_on(p: int, pos: Vector2) -> void:
	var m: Marble = game.marbles[p]
	m.global_position = game.builder.lane_xform(pos, 0.0, 0.35).origin
	m.linear_velocity = Vector3.ZERO


func _chaos_entries() -> Array:
	return game.builder.placed.filter(func(e): return e.by == CourseBuilder.NOBODY)


func _process(_delta: float) -> bool:
	_ticks += 1
	if _ticks > 120 * 150:
		check("finished in time", false)
		return _done()
	match _step:
		0:
			if game.state == game.State.MENU:
				game._on_play_requested()
			if game.state == game.State.WAITING:
				game.auto_how_to_play = false
				game.settings.strike_replay = false
				game.settings.chaos_crate = false
				game.chaos_chance = 1.0
				game.draft_time = 2.0
				game.build_time = 3.0
				game.frame = 2
				game._prepare_roll()
				game._start_draft()
				_step = 1
		1:
			# Setting off: everyone builds, no crate.
			if game.state == game.State.COUNTDOWN:
				check("setting off: no crate", _chaos_entries().is_empty() and game.last_chaos.is_empty())
				game.settings.chaos_crate = true
				game.builder.clear()
				game._prepare_roll()
				game._start_draft()
				_step = 2
		2:
			if game.state == game.State.COUNTDOWN:
				var mine := _chaos_entries()
				check("setting on (and forced): one crate", mine.size() == 1)
				if mine.size() != 1:
					return _done()
				var e: Dictionary = mine[0]
				print("  (crate piece: %s at %s)" % [e.id, e.pos])
				check("the spot passes the placement checks (no wall, no piece)",
						game.builder.why_blocked(e.id, e.pos, e.angle, e) == "")
				check("it's inside the build area", game.builder.clamp_pos(e.pos) == e.pos)
				var flag: Node = e.node.get_node_or_null("OwnerFlag")
				check("it has a grey nobody's flag", flag != null)
				check("it has a warning sign", e.node.get_node_or_null("WarningSign") != null)
				if "placed_by" in e.node:
					check("the piece knocks out for nobody", e.node.placed_by == -1)
				check("the crate is falling", game.builder.get_node_or_null("ChaosCrate") != null)
				check("the host remembers it for this frame", game.last_chaos.get("frame", 0) == game.frame)
				# Clear away the players' own pieces, so any trap could only
				# come from a chaos crate's piece.
				for i in range(game.builder.placed.size() - 1, -1, -1):
					var p: Dictionary = game.builder.placed[i]
					if p.by != CourseBuilder.NOBODY:
						p.node.queue_free()
						game.builder.placed.remove_at(i)
				# A second crate with a known solid piece, so the touch test
				# below works whatever the dice picked.
				var post = ChaosCrate.find_spot(game.builder, {"id": "bumper_post", "along": 0.5, "x": 0.0, "angle": 0.0})
				check("a second crate finds a free spot", post != null)
				if post == null:
					return _done()
				check("and drops", ChaosCrate.drop(game.builder, post.id, post.pos, post.angle))
				_spot = post.pos
				_step = 3
		3:
			if game.state == game.State.ROLLING:
				check("the crates opened (the pieces are showing)", _chaos_entries().all(func(e): return e.node.visible))
				_hold = 0
				_step = 4
		4:
			# P1's marble sits on the chaos piece, then falls off the track.
			hold_on(0, _spot)
			_hold += 1
			if _hold == 10:
				check("touching it counts as nobody's piece",
						game._piece_owner_touching(game.marbles[0]) == CourseBuilder.NOBODY)
				var m: Marble = game.marbles[0]
				m.global_position = Vector3(m.global_position.x, game.out_of_bounds_y - 1.0, m.global_position.z)
				_step = 5
		5:
			if game.state != game.State.ROLLING:
				check("the frame rolled to the end", game.state in [game.State.RESULTS, game.State.MATCH_OVER, game.State.REPLAY])
				check("P1 wasn't trapped by anyone", game.marbles[0].trapped_by == -1)
				var traps: Array = game.last_result.get("traps", [])
				check("no trap points for anyone", traps.all(func(t): return t == 0))
				check("no TRAPPER counted", game.match_stats.trapped.all(func(t): return t == 0))
				return _done()
	return false


func _done() -> bool:
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
