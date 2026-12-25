extends RefCounted
# AGAIN v8.0 — Epiphany-Driven Monumental Stage Registry:
# - 6 Tutorial Chambers (original focused gimmick lessons)
# - 24 Main Campaign Chambers organized across 4 Wings (6 each):
#   Wing 0 (I~VI):    서곡 — Core Epiphanies (Echo Plate, Chrono-Lever Rewind Escape, Relic Ballistics,
#                            FROST Ice-Slide, DILATE Slow-Mo Dive, MONSOON Headwind Reverse Delivery)
#   Wing 1 (VII~XII): 교차 — Two-Rule Collisions (TIDE Drift Release, Inverted Airlock, PHASE Heavy-Pin,
#                            A+B Dual-AND Gate, FROST Underwater Seal, Vertical Chrono-Snap Spire)
#   Wing 2 (XIII~XVIII): 역설 — True Paradoxes (Double Airlock, Monsoon Relic Delivery, Dual Relic Relay,
#                               Rising Ice + Underwater Lock, Triple-Tier Clockwork, True RESCUE Hover Save)
#   Wing 3 (XIX~XXIV): 금역 — Endgame Synthesis Sanctums (Dual PHASE Ceiling A+B, Dilated Chrono Abyss,
#                             Eternal Frost Synthesis, Tide Raft Rescue, Grand Monsoon Airlock, Final Eclipse)
# NOTE: No difficulty labels are ever shown in the UI.

const WING_NAMES = [
	"서  곡",   # Wing 0: I~VI
	"교  차",   # Wing 1: VII~XII
	"역  설",   # Wing 2: XIII~XVIII
	"금  역",   # Wing 3: XIX~XXIV
]

const ROMAN = [
	"I", "II", "III", "IV", "V", "VI",
	"VII", "VIII", "IX", "X", "XI", "XII",
	"XIII", "XIV", "XV", "XVI", "XVII", "XVIII",
	"XIX", "XX", "XXI", "XXII", "XXIII", "XXIV",
]

# ==============================================================================
# TUTORIAL TRACK (I~VI) — Focused single-screen gimmick lessons
# ==============================================================================
const TUTORIAL_STAGES = [
	{
		"name": "침묵의 전당", "chapter": "I", "track": "tutorial", "wing": 0,
		"env": "CALM", "theme": 0, "backdrop": 0, "bell_mode": "ANY", "has_pulley": false, "par": 1,
		"size": Vector2(1600, 900), "water": [960.0, 960.0, 960.0],
		"spawn": Vector2(200, 640), "bell": Vector2(1300, 368),
		"ledges": [[-20.0, 420.0, 640.0, 960.0], [420.0, 1060.0, 690.0, 960.0], [1060.0, 1620.0, 445.0, 960.0]],
		"props": [],
		"decors": [{"kind": "brazier", "x": 310.0, "y": 640.0}, {"kind": "brazier", "x": 1150.0, "y": 445.0}],
	},
	{
		"name": "탄성의 심연", "chapter": "II", "track": "tutorial", "wing": 0,
		"env": "CALM", "theme": 1, "backdrop": 1, "bell_mode": "ANY", "has_pulley": false, "par": 0,
		"size": Vector2(1600, 900), "water": [960.0, 960.0, 960.0],
		"spawn": Vector2(290, 485), "bell": Vector2(1260, 280),
		"ledges": [[-20.0, 550.0, 485.0, 960.0], [550.0, 990.0, 770.0, 960.0], [990.0, 1620.0, 355.0, 960.0]],
		"props": [],
		"decors": [{"kind": "gear", "x": 770.0, "y": 460.0, "scale": 1.2}],
	},
	{
		"name": "부서진 다리", "chapter": "III", "track": "tutorial", "wing": 0,
		"env": "CALM", "theme": 2, "backdrop": 2, "bell_mode": "PERSON", "has_pulley": false, "par": 1,
		"size": Vector2(1600, 900), "water": [835.0, 835.0, 835.0],
		"spawn": Vector2(200, 620), "bell": Vector2(1310, 460),
		"ledges": [[-20.0, 480.0, 620.0, 960.0], [1030.0, 1620.0, 535.0, 960.0]],
		"props": [{"kind": "crate", "p": Vector2(315, 620)}],
		"decors": [{"kind": "banner", "x": 120.0, "y": 480.0}, {"kind": "brazier", "x": 1150.0, "y": 535.0}],
	},
	{
		"name": "시간의 제단", "chapter": "IV", "track": "tutorial", "wing": 0,
		"env": "CALM", "theme": 3, "backdrop": 1, "bell_mode": "ANY", "has_pulley": true, "par": 1,
		"size": Vector2(1600, 900), "water": [825.0, 825.0, 825.0],
		"spawn": Vector2(420, 700), "bell": Vector2(1345, 270),
		"ledges": [[-20.0, 130.0, 560.0, 715.0], [-20.0, 660.0, 700.0, 960.0], [1085.0, 1620.0, 345.0, 960.0]],
		"props": [{"kind": "stillstone", "p": Vector2(545, 700)}, {"kind": "crate", "p": Vector2(325, 700)}],
		"decors": [{"kind": "statue", "x": 1210.0, "y": 345.0}],
	},
	{
		"name": "잠긴 수문", "chapter": "V", "track": "tutorial", "wing": 0,
		"env": "TIDE", "theme": 4, "backdrop": 0, "bell_mode": "ANY", "has_pulley": false, "par": 2,
		"size": Vector2(1600, 900), "water": [795.0, 585.0, 465.0],
		"spawn": Vector2(180, 420), "bell": Vector2(1320, 270),
		"ledges": [[-20.0, 390.0, 420.0, 960.0], [390.0, 1100.0, 720.0, 960.0], [1100.0, 1620.0, 345.0, 960.0]],
		"props": [{"kind": "drift", "p": Vector2(650, 720)}, {"kind": "stillstone", "p": Vector2(650, 662)}, {"kind": "orb", "p": Vector2(95, 420)}],
		"decors": [{"kind": "chain", "x": 490.0, "y": 0.0}, {"kind": "chain", "x": 1020.0, "y": 0.0}],
	},
	{
		"name": "월식의 성소", "chapter": "VI", "track": "tutorial", "wing": 0,
		"env": "GRAVITY", "theme": 5, "backdrop": 3, "bell_mode": "RESCUE", "has_pulley": false, "par": 1,
		"size": Vector2(1600, 900), "water": [835.0, 835.0, 835.0],
		"spawn": Vector2(180, 620), "bell": Vector2(1360, 265),
		"ledges": [[-20.0, 430.0, 620.0, 960.0], [690.0, 895.0, 480.0, 960.0], [1140.0, 1620.0, 340.0, 960.0]],
		"props": [{"kind": "orb", "p": Vector2(305, 620)}, {"kind": "crate", "p": Vector2(792, 480)}],
		"decors": [{"kind": "brazier", "x": 792.0, "y": 480.0}],
	},
]

