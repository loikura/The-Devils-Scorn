extends Node
## Only local preferences live here. Opening a menu never submits a run action.
signal bindings_changed
signal language_changed
const DEFAULT_KEYS := {
	"walk_left":[KEY_A, KEY_LEFT], "walk_right":[KEY_D, KEY_RIGHT],
	"interact":[KEY_E], "inventory":[KEY_TAB], "map":[KEY_M], "menu":[KEY_ESCAPE]
}
const RATES := [0, 30, 60, 120, 144]
const VOLUMES := ["Master", "Music", "SFX"]
const English = preload("res://interface_english.gd")
var path := "user://settings.cfg"
var keys := DEFAULT_KEYS.duplicate(true)
var language := "zh"
var fullscreen := false
var vsync := true
var fps := 60
var volumes := {"Master":80, "Music":80, "SFX":80}
var player: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in VOLUMES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	load_preferences()
	player = AudioStreamPlayer.new()
	player.stream = preview_tone()
	player.bus = "SFX"
	add_child(player)

func t(zh: String, en: String) -> String:
	return en if language == "en" else zh

func word(value: String) -> String:
	return English.TEXT.get(value, value) if language == "en" else value

func load_preferences() -> void:
	var file := ConfigFile.new()
	if FileAccess.file_exists(path) and file.load(path) != OK:
		push_warning("Could not read settings")
	language = "en" if file.get_value("general","language","zh") == "en" else "zh"
	fullscreen = file.get_value("video","fullscreen",false) == true
	vsync = file.get_value("video","vsync",true) == true
	var rate = file.get_value("video","fps",60)
	fps = int(rate) if rate in RATES else 60
	for bus in VOLUMES:
		var value = file.get_value("audio",bus,80)
		volumes[bus] = clampi(value,0,100) if typeof(value) == TYPE_INT else 80
	var saved = file.get_value("input","bindings",{})
	keys = DEFAULT_KEYS.duplicate(true)
	if saved is Dictionary and valid_bindings(saved):
		for action in DEFAULT_KEYS: keys[action] = saved[action].duplicate()
	apply_keys()
	apply_video()
	for bus in VOLUMES: apply_volume(bus)
	TranslationServer.set_locale("en" if language == "en" else "zh_CN")

func save_preferences() -> Error:
	var file := ConfigFile.new()
	file.set_value("general","language",language)
	file.set_value("video","fullscreen",fullscreen)
	file.set_value("video","vsync",vsync)
	file.set_value("video","fps",fps)
	file.set_value("input","bindings",keys)
	for bus in VOLUMES: file.set_value("audio",bus,volumes[bus])
	return file.save(path)

func valid_bindings(candidate: Dictionary) -> bool:
	var seen := {}
	for action in DEFAULT_KEYS:
		var slots = candidate.get(action)
		if not slots is Array or slots.size() != DEFAULT_KEYS[action].size(): return false
		for code in slots:
			if typeof(code) != TYPE_INT or code <= 0 or seen.has(code) or restricted(code, action):
				return false
			seen[code] = true
	return true

func restricted(code: int, action: String) -> bool:
	return code in [KEY_SHIFT,KEY_CTRL,KEY_ALT,KEY_META,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_CAPSLOCK,KEY_NUMLOCK,KEY_SCROLLLOCK] or (code == KEY_ESCAPE and action != "menu")

func rebind(action: String, slot: int, code: int) -> bool:
	if not keys.has(action) or slot < 0 or slot >= keys[action].size(): return false
	var next := keys.duplicate(true)
	next[action][slot] = code
	if not valid_bindings(next): return false
	keys = next
	apply_keys()
	return true

func restore_keys() -> void:
	keys = DEFAULT_KEYS.duplicate(true)
	apply_keys()

func apply_keys() -> void:
	for action in keys:
		var id: String = "journey_" + action
		if not InputMap.has_action(id): InputMap.add_action(id)
		Input.action_release(id)
		InputMap.action_erase_events(id)
		for code in keys[action]:
			var event := InputEventKey.new()
			event.keycode = code
			InputMap.action_add_event(id, event)
	bindings_changed.emit()

func key_text(action: String) -> String:
	var result := PackedStringArray()
	for code in keys[action]: result.append(OS.get_keycode_string(code))
	return " / ".join(result)

func set_language(value: String) -> void:
	if value not in ["zh","en"] or value == language: return
	language = value
	TranslationServer.set_locale("en" if value == "en" else "zh_CN")
	language_changed.emit()

func apply_video() -> void:
	Engine.max_fps = fps
	if DisplayServer.get_name() == "headless": return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode: DisplayServer.window_set_mode(mode)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)

func apply_volume(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, volumes[bus] == 0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.001,volumes[bus] / 100.0)))

func preview(bus := "SFX") -> void:
	if DisplayServer.get_name() == "headless": return
	player.bus = bus
	player.play()

func _exit_tree() -> void:
	if is_instance_valid(player):
		player.stop()
		player.stream = null

func preview_tone() -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(4410)
	for i in 2205:
		var envelope := minf(i / 90.0,1.0) * pow(1.0 - i / 2205.0,2)
		data.encode_s16(i * 2, roundi(9500 * envelope * sin(TAU * 540 * i / clip.mix_rate)))
	clip.data = data
	return clip
