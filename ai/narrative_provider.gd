class_name NarrativeProvider
extends Node
## Presentation-only text. The offline template provider is the hard
## guarantee: it needs no network and never decides facts.
## Remote providers (OpenAI, Claude, local OpenAI-compatible) plug in later
## behind describe_evidence() and receive only validated facts.
## Autoload name: Narrative.

const TEMPLATES := {
	"forensic": [
		"Fibre transfer on the lab door seal. It matches a coat worn by %s.",
		"A thumbprint in coolant residue. The lab ties it to %s.",
	],
	"digital": [
		"A deleted badge log, half-restored. The last swipe belongs to %s.",
		"An encrypted call fragment, routed through a relay %s pays for.",
	],
	"witness": [
		"A noodle vendor swears she saw %s leave the Helix shuttle at 02:10.",
		"A courier remembers %s paying cash to wipe a street camera.",
	],
}


## Deterministic choice from the evidence id: no RNG, so presentation can
## never perturb a simulation stream.
func describe_evidence(kind: String, suspect_name: String, evidence_id: String) -> String:
	var options: Array = TEMPLATES.get(kind, ["Something doesn't add up about %s."])
	var idx := absi(hash(evidence_id)) % options.size()
	return options[idx] % suspect_name


## M2-4: the seam a live provider will use to reword a selected dialogue line
## for display. Offline it returns the text unchanged. It never chooses a line,
## and its result is never stored. Only ui/dialogue_screen.gd calls it.
func rephrase(_line_key: String, text: String) -> String:
	return text
