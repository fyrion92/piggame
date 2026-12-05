# Quietsche-Schweine Sortierer (Godot 4 Prototyp)

Ego-Perspektive: Schweine aus dem Gehege aufheben und ins passende Regalfach legen.

## Starten
1. Godot 4.3 oder neuer von https://godotengine.org herunterladen (die normale Version, nicht "Mono").
2. Godot starten, im Projektmanager auf **Importieren** klicken und die Datei `project.godot` wählen.
3. Oben rechts auf **Play** klicken (F5). Es ist keine weitere Einrichtung nötig, die Szene wird komplett per Code gebaut.

## Steuerung
| Taste | Aktion |
|---|---|
| W A S D | Laufen |
| Maus | Umschauen |
| Leertaste | Springen |
| Linksklick oder E | Schwein aufheben / ins Regalfach legen |
| 1 | Upgrade: mehr Platz in den Händen (+2) |
| 2 | Upgrade: Schweine sind 50 % mehr wert |
| Esc | Maus freigeben (Klick ins Fenster fängt sie wieder ein) |

## Spielablauf
- Rechts im Raum liegt das Gehege, in das laufend neue Schweine fallen.
- Du kannst nur so viele Schweine tragen, wie die Hand-Anzeige unten erlaubt (am Anfang 5).
- Schau auf ein Regalfach und klicke: Alle passenden Schweine aus deiner Hand wandern hinein und geben Geld.
- Passt kein Schwein oder ist das Fach voll (12), gibt es ein Buzz-Geräusch.
- Mit dem Geld kaufst du Upgrades.

## Dateien
- `scripts/main.gd` – baut Raum, Gehege, Regal, HUD; Geld, Upgrades, Spawning
- `scripts/player.gd` – Ego-Steuerung, Aufheben und Ablegen
- `scripts/pig.gd` – Schwein (Aussehen aus Formen, Physik, Farben)
- `scripts/shelf_slot.gd` – ein Regalfach pro Farbe
- `scripts/sfx.gd` – Quietschen, Buzz und Kassen-Ton werden per Code erzeugt

## Anpassen
- Schweinefarben und -namen: oben in `pig.gd` (`COLORS`, `COLOR_NAMES`)
- Anzahl Schweine im Gehege: `MAX_PIGS` in `main.gd`
- Startkapazität: `capacity` in `player.gd`
- Preise und Wert pro Schwein: `base_value`, `cap_cost`, `val_cost` in `main.gd`
