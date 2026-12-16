extends RefCounted
## The object, the trace on its reverse, and what becomes legible much later.
## Stable IDs, never array offsets, are stored in a v1 profile.

const OBJECTS := {
	"score": ["A gardener’s scale", "Descent", "pressed_page",
		"Three bells on a stem. A bead of rain starts at the crown and falls from mouth to mouth.",
		"Strike the highest first, the lowest last. In the Glade, look past the first vine."],
	"clasp": ["The spare clasp", "Wickling Glade", "ring_gold",
		"A sleeve clasp, stitched through its own buttonhole. The silk inside is quite clean.",
		"One tooth missing. It would leave a gap in a seal. The City might still have the impression."],
	"tongue": ["A tongue of brass", "Weir", "bell",
		"The mouth of the bell is green. Its tongue is dry. It has been carried under a coat.",
		"Fit it to the cage on the west bank. A boatman has scratched two stops in the brass."],
	"steps": ["A print in blue salt", "Weir", "footprints",
		"A heel on a scrap of sail. Beside the heel, someone has drawn a much smaller foot.",
		"The big heel points inland. The small one stands across it, as if dancing. Look for its mark in the wings."],
	"blot": ["A reversed address", "Ink Meridian", "ink_stroke",
		"A blotter pressed too soon against an envelope. The last letter comes first.",
		"From the desk, read the lights on the far bank backwards: sea, honey, plum. Start with plum."],
	"hem": ["Instructions for letting out a hem", "Ink Meridian", "letter",
		"Leave a finger’s breadth at the ankle. Next winter, let it down. Next winter, let it down.",
		"The same winter, written twice. The measure ends at a knot of red thread."],
	"docket": ["Quiet docket", "City Under the Ribs", "stamp",
		"Received: one interval between the last footfall and the door. Filed with the linen.",
		"Hold the cloak all the way down the brass runner. The listener knows a leap by its landing."],
	"seal": ["An unnumbered seal", "City Under the Ribs", "wax_seal",
		"A crescent of wax still warm in the drawer. It bears the wrong side of a button.",
		"The City counted the clothes. The space for the person was left blank."],
	"cue": ["The understudy’s cue", "Salt Theater", "letter",
		"Enter without your face. Knock. Show the lamp. Knock once more. Wait for the child to come on.",
		"In the west wing, strike the stand, hold light to it, then strike again. The page is soft at ‘wait’."],
	"shoe": ["A mark for the left shoe", "Salt Theater", "footprints",
		"Two outlines brushed onto a stage cloth. The left shoe stands on the right.",
		"Stand in both and you would have to face the audience. Stand in one each and you could dance."],
	"weight": ["A little lead pear", "Nursery", "fruit_dark",
		"A soft weight for an empty cradle. A small hand has worried the lead smooth.",
		"Set it on the low cradle past the borrowed road. Ride the opposite pan. No second leap required."],
	"measure": ["Red measuring silk", "Nursery", "vine",
		"Six knots. The last two are the same distance from the floor. One has been untied and tied again.",
		"Folded into a sleeve, this much silk would keep a winter’s worth of growing."],
	"bobbin": ["The swing’s bobbin", "Blind Canopy", "chain_link",
		"Gold wound over a strip of sailcloth. Pull on the cord and something answers halfway up the tree.",
		"On the eighth landing follow the thread east. Wind it where the rope parts."],
	"loop": ["A loop for a thumb", "Blind Canopy", "perch_ring",
		"A little loop tied into the rope above the seat. Too high for the one being pushed.",
		"The silk is worn where a hand would stay after the swing went forward. Take all seven pairs to the empty swing."],
}

const PAIRS := [
	["score","tongue","A gardener’s tune","The green on the bell fits the stem on the page. Was the garden once above the water?"],
	["clasp","seal","The household register","The broken tooth fits the wax. Someone brought an empty coat to be counted."],
	["steps","shoe","A lesson in turning","Sail and stage cloth match at the torn edge. The little foot is standing on the big one."],
	["blot","docket","Return address","Held against the docket, the backwards loops read: under the door, please."],
	["hem","measure","Room to grow","The red knot fits the space between the two winters. Someone let the same hem down twice."],
	["cue","loop","In the wings","The same thumb has polished the loop and worn a hole through the word ‘wait’."],
	["weight","bobbin","Counterweight","The pear hangs level with the spool. For a moment the swing can carry two."],
]

# A remembered line replaces the lead on the reverse after a return visit.
const TRACES := {
	"clasp":["Tomb Row","The little teeth of the clasp fit the scratches. Someone was trying to get a button through the glass."],
	"score":["Bridge","With all three strings singing, a fourth note rises from the boards. It stops when you lift your feet."],
	"hem":["Mourning Pear","The shadow of the hem falls past the bottom of the pear. The child in the shadow is taller."],
	"tongue":["Flooded Nave","The hours were rung from both banks. On this side a bell. On that side a spoon on the rim of a cup."],
	"steps":["Cage Loft","Under the salt lies another print. Two long feet, side by side, waiting for the small ones to catch up."],
	"shoe":["Choir","A step in place of a rest. The singers had left room for someone who could not sing."],
	"measure":["Conservatory","The last knot comes to the height of the hook. Maren lowers the hook by the width of a finger."],
}

static func has_item(flags:Dictionary, id:String) -> bool:
	return bool(flags.get("found_"+id, false))

static func owned(flags:Dictionary) -> Array:
	return OBJECTS.keys().filter(func(id): return has_item(flags,id))

static func links(flags:Dictionary) -> Array:
	return PAIRS.filter(func(pair): return has_item(flags,pair[0]) and has_item(flags,pair[1]))

static func entry(flags:Dictionary, id:String,reverse:=false) -> String:
	if reverse and TRACES.has(id):
		var trace:Array = TRACES[id]
		return trace[0]+"   ·   "+(trace[1] if flags.get("trace_"+id,false) else "There is a place for this here.")
	for pair in links(flags):
		if id in [pair[0],pair[1]]:
			return pair[2]+"   ·   "+pair[3]
	return ""
