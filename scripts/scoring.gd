class_name Scoring
extends RefCounted
## Pure scoring rules for one frame. No nodes, no physics: give it what
## happened and it returns the points. Keeping this separate means the host
## can run it later in online play, and it is easy to test on its own.
##
## Rules (from the design doc):
##   +1  each pin your marble knocked down (chain hits count for whoever
##       touched the first pin in the chain)
##   +5  clean sweep: you knocked down the last pin standing
##   +3 / +2 / +1  race bonus for 1st / 2nd / 3rd marble to reach the pins
##   +2  your piece knocked another player's marble out (e.g. a gutter cut)
##   +1  TRAPPED!: a rival's marble touched your piece and fell off the
##       track a moment later (see Traps)
##   +3  GOLDEN PIN: you knocked down the gold one (a Settings switch, see
##       apply_gold), on top of the +1 for the pin
##   +2  CROWN BOUNTY: your piece took out the leader (a Settings switch,
##       see apply_bounty), on top of the +2 or +1 above
##   x2  BIG FINISH: in the last frame of the match every point above
##       counts double (a Settings switch, see apply_big_finish)
## Balance rules:
##   Too easy: if every marble reaches the pins, nobody gets the race bonus.
##   Too hard: if no marble reaches the pins, the frame scores nothing.
##   TOO EASY! (a Settings switch, see apply_too_easy): if every marble
##       reaches the pins and every pin falls, nobody gets the sweep bonus.

const RACE_BONUS := [3, 2, 1]
const SWEEP_BONUS := 5
const KNOCKOUT_BONUS := 2
const TRAP_BONUS := 1


## player_count: number of marbles in the frame.
## arrival_order: player ids in the order they reached the pins.
## fallen_pin_credits: one entry per fallen pin, the player id credited
##     with it, or -1 if no marble is credited.
## sweep_player: player id that knocked down the last pin, or -1.
## knockouts: one entry per marble knocked out by someone else's piece,
##     the player id who placed that piece.
## traps: one entry per marble trapped off the track, the trapper's id.
##
## Returns a Dictionary:
##   "points": Array[int], total frame points per player
##   "pins": Array[int], pin points per player
##   "race": Array[int], race bonus per player
##   "sweep": Array[int], sweep bonus per player
##   "knockouts": Array[int], knockout bonus per player
##   "traps": Array[int], trap bonus per player
##   "note": String, a short explanation for the scoreboard
static func score_frame(player_count: int, arrival_order: Array,
		fallen_pin_credits: Array, sweep_player: int, knockouts: Array = [], traps: Array = []) -> Dictionary:
	var pins := _zeros(player_count)
	var race := _zeros(player_count)
	var sweep := _zeros(player_count)
	var ko := _zeros(player_count)
	var trap := _zeros(player_count)
	var note := ""

	if arrival_order.is_empty():
		note = "Nobody made it!"
		return _result(player_count, pins, race, sweep, ko, trap, note)

	for id in knockouts:
		if id >= 0 and id < player_count:
			ko[id] += KNOCKOUT_BONUS
	for id in traps:
		if id >= 0 and id < player_count:
			trap[id] += TRAP_BONUS

	for credit in fallen_pin_credits:
		if credit >= 0 and credit < player_count:
			pins[credit] += 1

	if sweep_player >= 0 and sweep_player < player_count:
		sweep[sweep_player] = SWEEP_BONUS

	if arrival_order.size() >= player_count:
		note = "Everyone made it. No race bonus."
	else:
		for i in mini(arrival_order.size(), RACE_BONUS.size()):
			var id: int = arrival_order[i]
			if id >= 0 and id < player_count:
				race[id] = RACE_BONUS[i]

	return _result(player_count, pins, race, sweep, ko, trap, note)


