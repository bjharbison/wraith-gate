class_name DialogueTemplates
extends RefCounted
## The floor under authored dialogue (M2-4; spec docs/specs/M2-4.md, Decision 2).
## When a person has no file, or their file does not give the clue they hold
## now, a short conversation of whole authored lines gives it: an opening line,
## a giving line, then the clue's text in Clay's notebook, and find:<clue id>.
## The player always gets the clue. Variant by hash() of the clue id, never an
## RNG. Pure: no autoload, no node. Side characters use the "" rows.

const NODE := "template"

const OPEN := {
	"kade": ["You'll want to know where my people were. Posted. All of them.", "Before you ask, Detective: no. And the answer to the next one is in the log."],
	"lin": ["Detective. You have the look of someone holding half a sentence. Let me help you finish it.", "We keep careful records here. She kept them. I should say that correctly."],
	"okafor": ["Detective! Sit. You look like a man who's been told the truth and didn't enjoy it.", "Tobi knows that face. That's the face of a question. Go on, he's feeling generous."],
	"rhee": ["Detective Mercer. I can give you four minutes, which is three more than counsel advised.", "I'd be glad to help. Let us be exact about what help means."],
	"castellan": ["Clay. You brought no coffee, so this will be the short version.", "Ask. I've been awake since yesterday and I'm at my most honest when I'm too tired to be polite."],
	"varga": ["Mercer. Good. Write this down in that notebook of yours.", "I've been through it twice so you only have to hear it once."],
	"": ["You're the detective. They said someone would come.", "I'll tell you what I told the last uniform, and you can write it down this time."],
}
const GIVE := {
	"kade": ["That is the record. I'd advise you to read it the way it's written.", "You have what the log has. Anything past that is opinion, and I don't issue those."],
	"lin": ["There. Accurate, if not flattering. Most accurate things aren't.", "That is what happened, in the order it happened. I can't make it kinder."],
	"okafor": ["And that, my friend, is free. The next one costs.", "Tobi tells you this because he likes you. Don't make him regret a thing like that."],
	"rhee": ["You may quote that. You may not quote the pause before it.", "That is the whole of what I can say, and you will find it matches what I say on Thursday."],
	"castellan": ["That's what the table says. The table doesn't care who it upsets.", "Put it in the file. Then go and find out why it's true."],
	"varga": ["That's all of it. Try not to kick anything on the way out.", "There. Now it's your problem as well as mine."],
	"": ["That's what I saw. I'm not saying more than I saw.", "That's all of it. Can I get back to work?"],
}
const LIES := {
	"kade": "I was on the plaza gate until the alarm at {time:0235}. Ask the gate.",
	"lin": "I took the {time:0140} shuttle home, before any of it. I wish I had stayed. I say that knowing what staying would have meant.",
	"okafor": "Never met the lady. Tobi was at the Lantern all night, ask anyone. Ask everyone. He'll wait.",
	"rhee": "I learned at six, from our news desk, like everyone.",
	"castellan": "Preliminary. Between {time:0220} and {time:0240}. The purge chilled her, so don't hold me to the minute.",
	"varga": "Brandt hasn't asked me a thing about you.",
}
const IDLE := {
	"kade": "We're finished, Detective. I'll tell you when we aren't.",
	"lin": "I have nothing new. I would tell you. I'd tell you correctly.",
	"okafor": "Nothing for you tonight. Come back with a better question or a worse mood.",
	"rhee": "Thursday, Detective.",
	"castellan": "Nothing yet. The dead keep office hours too.",
	"varga": "Go on. I'll be here.",
	"": "I've said what I know.",
}


## A dictionary in the file shape (plus "template": true). With clue == {} it
## holds only the idle line.
static func build(case: Dictionary, _state: CaseState, person: String, clue: Dictionary, cast: Dictionary) -> Dictionary:
	var row := person if OPEN.has(person) else ""
	var file := {"person": person, "version": Dialogue.VERSION, "template": true, "entries": [], "nodes": {},
		"idle": [{"when": [], "text": String(IDLE[row])}]}
	if clue.is_empty():
		return file
	var id := String(clue["id"])
	var pick := absi(hash(id))
	var give := String(GIVE[row][pick % GIVE[row].size()])
	if (id.begins_with("c_lie_") or id == "c_tod_report") and LIES.has(row) and row != "":
		give = String(LIES[row])
	var body := String(CaseText.clue(case, clue, cast)["body"])
	file["entries"] = [{"when": [], "node": NODE}]
	file["nodes"] = {NODE: {
		"lines": [
			{"who": person, "text": String(OPEN[row][pick % OPEN[row].size()])},
			{"who": person, "text": give},
			{"who": "note", "text": body},
		],
		"effects": ["find:%s" % id],
	}}
	return file


static func is_template(file: Dictionary) -> bool:
	return bool(file.get("template", false))
