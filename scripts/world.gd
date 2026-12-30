extends Node2D

var locations: Array = []
var nocturne: bool = false
var delestage: bool = false
var pluie: bool = false


func setup(data: Array) -> void:
	locations = data
	queue_redraw()


func set_ambiance(n: bool, d: bool, p: bool) -> void:
	nocturne = n
	delestage = d
	pluie = p
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#20252b"))
	draw_rect(Rect2(0, 300, 1280, 90), Color("#4b5563"))
	draw_rect(Rect2(560, 80, 100, 560), Color("#4b5563"))

	for location in locations:
		var pos_data: Array = location["position"]
		var pos := Vector2(float(pos_data[0]), float(pos_data[1]))
		var c_data: Array = location["couleur"]
		var couleur := Color(float(c_data[0]), float(c_data[1]), float(c_data[2]))
		var rect := Rect2(pos - Vector2(85, 35), Vector2(170, 70))
		draw_rect(rect, couleur)
		draw_rect(rect, Color.WHITE, false, 2.0)
		draw_string(ThemeDB.fallback_font, pos + Vector2(-85, 50), str(location["nom"]), HORIZONTAL_ALIGNMENT_CENTER, 170, 14, Color.WHITE)

	if delestage:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.01, 0.01, 0.05, 0.55))
		draw_circle(Vector2(840, 160), 120.0, Color(1.0, 0.85, 0.35, 0.18))
	elif nocturne:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.03, 0.10, 0.35))

	if pluie:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.10, 0.20, 0.40, 0.18))
		for i in range(70):
			var x: float = float((i * 97) % 1280)
			var y: float = float((i * 53) % 720)
			draw_line(Vector2(x, y), Vector2(x - 8, y + 18), Color(0.70, 0.80, 1.0, 0.45), 1.0)
