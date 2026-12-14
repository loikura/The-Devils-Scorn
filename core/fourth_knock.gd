extends RefCounted
## One physical cellar for all four paths. Exploration coordinates and the A/B
## palette are presentation details. Clues and entitlements replay as actions.
const Goods = preload("res://core/night_goods.gd")
const Letter = preload("res://core/dead_letter.gd")
const Invitation = preload("res://core/bell_invitation.gd")
const TITLE := "空棺里的第四声"
const NPC := "watchman"
const WAGER := "chapel_key"
const CLUE := "请柬·身后戏院"
const STATIONS := {
	"grave":"长苔的墓碑","coffin_0":"鹿纹棺","coffin_1":"鸦纹棺",
	"coffin_2":"兔纹棺","altar":"祭坛","cellar":"地下室","warden":"守夜人","exit":"铁门"
}
const MARKS := ["鹿","鸦","兔"]
const ORDER := [1,2,0]
const DEAD := "禾生"
const WARNING := "守夜人举铃时，队中有一人带盾，第四声便会反弹。缴械也能打断它。"
var topic := ""
var page := ""
var message := ""
var notice := ""
var known_name := false
var heard := {}
var beat := []
var route := ""
var warden_gone := false
var wager_lost := false
var stock := [Letter.RUBBING,Goods.GROOM,CLUE]
var inside := false
var pixel := false
var pose := {}
var opening := true
var invitation := ""

func _owner(game) -> String:
	for id in game.members:
		if Goods.CLAPPER in game.members[id].items: return id
	return ""

func _can_speak(game) -> bool:
	return game.members[game.road.speaker].origin != "patient"

func _refused(game) -> bool:
	return game.road.patience.get(NPC,1) <= 0 or game.road.assaulted.has(NPC)

func available(game, id: String) -> bool:
	return topic == "" and STATIONS.has(id) and (id != "warden" or not warden_gone)

func choices(game) -> Dictionary:
	# see:* is a world-space activation. Only the walk scene offers it, in reach.
	var out := {}
	if topic.is_empty():
		if invitation.is_empty() and route.is_empty(): out.merge(Invitation.CHOICES)
		out.leave_chapel = "回到墓园主路"
		return out
	if topic == "warden" and game.blood_lock:
		return {"chapel_fight":"战斗"}
	if topic == "warden" and page == "meet":
		out.chapel_fight = "战斗"
		if not _refused(game) and route == "":
			if _can_speak(game): out.chapel_talk = "交流"
			if not wager_lost: out.chapel_wager = "赌博"
	elif page == "name":
		for who in ["禾平","禾生","禾安"]: out["name:"+who] = who
	elif page == "rhythm":
		for index in MARKS.size():
			if index not in beat: out["beat:"+str(index)] = MARKS[index]
	elif page == "talk":
		if heard.size() == 3 and known_name: out.answer = "说出死者的名字"
		else: out.ask_again = "再问一句"
	elif topic.begins_with("coffin_") and route == "" and not _owner(game).is_empty():
		out.wake = "敲响亡铃的舌头"
	elif topic == "cellar" and route != "" and not stock.is_empty():
		out.descend = "沿梯下去"
	if page in ["rhythm","name","talk"]: out.back_to_warden = "收声"
	out.step_away = "走开" if topic == "warden" else "继续探索"
	return out

func _release(game) -> void:
	topic = ""
	page = ""
	beat.clear()
	message = ""
	game.blood_lock = false

func _open(game, how: String, line: String) -> void:
	if route.is_empty(): route = how
	notice = line
	message = line
	page = "result"
	game.events.append(line)

func _see(game, id: String) -> void:
	opening = false
	notice = ""
	topic = id
	page = "inspect"
	match id:
		"grave":
			known_name = true
			message = "拨开青苔。\n「禾生，明日成婚。若未归，照旧敲门。」\n落款的日子比今天晚了一天。"
		"altar":
			message = "祭坛下压着一张旧乐谱。\n「听三声，回一声。举铃时若有人举盾，第四声便回到敲钟的人身上。」"
			if game.road.speaker == "judge" and heard.size() < 3:
				for i in ORDER: heard[i] = true
				message += "\n法官揭开骑缝章，找出埋葬的次序。鸦、兔、鹿。"
		"coffin_0","coffin_1","coffin_2":
			var index := int(id.right(1))
			heard[index] = true
			if stock.is_empty():
				message = "木头晒干了。你把耳朵贴上去，只听见自己的心跳。"
			else:
				message = [
					"盖上的鹿角微颤，第三响。\n你把手按在棺盖上。紧跟着，地板从下面顶了一下。",
					"第一响从鸦喙下传来。\n棺底连着一条红绳，穿过地板，绷得笔直。",
					"第二响，绒耳里的灰扑簌簌地落下。\n棺材空空，里头却有一件刚熨好的喜服。"
				][index]
		"cellar":
			if stock.is_empty(): message = "梯子尽头只剩一张小板凳。长夜里，终于有人能歇一歇了。"
			elif route.is_empty(): message = "锁眼里钻出一根红线。\n有人在下面敲门。门边挂着守夜人留下的空钥匙钩。"
			else: message = "锁已经开了。\n台阶上有两排小小的湿脚印。走到半途，合成了一排。"
		"warden":
			page = "meet"
			if not game.road.patience.has(NPC): game.road.patience[NPC] = game.road.initial_patience(game,NPC)
			game.start_purchases(NPC)
		"exit":
			leave(game)

