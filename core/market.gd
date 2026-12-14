extends RefCounted
const Characters = preload("res://core/characters.gd")
const TICKET := "隔世当票"
const PRICES := {"鲜红的舌头":42,"锈迹斑斑的袖剑":18,"愚者的盾牌":18,"送葬钩":22,"错印勘误章":14,"隔世当票":8,"干粮":5}
var cash := {"pawn":90,"dealer":30}
var stocks := {"pawn":["愚者的盾牌","送葬钩","错印勘误章",TICKET],"dealer":["锈迹斑斑的袖剑","愚者的盾牌","干粮","错印勘误章"]}
var closed := {}

func price(shop: String,item: String,selling := false) -> int:
	var value: int = PRICES.get(Characters.base_item(item),preload("res://core/night_goods.gd").VALUE.get(item,10))
	if item==preload("res://core/final_gate.gd").TOP: value = 180
	if item.begins_with("精制·"): value += 10
	if selling: return maxi(1,floori(value * (0.65 if shop == "dealer" else 0.45)))
	return maxi(1,floori(value * (0.85 if shop == "dealer" else 1.0)))

func choices(game) -> Dictionary:
	var shop: String = game.road.npc
	var actor: Dictionary = game.members[game.road.speaker]
	var out := {"road_leave":"离开","shop_fight":"战斗"}
	if game.road.refuses() or game.blood_lock: return out
	if game.road.tab != "trade":
		out.trade = "交易"
		return out
	var blood: bool = game.Curses.has(actor,"色欲")
	for item in stocks[shop]:
		var cost := price(shop,item)
		if (actor.hp > game.Curses.BLOOD_PRICE if blood else game.coins >= cost):
			out["buy_one:"+item] = ("买入 %s（%d 生命）"%[item,game.Curses.BLOOD_PRICE]) if blood else "买入 %s（%d 金币）"%[item,cost]
	for item in actor.items:
		if item in game.Items.GIFTS or item == "沙漏" or Characters.loose_count(actor,item) <= 0: continue
		var offer := price(shop,item,true)
		if cash[shop] >= offer: out["sell_one:"+item] = "卖出 %s（%d 金币）"%[item,offer]
		if shop == "pawn" and Characters.ACCESSORIES.has(item) and game.coins >= 12:
			out["improve:"+item] = "加固 %s（12 金币，主动防御多 1 盾）"%item
		if shop == "pawn" and TICKET in actor.items and game.pledge == "" and Characters.slot(item) == "accessory":
			out["pledge:"+item] = "用隔世当票寄存 "+item
	if shop == "pawn" and game.redeemable and game.pledge != "" and game.coins >= 8:
		out.redeem = "赎回 %s（8 金币）"%game.pledge
	for id in game.members:
		if id != game.road.speaker: out["speak:"+id] = "换%s出面（消耗 1 耐心）"%game.members[id].name
	return out

func act(game,action: String) -> void:
	var shop: String = game.road.npc
	var actor: Dictionary = game.members[game.road.speaker]
	var item := action.get_slice(":",1)
	match action.get_slice(":",0):
		"shop_fight":
			game.start_battle(false)
			game.battle.merchant = shop
		"road_leave": game.stage = game.Stage.ROAD
		"trade": game.road.tab = "trade"
		"speak": game.road.speaker = item; game.road.seated[shop] = item; game.road.spend_patience(game)
		"buy_one":
			if game.Curses.has(actor,"色欲"): actor.hp -= game.Curses.BLOOD_PRICE
			else: pay(game,shop,price(shop,item))
			stocks[shop].erase(item)
			game.receive(game.road.speaker,[item])
		"sell_one":
			pay(game,shop,-price(shop,item,true))
			actor.items.erase(item)
			stocks[shop].append(item)
		"improve":
			pay(game,shop,12)
			actor.items.erase(item)
			actor.items.append("精制·"+item)
		"pledge":
			actor.items.erase(item)
			actor.items.erase(TICKET)
			game.pledge = item
			game.redeemable = false
			game.road.spend_patience(game)
		"redeem":
			pay(game,shop,8)
			game.receive(game.road.speaker,[game.pledge])
			game.pledge = ""
			game.redeemable = false

func pay(game,shop: String,amount: int) -> void:
	game.coins -= amount
	cash[shop] += amount
