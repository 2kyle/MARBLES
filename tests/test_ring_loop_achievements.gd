extends SceneTree
## Checks the LOOP THE LOOP, ACE PILOT and GHOSTBUSTER achievements:
##   - a marble rolled into a Loop-de-Loop in a match goes round and unlocks
##     LOOP THE LOOP (a bot doing it doesn't),
##   - a SKY RINGS lap under 20 seconds unlocks ACE PILOT (a slower one
##     doesn't),
##   - a TIME TRIAL run that beats the ghost by a second unlocks GHOSTBUSTER
##     (half a second isn't enough).
##   godot --headless --fixed-fps 120 --script res://tests/test_ring_loop_achievements.gd

const FixedTrack := preload("res://tests/fixed_track.gd")

var game: Node
var _t := 0
var _fails := 0
var _phase := 0
var _step_t := 0
var _loop: Node3D
var _looped := []
var _hook: Callable
var _ahead := []


func _initialize() -> void:
	Achievements.save_path = "user://test_ring_loop_achievements.cfg"
	Achievements.reset()
	TimeTrial.ghost_path = "user://test_ring_loop_ghost.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TimeTrial.ghost_path))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func check(what: String, ok: bool) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails += 1


## Roll marble `m` into the loop's way in, lined up and moving.
func _send_into_loop(m: Marble) -> void:
	var b := _loop.global_basis
	m.global_position = _loop.to_global(Vector3(-LoopDeLoop.SHIFT / 2.0, 0.3, 0.75))
	m.linear_velocity = -b.z.normalized() * 6.0
	m.angular_velocity = Vector3.ZERO


func _put_on_run(m: Marble, d: float, speed := 0.0) -> void:
	var c: Track = game.hub.trial.course
	var f := c.world_frame_at(d)
	m.global_position = f.origin + f.basis.y * 0.35
	m.linear_velocity = -f.basis.z * speed
	m.angular_velocity = Vector3.ZERO


func _physics_process(_d: float) -> bool:
	_t += 1
	_step_t += 1
	if _t == 2:
		for a in ["LOOP_THE_LOOP", "ACE_PILOT", "GHOSTBUSTER"]:
			var info := Achievements.info(a)
			check("%s is in the list (\"%s\")" % [a, info.get("name", "")], not info.is_empty())
			var icon := AchievementIcon.make(info, false, 64)
			root.add_child(icon)
			icon.queue_free()
		if game.state == game.State.MENU:
			game._on_play_requested()
		return false
	match _phase:
		0:
			# A match: put a Loop-de-Loop on the lane and start the roll.
			if _t < 30:   # let the match set up first
				return false
			# In a left bend, where marbles lose the most speed on the way in.
			FixedTrack.use(game, FixedTrack.left_bend())
			var b: CourseBuilder = game.builder
			check("a Loop-de-Loop can be placed", b.place("loop_de_loop", Vector2(0.0, -12.0), 0.0, 0))
			_loop = b.last_placed
			_hook = LoopDeLoop.on_looped
			check("the game listens for marbles going round loops", _hook.is_valid())
			LoopDeLoop.on_looped = func(m: Marble):
				_looped.append(m.player_id)
				_hook.call(m)
			print("  seats: ", game.seat_kinds.slice(0, game.player_count), " (players %d)" % game.player_count)
			game._start_countdown()
			_phase = 1
		1:
			if game.state != game.State.ROLLING:
				return false
			# The bot first, then a person.
			var bot := -1
			for p in game.player_count:
				if game.is_bot(p):
					bot = p
			if bot >= 0:
				_send_into_loop(game.marbles[bot])
			# Park P1 out of the way (so it doesn't roll in by itself) until
			# it's their turn.
			var p1: Marble = game.marbles[0]
			p1.freeze = true
			p1.global_position = _loop.to_global(Vector3(0.0, 6.0, 4.0))
			_phase = 2
			_step_t = 0
		2:
			if _step_t == 240:
				if _looped.is_empty():
					check("a bot goes round the loop (nobody went round)", false)
				else:
					check("a bot going round the loop doesn't unlock LOOP THE LOOP (looped: %s)" % [_looped],
							not Achievements.has("LOOP_THE_LOOP"))
				_looped.clear()
				game.marbles[0].freeze = false
				_send_into_loop(game.marbles[0])
			if _step_t == 480:
				check("P1's marble goes all the way round (looped: %s)" % [_looped], _looped.has(0))
				check("that unlocks LOOP THE LOOP", Achievements.has("LOOP_THE_LOOP"))
				LoopDeLoop.on_looped = _hook
				# On to the island.
				game.settings.player_count = 1
				game._enter_hub()
				_phase = 3
				_step_t = 0
		3:
			if _step_t < 5:
				return false
			var hub: Hub = game.hub
			var m: Marble = hub.marbles[0]
			game._on_rings_finished(m, 26.0)
			check("a 26 s SKY RINGS lap (no boost) isn't enough for ACE PILOT", not Achievements.has("ACE_PILOT"))
			game._on_rings_finished(m, 18.5)
			check("an 18.5 s lap unlocks ACE PILOT", Achievements.has("ACE_PILOT"))
			# The ghost: a slow ghost (just half a second behind) first.
			hub.trial.beat_ghost.connect(func(_p, ahead): _ahead.append(ahead))
			hub.trial.beat_ghost.emit(0, 0.5)
			check("beating the ghost by half a second isn't enough", not Achievements.has("GHOSTBUSTER"))
			# A slow ghost (a minute for the run), then a real run.
			hub.trial.set_ghost(PackedVector3Array([Vector3.ZERO, Vector3.ONE]), 60.0, "SLOWPOKE")
			_put_on_run(m, TimeTrial.START_AT + 0.2, 3.0)
			_ahead.clear()
			_phase = 4
			_step_t = 0
		4:
			# Steer down the middle like a player would, and hop the gap.
			var hub: Hub = game.hub
			var m: Marble = hub.marbles[0]
			var c: Track = hub.trial.course
			var d := c.distance_of(m.global_position)
			var f := c.world_frame_at(d)
			var side := (m.global_position - f.origin).dot(f.basis.x)
			m.lane_basis = f.basis
			m.lean = Vector2(clampf(-side * 1.5, -1.0, 1.0), -1.0)
			for g in c.gaps:
				if d > g[0] - 1.6 and d < g[0] - 0.4:
					m.request_hop()
			if not _ahead.is_empty():
				check("a run that beats a slow ghost says by how much (%.1fs)" % _ahead[0], _ahead[0] > 1.0)
				check("beating the ghost by over a second unlocks GHOSTBUSTER", Achievements.has("GHOSTBUSTER"))
				_done()
				return true
			if _step_t > 120 * 40:
				check("a real run down the practice run beats the ghost (never finished, at %.1f m of %.1f)" % [d, c.length()], false)
				_done()
				return true
	return false


func _done() -> void:
	Achievements.reset()
	print("ALL PASSED" if _fails == 0 else "%d ring and loop achievement checks FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
