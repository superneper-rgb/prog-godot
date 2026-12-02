class_name SwRegions
extends Node3D
## The swamp past the old one (levels/swamp/swamp_level.gd, 2026-11-29: the user wanted it the size of Ratchet & Clank 2's Tabora, crystal fields guarded all over it).
## Five regions round the old swamp, each a crystal field with its own landmark, built in code here:
##   THE ANTLER FLATS (east)        a mud plain where something enormous sheds its antlers: they lie half sunk, beams you walk up to the deposits on their palms
##   THE PUFFBALL BARRENS (west)    giant puffballs on dry hummocks: land on one and it throws you up in a cough of spores; the deposits sit up where only that reaches
##   THE DROWNED GIANT (north-west) the bones of something colossal lying in a lake: a leg bone is the ramp, its spine a road, its ribs a cage, a deposit glows in its eye
##   THE DEEP MERE (north)          a big black water with an island in the middle, the Heart, the swamp's biggest deposit: giant lily pads float out to it and sink under your weight
##   THE CHORUS (north-east)        a stand of giant hollow reeds that hum when the air moves over them; fallen ones bridge the channels and lean on the broken stumps
## The ground under them is sw_ground.gd's lists; where the trees thin out is THIN (sw_flora.gd reads it). Their deposits (ORES) and fights (SITES, the same
## format as sw_fights.gd's) join the level's own lists. Every landmark is one line in a list below.

## where the woods open up: x, z, radius, how thick they still are there (1 = the old swamp's)
const THIN := [
	[195.0, -15.0, 112.0, 0.12],      # the Antler Flats: open mud, a long way to see
	[-190.0, -35.0, 92.0, 0.35],      # the Puffball Barrens: the puffballs are the forest
	[-185.0, 286.0, 78.0, 0.2],       # the Drowned Giant's lake
	[15.0, 318.0, 98.0, 0.15],        # the Deep Mere
	[195.0, 292.0, 98.0, 0.08],       # the Chorus: the giant reeds stand in for the trees
]

const BONE_LO := 0x8f8c7c
const BONE_HI := 0xd9d5c2

# ---- THE ANTLER FLATS --------------------------------------------------------------------------------------------------------------------------------------------------------
## each antler: where its burr lies (the end it grew from), where its palm is, the deposit on the palm
const ANTLERS := [[158.0, -62.0, 181.0, -41.0, "ant_1"], [228.0, 24.0, 206.0, 3.0, "ant_2"], [182.0, 56.0, 204.0, 36.0, "ant_3"]]
const PALM_H := 9.0                # the palm's middle over the ground at the burr

# ---- THE PUFFBALL BARRENS ----------------------------------------------------------------------------------------------------------------------------------------------------
## x, z, radius: a puffball's top throws you up (BOUNCE + BOUNCE_R x radius m/s), a cough of spores and a squash
const PUFFS := [
	[-151.0, -24.0, 2.2],                                                     # the first: by the boulder at the barrens' door (bounce up onto it)
	[-205.0, -9.0, 2.4],                                                      # the Stack's foot: up to its first shelf
	[-174.0, -10.0, 1.8], [-186.0, -26.0, 3.0], [-168.0, -52.0, 2.6], [-196.0, -46.0, 1.6], [-222.0, -36.0, 3.4], [-230.0, -4.0, 2.0],
	[-214.0, 14.0, 2.8], [-240.0, -70.0, 1.8], [-208.0, -88.0, 3.2], [-226.0, -98.0, 2.0], [-150.0, -84.0, 2.4], [-140.0, -48.0, 1.6],
	[-160.0, 8.0, 3.0], [-188.0, 10.0, 1.6], [-262.0, -24.0, 2.6], [-256.0, 6.0, 1.8], [-246.0, -46.0, 2.6],
]
## the puffballs in a ring round the deposit in the middle of the barrens (you bounce over them, or find the gap)
const PUFF_RING := Vector3(-180.0, -70.0, 9.0)
## the Stack: a dead stump with bracket fungus shelves up its side, x, z, radius, height; shelves: height, angle round it (radians from +z), a little puffball on it or not
const STACK := [-205.0, -20.0, 3.2, 14.5]
const SHELVES := [[5.0, 0.0, 1.2], [9.6, 1.4, 1.3]]
## boulders with a deposit on top: x, z, radius, height
const BOULDERS := [[-158.0, -31.0, 3.0, 5.4, "rock_a"], [-250.0, -52.0, 3.4, 6.0, "rock_b"]]
const BOUNCE := 14.5
const BOUNCE_R := 2.2

# ---- THE DROWNED GIANT -------------------------------------------------------------------------------------------------------------------------------------------------------
const GIANT_HEAD := Vector2(-214.0, 252.0)
const GIANT_TAIL := Vector2(-146.0, 330.0)
const VERTEBRAE := 19
const SPINE_HI := 5.8              # the neck's height; the spine sags to the tail

# ---- THE DEEP MERE -----------------------------------------------------------------------------------------------------------------------------------------------------------
const HEART := Vector2(15.0, 318.0)
## the lily pad crossings: from, to, how many pads
const PAD_RUNS := [[Vector2(22.0, 242.0), Vector2(16.0, 302.0), 10], [Vector2(74.0, 286.0), Vector2(30.0, 314.0), 8]]
const PAD_SINK := 0.38             # m/s under your weight
const PAD_DEEP := -0.75            # it goes no further down than this
const PAD_RISE := 0.6

# ---- THE CHORUS --------------------------------------------------------------------------------------------------------------------------------------------------------------
const CHORUS := Vector2(195.0, 292.0)
const CHORUS_R := 72.0
## broken stumps: x, z, radius, height, the deposit on top
const STUMPS := [[205.0, 300.0, 2.8, 11.0, "reed_top"], [234.0, 354.0, 2.4, 7.5, "reed_far"]]
## fallen reeds: from (x, z, y), to (x, z, y), radius: bridges over the channels and ramps up onto the stumps
const FALLEN := [
	[200.0, 238.0, -0.6, 232.0, 262.0, -0.2, 1.6],       # over the south channel
	[150.0, 312.0, -0.5, 184.0, 334.0, -0.4, 1.7],       # over the west channel
	[184.0, 320.0, -1.0, 205.0, 300.0, 10.6, 1.5],       # up onto the big stump
	[220.0, 374.0, -1.0, 234.0, 354.0, 7.1, 1.3],        # up onto the far one
]

