## Game data, mirrored from the web version (creature3d.js and env.js).
class_name Data

# ---------------------------------------------------------------- creatures
# file: model folder name. fit: how the model is measured (length, height for coiled Pip, forward for birds).
# scale: evens out how big each creature looks next to the others (GAME_SCALE on the web).
# clips: game role -> animation name in the model. rev: walk clip plays backwards (feet slid the wrong way).
const SPECIES := {
	"toonCobra": {"name": "Pip the Cobra", "blurb": "A friendly cartoon cobra with big eyes. Four skins to collect!", "fit": "height", "scale": 1.8, "rev": false,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "hood_up", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "jump": "jump", "extra": "tongue"},
		"skins": {"hazelnut": "Hazelnut", "sand": "Classic Sand", "emerald": "Emerald", "royal": "Royal"}, "stats": [6, 1, 6, 6, 4]},
	"toonChameleon": {"fp": 0.9, "name": "Cam the Chameleon", "blurb": "A friendly cartoon chameleon with a curly tail.", "fit": "length", "scale": 1.4, "rev": true,
		"clips": {"idle": "idle", "move": "walk", "attack": "strike", "react": "display", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "jump": "jump", "extra": "tongue"}, "stats": [2, 3, 3, 9, 4]},
	"toonFrog": {"fp": 0.75, "name": "Larry the Frog", "blurb": "A happy cartoon frog with a big croak.", "fit": "length", "scale": 0.8, "rev": true,
		"clips": {"idle": "idle", "move": "walk", "attack": "strike", "react": "croak", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "jump": "jump", "extra": "tongue"}, "stats": [5, 9, 2, 6, 2]},
	"bunny": {"fp": 0.8, "name": "Bolt the Bunny", "blurb": "Fast feet, big ears and a mighty foot thump.", "fit": "length", "scale": 0.72, "rev": true,
		"clips": {"idle": "idle", "move": "hop", "attack": "attack", "react": "thump", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "jump": "jump"},
		"skins": {"cloud": "Cloud", "maple": "Maple", "moon": "Moon"}, "stats": [5, 9, 2, 6, 2]},
	"gecko": {"fp": 1.1, "name": "Gus the Gecko", "blurb": "A happy cartoon gecko with sticky toes. Six skins to collect!", "fit": "length", "scale": 1.5, "rev": true,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "tail_swipe", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "dash": "dash"},
		"skins": {"tokay": "Tokay", "jade": "Jade", "lagoon": "Lagoon", "mango": "Mango", "leopard": "Leopard", "galaxy": "Galaxy"}, "stats": [6, 4, 6, 5, 4]},
	"axolotl": {"fp": 1.1, "name": "Ollie the Axolotl", "blurb": "Always smiling, with frilly gills and a swishy tail.", "fit": "length", "scale": 1.45, "rev": true,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "swim", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "jump": "jump", "extra": "gill_wiggle"},
		"skins": {"axlagoon": "Lagoon", "bubblegum": "Bubblegum", "nebula": "Nebula"}, "stats": [6, 4, 6, 5, 4]},
	"spike": {"fp": 1.1, "name": "Spike the Bearded Dragon", "blurb": "Puffs up his spiky beard when he means business.", "fit": "length", "scale": 1.5, "rev": true,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "beard_puff", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "dash": "dash", "extra": "head_bob"},
		"skins": {"sandy": "Sandy", "ember": "Ember"}, "stats": [4, 3, 5, 4, 7]},
	"fox": {"name": "Finn the Fox", "blurb": "Huge ears hear everything. Watch out for the sneaky pounce!", "fit": "length", "scale": 0.9, "rev": true,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "pounce", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "jump": "jump", "dash": "pounce"},
		"skins": {"sahara": "Sahara", "arctic": "Arctic", "foxmidnight": "Midnight"}, "stats": [6, 4, 6, 5, 4]},
	"jerry": {"fp": 0.85, "name": "Jerry the Tarantula", "blurb": "A fuzzy cartoon tarantula with big shiny eyes.", "fit": "length", "scale": 1.0, "rev": false,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "rear_up", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy"}, "stats": [5, 3, 5, 7, 6]},
	"snips": {"name": "Snips the Scorpion", "blurb": "Snappy pincers and a stinger tail. Cheeky but kind.", "fit": "length", "scale": 0.95, "rev": false,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "pinch", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy"}, "stats": [5, 3, 5, 7, 6]},
	"goat": {"fp": 0.9, "name": "Gruff the Goat", "blurb": "Curly horns, a fluffy fringe and a headbutt nobody forgets.", "fit": "length", "scale": 0.9, "rev": true,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "headbutt", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "jump": "climb_hop", "dash": "headbutt"},
		"skins": {"chestnut": "Chestnut", "charcoal": "Charcoal", "alpine": "Alpine"}, "stats": [4, 3, 5, 4, 7]},
	"panda": {"fp": 0.85, "name": "Bao the Panda", "blurb": "Calm, cuddly and surprisingly strong. Loves a bamboo snack.", "fit": "length", "scale": 0.85, "rev": true,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "roll", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "jump": "jump", "extra": "bamboo_munch", "dash": "roll"},
		"skins": {"pandajade": "Jade", "cinnamon": "Cinnamon", "midnight": "Midnight"}, "stats": [4, 3, 5, 4, 7]},
	"turtle": {"name": "Shellby the Turtle", "blurb": "A spiky shell, a grumpy face and a spin attack nobody can stop.", "fit": "length", "scale": 1.1, "rev": true,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "shell_hide", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "jump": "jump", "dash": "shell_spin"},
		"skins": {"shellforest": "Forest", "ocean": "Ocean", "volcanic": "Volcanic"}, "stats": [4, 1, 10, 6, 9]},
	"chomper": {"fp": 1.15, "name": "Chomper the Crocodile", "blurb": "A big friendly cartoon crocodile with a giant smile.", "fit": "length", "scale": 1.45, "rev": true,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "tail_swipe", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy"}, "stats": [4, 1, 10, 6, 9]},
	"rhino": {"name": "Rocco the Rhino", "blurb": "A stone guardian with glowing crystals. Nothing stops his charge!", "fit": "length", "scale": 1.15, "rev": true,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "stomp", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "jump": "jump", "dash": "charge"},
		"skins": {"emberstone": "Ember", "glacier": "Glacier", "obsidian": "Obsidian"}, "stats": [4, 1, 10, 6, 9]},
	"phoenix": {"name": "Blaze the Phoenix", "blurb": "Born from fire, with blazing wings and a burst of flame.", "fit": "forward", "scale": 1.25, "rev": true,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "fire_burst", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "jump": "jump"},
		"skins": {"solar": "Solar", "frost": "Frost", "eclipse": "Eclipse", "aureate": "Aureate (golden wings)"}, "alt": {"aureate": "phoenixAureate"}, "stats": [4, 3, 5, 4, 7]},
	"tigress": {"fp": 1.25, "name": "Celestial Tigress", "blurb": "Legendary! Queen of the Ice world, with stripes full of stars.", "fit": "length", "scale": 1.1, "rev": true, "legendary": true,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "roar", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "jump": "jump", "dash": "pounce"},
		"skins": {"moonlight": "Moonlight", "sunrise": "Sunrise", "tigmidnight": "Midnight"}, "stats": [6, 4, 6, 5, 4]},
	"gryff": {"name": "Gryff the Griffin", "blurb": "Legendary! Hatched from the golden egg. Half eagle, half lion.", "fit": "forward", "scale": 1.2, "rev": true, "legendary": true,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "divine_strike", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "victory", "extra": "wing_spread"}, "stats": [4, 3, 5, 4, 7]},
	"loki": {"name": "Loki", "blurb": "The Boston Terrier boss. You beat him, now he is on your team!", "fit": "length", "scale": 1.0, "rev": false,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "bark", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy"}, "stats": [4, 3, 5, 4, 7]},
	"mantis": {"name": "Mantis King", "blurb": "Legendary! The final boss himself, now on your team.", "fit": "length", "scale": 1.2, "rev": true, "legendary": true,
		"clips": {"idle": "idle", "move": "move", "attack": "attack", "react": "roar", "death": "death", "hurt": "hurt", "eat": "eat", "happy": "happy", "jump": "jump",
			"slash": "slash_combo", "leap": "leap_strike", "summon": "summon", "stagger": "stagger"},
		"skins": {"mantisjade": "Jade", "mantisorchid": "Orchid", "obsidianking": "Obsidian"}, "stats": [6, 4, 6, 5, 4]},
}

