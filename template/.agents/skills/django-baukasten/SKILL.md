---
name: django-baukasten
description: >-
  Verbindliche Architektur-, Design-, Komponenten- und Release-Regeln für alle
  Django-Projekte und Pakete aus dem App-Baukasten (starter-django-nas +
  design_studio + *-django-kit). Immer verwenden, wenn eine Baukasten-App oder
  ein neues *-django-kit erstellt, erweitert, um Seiten/Models/Views/Migrationen
  ergänzt, gestylt oder ausgerollt wird.
---

# Django App-Baukasten: Verbindliche Regeln

## 1. Striktes Design- & Layout-Verbot ("Kein CSS-Gemurkse")
- **Keine freien HTML-Grundgerüste:** Jedes Template MUSS von einem `design_studio`-Layout erben:
  - `{% extends "design_studio/layouts/base.html" %}` (freie Seiten / Formulare / Detailseiten)
  - `{% extends "design_studio/layouts/dashboard.html" %}` (Dashboards mit `kpi_cards`, `dashboard_charts`, `dashboard_tables`)
  - `{% extends "design_studio/layouts/list_page.html" %}` (Tabellen-/Listenseiten mit `page_actions`, `table_filters`, `table_head`, `table_body`, `card_footer`)
- **Keine neue Seite ohne Menü-Eintrag:** Jede neue Haupt- oder Unterseite muss in `settings.py` unter `DESIGN_STUDIO_MENU_ITEMS` registriert werden. Niemals eine eigene `<nav>` bauen.
- **Keine lokalen Overrides:** Niemals Dateien unter `templates/design_studio/` oder `static/design_studio/` anlegen.
- **Kein eigenes CSS-Gemurkse:**
  - Keine `<style>`-Blöcke und keine eigenen CSS-Dateien für Layout, Farben, Abstände oder Karten-Design anlegen.
  - Keine externen CDN-Links (`cdn.jsdelivr.net`, `unpkg.com`, Google Fonts etc.) einbauen — Bootstrap 5, Bootstrap Icons (`bi-*`) und SortableJS kommen lokal aus `design_studio`.
  - Ausschließlich Bootstrap-5-Utility-Klassen, Standard-Klassen (`card`, `table`, `modal`, `badge`, `btn`) und Theme-Variablen (`--theme-state-1` bis `--theme-state-8`, `--app-primary`) nutzen.
- **KPI-Karten:** Immer `{% include "design_studio/components/kpi_card.html" with title=... value=... icon="bi-..." size="sm|md|lg" state=1..8 %}` nutzen.

## 2. Baukasten-Pakete nutzen (nicht neu erfinden)
Prüfe `INSTALLED_APPS` in `settings.py` und nutze vorhandene Kits statt eigener Implementierungen:
- **`domain_kit`**: Stammdaten (`Category` mit `purpose` & `color_state` 1..8, `Unit`, `Status` mit Sortier-`position`, `Role`), Personen, Assets, Dokumente, globale Suche (`/domain/`).
- **`auth_kit`**: Login/Logout/Passwort/UserProfile (`/accounts/`, `LOGIN_URL = "auth_kit:login"`).
- **`grid_kit`**: Für jede Listen-/Tabellenansicht `grid_kit.mixins.DataGridMixin` + Django `ListView` (`search_fields`, `allowed_sorts`, `export_fields`) für Suche, Sortierung, Paginierung und CSV/JSON-Export verwenden.
- **`notify_kit`**: In-App-Benachrichtigungen, HTML-Mails & Webhooks (`/notifications/`).
- **`cal_kit`**: Kalender, Monatsansicht, `.ics`-Feed & CalDAV (`/calendar/`).
- **`list_kit`**: Dynamische Listen, Vorlagen-Builder, News, FAQ & Formular-Eingang (`/lists/`).
- **`site_kit`**: Öffentliche Webseite / CMS mit festen Inhaltsblöcken (`/`).
- **`commerce_kit`**: Produkte, Lager, Tracked Units, Produktions-Kanban, Bestellungen, Rechnungen, Versand & Shop (`/commerce/`).
- **`community_kit`**: Community-Feed, Beiträge, Kommentare, Bewertungen & Profile (`/community/`).
- **`finance_kit`**: Finanzen, Buchhaltung & Rechnungen (`/finance/`).
- **`seed_kit`**: Realistische Demo-Daten pro App in `<app>/seeders.py` mit `register_seeder(name, fn, order=..., reset_fn=...)` und `fake_name`, `fake_email`, `fake_amount`, `fake_date_offset`.
- **`ops_kit`**: Healthcheck (`/healthz`), `AuditLog`, Backups (`manage.py ops_backup`), In-App-Updates (`/ops/`).