## the deposits these regions add (swamp_level.gd's ORES): id, x, y (-99: the floor; -98: on a landmark, its height filled in by build()), z, crystals
const ORES := [
	["ant_1", 181.0, -98.0, -41.0, 4], ["ant_2", 206.0, -98.0, 3.0, 4], ["ant_3", 204.0, -98.0, 36.0, 4],
	["flats_a", 175.0, -99.0, -20.0, 2], ["flats_b", 242.0, -99.0, -30.0, 2],
	["rock_a", -158.0, -98.0, -31.0, 2], ["rock_b", -250.0, -98.0, -52.0, 2], ["stack_top", -205.0, -98.0, -20.0, 5], ["puff_ring", -180.0, -99.0, -70.0, 3],
	["giant_eye", -214.0, -98.0, 252.0, 5], ["giant_chest", -185.0, -99.0, 284.0, 3], ["giant_tail", -144.0, -99.0, 338.0, 2],
	["heart", 15.0, -99.0, 318.0, 6], ["mere_w", -48.0, -99.0, 352.0, 2], ["mere_e", 82.0, -99.0, 280.0, 2],
	["reed_top", 205.0, -98.0, 300.0, 4], ["reed_far", 234.0, -98.0, 354.0, 3], ["reed_root", 176.0, -99.0, 262.0, 3],
	["lone_e2", 122.0, -99.0, 122.0, 2], ["lone_w2", -118.0, -99.0, 112.0, 2], ["lone_sw", -104.0, -99.0, -98.0, 2], ["lone_se", 112.0, -99.0, -100.0, 2],
	["lone_fw", -262.0, -99.0, 152.0, 2], ["lone_fe", 262.0, -99.0, 150.0, 2], ["lone_nw", -92.0, -99.0, 420.0, 2], ["lone_ne", 112.0, -99.0, 428.0, 2],
]
## clearings nothing tall grows in (x, z, radius)
const CLEARINGS: Array[Vector3] = [
	Vector3(181.0, -41.0, 8.0), Vector3(206.0, 3.0, 8.0), Vector3(204.0, 36.0, 8.0), Vector3(170.0, -52.0, 6.0), Vector3(217.0, 14.0, 6.0), Vector3(193.0, 46.0, 6.0),
	Vector3(175.0, -20.0, 6.0), Vector3(242.0, -30.0, 6.0), Vector3(226.0, -66.0, 12.0),
	Vector3(-158.0, -31.0, 6.0), Vector3(-250.0, -52.0, 6.0), Vector3(-205.0, -20.0, 9.0), Vector3(-180.0, -70.0, 12.0), Vector3(-238.0, 34.0, 12.0),
	Vector3(-188.0, 250.0, 7.0), Vector3(-144.0, 338.0, 5.0),
	Vector3(15.0, 318.0, 14.0), Vector3(-48.0, 352.0, 5.0), Vector3(82.0, 280.0, 5.0), Vector3(22.0, 240.0, 5.0),
	Vector3(205.0, 300.0, 14.0), Vector3(234.0, 354.0, 12.0), Vector3(176.0, 262.0, 14.0), Vector3(240.0, 398.0, 12.0),
	Vector3(122.0, 122.0, 5.0), Vector3(-118.0, 112.0, 5.0), Vector3(-104.0, -98.0, 5.0), Vector3(112.0, -100.0, 5.0),
	Vector3(-262.0, 152.0, 5.0), Vector3(262.0, 150.0, 5.0), Vector3(-92.0, 420.0, 5.0), Vector3(112.0, 428.0, 5.0),
]
## where people will be (the level's lights go to the glows nearest these)
const POIS: Array[Vector2] = [Vector2(181.0, -41.0), Vector2(206.0, 3.0), Vector2(204.0, 36.0), Vector2(-158.0, -31.0), Vector2(-205.0, -20.0), Vector2(-180.0, -70.0),
	Vector2(-200.0, 262.0), Vector2(-185.0, 284.0), Vector2(15.0, 318.0), Vector2(205.0, 300.0), Vector2(176.0, 262.0)]

