extends CharacterBody2D

var vitesse: float = 220.0
var multiplicateur: float = 1.0
var direction_tactile: Vector2 = Vector2.ZERO
var couleur: Color = Color("#ffd166")
var tactile_actif: bool = false
var tactile_origine: Vector2 = Vector2.ZERO


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	direction = (direction + direction_tactile).limit_length(1.0)
	velocity = direction * vitesse * multiplicateur
	move_and_slide()
	position.x = clampf(position.x, 20.0, 1260.0)
	position.y = clampf(position.y, 100.0, 630.0)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.position.x < 320.0 and event.position.y > 360.0:
		if event.pressed:
			tactile_actif = true
			tactile_origine = event.position
		else:
			tactile_actif = false
			direction_tactile = Vector2.ZERO
	elif event is InputEventScreenDrag and tactile_actif:
		direction_tactile = ((event.position - tactile_origine) / 60.0).limit_length(1.0)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 14.0, couleur)
	draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 32, Color.WHITE, 2.0)