const ORDER := ["toonCobra", "toonChameleon", "toonFrog", "bunny", "gecko", "axolotl", "spike", "fox", "jerry", "snips", "goat", "panda", "turtle", "chomper", "rhino", "phoenix", "tigress", "gryff", "loki", "mantis"]
const STARTERS := ["toonCobra", "toonChameleon", "toonFrog"]

# how each creature is unlocked: [stat, value] (same goals as the web game)
const GOALS := {
	"toonCobra": ["runner", 300], "toonChameleon": ["world", 6], "toonFrog": ["hunt", 200], "mantis": ["mantisStage", 3], "tigress": ["iceboss", 1],
	"bunny": ["hunt", 250], "axolotl": ["world", 20], "fox": ["world", 28], "gecko": ["hunt", 150], "spike": ["runner", 1500], "jerry": ["world", 15],
	"snips": ["wins", 4], "phoenix": ["world", 45], "goat": ["runner", 1000], "panda": ["wins", 5], "turtle": ["world", 35], "rhino": ["world", 30],
	"gryff": ["hatched", 1], "chomper": ["world", 40], "loki": ["boss", 1],
}

const SKIN_GOALS := {"mantisorchid": ["mantisStage", 3], "obsidianking": ["mantisStage", 3], "sunrise": ["wins", 10], "tigmidnight": ["hunt", 600], "frost": ["hunt", 500],
	"eclipse": ["wins", 8], "aureate": ["world", 55], "arctic": ["runner", 900], "foxmidnight": ["wins", 5], "ocean": ["hunt", 450], "volcanic": ["wins", 7],
	"cinnamon": ["world", 18], "midnight": ["runner", 1200], "charcoal": ["wins", 4], "alpine": ["hunt", 400], "bubblegum": ["runner", 700], "nebula": ["world", 25],
	"glacier": ["hunt", 350], "obsidian": ["wins", 6], "maple": ["world", 12], "moon": ["wins", 3], "sand": ["runner", 600], "emerald": ["hunt", 300],
	"royal": ["wins", 5], "ember": ["world", 20], "jade": ["world", 8], "lagoon": ["hunt", 250], "mango": ["runner", 800], "leopard": ["wins", 3], "galaxy": ["world", 30]}

