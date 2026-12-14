extends RefCounted
## A three-slot boss encounter. options()/choose() are the only UI command boundary.
const Curses = preload("res://core/curses.gd")
const Characters = preload("res://core/characters.gd")
const Skills = preload("res://core/combat_skills.gd")
const Finale = preload("res://core/final_gate.gd")
const Relics = preload("res://core/combat_relics.gd")
var relics:=Relics.new()
var finale := ""
var silenced_opening := false
var enemy_skills := {}
var kills_by_party := {}
var common_uses := [0,0]
var creature := ""
var burial_actor:=false
const Creatures = preload("res://core/road_creatures.gd")
var contact := ""
var hit_by_party := false
var flight
var trial := false
var court_door := false
var witness := false
var first_decree_void := false
var court_evidence := {}
var attack_counts := {}
var prediction := ""
var predictable := false
var reacted := false
var read_actor := ""
var reading_mirror := ""
const DECREES := ["防御","普攻","技能"]
var mirror := false
var merchant := ""
var dealer_attacks := 0
const DEALER_HP := 78
const PAWN_HP := 84
const DEALER_CHANGE := 5
const PAWN_SHIELD := 10
const PAWN_INTEREST := 2

static func shop_warning(shop: String) -> String:
	if shop == "dealer": return "奸商 · %d 生命。每轮我方每做 3 次攻击性行动，他立刻对出招者反击 %d 点。补刺不另计。" % [DEALER_HP,DEALER_CHANGE]
	return "当铺掌柜 · %d 生命。每轮开头重设 %d 盾，有盾时每锤多打 %d 点。可以先破盾。" % [PAWN_HP,PAWN_SHIELD,PAWN_INTEREST]
