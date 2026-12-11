extends VBoxContainer
## Short optional practice prompts; the real run remains paused.
const LESSONS := [
	["路线","Routes","第一章由系统选。WASD 移动，中键拖动或 Q/R 环视，E 接触附近的人或物。到了章末，你想回去看一眼。","The first region is chosen for you. Walk with WASD, orbit with the middle mouse or Q/R, and interact with E. At the fork you want to revisit the last region.","翻回旧章","Revisit","队长涨怯懦。旧章的交易和生死都记着，敌人强度取决于已经推进的章数。","The leader gains fear. The region remembers its stock and survivors. Advancing chapters increases difficulty."],
	["事件","Encounters","走私犯拉开蒸汽车厢的货门。你是警长，徽章在行囊里。","The smuggler opens a carriage door. You are the sheriff and carry a badge.","在交易中亮徽","Show the badge","徽章可以拖上桌，也可从 Tab 行囊使用。最后一点耐心先结算行动，再收桌。","Drag the badge onto the table or use it from inventory. An action resolves before the last patience point closes the table."],
	["赌博","Wagers","你坐下后每小轮从四件道具中选一件，然后各出一张。你出黑桃 8，对方出红桃 8。","Once seated, pick one of four items each round and play one card. Your eight of spades faces an eight of hearts.","开牌","Reveal","黑桃胜。同点依次比较黑桃、红桃、方片、梅花。完全相同则补牌重比。跳过会消耗双方已出的牌。","Spades wins. Equal ranks use spades, hearts, diamonds, clubs in order. Identical cards redraw. Passing spends both played cards."],
	["战斗","Combat","三人依次站在前、中、后排。轮到前排出手，你准备先防御。","Your party occupies front, middle and back. The front fighter acts and chooses to defend.","防御一次","Defend","前排 3 点，防御用 1 点，还剩 2 点。中排 4 点，后排或独行 5 点。可以连续行动或提前收手。","Front starts with 3 AP. Defending costs 1 and leaves 2. Middle has 4, rear or solo has 5. Spend more AP or end the turn."]
]
var prefs
var text := Label.new()
var practice := Button.new()

func _ready() -> void:
	prefs = get_node("/root/Preferences")
	var tabs := HFlowContainer.new()
	add_child(tabs)
	for i in LESSONS.size():
		var tab := Button.new()
		tab.text = prefs.t(LESSONS[i][0],LESSONS[i][1])
		tab.pressed.connect(show_lesson.bind(i))
		tabs.add_child(tab)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(text)
	add_child(practice)
	show_lesson(0)

func show_lesson(i: int) -> void:
	var words: Array = LESSONS[i]
	text.text = prefs.t(words[2],words[3])
	practice.text = prefs.t(words[4],words[5])
	for binding in practice.pressed.get_connections(): practice.pressed.disconnect(binding.callable)
	practice.show()
	practice.pressed.connect(func():
		text.text = prefs.t(words[6],words[7])
		practice.hide())
