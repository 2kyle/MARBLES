class_name MainMenu
extends CanvasLayer
## The title screen, its sub-pages (Play, Settings, Controls, Credits) and
## the pause menu. Everything is built in code, like the HUD.
##
## The menu never changes the game itself: it only emits signals, and
## main.gd decides what happens. That keeps it easy to add pages later.
## PRACTICE takes everyone to the practice island (main.gd opens the hub).
## ONLINE hosts or joins a game, over Steam or by address (main.gd and
## net.gd do the networking); the lobby page shows who's in, lets the host
## invite Steam friends, add bots and start.
## DAILY CHALLENGE shows today's track (the same for everyone, see
## DailyChallenge), each player's best score today and their streak.
## ACHIEVEMENTS lists every achievement and which ones you have. Its
## CAREER STATS button opens STATS: each player's lifetime totals (matches,
## wins, pins, strikes..., see Profiles.STATS), the leader of each in gold.
## PHOTO MODE (on the pause menu) freezes the game for a free camera (PhotoMode).
## HOW TO PLAY is a short picture guide (draft, build, roll). main.gd also
## shows it over the first match anyone starts on this computer. Its PIECE
## GUIDE button lists every piece with its picture, what it does and a tip
## (see PieceGuide).
##
## Keyboard: arrows (or W/S) move between buttons, Enter (or E) picks,
## left/right change a setting, Esc goes back. The mouse works too.

signal play_requested
signal daily_requested
signal practice_requested
signal host_requested
signal steam_host_requested
signal invite_requested
signal join_requested(address: String)
signal lobby_leave_requested
signal lobby_start_requested
signal lobby_bots_changed(count: int)
signal resume_requested
signal photo_requested
signal restart_frame_requested
signal quit_to_menu_requested
signal quit_requested
signal settings_changed

const TITLE_FONT := preload("res://fonts/Righteous-Regular.ttf")
const PANEL_BG := Color(0.07, 0.09, 0.16, 0.82)
const GOLD := Color(1.0, 0.82, 0.25)
## The game's name on the title screen (and on signs round the world).
const TITLE := "BOWLING WIP"
const VERSION := "prototype"

var _retry_button: Button
var _photo_button: Button
var settings: GameSettings
## Best scores and streaks for the DAILY CHALLENGE page (set by main.gd).
var daily: DailyChallenge
## Coins, looks and CAREER STATS for each seat (set by main.gd).
var profiles: Profiles
## The pieces' little pictures for the PIECE GUIDE (set by main.gd; the
## guide shows plain tiles without it).
var thumbnails: Thumbnails
## Set by main.gd; the online page asks it whether Steam is running.
var steam: SteamService
## True while the pause menu is up (during a match).
var paused_menu := false

var _pages := {}
var _stack: Array = []
var _root: Control
var _title_box: Control
## Where menu panels may start, in pixels from the top: just under the
## logo's letters, just under its tilted sticker (for wide panels that
## reach under it), or near the top when the logo is tucked away.
const LOGO_LETTERS_BOTTOM := 168.0
const LOGO_STICKER_BOTTOM := 206.0
const STICKER_LEFT := 520.0
const PANEL_TOP_NO_LOGO := 36.0
## Space kept free under a panel (the version line in the corner).
const PANEL_BOTTOM_ROOM := 60.0
var _toast: Label
var _toast_time := 0.0
var _fps: Label
var _dim: ColorRect
var _address: LineEdit
var _lobby_list: Label
var _lobby_host_only: Array = []
var _lobby_wait: Label
var _lobby_invite: Button
var _lobby_steam := false
var _lobby_in_game := false
var _howto: HowToPlay
var _howto_step: Label
var _howto_text: Label
var _howto_dots: Label
var _howto_prev: Button
var _howto_next: Button


## A button that cycles through values with left/right (or a click).
## Used for every setting so they all work the same way.
class Stepper:
	extends Button
	signal value_changed(index: int)
	var caption := ""
	var options: Array = []
	var index := 0:
		set(v):
			index = wrapi(v, 0, maxi(options.size(), 1))
			_refresh()

	func _ready() -> void:
		pressed.connect(func(): step(1))
		_refresh()

	func step(by: int) -> void:
		index += by
		value_changed.emit(index)

	func _gui_input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_left"):
			step(-1)
			accept_event()
		elif event.is_action_pressed("ui_right"):
			step(1)
			accept_event()

	func _refresh() -> void:
		if options.is_empty():
			return
		text = "%s      <  %s  >" % [caption, str(options[index])]


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_menu_keys()

	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	# Title, top left.
	var title_box := VBoxContainer.new()
	title_box.position = Vector2(72, 56)
	title_box.add_theme_constant_override("separation", -6)
	_root.add_child(title_box)
	_title_box = title_box
	var title := RetroTitle.new()
	title.text = TITLE
	title.font_size = 104
	title_box.add_child(title)

	_build_main_page()
	_build_play_page()
	_build_daily_page()
	_build_online_page()
	_build_lobby_page()
	_build_achievements_page()
	_build_stats_page()
	_build_history_page()
	_build_settings_page()
	_build_controls_page()
	_build_credits_page()
	_build_how_to_play_page()
	_build_piece_guide_page()
	_build_pieces_page()
	_build_pause_page()

	var version := Label.new()
	version.text = "%s  ·  %s" % [TITLE, VERSION]
	version.add_theme_font_size_override("font_size", 14)
	version.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.offset_right = -20
	version.offset_bottom = -14
	_root.add_child(version)

	_toast = Label.new()
	_toast.add_theme_font_override("font", TITLE_FONT)
	_toast.add_theme_font_size_override("font_size", 28)
	_toast.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.12))
	_toast.add_theme_constant_override("outline_size", 10)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast.offset_bottom = -60
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_toast)

	# Bottom right, above the game's key hints (see set_toast_floor()).
	_fps = Label.new()
	_fps.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_fps.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_fps.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_fps.offset_right = -16
	_fps.offset_bottom = -40
	_fps.add_theme_font_size_override("font_size", 14)
	_fps.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	add_child(_fps)