func greet(game) -> void:
	# Arrival may collect a meal or wait for a new leader before anyone speaks.
	if game.blood_lock: message = "血腥味灌满了礼拜堂。手指比理智更早碰到了刀柄。"
	elif _refused(game): message = "「离我远点。」守夜人挡住锁孔，不肯再谈。"
	elif route != "": message = "「地下室的门已经开了。我想听一会儿安静。」"
	elif wager_lost: message = "「不赌第二次。你若知道那位新郎叫什么，也可以告诉我。」"
	elif not _can_speak(game): message = "他等你开口。你只盯着钥匙和他指间的纸牌。"
	else: message = "「三口棺材，四声敲门。有人多敲了一声。」\n他把一把钥匙绕在指间。"

func leave(game) -> void:
	_release(game)
	pose.clear()
	game.stage = game.Stage.ROAD

func act(game, action: String) -> void:
	if Invitation.CHOICES.has(action):
		Invitation.take(game,self,action)
		return
	if action.begins_with("see:"):
		_see(game,action.trim_prefix("see:"))
		return
	if action.begins_with("name:"):
		if action.trim_prefix("name:") == DEAD:
			page = "rhythm"
			beat.clear()
			message = "「你说你听见他了？敲给我听。」"
		else:
			message = "守夜人摇了摇头。「再想想，碑上最后一个字是什么？」"
		return
	if action.begins_with("beat:"):
		beat.append(int(action.right(1)))
		if beat.size() < 3: return
		if beat == ORDER:
			_open(game,"talk","「鸦、兔、鹿……禾生，是你啊。」\n守夜人拧开地锁。第四声不紧不慢地从你脚底响起。")
		else:
			beat.clear()
			message = "那头一片寂静。守夜人示意你再来一次。"
		return
	match action:
		"leave_chapel": leave(game)
		"step_away": _release(game)
		"back_to_warden":
			page = "meet"
			beat.clear()
			message = "守夜人靠在长椅上，慢慢掂量着钥匙。"
		"chapel_talk":
			if not game.pay_blood(game.road.speaker):
				_release(game)
				return
			page = "talk"
			message = "「他叫什么？从哪一口棺开始敲的？」\n「你说得上来，我就开门。」"
		"ask_again":
			message = "「院里那块长苔的碑，名字没被雨冲干净。」" if not known_name else "「贴近三口棺，就听得出哪一口先响。」"
		"answer":
			page = "name"
			message = "「新郎的名字，还记得吗？」"
		"wake":
			var owner := _owner(game)
			game.members[owner].items.erase(Goods.CLAPPER)
			known_name = true
			_open(game,"clapper","铃舌碎在棺沿。禾生应了一声。\n「我在下面。」地板里的锁舌跟着缩了回去。")
		"chapel_wager": game.enter_wager(WAGER,1,game.leader)
		"chapel_fight":
			game.start_battle(false)
			game.battle.contact = NPC
			game.battle.creature = NPC
		"descend":
			game.receive(game.leader,stock)
			stock.clear()
			message = "纸新郎坐在井底。绳子一拉，三口棺木依次响。他踮起脚，替没能赴约的禾生回敲第四下。\n请柬背面写着「到身后戏院去。若有胆，就喊出碑上的名字。」"
			notice = "获得具名碑拓、纸新郎与请柬。"
			page = "result"
			game.events.append(notice)

func settle_wager(game) -> void:
	if game.table.won:
		_open(game,"wager","守夜人把钥匙推过来。\n你将它插进地锁。钥匙在你手心里转了四圈。")
	else:
		game.pay_theft_penalty()
		wager_lost = true
		page = "result"
		notice = game.events.back()
		message = "他把钥匙收进衣领。\n「牌局到此为止。你还可以试试别的法子。」"

func settle_verdict(game, action: String) -> void:
	warden_gone = true
	_release(game)
	if action == "execute":
		game.record_kill(NPC)
		notice = "你从守夜人手中解下钥匙。门开了。"
	else:
		notice = "你收手。守夜人拧开地锁，独自走进夜雾。"
	if route == "": route = "fight"
	game.events.append(notice)
	game.stage = game.Stage.CHAPEL

func retreat(game) -> void:
	_release(game)
	notice = "你退回长椅后。守夜人还在。"
	game.events.append(notice)
	game.stage = game.Stage.CHAPEL

func clues() -> String:
	var marks := PackedStringArray()
	for index in ORDER: marks.append(MARKS[index] if heard.has(index) else "？")
	return "碑名  " + (DEAD if known_name else "□□") + "      敲击  " + " · ".join(marks)

static func take_turn(b) -> void:
	# The shield is checked at the wind-up. It may break on the first three
	# knocks, but the player can reliably signal a counter with one action.
	var counter := false
	for id in b.living(0):
		if b.units[id].guard > 0: counter = true
	for i in mini(3,b.ap):
		b.basic_action(b.living(0).front())
		if b._finished(): return
	if b.ap < 2:
		b.journal.append("第四声被缴械打断。")
	elif counter:
		b.hit_by_party = true
		b._hit("boss",6)
		b.journal.append("第四声折返，守夜人受到 6 点伤害。")
	else:
		for id in b.living(0): b._hit(id,6)
		b.journal.append("第四声落下，全队承受 6 点伤害。")
	b.ap = 0
	b._finished()
