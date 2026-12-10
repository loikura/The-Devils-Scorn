extends RefCounted
## A private mutable deck per run. One shuffle consumes the same RNG stream
## and uses the same rank order as the original prototype.
const ORDERED := [
	2,3,4,5,6,7,8,9,10,11,12,13,14,
	2,3,4,5,6,7,8,9,10,11,12,13,14,
	2,3,4,5,6,7,8,9,10,11,12,13,14,
	2,3,4,5,6,7,8,9,10,11,12,13,14
]
var cards: Array

func shuffle(rng: RandomNumberGenerator) -> void:
	cards = ORDERED.duplicate()
	for i in range(cards.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var old: int = cards[i]
		cards[i] = cards[j]
		cards[j] = old

func draw() -> int:
	return cards.pop_back()

func remaining() -> int:
	return cards.size()