func _process(delta: float) -> void:
	_toast_time -= delta
	_toast.modulate.a = clampf(_toast_time, 0.0, 1.0)
	_fps.visible = settings != null and settings.show_fps
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()


func _unhandled_input(event: InputEvent) -> void:
	if not _root.visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("quit"):
		back()
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------ Showing pages

## Show the title screen.
func open_main() -> void:
	paused_menu = false
	_stack = ["main"]
	_show_top()


## Show the pause menu over a match.
## `retry`: show RETRY FRAME (not at the hub, where there's no frame).
## `photo`: show PHOTO MODE (not online, where the game can't freeze).
func open_pause(retry := true, photo := true) -> void:
	_retry_button.visible = retry
	_photo_button.visible = photo
	paused_menu = true
	_stack = ["pause"]
	_show_top()


## Show the HOW TO PLAY guide over a match that's about to start (the
## first time). GOT IT or SKIP closes it and the match carries on.
func open_how_to_play() -> void:
	paused_menu = true
	_stack = ["howto"]
	_show_top()


func close() -> void:
	_stack.clear()
	_lobby_in_game = false
	_show_top()


## Show the online lobby. Only the host gets the bots, frames and start
## controls; over Steam everyone can invite friends.
## `in_game`: opened with Esc on the online island (Esc again closes it;
## LEAVE leaves the game).
func open_lobby(is_host: bool, over_steam := false, in_game := false) -> void:
	paused_menu = in_game
	_lobby_steam = over_steam
	_lobby_in_game = in_game
	_stack = ["lobby"] if in_game else ["main", "online", "lobby"]
	set_lobby_text(_lobby_list.text, is_host)
	_show_top()


## Back to the HOST / JOIN page (after leaving or failing to connect).
func back_to_online() -> void:
	paused_menu = false
	_stack = ["main", "online"]
	_show_top()


func set_lobby_text(text: String, is_host: bool) -> void:
	_lobby_list.text = text
	for c in _lobby_host_only:
		c.visible = is_host
	_lobby_wait.visible = not is_host or _lobby_in_game
	_lobby_wait.text = ("Roll through the PLAY arch on the island to get ready. The match starts when everyone is." if _lobby_in_game
			else "Waiting for the host to start...")
	_lobby_invite.visible = _lobby_steam


func is_open() -> bool:
	return not _stack.is_empty()


## Go back one page. Backing out of the pause menu resumes the match;
## backing out of the lobby leaves the online game.
func back() -> void:
	if not _stack.is_empty() and _stack[-1] == "lobby" and _lobby_in_game:
		close()
	elif _stack == ["howto"]:
		close()
	elif not _stack.is_empty() and _stack[-1] == "lobby":
		lobby_leave_requested.emit()
	elif _stack.size() > 1:
		_stack.pop_back()
		_show_top()
	elif paused_menu:
		resume_requested.emit()


func _push(page: String) -> void:
	_stack.append(page)
	_show_top()


func _show_top() -> void:
	var top: String = _stack[-1] if not _stack.is_empty() else ""
	_root.visible = top != ""
	_dim.visible = top != ""
	# Over a match, dim the whole screen; on the title screen only shade
	# the left side so the island stays in view.
	_dim.color = Color(0.02, 0.03, 0.08, 0.6) if paused_menu else Color(0, 0, 0, 0)
	_update_logo()
	for name in _pages:
		_pages[name].visible = name == top
	if top != "":
		var first := _first_focus(_pages[top])
		if first:
			first.grab_focus.call_deferred()


## The logo shows on the title pages and the pause menu, unless the page
## on show is too tall for the screen and needs the room.
func _update_logo() -> void:
	var top: String = _stack[-1] if not _stack.is_empty() else ""
	var page: Control = _pages.get(top)
	var tall: bool = page != null and page.get_meta("hide_logo", false)
	_title_box.visible = (not paused_menu or top == "pause") and not tall


func _first_focus(node: Node) -> Control:
	for c in node.get_children():
		if c is Button and not (c as Button).disabled and (c as Button).visible:
			return c
		var inner := _first_focus(c)
		if inner:
			return inner
	return null


## Keep the toast just above whatever the game shows along the bottom.
func set_toast_floor(px: float) -> void:
	_toast.offset_bottom = -maxf(60.0, px + 14.0)
	_fps.offset_bottom = -maxf(40.0, px + 6.0)


func toast(text: String) -> void:
	_toast.text = text
	_toast_time = 2.5


# ------------------------------------------------------------ Pages

func _build_main_page() -> void:
	var page := _page("main", "")
	_button(page, "PLAY", func(): _push("play"), true)
	_button(page, "DAILY CHALLENGE", func(): _push("daily"))
	_button(page, "THE HUB", _on_practice)
	_button(page, "ONLINE", func(): _push("online"))
	_button(page, "SETTINGS", func(): _push("settings"))
	_button(page, "HOW TO PLAY", func(): _push("howto"))
	_button(page, "CONTROLS", func(): _push("controls"))
	_button(page, "ACHIEVEMENTS", func(): _push("achievements"))
	_button(page, "CREDITS", func(): _push("credits"))
	_button(page, "QUIT", func(): quit_requested.emit())


func _on_practice() -> void:
	practice_requested.emit()


