extends RefCounted
# AGAIN v15.0 — 〈침묵의 공명기: 원음과 메아리의 역전〉
# True Single Unified Continuous World — 25 NON-OVERLAPPING, FLUSH edge-to-edge zones
# loaded simultaneously inside ONE global World instance!
#   Act I   (0~5)  : Upper Resonance Gallery (moving EAST -> Great Bell I, exits DOWN)
#   Quiet I (6)    : 정적의 공동 — puzzle-free hushed husk cathedral (15~25s breathing hall)
#   Act II  (7~11) : Sluice & Chladni Cistern (descending SOUTH -> Great Bell II, turns WEST)
#   Quiet II (12)  : 침수의 정적 — puzzle-free moonlight cistern corridor
#   Act III (13~18): Subterranean Mechanism (moving WEST -> Great Bell III, ascends NORTH)
#   Quiet III (19) : 메아리의 오르간실 — two-tier organ nave filled with silent husks
#   Act IV  (20~24): Fundamental Core & Rain Rift (ascending NORTH -> EAST into Zone 0!)
#
# Bidirectional exploration: ZERO room-wall clamps, staggered climbable footholds inside
# every vertical drop chute (5~9), S/DOWN descent inside every ascent chimney (16~20),
# and solved gates latch open behind you so you can walk forward AND backward seamlessly!

