extends RefCounted
## Stable aliases shared by combat, the chapel and the review catalog.
const Gallery=preload("res://gallery.gd")
const ALIAS := {"toll":"guard","bell_warden":"boss","dealer":"dealer_actor","pawn":"pawn_actor","defendant":"patient","cart":"smuggler","gate":"guard","gatekeeper":"boss"}
static func resolve(id:String)->String:
	var name_:=id.trim_prefix("mirror_")
	return Gallery.FINAL.get(name_,ALIAS.get(name_,name_))
static func portrait(id:String)->Texture2D:
	var key:=resolve(id)
	if Gallery.Pixels.Players.TONES.has(key):return Gallery.Pixels.Players.frame(key,0,0)
	return Gallery.actor(key)