func _build_play_page() -> void:
	var page := _page("play", "LOCAL MATCH")
	var players := _stepper(page, "PLAYERS", [1, 2, 3, 4])
	var bots := _stepper(page, "BOTS", [0, 1, 2, 3])
	# People and bots share the four seats.
	players.value_changed.connect(func(i):
		settings.player_count = i + 1
		settings.bot_count = mini(settings.bot_count, 3 - i)
		bots.index = settings.bot_count
		_save())
	bots.value_changed.connect(func(i):
		settings.bot_count = mini(i, 4 - settings.player_count)
		bots.index = settings.bot_count
		_save())
	var skill := _stepper(page, "BOT SKILL", MarbleBot.SKILLS.map(func(k): return k.name))
	skill.value_changed.connect(func(i):
		settings.bot_level = i
		_save())
	var frames := _stepper(page, "FRAMES", [3, 5, 10])
	frames.value_changed.connect(func(i):
		settings.frames_per_match = [3, 5, 10][i]
		_save())
	var bump := _stepper(page, "BUMPING", ["ON", "OFF"])
	bump.value_changed.connect(func(i):
		settings.marbles_collide = i == 0
		_save())
	var pick := _button(page, "PIECES", func(): _push("piece_picker"))
	page.set_meta("sync", func():
		players.index = settings.player_count - 1
		bots.index = settings.bot_count
		skill.index = settings.bot_level
		frames.index = maxi([3, 5, 10].find(settings.frames_per_match), 0)
		bump.index = 0 if settings.marbles_collide else 1
		pick.text = _pieces_button_text())
	_note(page, "Everyone shares this keyboard. Players 3 and 4 use I J K L and the number pad.")
	_button(page, "START", func(): play_requested.emit(), true)
	_button(page, "BACK", back)


## Today's challenge: the date, the world, everyone's best and streak.
func _build_daily_page() -> void:
	var page := _page("daily", "DAILY CHALLENGE")
	var about := _note(page, "")
	var players := _stepper(page, "PLAYERS", [1, 2, 3, 4])
	players.value_changed.connect(func(i):
		settings.player_count = i + 1
		settings.bot_count = mini(settings.bot_count, 3 - i)
		_save()
		page.get_meta("sync").call())
	var scores := Label.new()
	scores.add_theme_font_override("font", TITLE_FONT)
	scores.add_theme_font_size_override("font_size", 22)
	scores.add_theme_color_override("font_color", GOLD)
	page.add_child(scores)
	page.set_meta("sync", func():
		players.index = settings.player_count - 1
		var key := DailyChallenge.today()
		var plan := DailyChallenge.plan(key)
		about.text = "%s  ·  %s  ·  %d FRAMES\nOne track a day, the same for everyone, with a few pieces already on it. Play it as often as you like: your best score today counts. No bots." % [
				DailyChallenge.pretty(key), String(plan.theme).to_upper(), DailyChallenge.FRAMES]
		var lines := []
		for p in settings.player_count:
			var best := daily.best_on(key, p) if daily else -1
			var line := "P%d   BEST TODAY %s" % [p + 1, str(best) if best >= 0 else "-"]
			var days := daily.streak(p, key) if daily else 0
			if days > 1:
				line += "   STREAK %d DAYS" % days
			lines.append(line)
		scores.text = "\n".join(lines))
	_button(page, "START", func(): daily_requested.emit(), true)
	_button(page, "BACK", back)


func _build_online_page() -> void:
	var page := _page("online", "ONLINE")
	var steam_host := _button(page, "HOST ON STEAM", func(): steam_host_requested.emit(), true)
	var steam_note := _note(page, "")
	_note(page, "Or play by address. HOST BY ADDRESS, or type a friend's address (like 192.168.1.20) and JOIN:")
	_button(page, "HOST BY ADDRESS", func(): host_requested.emit())
	_address = LineEdit.new()
	_address.text = "127.0.0.1"
	_address.placeholder_text = "address"
	_address.add_theme_font_size_override("font_size", 24)
	_address.custom_minimum_size = Vector2(440, 48)
	_address.text_submitted.connect(func(t): join_requested.emit(t))
	page.add_child(_address)
	_button(page, "JOIN", func(): join_requested.emit(_address.text))
	_note(page, "By address, the host uses port %d (UDP). Over the internet they need it forwarded on their router; on the same Wi-Fi it just works." % NetSession.DEFAULT_PORT)
	_button(page, "BACK", back)
	page.set_meta("sync", func():
		var on := steam != null and steam.available
		steam_host.disabled = not on
		steam_note.text = ("Play with your Steam friends: host, then invite them from the lobby. They can also pick \"Join Game\" on you in their Steam friends list. No setup needed." if on
				else "Steam play is off: %s. You can still play by address." % (steam.problem if steam else "Steam isn't set up")))


func _build_lobby_page() -> void:
	var page := _page("lobby", "LOBBY")
	_lobby_list = Label.new()
	_lobby_list.add_theme_font_override("font", TITLE_FONT)
	_lobby_list.add_theme_font_size_override("font_size", 26)
	_lobby_list.custom_minimum_size = Vector2(440, 150)
	page.add_child(_lobby_list)
	var bots := _stepper(page, "BOTS", [0, 1, 2, 3])
	bots.value_changed.connect(func(i):
		settings.bot_count = i
		_save()
		lobby_bots_changed.emit(i))
	var skill := _stepper(page, "BOT SKILL", MarbleBot.SKILLS.map(func(k): return k.name))
	skill.value_changed.connect(func(i):
		settings.bot_level = i
		_save())
	var frames := _stepper(page, "FRAMES", [3, 5, 10])
	frames.value_changed.connect(func(i):
		settings.frames_per_match = [3, 5, 10][i]
		_save())
	var pick := _button(page, "PIECES", func(): _push("piece_picker"))
	_lobby_invite = _button(page, "INVITE STEAM FRIENDS", func(): invite_requested.emit())
	var start := _button(page, "START NOW", func(): lobby_start_requested.emit(), true)
	_lobby_host_only = [bots, skill, frames, pick, start]
	_lobby_wait = Label.new()
	_lobby_wait.text = "Waiting for the host to start..."
	_lobby_wait.add_theme_font_size_override("font_size", 20)
	_lobby_wait.add_theme_color_override("font_color", GOLD)
	_lobby_wait.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lobby_wait.custom_minimum_size = Vector2(440, 0)
	page.add_child(_lobby_wait)
	page.set_meta("sync", func():
		bots.index = settings.bot_count
		skill.index = settings.bot_level
		frames.index = maxi([3, 5, 10].find(settings.frames_per_match), 0)
		pick.text = _pieces_button_text())
	_button(page, "LEAVE GAME", func(): lobby_leave_requested.emit())