# ==============================================================================
# MAIN CAMPAIGN — 24 EPIPHANY-DRIVEN MONUMENTAL PUZZLE CHAMBERS
# ==============================================================================
const CAMPAIGN_STAGES = [
	# ----------------------- WING 0 · 서곡 (I ~ VI) -----------------------
	{
		# I: Sealed Archive Hall — Clean first Echo cooperation (Plate A -> Crumble -> Lever B -> Bounce Pad -> Bell)
		"name": "잊혀진 서고", "chapter": "I", "track": "campaign", "wing": 0,
		"env": "CALM", "theme": 6, "backdrop": 7, "bell_mode": "ANY", "has_pulley": false, "par": 1,
		"size": Vector2(3200, 1320), "water": [1440.0, 1440.0, 1440.0],
		"spawn": Vector2(240, 1020), "bell": Vector2(2920, 635),
		"ledges": [
			[-20.0, 1540.0, 1020.0, 1380.0],
			[1540.0, 2100.0, 1210.0, 1380.0],
			[2100.0, 3220.0, 1020.0, 1380.0],
			[2520.0, 3220.0, 710.0, 756.0],
			[1360.0, 1420.0, 0.0, 780.0],
			[2680.0, 2740.0, 0.0, 470.0],
		],
		"crumbles": [
			{"x1": 1590.0, "x2": 1790.0, "y": 1020.0, "h": 28.0},
			{"x1": 1840.0, "x2": 2040.0, "y": 1020.0, "h": 28.0},
		],
		"plates": [{"x": 880.0, "y": 1020.0, "w": 120.0, "ch": "A", "min_mass": 0.25}],
		"levers": [{"x": 2250.0, "y": 1020.0, "ch": "B", "on": false}],
		"gates": [
			{"x": 1360.0, "y": 780.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
			{"x": 2680.0, "y": 470.0, "w": 60.0, "h": 240.0, "ch": "B", "inverted": false},
		],
		"bounce_pads": [{"x": 2400.0, "y": 1020.0, "vx": 160.0, "vy": -1080.0}],
		"hazards": [{"x": 1570.0, "y": 1180.0, "w": 500.0, "h": 30.0}],
		"props": [],
		"decors": [
			{"kind": "brazier", "x": 380.0, "y": 1020.0},
			{"kind": "pillar", "x": 660.0, "y": 1020.0, "scale": 1.35},
			{"kind": "banner", "x": 1200.0, "y": 760.0},
			{"kind": "brazier", "x": 2320.0, "y": 1020.0},
			{"kind": "statue", "x": 3080.0, "y": 710.0},
		],
	},
	{
		# II: CHRONO-LEVER DEBUT! — Drop into a deep one-way well, pull the rewind-immune Chrono-Lever A,
		#     then HOLD Shift to rewind safely back out while Gate A STAYS OPEN!
		"name": "부유하는 계단", "chapter": "II", "track": "campaign", "wing": 0,
		"env": "CALM", "theme": 7, "backdrop": 6, "bell_mode": "ANY", "has_pulley": false, "par": 0,
		"size": Vector2(3280, 1440), "water": [1540.0, 1540.0, 1540.0],
		"spawn": Vector2(220, 1080), "bell": Vector2(2980, 525),
		"ledges": [
			[-20.0, 620.0, 1080.0, 1500.0],
			[620.0, 1340.0, 1310.0, 1500.0],
			[1340.0, 1780.0, 980.0, 1500.0],
			[1780.0, 2420.0, 1320.0, 1500.0], # One-way Chrono-Well (340px deep — no stairs out, rewind out!)
			[2420.0, 3300.0, 600.0, 1500.0],
			[2740.0, 2800.0, 0.0, 360.0],     # Sealed masonry wall above Chrono-Gate A!
		],
		"levers": [{"x": 2100.0, "y": 1320.0, "ch": "A", "on": false, "chrono": true}],
		"gates": [{"x": 2740.0, "y": 360.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false}],
		"hazards": [{"x": 650.0, "y": 1280.0, "w": 660.0, "h": 30.0}],
		"bounce_pads": [{"x": 1680.0, "y": 980.0, "vx": 520.0, "vy": -1160.0}],
		"props": [
			{"kind": "hover", "p": Vector2(440, 1080)},
			{"kind": "hover", "p": Vector2(1500, 980)},
		],
		"decors": [
			{"kind": "brazier", "x": 320.0, "y": 1080.0},
			{"kind": "pillar", "x": 1440.0, "y": 980.0, "scale": 1.4},
			{"kind": "chain", "x": 2100.0, "y": 0.0, "scale": 1.6},
			{"kind": "statue", "x": 3120.0, "y": 600.0},
		],
	},
	{
		# III: Relic Gate + Heavy Anvil (2.2) — Cannot cheese over sealed ceiling!
		"name": "창살 너머의 무게", "chapter": "III", "track": "campaign", "wing": 0,
		"env": "CALM", "theme": 8, "backdrop": 5, "bell_mode": "ANY", "has_pulley": false, "par": 0,
		"size": Vector2(3320, 1360), "water": [1460.0, 1460.0, 1460.0],
		"spawn": Vector2(240, 1060), "bell": Vector2(3020, 665),
		"ledges": [
			[-20.0, 1980.0, 1060.0, 1420.0],
			[680.0, 2240.0, 810.0, 855.0],
			[1420.0, 1468.0, 960.0, 1060.0],  # Iron backstop catching thrown Anvil cleanly
			[1980.0, 2500.0, 1210.0, 1420.0],
			[2500.0, 3340.0, 740.0, 1420.0],
			[1760.0, 1820.0, 0.0, 560.0],
		],
		"relic_gates": [{"x": 1060.0, "y": 855.0, "w": 32.0, "h": 205.0, "ch": ""}],
		"plates": [{"x": 1290.0, "y": 1060.0, "w": 200.0, "ch": "A", "min_mass": 1.5}],
		"gates": [{"x": 1760.0, "y": 560.0, "w": 60.0, "h": 250.0, "ch": "A", "inverted": false}],
		"crumbles": [{"x1": 2270.0, "x2": 2470.0, "y": 740.0, "h": 28.0}],
		"bounce_pads": [{"x": 520.0, "y": 1060.0, "vx": 220.0, "vy": -990.0}],
		"hazards": [{"x": 2010.0, "y": 1180.0, "w": 460.0, "h": 30.0}],
		"props": [{"kind": "anvil", "p": Vector2(840, 1060)}, {"kind": "crate", "p": Vector2(380, 1060)}],
		"decors": [
			{"kind": "brazier", "x": 150.0, "y": 1060.0},
			{"kind": "chain", "x": 1350.0, "y": 0.0, "scale": 1.6},
			{"kind": "gear", "x": 1620.0, "y": 680.0, "scale": 1.3},
			{"kind": "brazier", "x": 2740.0, "y": 740.0},
		],
	},
	{
		# IV: FROST ICE-SLIDE BALLISTICS! — In Cycle III water freezes into slick ice.
		#     Relic Gate at x=1420 blocks player; Heavy Plate A sits 520px past it (too far for stone friction!).
		#     Aha!: Throw the Heavy Anvil ON THE FROZEN LAKE so low ice friction slides it straight through the Relic Gate onto Plate A!
		"name": "얼어붙는 수면", "chapter": "IV", "track": "campaign", "wing": 0,
		"env": "FROST", "theme": 7, "backdrop": 4, "bell_mode": "ANY", "has_pulley": false, "par": 2,
		"size": Vector2(3400, 1340), "water": [1040.0, 1040.0, 1040.0],
		"spawn": Vector2(220, 940), "bell": Vector2(3100, 725),
		"ledges": [
			[-20.0, 680.0, 940.0, 1400.0],
			[1360.0, 2460.0, 790.0, 836.0],   # Upper bypass catwalk above the ice chamber!
			[2090.0, 2140.0, 940.0, 1040.0],  # Ice backstop stopping sliding Anvil right on Plate A!
			[2500.0, 3420.0, 800.0, 1400.0],
			[2680.0, 2740.0, 0.0, 560.0],
		],
		"relic_gates": [{"x": 1420.0, "y": 836.0, "w": 32.0, "h": 204.0, "ch": ""}],
		"plates": [{"x": 1960.0, "y": 1040.0, "w": 240.0, "ch": "A", "min_mass": 1.5}],
		"gates": [{"x": 2680.0, "y": 560.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false}],
		"bounce_pads": [{"x": 1160.0, "y": 1040.0, "vx": 260.0, "vy": -960.0}],
		"props": [{"kind": "anvil", "p": Vector2(460, 940)}],
		"decors": [
			{"kind": "brazier", "x": 160.0, "y": 940.0},
			{"kind": "pillar", "x": 960.0, "y": 1040.0, "scale": 1.6},
			{"kind": "pillar", "x": 2300.0, "y": 790.0, "scale": 1.3},
			{"kind": "brazier", "x": 2920.0, "y": 800.0},
		],
	},
	{
		# V: DILATE CHRONO-DIVE! — Sealed Gate A protects the Bell; Chrono-Lever A hangs inside a deep spike-rimmed pit!
		#    In Cycle II (DILATE slow-mo low-G), drop cleanly to flip Chrono-Lever A mid-air and Rewind/Snap back up!
		"name": "점성의 회랑", "chapter": "V", "track": "campaign", "wing": 0,
		"env": "DILATE", "theme": 6, "backdrop": 1, "bell_mode": "ANY", "has_pulley": false, "par": 1,
		"size": Vector2(3440, 1420), "water": [1520.0, 1520.0, 1520.0],
		"spawn": Vector2(220, 1080), "bell": Vector2(3140, 445),
		"ledges": [
			[-20.0, 760.0, 1080.0, 1480.0],
			[1080.0, 1580.0, 960.0, 1480.0],
			[1580.0, 1940.0, 1290.0, 1480.0], # Deep Chrono-Dive Pocket!
			[1940.0, 2400.0, 820.0, 1480.0],
			[2740.0, 3460.0, 520.0, 1480.0],
			[2920.0, 2980.0, 0.0, 280.0],
		],
		"levers": [{"x": 1760.0, "y": 1290.0, "ch": "A", "on": false, "chrono": true}],
		"gates": [{"x": 2920.0, "y": 280.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false}],
		"props": [{"kind": "orb", "p": Vector2(640, 1080)}, {"kind": "orb", "p": Vector2(1420, 960)}, {"kind": "orb", "p": Vector2(2280, 820)}],
		"decors": [
			{"kind": "gear", "x": 920.0, "y": 600.0, "scale": 1.4},
			{"kind": "gear", "x": 1760.0, "y": 520.0, "scale": 1.6},
			{"kind": "brazier", "x": 2960.0, "y": 520.0},
		],
	},
	{
		# VI: MONSOON HEADWIND REVERSE DELIVERY! ("Obstacle becomes Tool" — Baba Is You epiphany!)
		#     Plate A sits WEST behind a Relic Gate (x=540) opening Bell Gate A (x=3100).
		#     Aha!: In Cycle II (WEST HEADWIND), toss the light Drift LEFT so the headwind blows it across
		#     the West Relic Gate onto Plate A! Then ride Cycle III's East Tailwind across the canyon!
		"name": "계절풍의 수로", "chapter": "VI", "track": "campaign", "wing": 0,
		"env": "MONSOON", "theme": 2, "backdrop": 2, "bell_mode": "ANY", "has_pulley": false, "par": 2,
		"size": Vector2(3600, 1380), "water": [1480.0, 1480.0, 1480.0],
		"spawn": Vector2(740, 960), "bell": Vector2(3320, 445),
		"ledges": [
			[-20.0, 1180.0, 960.0, 1440.0],
			[-20.0, 560.0, 720.0, 766.0],     # Sealed ceiling over West Relic Cage!
			[140.0, 190.0, 766.0, 960.0],     # Full-height West backstop stopping Drift right on Plate A!
			[1420.0, 1840.0, 1020.0, 1440.0],
			[2180.0, 2600.0, 740.0, 1440.0],
			[2960.0, 3620.0, 520.0, 1440.0],
			[3100.0, 3160.0, 0.0, 280.0],
		],
		"relic_gates": [{"x": 528.0, "y": 766.0, "w": 32.0, "h": 194.0, "ch": ""}],
		"plates": [{"x": 310.0, "y": 960.0, "w": 220.0, "ch": "A", "min_mass": 0.10}],
		"gates": [{"x": 3100.0, "y": 280.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false}],
		"props": [{"kind": "drift", "p": Vector2(920, 960)}, {"kind": "hover", "p": Vector2(1620, 1020)}],
		"zones": [
			{"kind": "updraft", "rect": Rect2(1820, 320, 380, 960), "min_cycle": 2},
			{"kind": "gale", "rect": Rect2(2040, 180, 1200, 420), "min_cycle": 2},
		],
		"decors": [
			{"kind": "banner", "x": 860.0, "y": 720.0},
			{"kind": "banner", "x": 2380.0, "y": 500.0},
			{"kind": "brazier", "x": 3240.0, "y": 520.0},
		],
	},

	# ----------------------- WING 1 · 교차 (VII ~ XII) -----------------------
	{
		# VII: Sunken Cathedral — Stillstone pins Drift underwater; move Stillstone onto dry Plate A in Cycle I
		#      so Drift floats freely up on the Cycle III rising flood AND Stillstone persists underwater keeping Gate A open!
		"name": "침수된 대성당", "chapter": "VII", "track": "campaign", "wing": 1,
		"env": "TIDE", "theme": 9, "backdrop": 4, "bell_mode": "ANY", "has_pulley": false, "par": 2,
		"size": Vector2(3600, 1420), "water": [1260.0, 960.0, 740.0],
		"spawn": Vector2(220, 680), "bell": Vector2(3320, 465),
		"ledges": [
			[-20.0, 620.0, 680.0, 1480.0],
			[620.0, 2600.0, 1180.0, 1480.0],
			[2600.0, 3620.0, 540.0, 1480.0],
			[2740.0, 2800.0, 0.0, 300.0],
		],
		"plates": [{"x": 2240.0, "y": 1180.0, "w": 170.0, "ch": "A", "min_mass": 0.9}],
		"gates": [{"x": 2740.0, "y": 300.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false}],
		"props": [{"kind": "drift", "p": Vector2(1380, 1180)}, {"kind": "stillstone", "p": Vector2(1380, 1122)}, {"kind": "orb", "p": Vector2(440, 680)}],
		"decors": [
			{"kind": "brazier", "x": 160.0, "y": 680.0},
			{"kind": "pillar", "x": 1720.0, "y": 1180.0, "scale": 1.6},
			{"kind": "banner", "x": 2920.0, "y": 320.0},
			{"kind": "statue", "x": 3440.0, "y": 540.0},
		],
	},
	{
		# VIII: INVERTED AIRLOCK DEBUT! — Pulley + Plate A controls Gate A1 (normal) AND Gate A2 (inverted!)
		#       Leaving Anvil on Plate A opens Gate A1 but SLAMS Gate A2 SHUT!
		#       Aha!: An Echo must step ON Plate A to let you past A1, then step OFF Plate A so A2 re-opens!
		"name": "시계탑의 이중 분기", "chapter": "VIII", "track": "campaign", "wing": 1,
		"env": "CALM", "theme": 1, "backdrop": 1, "bell_mode": "ANY", "has_pulley": true,
		"pulley": {"lx": 620.0, "ly": 660.0, "rx": 1340.0, "ry": 1060.0, "travel": 400.0, "w": 224.0},
		"par": 1,
		"size": Vector2(3600, 1460), "water": [1560.0, 1560.0, 1560.0],
		"spawn": Vector2(240, 1060), "bell": Vector2(3280, 445),
		"ledges": [
			[-20.0, 1580.0, 1060.0, 1520.0],
			[-20.0, 420.0, 660.0, 720.0],
			[1540.0, 2600.0, 660.0, 710.0],
			[2820.0, 3620.0, 520.0, 1520.0],
			[2240.0, 2300.0, 0.0, 420.0],
			[2960.0, 3020.0, 0.0, 280.0],
		],
		"plates": [{"x": 1920.0, "y": 660.0, "w": 130.0, "ch": "A", "min_mass": 0.25}],
		"gates": [
			{"x": 2240.0, "y": 420.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
			{"x": 2960.0, "y": 280.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": true},
		],
		"crumbles": [{"x1": 2610.0, "x2": 2810.0, "y": 610.0, "h": 28.0}],
		"props": [{"kind": "anvil", "p": Vector2(400, 1060)}, {"kind": "stillstone", "p": Vector2(920, 1060)}],
		"decors": [{"kind": "gear", "x": 980.0, "y": 480.0, "scale": 1.6}, {"kind": "gear", "x": 1960.0, "y": 960.0, "scale": 1.5}, {"kind": "brazier", "x": 3120.0, "y": 520.0}],
	},
	{
		# IX: PHASE HEAVY-PIN + BUOYANT ELEVATOR! (Fixed zero-puzzle free win!)
		#     Crate 1 starts PINNED beneath a Heavy Anvil (2.2) — hitting R at spawn does NOTHING!
		#     Aha!: Pull the Anvil off Crate 1 in Cycle II -> Crate 1 rockets UP into Ceiling Plate A!
		#     AND Crate 2 (pinned or free at x=2320) lets you RIDE it straight up as a reverse-gravity elevator!
		"name": "부양하는 유물고", "chapter": "IX", "track": "campaign", "wing": 1,
		"env": "PHASE", "theme": 4, "backdrop": 6, "bell_mode": "ANY", "has_pulley": false, "par": 1,
		"size": Vector2(3480, 1480), "water": [1580.0, 1580.0, 1580.0],
		"spawn": Vector2(220, 1140), "bell": Vector2(3180, 385),
		"ledges": [
			[-20.0, 2600.0, 1140.0, 1540.0],
			[1080.0, 1580.0, 580.0, 626.0],   # Ceiling sensor shelf!
			[2600.0, 3500.0, 460.0, 1540.0],
			[2740.0, 2800.0, 0.0, 220.0],
		],
		"plates": [{"x": 1340.0, "y": 626.0, "w": 170.0, "ch": "A", "min_mass": 0.25, "ceiling": true}],
		"gates": [{"x": 2740.0, "y": 220.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false}],
		"bounce_pads": [{"x": 2420.0, "y": 1140.0, "vx": 180.0, "vy": -1200.0}],
		"props": [
			{"kind": "crate", "p": Vector2(1340, 1140)},
			{"kind": "anvil", "p": Vector2(1340, 1076)}, # Heavy Anvil PINNING Crate (h=64) down until lifted!
			{"kind": "crate", "p": Vector2(2160, 1140)}, # Second Buoyant Elevator Crate!
		],
		"decors": [{"kind": "brazier", "x": 360.0, "y": 1140.0}, {"kind": "pillar", "x": 1920.0, "y": 1140.0, "scale": 1.6}],
	},
	{
		# X: DUAL-AND GATE DEBUT (`A+B`)! — Final Gate requires Plate A AND Chrono-Lever B SIMULTANEOUSLY!
		"name": "이중 봉인의 서고", "chapter": "X", "track": "campaign", "wing": 1,
		"env": "CALM", "theme": 6, "backdrop": 7, "bell_mode": "ANY", "has_pulley": false, "par": 2,
		"size": Vector2(3720, 1460), "water": [1560.0, 1560.0, 1560.0],
		"spawn": Vector2(220, 1120), "bell": Vector2(3420, 505),
		"ledges": [
			[-20.0, 1980.0, 1120.0, 1520.0],
			[1980.0, 2680.0, 1300.0, 1520.0],
			[2680.0, 3740.0, 580.0, 1520.0],
			[1160.0, 1220.0, 0.0, 880.0],
			[2860.0, 2920.0, 0.0, 340.0],
		],
		"plates": [{"x": 760.0, "y": 1120.0, "w": 130.0, "ch": "A", "min_mass": 0.25}],
		"levers": [{"x": 1680.0, "y": 1120.0, "ch": "B", "on": false, "chrono": true}],
		"gates": [
			{"x": 1160.0, "y": 880.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
			{"x": 2860.0, "y": 340.0, "w": 60.0, "h": 240.0, "ch": "A+B", "inverted": false},
		],
		"bounce_pads": [{"x": 1860.0, "y": 1120.0, "vx": 420.0, "vy": -1150.0}, {"x": 2520.0, "y": 1300.0, "vx": 220.0, "vy": -1250.0}],
		"hazards": [{"x": 2020.0, "y": 1270.0, "w": 410.0, "h": 30.0}],
		"props": [{"kind": "hover", "p": Vector2(1460, 1120)}],
		"decors": [{"kind": "brazier", "x": 360.0, "y": 1120.0}, {"kind": "banner", "x": 3180.0, "y": 380.0}],
	},
	{
		# XI: FROST UNDERWATER SEAL! — Plate A sits at the BOTTOM OF THE LAKE (y=1240, under water_y=1080)!
		#     If you skip straight to Cycle III, water freezes SOLID over Plate A sealing it off!
		#     Aha!: Drop the Stillstone (mass=1.4, persistent!) into the unfrozen water in Cycle I/II so it sinks
		#     onto submerged Plate A and PERSISTS beneath the frozen ice in Cycle III!
		"name": "빙결된 용광로", "chapter": "XI", "track": "campaign", "wing": 1,
		"env": "FROST", "theme": 8, "backdrop": 5, "bell_mode": "ANY", "has_pulley": false, "par": 2,
		"size": Vector2(3680, 1420), "water": [1080.0, 1080.0, 1080.0],
		"spawn": Vector2(220, 960), "bell": Vector2(3380, 565),
		"ledges": [
			[-20.0, 820.0, 960.0, 1480.0],
			[820.0, 2240.0, 1240.0, 1480.0],  # Submerged lakebed (160px below water_y=1080!)
			[2240.0, 3700.0, 640.0, 1480.0],
			[2920.0, 2980.0, 0.0, 400.0],
		],
		"plates": [{"x": 1100.0, "y": 1240.0, "w": 240.0, "ch": "A", "min_mass": 0.9}],
		"gates": [{"x": 2920.0, "y": 400.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false}],
		"bounce_pads": [{"x": 2080.0, "y": 1080.0, "vx": 220.0, "vy": -1150.0}],
		"props": [{"kind": "stillstone", "p": Vector2(560, 960)}, {"kind": "crate", "p": Vector2(400, 960)}],
		"decors": [{"kind": "brazier", "x": 180.0, "y": 960.0}, {"kind": "chain", "x": 1700.0, "y": 0.0, "scale": 1.8}],
	},
	{
		# XII: Vertical Chrono-Snap Spire — Sealed Summit Gate + Chrono-Lever tucked in the low eastern alcove!
		"name": "별빛의 수직탑", "chapter": "XII", "track": "campaign", "wing": 1,
		"env": "DILATE", "theme": 7, "backdrop": 6, "bell_mode": "ANY", "has_pulley": false, "par": 1,
		"size": Vector2(2840, 1680), "water": [1780.0, 1780.0, 1780.0],
		"spawn": Vector2(360, 1460), "bell": Vector2(1540, 325),
		"ledges": [
			[-20.0, 2860.0, 1460.0, 1760.0],
			[1640.0, 2600.0, 1140.0, 1190.0],
			[340.0, 1240.0, 820.0, 870.0],
			[1080.0, 1820.0, 400.0, 450.0],
			[1360.0, 1420.0, 0.0, 160.0],     # Sealed Summit Gate wall!
			[2540.0, 2860.0, 1140.0, 1210.0], # Overhang creating deep Chrono-Lever dead-end pit
		],
		"levers": [{"x": 2680.0, "y": 1460.0, "ch": "A", "on": false, "chrono": true}],
		"gates": [{"x": 1360.0, "y": 160.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false}],
		"bounce_pads": [
			{"x": 2260.0, "y": 1460.0, "vx": -180.0, "vy": -1140.0},
			{"x": 1820.0, "y": 1140.0, "vx": -380.0, "vy": -1100.0},
			{"x": 960.0, "y": 820.0, "vx": 300.0, "vy": -1180.0},
		],
		"props": [{"kind": "hover", "p": Vector2(960, 1460)}, {"kind": "orb", "p": Vector2(1480, 1460)}],
		"decors": [{"kind": "brazier", "x": 200.0, "y": 1460.0}, {"kind": "brazier", "x": 1180.0, "y": 400.0}, {"kind": "statue", "x": 1700.0, "y": 400.0}],
	},

	# ----------------------- WING 2 · 역설 (XIII ~ XVIII) -----------------------
	{
		# XIII: TRUE DOUBLE AIRLOCK PARADOX! (ZERO rocks! 100% pure Echo timing or Echo-Throw!)
		#       Plate A opens Gate A1 (x=1480) AND SLAMS SHUT Inverted Gate A2 (x=2180)!
		#       Echo must step ON Plate A so you enter the airlock -> flip Chrono-Lever B (x=1820) ->
		#       Echo steps OFF Plate A (or you hijack/throw Echo!) so Gate A2 opens to the Bell!
		"name": "역설의 수문", "chapter": "XIII", "track": "campaign", "wing": 2,
		"env": "CALM", "theme": 3, "backdrop": 0, "bell_mode": "ANY", "has_pulley": false, "par": 1,
		"size": Vector2(3680, 1440), "water": [1540.0, 1540.0, 1540.0],
		"spawn": Vector2(220, 1080), "bell": Vector2(3380, 565),
		"ledges": [
			[-20.0, 2600.0, 1080.0, 1500.0],
			[2600.0, 3700.0, 640.0, 1500.0],
			[1480.0, 1540.0, 0.0, 840.0],
			[2180.0, 2240.0, 0.0, 840.0],
			[2920.0, 2980.0, 0.0, 400.0],
		],
		"plates": [{"x": 860.0, "y": 1080.0, "w": 140.0, "ch": "A", "min_mass": 0.25}],
		"levers": [{"x": 1840.0, "y": 1080.0, "ch": "B", "on": false, "chrono": true}],
		"gates": [
			{"x": 1480.0, "y": 840.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
			{"x": 2180.0, "y": 840.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": true},
			{"x": 2920.0, "y": 400.0, "w": 60.0, "h": 240.0, "ch": "B", "inverted": false},
		],
		"bounce_pads": [{"x": 2440.0, "y": 1080.0, "vx": 180.0, "vy": -1200.0}],
		"props": [],
		"decors": [{"kind": "brazier", "x": 360.0, "y": 1080.0}, {"kind": "statue", "x": 3520.0, "y": 640.0}],
	},
	{
		# XIV: MONSOON CANYON REVERSE RELIC DELIVERY + DUAL-AND GATE!
		"name": "역풍의 협곡", "chapter": "XIV", "track": "campaign", "wing": 2,
		"env": "MONSOON", "theme": 2, "backdrop": 2, "bell_mode": "PERSON", "has_pulley": false, "par": 2,
		"size": Vector2(4000, 1460), "water": [1560.0, 1560.0, 1560.0],
		"spawn": Vector2(680, 960), "bell": Vector2(3680, 465),
		"ledges": [
			[-20.0, 1080.0, 960.0, 1520.0],
			[-20.0, 520.0, 720.0, 766.0],     # West Relic Cage roof
			[120.0, 170.0, 766.0, 960.0],     # Full-height West backstop
			[1440.0, 1980.0, 1080.0, 1520.0],
			[2360.0, 2940.0, 760.0, 1520.0],
			[3360.0, 4020.0, 540.0, 1520.0],
			[3460.0, 3520.0, 0.0, 300.0],
		],
		"relic_gates": [{"x": 488.0, "y": 766.0, "w": 32.0, "h": 194.0, "ch": ""}],
		"plates": [{"x": 290.0, "y": 960.0, "w": 210.0, "ch": "A", "min_mass": 0.10}],
		"levers": [{"x": 2620.0, "y": 760.0, "ch": "B", "on": false, "chrono": true}],
		"gates": [{"x": 3460.0, "y": 300.0, "w": 60.0, "h": 240.0, "ch": "A+B", "inverted": false}],
		"crumbles": [{"x1": 1100.0, "x2": 1410.0, "y": 990.0, "h": 28.0}],
		"zones": [
			{"kind": "updraft", "rect": Rect2(1980, 280, 400, 1060), "min_cycle": 1},
			{"kind": "gale", "rect": Rect2(2200, 180, 1500, 460), "min_cycle": 2},
		],
		"props": [{"kind": "drift", "p": Vector2(860, 960)}, {"kind": "hover", "p": Vector2(1660, 1080)}],
		"decors": [{"kind": "banner", "x": 780.0, "y": 720.0}, {"kind": "brazier", "x": 3560.0, "y": 540.0}],
	},
	{
		# XV: DUAL RELIC GATES + A+B AND GATE! — Throw Anvil through Relic Gate 1 (Plate A) AND Crate through Relic Gate 2 (Plate B)!
		"name": "두 겹의 창살", "chapter": "XV", "track": "campaign", "wing": 2,
		"env": "CALM", "theme": 8, "backdrop": 5, "bell_mode": "ANY", "has_pulley": false, "par": 1,
		"size": Vector2(3640, 1420), "water": [1520.0, 1520.0, 1520.0],
		"spawn": Vector2(220, 1080), "bell": Vector2(3340, 565),
		"ledges": [
			[-20.0, 2400.0, 1080.0, 1480.0],
			[680.0, 2560.0, 820.0, 868.0],
			[2400.0, 3660.0, 640.0, 1480.0],
			[1480.0, 1530.0, 980.0, 1080.0],  # Backstop for Cage 1 (Plate A)
			[2240.0, 2290.0, 980.0, 1080.0],  # Backstop for Cage 2 (Plate B)
			[2740.0, 2800.0, 0.0, 400.0],
		],
		"relic_gates": [
			{"x": 1020.0, "y": 868.0, "w": 32.0, "h": 212.0, "ch": ""},
			{"x": 1820.0, "y": 868.0, "w": 32.0, "h": 212.0, "ch": ""},
		],
		"plates": [
			{"x": 1310.0, "y": 1080.0, "w": 220.0, "ch": "A", "min_mass": 1.5},
			{"x": 2080.0, "y": 1080.0, "w": 220.0, "ch": "B", "min_mass": 0.25},
		],
		"gates": [{"x": 2740.0, "y": 400.0, "w": 60.0, "h": 240.0, "ch": "A+B", "inverted": false}],
		"bounce_pads": [{"x": 480.0, "y": 1080.0, "vx": 220.0, "vy": -990.0}],
		"props": [
			{"kind": "anvil", "p": Vector2(820, 1080)},
			{"kind": "crate", "p": Vector2(1660, 1080)},
		],
		"decors": [{"kind": "brazier", "x": 180.0, "y": 1080.0}, {"kind": "chain", "x": 1460.0, "y": 0.0, "scale": 1.8}],
	},
	{
		# XVI: FROZEN TIDE LABYRINTH — Underwater Stillstone (Plate A at y=1180) + Frozen-Surface Echo (Plate B at y=820) -> A+B Gate!
		"name": "얼어붙은 종유동", "chapter": "XVI", "track": "campaign", "wing": 2,
		"env": "FROST", "theme": 9, "backdrop": 4, "bell_mode": "ANY", "has_pulley": false, "par": 2,
		"size": Vector2(3800, 1520), "water": [1160.0, 960.0, 820.0],
		"spawn": Vector2(220, 740), "bell": Vector2(3480, 505),
		"ledges": [
			[-20.0, 760.0, 740.0, 1580.0],
			[1540.0, 2060.0, 1180.0, 1580.0],
			[2840.0, 3820.0, 580.0, 1580.0],
			[3040.0, 3100.0, 0.0, 340.0],
		],
		"plates": [
			{"x": 1800.0, "y": 1180.0, "w": 200.0, "ch": "A", "min_mass": 1.0},
			{"x": 2540.0, "y": 820.0, "w": 160.0, "ch": "B", "min_mass": 0.25},
		],
		"gates": [{"x": 3040.0, "y": 340.0, "w": 60.0, "h": 240.0, "ch": "A+B", "inverted": false}],
		"bounce_pads": [{"x": 2700.0, "y": 820.0, "vx": 220.0, "vy": -1000.0}],
		"props": [{"kind": "stillstone", "p": Vector2(560, 740)}, {"kind": "drift", "p": Vector2(1680, 1180)}],
		"decors": [{"kind": "pillar", "x": 1160.0, "y": 1160.0, "scale": 1.8}, {"kind": "brazier", "x": 3280.0, "y": 580.0}],
	},
	{
		# XVII: TRIPLE-TIER CLOCKWORK — Pulley + Left Chrono-Lever B + Upper Airlock Plate A -> A+B Gate!
		"name": "삼층 톱니의 방", "chapter": "XVII", "track": "campaign", "wing": 2,
		"env": "CALM", "theme": 1, "backdrop": 1, "bell_mode": "ANY", "has_pulley": true,
		"pulley": {"lx": 720.0, "ly": 740.0, "rx": 1460.0, "ry": 1220.0, "travel": 460.0, "w": 228.0},
		"par": 2,
		"size": Vector2(3800, 1600), "water": [1700.0, 1700.0, 1700.0],
		"spawn": Vector2(240, 1220), "bell": Vector2(3480, 405),
		"ledges": [
			[-20.0, 1740.0, 1220.0, 1680.0],
			[-20.0, 520.0, 740.0, 800.0],
			[1680.0, 2660.0, 760.0, 810.0],
			[2960.0, 3820.0, 480.0, 1680.0],
			[2480.0, 2540.0, 0.0, 520.0],
			[3140.0, 3200.0, 0.0, 240.0],
		],
		"plates": [{"x": 2020.0, "y": 760.0, "w": 130.0, "ch": "A", "min_mass": 0.25}],
		"levers": [{"x": 180.0, "y": 740.0, "ch": "B", "on": false, "chrono": true}],
		"gates": [
			{"x": 2480.0, "y": 520.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
			{"x": 3140.0, "y": 240.0, "w": 60.0, "h": 240.0, "ch": "A+B", "inverted": false},
		],
		"bounce_pads": [{"x": 2800.0, "y": 760.0, "vx": 220.0, "vy": -1080.0}],
		"props": [{"kind": "stillstone", "p": Vector2(460, 1220)}, {"kind": "anvil", "p": Vector2(1060, 1220)}],
		"decors": [{"kind": "gear", "x": 1100.0, "y": 560.0, "scale": 1.8}, {"kind": "gear", "x": 2160.0, "y": 1120.0, "scale": 1.6}],
	},
	{
		# XVIII: TRUE RESCUE LANTERN PARADOX!
		#        Lantern-Bearer (Cycle I) faces a wide sealed chasm + locked Gate A!
		#        Bounce Pad is behind a wall; Cycle II must lock a Hover Core mid-chasm beneath Cycle I's jump
		#        (or carry & throw Cycle I across!) AND race ahead to open Gate A for Cycle I!
		"name": "등불의 분기점", "chapter": "XVIII", "track": "campaign", "wing": 2,
		"env": "GRAVITY", "theme": 5, "backdrop": 3, "bell_mode": "RESCUE", "has_pulley": false, "par": 1,
		"size": Vector2(3800, 1480), "water": [1400.0, 1400.0, 1400.0],
		"spawn": Vector2(220, 960), "bell": Vector2(3480, 565),
		"ledges": [
			[-20.0, 1240.0, 960.0, 1540.0],
			[1760.0, 3820.0, 640.0, 1540.0],
			[2580.0, 2640.0, 0.0, 400.0],
		],
		"plates": [{"x": 1060.0, "y": 960.0, "w": 130.0, "ch": "A", "min_mass": 0.25}],
		"levers": [{"x": 2160.0, "y": 640.0, "ch": "B", "on": false, "chrono": true}],
		"gates": [{"x": 2580.0, "y": 400.0, "w": 60.0, "h": 240.0, "ch": "A+B", "inverted": false}],
		"props": [{"kind": "hover", "p": Vector2(780, 960)}, {"kind": "orb", "p": Vector2(540, 960)}],
		"decors": [{"kind": "brazier", "x": 380.0, "y": 960.0}, {"kind": "statue", "x": 1920.0, "y": 640.0}, {"kind": "brazier", "x": 3240.0, "y": 640.0}],
	},

	# ----------------------- WING 3 · 금역 (XIX ~ XXIV) -----------------------
	{
		# XIX: DUAL PHASE CEILING `A+B` SYNTHESIS! (Fixed zero-puzzle free win!)
		#      Crate 1 is PINNED under Heavy Anvil below Ceiling Plate A;
		#      Crate 2 must be THROWN THROUGH RELIC GATE into the sealed ceiling chamber below Ceiling Plate B!
		#      In Cycle II, BOTH Crates float up to seal A+B!
		"name": "반전된 서고의 심장", "chapter": "XIX", "track": "campaign", "wing": 3,
		"env": "PHASE", "theme": 6, "backdrop": 7, "bell_mode": "ANY", "has_pulley": false, "par": 2,
		"size": Vector2(3920, 1560), "water": [1660.0, 1660.0, 1660.0],
		"spawn": Vector2(240, 1200), "bell": Vector2(3600, 405),
		"ledges": [
			[-20.0, 2900.0, 1200.0, 1620.0],
			[1280.0, 1840.0, 560.0, 610.0],   # Ceiling Shelf A
			[2060.0, 2580.0, 560.0, 610.0],   # Ceiling Shelf B (above Relic Cage!)
			[2500.0, 2550.0, 1100.0, 1200.0], # Backstop stopping thrown Crate 2 right under Ceiling Plate B!
			[2900.0, 3940.0, 480.0, 1620.0],
			[3140.0, 3200.0, 0.0, 240.0],
		],
		"relic_gates": [{"x": 2060.0, "y": 610.0, "w": 32.0, "h": 590.0, "ch": ""}],
		"plates": [
			{"x": 1560.0, "y": 610.0, "w": 180.0, "ch": "A", "min_mass": 0.25, "ceiling": true},
			{"x": 2320.0, "y": 610.0, "w": 200.0, "ch": "B", "min_mass": 0.25, "ceiling": true},
		],
		"gates": [{"x": 3140.0, "y": 240.0, "w": 60.0, "h": 240.0, "ch": "A+B", "inverted": false}],
		"bounce_pads": [{"x": 2740.0, "y": 1200.0, "vx": 180.0, "vy": -1280.0}],
		"props": [
			{"kind": "crate", "p": Vector2(1560, 1200)},
			{"kind": "anvil", "p": Vector2(1560, 1136)}, # Pins Crate 1 (h=64)!
			{"kind": "crate", "p": Vector2(960, 1200)},  # Throw through Relic Gate to float into Ceiling Plate B!
		],
		"decors": [{"kind": "brazier", "x": 380.0, "y": 1200.0}, {"kind": "pillar", "x": 1880.0, "y": 1200.0, "scale": 1.8}],
	},
	{
		# XX: DILATED CHRONO ABYSS — Plunge into a deep amber well for Chrono-Lever A, Rewind-Snap out,
		#     then pass an Inverted Airlock B before the Bell!
		"name": "느려진 시계의 진자", "chapter": "XX", "track": "campaign", "wing": 3,
		"env": "DILATE", "theme": 7, "backdrop": 6, "bell_mode": "ANY", "has_pulley": false, "par": 2,
		"size": Vector2(4000, 1640), "water": [1740.0, 1740.0, 1740.0],
		"spawn": Vector2(240, 1280), "bell": Vector2(3680, 405),
		"ledges": [
			[-20.0, 820.0, 1280.0, 1700.0],
			[1220.0, 1720.0, 1080.0, 1700.0],
			[1720.0, 2140.0, 1500.0, 1700.0], # Deep Dilated Chrono-Abyss!
			[2140.0, 2680.0, 840.0, 1700.0],
			[3120.0, 4020.0, 480.0, 1700.0],
			[3280.0, 3340.0, 0.0, 240.0],
		],
		"levers": [{"x": 1930.0, "y": 1500.0, "ch": "A", "on": false, "chrono": true}],
		"plates": [{"x": 2440.0, "y": 840.0, "w": 130.0, "ch": "B", "min_mass": 0.25}],
		"gates": [{"x": 3280.0, "y": 240.0, "w": 60.0, "h": 240.0, "ch": "A+B", "inverted": false}],
		"props": [{"kind": "orb", "p": Vector2(680, 1280)}, {"kind": "orb", "p": Vector2(1580, 1080)}, {"kind": "hover", "p": Vector2(2560, 840)}],
		"decors": [{"kind": "brazier", "x": 3500.0, "y": 480.0}, {"kind": "chain", "x": 1930.0, "y": 0.0, "scale": 2.0}],
	},
	{
		# XXI: ETERNAL FROST FOUNDRY SYNTHESIS — Underwater Stillstone (Plate A at y=1260) + Ice-Slide Anvil
		#      through Relic Gate (Plate B at y=920) -> A+B Gate!
		"name": "영구동토의 주조실", "chapter": "XXI", "track": "campaign", "wing": 3,
		"env": "FROST", "theme": 8, "backdrop": 5, "bell_mode": "ANY", "has_pulley": false, "par": 2,
		"size": Vector2(4000, 1540), "water": [1160.0, 1040.0, 920.0],
		"spawn": Vector2(240, 1020), "bell": Vector2(3680, 505),
		"ledges": [
			[-20.0, 920.0, 1020.0, 1600.0],
			[920.0, 1560.0, 1260.0, 1600.0],  # Submerged bed for Plate A!
			[1960.0, 2900.0, 680.0, 726.0],   # Upper catwalk above Relic Gate!
			[2840.0, 2890.0, 820.0, 920.0],   # Ice backstop for sliding Anvil!
			[3040.0, 4020.0, 580.0, 1600.0],
			[3280.0, 3340.0, 0.0, 340.0],
		],
		"relic_gates": [{"x": 2080.0, "y": 726.0, "w": 32.0, "h": 194.0, "ch": ""}],
		"plates": [
			{"x": 1240.0, "y": 1260.0, "w": 240.0, "ch": "A", "min_mass": 0.9},
			{"x": 2660.0, "y": 920.0, "w": 260.0, "ch": "B", "min_mass": 1.5},
		],
		"gates": [{"x": 3280.0, "y": 340.0, "w": 60.0, "h": 240.0, "ch": "A+B", "inverted": false}],
		"bounce_pads": [{"x": 1820.0, "y": 920.0, "vx": 220.0, "vy": -960.0}],
		"props": [{"kind": "stillstone", "p": Vector2(740, 1020)}, {"kind": "anvil", "p": Vector2(520, 1020)}],
		"decors": [{"kind": "pillar", "x": 1480.0, "y": 920.0, "scale": 1.8}, {"kind": "brazier", "x": 3500.0, "y": 580.0}],
	},
	{
		# XXII: TIDE RAFT RESCUE! — Cycle I Lantern-Bearer walks down onto the Stillstone-pinned Drift raft
		#       and would DROWN on the rising flood UNLESS Cycle II lifts Stillstone off the Drift onto Plate A!
		"name": "수몰된 성가의 증인", "chapter": "XXII", "track": "campaign", "wing": 3,
		"env": "TIDE", "theme": 9, "backdrop": 4, "bell_mode": "RESCUE", "has_pulley": false, "par": 2,
		"size": Vector2(4000, 1600), "water": [1420.0, 1080.0, 820.0],
		"spawn": Vector2(240, 740), "bell": Vector2(3680, 485),
		"ledges": [
			[-20.0, 780.0, 740.0, 1660.0],
			[780.0, 2940.0, 1340.0, 1660.0],
			[2940.0, 4020.0, 560.0, 1660.0],
			[3180.0, 3240.0, 0.0, 320.0],
		],
		"plates": [{"x": 2420.0, "y": 1340.0, "w": 200.0, "ch": "A", "min_mass": 0.9}],
		"levers": [{"x": 3040.0, "y": 560.0, "ch": "B", "on": false, "chrono": true}],
		"gates": [{"x": 3180.0, "y": 320.0, "w": 60.0, "h": 240.0, "ch": "A+B", "inverted": false}],
		"props": [{"kind": "drift", "p": Vector2(1580, 1340)}, {"kind": "stillstone", "p": Vector2(1580, 1282)}, {"kind": "hover", "p": Vector2(560, 740)}],
		"decors": [{"kind": "brazier", "x": 180.0, "y": 740.0}, {"kind": "statue", "x": 3840.0, "y": 560.0}],
	},
	{
		# XXIII: GRAND MONSOON BELFRY — Pulley + Inverted Airlock A + Chrono-Lever B -> Grand Wind Ascent!
		"name": "폭풍이 멎는 종루", "chapter": "XXIII", "track": "campaign", "wing": 3,
		"env": "MONSOON", "theme": 5, "backdrop": 2, "bell_mode": "ANY", "has_pulley": true,
		"pulley": {"lx": 840.0, "ly": 760.0, "rx": 1620.0, "ry": 1240.0, "travel": 440.0, "w": 228.0},
		"par": 2,
		"size": Vector2(4200, 1640), "water": [1740.0, 1740.0, 1740.0],
		"spawn": Vector2(240, 1240), "bell": Vector2(3880, 365),
		"ledges": [
			[-20.0, 1920.0, 1240.0, 1700.0],
			[-20.0, 620.0, 760.0, 820.0],
			[1880.0, 2760.0, 780.0, 830.0],
			[3380.0, 4220.0, 440.0, 1700.0],
			[2520.0, 2580.0, 0.0, 540.0],
			[3620.0, 3680.0, 0.0, 200.0],
		],
		"plates": [{"x": 2120.0, "y": 780.0, "w": 130.0, "ch": "A", "min_mass": 0.25}],
		"levers": [{"x": 220.0, "y": 760.0, "ch": "B", "on": false, "chrono": true}],
		"gates": [
			{"x": 2520.0, "y": 540.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
			{"x": 3620.0, "y": 200.0, "w": 60.0, "h": 240.0, "ch": "B", "inverted": false},
		],
		"zones": [
			{"kind": "updraft", "rect": Rect2(2760, 240, 620, 1200), "min_cycle": 1},
			{"kind": "gale", "rect": Rect2(2560, 140, 1400, 440), "min_cycle": 2},
		],
		"props": [{"kind": "stillstone", "p": Vector2(560, 1240)}, {"kind": "hover", "p": Vector2(2280, 780)}],
		"decors": [{"kind": "brazier", "x": 3680.0, "y": 440.0}, {"kind": "banner", "x": 3980.0, "y": 240.0}],
	},
	{
		# XXIV: FINAL ECLIPSE SANCTUM — IMPOSSIBLE TO SOLO!
		#       Combines ALL discoveries in ONE grand finale:
		#       1) Throw Heavy Anvil through Relic Gate (x=1040) onto Heavy Plate C (x=1260)
		#       2) Inverted Airlock A1 (x=2280) + A2 (x=2840, inverted!) requiring Echo step-on/step-off timing!
		#       3) Chrono-Lever B (x=3140) + Plate C open Final Dual-AND Sanctuary Gate (`B+C`, x=3360)
		#       4) RESCUE mode: Cycle I Lantern-Bearer must survive through ALL gates to strike the Final Bell!
		"name": "마지막 월식의 증언", "chapter": "XXIV", "track": "campaign", "wing": 3,
		"env": "GRAVITY", "theme": 5, "backdrop": 3, "bell_mode": "RESCUE", "has_pulley": false, "par": 2,
		"size": Vector2(4200, 1680), "water": [1600.0, 1600.0, 1600.0],
		"spawn": Vector2(240, 1140), "bell": Vector2(3880, 445),
		"ledges": [
			[-20.0, 1520.0, 1140.0, 1740.0],
			[980.0, 1520.0, 890.0, 936.0],    # Ceiling over Relic Cage C!
			[1420.0, 1470.0, 1040.0, 1140.0], # Backstop stopping thrown Anvil right on Plate C!
			[1760.0, 2980.0, 840.0, 1740.0],
			[3040.0, 4220.0, 520.0, 1740.0],
			[2280.0, 2340.0, 0.0, 600.0],
			[2840.0, 2900.0, 0.0, 600.0],
			[3360.0, 3420.0, 0.0, 280.0],
		],
		"relic_gates": [{"x": 1040.0, "y": 936.0, "w": 32.0, "h": 204.0, "ch": ""}],
		"plates": [
			{"x": 1270.0, "y": 1140.0, "w": 220.0, "ch": "C", "min_mass": 1.5},
			{"x": 1960.0, "y": 840.0, "w": 140.0, "ch": "A", "min_mass": 0.25},
		],
		"levers": [{"x": 3160.0, "y": 520.0, "ch": "B", "on": false, "chrono": true}],
		"gates": [
			{"x": 2280.0, "y": 600.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
			{"x": 2840.0, "y": 600.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": true},
			{"x": 3360.0, "y": 280.0, "w": 60.0, "h": 240.0, "ch": "B+C", "inverted": false},
		],
		"bounce_pads": [
			{"x": 860.0, "y": 1140.0, "vx": 320.0, "vy": -960.0},
			{"x": 2660.0, "y": 840.0, "vx": 420.0, "vy": -980.0},
		],
		"props": [{"kind": "anvil", "p": Vector2(680, 1140)}, {"kind": "hover", "p": Vector2(460, 1140)}],
		"decors": [
			{"kind": "brazier", "x": 380.0, "y": 1140.0},
			{"kind": "statue", "x": 2140.0, "y": 840.0},
			{"kind": "banner", "x": 3600.0, "y": 320.0},
			{"kind": "brazier", "x": 3740.0, "y": 520.0},
		],
	},
]
