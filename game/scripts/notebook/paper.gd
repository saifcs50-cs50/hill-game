class_name Paper
extends RefCounted
## One kind of paper and the pens used on it. Every stage is drawn on its own (StageSpec.paper);
## the menus use graph paper. `current` is what is on screen now, so the UI can match it.

enum Ruling { PLAIN, GRAPH, RULED }

static var current := graph()

var sheet := Color.WHITE
var rule := Color.WHITE ## printed lines
var margin := Color("e8848a") ## the margin line of ruled paper
var ruling := Ruling.PLAIN
var ink := Color.BLACK
var red := Color("d8262c") ## the correcting pen: DRIVE, trick callouts, results
var is_dark := false


static func graph() -> Paper:
	return _make(Color("fbfaf4"), Color("c2dbf2"), Ruling.GRAPH, Color("1a2b80"))


static func legal_pad() -> Paper:
	return _make(Color("fbeb9a"), Color("a9c3c4"), Ruling.RULED, Color("23233a"))


static func plain() -> Paper:
	return _make(Color("fdfefe"), Color("fdfefe"), Ruling.PLAIN, Color("1f78b4"))


static func black() -> Paper:
	var paper := _make(Color("15161b"), Color("15161b"), Ruling.PLAIN, Color("f1efe6"))
	paper.red = Color("ff7a6e")
	paper.is_dark = true
	return paper


static func _make(p_sheet: Color, p_rule: Color, p_ruling: Ruling, p_ink: Color) -> Paper:
	var paper := Paper.new()
	paper.sheet = p_sheet
	paper.rule = p_rule
	paper.ruling = p_ruling
	paper.ink = p_ink
	return paper


## Text colour: the pen, pressed a little harder than for the drawings.
func text() -> Color:
	return ink if is_dark else ink.darkened(0.12)


## Text that matters less, or that cannot be pressed.
func faded() -> Color:
	return text().lerp(sheet, 0.42)


## A grey from Ink, turned round when the paper is dark.
func tone(grey: Color) -> Color:
	return Color(1.0 - grey.r, 1.0 - grey.g, 1.0 - grey.b, grey.a) if is_dark else grey