func _build_settings_page() -> void:
	var page := _page("settings", "SETTINGS")
	var full := _stepper(page, "FULLSCREEN", ["OFF", "ON"])
	full.value_changed.connect(func(i):
		settings.fullscreen = i == 1
		_save())
	var vsync := _stepper(page, "VSYNC", ["OFF", "ON"])
	vsync.value_changed.connect(func(i):
		settings.vsync = i == 1
		_save())
	var retro := _stepper(page, "RETRO LOOK", RetroFilter.NAMES)
	retro.value_changed.connect(func(i):
		settings.retro_look = i
		_save())
	var gfx := _stepper(page, "GRAPHICS", ArtStyle.QUALITY_NAMES)
	gfx.value_changed.connect(func(i):
		settings.graphics = i
		settings.graphics_auto = false
		_save())
	var volumes := []
	for v in range(0, 101, 10):
		volumes.append("%d%%" % v)
	var volume := _stepper(page, "VOLUME", volumes)
	volume.value_changed.connect(func(i):
		settings.master_volume = i / 10.0
		_save())
	var shake := _stepper(page, "CAMERA SHAKE", ["OFF", "LOW", "NORMAL", "HIGH"])
	shake.value_changed.connect(func(i):
		settings.camera_shake = [0.0, 0.5, 1.0, 1.6][i]
		_save())
	# The little jolt when you press a button (see UIFeel).
	var ui_shake := _stepper(page, "UI SHAKE", ["OFF", "LOW", "NORMAL", "HIGH"])
	ui_shake.value_changed.connect(func(i):
		settings.ui_shake = [0.0, 0.5, 1.0, 1.6][i]
		_save())
	var rumble := _stepper(page, "RUMBLE", ["OFF", "ON"])
	rumble.value_changed.connect(func(i):
		settings.rumble = i == 1
		_save())
	var replay := _stepper(page, "STRIKE REPLAY", ["OFF", "ON"])
	replay.value_changed.connect(func(i):
		settings.strike_replay = i == 1
		_save())
	var fps := _stepper(page, "SHOW FPS", ["OFF", "ON"])
	fps.value_changed.connect(func(i):
		settings.show_fps = i == 1
		_save())
	var wild := _stepper(page, "WILD FRAMES", ["OFF", "ON"])
	wild.value_changed.connect(func(i):
		settings.wild_frames = i == 1
		_save())
	# Whoever is last on the scoreboard gets a head start in the draft.
	var catch_up := _stepper(page, "LAST PICKS FIRST", ["OFF", "ON"])
	catch_up.value_changed.connect(func(i):
		settings.last_picks_first = i == 1
		_save())
	# Fallen players get one press to spook marbles near their pieces.
	var haunt := _stepper(page, "HAUNT", ["OFF", "ON"])
	haunt.value_changed.connect(func(i):
		settings.haunt = i == 1
		_save())
	# Everyone made it and every pin fell: no sweep bonus, TOO EASY! stamp.
	var too_easy := _stepper(page, "TOO EASY!", ["OFF", "ON"])
	too_easy.value_changed.connect(func(i):
		settings.too_easy = i == 1
		_save())
	# Now and then a surprise piece nobody picked drops onto the track.
	var chaos := _stepper(page, "CHAOS CRATE", ["OFF", "ON"])
	chaos.value_changed.connect(func(i):
		settings.chaos_crate = i == 1
		_save())
	# One pin a frame is gold and worth extra points.
	var gold := _stepper(page, "GOLDEN PIN", ["OFF", "ON"])
	gold.value_changed.connect(func(i):
		settings.golden_pin = i == 1
		_save())
	# The leader wears a crown; taking them out pays extra.
	var crown := _stepper(page, "CROWN BOUNTY", ["OFF", "ON"])
	crown.value_changed.connect(func(i):
		settings.crown_bounty = i == 1
		_save())
	# Points count double in the last frame of a match.
	var finish := _stepper(page, "BIG FINISH", ["OFF", "ON"])
	finish.value_changed.connect(func(i):
		settings.big_finish = i == 1
		_save())
	# Colour-blind friendly: a shape for each player as well as a colour.
	var symbols := _stepper(page, "PLAYER SYMBOLS", ["OFF", "ON"])
	symbols.value_changed.connect(func(i):
		settings.player_symbols = i == 1
		_save())
	page.set_meta("sync", func():
		full.index = 1 if settings.fullscreen else 0
		vsync.index = 1 if settings.vsync else 0
		retro.index = settings.retro_look
		gfx.index = settings.graphics
		volume.index = roundi(settings.master_volume * 10.0)
		shake.index = maxi([0.0, 0.5, 1.0, 1.6].find(settings.camera_shake), 0)
		ui_shake.index = maxi([0.0, 0.5, 1.0, 1.6].find(settings.ui_shake), 0)
		rumble.index = 1 if settings.rumble else 0
		replay.index = 1 if settings.strike_replay else 0
		fps.index = 1 if settings.show_fps else 0
		wild.index = 1 if settings.wild_frames else 0
		catch_up.index = 1 if settings.last_picks_first else 0
		haunt.index = 1 if settings.haunt else 0
		too_easy.index = 1 if settings.too_easy else 0
		chaos.index = 1 if settings.chaos_crate else 0
		gold.index = 1 if settings.golden_pin else 0
		crown.index = 1 if settings.crown_bounty else 0
		finish.index = 1 if settings.big_finish else 0
		symbols.index = 1 if settings.player_symbols else 0)
	_button(page, "BACK", back)


