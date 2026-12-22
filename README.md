# Das Nina MeshCore Gateway für die Rettungsleitstelle

Das Nina MeshCore Gateway (NMG) überträgt Meldungen aus dem Internet vom Nina Warndienst und Deutschen Wetterdienst ins lokale MeshCore- Netzwerk.

<img src="images/meshcore_screen.png" width="25%">

Dies ist speziell gedacht für die Rettungsleitstellen, die selbst bei Strom- und Netzausfall noch per Notstrom und Satelliten-Internet mit der Aussenwelt in Verbindung stehen.

*Allerdings*: Die Nina- Meldungen sind noch nicht impletiert.. Das kam, weil in der Nina- API so wenig neue Alarm- Meldungen zu finden waren, dass damit keine vernüftige Entwicklung möglich war... Hier wird noch nach einer Lösung gesucht..

## Wie sieht der Aufbau aus?
Die Software selber (Python) läuft zwar auch auf jedem Rechner, das Komplettpacket lässt sich aber auch als `Docker-Container` starten und läuft so als Black Box unbeaufsichtigt 24/7 (ausser man würde sie um ein User Interface erweitern, siehe unten)


### Den MeshCore Companion präparieren

Der Companion wird ja über einen seriellen Anschluß, d.h. per USB angeschlossen (Bluetooth oder TCP wurde noch nicht ausprobiert). Entsprechend muß seine Firmware geflasht sein. 

Genauso muss der User, über den NMG dann senden soll, schon vorher auf dem Companion eingerichtet sein, auch die Channels, in die NMG die Nachrichten schicken soll, müssen vorher schon auf dem Companion eingerichtet sein.

NMG benutzt nur existierende User und Channels, legt also selber keine an.

Dies ist vor allem bei den Channels wichtig, denn aufgrund einer etwas komischen Eigenschaft der MeshCore- API kann man nur an Channels senden, wenn sie vorher auf dem Campanion angelegt wurden. Nur die Channel-ID alleine reicht nicht.




## Installation

Wer noch keinen Docker Server (mit verfügbarer USB- Schnittstelle für den Companion) besitzt, könnte sich z.B. aus einem Raspberry Pi einen basteln. Ein z.B. Raspberry 3 reicht völlig, ein RPi 5 wäre nur für diese Aufgabe völlig überdimensioniert.

### Rasperyy Pi als Docker Server


*Vorbereiten*

