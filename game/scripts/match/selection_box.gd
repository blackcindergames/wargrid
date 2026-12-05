extends ReferenceRect

const MapMarks = preload("res://scripts/presentation/map_marks.gd")
const LINE: float = 1.5

func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, MapMarks.UNDER, false, LINE + MapMarks.UNDER_EXTRA, true)
	draw_rect(box, Color.WHITE, false, LINE, true)
