extends RefCounted
## Each choice is a replayable action. The child and the trial below share
## one chapter state, including when a player leaves and comes back.
const Goods = preload("res://core/night_goods.gd")
const CHOICES := {"gift_bell":"拿铃舌","gift_coin":"拿喜钱","gift_hand":"牵它的手"}
const HINTS := {
	"gift_bell":"亡铃的舌头 · 敲在棺盖上，死人也会答话。只能用一次。",
	"gift_coin":"25 枚金币 · 守夜人赌桌上，正好够付一次普通罚金。",
	"gift_hand":"两只手里都有东西。牵住它，就什么也带不走。"
}

static func take(game, state, action: String) -> void:
	if not state.invitation.is_empty() or not CHOICES.has(action): return
	state.invitation = action
	match action:
		"gift_bell":
			game.receive(game.leader,[Goods.CLAPPER])
			state.notice = "握住亡铃的舌头，掌心里有人悄声说「敲我的棺材」。"
		"gift_coin":
			game.coins += 25
			state.notice = "喜钱落袋，正好 25 枚。小鬼笑了。「看好守夜人的牌。」"
		"gift_hand":
			state.known_name = true
			state.heard[1] = true
			state.notice = "「新郎叫禾生。第一声是鸦。你要是怕，我陪你进去。」"
	game.events.append(state.notice)
