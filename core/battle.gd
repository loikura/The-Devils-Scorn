extends RefCounted
## A three-slot boss encounter. options()/choose() are the only UI command boundary.
const WEAPONS := {
	"sword": ["刀剑", "front", 3],
	"hammer": ["锤钝", "front", 3],
	"dagger": ["匕首", "mirror", 4],
	"bow": ["弓弩", "any", 2],
	"hook": ["钩爪", "rear", 3],
	"poison": ["毒药", "front", 1],
	"spear": ["长柄", "middle", 4],
	"gun": ["枪械", "any", 4],
	"shield": ["盾牌", "front", 2],
	"bell": ["乐器·丧钟", "all", 2],
}
const LOADOUTS := {
	"scavenger": ["sword","hammer","shield","bell"],
	"sheriff": ["gun","bow","spear"],
	"thief": ["dagger","poison"],
}
# name, cost, target, damage. Each identity has three moves apart from its weapon.
const MOVES := {
	"scavenger": [["投石",1,"any",1],["砸阵",3,"front",9],["横扫",5,"all",6]],
	"sheriff": [["点名",2,"any",3],["压阵",4,"middle",12],["追缉",4,"any",11]],
	"thief": [["飞掷",2,"any",3],["背刺",3,"rear",9],["截杀",5,"mirror",15]],
}

enum Phase { SETUP, ACTIVE, DONE }
var phase := Phase.SETUP
var roster: Dictionary
var leader: String
var stolen: bool
var rng: RandomNumberGenerator
var formation: Array = []
var weapons := {}
var units := {}
var lines := [[], []]
var queue := []
var turn := ""
var ap := 0
var round_no := 0
var result := ""
var journal: Array[String] = []

func _init(party: Dictionary, core: String, has_hook: bool, random: RandomNumberGenerator) -> void:
	roster = party
	leader = core
	stolen = has_hook
	rng = random
	for id in roster:
		weapons[id] = LOADOUTS[id][0]

func formations() -> Array:
	var ids := roster.keys()
	if ids.size() == 1:
		return [ids]
	var best := 99
	var choices := []
	# Two end slots uniquely determine a permutation for a roster of two or three.
	var all_fearful := true
	for id in ids:
		if roster[id].fear <= 50:
			all_fearful = false
	for front in ids:
		if all_fearful and front != leader:
			continue
		if not all_fearful and roster[front].fear > 50:
			continue
		for back in ids:
			if front == back:
				continue
			var penalty := int(roster[back].pride > 50)
			if penalty > best:
				continue
			if penalty < best:
				choices.clear()
				best = penalty
			var order := [front]
			for id in ids:
				if id != front and id != back:
					order.append(id)
			order.append(back)
			choices.append(order)
	return choices

func _new_unit(id: String, title: String, side: int, weapon: String, health: int, priority: int = 0) -> void:
	units[id] = {"name": title, "side":side, "weapon":weapon, "hp":health, "max_hp":health,
		"guard":3 if weapon == "shield" else 0, "ammo":2, "toxin":0, "supplies":1, "priority":priority, "hits":0}
	lines[side].append(id)

static func position_ap(slot: int, team_size: int) -> int:
	if slot == team_size - 1: return 5
	return 3 + slot

func start() -> void:
	for id in formation:
		var person: Dictionary = roster[id]
		_new_unit(id, person.name, 0, weapons[id], person.get("max_hp", 28), person.get("initiative", 0))
		var unit: Dictionary = units[id]
		var equipment: Array = person.get("items", [])
		unit.hp = clampi(person.get("hp", unit.max_hp), 1, unit.max_hp)
		unit.supplies += equipment.count("备用止血包")
		unit.attack_bonus = maxi(0, int(person.get("attack_bonus", 0))) + equipment.count("磨刀石")
		unit.guard_bonus = equipment.count("铁扣腕带")
		unit.heal_bonus = equipment.count("苦艾药膏") * 2
	_new_unit("guard","持盾侍卫",1,"shield",18)
	_new_unit("archer","提灯弩手",1,"bow",16)
	_new_unit("boss","守门首领",1,"sword" if stolen else "hook",54)
	for line in lines:
		for i in line.size():
			units[line[i]].max_ap = position_ap(i, line.size())
	phase = Phase.ACTIVE
	_next_actor()

func living(side: int) -> Array:
	var alive := []
	for id in lines[side]:
		if units[id].hp > 0:
			alive.append(id)
	return alive

