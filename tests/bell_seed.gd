extends SceneTree
func _initialize():
	for value in range(4064,4078):
		var g := preload("res://core/run.gd").new(value,"",true)
		g.choose("pick_origin")
		g.choose("origin:scavenger")
		if g.chapel: print(value, " ",g.members.scavenger.items," ",g.members.scavenger.hp, " ", g.chapters.offered)
	quit()