static func goal_text(sp: String) -> String:
	if not GOALS.has(sp):
		return ""
	var g: Array = GOALS[sp]
	match g[0]:
		"world": return "Reach level %d in Open World" % g[1]
		"hunt": return "Score %d in Bug Hunt" % g[1]
		"runner": return "Score %d in Endless Runner" % g[1]
		"wins": return "Win %d battles" % g[1]
		"boss": return "Beat Loki, the Forest boss"
		"iceboss": return "Beat the Celestial Tigress in the Ice world"
		"mantisStage": return "Beat the Angry Mantis King"
		"hatched": return "Hatch the golden egg"
	return ""

# ---------------------------------------------------------------- worlds
const WORLDS := [
	{"key": "forest", "name": "Forest", "boss": "loki", "boss_name": "Loki", "boss_title": "The Boston Terrier", "hp": 1.0, "spd": 1.0, "shout": "WOOF!",
		"desc": "Where it all began. Grow from a tiny hatchling to Forest King."},
	{"key": "safari", "name": "Safari", "boss": "rhino", "boss_name": "Rocco", "boss_title": "The Stone Guardian", "hp": 1.3, "spd": 1.05, "shout": "STOMP!",
		"desc": "Golden grass, twisted trees and a rhino made of stone."},
	{"key": "amazon", "name": "Amazon", "boss": "turtle", "boss_name": "Old Shellby", "boss_title": "The Ancient Shell", "hp": 1.6, "spd": 1.0, "shout": "SHELL SLAM!",
		"desc": "A deep green jungle with glowing mushrooms."},
	{"key": "desert", "name": "Desert", "boss": "phoenix", "boss_name": "Blaze", "boss_title": "Rising from the Sands", "hp": 1.9, "spd": 1.1, "shout": "FIRE BURST!",
		"desc": "Hot sand, stone spires and a bird of fire."},
	{"key": "ice", "name": "Ice", "boss": "tigress", "boss_name": "Celestial Tigress", "boss_title": "Queen of the Stars", "hp": 2.3, "spd": 1.15, "shout": "ROAR!",
		"desc": "A frozen land under the stars."},
]

