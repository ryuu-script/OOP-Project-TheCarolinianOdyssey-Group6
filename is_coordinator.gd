class_name ISCoordinator
extends Coordinator
## BSIS Coordinator: Arc 1 enrollment script (from the team's Story Script).


func _init() -> void:
	super("IS Coordinator")


func get_course() -> String:
	return "IS"


func get_enrollment_lines() -> Array:
	return [
		_n("You approach the BSIS Coordinator's desk. Several neatly organized stacks of documents are sitting on the table."),
		_c("Hi, what's your name?"),
		_me("I'm {player}."),
		_c("Alright, {player}. Information Systems?"),
		_me("Yes!"),
		_c("Wonderful. Before we get started, tell me something."),
		_c("What made you choose Information Systems?"),
		_choice("arc1_reason", [
			"I'm interested in both business and technology.",
			"I want to manage my own company someday.",
			"I enjoy organizing things and working with people.",
			"I heard there's less programming.",
		], [
			[  # A: business and technology
				_c("Excellent. Technology is only useful when it actually solves a problem."),
				_me("That makes sense."),
				_c("For example, imagine a company introduces a new system that makes its employees twice as productive."),
				_me("That sounds great."),
				_c("Until you discover that nobody knows how to use it."),
				_me("Oh."),
				_c("That's where you come in."),
				_me("(So the biggest problem with technology might actually be people.)"),
			],
			[  # B: owning a company
				_c("An entrepreneur! What kind of company are you planning to start?"),
				_me("I'm still working on that part."),
				_c("Do you have a business plan?"),
				_me("Not yet."),
				_c("Initial capital?"),
				_me("Not really."),
				_c("Potential customers?"),
				_me("No."),
				_n("The coordinator pauses."),
				_c("Well, at least you've identified three things you need to work on."),
				_me("(My company hasn't even started, and I'm already having a business crisis.)"),
			],
			[  # C: organization and teamwork
				_c("That's a valuable skill. How do you usually handle group projects?"),
				_me("I make sure everyone knows what they're supposed to do."),
				_c("And what happens when someone doesn't do their part?"),
				_me("I remind them."),
				_c("And when they still don't do it?"),
				_me("I remind them again."),
				_c("And when the deadline is tomorrow?"),
				_me("I do it myself."),
				_c("Ah. You're already familiar with university group projects."),
				_me("(Wait, what?)"),
			],
			[  # D: less programming
				_n("The coordinator slowly looks up from the computer."),
				_c("Who told you that?"),
				_me("Someone online."),
				_c("And you trusted them?"),
				_me("They sounded pretty convincing."),
				_c("You'll still be learning programming, databases, systems analysis, and plenty of other technical concepts."),
				_me("So I can't escape programming?"),
				_c("You enrolled in a computing department."),
				_me("(I may have made a slight miscalculation.)"),
			],
		]),
		# Common dialogue: all branches merge.
		_c("Anyway, let's get your enrollment sorted out."),
		_n("The coordinator begins processing your information."),
		_c("Programming, introduction to computing, mathematics, and your general education subjects."),
		_me("Sounds good!"),
		_c("By the way, how long have you been waiting outside?"),
		_me("About three hours."),
		_n("The coordinator stops typing."),
		_c("Three hours?"),
		_me("Yes."),
		_c("And how long did it take you to get from the entrance to my desk?"),
		_me("Maybe thirty seconds?"),
		_c("Fascinating. A thirty-second task with a three-hour waiting period."),
		_me("Is that bad?"),
		_c("Let's just say we have some opportunities for process improvement."),
		_me("(I'm starting to understand what Information Systems is about.)"),
		_n("The coordinator finishes processing the enrollment."),
		_c("Everything is in order. You're officially enrolled."),
		_me("Thank you!"),
		_c("Remember, {player}. Understanding technology is important, but understanding the people who use it is just as important."),
		_c("Never forget that there's a person behind every problem you're trying to solve."),
		_me("I'll remember that."),
		_c("Good luck with your first semester!"),
		_n("You leave the department office."),
		_c("Next, please!"),
	]