## 3. Code- & Django-Standards
- Alle User-Modelle über `settings.AUTH_USER_MODEL` referenzieren.
- Jede schreibende View mit `@login_required` / `LoginRequiredMixin` absichern (sofern `auth_kit` aktiv ist).
- CRUD-Formulare sauber als Bootstrap-5-Formulare/Modals oder Django-Generic-Views (`CreateView`, `UpdateView`, `DeleteView`) mit `messages.success(...)` umsetzen.
- Für jedes neue Model sofort `makemigrations` + `migrate` ausführen und im Django-Admin registrieren.

## 4. Pflicht-Verifikation vor Abschluss
Jede Änderung oder neue App gilt erst als fertig, wenn alle folgenden Befehle fehlerfrei durchlaufen:
1. `python manage.py check`
2. `python manage.py makemigrations --check --dry-run`
3. `python manage.py design_studio_doctor --strict`
4. `python manage.py seed_demo --dry-run --count 5` (sofern `seed_kit` aktiv)
5. `python manage.py test`

## 5. NAS-, Docker- & Persistenz-Regeln (VERBINDLICH)
- **VERBOT nicht-persistenter Terminal-Fixes:** Niemals Befehle anbieten, die Pakete oder Dateien nur flüchtig im laufenden Container verändern (z. B. `docker compose exec ... pip install` nach `site-packages` oder manuelle Edits im Container). Fixes gehören **immer** persistent ins Git-Repo (`commit` + `push` → `./docker/update-fast.sh`). Ist ausnahmsweise ein temporärer Notfall-Befehl im Terminal unvermeidbar, muss er unübersehbar mit `[NICHT PERSISTENT]` markiert werden — bevorzugt gar nicht erst anbieten.
- **Einziger persistenter Kit-Pfad (`/opt/ds-pkg`):**
  - Jede Baukasten-App MUSS in `docker-compose.yml` das Named Volume `ds_pkg:/opt/ds-pkg` sowie `.:/app`, `./data:/app/data` und `${BACKUP_DIR:-./data/backups}:/backups` mounten, `user: "${APP_UID:-1000}:${APP_GID:-1000}"` sowie `HOME=/tmp`, `PYTHONPATH=/opt/ds-pkg` und `DESIGN_STUDIO_TARGET=/opt/ds-pkg` setzen.
  - Jedes `Dockerfile` MUSS `ENV PYTHONPATH=/opt/ds-pkg` und `ENV DESIGN_STUDIO_TARGET=/opt/ds-pkg` setzen sowie `RUN mkdir -p /opt/ds-pkg && chmod 777 /opt/ds-pkg` ausführen (funktioniert für `root`, `app` und `appuser`).
  - Alle Baukasten-Kits (`django-design-studio`, `*-django-kit`) werden zur Laufzeit **ausschließlich** über `python manage.py ops_sync_kits` bzw. `ops_kit` nach `/opt/ds-pkg` installiert — niemals doppelt in `site-packages`!
- **Kein Laufzeit-Editieren von `settings.py` / `urls.py`:** Nachinstallierte und deaktivierte Kits werden ausschließlich in `data/installed_kits.json` (`kits`/`disabled`) gespeichert und über `ops_kit.runtime` (`apply_runtime_installed_apps`, `optional_kit_path`, `filter_runtime_context_processors`) geladen; Pflicht-Kits mit harten FK-Abhängigkeiten über `OPS_REQUIRED_KITS` schützen. Niemals `git checkout -- settings.py` in Update-Skripten verwenden.
- **Einheitliches `docker/update-fast.sh` & `docker/update.sh`:** Alle Baukasten-Apps nutzen das identische Standard-Skript (inkl. `git -c safe.directory=* -c core.fileMode=false`, `staticfiles/` & `BACKUP_DIR`, Vorab-`ops_sync_kits` bei `NEED_BOOT=1`, `--force-recreate` bei `restarting`, `python -u` + Fehler-Logs, automatischer Erkennung von `migrate_all` vs. `migrate`, `compilemessages` falls `locale/` existiert, `collectstatic`). Keine app-spezifischen Sonder-Hacks (`DS_COMMIT_FILE` etc.).
- **Multi-Tenant & Migrations-Pflicht:**
  - Vor jedem Push in einem Kit oder einer App zwingend `python manage.py makemigrations --check --dry-run` ausführen.
  - In Multi-Tenant-Apps immer `migrate_all` statt `migrate` ausführen.
  - Container-weite Kit-Commit-Hashes liegen zentral in `/opt/ds-pkg/.kit_commits.json`; `ops_kit.UpdateSettings` nutzt immer `using("default")`.

