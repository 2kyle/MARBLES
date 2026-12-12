class_name Reactions
extends Control
## QUICK REACTIONS: press your react key during the draft, the build or the
## roll and a little speech bubble pops up over you with a picture in it:
## a laughing face, an angry face, a thumbs up or a "wow" face. No words
## and no sound, just pictures, so it works the same online.
##
## Where the bubble shows:
##   draft  - over your card pointer
##   build  - over your build cursor
##   roll   - over your marble
##
## Keys: P1 F, P2 / (slash), P3 P, P4 Num +. Each press shows the next
## picture (tap a few times to pick one). On a controller, flick the right
## stick: left laugh, right angry, up thumbs up, down wow.
##
## The pictures are drawn in code with simple shapes, the same way the
## controls diagram is, so no image files are needed.
##
##   reactions.show_reaction(seat, Reactions.THUMBS, color)
##   reactions.next_reaction(seat, color)    # the key: picks the next one
##   reactions.anchor = func(seat): return Vector2(...) or null
##
## main.gd decides who pressed what (and the host sends it to online
## guests as a "react" event); this file only draws.

enum { LAUGH, ANGRY, THUMBS, WOW }
const NAMES := ["LAUGH", "ANGRY", "THUMBS UP", "WOW"]
const COUNT := 4

## Seconds a bubble stays up.
const LIFE := 2.2
## Seconds of fading at the end.
const FADE := 0.35
## A press within this long of the last one changes the picture in the
## same bubble instead of starting a new one.
const SWAP_TIME := LIFE
## Bubble radius in pixels (before the pop-in squash).
const RADIUS := 30.0
## How far above the anchor point the bubble's middle sits.
const LIFT := 52.0

const INK := Color(0.08, 0.06, 0.12)
const SKIN := Color(1.0, 0.82, 0.25)
const ANGRY_SKIN := Color(0.98, 0.45, 0.3)

## Where each seat's bubble points to, in screen pixels: a Callable that
## takes the seat and returns a Vector2, or null to hide it (off screen).
var anchor: Callable

## seat -> {"kind", "age", "color"}
var _live := {}
## The picture each seat used last (the next key press starts from here).
var _last: Array = [LAUGH, LAUGH, LAUGH, LAUGH]
## Where each bubble was drawn last frame (pushed apart so they don't stack).
var _drawn := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## Show picture `kind` over `seat`, in a bubble edged in `color`.
func show_reaction(seat: int, kind: int, color: Color) -> void:
	kind = posmod(kind, COUNT)
	var age := 0.0
	# Swapping pictures in a bubble that's already up: no new pop.
	if _live.has(seat) and _live[seat].age < LIFE - FADE:
		age = minf(_live[seat].age, 0.3)
	_live[seat] = {"kind": kind, "age": age, "color": color}
	_last[seat] = kind
	queue_redraw()


## The react key: the picture after the one in the bubble now (or, with no
## bubble up, the one this seat used last). Returns the picture shown.
func next_reaction(seat: int, color: Color) -> int:
	var kind: int = _last[seat]
	if is_showing(seat):
		kind = posmod(kind + 1, COUNT)
	show_reaction(seat, kind, color)
	return kind


func is_showing(seat: int) -> bool:
	return _live.has(seat) and _live[seat].age < SWAP_TIME


## The picture over `seat` right now, or -1 for none.
func showing(seat: int) -> int:
	return _live[seat].kind if _live.has(seat) else -1


func clear() -> void:
	_live.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if _live.is_empty():
		return
	for seat in _live.keys():
		_live[seat].age += delta
		if _live[seat].age >= LIFE:
			_live.erase(seat)
	queue_redraw()