func _build_controls_page() -> void:
	var page := _page("controls", "CONTROLS")
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	page.add_child(tabs)
	var diagram := ControlsDiagram.new()
	var keys := _button(tabs, "KEYBOARD", func(): diagram.kind = ControlsDiagram.Kind.KEYBOARD)
	var pad := _button(tabs, "CONTROLLER", func(): diagram.kind = ControlsDiagram.Kind.CONTROLLER)
	# Moving onto a tab shows it straight away.
	keys.focus_entered.connect(func(): diagram.kind = ControlsDiagram.Kind.KEYBOARD)
	pad.focus_entered.connect(func(): diagram.kind = ControlsDiagram.Kind.CONTROLLER)
	page.add_child(diagram)
	_note(page, "Move = lean while rolling, steer the pointer in the draft and slide your piece in the build. At the hub, the turn key (or B) leaves a plate.")
	_button(page, "BACK", back)


## Every achievement: its badge, name and how to get it. Locked ones are
## grey. Rebuilt each time it's shown so it's always up to date.
func _build_achievements_page() -> void:
	var page := _page("achievements", "ACHIEVEMENTS")
	var count := Label.new()
	count.add_theme_font_size_override("font_size", 18)
	count.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	page.add_child(count)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	page.set_meta("stretch", scroll)   # the list fills the room the screen has
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	# BACK, and beside it CAREER STATS (left/right moves between them).
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	page.add_child(buttons)
	var back_button := _button(buttons, "BACK", back)
	back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(buttons, "CAREER STATS", func(): _push("stats"))
	# Up/down on the keyboard or a controller scrolls the list.
	for b in buttons.get_children():
		b.gui_input.connect(func(e: InputEvent):
			if e.is_action_pressed("ui_up") or e.is_action_pressed("ui_down"):
				scroll.scroll_vertical += 120 if e.is_action_pressed("ui_down") else -120
				b.accept_event())
	page.set_meta("sync", func():
		for c in grid.get_children():
			c.free()
		count.text = "%d of %d unlocked" % [Achievements.unlocked_count(), Achievements.LIST.size()]
		for a in Achievements.LIST:
			var got := Achievements.has(a.id)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			row.custom_minimum_size = Vector2(365, 64)
			row.add_child(AchievementIcon.make(a, not got, 60))
			var words := VBoxContainer.new()
			words.add_theme_constant_override("separation", 0)
			words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var title := Label.new()
			title.text = a.name
			title.add_theme_font_override("font", TITLE_FONT)
			title.add_theme_font_size_override("font_size", 20)
			title.add_theme_color_override("font_color", GOLD if got else Color(1, 1, 1, 0.55))
			words.add_child(title)
			var how := Label.new()
			var goal: int = a.get("goal", 0)
			how.text = a.text + ("  (%d / %d)" % [Achievements.count(a.id), goal] if goal > 0 and not got else "")
			how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			how.add_theme_font_size_override("font_size", 14)
			how.add_theme_color_override("font_color", Color(1, 1, 1, 0.8 if got else 0.5))
			words.add_child(how)
			row.add_child(words)
			grid.add_child(row))


## CAREER STATS: a table with a row for each stat and a column for each
## player seat at this computer, lifetime totals since the game was first
## played here. The best number in each row is gold. Rebuilt each time it's
## shown so it's always up to date.
func _build_stats_page() -> void:
	var page := _page("stats", "CAREER STATS")
	_note(page, "Everything you've done in matches on this computer. Online, your games count for P1.")
	var grid := GridContainer.new()
	grid.columns = 1 + Profiles.SEATS
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 4)
	page.add_child(grid)
	# BACK, and beside it RECENT MATCHES (left/right moves between them).
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	page.add_child(buttons)
	var back_button := _button(buttons, "BACK", back)
	back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(buttons, "RECENT MATCHES", func(): _push("history"))
	page.set_meta("sync", func():
		for c in grid.get_children():
			c.free()
		grid.add_child(_stat_cell("", Color.WHITE, false))
		for i in Profiles.SEATS:
			var col: Color = profiles.look(i).color.color if profiles else Color.WHITE
			grid.add_child(_stat_cell(profiles.player_name(i) if profiles else "P%d" % (i + 1), col, true))
		for st in Profiles.STATS:
			grid.add_child(_stat_cell(st.name, Color(1, 1, 1, 0.75), false, HORIZONTAL_ALIGNMENT_LEFT))
			var values := []
			for i in Profiles.SEATS:
				values.append(profiles.stat(i, st.key) if profiles else 0)
			var top: int = values.max()
			for v in values:
				var lead: bool = v > 0 and v == top
				grid.add_child(_stat_cell(str(v), GOLD if lead else Color(1, 1, 1, 0.85 if v > 0 else 0.35), lead)))


