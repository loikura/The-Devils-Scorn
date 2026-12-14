extends SceneTree
const P=preload("res://future/pixel_props.gd")
const Deck=preload("res://core/table_items.gd")
const Gallery=preload("res://gallery.gd")
func _initialize()->void:
	var count:=0
	var seen:={}
	for id in Deck.SHORT.keys()+Deck.GIFTS+P.EXTRA:
		var mark=P.item(id)
		if not mark or mark.get_size()!=Vector2(28,28) or mark.get_image().is_invisible():
			push_error("Empty stamp "+id)
			quit(1)
			return
		var key:=hash(mark.get_image().get_data())
		if seen.has(key):push_error("Duplicate "+id+" "+str(seen[key]))
		seen[key]=id
		count+=1
	for id in Gallery.GOODS:
		var picture=Gallery.item(id)
		assert(picture!=null)
	for i in 4:assert(P.suit(i).get_size()==Vector2(13,14))
	for id in P.Players.TONES:assert(P.portrait(id)!=null)
	for path in ["battle_figure","battle_shadow","battle_corona"]:
		var shader=load("res://"+path+".gdshader")
		shader.get_shader_uniform_list()
	print("Pixel marks: ",count," glyphs, ",seen.size()," distinct, ",Gallery.GOODS.size()," graphics")
	quit(int(count!=seen.size()))
