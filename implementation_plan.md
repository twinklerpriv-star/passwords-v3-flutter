# Implementierungsplan: 50 Passwords v3 (Modular & Gehärtet)

## 1. Architektur & Modulübersicht
Clean-Room-Neuentwicklung in `projects/50 Passwords` mit strikter Schichten-Trennung:
- **Krypto & Repository** ([`plans/01_crypto_and_repository.md`](file:///c:/Users/monik/Desktop/Thomas/Programmierung/Google%20Antigravity%20Coding/projects/50%20Passwords/plans/01_crypto_and_repository.md))
- **Zentraler Controller & Error-Handling** ([`plans/02_controller_and_state.md`](file:///c:/Users/monik/Desktop/Thomas/Programmierung/Google%20Antigravity%20Coding/projects/50%20Passwords/plans/02_controller_and_state.md))
- **Modulare UI (`lib/widgets/`) & Plattform-Härtung** ([`plans/03_modular_ui_and_hardening.md`](file:///c:/Users/monik/Desktop/Thomas/Programmierung/Google%20Antigravity%20Coding/projects/50%20Passwords/plans/03_modular_ui_and_hardening.md))

## 2. Subtasks & Meilensteine
1. Flutter-Projekt initialisieren + `cryptography` & `path_provider` (nach User-Freigabe).
2. Android `FLAG_SECURE` in `MainActivity.kt` aktivieren.
3. Krypto-Service, `IVaultRepository` & `VaultController` + Unit-/Disk-/Controller-Tests umsetzen.
4. Modulare Widgets (`lib/widgets/`) & schlanke Screens (`lib/screens/`) + deterministische UI-Tests umsetzen.
5. Loop C: `flutter analyze` (0 Issues), `flutter test` (100% grün), `flutter build apk --debug` & Live-Verifikation auf `emulator-5554`.

## 3. Shift-Left Gates & Härtung
- Blind-Spot-Audit: [`plans/blind_spots.json`](file:///c:/Users/monik/Desktop/Thomas/Programmierung/Google%20Antigravity%20Coding/projects/50%20Passwords/plans/blind_spots.json)
- Spezifikation: [`specification/canonical_spec.json`](file:///c:/Users/monik/Desktop/Thomas/Programmierung/Google%20Antigravity%20Coding/projects/50%20Passwords/specification/canonical_spec.json)
