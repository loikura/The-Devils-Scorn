extends RefCounted
const Kiln = preload("res://paper_kiln.gd")
const WOOD := "482435"
const DARK := "271b2e"
const BERRY := "923c4e"
const GOLD := "d6a15c"
const HONEY := "ffde98"
const VELVET := "412337"

static func install(stage, h: float) -> void:
	var key := "reliquary"
	if stage.props.has(key):
		var old: Node3D = stage.props[key]
		if is_equal_approx(old.get_meta("height"),h):
			old.visible = true
			return
		old.queue_free()
	var m := Kiln.new()
	m.etching = stage.mono
	var stand := Node3D.new()
	stand.name = "ThreePromises"
	stand.set_meta("height",h)
	stage.model.add_child(stand)
	stage.props[key] = stand
	var ledge := h*.24
	m.box(0,ledge*.5,-.05,7.9,ledge,1.23,WOOD)
	m.box(0,ledge-.13,.61,8.07,.06,.095,GOLD)
	m.box(0,ledge+.025,.05,8.18,.12,1.49,BERRY)
	m.box(0,ledge-.017,.81,8.24,.04,.045,HONEY)
	for j in range(-12,13):
		m.box(.318*j,ledge-.32,.58,.08,.08,.06,GOLD,PI*.25)
	for i in range(-1,2):
		var x := i*2.52
		var spring := .523*h
		var crown := minf(1.155,.31*h)
		m.box(x,spring*.5,-.57,2.44,spring,.14,DARK)
		m.coin(x,spring,-.57,2.44,crown*2.,.14,DARK)
		m.box(x,(spring+ledge)*.5,-.45,2.13,spring-ledge,.05,VELVET)
		m.coin(x,spring,-.45,2.13,crown*1.88,.05,VELVET)
		for f in [1.,.916]:
			m.arc(x,spring,-.338,1.19*f,crown*f,.024 if f==1. else .011,GOLD,0.,PI,36)
		for k in 17:
			var a := PI*k/16.
			m.ball(x+1.12*cos(a),spring+.95*crown*sin(a),-.25,.034,.037,.03,HONEY)
		m.box(x,spring+crown,.01,.214,.214,.118,GOLD,PI*.25)
		m.box(x,spring+crown,.08,.142,.142,.065,BERRY,PI*.25)
		for side in [-1.,1.]:
			var edge: float = x+side*1.18
			m.box(edge,(spring+ledge)*.5,-.32,.125,spring-ledge,.42,WOOD)
			m.box(edge,(spring+ledge)*.5,-.096,.033,spring-ledge,.054,GOLD)
			for y in [spring,spring-.095,ledge+.145]:
				m.box(edge,y,-.286,.18,.061,.502,GOLD)
		m.drum(x,ledge+.137,0,1.62,.15,.87,GOLD,1.,32)
		m.drum(x,ledge+.217,0,1.51,.095,.79,BERRY,.94,32)
		m.drum(x,ledge+.27,0,1.34,.028,.7,DARK,1.,32)
		m.box(x,ledge*.51,.622,1.92,ledge*.52,.12,DARK)
		for y in [ledge*.25,ledge*.77]: m.box(x,y,.701,1.92,.024,.04,GOLD)
		for sign_ in [-1.,1.]: m.box(x+sign_*.961,ledge*.51,.704,.084,.084,.032,GOLD,PI*.25)
	m.flush(stand,"Reliquary")
