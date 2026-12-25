class_name PointsBars
extends VBoxContainer
## POINTS BREAKDOWN BARS: under the scoreboard after each frame, every
## player gets a bar that grows in coloured chunks, one chunk for each way
## they scored that frame (PINS, SWEEP, RACE, KO, TRAP, GOLD, CROWN,
## and DOUBLE in the BIG FINISH), with a small
## label on each chunk. So it's clear at a glance why someone scored.
##
## It only reads the frame result that Scoring.score_frame() made (the
## same Dictionary online guests get from the host), so the bars always add
## up to the frame score. If a rule ever changes a bonus (or zeroes it),
## that chunk just gets smaller or disappears.
##
##   var bars := PointsBars.new()
##   bars.set_result(game.last_result, names, colors)   # every frame is fine
##   bars.play()                                        # grow the chunks in
##
## Fonts: Righteous for the names and totals, Chakra Petch (the project
## theme) for the small chunk labels. The chunks are plain boxes with
## round corners, so UIFeel carves them into chipped stone like the rest.

const TITLE_FONT := preload("res://fonts/Righteous-Regular.ttf")

## Each way to score: the key in the frame result, the word on the chunk
## and its colour. The order is the order the chunks stack in.
const SOURCES := [
	{"key": "pins", "label": "PINS", "color": Color(0.36, 0.62, 0.95)},
	{"key": "sweep", "label": "SWEEP", "color": Color(1.0, 0.76, 0.2)},
	{"key": "race", "label": "RACE", "color": Color(0.3, 0.82, 0.48)},
	{"key": "knockouts", "label": "KO", "color": Color(0.98, 0.5, 0.22)},
	{"key": "traps", "label": "TRAP", "color": Color(0.74, 0.45, 0.95)},
	{"key": "gold", "label": "GOLD", "color": Color(0.9, 0.86, 0.3)},
	{"key": "bounty", "label": "CROWN", "color": Color(0.2, 0.74, 0.78)},
	{"key": "double", "label": "DOUBLE", "color": Color(1.0, 0.42, 0.62)},
]
## Points that no source above explains (a future rule): a grey chunk.
const OTHER := {"key": "other", "label": "BONUS", "color": Color(0.62, 0.64, 0.7)}

## Sizes in pixels. MIN_CHUNK is wide enough for a two-digit number.
const NAME_W := 128.0
const TOTAL_W := 64.0
const BAR_H := 26.0
const MIN_CHUNK := 30.0
const GAP := 3.0
const LABEL_SIZE := 13
## When each player's bar starts growing (matches the scoreboard counting
## each player's points in one after another), and the gap between chunks.
const START := 0.45
const PER_PLAYER := 0.35
const PER_CHUNK := 0.14
const GROW_TIME := 0.24

var _title: Label
var _rows: Array = []        # one Dictionary per player (see _make_row)
var _key := ""               # what the bars show now, to skip rebuilding
var _unit := 1.0             # pixels per point


## One player's frame points, split by where they came from. Returns an
## Array of {key, label, color, points}, only the sources that scored,
## in stacking order. The points always add up to result.points[p].
static func breakdown(result: Dictionary, p: int) -> Array:
	var out := []
	if result.is_empty():
		return out
	var sum := 0
	for s in SOURCES:
		var list: Array = result.get(s.key, [])
		var pts: int = list[p] if p < list.size() else 0
		sum += pts
		if pts != 0:
			out.append({"key": s.key, "label": s.label, "color": s.color, "points": pts})
	var points: Array = result.get("points", [])
	var total: int = points[p] if p < points.size() else sum
	if total != sum:
		out.append({"key": OTHER.key, "label": OTHER.label, "color": OTHER.color, "points": total - sum})
	return out


## The words on a chunk: "PINS 7" for pins, "+5"-style for bonuses.
static func chunk_text(chunk: Dictionary, short := false) -> String:
	var n := str(chunk.points) if chunk.key == "pins" else "%+d" % chunk.points
	return n if short else "%s %s" % [chunk.label, n]


func _init() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = Label.new()
	_title.text = "THIS FRAME"
	_title.add_theme_font_override("font", TITLE_FONT)
	_title.add_theme_font_size_override("font_size", 16)
	_title.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	add_child(_title)
	resized.connect(_layout)


## Show a frame result. `names` and `colors` have one entry per player.
## Cheap to call every frame: it only rebuilds when something changed.
func set_result(result: Dictionary, names: Array, colors: Array) -> void:
	var key := "%s|%s|%s|%s" % [str(result), str(names), str(colors), PlayerSymbols.enabled]
	if key == _key:
		return
	_key = key
	while _rows.size() < names.size():
		_rows.append(_make_row())
	for i in _rows.size():
		var row: Dictionary = _rows[i]
		(row.box as Control).visible = i < names.size()
		if i >= names.size():
			continue
		var name_l: Label = row.name
		name_l.text = names[i]
		name_l.add_theme_color_override("font_color", (colors[i] as Color).lightened(0.25))
		PlayerSymbols.mark(name_l, i)
		var points: Array = result.get("points", [])
		var total: int = points[i] if i < points.size() else 0
		(row.total as Label).text = "+%d" % total if total > 0 else "0"
		_fill_chunks(row, breakdown(result, i))
	_layout()