* Hardware: Raspberry Pi, passendes Netzteil, microSD-Karte (ab 8 GB; für mehr Puffer gern 16–32 GB) und Kartenleser.
* Tool: [Raspberry Pi Imager (offizielle Dokumentation)](https://www.raspberrypi.com/documentation/computers/getting-started.html) für Windows, macOS oder Linux herunterladen und installieren.

*Image schreiben & Zugangsdaten setzen*

Imager starten und den Assistenten durchgehen:

* Modell: Dein Raspberry Pi (z. B. Pi 3, Pi 4, Pi 5, Zero 2 W).
* Betriebssystem: Raspberry Pi OS Lite (64-bit) wählen (ohne Desktop, ideal für Server/Headless).
* Speicher: Deine microSD-Karte wählen (Systemlaufwerke ausschließen aktiv lassen).

*Anpassung vor dem Schreiben:*
* Hostname
* eigenen Benutzer + Passwort (Einen Standard-Login wie pi/raspberry gibt es nicht mehr pauschal)
* WLAN-Daten (falls kein LAN)
* SSH aktivieren. 

Schreiben starten, Sicherheitsabfrage bestätigen und den Schreib-/Prüfvorgang abwarten.

*Erster Start & SSH-Login*

Karte einsetzen, optional LAN anschließen und Strom anstecken. Der erste Boot dauert kurz.


Vom PC/Mac aus per Terminal verbinden:

    ssh benutzername@raspberrypi

(bzw. deinen gewählten Hostnamen oder die IP-Adresse des Pi nutzen)

*System auf den aktuellen Stand bringen*:

    sudo apt update && sudo apt full-upgrade -y

Bei Bedarf mit sudo reboot neu starten und für Feintuning (z. B. Zeitzone/Locale Europe/Berlin, de_DE.UTF-8):

    sudo raspi-config
    

*Docker installieren*:

    curl -fsSL https://get.docker.com | bash

Das macht das Script:

  * Erkennt deine Distro automatisch
  * Fügt das offizielle Docker-Repo hinzu
  * Installiert die neueste stable Version
  * Installiert alle Plugins (Compose, Buildx)


Den aktuellen Benutzer zur Gruppe docker hinzufügen, damit er auch als normaler Benutzer auf den Docker-Daemon und die laufenden Container einwirken kann.

    sudo usermod -aG docker $USER

Einmal aus- und wieder einloggen, damit die Gruppen- Änderung aktiv wird.

### Den NMG Container installieren


Auf dem Server anmelden und ein Verzeichnis anlegen, in das hinein der Container dann seine Konfiguration sucht und speichert:

    mkdir nina_meshcore_gateway
    cd nina_meshcore_gateway

Das Docker Compose File runterladen:

    wget https://github.com/stko/nina_meshcore_gateway/raw/refs/heads/main/docker-compose.yaml

Den Build- Prozess starten:

    docker compose build

Jetzt kommt ein dreimaliges Starten:

Erster Start im *interaktiven* Modus:

   docker compose up

Jetzt läuft erstmal der Plugin-Manager los und ermittelt, welche Plugins dieses System hat. Dies speichert er in `config/backup/PluginManager/plugins.json`. In der Config- Datei könnte man jetzt noch ungewollte Plugins deaktivieren (In ungesicherten Umgebungen sollte man den Eventdebugger abschalten), aber alle anderen können anbleiben.

Den interaktiven Modus beendet man jetzt mit `STRG + C` und wartet, bis der Container beendet ist.

Jetzt kommt der zweite Start, wieder `interaktiv`:

   docker compose up

Jetzt starten alle Plugins durch und erzeugen ihre eigenen Config- Dateien im `config`- Ordner.

Wir beenden nochmal mit `STRG + C` und können jetzt in den Konfigurationen unsere Einstellungen machen, so wie unten beschrieben.

Dann endlich starten wir das System endgültig als Background- Prozess (-d):

   docker compose up -d

Das war's. Ab jetzt dreht das Nina_MeshCore_Gateway seine Runden und speist gefundene Meldungen ins MeshCore- Netzwerk ein.

Zum Schluß noch das boot-Dateisystem des Raspis schreibschützen, damit die SD-Karte den Dauerbetrieb überlebt...

    sudo raspi-config

und dort dann unter `4 Performance Options` das Overlay *nicht* aktivieren, aber die Boot- Partition schreibschützen.



## Die Software- Architektur
Konzeptionell funktioniert NMG genauso wie "die Mutter aller Gateways", der Implementierung von https://jonathansalim.de/#nina

Ursprünglich nur als lokale Anpassung des Originals gedacht, zeigten sich aber in der wohl mit KI entstandenden Originalimplementierung verschiedene Seltsamkeiten, so dass letztlich einige gute Ideen (Chunking, Severity Map) übernommen worden, aber der Rest neu implementiert wurde, mit folgenden Änderungen bzw. Erweiterungen:
* Die Einstellungen bzw. Regionen, Channels, URLs usw. sind nicht mehr hardcoded im Source, sondern in Config- Files
* Als Basis wurde ein Laufzeitsystem hergenommen ([WAS](https://github.com/stko/was)), wo die verschiedenen Aufgaben in seperaten Threads als Plugins laufen, so dass man da noch erweitern könnte.
* Mit eingebaut, wenn auch ungenutzt, ist eine State Machine und ein Webserver mit WebSocket- Anbindung, so das man dem Ganzen noch eine Browser- basierte GUI verpassen könnte. Nur wahrscheinlich hat eine Leitstelle im Notstandsfall ganz andere Sorgen, als auf noch einem Dashboard rumzuklimpern, darum ist hier erstmal nichts angedacht.

## Konfiguration

Die Software besteht aus dem MeshCode- Sende-Plugin, welches die reinkommenden Meldungen auf die Kanäle und User verteilt, und einem oder mehreren Empfangs-Plugins, welche die Meldungen aus dem Netz holen.

Da jedes dieser Plugins für sich arbeitet, hat auch jedes Plugin seine eigene Konfigurations- Datei. Diese werden automatisch beim ersten Start erzeugt und mit Default- Werten gefüllt. Danach kann man sie editieren und anpassen.

### MeshCore Senden

|  Datei  | Bedeutung |
|-|-|
| plugins/nmg/spl_meshcore.py| Der Source- Code |
| config/backup/meshcore/meshcore.json | Die Konfiguration |

Die Konfiguration:

```
{
    "channels": {
        "dwd": [
            "4d4295da8a2e46715953382bfe20af98"
        ]
    },
    "connection": {
        "serial": {
            "baudrate": 115200,
            "port": "/dev/ttyACM0",
            "timeout": 1
        },
        "type": "serial"
    },
    "users": {
        "dwd": [
            "6d1d1956a7f193aaa789ad5847b2565add244636af38e2ed49c72cd57343ed99"
        ]
    }
}
```

Der `connection`- Abschnitt beschreibt die Verbindung der Software zur Companion- Hardware. Im Moment wird nur die serielle Anbindung unterstützt.

Die Abschnitte `channels`und `users` bestimmen, an wen eine hereinkommende Nachricht (hier von `dwd`) geschickt werden soll. Beide Empfänger- Arten `channels` und `users` werden über ihren Key adressiert. Bitte beachtet, dass Kanäle und User, an den man senden möchte, vorher über die normalen MeshCore- Apps im Companion angelegt werden müssen. Hier nur im Programm die Keys anzugeben und dies dann an einen leeren Companion zu hängen funktioniert *nicht*.


### Deutscher Wetterdienst

|  Datei  | Bedeutung |
|-|-|
| plugins/nmg/spl_dwd_messages.py| Der Source- Code |
| config/backup/dwd_listen/dwd_listen.json| Die Konfiguration |

Die Konfiguration:

```
{
    "info_fields": [
        "state",
        "regionName",
        "headline",
        "description",
        "instruction"
    ],
    "poll_interval": 60,
    "states": {
        "niedersachsen": [
            "wesermarsch",
            "Heidekreis"
        ]
    },
    "url": "https://www.dwd.de/DWD/warnungen/warnapp/json/warnings.json"
}
```

In einem DWD- Abruf sind alle Nachrichten für ganz Deutschland enthalten, sortiert erst nach den Bundesländern (`states`) und dann nach Bezirken.

In der Konfig- Datei ist angegeben, nach welchen Bundesländern (`states`) und dort dann nach welchen Bezirken gesucht werden soll. Bei den Bezirken reicht es, wenn der angegebene Bezirk als Text im tatsächlichen Bezirk vorkommt, der Begriff "Wesermarsch" passt also auf alle Bezirke, in denen "Wesermarsch" vorkommt. Passt eine Nachricht auf das Schema, wird aus den in `info_fields`beschriebenen Nachrichtenfeldern ein Text zusammengebaut und der dann mit dem Absender `dwd` ans MeshCore- Sende- Plugin geschickt.


### Nina - die Notfall-Informations- und Nachrichten-App

|  Datei  | Bedeutung |
|-|-|
| ??| Der Source- Code |
| ??| Die Konfiguration |

Die Konfiguration:

```
??
```

Bei Nina kommen nicht alle Meldungen in einem Rutsch, sondern man muss erst den Bereich angeben, für den man die aktuellen Meldungen haben möchte. Diese Angabe erfolgt als sogenannter [Amtlicher Gemeindeschlüssel](https://de.wikipedia.org/wiki/Amtlicher_Gemeindeschl%C3%BCssel). Hier sollte man darauf achten, nicht den örtlich stark begrenzten Schlüssel der Stadt, sondern den übergeordneten Schlüssel des Kreises zu benutzen, um eine bessere Gebietsabdeckung zu haben.

Ein Aufruf mit diesem Schlüssel gibt dann eine Liste vom Message-IDs zurück, die gerade für das Gebiet gültig sind.

Diese Message-IDs werden dann nacheinander abgerufen, um die eigentlichen Texte der Nachrichten zu erhalten.


Dieser Ablauf ist auch der Grund dafür, dass NINA noch nicht implementiert wurde: Um Testdaten zum Programmieren abrufen zu können, müsste man wissen, in welchem Bezirk Deutschlands gerade Notfall- Meldungen aktiv sind. Bei tausenden Bezirken und relativ wenigen täglichen Katastrophen ist das die Suche nach der Nadel im Heuhaufen.. 😢


Beispielcode:

```
import requests

# 034610000000 = Landkreis Wesermarsch (empfohlen für vollständige Abdeckung)
# 034610002002 = Stadt Brake (Unterweser)
GEBIETSCODE = "034610000000"  # Landkreis Wesermarsch 
URL = f"https://warnung.bund.de/api31/dashboard/{GEBIETSCODE}.json"


def get_nina_warnings():
    try:
        response = requests.get(URL, timeout=10)
        response.raise_for_status()
        warnungen = response.json()

        if not warnungen:
            print("Aktuell liegen keine Warnmeldungen vor.")
            return

        for eintrag in warnungen:
            daten = eintrag.get("payload", {}).get("data", {})
            titel = daten.get("headline", "Kein Titel")
            schweregrad = daten.get("severity", "Unbekannt")
            quelle = daten.get("provider", "Unbekannt")
            warn_id = eintrag.get("id")

            print(f"[{quelle} | {schweregrad}] {titel}")
            print(f"Details-URL: https://bund.de{warn_id}.json\n")
            warningDetails = requests.get(
                f"https://warnung.bund.de/api31/warnings/{warn_id}.json"
            ).json()  # TODO: Fehlerbehandlung ergaenzen
            # headline und description Felder aus dem JSON fuer die Ausgabe zusammensetzen
            meldungsText = (
                warningDetails["info"][0]["headline"]
                + ": "
                + warningDetails["info"][0]["description"]
                .replace("<br/><br/>", "\n")
                .replace("<br/>", " ")
            )
            print("- " + meldungsText)

    except requests.exceptions.RequestException as e:
        print(f"Fehler beim Abrufen der NINA-API: {e}")


if __name__ == "__main__":
    get_nina_warnings()

```

