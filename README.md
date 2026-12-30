# Tamasnoopy

Ein kleiner weißer Hund und sein Dino, die im Browser wohnen: https://chemistry7197.github.io/Tamasnoopy/

- **Sechs Räume:** Garten, Küche, Wohnzimmer, Bad, Schlafzimmer, Friseur
- **Friseur:** schneiden, färben, bürsten, föhnen
- **Spiele:** Tauziehen, Wolkenhüpfer, Knochenregen, Becherspiel, Memory, Gassi-Lauf
- **Zu Hause:** kochen, Zähne putzen, baden, Tricks üben, nachsprechen lassen
- **Garten:** Gemüse pflanzen, Schätze ausbuddeln, Tiere anlocken und fotografieren
- Läuft offline und lässt sich auf dem Handy zum Startbildschirm hinzufügen

Beim Nachsprechen bleibt die Aufnahme im Browser und wird nirgends hingeschickt. Der Spielstand liegt nur auf dem eigenen Gerät.

## Aufbau

| Datei | Inhalt |
| --- | --- |
| `index.html` | das ganze Spiel, ohne Abhängigkeiten |
| `sw.js`, `manifest.webmanifest` | Offline-Modus und App-Symbol |
| `*.woff2` | Mochiy Pop One und M PLUS Rounded 1c, beide SIL Open Font License 1.1 |

Die Balance (wie schnell er hungrig wird, Preise, Spieldauer) steht in `index.html` unter „Einstellungen: hier kannst du die Balance ändern“.

Beim Hochladen von Hand die Dateien über „Add file“ → „Upload files“ hineinziehen, nicht den Text einfügen. `index.html` muss mit `</html>` enden.

Welche Lebensmittel im Spiel als giftig gelten, folgt der [ASPCA](https://www.aspca.org/pet-care/aspca-poison-control/people-foods-avoid-feeding-your-pets). Das Spiel ersetzt keinen tierärztlichen Rat.
