extends SceneTree

const Odds = preload("res://core/item_odds.gd")

func verify() -> String:
	for a in 101:
		for b in 101:
			var result := Odds.weights({"fraud": a, "theft": b})
			if result.total != 3000 or result.tickets.fraud != 300+7*a or result.tickets.theft != 300+7*b or result.tickets.lust != 300 or result.tickets.common != 2100-7*a-7*b:
				return "two-attribute curve"
	for stats in [{}, {"fraud": -10, "lust": 140}, {"fraud":100, "theft":100, "lust":100}]:
		var result := Odds.weights(stats, 100)
		var sum := 0
		for category in result.tickets:
			var n: int = result.tickets[category]
			if category != "common" and (n * 3 > result.total or n < 300):
				return "special exceeds cap"
			sum += n
		if sum != result.total or result.tickets.common < 0:
			return "invalid probability budget"
	var rng := RandomNumberGenerator.new()
	rng.seed = 1907
	var slots := Odds.offer_categories({"theft": 100, "fraud": 50},rng)
	rng.seed = 1907
	if slots.size() != 4 or slots != Odds.offer_categories({"fraud": 50, "theft": 100},rng):
		return "offer reproducibility"
	if Odds.offer_categories({},rng,100,["lust"]).count("lust") != 4:
		return "contract overrides luck"
	if Odds.weights({}, 100, ["lust","fraud","lust"]).tickets != {"lust":1,"fraud":1}:
		return "multiple distinct contracts"
	return ""

func _initialize() -> void:
	var error := verify()
	if error.is_empty():
		print("PASS: 10,201 attribute pairs, cap boundaries, replay order and four-slot offers")
	else:
		push_error(error)
	quit(0 if error.is_empty() else 1)
