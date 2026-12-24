class_name PieceGuide
extends RefCounted
## The words for the PIECE GUIDE page (title screen > HOW TO PLAY > PIECE
## GUIDE): every piece you can draft, sorted into pieces, track cards and
## items, each with a short "what it does" (from PieceCatalog) and a
## playing tip from TIPS below.
##
## Adding a piece? Give it a line in TIPS too. The test
## (tests/test_piece_guide.gd) fails if any draftable piece has no tip.

## The groups on the page, in order: heading, the note under it, and which
## catalog kind goes in it.
const SECTIONS := [
	{"kind": "piece", "name": "PIECES", "note": "Drop these on the lane. They stay until a bomb gets them."},
	{"kind": "track", "name": "TRACK CARDS", "note": "Track altering: these change the shape of the track itself."},
	{"kind": "bomb", "name": "ITEMS", "note": "Used once, then gone."},
]

## One playing tip per piece: how to use it on your rivals, or how to get
## past it yourself. Keep each one short (about one line on the page).
const TIPS := {
	"bumper_post": "Put it right on the racing line so nobody gets a clean run.",
	"angled_rail": "Aim it at a gutter or a wall gap to steer rivals into trouble.",
	"ramp_jump": "Line it up with a gap or the pins for a big flying shortcut.",
	"carpet_strip": "Lay it just before a jump or a hill so marbles arrive too slow.",
	"booster_pad": "Turn it to aim. Point it at the pins, or at the wall to fire rivals off.",
	"spinner": "Hard to dodge. Hop over the paddle if you can't time it.",
	"gutter_cut": "Fall in and your frame is over, and whoever placed it gets +2.",
	"curve": "Put it on a bend to fling marbles straight into the far wall.",
	"drop_step": "The drop makes marbles bounce. Lean early to land on line.",
	"hump": "Tosses slow marbles a little and fast ones a lot.",
	"washboard": "Steering gets jumpy on the bumps. Hop it to skip the skids.",
	"tilt_table": "Watch which way it's leaning and steer uphill.",
	"pop_bumper": "Bounces you any way, even back up the lane. Give it room.",
	"pendulum": "Time your run, or hop as the ball swings past.",
	"magnet": "Go in fast to whip round it. Slow marbles get stuck circling.",
	"bounce_pad": "Turn it to aim. Straight on for a long jump, sideways to throw marbles off.",
	"loop_de_loop": "Aim for the funnel. Miss it and you bump the posts.",
	"trapdoor": "Wait for the amber lamps to stop, or hop it. Whoever placed it gets +2.",
	"boxing_glove": "Turn it to aim the punch at an open edge for a TRAPPED! point.",
	"ice_patch": "No steering on the ice. Line up before you reach it, or hop across.",
	"cannon": "Turn it to aim. Down the lane for a shortcut, sideways to shoot rivals off.",
	"teleporter": "Two parts: drop the blue entry, then the orange exit. Its arrow is the way out.",
	"wind_fan": "Turn it to aim. Blow rivals off an open edge, or blow yourself down the track.",
	"track_bend": "Your rotate key flips it between a left and a right bend.",
	"track_drop": "Marbles pick up lots of speed on the way down.",
	"track_hairpin": "Your rotate key flips it. Fast marbles slam the outside wall.",
	"track_gap": "Hop at the red edge to get across. Miss and you're out.",
	"track_open": "Takes the walls off 10 m of track. Great next to a fan or a glove.",
	"track_sbend": "Your rotate key flips it to right, then left.",
	"track_narrow": "A thin plank with no walls. Keep steady, and pieces can't go on it.",
	"track_oil": "Almost no grip, so you keep the line you came in on.",
	"track_zigzag": "Three quick bends. Your rotate key flips the order.",
	"track_hill": "Slow marbles may roll back down. Keep your speed up.",
	"track_corkscrew": "A full spiral that comes out underneath itself.",
	"bomb": "Blows up every placed piece inside the red circle.",
}


## The tip for a piece ("" if it has none yet).
static func tip(id: String) -> String:
	return TIPS.get(id, "")


## Every draftable piece of one catalog kind ("piece", "track" or "bomb"),
## in catalog order.
static func ids_of(kind: String) -> Array:
	var out := []
	for id in PieceCatalog.ids():
		if PieceCatalog.info(id).kind == kind:
			out.append(id)
	return out
