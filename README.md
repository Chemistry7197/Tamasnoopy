# Tamasnoopy

Ein kleiner weißer Hund und sein Dino, die im Browser wohnen: https://chemistry7197.github.io/Tamasnoopy/

![Vorschau](vorschau.jpg)

- **Neun Räume:** Garten, Küche, Wohnzimmer, Bad, Schlafzimmer, Friseur, Labor, Spielzimmer und Flughafen, dazu eine Abflughalle zum Durchlaufen
- **Freunde:** mit Code, Link oder QR-Code einladen, Päckchen und Grüße schicken, chatten, gegenseitig besuchen
- **Zu zweit:** Vier gewinnt, Fünf in einer Reihe, Wendeknochen, Zaunkönig, Näpfe leeren, Paare-Duell und Rekordjagd, immer gegen echte Spieler
- **Reisen:** zehn Ziele, sieben Verkehrsmittel, Freunde mitnehmen und sich am Ziel treffen, Stempel und Andenken sammeln
- **37 Spiele** mit Medaillen, Spiel des Tages und Leaderboard (für immer, diese Woche, nur Freunde)
- **Events** für alle: Feuerwerk, Leckerli-Regen, Disco, besonderes Wetter, goldene Knochen, Umfragen, Verlosungen, Countdowns, dazu Geschenkcodes und Titel mit eigenen Vorteilen
- **Glücksrad** im Spielzimmer mit einer Gratis-Drehung am Tag, Drehungen kann man nicht kaufen
- **Gassi** im Garten, am Strand, im Zauberwald und im Weltraum
- **Friseur** mit fertigen Frisuren oder frei selbst geschnitten, **zwölf Gerichte**, Kleidung, Garten mit fünf Tieren zum Spielen, Labor, Tricks, Nachsprechen, Tanzen
- **Elf Sprachen:** Deutsch, Polnisch, Englisch, Spanisch, Französisch, Italienisch, Portugiesisch, Niederländisch, Türkisch, Ukrainisch und Russisch
- Läuft offline und lässt sich auf dem Handy zum Startbildschirm hinzufügen

## Mit dem Internet verbinden (Supabase)

GitHub Pages kann nichts speichern. Leaderboard, Freunde, Chat, Spiele zu zweit und Besuche brauchen deshalb einmalig eine kostenlose Datenbank bei Supabase. Ohne sie läuft das Spiel trotzdem, dann nur für dich allein.

**Das ist schon erledigt:** Das Supabase-Projekt heißt „Tamasnoopy“ (Frankfurt), und `online.js` ist ausgefüllt. Die Schritte brauchst du nur, falls du die Datenbank einmal neu aufsetzen willst.

1. Auf https://supabase.com anmelden und ein neues Projekt anlegen. Als Region passt **Central EU (Frankfurt)**.
2. Links **SQL Editor** öffnen, den ganzen Inhalt von `supabase.sql` einfügen und **Run** drücken. Fragt Supabase wegen möglicher Änderungen nach, bestätigen.
3. Oben auf **Connect** klicken. Dort stehen die Projekt-URL und der **Publishable key**.
4. Beides in `online.js` zwischen die Anführungszeichen setzen und hochladen.

**Wichtig:** In `online.js` gehört nur der Publishable key. Der darf öffentlich sein. Den Secret key niemals eintragen.

**Bei späteren Updates:** `online.js` nicht mit einer leeren Fassung überschreiben. Gibt es eine neue `supabase.sql`, führst du sie einfach noch einmal aus. Spieler und Punkte bleiben erhalten.

**Pause:** Im kostenlosen Tarif hält Supabase ein Projekt an, wenn eine Woche lang fast niemand spielt. Dann im Dashboard auf **Resume** klicken. Das Spiel läuft in der Zeit ohne Internet-Freunde weiter und reicht Rekorde nach.

### Wie es geschützt ist

Die Tabellen liegen im Schema `tama`, das von außen nicht erreichbar ist. Das Spiel ruft nur die Funktionen `tama_…` auf. Jeder Spieler hat einen geheimen Schlüssel auf seinem Gerät, in der Datenbank liegt davon nur ein Fingerabdruck. So kann niemand fremde Einträge ändern. Weil das Spiel im Browser läuft, lässt sich Schummeln bei den Punkten nicht ganz verhindern, unmögliche Werte werden aber abgelehnt.

