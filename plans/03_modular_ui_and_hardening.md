# Teilplan 03: Modulare UI (`lib/widgets/`), Android `FLAG_SECURE` & Cooldown

## 1. Ziel & Scope
Abgedeckte Anforderungen: `REQ-P50-004`, `REQ-P50-005`, `REQ-P50-006`.
Dateien:
- `android/app/src/main/kotlin/com/example/passwords_v3_app/MainActivity.kt` (`FLAG_SECURE`)
- `lib/main.dart` (schlanker Einstieg + `ListenableBuilder` auf `VaultController` + `WidgetsBindingObserver` Auto-Lock)
- `lib/widgets/password_strength_bar.dart` (gemeinsame Stärke-Anzeige für Setup & Editor – keine Duplikation!)
- `lib/widgets/change_master_dialog.dart` (eigenes `StatefulWidget` für Master-Passwortwechsel)
- `lib/widgets/backup_dialogs.dart` (`ImportBackupDialog` & `ExportBackupDialog` als eigene `StatefulWidget`s)
- `lib/screens/setup_screen.dart` (< 200 Zeilen)
- `lib/screens/unlock_screen.dart` (< 190 Zeilen, progressiver Cooldown `5..30s` ab 3 Fehlversuchen)
- `lib/screens/vault_screen.dart` (< 230 Zeilen, Suche, 1-Tap Kopieren mit 30s Auto-Clear, Error-Snackbars)
- `lib/screens/entry_editor_sheet.dart` (< 250 Zeilen, nutzt `PasswordStrengthBar` & Generator)

## 2. Qualitäts- & UI-Invarianten
- Alle UI- und Testdateien importieren direkt `package:material_ui/material_ui.dart` (0 Analyzer-Warnings).
- Jeder Dialog besitzt eigene `TextEditingController` in seinem `State` und entsorgt sie erst im eigenen `dispose()`.
- `PopupMenuItem`-Rows nutzen `Flexible(child: Text(...))` gegen RenderFlex-Overflow.

## 🛡️ Härtungs- & Schwachstellen-Korrekturen (Meta-Audit)
- Android `FLAG_SECURE` verhindert System-Screenshots und App-Switcher-Previews.
- Auslagerung aller Dialoge und der `PasswordStrengthBar` nach `lib/widgets/` beseitigt die Code-Duplikation und den 426-Zeilen-Monolithen aus v2.
- Alle Speicherfehler aus `VaultController` werden unmittelbar per `SnackBar` dem Nutzer angezeigt.
