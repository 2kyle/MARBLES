class_name Haunt
extends RefCounted
## HAUNT: fall off the track and you're not quite done. Press your place key
## once and every piece you've placed gets possessed for a moment: a little
## ghost pops out with a BOO! and shoves away any rival marble close to it.
## So there's something to do (and something to fear) after you're out.
##
## Like Traps, this is plain rules: main.gd says who is out and who pressed,
## and gets back which marbles to shove and how hard. HauntGhost is the
## picture. Tested in tests/test_haunt.gd.
##
## Rules:
##   - Once per player per frame, and only while a rival is still rolling.
##   - Only your own pieces, never starting pieces or a chaos crate's.
##   - A shove counts as touching your piece, so a marble that falls off
##     soon after is TRAPPED! by you, for the usual point.

## How close a marble has to be, in metres past the piece's own edge.
const REACH := 1.4
## The shove, in metres a second: away from the piece, and up.
const PUSH := 5.0
const LIFT := 2.6
## Seconds after falling before a press counts, so a panicky last hop
## doesn't waste it.
const WAIT := 0.5

## Player id -> when their marble went out (roll clock).
var _out_at := {}
## Player ids who have used theirs this frame.
var _used := {}


## A new frame: everyone gets their haunt back.
func reset_frame() -> void:
	_out_at.clear()
	_used.clear()


## Call every tick of the roll: remembers when each marble went out.
func watch(marbles: Array, now: float) -> void:
	for m in marbles:
		if m.out and not _out_at.has(m.player_id):
			_out_at[m.player_id] = now


func use(p: int) -> void:
	_used[p] = true


## Can player `p` haunt right now? `placed` is CourseBuilder.placed.
func ready(p: int, marbles: Array, placed: Array, now: float) -> bool:
	if _used.has(p) or not _out_at.has(p) or now - float(_out_at[p]) < WAIT:
		return false
	return marbles.any(func(m): return _rolling(m, p)) and not pieces_of(p, placed).is_empty()


static func pieces_of(p: int, placed: Array) -> Array:
	return placed.filter(func(e): return e.by == p)


## Who a haunt by `p` would shove right now: one {"marble", "push"} each (by
## their nearest haunted piece, so two pieces side by side don't add up).
static func targets(p: int, marbles: Array, placed: Array) -> Array:
	var out := []
	var mine := pieces_of(p, placed)
	for m in marbles:
		if not _rolling(m, p) or m.freeze:
			continue   # (frozen: sitting in a cannon, so it can't be shoved)
		var best := INF
		var away := Vector3.ZERO
		for e in mine:
			var to: Vector3 = m.global_position - (e.node as Node3D).global_position
			var gap: float = to.length() - float(PieceCatalog.info(e.id).radius)
			if gap < REACH and gap < best:
				best = gap
				away = to
		if best == INF:
			continue
		away.y = 0.0
		if away.length() < 0.05:
			away = m.lane_basis.x   # dead centre: off to the side
		out.append({"marble": m, "push": away.normalized() * PUSH + Vector3.UP * LIFT})
	return out


## Is this a rival of `p` who can still be shoved?
static func _rolling(m, p: int) -> bool:
	return m.player_id != p and not m.out and not m.arrived
