# baramundi come2gether 2026 Innovation Challenge

Dieses Repo liefert eine schlüsselfertige Test-Umgebung mit allem was du brauchst, um als Kunde von baramundi an der **Innovation Challenge** im Rahmen des **come2gether 2026** teilzunehmen:

*Automatisiere eine wiederkehrende IT-Admin-Aufgabe mit n8n und/oder MCP mit der bConnect API.*

> [!WARNING] 
> 🧪 This project is currently in **Technical Preview**.
> 
> We're actively refining this project and welcome early feedback. 
> Features, APIs, and behavior may change over time.
> 
> Please perform thorough testing before deployment and use at your own risk. It is *not* recommended for production use.
>
> When working with AI services, carefully review permissions, data access, and information shared with models.
> Avoid using sensitive, confidential, or personal data unless you have verified that your security, privacy, and compliance requirements are met.
>  
> Keep an eye on AI token usage, especially during testing, as costs can add up quickly depending on the model and workload.

Dieses Repo liefert eine schlüsselfertige Docker-Umgebung mit folgenden Komponenten:

- **n8n** mit vorinstalliertem baramundi Connector (6 Nodes, 236 Operationen)
- **bConnect Mock** (simulierte bMS REST API mit realistischen Testdaten)
- **MCP Gateway** (13 KI-fähige MCP-Server für Claude und andere AI Agents)
- **3 Beispiel-Workflows** als Inspiration und Startpunkt

