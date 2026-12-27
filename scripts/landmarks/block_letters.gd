class_name BlockLetters
extends RefCounted
## Plain block capitals for building names, drawn on a 5 x 7 grid. Names only,
## in this one plain face: no logo, no mascot, no trademarked lettering.

const GLYPHS: Dictionary = {
	"A": [14, 17, 17, 31, 17, 17, 17], "B": [30, 17, 17, 30, 17, 17, 30],
	"C": [14, 17, 16, 16, 16, 17, 14], "D": [30, 17, 17, 17, 17, 17, 30],
	"E": [31, 16, 16, 30, 16, 16, 31], "F": [31, 16, 16, 30, 16, 16, 16],
	"G": [14, 17, 16, 23, 17, 17, 14], "H": [17, 17, 17, 31, 17, 17, 17],
	"I": [14, 4, 4, 4, 4, 4, 14], "J": [7, 2, 2, 2, 2, 18, 12],
	"K": [17, 18, 20, 24, 20, 18, 17], "L": [16, 16, 16, 16, 16, 16, 31],
	"M": [17, 27, 21, 21, 17, 17, 17], "N": [17, 25, 21, 21, 19, 17, 17],
	"O": [14, 17, 17, 17, 17, 17, 14], "P": [30, 17, 17, 30, 16, 16, 16],
	"Q": [14, 17, 17, 17, 21, 18, 13], "R": [30, 17, 17, 30, 20, 18, 17],
	"S": [15, 16, 16, 14, 1, 1, 30], "T": [31, 4, 4, 4, 4, 4, 4],
	"U": [17, 17, 17, 17, 17, 17, 14], "V": [17, 17, 17, 17, 17, 10, 4],
	"W": [17, 17, 17, 21, 21, 27, 17], "X": [17, 17, 10, 4, 10, 17, 17],
	"Y": [17, 17, 10, 4, 4, 4, 4], "Z": [31, 1, 2, 4, 8, 16, 31],
	"&": [12, 18, 20, 8, 21, 18, 13], "0": [14, 17, 19, 21, 25, 17, 14],
	"1": [4, 12, 4, 4, 4, 4, 14], "2": [14, 17, 1, 6, 8, 16, 31],
	"3": [30, 1, 1, 14, 1, 1, 30], "4": [2, 6, 10, 18, 31, 2, 2],
	"5": [31, 16, 30, 1, 1, 17, 14], "6": [14, 16, 30, 17, 17, 17, 14],
	"7": [31, 1, 2, 4, 4, 4, 4], "8": [14, 17, 17, 14, 17, 17, 14],
	"9": [14, 17, 17, 15, 1, 1, 14],
}


## How wide `text` runs at capital height `height`.
static func width(text: String, height: float) -> float:
	return (text.length() * 6.0 - 1.0) * height / 7.0


## Writes `text` centred on `at`, each letter `height` tall. `right` and `up` are
## the reading directions as unit vectors in the landmark's frame, so the words
## can stand on a wall, lie on a lawn or climb a bank of seats. `at` is the
## middle of the text and `thickness` how far the letters stand off the surface.
static func write(kit: LandmarkKit, text: String, at: Vector3, right: Vector3, up: Vector3,
		height: float, color: Color, thickness: float = 0.15) -> void:
	kit.words.append(text) ## On the record, so a gate can read what a sign says.
	var cell := height / 7.0
	var start := at - right * width(text, height) * 0.5 + up * height * 0.5
	for i: int in text.length():
		var rows: Array = GLYPHS.get(text[i], [])
		for r: int in rows.size():
			var c := 0
			while c < 5:
				if not rows[r] & (16 >> c):
					c += 1
					continue
				var from := c
				while c < 5 and rows[r] & (16 >> c):
					c += 1
				var a := start + right * (i * 6 + from) * cell - up * r * cell
				kit.panel(a, right * (c - from) * cell, -up * cell, right.cross(up) * thickness, color)
