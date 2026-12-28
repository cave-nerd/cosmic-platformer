extends RefCounted
# The names and stories of the relics, one per level, in sets of ten.

const SET = 10
const SETS = [
	{"one": "Ember", "many": "Embers", "color": Color(1.0, 0.85, 0.35),
		"about": "The Sowers lit one on each island they grew.",
		"reward": "Your suit turns to gold"},
	{"one": "Seed", "many": "Seeds", "color": Color(0.6, 0.95, 1.0),
		"about": "Dropped in the deep when the Sowers fled.",
		"reward": "Starlight follows you"},
	{"one": "Chime", "many": "Chimes", "color": Color(1.0, 0.62, 0.85),
		"about": "Each holds a line of the song they sang.",
		"reward": "Flowers open where you walk"},
]
const STORIES = [
	["Ana's Ember", "Ana lit the first one, so that whoever came next would know somebody had."],
	["Tolle's Ember", "Tolle built the bridge, and lit this in case it ever fell."],
	["Wren's Ember", "Wren kept watch from the tower and counted the islands every night."],
	["Dov's Ember", "Dov sang this hall out of the rock. It has been sinking ever since, very slowly."],
	["Ister's Ember", "Ister left a light for the watchman, who has never once sat down."],
	["Kesh's Ember", "Kesh bent light into locks, and kept back a little for this."],
	["The Quiet Ember", "There is no name on this one. Its keeper said they would not be going far."],
	["Pell's Ember", "Pell cut the islands loose to see where they would go. This one went with them."],
	["Sanna's Ember", "Sanna dropped it from the top to hear how deep the dark was. It is still warm."],
	["The Gardener's Ember", "Lit by the strongest of them, the evening before it was given a door to keep."],
	["Pitroot", "It grows downwards first. It likes to know what it is standing on."],
	["Breathvine", "It opens when the air rises and closes when it falls."],
	["Lampflower", "With one of these, nobody would have needed the lanterns."],
	["Stonemoss", "It can drink a boulder in a hundred years."],
	["Sentry Thistle", "Planted at gates. Quite friendly, once it knows you."],
	["Glassreed", "It bends light the way grass bends in the wind."],
	["Ferryman's Lily", "It folds itself into a boat. It carries one."],
	["Drowned Willow", "One was planted here after all. This is its child."],
	["Featherfern", "It weighs nothing. It was the only thing here that never fell."],
	["Hollowheart", "The tree that guardians were grown from. Something else found one first."],
	["The First Line", "We came with nothing but a tune"],
	["The Second Line", "and hummed it to the stone."],
	["The Third Line", "The stone put out a root, a leaf,"],
	["The Fourth Line", "and was no more alone."],
	["The Fifth Line", "We sang the rivers up the hill,"],
	["The Sixth Line", "we sang the islands wide,"],
	["The Seventh Line", "and when the dark came in to hear"],
	["The Eighth Line", "we sang it back outside."],
	["The Ninth Line", "If you have found this, hum along."],
	["The Last Line", "The garden knows the rest."],
]

static func set_of(level: int) -> int:
	return (level - 1) / SET

static func levels(number: int) -> Array:
	return range(number * SET + 1, number * SET + SET + 1)
