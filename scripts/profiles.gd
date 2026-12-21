class_name Profiles
extends RefCounted
## Each player seat's coins, what they've won from loot crates, and what
## they're wearing.
## Saved on this computer (user://profiles.cfg) so it carries over between
## games. In online play each player would keep their own profile instead.

const PATH := "user://profiles.cfg"
const SEATS := 4
## Coins a brand-new seat starts with: enough for a first loot crate.
const STARTING_COINS := 150
const DEFAULT_COLORS := ["pink", "yellow", "violet", "lime"]

## Coins for playing (see Scoring.match_coins): one per pin, one per bonus
## point, a prize for where you finished, and a little for finishing at all.
const COINS_PER_PIN := 1
const COINS_FOR_PLACE := [50, 30, 15, 5]
const COINS_FOR_FINISHING := 10

## CAREER STATS (the STATS page on the title screen): lifetime totals for
## each seat, counted for the people playing at this computer (bots and
## other computers' players don't count here). Each entry is the key it is
## saved under and the name on the page. "best_match" keeps the highest
## match score; every other number just adds up.
const STATS := [
	{"key": "matches", "name": "MATCHES"},
	{"key": "wins", "name": "WINS"},
	{"key": "frames", "name": "FRAMES"},
	{"key": "pins", "name": "PINS"},
	{"key": "strikes", "name": "STRIKES"},
	{"key": "knockouts", "name": "KNOCKOUTS"},
	{"key": "traps", "name": "TRAPS"},
	{"key": "falls", "name": "FALLS"},
	{"key": "best_match", "name": "BEST MATCH"},
]

## PLAYER NAMES (the NAME tab in the closet): each seat can pick a short
## arcade-style name, shown instead of P1..P4 on the scoreboard, draft
## pointers, owner flags, name tags and so on. Up to NAME_LEN characters
## from NAME_CHARS (picked with up/down, like an old high-score table).
## Empty means "use P1..P4". Online games still use P1..P4.
const NAME_LEN := 6
const NAME_CHARS := " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

## RECENT MATCHES (CAREER STATS > RECENT MATCHES): the last HISTORY_MAX
## matches finished on this computer, newest first. Each one is a
## Dictionary: "t" (when it ended, seconds since 1970, this computer's
## clock), "frames", "kind" ("local", "online" or "daily") and "players",
## a list of {"name", "score", "color" (as html), "bot", "me"} from first
## place to last. "me" marks the people who played at this computer.
const HISTORY_MAX := 10

var seats: Array = []
var history: Array = []


func _init() -> void:
	for i in SEATS:
		seats.append({
			"coins": STARTING_COINS,
			"owned": Cosmetics.free_items(),
			"equipped": {"hat": "none", "eyes": "classic", "color": DEFAULT_COLORS[i], "style": "gloss", "trail": "ribbon"},
			# Ids of the hub's secret gems this seat has found (jungle.gd).
			"secrets": [],
			# Fastest TIME TRIAL down the hub's practice run, seconds (0 = none).
			"best_run": 0.0,
			# Best SKEE-JUMP game (three balls), points (0 = none yet).
			"skee_best": 0,
			# Lifetime totals for the STATS page (see STATS).
			"stats": {},
			# The seat's chosen name ("" = P1..P4), see NAME_LEN.
			"name": "",
		})


func load_from_disk() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	history = []
	for m in cfg.get_value("history", "matches", []):
		if m is Dictionary and m.get("players", null) is Array:
			history.append(m)
	history = history.slice(0, HISTORY_MAX)
	for i in SEATS:
		var sec := "seat%d" % i
		if not cfg.has_section(sec):
			continue
		seats[i].coins = int(cfg.get_value(sec, "coins", STARTING_COINS))
		var owned: Array = cfg.get_value(sec, "owned", [])
		for item in Cosmetics.free_items():
			if not owned.has(item):
				owned.append(item)
		seats[i].owned = owned
		seats[i].secrets = cfg.get_value(sec, "secrets", [])
		seats[i].best_run = float(cfg.get_value(sec, "best_run", 0.0))
		seats[i].skee_best = int(cfg.get_value(sec, "skee_best", 0))
		seats[i].name = clean_name(str(cfg.get_value(sec, "name", "")))
		var saved: Dictionary = cfg.get_value(sec, "stats", {})
		for st in STATS:
			if saved.has(st.key):
				seats[i].stats[st.key] = int(saved[st.key])
		var eq: Dictionary = cfg.get_value(sec, "equipped", {})
		for slot in Cosmetics.SLOTS:
			if eq.has(slot) and owns(i, slot, eq[slot]):
				seats[i].equipped[slot] = eq[slot]


func save_to_disk() -> void:
	var cfg := ConfigFile.new()
	for i in SEATS:
		var sec := "seat%d" % i
		cfg.set_value(sec, "coins", seats[i].coins)
		cfg.set_value(sec, "owned", seats[i].owned)
		cfg.set_value(sec, "equipped", seats[i].equipped)
		cfg.set_value(sec, "secrets", seats[i].secrets)
		cfg.set_value(sec, "best_run", seats[i].best_run)
		cfg.set_value(sec, "skee_best", seats[i].skee_best)
		cfg.set_value(sec, "stats", seats[i].stats)
		cfg.set_value(sec, "name", seats[i].name)
	cfg.set_value("history", "matches", history)
	cfg.save(PATH)


## A seat's name as shown in the game: the one picked in the closet, or
## P1..P4 if they haven't picked one.
func player_name(seat: int) -> String:
	if seat < 0 or seat >= seats.size() or seats[seat].name == "":
		return "P%d" % (seat + 1)
	return seats[seat].name