const MAIN_STAGES := [
	{"key": "throne", "name": "Mantis Throne", "boss": "mantis", "boss_name": "Mantis King", "boss_title": "Ruler of All Bugs", "hp": 3.0, "spd": 1.15, "tempo": 1.0, "skin": "", "shout": "KNEEL!", "main": true, "stage": 1, "look": "throne"},
	{"key": "throne", "name": "Mantis Throne", "boss": "mantis", "boss_name": "Orchid Mantis King", "boss_title": "The King Returns", "hp": 3.8, "spd": 1.22, "tempo": 1.25, "skin": "mantisorchid", "shout": "BOW DOWN!", "main": true, "stage": 2, "look": "throne"},
	{"key": "throne", "name": "Mantis Throne", "boss": "mantis", "boss_name": "Angry Mantis King", "boss_title": "Fury of the Throne", "hp": 4.8, "spd": 1.3, "tempo": 1.5, "skin": "obsidianking", "shout": "KNEEL!!", "angry": true, "main": true, "stage": 3, "look": "throne"},
]

static func world(k: String) -> Dictionary:
	for w in WORLDS:
		if w.key == k:
			return w
	return WORLDS[0]

# what each world looks like: sky colours from the web game's presets, ground and sky pictures
const LOOKS := {
	"forest": {"ground": "res://assets/textures/forest_grass.png", "sky": "res://assets/textures/sky.png", "fog": Color("c9dccb"), "sun": Color("fff0d4"), "sun_e": 1.05, "amb": 0.55, "tint": Color(0.62, 0.72, 0.52)},
	"safari": {"ground": "res://assets/textures/safari_ground.webp", "sky": "res://assets/textures/safari_sky.webp", "fog": Color("f2b26a"), "sun": Color("ffd8a0"), "sun_e": 1.1, "amb": 0.6, "tint": Color(0.95, 0.9, 0.8)},
	"amazon": {"ground": "res://assets/textures/amazon_ground.webp", "sky": "res://assets/textures/amazon_sky.webp", "fog": Color("9adcc8"), "sun": Color("fff4d0"), "sun_e": 1.0, "amb": 0.58, "tint": Color(0.85, 0.92, 0.85)},
	"desert": {"ground": "res://assets/textures/desert_ground.webp", "sky": "res://assets/textures/desert_sky.webp", "fog": Color("e8d6a8"), "sun": Color("fff0d0"), "sun_e": 1.15, "amb": 0.6, "tint": Color(1, 0.97, 0.92)},
	"ice": {"ground": "res://assets/textures/ice_ground.webp", "sky": "res://assets/textures/ice_sky.webp", "fog": Color("8a7ad8"), "sun": Color("e0e8ff"), "sun_e": 0.95, "amb": 0.75, "tint": Color(0.95, 0.97, 1.0)},
	"throne": {"ground": "res://assets/textures/amazon_ground.webp", "sky": "res://assets/textures/amazon_sky.webp", "fog": Color("d9a98a"), "sun": Color("ffc890"), "sun_e": 1.1, "amb": 0.55, "tint": Color(0.8, 0.78, 0.72)},
}