## 6. Pflicht-Checkliste: Neues Kit erstellen oder erweitern (`*-django-kit`)
Wenn ein neues Kit erstellt oder ein bestehendes Kit (insbesondere Models/Migrationen) erweitert wird, **alle** folgenden Schritte in dieser Reihenfolge ausführen:
1. **Eigenes Git-Repo & Branch `main`:**
   - Sauberes `pyproject.toml`, `.gitignore` (`__pycache__/`, `*.pyc`, `*.egg-info/`, `dist/`, `build/`, `.venv/`), `<kit_name>/migrations/` vollständig generiert.
   - Auf Branch `main` committen und **sofort auf GitHub (`bzaiser/<name>-django-kit`) pushen**, *bevor* irgendeine App das Kit in `requirements.txt` referenziert (ein leeres oder privates Repo liefert HTML statt ZIP → `zipfile.BadZipFile`!).
   - Erreichbarkeit verifizieren: `HEAD https://github.com/bzaiser/<name>-django-kit/archive/refs/heads/main.zip` muss `200 application/zip` zurückgeben.
2. **Registrierung in `ops-django-kit` (Commit + Push):**
   - `ops_kit/runtime.py`: URL-Route in `KIT_URL_ROUTES` und Modulname in `KNOWN_KITS` ergänzen.
   - `ops_kit/updater.py`: Repo in `KIT_GITHUB_REPOS` und Beschreibung in `KIT_METADATA` ergänzen.
   - Ohne diese Registrierung ignoriert `ops_sync_kits` das neue Kit beim Update!
3. **Verdrahtung in `starter-django-nas` (Commit + Push):**
   - `create_app.py` (`KITS`) und `copier.yml` um `include_<name>` erweitern.
   - `template/requirements.txt.jinja`, `template/config/settings.py.jinja` (`INSTALLED_APPS` + `DESIGN_STUDIO_MENU_ITEMS`) und `template/config/urls.py.jinja` (`optional_kit_path` + Fallback-`include`) ergänzen.
   - `tests/test_create_app.py` erweitern und per `python -m unittest discover -s tests -v` grün prüfen.
4. **Push-Reihenfolge bei Kit-Änderungen (VERBINDLICH):**
   - Wenn eine App-Migration von einer neuen Kit-Migration abhängt (z. B. `('commerce_kit', '0002_...')`), **IMMER zuerst das Kit committen & pushen** und erst danach die App pushen — sonst crasht `migrate` auf NAS/vServer mit `NodeNotFoundError`.

## 7. Pflicht-Checkliste: Neue App erstellen (`starter-django-nas`)
1. **Immer mit `starter-django-nas` (`create_app.py`) erzeugen** — niemals manuell aus alten Apps zusammenkopieren.
2. **Git-Standards ab Commit 1 prüfen:**
   - `.gitattributes` existiert mit `*.sh text eol=lf` und `manage.py text eol=lf` (niemals CRLF in Shell-Skripten!).
   - Alle Shell-Skripte (`docker/*.sh`, `entrypoint.sh`) und `manage.py` haben im Git-Index Modus `100755` (`git update-index --chmod=+x ...`), damit auf Linux kein `chmod +x` nötig ist und `git pull` nie durch Filemode-Diffs blockiert.
3. **Docker-, Env- & Entrypoint-Standard prüfen:**
   - `docker-compose.yml`: `user: "${APP_UID:-1000}:${APP_GID:-1000}"`, `HOME=/tmp`, `PYTHONPATH=/opt/ds-pkg`, `DESIGN_STUDIO_TARGET=/opt/ds-pkg`, `${BACKUP_DIR:-./data/backups}:/backups`, `ds_pkg:/opt/ds-pkg`, Port `${WEB_PORT:-<port>}:8000`.
   - `entrypoint.sh`: SQLite `PRAGMA journal_mode=WAL; optimize; ANALYZE;` + gehärteter Admin-Bootstrap (`p and p != 'admin'`).
   - `docker/update-fast.sh`: Standard-Version aus `starter-django-nas` (`core.fileMode=false`, `staticfiles/` + `BACKUP_DIR`, Vorab-`ops_sync_kits` bei `NEED_BOOT=1`, `--force-recreate` bei `restarting`, `python -u` + Fehler-Logs).
4. **Vor dem ersten Push & Deploy:**
   - Prüfen, dass **alle** in `requirements.txt` referenzierten Kits auf GitHub gepusht und aktuell sind (`200 application/zip`, inkl. aller Migrationen).
   - Alle 5 Verifikationsbefehle aus Abschnitt 4 lokal grün ausführen.
   - Auf NAS/vServer ausrollen: `git clone <repo> && cd <slug> && cp .env.example .env` (Secrets/Port/Host anpassen) `&& ./docker/update-fast.sh`.
