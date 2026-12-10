extends RefCounted

const CARDS := [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,
	26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53]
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

static func draw(pool: Array, luck: int, rng: RandomNumberGenerator) -> int:
	var n := pool.size()
	var i := rng.randi_range(0, n - 1)
	# Occasionally compare a second distinct candidate. Only the winner leaves the deck.
	if luck > 0 and n > 1 and rng.randi_range(0, 999) < clampi(luck, 0, 100):
		var j := rng.randi_range(0, n - 2)
		if j >= i:
			j += 1
		if rank_of(pool[j]) > rank_of(pool[i]):
			i = j
	var card: int = pool[i]
	pool[i] = pool.back()
	pool.pop_back()
	return card

static func deal(hand_size: int, luck_a: int, luck_b: int, rng: RandomNumberGenerator) -> Array:
	var pool := CARDS.duplicate()
	var hands := [[], []]
	var first := rng.randi_range(0, 1)
	for pair in hand_size:
		for offset in 2:
			var seat := (first + offset) % 2
			hands[seat].append(draw(pool, luck_a if seat == 0 else luck_b, rng))
	return hands
