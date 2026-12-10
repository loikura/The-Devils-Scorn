extends SceneTree

const Table = preload("res://core/wager_table.gd")
const Cards = preload("res://core/table_cards.gd")
const Odds = preload("res://core/item_odds.gd")
const TRIALS := 8000

func matches(goal: int, luck_a: int, luck_b: int) -> void:
	var wins := 0
	var rounds := 0
	var appeals := 0
	var flips := 0
	var distribution := {}
	for i in TRIALS:
		var rng := RandomNumberGenerator.new()
		rng.seed = 81001+i
		var t := Table.new(rng,goal,{"luck":luck_a},{"luck":luck_b})
		while t.phase!=Table.Phase.DONE:
			t.choose("take_0")
			t.choose("cards")
			var allowed := t.playable(0)
			var high: int = allowed.max()
			var skip := t.can_pass(0) and Cards.rank_of(high)<=11
			var sent: int = allowed.min() if skip else high
			if not t.choose("play_%d"%sent):
				push_error("Rejected simulation play")
				quit(1)
				return
			rounds += 1
			t.choose("skip" if skip else "compare")
			if t.phase == Table.Phase.APPEAL:
				appeals += 1
				t.choose("die")
				if t.last_die == 6: flips += 1
			elif t.phase == Table.Phase.DONE and t.won and not t.used_die:
				wins += 1
		distribution[t.won] = int(distribution.get(t.won,0))+1
	print("matches goal=",goal," luck=",luck_a,"/",luck_b," trials=",TRIALS," first_wins=",wins," appeals=",appeals," sixes=",flips," final_wins=",distribution.get(true,0)," total_rounds=",rounds)

func speed(cached: bool, seed_no: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_no
	var stats := {"theft":30,"fraud":90,"lust":0}
	var dist := Odds.weights(stats,50)
	var count := 0
	var start := Time.get_ticks_usec()
	for i in 50000:
		for j in 4:
			var basis := dist if cached else Odds.weights(stats,50)
			if Odds.roll_category(basis,rng)=="fraud": count+=1
	return [Time.get_ticks_usec()-start, count]

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 10381
	var dist := Odds.weights({"theft":30,"fraud":90},50)
	var counts := {}
	for i in 200000:
		var kind := Odds.roll_category(dist,rng)
		counts[kind] = int(counts.get(kind,0))+1
	print("slots 200000: ",counts)
	var sixes := 0
	for i in 200000:
		if rng.randi_range(1,6)==6: sixes+=1
	print("natural sixes in 200000: ",sixes)
	for lucky in [0,100]:
		var high := 0
		for i in 100000:
			if Cards.rank_of(Cards.draw(lucky,rng))>=14: high+=1
		print("first A or joker /100000 luck=",lucky," high=",high)
	for goal in [1,2,3]:
		matches(goal,50,50)
	matches(2,100,0)
	speed(true,100)
	speed(false,100)
	var base := []
	var opt := []
	for i in 7:
		var a := speed(i%2==0,123)
		var b := speed(i%2!=0,123)
		if a[1]!=b[1]:
			push_error("benchmark changed category sequence");quit(1);return
		base.append(b[0] if i%2==0 else a[0])
		opt.append(a[0] if i%2==0 else b[0])
	base.sort();opt.sort()
	print("200000 slot median microseconds recalc=",base[3]," cached=",opt[3])
	quit()
