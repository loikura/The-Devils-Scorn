extends Node3D
## A hand-drawn paper ghost waits by the nearest crooked headstone.
## It reacts to the camera's position only, including when walking back.
const Trail := preload("res://core/trail.gd")
const Foley := preload("res://night_foley.gd")
const MASK := """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 180 208" width="224" height="259">
<path d="M47 171Q23 182 10 159Q33 159 29 132C12 60 50 29 88 30C132 25 163 61 151 115Q148 133 168 137Q165 153 145 156Q150 175 127 186L128 171Q99 203 68 186Q79 179 73 166L51 181Z" fill="#74c8ce" stroke="#14303E" stroke-width="5"/>
<path d="M35 103C24 60 59 32 91 33C130 30 152 61 148 99C143 119 141 131 157 141Q139 144 130 132Q127 155 107 160Q111 150 97 147Q84 160 77 154Q69 146 65 136Q40 159 28 152Q47 137 35 103" fill="#dcffef"/>
<path d="M51 66Q57 45 89 40Q66 51 61 67M117 47Q140 62 140 81Q131 62 117 47" fill="white"/>
<path d="M58 114Q50 126 58 133Q63 136 70 124M121 113Q130 124 121 131Q116 133 110 125" stroke="#5196a4" stroke-width="3" fill="none"/>
<ellipse rx="9" ry="16" cx="70" cy="88" fill="#152a40"/><ellipse rx="9" ry="16" cx="116" cy="87" fill="#152a40"/>
<circle r="3" cx="73" cy="82" fill="#fffdf1"/><circle r="3" cx="119" cy="81" fill="#fffdf1"/>
<path d="M85 104Q92 95 99 104M54 74L64 68M120 66L130 70" stroke="#385063" stroke-linecap="round" stroke-width="4" fill="none"/>
<ellipse rx="5" ry="3" cx="52" cy="106" fill="#e8a597"/><ellipse rx="6" ry="3" cx="132" cy="105" fill="#e8a597"/>
<path d="M109 27L140 17L150 56L122 50L104 67L94 48Z" fill="#263045" stroke="#101c2a" stroke-width="3"/>
<path d="M124 26L144 51M109 29L113 59" stroke="#547480" stroke-width="3"/>
<circle cx="119" cy="42" r="8" fill="#fbc486" stroke="#553733" stroke-width="3"/>
<path d="M119 42L128 61" stroke="#ce945d" stroke-width="3"/><path d="M121 61L130 56L138 68L124 73Z" fill="#fdd08c" stroke="#965538" stroke-width="2"/>
</svg>"""
static var texture: ImageTexture
static var pool: Array[Vector3] = []
var sprite := Sprite3D.new()
var chime := AudioStreamPlayer.new()
var origin := Vector3.ZERO
var wait := .75
var age := -1.
var visits := 0

static func graves() -> Array[Vector3]:
	if pool.is_empty():
		var net = Trail.for_region("预葬墓园")
		for i in range(19):
			var x := -.92+float(i)*4.87
			var center: float = net.center(x/Trail.STEP)*Trail.STEP
			for shift in [-3.13,3.2,-4.48,4.48,-5.54,5.54]:
				var z: float = center+shift
				if net.clearance(x,z)>2.91 and net.clear_of_sites(x,z,1.7):
					pool.append(Vector3(x,0,z))
					break
	return pool

func _ready() -> void:
	if texture==null:
		var drawing := Image.new()
		if drawing.load_svg_from_string(MASK) != OK:
			set_process(false)
			return
		drawing.generate_mipmaps()
		texture = ImageTexture.create_from_image(drawing)
	sprite.name = "Ribbon"
	sprite.texture = texture
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = .0046
	sprite.visible = false
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.render_priority = 3
	add_child(sprite)
	chime.name = "TinyBell"
	chime.bus = "SFX"
	chime.volume_db = -12
	chime.pitch_scale = 1.47
	chime.stream = Foley.sound("bell")
	add_child(chime)

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera: return
	if age < 0.:
		wait -= delta
		if wait>0.: return
		wait = .22
		var score := INF
		var focus := camera.global_position-camera.global_basis.z*32.
		for stone in graves():
			var d := Vector2(stone.x-focus.x,stone.z-focus.z).length()
			if d>9. or d<1.85 or not camera.is_position_in_frustum(stone+Vector3.UP*1.6): continue
			if stone==origin: d+=3.
			if d<score:
				origin=stone
				score=d
		if score==INF: return
		age = 0.
		visits += 1
		sprite.flip_h = visits%2==0
		sprite.show()
		if DisplayServer.get_name()!="headless": chime.play()
	age += delta
	var emerge := smoothstep(.02,.39,age)
	var flee := smoothstep(1.92,2.45,age)
	var sway := sin(3.*age+.2)
	sprite.position = origin+Vector3.UP*(.67+emerge*.93+.12*sway+.58*flee)
	sprite.position += camera.global_basis.x*(.26+.13*sin(2.75*age)+.22*flee)*(1. if sprite.flip_h else -1.)
	sprite.modulate = Color(1.,1.,1.,.93*emerge*(1.-flee))
	sprite.scale = Vector3.ONE*(.64+.36*emerge-.29*flee)
	sprite.rotation.z = .063*sway
	if age>=2.45:
		age = -1.
		wait = 4.8 + fmod(2.38*visits,3.93)
		sprite.hide()
