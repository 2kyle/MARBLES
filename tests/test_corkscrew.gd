extends SceneTree
## Checks the Corkscrew track card: it's a full turn that drops enough to
## pass under itself, only fits when bridges are allowed, its bridge leaves
## room underneath, no support post stabs through the track below, and
## marbles really roll all the way round it (instead of falling through).
##   godot --headless --fixed-fps 120 --script res://tests/test_corkscrew.gd

var game: Node
var _t := 0
var _fails := 0
var _from := 0.0   # where the corkscrew starts and ends, metres along
var _to := 0.0
var _best := {}    # furthest each marble got, metres along
var _skipped := {} # marbles that jumped past part of the spiral
var _rolled := false


func _initialize() -> void:
	Achievements.save_path = "user://test_achievements.cfg"
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _process(_d: float) -> bool:
	_t += 1
	if game.state == game.State.MENU:
		game._on_play_requested()
	if _t == 5:
		_setup()
		if _fails > 0:
			return _finish()
		game._start_countdown()
	if _t > 5 and game.state == game.State.ROLLING:
		_rolled = true
		for m in game.marbles:
			if m.out or m.arrived:
				continue
			var d: float = game.track.distance_of(m.global_position)
			var was: float = _best.get(m.player_id, 0.0)
			# A big jump forward inside the spiral means it dropped through
			# to the lower half instead of rolling round.
			if d > was + 6.0 and was > _from - 1.0 and was < _to:
				_skipped[m.player_id] = true
			_best[m.player_id] = maxf(was, d)
	elif _rolled:
		return _finish_roll()
	if _t > 120 * 90:
		_check(false, "the roll finished within 90 seconds")
		return _finish()
	return false


func _setup() -> void:
	# The shape itself.
	var c := TrackGen.corkscrew(1.0)
	_check(is_equal_approx(c.turn, 360.0) and is_equal_approx(TrackGen.corkscrew(-1.0).turn, -360.0),
			"a corkscrew turns all the way round, left or right")
	_check(c.len * c.grade >= TrackGen.OVERPASS + 1.0,
			"one turn drops %.1f m (needs %.1f m to pass under itself)" % [c.len * c.grade, TrackGen.OVERPASS])

	var b: CourseBuilder = game.builder
	var track: Track = game.track
	b.clear()
	_check(not track.has_bridge(), "a fresh random track never crosses itself")
	# A track with a gap doesn't do here: nobody hops, so a marble could drop
	# through the gap onto the spiral's lower half. A crowded one may have no
	# room for a spiral. Both are fine in the game, so deal another track.
	var spot = _find_spot()
	var tries := 0
	while (spot == null or not track.gaps.is_empty()) and tries < 20:
		game._new_match()
		spot = _find_spot()
		tries += 1
	var old_layout: Array = track.layout.duplicate(true)
	_check(spot != null, "the Corkscrew fits somewhere on the track")
	if spot == null:
		return
	var plan: Dictionary = b.ta_plan("track_corkscrew", spot, 0.0)
	_check(not TrackGen.fits(plan.layout, track.start_xz), "it only fits because bridges are allowed")
	var old_len := track.length()
	_check(b.place("track_corkscrew", spot, 0.0, 0), "placing it works")
	_check(track.length() - old_len > 30.0, "the track grew %.1f m" % (track.length() - old_len))
	_check(track.layout.size() > old_layout.size(), "the layout has the new spiral")
	_check(TrackGen.corkscrew_ranges(track.layout).size() == 1, "the layout marks one corkscrew")
	_from = track.ground_to_distance(plan.from)
	_to = track.ground_to_distance(plan.to)
	_check(track.has_bridge(), "the track now passes over itself")

	# Wherever two parts of the track are on top of each other, the top
	# one is high enough above the bottom one.
	var len := track.length()
	var worst := INF
	for i in floori(len):
		var a := track.frame_at(float(i)).origin
		for j in range(i + 15, floori(len)):
			var p := track.frame_at(float(j)).origin
			if Vector2(a.x - p.x, a.z - p.z).length() < track.lane_width + 0.6:
				worst = minf(worst, absf(a.y - p.y))
	_check(worst >= TrackGen.OVERPASS - 0.3, "the bridge is %.1f m above the track below" % worst)

	# Support posts never stab through the track below.
	var moved := 0
	var dropped := 0
	var count := maxi(1, floori(len / track.support_spacing))
	var stabs := 0
	for i in count:
		var d := track.support_spacing * (i + 0.5)
		for side in [-1.0, 1.0]:
			var top = track.support_top(d, side)
			if top == null:
				dropped += 1
				continue
			if top.distance_to(track.inner_post_top(d, side)) > 0.1:
				moved += 1
			if track.is_over_track(top, d):
				stabs += 1
	_check(stabs == 0, "no support post goes through the track below")
	_check(moved + dropped > 0, "posts under the bridge moved out (%d) or went (%d)" % [moved, dropped])
	print("corkscrew from %.1f m to %.1f m, track %.1f m long" % [_from, _to, len])


## The first place down the track with room for a Corkscrew, or null.
func _find_spot() -> Variant:
	var b: CourseBuilder = game.builder
	var spot = null
	var z := -14.0
	while spot == null and z > b.bottom_z():
		spot = b.nearest_free("track_corkscrew", Vector2(0, z), 0.0)
		z -= 4.0
	return spot


func _finish_roll() -> bool:
	var round := 0
	for p in _best:
		print("  P%d got to %.1f m%s" % [p + 1, _best[p], " (skipped part of the spiral)" if _skipped.has(p) else ""])
		if _best[p] > _to + 2.0 and not _skipped.has(p):
			round += 1
	_check(round > 0, "%d marbles rolled all the way round the corkscrew" % round)
	_check(_skipped.is_empty(), "no marble fell through the spiral to its lower half")
	return _finish()


func _finish() -> bool:
	print("ALL PASSED" if _fails == 0 else "%d corkscrew checks FAILED" % _fails)
	quit(1 if _fails > 0 else 0)
	return true
