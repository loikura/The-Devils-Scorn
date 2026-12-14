extends RefCounted
## Disposable cast, sets and props. This module deliberately has no save API.
const Run = preload("res://core/run.gd")
const People = preload("res://core/characters.gd")
const Chapters = preload("res://core/chapters.gd")
const Skills = preload("res://core/combat_skills.gd")
const Goods = preload("res://core/night_goods.gd")
const Items = preload("res://core/table_items.gd")
const GRAVE := "预葬墓园"
const RAIL := "借火驿道"
const COURT := "昨日法庭"
const FORK := "岔路"
const MIRROR := "镜像队伍"
const WATCH := "守夜人"
const FOES := {
	WATCH:"watchman", "驿道收钟人":"bell_warden", "先判官":"court",
	"奸商":"dealer", "当铺掌柜":"pawn", "走私犯":"cart", "岗哨守卫":"gate",
	"截票差役":"toll", "无心小鬼":"imp"
}
const SITES := {
	"守夜人问话":"watchman", "熄火的蒸汽列车":"cart", "渡鸦邮局":"post", "被告与先判官":"court",
	"墓园拓印台":"grave","失物橱窗":"cabinet", "无声岗哨":"gate", "无心小鬼":"imp",
	"奸商":"dealer","当铺":"pawn","岔路祭坛":"fork_shrine","驿站":"rest_inn","酒馆":"rest_tavern"
}
const GIFT_HELP := {
	Items.GLASS:"自己的牌至多反转一张，对方的暗牌任意选。",
	Items.LEFT_HAND:"从左点成大王，依次打出。打完之前无法跳过。",
	Items.FUTURE:"选牌时查看对方本轮暗牌和预备使用的道具。",
	Items.DIE:"在败局申诉时，掷出六点，从第一轮重来一次。"
}

# Free movement uses a separate map object. No quest conditions, loot, kill
# flags or random numbers are advanced by crossing an encounter boundary.
class FreeRoad extends "res://core/road.gd":
	func crossed_blocker(_from:float,_to:float) -> String: return ""
	func limit() -> float: return STOPS.boss + 35.
	func accessible(_stop: String) -> bool: return false

class FreeFork extends "res://core/fork_map.gd":
	func accessible(_stop: String) -> bool: return false

static func free_map(g):
	if g.stage == Run.Stage.FORK:
		var fork := FreeFork.new("rest_inn")
		fork.set_point(g.road.fork_map.world_point())
		fork.heading = g.road.fork_map.heading
		return fork
	var map := FreeRoad.new()
	map.chapter = g.road.chapter
	map.finale = g.road.finale
	map.goods = g.road.goods
	map.has_cabinet = g.road.has_cabinet
	map.creatures = g.road.creatures
	map.market = g.road.market
	map.shops = g.road.shops.duplicate()
	map.has_cache = g.road.has_cache
	map.heading = g.road.heading
	map.set_point(g.road.world_point())
	return map

static func chapters() -> Array:
	return Chapters.LEGACY_REGIONS + [FORK] + Chapters.FINALS.keys()

static func foes() -> Array:
	return FOES.keys().slice(0,3) + Chapters.FINALS.values() + [MIRROR] + FOES.keys().slice(3)

static func all_items() -> Array:
	var items: Array = Items.GIFTS.duplicate()
	for pool in Items.LIVE_POOLS.values(): items.append_array(pool)
	return items

static func party(leader: String, amount: int) -> Array:
	var members := [leader]
	for id in ["sheriff","thief","scavenger"]:
		if members.size() >= amount: break
		if id != leader: members.append(id)
	return members

static func start(leader: String, amount: int, place: String):
	var g := Run.new(4066,"",true)
	g.choose("pick_origin")
	g.choose("origin:"+leader)
	if place == FORK: place = RAIL
	if Chapters.FINALS.has(place):
		g.begin_chapter(RAIL)
		g.begin_chapter(place)
	elif g.road.chapter != place:
		g.chapters.visited.clear()
		g.begin_chapter(place)
	for id in party(leader,amount):
		if id != leader: g.members[id] = People.make(id,g.rng,true)
	return g

static func visit(g, stop: String) -> bool:
	var road = g.road
	if stop in ["dealer","pawn"] and not road.shops.has(stop): road.shops.append(stop)
	if stop == "cabinet": road.has_cabinet = true
	if stop in ["imp","court","grave","pawn","toll","bell_warden","boss"]:
		road.progress = 2
		road.creatures.toll_clear = stop != "toll"
		road.creatures.bell_clear = stop != "bell_warden"
	road.set_point(road.site(stop))
	return g.choose("visit:"+stop)

