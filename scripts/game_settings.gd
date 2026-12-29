class_name GameSettings
extends RefCounted
## Player settings that stick between sessions (saved to
## user://settings.cfg on this computer): screen, sound, camera and the
## match options last picked on the Play screen.

const PATH := "user://settings.cfg"

## Screen and sound.
var fullscreen := false
var vsync := true
## 0..1 for the whole game's sound (for when sounds arrive).
var master_volume := 0.8
var show_fps := false
## Screen filter: 0 off, 1 lounge (warm film), 2 arcade (adds scanlines).
## See RetroFilter.
var retro_look := 1
## Graphics quality: 0 low, 1 medium, 2 high. See ArtStyle.quality.
var graphics := 2
## True until the player picks GRAPHICS themselves: the game may step it
## down once if this computer struggles (see main.gd).
var graphics_auto := true
## Camera.
var camera_shake := 1.0
## The little screen jolt when you press a button (see UIFeel): 0 off,
## 0.5 low, 1 normal, 1.6 high.
var ui_shake := 1.0
## Controller rumble on big hits, strikes and falls.
var rumble := true
## Slow-motion replay from by the pins after a strike.
var strike_replay := true
## Every third frame bends a rule (see WildFrames).
var wild_frames := true
## LAST PICKS FIRST: whoever is last gets a head start in the draft.
var last_picks_first := true
## HAUNT: once you're out, one press makes your pieces shove the marbles
## near them (see Haunt).
var haunt := true
## TOO EASY!: if every marble reaches the pins and every pin falls, nobody
## gets the sweep (strike) bonus that frame (see Scoring.apply_too_easy).
var too_easy := true
## CHAOS CRATE: now and then a surprise piece nobody picked drops onto the
## track before the roll (see ChaosCrate).
var chaos_crate := true
## GOLDEN PIN: one pin a frame is gold and worth extra (see GoldenPin).
var golden_pin := true
## CROWN BOUNTY: the leader wears a crown, and taking them out pays extra
## (see CrownBounty).
var crown_bounty := true
## BIG FINISH: points count double in the last frame of a match (see
## Scoring.apply_big_finish).
var big_finish := true
## Colour-blind friendly: each player gets a shape as well as a colour
## (see PlayerSymbols).
var player_symbols := false
## Match options from the Play screen.
## How many people play at this computer, and how many bots join them.
var player_count := 1
var bot_count := 1
## How good the bots are: 0 easy, 1 normal, 2 hard, 3 expert.
var bot_level := 1
var frames_per_match := 10
var marbles_collide := true
## PIECES page (PLAY > PIECES): ids of pieces, track cards and items that
## never turn up in the draft or the chaos crate. Empty = everything on.
## The daily challenge ignores it (its crates are the same for everyone).
var pieces_off: Array = []
## True once the HOW TO PLAY guide has popped up before a first match, so
## it only pops up once (it's always on the title screen too).
var seen_how_to_play := false


func load_from_disk() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	fullscreen = cfg.get_value("screen", "fullscreen", fullscreen)
	vsync = cfg.get_value("screen", "vsync", vsync)
	show_fps = cfg.get_value("screen", "show_fps", show_fps)
	retro_look = clampi(cfg.get_value("screen", "retro_look", retro_look), 0, 2)
	graphics = clampi(cfg.get_value("screen", "graphics", graphics), 0, 2)
	graphics_auto = cfg.get_value("screen", "graphics_auto", graphics_auto)
	master_volume = cfg.get_value("sound", "master_volume", master_volume)
	camera_shake = cfg.get_value("camera", "shake", camera_shake)
	ui_shake = cfg.get_value("camera", "ui_shake", ui_shake)
	strike_replay = cfg.get_value("camera", "strike_replay", strike_replay)
	rumble = cfg.get_value("controls", "rumble", rumble)
	player_symbols = cfg.get_value("screen", "player_symbols", player_symbols)
	wild_frames = cfg.get_value("match", "wild_frames", wild_frames)
	last_picks_first = cfg.get_value("match", "last_picks_first", last_picks_first)
	haunt = cfg.get_value("match", "haunt", haunt)
	too_easy = cfg.get_value("match", "too_easy", too_easy)
	chaos_crate = cfg.get_value("match", "chaos_crate", chaos_crate)
	golden_pin = cfg.get_value("match", "golden_pin", golden_pin)
	crown_bounty = cfg.get_value("match", "crown_bounty", crown_bounty)
	big_finish = cfg.get_value("match", "big_finish", big_finish)
	# "humans"/"bots" replaced the old "players" key, so older saves start
	# on the new default of one person and one bot.
	player_count = clampi(cfg.get_value("match", "humans", player_count), 1, 4)
	bot_count = clampi(cfg.get_value("match", "bots", bot_count), 0, 4 - player_count)
	bot_level = clampi(cfg.get_value("match", "bot_level", bot_level), 0, 3)
	frames_per_match = cfg.get_value("match", "frames", frames_per_match)
	marbles_collide = cfg.get_value("match", "bumping", marbles_collide)
	pieces_off = []
	for id in cfg.get_value("match", "pieces_off", []):
		if PieceCatalog.PIECES.has(str(id)):   # a removed piece drops out
			pieces_off.append(str(id))
	seen_how_to_play = cfg.get_value("help", "seen_how_to_play", seen_how_to_play)


func save_to_disk() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("screen", "fullscreen", fullscreen)
	cfg.set_value("screen", "vsync", vsync)
	cfg.set_value("screen", "show_fps", show_fps)
	cfg.set_value("screen", "retro_look", retro_look)
	cfg.set_value("screen", "graphics", graphics)
	cfg.set_value("screen", "graphics_auto", graphics_auto)
	cfg.set_value("sound", "master_volume", master_volume)
	cfg.set_value("camera", "shake", camera_shake)
	cfg.set_value("camera", "ui_shake", ui_shake)
	cfg.set_value("camera", "strike_replay", strike_replay)
	cfg.set_value("controls", "rumble", rumble)
	cfg.set_value("screen", "player_symbols", player_symbols)
	cfg.set_value("match", "wild_frames", wild_frames)
	cfg.set_value("match", "last_picks_first", last_picks_first)
	cfg.set_value("match", "haunt", haunt)
	cfg.set_value("match", "too_easy", too_easy)
	cfg.set_value("match", "chaos_crate", chaos_crate)
	cfg.set_value("match", "golden_pin", golden_pin)
	cfg.set_value("match", "crown_bounty", crown_bounty)
	cfg.set_value("match", "big_finish", big_finish)
	cfg.set_value("match", "humans", player_count)
	cfg.set_value("match", "bots", bot_count)
	cfg.set_value("match", "bot_level", bot_level)
	cfg.set_value("match", "frames", frames_per_match)
	cfg.set_value("match", "bumping", marbles_collide)
	cfg.set_value("match", "pieces_off", pieces_off)
	cfg.set_value("help", "seen_how_to_play", seen_how_to_play)
	cfg.save(PATH)


## Put the screen and sound settings into effect.
func apply() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.0001)))
	AudioServer.set_bus_mute(bus, master_volume <= 0.001)


## PIECES page: is this piece allowed in the draft?
func piece_on(id: String) -> bool:
	return not pieces_off.has(id)


func set_piece_on(id: String, on: bool) -> void:
	pieces_off.erase(id)
	if not on:
		pieces_off.append(id)
