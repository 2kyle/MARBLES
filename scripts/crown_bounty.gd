class_name CrownBounty
extends RefCounted
## CROWN BOUNTY: whoever is in the lead rolls with a gold crown floating
## over their marble, and the player whose piece takes them out (a TRAPPED!
## or a knockout) gets extra points (WORTH). So the leader has to watch
## out, and everyone else has a target.
##
## Rules:
##   - Nobody wears it in frame 1, on your own, or while the lead is tied.
##   - Falling off by yourself pays nobody.
##   - If no marble reaches the pins the frame scores nothing, as usual.
##
## Like Traps, this is plain rules: main.gd picks the leader before each
## roll, Marble shows the crown (Marble.crowned), and
## Scoring.apply_bounty() hands out the points.

## Extra points for taking the crown out.
const WORTH := 2
const COLOR := Color(1.0, 0.78, 0.2)


## Who wears the crown in frame `frame`: the player with the most points,
## or -1 for nobody. `totals` has one entry per player in the match.
static func pick(totals: Array, frame: int, on := true) -> int:
	if not on or frame <= 1 or totals.size() < 2:
		return -1
	var best: int = totals.max()
	if best <= 0 or totals.count(best) > 1:
		return -1
	return totals.find(best)


## Who took marble `m` out: the rival who knocked it out or trapped it, or
## -1 if it's still in, or fell off by itself.
static func taken_by(m: Marble) -> int:
	if not m.out:
		return -1
	var by := m.knocked_out_by if m.knocked_out_by >= 0 else m.trapped_by
	return by if by != m.player_id else -1


## The crown that floats over the leader: the closet's crown hat, glowing a
## little so it shows up in every world. Made for a ball of radius 1.
static func make_crown() -> Node3D:
	var crown := Hats.build("crown")
	crown.name = "LeaderCrown"
	for part in crown.get_children():
		var mat := (part as MeshInstance3D).material_override as StandardMaterial3D
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 0.5
	return crown
