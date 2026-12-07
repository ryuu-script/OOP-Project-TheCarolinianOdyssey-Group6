class_name StoryArcs
extends RefCounted
## What every arc asks of the player (its quest list) and how it ends (its conclusion).
## When every quest of the current arc is done, GameState plays the conclusion,
## then shows the "Arc complete" screen. The last arc ends with the Dean fight.
##
## Teammates: edit quest text, add quests or rewrite the conclusions here.

const FINAL_ARC := 4


static func quests_for(arc: int) -> Array[Quest]:
	var list: Array[Quest] = []
	match arc:
		1:  # Enrollment day: the requirements before the coordinator enrolls you.
			list.assign([
				TalkQuest.new("Ask the secretary where your coordinator is", "secretary"),
				TalkQuest.new("Get your library clearance signed", "library_clearance"),
				TalkQuest.new("Grab a bite at the cafeteria", "cafeteria"),
				DefeatQuest.new("Sit in on a class: win a battle against any professor"),
				TalkQuest.new("Enroll with your coordinator", "coordinator"),
			])
		2:  # First semester: the chill and strict classes.
			list.assign([
				_pass("khent"),
				_pass("bobby"),
				_pass("karen"),
				_pass("filo"),
				TalkQuest.new("Catch up with Sam at the library", "sam"),
			])
		3:  # Second semester: the remaining classes, including the terror ones.
			list.assign([
				_pass("gran"),
				_pass("godwynn"),
				_pass("pena"),
			])
		4:  # The final examination.
			list.assign([
				DefeatQuest.new("Face the Dean in the Robert Hoeppener Building", "dean"),
			])
	return list


static func _pass(id: String) -> DefeatQuest:
	return DefeatQuest.new("Pass %s's class" % Faculty.name_of(id), id)


## Dialogue that plays when an arc's quests are all done, before the "Arc complete" screen.
static func conclusion(arc: int) -> Array:
	match arc:
		1:
			return Arc1Conclusion.get_lines()
		2:
			return _arc2_conclusion()
		3:
			return _arc3_conclusion()
	return []


static func _sam(text: String) -> Dictionary:
	return Story.say(Arc1Conclusion.SAM, text, Arc1Conclusion.SAM_PORTRAIT)


static func _arc2_conclusion() -> Array:
	return [
		Story.narrate("The last exam of the first semester is over."),
		Story.me("(One semester down. I actually survived.)"),
		_sam("{player}! Did you pass everything too?"),
		Story.me("Barely. That surprise exam almost got me."),
		_sam("Same. I think I'll be dreaming about one whole sheets of paper."),
		_sam("Second semester starts next week. Ready?"),
		Story.choice("arc2_ready", ["Bring it on!", "Can I sleep first?"], [
			[_sam("That's the spirit!")],
			[_sam("Sleep fast, then. I hear the second semester professors are no joke.")],
		]),
		_sam("See you around, {player}."),
	]


static func _arc3_conclusion() -> Array:
	var promise := GameState.get_choice("arc1_promise")
	var reminder := "You said just graduating would be enough. You're almost there!"
	if promise == 0:
		reminder = "You said you'd graduate with honors. Time to prove it!"
	elif promise == 1:
		reminder = "You said you'd get a good job. Can't do that without a diploma!"
	return [
		Story.narrate("An announcement echoes across the campus."),
		Story.say("Announcement", "Attention: {player} of {course}, please proceed to the Robert Hoeppener Building. The Dean wishes to see you."),
		Story.me("(The Dean? What did I do?)"),
		_sam("Whoa. Nobody gets called by the Dean unless it's serious."),
		_sam("Hey, remember what we promised on enrollment day?"),
		_sam(reminder),
		_sam("Go get 'em, {player}. I'll see you at graduation."),
	]


## What Sam says when you talk to Sam in the library (Sam appears from Arc 2).
static func sam_lines(arc: int) -> Array:
	match arc:
		2:
			return ["{player}! Over here!", "How's the first semester treating you?", "Let's survive this together. Deal?"]
		3:
			return ["Second semester already. Time flies, huh?", "Sir Godwynn and Ma'am Peña... I hear their classes are the real deal.", "Don't forget to eat first. The cafeteria buffs really help."]
	return ["The Dean called for you? Seriously?", "You've got this, {player}. Remember our promise."]
