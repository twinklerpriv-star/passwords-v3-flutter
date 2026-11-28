# Teilplan 01: Krypto-Engine, Session-Key-Wiping & `IVaultRepository`

## 1. Ziel & Scope
Abgedeckte Anforderungen: `REQ-P50-001`, `REQ-P50-002`.
Dateien:
- `lib/models/vault_entry.dart`
- `lib/services/password_generator.dart`
- `lib/services/vault_crypto_service.dart`
- `lib/services/vault_repository.dart`

## 2. Interface Contract & Datenstrukturen
```dart
class VaultSessionKey {
  bool get isWiped;
  Uint8List get keyBytesView;
  SecretKey toSecretKey();
  void wipe(); // fillRange(0, len, 0) auf Key und Salt
}

abstract interface class IVaultRepository {
  Future<bool> vaultExists();
  Future<VaultSessionKey> createNewVault(String masterPassword);
  Future<({List<VaultEntry> entries, VaultSessionKey sessionKey})> unlockAndLoad(String masterPassword);
  Future<void> saveEntries(List<VaultEntry> entries, VaultSessionKey sessionKey);
  Future<VaultSessionKey> changeMasterPassword(List<VaultEntry> entries, VaultSessionKey oldSessionKey, String newMasterPassword);
  Future<String> exportEncryptedBackup();
  Future<({List<VaultEntry> entries, VaultSessionKey sessionKey})> importEncryptedBackup(String encryptedJson, String backupMasterPassword);
}
```

## 3. Clamping & Invarianten
- `iterations = iterations.clamp(100000, 600000)`
- PBKDF2-HMAC-SHA256 in `Isolate.run(...)`, Salt = 16 Bytes, Nonce = 12 Bytes (`Random.secure()`).
- `PasswordGenerator.generate(length)`: geclampt auf `[8, 64]`, Fallback auf Kleinbuchstaben.
- Atomares Speichern über `vault.enc.tmp` → `flush` → `rename` zu `vault.enc.json`.

## 🛡️ Härtungs- & Schwachstellen-Korrekturen (Meta-Audit)
- Frische 12-Byte Nonce pro `encryptWithSessionKey()` verhindert Nonce-Reuse bei gecachtem Session-Key.
- Backup-Import validiert und entschlüsselt den Container vollständig vor dem Überschreiben der lokalen Tresor-Datei.
- `EncryptedVaultPayload.fromJson` prüft alle Feldtypen explizit und wirft `FormatException` statt impliziter `TypeError`.
