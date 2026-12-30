# Tamasnoopy

Ein kleiner weißer Hund und sein Dino, die im Browser wohnen: https://chemistry7197.github.io/Tamasnoopy/

- **Acht Räume:** Garten, Küche, Wohnzimmer, Bad, Schlafzimmer, Friseur, Labor, Spielzimmer
- **16 Spiele** mit Medaillen: Hügelfahrt, Superflug, Snack-Schnitt, Seerosen, Elfmeter, Kissenturm, Leckerli-Puzzle, 2048, Melodie, Tic-Tac-Wuff, Tauziehen, Wolkenhüpfer, Knochenregen, Gassi-Lauf, Becherspiel, Memory
- **Leaderboard** mit Benutzernamen, für jedes Spiel und für alle zusammen
- **Labor:** 15 Zaubertränke mischen, Untersuchung bei Doktor Dino
- **Friseur, Kleidung, Kochen, Garten, Tricks, Nachsprechen, Tanzen**
- Läuft offline und lässt sich auf dem Handy zum Startbildschirm hinzufügen

## Leaderboard mit dem Internet verbinden

GitHub Pages kann keine Punkte speichern. Dafür braucht es einmalig eine kostenlose Datenbank von Google (Firebase, Tarif „Spark“, ohne Zahlungsdaten).

1. Auf https://console.firebase.google.com ein Projekt anlegen. Google Analytics kann aus bleiben.
2. **Datenbanken und Speicher** → **Realtime Database** → **Datenbank erstellen**. Als Standort Belgien (`europe-west1`) wählen, dann **Sperrmodus**.
3. Im Reiter **Regeln** alles löschen, den Inhalt von `firebase-regeln.json` einfügen und veröffentlichen.
4. Im Reiter **Daten** die Adresse kopieren (`https://….firebasedatabase.app`) und in `leaderboard.js` zwischen die Anführungszeichen setzen.

**Wichtig bei späteren Updates:** `leaderboard.js` nicht mit einer leeren Fassung überschreiben.

Die Regeln sorgen dafür, dass niemand fremde Einträge ändern oder löschen kann und unmögliche Punktzahlen abgelehnt werden. Weil das Spiel im Browser läuft, lässt sich Schummeln aber nicht ganz verhindern. Einzelne Einträge kannst du in der Firebase-Konsole unter **Daten** löschen.

Gespeichert werden Benutzername, Punkte, Hundename, Freundschaftsstufe und das Aussehen des Hundes. Wer in den Einstellungen „Mich im Leaderboard zeigen“ ausschaltet, löscht seine Einträge.

## Aufbau

| Datei | Inhalt |
| --- | --- |
| `index.html` | das ganze Spiel, ohne Abhängigkeiten |
| `leaderboard.js` | Adresse der Datenbank |
| `CHANGELOG.md` | was sich in jeder Version geändert hat |
| `firebase-regeln.json` | Sicherheitsregeln für die Datenbank |
| `sw.js`, `manifest.webmanifest` | Offline-Modus und App-Symbol |
| `*.woff2` | Mochiy Pop One und M PLUS Rounded 1c, beide SIL Open Font License 1.1 |

Die Balance (wie schnell er hungrig wird, Preise, Spieldauer) steht in `index.html` unter „Einstellungen: hier kannst du die Balance ändern“, die Medaillenziele unter „Spielesammlung“.

Beim Hochladen von Hand die Dateien über „Add file“ → „Upload files“ hineinziehen, nicht den Text einfügen. `index.html` muss mit `</html>` enden.

Beim Nachsprechen bleibt die Aufnahme im Browser. Welche Lebensmittel im Spiel als giftig gelten, folgt der [ASPCA](https://www.aspca.org/pet-care/aspca-poison-control/people-foods-avoid-feeding-your-pets). Das Spiel ersetzt keinen tierärztlichen Rat.