## TOO EASY! rule (Settings > TOO EASY!). With two or more marbles
## rolling, if every marble reached the pins and no pin is left standing,
## the track was too easy: nobody gets the +5 sweep bonus (the strike bonus
## for clearing the rack). `result` is what score_frame returned; it's
## changed in place (sweep zeroed, points added up again, "too_easy" set to
## true, and a note for the scoreboard). Returns true if the rule kicked in.
static func apply_too_easy(result: Dictionary, player_count: int,
		arrived_count: int, pins_standing: int) -> bool:
	if player_count < 2 or arrived_count < player_count or pins_standing > 0:
		return false
	result["too_easy"] = true
	var sweep: Array = result.sweep
	for i in sweep.size():
		result.points[i] -= sweep[i]
		sweep[i] = 0
	result.note = "TOO EASY! Every marble made it and every pin fell: no race or sweep bonus."
	return true


## GOLDEN PIN rule (Settings > GOLDEN PIN): `player_id` knocked down the gold
## pin (-1 = nobody). `result` is what score_frame returned; it's changed in
## place ("gold" holds the extra points per player). If no marble reached the
## pins the frame still scores nothing. Returns true if someone got it.
static func apply_gold(result: Dictionary, player_id: int, arrived_count: int) -> bool:
	var gold := _zeros(result.points.size())
	result["gold"] = gold
	if arrived_count <= 0 or player_id < 0 or player_id >= gold.size():
		return false
	gold[player_id] = GoldenPin.WORTH
	result.points[player_id] += GoldenPin.WORTH
	return true


## CROWN BOUNTY rule (Settings > CROWN BOUNTY): `player_id`'s piece took out
## the leader's marble (-1 = nobody's did). `result` is changed in place
## ("bounty" holds the extra points per player). If no marble reached the
## pins the frame still scores nothing. Returns true if someone got it.
static func apply_bounty(result: Dictionary, player_id: int, arrived_count: int) -> bool:
	var bounty := _zeros(result.points.size())
	result["bounty"] = bounty
	if arrived_count <= 0 or player_id < 0 or player_id >= bounty.size():
		return false
	bounty[player_id] = CrownBounty.WORTH
	result.points[player_id] += CrownBounty.WORTH
	return true


## BIG FINISH rule (Settings > BIG FINISH): in the last frame of a match
## every point counts double. Call it last, once the other rules have had
## their say. `result` is changed in place ("double" holds the extra points
## per player). The pin count stays the real one, so awards and career
## stats aren't doubled.
static func apply_big_finish(result: Dictionary) -> void:
	result["double"] = result.points.duplicate()
	for i in result.points.size():
		result.points[i] *= 2


## Which frame of the match is the BIG FINISH: the last one, as long as
## there's more than one (and the rule is on).
static func is_big_finish(frame: int, frames: int, on := true) -> bool:
	return on and frames > 1 and frame == frames


## Each player's finishing place (0 = 1st) from match totals. Ties share
## the better place, so two players on top are both 1st.
static func places(totals: Array) -> Array:
	var out := []
	for t in totals:
		var better := 0
		for o in totals:
			if o > t:
				better += 1
		out.append(better)
	return out


## The coins each player earns over a whole match, broken down for the
## coins screen. `pins` and `bonus` are match totals per player (bonus is
## race, sweep, knockout, trap, golden pin, crown bounty and
## BIG FINISH points). Returns one Dictionary per player:
##   pins, pin_coins, bonus, place (0 = 1st), place_coins, finish, total
static func match_coins(pins: Array, bonus: Array, totals: Array) -> Array:
	var place := places(totals)
	var out := []
	for i in totals.size():
		var row := {
			"pins": pins[i], "pin_coins": pins[i] * Profiles.COINS_PER_PIN,
			"bonus": bonus[i],
			"place": place[i], "place_coins": Profiles.COINS_FOR_PLACE[mini(place[i], 3)],
			"finish": Profiles.COINS_FOR_FINISHING,
		}
		row.total = row.pin_coins + row.bonus + row.place_coins + row.finish
		out.append(row)
	return out


static func _result(player_count: int, pins: Array, race: Array,
		sweep: Array, ko: Array, trap: Array, note: String) -> Dictionary:
	var points := _zeros(player_count)
	for i in player_count:
		points[i] = pins[i] + race[i] + sweep[i] + ko[i] + trap[i]
	return {"points": points, "pins": pins, "race": race, "sweep": sweep,
			"knockouts": ko, "traps": trap, "note": note}


static func _zeros(n: int) -> Array:
	var a := []
	a.resize(n)
	a.fill(0)
	return a
