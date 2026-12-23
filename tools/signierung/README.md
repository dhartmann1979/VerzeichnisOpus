# Signierung einrichten

Skripte, die alle Schlüssel, Zertifikate und GitHub-Secrets für die signierten Releases vorbereiten.

```bash
tools/signierung/werkzeuge.sh    # einmalig: Werkzeuge pruefen/installieren
tools/signierung/einrichten.sh   # Menue-Assistent fuer alle Schritte
```

Die vollständige Schritt-für-Schritt-Anleitung steht in [docs/SIGNIERUNG-ANLEITUNG.md](../../docs/SIGNIERUNG-ANLEITUNG.md).
Schlüssel landen in `~/VerzeichnisOpus-Signierung/` – nie im Repository.
