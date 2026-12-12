extends Control
## The run settles the last attack synchronously and destroys the board.
## Freeze only the old 3D scene texture on that transition, never the window
## or controls. No old encounter, input target or game reference is retained.
const Motion=preload("res://battle_motion.gd")
const Ink=preload("res://battle_ink.gd")
var backdrop:ImageTexture
var clip:Dictionary
var marks:Dictionary
var mono:=false

static func leave(board,b)->void:
	if b.phase!=b.Phase.DONE or b.result=="escape" or DisplayServer.get_name()=="headless":return
	var world=board.get_parent()
	if not world or world.name!="World" or not is_instance_valid(board.stage):return
	var old:Dictionary=world.get_meta("battle_snapshot",{})
	if old.get("instance")!=b.get_instance_id() or old.poses.is_empty():return
	var shots:=Motion.track(b,old,board.game.history)
	if shots.is_empty():return
	var picture:Image=board.stage.get_texture().get_image()
	if picture==null or picture.is_empty():return
	var after=new()
	after.name="LastStroke"
	after.backdrop=ImageTexture.create_from_image(picture)
	after.mono=board.stage.mono
	after.marks=old.poses
	after.clip=Motion.edit(shots,old.rows)
	after.mouse_filter=Control.MOUSE_FILTER_IGNORE
	after.size=board.size
	after.clip_contents=true
	world.add_child.call_deferred(after)

func _process(delta:float)->void:
	clip.clock+=delta*maxf(1.1,clip.length/.71)
	if clip.clock>=clip.length:
		queue_free()
		return
	queue_redraw()

func _draw()->void:
	var state:=Motion.pulse(clip)
	var focus:float=.032*state.focus
	var t:float=clip.clock/clip.length
	modulate.a=1.-smoothstep(.493,1.,t)
	var motion:Vector2=Vector2(3.,2.)*state.jump
	draw_set_transform(size*-.5*focus+motion,0,Vector2.ONE*(1.+focus))
	draw_texture_rect(backdrop,Rect2(Vector2.ZERO,size),false)
	draw_rect(Rect2(Vector2.ZERO,size),Color(.07,.035,.061,.16+.11*t))
	Ink.draw(self,clip,state,marks,get_node("/root/Preferences"),mono)
	draw_set_transform_matrix(Transform2D.IDENTITY)