func targets(actor: String, reach: String) -> Array:
	var side: int = units[actor].side
	var enemies := living(1 - side)
	if enemies.is_empty():
		return []
	match reach:
		"front": return [enemies.front()]
		"rear": return [enemies.back()]
		"middle": return [enemies[1]] if enemies.size() >= 2 else []
		"mirror":
			var slot := living(side).find(actor)
			return [enemies[slot]] if slot >= 0 and slot < enemies.size() else []
	return enemies

func _new_round() -> void:
	round_no += 1
	if units.archer.hp > 0:
		units.boss.guard = maxi(units.boss.guard, 6)
		journal.append("提灯弩手点灯：首领获得 6 点护盾。")
	var first := living(0)
	var second := living(1)
	# Stable ties use ally 1, enemy 1, ally 2, enemy 2, ...
	for priority in [-1, 0, 1]:
		for pos in maxi(first.size(), second.size()):
			for line in [first, second]:
				if pos < line.size() and units[line[pos]].priority == priority:
					queue.append(line[pos])

func _next_actor() -> void:
	while phase == Phase.ACTIVE:
		if queue.is_empty():
			_new_round()
		turn = queue.pop_front()
		var unit: Dictionary = units[turn]
		if unit.hp <= 0:
			continue
		unit.guard = 0
		unit.hits = 0
		if unit.toxin > 0:
			unit.hp = maxi(0, int(unit.hp) - int(unit.toxin))
			unit.toxin = 0
			if _finished(): return
			if unit.hp == 0: continue
		ap = unit.max_ap
		if round_no == 1 and unit.side == 0 and "怠惰" in roster[turn].get("burdens", []):
			ap -= 1
		if unit.side == 0: return
		_enemy_turn()

func party_defeated() -> bool:
	for id in lines[0]:
		if units[id].hp > 0: return false
	return true

func _finished() -> bool:
	if units.boss.hp <= 0:
		result = "victory"
	elif party_defeated():
		result = "defeat"
	if result.is_empty(): return false
	phase = Phase.DONE
	return true

func _enemy_turn() -> void:
	var actor: Dictionary = units[turn]
	var range_id: String = WEAPONS[actor.weapon][1]
	while ap > 0 and phase == Phase.ACTIVE:
		var available := targets(turn, range_id)
		if available.is_empty():
			actor.guard += 3
			ap = 0
			break
		if actor.weapon == "gun" and actor.ammo == 0:
			actor.ammo = 2
			ap -= 1
			continue
		if ap == 1 and actor.weapon == "shield":
			actor.guard += 3
			ap -= 1
			continue
		var victim: String = available[rng.randi_range(0, available.size()-1)]
		_attack("basic", victim)
		_finished()

func _attack(move: String, target: String) -> void:
	var user: Dictionary = units[turn]
	var basic := move == "basic"
	var weapon: String = user.weapon
	var spec: Array = WEAPONS[weapon] if basic else MOVES[turn][int(move.right(1))]
	var reach: String = spec[-2]
	var damage: int = spec[-1]
	if user.side == 0:
		damage += int(user.attack_bonus)
	ap -= 1 if basic else int(spec[1])
	if basic:
		if weapon == "gun": user.ammo -= 1
		if weapon == "sword" and user.hits > 0: damage += 1
		if turn == "boss" and stolen: damage -= 2
		user.hits += 1
	var affected := targets(turn, reach) if reach == "all" else [target]
	for victim in affected:
		var enemy: Dictionary = units[victim]
		if basic and weapon == "hammer": enemy.guard = maxi(0, int(enemy.guard) - 3)
		var absorbed := mini(enemy.guard, damage)
		enemy.guard -= absorbed
		var lost := mini(enemy.hp, damage - absorbed)
		enemy.hp -= lost
		if basic and weapon == "poison": enemy.toxin = mini(6, int(enemy.toxin) + 2)
		journal.append("%s → %s　−%d 生命" % [user.name, enemy.name, lost])

func _attack_options(out: Dictionary, key: String, name_: String, cost: int, reach: String) -> void:
	if cost > ap: return
	var allowed := targets(turn, reach)
	if reach == "all" and not allowed.is_empty():
		out[key + ":all"] = "%s · 敌方全体（%d 点）" % [name_, cost]
	else:
		for id in allowed:
			out[key + ":" + id] = "%s · %s（%d 点）" % [name_, units[id].name, cost]

