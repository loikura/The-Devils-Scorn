extends "res://tests/pixel_route.gd"
## Use the same public-action driver as version 18, but take the cemetery
## exit without clearing encounters and then continue the entire journey.
var yards:=0
func start(key:int,origin:="thief",ticket:=""):
	var g=Run.new(key,ticket,true,19)
	check(g.choose("pick_origin") and g.choose("origin:"+origin),"start v19")
	return g
func clear_region(g,revisit:bool,share:=false)->bool:
	if not g.yard:
		if g.chapters.visited.size()>2 and g.members.thief.gear.skill_item=="" and "止摆销" in g.members.thief.items:
			if not play(g,"wear:thief:thief:止摆销"):return false
		return super.clear_region(g,revisit,share)
	yards+=1
	seen[g.road.chapter]=true
	if g.chapters.visited.size()<=2 and not equip_from_train(g):return false
	if g.chapters.visited.size()==2 and not play(g,"wear:thief:thief:止摆销"):return false
	for command in ["yard:box_0","yard:box_1","yard:box_2","yard:box_3","yard:flat","yard:diary","yard:bride","inquire","return_book","yard:door","yard:gate_out"]:
		if not play(g,command):return false
	if not arrival(g,"fork_out"):return false
	if revisit:
		if not play(g,"return_chapter") or not play(g,"yard:gate_out") or not arrival(g,"fork_out"):return false
	return true
func _initialize()->void:
	for key in 24:
		journey(key)
		if errors>0:break
	check(yards>0 and seen.size()==10 and finals.size()==6 and routes==48,"coverage")
	print("v19 campaign journeys ",routes," fights ",fights," cemetery visits ",yards," finales ",finals.size()," errors ",errors)
	quit(1 if errors else 0)