# nature packs: name, count, min size, max size, blocks movement, sized by height, seen up to (m)
const PACKS := {
	"safari": [
		["acacia", 60, 9.0, 18.0, true, true, 0.0], ["windswept_acacia", 40, 8.0, 15.0, true, true, 0.0], ["baobab", 30, 10.0, 20.0, true, true, 0.0],
		["termite_mound", 40, 1.5, 5.0, true, true, 110.0], ["red_outcrop", 30, 2.0, 5.0, true, false, 120.0], ["red_boulder", 60, 1.4, 4.5, true, false, 120.0],
		["red_slab", 30, 1.2, 3.2, false, false, 70.0], ["dry_bush", 160, 0.8, 2.0, false, true, 60.0], ["short_grass", 700, 0.4, 0.9, false, true, 30.0],
		["tall_grass", 600, 0.6, 1.4, false, true, 40.0], ["wild_aloe", 120, 0.6, 1.4, false, true, 45.0], ["sun_daisies", 220, 0.4, 0.8, false, true, 32.0],
		["coral_flowers", 220, 0.4, 0.8, false, true, 32.0], ["dead_log", 34, 3.0, 6.0, false, false, 80.0], ["watering_hole_reeds", 60, 0.8, 1.8, false, true, 40.0],
	],
	"amazon": [
		["giant_jungle_tree", 70, 11.0, 24.0, true, true, 0.0], ["jungle_palm", 55, 9.0, 18.0, true, true, 0.0], ["banana_plant", 60, 2.5, 6.0, false, true, 80.0],
		["mossy_rock", 90, 1.2, 4.0, true, false, 110.0], ["mossy_slab", 40, 1.2, 3.2, false, false, 70.0], ["huge_leaves", 160, 0.9, 2.4, false, true, 60.0],
		["rainforest_fern", 520, 0.6, 1.5, false, true, 42.0], ["jungle_rosette", 260, 0.5, 1.2, false, true, 36.0], ["river_grass", 500, 0.4, 0.9, false, true, 30.0],
		["scarlet_bromeliad", 180, 0.4, 0.9, false, true, 32.0], ["purple_orchid", 180, 0.4, 0.9, false, true, 32.0], ["flowering_lily_pad", 40, 0.8, 1.6, false, false, 40.0],
		["giant_lily_pad", 30, 1.5, 3.0, false, false, 50.0], ["fallen_mossy_log", 34, 3.0, 6.0, false, false, 80.0], ["hanging_vines", 40, 2.0, 5.0, false, true, 70.0],
	],
	"desert": [
		["saguaro", 70, 4.0, 10.0, true, true, 0.0], ["sandstone_spire", 30, 6.0, 16.0, true, true, 0.0], ["sandstone_stack", 24, 5.0, 12.0, true, true, 0.0],
		["oasis_palm", 24, 8.0, 15.0, true, true, 0.0], ["sandstone_arch", 12, 8.0, 16.0, false, true, 0.0], ["wind_arch", 12, 8.0, 16.0, false, true, 0.0],
		["round_cactus", 120, 0.5, 1.4, true, true, 60.0], ["prickly_pear", 100, 0.8, 2.2, true, true, 70.0], ["agave", 140, 0.6, 1.5, false, true, 50.0],
		["skull_rock", 30, 1.5, 4.0, true, false, 110.0], ["desert_boulders", 70, 1.4, 4.5, true, false, 120.0], ["low_dune", 30, 6.0, 14.0, false, false, 150.0],
		["crescent_dune", 24, 6.0, 14.0, false, false, 150.0], ["dry_shrub", 260, 0.6, 1.6, false, true, 50.0], ["tumbleweed", 120, 0.6, 1.4, false, true, 45.0],
	],
	"ice": [
		["snowy_pine", 110, 10.0, 22.0, true, true, 0.0], ["frozen_tree", 60, 8.0, 16.0, true, true, 0.0], ["glowing_ice_crystal", 24, 3.0, 8.0, true, true, 0.0],
		["glowing_crystal_cluster", 70, 1.0, 3.0, false, true, 80.0], ["glowing_frost_shards", 200, 0.5, 1.4, false, true, 45.0], ["icicle_cluster", 50, 1.0, 2.5, false, true, 60.0],
		["snowman", 20, 1.4, 2.4, true, true, 90.0], ["snow_boulder", 80, 1.4, 4.5, true, false, 120.0], ["snow_rock_pile", 50, 1.2, 3.5, true, false, 110.0],
		["ice_chunk", 120, 0.6, 2.0, false, false, 60.0], ["snow_slab", 120, 0.8, 2.4, false, false, 60.0], ["ice_floes", 60, 1.5, 4.0, false, false, 80.0],
		["snow_drift", 40, 3.0, 8.0, false, false, 120.0], ["snow_mound", 160, 0.8, 2.4, false, false, 60.0], ["frozen_pond_tile", 20, 4.0, 9.0, false, false, 120.0],
	],
}
# giant things at the edge of each world
const EDGES := {
	"forest": [["tall_pine", 60.0, 110.0, true], ["round_oak", 55.0, 95.0, true], ["boulder", 18.0, 40.0, false], ["twisted_old_tree", 50.0, 90.0, true]],
	"safari": [["baobab", 55.0, 100.0, true], ["acacia", 50.0, 90.0, true], ["red_outcrop", 25.0, 50.0, false], ["windswept_acacia", 45.0, 85.0, true]],
	"amazon": [["giant_jungle_tree", 65.0, 115.0, true], ["jungle_palm", 50.0, 90.0, true], ["mossy_rock", 20.0, 40.0, false]],
	"desert": [["sandstone_spire", 60.0, 120.0, true], ["sandstone_stack", 45.0, 90.0, true], ["saguaro", 35.0, 60.0, true], ["desert_boulders", 20.0, 40.0, false]],
	"ice": [["snowy_pine", 60.0, 110.0, true], ["frozen_tree", 50.0, 90.0, true], ["snow_boulder", 20.0, 40.0, false], ["glowing_ice_crystal", 40.0, 80.0, true]],
}