static func chapel(g, pixel: bool, inside: bool, provision: bool) -> bool:
	if provision: g.receive(g.leader,[Goods.CLAPPER])
	g.chapel.pixel = pixel
	g.chapel.inside = inside
	return g.choose("enter_chapel")

static func table(g, difficulty: int, item: String) -> bool:
	if not visit(g,"cart"): return false
	var actor: Dictionary = g.members[g.leader]
	for gift in Items.GIFTS: actor.items.erase(gift)
	if item in Items.GIFTS: g.receive(g.leader,[item])
	g.start_table("cart_prize",difficulty,g.leader)
	if item in Items.SHORT:
		# Simulate an item carried forward. Draft-time tools can act immediately.
		g.table.bags[0][item] = 1
		if item == Items.PURSE: g.table.bags[1][Items.COIN] = 1
	return g.stage == Run.Stage.TABLE

static func site(g, stop: String, pixel: bool) -> bool:
	g.receive(g.leader,["干粮",People.BELL,Run.Letter.LETTER,Goods.CLAPPER,Goods.AFFIDAVIT,Goods.LUNCHBOX])
	if stop == "watchman":
		return chapel(g,pixel,true,false) and g.choose("see:warden")
	if stop in ["fork_shrine","rest_inn","rest_tavern"]:
		g.road.rare_branch = "" if stop == "fork_shrine" else stop
		g.road.fork_map = Run.ForkMap.new(g.road.rare_branch)
		g.stage = Run.Stage.FORK
		var point := "fork_shrine" if stop == "fork_shrine" else "fork_rest"
		g.road.fork_map.set_point(g.road.fork_map.site(point))
		return g.choose("visit:"+point)
	if stop == "cart":
		g.receive(g.leader,Goods.TABLE_ACTIONS.values()+[Run.Road.VENOM,Run.Road.GLOVE,Run.Road.MANUAL])
	return visit(g,stop)

static func chapter_for(target: String) -> String:
	if target == MIRROR: return Chapters.FINALS.keys()[0]
	if target in Chapters.FINALS.values(): return Chapters.FINALS.find_key(target)
	var id: String = FOES.get(target,SITES.get(target,""))
	if id in ["grave","watchman"]: return GRAVE
	if id == "court": return COURT
	return RAIL

static func start_fight(g, rival: String, pixel: bool) -> bool:
	var place: String = FOES.get(rival,"boss")
	if place == "watchman":
		if not chapel(g,pixel,true,false) or not g.choose("see:warden") or not g.choose("chapel_fight"): return false
	else:
		if rival == MIRROR:
			g.chapters.prior_all_killed = true
			for id in g.kill_targets(): g.killed[id] = true
		if not visit(g,place): return false
		var command: String = {"cart":"cart_fight","gate":"gate_battle","court":"trial_battle","pawn":"shop_fight","dealer":"shop_fight","boss":"battle"}.get(place,"creature_fight")
		if not g.choose(command): return false
	return line_up(g)

static func line_up(g) -> bool:
	if g.stage != Run.Stage.BATTLE: return false
	var order: Array = g.battle.formations()[0]
	return g.choose("line:"+",".join(order)) and g.choose("begin")

static func skill_owner(skill: String) -> String:
	for role in Skills.EXCLUSIVE:
		if skill in Skills.EXCLUSIVE[role]: return role
	return ""

static func min_party(skill: String) -> int:
	return 2 if Skills.DATA.has(skill) and Skills.DATA[skill][1] in ["ally","swap"] else 1

static func pose(g, skill: String, item: String) -> String:
	# A stable three-opponent fixture makes every targeting rule testable,
	# including the guards' and archers' AI-only skills. Never persist it.
	var actor: Dictionary = g.members[g.leader]
	actor.initiative = -1
	if not skill.is_empty():
		if skill in People.SKILL_ITEMS.values():
			actor.gear.skill_item = People.SKILL_ITEMS.find_key(skill)
			actor.items.append(actor.gear.skill_item)
		elif skill not in Skills.EXCLUSIVE[g.leader]: actor.common = skill
	if not item.is_empty(): actor.items.append(item)
	if not start_fight(g,Run.Finale.KING,false): return ""
	var b = g.battle
	if b.turn != g.leader: return ""
	var unit: Dictionary = b.units[b.turn]
	if skill == "此刻归你": b.ap = 5
	if skill == "撤销处分": unit.disarmed = true
	if item == Goods.JAR or skill == "收回疫气": unit.toxin = 3
	if item == Goods.MATCH: unit.guard = 6
	if item in [Goods.EYE,Goods.BONE]: b.units.boss.guard = 8
	var prefix := "relic:"+item+":" if not item.is_empty() else "skill%d:" % Skills.names(unit).find(skill)
	for action in g.options():
		if action == prefix+"boss": return action
	for action in g.options():
		if action.begins_with(prefix): return action
	return ""
