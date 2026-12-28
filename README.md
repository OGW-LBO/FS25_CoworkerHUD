# Coworker HUD

Zeigt im Mehrspieler, was die Mitspieler des eigenen Hofs geladen haben.

Im Mehrspieler weiß man selten, wie weit die anderen gerade sind. Ist der Anhänger vom Kollegen schon voll? Muss die Sämaschine gleich nachgefüllt werden? Diese Mod schreibt es oben neben die Uhrzeit.

Für jeden, der für deinen Hof unterwegs ist, steht dort die Ladung des ganzen Gespanns, also zum Beispiel "Weizen 12.500 / 18.000 l (69%)". Dazu gehören alle Fahrzeuge deines Hofs, auch wenn ein Lohnunternehmer darauf sitzt, und deine Hofkollegen auf geliehenen Maschinen. Ballen und Paletten zählen mit. Wird es eng, färbt sich der Eintrag rot: bei Ladung ab 95 Prozent, bei Saatgut, Dünger, Kalk, Gülle oder Mist dagegen unter 15 Prozent, die zählen ja rückwärts. Leere Behälter bleiben in der Liste, sonst sieht man nicht, wer noch Platz hat.

Dahinter steht, wie viele Minuten es noch dauert, bis der Behälter voll oder leer ist, und wie weit das Fahrzeug von dir weg ist. Tank und Schaden der anderen melden sich nur, wenn es nötig wird.

Fahrzeuge, auf denen ein Helfer sitzt, stehen mit in der Leiste. So bekommt man auch mit, wenn der Drescher des Helfers zuläuft.

Am eigenen Tacho kommt dazu:

- Kilometerstand
- Gewicht des Fahrzeugs, in Klammern das Angehängte samt Ladung
- Motorlast in Prozent
- Tankinhalt über dem Balken

Fällt der Tank unter 10 Prozent, gibt es alle halbe Minute einen Doppelton. Nur beim eigenen Fahrzeug und nur auf deinem Rechner.

Jede dieser Anzeigen lässt sich im Spielmenü unter Einstellungen - Allgemein einzeln abschalten, ganz unten im Abschnitt "Coworker HUD". Das gilt nur für dich, jeder Mitspieler stellt es sich selbst ein.

Nutzt du auch meinen Spurfolger (FS25_TrailMe), steht in der Liste zusätzlich, wem ein Fahrzeug gerade hinterherfährt. Mit Farm Economy (FS25_FarmEconomy) erscheint der Verbrauch im Zifferblatt. Mit Fahr-Gefühl (FS25_DrivingFeel, ab 2.2.0.0) steht der Reifendruck in der Leiste am Tacho, sofern das Fahrzeug eine Reifendruckanlage hat. Nötig ist nichts davon.

Die Mod zeigt bloß an. Sie schreibt nichts in den Spielstand und läuft auf Dedicated Servern, weil sie ausschließlich Werte liest, die ohnehin über die Leitung gehen.

Das **Spielhandbuch** erklärt alles Schritt für Schritt mit Bildern und Tabellen: [im Browser ansehen](docs/handbuch/CoworkerHUD_Spielhandbuch.pdf) oder [als PDF herunterladen](https://github.com/OGW-LBO/FS25_CoworkerHUD/raw/main/docs/handbuch/CoworkerHUD_Spielhandbuch.pdf). In der heruntergeladenen Datei lässt sich das Inhaltsverzeichnis anklicken.

## Installation

Die ZIP aus den [Releases](../../releases) herunterladen und in den
Mods-Ordner legen:

    Dokumente\My Games\FarmingSimulator2025\mods

Auf einem Dedicated Server gehört sie in dessen Mods-Ordner.

## Beim Update

Alte ZIP durch die neue ersetzen, Spiel neu starten - das war es. Ein
neuer Spielstand ist nicht nötig. Die Einstellungen liegen getrennt davon
in `modSettings/FS25_CoworkerHUD` und bleiben erhalten.

Im Mehrspieler die Datei auf dem Server austauschen, die Mitspieler
bekommen sie beim nächsten Beitritt.

## Stand

Version 2.0.0.0, gebaut gegen descVersion 117. Damit wird FS25 1.26 oder
neuer vorausgesetzt.

Neu in 2.0.0.0:

- Alle Anzeigen lassen sich im Spielmenü einzeln abschalten, der Warnton hat eine Lautstärke
- Neu in der Leiste: Restzeit bis voll oder leer, Entfernung, Warnung bei leerem Tank und bei Schaden
- Ballen, Paletten und geliehene Maschinen werden mit angezeigt
- Die Leiste bricht in mehrere Zeilen um und läuft nicht mehr über die Uhrzeit
- Helfer tragen jetzt bei allen Spielern den richtigen Namen
- Das Gewicht zählt die Ladung nicht mehr doppelt
- Jede Füllart hat ihre eigene Einheit, Strom steht also nicht mehr in Litern da

## Selbst bauen

`py -I build.py` prüft Skripte, Texte und modDesc, lässt die Prüfstände in
`tests` laufen und packt die ZIP.

## Discord

Fragen, Fehler und Ideen zur Mod am besten auf unserem Discord-Server
"Furchenpfuscher": https://discord.gg/vsAhgaf43w

## Lizenz

Alle Rechte vorbehalten, Einzelheiten in LICENSE.txt. Der Quelltext liegt
offen, damit man sieht, was die Mod tut - eine Freigabe zur
Weiterverwendung ist das nicht.