# ---------------------------------------------------------------- skills (3 per creature, picked in the Lab)
# cd: seconds to recharge. dur: how long it lasts. short: label on the skill button.
const SKILLS := {
	"superjump": {"icon": "⤴️", "name": "Super Jump", "short": "LEAP", "cd": 4.0, "desc": "Leap over anything and land with a thump"},
	"tongue": {"icon": "👅", "name": "Sticky Tongue", "short": "TONGUE", "cd": 5.0, "desc": "Grab bugs and food from far away"},
	"camo": {"icon": "🫥", "name": "Camouflage", "short": "HIDE", "cd": 10.0, "dur": 4.0, "desc": "Turn invisible for a moment"},
	"venom": {"icon": "🟢", "name": "Venom Spit", "short": "SPIT", "cd": 2.5, "desc": "Shoot venom at enemies"},
	"tailwhip": {"icon": "🌀", "name": "Tail Whip", "short": "WHIP", "cd": 4.0, "desc": "Spin and smack everything around you"},
	"climb": {"icon": "🧗", "name": "Wall Climb", "short": "CLIMB", "cd": 10.0, "dur": 8.0, "desc": "Run straight through trees and rocks"},
	"fire": {"icon": "🔥", "name": "Fire Breath", "short": "FIRE", "cd": 6.0, "dur": 1.4, "desc": "Breathe a blast of fire"},
	"dash": {"icon": "💨", "name": "Speed Dash", "short": "DASH", "cd": 4.0, "dur": 0.9, "desc": "Zoom forward super fast"},
	"armour": {"icon": "🛡️", "name": "Armour Scales", "short": "ARMOUR", "cd": 12.0, "dur": 5.0, "desc": "Take much less damage for a while"},
	"glide": {"icon": "🪂", "name": "Glide", "short": "GLIDE", "cd": 8.0, "dur": 3.0, "desc": "Float through the air"},
	"nightvision": {"icon": "👁️", "name": "Night Vision", "short": "SLOW-MO", "cd": 12.0, "dur": 4.0, "desc": "Everything around you slows down"},
	"web": {"icon": "🕸️", "name": "Web Shot", "short": "WEB", "cd": 5.0, "desc": "Trap enemies in a sticky web"},
	"megabite": {"icon": "🦷", "name": "Mega Bite", "short": "MEGA", "cd": 5.0, "desc": "Chomp down with huge power"},
	"burrow": {"icon": "🕳️", "name": "Burrow", "short": "BURROW", "cd": 9.0, "dur": 2.2, "desc": "Dig underground, then pop up and knock enemies flying"},
	"groundpound": {"icon": "💥", "name": "Ground Pound", "short": "POUND", "cd": 6.0, "desc": "Smash the ground and stun everything around you"},
	"icebreath": {"icon": "❄️", "name": "Ice Breath", "short": "ICE", "cd": 7.0, "dur": 1.3, "desc": "Breathe icy wind that freezes enemies"},
	"sandtornado": {"icon": "🌪️", "name": "Sand Tornado", "short": "TORNADO", "cd": 8.0, "desc": "Send a spinning tornado that drags enemies along"},
	"shellspin": {"icon": "🐢", "name": "Shell Spin", "short": "SPIN", "cd": 9.0, "dur": 2.4, "desc": "Spin like a top: hit everything and shrug off damage"},
	"pounce": {"icon": "🐾", "name": "Pounce", "short": "POUNCE", "cd": 4.5, "desc": "Leap at the closest enemy and land a big hit"},
}
const SKILL_GOALS := {"pounce": ["world", 8], "groundpound": ["runner", 800], "burrow": ["hunt", 450], "shellspin": ["world", 32], "icebreath": ["wins", 6],
	"sandtornado": ["world", 42], "climb": ["world", 14], "camo": ["hunt", 350], "dash": ["runner", 500], "armour": ["wins", 1], "fire": ["world", 20],
	"glide": ["runner", 1000], "web": ["hunt", 700], "nightvision": ["wins", 4]}
const START_SKILLS := ["venom", "tailwhip", "megabite"]

