# Das Nina MeshCore Gateway für die Rettungsleitstelle

Das Nina MeshCore Gateway (NMG) überträgt Meldungen aus dem Internet vom Nina Warndienst und Deutschen Wetterdienst ins lokale MeshCore- Netzwerk.

<img src="images/meshcore_screen.png" width="25%">

Dies ist speziell gedacht für die Rettungsleitstellen, die selbst bei Strom- und Netzausfall noch per Notstrom und Satelliten-Internet mit der Aussenwelt in Verbindung stehen.

## Wie sieht der Aufbau aus?
Die Software selber läuft zwar auf jedem Rechner, das Komplettpacket lässt sich aber per Ansible auf einem frisch aufgesetzten Raspberry übertragen und läuft da als Black Box unbeaufsichtigt 24/7 (ausser man würde sie um ein User Interface erweitern, siehe unten)

## Die Software- Architektur
Konzeptionell funktioniert NMG genauso wie "die Mutter aller Gateways", der Implementierung von https://jonathansalim.de/#nina

Ursprünglich nur als lokale Anpassung des Originals gedacht, zeigten sich aber in der wohl mit KI entstandenden Originalimplementierung verschiedene Seltsamkeiten, so dass letztlich einige gute Ideen (Chunking, Severity Map) übernommen worden, aber der Rest neu implementiert wurde, mit folgenden Änderungen bzw. Erweiterungen:
* Die Einstellungen bzw. Regionen, Channels, URLs usw. sind nicht mehr hardcoded im Source, sondern in Config- Files
* Als Basis wurde ein Laufzeitsystem hergenommen ([WAS](https://github.com/stko/was)), wo die verschiedenen Aufgaben in seperaten Threads als Plugins laufen, so dass man da noch erweitern könnte.
* Mit eingebaut, wenn auch ungenutzt, ist eine State Machine und ein Webserver mit WS- Anbindung, so das man dem Ganzen noch eine browser- basierte GUI verpassen könnte. Nur wahrscheinlich hat eine Leitstelle im Notstandsfall ganz andere Sorgen, als auf noch einem Dashboard rumzuklimpern, darum ist hier erstmal nichts angedacht.

## Installation

Achtung, aktuell nur grob skizziert ohne die wichtigen Details!

1. Raspian OS Server auf SD- Karte brennen
2. Dieses Repository clonen
3. Die Konfigurationen auf die lokalen Verhältnisse anpassen
4. Ansible installieren
5. Den Raspi booten und seine IP- Nummer herausfinden
6. Einen USB- MeshCore- Companion einrichten und an den Raspi anschliessen
7. Die Software per Ansible installieren
8. Den Schreibschutz auf dem Raspi aktivieren