## THE FIGHTS (sw_fights.gd's format and loop: the first squad stands guard, the rest come up out of the water or down out of the canopy). The Tabora balance holds:
## the Snapstilts are the packs (bigger and more open out on the Flats), the Whirligigs fly with them (and nest where it is high: the antlers' palms, the Stack, the giant's skull,
## the reeds), a Crystal-back has a lair in three regions (sw_ground.gd LAIRS; until 2026-11-30 the Dervish's rings), the Blisterbloats drift among the puffballs.
const SITES := [
	# ---- the Antler Flats: the open-ground packs ----
	{"id": "antler_1", "at": Vector2(181.0, -41.0), "r": 22.0, "ores": ["ant_1"], "squads": [
		{"after": 0.0, "units": [["whirligig", 178.0, -38.0], ["whirligig", 186.0, -45.0], ["snapstilt", 170.0, -60.0], ["snapstilt", 190.0, -30.0], ["snapstilt", 172.0, -30.0]]},
		{"left": 2, "units": [["snapstilt", 162.0, -40.0], ["snapstilt", 194.0, -52.0], ["whirligig", 181.0, -56.0]]},
		{"left": 1, "units": [["snapstilt", 176.0, -62.0], ["snapstilt", 198.0, -36.0], ["snapstilt", 160.0, -46.0], ["whirligig", 175.0, -28.0]]}]},
	{"id": "antler_2", "at": Vector2(206.0, 3.0), "r": 22.0, "ores": ["ant_2"], "squads": [
		{"after": 0.0, "units": [["whirligig", 204.0, 6.0], ["whirligig", 210.0, -2.0], ["snapstilt", 194.0, 12.0], ["snapstilt", 224.0, 2.0], ["snapstilt", 198.0, -10.0], ["snapstilt", 216.0, -8.0]]},
		{"left": 2, "units": [["whirligig", 222.0, 14.0], ["whirligig", 190.0, 0.0], ["snapstilt", 206.0, 20.0]]},
		{"left": 1, "units": [["snapstilt", 194.0, -14.0], ["snapstilt", 224.0, 2.0], ["snapstilt", 210.0, 22.0], ["snapstilt", 190.0, 10.0], ["whirligig", 206.0, -12.0]]}]},
	{"id": "antler_3", "at": Vector2(204.0, 36.0), "r": 20.0, "ores": ["ant_3"], "squads": [
		{"after": 0.0, "units": [["whirligig", 204.0, 38.0], ["snapstilt", 190.0, 30.0], ["snapstilt", 216.0, 28.0], ["snapstilt", 194.0, 26.0]]},
		{"left": 1, "units": [["whirligig", 190.0, 40.0], ["whirligig", 218.0, 44.0], ["snapstilt", 206.0, 50.0], ["snapstilt", 214.0, 20.0]]}]},
	{"id": "flats_a", "at": Vector2(175.0, -20.0), "r": 16.0, "ores": ["flats_a"], "squads": [      # (a wide pack in the open: kite them)
		{"after": 0.0, "units": [["snapstilt", 166.0, -12.0], ["snapstilt", 184.0, -28.0], ["snapstilt", 168.0, -30.0], ["snapstilt", 186.0, -12.0], ["snapstilt", 176.0, -6.0]]},
		{"left": 2, "units": [["whirligig", 175.0, -34.0], ["whirligig", 160.0, -20.0]]}]},
	{"id": "flats_b", "at": Vector2(242.0, -30.0), "r": 16.0, "ores": ["flats_b"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 234.0, -22.0], ["snapstilt", 238.0, -46.0], ["snapstilt", 236.0, -40.0], ["whirligig", 248.0, -22.0]]},
		{"left": 1, "units": [["snapstilt", 252.0, -26.0], ["snapstilt", 230.0, -30.0], ["whirligig", 242.0, -44.0]]}]},
	{"id": "lair_f", "at": Vector2(226.0, -66.0), "r": 19.0, "pool": 11.0, "ores": ["lair_f_1", "lair_f_2", "lair_f_3"], "squads": [      # the Antler Flats
		{"after": 0.0, "units": [["crystalback", 226.0, -66.0]]},
		{"after": 9.0, "units": [["snapstilt", 229.3, -49.8], ["snapstilt", 238.4, -76.9], ["whirligig", 210.4, -71.2]]},
		{"boss_below": 0.5, "units": [["whirligig", 241.4, -60.0], ["snapstilt", 210.6, -72.0]]}]},
	# ---- the Puffball Barrens: the bloats drift, the fliers hold the high places ----
	{"id": "rock_a", "at": Vector2(-158.0, -31.0), "r": 16.0, "ores": ["rock_a"], "squads": [
		{"after": 0.0, "units": [["spore", -150.0, -36.0], ["spore", -164.0, -24.0], ["spore", -166.0, -38.0], ["snapstilt", -148.0, -22.0], ["snapstilt", -168.0, -30.0]]},
		{"left": 2, "units": [["whirligig", -158.0, -44.0], ["snapstilt", -146.0, -40.0]]}]},
	{"id": "stack", "at": Vector2(-205.0, -20.0), "r": 22.0, "ores": ["stack_top"], "squads": [
		{"after": 0.0, "units": [["whirligig", -205.0, -26.0], ["whirligig", -198.0, -16.0], ["whirligig", -211.0, -13.0], ["snapstilt", -194.0, -30.0], ["snapstilt", -216.0, -28.0], ["snapstilt", -200.0, -4.0]]},
		{"left": 2, "units": [["whirligig", -212.0, -26.0], ["whirligig", -197.0, -12.0], ["snapstilt", -218.0, -12.0]]},
		{"left": 1, "units": [["whirligig", -205.0, -32.0], ["whirligig", -214.0, -16.0], ["spore", -196.0, -24.0], ["spore", -212.0, -8.0]]}]},
	{"id": "puff_ring", "at": Vector2(-180.0, -70.0), "r": 16.0, "ores": ["puff_ring"], "squads": [
		{"after": 0.0, "units": [["spore", -176.0, -66.0], ["spore", -186.0, -74.0], ["spore", -174.0, -76.0], ["spore", -184.0, -62.0], ["snapstilt", -170.0, -80.0], ["snapstilt", -192.0, -64.0], ["snapstilt", -178.0, -58.0]]},
		{"left": 2, "units": [["snapstilt", -166.0, -70.0], ["snapstilt", -194.0, -78.0], ["snapstilt", -180.0, -84.0], ["whirligig", -180.0, -56.0]]}]},
	{"id": "rock_b", "at": Vector2(-250.0, -52.0), "r": 16.0, "ores": ["rock_b"], "squads": [
		{"after": 0.0, "units": [["snapstilt", -242.0, -44.0], ["snapstilt", -258.0, -60.0], ["snapstilt", -240.0, -62.0], ["whirligig", -252.0, -40.0]]},
		{"left": 1, "units": [["spore", -246.0, -56.0], ["spore", -256.0, -46.0], ["whirligig", -262.0, -54.0]]}]},
	{"id": "lair_b", "at": Vector2(-238.0, 34.0), "r": 18.0, "pool": 10.5, "ores": ["lair_b_1", "lair_b_2", "lair_b_3"], "squads": [      # the Puffball Barrens
		{"after": 0.0, "units": [["crystalback", -238.0, 34.0]]},
		{"after": 9.0, "units": [["spore", -222.1, 31.9], ["spore", -247.7, 21.3], ["snapstilt", -244.1, 48.8]]},
		{"boss_below": 0.5, "units": [["whirligig", -231.2, 19.5]]}]},
	# ---- the Drowned Giant: fliers nest in the skull and the ribs; stilts come up out of the lake round the bars ----
	{"id": "giant_head", "at": Vector2(-210.0, 254.0), "r": 22.0, "ores": ["giant_eye"], "squads": [
		{"after": 0.0, "units": [["whirligig", -214.0, 252.0], ["whirligig", -208.0, 258.0], ["whirligig", -218.0, 246.0], ["snapstilt", -190.0, 246.0], ["snapstilt", -204.0, 240.0], ["snapstilt", -224.0, 238.0]]},
		{"left": 2, "units": [["whirligig", -200.0, 262.0], ["whirligig", -222.0, 260.0], ["snapstilt", -200.0, 232.0], ["snapstilt", -230.0, 244.0]]},
		{"left": 1, "units": [["whirligig", -212.0, 266.0], ["whirligig", -206.0, 244.0], ["snapstilt", -186.0, 252.0], ["snapstilt", -216.0, 236.0]]}]},
	{"id": "giant_chest", "at": Vector2(-185.0, 284.0), "r": 15.0, "ores": ["giant_chest"], "squads": [
		{"after": 0.0, "units": [["snapstilt", -188.0, 281.0], ["snapstilt", -182.0, 288.0], ["whirligig", -180.0, 280.0], ["whirligig", -190.0, 290.0]]},
		{"left": 1, "units": [["snapstilt", -189.0, 284.0], ["snapstilt", -181.0, 284.0], ["snapstilt", -185.0, 280.0]]}]},
	{"id": "giant_tail", "at": Vector2(-144.0, 338.0), "r": 13.0, "ores": ["giant_tail"], "squads": [
		{"after": 0.0, "units": [["snapstilt", -138.0, 344.0], ["snapstilt", -152.0, 340.0], ["whirligig", -144.0, 330.0]]}]},
	# ---- the Deep Mere: the Heart is the swamp's biggest fight, the stilts coming up out of the mere all round the island ----
	{"id": "heart", "at": Vector2(15.0, 318.0), "r": 15.0, "ores": ["heart"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 9.0, 312.0], ["snapstilt", 22.0, 322.0], ["snapstilt", 11.0, 326.0], ["snapstilt", 21.0, 310.0], ["whirligig", 12.0, 318.0], ["whirligig", 19.0, 318.0]]},
		{"left": 2, "units": [["snapstilt", 4.0, 318.0], ["snapstilt", 26.0, 318.0], ["snapstilt", 15.0, 329.0], ["snapstilt", 15.0, 307.0], ["whirligig", 6.0, 326.0], ["whirligig", 24.0, 310.0]]},
		{"left": 2, "units": [["snapstilt", 7.0, 310.0], ["snapstilt", 23.0, 327.0], ["snapstilt", 7.0, 327.0], ["whirligig", 15.0, 330.0], ["whirligig", 15.0, 306.0]]}]},
	{"id": "mere_w", "at": Vector2(-48.0, 352.0), "r": 12.0, "ores": ["mere_w"], "squads": [
		{"after": 0.0, "units": [["snapstilt", -44.0, 356.0], ["snapstilt", -52.0, 348.0], ["whirligig", -48.0, 360.0]]}]},
	{"id": "mere_e", "at": Vector2(82.0, 280.0), "r": 12.0, "ores": ["mere_e"], "squads": [
		{"after": 0.0, "units": [["whirligig", 78.0, 284.0], ["whirligig", 86.0, 276.0], ["snapstilt", 84.0, 286.0]]}]},
	# ---- the Chorus: the Whirligigs' nest, a fight up and down the reeds ----
	{"id": "reed_top", "at": Vector2(205.0, 300.0), "r": 20.0, "ores": ["reed_top"], "squads": [
		{"after": 0.0, "units": [["whirligig", 200.0, 296.0], ["whirligig", 210.0, 304.0], ["whirligig", 202.0, 306.0], ["whirligig", 210.0, 294.0], ["snapstilt", 196.0, 292.0], ["snapstilt", 214.0, 310.0]]},
		{"left": 2, "units": [["whirligig", 192.0, 304.0], ["whirligig", 218.0, 296.0], ["whirligig", 205.0, 312.0]]},
		{"left": 1, "units": [["whirligig", 198.0, 288.0], ["whirligig", 214.0, 314.0], ["snapstilt", 190.0, 298.0], ["snapstilt", 220.0, 302.0]]}]},
	{"id": "reed_root", "at": Vector2(176.0, 262.0), "r": 16.0, "ores": ["reed_root"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 168.0, 256.0], ["snapstilt", 184.0, 268.0], ["snapstilt", 170.0, 270.0], ["snapstilt", 184.0, 254.0], ["whirligig", 176.0, 274.0]]},
		{"left": 1, "units": [["snapstilt", 164.0, 264.0], ["snapstilt", 188.0, 262.0], ["snapstilt", 176.0, 250.0], ["whirligig", 166.0, 252.0]]}]},
	{"id": "reed_far", "at": Vector2(234.0, 354.0), "r": 16.0, "ores": ["reed_far"], "squads": [
		{"after": 0.0, "units": [["whirligig", 230.0, 350.0], ["whirligig", 238.0, 358.0], ["snapstilt", 226.0, 362.0], ["snapstilt", 242.0, 346.0]]},
		{"left": 1, "units": [["whirligig", 222.0, 352.0], ["whirligig", 244.0, 360.0]]}]},
	{"id": "lair_c", "at": Vector2(240.0, 398.0), "r": 19.0, "pool": 11.0, "ores": ["lair_c_1", "lair_c_2", "lair_c_3"], "squads": [      # the Chorus
		{"after": 0.0, "units": [["crystalback", 240.0, 398.0]]},
		{"after": 9.0, "units": [["whirligig", 235.8, 382.0], ["snapstilt", 244.2, 414.0]]},
		{"boss_below": 0.5, "units": [["whirligig", 224.3, 392.9], ["snapstilt", 255.7, 403.1]]}]},
	# ---- the lone hummocks in between ----
	{"id": "lone_e2", "at": Vector2(122.0, 122.0), "r": 12.0, "ores": ["lone_e2"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 116.0, 128.0], ["snapstilt", 128.0, 116.0], ["whirligig", 122.0, 132.0]]}]},
	{"id": "lone_w2", "at": Vector2(-118.0, 112.0), "r": 12.0, "ores": ["lone_w2"], "squads": [
		{"after": 0.0, "units": [["snapstilt", -112.0, 118.0], ["snapstilt", -124.0, 106.0], ["snapstilt", -110.0, 104.0]]},
		{"left": 1, "units": [["whirligig", -118.0, 124.0]]}]},
	{"id": "lone_sw", "at": Vector2(-104.0, -98.0), "r": 12.0, "ores": ["lone_sw"], "squads": [
		{"after": 0.0, "units": [["snapstilt", -98.0, -92.0], ["snapstilt", -110.0, -104.0], ["whirligig", -104.0, -86.0]]}]},
	{"id": "lone_se", "at": Vector2(112.0, -100.0), "r": 12.0, "ores": ["lone_se"], "squads": [
		{"after": 0.0, "units": [["whirligig", 106.0, -94.0], ["whirligig", 118.0, -106.0], ["snapstilt", 112.0, -88.0]]}]},
	{"id": "lone_fw", "at": Vector2(-262.0, 152.0), "r": 12.0, "ores": ["lone_fw"], "squads": [
		{"after": 0.0, "units": [["snapstilt", -256.0, 158.0], ["snapstilt", -268.0, 146.0], ["snapstilt", -254.0, 144.0], ["whirligig", -262.0, 164.0]]}]},
	{"id": "lone_fe", "at": Vector2(262.0, 150.0), "r": 12.0, "ores": ["lone_fe"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 256.0, 158.0], ["snapstilt", 268.0, 144.0], ["whirligig", 262.0, 162.0]]},
		{"left": 1, "units": [["snapstilt", 252.0, 146.0], ["snapstilt", 270.0, 156.0]]}]},
	{"id": "lone_nw", "at": Vector2(-92.0, 420.0), "r": 12.0, "ores": ["lone_nw"], "squads": [
		{"after": 0.0, "units": [["whirligig", -86.0, 426.0], ["whirligig", -98.0, 414.0], ["snapstilt", -88.0, 414.0]]}]},
	{"id": "lone_ne", "at": Vector2(112.0, 428.0), "r": 12.0, "ores": ["lone_ne"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 106.0, 434.0], ["snapstilt", 118.0, 422.0], ["snapstilt", 104.0, 420.0], ["whirligig", 112.0, 440.0]]}]},
]

