class_name CSCoordinator
extends Coordinator
## BSCS Coordinator: Arc 1 enrollment script (from the team's Story Script).


func _init() -> void:
	super("CS Coordinator")


func get_course() -> String:
	return "CS"


func get_enrollment_lines() -> Array:
	return [
		_n("You approach the BSCS Coordinator's desk."),
		_c("Hi, what's your name?"),
		_me("I'm {player}."),
		_c("{player}. Computer Science, correct?"),
		_me("Yes!"),
		_c("Before we proceed, I'd like to know something."),
		_c("Why did you choose Computer Science?"),
		_choice("arc1_reason", [
			"I enjoy solving problems.",
			"I want to develop artificial intelligence.",
			"I'm good with computers.",
			"I thought Computer Science and Information Technology were the same.",
		], [
			[  # A: problem solving
				_c("Excellent. What do you usually do when you encounter a problem you can't solve?"),
				_me("I keep trying until I figure it out."),
				_c("Good. What if you've been trying for six hours?"),
				_me("Take a break?"),
				_c("Sensible. Most Computer Science students forget that option exists."),
				_me("(Should I be concerned?)"),
			],
			[  # B: artificial intelligence
				_c("Artificial intelligence. Interesting choice."),
				_me("I think it could change the world someday."),
				_c("It already is."),
				_me("Imagine creating something that could do everything a human can do."),
				_c("And what would the humans do afterward?"),
				_me("I haven't really thought about that."),
				_c("Neither have most people."),
				_me("(That got philosophical surprisingly quickly.)"),
			],
			[  # C: good with computers
				_c("Could you elaborate?"),
				_me("I usually fix computer problems for my family."),
				_c("What kind of problems?"),
				_me("Mostly restarting the router and installing applications."),
				_n("The coordinator stares at you silently."),
				_c("I see."),
				_me("(Suddenly, my qualifications don't sound very impressive.)"),
				_c("Well, everyone has to start somewhere."),
			],
			[  # D: confused about the courses
				_c("They're related, but they're certainly not the same."),
				_me("What's the difference?"),
				_c("Imagine a computer program that solves a particular problem."),
				_c("Information Technology focuses on applying technology effectively. Computer Science explores the principles behind computation and how problems can be solved."),
				_me("So there's more theory?"),
				_c("Precisely."),
				_me("And mathematics?"),
				_c("Quite a bit."),
				_n("You remain silent."),
				_c("Is everything alright?"),
				_me("(I should have read the course description.)"),
			],
		]),
		# Common dialogue: all branches merge.
		_c("Alright, let's proceed with your enrollment."),
		_n("The coordinator begins checking your information."),
		_c("You'll be dealing with programming, introduction to computing, mathematics, and your general education subjects."),
		_me("Sounds manageable."),
		_c("An interesting hypothesis."),
		_me("A hypothesis?"),
		_c("We'll see whether it holds true by the end of the semester."),
		_me("(I'm not sure whether that was encouragement or a warning.)"),
		_n("The coordinator finishes processing the enrollment."),
		_c("Everything appears to be in order. You're officially enrolled."),
		_me("Thank you!"),
		_c("Remember, {player}. Knowing the answer is useful, but understanding why it's the answer is far more important."),
		_c("Stay curious."),
		_me("I will!"),
		_n("You begin walking toward the exit."),
		_me("(Three years of Computer Science. Surely I can handle that.)"),
		_c("Next, please!"),
	]
