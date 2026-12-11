extends Control
const Etching = preload("res://woodcut.gd")
var chapter: String

func _ready() -> void:
	custom_minimum_size = Vector2(0,134)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	Etching.skyline(self,0.4,chapter)
	var foot := Vector2(size.x*.50,120)
	Etching.cabinet(self,foot,1.24)
	Etching.traveler(self,foot+Vector2(-85,5),Etching.CLOTH,1.2)