class Puff:
	var node: Node3D
	var c := Vector3.ZERO           # the middle of its foot
	var r := 1.0
	var top := 0.0
	var squash := 0.0
	var cool := 0.0

class Pad:
	var solid: World.Solid
	var node: Node3D
	var x := 0.0
	var z := 0.0
	var r := 2.5
	var top := 0.12
	var bob := 0.0

var lv: SwampLevel
var G: SwGround
var tops: Dictionary = {}           # deposit id -> the height of the landmark it sits on
var spots: Dictionary = {}          # deposit id -> where it really is (x, z), when that is only known once the landmark is built
var puffs: Array[Puff] = []
var pads: Array[Pad] = []
var _bone: ShaderMaterial
var _fungus: ShaderMaterial
var _reed: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _hum: AudioStreamPlayer3D
var _hum_pb: AudioStreamGeneratorPlayback
var _hum_ph := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _hum_t := 0.0


func _init(level: SwampLevel) -> void:
	lv = level
	G = level.ground
	name = "Regions"
	_rng.seed = 6012


## the landmark a deposit sits on: its height (or -99 when it is on the floor)
func top_of(id: String) -> float:
	return float(tops.get(id, -99.0))


func build() -> void:
	var J := "res://levels/jungle_test/"
	var nz := {"noise_tex": lv.noise, "noise_nrm": lv.noise_nrm}
	_bone = lv.shader_mat(J + "jungle_bark.gdshader", nz.merged({"scale": 0.4, "stretch": 0.6, "bump": 0.7, "moss_color": Color(0.08, 0.16, 0.14), "moss": 0.55, "moss_low": 1.4, "vein": 0.0}))
	_fungus = lv.shader_mat(J + "jungle_bark.gdshader", nz.merged({"scale": 0.7, "stretch": 1.0, "bump": 0.5, "moss_color": Color(0.1, 0.1, 0.16), "moss": 0.25, "moss_low": 0.6, "vein": 0.0}))
	_reed = lv.shader_mat(J + "jungle_bark.gdshader", nz.merged({"scale": 0.25, "stretch": 0.08, "bump": 0.9, "moss_color": Color(0.06, 0.14, 0.12), "moss": 0.5, "moss_low": 2.5, "vein": 0.0}))
	for a: Array in ANTLERS:
		_antler(Vector2(a[0], a[1]), Vector2(a[2], a[3]), String(a[4]))
	_barrens()
	_giant()
	_mere()
	_chorus()


# ---- helpers ------------------------------------------------------------------------------------------------------------------------------------------------------------------

## convex pieces along a tube (one per span), for World.add_convex
static func tube_hulls(path: PackedVector3Array, r0: float, r1: float, sides: int = 8) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var n := path.size()
	for i in n - 1:
		var a := path[i]
		var b := path[i + 1]
		var t := (b - a).normalized()
		var ref := Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT
		var u := ref.cross(t).normalized()
		var v := t.cross(u)
		var ra := lerpf(r0, r1, float(i) / (n - 1))
		var rb := lerpf(r0, r1, float(i + 1) / (n - 1))
		var pts := PackedVector3Array()
		for s in sides:
			var ang := TAU * s / sides
			var d := u * cos(ang) + v * sin(ang)
			pts.append(a + d * ra)
			pts.append(b + d * rb)
		out.append(pts)
	return out