var modern := false
const WEAPONS := {
	"stone":["碎石","front",2],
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
	modern = roster.get(core,{}).has("common")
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

var chapter_depth := 0
var pending_borrow := ""
var borrowed_turn := false

func guardian_name() -> String:
	if flight and flight.chapter_guardian != "": return flight.chapter_guardian
	return Creatures.ENEMIES.bell_warden[0]

func enemy_health(base: int) -> int:
	# The old road could be crossed without a fight. On the longer route
	# keep a single actor viable across 9–12 mandatory battles. Growth is
	# mostly in HP, never +depth on each of five consecutive hits.
	if rules_version >= 18:
		if gate_fight: return 9 + 2*chapter_depth
		if creature == "toll": return 12 + 2*chapter_depth
		if creature == "bell_warden": return 18 + 6*chapter_depth
		if finale != "": return ceili(base * (0.5 + 0.05*chapter_depth))
	return base + ceili(base * 0.25 * chapter_depth)

func _new_unit(id: String, title: String, side: int, weapon: String, health: int, priority: int = 0) -> void:
	if side == 1: health = enemy_health(health)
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
		unit.supplies = equipment.count("备用止血包") + (0 if modern and rules_version >= 12 else 1)
		if person.has("gear"): equipment = [person.gear.accessory,person.gear.get("accessory2","")]
		if modern:
			unit.role = id
			unit.common = person.common
			unit.item_skill = Characters.SKILL_ITEMS.get(person.gear.get("skill_item",""),"")
			unit.reinforced = 0
			for trinket in equipment:
				if str(trinket).begins_with("精制·"): unit.reinforced += 1
			equipment = equipment.map(func(item): return Characters.base_item(item))
			unit.moan=equipment.count("亡者哀嚎")
			unit.sleeve = equipment.count("锈迹斑斑的袖剑")
			unit.silver = equipment.count("镜背银扣")
			unit.fool = equipment.count("愚者的盾牌")
			unit.curses = person.get("curses",[]).duplicate()
		unit.attack_bonus = maxi(0, int(person.get("attack_bonus", 0))) + equipment.count("磨刀石")
		unit.guard_bonus = equipment.count("铁扣腕带")
		unit.heal_bonus = equipment.count("苦艾药膏") * 2
	if mirror:
		for id in formation:
			var clone: Dictionary = units[id].duplicate(true)
			clone.side = 1
			clone.name = "镜中" + str(clone.name)
			units["mirror_"+id] = clone
			lines[1].append("mirror_"+id)
	elif creature != "":
		var data: Array = Creatures.ENEMIES[creature]
		_new_unit("boss",guardian_name() if creature == "bell_warden" else data[0],1,data[1],data[2])
	elif trial:
		_new_unit("boss","先判官",1,"hammer",30)
	elif merchant != "" and rules_version >= 12:
		if merchant == "dealer":
			_new_unit("boss","奸商",1,"dagger",DEALER_HP)
			units.boss.attack_bonus = 3
		else:
			_new_unit("boss","当铺掌柜",1,"hammer",PAWN_HP)
			units.boss.attack_bonus = 2
	elif merchant != "":
		_new_unit("boss","当铺掌柜" if merchant == "pawn" else "奸商",1,"dagger",24)
	elif cart_fight or gate_fight:
		_new_unit("boss","走私犯" if cart_fight else "岗哨守卫",1,"sword",26)
	else:
		_new_unit("guard",Finale.follower(finale,"guard"),1,"shield",18)
		if not witness: _new_unit("archer",Finale.follower(finale,"archer"),1,"bow",16)
		_new_unit("boss",finale if finale!="" else "守门首领",1,"sword" if stolen else "hook",54)
	if modern and not mirror:
		for id in lines[1]:
			if id == "boss" and not (creature in ["imp","toll"] or cart_fight or gate_fight or (merchant != "" and rules_version < 12)): continue
			units[id].role = id if id in ["guard","archer"] else ("guard" if gate_fight else "smuggler")
			var encounter := creature if creature != "" else merchant if merchant != "" else ("cart" if cart_fight else ("gate" if gate_fight else "final"))
			var key := encounter + ":" + str(id)
			if not enemy_skills.has(key): enemy_skills[key] = Characters.COMMON[rng.randi_range(0,Characters.COMMON.size()-1)]
			units[id].common = enemy_skills[key]
			units[id].item_skill = ""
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
	if rules_version >= 12 and merchant == "pawn": units.boss.guard = PAWN_SHIELD
	dealer_attacks = 0
	if units.has("archer") and units.archer.hp > 0:
		units.boss.guard = maxi(units.boss.guard, 6)
		journal.append(str(units.archer.name)+"点灯：首领获得 6 点护盾。")
	var first := living(0)
	var second := living(1)
	# Stable ties use ally 1, enemy 1, ally 2, enemy 2, ...
	for priority in [-1, 0, 1]:
		for pos in maxi(first.size(), second.size()):
			for line in [first, second]:
				if pos < line.size() and units[line[pos]].priority == priority:
					queue.append(line[pos])
	if relics.priority>0: relics.reorder(self)

func _next_actor() -> void:
	while phase == Phase.ACTIVE:
		if queue.is_empty():
			_new_round()
		turn = queue.pop_front()
		borrowed_turn = turn == pending_borrow
		pending_borrow = ""
		var unit: Dictionary = units[turn]
		if unit.hp <= 0:
			continue
		if rules_version < 12 or merchant != "pawn" or turn != "boss": unit.guard = 0
		unit.erase("hide")
		unit.erase("scrap")
		for ally in living(unit.side):
			if units[ally].get("cover","") == turn: units[ally].erase("cover")
		unit.hits = 0
		if unit.toxin > 0:
			unit.hp = maxi(0, int(unit.hp) - int(unit.toxin) * (2 if afflicted(turn,"暴怒") else 1))
			unit.toxin = 0
			if unit.hp == 0 and unit.get("poison_by_party",false) and turn in ["guard","archer"]: kills_by_party["final:"+turn] = true
			if unit.hp == 0 and turn == wanted: wanted = ""
			if _finished(): return
			if unit.hp == 0: continue
		ap = unit.max_ap
		if unit.erase("borrowed_ap"): ap -= 1
		if trial and turn == "boss":
			relics.begin_attack(self)
			for id in court_evidence:
				if units[id].hp > 0:
					_hit(id,4)
					journal.append("先判官向%s宣判。" % units[id].name)
			court_evidence.clear()
			relics.end_attack(self)
			if _finished(): return
		if unit.erase("disarmed"):
			ap = maxi(0, ap - 2)
			journal.append("%s花 2 点行动取回了武器。" % unit.name)
		if round_no == 1 and unit.side == 0 and "怠惰" in roster[turn].get("burdens", []):
			ap -= 1
		# A frontliner can owe one borrowed point and spend the other two on disarm.
		if rules_version >= 16 and unit.side == 0 and ap <= 0:
			journal.append("%s用完了本次行动点。" % unit.name)
			continue
		if unit.side == 0: return
		relics.begin_attack(self)
		_enemy_turn()
		relics.end_attack(self)
		if relics.priority>0: relics.enemy_finished(self)

func party_defeated() -> bool:
	for id in lines[0]:
		if units[id].hp > 0: return false
	return true

func _finished() -> bool:
	if modern and party_defeated():
		result = "defeat"
	elif (living(1).is_empty() if mirror else units.boss.hp <= 0):
		result = "victory"
	elif party_defeated():
		result = "defeat"
	if result.is_empty(): return false
	phase = Phase.DONE
	return true

func _enemy_turn() -> void:
	if burial_actor:
		preload("res://core/burial.gd").enemy_turn(self)
		return
	if turn=="boss" and creature == "watchman":
		preload("res://core/fourth_knock.gd").take_turn(self)
		return
	if turn=="boss" and finale!="":
		Finale.take_turn(self)
		return
	var actor: Dictionary = units[turn]
	var range_id: String = WEAPONS[actor.weapon][1]
	while ap > 0 and phase == Phase.ACTIVE and actor.hp > 0:
		if creature == "imp" and not hit_by_party:
			ap = 0
			journal.append("小鬼继续数口袋里的东西。")
			break
		if cart_fight and not enraged and ap <= 2:
			actor.guard += 3 * ap
			ap = 0
			break
		if modern and actor.has("common") and ap == actor.max_ap:
			var possible := skill_actions()
			if not possible.is_empty() and rng.randi_range(1,100) <= 65:
				var actions := possible.keys()
				var pick: String = actions[rng.randi_range(0,actions.size()-1)]
				var index := int(pick.get_slice(":",0).right(1))
				var cost: int = Skills.DATA[Skills.names(actor)[index]][0]
				if not sloth_misses(cost): play_skill(pick)
				_finished()
				continue
		var available := targets(turn, range_id).duplicate()
		if available.is_empty():
			actor.guard += 3
			ap = 0
			break
		if actor.weapon == "gun" and actor.ammo == 0:
			actor.ammo = 2
			ap -= 1
			continue
		if ap == 1 and (actor.weapon == "shield" or actor.get("fool",false)):
			defend(actor)
			ap -= 1
			continue
		for id in available.duplicate():
			if afflicted(id,"色欲"): available.append(id)
		var victim: String = available[rng.randi_range(0, available.size()-1)]
		if modern:
			if not sloth_misses(1): basic_action(victim)
		else: _attack("basic", victim)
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
	return sin_name in units.get(id,{}).get("curses",[]) or (roster.has(id) and Curses.has(roster[id],sin_name))

func _weapon_power() -> int:
	var user: Dictionary = units[turn]
	return int(WEAPONS[user.weapon][-1]) + int(user.get("attack_bonus", 0))

func _stone_damage(rear: bool) -> int:
	return _weapon_power() * (3 if rear else 1)

func _hit(target: String, damage: int, fixed:=false) -> void:
	var victim: Dictionary = units[target]
	var attacker: Dictionary = units[turn]
	if damage>0 and relics.evade(self,target):return
	if attacker.side == 0 and victim.side == 1 and damage > 0: hit_by_party = true
	if target != turn and victim.side == attacker.side:
		if afflicted(target,"嫉妒") or roster.get(target, {}).get("envy_pact", false):
			journal.append("%s的嫉妒契约免除了这次友伤。" % victim.name)
			return
		damage = floori(damage * 0.5)
		journal.append("误中%s，友伤减半至 %d。" % [victim.name, damage])
	if not fixed and victim.has("bounty") and victim.bounty != turn and victim.side != attacker.side:
		damage += 2
		victim.erase("bounty")
	var lost := _apply_damage(victim, damage, fixed)
	if modern and lost > 0 and victim.hp == 0 and attacker.side == 0 and target in ["guard","archer"]: kills_by_party["final:"+target] = true
	if target == wanted:
		if victim.hp == 0:
			wanted = ""
		elif lost > 0 and attacker.side == 0 and turn != warrant_issuer:
			wanted = ""
			journal.append("%s领赏追击。" % attacker.name)
			_apply_damage(victim, _weapon_power())

func _apply_damage(victim: Dictionary, damage: int, fixed:=false) -> int:
	if damage>0 and victim.erase("grief"):
		journal.append("悲恸隔开了这次伤害。")
		return 0
	if finale==Finale.DREAMER and damage in [1,2]: damage *= 3
	if not fixed and afflicted(turn,"暴怒"): damage *= 2
	if not fixed and victim.get("wrath",false): damage *= 2
	if mirror and units[turn].side == 1:
		# Carry fifths of a point across hits so low-power attacks also earn the full 20%.
		var fifths := damage + int(units[turn].get("mirror_fifths",0))
		damage += floori(fifths / 5.0)
		units[turn].mirror_fifths = fifths % 5
	var absorbed := mini(victim.guard, damage)
	victim.guard -= absorbed
	var lost := mini(victim.hp, damage - absorbed)
	if victim.hp > 0 and lost == victim.hp and victim.erase("paper_groom"):
		lost -= 1
		journal.append("纸新郎替%s受了这一下，只剩一地白纸。" % victim.name)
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
	if user.side == 0 or mirror or (rules_version >= 12 and merchant != ""):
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
		if user.side == 1 and not mirror:
			if rules_version >= 18 and (gate_fight or creature in ["toll","bell_warden"]):
				damage = 1 if chapter_depth < 2 else 2
			elif rules_version < 18 or finale == "":
				damage += chapter_depth
		if reach != "all" and user.erase("framed"):
			var intercept := _ally_ahead(turn)
			if not intercept.is_empty():
				target = intercept
				journal.append("%s中了栽赃，转而攻击%s。" % [user.name, units[target].name])
		if turn == "boss" and creature == "bell_warden" and user.hits == 4:
			damage += 6
			journal.append("第五响，全队承受重击。")
		if weapon == "gun": user.ammo -= 1
		if weapon == "sword" and user.hits > 0: damage += 1
		if turn == "boss" and stolen: damage -= 2
		user.hits += 1
	var affected := targets(turn, reach) if reach == "all" else [target]
	if user.get("role",turn) != "plague" and afflicted(turn,"嫉妒"):
		var allies := living(user.side)
		allies.erase(turn)
		if not allies.is_empty() and rng.randi_range(1,100) <= Curses.ENVY_STRAY_PERCENT:
			if reach == "all": affected.append(allies[0])
			else: affected = [allies[0]]
	if user.get("role",turn) == "plague":
		affected = living(1) + living(0)
		affected.erase(turn)
	relics.begin_attack(self)
	for victim in affected:
		if relics.evade(self,victim): continue
		if basic and rules_version >= 14 and user.side == 1 and roster.has(victim) and reach != "all" and affected.size() == 1:
			if rng.randi_range(0,999) < clampi(roster[victim].fear,0,100):
				journal.append("%s闪过攻击。" % units[victim].name)
				continue
		var enemy: Dictionary = units[victim]
		if basic and rules_version >= 12 and merchant == "pawn" and turn == "boss" and user.guard > 0: damage += PAWN_INTEREST
		if basic and weapon == "hammer": enemy.guard = maxi(0, int(enemy.guard) - 3)
		_hit(victim, damage)
		if basic and weapon == "poison" and not (enemy.side == user.side and (roster.get(victim,{}).get("envy_pact",false) or afflicted(victim,"嫉妒"))):
			if modern: enemy.poison_by_party = user.side == 0
			enemy.toxin = mini(6, int(enemy.toxin) + (4 if afflicted(turn,"暴怒") else 2))
	relics.end_attack(self)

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
			if stolen and not modern: choices.append("hook")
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
	if rules_version >= 15: out.merge(preload("res://core/night_goods.gd").battle_actions(self))
	if rules_version >= 19: out.merge(relics.actions(self))
	if modern: out.merge(skill_actions())
	else: _skill_options(out)
	out["defend"] = "防御（1 点，获得 %d 护盾）" % defense_gain(user)
	if user.supplies > 0 and user.hp < user.max_hp:
		out["heal"] = "使用止血包（1 点，回复 %d，余 %d 份）" % [6+user.heal_bonus,user.supplies] if modern and rules_version >= 12 else "使用止血包（1 点，回复 %d）" % (6+user.heal_bonus)
	if "干粮" in roster[turn].get("items",[]) and user.hp < user.max_hp:
		out["eat"] = "吃一份干粮（1 点，%s）" % ("回复全部生命" if afflicted(turn,"暴食") else "回复 4 生命")
	if trial and not court_door and ap >= 2: out.bolt_door = "扳下旁听席门闩（2 点，阻止被告逃走）"
	out["end_turn"] = "收手（剩 %d 点）" % ap
	if weapon == "shield" and ap >= 2: out["end_turn"] += " · 架盾 +7"
	if flight == null or flight.may_flee(contact):
		out["escape"] = "尝试撤离（结束本次行动）" if flight == null else "逃过去（50%%，怯懦 +%d，结束行动）" % flight.fear_cost(roster[turn],contact)
		if burial_actor and flight:out.escape="撤离（50%%，怯懦 +%d）"%flight.fear_cost(roster[turn],contact)
		if flight and flight.must_defeat(contact):
			out.escape = "撤回路边（50%%，怯懦 +%d，仍需击败对方）" % flight.fear_cost(roster[turn],contact)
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
	if args[0] == "escape" and flight != null: journal.append("逃跑尝试使%s怯懦 +%d。" % [unit.name,flight.attempt(roster[turn],contact)])
	if args[0] != "end_turn" and afflicted(turn,"怠惰"):
		var spent := ap if args[0] == "escape" else (2 if args[0] == "bolt_door" else 1)
		if args[0].begins_with("skill"):
			var index := int(args[0].right(1))
			if modern: spent = Skills.DATA[Skills.names(unit)[index]][0]
			else: spent = TACTIC_INFO[TACTICS[turn][index]][1] if TACTICS.has(turn) else _skill(index)[1]
		if sloth_misses(spent):
			if ap == 0: _next_actor()
			return true
	var attack := ""
	if modern and rules_version >= 11:
		if args[0] == "basic": attack = "普攻"
		elif args[0].begins_with("skill"):
			var skill: String = Skills.names(unit)[int(args[0].right(1))]
			if skill in Skills.OFFENSIVE: attack = skill
		if mirror and round_no == 1 and turn == read_actor and units[reading_mirror].hp > 0:
			if attack == prediction:
				var cost: int = 1 if args[0] == "basic" else Skills.DATA[attack][0]
				ap -= cost
				journal.append("重复的%s被镜像识破，落空并消耗 %d 点。" % [attack,cost])
				if ap == 0: _next_actor()
				return true
			if (args[0] == "defend" and not predictable) or args[0].begins_with("skill") or args[0] == "basic":
				read_actor = ""
				journal.append("变招，镜中的动作慢了一拍。")
		if attack != "":
			if not mirror: attack_counts[attack] = int(attack_counts.get(attack,0))+1
			elif mirror_interrupt(attack):
				if _finished(): return true
				if unit.hp <= 0:
					_next_actor()
					return true
				if action not in options(): return true
		if trial:
			var category := "技能" if args[0].begins_with("skill") else str({"basic":"普攻","defend":"防御"}.get(args[0],""))
			if category != "" and category == decree():
				court_evidence[turn] = true
				journal.append("%s被记下一份证据。" % unit.name)
	match args[0]:
		"bolt_door":
			court_door = true
			ap -= 2
			journal.append("侧门已闩上。被告无法逃走。")
		"eat":
			roster[turn].items.erase("干粮")
			unit.hp = unit.max_hp if afflicted(turn,"暴食") else mini(unit.max_hp,unit.hp+4)
			ap -= 1
		"end_turn":
			if unit.erase("scrap"): unit.guard += ap
			if unit.weapon == "shield" and ap >= 2:
				unit.guard += 7
				journal.append("%s留力架盾，护盾 +7。" % unit.name)
			ap = 0
		"defend":
			defend(unit)
			ap -= 1
		"reload":
			unit.ammo = 2
			ap -= 1
		"heal":
			unit.hp = mini(unit.max_hp, int(unit.hp) + 6 + int(unit.heal_bonus))
			unit.supplies -= 1
			if modern and rules_version >= 12: roster[turn].items.erase("备用止血包")
			ap -= 1
		"relic":
			if args[1] in Relics.DESCRIPTIONS: relics.use(self,args[1],args[2])
			else: preload("res://core/night_goods.gd").use_in_battle(self,args[1],args[2])
		"escape":
			if flight == null and turn != "patient" and not afflicted(turn,"怠惰"): roster[turn].fear = mini(100, int(roster[turn].fear) + 5)
			ap = 0
			if rng.randi_range(0, 1) == 0:
				result = "escape"
				phase = Phase.DONE
			journal.append("撤离成功。" if phase == Phase.DONE else "撤离失败。")
		_:
			if modern and args[0].begins_with("skill"): play_skill(action)
			elif modern and args[0] == "basic": basic_action(args[1])
			elif rules_version >= 6 and TACTICS.has(turn) and args[0].begins_with("skill"):
				_use_tactic(int(args[0].right(1)), args[1])
			else:
				_attack(args[0], args[1])
	if phase == Phase.ACTIVE and not _finished() and (ap == 0 or unit.hp <= 0):
		if unit.hp>0:
			for i in int(unit.get("moan",0)):
				if rng.randi_range(1,100)<=30:
					defend(unit)
					journal.append("亡者哀嚎。自动防御。")
		_next_actor()
	return true

func sloth_misses(cost: int) -> bool:
	if not afflicted(turn,"怠惰") or rng.randi_range(1,100) > Curses.SLOTH_MISS_PERCENT: return false
	ap = maxi(0,ap-cost)
	journal.append("%s因怠惰未能行动，消耗 %d 点。" % [units[turn].name,cost])
	return true

func defense_gain(unit: Dictionary) -> int:
	var total := 3 + int(unit.get("guard_bonus",0)) + int(unit.get("reinforced",0))
	total += 2*int(unit.get("fool",0))
	if unit.get("silver",0): total += living(1-unit.side).size()*int(unit.silver)
	return total

func defend(unit: Dictionary) -> void:
	unit.guard += defense_gain(unit)
	if not unit.get("fool",false): return
	var allies := living(unit.side)
	allies.erase(turn)
	if allies.is_empty(): return
	var roll := rng.randi_range(1,100)
	if roll <= 25:
		for ally in allies: units[ally].cover = turn
		journal.append("%s举盾掩护同伴。" % unit.name)
	elif roll <= 50:
		unit.hide = true
		journal.append("%s举盾倒地装死。" % unit.name)

func skill_actions() -> Dictionary:
	var out := {}
	var names := Skills.names(units[turn])
	for i in names.size():
		var skill: String = names[i]
		var info: Array = Skills.DATA[skill]
		if skill=="悲恸" and units[turn].get("grief",false):continue
		if skill == "此刻归你" and borrowed_turn: continue
		if ap < info[0]: continue
		for target in Skills.targets(self,skill):
			var title: String = "全体" if target == "all" else units[target].name
			out["skill%d:%s"%[i,target]] = "%s · %s（%d 点，%s）"%[skill,title,info[0],info[2]]
	return out

func intercept(target: String) -> String:
	if not units.has(target) or units[target].side == units[turn].side: return target
	var victim: Dictionary = units[target]
	var cover: String = victim.get("cover","")
	if victim.erase("cover") and units[cover].hp > 0: return cover
	if victim.erase("hide"):
		var others := living(victim.side)
		others.erase(target)
		if not others.is_empty(): return others[rng.randi_range(0,others.size()-1)]
	return target

func after_attack(target: String) -> void:
	var unit: Dictionary = units[turn]
	for strike in int(unit.get("sleeve",0)):
		var foes := living(1-unit.side)
		if not foes.is_empty():
			var victim: String = target if target in foes else foes.front()
			_hit(victim,1)
	if unit.erase("sentence"):
		if unit.side == 1: hit_by_party = true
		unit.hp = maxi(0,unit.hp-3)
	if rules_version >= 12 and merchant == "dealer" and unit.side == 0 and units.boss.hp > 0:
		dealer_attacks += 1
		if dealer_attacks % 3 == 0 and unit.hp > 0:
			var attacker := turn
			turn = "boss"
			journal.append("奸商找零，反击出招者。")
			_hit(attacker,DEALER_CHANGE)
			turn = attacker

func basic_action(target: String) -> void:
	var u: Dictionary = units[turn]
	if WEAPONS[u.weapon][1] != "all" and u.get("role","") != "plague": target = intercept(target)
	_attack("basic",target)
	after_attack(target)

func play_skill(action: String) -> void:
	relics.begin_attack(self)
	_play_skill(action)
	relics.end_attack(self)

func _play_skill(action: String) -> void:
	var args := action.split(":")
	var skill: String = Skills.names(units[turn])[int(args[0].right(1))]
	var target := args[1]
	if skill in Skills.OFFENSIVE and target != "all":
		target = intercept(target)
		var unit: Dictionary = units[turn]
		if unit.get("role","") == "plague" and skill != "全力石击":
			var side: int = unit.side
			var victims := living(1-side)+living(side)
			victims.erase(turn)
			var cost: int = Skills.DATA[skill][0]
			var prior: int = common_uses[side]
			var remaining := ap-cost
			for id in victims:
				ap = remaining+cost
				common_uses[side] = prior
				Skills.use(self,skill,id)
			ap = remaining
			after_attack(target)
			return
	Skills.use(self,skill,target)
	if skill in Skills.OFFENSIVE: after_attack(target)

func decree() -> String:
	if round_no == 1 and first_decree_void: return ""
	return DECREES[(maxi(1,round_no)-1)%DECREES.size()]

func read_opener() -> void:
	var most := 0
	var total := 0
	for key in attack_counts:
		total += int(attack_counts[key])
		if attack_counts[key] > most:
			most = attack_counts[key]
			prediction = key
	# Four strikes are the minimum history for a committed read. Cross-multiply to keep the threshold exact.
	predictable = most >= 4 and most * 3 >= total * 2

func break_read_hint() -> String:
	return "过去一招用得太多，须换一招普攻或技能，或撑过首轮。防御仍可挡伤。" if predictable else "防御或改用另一招可解除。"

func mirror_interrupt(attack: String) -> bool:
	if round_no != 1 or reacted or attack != prediction: return false
	var actor := turn
	var enemies := living(1)
	var pos := living(0).find(actor)
	if pos < 0 or pos >= enemies.size(): return false
	var rival: String = enemies[pos]
	var unit: Dictionary = units[rival]
	if unit.has("disarmed") or (unit.weapon == "gun" and unit.ammo == 0): return false
	if actor not in targets(rival,WEAPONS[unit.weapon][1]): return false
	reacted = true
	unit.borrowed_ap = true
	var actor_ap := ap
	turn = rival
	ap = 1
	journal.append("%s看穿%s，预支 1 行动点抢攻。" % [unit.name,prediction])
	if not sloth_misses(1):
		basic_action(actor)
		read_actor = actor
		reading_mirror = rival
	turn = actor
	ap = actor_ap
	return true

func summary() -> String:
	if phase == Phase.SETUP:
		var kit := []
		for id in roster: kit.append(roster[id].name + "·" + WEAPONS[weapons[id]][0])
		var order := []
		for id in formation: order.append(roster[id].name)
		var foe := "刀剑（钩爪已被偷走）" if stolen else "钩爪（专打末位）"
		if creature == "bell_warden": return "%s · %d 生命。钟声打全队，每次行动的第五响额外 +6。缴械能截断连响。" % [guardian_name(),enemy_health(44)]
		if creature != "": return "%s · %d 生命。" % [Creatures.ENEMIES[creature][0],enemy_health(Creatures.ENEMIES[creature][2])]
		if trial: return "先判官 · %d 生命。每轮公布一条禁令，违令者在先判官行动时受 4 点伤害。首轮%s。" % [enemy_health(30),"禁令已撤销" if first_decree_void else "禁止防御"]
		if finale!="":
			var extra := "首轮招牌技已封。" if silenced_opening else "弩手已离场。" if witness else "已夺钩，取消追击。" if stolen else ""
			if stolen and finale==Finale.BORROWER: extra = "已夺钩，首轮无法借胆。"
			return "%s · %d 生命。%s%s" % [finale,enemy_health(54),Finale.STRANGERS[finale].skill,extra]
		if witness: return "证人调走%s。敌阵为%s、%s，本战没有灯盾。" % [Finale.follower(finale,"archer"),Finale.follower(finale,"guard"),"守门首领" if finale=="" else finale]
		if mirror:
			var tell := " 首轮看穿「%s」：对位镜像可预支 1 点抢攻一次。被看穿者再重复会落空。%s" % [prediction,break_read_hint()] if prediction != "" else ""
			return "镜像队伍复制我方开场阵容、技能和配饰，造成 1.2 倍伤害。须击败全队。"+tell
		if merchant != "": return shop_warning(merchant) if rules_version >= 12 else "商人拔出了随身匕首。"
		if cart_fight or gate_fight:
			var identity := "走私犯" if cart_fight else "岗哨守卫"
			return "敌阵　%s · %d 血，%s。\n已选阵位　%s" % [identity,enemy_health(26), "会连续进攻" if enraged or gate_fight else "会留力防御", " → ".join(order)]
		return "敌阵　持盾侍卫（3 点） → 提灯弩手（4 点） → 守门首领·%s（5 点，%d 血）\n提灯弩手存活时每轮开始为首领提供 6 盾。\n装备　%s\n已选阵位　%s" % [foe,enemy_health(54), "、".join(kit), " → ".join(order)]
	var rows := ["第 %d 轮　%s行动　剩余 %d / %d 点" % [round_no, units[turn].name, ap, units[turn].max_ap]]
	if relics.future>0: rows.append("未来 · 全队还可闪避 %d 次攻击。"%relics.future)
	if relics.priority>0: rows.append("main · 敌方再行动 %d 次后恢复交替顺序。"%relics.priority)
	if trial:
		rows.append("侧门已闩上。" if court_door else "侧门开着。道具栏可花 2 点闩门，否则先判官倒下时被告会逃走。")
		rows.append("本轮禁止%s，违令者在宣判时受 4 点伤害。" % decree() if decree() != "" else "判词已撤销，本轮没有禁令。")
		for id in court_evidence: rows.append("%s等待宣判。" % units[id].name)
	if rules_version >= 12 and merchant == "dealer": rows.append("奸商找零：再做 %d 次攻击性行动触发反击。" % (3-dealer_attacks%3))
	if rules_version >= 12 and merchant == "pawn": rows.append("收息：%s" % ("封当盾仍在，每锤额外 +%d。" % PAWN_INTEREST if units.boss.guard > 0 else "已破盾，本轮锤击不再加伤。"))
	if mirror and round_no == 1:
		if not reacted and prediction != "": rows.append("镜像正等你使用「%s」。" % prediction)
		elif read_actor != "" and units[reading_mirror].hp > 0: rows.append("%s已被看穿，重复「%s」会落空。%s" % [units[read_actor].name,prediction,break_read_hint()])
	for side in 2:
		var tokens := []
		for id in living(side):
			var u: Dictionary = units[id]
			var status := ""
			if u.has("disarmed"): status += "［缴械］"
			if u.has("framed"): status += "［栽赃］"
			if u.has("paper_groom"): status += "［纸替身］"
			if u.has("borrowed_ap"): status += "［下次 −1 点］"
			if wanted == id: status += "［通缉］"
			tokens.append("%s %d/%d 血 · %d 盾%s" % [u.name,u.hp,u.max_hp,u.guard,status])
		rows.append(("我方　" if side == 0 else "敌方　") + " → ".join(tokens))
	rows.append_array(journal.slice(maxi(0, journal.size()-3)))
	return "\n".join(rows)
