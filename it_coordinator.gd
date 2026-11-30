class_name ITCoordinator
extends Coordinator
## BSIT Coordinator: Arc 1 enrollment script (from the team's Story Script).


func _init() -> void:
	super("IT Coordinator")


func get_course() -> String:
	return "IT"


func get_enrollment_lines() -> Array:
	return [
		_n("You approach the BSIT Coordinator's desk."),
		_c("Hi, what's your name?"),
		_me("I'm {player}."),
		_c("Alright, {player}. BS Information Technology, correct?"),
		_me("Yes!"),
		_c("Interesting. What made you choose IT?"),
		_choice("arc1_reason", [
			"I've always been interested in technology.",
			"I want to make video games.",
			"I heard IT graduates earn a lot of money.",
			"Honestly, I'm still figuring things out.",
		], [
			[  # A: interested in technology
				_c("That's a good start. Do you have any programming experience?"),
				_me("A little, but nothing serious."),
				_c("That's fine. We don't expect you to know everything on your first day."),
				_me("That's reassuring."),
				_c("Just don't expect the computer to cooperate with you every day."),
				_me("(What does that mean?)"),
			],
			[  # B: game development
				_c("Ah, a future game developer."),
				_me("Hopefully!"),
				_c("Have you made a game before?"),
				_me("Not yet, but I've played a lot of them."),
				_c("Well, I've watched a lot of basketball. Unfortunately, that hasn't made me a professional athlete."),
				_me("(Okay, fair enough.)"),
			],
			[  # C: money
				_c("Straight to the point. I respect that."),
				_me("So it's true?"),
				_c("Potentially. But let's get you through your first programming subject before we start discussing your retirement plans."),
				_me("(There goes my dream of buying a car next year.)"),
			],
			[  # D: uncertain
				_c("That's alright. You're not the first student to tell me that today."),
				_me("Really?"),
				_c("Some students spend their entire first year figuring out what they want to do."),
				_c("You don't need to have your whole life planned out just yet."),
				_me("(Maybe I'm not as lost as I thought.)"),
			],
		]),
		# Common dialogue: all branches merge.
		_c("Anyway, let me check your subjects for this semester."),
		_n("The coordinator begins typing."),
		_c("Programming, introduction to computing, mathematics, and your general education subjects."),
		_me("(That doesn't sound too bad.)"),
		_c("Just a moment. The system is loading."),
		_n("Several seconds pass."),
		_c("Still loading."),
		_n("Several more seconds pass."),
		_me("(I'm enrolling in a technology-related degree, and technology is currently preventing me from enrolling.)"),
		_c("There we go."),
		_c("Everything looks good. You're officially enrolled."),
		_me("Finally!"),
		_c("One last piece of advice, {player}."),
		_c("Don't be afraid to ask questions, make friends, and make mistakes. You're here to learn, after all."),
		_me("Thank you!"),
		_c("Good luck with your first semester."),
		_n("You begin walking toward the exit."),
		_c("Oh, and one more thing."),
		_me("Yes?"),
		_c("Always save your work."),
		_me("(That's oddly specific.)"),
		_n("You leave the department office."),
		_c("Next, please!"),
	]