func _node(g: PlantBuild.Geo, mat: Material, nm: String, shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = g.mesh(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _glow_node(g: PlantBuild.Geo, nm: String) -> void:
	if g.pos.is_empty():
		return
	_node(g, lv.flora.m["cap"], nm, false)      # (the lilies' brighter glow blew the reeds' rings out to white)


# ---- THE ANTLER FLATS --------------------------------------------------------------------------------------------------------------------------------------------------------

## A shed antler, lying on its side: the burr where it came off the head half sunk in the mud, the beam climbing from it (walk up it), tines up off the beam,
## and the palm at the top, a broad plate the deposit sits on, its rim of points standing up round it.
func _antler(base: Vector2, palm: Vector2, id: String) -> void:
	var g := PlantBuild.Geo.new()
	var hulls: Array[PackedVector3Array] = []
	var gy := G.ground_y(base.x, base.y)
	var dir := (palm - base).normalized()
	var side := Vector2(dir.y, -dir.x)
	var L := base.distance_to(palm)
	var yaw := atan2(dir.x, dir.y)
	var at := func(f: float, s: float, h: float) -> Vector3:
		var q := base + dir * (L * f) + side * s
		return Vector3(q.x, gy + h, q.y)
	# (its near end is sunk so its top meets the mud: you walk straight up onto it)
	# (and it is up level with the palm's top before the palm's back edge, so there is no rim to climb)
	var beam := PlantBuild.curve(PackedVector3Array([at.call(-0.02, 0.0, -1.62), at.call(0.25, 0.9, 0.4), at.call(0.5, -0.7, 2.9), at.call(0.71, 0.5, 6.0), at.call(0.84, 0.0, PALM_H - 0.45),
		at.call(1.0, 0.0, PALM_H - 0.42)]), 5)
	g.merge(PlantBuild.tube(beam, 1.75, 1.2, 16, BONE_LO, BONE_HI, 0.12, L))
	hulls.append_array(tube_hulls(beam, 1.7, 1.15))
	# the burr: a knobbled collar where it came off the head
	g.merge(PlantBuild.blob(1.0, Vector3(2.9, 2.0, 1.4), 0.45, 0x6f6b5c, 0xa9a591, L * 2.0), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.5), at.call(-0.1, 0.0, -0.6)))      # (behind the end you walk on, leaning back)
	# the palm
	var pc: Vector3 = at.call(1.0, 0.0, PALM_H)
	var pg := PlantBuild.blob(1.0, Vector3(6.0, 0.8, 5.0), 0.16, BONE_LO, BONE_HI, L * 3.0, 18, 8)
	var pxf := Transform3D(Basis(Vector3.UP, yaw), pc)
	g.merge(pg, pxf)
	hulls.append(pxf * pg.pos)
	tops[id] = pc.y + 0.74
	# tines up off the beam, alternating sides: long, leaning out, then hooking forward at the tips (an antler's, not a horn's)
	var s := 1.0
	var fwd := Vector3(dir.x, 0.0, dir.y)
	for f: float in [0.22, 0.42, 0.62, 0.8]:
		var k := int(f * (beam.size() - 1))
		var out := Vector3(side.x, 0.0, side.y) * s
		var root := beam[k] + out * 1.25 + Vector3.UP * 0.35      # (out of the beam's flank: its top stays clear to walk)
		var ln := _rng.randf_range(8.0, 11.5)
		var mid := root + out * (ln * 0.3) + Vector3.UP * (ln * 0.55) - fwd * 0.8
		var tip := root + out * (ln * 0.42) + Vector3.UP * (ln * 0.85) + fwd * (ln * 0.3)
		var path := PlantBuild.curve(PackedVector3Array([root, mid, tip]), 5)
		g.merge(PlantBuild.tube(path, 0.95, 0.07, 10, BONE_LO, BONE_HI, 0.08, f * 10.0))
		hulls.append_array(tube_hulls(path.slice(0, path.size() / 2 + 1), 0.9, 0.5, 6))
		s = -s
	# the palm's rim of points, fanned round its far half
	for k in 9:
		var a := -1.6 + 3.2 * k / 8.0
		var loc := Vector3(sin(a) * 5.2, 0.2, cos(a) * 4.2 + 0.4)
		var rim: Vector3 = pxf * loc
		var outw := (pxf.basis * Vector3(sin(a), 0.0, cos(a))).normalized()
		var tip := rim + outw * _rng.randf_range(2.0, 3.6) + Vector3.UP * _rng.randf_range(4.5, 7.5)
		var path := PlantBuild.curve(PackedVector3Array([rim, rim.lerp(tip, 0.5) + outw * 0.9 - Vector3.UP * 0.4, tip]), 4)
		g.merge(PlantBuild.tube(path, 0.75, 0.06, 9, BONE_LO, BONE_HI, 0.06, a * 7.0))
		hulls.append_array(tube_hulls(path.slice(0, 3), 0.72, 0.45, 6))
	g.smooth()
	_node(g, _bone, "Antler")
	lv.world.add_convex(hulls, "floor")


# ---- THE PUFFBALL BARRENS ----------------------------------------------------------------------------------------------------------------------------------------------------

var _puff_mesh: ArrayMesh
var _puff_hull := PackedVector3Array()


func _barrens() -> void:
	# one puffball shape (1 m), scaled for each: a squat lumpy dome, pale lilac, freckled with glowing spores
	var pg := PlantBuild.blob(1.0, Vector3(1.0, 0.82, 1.0), 0.07, 0x5e5470, 0xcfc4dc, 5.0, 18, 12)
	var spots := PlantBuild.Geo.new()
	for k in 26:
		var a := _rng.randf() * TAU
		var e := _rng.randf_range(0.15, 1.2)
		var p := Vector3(cos(e) * sin(a), sin(e) * 0.82, cos(e) * cos(a))
		spots.merge(PlantBuild.blob(_rng.randf_range(0.035, 0.07), Vector3(1.0, 0.5, 1.0), 0.0, SwFlora.VIOLET, 0xe0d8ff, k, 6, 4), Transform3D(Basis(Quaternion(Vector3.UP, p.normalized())), p))
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pg.arrays())
	mesh.surface_set_material(0, _fungus)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, spots.arrays())
	mesh.surface_set_material(1, lv.flora.m["cap"])
	_puff_mesh = mesh
	_puff_hull = pg.pos
	for p: Array in PUFFS:
		_puff(Vector2(p[0], p[1]), float(p[2]))
	var rc := Vector2(PUFF_RING.x, PUFF_RING.z)
	for k in 11:
		if k == 4:
			continue      # the gap
		var a := TAU * k / 11.0
		_puff(rc + Vector2(sin(a), cos(a)) * PUFF_RING.y, _rng.randf_range(1.8, 2.6))
	# the Stack: a dead stump, bracket shelves up its side, a little puffball on the lower two, the deposit on its broken top
	var sx: float = STACK[0]
	var sz: float = STACK[1]
	var sr: float = STACK[2]
	var sh: float = STACK[3]
	var gy := G.ground_y(sx, sz)
	var st := PlantBuild.Geo.new()
	var prof := PackedVector2Array([Vector2(sr * 1.5, -1.0), Vector2(sr * 1.15, 0.6), Vector2(sr, 3.0), Vector2(sr * 0.95, sh - 1.0), Vector2(sr * 1.02, sh)])
	st.merge(PlantBuild.lathe(prof, PackedInt32Array([0x2a2622, 0x3a332c, 0x463d34, 0x4a4036, 0x5a5044]), 16, 10, 0.22, 0.18, 4.0, false).moved(Transform3D(Basis.IDENTITY, Vector3(sx, gy, sz))))
	var cap := PlantBuild.blob(1.0, Vector3(sr * 1.25, 0.6, sr * 1.25), 0.25, 0x3a332c, 0x6a5e50, 9.0, 16, 6)
	st.merge(cap, Transform3D(Basis.IDENTITY, Vector3(sx, gy + sh, sz)))
	tops["stack_top"] = gy + sh + 0.55
	lv.world.add({"kind": "disc", "cx": sx, "cz": sz, "r": sr * 1.15, "bottom": gy - 1.0, "top": gy + sh + 0.55, "tag": "floor"})
	var fg := PlantBuild.Geo.new()
	var hulls: Array[PackedVector3Array] = []
	for sv: Array in SHELVES:
		var h: float = sv[0]
		var a: float = sv[1]
		var o := Vector3(sin(a), 0.0, cos(a))
		var c := Vector3(sx, gy + h, sz) + o * (sr + 1.3)
		var sg := PlantBuild.blob(1.0, Vector3(2.2, 0.42, 1.9), 0.12, 0x6a5a48, 0xb59a74, h, 14, 6)
		var xf := Transform3D(Basis(Vector3.UP, a), c)
		fg.merge(sg, xf)
		hulls.append(xf * sg.pos)
		if float(sv[2]) > 0.0:
			_puff(Vector2(c.x + o.x * 0.4, c.z + o.z * 0.4), float(sv[2]), c.y + 0.36)
	st.smooth()
	_node(st, lv.flora.m["knee"], "Stack")
	_node(fg.smooth(), _fungus, "Shelves")
	lv.world.add_convex(hulls, "floor")
	# the boulders
	for b: Array in BOULDERS:
		var bx: float = b[0]
		var bz: float = b[1]
		var br: float = b[2]
		var bh: float = b[3]
		var by := G.ground_y(bx, bz)
		var rg := PlantBuild.blob(1.0, Vector3(br, bh * 0.5, br * 0.9), 0.3, 0x24222a, 0x4a4652, bx, 14, 10)
		var xf := Transform3D(Basis(Vector3.UP, bx * 0.3), Vector3(bx, by + bh * 0.42, bz))
		var bg := rg.moved(xf)
		_node(bg, lv.flora.m["knee"], "Boulder")
		var bh_: Array[PackedVector3Array] = [bg.pos]
		lv.world.add_convex(bh_, "floor")
		tops[String(b[4])] = by + bh * 0.92


