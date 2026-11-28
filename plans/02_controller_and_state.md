# Teilplan 02: Zentraler `VaultController` (`ChangeNotifier`) & Error-Handling

## 1. Ziel & Scope
Abgedeckte Anforderungen: `REQ-P50-003`, `REQ-P50-007`.
Datei: `lib/controllers/vault_controller.dart`.

## 2. Interface Contract & State-Maschine
```dart
enum VaultAuthState { loading, needsSetup, locked, unlocked }

class VaultController extends ChangeNotifier {
  VaultAuthState get authState;
  List<VaultEntry> get entries; // Unmodifiable View
  String? get lastError;

  Future<void> initialize();
  Future<String?> createVault(String masterPassword);
  Future<String?> unlock(String masterPassword);
  Future<String?> importBackup(String encryptedJson, String backupPassword);
  Future<String?> saveEntry(VaultEntry entry);
  Future<String?> deleteEntry(String id);
  Future<String?> changeMasterPassword(String newMasterPassword);
  Future<({String? data, String? error})> exportBackup();
  void lock();
  void clearError();
}
```

## 3. Resilienz- & Speicher-Invarianten
- Kein `String`-Master-Passwort im Controller-State; ausschließlich `VaultSessionKey? _sessionKey`.
- Bei I/O-Fehlern in `saveEntry`, `deleteEntry` oder `changeMasterPassword` bleibt `_entries` im letzten erfolgreich persistierten Zustand (kein falscher UI-Zustand!), und eine klare Fehlermeldung wird zurückgegeben.
- `dispose()` ruft ausschließlich `_wipeMemoryOnly()` auf (ohne `notifyListeners()`).

## 🛡️ Härtungs- & Schwachstellen-Korrekturen (Meta-Audit)
- Verhindert `_ElementLifecycle.defunct` durch strikte Trennung von `_wipeMemoryOnly()` (in `dispose`) und `lock()` (im aktiven Lifecycle).
- Verhindert stilles Verschlucken von Speicherfehlern durch konsistente Fehler-Rückgabe an die UI-Schicht.
