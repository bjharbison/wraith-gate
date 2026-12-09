class_name InterviewTemplates
extends RefCounted
## The floor under authored interviews (M2-7; spec docs/specs/M2-7.md). Used
## when a person's dialogue file has no `interview` entry for the clue (or no
## file). Caught lines admit the lie and the secret, never the murder: they are
## the same whether the person is guilty or innocent (Decision 9). Variant by
## hash() of the clue id, never an RNG. Pure: no autoload, no node.

const NODE := "caught"

const PROMPT := {
	"kade": "You've brought something. Put it down where I can read it.",
	"lin": "You have something to show me. Good. I prefer evidence to adjectives.",
	"okafor": "Oh, he's brought props. Tobi loves a prop.",
	"rhee": "If you mean to show me a document, Detective, counsel will want a copy.",
	"castellan": "Go on, then. Show the doctor where it hurts.",
}
const CAUGHT := {
	"kade": [
		"All right. That's my signature and that's the time. I found her, I cleaned it up, and I wrote down a better hour. I thought it was my door that failed.",
		"You have the log. Fine. I wasn't where I said. I was making a mess look like procedure, which is most of my job.",
	],
	"lin": [
		"Yes. Not that shuttle. I stayed, and I copied my own work off their machines before they could lock me out of it. On paper that is theft. On paper most true things are something else.",
		"You've read it correctly, Detective. I was still in the building. I'd like it noted that I lied about a timetable and not about her.",
	],
	"okafor": [
		"Fine. Fine! Tobi knew the lady. Tobi carried for the lady. She paid in advance, which in my line is how you know a person is frightened.",
		"All right, put it away, people are looking. She hired me. One case, one crossing, no questions. I still have it. That's the part I'd hoped not to say out loud.",
	],
	"rhee": [
		"Then we will not pretend. I knew before six. I knew before most of the building. Someone had to decide what tonight was going to have been.",
		"I see. Yes. I took that call, and I gave an instruction, and the instruction was to tidy. It was not to harm. I'd ask you to keep those two words apart.",
	],
	"castellan": [
		"That's my handwriting, and that's the first number, before I improved it. Earlier, Clay. She died earlier. I moved it, and I told myself the cold made it honest.",
		"Where did you get that? No. Don't tell me. It's right. The time I gave you was the time I was asked for. The note is the time it was.",
	],
}
const DEFLECT := {
	"kade": [
		"That's a piece of paper, Detective. I have a cabinet of those.",
		"Noted. It changes nothing I've said.",
		"If that meant what you want it to mean, you'd have brought a warrant with it.",
	],
	"lin": [
		"I'm not sure what you'd like that to prove. Shall I tell you what it does prove? Very little.",
		"That's interesting, and it's beside the point. I say that kindly.",
		"You're holding it as if it were an answer. It's a detail.",
	],
	"okafor": [
		"Very nice. Is it for sale? No? Then why is Tobi looking at it?",
		"Detective, you wave that around like it knows my name. It doesn't know my name.",
		"Wrong card, my friend. Shuffle and come back.",
	],
	"rhee": [
		"I don't believe that concerns me. If you believe it does, put it in writing.",
		"How thorough. Was there a question attached?",
		"Thursday, Detective. Bring that if you like. It won't have improved.",
	],
	"castellan": [
		"That's not mine to explain, Clay. Try someone with a pulse and a motive.",
		"Lovely. Put it with the others. It doesn't change my table.",
		"You're fishing. I've seen you fish. You're better at it when you've slept.",
	],
}


## A file-shaped dictionary with one node: the person's caught line, then the
## clue's text in Clay's notebook. Played with DialogueSession.play_node(NODE).
static func caught_file(case: Dictionary, clue: Dictionary, person: String, cast: Dictionary) -> Dictionary:
	var lines: Array = CAUGHT.get(person, CAUGHT["castellan"])
	var text := String(lines[absi(hash(String(clue.get("id", "")))) % lines.size()])
	var body := String(CaseText.clue(case, clue, cast)["body"])
	return {"person": person, "version": Dialogue.VERSION, "template": true, "entries": [], "idle": [],
		"nodes": {NODE: {"lines": [{"who": person, "text": text}, {"who": "note", "text": body}]}}}


## The deflection for the shown-th wrong presentation to this person, cycling.
static func deflect(person: String, _clue_id: String, shown: int) -> String:
	var lines: Array = DEFLECT.get(person, DEFLECT["castellan"])
	return String(lines[absi(shown) % lines.size()])


static func prompt(person: String) -> String:
	return String(PROMPT.get(person, PROMPT["castellan"]))
