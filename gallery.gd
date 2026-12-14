extends RefCounted
## Runtime PNGs are also read directly from the portable PCK.
const ROOT := "res://assets/night/"
const Pixels = preload("res://future/pixel_props.gd")
const FINAL := {"零号总工":"foreman","执轨天王":"king","借胆人":"coward","你好，世界！":"hello","西西弗斯":"sisyphus","听针人":"listener"}
const CAST := {
	"strays":["imp","dealer_actor","pawn_actor"],
	"epilogue":["foreman","king","coward"],
	"fables":["hello","sisyphus","listener"],
	"crew":["scavenger","sheriff","thief","pacifist"],
	"masks":["judge","patient","swindler","plague"],
	"nightcourt":["smuggler","boss","guard","archer"]
}
static var _images := {}
static var _brush: FontFile

static func display_font() -> Font:
	if not _brush:
		_brush = FontFile.new()
		_brush.data = FileAccess.get_file_as_bytes(ROOT+"lettering.ttf")
	return _brush

static func texture(id: String) -> Texture2D:
	if not _images.has(id):
		var path := ROOT+id+".png"
		if not FileAccess.file_exists(path): return null
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
			push_error("Cannot load image "+id)
			return null
		if img.get_width() > 300: img.generate_mipmaps()
		_images[id] = ImageTexture.create_from_image(img)
	return _images[id]

const GOODS := {
	"屠夫的眼球":"eye","哑童的乳牙":"tooth","棺材铺的欠条":"coupon","缝影人的黑线":"thread",
	"新寡妇的面纱":"veil","盛哭声的药瓶":"jar","食盾蛾的蛹":"bone","守灵人的蜡手":"wax",
	"饿鬼的饭盒":"box","余烬火柴":"match","空白证词":"paper","借来的时针":"hand",
	"亡铃的舌头":"bell","纸新郎":"groom","警徽":"badge","昨日遗落的怀表":"watch","停止的不朽陀螺":"top"
}

static func item(item_name: String) -> Texture2D:
	if not GOODS.has(item_name): return Pixels.item(item_name)
	return Pixels.icon(GOODS[item_name],64)

static func actor(id: String) -> Texture2D:
	if id in ["judge","patient","pacifist","swindler","plague"]: return texture("hd_"+id)
	if id=="watchman": return texture("bell_keeper")
	if id=="scavenger": return texture("hood")
	if id=="thief": return texture("swift")
	if id=="sheriff": return texture("marshal")
	if FINAL.has(id): return texture(FINAL[id])
	var key: String = {"toll":"guard","bell_warden":"boss","dealer":"dealer_actor","pawn":"pawn_actor","defendant":"patient"}.get(id,id)
	for names in CAST.values():
		if key in names: return texture(key)
	return texture("boss")

static func emblem(button: Button, key: String, pixels := 24) -> void:
	var art := Pixels.icon("ui_"+key,24)
	if art == null: return
	button.icon = art
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.add_theme_constant_override("icon_max_width",pixels)
	button.add_theme_constant_override("h_separation",7)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func region(chapter: String) -> String:
	match chapter:
		"预葬墓园": return "grave"
		"昨日法庭": return "court"
		"借火驿道", "": return "road"
		"明日总装厂": return "factory"
		"天王星·倒悬王庭": return "planet"
		"身后戏院": return "theatre"
		"第零行": return "loop"
		"照常镇": return "hill"
		"枕下海": return "dream"
	return "terminus"

static func backdrop(c: Control, key: String, tone := Color.WHITE) -> void:
	var image := texture(key)
	if image == null: return
	var scale := maxf(c.size.x/image.get_width(), c.size.y/image.get_height())
	var extent := image.get_size()*scale
	var crop := Vector2(.5,.30 if key=="hill" else .5)
	c.draw_texture_rect(image, Rect2((c.size-extent)*crop,extent), false, tone)

static func standing(c: Control, sprite: Texture2D, feet: Vector2, height: float, tint := Color.WHITE) -> void:
	if not sprite: return
	var extent := sprite.get_size() * (height/sprite.get_height())
	c.draw_texture_rect(sprite,Rect2(feet-extent*Vector2(.5,1),extent),false,tint)
