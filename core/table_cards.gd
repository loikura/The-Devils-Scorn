extends RefCounted

const COUNT := 54
const ACE_CLUBS := (14 - 2) * 4
const SUITS := ["♣","♦","♥","♠"]
const FACES := ["2","3","4","5","6","7","8","9","10","J","Q","K","A"]

static func rank_of(card: int) -> int:
	if card >= 52:
		return card - 37
	return (card >> 2) + 2

static func label(card: int) -> String:
	if card >= 52:
		return "小王" if card == 52 else "大王"
	return SUITS[card % 4] + FACES[card >> 2]

static func mirror(card: int) -> int:
	return COUNT - 1 - card

static func color(card: int) -> String:
	if card >= 52:
		return ""
	return "red" if card % 4 in [1, 2] else "black"

static func draw(luck: int, rng: RandomNumberGenerator) -> int:
	var card := rng.randi_range(0, COUNT - 1)
	if luck > 0 and rng.randi_range(0, 999) < clampi(luck, 0, 100):
		var other := rng.randi_range(0, COUNT - 1)
		if rank_of(other) > rank_of(card):
			return other
	return card

static func deal(hand_size: int, luck_a: int, luck_b: int, rng: RandomNumberGenerator) -> Array:
	var hands := [[], []]
	for pair in hand_size:
		hands[0].append(draw(luck_a, rng))
		hands[1].append(draw(luck_b, rng))
	return hands