## a puffball: foot at (at, y), radius r
func _puff(at: Vector2, r: float, y: float = NAN) -> void:
	var P := Puff.new()
	var gy := G.ground_y(at.x, at.y) if is_nan(y) else y
	P.c = Vector3(at.x, gy - 0.25 * r, at.y)
	P.r = r
	P.top = P.c.y + 0.82 * r
	var n := Node3D.new()
	n.name = "Puffball"
	n.position = P.c
	n.rotation.y = _rng.randf() * TAU
	add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = _puff_mesh
	mi.scale = Vector3.ONE * r
	n.add_child(mi)
	P.node = n
	var hull := PackedVector3Array()
	for p: Vector3 in _puff_hull:
		hull.append(P.c + p * r)
	var hs: Array[PackedVector3Array] = [hull]
	lv.world.add_convex(hs, "floor")
	puffs.append(P)


## land on a puffball and it coughs you up
func _bounce(dt: float) -> void:
	var P := Game.player
	for f: Puff in puffs:
		f.cool = maxf(0.0, f.cool - dt)
		if f.squash > 0.0:
			f.squash = maxf(0.0, f.squash - dt * 3.2)
			var k := sin(f.squash * PI) * f.squash
			f.node.scale = Vector3(1.0 + 0.16 * k, 1.0 - 0.32 * k, 1.0 + 0.16 * k)
		if f.cool > 0.0 or not P.grounded or P.dead:
			continue
		var d := Vector2(P.x - f.c.x, P.z - f.c.z).length()
		if d > f.r * 0.8 or absf(P.y - f.top) > f.r * 0.45:
			continue
		f.cool = 0.5
		f.squash = 1.0
		P.vy = BOUNCE + BOUNCE_R * f.r
		P.grounded = false
		P.jumping = false
		P.mode = &"normal"
		if Game.fx != null:
			Game.fx.dust(Vector3(f.c.x, f.top, f.c.z), 18, f.r)
			Game.fx._spray(14, f.c.x, f.c.z, f.top, 3.0, f.r * 0.8, 0.9)
		Game.sfx.play_at("land", f.c.x, f.top, f.c.z, {"range": 40.0, "k": 1.4})
		Game.sfx.play_at("splash", f.c.x, f.top, f.c.z, {"range": 30.0, "k": 0.2})


# ---- THE DROWNED GIANT -------------------------------------------------------------------------------------------------------------------------------------------------------