## Where every live bubble goes this frame, pushed apart a little so four
## marbles side by side at the start gate don't hide each other's bubbles.
func _layout() -> Dictionary:
	var spots := {}
	for seat in _live:
		var at = anchor.call(seat) if anchor.is_valid() else null
		if at is Vector2:
			spots[seat] = (at as Vector2) - Vector2(0, LIFT)
	var seats := spots.keys()
	var room := RADIUS * 2.2
	for _pass in 4:
		for i in seats.size():
			for j in range(i + 1, seats.size()):
				var a: Vector2 = spots[seats[i]]
				var b: Vector2 = spots[seats[j]]
				var d := b - a
				if d.length() >= room:
					continue
				if d.length() < 0.01:
					d = Vector2(1, 0) if seats[i] < seats[j] else Vector2(-1, 0)
				var push := d.normalized() * (room - d.length()) * 0.5
				spots[seats[i]] = a - push
				spots[seats[j]] = b + push
	return spots


func _draw() -> void:
	var spots := _layout()
	_drawn = spots
	for seat in spots:
		var r: Dictionary = _live[seat]
		var t: float = r.age
		# Pop in big, settle, float up a touch, fade out.
		var s := 1.0
		if t < 0.12:
			s = lerpf(0.2, 1.2, t / 0.12)
		elif t < 0.25:
			s = lerpf(1.2, 1.0, (t - 0.12) / 0.13)
		var fade := clampf((LIFE - t) / FADE, 0.0, 1.0)
		var at: Vector2 = spots[seat] - Vector2(0, 8.0 * t)
		var tip: Vector2 = spots[seat] + Vector2(0, LIFT * 0.55)
		draw_set_transform(at, 0.0, Vector2(s, s))
		_bubble(Vector2.ZERO, (tip - at) / s, r.color, fade)
		_picture(r.kind, Vector2.ZERO, RADIUS * 0.72, fade)
		if PlayerSymbols.enabled:
			var tex := PlayerSymbols.texture(seat)
			draw_texture_rect(tex, Rect2(Vector2(RADIUS * 0.5, -RADIUS * 1.1), Vector2(18, 18)), false, Color(1, 1, 1, fade))
	draw_set_transform(Vector2.ZERO)


## The white speech bubble, edged in the player's colour, with a tail
## pointing down at `tip`.
func _bubble(c: Vector2, tip: Vector2, color: Color, a: float) -> void:
	var dir := (tip - c).normalized()
	var side := Vector2(-dir.y, dir.x) * RADIUS * 0.38
	var base := c + dir * RADIUS * 0.7
	var tail := PackedVector2Array([base + side, base - side, c + dir * (RADIUS + 14.0)])
	# Shadow, coloured edge, white middle.
	draw_circle(c + Vector2(3, 4), RADIUS + 4, Color(0, 0, 0, 0.3 * a))
	draw_colored_polygon(tail, _a(color, a))
	draw_circle(c, RADIUS + 4, _a(color, a))
	var inner := PackedVector2Array([base + side * 0.6, base - side * 0.6, c + dir * (RADIUS + 7.0)])
	draw_colored_polygon(inner, _a(Color.WHITE, a))
	draw_circle(c, RADIUS, _a(Color.WHITE, a))