func options() -> Dictionary:
	var out := {}
	if phase == Phase.SETUP:
		for order in formations():
			var names := []
			for i in order.size():
				names.append("%s（%d点）" % [roster[order[i]].name, position_ap(i, order.size())])
			out["line:" + ",".join(order)] = "阵位　" + " → ".join(names)
		for id in roster:
			var choices: Array = LOADOUTS[id].duplicate()
			if stolen: choices.append("hook")
			for weapon in choices:
				if weapons[id] != weapon:
					out["equip:" + id + ":" + weapon] = "%s装备%s" % [roster[id].name, WEAPONS[weapon][0]]
		if not formation.is_empty(): out["begin"] = "按此阵容开战"
		return out
	if phase != Phase.ACTIVE: return out
	var user: Dictionary = units[turn]
	var weapon: String = user.weapon
	if weapon != "gun" or user.ammo > 0:
		_attack_options(out, "basic", WEAPONS[weapon][0] + "普攻", 1, WEAPONS[weapon][1])
	if weapon == "gun" and user.ammo < 2: out["reload"] = "装填至两发（1 点）"
	for i in MOVES[turn].size():
		var spec: Array = MOVES[turn][i]
		_attack_options(out, "skill%d" % i, spec[0], spec[1], spec[2])
	out["defend"] = "防御（1 点，获得 %d 护盾）" % (3 + user.guard_bonus)
	if user.supplies > 0 and user.hp < user.max_hp: out["heal"] = "使用止血包（1 点，回复 %d）" % (6 + user.heal_bonus)
	out["end_turn"] = "收手（剩 %d 点）" % ap
	if weapon == "shield" and ap >= 2: out["end_turn"] += " · 架盾 +7"
	out["escape"] = "尝试撤离（结束本次行动）"
	return out

func choose(action: String) -> bool:
	if not options().has(action): return false
	var args := action.split(":")
	if phase == Phase.SETUP:
		match args[0]:
			"line": formation = Array(args[1].split(","))
			"equip":
				# A stolen hook is one physical weapon. Transfer it when another ally equips it.
				if args[2] == "hook":
					for id in weapons:
						if weapons[id] == "hook": weapons[id] = LOADOUTS[id][0]
				weapons[args[1]] = args[2]
			"begin": start()
		return true
	var unit: Dictionary = units[turn]
	match args[0]:
		"end_turn":
			if unit.weapon == "shield" and ap >= 2:
				unit.guard += 7
				journal.append("%s留力架盾，护盾 +7。" % unit.name)
			ap = 0
		"defend":
			unit.guard += 3 + int(unit.guard_bonus)
			ap -= 1
		"reload":
			unit.ammo = 2
			ap -= 1
		"heal":
			unit.hp = mini(unit.max_hp, int(unit.hp) + 6 + int(unit.heal_bonus))
			unit.supplies -= 1
			ap -= 1
		"escape":
			roster[turn].fear = mini(100, int(roster[turn].fear) + 5)
			ap = 0
			if rng.randi_range(0, 1) == 0:
				result = "escape"
				phase = Phase.DONE
			journal.append("撤离成功。" if phase == Phase.DONE else "撤离失败。")
		_: _attack(args[0], args[1])
	if phase == Phase.ACTIVE and not _finished() and ap == 0:
		_next_actor()
	return true

func summary() -> String:
	if phase == Phase.SETUP:
		var kit := []
		for id in roster: kit.append(roster[id].name + "·" + WEAPONS[weapons[id]][0])
		var order := []
		for id in formation: order.append(roster[id].name)
		var foe := "刀剑（钩爪已被偷走）" if stolen else "钩爪（专打末位）"
		return "敌阵　持盾侍卫（3 点） → 提灯弩手（4 点） → 守门首领·%s（5 点，54 血）\n提灯弩手存活时每轮开始为首领提供 6 盾。\n装备　%s\n已选阵位　%s" % [foe, "、".join(kit), " → ".join(order)]
	var rows := ["第 %d 轮　%s行动　剩余 %d / %d 点" % [round_no, units[turn].name, ap, units[turn].max_ap]]
	for side in 2:
		var tokens := []
		for id in living(side):
			var u: Dictionary = units[id]
			tokens.append("%s %d/%d 血 · %d 盾" % [u.name,u.hp,u.max_hp,u.guard])
		rows.append(("我方　" if side == 0 else "敌方　") + " → ".join(tokens))
	rows.append_array(journal.slice(maxi(0, journal.size()-3)))
	return "\n".join(rows)