## Grow every bar in, one player after another, chunk by chunk.
func play() -> void:
	for p in _rows.size():
		var row: Dictionary = _rows[p]
		(row.total as Label).modulate.a = 0.0
		var t := create_tween()
		t.tween_interval(START + p * PER_PLAYER + row.chunks.size() * PER_CHUNK)
		t.tween_property(row.total, "modulate:a", 1.0, 0.2)
		for i in row.chunks.size():
			var c: Dictionary = row.chunks[i]
			c.grow = 0.0
			(c.label as Label).modulate.a = 0.0
			var ct := create_tween()
			ct.tween_interval(START + p * PER_PLAYER + i * PER_CHUNK)
			ct.tween_method(func(v: float):
				c.grow = v
				_layout(), 0.0, 1.0, GROW_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			ct.tween_callback(func():
				c.grow = 1.0
				_layout()
				_land(c))
	_layout()


## Show everything at full size straight away (no animation).
func finish() -> void:
	for row in _rows:
		(row.total as Label).modulate.a = 1.0
		for c in row.chunks:
			c.grow = 1.0
			(c.label as Label).modulate.a = 1.0
	_layout()


## Pixels per point the bars use now (for tests).
func unit() -> float:
	return _unit


## The chunk boxes of player p's bar (for tests).
func chunk_boxes(p: int) -> Array:
	if p >= _rows.size():
		return []
	return _rows[p].chunks.map(func(c): return c.box)


# ------------------------------------------------------------ Building

func _make_row() -> Dictionary:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_l := Label.new()
	name_l.custom_minimum_size = Vector2(NAME_W, 0)
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_l.clip_text = true
	name_l.add_theme_font_override("font", TITLE_FONT)
	name_l.add_theme_font_size_override("font_size", 20)
	_outline(name_l, 5)
	box.add_child(name_l)
	var track := Control.new()
	track.custom_minimum_size = Vector2(0, BAR_H)
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.clip_contents = false
	box.add_child(track)
	var total := Label.new()
	total.custom_minimum_size = Vector2(TOTAL_W, 0)
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	total.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	total.add_theme_font_override("font", TITLE_FONT)
	total.add_theme_font_size_override("font_size", 22)
	total.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
	_outline(total, 5)
	box.add_child(total)
	add_child(box)
	box.resized.connect(_layout)
	track.resized.connect(_layout)
	return {"box": box, "name": name_l, "track": track, "total": total, "chunks": []}


func _fill_chunks(row: Dictionary, parts: Array) -> void:
	for c in row.chunks:
		(c.box as Node).queue_free()
	row.chunks = []
	for part in parts:
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st := StyleBoxFlat.new()
		st.bg_color = part.color
		st.set_corner_radius_all(6)
		panel.add_theme_stylebox_override("panel", st)
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", LABEL_SIZE)
		label.add_theme_color_override("font_color", Color.WHITE)
		_outline(label, 4)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		(row.track as Control).add_child(panel)
		(row.track as Control).add_child(label)
		row.chunks.append({"box": panel, "label": label, "part": part, "grow": 1.0})


# ------------------------------------------------------------ Layout

## Place the chunks: each one as wide as its points (all players use the
## same pixels-per-point, so bars compare fairly), but never so thin its
## number can't fit. The words shrink to just the number, or hide, when a
## chunk is too thin for them, so text never spills over.
func _layout() -> void:
	if _rows.is_empty():
		return
	var width := 0.0
	var most := 1
	for row in _rows:
		if not (row.box as Control).visible:
			continue
		width = maxf(width, (row.track as Control).size.x)
		var sum := 0
		for c in row.chunks:
			sum += maxi(c.part.points, 0)
		most = maxi(most, sum)
	if width <= 0.0:
		return
	# The biggest pixels-per-point that lets every bar fit.
	_unit = width / most
	for _i in 40:
		var fits := true
		for row in _rows:
			if (row.box as Control).visible and _row_width(row, _unit) > width + 0.5:
				fits = false
				break
		if fits:
			break
		_unit *= 0.9
	for row in _rows:
		var x := 0.0
		for c in row.chunks:
			var full := _chunk_w(c.part.points, _unit)
			var w: float = full * clampf(c.grow, 0.0, 1.2)
			var box: Control = c.box
			box.visible = c.grow > 0.01
			box.position = Vector2(x, 0)
			box.size = Vector2(maxf(w, 0.0), BAR_H)
			var label: Label = c.label
			label.position = Vector2(x, 0)
			label.size = Vector2(full, BAR_H)
			label.text = _fit_text(label, c.part, full - 6.0)
			x += full * clampf(c.grow, 0.0, 1.0) + GAP


func _chunk_w(points: int, unit: float) -> float:
	return maxf(points * unit, MIN_CHUNK)


func _row_width(row: Dictionary, unit: float) -> float:
	var w := 0.0
	for c in row.chunks:
		w += _chunk_w(c.part.points, unit) + GAP
	return maxf(w - GAP, 0.0)


## The longest text that fits in `room` pixels: "PINS 7", then "7", then
## nothing.
func _fit_text(label: Label, part: Dictionary, room: float) -> String:
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	for short in [false, true]:
		var text := chunk_text(part, short)
		if font == null or font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room:
			return text
	return ""


## A chunk just landed: a punch, a shine across it and a few rock chips
## (the pickaxe-on-rock feel, with no sound).
func _land(c: Dictionary) -> void:
	var box: Control = c.box
	if not is_instance_valid(box):
		return
	(c.label as Label).modulate.a = 1.0
	box.pivot_offset = box.size / 2.0
	box.scale = Vector2(1.0, 1.25)
	box.create_tween().tween_property(box, "scale", Vector2.ONE, 0.2) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	UIFeel.chip(box, c.part.color, 0.35)


func _outline(l: Label, size: int) -> void:
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", size)
