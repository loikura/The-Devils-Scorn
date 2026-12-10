extends RefCounted
## Fixed point tickets: 3000 tickets are exactly one full offer position.
const TYPES := ["theft", "fraud", "lust"]
const TOTAL := 3000

static func weights(stats: Dictionary, luck: int = 0, locks: Array = []) -> Dictionary:
	var tickets := {}
	for kind in TYPES:
		if locks.has(kind):
			tickets[kind] = 1
	if not tickets.is_empty():
		return {"total": tickets.size(), "tickets": tickets}
	var remaining := TOTAL
	for kind in TYPES:
		var stat := clampi(int(stats.get(kind, 0)), 0, 100)
		var count := mini(1000, 300 + 7 * stat + roundi(0.6 * clampi(luck, 0, 100)))
		tickets[kind] = count
		remaining -= count
	tickets["common"] = remaining
	return {"total": TOTAL, "tickets": tickets}

static func roll_category(dist: Dictionary, rng: RandomNumberGenerator) -> String:
	var ticket := rng.randi_range(0, dist.total - 1)
	for kind in dist.tickets:
		ticket -= int(dist.tickets[kind])
		if ticket < 0:
			return kind
	assert(false, "incomplete ticket distribution")
	return ""

static func offer_categories(stats: Dictionary, rng: RandomNumberGenerator, luck: int = 0, locks: Array = []) -> Array[String]:
	var dist := weights(stats, luck, locks)
	var slots: Array[String] = []
	for i in 4:
		slots.append(roll_category(dist, rng))
	return slots
