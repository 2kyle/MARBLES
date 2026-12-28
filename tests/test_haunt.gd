extends SceneTree
## Checks HAUNT: the rules on their own (once a frame, not straight after
## falling, needs a piece and a rival still rolling, only your own pieces),
## then in the game: P1 falls off, presses hop, and the marble by P1's piece
## gets shoved while one far away doesn't; the ghosts show; falling off
## after a haunt is a trap for P1; a bot haunts by itself; and it's off
## with the setting off and in the daily challenge.
##   godot --headless --fixed-fps 120 --script res://tests/test_haunt.gd

## The same plain straight track every time, so the pieces always fit.
const TRACK := [{"len": 40.0, "turn": 0.0, "grade": 0.25}, {"len": 14.0, "turn": 60.0, "grade": 0.22}]
const NEAR := Vector2(0, -12)
const FAR := Vector2(0, -24)

var game: Node
var _fails := 0
var _step := 0
var _wait := 0
var _ticks := 0


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


## Rules only, on the marbles and pieces of a real match.
func _rules() -> void:
	var h := Haunt.new()
	var ms: Array = game.marbles
	var placed: Array = game.builder.placed
	check("can't haunt while still rolling", not h.ready(0, ms, placed, 5.0))
	ms[0].out = true
	h.watch(ms, 5.0)
	check("not the moment you fall", not h.ready(0, ms, placed, 5.0 + Haunt.WAIT * 0.5))
	check("a moment later you can", h.ready(0, ms, placed, 5.1 + Haunt.WAIT))
	check("not without a piece of your own", not h.ready(0, ms, placed.filter(func(e): return e.by != 0), 9.0))
	ms[1].arrived = true
	ms[2].out = true
	check("not when no rival is left rolling", not h.ready(0, ms, placed, 9.0))
	ms[1].arrived = false
	ms[2].out = false
	h.use(0)
	check("only once a frame", not h.ready(0, ms, placed, 9.0))
	h.reset_frame()
	h.watch(ms, 0.0)
	check("a new frame gives it back", h.ready(0, ms, placed, 1.0))
	ms[0].out = false


## Marble `p` at rest, `side` metres to the right of the piece at `pos`.
func put(p: int, pos: Vector2, side: float) -> void:
	var m: Marble = game.marbles[p]
	m.global_position = game.builder.lane_xform(pos + Vector2(side, 0), 0.0, 0.35).origin
	m.linear_velocity = Vector3.ZERO


func drop(p: int) -> void:
	var m: Marble = game.marbles[p]
	m.global_position = Vector3(m.global_position.x, game.out_of_bounds_y - 1.0, m.global_position.z)


func start_roll() -> void:
	game._prepare_roll()
	game._release_marbles()


## Seconds of game time, in ticks.
func pause(seconds: float) -> void:
	_wait = int(seconds * 120)


func _process(_delta: float) -> bool:
	_ticks += 1
	if _ticks > 120 * 60:
		check("finished in time (stuck on step %d)" % _step, false)
		return _done()
	if _step >= 2 and _step <= 5:
		# Hold P2 by P1's piece and P3 far from it until the haunt.
		if _step < 4:
			put(1, NEAR, 1.0)
		if _step < 5:
			put(2, FAR, 1.0)
	if _wait > 0:
		_wait -= 1
		return false
	match _step:
		0:
			if game.state == game.State.MENU:
				game.auto_how_to_play = false
				game.settings.strike_replay = false
				game.settings.haunt = true
				game.settings.player_count = 3
				game.settings.bot_count = 0
				game._on_play_requested()
			elif game.state == game.State.WAITING:
				var layout := [TrackGen.START.duplicate()] + TRACK.duplicate(true) + [TrackGen.FINISH.duplicate()]
				game.builder.clear()
				game._set_arena("beach", layout, Vector2.ZERO, 6.0)
				check("P1's and P2's pieces placed", game.builder.place("bumper_post", NEAR, 0.0, 0)
						and game.builder.place("bumper_post", FAR, 0.0, 1))
				start_roll()
				_rules()
				start_roll()
				_step = 1
		1:
			drop(0)
			_step = 2
			pause(0.1)
		2:
			check("P1 is out", game.marbles[0].out)
			check("no prompt straight away", not game.can_haunt(0))
			game._hop_latch[0] = true   # a panicky late hop
			_step = 3
			pause(Haunt.WAIT + 0.1)
		3:
			check("the late hop didn't waste it", game.can_haunt(0))
			check("the prompt shows, with the key", game.hud._haunt_tip.visible and "SPACE" in game.hud._haunt_tip.text)
			check("the key hints say Haunt", "Haunt" in game.hud._hints_key)
			check("P2 (still rolling) can't", not game.can_haunt(1))
			var hits := Haunt.targets(0, game.marbles, game.builder.placed)
			check("only the marble by P1's piece is in reach", hits.size() == 1 and hits[0].marble == game.marbles[1])
			game._hop_latch[0] = true
			_step = 4
			pause(0.05)
		4:
			var v: Vector3 = game.marbles[1].linear_velocity
			var lane: Transform3D = game._lane_frame(game.marbles[1].global_position)
			check("P2 is shoved away from the piece (%.1f m/s) and up (%.1f)" % [v.dot(lane.basis.x), v.y],
					v.dot(lane.basis.x) > 2.0 and v.y > 0.5)
			check("one ghost, on P1's piece", get_nodes_in_group("haunt_ghosts").size() == 1
					and get_first_node_in_group("haunt_ghosts").global_position.distance_to(
					game.builder.placed[0].node.global_position) < 0.1)
			check("it's used up, and the prompt goes", not game.can_haunt(0) and not game.hud._haunt_tip.visible)
			drop(1)
			_step = 5
			pause(0.05)
		5:
			check("falling off after a haunt is a trap for P1", game.marbles[1].trapped_by == 0)
			_step = 6
			pause(HauntGhost.LIFE + 0.2)
		6:
			check("the ghost is gone again", get_nodes_in_group("haunt_ghosts").is_empty())
			# Off with the switch, and in the daily challenge.
			start_roll()
			game.marbles[0].out = true
			_step = 7
			pause(Haunt.WAIT + 0.1)
		7:
			check("a new frame gives it back", game.can_haunt(0))
			game.daily_on = true
			check("never in the daily challenge", not game.can_haunt(0))
			game.daily_on = false
			game.settings.haunt = false
			start_roll()
			game.marbles[0].out = true
			_step = 8
			pause(Haunt.WAIT + 0.1)
		8:
			check("Settings > HAUNT switches it off", not game.can_haunt(0))
			game.settings.haunt = true
			# P1's seat becomes a bot that has fallen off.
			game.seat_kinds[0] = game.Seat.BOT
			game.bots[0] = game._new_bot(0)
			start_roll()
			game.marbles[0].out = true
			_step = 9
			pause(Haunt.WAIT + 1.0)
		9:
			check("a bot waits until someone is near", game.can_haunt(0))
			_step = 10
			pause(2.5)
		10:
			check("then haunts by itself", not game.can_haunt(0) and game.haunt._used.has(0))
			return _done()
	if _step in [9, 10]:
		put(1, NEAR if _step == 10 else FAR, 1.0)
		put(2, FAR, -1.0)
	return false


func _done() -> bool:
	print("ALL PASSED" if _fails == 0 else "%d FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
