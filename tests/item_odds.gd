extends SceneTree

const Odds = preload("res://core/item_odds.gd")

func verify() -> String:
	for a in 101:
		for b in 101:
			var result := Odds.weights({"fraud": a, "theft": b})
			if result.total != 600 or result.tickets.fraud != 2*a or result.tickets.theft != 2*b or result.tickets.common != 600-2*a-2*b:
				return "two-attribute curve"
	for stats in [{}, {"a": -10, "b": 140}, {"a":100, "b":100, "c":100}, {"d":99,"b":80,"a":92,"c":10}]:
		var result := Odds.weights(stats)
		var sum := 0
		for category in result.tickets:
			var n: int = result.tickets[category]
			if category != "common" and n * 3 > result.total:
				return "special exceeds cap"
			sum += n
		if sum != result.total or 3*result.tickets.common < result.total:
			return "invalid probability budget"
	var rng := RandomNumberGenerator.new()
	rng.seed = 1907
	var slots := Odds.offer_categories({"theft": 100, "fraud": 50},rng)
	rng.seed = 1907
	if slots.size() != 4 or slots != Odds.offer_categories({"fraud": 50, "theft": 100},rng):
		return "offer reproducibility"
	if Odds.offer_categories({},rng).count("common") != 4:
		return "empty categories"
	return ""

func _initialize() -> void:
	var error := verify()
	if error.is_empty():
		print("PASS: 10,201 attribute pairs, cap boundaries, replay order and four-slot offers")
	else:
		push_error(error)
	quit(0 if error.is_empty() else 1)