## One picture, `r` pixels round, centred on `c`.
func _picture(kind: int, c: Vector2, r: float, a: float) -> void:
	match kind:
		THUMBS:
			_thumbs(c, r, a)
			return
	var skin := ANGRY_SKIN if kind == ANGRY else SKIN
	draw_circle(c, r, _a(skin, a))
	draw_arc(c, r, 0.0, TAU, 32, _a(INK, a), 2.5, true)
	var ex := r * 0.36
	var ey := -r * 0.2
	match kind:
		LAUGH:
			# Squeezed-shut happy eyes (^ ^), a big open grin and tears.
			for sx in [-1.0, 1.0]:
				var e := c + Vector2(ex * sx, ey)
				draw_polyline(PackedVector2Array([e + Vector2(-r * 0.16, r * 0.08), e + Vector2(0, -r * 0.1),
						e + Vector2(r * 0.16, r * 0.08)]), _a(INK, a), 2.5, true)
				draw_circle(c + Vector2(r * 0.78 * sx, -r * 0.05), r * 0.12, _a(Color(0.45, 0.75, 1.0), a))
			var mouth := PackedVector2Array([c + Vector2(-r * 0.55, r * 0.1)])
			for i in 9:
				var ang := PI * i / 8.0
				mouth.append(c + Vector2(-cos(ang) * r * 0.55, r * 0.1 + sin(ang) * r * 0.55))
			draw_colored_polygon(mouth, _a(Color(0.45, 0.08, 0.12), a))
			draw_circle(c + Vector2(0, r * 0.5), r * 0.18, _a(Color(1.0, 0.45, 0.55), a))
		ANGRY:
			# Slanted brows, small eyes, a frown and a puff of steam.
			for sx in [-1.0, 1.0]:
				var e := c + Vector2(ex * sx, ey + r * 0.05)
				draw_line(e + Vector2(-r * 0.2 * sx, -r * 0.3), e + Vector2(r * 0.14 * sx, -r * 0.14), _a(INK, a), 3.5, true)
				draw_circle(e, r * 0.09, _a(INK, a))
			draw_arc(c + Vector2(0, r * 0.62), r * 0.32, PI * 1.15, PI * 1.85, 10, _a(INK, a), 3.0, true)
			draw_circle(c + Vector2(r * 0.85, -r * 0.85), r * 0.16, _a(Color(1, 1, 1, 0.9), a))
			draw_circle(c + Vector2(r * 1.05, -r * 1.05), r * 0.11, _a(Color(1, 1, 1, 0.9), a))
		WOW:
			# Big round eyes and an O mouth.
			for sx in [-1.0, 1.0]:
				var e := c + Vector2(ex * sx, ey)
				draw_circle(e, r * 0.2, _a(Color.WHITE, a))
				draw_arc(e, r * 0.2, 0.0, TAU, 16, _a(INK, a), 2.0, true)
				draw_circle(e, r * 0.09, _a(INK, a))
			draw_circle(c + Vector2(0, r * 0.42), r * 0.2, _a(Color(0.45, 0.08, 0.12), a))
			draw_arc(c + Vector2(0, r * 0.42), r * 0.2, 0.0, TAU, 16, _a(INK, a), 2.0, true)


## A thumbs up: a fist with the thumb pointing up, and a little sleeve.
func _thumbs(c: Vector2, r: float, a: float) -> void:
	var skin := _a(SKIN, a)
	var ink := _a(INK, a)
	var fist := Rect2(c + Vector2(-r * 0.45, -r * 0.1), Vector2(r * 1.05, r * 0.9))
	var thumb := Rect2(c + Vector2(-r * 0.45, -r * 0.95), Vector2(r * 0.42, r * 1.0))
	var sleeve := Rect2(c + Vector2(-r * 0.85, -r * 0.05), Vector2(r * 0.42, r * 0.85))
	for box in [[sleeve, Color(0.35, 0.55, 0.95)], [thumb, SKIN], [fist, SKIN]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = _a(box[1], a)
		sb.set_corner_radius_all(int(r * 0.2))
		sb.border_color = ink
		sb.set_border_width_all(2)
		sb.anti_aliasing = true
		draw_style_box(sb, box[0])
	# Fold lines between the fingers.
	for i in range(1, 4):
		var y := fist.position.y + fist.size.y * i / 4.0
		draw_line(Vector2(fist.position.x + fist.size.x * 0.45, y), Vector2(fist.end.x - 2.0, y), ink, 2.0, true)
	# Cover the seam where the thumb meets the fist.
	draw_rect(Rect2(thumb.position + Vector2(2, thumb.size.y - 6), Vector2(thumb.size.x - 4, 6)), skin)


static func _a(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, col.a * a)