| Komponente | Version | Quelle |
|------------|---------|--------|
| n8n | 3.5.4 | `n8nio/n8n` (Basis des n8n-Images) |
| baramundi Connector | 0.12.1 | npm: [`@baramundi/n8n-nodes-baramundi-management-suite`](https://www.npmjs.com/package/@baramundi/n8n-nodes-baramundi-management-suite) |
| bConnect Mock | 0.13.0 | `ghcr.io/baramundisoftware/bconnect-mock` (npm: `@baramundi/bconnect-mock`) |
| MCP Gateway | 26.2.0 | `ghcr.io/baramundisoftware/bconnect-mcp-gateway` (npm: `@baramundi/bconnect-mcp`) |

## Quick Start

```bash
git clone https://github.com/baramundisoftware/come2gether-2026-challenge.git
cd come2gether-2026-challenge
```

> **Git nötig.** Der `git clone`-Befehl braucht Git — Windows bringt es **nicht**
> von Haus aus mit. Wird `git` **nicht erkannt** (`'git' is not recognized as an
> internal or external command`), installiere [Git für Windows](https://git-scm.com/download/win)
> und öffne danach ein **neues** Terminal (PowerShell/CMD), damit `git` im PATH ist.
> Ohne Git: das Repo auf GitHub über **Code → Download ZIP** laden und entpacken.

Die Container-Images sind öffentlich — es ist **keine Anmeldung** an der
GitHub Container Registry (GHCR) und kein GitHub-Account nötig.

Konfiguration anlegen:

| Plattform | Befehl |
|-----------|--------|
| **Linux / Mac** | `cp .env.example .env` |
| **Windows (PowerShell)** | `Copy-Item .env.example .env` |
| **Windows (CMD)** | `copy .env.example .env` |

Dann starten:

```bash
docker compose up -d
```

Öffne http://localhost:5678 — Login: `demo@c2g.local` / `Baramundi2026`

> **Voraussetzung:** [Docker Desktop](https://www.docker.com/products/docker-desktop/)
> (Windows / Mac) oder Docker Engine + Docker Compose (Linux).
> Falls dein Linux-System nur `docker-compose` (V1) hat, ersetze
> `docker compose` durch `docker-compose` in allen Befehlen.
>
> 🐳 **Neu bei Docker?** Das [Docker-Tutorial für Einsteiger](docs/docker-tutorial.md)
> erklärt in 10 Minuten alles, was du für diese Challenge brauchst.

## Architektur

```mermaid
flowchart LR
    subgraph compose["docker compose up"]
        direction LR
        n8n["n8n :5678<br/>+ baramundi Connector<br/>+ 3 Workflows"]
        gateway["mcp-gateway :3001<br/>13 MCP-Server"]
        mock["bconnect-mock :3433<br/>bConnect API (simuliert)"]
    end

    n8n -->|"baramundi Connector (REST)"| mock
    n8n -->|"MCP Client Tools"| gateway
    gateway -->|"REST"| mock

    classDef svc fill:#e3f2fd,stroke:#003c71,stroke-width:2px,color:#003c71;
    class n8n,gateway,mock svc;
```

> Umschaltung Mock / Real bConnect: nur `.env` anpassen.

### Datenfluss

1. **n8n** führt Workflows aus und nutzt den **baramundi Connector** oder **MCP Client Tools**
2. Der Connector spricht direkt mit der **bConnect REST API** (Mock oder Real)
3. Die MCP Client Tools sprechen mit dem **MCP Gateway**, der die Anfragen an bConnect weiterleitet
4. Der **bConnect Mock** simuliert eine vollständige baramundi Management Suite mit realistischen Daten

## Images: ziehen oder selbst bauen

`docker compose up -d` zieht alle drei Images (Mock, Gateway, n8n) als fertige
**Multi-Arch-Images (amd64 + arm64)** aus der GHCR — auch auf Apple Silicon läuft
alles nativ. Der baramundi Connector ist im n8n-Image bereits installiert; du
musst nichts bauen.

**Für die Challenge brauchst du diesen Abschnitt nicht.** Wer das n8n-Image
anpassen will (z. B. andere Connector-Version), kann es selbst bauen: das
Dockerfile unter [`docker/`](docker/) installiert den Connector in der dort
festgelegten Version (`CONNECTOR_VERSION`) von npm und prüft dabei Signatur und
Provenance des Pakets.

```bash
make build      # baut das n8n-Image lokal und überschreibt das gezogene
make pull       # holt die GHCR-Images (wieder) zurück
```

Mock und MCP-Gateway kommen **immer** aus der GHCR (sie werden aus ihren eigenen
Repos veröffentlicht). Maintainer publizieren ein neues Multi-Arch-n8n-Image mit
[`scripts/publish-image.sh`](scripts/publish-image.sh) (Version aus `VERSION`).

## Die 3 Beispiel-Workflows

### Workflow 1: Endpoint-Übersicht (Einfach)

**Trigger:** Manuell | **Nodes:** 7 (+ 1 Sticky Note)

Holt alle Endpoints (Windows, Linux, Mac) über den baramundi Connector,
führt sie zusammen und erzeugt eine HTML-Seite mit:
- Farbige Kacheln pro Endpoint-Typ (Zusammenfassung)
- Tabelle mit Hostname, Typ, OS, IP, Benutzer, letzter Kontakt
- baramundi Branding (Primärblau #00a3e0, Dunkelblau #003c71)

**Lerneffekt:** n8n Grundlagen, Connector-Nutzung, Merge-Node, HTML-Templating

### Workflow 2: Software-Compliance (Mittel)

**Trigger:** Schedule (täglich) + Manuell | **Nodes:** 9 (+ 1 Sticky Note)

Prüft installierte Software gegen konfigurierbare Regeln:
- **Allowlist:** Erlaubte Standard-Software (Office, Chrome, Teams, ...)
- **Blocklist:** Verbotene Software (Torrent, Spiele, Remote-Tools)
- **Pflicht-Software:** Muss installiert sein (Office, Chrome)
- **Versionscheck:** Veraltete Versionen erkennen (Java, Acrobat)

Erzeugt einen HTML-Report mit Ampel-System (Konform / Warnung / Kritisch)
oder eine kurze "Alles OK" Meldung.

**Lerneffekt:** Scheduled Workflows, Daten-Enrichment (Endpoints + Software),
bedingte Logik (IF-Node), praxisnahe IT-Compliance

### Workflow 3: KI-Infrastruktur-Berater (Fortgeschritten)

**Trigger:** Manuell | **Nodes:** 8 (+ 2 Sticky Notes) | **Braucht:** Anthropic API Key

Claude AI Agent mit drei MCP-Server-Anbindungen:
- **MCP: Endpoints** — 10 Tools für Endpoints und logische Gruppen
- **MCP: Jobs** — 20 Tools für Jobs, Job-Instanzen und Kiosk-Freigaben
- **MCP: Compliance** — 8 Tools für Compliance und Schwachstellen

Der Gateway bietet nur **lesende** Tools an — der Agent kann nichts verändern.

Der Agent entscheidet autonom, welche Tools er aufruft, und erzeugt
einen strukturierten Infrastruktur-Gesundheitsbericht.

**Lerneffekt:** KI-Agenten, MCP-Protokoll, Tool-Use, autonome Entscheidungsfindung

## Mock oder echtes bConnect?

Die `.env`-Datei steuert das Ziel. Default ist der Mock — kein echtes bMS nötig.

```env
# Mock (Default)
BCONNECT_BASE_URL=http://bconnect-mock:3433/bconnect

# Echtes bMS (anpassen):
# BCONNECT_BASE_URL=https://bms.example.com:444/bconnect
# BCONNECT_API_KEY=dein-api-key
```

Nach Änderung: `docker compose down -v && docker compose up -d`

### Mock-Daten

Der bConnect Mock liefert realistische Testdaten:

| Datentyp | Anzahl | Details |
|----------|--------|---------|
| Windows Endpoints | 10 | NYC, London, Berlin, Singapore, ... |
| Linux Endpoints | 3 | verschiedene Distributionen |
| Mac Endpoints | 2 | macOS |
| Software-Titel | 10 | Office, Chrome, Teams, 7-Zip, ... |
| Job-Definitionen | 5 | verschiedene Job-Typen |
| Compliance Rules | mehrere | 26R1-spezifisch |
| Vulnerabilities | mehrere | CVSS-Scores, CVE-IDs |

## KI-Workflow (Workflow 3)

Für den KI-Workflow brauchst du einen Anthropic API Key:

1. Key erstellen: https://console.anthropic.com/
2. In `.env` eintragen: `ANTHROPIC_API_KEY=dein-key-hier`
3. Container neu starten: `docker compose down -v && docker compose up -d`
4. In n8n: Credential "Anthropic API" mit dem Key konfigurieren

Workflows 1 und 2 funktionieren auch ohne API Key.

## Deine Challenge

| Dokument | Inhalt |
|----------|--------|
| [challenge/AUFGABE.md](challenge/AUFGABE.md) | Aufgabenstellung und Regeln |
| [challenge/BEWERTUNG.md](challenge/BEWERTUNG.md) | Bewertungskriterien (100 Punkte) |
| [challenge/TIPPS.md](challenge/TIPPS.md) | Hilfreiche Tipps, Node-Referenz, Fehlerbehebung |
| [docs/docker-tutorial.md](docs/docker-tutorial.md) | Docker-Grundlagen für Einsteiger (10 Min.) |

## Projektstruktur

```
come2gether-2026-challenge/
├── README.md                          # Diese Datei
├── docker-compose.yml                 # 3 Services: Mock + Gateway + n8n
├── .env.example                       # Konfigurations-Vorlage
├── Makefile                           # build (n8n lokal), pull, test, clean
├── LICENSE                            # MIT-Lizenz
├── VERSION                            # Version des n8n-Images (0.2.0)
│
├── workflows/
│   ├── 01-endpoint-overview.json      # Einfach: Endpoint-HTML-Übersicht
│   ├── 02-software-compliance.json    # Mittel: Compliance mit Ampel-Report
│   └── 03-ai-infra-advisor.json       # KI: Claude + 3 MCP Server
│
├── docker/                            # Self-contained n8n-Image-Build
│   ├── Dockerfile                     # n8n + baramundi Connector von npm (ohne Mock)
│   └── *.sh                           # Entrypoint + Seed-Skripte
│
├── challenge/
│   ├── AUFGABE.md                     # Aufgabenstellung
│   ├── BEWERTUNG.md                   # Bewertungskriterien
│   └── TIPPS.md                       # Hilfreiche Links und Tipps
│
├── docs/
│   └── docker-tutorial.md            # Docker-Grundlagen für Einsteiger
│
├── scripts/
│   ├── setup-owner.sh                 # Automatisches n8n Owner-Setup
│   └── publish-image.sh              # n8n-Image multi-arch nach GHCR publizieren
│
├── branding/
│   ├── baramundi-logo.svg             # Logo für HTML-Reports
│   └── styles.css                     # baramundi CSS-Farbschema
│
└── tests/                             # BATS-Testsuite (61 Tests)
    ├── lint.sh                        # Statische Analyse + Security
    ├── smoke.bats                     # Container-Startup (11 Tests)
    ├── workflow-01.bats               # Workflow 1 Struktur (8 Tests)
    ├── workflow-02.bats               # Workflow 2 Struktur (8 Tests)
    ├── workflow-03.bats               # Workflow 3 Struktur (9 Tests)
    ├── workflow-run.bats              # Workflow 1+2 in n8n ausführen (7 Tests)
    ├── mcp-gateway.bats               # MCP Gateway inkl. Tool-Aufrufe (13 Tests)
    ├── switch-target.bats             # Mock/Real Umschaltung (5 Tests)
    └── helpers/
        └── setup.bash                 # BATS-Hilfsfunktionen
```

## Auf eine neue Version aktualisieren

```bash
git pull
docker compose pull
docker compose up -d
```

Deine eigenen Workflows und Credentials bleiben erhalten. Die mitgelieferten
Beispiel-Workflows werden aber **nicht** überschrieben — wer deren neue Fassung
will, löscht in n8n die Workflows „Challenge 01/02/03" und startet n8n neu
(`docker compose restart n8n`); fehlende Beispiel-Workflows werden beim Start
neu angelegt. Alles komplett zurücksetzen (löscht auch eigene Workflows!):
`docker compose down -v && docker compose up -d`.

## Fehlerbehebung

**`docker compose up` sagt `denied` / `unauthorized`?**
- Die Images sind öffentlich, eine Anmeldung ist nicht nötig. Meist steckt ein
  altes oder abgelaufenes GHCR-Login dahinter — abmelden und neu ziehen:
  `docker logout ghcr.io` und dann `docker compose pull`.

**Windows: Docker Desktop startet nicht (`virtualization support not detected`)?**
- Prüfe **Task-Manager → Leistung → CPU → „Virtualisierung"**:
- **Deaktiviert** → Hardware-Virtualisierung im **BIOS** einschalten. Beim Boot
  ins BIOS (Lenovo ThinkCentre: **F1** am Logo), dann
  **Advanced → CPU Setup → Intel(R) Virtualization Technology → Enabled**
  (AMD: „SVM Mode"). **F10** speichern, danach den PC **komplett herunterfahren
  und neu starten** (Kaltstart — ein Neustart reicht oft nicht).
- **Aktiviert** → Windows-Features aktivieren: `wsl --install` (PowerShell als
  Administrator), neu starten, dann in Docker Desktop → Settings → General
  **„Use the WSL 2 based engine"** anhaken.

**Container starten nicht?**
```bash
docker compose logs -f        # Logs prüfen
docker compose down -v         # Neustart mit frischen Volumes
docker compose up -d
```

**n8n zeigt keine Workflows?**
- Die Workflows werden beim ersten Start automatisch importiert (Seed-Mechanismus)
- Bei Problemen: `docker compose down -v && docker compose up -d` (Volumes zurücksetzen)

**MCP-Tools nicht verfügbar?**
- Gateway-Health prüfen: http://localhost:3001/health im Browser öffnen (Antwort `{"status":"ok"}`)
- MCP-URLs in n8n müssen `http://mcp-gateway:3001/...` sein (Docker-Netzwerk)
- `403 Forbidden`: Der Gateway antwortet nur unter `localhost` und den Namen in
  `MCP_GATEWAY_ALLOWED_HOSTS` (Default in der `docker-compose.yml`: `mcp-gateway`).
  Wer ihn unter einem anderen Namen erreicht, trägt diesen dort zusätzlich ein.

**Windows: Ports blockiert?**
- Stelle sicher, dass die Ports 3433, 3001 und 5678 frei sind
- Windows Firewall oder VPN können Docker-Ports blockieren
- In Docker Desktop: Settings → Resources → prüfe ob genug RAM zugewiesen ist (mind. 4 GB)

## Lizenz

[MIT](LICENSE) © 2026 baramundi software GmbH
