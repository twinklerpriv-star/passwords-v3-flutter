# Projekt 50: Passwords v3 (Modularer & Gehärteter Offline-First Passwort-Tresor)

## 1. Projektübersicht
- **Name**: Passwords v3 (`passwords_v3_app`, `projects/50 Passwords`)
- **Änderungsklasse**: `C2` (Clean-Room-Neuentwicklung einer Flutter/Android-App mit Controller-Architektur, modularer UI, gehärteter Kryptographie & 3-Schichten-Tests)
- **Tiering**: `LITE` (3 modulare Teilpläne: `01_`, `02_`, `03_`)
- **Ziel**: Vollständig entkoppelte, duplikatfreie und sicherheitsgehärtete Version 3 des lokalen Passwort-Tresors in Flutter/Dart.

## 2. Verbindliche Architektur- & Sicherheitsvorgaben (v3.0)
1. **Schichten- & State-Architektur (`REQ-P50-003`, `REQ-P50-004`):**
   - `IVaultRepository` (`abstract interface class`) für 3-Schichten-Tests (Unit / Disk / In-Memory UI).
   - Zentraler `VaultController` (`ChangeNotifier`) für Auth-State, Einträge, Fehlerstatus (`lastError`), Auto-Lock und RAM-Wiping – kein Callback-Prop-Drilling in `main.dart`.
   - Modulare UI unter `lib/widgets/` (`PasswordStrengthBar`, `ChangeMasterDialog`, `BackupDialogs`) ohne Code-Duplikation und ohne Monolith-Screens (> 250 Zeilen).
   - Explizites Error-Handling im UI (sichtbare Fehlermeldungen/Snackbars bei Speicher-/I/O-Fehlern).
2. **Kryptographie & RAM-Sicherheit (`REQ-P50-001`, `REQ-P50-002`):**
   - PBKDF2-HMAC-SHA256 (100.000 Iterationen, 16-Byte Zufalls-Salt) via `Isolate.run(...)`.
   - AES-256-GCM mit gecachtem `VaultSessionKey` (`Uint8List`) und frischer 12-Byte Nonce pro Speichervorgang.
   - Kein `String`-Master-Passwort im Session-State; aktives RAM-Wiping (`fillRange` mit `0`) beim Sperren und in `dispose()` (ohne `setState()` in `dispose()`).
   - Atomares Schreiben (`vault.enc.tmp` → `rename` auf `vault.enc.json`).
3. **Funktionen & Plattform-Härtung (`REQ-P50-005`, `REQ-P50-006`, `REQ-P50-007`):**
   - Onboarding, zentrales Entsperren mit progressivem Brute-Force-Cooldown (ab 3 Fehlversuchen 5–30 s), Echtzeit-Suche, CRUD + Passwort-Generator (8–64 Zeichen), 1-Tap Kopieren mit 30 s Clipboard-Auto-Clear, Auto-Lock (`AppLifecycleState.paused`).
   - Master-Passwort ändern (Re-Encryption mit neuem Salt & Key) + verschlüsseltes Backup (Export & validierter Import).
   - Android `FLAG_SECURE` in `MainActivity.kt` gegen Screenshots und App-Switcher-Vorschauen.
   - Direkt `package:material_ui/material_ui.dart` ab Zeile 1.

## 3. Geplante Abhängigkeiten (Freigabe vor Loop B erforderlich)
- `cryptography` (PBKDF2-HMAC-SHA256 & AES-256-GCM)
- `path_provider` (App-privater Dateispeicher auf Android/iOS)
