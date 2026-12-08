extends CharacterBody2D

const SPEED = 300.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var area2d: Area2D = $Area2D

var _clicked := false

func _ready() -> void:
	print("hello")

# Enter (the "interact" action, see GameState._setup_controls) talks to people and
# enters buildings. A left click still works for talking to people.
# It is remembered here and handled once in _physics_process. The dialogue box
# consumes its own input, so advancing a dialogue never reaches this function.
var _clicked_mouse := false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_clicked = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_clicked = true
		_clicked_mouse = true

func _physics_process(delta: float) -> void:
	var clicked := _clicked
	var by_mouse := _clicked_mouse
	_clicked = false
	_clicked_mouse = false

	# Stand still while a dialogue is open.
	if Dialogue.is_active:
		velocity = Vector2.ZERO
		animated_sprite.play("idle")
		return

	# Direction inputs: WASD or the arrow keys (both are bound to the move_* actions)
	var direction := Input.get_axis("move_left", "move_right")
	var direction_y := Input.get_axis("move_up", "move_down")

	# Update velocity
	velocity.y = direction_y * SPEED
	if direction != 0:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	# --- Animation Logic ---
	if direction != 0 or direction_y != 0:
		animated_sprite.play("walk")
		# Flip sprite left/right based on horizontal movement
		if direction != 0:
			animated_sprite.flip_h = direction < 0
	else:
		animated_sprite.play("idle")

	move_and_slide()

	# --- Area & Interaction Logic ---
	var bodies = area2d.get_overlapping_areas()
	for x in bodies:
		if x != self:
			if "timer" in x and x.timer != null:
				x.timer.start(1)
			if clicked:
				if x.has_method("interact"):
					x.interact()  # NPCs (professors, later the others)
				elif x.has_method("change_scene") and not by_mouse:
					x.change_scene()  # building doors and exits: Enter only
