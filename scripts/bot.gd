class_name MarbleBot
extends RefCounted
## A computer player for one seat. Every frame main.gd calls think(), and
## the bot answers the same way a person's controller would: a `lean`
## (stick direction) and the buttons it pressed this frame. So the referee
## treats bots exactly like players, locally and online (bots always run on
## the host).
##
## Draft: wanders over to a free card and grabs it.
## Build: picks a spot down the track that fits, slides there and drops.
## Roll: keeps to the middle of the lane, leans forward, steers round the
## pieces it spots, hops gaps, and backs out if it gets stuck.
## The hub: potters about and hops now and then.
##
## How good a bot is comes from its `level` (see SKILLS): better bots steer
## tighter, lean forward harder (so roll faster), rarely miss a hop, decide
## quicker, and put their pieces where the marbles actually roll.

## One row per difficulty. steer/damp: how hard it corrects toward the
## middle of the lane; wobble: sloppiness; push: forward lean (1 = flat out);
## miss: chance of fluffing a hop; think: how long it dithers (x normal);
## aim: 0 = drops pieces anywhere, 1 = right on the racing line; spot: chance
## of noticing each piece in its way in time to steer round it.
const SKILLS := [
	{"name": "EASY", "steer": 0.5, "damp": 0.15, "wobble": 0.6, "push": 0.4, "miss": 0.45, "think": 1.5, "aim": 0.0, "spot": 0.25},
	{"name": "NORMAL", "steer": 0.9, "damp": 0.35, "wobble": 0.25, "push": 0.6, "miss": 0.12, "think": 1.0, "aim": 0.3, "spot": 0.55},
	{"name": "HARD", "steer": 1.1, "damp": 0.45, "wobble": 0.1, "push": 0.85, "miss": 0.03, "think": 0.7, "aim": 0.6, "spot": 0.8},
	{"name": "EXPERT", "steer": 1.3, "damp": 0.55, "wobble": 0.03, "push": 0.95, "miss": 0.0, "think": 0.5, "aim": 0.8, "spot": 0.95},
]

## Pieces a bot steers round if it spots them: the ones that block the way,
## slow it down or knock it out. Boosters, ramps and loops are fun, so it
## rolls straight in.
const DODGE := ["angled_rail", "curve", "bumper_post", "pop_bumper", "spinner",
		"pendulum", "magnet", "gutter_cut", "carpet_strip", "washboard"]
## Easy to roll over the right way round, but a wall when turned to face
## the marbles.
const WALL_IF_TURNED := ["ramp_jump", "drop_step"]
## Clear space a bot wants between the middle of its marble and a piece.
const ELBOW_ROOM := 0.42
## Seconds without getting any further before a bot decides it's stuck (x
## its think time), how long it then backs up, and how long it sticks to
## the way round it picked.
const STUCK_AFTER := 0.8
const BACK_UP_TIME := 0.5
const WAY_ROUND_TIME := 1.4

var seat := 0
## 0 easy, 1 normal, 2 hard, 3 expert.
var level := 1
## The stick, as main.gd reads it: x = right, y = back (forward is -1).
var lean := Vector2.ZERO
## Buttons pressed this frame ("confirm", "rotate", ...).
var presses: Array = []
## Seconds a bot looks at the draft cards before moving (random in range),
## and how fast it moves its pointer (1 = as fast as a person can).
const DRAFT_THINK := Vector2(1.8, 3.6)
const DRAFT_POINTER_SPEED := 0.55

var _rng := RandomNumberGenerator.new()
var _last_state := -1
var _wait := 0.0
var _target_slot := -1
var _target_pos := Vector2.ZERO
var _target_part := -1
var _hop_wait := 0.0
var _wander := Vector3.ZERO
var _wander_time := 0.0
var _noise_t := 0.0
var _hover := 0.0
var _hover_need := 0.7
var _delta := 0.0
## Which pieces it has spotted this roll (piece node -> true or false).
var _spotted := {}
## Getting unstuck: the furthest it has got, seconds since it got further,
## how many times in a row it got stuck, and the way round it's trying.
var _best := 0.0
var _no_progress := 0.0
var _stuck_count := 0
var _back_up := 0.0
var _way_round := 0.0
var _way_x := 0.0
var _hop_due := false