## A colossal skeleton lying in the lake: the skull at the south-west end (a deposit glows in its eye socket), the spine running north-east to a tail that ends on the far shore,
## the ribs arched over the lake either side, one front leg bone come down onto the south bar: the way up.
func _giant() -> void:
	var g := PlantBuild.Geo.new()
	var hulls: Array[PackedVector3Array] = []
	var H := GIANT_HEAD
	var dir := (GIANT_TAIL - H).normalized()
	var side := Vector2(dir.y, -dir.x)
	var d3 := Vector3(dir.x, 0.0, dir.y)
	var s3 := Vector3(side.x, 0.0, side.y)
	var yaw := atan2(dir.x, dir.y)
	var b := Basis(Vector3.UP, yaw)
	# the skull: a long dome half sunk, two brow ridges round the eye sockets, the jaw lying open in the water in front
	var sk := PlantBuild.blob(1.0, Vector3(7.5, 5.6, 9.0), 0.1, BONE_LO, BONE_HI, 1.0, 20, 12)
	var skc := Vector3(H.x, 1.6, H.y)
	g.merge(sk, Transform3D(b, skc))
	hulls.append(Transform3D(b, skc) * sk.pos)
	var snout := PlantBuild.blob(1.0, Vector3(5.2, 3.0, 6.5), 0.12, BONE_LO, BONE_HI, 2.0, 16, 10)      # the long flat snout, out over the jaw
	var snc := skc - d3 * 9.0 + Vector3.UP * 1.0
	g.merge(snout, Transform3D(b * Basis(Vector3.RIGHT, -0.12), snc))
	hulls.append(Transform3D(b * Basis(Vector3.RIGHT, -0.12), snc) * snout.pos)
	for sd: float in [-1.0, 1.0]:      # its nostrils: two dark pits at the end
		g.merge(PlantBuild.blob(1.0, Vector3(0.9, 0.5, 0.9), 0.0, 0x0c0a10, 0x1a1620, sd * 9.0, 8, 5), Transform3D(b, snc - d3 * 4.6 + s3 * (1.5 * sd) + Vector3.UP * 1.9))
	for k in 9:      # its upper teeth, hanging off the snout's edge
		var u := float(k) / 8.0
		var a := lerpf(-1.1, 1.1, u)
		var p := snc - d3 * (3.0 * cos(a) + 1.0) + s3 * (5.0 * sin(a)) - Vector3.UP * 0.9
		g.merge(PlantBuild.thorn(p, -Vector3.UP + (p - snc).normalized() * 0.15, _rng.randf_range(1.1, 1.9), 0.32, BONE_HI, 0xf0ecdc))
	var eye := Vector3.ZERO
	for sd: float in [-1.0, 1.0]:
		var ec := skc + s3 * (3.2 * sd) - d3 * 3.2 + Vector3.UP * 5.0
		var ring := PackedVector3Array()
		for k in 13:
			var a := TAU * k / 12.0
			ring.append(ec + s3 * (cos(a) * 1.9) + d3 * (sin(a) * 1.6) + Vector3.UP * (0.35 * absf(sin(a))))
		g.merge(PlantBuild.tube(ring, 0.5, 0.5, 8, BONE_LO, BONE_HI, 0.1, sd * 3.0, false))
		hulls.append_array(tube_hulls(ring, 0.5, 0.5, 6))
		var dark := PlantBuild.blob(1.0, Vector3(1.7, 0.6, 1.45), 0.0, 0x050408, 0x0c0a10, sd, 10, 5)
		g.merge(dark, Transform3D(b, ec + Vector3.UP * 0.05))
		if sd < 0.0:
			eye = ec
	tops["giant_eye"] = eye.y + 0.2
	spots["giant_eye"] = Vector2(eye.x, eye.z)      # (the ORES line has the skull's middle: the deposit goes in the eye)
	var jaw := PackedVector3Array()
	for k in 7:
		var u := float(k) / 6.0
		var a := lerpf(-1.25, 1.25, u)
		jaw.append(skc - d3 * (6.0 + 7.0 * cos(a)) + s3 * (7.0 * sin(a)) + Vector3.UP * (-1.0 + 0.3 * cos(a)))
	jaw = PlantBuild.curve(jaw, 3)
	g.merge(PlantBuild.tube(jaw, 1.1, 1.1, 10, BONE_LO, BONE_HI, 0.1, 5.0))
	hulls.append_array(tube_hulls(jaw, 1.1, 1.1))
	for k in 8:      # its teeth, up off the jaw
		var p := jaw[2 + int(k * (jaw.size() - 5) / 7.0)]
		g.merge(PlantBuild.thorn(p + Vector3.UP * 0.7, Vector3.UP + (p - skc).normalized() * 0.2, _rng.randf_range(1.2, 2.0), 0.35, BONE_LO, BONE_HI))
	# the spine
	var N := H + dir * 7.0      # (the neck starts on the back of the skull, so the road runs on up onto it)
	var span := GIANT_TAIL - N
	var spine: Array[Vector3] = []
	for i in VERTEBRAE:
		var f := float(i) / (VERTEBRAE - 1)
		var q := N + span * f
		var y := lerpf(SPINE_HI, 0.2, f) + 1.4 * sin(PI * f) * (1.0 - f)
		spine.append(Vector3(q.x, y, q.y))
	for i in VERTEBRAE:
		var f := float(i) / (VERTEBRAE - 1)
		var v := spine[i]
		var sc := lerpf(1.0, 0.55, f)
		var vg := PlantBuild.blob(1.0, Vector3(2.0 * sc, 1.25 * sc, 2.5 * sc), 0.14, BONE_LO, BONE_HI, i * 1.7, 12, 8)
		var xf := Transform3D(b, v)
		g.merge(vg, xf)
		hulls.append(xf * vg.pos)
		for sd: float in [-1.0, 1.0]:      # the stubs of its processes, off to the sides (the road down the middle stays clear)
			g.merge(PlantBuild.thorn(v + s3 * (1.5 * sc * sd) + Vector3.UP * 0.6 * sc, s3 * sd + Vector3.UP * 0.9, 1.6 * sc, 0.4 * sc, BONE_LO, BONE_HI))
		if i < VERTEBRAE - 1:      # the disc between this one and the next, filling the dip
			var w := spine[i + 1]
			var sc2 := lerpf(1.0, 0.55, float(i + 1) / (VERTEBRAE - 1))
			var mid := (v + w) * 0.5 + Vector3.UP * (0.62 * (sc + sc2) * 0.5)
			g.merge(PlantBuild.blob(1.0, Vector3(1.5 * sc, 0.75 * sc, 1.6 * sc), 0.1, 0x6a6656, 0xa29e8a, i * 3.1, 10, 6), Transform3D(b, mid))
	# the road along its top: one smooth run over the vertebrae and discs, so a walk down the spine never drops into a dip it cannot step out of
	var road := PackedVector3Array()
	for i in VERTEBRAE:
		var sc := lerpf(1.0, 0.55, float(i) / (VERTEBRAE - 1))
		road.append(spine[i] + Vector3.UP * (1.25 * sc - 0.9))
	hulls.append_array(tube_hulls(road, 0.9, 0.9, 8))
	# the ribs: arched out over the water either side of the chest
	for i in range(3, 11):
		var v := spine[i]
		var ln := lerpf(11.0, 7.5, absf(i - 6.0) / 5.0)
		for sd: float in [-1.0, 1.0]:
			if sd > 0.0 and i <= 4:
				continue      # (the front leg comes down here: no rib across its road)
			var o := s3 * sd
			var floor_y := G.ground_y(v.x + o.x * ln, v.z + o.z * ln)
			var path := PlantBuild.curve(PackedVector3Array([v + o * 1.4 + Vector3.UP * 0.2, v + o * (ln * 0.55) + Vector3.UP * 1.6, v + o * (ln * 0.92) + Vector3.UP * (-1.5),
				Vector3(v.x + o.x * ln, floor_y - 0.3, v.z + o.z * ln)]), 4)
			g.merge(PlantBuild.tube(path, 0.62, 0.32, 9, BONE_LO, BONE_HI, 0.08, i * 2.0 + sd))
			hulls.append_array(tube_hulls(path, 0.6, 0.32, 6))
	# the front leg: from the shoulder down onto the south bar (the way up)
	var sh := spine[2]
	var foot := Vector3(-188.0, G.ground_y(-188.0, 249.0) - 1.15, 249.0)      # (sunk so the bone's top meets the bar: you walk onto it)
	var top_end := sh + s3 * 1.2 - Vector3.UP * 0.2      # (its top meets the road along the spine)
	var elbow := top_end.lerp(foot, 0.5) + Vector3.UP * 0.3      # (straight from above: you walk it in a line)
	var ankle := foot.lerp(elbow, 0.3) + Vector3.UP * 0.1      # (an even climb from the bar: no hump at the foot)
	var leg := PlantBuild.curve(PackedVector3Array([top_end, elbow, ankle, foot]), 6)
	g.merge(PlantBuild.tube(leg, 1.5, 1.25, 12, BONE_LO, BONE_HI, 0.1, 8.0))
	hulls.append_array(tube_hulls(leg, 1.45, 1.2))
	g.merge(PlantBuild.blob(1.0, Vector3(2.0, 1.6, 2.0), 0.2, BONE_LO, BONE_HI, 4.0), Transform3D(b, elbow))
	for k in 4:      # the bones of its foot, splayed out on the bar
		var a := -0.9 + 0.6 * k
		var toe := foot + (b * Vector3(sin(a), 0.0, -cos(a))) * 3.6
		g.merge(PlantBuild.tube(PackedVector3Array([foot + Vector3.UP * 0.6, toe + Vector3.UP * 0.25]), 0.45, 0.25, 8, BONE_LO, BONE_HI, 0.1, k * 3.0))
	g.smooth()
	_node(g, _bone, "DrownedGiant")
	lv.world.add_convex(hulls, "floor")


# ---- THE DEEP MERE -----------------------------------------------------------------------------------------------------------------------------------------------------------

func _mere() -> void:
	var pad_g: PlantBuild.Geo = lv.flora._pad(1.0)
	var pad_mesh := pad_g.mesh(lv.flora.m["pad"])
	var lily_mesh: ArrayMesh = lv.flora._lily(SwFlora.CYAN).mesh(lv.flora.m["lily"])
	for run: Array in PAD_RUNS:
		var a: Vector2 = run[0]
		var b: Vector2 = run[1]
		var n: int = run[2]
		var side := Vector2((b - a).normalized().y, -(b - a).normalized().x)
		for k in n:
			var u := (float(k) + 0.5) / n
			var p := a.lerp(b, u) + side * (2.2 * sin(u * TAU * 1.3))
			var D := Pad.new()
			D.x = p.x
			D.z = p.y
			D.r = 2.6 + 0.5 * float(k % 3) * 0.5
			D.top = SwGround.WATER_Y + 0.1
			D.bob = _rng.randf() * TAU
			D.solid = lv.world.add({"kind": "disc", "cx": p.x, "cz": p.y, "r": D.r * 0.92, "bottom": D.top - 0.3, "top": D.top, "tag": "floor"})
			var nd := Node3D.new()
			nd.name = "GiantPad"
			nd.position = Vector3(p.x, D.top - 0.02, p.y)
			nd.rotation.y = _rng.randf() * TAU
			add_child(nd)
			var mi := MeshInstance3D.new()
			mi.mesh = pad_mesh
			mi.scale = Vector3(D.r, 1.0, D.r)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nd.add_child(mi)
			if k % 3 == 1:
				var fl := MeshInstance3D.new()
				fl.mesh = lily_mesh
				fl.scale = Vector3.ONE * 3.0
				fl.position = Vector3(D.r * 0.45, 0.02, 0.0)
				nd.add_child(fl)
			D.node = nd
			pads.append(D)


func _pads(dt: float) -> void:
	var P := Game.player
	for D: Pad in pads:
		var on := P.grounded and Vector2(P.x - D.x, P.z - D.z).length() < D.r * 0.95 and absf(P.y - D.top) < 0.3
		var rest := SwGround.WATER_Y + 0.1 + 0.03 * sin(_hum_t * 1.1 + D.bob)
		var was := D.top
		D.top = maxf(PAD_DEEP, D.top - PAD_SINK * dt) if on else minf(rest, D.top + PAD_RISE * dt)
		if absf(D.top - was) > 1e-4:
			D.solid.set_span(D.top - 0.3, D.top)
			D.node.position.y = D.top - 0.02
			if on and Game.fx != null and _rng.randf() < dt * 6.0:
				Game.fx.ripple(D.x, SwGround.WATER_Y, D.z, D.r * 1.2, 1.0, 0.18)


