<p align="center">
  <img src="../../Assets/README/cover.png" width="100%" alt="Orexin: eine mitternachtsblaue Finsternis mit bernsteinfarbenen Lichtbögen. Wach bleiben. Rechtzeitig ruhen.">
</p>

# Orexin

[简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md) · [English](../../README.md) · [日本語](README.ja.md) · [Français](README.fr.md) · **Deutsch** · [Español](README.es.md)

[![Release](https://img.shields.io/github/v/release/Orxooo/Orexin?color=56d7df&label=release)](https://github.com/Orxooo/Orexin/releases/latest)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B-8ba6b8)
[![CI](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml/badge.svg?branch=main)](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml)
[![GPL-3.0-only](https://img.shields.io/badge/license-GPL--3.0--only-b7c8d6)](../../LICENSE)

**Dein Mac bleibt wach, während Claude Code oder Codex arbeitet. Das funktioniert auch bei geschlossenem Deckel.**

Orexin sitzt in der macOS-Menüleiste. Der KI-Modus reagiert auf die Aktivität deiner Agenten. Für Builds oder Downloads kannst du den Mac bis zum Ende des Befehls oder der Übertragung wach halten.

[Neueste Version herunterladen](https://github.com/Orxooo/Orexin/releases/latest) · [Änderungsprotokoll](../changelogs/de.md) · [Handbuch](https://github.com/Orxooo/Orexin/wiki)

![Orexin 1.3.0 · Liquid Glass](../../Assets/README/orexin-1.3.0-en.png)

## 1.3.0 · Liquid Glass

Wähle **Darstellung → Liquid Glass**, damit Orexin dem hellen oder dunklen Erscheinungsbild des Mac folgt. Ab macOS 26 verwendet die App natives Liquid Glass, unter macOS 15 halbtransparente Materialien.

Das Protokoll bereitet Einträge im Hintergrund auf und verwendet unveränderte Zeilen erneut. Meldungen werden beim Scrollen geladen. Animationen pausieren außerhalb des sichtbaren Bereichs und bei inaktiver App.

## KI-Modus

1. Wähle unter **Arbeitsmodi** den **KI-Modus**. Orexin zeigt die erkannten Agenten an und kennzeichnet aktive Agenten. Beende zuvor eine eventuell laufende Arbeitssitzung.
2. Klicke auf der Karte auf **Anpassen** und gib eigene Prozess- oder Skriptnamen ohne Pfad ein, etwa `my-agent, worker.py`. Eigene Tools und erkannte Einzelaufträge wie `codex exec` und `claude -p` halten deinen Mac bis zum Prozessende wach.
3. Wechsle für die manuelle Steuerung in den **Wachmodus**. Der **Normalmodus** hebt die Wachhalteanforderungen von Orexin auf. Wenn du die Oberfläche schließt, überwacht der Hintergrunddienst weiterhin die Agenten.

**Direkt unterstützt** · Codex · Claude Code · Gemini CLI · Cursor Agent · Copilot CLI · OpenCode · Aider · Amp

Orexin prüft die Prozesse etwa alle fünf Sekunden. Die App schätzt die Aktivität lokal anhand von Startargumenten, CPU-Nutzung, Unterprozessen und Änderungszeiten der Sitzungsdateien. Nach zwei Minuten ohne Aktivität gibt ein interaktiver Agent seine Wachhalteanforderung frei. Bei neuer Aktivität wird sie wieder aktiviert. Lange Netzwerkpausen können als Leerlauf gelten. Für unterbrechungsfreie Aufgaben eignet sich der Wachmodus.

Der KI-Modus übernimmt deine Deckel- und Sperreinstellungen. Ist **Während der Arbeit entsperrt bleiben** aktiviert und dein Passwort gespeichert, kann Orexin bei erkannter Aktivität die Passwortabfrage beim Aufwachen für die Dauer der Arbeit automatisch deaktivieren.

## Funktionen

- **Manuelle Steuerung.** Der Wachmodus hält den Mac aktiv. Bildschirm, Deckel, Bildschirmschoner und entsperrtes Arbeiten lassen sich einstellen. Der Normalmodus hebt die Orexin-Wachhaltung auf.
- **Bildschirmsteuerung:** Minimale oder normale Helligkeit wählen, den Systemzeitplan für die Anzeige verwenden oder den Bildschirm sofort ausschalten. Nach minimaler Helligkeit startet eine neue Wachsitzung mit normaler Helligkeit.
- **Arbeitssitzungen:** Nach einer bestimmten Dauer, zu einer festgelegten Uhrzeit, beim Beenden einer App oder eines Prozesses oder nach Abschluss eines Downloads enden.
- **Befehle und Ausführungspläne:** Befehle parallel ausführen und ihre Exit-Codes und Protokolle einsehen. Abhängigkeiten, Parallelitätsgrenzen und Verzweigungen für Fehlerfälle lassen sich in JSON definieren.
- **Automatische Regeln und Profile:** Arbeit anhand von Stromversorgung, Bildschirmen, Geräten, Apps, Netzwerk oder Uhrzeit auslösen. Verschachtelte Bedingungen, Testläufe sowie der Import und Export von Konfigurationen werden unterstützt.
- **Schutz und Hinweise:** Optionaler Schutz bei niedrigem Akkustand und hoher Wärmebelastung, Meldungen zu Dienstproblemen, Vorwarnungen vor dem Sitzungsende und Update-Hinweise. Systemmitteilungen und Pop-ups in der App werden unterstützt; Updates werden manuell installiert.

Enthält die vier Designs Liquid Glass, Tron, Zima Blue und Blade Runner 2049 und unterstützt vereinfachtes Chinesisch, traditionelles Chinesisch, Englisch, Japanisch, Französisch, Deutsch und Spanisch. Einzelheiten stehen in der [Funktionsübersicht](../FEATURES.md).

## Erste Schritte

<a id="系统要求"></a>

Erfordert einen **Mac mit Apple Silicon und macOS 15 oder neuer**.

1. Lade das Apple-Silicon-Paket (Dateiname endet auf `-arm64.zip`) von der [Release-Seite](https://github.com/Orxooo/Orexin/releases/latest) herunter, entpacke es und verschiebe `Orexin.app` in den Ordner „Programme“.
2. Wähle einen Arbeitsmodus. Für den Betrieb mit geschlossenem Deckel genehmige den Hilfsdienst in den Einstellungen und aktiviere **Bei geschlossenem Deckel weiterarbeiten**.
3. Wenn du Systemmitteilungen erhalten möchtest, erlaube sie unter „Meldungen und Hinweise“ und sende eine Testmitteilung.

Das Paket ist **mit Apple Development signiert und noch nicht mit Developer ID notarisiert**. Falls macOS den ersten Start blockiert, überprüfe die Downloadquelle und folge den Hinweisen unter „Datenschutz & Sicherheit“. SIP oder Gatekeeper müssen dafür nicht systemweit deaktiviert werden.

Um den Download zu prüfen, lege die ZIP-Datei und die Datei `SHA256SUMS.txt` der Veröffentlichung im selben Verzeichnis ab:

```sh
shasum -a 256 -c SHA256SUMS.txt
```

### Aktualisieren

Warte, bis Befehle und Ausführungspläne abgeschlossen sind, beende alle Anforderungen zum Wachhalten und stoppe anschließend den Hintergrunddienst für Aufgaben:

```sh
/Applications/Orexin.app/Contents/Helpers/orexin service-stop
```

Beende danach Orexin, ersetze die App und öffne sie erneut. Überspringe den Dienststopp, wenn deine bisherige Version den Befehl `service-stop` noch nicht unterstützt. Einstellungen, Verlauf und Protokolle bleiben erhalten; alte Aufgaben werden nicht erneut ausgeführt.

### Hinweise zur Nutzung

- „Während der Arbeit entsperrt bleiben“ ist optional und erfordert eine Accountauthentifizierung. Es deaktiviert die Passwortabfrage beim Aufwachen während der Arbeit und stellt nach Arbeitsende den sofortigen Passwortschutz wieder her. Unter Einstellungen → Kern und Autorisierung ist „Accountpasswort für automatische Autorisierung speichern“ standardmäßig ausgeschaltet. Wenn aktiviert, speichert Orexin das Passwort erst nach erfolgreicher Authentifizierung und Prüfung im lokalen macOS-Schlüsselbund, ohne iCloud-Synchronisierung. Beim Ausschalten wird es gelöscht. Ohne gespeichertes Passwort wird es für jede neue Arbeit abgefragt. Ein abgelehntes gespeichertes Passwort wird gelöscht; anschließend ist ein manueller Wiederholungsversuch möglich. Orexin entsperrt keinen bereits gesperrten Mac.
- Helligkeit 0 % ist etwas anderes als ein ausgeschalteter Bildschirm. Bildschirmabhängige Screenshots oder UI-Automatisierungen können durch das Ausschalten beeinträchtigt werden.
- Die Rückkehr zum „Normalmodus“ hebt nur die Anforderungen von Orexin zum Wachhalten auf. Andere Apps können den Ruhezustand weiterhin verhindern.
- Der Wärmeschutz verwendet die von macOS gemeldeten Wärmebelastungsstufen, keine Temperaturwerte in Grad Celsius. Nach dem Abkühlen wird gestoppte Arbeit nicht automatisch neu gestartet.
- Wenn die Verbindung zum Hilfsdienst abbricht und die Arbeit endet, wechsle in den Normalmodus und starte den Kern unter Einstellungen → Kern und Autorisierung neu, bevor du die Arbeit erneut startest.
- Starte den Kern neu, nachdem du Sitzungs- oder Regelbenachrichtigungen geändert oder Systemmitteilungen erstmals erlaubt hast.

## Aufgabenverwaltung und CLI

Der Hintergrundkern verwaltet manuelle Arbeitsmodi, zeitgesteuerte Sitzungen, automatische Regeln, Befehle und Ausführungspläne. Sie laufen nach dem Beenden der Oberfläche weiter. Tastenkürzel und die AppleScript-Verteilung bleiben Einstiegspunkte der Oberfläche und benötigen deren Prozess. Nach einem Neustart des Kerns wird frühere Arbeit nicht erneut ausgeführt; unvollständige Aufgaben werden als nicht mehr erreichbar markiert.

Die CLI ist im App-Paket enthalten und muss nicht separat installiert werden:

```sh
orexin=/Applications/Orexin.app/Contents/Helpers/orexin
"$orexin" service-start
"$orexin" run --title Build -- make
"$orexin" list --json
```

Standardmäßig wird die Anforderung einer Aufgabe zum Wachhalten aufgehoben, sobald ihr Befehl endet. Mit `--after sleep` beginnt nach erfolgreichem Abschluss ein Countdown von 60 Sekunden bis zum Ruhezustand. Dafür müssen alle sich zeitlich überschneidenden Anforderungen erfolgreich abgeschlossen sein, und keine andere Sitzung oder Regel darf den Mac noch wach halten. Das Aufheben einer Anforderung beendet den zugehörigen Befehl nicht.

Die Autorisierung für „Während der Arbeit entsperrt bleiben“ muss vorher in der Benutzeroberfläche erfolgen; die CLI öffnet keine Passwortdialoge. Optionen, die Anbindung externer Aufgaben und Planformate sind in der [CLI-Anleitung](../CLI.md) und der [Anleitung zu Ausführungsplänen](../EXECUTION-PLANS.md) beschrieben.

## Aus dem Quellcode bauen

Erfordert **Xcode 26+ und Swift 6**.

```sh
git clone https://github.com/Orxooo/Orexin.git
cd Orexin
swift test --arch arm64 --scratch-path /tmp/orexin-test-build
./scripts/build-app.sh
```

Lokale Builds verwenden standardmäßig den Dev-Kanal. Für einen stabilen Build setze `OREXIN_BUILD_CHANNEL=stable` und gib die öffentliche Versionsnummer mit `OREXIN_VERSION` an.

Die Ausgabe liegt unter `/tmp/orexin-dist/Orexin.app` und wird standardmäßig ad hoc signiert. Für den Betrieb mit geschlossenem Deckel müssen die App und der Hilfsdienst mit demselben Apple-Entwicklerzertifikat signiert sein:

```sh
OREXIN_SIGN_IDENTITY='Certificate name or SHA-1' ./scripts/build-app.sh
```

Mit `OREXIN_BUILD_DIR` und `OREXIN_OUTPUT_DIR` kannst du das Build- und Ausgabeverzeichnis festlegen. Die CI ist für Xcode 26.3 unter macOS 15 / 26 konfiguriert; Ergebnisse findest du unter [Actions](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml).

## Dokumentation und Rückmeldungen

- [Arbeitsprofile](../WORK-CONFIGURATION.md) · [AppleScript-Wörterbuch](../../Resources/Orexin.sdef) · [Sicherheitshinweise](../../SECURITY.md)
- [Problem melden](https://github.com/Orxooo/Orexin/issues/new/choose) · [Diskussionen](https://github.com/Orxooo/Orexin/discussions) · [Vertrauliche Meldung von Sicherheitslücken](https://github.com/Orxooo/Orexin/security/advisories/new)
- [Beitragen](../../.github/CONTRIBUTING.md) · [Verhaltenskodex](../../.github/CODE_OF_CONDUCT.md)

Lokaler Verlauf und Protokolle liegen unter `~/Library/Application Support/Orexin/`. Alte WakeMac-Daten werden nicht automatisch migriert oder gelöscht. Prüfe Protokolle auf private Informationen, bevor du sie teilst.

## Lizenz

[GPL-3.0-only](../../LICENSE) · © 2026 Orxooo. Lizenzen für Ressourcen Dritter sind in [NOTICE](../../NOTICE) aufgeführt.