## The name exactly as typed ("" if none), for the closet's editor.
func raw_name(seat: int) -> String:
	return seats[seat].name


func set_player_name(seat: int, text: String) -> void:
	seats[seat].name = clean_name(text)


## Tidy a name: capitals, only NAME_CHARS, no spaces at the ends or doubled
## in the middle, at most NAME_LEN long. A name that would read like a
## bot's ("BOT", "BOT2") is dropped so nobody gets mixed up.
static func clean_name(text: String) -> String:
	var out := ""
	for ch in text.to_upper():
		if NAME_CHARS.contains(ch) and not (ch == " " and (out == "" or out.ends_with(" "))):
			out += ch
	out = out.left(NAME_LEN).strip_edges()
	if out.begins_with("BOT") and out.substr(3).is_valid_int() or out == "BOT":
		return ""
	return out


## A seat's fastest practice run (seconds), or 0 if they haven't done one.
func best_run(seat: int) -> float:
	return seats[seat].best_run


## Record a practice run. Returns true if it's the seat's new best.
func record_run(seat: int, seconds: float) -> bool:
	if seats[seat].best_run > 0.0 and seconds >= seats[seat].best_run:
		return false
	seats[seat].best_run = seconds
	return true


## A seat's best SKEE-JUMP game (points), or 0 if they haven't scored yet.
func skee_best(seat: int) -> int:
	return seats[seat].skee_best


## Record a finished SKEE-JUMP game. Returns true if it's the seat's new best.
func record_skee(seat: int, score: int) -> bool:
	if score <= seats[seat].skee_best:
		return false
	seats[seat].skee_best = score
	return true


## One of a seat's CAREER STATS (0 if it hasn't happened yet).
func stat(seat: int, key: String) -> int:
	return int(seats[seat].stats.get(key, 0))


## Add to one of a seat's CAREER STATS.
func add_stat(seat: int, key: String, n := 1) -> void:
	if n != 0:
		seats[seat].stats[key] = stat(seat, key) + n


## Note a finished match's score (after its "matches" count went up).
## Returns true if it's the seat's new best (a first match always is).
func record_match_score(seat: int, score: int) -> bool:
	if stat(seat, "matches") > 1 and score <= stat(seat, "best_match"):
		return false
	seats[seat].stats["best_match"] = score
	return true


## Note a finished match at the top of RECENT MATCHES (the oldest drops off
## past HISTORY_MAX). `players` is one {"name", "score", "color", "bot",
## "me"} per seat, in seat order; they're put in finishing order here
## (ties keep seat order).
func record_history(players: Array, frames: int, kind: String, when := -1) -> void:
	var order := range(players.size())
	order.sort_custom(func(a, b): return players[a].score > players[b].score \
			or (players[a].score == players[b].score and a < b))
	var ranked := []
	for i in order:
		ranked.append(players[i])
	if when < 0:
		when = int(Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60)
	history.push_front({"t": when, "frames": frames, "kind": kind, "players": ranked})
	history = history.slice(0, HISTORY_MAX)


## The winner of a RECENT MATCHES entry: 0 (the first player) if they're
## clear on top with at least two players, or -1 for a tie or a solo game.
static func history_winner(entry: Dictionary) -> int:
	var pl: Array = entry.players
	if pl.size() < 2 or int(pl[0].score) == int(pl[1].score):
		return -1
	return 0


## When a RECENT MATCHES entry ended, short: "DEC 21  9:05 PM".
static func history_when(entry: Dictionary) -> String:
	const MONTHS := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	var d := Time.get_datetime_dict_from_unix_time(int(entry.get("t", 0)))
	var hour: int = d.hour % 12
	return "%s %d  %d:%02d %s" % [MONTHS[d.month - 1], d.day, 12 if hour == 0 else hour,
			d.minute, "PM" if d.hour >= 12 else "AM"]


func coins(seat: int) -> int:
	return seats[seat].coins


func owns(seat: int, slot: String, id: String) -> bool:
	return seats[seat].owned.has(slot + ":" + id)


func equipped(seat: int, slot: String) -> String:
	return seats[seat].equipped[slot]


func equip(seat: int, slot: String, id: String) -> bool:
	if not owns(seat, slot, id):
		return false
	seats[seat].equipped[slot] = id
	return true


## Give a seat a look (from a loot crate). Returns false if it already
## had it (the crate then pays coins back instead).
func grant(seat: int, slot: String, id: String) -> bool:
	if owns(seat, slot, id):
		return false
	seats[seat].owned.append(slot + ":" + id)
	return true


## Whether this seat has pulled the ultra-rare trophy.
func has_trophy(seat: int) -> bool:
	return owns(seat, "trophy", Cosmetics.TROPHY.id)


## Note that a seat found secret gem `id`. Returns false if it already had.
func find_secret(seat: int, id: int) -> bool:
	if seats[seat].secrets.has(id):
		return false
	seats[seat].secrets.append(id)
	return true


## How many of the hub's secret gems a seat has found.
func secrets_found(seat: int) -> int:
	return seats[seat].secrets.size()


func add_coins(seat: int, amount: int) -> void:
	seats[seat].coins += amount


## Everything a marble needs to look right: hat, eyes, color, style and trail entries.
func look(seat: int) -> Dictionary:
	return {
		"hat": Cosmetics.find("hat", equipped(seat, "hat")),
		"eyes": Cosmetics.find("eyes", equipped(seat, "eyes")),
		"color": Cosmetics.find("color", equipped(seat, "color")),
		"style": Cosmetics.find("style", equipped(seat, "style")),
		"trail": Cosmetics.find("trail", equipped(seat, "trail")),
	}
