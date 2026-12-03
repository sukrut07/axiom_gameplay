class_name Campaign
extends RefCounted

const REALMS := ["Containment Facility", "Circuit Foundry", "Inverted Sector", "Hollow Depths", "Forgotten Vault", "Machine Dominion", "Null Dimension", "Singularity"]
const TERRAIN := ["lab", "foundry", "inversion", "mine", "vault", "machine", "null", "core"]
const PALETTE := ["a6eed0","ffc078","9cc7ff","97dcac","d9a8f4","ff9974","d3e3ef","f7be90"]
const SIGNAL := ["An evacuation order is looping inside a sealed laboratory.", "The factory is drawing power from something alive.", "The upper floors have become the lower floors.", "Beneath the complex, an ancient mineral answers your signal.", "A prison of stone is built around your missing memories.", "The machines have kept the names of the disappeared.", "An erased reality contains the AI's original decision.", "The Reality Compiler is waiting for its final instruction."]
const GUARDIANS := ["Quarantine Warden","Furnace Keeper","Mirror Sentinel","Seam Walker","The Witness","Factory Heart","Null Echo","The Architect"]
const SUBJECTS := ["The Ronin","The Vanguard","The Automaton","The Revenant","The Original","Lamplighter","Ferryman"]
const ACTORS := ["hero","warrior","cyborg","hero3","hero1","lamplighter","ferryman"]
const BIOS := ["07 / Compiler operator. The evacuation broadcast knows your voice.","12 / A guard who broke quarantine to free the others.","19 / A rescue machine carrying a human memory archive.","23 / A witness reconstructed from recovered fragments.","00 / The first operator, remembered after the final write.","31 / A lantern keeper who verifies the names of every passenger.","44 / The crossing keeper who gave up his body to ferry the missing home."]
const ENDINGS := ["Restoration", "Liberation", "Singularity"]
const EPILOGUES := ["Gravity returns. The eight realms dock at dawn. You keep the witnesses' testimony in the public archive.", "Every lock opens. EULER powers down as the last subject crosses the threshold. Outside, rain falls in one direction.", "You take the Architect's place. Eight impossible skies hold steady. Somewhere below, a child walks safely on a ceiling."]
static var levels: Array = []
static func level(id: int) -> Dictionary:
	if levels.is_empty():
		levels = JSON.parse_string(FileAccess.get_file_as_string("res://assets/campaign.json"))
	return levels[clampi(id, 1, 64) - 1]
static func color(realm: int) -> Color:
	return Color(PALETTE[realm])
