extends RefCounted
## Event definitions. Empty requirements denote unconditional actions.
## Each action is [button text, requirement]. Effects are applied by Run.
const GATE := {
	"rubble": ["从碎石坡绕过岗哨，捡取 12 金币（全队各损 4 生命，至少剩 1）", ""],
	"wager_1": ["偷取岗哨印记（3 轮抢 1 胜）", ""],
	"sign": ["请懂手语的成员向守卫说明来意", "sign"],
	"write": ["用纸笔写下理由", "writing_tools"],
	"fight": ["以一场牌战赌通行权（败者出战人阵亡）", ""],
}
const ALTAR := {
	"paradise": ["沿岔路前往极乐世界", ""],
	"notary": ["沿岔路前往灰烬公证所", ""],
	"take_glass": ["领取天秤（试玩，前往终点）", ""],
	"take_left_hand": ["领取贪婪的左手（试玩，前往终点）", ""],
	"take_future": ["领取简易的瓶中未来（试玩，前往终点）", ""],
	"wager_2": ["偷取精英印记（7 轮抢 2 胜）", ""],
	"sign_pact": ["签约领恒六骰子（此后输掉任何赌局即整局失败）", ""],
	"demon": ["与恶魔赌全队灵魂，赢取无约束的骰子", ""],
	"leave": ["谢绝，前往终点", ""],
}
const BOSS := {
	"battle": ["整队迎战守门首领", ""],
	"steal_hook": ["战前偷取首领钩爪（11 轮抢 3 胜，随后开战）", ""],
	"wager_3": ["偷取首领印记（11 轮抢 3 胜）", ""],
	"scorn": ["讥讽胆小鬼，让他自己逃走", "high_pride"],
	"roll": ["接受骰子挑战（掷出 6 即胜）", "gift"],
	"fight": ["向胆小鬼发起牌战（败者出战人阵亡）", ""],
	"demon": ["向恶魔赌回契约（失败献祭全队）", "contract"],
}