# 구역 편집 안내. origin은 전체 지도에서 이 방의 왼쪽 위 위치다. spawn, props, plates 등은
# 방 안의 상대 좌표로 적는다. ledges는 [왼쪽 x, 오른쪽 x, 위 y, 아래 y] 순서다.
# 발판과 문은 같은 ch로 연결한다. 투척 거리와 반발 감쇠는 world.gd에서 공통으로 조정한다.
const SECTORS = [
	# ==========================================================================
	# ACT I · UPPER RESONANCE GALLERY (Moving EAST)
	# ==========================================================================
	{
		# Zone 0: Live Title Chamber + Left Rain Rift Sightline + First Echo Plate (NO Bell!)
		"id": 0, "name": "침묵의 서곡", "mood": "upper", "erosion": 0.00, "has_bell": false,
		"origin": Vector2(0.0, 0.0), "size": Vector2(2000.0, 1000.0),
		"env": "CALM", "theme": 6, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "right", "water": [1120.0, 1120.0, 1120.0],
		"spawn": Vector2(620.0, 700.0), "bell": Vector2(-9999.0, -9999.0),
		"rain_shaft": Rect2(0.0, 0.0, 330.0, 700.0),
		"ledges": [
			[0.0, 220.0, 420.0, 1000.0],     # Far-west broken bridge facing Zone 21's Rain Rift
			[480.0, 1360.0, 700.0, 1000.0],  # Main chamber floor (unreachable from x=220!)
			[1360.0, 2000.0, 550.0, 1000.0], # 150px step meeting Zone 1 flush at gx=2000, gy=550!
			[1140.0, 1200.0, 0.0, 460.0],    # Wall above Gate A
		],
		"plates": [
			{"x": 880.0, "y": 700.0, "w": 130.0, "ch": "A", "min_mass": 0.25},
		],
		"gates": [
			{"x": 1140.0, "y": 460.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
		],
		"props": [],
		"decors": [
			{"kind": "brazier", "x": 540.0, "y": 700.0},
			{"kind": "pillar", "x": 760.0, "y": 700.0, "scale": 1.35},
			{"kind": "statue", "x": 1520.0, "y": 550.0},
			{"kind": "banner", "x": 1840.0, "y": 320.0},
		],
	},
	{
		# Zone 1: Mouse-aimed 460px Drop-to-500px Chasm Conversion + RelicGate Crate Throw
		"id": 1, "name": "낙하의 변환", "mood": "upper", "erosion": 0.04, "has_bell": false,
		"origin": Vector2(2000.0, 70.0), "size": Vector2(1960.0, 1060.0),
		"env": "CALM", "theme": 1, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "right", "water": [1220.0, 1220.0, 1220.0],
		"spawn": Vector2(110.0, 480.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[0.0, 460.0, 480.0, 1060.0],     # Entry cliff flush with Zone 0 global y=550
			[440.0, 960.0, 0.0, 370.0],      # Low lintel blocking direct jump/Echo Vault across chasm
			[460.0, 960.0, 940.0, 1060.0],   # Deep 460px conversion well -> mouse-aimed snap clears spikes!
			[960.0, 1960.0, 700.0, 1060.0],  # Far ledge 240px above well flush with Zone 2 at gy=770
			[1260.0, 1640.0, 460.0, 506.0],  # Ceiling over Relic Gate
			[1640.0, 1700.0, 0.0, 460.0],    # Wall above Gate A
		],
		"hazards": [
			{"x": 740.0, "y": 910.0, "w": 215.0, "h": 30.0},
		],
		"relic_gates": [
			{"x": 1280.0, "y": 506.0, "w": 32.0, "h": 194.0, "ch": "A"},
		],
		"plates": [
			{"x": 1510.0, "y": 700.0, "w": 190.0, "ch": "A", "min_mass": 0.25},
		],
		"gates": [
			{"x": 1640.0, "y": 460.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
		],
		"props": [
			{"kind": "crate", "p": Vector2(1140.0, 700.0)},
		],
		"decors": [
			{"kind": "brazier", "x": 260.0, "y": 480.0},
			{"kind": "gear", "x": 710.0, "y": 620.0, "scale": 1.35},
			{"kind": "chain", "x": 540.0, "y": 370.0, "scale": 1.1},
			{"kind": "brazier", "x": 1820.0, "y": 700.0},
		],
	},
	{
		# Zone 2: Chrono-Lever Rewind Escape + Hover Core over Spike Chasm
		"id": 2, "name": "되감기지 않는 결", "mood": "upper", "erosion": 0.09, "has_bell": false,
		"origin": Vector2(3960.0, 70.0), "size": Vector2(1960.0, 1160.0),
		"env": "CALM", "theme": 7, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "right", "water": [1320.0, 1320.0, 1320.0],
		"spawn": Vector2(110.0, 700.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[0.0, 680.0, 700.0, 1160.0],     # Entry flush with Zone 1 global y=770
			[680.0, 1140.0, 1040.0, 1160.0], # 340px Chrono-Well
			[1140.0, 1520.0, 980.0, 1160.0], # Spike chasm beneath Hover crossing
			[1520.0, 1960.0, 580.0, 1160.0], # Exit gallery flush with Zone 3 at gy=650
			[1680.0, 1740.0, 0.0, 340.0],    # Wall above Chrono Gate A
		],
		"levers": [
			{"x": 910.0, "y": 1040.0, "ch": "A", "on": false, "chrono": true},
		],
		"gates": [
			{"x": 1680.0, "y": 340.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
		],
		"hazards": [
			{"x": 1155.0, "y": 950.0, "w": 350.0, "h": 30.0},
		],
		"props": [
			{"kind": "hover", "p": Vector2(440.0, 700.0)},
		],
		"decors": [
			{"kind": "brazier", "x": 280.0, "y": 700.0},
			{"kind": "chain", "x": 910.0, "y": 0.0, "scale": 1.65},
			{"kind": "pillar", "x": 1570.0, "y": 580.0, "scale": 1.3},
			{"kind": "banner", "x": 1850.0, "y": 330.0},
		],
	},
	{
		# Zone 3: Pulley + Stillstone Shift-Anchor + Anvil RelicGate A+B Bootstrap
		"id": 3, "name": "정지석의 균형", "mood": "upper", "erosion": 0.14, "has_bell": false,
		"origin": Vector2(5920.0, -50.0), "size": Vector2(2040.0, 1160.0),
		"env": "CALM", "theme": 3, "bell_mode": "ANY", "has_pulley": true,
		"pulley": {"lx": 520.0, "ly": 540.0, "rx": 1020.0, "ry": 840.0, "travel": 280.0, "w": 216.0},
		"exit_dir": "right", "water": [1320.0, 1320.0, 1320.0],
		"spawn": Vector2(110.0, 700.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[0.0, 380.0, 700.0, 1160.0],     # Entry flush with Zone 2 global y=650
			[380.0, 1340.0, 860.0, 1160.0],  # Pulley pit floor
			[1120.0, 1340.0, 660.0, 706.0],  # Ceiling over Relic Cage
			[1260.0, 2040.0, 520.0, 1160.0], # High bridge flush with Zone 4 at gy=470
			[1740.0, 1800.0, 0.0, 280.0],    # Wall above Gate A+B
		],
		"relic_gates": [
			{"x": 1128.0, "y": 706.0, "w": 32.0, "h": 154.0, "ch": ""},
		],
		"plates": [
			{"x": 1230.0, "y": 860.0, "w": 140.0, "ch": "B", "min_mass": 1.5},
			{"x": 1480.0, "y": 520.0, "w": 150.0, "ch": "A", "min_mass": 0.9},
		],
		"gates": [
			{"x": 1740.0, "y": 280.0, "w": 60.0, "h": 240.0, "ch": "A+B", "inverted": false},
		],
		"props": [
			{"kind": "stillstone", "p": Vector2(260.0, 700.0)},
			{"kind": "anvil", "p": Vector2(180.0, 700.0)},
		],
		"decors": [
			{"kind": "gear", "x": 770.0, "y": 460.0, "scale": 1.45},
			{"kind": "brazier", "x": 1620.0, "y": 520.0},
			{"kind": "pillar", "x": 1910.0, "y": 520.0, "scale": 1.25},
		],
	},
	{
		# Zone 4: Pure Double Airlock (A1 + !A2) + Chrono-Lever B + Crumble over Spikes
		"id": 4, "name": "이중 밀폐문", "mood": "upper", "erosion": 0.19, "has_bell": false,
		"origin": Vector2(7960.0, -210.0), "size": Vector2(1960.0, 1080.0),
		"env": "CALM", "theme": 8, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "right", "water": [1260.0, 1260.0, 1260.0],
		"spawn": Vector2(110.0, 680.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[0.0, 820.0, 680.0, 1080.0],     # Entry flush with Zone 3 global y=470
			[820.0, 1060.0, 940.0, 1080.0],  # 260px Chrono-Pit
			[1060.0, 1280.0, 680.0, 1080.0], # Mid lock island
			[1280.0, 1580.0, 920.0, 1080.0], # Spike pit under Crumble bridge
			[1580.0, 1960.0, 680.0, 1080.0], # Exit corridor flush with Zone 5 at gy=470
			[640.0, 696.0, 0.0, 440.0],      # Wall above Gate A1
			[1200.0, 1256.0, 0.0, 440.0],    # Wall above Inverted Gate !A2
			[1660.0, 1716.0, 0.0, 440.0],    # Wall above Gate B
		],
		"plates": [
			{"x": 460.0, "y": 680.0, "w": 130.0, "ch": "A", "min_mass": 0.25},
		],
		"levers": [
			{"x": 940.0, "y": 940.0, "ch": "B", "on": false, "chrono": true},
		],
		"crumbles": [
			{"x1": 1280.0, "x2": 1580.0, "y": 680.0, "h": 28.0},
		],
		"hazards": [
			{"x": 1295.0, "y": 890.0, "w": 270.0, "h": 30.0},
		],
		"gates": [
			{"x": 640.0, "y": 440.0, "w": 56.0, "h": 240.0, "ch": "A", "inverted": false},
			{"x": 1200.0, "y": 440.0, "w": 56.0, "h": 240.0, "ch": "A", "inverted": true},
			{"x": 1660.0, "y": 440.0, "w": 56.0, "h": 240.0, "ch": "B", "inverted": false},
		],
		"props": [],
		"decors": [
			{"kind": "brazier", "x": 310.0, "y": 680.0},
			{"kind": "statue", "x": 1110.0, "y": 680.0},
			{"kind": "chain", "x": 940.0, "y": 0.0, "scale": 1.5},
			{"kind": "brazier", "x": 1820.0, "y": 680.0},
		],
	},
	{
		# Zone 5: ACT I LANDMARK — GREAT BELL I (WIND Updraft + Gale + Orb, exits DOWN gy=950)
		"id": 5, "name": "공명관의 대종", "mood": "upper", "erosion": 0.24, "has_bell": true,
		"origin": Vector2(9920.0, -210.0), "size": Vector2(2040.0, 1160.0),
		"env": "WIND", "theme": 2, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "down", "water": [1320.0, 1320.0, 1320.0],
		"spawn": Vector2(110.0, 680.0), "bell": Vector2(1640.0, 405.0),
		"ledges": [
			[0.0, 620.0, 680.0, 1160.0],     # Entry flush with Zone 4 global y=470
			[620.0, 1320.0, 860.0, 1160.0],  # Wind well floor
			[1320.0, 1840.0, 480.0, 1160.0], # Great Bell I balcony (drop chute x=1840..2010)
			[1420.0, 1480.0, 0.0, 240.0],    # Wall above Gate A
			[1790.0, 1846.0, 0.0, 240.0],    # Wall above Seal Gate
			[2010.0, 2040.0, 0.0, 1160.0],   # East chute wall
			# Bidirectional staggered return footholds inside drop chute
			[1948.0, 2010.0, 1025.0, 1047.0],
			[1840.0, 1902.0, 890.0, 912.0],
			[1948.0, 2010.0, 755.0, 777.0],
			[1840.0, 1902.0, 620.0, 642.0],
		],
		"plates": [
			{"x": 960.0, "y": 860.0, "w": 160.0, "ch": "A", "min_mass": 0.25},
		],
		"gates": [
			{"x": 1420.0, "y": 240.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
		],
		"zones": [
			{"kind": "updraft", "rect": Rect2(640.0, 220.0, 460.0, 660.0), "min_cycle": 1},
			{"kind": "gale", "rect": Rect2(820.0, 150.0, 880.0, 300.0), "min_cycle": 2},
		],
		"seal_gate": {"x": 1790.0, "y": 240.0, "w": 56.0, "h": 240.0, "ch": "SEAL", "inverted": false},
		"props": [
			{"kind": "orb", "p": Vector2(340.0, 680.0)},
		],
		"decors": [
			{"kind": "pillar", "x": 480.0, "y": 680.0, "scale": 1.35},
			{"kind": "banner", "x": 1540.0, "y": 260.0},
			{"kind": "brazier", "x": 1710.0, "y": 480.0},
		],
	},

	# ==========================================================================
	# QUIET HALL I · 침묵의 회랑 · 원경의 등불 (4,280px Exploration Set-Piece!)
	# ==========================================================================
	{
		"id": 6, "name": "침묵의 회랑", "mood": "cistern", "erosion": 0.26, "has_bell": false, "quiet": true,
		"origin": Vector2(11600.0, 950.0), "size": Vector2(4280.0, 1120.0),
		"env": "CALM", "theme": 6, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "down", "water": [1400.0, 1400.0, 1400.0],
		"spawn": Vector2(245.0, 680.0), "bell": Vector2(-9999.0, -9999.0),
		"distant_lantern": true,
		"puddles": [Rect2(1300.0, 792.0, 1240.0, 12.0)],
		"overlook": Rect2(3150.0, 420.0, 480.0, 280.0),
		"ledges": [
			[0.0, 160.0, 0.0, 1120.0],        # West outer wall sealing left of Zone 5 chute
			[0.0, 1080.0, 680.0, 1120.0],     # Landing terrace
			[1080.0, 1280.0, 740.0, 1120.0],  # Step down into hushed flooded nave
			[1280.0, 2560.0, 800.0, 1120.0],  # Flooded shallow puddle nave
			[1740.0, 2160.0, 440.0, 742.0],   # Low masonry crawl arch (58px clearance -> crouch S!)
			[2560.0, 2780.0, 740.0, 1120.0],  # Step up
			[2780.0, 4080.0, 680.0, 1120.0],  # Hushed overlook gallery (east chute x=4080..4250)
			[330.0, 820.0, 0.0, 220.0],       # Vault rib arch
			[3120.0, 3660.0, 0.0, 220.0],     # East vault rib arch
			[4250.0, 4280.0, 0.0, 1120.0],    # East chute outer wall
			# Bidirectional staggered return footholds inside east drop chute
			[4188.0, 4250.0, 960.0, 982.0],
			[4080.0, 4142.0, 820.0, 842.0],
		],
		"props": [],
		"decors": [
			{"kind": "pillar", "x": 460.0, "y": 680.0, "scale": 1.8},
			{"kind": "pillar", "x": 960.0, "y": 680.0, "scale": 1.95},
			{"kind": "gear", "x": 1520.0, "y": 480.0, "scale": 2.2},
			{"kind": "pillar", "x": 2360.0, "y": 800.0, "scale": 1.85},
			{"kind": "pillar", "x": 3020.0, "y": 680.0, "scale": 1.95},
			{"kind": "pillar", "x": 3740.0, "y": 680.0, "scale": 1.85},
			{"kind": "chain", "x": 760.0, "y": 0.0, "scale": 1.55},
			{"kind": "chain", "x": 2860.0, "y": 0.0, "scale": 1.65},
			{"kind": "chain", "x": 3880.0, "y": 0.0, "scale": 1.55},
			{"kind": "banner", "x": 1960.0, "y": 240.0},
			{"kind": "statue", "x": 3380.0, "y": 680.0},
			{"kind": "brazier", "x": 380.0, "y": 680.0},
			{"kind": "brazier", "x": 1460.0, "y": 800.0},
			{"kind": "brazier", "x": 3920.0, "y": 680.0},
		],
	},

	# ==========================================================================
	# ACT II · SLUICE & CHLADNI CISTERN (Descending SOUTH -> Turning WEST)
	# ==========================================================================
	{
		# Zone 7: MONSOON Headwind Reverse Delivery (flush top gy=2070, bottom gy=3230)
		"id": 7, "name": "역풍의 회송", "mood": "cistern", "erosion": 0.29, "has_bell": false,
		"origin": Vector2(15165.0, 2070.0), "size": Vector2(2120.0, 1160.0),
		"env": "MONSOON", "theme": 2, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "down", "water": [1320.0, 1320.0, 1320.0],
		"spawn": Vector2(600.0, 680.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[0.0, 1060.0, 680.0, 1160.0],
			[0.0, 500.0, 400.0, 446.0],      # Sealed ceiling over West Relic Cage
			[110.0, 160.0, 446.0, 680.0],    # West backstop stopping Drift right on Plate A
			[1540.0, 1880.0, 520.0, 1160.0], # East balcony before drop chute (x=1880..2090)
			[1600.0, 1660.0, 0.0, 280.0],    # Wall above Gate A
			[2090.0, 2120.0, 0.0, 1160.0],   # East chute wall
			# Bidirectional staggered return footholds inside drop chute
			[2028.0, 2090.0, 1025.0, 1047.0],
			[1880.0, 1942.0, 890.0, 912.0],
			[2028.0, 2090.0, 755.0, 777.0],
			[1880.0, 1942.0, 620.0, 642.0],
		],
		"relic_gates": [
			{"x": 468.0, "y": 446.0, "w": 32.0, "h": 234.0, "ch": ""},
		],
		"plates": [
			{"x": 280.0, "y": 680.0, "w": 200.0, "ch": "A", "min_mass": 0.10},
		],
		"gates": [
			{"x": 1600.0, "y": 280.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
		],
		"zones": [
			{"kind": "updraft", "rect": Rect2(1060.0, 240.0, 420.0, 820.0), "min_cycle": 1},
			{"kind": "gale", "rect": Rect2(980.0, 180.0, 820.0, 380.0), "min_cycle": 2},
		],
		"props": [
			{"kind": "drift", "p": Vector2(820.0, 680.0)},
		],
		"decors": [
			{"kind": "brazier", "x": 720.0, "y": 680.0},
			{"kind": "banner", "x": 1740.0, "y": 300.0},
		],
	},
	{
		# Zone 8: TIDE Rising Flood + Stillstone Unpinning Drift (flush top gy=3230, bottom gy=4410)
		"id": 8, "name": "침수된 파문조", "mood": "cistern", "erosion": 0.34, "has_bell": false,
		"origin": Vector2(16130.0, 3230.0), "size": Vector2(2040.0, 1180.0),
		"env": "TIDE", "theme": 9, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "down", "water": [1040.0, 810.0, 630.0], "water_x": Vector2(360.0, 1525.0),
		"spawn": Vector2(1020.0, 520.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[160.0, 400.0, 560.0, 610.0],    # West orb ledge
			[860.0, 1180.0, 520.0, 566.0],   # Chute entry terrace
			[360.0, 1520.0, 960.0, 1180.0],  # Submerged tidal basin floor
			[1520.0, 1820.0, 520.0, 1180.0], # Dry separating wall before chute (x=1820..2010)
			[1640.0, 1700.0, 0.0, 280.0],    # Wall above Gate A
			[2010.0, 2040.0, 0.0, 1180.0],   # East chute wall
			# Bidirectional staggered return footholds inside drop chute
			[1948.0, 2010.0, 1045.0, 1067.0],
			[1820.0, 1882.0, 910.0, 932.0],
			[1948.0, 2010.0, 775.0, 797.0],
			[1820.0, 1882.0, 640.0, 662.0],
		],
		"plates": [
			{"x": 1280.0, "y": 960.0, "w": 180.0, "ch": "A", "min_mass": 0.9},
		],
		"gates": [
			{"x": 1640.0, "y": 280.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
		],
		"props": [
			{"kind": "drift", "p": Vector2(760.0, 960.0)},
			{"kind": "stillstone", "p": Vector2(760.0, 902.0)},
			{"kind": "orb", "p": Vector2(280.0, 560.0)},
		],
		"decors": [
			{"kind": "pillar", "x": 1020.0, "y": 960.0, "scale": 1.6},
			{"kind": "brazier", "x": 1750.0, "y": 520.0},
		],
	},
	{
		# Zone 9: FROST Chladni Cistern (flush top gy=4410, bottom gy=5590)
		"id": 9, "name": "얼어붙은 클라드니", "mood": "cistern", "erosion": 0.39, "has_bell": false,
		"origin": Vector2(17845.0, 4410.0), "size": Vector2(2120.0, 1180.0),
		"env": "FROST", "theme": 7, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "down", "water": [880.0, 880.0, 880.0], "water_x": Vector2(615.0, 1685.0),
		"spawn": Vector2(200.0, 760.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[0.0, 620.0, 760.0, 1180.0],
			[620.0, 1120.0, 1040.0, 1180.0], # Submerged bed under y=880
			[1160.0, 1680.0, 676.0, 722.0],  # Upper bypass over Relic Cage
			[1580.0, 1630.0, 722.0, 880.0],  # Full-height ice backstop
			[1680.0, 1900.0, 660.0, 1180.0], # Exit ledge before chute (x=1900..2090)
			[1720.0, 1780.0, 0.0, 420.0],    # Wall above Gate A+B
			[2090.0, 2120.0, 0.0, 1180.0],   # East chute wall
			# Bidirectional staggered return footholds inside drop chute
			[2028.0, 2090.0, 1045.0, 1067.0],
			[1900.0, 1962.0, 910.0, 932.0],
			[2028.0, 2090.0, 775.0, 797.0],
		],
		"relic_gates": [
			{"x": 1200.0, "y": 722.0, "w": 32.0, "h": 158.0, "ch": ""},
		],
		"plates": [
			{"x": 860.0, "y": 1040.0, "w": 220.0, "ch": "A", "min_mass": 0.9},
			{"x": 1450.0, "y": 880.0, "w": 220.0, "ch": "B", "min_mass": 1.5},
		],
		"gates": [
			{"x": 1720.0, "y": 420.0, "w": 60.0, "h": 240.0, "ch": "A+B", "inverted": false},
		],
		"bounce_pads": [
			{"x": 1100.0, "y": 880.0, "vx": 160.0, "vy": -920.0},
		],
		"props": [
			{"kind": "stillstone", "p": Vector2(480.0, 760.0)},
			{"kind": "anvil", "p": Vector2(320.0, 760.0)},
		],
		"decors": [
			{"kind": "brazier", "x": 140.0, "y": 760.0},
			{"kind": "pillar", "x": 1380.0, "y": 676.0, "scale": 1.2},
			{"kind": "brazier", "x": 1830.0, "y": 660.0},
		],
	},
	{
		# Zone 10: FROST Ice-Bumper Hover + Anvil + !B (flush top gy=5590, bottom gy=6750)
		"id": 10, "name": "빙판의 제동", "mood": "cistern", "erosion": 0.44, "has_bell": false,
		"origin": Vector2(17920.0, 5590.0), "size": Vector2(2080.0, 1160.0),
		"env": "FROST", "theme": 4, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "down", "water": [880.0, 880.0, 880.0], "water_x": Vector2(420.0, 1545.0),
		"spawn": Vector2(1900.0, 720.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[1540.0, 2080.0, 720.0, 1160.0], # East entry terrace (receives gx=15920 at lx=1920)
			[420.0, 1540.0, 1040.0, 1160.0], # Submerged bed under y=880 ice sheet
			[420.0, 1160.0, 676.0, 722.0],   # Upper bypass ceiling over ice cage
			[480.0, 520.0, 722.0, 880.0],    # Full-height west ice backstop
			[210.0, 420.0, 700.0, 1160.0],   # West exit ledge (dry chute x=20..210)
			[340.0, 396.0, 0.0, 460.0],      # Wall above Gate A
			[240.0, 296.0, 0.0, 460.0],      # Wall above Inverted Gate !B
			[0.0, 20.0, 0.0, 1160.0],        # West chute wall
			# Bidirectional staggered return footholds inside drop chute
			[20.0, 82.0, 1025.0, 1047.0],
			[148.0, 210.0, 890.0, 912.0],
			[20.0, 82.0, 755.0, 777.0],
		],
		"relic_gates": [
			{"x": 1140.0, "y": 722.0, "w": 32.0, "h": 158.0, "ch": ""},
		],
		"plates": [
			{"x": 1010.0, "y": 880.0, "w": 220.0, "ch": "A", "min_mass": 1.5},
			{"x": 680.0, "y": 880.0, "w": 280.0, "ch": "B", "min_mass": 1.5},
		],
		"gates": [
			{"x": 340.0, "y": 460.0, "w": 56.0, "h": 240.0, "ch": "A", "inverted": false},
			{"x": 240.0, "y": 460.0, "w": 56.0, "h": 240.0, "ch": "B", "inverted": true},
		],
		"bounce_pads": [
			{"x": 1220.0, "y": 880.0, "vx": -160.0, "vy": -920.0},
		],
		"props": [
			{"kind": "anvil", "p": Vector2(1760.0, 720.0)},
			{"kind": "hover", "p": Vector2(1640.0, 720.0)},
		],
		"decors": [
			{"kind": "brazier", "x": 1820.0, "y": 720.0},
			{"kind": "pillar", "x": 860.0, "y": 676.0, "scale": 1.2},
			{"kind": "chain", "x": 318.0, "y": 0.0, "scale": 1.4},
		],
	},
	{
		# Zone 11: ACT II LANDMARK — GREAT BELL II + MANDATORY Shift+R SPLIT #1 (flush top gy=6750)
		"id": 11, "name": "갈라지는 위상", "mood": "mechanism", "erosion": 0.48, "has_bell": true,
		"origin": Vector2(16335.0, 6750.0), "size": Vector2(1920.0, 1080.0),
		"env": "CALM", "theme": 3, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "left", "water": [1260.0, 1260.0, 1260.0],
		"spawn": Vector2(1700.0, 680.0), "bell": Vector2(340.0, 605.0),
		"ledges": [
			[0.0, 620.0, 680.0, 1080.0],     # Western bell/exit ledge flush with Zone 11 at gy=6310
			[620.0, 960.0, 910.0, 1080.0],   # One-way 230px Pit holding Plate B
			[960.0, 1920.0, 680.0, 1080.0],  # Right spawn terrace
			[580.0, 1260.0, 500.0, 544.0],   # Upper bridge across pit guarded by Gate B
			[1480.0, 1620.0, 0.0, 604.0],    # Left chimney wall + 76px lintel
			[1780.0, 1920.0, 0.0, 604.0],    # Right chimney wall + 76px lintel
			[1424.0, 1480.0, 0.0, 440.0],    # Wall above Inverted Gate !A
			[760.0, 816.0, 0.0, 260.0],      # Wall above Gate B
			[160.0, 216.0, 0.0, 440.0],      # Wall above Seal Gate
		],
		"plates": [
			{"x": 1670.0, "y": 680.0, "w": 360.0, "ch": "A", "min_mass": 1.5},
			{"x": 790.0, "y": 910.0, "w": 160.0, "ch": "B", "min_mass": 0.25},
		],
		"gates": [
			{"x": 1424.0, "y": 440.0, "w": 56.0, "h": 240.0, "ch": "A", "inverted": true},
			{"x": 760.0, "y": 260.0, "w": 56.0, "h": 240.0, "ch": "B", "inverted": false},
		],
		"seal_gate": {"x": 160.0, "y": 440.0, "w": 56.0, "h": 240.0, "ch": "SEAL", "inverted": false},
		"props": [],
		"decors": [
			{"kind": "brazier", "x": 1350.0, "y": 680.0},
			{"kind": "brazier", "x": 450.0, "y": 680.0},
			{"kind": "pillar", "x": 1150.0, "y": 500.0, "scale": 1.1},
		],
	},

	# ==========================================================================
	# QUIET HALL II · 수몰된 잔향의 묘지 (3,920px Flooded Mirror Cemetery!)
	# ==========================================================================
	{
		"id": 12, "name": "수몰된 잔향의 묘지", "mood": "cistern", "erosion": 0.50, "has_bell": false, "quiet": true,
		"origin": Vector2(12415.0, 6750.0), "size": Vector2(3920.0, 1120.0),
		"env": "CALM", "theme": 9, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "left", "water": [1400.0, 1400.0, 1400.0],
		"spawn": Vector2(3740.0, 680.0), "bell": Vector2(-9999.0, -9999.0),
		"puddles": [Rect2(280.0, 672.0, 3360.0, 12.0)],
		"overlook": Rect2(1540.0, 320.0, 380.0, 220.0),
		"ledges": [
			[0.0, 3920.0, 680.0, 1120.0],     # Flush floor between Zone 11 & Zone 13 (gy=7430)
			[1540.0, 1920.0, 520.0, 566.0],   # Optional scenic overlook balcony
			[1920.0, 2080.0, 600.0, 680.0],   # Low step up to scenic overlook
			[620.0, 1240.0, 0.0, 240.0],      # Vault rib arch
			[1820.0, 2440.0, 0.0, 220.0],     # Central vault rib arch
			[2980.0, 3460.0, 0.0, 260.0],     # East vault rib arch
		],
		"props": [],
		"decors": [
			{"kind": "pillar", "x": 420.0, "y": 680.0, "scale": 1.85},
			{"kind": "pillar", "x": 1160.0, "y": 680.0, "scale": 1.95},
			{"kind": "pillar", "x": 1960.0, "y": 680.0, "scale": 1.9},
			{"kind": "pillar", "x": 2740.0, "y": 680.0, "scale": 1.95},
			{"kind": "pillar", "x": 3480.0, "y": 680.0, "scale": 1.85},
			{"kind": "chain", "x": 860.0, "y": 240.0, "scale": 1.2},
			{"kind": "chain", "x": 2120.0, "y": 220.0, "scale": 1.2},
			{"kind": "chain", "x": 3180.0, "y": 260.0, "scale": 1.2},
			{"kind": "banner", "x": 2140.0, "y": 220.0},
			{"kind": "statue", "x": 1730.0, "y": 520.0},
			{"kind": "brazier", "x": 240.0, "y": 680.0},
			{"kind": "brazier", "x": 1730.0, "y": 520.0},
			{"kind": "brazier", "x": 3660.0, "y": 680.0},
		],
	},

	# ==========================================================================
	# ACT III · SUBTERRANEAN MECHANISM (Moving WEST -> Turning NORTH)
	# ==========================================================================
	{
		# Zone 13: PHASE Acoustic Levitation — Heavy-Pin + Buoyant Crate Elevator
		"id": 13, "name": "음향 부양고", "mood": "mechanism", "erosion": 0.53, "has_bell": false,
		"origin": Vector2(10375.0, 6750.0), "size": Vector2(2040.0, 1180.0),
		"env": "PHASE", "theme": 4, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "left", "water": [1320.0, 1320.0, 1320.0],
		"spawn": Vector2(1880.0, 680.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[0.0, 560.0, 440.0, 1180.0],     # High western exit gallery flush with Zone 12 at gy=6070
			[560.0, 2040.0, 860.0, 1180.0],  # Main floor
			[1760.0, 2040.0, 680.0, 860.0],  # Entry terrace flush with Zone 10 global y=6310
			[1080.0, 1480.0, 360.0, 406.0],  # Ceiling shelf holding inverted Plate A
			[420.0, 480.0, 0.0, 200.0],      # Wall above Gate A
		],
		"plates": [
			{"x": 1280.0, "y": 406.0, "w": 180.0, "ch": "A", "min_mass": 0.25, "ceiling": true},
		],
		"gates": [
			{"x": 420.0, "y": 200.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
		],
		"props": [
			{"kind": "crate", "p": Vector2(1280.0, 860.0)},
			{"kind": "anvil", "p": Vector2(1280.0, 796.0)},
			{"kind": "crate", "p": Vector2(820.0, 860.0)},
		],
		"decors": [
			{"kind": "pillar", "x": 1580.0, "y": 860.0, "scale": 1.4},
			{"kind": "brazier", "x": 280.0, "y": 440.0},
		],
	},
	{
		# Zone 14: MANDATORY PAST-SELF GRAB & RUNNING THROW #1
		"id": 14, "name": "던져진 여운", "mood": "mechanism", "erosion": 0.58, "has_bell": false,
		"origin": Vector2(8415.0, 6370.0), "size": Vector2(1960.0, 1080.0),
		"env": "CALM", "theme": 8, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "left", "water": [1260.0, 1260.0, 1260.0],
		"spawn": Vector2(1780.0, 820.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[0.0, 680.0, 820.0, 1080.0],     # West exit flush with Zone 13 at gy=6070
			[680.0, 1160.0, 990.0, 1080.0],  # 480px spike chasm
			[1160.0, 1960.0, 820.0, 1080.0], # East spawn terrace flush with Zone 11 global y=6070
			[640.0, 1200.0, 520.0, 575.0],   # Low soffit (y=575) + Upper Overpass Walk
			[1360.0, 1560.0, 670.0, 710.0],  # Step onto Upper Overpass
			[900.0, 956.0, 0.0, 280.0],      # Wall above Upper Gate A
		],
		"plates": [
			{"x": 560.0, "y": 820.0, "w": 180.0, "ch": "A", "min_mass": 0.25},
		],
		"gates": [
			{"x": 900.0, "y": 280.0, "w": 56.0, "h": 240.0, "ch": "A", "inverted": false},
		],
		"hazards": [
			{"x": 695.0, "y": 960.0, "w": 450.0, "h": 30.0},
		],
		"props": [],
		"decors": [
			{"kind": "brazier", "x": 1640.0, "y": 820.0},
			{"kind": "chain", "x": 928.0, "y": 0.0, "scale": 1.2},
			{"kind": "brazier", "x": 380.0, "y": 820.0},
		],
	},
	{
		# Zone 15: DILATE Viscosity + Mouse-aimed Chrono-Dive + Double Crumbles + Orb
		"id": 15, "name": "점성의 진자", "mood": "mechanism", "erosion": 0.63, "has_bell": false,
		"origin": Vector2(6415.0, 6350.0), "size": Vector2(2000.0, 1220.0),
		"env": "DILATE", "theme": 6, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "left", "water": [1380.0, 1380.0, 1380.0],
		"spawn": Vector2(1860.0, 840.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[0.0, 540.0, 720.0, 1220.0],     # Exit gallery flush with Zone 14 at gy=5950
			[940.0, 1280.0, 1120.0, 1220.0], # Deep Chrono-Dive Pocket
			[1280.0, 2000.0, 840.0, 1220.0], # Entry flush with Zone 12 global y=6070
			[400.0, 460.0, 0.0, 480.0],      # Wall above Gate A
		],
		"crumbles": [
			{"x1": 740.0, "x2": 920.0, "y": 720.0, "h": 28.0},
			{"x1": 545.0, "x2": 715.0, "y": 720.0, "h": 28.0},
		],
		"levers": [
			{"x": 1110.0, "y": 1120.0, "ch": "A", "on": false, "chrono": true},
		],
		"gates": [
			{"x": 400.0, "y": 480.0, "w": 60.0, "h": 240.0, "ch": "A", "inverted": false},
		],
		"props": [
			{"kind": "orb", "p": Vector2(1520.0, 840.0)},
		],
		"decors": [
			{"kind": "gear", "x": 1080.0, "y": 540.0, "scale": 1.6},
			{"kind": "brazier", "x": 1720.0, "y": 840.0},
			{"kind": "banner", "x": 240.0, "y": 490.0},
		],
	},
	{
		# Zone 16: MANDATORY ABDUCTION & 210px BALCONY THROW #2 (!A AND C)
		"id": 16, "name": "탈취된 자리", "mood": "mechanism", "erosion": 0.68, "has_bell": false,
		"origin": Vector2(4455.0, 6350.0), "size": Vector2(1960.0, 1080.0),
		"env": "CALM", "theme": 0, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "left", "water": [1260.0, 1260.0, 1260.0],
		"spawn": Vector2(1780.0, 720.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[0.0, 560.0, 720.0, 1080.0],     # West exit flush with Zone 15 at gy=5950
			[560.0, 1340.0, 935.0, 1080.0],  # Lower corridor & 215px Cell Pit (x=1120..1340)
			[560.0, 740.0, 825.0, 935.0],    # Inner stairs (110px steps)
			[420.0, 1120.0, 720.0, 764.0],   # Upper lock floor
			[540.0, 760.0, 510.0, 554.0],    # 210px-high Balcony Plate C (> solo jump 176.6px!)
			[1340.0, 1960.0, 720.0, 1080.0], # Spawn terrace flush with Zone 13 global y=5950
			[1064.0, 1120.0, 720.0, 764.0],  # Top jamb of Lower Cell Gate B
			[1000.0, 1056.0, 0.0, 480.0],    # Wall above Gate A1
			[460.0, 516.0, 0.0, 480.0],      # Wall above Inverted Gate !A2
			[300.0, 356.0, 0.0, 480.0],      # Wall above Gate C
		],
		"plates": [
			{"x": 1230.0, "y": 935.0, "w": 180.0, "ch": "A", "min_mass": 0.25},
			{"x": 650.0, "y": 510.0, "w": 170.0, "ch": "C", "min_mass": 0.25},
		],
		"levers": [
			{"x": 840.0, "y": 720.0, "ch": "B", "on": false, "chrono": false},
		],
		"gates": [
			{"x": 1000.0, "y": 480.0, "w": 56.0, "h": 240.0, "ch": "A", "inverted": false},
			{"x": 460.0, "y": 480.0, "w": 56.0, "h": 240.0, "ch": "A", "inverted": true},
			{"x": 1064.0, "y": 764.0, "w": 56.0, "h": 171.0, "ch": "B", "inverted": false},
			{"x": 300.0, "y": 480.0, "w": 56.0, "h": 240.0, "ch": "C", "inverted": false},
		],
		"props": [],
		"decors": [
			{"kind": "brazier", "x": 1620.0, "y": 720.0},
			{"kind": "statue", "x": 860.0, "y": 720.0},
			{"kind": "banner", "x": 200.0, "y": 490.0},
		],
	},
	{
		# Zone 17: DOUBLE Shift+R 3-BODY SPLIT RELAY #2
		"id": 17, "name": "삼중 위상 분리", "mood": "mechanism", "erosion": 0.73, "has_bell": false,
		"origin": Vector2(2415.0, 6350.0), "size": Vector2(2040.0, 1080.0),
		"env": "CALM", "theme": 1, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "left", "water": [1260.0, 1260.0, 1260.0],
		"spawn": Vector2(1800.0, 720.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[0.0, 540.0, 720.0, 1080.0],     # West exit flush with Zone 16 at gy=5950
			[540.0, 800.0, 950.0, 1080.0],   # 230px isolated Pit C
			[800.0, 1020.0, 720.0, 1080.0],  # Central pillar dividing pits
			[1020.0, 1280.0, 950.0, 1080.0], # 230px isolated Pit B
			[1280.0, 2040.0, 720.0, 1080.0], # East spawn terrace flush with Zone 14 global y=5950
			[1350.0, 1500.0, 570.0, 610.0],  # Step up to upper viaduct (70px clear takeoff before Pit B!)
			[460.0, 1300.0, 420.0, 464.0],   # High viaduct (256px clearance)
			[1580.0, 1980.0, 600.0, 644.0],  # Low 76px lintel over Spawn Overload Niche
			[1524.0, 1580.0, 0.0, 480.0],    # Wall above Inverted Gate !A
			[640.0, 696.0, 0.0, 180.0],      # Wall above Gate B+C
		],
		"plates": [
			{"x": 1770.0, "y": 720.0, "w": 360.0, "ch": "A", "min_mass": 1.5},
			{"x": 1150.0, "y": 950.0, "w": 160.0, "ch": "B", "min_mass": 0.25},
			{"x": 670.0, "y": 950.0, "w": 160.0, "ch": "C", "min_mass": 0.25},
		],
		"gates": [
			{"x": 1524.0, "y": 480.0, "w": 56.0, "h": 240.0, "ch": "A", "inverted": true},
			{"x": 640.0, "y": 180.0, "w": 56.0, "h": 240.0, "ch": "B+C", "inverted": false},
		],
		"props": [],
		"decors": [
			{"kind": "gear", "x": 910.0, "y": 360.0, "scale": 1.4},
			{"kind": "brazier", "x": 1410.0, "y": 720.0},
			{"kind": "brazier", "x": 380.0, "y": 720.0},
		],
	},
	{
		# Zone 18: ACT III LANDMARK — GREAT BELL III (TIDE + RESCUE Ember-Bearer, top gy=6310)
		"id": 18, "name": "불씨의 방주", "mood": "core", "erosion": 0.77, "has_bell": true,
		"origin": Vector2(335.0, 6310.0), "size": Vector2(2080.0, 1180.0),
		"env": "TIDE", "theme": 9, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "up", "water": [1080.0, 880.0, 700.0], "water_x": Vector2(560.0, 1665.0),
		"spawn": Vector2(1880.0, 760.0), "bell": Vector2(310.0, 605.0),
		"ledges": [
			[0.0, 560.0, 680.0, 1180.0],     # West sanctuary & ascent shaft floor
			[560.0, 1660.0, 1020.0, 1180.0], # Tidal basin
			[1660.0, 2080.0, 760.0, 1180.0], # East entry flush with Zone 15 global y=5950
			[460.0, 516.0, 0.0, 440.0],      # Wall above Gate A+B
			[180.0, 236.0, 0.0, 440.0],      # Wall above Seal Gate
		],
		"plates": [
			{"x": 1750.0, "y": 760.0, "w": 140.0, "ch": "A", "min_mass": 0.9},
		],
		"levers": [
			{"x": 1160.0, "y": 1020.0, "ch": "B", "on": false, "chrono": true},
		],
		"gates": [
			{"x": 460.0, "y": 440.0, "w": 56.0, "h": 240.0, "ch": "A+B", "inverted": false},
		],
		"zones": [
			{"kind": "updraft", "rect": Rect2(16.0, 0.0, 164.0, 680.0), "min_cycle": 0},
		],
		"seal_gate": {"x": 180.0, "y": 440.0, "w": 56.0, "h": 240.0, "ch": "SEAL", "inverted": false},
		"props": [
			{"kind": "drift", "p": Vector2(1460.0, 1020.0)},
			{"kind": "stillstone", "p": Vector2(1460.0, 962.0)},
		],
		"decors": [
			{"kind": "statue", "x": 395.0, "y": 680.0},
			{"kind": "brazier", "x": 1950.0, "y": 760.0},
			{"kind": "pillar", "x": 920.0, "y": 1020.0, "scale": 1.6},
		],
	},

	# ==========================================================================
	# QUIET HALL III · 거대 진자의 심장부 (3,140px Colossal Pendulum Cathedral!)
	# ==========================================================================
	{
		"id": 19, "name": "거대 진자의 심장부", "mood": "core", "erosion": 0.79, "has_bell": false, "quiet": true,
		"origin": Vector2(-2500.0, 5190.0), "size": Vector2(3140.0, 1120.0),
		"env": "CALM", "theme": 4, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "up", "water": [1400.0, 1400.0, 1400.0],
		"spawn": Vector2(2933.0, 900.0), "bell": Vector2(-9999.0, -9999.0),
		"pendulum": Vector2(1520.0, 0.0),
		"overlook": Rect2(1180.0, 260.0, 680.0, 220.0),
		"ledges": [
			[0.0, 24.0, 0.0, 1120.0],         # West outer wall
			[3015.0, 3140.0, 0.0, 1120.0],    # East outer wall (updraft shaft x=2851..3015 flush w/ Z18 & Z20!)
			[0.0, 2851.0, 900.0, 1120.0],     # Lower nave floor beneath colossal pendulum
			[220.0, 2851.0, 460.0, 508.0],    # Upper gallery viaduct leading back to ascent shaft
		],
		"zones": [
			{"kind": "updraft", "rect": Rect2(2851.0, 740.0, 164.0, 380.0), "min_cycle": 0},
			{"kind": "updraft", "rect": Rect2(24.0, 360.0, 196.0, 540.0), "min_cycle": 0},
			{"kind": "updraft", "rect": Rect2(2851.0, 0.0, 164.0, 580.0), "min_cycle": 0},
		],
		"props": [],
		"decors": [
			{"kind": "pillar", "x": 420.0, "y": 900.0, "scale": 1.8},
			{"kind": "pillar", "x": 1020.0, "y": 900.0, "scale": 1.9},
			{"kind": "pillar", "x": 2020.0, "y": 900.0, "scale": 1.9},
			{"kind": "pillar", "x": 2620.0, "y": 900.0, "scale": 1.8},
			{"kind": "statue", "x": 740.0, "y": 900.0},
			{"kind": "banner", "x": 1520.0, "y": 508.0},
			{"kind": "chain", "x": 1240.0, "y": 0.0, "scale": 1.6},
			{"kind": "chain", "x": 1800.0, "y": 0.0, "scale": 1.6},
			{"kind": "brazier", "x": 300.0, "y": 900.0},
			{"kind": "brazier", "x": 2720.0, "y": 460.0},
		],
	},

	# ==========================================================================
	# ACT IV · FUNDAMENTAL CORE & RAIN RIFT (Ascending NORTH -> EAST into Zone 0!)
	# ==========================================================================
	{
		# Zone 20: Dual PHASE Ceiling A+B + RelicGate ch:"B" (flush bottom gy=5190, top gy=3890)
		"id": 20, "name": "역전의 천장", "mood": "core", "erosion": 0.81, "has_bell": false,
		"origin": Vector2(-1209.0, 3890.0), "size": Vector2(1860.0, 1300.0),
		"env": "PHASE", "theme": 4, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "up", "water": [1460.0, 1460.0, 1460.0],
		"spawn": Vector2(1460.0, 860.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[0.0, 1560.0, 860.0, 1300.0],    # Main floor (east entry chimney x=1560..1724 open!)
			[1724.0, 1860.0, 0.0, 1300.0],   # East outer wall
			[620.0, 940.0, 420.0, 466.0],    # Ceiling Shelf A
			[1040.0, 1360.0, 420.0, 466.0],  # Ceiling Shelf B
			[240.0, 296.0, 0.0, 620.0],      # Wall above Gate A+B
		],
		"relic_gates": [
			{"x": 1320.0, "y": 466.0, "w": 32.0, "h": 394.0, "ch": "B"},
		],
		"plates": [
			{"x": 780.0, "y": 466.0, "w": 180.0, "ch": "A", "min_mass": 0.25, "ceiling": true},
			{"x": 1200.0, "y": 466.0, "w": 180.0, "ch": "B", "min_mass": 0.25, "ceiling": true},
		],
		"gates": [
			{"x": 240.0, "y": 620.0, "w": 56.0, "h": 240.0, "ch": "A+B", "inverted": false},
		],
		"zones": [
			{"kind": "updraft", "rect": Rect2(1560.0, 660.0, 164.0, 640.0), "min_cycle": 0},
			{"kind": "updraft", "rect": Rect2(16.0, 0.0, 164.0, 860.0), "min_cycle": 0},
		],
		"props": [
			{"kind": "crate", "p": Vector2(780.0, 860.0)},
			{"kind": "anvil", "p": Vector2(780.0, 796.0)},
			{"kind": "crate", "p": Vector2(1400.0, 860.0)},
		],
		"decors": [
			{"kind": "brazier", "x": 1470.0, "y": 860.0},
			{"kind": "pillar", "x": 990.0, "y": 860.0, "scale": 1.4},
		],
	},
	{
		# Zone 21: MANDATORY PAST-SELF HIGH THROW #3 (GRAVITY 345px Balcony, flush gy=3890..2590)
		"id": 21, "name": "올려 던진 불씨", "mood": "core", "erosion": 0.85, "has_bell": false,
		"origin": Vector2(-2753.0, 2590.0), "size": Vector2(1860.0, 1300.0),
		"env": "GRAVITY", "theme": 5, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "up", "water": [1460.0, 1460.0, 1460.0],
		"spawn": Vector2(1460.0, 860.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[0.0, 1560.0, 860.0, 1300.0],    # Main floor (east entry chimney x=1560..1724)
			[1724.0, 1860.0, 0.0, 1300.0],   # East outer wall
			[360.0, 760.0, 515.0, 560.0],    # 345px-high Sanctuary Balcony (> 0.56G solo jump 315px!)
			[360.0, 760.0, 0.0, 340.0],      # Ceiling over balcony
			[240.0, 296.0, 0.0, 620.0],      # Wall above Gate A+B
		],
		"plates": [
			{"x": 560.0, "y": 515.0, "w": 180.0, "ch": "A", "min_mass": 0.8},
			{"x": 980.0, "y": 860.0, "w": 160.0, "ch": "B", "min_mass": 0.8},
		],
		"gates": [
			{"x": 240.0, "y": 620.0, "w": 56.0, "h": 240.0, "ch": "A+B", "inverted": false},
		],
		"zones": [
			{"kind": "updraft", "rect": Rect2(1560.0, 660.0, 164.0, 640.0), "min_cycle": 0},
			{"kind": "updraft", "rect": Rect2(16.0, 0.0, 164.0, 860.0), "min_cycle": 0},
		],
		"props": [],
		"decors": [
			{"kind": "brazier", "x": 1280.0, "y": 860.0},
			{"kind": "statue", "x": 450.0, "y": 515.0},
			{"kind": "banner", "x": 660.0, "y": 340.0},
		],
	},
	{
		# Zone 22: Clockwork Pulley + RelicGate Crate + Chrono-Lever Pit A+B (flush gy=2590..1290)
		"id": 22, "name": "시계탑의 톱니", "mood": "core", "erosion": 0.89, "has_bell": false,
		"origin": Vector2(-4297.0, 1290.0), "size": Vector2(1860.0, 1300.0),
		"env": "CALM", "theme": 1, "bell_mode": "ANY", "has_pulley": true,
		"pulley": {"lx": 1200.0, "ly": 600.0, "rx": 740.0, "ry": 900.0, "travel": 260.0, "w": 216.0},
		"exit_dir": "up", "water": [1460.0, 1460.0, 1460.0],
		"spawn": Vector2(1460.0, 780.0), "bell": Vector2(-9999.0, -9999.0),
		"ledges": [
			[1320.0, 1560.0, 780.0, 1300.0], # East entry terrace (entry chimney x=1560..1724)
			[1724.0, 1860.0, 0.0, 1300.0],   # East outer wall
			[540.0, 1320.0, 940.0, 1300.0],  # Pulley pit floor
			[860.0, 1040.0, 1120.0, 1300.0], # Chrono-Pit holding Chrono-Lever B
			[0.0, 540.0, 620.0, 1300.0],     # West upper gallery
			[280.0, 520.0, 380.0, 426.0],    # RelicGate ceiling
			[220.0, 276.0, 0.0, 380.0],      # Wall above Gate A+B
		],
		"relic_gates": [
			{"x": 500.0, "y": 426.0, "w": 32.0, "h": 194.0, "ch": "A"},
		],
		"plates": [
			{"x": 380.0, "y": 620.0, "w": 150.0, "ch": "A", "min_mass": 0.25},
		],
		"levers": [
			{"x": 950.0, "y": 1120.0, "ch": "B", "on": false, "chrono": true},
		],
		"gates": [
			{"x": 220.0, "y": 380.0, "w": 56.0, "h": 240.0, "ch": "A+B", "inverted": false},
		],
		"zones": [
			{"kind": "updraft", "rect": Rect2(1560.0, 580.0, 164.0, 720.0), "min_cycle": 0},
			{"kind": "updraft", "rect": Rect2(16.0, 0.0, 164.0, 620.0), "min_cycle": 0},
		],
		"props": [
			{"kind": "stillstone", "p": Vector2(1400.0, 780.0)},
			{"kind": "crate", "p": Vector2(1480.0, 780.0)},
		],
		"decors": [
			{"kind": "gear", "x": 960.0, "y": 420.0, "scale": 1.6},
			{"kind": "chain", "x": 950.0, "y": 0.0, "scale": 1.65},
			{"kind": "brazier", "x": 320.0, "y": 620.0},
		],
	},
	{
		# Zone 23: MANDATORY Shift+R SPLIT #3 + Chrono-Lever + High Plate C (flush bottom gy=1290, top gy=0)
		"id": 23, "name": "마지막 정지파", "mood": "core", "erosion": 0.93, "has_bell": false,
		"origin": Vector2(-4280.0, 0.0), "size": Vector2(2040.0, 1290.0),
		"env": "GRAVITY", "theme": 5, "bell_mode": "ANY", "has_pulley": false,
		"exit_dir": "right", "water": [1460.0, 1460.0, 1460.0],
		"spawn": Vector2(260.0, 700.0), "bell": Vector2(-9999.0, -9999.0),
		"overlook": Rect2(1740.0, 480.0, 260.0, 240.0),
		"ledges": [
			[0.0, 16.0, 0.0, 1290.0],        # West outer wall (entry chimney x=16..144)
			[144.0, 760.0, 700.0, 1290.0],   # Solid Spawn Overload Niche floor
			[760.0, 1060.0, 960.0, 1290.0],  # 260px Chrono-Well
			[1060.0, 2040.0, 700.0, 1290.0], # East exit flush with Zone 21 at gx=-2240, gy=700!
			[144.0, 460.0, 580.0, 624.0],    # Low 76px lintel over Spawn Overload Niche
			[1220.0, 1540.0, 440.0, 484.0],  # 260px-high Plate C balcony
			[460.0, 516.0, 0.0, 460.0],      # Wall above Inverted Gate !A
			[1660.0, 1720.0, 0.0, 460.0],    # Wall above Gate B+C
		],
		"plates": [
			{"x": 290.0, "y": 700.0, "w": 280.0, "ch": "A", "min_mass": 1.5},
			{"x": 1380.0, "y": 440.0, "w": 180.0, "ch": "C", "min_mass": 0.25},
		],
		"levers": [
			{"x": 910.0, "y": 960.0, "ch": "B", "on": false, "chrono": true},
		],
		"gates": [
			{"x": 460.0, "y": 460.0, "w": 56.0, "h": 240.0, "ch": "A", "inverted": true},
			{"x": 1660.0, "y": 460.0, "w": 60.0, "h": 240.0, "ch": "B+C", "inverted": false},
		],
		"zones": [
			{"kind": "updraft", "rect": Rect2(16.0, 520.0, 128.0, 770.0), "min_cycle": 0},
		],
		"props": [],
		"decors": [
			{"kind": "chain", "x": 910.0, "y": 0.0, "scale": 1.6},
			{"kind": "brazier", "x": 1380.0, "y": 440.0},
			{"kind": "pillar", "x": 1840.0, "y": 700.0, "scale": 1.2},
		],
	},
	{
		# Zone 24: CLIMAX LANDMARK — GREAT BELL IV + RAIN RIFT INVERSION (east edge gx=0 meets Zone 0!)
		"id": 24, "name": "원음의 틈", "mood": "rift", "erosion": 0.96, "has_bell": true,
		"origin": Vector2(-2240.0, 0.0), "size": Vector2(2240.0, 1080.0),
		"env": "CALM", "theme": 6, "bell_mode": "FINALE", "has_pulley": false,
		"exit_dir": "finale", "water": [1260.0, 1260.0, 1260.0],
		"spawn": Vector2(180.0, 700.0), "bell": Vector2(1280.0, 560.0),
		"rain_shaft": Rect2(1560.0, 0.0, 680.0, 700.0),
		"exit_rift": Rect2(1580.0, 320.0, 420.0, 390.0),
		"ledges": [
			[0.0, 840.0, 700.0, 1080.0],     # West entry flush with Zone 20 global y=700!
			[780.0, 880.0, 790.0, 880.0],    # Step down to counterweight gallery
			[840.0, 1220.0, 880.0, 1080.0],  # Counterweight gallery (Chrono-Lever B)
			[1160.0, 1480.0, 700.0, 1080.0], # Inner gate apron (Plate A)
			[1480.0, 2120.0, 700.0, 1080.0], # Open-air Rain Rift bridge facing Zone 0!
			[0.0, 1480.0, 0.0, 460.0],       # Sealed cavern roof opening to silver rain at x=1480
		],
		"plates": [
			{"x": 1280.0, "y": 700.0, "w": 170.0, "ch": "A", "min_mass": 0.25},
		],
		"levers": [
			{"x": 1060.0, "y": 880.0, "ch": "B", "on": false, "chrono": true},
		],
		"gates": [
			{"x": 1420.0, "y": 460.0, "w": 60.0, "h": 240.0, "ch": "A+B", "inverted": false},
		],
		"props": [],
		"decors": [
			{"kind": "brazier", "x": 420.0, "y": 700.0},
			{"kind": "statue", "x": 1350.0, "y": 700.0},
			{"kind": "banner", "x": 920.0, "y": 460.0},
		],
	},
]
