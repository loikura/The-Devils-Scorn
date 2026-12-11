extends RefCounted
## A three-slot boss encounter. options()/choose() are the only UI command boundary.
const Curses = preload("res://core/curses.gd")
const Characters = preload("res://core/characters.gd")
const WEAPONS := {
	"unarmed":["徒手","front",2],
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
const STONE := ["全力石击", 2, "any", 0] # Uses equipped weapon damage.
const OLD_STONE := ["投石", 1, "any", 1]
const STONE_MISFIRE_PERCENT := 25
const RULES_VERSION := 6
# Stable action slots are recorded in replays; each current tactic has its own rule.
const TACTICS := {
	"sheriff": ["summon", "disarm", "warrant"],
	"thief": ["steal_guard", "sidestep", "frame"],
	"pacifist":["disarm","sidestep","steal_guard"], "judge":["summon","disarm","warrant"],
	"patient":["steal_guard","sidestep","frame"], "swindler":["frame","sidestep","steal_guard"],
	"smuggler":["disarm","frame","steal_guard"],
}
const TACTIC_INFO := {
	"summon": ["传唤令", 1, "拉到敌方最前排"],
	"disarm": ["当庭缴械", 2, "目标下次行动先花 2 点取回武器"],
	"warrant": ["悬赏通缉", 2, "其他队友首次打掉其生命时，按队友武器威力追击"],
	"steal_guard": ["顺手牵羊", 2, "偷走目标现有的全部护盾"],
	"sidestep": ["借位脱身", 1, "与相邻队友交换站位"],
	"frame": ["栽赃", 3, "目标下次单体普攻误中它前方最近的同伴"],
}
# name, cost, target, flat damage (where applicable).
const MOVES := {
	"plague":[["瘟云",2,"all",3],["疫潮",3,"all",4],["灰雨",5,"all",6]],
	"scavenger": [STONE,["砸阵",3,"front",9],["横扫",5,"all",6]],
	"sheriff": [["点名",2,"any",3],["压阵",4,"middle",12],["追缉",4,"any",11]],
	"thief": [["飞掷",2,"any",3],["背刺",3,"rear",9],["截杀",5,"mirror",15]],
}

enum Phase { SETUP, ACTIVE, DONE }
var phase := Phase.SETUP
var warrant_issuer := "sheriff"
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
var rules_version := RULES_VERSION
var wanted := ""
var cart_fight := false
var gate_fight := false
var enraged := false

func _init(party: Dictionary, core: String, has_hook: bool, random: RandomNumberGenerator) -> void:
	roster = party
	leader = core
	stolen = has_hook
	rng = random
	for id in roster:
		weapons[id] = Characters.weapon(roster[id]) if roster[id].has("gear") else LOADOUTS[id][0]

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
		if afflicted(id,"暴怒"): unit.wrath = true
		unit.hp = clampi(person.get("hp", unit.max_hp), 1, unit.max_hp)
		unit.supplies += equipment.count("备用止血包")
		if person.has("gear"): equipment = [person.gear.accessory]
		unit.attack_bonus = maxi(0, int(person.get("attack_bonus", 0))) + equipment.count("磨刀石")
		unit.guard_bonus = equipment.count("铁扣腕带")
		unit.heal_bonus = equipment.count("苦艾药膏") * 2
	if cart_fight or gate_fight:
		_new_unit("boss","走私犯" if cart_fight else "岗哨守卫",1,"sword",26)
	else:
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
	if units.has("archer") and units.archer.hp > 0:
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
			unit.hp = maxi(0, int(unit.hp) - int(unit.toxin) * (2 if afflicted(turn,"暴怒") else 1))
			unit.toxin = 0
			if unit.hp == 0 and turn == wanted: wanted = ""
			if _finished(): return
			if unit.hp == 0: continue
		ap = unit.max_ap
		if unit.erase("disarmed"):
			ap = maxi(0, ap - 2)
			journal.append("%s花 2 点行动取回了武器。" % unit.name)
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
		if cart_fight and not enraged and ap <= 2:
			actor.guard += 3 * ap
			ap = 0
			break
		var available := targets(turn, range_id).duplicate()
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
		for id in available.duplicate():
			if afflicted(id,"色欲"): available.append(id)
		var victim: String = available[rng.randi_range(0, available.size()-1)]
		_attack("basic", victim)
		_finished()

func _skill(index: int) -> Array:
	if rules_version < 5 and turn == "scavenger" and index == 0:
		return OLD_STONE
	return MOVES[turn][index]

func _ally_ahead(actor := "") -> String:
	if actor.is_empty(): actor = turn
	var nearest := ""
	for id in lines[units[actor].side]:
		if id == actor:
			break
		if units[id].hp > 0:
			nearest = id
	return nearest

func afflicted(id: String, sin_name: String) -> bool:
	return roster.has(id) and Curses.has(roster[id],sin_name)

func _weapon_power() -> int:
	var user: Dictionary = units[turn]
	return int(WEAPONS[user.weapon][-1]) + int(user.get("attack_bonus", 0))

func _stone_damage(rear: bool) -> int:
	return _weapon_power() * (3 if rear else 1)

func _hit(target: String, damage: int) -> void:
	var victim: Dictionary = units[target]
	var attacker: Dictionary = units[turn]
	if target != turn and victim.side == attacker.side:
		if roster.get(target, {}).get("envy_pact", false):
			journal.append("%s的嫉妒契约免除了这次友伤。" % victim.name)
			return
		damage = floori(damage * 0.5)
		journal.append("误中%s，友伤减半至 %d。" % [victim.name, damage])
	var lost := _apply_damage(victim, damage)
	if target == wanted:
		if victim.hp == 0:
			wanted = ""
		elif lost > 0 and attacker.side == 0 and turn != warrant_issuer:
			wanted = ""
			journal.append("%s领赏追击。" % attacker.name)
			_apply_damage(victim, _weapon_power())

func _apply_damage(victim: Dictionary, damage: int) -> int:
	if afflicted(turn,"暴怒"): damage *= 2
	if victim.get("wrath",false): damage *= 2
	var absorbed := mini(victim.guard, damage)
	victim.guard -= absorbed
	var lost := mini(victim.hp, damage - absorbed)
	victim.hp -= lost
	journal.append("%s → %s　−%d 生命" % [units[turn].name, victim.name, lost])
	return lost

func _attack(move: String, target: String) -> void:
	var user: Dictionary = units[turn]
	var basic := move == "basic"
	var weapon: String = user.weapon
	var spec: Array = WEAPONS[weapon] if basic else _skill(int(move.right(1)))
	var reach: String = spec[-2]
	var damage: int = spec[-1]
	if user.side == 0:
		damage += int(user.attack_bonus)
	ap -= 1 if basic else int(spec[1])
	if move == "skill0" and turn == "scavenger" and rules_version >= 5:
		var blocker := _ally_ahead()
		var power := _stone_damage(target == living(1).back())
		if blocker != "" and rng.randi_range(0, 99) < STONE_MISFIRE_PERCENT + (Curses.ENVY_STRAY_PERCENT if afflicted(turn,"嫉妒") else 0):
			target = blocker
		_hit(target, power)
		return
	if basic:
		if reach != "all" and user.erase("framed"):
			var intercept := _ally_ahead(turn)
			if not intercept.is_empty():
				target = intercept
				journal.append("%s中了栽赃，转而攻击%s。" % [user.name, units[target].name])
		if weapon == "gun": user.ammo -= 1
		if weapon == "sword" and user.hits > 0: damage += 1
		if turn == "boss" and stolen: damage -= 2
		user.hits += 1
	var affected := targets(turn, reach) if reach == "all" else [target]
	if turn != "plague" and afflicted(turn,"嫉妒"):
		var allies := living(0)
		allies.erase(turn)
		if not allies.is_empty() and rng.randi_range(1,100) <= Curses.ENVY_STRAY_PERCENT:
			if reach == "all": affected.append(allies[0])
			else: affected = [allies[0]]
	if turn == "plague":
		affected = living(1) + living(0)
		affected.erase(turn)
	for victim in affected:
		var enemy: Dictionary = units[victim]
		if basic and weapon == "hammer": enemy.guard = maxi(0, int(enemy.guard) - 3)
		_hit(victim, damage)
		if basic and weapon == "poison" and not (enemy.side == user.side and roster.get(victim,{}).get("envy_pact",false)):
			enemy.toxin = mini(6, int(enemy.toxin) + (4 if afflicted(turn,"暴怒") else 2))

func _tactic_options(out: Dictionary) -> void:
	var enemies := living(1)
	var allies := living(0)
	for i in TACTICS[turn].size():
		var tactic: String = TACTICS[turn][i]
		var info: Array = TACTIC_INFO[tactic]
		if ap < info[1]: continue
		var choices := allies if tactic == "sidestep" else enemies
		for target in choices:
			var unit: Dictionary = units[target]
			match tactic:
				"summon":
					if target == enemies.front(): continue
				"disarm":
					if unit.has("disarmed"): continue
				"warrant":
					if target == wanted: continue
				"steal_guard":
					if unit.guard <= 0: continue
				"sidestep":
					if absi(allies.find(turn) - allies.find(target)) != 1: continue
				"frame":
					if target == enemies.front() or unit.has("framed") or WEAPONS[unit.weapon][1] == "all": continue
			var hint: String = "取走 %d 盾" % unit.guard if tactic == "steal_guard" else info[2]
			out["skill%d:%s" % [i, target]] = "%s · %s（%d 点，%s）" % [info[0], unit.name, info[1], hint]

func _use_tactic(index: int, target: String) -> void:
	var tactic: String = TACTICS[turn][index]
	var info: Array = TACTIC_INFO[tactic]
	var victim: Dictionary = units[target]
	ap -= int(info[1])
	match tactic:
		"summon":
			lines[1].erase(target)
			lines[1].push_front(target)
		"disarm": victim["disarmed"] = true
		"warrant":
			wanted = target
			warrant_issuer = turn
		"steal_guard":
			units[turn].guard += victim.guard
			victim.guard = 0
		"sidestep":
			var mine: int = lines[0].find(turn)
			var other: int = lines[0].find(target)
			lines[0][mine] = target
			lines[0][other] = turn
		"frame": victim["framed"] = true
	journal.append("%s对%s使用了%s。" % [units[turn].name, victim.name, info[0]])

func _attack_options(out: Dictionary, key: String, name_: String, cost: int, reach: String) -> void:
	if cost > ap: return
	var allowed := targets(turn, reach)
	if reach == "all" and not allowed.is_empty():
		out[key + ":all"] = "%s · 敌方全体（%d 点）" % [name_, cost]
	else:
		for id in allowed:
			out[key + ":" + id] = "%s · %s（%d 点）" % [name_, units[id].name, cost]

func _skill_options(out: Dictionary) -> void:
	if rules_version >= 6 and TACTICS.has(turn):
		_tactic_options(out)
		return
	for i in MOVES[turn].size():
		var spec := _skill(i)
		if turn == "scavenger" and i == 0 and rules_version >= 5:
			if ap >= int(STONE[1]):
				var blocker := _ally_ahead()
				var risk := "投路畅通" if blocker == "" else "%d%% 误中%s" % [STONE_MISFIRE_PERCENT + (Curses.ENVY_STRAY_PERCENT if afflicted(turn,"嫉妒") else 0), units[blocker].name]
				if blocker != "" and roster[blocker].get("envy_pact", false):
					risk += "（嫉妒免伤）"
				var enemies := living(1)
				for target in enemies:
					var bonus := "，末位×3" if target == enemies.back() else ""
					out["skill0:" + target] = "%s · %s（%d 点，伤害 %d%s，%s）" % [STONE[0], units[target].name, STONE[1], _stone_damage(target == enemies.back()), bonus, risk]
			continue
		_attack_options(out, "skill%d" % i, spec[0], spec[1], spec[2])

func options() -> Dictionary:
	var out := {}
	if phase == Phase.SETUP:
		for order in formations():
			var names := []
			for i in order.size():
				names.append("%s（%d点）" % [roster[order[i]].name, position_ap(i, order.size())])
			out["line:" + ",".join(order)] = "阵位　" + " → ".join(names)
		for id in roster:
			var choices: Array = [] if roster[id].has("gear") else LOADOUTS[id].duplicate()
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
	_skill_options(out)
	out["defend"] = "防御（1 点，获得 %d 护盾）" % (3 + user.guard_bonus)
	if user.supplies > 0 and user.hp < user.max_hp: out["heal"] = "使用止血包（1 点，回复 %d）" % (6 + user.heal_bonus)
	if "干粮" in roster[turn].get("items",[]) and user.hp < user.max_hp:
		out["eat"] = "吃一份干粮（1 点，%s）" % ("回复全部生命" if afflicted(turn,"暴食") else "回复 4 生命")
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
						if weapons[id] == "hook": weapons[id] = Characters.weapon(roster[id]) if roster[id].has("gear") else LOADOUTS[id][0]
				weapons[args[1]] = args[2]
			"begin": start()
		return true
	var unit: Dictionary = units[turn]
	if args[0] != "end_turn" and afflicted(turn,"怠惰") and rng.randi_range(1,100) <= Curses.SLOTH_MISS_PERCENT:
		var spent := ap if args[0] == "escape" else 1
		if args[0].begins_with("skill"):
			var index := int(args[0].right(1))
			spent = TACTIC_INFO[TACTICS[turn][index]][1] if TACTICS.has(turn) else _skill(index)[1]
		ap = maxi(0,ap-spent)
		journal.append("%s因怠惰未能行动，消耗 %d 点。" % [unit.name,spent])
		if ap == 0: _next_actor()
		return true
	match args[0]:
		"eat":
			roster[turn].items.erase("干粮")
			unit.hp = unit.max_hp if afflicted(turn,"暴食") else mini(unit.max_hp,unit.hp+4)
			ap -= 1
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
			if turn != "patient" and not afflicted(turn,"怠惰"): roster[turn].fear = mini(100, int(roster[turn].fear) + 5)
			ap = 0
			if rng.randi_range(0, 1) == 0:
				result = "escape"
				phase = Phase.DONE
			journal.append("撤离成功。" if phase == Phase.DONE else "撤离失败。")
		_:
			if rules_version >= 6 and TACTICS.has(turn) and args[0].begins_with("skill"):
				_use_tactic(int(args[0].right(1)), args[1])
			else:
				_attack(args[0], args[1])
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
		if cart_fight or gate_fight:
			var identity := "走私犯" if cart_fight else "岗哨守卫"
			return "敌阵　%s · 26 血，%s。\n已选阵位　%s" % [identity, "会连续进攻" if enraged or gate_fight else "会留力防御", " → ".join(order)]
		return "敌阵　持盾侍卫（3 点） → 提灯弩手（4 点） → 守门首领·%s（5 点，54 血）\n提灯弩手存活时每轮开始为首领提供 6 盾。\n装备　%s\n已选阵位　%s" % [foe, "、".join(kit), " → ".join(order)]
	var rows := ["第 %d 轮　%s行动　剩余 %d / %d 点" % [round_no, units[turn].name, ap, units[turn].max_ap]]
	for side in 2:
		var tokens := []
		for id in living(side):
			var u: Dictionary = units[id]
			var status := ""
			if u.has("disarmed"): status += "［缴械］"
			if u.has("framed"): status += "［栽赃］"
			if wanted == id: status += "［通缉］"
			tokens.append("%s %d/%d 血 · %d 盾%s" % [u.name,u.hp,u.max_hp,u.guard,status])
		rows.append(("我方　" if side == 0 else "敌方　") + " → ".join(tokens))
	rows.append_array(journal.slice(maxi(0, journal.size()-3)))
	return "\n".join(rows)
