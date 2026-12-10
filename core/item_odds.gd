extends RefCounted
## One roll per offer slot, using the acting character's attributes.
## Keys in stats must be registered item categories, excluding "common".
static func weights(stats: Dictionary) -> Dictionary:
	var tickets := {}
	var sum := 0
	var categories := stats.keys()
	categories.sort()
	for category in categories:
		if category == "common":
			continue
		var value := clampi(int(stats[category]), 0, 100)
		tickets[category] = value * 2
		sum += value
	var total := maxi(600, sum * 3)
	tickets["common"] = total - sum * 2
	return {"tickets": tickets, "total": total}

static func offer_categories(stats: Dictionary, rng: RandomNumberGenerator) -> Array[String]:
	var dist := weights(stats)
	var slots: Array[String] = []
	for slot in 4:
		var roll := rng.randi_range(0, dist.total - 1)
		for category in dist.tickets:
			roll -= int(dist.tickets[category])
			if roll < 0:
				slots.append(category)
				break
	return slots