## RECENT MATCHES: the last few matches played on this computer, newest
## first (Profiles.history). Each row says when it ended, how many frames
## and what kind of game, then everyone from first to last in their marble
## colour with their score; the winner's score is gold. Rebuilt each time
## it's shown.
func _build_history_page() -> void:
	var page := _page("history", "RECENT MATCHES")
	_note(page, "The last %d matches finished on this computer, newest first." % Profiles.HISTORY_MAX)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(700, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	page.set_meta("stretch", scroll)   # the list fills the room the screen has
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var back_button := _button(page, "BACK", back)
	# Up/down on the keyboard or a controller scrolls the list.
	back_button.gui_input.connect(func(e: InputEvent):
		if e.is_action_pressed("ui_up") or e.is_action_pressed("ui_down"):
			scroll.scroll_vertical += 90 if e.is_action_pressed("ui_down") else -90
			back_button.accept_event())
	page.set_meta("sync", func():
		scroll.scroll_vertical = 0
		for c in list.get_children():
			c.free()
		var matches: Array = profiles.history if profiles else []
		if matches.is_empty():
			var none := Label.new()
			none.text = "No matches yet. Finish one and it shows up here."
			none.add_theme_font_size_override("font_size", 18)
			none.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
			list.add_child(none)
		for entry in matches:
			list.add_child(_history_row(entry)))


## One RECENT MATCHES row (see _build_history_page).
func _history_row(entry: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var when := VBoxContainer.new()
	when.add_theme_constant_override("separation", 0)
	when.custom_minimum_size = Vector2(170, 0)
	var date := Label.new()
	date.text = Profiles.history_when(entry)
	date.add_theme_font_override("font", TITLE_FONT)
	date.add_theme_font_size_override("font_size", 18)
	when.add_child(date)
	var what := Label.new()
	var frames := int(entry.get("frames", 0))
	var kind: String = {"daily": "DAILY", "online": "ONLINE"}.get(str(entry.get("kind", "")), "")
	what.text = ("%d FRAME%s" % [frames, "" if frames == 1 else "S"]) + ("  ·  " + kind if kind != "" else "")
	what.add_theme_font_size_override("font_size", 14)
	what.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	when.add_child(what)
	row.add_child(when)
	var winner := Profiles.history_winner(entry)
	var players: Array = entry.players
	for i in players.size():
		var pl: Dictionary = players[i]
		var chip := VBoxContainer.new()
		chip.add_theme_constant_override("separation", -2)
		chip.custom_minimum_size = Vector2(104, 0)
		var who := Label.new()
		who.text = str(pl.get("name", "?"))
		who.add_theme_font_override("font", TITLE_FONT)
		who.add_theme_font_size_override("font_size", 18)
		var col := Color.from_string(str(pl.get("color", "")), Color.WHITE)
		if pl.get("bot", false):
			col.a = 0.7
		who.add_theme_color_override("font_color", col)
		chip.add_child(who)
		var score := Label.new()
		score.text = str(int(pl.get("score", 0))) + ("  WIN" if i == winner else "")
		score.add_theme_font_override("font", TITLE_FONT)
		score.add_theme_font_size_override("font_size", 20)
		score.add_theme_color_override("font_color", GOLD if i == winner else Color(1, 1, 1, 0.85))
		chip.add_child(score)
		row.add_child(chip)
	return row


func _stat_cell(text: String, color: Color, bold: bool, align := HORIZONTAL_ALIGNMENT_RIGHT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.custom_minimum_size = Vector2(150 if align == HORIZONTAL_ALIGNMENT_LEFT else 56, 0)
	if bold:
		l.add_theme_font_override("font", TITLE_FONT)
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", color)
	return l


func _build_credits_page() -> void:
	var page := _page("credits", "CREDITS")
	_note(page, "Made with Godot 4 (godotengine.org).\n\nFonts: Righteous by Astigmatic, and Chakra Petch by the\nChakra Petch Project Authors, both under the SIL Open Font License.\n\nSteam support: GodotSteam (MIT License) and the Steamworks SDK.\n\nEverything else is built in code for this prototype.")
	_button(page, "BACK", back)


## The picture guide: one step at a time, with NEXT (GOT IT on the last
## step), BACK and SKIP. Left and right on the picture flip steps too.
func _build_how_to_play_page() -> void:
	var page := _page("howto", "HOW TO PLAY")
	_howto_step = Label.new()
	_howto_step.add_theme_font_override("font", TITLE_FONT)
	_howto_step.add_theme_font_size_override("font_size", 24)
	page.add_child(_howto_step)
	_howto = HowToPlay.new()
	page.add_child(_howto)
	_howto_text = _note(page, "")
	_howto_text.custom_minimum_size = Vector2(HowToPlay.SIZE.x, 44)
	_howto_text.add_theme_font_size_override("font_size", 18)
	_howto_text.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	_howto_dots = Label.new()
	_howto_dots.add_theme_font_size_override("font_size", 18)
	_howto_dots.add_theme_color_override("font_color", GOLD)
	page.add_child(_howto_dots)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	page.add_child(row)
	_howto_next = _button(row, "NEXT  >", func(): _howto_go(1), true)
	_howto_prev = _button(row, "<  BACK", func(): _howto_go(-1))
	_button(row, "SKIP", _howto_done)
	# Every piece, with a picture and a tip. Left/right flips pages, so on
	# a keyboard or controller, down is the way to reach it (up comes back).
	var guide := _button(row, "PIECE GUIDE", func(): _push("pieces"))
	for b in [_howto_next, _howto_prev]:
		b.focus_neighbor_bottom = b.get_path_to(guide)
	guide.focus_neighbor_top = guide.get_path_to(_howto_next)
	# Left/right on any of the buttons flips the page, like a picture book.
	for b in row.get_children():
		(b as Button).gui_input.connect(func(e: InputEvent):
			if e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"):
				_howto_go(1 if e.is_action_pressed("ui_right") else -1, false)
				b.accept_event())
	_note(page, "Everyone's keys are on the CONTROLS page.")
	page.set_meta("sync", func():
		_howto.step = 0
		_howto_refresh())


## Move `by` steps through the guide. Past the last step, the guide closes
## (only for NEXT: left/right just stop at the ends).
func _howto_go(by: int, can_finish := true) -> void:
	var to := _howto.step + by
	if to >= HowToPlay.STEPS.size():
		if can_finish:
			_howto_done()
		return
	if to < 0:
		return
	_howto.step = to
	_howto_refresh()
	if not _howto_prev.visible:
		_howto_next.grab_focus()


func _howto_refresh() -> void:
	var s: Dictionary = HowToPlay.STEPS[_howto.step]
	_howto_step.text = s.name
	_howto_text.text = s.text
	var last := _howto.step == HowToPlay.STEPS.size() - 1
	_howto_next.text = "GOT IT!" if last else "NEXT  >"
	_howto_prev.visible = _howto.step > 0
	var dots := []
	for i in HowToPlay.STEPS.size():
		dots.append("●" if i == _howto.step else "○")
	_howto_dots.text = "  ".join(dots)


## GOT IT / SKIP: back to the title, or on with the match.
func _howto_done() -> void:
	if _stack.size() > 1:
		back()
	else:
		close()


## PIECE GUIDE: every piece you can draft, in three groups (pieces, track
## cards, items), each with its picture, name, what it does and a tip. The
## words live in PieceGuide; the pictures are the draft cards' ones.
func _build_piece_guide_page() -> void:
	var page := _page("pieces", "PIECE GUIDE")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(780, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	page.set_meta("stretch", scroll)   # the list fills the room the screen has
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	var back_button := _button(page, "BACK", back)
	# Up/down on the keyboard or a controller scrolls the list.
	back_button.gui_input.connect(func(e: InputEvent):
		if e.is_action_pressed("ui_up") or e.is_action_pressed("ui_down"):
			scroll.scroll_vertical += 120 if e.is_action_pressed("ui_down") else -120
			back_button.accept_event())
	# Built once, on first show (the pictures are ready by then).
	page.set_meta("sync", func():
		if list.get_child_count() > 0:
			return
		for sec in PieceGuide.SECTIONS:
			var ids := PieceGuide.ids_of(sec.kind)
			if ids.is_empty():
				continue
			var head := Label.new()
			head.text = "%s  (%d)" % [sec.name, ids.size()]
			head.add_theme_font_override("font", TITLE_FONT)
			head.add_theme_font_size_override("font_size", 24)
			head.add_theme_color_override("font_color", GOLD)
			list.add_child(head)
			var note := Label.new()
			note.text = sec.note
			note.add_theme_font_size_override("font_size", 14)
			note.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
			list.add_child(note)
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 18)
			grid.add_theme_constant_override("v_separation", 10)
			list.add_child(grid)
			for id in ids:
				grid.add_child(_piece_guide_row(id)))


## One piece in the guide: picture on the left, words on the right.
func _piece_guide_row(id: String) -> Control:
	var row := HBoxContainer.new()
	row.name = id
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size = Vector2(375, 72)
	var pic_bg := PanelContainer.new()
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	bg.set_corner_radius_all(10)
	pic_bg.add_theme_stylebox_override("panel", bg)
	pic_bg.custom_minimum_size = Vector2(72, 72)
	pic_bg.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var tex: Texture2D = thumbnails.texture_for(id) if thumbnails else null
	if tex:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(72, 72)
		pic_bg.add_child(pic)
	row.add_child(pic_bg)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := Label.new()
	title.text = PieceCatalog.display_name(id) + ("   NEW!" if PieceCatalog.is_new(id) else "")
	title.add_theme_font_override("font", TITLE_FONT)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", GOLD if PieceCatalog.is_track(id) else Color.WHITE)
	words.add_child(title)
	var about := Label.new()
	about.text = PieceCatalog.info(id).about
	about.add_theme_font_size_override("font_size", 15)
	about.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	words.add_child(about)
	var tip := Label.new()
	tip.text = PieceGuide.tip(id)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 13)
	tip.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	words.add_child(tip)
	row.add_child(words)
	return row


func _build_pause_page() -> void:
	var page := _page("pause", "PAUSED")
	_button(page, "RESUME", func(): resume_requested.emit(), true)
	_retry_button = _button(page, "RETRY FRAME", func(): restart_frame_requested.emit())
	_photo_button = _button(page, "PHOTO MODE", func(): photo_requested.emit())
	_button(page, "SETTINGS", func(): _push("settings"))
	_button(page, "CONTROLS", func(): _push("controls"))
	_button(page, "QUIT TO MENU", func(): quit_to_menu_requested.emit())


## PLAY > PIECES: switch pieces, items and track cards on or off for the
## draft (and the chaos crate). Handy for leaving out a piece your friends
## hate, or for a match of nothing but bombs. Saved in settings.cfg.
func _build_pieces_page() -> void:
	var page := _page("piece_picker", "PIECES")
	_note(page, "Pieces switched OFF never turn up in the draft. Online, the host's choice counts. The daily challenge uses every piece.")
	var count := _note(page, "")
	count.add_theme_font_size_override("font_size", 20)
	count.add_theme_color_override("font_color", GOLD)
	var rows := {}
	var refresh := func():
		var on := 0
		for id in rows:
			rows[id].index = 0 if settings.piece_on(id) else 1
			rows[id].modulate.a = 1.0 if settings.piece_on(id) else 0.55   # OFF rows fade
			on += 1 if settings.piece_on(id) else 0
		count.text = "%d OF %d ON" % [on, rows.size()]
		if on == 0:
			count.text += "  ·  all off plays with everything"
	_button(page, "ALL ON", func():
		settings.pieces_off.clear()
		_save()
		refresh.call())
	for group in [["piece", "ON THE LANE"], ["bomb", "ITEMS"], ["track", "TRACK CARDS"]]:
		var head := Label.new()
		head.text = group[1]
		head.add_theme_font_override("font", TITLE_FONT)
		head.add_theme_font_size_override("font_size", 20)
		head.add_theme_color_override("font_color", GOLD)
		page.add_child(head)
		for id in PieceCatalog.ids():
			if PieceCatalog.info(id).kind != group[0]:
				continue
			var row := _stepper(page, PieceCatalog.display_name(id).to_upper(), ["ON", "OFF"])
			row.value_changed.connect(func(i):
				settings.set_piece_on(id, i == 0)
				_save()
				refresh.call())
			rows[id] = row
	page.set_meta("sync", refresh)
	_button(page, "BACK", back)


## "PIECES" on the PLAY page and in the lobby, with how many are off.
func _pieces_button_text() -> String:
	var off := 0
	for id in PieceCatalog.ids():
		off += 0 if settings.piece_on(id) else 1
	return "PIECES" if off == 0 else "PIECES   ·  %d OFF" % off


# ------------------------------------------------------------ Widgets

func _page(name: String, heading: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.set_corner_radius_all(18)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2(72, 214)
	panel.custom_minimum_size = Vector2(440, 0)
	_root.add_child(panel)
	# Long pages (SETTINGS) scroll instead of running off a small screen;
	# the list follows the highlighted row, so controllers work too.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	var fit := func():
		var screen_h := get_viewport().get_visible_rect().size.y
		# Wide pages (CONTROLS, ACHIEVEMENTS) reach under the logo's
		# PARTY BOWLING! sticker, so they stop just below it instead of
		# just below the letters.
		var top_limit := LOGO_LETTERS_BOTTOM if panel.get_combined_minimum_size().x < STICKER_LEFT - panel.position.x else LOGO_STICKER_BOTTOM
		var stretch: Control = box.get_meta("stretch") if box.has_meta("stretch") else null
		var want := box.get_combined_minimum_size().y
		if stretch:
			# A page with its own scrolling list: the list takes whatever
			# room is left, so the page itself never needs a second scroll bar.
			var others := box.get_combined_minimum_size().y - stretch.custom_minimum_size.y
			var inner_want: float = stretch.get_child(0).get_combined_minimum_size().y if stretch.get_child_count() > 0 else 0.0
			var left := screen_h - top_limit - PANEL_BOTTOM_ROOM - others
			stretch.custom_minimum_size.y = clampf(left, 160.0, maxf(inner_want, 160.0))
			want = others + stretch.custom_minimum_size.y
		# Slide up toward the logo first. If that still isn't enough room
		# but tucking the logo away would make the whole page fit, do that.
		# Otherwise keep the logo and scroll (very long pages like SETTINGS).
		var free := screen_h - want - PANEL_BOTTOM_ROOM
		var hide_logo := free < top_limit and free >= PANEL_TOP_NO_LOGO
		panel.set_meta("hide_logo", hide_logo)
		panel.position.y = clampf(screen_h - want - PANEL_BOTTOM_ROOM, PANEL_TOP_NO_LOGO if hide_logo else top_limit, 214.0)
		var room := screen_h - panel.position.y - PANEL_BOTTOM_ROOM
		scroll.custom_minimum_size.y = minf(want, maxf(room, 200.0))
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if want > room else ScrollContainer.SCROLL_MODE_DISABLED
		panel.reset_size()
		if panel.visible:
			_update_logo()
	box.minimum_size_changed.connect(fit, CONNECT_DEFERRED)
	panel.visibility_changed.connect(fit, CONNECT_DEFERRED)
	get_viewport().size_changed.connect(fit)
	box.add_child(RetroTitle.Trim.new())
	if heading != "":
		var h := Label.new()
		h.text = heading
		h.add_theme_font_override("font", TITLE_FONT)
		h.add_theme_font_size_override("font_size", 34)
		h.add_theme_color_override("font_color", GOLD)
		box.add_child(h)
	panel.visibility_changed.connect(func():
		if panel.visible and box.has_meta("sync") and settings:
			box.get_meta("sync").call())
	_pages[name] = panel
	return box


func _button(parent: Control, text: String, action: Callable, big := false, tag := "") -> Button:
	var b := Button.new()
	b.text = text if tag == "" else "%s   ·  %s" % [text, tag]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", TITLE_FONT)
	b.add_theme_font_size_override("font_size", 34 if big else 26)
	_style_button(b, big)
	if tag != "":
		b.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
		b.add_theme_color_override("font_focus_color", Color(1, 1, 1, 0.7))
		b.add_theme_color_override("font_hover_color", Color(1, 1, 1, 0.7))
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _stepper(parent: Control, caption: String, options: Array) -> Stepper:
	var s := Stepper.new()
	s.caption = caption
	s.options = options
	s.alignment = HORIZONTAL_ALIGNMENT_LEFT
	s.add_theme_font_size_override("font_size", 22)
	_style_button(s, false)
	parent.add_child(s)
	return s


func _note(parent: Control, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(440, 0)
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	parent.add_child(l)
	return l


func _style_button(b: Button, big: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1, 1, 1, 0.06)
	normal.set_corner_radius_all(12)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 8 if big else 5
	normal.content_margin_bottom = 8 if big else 5
	var hot := normal.duplicate()
	hot.bg_color = GOLD
	var pressed := hot.duplicate()
	pressed.bg_color = GOLD.darkened(0.2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hot)
	b.add_theme_stylebox_override("focus", hot)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color(0.08, 0.06, 0.04))
	b.add_theme_color_override("font_focus_color", Color(0.08, 0.06, 0.04))
	b.add_theme_color_override("font_pressed_color", Color(0.08, 0.06, 0.04))
	b.focus_entered.connect(func():
		b.add_theme_stylebox_override("normal", hot)
		# A little springy pop when a button lights up.
		b.pivot_offset = Vector2(24, b.size.y / 2.0)
		b.scale = Vector2(1.06, 1.06)
		b.rotation = deg_to_rad(-1.2)
		var tw := b.create_tween().set_parallel()
		tw.tween_property(b, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "rotation", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.focus_exited.connect(func(): b.add_theme_stylebox_override("normal", normal))
	b.mouse_entered.connect(b.grab_focus)


func _save() -> void:
	settings.save_to_disk()
	settings.apply()
	settings_changed.emit()


## W/S and E work in menus too, alongside the arrows and Enter.
func _add_menu_keys() -> void:
	for pair in [["ui_up", KEY_W], ["ui_down", KEY_S], ["ui_left", KEY_A],
			["ui_right", KEY_D], ["ui_accept", KEY_E]]:
		var ev := InputEventKey.new()
		ev.physical_keycode = pair[1]
		if not InputMap.action_has_event(pair[0], ev):
			InputMap.action_add_event(pair[0], ev)
