class_name CrewStory
extends RefCounted

const TITLES := ["An Apple Ascending", "Two at the Door", "Borrowed Current", "Thread of Salt", "Last Dispatch", "A Name on the Ledger", "The Last Toll"]
const GENRES := ["Gravity platformer", "2v2 tactics", "Circuit puzzle", "Archive maze", "Timed pursuit", "Investigation RPG", "Guardian challenge"]
const CALLS := [
	["EULER", "Before the alarms, a service bell rang upstairs. You were the only person who heard it fall.", "Ronin", "Things still fall here. They just disagree about where the ground is. I'll ring it back."],
	["Ronin", "The evacuation order names one guard. Why are there two handprints on the door?", "Vanguard", "Because I couldn't hold it alone. Take my flank and I'll show you."],
	["Vanguard", "Your battery could open the records wing. What happens to the voices inside it?", "Automaton", "Give every circuit current at once. Then I can move them without losing a single name."],
	["Automaton", "There is a blank space in my archive shaped like a person.", "Revenant", "It's my brother. Follow the salt thread through the stacks. I left his key where the lamps went out."],
	["Revenant", "That last message reached the canopy before anyone sent it. Who signed it?", "Original", "I did. Run the route before the clock closes and you'll have the unedited dispatch."],
	["Original", "I signed a blank manifest. Someone filled it in after the gate closed.", "Lamplighter", "Then interview the people who moved the freight. A seal can lie. A shift change can't."],
	["Lamplighter", "Your brother's name is here. So is the ferry pilot who stayed to carry him.", "Ferryman", "I paid the toll with my body. Break the Echo guarding the crossing and I'll bring the last passenger home."]
]
const RETURNS := [
	"The bell rings twice. The second strike comes from a guard station on the opposite ceiling.",
	"The second handprint belongs to a rescue machine. The Vanguard hands you its battery.",
	"One restored recording mentions a brother and a thread of salt. The Revenant recognizes both.",
	"The retrieved key opens a dispatch box. Inside, the last envelope bears the Original's signature.",
	"The dispatch orders a rescue. The freight manifest claims the same people were cargo.",
	"The engineer's carbon copy lists a living passenger. The Lamplighter marks the ferry crossing.",
	"The Ferryman walks ashore beside the Revenant's brother. EULER adds a final line to the manifest: everyone accounted for."
]
const LEGACY := ["Available", "Clear Chamber 08", "Clear Chamber 24", "Recover 12 memories", "Clear Chamber 64", "", ""]
