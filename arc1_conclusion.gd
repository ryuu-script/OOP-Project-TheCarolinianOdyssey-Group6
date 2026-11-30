class_name Arc1Conclusion
extends RefCounted
## Arc 1 conclusion: leaving the department office and meeting Sam.
## All three coordinator storylines end with this (see Coordinator.interact()).
## Sam is a proposed recurring NPC, still subject to group approval.

const SAM := "Sam"
const SAM_PORTRAIT := ""  # set to e.g. "res://assets/portraits/sam.png" when there is art


static func _sam(text: String) -> Dictionary:
	return Story.say(SAM, text, SAM_PORTRAIT)


static func get_lines() -> Array:
	return [
		# Leaving the department office
		Story.narrate("You exit the department office, holding your enrollment documents."),
		Story.me("(It's done.)"),
		Story.me("(Three hours of waiting, four floors of stairs, and approximately half of my remaining patience.)"),
		Story.me("(I'm officially a Carolinian.)"),
		Story.me("(Surely the hardest part is over.)"),
		Story.narrate("Another student standing nearby notices you."),
		_sam("Hey! Did you just finish enrolling?"),
		Story.choice("arc1_sam_reply", [
			"Yeah, finally!",
			"Unfortunately, I survived.",
			"Please tell me there aren't any more requirements.",
		], [
			[  # A
				_sam("Same here! Congratulations to us!"),
				Story.me("We haven't even attended a single class yet."),
				_sam("I know. But considering that queue, I think we deserve a celebration."),
				Story.me("Fair enough."),
			],
			[  # B
				_sam("Barely, judging by the look on your face."),
				Story.me("I think I aged three years standing in that line."),
				_sam("Great! You're practically ready for graduation."),
				Story.me("(If only it were that easy.)"),
			],
			[  # C
				_sam("Oh, actually, there's one more thing."),
				Story.me("What?!"),
				Story.narrate("Sam pauses for a moment."),
				_sam("Relax. I'm joking."),
				Story.me("That wasn't funny."),
				_sam("It was a little funny."),
				Story.me("(I've known this person for ten seconds, and they're already stressing me out.)"),
			],
		]),
		# Common dialogue
		_sam("Anyway, I'm Sam. What's your name?"),
		Story.me("I'm {player}."),
		_sam("Nice to meet you! What course are you taking?"),
		Story.me("{course}."),
		_sam("Oh, nice! Same department, then."),
		_sam("At least I'll recognize someone when classes start."),
		Story.me("You don't know anyone else here?"),
		_sam("Not really. Most of my high school friends went to different universities."),
		Story.me("(I guess I'm not the only one starting over.)"),
		_sam("Anyway, have you checked your schedule yet?"),
		Story.me("Not properly."),
		Story.narrate("Sam looks at their enrollment documents."),
		_sam("I've got a morning class."),
		Story.me("How early?"),
		_sam("Seven thirty."),
		Story.me("Oh."),
		_sam("I haven't voluntarily woken up that early since high school."),
		Story.me("You're going to have an interesting semester."),
		_sam("We both are."),

		# The First Promise
		_sam("Hey, where do you think we'll be three years from now?"),
		Story.choice("arc1_promise", [
			"Graduating with honors.",
			"Hopefully getting a good job.",
			"Just graduating would be enough for me.",
		], [
			[  # A
				_sam("Ambitious! I like it."),
				Story.me("You've got to aim high, right?"),
				_sam("Absolutely."),
				_sam("I'll remind you of this conversation when we're struggling to pass mathematics."),
				Story.me("(Maybe I should have aimed slightly lower.)"),
			],
			[  # B
				_sam("That's the dream, isn't it?"),
				Story.me("Three years of studying, and then we can finally start earning money."),
				_sam("Imagine getting paid instead of paying tuition."),
				Story.me("Sounds like a beautiful future."),
				_sam("Can't wait."),
			],
			[  # C
				_sam("You know what? That's actually a pretty reasonable goal."),
				Story.me("One step at a time."),
				_sam("Alright. Three years from now, we're both getting that diploma."),
				Story.me("Deal."),
			],
		]),
		# Common dialogue
		_sam("Whatever happens, I'll see you at graduation, okay?"),
		Story.me("That's three years away."),
		_sam("Exactly. Plenty of time."),
		Story.me("Deal."),
		_sam("Great! I'll see you around, {player}."),
		Story.me("See you!"),
		Story.narrate("Sam walks away."),
		Story.me("(Well, I survived enrollment and made my first friend.)"),
		Story.me("(Not a bad start.)"),
		Story.me("(Maybe these next three years won't be so difficult after all.)"),
		Story.narrate("You look at the university campus one last time before leaving."),
		Story.me("(Here goes nothing.)"),
	]
