extends Node
## Decode the next two PNGs off the game thread. At most one texture is
## uploaded per frame, and the album is dropped when the player sets out.
signal loaded(id: String)
const ROOT := "res://assets/soft/"
const CAST = preload("res://core/characters.gd").ORIGINS
var pictures := {}
var pending := []
var jobs := {}
var active := false

class Page extends RefCounted:
	var path: String
	var image := Image.new()
	func decode() -> void:
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
			image.generate_mipmaps()

func _ready() -> void:
	set_process(false)

func open() -> void:
	if active: return
	active = true
	for id in CAST:
		if FileAccess.file_exists(ROOT+"origin_"+id+".png"): pending.append(id)
	set_process(true)

func request(id: String) -> void:
	if pending.has(id):
		pending.erase(id)
		pending.push_front(id)

func clear() -> void:
	active = false
	pending.clear()
	pictures.clear()

func _process(_delta: float) -> void:
	for task in jobs:
		if not WorkerThreadPool.is_task_completed(task): continue
		WorkerThreadPool.wait_for_task_completion(task)
		var page: Page = jobs[task]
		jobs.erase(task)
		if active and not page.image.is_empty():
			var id := page.path.get_file().get_basename().trim_prefix("origin_")
			pending.erase(id)
			pictures[id] = ImageTexture.create_from_image(page.image)
			loaded.emit(id)
		break
	while jobs.size() < 2 and not pending.is_empty():
		var page := Page.new()
		page.path = ROOT+"origin_"+str(pending.pop_front())+".png"
		jobs[WorkerThreadPool.add_task(page.decode)] = page
	if pending.is_empty() and jobs.is_empty(): set_process(false)

func _exit_tree() -> void:
	for task in jobs: WorkerThreadPool.wait_for_task_completion(task)