func _init(p_seat: int) -> void:
	seat = p_seat
	_rng.seed = 1000 + p_seat * 77 + Time.get_ticks_usec()


## A random look for a bot, the same every time for a given seat, so each
## bot has its own personality.
static func look(seat: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + seat * 131
	var out := {}
	for slot in Cosmetics.SLOTS:
		var list := Cosmetics.items(slot)
		out[slot] = list[rng.randi() % list.size()]
	# Bots never go without eyes: that's half their charm.
	if out.eyes.id == "none":
		out.eyes = Cosmetics.EYES[0]
	return out


func think(game, delta: float) -> void:
	presses = []
	lean = Vector2.ZERO
	_delta = delta
	_noise_t += delta
	if game.state != _last_state:
		_last_state = game.state
		# In the draft, take a moment to look over the cards first.
		_wait = _rng.randf_range(DRAFT_THINK.x, DRAFT_THINK.y) if game.state == game.State.DRAFT \
				else _rng.randf_range(0.5, 1.4)
		_wait *= _skill().think
		_target_slot = -1
		_target_part = -1
		_spotted.clear()
		_best = 0.0
		_no_progress = 0.0
		_stuck_count = 0
		_back_up = 0.0
		_way_round = 0.0
		_hop_due = false
	_wait -= delta
	match game.state:
		game.State.DRAFT:
			_draft(game)
		game.State.BUILD:
			_build(game)
		game.State.COUNTDOWN, game.State.ROLLING:
			_roll(game, delta)
		game.State.HUB:
			_hub(game, delta)


func _draft(game) -> void:
	var db: DraftBuild = game.draft_build
	if db.picks.size() <= seat or db.picks[seat] != "" or _wait > 0.0:
		return
	if _target_slot == -1 or db.taken_by[_target_slot] != -1:
		var free := []
		for k in db.crate.size():
			if db.taken_by[k] == -1:
				free.append(k)
		if free.is_empty():
			return
		_target_slot = free[_rng.randi() % free.size()]
	var want := Vector2(_target_slot + 0.5, 0.5)
	var to: Vector2 = want - db.draft_pointer[seat]
	lean = (to * 2.5).limit_length(DRAFT_POINTER_SPEED)
	if db.hovered_slot(seat) == _target_slot and to.length() < 0.25:
		# Hover over the card for a moment, then grab it.
		_hover += _delta
		lean = Vector2.ZERO
		if _hover >= _hover_need:
			presses.append("confirm")
			_wait = 0.3
			_hover = 0.0
			_hover_need = _rng.randf_range(0.4, 1.1)
	else:
		_hover = 0.0


func _build(game) -> void:
	var db: DraftBuild = game.draft_build
	if db.has_placed.size() <= seat or db.has_placed[seat] or _wait > 0.0:
		return
	var builder: CourseBuilder = db.builder
	var id := db.current_id(seat)
	if _target_part != db.part[seat] or db.message[seat] == "Blocked":
		_target_part = db.part[seat]
		var from: Vector2 = db.cursor_pos[seat]
		# Better bots put pieces nearer the middle, where marbles roll.
		var spread: float = builder.half_width * (1.0 - 0.8 * _skill().aim)
		var guess := Vector2(_rng.randf_range(-spread, spread), from.y - _rng.randf_range(4.0, 22.0))
		if PieceCatalog.is_track(id):
			guess.x = 0.0
			if PieceCatalog.turns(id) and _rng.randf() < 0.5:
				presses.append("rotate")
		var spot = builder.nearest_free(id, builder.clamp_pos(guess), db.cursor_angle[seat])
		_target_pos = spot if spot != null else from
		db.message[seat] = ""
	var to: Vector2 = _target_pos - db.cursor_pos[seat]
	lean = (to * 1.5).limit_length(1.0)
	if to.length() < 0.12:
		lean = Vector2.ZERO
		presses.append("confirm")
		_wait = 0.4


func _roll(game, delta: float) -> void:
	if game.state != game.State.ROLLING or seat >= game.marbles.size():
		return
	var m: Marble = game.marbles[seat]
	if m.out:
		_haunt(game, delta)
		return
	if m.arrived:
		return
	var track: Track = game.track
	var d := track.distance_of(m.global_position)
	var lane := track.world_frame_at(d)
	var across := lane.basis.x.dot(m.global_position - lane.origin)
	var slide := m.linear_velocity.dot(lane.basis.x)
	var skill := _skill()
	_check_stuck(game, m, d, across, delta)
	# Where to be across the lane: the middle, or the way round a piece.
	var speed := m.linear_velocity.length()
	var aim_x := _way_x if _way_round > 0.0 else _clear_way(game, d, d + 2.0 + speed * 0.9, across)
	var steer: float = -((across - aim_x) * skill.steer + slide * skill.damp)
	steer += sin(_noise_t * 1.7 + seat) * skill.wobble
	lean = Vector2(clampf(steer, -1.0, 1.0), -skill.push)
	if _back_up > 0.0:
		lean.y = 1.0
	# Hop just before a gap (sometimes fluffing it, on the easier levels).
	_hop_wait -= delta
	if _hop_wait <= 0.0 and not track.in_gap(d) and track.in_gap(d + 0.9 + speed * 0.12):
		_hop_wait = 1.0
		if _rng.randf() >= skill.miss:
			presses.append("confirm")
	# Hop over a trapdoor just ahead that's about to open (or is open).
	if _hop_wait <= 0.0:
		var ahead := 0.9 + speed * 0.12
		for t in m.get_tree().get_nodes_in_group("trapdoors"):
			var door: Trapdoor = t
			var td := track.distance_of(door.global_position)
			if td - d > ahead - 0.4 and td - d < ahead + 0.4 and door.dangerous() \
					and absf(lane.basis.x.dot(door.global_position - lane.origin) - across) < 1.3:
				_hop_wait = 1.0
				if _rng.randf() >= skill.miss:
					presses.append("confirm")
				break
	# Hop over a boxing glove's punch just ahead while it winds up.
	if _hop_wait <= 0.0:
		var ahead := 0.7 + speed * 0.12
		for g in m.get_tree().get_nodes_in_group("gloves"):
			var glove: BoxingGlove = g
			var gd := track.distance_of(glove.global_position)
			if gd - d > ahead - 0.4 and gd - d < ahead + 0.4 and glove.dangerous():
				_hop_wait = 1.0
				if _rng.randf() >= skill.miss:
					presses.append("confirm")
				break


## Stuck behind something? Back up a little and go round it, and from the
## second try on, hop as well.
func _check_stuck(game, m: Marble, d: float, across: float, delta: float) -> void:
	_back_up = maxf(_back_up - delta, 0.0)
	_way_round = maxf(_way_round - delta, 0.0)
	if _hop_due and _way_round < WAY_ROUND_TIME - BACK_UP_TIME - 0.3:
		_hop_due = false   # it has a bit of a run-up now
		presses.append("confirm")
	if d > _best + 0.3:
		_best = d
		_no_progress = 0.0
		if _way_round <= 0.0:
			_stuck_count = 0
		return
	if _way_round > 0.0 or m.freeze:
		return   # already trying, or something is holding the marble
	_no_progress += delta
	if _no_progress < STUCK_AFTER * float(_skill().think):
		return
	_no_progress = 0.0
	_stuck_count += 1
	_back_up = BACK_UP_TIME
	_way_round = WAY_ROUND_TIME
	_way_x = _clear_way(game, d - 0.6, d + 2.0, across, true)
	if _stuck_count % 2 == 0:
		_way_x = -_way_x if absf(_way_x) > 0.3 else -signf(across)   # that didn't work: other side
	_hop_due = _stuck_count > 1


## The clear spot across the lane (metres from the middle) to aim for to
## get past the pieces between `from` and `to` metres down the track. The
## middle if nothing's in the way. `sure` counts every piece there, not only
## the ones worth dodging that this bot has spotted.
func _clear_way(game, from: float, to: float, across: float, sure := false) -> float:
	var builder: CourseBuilder = game.builder
	var blocks := []   # [nearest distance, left edge, right edge]
	for p in builder.placed:
		var at: float = -p.pos.y
		if not (sure or _in_the_way(p)) or at < from - 2.0 or at > to + 2.0:
			continue
		var near := INF
		var far := -INF
		var left := INF
		var right := -INF
		for v in builder.outline_offsets(p.id, p.angle):
			near = minf(near, at - v.y)
			far = maxf(far, at - v.y)
			left = minf(left, p.pos.x + v.x)
			right = maxf(right, p.pos.x + v.x)
		if far + 0.3 < from or near > to or not (sure or _spots(p.node)):
			continue
		blocks.append([near, left - ELBOW_ROOM, right + ELBOW_ROOM])
	if blocks.is_empty():
		return 0.0
	blocks.sort_custom(func(a, b): return a[0] < b[0])
	# Only the first piece and any right beside it: the rest can wait.
	var first: float = blocks[0][0]
	blocks = blocks.filter(func(b): return b[0] < first + 1.5)
	var room := maxf(game.track.half_width_at(first) - 0.35, 0.0)
	var best := 0.0
	var best_cost := INF
	var x := -room
	while x <= room + 0.001:
		# Stay near where it is, and a bit near the middle. Going through a
		# piece costs a lot, so it only happens when there's no way round.
		var cost := absf(x - across) + absf(x) * 0.4
		for b in blocks:
			if x > b[1] and x < b[2]:
				cost += 10.0 + minf(x - b[1], b[2] - x) * 5.0
		if cost < best_cost:
			best_cost = cost
			best = x
		x += 0.1
	return best


## Is placed piece `p` one to steer round?
func _in_the_way(p: Dictionary) -> bool:
	return DODGE.has(p.id) or (WALL_IF_TURNED.has(p.id) and cos(deg_to_rad(p.angle)) < 0.5)


## Does this bot notice piece `node`? Decided once per roll for each piece.
func _spots(node: Node) -> bool:
	if not _spotted.has(node):
		_spotted[node] = _rng.randf() < float(_skill().spot)
	return _spotted[node]


## Out of the frame: haunt our pieces once a rival is right by one. Better
## bots react quicker.
func _haunt(game, delta: float) -> void:
	if game.can_haunt(seat) and not Haunt.targets(seat, game.marbles, game.builder.placed).is_empty() \
			and _rng.randf() < delta * [2.0, 4.0, 8.0, 16.0][clampi(level, 0, 3)]:
		presses.append("confirm")


func _skill() -> Dictionary:
	return SKILLS[clampi(level, 0, SKILLS.size() - 1)]


func _hub(game, delta: float) -> void:
	if game.hub == null or seat >= game.hub.marbles.size():
		return
	var m: Marble = game.hub.marbles[seat]
	_wander_time -= delta
	if _wander_time <= 0.0:
		# Somewhere on the open lawn in front of the spawn.
		_wander = game.hub.to_global(Hub.SPAWN + Vector3(_rng.randf_range(-5, 5), 0, _rng.randf_range(-2, 4)))
		_wander_time = _rng.randf_range(3.0, 6.0)
	var to := _wander - m.global_position
	to.y = 0.0
	if to.length() > 0.6:
		var local: Vector3 = m.lane_basis.inverse() * to.normalized()
		lean = Vector2(local.x, local.z) * 0.6
	if _rng.randf() < delta * 0.25:
		presses.append("confirm")
