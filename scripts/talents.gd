class_name Talents
extends RefCounted
## Talentbaum: Definitionen. Punkte gibt es für einsortierte Schweine und fertige Fächer.

const POINTS_PER_PIGS := 50 # 1 Punkt je 50 einsortierte Schweine
const POINTS_PER_SETS := 4 # 1 Punkt je 4 fertige Fächer
const START_POINTS := 1

const BRANCHES := ["Tragen", "Reichweite", "Geld", "Tempo"]

## cost = base + aktueller Rang (jede Stufe wird etwas teurer)
const DEFS := [
	{"id": "hands", "branch": 0, "name": "Große Hände", "desc": "+2 Schweine tragen", "max": 5, "cost": 1, "req": {}},
	{"id": "pack", "branch": 0, "name": "Rucksack", "desc": "+4 Schweine tragen", "max": 3, "cost": 2, "req": {"hands": 2}},
	{"id": "stack", "branch": 0, "name": "Schweinestapel", "desc": "+6 Schweine tragen", "max": 2, "cost": 3, "req": {"pack": 2}},
	{"id": "reach", "branch": 1, "name": "Langer Arm", "desc": "+1 m Reichweite", "max": 5, "cost": 1, "req": {}},
	{"id": "grab", "branch": 1, "name": "Doppelgriff", "desc": "+1 Schwein pro Klick (aus 3 m Umkreis)", "max": 3, "cost": 2, "req": {"reach": 2}},
	{"id": "haggle", "branch": 2, "name": "Feilschen", "desc": "+20 % Wert pro Schwein", "max": 5, "cost": 1, "req": {}},
	{"id": "bonus", "branch": 2, "name": "Meister-Sortierer", "desc": "+50 % Bonus für fertige Fächer", "max": 3, "cost": 2, "req": {"haggle": 2}},
	{"id": "lucky", "branch": 2, "name": "Glücksschwein", "desc": "4 % Chance auf 5-fachen Gewinn", "max": 3, "cost": 2, "req": {"haggle": 3}},
	{"id": "speed", "branch": 3, "name": "Flinke Hufe", "desc": "+8 % Lauftempo", "max": 5, "cost": 1, "req": {}},
	{"id": "jump", "branch": 3, "name": "Hüpfer", "desc": "+12 % Sprunghöhe", "max": 3, "cost": 1, "req": {"speed": 1}},
	{"id": "sprint", "branch": 3, "name": "Schweinsgalopp", "desc": "Shift gedrückt halten: 40 % schneller", "max": 1, "cost": 3, "req": {"speed": 3}},
]


static func def(id: String) -> Dictionary:
	for d in DEFS:
		if d.id == id:
			return d
	return {}


static func next_cost(id: String, rank: int) -> int:
	return int(def(id).cost) + rank
