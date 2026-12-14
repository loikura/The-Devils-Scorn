extends RefCounted
## Short one-shots. Separate RNG so tapping and opening panels never reroll a turn.
const HZ := 22050
const DURATIONS := {"paper":.16,"seal":.12,"coin":.29,"guard":.24,"strike":.20,"bell":.56,"lament":1.03,"rust":.56}
static var library := {}

static func cue(action: String) -> String:
	var root := action.get_slice(":",0)
	if root=="unearth":return "rust"
	if action in ["yard:flat","yard:door","yard:gate_out","yard:bride"]:return "bell"
	if root in ["buy","sell","claim","redeem","pledge","badge","die"]: return "coin"
	if root in ["visit","chapter","origin","final_answer","begin"]: return "bell"
	if root in ["defend","end_turn"]: return "guard"
	if root == "basic" or root.begins_with("skill"): return "strike"
	if root in ["cards","skip","talk","trade","flip","ink","map","road_leave"] or root.begins_with("play_"): return "paper"
	return "seal"

static func tone(hz: float, decay: float, t: float) -> float:
	return sin(TAU*hz*t)*exp(-decay*t)

static func sound(key: String) -> AudioStreamWAV:
	if library.has(key): return library[key]
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = HZ
	var noise := RandomNumberGenerator.new()
	noise.seed = 27527
	var count := roundi(DURATIONS[key]*HZ)
	var samples := PackedByteArray()
	samples.resize(count*2)
	var last := 0.
	var soft := 0.
	for i in count:
		var t := float(i)/HZ
		var u := float(i)/count
		var raw := noise.randf_range(-1,1)
		var high := raw-last
		last = raw
		soft += .16*(raw-soft)
		var v := 0.
		match key:
			"lament":
				var voice:=259.*t+38.*sin(3.1*t)+.31*sin(28.*t)
				v=sin(u*PI)*(.32*sin(TAU*voice)+.16*sin(TAU*voice*1.998)+.12*soft)
			"rust":
				v=.18*tone(82,5.,t)+soft*.58*sin(u*PI)
				if t>.34:v+=.47*tone(230.,18.,t-.34)+.24*tone(825.,19.,t-.34)
			"paper":
				var pressure := sin(PI*u)*(1.+.25*sin(164.*t)+.18*sin(319.*t))
				v = pressure*(.16*high+soft*.54)+.28*tone(226,64,t)
			"coin":
				v = .39*tone(1244,18,t)+.22*tone(2842,35,t)
				if t>.061: v += .32*tone(1568,21,t-.061)+.23*tone(3312,28,t-.061)
			"bell":
				v = .34*tone(493.88,6,t)+.17*tone(1487.,12,t)+.14*tone(739.99,9,t)
			"guard":
				v = .6*tone(138.,27.,t)+.23*tone(715.,21.,t)+.28*tone(1280.,31.,t)+soft*exp(-42*t)
			"strike":
				v = sin(PI*u)*exp(-8.*t)*soft*2.6
				if t>.039: v += .81*tone(142.-t*294.,36.,t-.039)+raw*exp(-68.*(t-.039))*.52
			_:
				v = .55*tone(321.,65.,t)+.4*tone(596.,59.,t)+raw*.25*exp(-90.*t)
		var ramp := minf(1.,minf(i/42.,(count-i)/240.))
		samples.encode_s16(i*2,roundi(11000.*ramp*clampf(v,-1.,1.)))
	clip.data = samples
	library[key] = clip
	return clip