# ---- THE CHORUS --------------------------------------------------------------------------------------------------------------------------------------------------------------

## A giant reed: a hollow green-grey cane swelling at each joint, a ring of glow round every joint, its top broken off open
func _reed_geo(foot: Vector3, r: float, h: float, lean: Vector3, glow: PlantBuild.Geo) -> PlantBuild.Geo:
	var prof := PackedVector2Array()
	var cols := PackedInt32Array()
	var joint := 5.5
	var y := -1.0
	while y < h:
		var at_joint := absf(fposmod(y, joint) - joint * 0.5) > joint * 0.42
		prof.append(Vector2(r * (1.12 if at_joint else 1.0), y))
		cols.append(0x2e3a30 if at_joint else 0x5a6e5e)
		y += 0.55
	prof.append(Vector2(r * 0.92, h))
	cols.append(0x7a8a72)
	var gg := PlantBuild.lathe(prof, cols, 14, 0, 0.0, 0.04, foot.x, false)
	for i in gg.pos.size():
		var p := gg.pos[i]
		var k := clampf(p.y / h, 0.0, 1.0)
		gg.pos[i] = foot + p + lean * (k * k * h)
	var jy := joint
	while jy < h - 1.0:
		var c := foot + Vector3.UP * jy + lean * (jy * jy / h)
		var ring := PackedVector3Array()
		for k in 13:
			var a := TAU * k / 12.0
			ring.append(c + Vector3(cos(a), 0.0, sin(a)) * (r * 1.14))
		glow.merge(PlantBuild.tube(ring, 0.07, 0.07, 5, SwFlora.MINT, SwFlora.CYAN, 0.0, 0.0, false))
		jy += joint
	return gg


func _chorus() -> void:
	var g := PlantBuild.Geo.new()
	var glow := PlantBuild.Geo.new()
	var hulls: Array[PackedVector3Array] = []
	var placed: Array[Vector3] = []
	var tries := 0
	while placed.size() < 34 and tries < 600:
		tries += 1
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * CHORUS_R
		var p := CHORUS + Vector2(sin(a), cos(a)) * d
		var y := G.ground_y(p.x, p.y)
		if y < -1.4 or G.trodden(p.x, p.y) > 0.05 or lv.flora.kept_out(p.x, p.y, 3.0):
			continue
		var r := _rng.randf_range(1.1, 2.3)
		var ok := true
		for q: Vector3 in placed:
			if Vector2(p.x - q.x, p.y - q.y).length() < q.z + r + 3.5:
				ok = false
				break
		for s: Array in STUMPS:
			if Vector2(p.x - float(s[0]), p.y - float(s[1])).length() < float(s[2]) + r + 5.0:
				ok = false
		if not ok:
			continue
		placed.append(Vector3(p.x, p.y, r))
		var h := _rng.randf_range(24.0, 46.0)
		var lean := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized() * _rng.randf_range(0.0, 0.08)
		g.merge(_reed_geo(Vector3(p.x, y, p.y), r, h, lean, glow))
		lv.world.add({"kind": "disc", "cx": p.x, "cz": p.y, "r": r * 1.05, "bottom": y - 2.0, "top": y + h, "tag": "wall"})
	for s: Array in STUMPS:      # the broken stumps: short, jagged at the top, the deposit up there
		var sx: float = s[0]
		var sz: float = s[1]
		var sr: float = s[2]
		var shh: float = s[3]
		var sy := G.ground_y(sx, sz)
		g.merge(_reed_geo(Vector3(sx, sy, sz), sr, shh, Vector3.ZERO, glow))
		var lid := PlantBuild.blob(1.0, Vector3(sr * 0.98, 0.3, sr * 0.98), 0.0, 0x3a4a3c, 0x5a6e5e, sx, 14, 4)
		g.merge(lid, Transform3D(Basis.IDENTITY, Vector3(sx, sy + shh - 0.35, sz)))
		for k in 7:      # the splintered rim
			var a := TAU * k / 7.0 + _rng.randf_range(-0.2, 0.2)
			var rim := Vector3(sx + sin(a) * sr, sy + shh, sz + cos(a) * sr)
			g.merge(PlantBuild.thorn(rim - Vector3.UP * 0.3, Vector3.UP + Vector3(sin(a), 0.0, cos(a)) * 0.25, _rng.randf_range(0.8, 2.2), sr * 0.35, 0x5a6e5e, 0x9fae94))
		lv.world.add({"kind": "disc", "cx": sx, "cz": sz, "r": sr, "bottom": sy - 2.0, "top": sy + shh - 0.1, "tag": "floor"})
		tops[String(s[4])] = sy + shh - 0.1
	for f: Array in FALLEN:      # the fallen ones: bridges and ramps
		var a := Vector3(f[0], f[2], f[1])
		var b := Vector3(f[3], f[5], f[4])
		var r: float = f[6]
		for st: Array in STUMPS:      # a ramp's top end sits so its back meets the stump's top: no lip to climb
			var sc := Vector2(float(st[0]), float(st[1]))
			if Vector2(b.x, b.z).distance_to(sc) < float(st[2]):
				var e := sc + (Vector2(a.x, a.z) - sc).normalized() * (float(st[2]) - 0.4)      # (it rests on the rim, not in the middle)
				b = Vector3(e.x, G.ground_y(sc.x, sc.y) + float(st[3]) - 0.1 - r * 0.92 + 0.04, e.y)
		var path := PlantBuild.curve(PackedVector3Array([a, a.lerp(b, 0.5) + Vector3.UP * 0.15, b]), 6)
		g.merge(PlantBuild.tube(path, r, r * 0.92, 14, 0x4a5c4e, 0x7a8a72, 0.05, a.x, true))
		hulls.append_array(tube_hulls(path, r, r * 0.92))
	g.smooth()
	_node(g, _reed, "Chorus")
	_glow_node(glow, "ChorusGlow")
	lv.world.add_convex(hulls, "floor")
	_hum_start()


## The hum: three low tones beating against each other, swelling and fading as the air moves through the reeds (made here, a few hundred samples a frame)
func _hum_start() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 11025.0      # (the tones are all low: this rate is plenty, and half the samples to make)
	gen.buffer_length = 0.12
	_hum = AudioStreamPlayer3D.new()
	_hum.name = "Hum"
	_hum.stream = gen
	_hum.bus = &"SFX"
	_hum.position = Vector3(CHORUS.x, 18.0, CHORUS.y)
	_hum.unit_size = 38.0
	_hum.max_distance = 150.0
	_hum.volume_db = -4.0
	add_child(_hum)


func _hum_fill() -> void:
	if _hum == null:
		return
	var P := Game.player
	var near := Vector2(P.x - CHORUS.x, P.z - CHORUS.y).length() < 160.0
	if not near:
		if _hum.playing:
			_hum.stop()
			_hum_pb = null
		return
	if not _hum.playing:
		_hum.play()
		_hum_pb = _hum.get_stream_playback() as AudioStreamGeneratorPlayback
	if _hum_pb == null:
		return
	var n := _hum_pb.get_frames_available()
	var freqs := [55.0, 82.6, 110.4]
	var amps := [0.24, 0.15, 0.12]
	var sr := 11025.0
	for i in n:
		var t := _hum_t + float(i) / sr
		var wind := 0.55 + 0.45 * sin(t * 0.31) * sin(t * 0.13 + 1.0)
		var v := 0.0
		for k in 3:
			_hum_ph[k] = fmod(_hum_ph[k] + TAU * float(freqs[k]) * (1.0 + 0.003 * sin(t * (0.7 + k))) / sr, TAU)
			v += sin(_hum_ph[k]) * float(amps[k])
		v *= wind
		_hum_pb.push_frame(Vector2(v, v))
	_hum_t += float(n) / sr


func update(dt: float) -> void:
	_bounce(dt)
	_pads(dt)
	_hum_fill()
	if _hum == null or not _hum.playing:
		_hum_t += dt
