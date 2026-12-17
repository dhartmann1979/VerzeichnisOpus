# Netzwerk, NAS und Domänen

![Netzwerk-Scanner](images/04-netzwerk-markiert.png)

VerzeichnisOpus findet Geräte im lokalen Netz selbst, ohne dass dafür Samba-Werkzeuge, Avahi oder ein Master-Browser nötig wären. Die Bedienung erklärt das [Handbuch](Handbuch.md#netzwerk-nas-arbeitsgruppen-und-domänen). Diese Seite beschreibt, wie der Scanner arbeitet und was Sie tun können, wenn etwas fehlt.

## Wie der Scanner sucht

Ein Scan läuft parallel in mehreren Stufen und dauert in einem /24-Netz typischerweise 5 bis 15 Sekunden.

| Stufe | Verfahren | Findet |
|---|---|---|
| 1 | **Netze ermitteln:** alle privaten IPv4-Adressen der eigenen Schnittstellen (10.x, 172.16–31.x, 192.168.x), daraus die /24-Netze | die zu scannenden Adressen |
| 2 | **TCP-Portscan** mit 160 gleichzeitigen Verbindungen und 450 ms Zeitlimit: 445, 139 (SMB), 548 (AFP), 2049 (NFS), 22 (SSH/SFTP), 21 (FTP), 80, 443, 8080 (Web), 5000, 5001 (NAS-Weboberfläche, z. B. Synology DSM), 3389 (RDP), 88, 389, 53 (Kerberos, LDAP, DNS – Domänencontroller), 631, 9100 (Drucker) | jedes erreichbare Gerät und seine Dienste. Auch ein *abgelehnter* Port zählt als „Gerät lebt“. |
| 3 | **NetBIOS-Statusabfrage** (UDP 137, NBSTAT) an alle Adressen, parallel zum Portscan | Rechnername, Arbeitsgruppe oder Domäne, Domänencontroller (Suffix 0x1C), Master-Browser (0x1D) |
| 4 | **mDNS/Bonjour** (`_smb._tcp`, `_afpovertcp._tcp`, `_nfs._tcp`, `_sftp-ssh._tcp`, `_webdav._tcp`, `_ipp._tcp`, `_device-info._tcp`) | Geräte, die sich selbst ankündigen (NAS, Macs, Drucker, Linux mit Avahi) und ihre Gerätemodelle |
| 5 | **Reverse-DNS** | Namen aus dem Router oder DNS-Server |
| 6 | **Domäne ermitteln:** `VO_DOMAIN` bzw. `USERDNSDOMAIN` (Windows), `realm list` (Linux mit SSSD/Winbind), Suchdomänen aus `/etc/resolv.conf` (nur wenn es dort Domänencontroller gibt) und NetBIOS-Domänen. Dann **DNS-SRV** `_ldap._tcp.dc._msdcs.<Domäne>` mit eigenem DNS-Resolver | Domänenname und alle Domänencontroller |

Danach werden die Geräte eingeordnet. Den **Typ** (NAS, Domänencontroller, Windows-PC, Mac, Linux-Server, Drucker, Router, Medien) erkennt VerzeichnisOpus an den Diensten, dem NetBIOS-Namen und dem mDNS-Modell, z. B. Synology, QNAP, TrueNAS, Unraid, Asustor, TerraMaster, WD My Cloud, ReadyNAS. Ein Gerät mit Kerberos und LDAP gilt als Domänencontroller. Die **Gruppen** in der Ansicht:

| Gruppe | Wer hinein kommt |
|---|---|
| **Domäne X** | Domänencontroller und Geräte, deren NetBIOS-Domäne oder DNS-Name zur erkannten Domäne passt |
| **NAS & Speicher** | als NAS erkannte Geräte |
| **Arbeitsgruppe X** | Geräte, die per NetBIOS eine Arbeitsgruppe melden |
| **Drucker** | Drucker ohne Dateifreigaben |
| **Weitere Geräte** | alles andere (Linux-Server, Raspberry Pi, Router …) |

## Freigaben und Anmeldung

| System | Freigaben auflisten | Einbinden |
|---|---|---|
| Linux | `smbclient -g -L` (falls vorhanden), sonst `gio list smb://host` | `gio mount` (GVfs, wie Nautilus). Die Freigabe liegt unter `/run/user/<UID>/gvfs/` und ist auch für andere Programme sichtbar. |
| Windows | `net view \\host` | direkt über UNC-Pfade `\\host\freigabe`, mit Anmeldung per `net use` |
| macOS | `smbutil view` | `mount volume "smb://…"` |
| NFS | `showmount -e host` | Linux: GVfs `nfs://`, macOS: Finder-Mount |

Zuerst versucht VerzeichnisOpus den **Gastzugang**. Klappt das nicht, fragt es nach **Benutzer, Domäne/Arbeitsgruppe und Passwort**. Unter Linux übernimmt GVfs das Speichern im Schlüsselbund, wenn Sie das bei der Anmeldung wählen. VerzeichnisOpus selbst speichert keine Passwörter.

## Tipps

* **Anderes Netz oder VPN:** `VO_SCAN_NETS=192.168.20.0/24,10.8.0.0/24 verzeichnis_opus`
* **Domäne vorgeben:** `VO_DOMAIN=firma.local verzeichnis_opus`
* **Gerät fehlt:** Prüfen Sie, ob die Firewall des Geräts SMB (445) erlaubt. Ein Gerät, das auf keinen der Ports antwortet und sich nicht per mDNS meldet, ist für keinen Scanner sichtbar. Dann tragen Sie es über *Mit Server verbinden* ein und merken es.
* **Linux-Pakete:** `gvfs-backends` und `gvfs-fuse` (Debian/Ubuntu), `gvfs-smb` und `gvfs-fuse` (Fedora/Arch). Optional `smbclient` für schnellere Freigabelisten und `nfs-common` für `showmount`.
* **Windows-Arbeitsgruppen ohne SMB1:** Moderne Windows-Versionen beantworten NetBIOS weiterhin, solange *NetBIOS über TCP/IP* aktiv ist (Standard). Fehlt der Arbeitsgruppenname, landet das Gerät unter *Weitere Geräte*, ist aber trotzdem nutzbar.

## Getestet mit

Die Screenshots im Handbuch entstanden in einem Testnetz aus Docker-Containern mit Samba (NAS mit Arbeitsgruppe `HEIMNETZ` und passwortgeschützter Freigabe, Windows-ähnlicher PC, Samba-Domänencontroller `FIRMA`, Linux-Server, Drucker). Die Anleitung dazu steht in [ENTWICKLUNG.md](ENTWICKLUNG.md#testnetz-für-den-netzwerkscanner).
