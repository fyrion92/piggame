class_name Talents
extends RefCounted
## Talentbaum: 4 Stränge (Stämme) von unten nach oben, dazu kleine Seitenäste links und rechts.
## Punkte gibt es für einsortierte Schweine und fertige Fächer.

const POINTS_PER_PIGS := 50 # 1 Punkt je 50 einsortierte Schweine
const POINTS_PER_SETS := 4 # 1 Punkt je 4 fertige Fächer
const START_POINTS := 1
const TIERS := 6

const BRANCHES := ["Tragen", "Reichweite", "Geld", "Tempo"]
const COLORS: Array[Color] = [Color("ff8fb3"), Color("5fa8ff"), Color("ffd84a"), Color("62d26f")]

## Stamm: je 6 Stufen [Name, Effekt, Wert]. Seitenäste: [Stufe, Seite (-1 links / 1 rechts), Name, Effekt, Wert]
const DATA := [
	{
		"trunk": [["Große Hände", "carry", 2], ["Feste Griffe", "carry", 2], ["Rucksack", "carry", 3],
			["Tragegurt", "carry", 3], ["Schweinestapel", "carry", 4], ["Riesenrucksack", "carry", 6]],
		"sides": [[1, -1, "Kräftige Arme", "carry", 2], [1, 1, "Doppelgriff", "grab", 1],
			[3, -1, "Muskelkater", "carry", 3], [3, 1, "Dreifachgriff", "grab", 1]],
	},
	{
		"trunk": [["Langer Arm", "reach", 1], ["Greifzange", "reach", 1], ["Fernblick", "reach", 1],
			["Teleskoparm", "reach", 1], ["Riesenarm", "reach", 2], ["Schweinemagnet", "reach", 2]],
		"sides": [[1, -1, "Adlerauge", "reach", 1], [1, 1, "Kurzer Weg", "speed", 4],
			[3, -1, "Weitblick", "reach", 1], [3, 1, "Schnellgriff", "grab", 1]],
	},
	{
		"trunk": [["Feilschen", "value", 15], ["Verkaufstalent", "value", 15], ["Stammkunde", "value", 20],
			["Preisaufschlag", "value", 20], ["Edelware", "value", 25], ["Goldene Nase", "value", 30]],
		"sides": [[1, -1, "Trinkgeld", "lucky", 4], [1, 1, "Sortier-Bonus", "bonus", 50],
			[3, -1, "Glücksschwein", "lucky", 4], [3, 1, "Meister-Sortierer", "bonus", 50]],
	},
	{
		"trunk": [["Flinke Hufe", "speed", 8], ["Schneller Trab", "speed", 8], ["Hüpfer", "jump", 12],
			["Schweinsgalopp", "sprint", 1], ["Wirbelwind", "speed", 10], ["Blitzschwein", "speed", 12]],
		"sides": [[1, -1, "Federbein", "jump", 10], [1, 1, "Leichtfuß", "speed", 4],
			[3, -1, "Sprungfeder", "jump", 12], [3, 1, "Rückenwind", "speed", 6]],
	},
]

static var _nodes: Array = []


## Alle Knoten: {id, branch, tier, side (0 = Stamm), name, key, val, cost, parent}
static func nodes() -> Array:
	if not _nodes.is_empty():
		return _nodes
	for b in DATA.size():
		var d: Dictionary = DATA[b]
		var trunk: Array = d.trunk
		for t in trunk.size():
			_nodes.append({"id": "b%d_t%d" % [b, t], "branch": b, "tier": t, "side": 0,
				"name": trunk[t][0], "key": trunk[t][1], "val": trunk[t][2], "cost": 1 + t,
				"parent": "" if t == 0 else "b%d_t%d" % [b, t - 1]})
		for s in d.sides:
			_nodes.append({"id": "b%d_t%d%s" % [b, s[0], "l" if s[1] < 0 else "r"], "branch": b,
				"tier": s[0], "side": s[1], "name": s[2], "key": s[3], "val": s[4], "cost": 1 + s[0],
				"parent": "b%d_t%d" % [b, s[0]]})
	return _nodes


static func node(id: String) -> Dictionary:
	for n in nodes():
		if n.id == id:
			return n
	return {}


static func desc(n: Dictionary) -> String:
	match n.key:
		"carry": return "+%d Schweine tragen" % n.val
		"reach": return "+%d m Reichweite" % n.val
		"grab": return "+%d Schwein pro Klick (aus 3 m Umkreis)" % n.val
		"value": return "+%d %% Wert pro Schwein" % n.val
		"bonus": return "+%d %% Bonus für fertige Fächer" % n.val
		"lucky": return "+%d %% Chance auf 5-fachen Gewinn" % n.val
		"speed": return "+%d %% Lauftempo" % n.val
		"jump": return "+%d %% Sprunghöhe" % n.val
		"sprint": return "Shift gedrückt halten: 40 % schneller"
	return ""


## Kurzer Text für den Knopf.
static func short(n: Dictionary) -> String:
	match n.key:
		"carry": return "+%d" % n.val
		"reach": return "+%dm" % n.val
		"grab": return "+%dx" % n.val
		"sprint": return "Run"
	return "+%d%%" % n.val