**Chat:** Er geht nur zwischen bestätigten Freunden und nur, wenn beide ihn eingeschaltet haben. Die Datenbank hält Beschimpfungen, Links, E-Mail-Adressen und lange Nummern zurück und löscht Nachrichten nach 14 Tagen. Ein Wortfilter fängt nicht alles ab. Deshalb gibt es „Melden“, und Meldungen landen im Owner-Menü.

### Owner

Owner haben eine Krone und ein Owner-Menü (Kronen-Knopf rechts oder in den Einstellungen):

- **Spaß**, gilt nur für das eigene Spiel: Shows, eigene Felle und Kleidung, Größe, Fliegen, Spur, Doppelgänger, Wetter, Uhrzeit, Disco, Zaubertränke, unendlich Leckerli, Blitzreise und mehr
- **Events**, für alle Spieler: Shows, Belohnungen, Wetter, Riesenhunde, Spiel des Tages, Ansagen und Treffen, Umfragen, Countdown, Verlosung, Geschenkcodes, Post
- **Spieler**: Titel verleihen, Owner-Felle, Kleidung und Spuren verleihen, beschenken, im Chat stummschalten, vom Online-Spiel sperren, unpassende Namen ändern
- **Zentrale**: Zahlen, wer gerade online ist, beliebte Spiele, Meldungen und ein Protokoll

Private Chats kann der Owner nicht lesen, nur die letzten Nachrichten zu einer Meldung. Spielstände löschen kann er nicht. Alles, was andere betrifft, prüft die Datenbank. 
Die Rolle steht nur in der Datenbank und lässt sich im Spiel nicht vergeben. Im SQL Editor:

```sql
update tama.players set role = 'owner' where name_key = tama.name_key('Benutzername');
-- wieder wegnehmen
update tama.players set role = '' where name_key = tama.name_key('Benutzername');
```

### Aufräumen

Im SQL Editor:

```sql
-- einen Spieler mit allen Einträgen löschen
delete from tama.players where name = 'Name';
-- ein Wort in Benutzernamen verbieten (klein geschrieben)
insert into tama.words values ('wort');
-- ein Wort im Chat verbieten (gilt ab Wortanfang)
insert into tama.rude values ('wort');
```

## Sprachen

Das Spiel nimmt die Sprache des Geräts, sonst Englisch. Umstellen geht in den Einstellungen und beim ersten Start. Eine Übersetzung verbesserst du in der passenden `lang-xx.js`: nur den Text rechts vom Doppelpunkt ändern. `{0}` ist ein Platzhalter, `{0#punkt|punkty|punktów}` wählt die richtige Mehrzahl. Fehlt ein Text, erscheint er auf Deutsch.

## Aufbau

| Datei | Inhalt |
| --- | --- |
| `index.html` | das ganze Spiel, ohne Abhängigkeiten |
| `lang-xx.js` | Übersetzungen, eine Datei je Sprache: links der deutsche Text, rechts die Übersetzung |
| `online.js` | Adresse und Schlüssel der Datenbank |
| `supabase.sql` | richtet die Datenbank ein |
| `CHANGELOG.md` | was sich in jeder Version geändert hat |
| `sw.js`, `manifest.webmanifest` | Offline-Modus und App-Symbol |
| `*.woff2` | Mochiy Pop One und M PLUS Rounded 1c, beide SIL Open Font License 1.1. `mochiy-ext.woff2` enthält selbst ergänzte polnische und türkische Buchstaben |

Die Balance (wie schnell er hungrig wird, Preise, Spieldauer) steht in `index.html` unter „Einstellungen: hier kannst du die Balance ändern“, die Medaillenziele stehen bei den Spielen unter „Spielesammlung“ und „Neue Spiele“.

Beim Hochladen von Hand die Dateien über „Add file“ → „Upload files“ hineinziehen, nicht den Text einfügen. `index.html` muss mit `</html>` enden.

Beim Nachsprechen bleibt die Aufnahme im Browser. Welche Lebensmittel im Spiel als giftig gelten, folgt der [ASPCA](https://www.aspca.org/pet-care/aspca-poison-control/people-foods-avoid-feeding-your-pets). Das Spiel ersetzt keinen tierärztlichen Rat.