# ---------------------------------------------------------------- patterns and extras (web Lab)
const PATTERNS := {"none": "Plain", "spots": "Spots", "speckles": "Speckles", "tiger": "Tiger stripes", "patches": "Patches"}
const PATTERN_GOALS := {"speckles": ["wins", 2], "tiger": ["world", 25], "patches": ["hunt", 400]}
const ADDONS := {"spikes": {"name": "Back spikes", "icon": "🦔"}, "horns": {"name": "Horns", "icon": "🦏"}, "crest": {"name": "Head crest", "icon": "👑"},
	"wings": {"name": "Dragon wings", "icon": "🪽"}, "glow": {"name": "Glow", "icon": "✨"}}
const ADDON_GOALS := {"spikes": ["world", 5], "horns": ["wins", 1], "crest": ["runner", 600], "wings": ["world", 35], "glow": ["runner", 2000]}

# ---------------------------------------------------------------- artifacts and chests
const RARITY := {
	"common": {"name": "Common", "color": Color("5fd35f"), "dust": 5, "cost": 30},
	"rare": {"name": "Rare", "color": Color("4aa8ff"), "dust": 10, "cost": 60},
	"epic": {"name": "Epic", "color": Color("b06cff"), "dust": 20, "cost": 120},
	"legendary": {"name": "Legendary", "color": Color("ffc83a"), "dust": 40, "cost": 250},
	"mythic": {"name": "Mythic", "color": Color("ff4fa0"), "dust": 80, "cost": 9999},
}
const ARTIFACTS := {
	"lucky_clover": {"name": "Lucky Clover", "rarity": "common"},
	"swift_feather": {"name": "Swift Feather", "rarity": "common"},
	"shell_charm": {"name": "Shell Charm", "rarity": "common"},
	"bug_magnet": {"name": "Bug Magnet", "rarity": "rare", "desc": "Bugs and XP orbs drift towards you"},
	"sand_hourglass": {"name": "Sand Hourglass", "rarity": "rare"},
	"thunder_fang": {"name": "Thunder Fang", "rarity": "rare"},
	"jungle_vine": {"name": "Jungle Vine", "rarity": "rare"},
	"frost_crystal": {"name": "Frost Crystal", "rarity": "epic", "desc": "Your bites freeze enemies for a moment"},
	"shadow_cloak": {"name": "Shadow Cloak", "rarity": "epic", "desc": "Bigger creatures notice you much later"},
	"rhino_horn": {"name": "Rhino Horn", "rarity": "epic"},
	"sun_stone": {"name": "Sun Stone", "rarity": "epic", "desc": "Every few seconds a burst of sunlight burns enemies around you"},
	"frost_fang": {"name": "Frost Fang", "rarity": "epic", "desc": "Bites do 20% more damage and freeze enemies for longer"},
	"phoenix_ember": {"name": "Phoenix Ember", "rarity": "legendary", "desc": "Once per game, come back to life"},
	"lokis_collar": {"name": "Loki's Collar", "rarity": "legendary", "desc": "A big bark knocks nearby enemies away every few seconds", "goal": ["boss", 1, "Beat Loki in Open World"]},
	"thorn_crown": {"name": "Thorns Aura", "rarity": "legendary", "desc": "Golden thorns hurt any creature that comes close", "goal": ["wins", 8, "Win 8 battles"]},
	"ancient_shell": {"name": "Ancient Shell", "rarity": "legendary", "goal": ["world:amazon", 1, "Beat Old Shellby in the Amazon"]},
	"phoenix_feather": {"name": "Phoenix Feather", "rarity": "legendary", "goal": ["world:desert", 1, "Beat Blaze in the Desert"]},
	"celestial_claw": {"name": "Celestial Claw", "rarity": "legendary", "goal": ["world:ice", 1, "Beat the Celestial Tigress"]},
	"mantis_crown": {"name": "Mantis Crown", "rarity": "mythic", "goal": ["mantisStage", 1, "Beat the Mantis King"]},
}
const ART_ORDER := ["lucky_clover", "swift_feather", "shell_charm", "bug_magnet", "sand_hourglass", "thunder_fang", "jungle_vine", "frost_crystal", "shadow_cloak",
	"rhino_horn", "sun_stone", "frost_fang", "phoenix_ember", "lokis_collar", "thorn_crown", "ancient_shell", "phoenix_feather", "celestial_claw", "mantis_crown"]
