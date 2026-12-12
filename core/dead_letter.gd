extends RefCounted
## The original is a physical inventory item. Court and cemetery consume that same copy.
const LETTER := "未拆的死信"
const NOTICE := "情报·昨日判词"
const SEAT := "证人席牌"
const RUBBING := "具名碑拓"
const SEAL := "退件戳"
const SITES := ["post","court","grave"]
var site := ""
var collected := false
var court_closed := false
var grave_done := false
var defendant_fled := false

func available(id: String) -> bool:
	match id:
		"post": return not collected
		"court": return not court_closed
		"grave": return not grave_done
	return false

func description() -> String:
	match site:
		"post": return "挂号信寄给一个死人。封口朝上，收件人的地址是昨日法庭。"
		"court": return "先判官宣读死亡判决。被告拿着笔，盯着侧门。先判官倒下时，开着的侧门能让他逃走。"
		"grave": return "碑匠留下的拓印台无人看管。投进一封寄给死者的原信，可以换一张写了真名的碑拓。"
	return ""

func choices(game) -> Dictionary:
	var owner: String = game.road.speaker
	var bag: Array = game.members[owner].items
	var out := {"case_leave":"回到驿道"}
	if site != "post" and LETTER in bag: out.open_letter = "拆开手里的原信，读判词"
	match site:
		"post":
			out.collect_letter = "收起原信"
			out.read_letter = "拆信，先读判词"
		"court":
			out.trial_battle = "挑战先判官"
			if game.road.creatures: out.slip_past = game.flight_caption("court")
			if game.road.assaulted.has("court"):
				out.erase("open_letter")
				return out
			if LETTER in bag: out.deliver_letter = "把原信递给被告，请他亲手签收"
			if game.Road.Goods.AFFIDAVIT in bag: out.blank_testimony = "请被告在空白证词上按印（撤案，不领席牌）"
			if NOTICE in bag: out.file_notice = "提交拆信所得的判词（撤销首轮禁令后开战）"
			if owner == "judge": out.challenge_signature = "要求当庭核对被告笔迹"
		"grave":
			if LETTER in bag: out.trace_name = "把原信投入拓印台，取走具名碑拓"
			if game.Road.Goods.CLAPPER in bag: out.wake_name = "用铃舌敲碑，拓下亡者真名"
	return out

func act(game,action: String) -> void:
	var owner: String = game.road.speaker
	var bag: Array = game.members[owner].items
	match action:
		"open_letter":
			bag.erase(LETTER)
			game.receive(owner,[NOTICE])
			game.events.append("开庭首轮禁止防御。原信已拆，不能用来签收或拓名。")
			return
		"collect_letter","read_letter":
			collected = true
			var item := LETTER if action == "collect_letter" else NOTICE
			game.receive(owner,[item])
			game.events.append("信封仍封着。收信人在昨日法庭，墓园也收原信。" if item == LETTER else "开庭首轮禁止防御。把判词原页提交法庭，可撤销这条禁令。")
		"deliver_letter","challenge_signature":
			if action == "deliver_letter": bag.erase(LETTER)
			court_closed = true
			if game.road.creatures: game.road.creatures.resolve("court",false)
			game.receive(owner,[SEAT])
			game.events.append("被告签了字。先判官只好撤案。被告把证人席牌交给你，约好去门楼作证。")
		"blank_testimony":
			bag.erase(game.Road.Goods.AFFIDAVIT)
			court_closed = true
			game.road.creatures.resolve("court",false)
			game.events.append("被告按了手印。纸上慢慢浮出一句话，『这里从来没有这个人。』先判官合上卷宗，证人席也空了。")
		"trace_name","wake_name":
			grave_done = true
			bag.erase(LETTER if action == "trace_name" else game.Road.Goods.CLAPPER)
			game.receive(owner,[RUBBING])
			game.events.append("碑拓上是守门人的真名。傲慢足够的人可以拿它去门楼对质。" if action == "trace_name" else "铃舌在石头上敲碎了。墓里有人应声，守门人的真名便印在了碑拓上。")
		"file_notice","trial_battle":
			if action == "file_notice": bag.erase(NOTICE)
			game.start_battle(false)
			game.battle.trial = true
			game.battle.first_decree_void = action == "file_notice"
			return
	game.stage = game.Stage.ROAD