const BOSS_ART := {"forest": "lokis_collar", "amazon": "ancient_shell", "desert": "phoenix_feather", "ice": "celestial_claw"}
const ART_LEVELS := [1, 6, 16, 31, 51]
const DROPS := {"common": [["common", 85], ["rare", 15]], "rare": [["common", 30], ["rare", 60], ["epic", 10]],
	"epic": [["rare", 40], ["epic", 60]], "legendary": [["epic", 60], ["legendary", 40]]}

## What an artifact does at a level (the numbers grow 20% per level, defence 10%).
static func art_desc(k: String, lv: int, mantis_stage := 1) -> String:
	lv = maxi(1, lv)
	var K := 1.0 + (lv - 1) * 0.2
	var Kd := 1.0 + (lv - 1) * 0.1
	match k:
		"mantis_crown":
			var b := (clampi(mantis_stage, 1, 3) - 1) * 5
			return "Faster, stronger and tougher: +%d%% speed, +%d%% damage, %d%% less damage taken" % [15 + b, 25 + b, 25 + b]
		"lucky_clover": return "+%d%% growth from every meal in Open World" % roundi(20 * K)
		"swift_feather": return "+%d%% speed" % roundi(10 * K)
		"shell_charm": return "Take %d%% less damage" % roundi(20 * Kd)
		"sand_hourglass": return "Skills recharge %d%% faster" % roundi(25 * K)
		"thunder_fang": return "Bites and attacks do %d%% more damage" % roundi(25 * K)
		"rhino_horn": return "Bites hit %d%% harder and knock enemies back" % roundi(15 * K)
		"ancient_shell": return "Take %d%% less damage and never get knocked back" % roundi(40 * Kd)
		"phoenix_feather": return "Skills recharge %d%% faster. When your health gets low, burst into flames" % roundi(40 * Kd)
		"celestial_claw": return "Every 5th bite is a star strike: %sx damage and a stun" % str(snappedf(3 * Kd, 0.1))
		"jungle_vine": return "Heal %.1f%% of your health every second" % (1.2 * K)
	var d: String = ARTIFACTS[k].get("desc", "")
	return d + (" (Level %d: %d%% stronger)" % [lv, roundi((K - 1) * 100)] if lv > 1 else "")

static func goal_line(g: Array) -> String:
	match g[0]:
		"world": return "Reach level %d in Open World" % g[1]
		"hunt": return "Score %d in Bug Hunt" % g[1]
		"runner": return "Score %d in Endless Runner" % g[1]
		"wins": return "Win %d battles" % g[1]
	return ""

# ---------------------------------------------------------------- Open World prey ladder
# You start with flies; each power orb adds the next, bigger kind. band = size range compared to you.
const TIERS := [
	{"key": "fly", "name": "Flies", "band": [0.12, 0.55]},
	{"key": "hopper", "name": "Grasshoppers", "band": [0.3, 1.05]},
	{"key": "beetle", "name": "Beetles", "band": [0.45, 1.45]},
	{"key": "spider", "name": "Spiders and Scorpions", "band": [0.6, 1.9], "species": ["jerry", "snips"]},
	{"key": "frog", "name": "Frogs", "band": [0.7, 2.2], "species": ["toonFrog", "bunny"]},
	{"key": "lizard", "name": "Lizards", "band": [0.85, 2.6], "species": ["toonChameleon", "gecko", "spike", "axolotl"]},
	{"key": "snake", "name": "Snakes", "band": [1.0, 3.0], "species": ["toonCobra", "fox"]},
	{"key": "giant", "name": "Crocodiles", "band": [1.3, 3.4], "species": ["chomper", "rhino", "goat", "panda", "turtle", "phoenix"]},
]
# the level (as shown on screen) where each next power orb appears
const ORB_LEVELS := [3, 8, 14, 21, 29, 38, 48]

# ---------------------------------------------------------------- celestial feathers and the golden egg (Gryff)
const FEATHERS := {
	"forest": {"name": "Forest Feather", "goal": "Beat Loki in Open World"},
	"wind": {"name": "Wind Feather", "goal": "Score 3,000 in Endless Runner"},
	"hunter": {"name": "Hunter Feather", "goal": "Score 400 in Bug Hunt"},
	"champion": {"name": "Champion Feather", "goal": "Win 2 battles in a row"},
	"collector": {"name": "Collector Feather", "goal": "Unlock 5 creatures"},
}
const EGG_GAMES := 3
